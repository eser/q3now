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


def report(path, seconds, samples=None):
    lines = (path / "events.txt").read_text().splitlines()
    start, failed, count = map(int, lines[0].split())
    end = start + seconds * 10**9
    events = [tuple(map(int, s.split())) for s in lines[1:]]
    frames = list(struct.iter_unpack("<16Q", (path / "frames.bin").read_bytes()))
    shown = {
        i: (serial, request, t)
        for i, serial, request, t in struct.iter_unpack(
            "<4Q", (path / "shown.bin").read_bytes()
        )
    }
    repeats = collections.Counter(t for _, _, t in shown.values() if t)
    stamps = collections.Counter(stamp for _, stamp, _ in events)
    if (
        failed
        or count != len(events)
        or frames[-1][1] < end
        or not all(f[9] for f in frames)
    ):
        raise ValueError("Interrupted replay or focus loss")
    log = (path / "client.log").read_text(errors="replace")
    flags, cap = path.name.split("-")[-2:]
    expected = f"flags={flags} cap={cap} HUD=1 gun=1"
    if expected not in log or "212 2360 82 -45 0" not in log:
        raise ValueError("Check pacing policy, view and HUD")
    if "pixels=2560x1440" not in log:
        raise ValueError("Check drawable extent")
    valid = {}
    times, offsets = [], []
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
    delta = [(b - a) / 1e6 for a, b in itertools.pairwise(times)]
    if len(times) < 2 or not valid:
        raise ValueError("Missing frame or presentation evidence")
    shift = int(statistics.median(offsets))
    residual = stats([abs(v - shift) for v in offsets])["p99"]
    if residual > 100000 or any(v <= 0 for v in delta):
        raise ValueError("Unstable clocks or non-monotonic client timeline")
    result = {
        "stages": {k: stats(v) for k, v in stages.items()},
        "meta": re.findall(r"TASK280 [^\n]+", log),
        "fps": round(1000 / statistics.fmean(delta), 3),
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
    for name, rows in groups.items():
        matched = []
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
                matched.append((offset // 60000000000, latency / 1e6))
        result[name] = dict(
            stats([v for _, v in matched]),
            scheduled=len(rows),
            lost=dict(lost),
            minutes=[
                stats([v for j, v in matched if j == i]).get("p99")
                for i in range(math.ceil(seconds / 60))
            ],
        )
    result["eligible"] = all(
        result[k]["n"] >= 0.95 * result[k]["scheduled"]
        for k in (["aim_move", "aim_press"] if mixed else ["move", "press"])
    )
    result["releases"] = sum(
        bool(stamp) and action == 101 for _, stamp, action in events
    )
    (path / "summary.json").write_text(json.dumps(result, indent=2))
    return result
