# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Account for Metal display receipts and GPU load in focused trials."""
import argparse
import csv
import json
import re
from collections import Counter
from pathlib import Path
from statistics import mean

from metal_abba import frame_records, input_times, trial, thermal_band


def receipts(text):
    run = frame_records(text)
    shown = {int(k): int(t) for k, t in re.findall(r"PROBED (\d+) (\d+)", text)}
    gpu = {int(k): (int(a), int(b)) for k, a, b in re.findall(r"PROBEGPU (\d+) (\d+) (\d+)", text)}
    counts = Counter(unavailable=run.count("PROBEMISS "))
    visible = {}
    for serial in map(int, re.findall(r"PROBER (\d+) ", run)):
        if serial not in shown:
            counts["missing"] += 1
        elif not shown[serial]:
            counts["zero"] += 1
        else:
            if shown[serial] in visible:
                counts["duplicate"] += 1
            visible[shown[serial]] = serial
    counts["unique"] = len(visible)
    spans = []
    for t, serial in visible.items():
        start, end = gpu.get(serial, (0, 0))
        if 0 < start < end <= t:
            spans.append(((end-start)/1e6, (t-end)/1e6))
    return counts, spans


def cadence_120(text):
    """Longest run of 120 Hz receipts, independent of reported sync mode."""
    run = frame_records(text)
    serials = set(re.findall(r"PROBER (\d+) ", run))
    times = sorted({int(t) for k, t in re.findall(r"PROBED (\d+) (\d+)", text)
                    if k in serials and int(t)})
    longest = streak = 0
    for a, b in zip(times, times[1:]):
        streak = streak + 1 if 8_000_000 <= b-a <= 8_667_000 else 0
        longest = max(longest, streak)
    return longest


def report(paths, extent, phase):
    counts, spans, sensors = Counter(), [], []
    cadence = {}
    for path in paths:
        trial(path, extent)
        text = path.read_text(errors="replace")
        cadence[str(path)] = cadence_120(text)
        c, pairs = receipts(text)
        counts.update(c)
        spans.extend(pairs)
        times = input_times(text)
        with path.with_suffix(".csv").open() as f:
            rows = list(csv.DictReader(f))
        for left, right in zip(rows, rows[1:]):
            a, b = int(left["ns"]), int(right["ns"])
            if (int(times[0]) < a < b < int(times[-1]) and b-a <= 1500000000
                    and thermal_band(left) == thermal_band(right) == phase and float(right["mhz"]) > 0):
                sensors.append(right)
    result = {"longest_120hz_intervals": cadence, "all_frames": dict(counts), "timed": len(spans)}
    if spans:
        result["gpu_ms"], result["gpu_end_to_display_ms"] = [mean(col) for col in zip(*spans)]
    for key, busy in (("busy", True), ("other", False)):
        group = [r for r in sensors if (float(r["gpu"]) >= 90) == busy]
        if group:
            result[key] = dict(samples=len(group), **{
                k: mean(float(r[k]) for r in group) for k in ("mhz", "gpu", "temp", "gpuW")})
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("extent")
    parser.add_argument("phase", choices=("cold", "hot"))
    parser.add_argument("paths", type=Path, nargs="+")
    args = parser.parse_args()
    print(json.dumps(report(args.paths, args.extent, args.phase), indent=2))
