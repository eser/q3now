# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Per-trial PresentMon v1 capture. Keep the ETW clock in raw QPC ticks."""
import csv
import math
import re
import statistics
import subprocess
import uuid
from contextlib import contextmanager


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
                    subprocess.run(command + ['--terminate_existing_session'], check=True,
                                   stdout=log, stderr=subprocess.STDOUT, timeout=15)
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


def summarize(path, pid, text, seconds):
    anchors = re.findall(r'frame clock v1: qpc=(\d+) hz=(\d+)', text)
    if len(anchors) != 1:
        raise ValueError('Rebuild the Windows client with QPC trace support')
    start, hz = map(int, anchors[0])
    if not hz or not seconds > 0:
        raise ValueError('Invalid measurement clock')
    end = start + round(seconds * hz)
    shown, latencies, inputs = [], [], []
    chains = set()
    dropped = 0
    requests = []
    with path.open(encoding='utf-8-sig', newline='') as stream:
        for source in csv.DictReader(stream):
            row = {k.lower(): v for k, v in source.items()}
            if int(row['processid']) != pid:
                continue
            tick = int(row['qpctime'])
            if not start <= tick < end:
                continue
            requests.append(tick)
            chains.add(row['swapchainaddress'])
            if int(row['dropped']):
                dropped += 1
                continue
            delay = float(row['msuntildisplayed'])
            if not math.isfinite(delay) or delay <= 0:
                raise ValueError('Invalid display timestamp')
            latencies.append(delay)
            shown.append((tick - start) * 1000 / hz + delay)
            age = row.get('mssinceinput', '')
            if age not in ('NA', ''):
                age = float(age)
                if 0 < age <= (tick - start) * 1000 / hz:
                    inputs.append(age + delay)
    shown.sort()
    if (len(chains) != 1 or len(shown) < 2 or shown[-1] == shown[0]
            or requests[0] > start + hz or requests[-1] < end - hz
            or any(b - a > 2 * hz for a, b in zip(requests, requests[1:]))):
        raise ValueError('Missing, partial or ambiguous ETW swapchain capture')
    return dict(pid=pid, qpc_start=start, qpc_end=end, qpc_hz=hz, presents=len(requests),
                displayed_fps=(len(shown)-1)*1000/(shown[-1]-shown[0]), dropped=dropped,
                present_to_display=distribution(latencies), input_to_display=distribution(inputs),
                present_intervals=distribution([(b-a)*1000/hz for a,b in zip(requests, requests[1:])]))
