# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Compare sampled Metal encoder durations across two sets of focused probe runs."""
import argparse
import collections
import csv
import json
import math
from pathlib import Path
import re
import statistics

from metal_abba import input_times, match, thermal_band, trial


def windows(path, extent, thermal):
    trial(path, extent)
    text = path.read_text(errors="replace")
    run = text.split("START_BENCH")[1].split("END_BENCH")[0]
    inputs = input_times(text)
    samples = sorted((int(ns), key, int(layer), int(duration) / 1e6)
                     for key, layer, duration, ns in re.findall(
                         r"METAL_PASS (\w+) (\d+) (\d+) (\d+)", run))
    with path.with_suffix(".csv").open() as f:
        sensors = list(csv.DictReader(f))
    index = 0
    for left, right in zip(sensors, sensors[1:]):
        start, end = int(left["ns"]), int(right["ns"])
        mhz = float(right["mhz"])
        if not (inputs[0] < start < end < inputs[-1] and end-start <= 1500000000
                and math.isfinite(mhz) and mhz > 0):
            continue
        if thermal and (thermal_band(left) != thermal or thermal_band(right) != thermal):
            continue
        values = []
        while index < len(samples) and samples[index][0] < end:
            timestamp, key, layer, ms = samples[index]
            index += 1
            if timestamp >= start and ms > 0:
                values.append((key, layer, ms))
        if values:
            yield mhz, values


def summarize(rows):
    if not rows:
        return None
    stages = collections.defaultdict(list)
    for _, samples in rows:
        for key, layer, ms in samples:
            stages[key].append(ms)
            if key == "shadow":
                stages[f"face_{layer}"].append(ms)
            elif key.startswith("shadow_"):
                stages[f"{key}_face_{layer}"].append(ms)
    result = {}
    for key, values in sorted(stages.items()):
        values.sort()
        result[key] = dict(samples=len(values), median_ms=statistics.median(values),
                           p95_ms=values[math.ceil(.95*len(values))-1],
                           p99_ms=values[math.ceil(.99*len(values))-1],
                           p999_ms=values[math.ceil(.999*len(values))-1],
                           max_ms=values[-1])
    return dict(windows=len(rows), mhz=statistics.mean(r[0] for r in rows), stages=result)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("extent")
    parser.add_argument("--window", type=Path, nargs="+", required=True)
    parser.add_argument("--fullscreen", type=Path, nargs="+", required=True)
    parser.add_argument("--thermal", choices=("cold", "hot"))
    args = parser.parse_args()
    paths = args.window + args.fullscreen
    if len({p.resolve() for p in paths}) != len(paths):
        parser.error("each log can only be used once")
    groups = [[row for p in files for row in windows(p, args.extent, args.thermal)]
              for files in (args.window, args.fullscreen)]
    paired = match(groups)
    if not paired[0]:
        parser.error("no matching counter windows")
    print(json.dumps(dict(window=summarize(paired[0]), fullscreen=summarize(paired[1])), indent=2))
