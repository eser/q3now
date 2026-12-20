# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Compare focused Metal probe logs with sibling IOReport CSV files."""

import argparse
import bisect
import csv
import json
import math
from pathlib import Path
import re
import statistics

from lib.frame_interval_evidence import exact_frame_intervals


def thermal_band(row):
    """Experiment thresholds for the M4 Max PMU die sensor, in Celsius."""
    try:
        temp, state = float(row["temp"]), int(row["thermal"])
    except (KeyError, TypeError, ValueError):
        return None
    if not math.isfinite(temp) or temp <= 0 or state not in range(4):
        return None
    if state >= 1 or temp >= 68:
        return "hot"
    if temp <= 65:
        return "cold"
    return None


def frame_records(text):
    """Use only requests from the measured frames, including deferred dumps."""
    run, tail = text.split("START_BENCH", 1)[1].split("END_BENCH", 1)
    if "PROBE_FRAMES_BEGIN" not in tail:
        return run
    if ("PROBER " in run or "PROBEMISS " in run or tail.count("PROBE_FRAMES_BEGIN") != 1
            or tail.count("PROBE_FRAMES_END") != 1):
        raise ValueError("ambiguous presentation buffer")
    dump = tail.split("PROBE_FRAMES_BEGIN")[1].split("PROBE_FRAMES_END")[0]
    if not dump.startswith(" 4000\n") or dump.count("PROBER ") + dump.count("PROBEMISS ") != 4000:
        raise ValueError("incomplete presentation buffer")
    return dump


def input_times(text):
    """Read inline legacy samples or a single deferred dump after timing."""
    run, tail = text.split("START_BENCH")[1].split("END_BENCH", 1)
    if "PROBEI_COUNT_ERROR" in tail:
        raise ValueError("incomplete input buffer")
    if "PROBE_INPUT_BEGIN" in tail:
        if ("PROBEI " in run or tail.count("PROBE_INPUT_BEGIN") != 1
                or tail.count("PROBE_INPUT_END") != 1):
            raise ValueError("ambiguous input buffer")
        run = tail.split("PROBE_INPUT_BEGIN")[1].split("PROBE_INPUT_END")[0]
    return [int(t) for t in re.findall(r"PROBEI (\d+) ", run)]


def trial(path, extent, thermal=None):
    """Read a 4000-frame trial and its complete sensor intervals."""
    text = path.read_text(errors="replace")
    before, run = text.split("START_BENCH")
    run, _ = run.split("END_BENCH")
    ui = re.findall(r" ui=(\d+x\d+)", before)
    if ui[-1:] != [extent] or "client-ui-resolution" in run:
        raise ValueError(f"{path}: UI extent changed")
    sizes = re.findall(r"PROBESIZE (\d+x\d+)", before)
    focus = re.findall(r"frame window context v1: bucket=\d+ count=(\d+) focused=(\d+) minimized=(\d+) automated=(\d+)", text)
    if (sizes[-1:] != [extent] or "PROBESIZE" in run or "present failure" in run
            or not focus or any(n != f or m != '0' or a != '0' for n, f, m, a in focus)):
        raise ValueError(f"{path}: invalid drawable or focus")
    intervals = exact_frame_intervals([line.split("] ", 1)[-1].strip() for line in text.splitlines()])
    inputs = input_times(text)
    if any(a >= b for a, b in zip(inputs, inputs[1:])):
        raise ValueError(f"{path}: invalid input timestamps")
    if not (len(intervals) + 1 == len(inputs) == sum(int(row[0]) for row in focus) == 4000):
        raise ValueError(f"{path}: incomplete trial")
    displayed = {int(k): int(t) for k, t in re.findall(r"PROBED (\d+) (\d+)", text)}
    run = frame_records(text)
    requests = [(int(t), int(k)) for k, t in re.findall(r"PROBER (\d+) (\d+)", run)]
    requests.extend((int(t), None) for t in re.findall(r"PROBEMISS (\d+)", run))
    # Keep the last frame for each distinct display timestamp.
    visible = {}
    if len(requests) != len(inputs):
        raise ValueError(f"{path}: incomplete requests")
    for i, (request, serial) in enumerate(sorted(requests, key=lambda r: r[0])):
        if bisect.bisect_right(inputs, request) != i + 1:
            raise ValueError(f"{path}: ambiguous frame {i}")
        shown = displayed.get(serial, 0)
        if shown:
            if shown < request:
                raise ValueError(f"{path}: non-monotonic display")
            visible[shown] = i
    latencies = {i: t - inputs[i] for t, i in visible.items()}
    # A superseded sample can still affect the next visible command.
    # Do not count the uncovered tail after the last presentation.
    covered = []
    presentation = {}
    previous = None
    for shown, i in sorted(visible.items()):
        if i < len(covered):
            raise ValueError(f"{path}: out-of-order presentation")
        if previous is not None:
            presentation[i] = shown - previous
        previous = shown
        covered.extend(shown - inputs[j] for j in range(len(covered), i + 1))
    with path.with_suffix(".csv").open() as f:
        rows = list(csv.DictReader(f))
    # Interval j ends at frame j + 1. Keep the corresponding input
    # sample in the same frequency bin as its frame endpoint.
    windows = []
    for left, right in zip(rows, rows[1:]):
        # Reject transition intervals, including the two-degree gap.
        if thermal and (thermal_band(left) != thermal or thermal_band(right) != thermal):
            continue
        start, end = (bisect.bisect_left(inputs, int(r["ns"])) for r in (left, right))
        mhz = float(right["mhz"])
        if (0 < start < end <= len(intervals) and math.isfinite(mhz) and mhz > 0
                and 0 < int(right["ns"]) - int(left["ns"]) <= 1500000000):
            windows.append((mhz, intervals[start - 1:end - 1],
                            [latencies[j] for j in range(start, end) if j in latencies],
                            float(right.get("cpu") or "nan"), covered[start:end],
                            [presentation[j] for j in range(start, end) if j in presentation],
                            float(right.get("gpuW") or "nan"), int(right["ns"]) - int(left["ns"])))
    return (None, intervals, list(latencies.values()), None, covered, list(presentation.values())), windows


def match(groups):
    # Each sensor interval may participate in one tuple only.
    pools = [sorted(g, key=lambda row: row[0], reverse=True) for g in groups]
    result = [[] for _ in pools]
    while all(pools):
        low = min(pools, key=lambda p: p[-1][0])
        if low[-1][0] < .97 * max(p[-1][0] for p in pools):
            low.pop()
            continue
        for pool, selected in zip(pools, result):
            selected.append(pool.pop())
    return result


def similar_load(matched):
    """Sensitivity check on the existing pairs, without reassignment."""
    result = [[] for _ in matched]
    for rows in zip(*matched):
        loads = [row[3] for row in rows]
        if all(0 <= x <= 100 for x in loads) and max(loads) - min(loads) <= 10:
            for selected, row in zip(result, rows):
                selected.append(row)
    return result


def metrics(windows):
    if not windows:
        return None
    frames = sorted(t for row in windows for t in row[1])
    latency = [t for row in windows for t in row[2]]
    covered = [t for row in windows if len(row) > 4 for t in row[4]]
    presentation = [t for row in windows if len(row) > 5 for t in row[5]]
    # IOReport power is device-wide and averaged over sensor time. Do not
    # silently mix a partial energy trace with the entire frame count.
    watts = millijoules = None
    if all(len(r) >= 8 and math.isfinite(r[6]) and r[6] >= 0 and r[7] > 0 for r in windows):
        energy = sum(r[6] * r[7] for r in windows)
        watts = energy / sum(r[7] for r in windows)
        millijoules = energy / (1e6 * len(frames))
    return dict(gpu_w=watts, gpu_mj_per_frame=millijoules,
                windows=len(windows), frames=len(frames), shown=len(latency),
                mhz=statistics.mean(w[0] for w in windows) if windows[0][0] else None,
                fps=1e9 / statistics.mean(frames),
                ms=[frames[math.ceil(q * len(frames)) - 1] / 1e6 for q in (.95, .99, .999)],
                input_ms=statistics.mean(latency) / 1e6 if latency else None,
                present_fps=1e9 / statistics.mean(presentation) if presentation else None,
                present_p99_ms=(sorted(presentation)[math.ceil(.99 * len(presentation)) - 1] / 1e6
                                if presentation else None),
                covered=len(covered),
                next_shown_ms=statistics.mean(covered) / 1e6 if covered else None,
                below_6_pct=100 * sum(t < 6000000 for t in latency) / len(latency) if latency else None)


def drift(windows):
    """Keep contiguous time order before frequency matching or thermal filtering."""
    if not windows:
        return None
    count = max(1, len(windows) // 4)
    return dict(first=metrics(windows[:count]), last=metrics(windows[-count:]),
                overall=metrics(windows))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("extent", choices=("2560x1440", "3600x2260"))
    parser.add_argument("logs", type=Path, nargs="+", metavar="LOG")
    order = parser.add_mutually_exclusive_group()
    order.add_argument("--factorial", action="store_true",
                       help="use ABCDDCBA, A both enabled, B neither, C resolve only, D admission only")
    order.add_argument("--both-modes", action="store_true",
                        help="supply a window ABBA then a fullscreen ABBA per round")
    parser.add_argument("--drift", action="store_true",
                        help="include unfiltered first/last sensor quartiles in trial order")
    parser.add_argument("--thermal", choices=("cold", "hot"),
                        help="filter sensor intervals before pairing, retaining whole trials in pooled")
    args = parser.parse_args()
    count = 8 if args.both_modes or args.factorial else 4
    if len(args.logs) % count or len({p.resolve() for p in args.logs}) != len(args.logs):
        parser.error(f"supply distinct sets in groups of {count} logs")
    pairs = [(0, 3), (1, 2)]
    labels = ["A", "B"]
    if args.both_modes:
        pairs.extend([(4, 7), (5, 6)])
        labels = ["window_A", "window_B", "fullscreen_A", "fullscreen_B"]
    if args.factorial:
        pairs = [(i, 7-i) for i in range(4)]
        labels = ["both", "neither", "resolve", "admission"]
    groups = [[trial(args.logs[i + j], args.extent, args.thermal)
               for i in range(0, len(args.logs), count) for j in pair] for pair in pairs]
    pooled = [metrics([full for full, _ in group]) for group in groups]
    matched = match([[row for _, samples in group for row in samples] for group in groups])
    extra = {}
    if args.drift:
        extra["drift"] = [drift(trial(p, args.extent)[1]) for p in args.logs]
    print(json.dumps(dict(extent=args.extent, thermal=args.thermal, logs=[p.name for p in args.logs], **extra,
                          pooled=dict(zip(labels, pooled)),
                          matched=dict(zip(labels, map(metrics, matched))),
                          similar_cpu=dict(zip(labels, map(metrics, similar_load(matched))))), indent=2))
