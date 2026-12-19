# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Per-trial PresentMon v1 capture. Keep the ETW clock in raw QPC ticks."""
import csv
import math
import re
import statistics
import subprocess
import uuid
from bisect import bisect_left, bisect_right
from contextlib import contextmanager

from .frame_hitches import attach_presents


@contextmanager
def capture(exe, client, path):
    session = 'Wired-' + uuid.uuid4().hex
    command = [str(exe), '--session_name', session]
    with path.with_suffix('.txt').open('w') as log:
        proc = subprocess.Popen(command + ['--process_name', client.name, '--output_file',
                                str(path.resolve()), '--v1_metrics', '--qpc_time', '--no_console_stats'],
                                stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL)
        try:
            try:
                proc.wait(timeout=1)
            except subprocess.TimeoutExpired:
                yield
            else:
                raise RuntimeError(f'PresentMon exited before capture. Check {log.name}')
        finally:
            if proc.poll() is None:
                try:
                    with path.with_suffix('.stop.txt').open('wb') as stop_log:
                        subprocess.run(command + ['--terminate_existing_session'], check=True,
                                       stdout=stop_log, stderr=subprocess.STDOUT, timeout=15)
                    proc.wait(timeout=15)
                finally:
                    if proc.poll() is None:
                        proc.kill()
                        proc.wait()


def distribution(values):
    if not values:
        return None
    values.sort()
    return dict(count=len(values), mean_ms=statistics.mean(values),
                **{name: values[math.ceil(p * len(values)) - 1]
                   for name, p in [('p50_ms', .5), ('p95_ms', .95), ('p99_ms', .99), ('p999_ms', .999)]})


def latency_goal(etw):
    # Do not infer success from missing events or from a sparse P99.
    goals = {}
    for key in ('motion', 'primary'):
        dist = (etw or {}).get(f'sdl_{key}_to_display')
        goals[key] = None if not dist else dict(
            count=dist['count'], mean_under_6ms=dist['mean_ms'] < 6,
            p99_under_6ms=dist['p99_ms'] < 6 if dist['count'] >= 100 else None)
    return goals


def missing_csv_reason(path):
    log = path.with_suffix('.txt')
    if log.is_file():
        data = log.read_bytes()
        encoding = 'utf-16' if data.startswith((b'\xff\xfe', b'\xfe\xff')) else 'utf-8-sig'
        lost = re.search(r'(\d+) ETW events were lost', data.decode(encoding, errors='replace'))
        if lost:
            return f'PresentMon produced no CSV and reported {lost[1]} lost ETW events'
    return f'PresentMon produced no data in {path.name}'


def mouse_samples(text, start, end, hz, requests, delays, *, replay_ticks=None, dense=False, primary=False):
    """Match client samples only to unambiguous presents inside the same frame."""
    samples, motions = [], []
    replay = {}
    observed = 0
    previous_end = 0
    pattern = r'mouse sample v2: frame=\d+ qpc=(\d+) next=(\d+) motion_age_ns=(-?\d+)'
    if primary:
        pattern = r'primary sample v1: frame=\d+ qpc=(\d+) next=(\d+) click_age_ns=(-?\d+)'
    for match in re.finditer(pattern, text):
        sample, finish, age_ns = map(int, match.groups())
        if not start <= sample < end:
            continue
        observed += 1
        if replay_ticks is not None:
            if age_ns < 0:
                continue
            # Sparse probes require a unique send within 10 ms. Dense input
            # can coalesce. Keep the latest preceding send as a time gate,
            # never as a replacement for the actual SDL timestamp.
            event = sample - age_ns * hz / 1_000_000_000
            key = bisect_right(replay_ticks, event) - 1
            if key < 0 or event - replay_ticks[key] > hz / 100:
                continue
            if not dense and key and event - replay_ticks[key - 1] <= hz / 100:
                continue
            if key in replay:
                replay[key] = None
                continue
            replay[key] = None
        if finish <= sample or sample < previous_end:
            continue
        previous_end = finish
        index = bisect_left(requests, sample)
        if index == len(requests) or requests[index] >= finish:
            continue
        if index + 1 < len(requests) and requests[index + 1] < finish:
            continue
        if delays[index] is not None:
            elapsed = (requests[index] - sample) * 1000 / hz + delays[index]
            if replay_ticks is None:
                samples.append(elapsed)
            if 0 <= age_ns * hz <= (sample - start) * 1_000_000_000:
                motion = elapsed + age_ns / 1_000_000
                if replay_ticks is None:
                    motions.append(motion)
                else:
                    replay[key] = (elapsed, motion)
    if replay_ticks is not None:
        for pair in replay.values():
            if pair:
                samples.append(pair[0])
                motions.append(pair[1])
    return observed, distribution(samples), distribution(motions)


def summarize(path, pid, text, seconds, *, replay_ticks=None, primary_ticks=None, dense=False, hitches=None):
    if "input trace overflow=" in text:
        raise ValueError("Incomplete input trace")
    anchors = re.findall(r'frame clock v1: qpc=(\d+) hz=(\d+)', text)
    if len(anchors) != 1:
        raise ValueError('Rebuild the Windows client with QPC trace support')
    start, hz = map(int, anchors[0])
    if not hz or not seconds > 0:
        raise ValueError('Invalid measurement clock')
    if not path.is_file() or not path.stat().st_size:
        raise ValueError(missing_csv_reason(path))
    end = start + round(seconds * hz)
    shown, latencies, inputs = [], [], []
    completions, after_completion = [], []
    chains = set()
    dropped = 0
    requests, delays, gpu = [], [], []
    with path.open(encoding='utf-8-sig', newline='') as stream:
        for source in csv.DictReader(stream):
            row = {k.lower(): v for k, v in source.items()}
            if int(row['processid']) != pid:
                continue
            tick = int(row['qpctime'])
            if not start <= tick < end:
                continue
            requests.append(tick)
            gpu.append(None)
            chains.add(row['swapchainaddress'])
            if int(row['dropped']):
                dropped += 1
                delays.append(None)
                continue
            delay = float(row['msuntildisplayed'])
            if not math.isfinite(delay) or delay <= 0:
                raise ValueError('Invalid display timestamp')
            latencies.append(delay)
            delays.append(delay)
            # PresentMon v1 offsets share the same present start. Pair them
            # per displayed frame and leave missing GPU events unavailable.
            completion = row.get('msuntilrendercomplete', '')
            if completion and completion != 'NA':
                complete = float(completion)
                if 0 < complete <= delay:
                    gpu[-1] = complete
                    completions.append(complete)
                    after_completion.append(delay - complete)
            shown.append((tick - start) * 1000 / hz + delay)
            age = row.get('mssinceinput', '')
            if age not in ('NA', ''):
                age = float(age)
                if 0 < age <= (tick - start) * 1000 / hz:
                    inputs.append(age + delay)
    shown.sort()
    if (len(chains) != 1 or len(shown) < 2 or shown[-1] == shown[0]
            or requests[0] > start + hz or requests[-1] < end - hz
            or any(not 0 <= b - a <= 2 * hz for a, b in zip(requests, requests[1:]))):
        raise ValueError('Missing, partial or ambiguous ETW swapchain capture')
    observed, mouse, motion = mouse_samples(text, start, end, hz, requests, delays,
                                            replay_ticks=replay_ticks, dense=dense)
    clicks, _, primary = mouse_samples(text, start, end, hz, requests, delays, primary=True,
                                       replay_ticks=primary_ticks)
    if hitches is not None:
        attach_presents(hitches, start, hz, requests, delays, gpu)
    return dict(primary_frames=clicks, sdl_primary_to_display=primary, pid=pid, qpc_start=start, qpc_end=end, qpc_hz=hz, presents=len(requests),
                displayed_fps=(len(shown)-1)*1000/(shown[-1]-shown[0]), dropped=dropped,
                present_to_display=distribution(latencies), input_to_display=distribution(inputs),
                mouse_sample_frames=observed, mouse_sample_to_display=mouse,
                sdl_motion_to_display=motion,
                present_to_render_complete=distribution(completions),
                render_complete_to_display=distribution(after_completion),
                present_intervals=distribution([(b-a)*1000/hz for a,b in zip(requests, requests[1:])]))


@contextmanager
def kernel_capture(helper, client, log):
    """Only the optional diagnostic run subscribes to system scheduling events."""
    if not helper:
        yield
        return
    from .presentation_motion import anchor
    tid = anchor(client, log, thread=True)
    with log.with_suffix('.scheduler.csv').open('x') as trace:
        with subprocess.Popen([str(helper), str(tid)], stdin=subprocess.PIPE, stdout=trace,
                              creationflags=subprocess.CREATE_NEW_PROCESS_GROUP) as worker:
            try:
                yield
            finally:
                worker.stdin.close()
                try:
                    status = worker.wait(timeout=20)
                except subprocess.TimeoutExpired:
                    worker.kill()
                    worker.wait()
                    raise
                if status:
                    raise RuntimeError(f'Incomplete kernel trace for {log.name}')
