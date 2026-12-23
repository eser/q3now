# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Join complete isolated Metal submissions to GPU controller intervals."""

import argparse
import csv
import itertools
import math
import re
import statistics
import struct
from pathlib import Path

from mac_results import report, stats


def intervals(rows, start, end, isolated, *, records=False):
    commands = iter(sorted(isolated))
    current = next(commands, None)
    for before, after in itertools.pairwise(rows):
        left, right = int(before["ns"]), int(after["ns"])
        if left >= right:
            raise ValueError("Non-monotonic GPU sensor times")
        if not (start <= left and right <= end and 900000000 <= right - left <= 1500000000):
            continue
        mhz = float(after["mhz"])
        if not math.isfinite(mhz) or mhz <= 0:
            continue
        spans = []
        while current and current[0] < right:
            commit, finish, span = current
            if left <= commit and finish <= right:
                spans.append(current if records else span)
            current = next(commands, None)
        yield after, spans


def capture(path, seconds, *, records=False):
    power = path.with_suffix(".power").read_text()
    if "Battery Power" in power or "AC Power" not in power:
        raise ValueError("AC not verified")
    isolated = []
    result = report(path, seconds, isolated=isolated)
    if "metal_queue_ms" not in result:
        raise ValueError("Rebuild with WIRED_TEST_METAL_QUEUE=1")
    start = int((path / "events.txt").read_text().split()[0])
    with path.with_suffix(".csv").open() as stream:
        windows = list(intervals(csv.DictReader(stream), start, start + seconds * 10**9, isolated, records=records))
    if not windows:
        raise ValueError("No complete GPU sensor intervals")
    return result, isolated, windows


def gpu_stats(spans):
    summary = stats(spans)
    # The shared latency summary counts misses of a different, 6 ms gate.
    summary.pop("over", None)
    summary["under4"] = sum(span < 4 for span in spans)
    return summary


def matched(control, candidate):
    """Pair complete sensor seconds without reuse, nearest active clock first."""
    choices = []
    for i, (a, left) in enumerate(control):
        for j, (b, right) in enumerate(candidate):
            if not left or not right or a["thermal"] != b["thermal"]:
                continue
            lo, hi = sorted((float(a["mhz"]), float(b["mhz"])))
            off = abs(float(a["off"]) - float(b["off"]))
            if hi <= lo * 1.01 and off <= 5:
                choices.append((hi / lo, off, i, j))
    seen_a, seen_b = set(), set()
    for _, _, i, j in sorted(choices):
        if i not in seen_a and j not in seen_b:
            seen_a.add(i)
            seen_b.add(j)
            yield control[i], candidate[j]


def compare(control, candidate, seconds):
    if control.samefile(candidate):
        raise ValueError("Use different captures")
    a, _, left = capture(control, seconds)
    b, _, right = capture(candidate, seconds)

    def profile(result):
        return [line for line in result["meta"] if "profile=" in line or "flags=" in line]

    if not profile(a) or profile(a) != profile(b):
        raise ValueError("Different replay settings")
    pairs = list(matched(left, right))
    if not pairs:
        raise ValueError("No matched isolated windows")
    for path, group in zip((control, candidate), zip(*pairs)):
        spans = [v for _, values in group for v in values]
        mhz = statistics.fmean(float(row["mhz"]) for row, _ in group)
        print(path, len(group), "windows", round(mhz, 2), "MHz", gpu_stats(spans))
    ratios = [statistics.fmean(b) / statistics.fmean(a) for (_, a), (_, b) in pairs]
    print("Median paired change (%)", round(100 * (statistics.median(ratios) - 1), 3))


def quartets(frames, modes):
    """Require four consecutive isolated frames with confirmed A/B/B/A paths."""
    for first in sorted(frames):
        if first % 4:
            continue
        ids = range(first, first + 4)
        if any(i not in frames for i in ids):
            continue
        if [modes.get(i) for i in ids] != [0, 1, 1, 0]:
            continue
        a, b, c, d = (frames[i] for i in ids)
        yield (a, d), (b, c)


def bloom_comparison(path, seconds):
    _, _, windows = capture(path, seconds, records=True)
    index = {}
    for frame, commit, *_ in struct.iter_unpack("<7Q", (path / "metal-commands.bin").read_bytes()):
        if not commit:
            continue
        if commit in index:
            raise ValueError("Ambiguous Metal commit timestamp")
        index[commit] = frame
    modes = {}
    log = (path / "client.log").read_text(errors="replace")
    for frame, mode in re.findall(r"BLOOM_ABBA (\d+) ([01])", log):
        key = int(frame)
        modes[key] = int(mode) if key not in modes else None
    groups = []
    for row, records in windows:
        pairs = list(quartets({index[t]: span for t, _, span in records}, modes))
        if pairs:
            groups.extend(pairs)
            print(row["mhz"], "MHz", len(pairs), "groups",
                  *(round(statistics.fmean(itertools.chain.from_iterable(arm)), 4)
                    for arm in zip(*pairs)))
    if not groups:
        raise ValueError("No verified bloom groups")
    for arm in zip(*groups):
        print(gpu_stats(list(itertools.chain.from_iterable(arm))))
    print("Median paired change (%)",
          round(100 * (statistics.median(sum(b) / sum(a) for a, b in groups) - 1), 3))


def controller_groups(windows):
    """Classify only intervals with a majority of ticks in a named state."""
    groups = {}
    for row, spans in windows:
        if not spans:
            continue
        keys = ("fast_die", "slow_cltm", "discrete", "ppm_full")
        if any(row.get(k) in (None, "") for k in keys):
            continue
        fast, slow, discrete, ppm = (float(row[k]) for k in keys)
        if not all(0 <= v <= 100 for v in (fast, slow, discrete, ppm)):
            raise ValueError("Invalid GPU controller residency")
        # FAST_DIE belongs to PWRCTRL. The other two come from PZRSDNCY.
        # Their clocks differ, so don't add the percentages together.
        active = [k for k, v in zip(keys, (fast, slow, discrete)) if v > 50]
        label = "mixed" if max(fast, slow, discrete) else "none"
        if len(active) == 1:
            label = active[0]
        groups.setdefault(label, []).append((row, spans))
    return groups


def describe(path, seconds):
    result, isolated, windows = capture(path, seconds)
    print(path, result["fps"], "FPS", gpu_stats([span for _, _, span in isolated]))
    print("MHz   PWR_ZONE%  CLTM%  off%  boost_P10%  isolated  mean_ms  p99_ms  under4")
    for row, spans in windows:
        s = stats(spans)
        print(*(row.get(k, "-") for k in ("mhz", "zone", "cltm", "off", "boost_p10")),
              len(spans), s.get("mean", "-"), s.get("p99", "-"), sum(x < 4 for x in spans))
    for label, group in controller_groups(windows).items():
        mhz = statistics.fmean(float(r["mhz"]) for r, _ in group)
        minimum = min(float(r["ppm_full"]) for r, _ in group)
        print(label, len(group), "windows", round(mhz, 2), "MHz", minimum, "min_PPM_full%",
              gpu_stats([v for _, spans in group for v in spans]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("seconds", type=int)
    parser.add_argument("folders", nargs="+", type=Path)
    options = parser.add_mutually_exclusive_group()
    options.add_argument("--compare", action="store_true")
    options.add_argument("--bloom-abba", action="store_true")
    args = parser.parse_args()
    if args.compare:
        if len(args.folders) != 2:
            parser.error("--compare requires control and candidate folders")
        compare(*args.folders, args.seconds)
    else:
        for folder in args.folders:
            (bloom_comparison if args.bloom_abba else describe)(folder, args.seconds)
