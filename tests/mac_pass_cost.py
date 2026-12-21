# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Associate sampled encoder completions with full IOReport windows."""

import bisect
import collections
import csv
import itertools
import re
import sys
from pathlib import Path

from mac_results import stats


def costs(path, seconds):
    start = int((path / "events.txt").read_text().split()[0])
    end = start + seconds * 10**9
    with path.with_suffix(".csv").open() as f:
        sensors = list(csv.DictReader(f))
    timestamps = [int(row["ns"]) for row in sensors]
    if any(a >= b for a, b in itertools.pairwise(timestamps)):
        raise ValueError("non-monotonic sensor times")
    data = collections.defaultdict(list)
    log = (path / "client.log").read_text(errors="replace")
    for label, layer, ns, t in re.findall(r"METAL_PASS (\w+) (\d+) (\d+) (\d+)", log):
        i = bisect.bisect_left(timestamps, int(t))
        if (
            not 0 < i < len(timestamps)
            or not start <= timestamps[i - 1] < timestamps[i] <= end
        ):
            continue
        mhz = float(sensors[i]["mhz"])
        if mhz <= 0 or timestamps[i] - timestamps[i - 1] > 1500000000:
            continue
        if label == "bloom":
            label += "_" + layer
        data[("low" if mhz < 600 else "mid" if mhz < 1000 else "high", label)].append(
            int(ns) / 1e6
        )
    if not data:
        raise ValueError("No timed pass samples")
    return {k: stats(v) for k, v in sorted(data.items())}


if __name__ == "__main__":
    for key, row in costs(Path(sys.argv[1]), int(sys.argv[2])).items():
        print(*key, row["n"], row["p50"], row["p95"])
