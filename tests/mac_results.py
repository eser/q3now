# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Join by SDL stamp and exact submitted client frame. Never fill gaps."""

import collections
import csv
import heapq
import itertools
import json
import math
import re
import statistics
import struct


def stats(values):
    if not values:
        return {"n": 0}
    x = sorted(values)
    return dict(
        n=len(x),
        mean=round(statistics.fmean(x), 4),
        over=sum(v >= 6 for v in x),
        **{
            key: round(x[math.ceil(p * len(x)) - 1], 4)
            for key, p in zip(
                ("p50", "p95", "p99", "p999", "max"), (0.5, 0.95, 0.99, 0.999, 1)
            )
        },
    )


def worst_client_frame(path, frames, stages, start, end):
    """Use consecutive client boundaries. GPU and CPU intervals can overlap."""
    measured = ((f, s) for f, s in zip(frames, stages) if start <= f[1] < end)
    (a, stage), (b, _) = max(
        itertools.pairwise(measured), key=lambda pair: pair[1][0][10] - pair[0][0][10]
    )
    return _client_interval(path, a, b, stage)


def client_hitches(path, frames, stages, start, end):
    """Keep individual long frames, including stalls outside Metal encoding."""
    measured = ((f, s) for f, s in zip(frames, stages) if start <= f[1] < end)
    return [
        _client_interval(path, a, b, stage)
        for (a, stage), (b, _) in itertools.pairwise(measured)
        if 0 < a[0] < 32768 and b[0] == a[0] + 1 and a[10] and b[10] - a[10] >= 8_000_000
    ]


def hitch_stacks(trace, frames, hits):
    """Summarize samples wholly between adjacent raw replay stamps.

    This bracket includes the preceding frame's tail. Sample counts are
    observations, never milliseconds or proof of uninterrupted waiting.
    """
    import bisect

    stamps = [f[1] for f in frames]
    wanted = {hit["frame"] for hit in hits}
    counts = collections.defaultdict(collections.Counter)
    priorities = collections.defaultdict(collections.Counter)
    runnable = collections.Counter()
    previous = None
    with trace.open() as stream:
        for line in stream:
            begin, finish, state, cpu, *stack = line.rstrip().split("\t")
            prior, previous = previous, None
            i = bisect.bisect_left(stamps, int(finish))
            if not 0 < i < len(frames) or not stack:
                continue
            if not stamps[i-1] <= int(begin) <= int(finish):
                continue
            frame = frames[i][0]
            if frame in wanted and frames[i-1][0] + 1 == frame:
                if stack[0].startswith("pri="):
                    priorities[frame][stack.pop(0)[4:]] += 1
                if not stack:
                    continue
                counts[frame][int(state), tuple(stack)] += 1
                # Mach TH_STATE_RUNNING includes runnable threads. Count only
                # closely spaced observations with unchanged CPU microseconds.
                if int(state) == 1:
                    if prior and prior[:2] == (frame, cpu):
                        gap = int(begin) - prior[2]
                        if 0 < gap <= 2_000_000:
                            runnable[frame] += gap
                    previous = (frame, cpu, int(begin))
    for hit in hits:
        hit["current_base_priority_samples"] = dict(priorities[hit["frame"]])
        hit["sampled_runnable_without_cpu_ms"] = runnable[hit["frame"]] / 1e6
        hit["stacks_before_replay_stamp"] = [
            dict(state=state, samples=count, stack=stack)
            for (state, stack), count in counts[hit["frame"]].most_common(3)
        ]


def _client_interval(path, a, b, stage):
    result = {"frame": a[0], "interval": (b[10] - a[10]) / 1e6}
    if not a[10] <= a[11] <= a[6] <= a[7] <= b[10]:
        return result
    result.update(
        limiter_to_input=(a[11] - a[10]) / 1e6,
        input_to_command=(a[6] - a[11]) / 1e6,
        command_to_submit=(a[7] - a[6]) / 1e6,
        after_submit=(b[10] - a[7]) / 1e6,
    )
    if stage[6]:
        result["thread_cpu"] = stage[6] / 1e6
        result["off_cpu"] = max(0, a[7] - a[6] - stage[6]) / 1e6
    if a[6] <= stage[3] <= stage[4] <= a[7]:
        result["before_acquire"] = (stage[3] - a[6]) / 1e6
        result["acquire"] = (stage[4] - stage[3]) / 1e6
    phase_file = path / "impact-phases.bin"
    if phase_file.exists() and 0 < a[0] < 32768:
        from mac_impact_probe import METAL_PHASES

        size = 16 * len(METAL_PHASES)
        with phase_file.open("rb") as f:
            f.seek(a[0] * size)
            data = f.read(size)
        if len(data) != size:
            raise ValueError("Incomplete Metal phase trace")
        samples = zip(METAL_PHASES, struct.iter_unpack("<2Q", data))
        phases = {}
        for ((name, _), (t, cpu)), (_, (finish, used)) in itertools.pairwise(samples):
            if 0 < t <= finish and 0 < cpu <= used:
                phases[name] = dict(wall=(finish-t)/1e6, thread_cpu=(used-cpu)/1e6,
                                    off_cpu=max(0, finish-t-used+cpu)/1e6)
        result["metal_host"] = phases
        # Missing boundaries and work outside the encoder remain unattributed.
        if "off_cpu" in result:
            # The replay stamp follows submit. Subtract the entire tail from
            # off-CPU time for a conservative bound, without mixing epochs.
            first = struct.unpack_from("<Q", data)[0]
            if 0 < first <= a[1]:
                result["pre_world_off_cpu_min"] = max(
                    0, a[7] - a[6] - stage[6] - (a[1] - first)
                ) / 1e6
            accounted = sum(p["off_cpu"] for p in phases.values())
            result["unattributed_off_cpu"] = max(0, result["off_cpu"] - accounted)
    return result


def metal_display_tail(shown, completed, gpu_end):
    """Group actual presentation delays by progress of the immediate successor.

    A newer GPU result need not have been presented. This measures overlap,
    not compositor queue depth or time spent exclusively in WindowServer.
    """
    delays = {"next_done": [], "next_pending": [], "unknown": []}
    for frame, end in completed.items():
        display = shown[frame][2]
        successor = gpu_end.get(frame + 1)
        if not successor or successor < end or successor - end > 10**9:
            bucket = "unknown"
        else:
            bucket = "next_done" if successor <= display else "next_pending"
        delays[bucket].append((display - end) / 1e6)
    return {key: stats(values) for key, values in delays.items()}


def metal_completion_windows(shown, completed, gpu_end):
    """Also works on older probes that only captured command completion."""
    values = collections.defaultdict(list)
    for frame, end in completed.items():
        previous = gpu_end.get(frame - 1)
        request = shown[frame][1]
        if not previous or previous > end or request > end:
            continue
        boundary = max(request, previous)
        values["request_to_end"].append((end - request) / 1e6)
        values["previous_outstanding"].append((boundary - request) / 1e6)
        values["after_previous"].append((end - boundary) / 1e6)
    return {key: stats(v) for key, v in values.items()}


def metal_queue(path, shown, completed, isolated=None, *, measured=None, window=None, single=False):
    """Partition request-to-end using command intervals, not callback times."""
    rows = {}
    for frame, *times in struct.iter_unpack("<7Q", path.read_bytes()):
        if frame in rows:
            raise ValueError("Duplicate Metal command frame")
        rows[frame] = times

    def spans(times):
        commit, a, b, submit, x, y = times
        if single:
            return [(x, y)] if not (commit or a or b) and 0 < submit <= x <= y else []
        if not (0 < commit <= a <= b <= y and commit <= submit <= x <= y):
            return []
        return [(min(a, x), y)] if x <= b else [(a, b), (x, y)]

    # Sum both command intervals once per frame, including undisplayed
    # work. Exclude idle gaps and overlapping time within the same frame.
    # Different frames can overlap, so this is not GPU utilization.
    values = collections.defaultdict(list)
    work_ms = []
    timeline = []
    if measured is not None:
        # Count earlier logical frames still on the GPU at first commit.
        # Include warmup work and retire by GPU end, not callback order.
        pending = []
        for first, frame, end in sorted(
            (times[3] if single else times[0], frame, times[-1])
            for frame, times in rows.items() if spans(times)
        ):
            while pending and pending[0] <= first:
                heapq.heappop(pending)
            if frame in measured:
                values["prior_frames"].append(len(pending))
            heapq.heappush(pending, end)
        for frame in measured:
            if frame in rows and (intervals := spans(rows[frame])):
                if window is not None:
                    timeline.extend(intervals)
                work_ms.append(sum(hi - lo for lo, hi in intervals) / 1e6)
                commit, a, b, submit, x, y = rows[frame]
                # Queue time can overlap the previous frame or scene.
                values["first_queue"].append(((x - submit) if single else (a - commit)) / 1e6)
                if not single:
                    values["tail_queue_after_scene"].append(max(0, x - max(submit, b)) / 1e6)
    for frame, end in completed.items():
        if frame not in rows or frame - 1 not in rows:
            continue
        times = rows[frame]
        current, prior = spans(times), spans(rows[frame - 1])
        request = shown[frame][1]
        commit, a, b, submit, x, y = times
        if (not current or not prior or prior[-1][1] > end
                or not (commit <= request <= submit and end == y)):
            continue
        # Clip both buffers to the request window. A GPU command interval
        # can overlap another frame and can include stalls within the GPU.
        work = sum(max(0, hi - max(lo, request)) for lo, hi in current)
        shared = sum(max(0, min(hi, stop) - max(request, lo, start))
                     for lo, hi in current for start, stop in prior)
        if prior[-1][1] <= commit:
            if isolated is not None:
                isolated.append((commit, y, work / 1e6))
            values["isolated_request_to_end"].append((y - request) / 1e6)
            values["isolated_command_span"].append(work / 1e6)
        for key, ns in dict(
            request_to_end=y - request,
            outside_commands=y - request - work,
            overlapping_previous=shared,
            current_without_previous=work - shared,
            scene_submit_to_start=a - commit,
            scene_span=b - a,
            output_submit_to_start=x - submit,
            output_span=y - x,
            scene_output_overlap=max(0, b - max(a, x)),
            request_to_first_start=max(0, current[0][0] - request),
            gap_between_commands=max(0, x - max(request, b)),
        ).items():
            values[key].append(ns / 1e6)
    if work_ms:
        values["frame_work"] = work_ms
        if window is not None and len(work_ms) == len(measured):
            # Count overlapping frames once. These spans include GPU stalls.
            cursor, stop = window
            covered = 0
            for lo, hi in sorted(timeline):
                if lo >= stop:
                    break
                if hi > cursor:
                    covered += min(stop, hi) - max(cursor, lo)
                    cursor = min(stop, hi)
            values["command_coverage"] = [covered / 1e6]
    return {key: stats(v) for key, v in values.items()}


def report(path, seconds, samples=None, *, isolated=None):
    lines = (path / "events.txt").read_text().splitlines()
    start, failed, count = map(int, lines[0].split())
    end = start + seconds * 10**9
    events = [tuple(map(int, s.split())) for s in lines[1:]]
    frames = list(struct.iter_unpack("<16Q", (path / "frames.bin").read_bytes()))
    log = (path / "client.log").read_text(errors="replace")
    if "lifecycle failure" in log or "present failure" in log or "cooked material catalog rejected" in log:
        raise ValueError("Renderer failed during replay")
    hidden = "TASK280 profile=background" in log
    windowed = "TASK280 profile=windowed" in log
    fullscreen = "TASK280 profile=fullscreen" in log
    if sum((hidden, windowed, fullscreen)) > 1:
        raise ValueError("Conflicting window profiles")
    state = 4 if fullscreen else 2 if hidden else 3 if windowed else 1
    if (hidden or windowed) and "TASK280 activation=prohibited" not in log:
        raise ValueError("Missing activation policy evidence")
    shown = {}
    if not hidden:
        for i, serial, request, t in struct.iter_unpack("<4Q", (path / "shown.bin").read_bytes()):
            if i in shown:
                raise ValueError("Duplicate display frame ID")
            shown[i] = (serial, request, t)
    if len({row[0] for row in frames}) != len(frames):
        raise ValueError("Duplicate client frame ID")
    repeats = collections.Counter(t for _, _, t in shown.values() if t)
    ends = path / "gpu-end.bin"
    gpu_end = dict(struct.iter_unpack("<2Q", ends.read_bytes())) if ends.exists() else {}
    stamps = collections.Counter(stamp for _, stamp, _ in events)
    if (
        failed
        or count != len(events)
        or len(frames) < 3
        or frames[-1][1] < end
        or not all(f[9] == state for f in frames)
    ):
        raise ValueError("Interrupted replay or focus loss")
    flags, cap = path.name.split("-")[-2:]
    expected = f"flags={flags} cap={cap} HUD=1 gun=1"
    if expected not in log or "212 2360 82 -45 0" not in log:
        raise ValueError("Check pacing policy, view and HUD")
    if fullscreen:
        extent = re.search(r"TASK280 profile=fullscreen pixels=([1-9]\d*x[1-9]\d*)", log)
        # macOS can finish the fullscreen transition after window creation.
        published = re.findall(r"client-ui-resolution .*? ui=(\d+x\d+)", log)
        if not extent or not published or published[-1] != extent[1]:
            raise ValueError("Missing fullscreen drawable evidence")
    elif "pixels=2560x1440" not in log:
        raise ValueError("Check drawable extent")
    valid = {}
    completed = {}
    times, offsets = [], []
    frames_per_second = [0] * seconds
    counts = collections.Counter()
    commands = collections.defaultdict(list)
    stages = collections.defaultdict(list)
    previous = None
    for (
        i,
        a,
        s,
        b,
        m,
        p,
        cmd,
        submit,
        requested,
        focus,
        limiter,
        sample,
        depth,
        buttons,
        weapon,
        yaw,
    ) in frames:
        if not start <= a < end:
            continue
        frames_per_second[(a - start) // 10**9] += 1
        times.append(limiter)
        offsets.append((a + b) // 2 - s)
        if m and previous is not None and previous != yaw:
            commands[m, False].append(i)
        previous = yaw
        if p and buttons & 1:
            commands[p, True].append(i)
        if sample >= limiter:
            stages["limiter_to_input"].append((sample - limiter) / 1e6)
        if cmd and submit >= cmd:
            stages["cmd_to_submit"].append((submit - cmd) / 1e6)
        if sample and sample <= cmd <= submit:
            stages["input_sample_to_submit"].append((submit - sample) / 1e6)
        counts["backlog_" + str(depth - 1)] += 1
        if hidden:
            continue
        if not (sample and sample <= cmd <= submit <= requested):
            counts["incomplete"] += 1
        elif i not in shown:
            counts["missing"] += 1
        else:
            serial, request, t = shown[i]
            if not t:
                counts["zero"] += 1
            elif t < request or t - request > 10**9 or repeats[t] > 1 or not serial:
                counts["ambiguous"] += 1
            else:
                valid[i] = t
                stages["request_to_display"].append((t - request) / 1e6)
                if i in gpu_end:
                    # A Vulkan query can finish before the present call.
                    # Keep the signed offset so both terms sum to the receipt.
                    done = gpu_end[i]
                    if abs(done - request) > 10**9 or done > t:
                        counts["inconsistent_gpu_time"] += 1
                    else:
                        completed[i] = done
                        stages["request_to_gpu_end"].append((done - request) / 1e6)
                        stages["gpu_end_to_display"].append((t - done) / 1e6)
    delta = [(b - a) / 1e6 for a, b in itertools.pairwise(times)]
    if len(times) < 3 or (not hidden and not valid):
        raise ValueError("Missing frame or presentation evidence")
    shift = int(statistics.median(offsets))
    residual = stats([abs(v - shift) for v in offsets])["p99"]
    if residual > 100000 or any(v <= 0 for v in delta):
        raise ValueError("Unstable clocks or non-monotonic client timeline")
    result = {
        "profile": "fullscreen" if fullscreen else "background" if hidden else "windowed" if windowed else "foreground",
        "stages": {k: stats(v) for k, v in stages.items()},
        "meta": re.findall(r"TASK280 [^\n]+", log),
        "fps": round(1000 / statistics.fmean(delta), 3),
        "frames_per_second": frames_per_second,
        "displayed": len({t for _, _, t in shown.values() if start <= t < end})
        / seconds,
        "weapons": dict(collections.Counter(f[14] for f in frames)),
        "receipts": dict(counts),
        "sd": round(statistics.pstdev(delta), 5),
        "step": round(
            statistics.median(abs(a - b) for a, b in itertools.pairwise(delta)), 5
        ),
        "hitch": sum(v >= 8 for v in delta),
        "frame": stats(delta),
        "clockP99Ns": residual,
    }
    visibility = path / "occluded.bin"
    if visibility.exists() and not hidden:
        flags = visibility.read_bytes()
        if len(flags) != len(frames) or any(flag > 1 for flag in flags):
            raise ValueError("Mismatched occlusion evidence")
        result["occluded_frames"] = sum(flag for f, flag in zip(frames, flags)
                                        if start <= f[1] < end)
    if not hidden and "-metal-" in path.name:
        # A callback reporting zero is distinct from an absent callback.
        # Count only IDs with a serial and request, never infer a display
        # time for these drawables from the next frame.
        total = zero = longest = run = finished = 0
        for f in frames:
            if not start <= f[1] < end:
                continue
            serial, request, display = shown.get(f[0], (0, 0, 0))
            if not serial or not request:
                run = 0
                continue
            total += 1
            if display:
                run = 0
                continue
            zero += 1
            run += 1
            longest = max(longest, run)
            finished += bool(gpu_end.get(f[0]))
        result["metal_callbacks"] = dict(total=total, zero=zero, zero_gpu_complete=finished,
                                         longest_zero_run=longest, valid=len(valid))
    admission_path = path / "admission.bin"
    if admission_path.exists():
        # A requested adjustment can be absorbed by a long frame. Keep it
        # separate from measured limiter wait and actual presentation delay.
        receipts = 0
        adjustments = []
        rows = struct.iter_unpack("<3Q", admission_path.read_bytes())
        for frame, (index, delay, adjustment) in itertools.zip_longest(frames, rows, fillvalue=(None, 0, 0)):
            if index is None or index != frame[0]:
                raise ValueError("Mismatched admission evidence")
            if start <= frame[1] < end:
                receipts += bool(delay)
                if adjustment:
                    adjustments.append(adjustment / 1000)
        result["admission"] = dict(receipts=receipts, adjustment_ms=stats(adjustments))
    result["releases"] = sum(
        bool(stamp) and action == 101 for _, stamp, action in events
    )
    if completed and "-metal-" in path.name:
        result["metal_display_tail_ms"] = metal_display_tail(shown, completed, gpu_end)
        result["metal_completion_ms"] = metal_completion_windows(shown, completed, gpu_end)
    # GPU command timestamps remain valid without any display callbacks.
    if (hidden or completed) and "-metal-" in path.name:
        commands_path = path / "metal-commands.bin"
        if commands_path.exists():
            measured = {f[0] for f in frames if start <= f[1] < end}
            single = hidden and "TASK280 commands=single" in log
            queue = metal_queue(commands_path, shown, completed, isolated, measured=measured,
                                window=(start, end), single=single)
            coverage = queue.pop("command_coverage", None)
            depth = queue.pop("prior_frames", None)
            if depth:
                result["metal_prior_frames_at_commit"] = depth
            if coverage:
                result["metal_command_coverage_ms_per_second"] = coverage["mean"] / seconds
            result["metal_queue_ms"] = queue
            if queue.get("frame_work", {}).get("n") == len(measured):
                result["gpu_ms_per_second_estimate"] = queue["frame_work"]["mean"] * len(measured) / seconds
    if hidden:
        # Do not infer visibility or latency from callbacks on an unordered window.
        if "TASK280 output=unpresented" in log:
            result["output"] = "unpresented"
            if (path / "shown.bin").exists() and (path / "shown.bin").stat().st_size:
                raise ValueError("Unexpected display callbacks for unpresented output")
        del result["displayed"]
        del result["receipts"]
    limiter_path = path / "limiter.bin"
    if limiter_path.exists():
        waits = collections.defaultdict(list)
        trace = struct.iter_unpack("<8Q", limiter_path.read_bytes())
        for frame, row in itertools.zip_longest(frames, trace):
            if not frame or not row or frame[0] != row[0]:
                raise ValueError("Missing limiter evidence")
            if not start <= frame[1] < end:
                continue
            _, begin, cpu, deadline, sleep, late, wake, release = row
            if not 0 < begin <= wake <= release:
                raise ValueError("Invalid limiter interval")
            for key, ns in (
                ("wall", release - begin), ("thread_cpu", cpu),
                ("requested_sleep", sleep), ("sleep_overshoot", late),
                ("deadline_overrun", max(0, wake - max(begin, deadline))),
                ("admission", release - wake),
                ("release_to_input", max(0, frame[11] - release)),
            ):
                waits[key].append(ns / 1e6)
        result["limiter_ms"] = {key: stats(v) for key, v in waits.items()}
    stage_path = path / "stages.bin"
    if hidden or stage_path.exists():
        stage_rows = list(struct.iter_unpack("<7Q", stage_path.read_bytes()))
        if len(stage_rows) != len(frames):
            raise ValueError("Missing CPU evidence")
        cpu, slot, acquire, off_cpu = [], [], [], []
        for f, (index, sb, se, ab, ae, _, cost) in zip(frames, stage_rows):
            # A superseded visible scene has no submit or submit CPU sample.
            if index != f[0] or (not cost and (hidden or f[7])):
                raise ValueError("Mismatched CPU evidence")
            if start <= f[1] < end:
                if cost:
                    cpu.append(cost / 1e6)
                    if f[7] >= f[6] > 0:
                        off_cpu.append(max(0, f[7] - f[6] - cost) / 1e6)
                if se >= sb > 0:
                    slot.append((se - sb) / 1e6)
                if ae >= ab > 0:
                    acquire.append((ae - ab) / 1e6)
        if hidden:
            if (path / "impact-phases.bin").exists():
                result["hitches_8ms"] = client_hitches(path, frames, stage_rows, start, end)
                trace = path / "hitch-stacks.tsv"
                if trace.exists():
                    hitch_stacks(trace, frames, result["hitches_8ms"])
            result["worst_client_frame_ms"] = worst_client_frame(path, frames, stage_rows, start, end)
        result["stages"].update(thread_cpu=stats(cpu), cmd_to_submit_off_cpu=stats(off_cpu),
                                slot_wait=stats(slot),
                                acquire_wait=stats(acquire))
    if hidden:
        inputs = [f for f in frames if start <= f[1] < end]
        moves = sum(a[15] != b[15] for a, b in itertools.pairwise(inputs))
        attacks = sum(not a[13] & 1 and b[13] & 1 for a, b in itertools.pairwise(inputs))
        scheduled = sum(action == 100 for _, _, action in events)
        if (not moves or not scheduled or attacks < 0.95 * scheduled
                or scheduled != result["releases"] or not all(stamp for _, stamp, _ in events)
                or len(stages["cmd_to_submit"]) != len(times)
                or "present failure" in log or "lifecycle failure" in log):
            raise ValueError("Incomplete hidden rendering or input replay")
        # The synthetic producer timestamps immediately before SDL_PushEvent.
        # This measures replay scheduling slip, never presentation latency.
        replay_slip = [(stamp + shift - start - offset) / 1e6
                       for offset, stamp, _ in events]
        result["replay_schedule_slip_ms"] = stats(replay_slip)
        worst = result.get("worst_client_frame_ms")
        if worst and "command_to_submit" in worst:
            frame = next(f for f in inputs if f[0] == worst["frame"])
            # Bracket by raw replay stamps, not the engine limiter clock.
            previous = next((f for f in frames if f[0] == frame[0] - 1), None)
            if previous:
                worst["replay_slip_between_stamps"] = stats([
                    slip for (offset, _, _), slip in zip(events, replay_slip)
                    if previous[1] <= start + offset < frame[1]
                ])
        result.update(eligible=False, yaw_changes=moves, attack_edges=attacks,
                      scheduled_attacks=scheduled)
        (path / "summary.json").write_text(json.dumps(result, indent=2))
        return result
    matched_frames = []
    groups = collections.defaultdict(list)
    last = {}
    mixed = seconds == 90 and count > 10000
    for offset, stamp, action in events:
        if action == 101:
            continue
        button = action == 100
        key = "press" if button else "move"
        groups[key].append((offset, stamp, button))
        if mixed and offset >= 52000000000:
            groups["aim_" + key].append((offset, stamp, button))
        if offset - last.get(key, -(10**9)) > 350000000:
            groups["idle_" + key].append((offset, stamp, button))
        last[key] = offset
        if not button and mixed and offset < 50000000000:
            groups[
                ("125", "500", "1000", "irregular", "sparse")[offset // 10000000000]
            ].append((offset, stamp, button))
    # A single cold pipeline miss can disappear from P99 on longer runs.
    # Keep the first scheduled press even when it has no display receipt.
    if groups.get("press"):
        first = groups["press"][0]
        groups["first_press"] = [first]
        stamp = first[1]
        ids = commands[stamp, True]
        if stamp and stamps[stamp] == 1 and len(ids) == 1:
            for before, current in itertools.pairwise(frames):
                if current[0] != ids[0]:
                    continue
                cmd, submit = current[6:8]
                if cmd and submit >= cmd:
                    result["first_press_cmd_to_submit_ms"] = (submit - cmd) / 1e6
                result["first_press_interval_ms"] = (current[1] - before[1]) / 1e6
                break
    for name, rows in groups.items():
        matched = []
        pipeline = []
        after_request = []
        lost = collections.Counter()
        for offset, stamp, button in rows:
            ids = commands[stamp, button]
            if not stamp:
                lost["no_sdl"] += 1
            elif stamps[stamp] != 1 or len(ids) > 1:
                lost["ambiguous"] += 1
            elif not ids:
                lost["no_unique_command"] += 1
            elif ids[0] not in valid:
                lost["no_display"] += 1
            else:
                latency = valid[ids[0]] - stamp - shift
                if latency < 0:
                    raise ValueError("Display before input")
                if samples is not None and name in ("move", "press"):
                    samples[ids[0], name] = latency / 1e6
                # Compare only identical event/frame pairs. The engine clock
                # has a different epoch from uptime, so use the native request.
                frame = ids[0]
                request = shown[frame][1]
                event = stamp + shift
                if name in ("move", "press"):
                    if event > request:
                        raise ValueError("Presentation requested before input")
                    matched_frames.append((frame, name, stamp, event, shown[frame][0],
                                           request, valid[frame], latency))
                if event <= request:
                    after_request.append((valid[frame] - request) / 1e6)
                if frame in completed and event <= request and event <= completed[frame]:
                    done = completed[frame]
                    pipeline.append((latency, request - event, done - request, valid[frame] - done))
                matched.append((offset // 60000000000, latency / 1e6))
        result[name] = dict(
            stats([v for _, v in matched]),
            scheduled=len(rows),
            request_to_display=stats(after_request),
            lost=dict(lost),
            minutes=[
                stats([v for j, v in matched if j == i]).get("p99")
                for i in range(math.ceil(seconds / 60))
            ],
        )
        if pipeline:
            # Attribute the slowest events together. Summing independent
            # P99s can charge a single frame for several unrelated stalls.
            tail = sorted(pipeline, reverse=True)[:math.ceil(len(pipeline) / 100)]
            result[name]["pipeline_ms"] = {
                group: dict(n=len(data), **{
                    key: round(statistics.fmean(col) / 1e6, 4)
                    for key, col in zip(("total", "event_to_request", "request_to_gpu_end",
                                         "gpu_end_to_display"), zip(*data))
                }) for group, data in (("mean", pipeline), ("slowest_percent", tail))
            }
    # Only unique, displayed commands. Do not infer an input timestamp
    # from a later visible frame or re-emit idle/first-press subsets.
    with (path / "input-display.csv").open("w", newline="") as out:
        writer = csv.writer(out)
        writer.writerow(("frame_id", "event", "sdl_ns", "input_uptime_ns", "present_id",
                         "request_uptime_ns", "display_uptime_ns", "latency_ns"))
        writer.writerows(sorted(matched_frames))
    result["eligible"] = not result.get("occluded_frames") and all(
        result[k]["n"] >= 0.95 * result[k]["scheduled"]
        for k in (["aim_move", "aim_press"] if mixed else ["move", "press"])
    )
    (path / "summary.json").write_text(json.dumps(result, indent=2))
    return result
