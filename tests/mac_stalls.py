# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Diagnose limiter intervals. CPU and waits overlap wall time."""

import struct
import sys
from pathlib import Path

from mac_results import stats


def rows(path, seconds):
    start = int((path / "events.txt").read_text().split()[0])
    gpu = path / "gpu.bin"
    spans = dict(struct.iter_unpack("<2Q", gpu.read_bytes())) if gpu.exists() else {}
    frames = struct.iter_unpack("<16Q", (path / "frames.bin").read_bytes())
    stages = struct.iter_unpack("<7Q", (path / "stages.bin").read_bytes())
    prev = prior = None
    for f, stage in zip(frames, stages, strict=True):
        if f[0] != stage[0]:
            raise ValueError("Mismatched frames")
        if prev and start <= prev[1] and f[1] < start + seconds * 10**9:
            i, s, e, a, b, _r, cpu = prior
            yield {
                "id": i,
                "sec": (prev[1] - start) / 1e9,
                "frame": (f[10] - prev[10]) / 1e6,
                "cmd": (prev[7] - prev[6]) / 1e6,
                "cpu": cpu / 1e6,
                "slot": (e - s) / 1e6 if s and e >= s else None,
                "acquire": (b - a) / 1e6 if a and b >= a else None,
                "gpu": spans[i] / 1e6 if i in spans else None,
            }
        prev, prior = f, stage


if __name__ == "__main__":
    for name in sys.argv[2:]:
        samples = list(rows(Path(name), int(sys.argv[1])))
        print(name)
        for key in ("frame", "cmd", "cpu", "slot", "acquire", "gpu"):
            print(key, stats([x[key] for x in samples if x[key] is not None]))
        for x in sorted(samples, key=lambda x: -x["frame"])[:3]:
            print(x)
