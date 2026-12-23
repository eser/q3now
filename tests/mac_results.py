# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Join by SDL stamp and exact submitted client frame. Never fill gaps."""

import collections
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


def metal_queue(path, shown, completed, isolated=None):
    """Partition request-to-end using command intervals, not callback times."""
    rows = {}
    for frame, *times in struct.iter_unpack("<7Q", path.read_bytes()):
        if frame in rows:
            raise ValueError("Duplicate Metal command frame")
        rows[frame] = times

    def spans(times):
        commit, a, b, submit, x, y = times
        if not (0 < commit <= a <= b <= y and commit <= submit <= x <= y):
            return []
        return [(min(a, x), y)] if x <= b else [(a, b), (x, y)]

    values = collections.defaultdict(list)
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
    return {key: stats(v) for key, v in values.items()}


def report(path, seconds, samples=None, *, isolated=None):
    lines = (path / "events.txt").read_text().splitlines()
    start, failed, count = map(int, lines[0].split())
    end = start + seconds * 10**9
    events = [tuple(map(int, s.split())) for s in lines[1:]]
    frames = list(struct.iter_unpack("<16Q", (path / "frames.bin").read_bytes()))
    log = (path / "client.log").read_text(errors="replace")
    hidden = "TASK280 profile=background" in log
    windowed = "TASK280 profile=windowed" in log
    fullscreen = "TASK280 profile=fullscreen" in log
    if sum((hidden, windowed, fullscreen)) > 1:
        raise ValueError("Conflicting window profiles")
    state = 4 if fullscreen else 2 if hidden else 3 if windowed else 1
    if (hidden or windowed) and "TASK280 activation=prohibited" not in log:
        raise ValueError("Missing activation policy evidence")
    shown = {} if hidden else {
        i: (serial, request, t)
        for i, serial, request, t in struct.iter_unpack(
            "<4Q", (path / "shown.bin").read_bytes()
        )
    }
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
    result["releases"] = sum(
        bool(stamp) and action == 101 for _, stamp, action in events
    )
    if completed and "-metal-" in path.name:
        result["metal_completion_ms"] = metal_completion_windows(shown, completed, gpu_end)
        commands_path = path / "metal-commands.bin"
        if commands_path.exists():
            result["metal_queue_ms"] = metal_queue(commands_path, shown, completed, isolated)
    if hidden:
        # Do not infer visibility or latency from callbacks on an unordered window.
        del result["displayed"]
        del result["receipts"]
    stage_path = path / "stages.bin"
    if hidden or stage_path.exists():
        stage_rows = list(struct.iter_unpack("<7Q", stage_path.read_bytes()))
        if len(stage_rows) != len(frames):
            raise ValueError("Missing CPU evidence")
        cpu, slot, acquire = [], [], []
        for f, (index, sb, se, ab, ae, _, cost) in zip(frames, stage_rows):
            # A superseded visible scene has no submit or submit CPU sample.
            if index != f[0] or (not cost and (hidden or f[7])):
                raise ValueError("Mismatched CPU evidence")
            if start <= f[1] < end:
                if cost:
                    cpu.append(cost / 1e6)
                if se >= sb > 0:
                    slot.append((se - sb) / 1e6)
                if ae >= ab > 0:
                    acquire.append((ae - ab) / 1e6)
        result["stages"].update(thread_cpu=stats(cpu), slot_wait=stats(slot),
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
        result.update(eligible=False, yaw_changes=moves, attack_edges=attacks,
                      scheduled_attacks=scheduled)
        (path / "summary.json").write_text(json.dumps(result, indent=2))
        return result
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
    result["eligible"] = all(
        result[k]["n"] >= 0.95 * result[k]["scheduled"]
        for k in (["aim_move", "aim_press"] if mixed else ["move", "press"])
    )
    (path / "summary.json").write_text(json.dumps(result, indent=2))
    return result
