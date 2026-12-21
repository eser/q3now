# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Compare complete sensor windows without splicing frame timelines."""

import csv
import itertools
import statistics
import struct
import sys
from pathlib import Path

from mac_results import report, stats


def windows(path, seconds):
    power = path.with_suffix(".power").read_text()
    if "Battery Power" in power or "AC Power" not in power:
        raise ValueError("AC not verified")
    samples = {}
    result = report(path, seconds, samples)
    if set(result["weapons"]) != {2} or (
        result["profile"] == "foreground"
        and (not result["eligible"] or result["releases"] != result["press"]["scheduled"])
    ):
        raise ValueError("Invalid input coverage")
    start = int((path / "events.txt").read_text().split()[0])
    cpu_time = {}
    if result["profile"] == "background":
        cpu_time = {row[0]: row[6] / 1e6 for row in struct.iter_unpack(
            "<7Q", (path / "stages.bin").read_bytes()
        )}
    frames = iter(
        itertools.pairwise(
            struct.iter_unpack("<16Q", (path / "frames.bin").read_bytes())
        )
    )
    pair = next(frames, None)
    with path.with_suffix(".csv").open() as stream:
        reader = csv.reader(stream)
        if next(reader)[:4] != ["ns", "mhz", "temp", "thermal"]:
            raise ValueError(
                "Expected uptime, frequency, temperature and thermal state"
            )
        for before, after in itertools.pairwise(reader):
            left, right = int(before[0]), int(after[0])
            freq, temp, state = float(after[1]), float(after[2]), int(after[3])
            if (
                left < start
                or right > start + seconds * 10**9
                or not 900000000 <= right - left <= 1500000000
                or freq <= 0
                or temp <= 0
            ):
                continue
            frame, move, press, costs = [], [], [], []
            while pair and pair[1][1] <= right:
                f, g = pair
                pair = next(frames, None)
                if f[1] < left:
                    continue
                if cpu_time:
                    costs.append(cpu_time[f[0]])
                frame.append((g[10] - f[10]) / 1e6)
                for key, dest in [("move", move), ("press", press)]:
                    if (f[0], key) in samples:
                        dest.append(samples[f[0], key])
            if frame:
                yield {
                    "cpu": float(after[4]) if len(after) > 4 else None,
                    "mhz": freq,
                    "temp": temp,
                    "state": state,
                    "minute": (left - start) // 60000000000,
                    "frame": frame,
                    "cpu_ms": costs,
                    "move": move,
                    "press": press,
                }


def match(groups):
    pools = [list(group) for group in groups]
    for anchor in sorted(pools[0], key=lambda x: x["mhz"]):
        row = [anchor]
        for pool in pools[1:]:
            choices = [
                x
                for x in pool
                if x["state"] == anchor["state"]
                and abs(x["temp"] - anchor["temp"]) <= 3
            ]
            if not choices:
                break
            row.append(min(choices, key=lambda x: abs(x["mhz"] - anchor["mhz"])))
        freq = [x["mhz"] for x in row]
        if len(row) == len(groups) and max(freq) <= min(freq) * 1.03:
            for pool, x in zip(pools[1:], row[1:]):
                pool.remove(x)
            yield row


def describe(group):
    d = {
        key: stats([v for x in group for v in x[key]])
        for key in ("frame", "move", "press")
    }
    return dict(
        windows=len(group),
        mhz=round(statistics.mean(x["mhz"] for x in group)),
        temp=round(statistics.mean(x["temp"] for x in group), 1),
        fps=round(1000 / d["frame"]["mean"], 2),
        **d,
    )


if __name__ == "__main__":
    groups = [
        list(windows(Path(p), int(sys.argv[1]))) for p in sys.argv[2:] if p != "--quiet"
    ]
    for g in groups:
        if not g:
            raise ValueError("No complete sensor windows")
        print(describe(g))
        print(
            [
                describe(list(rows))["fps"]
                for _, rows in itertools.groupby(g, key=lambda x: x["minute"])
            ]
        )
    if "--quiet" in sys.argv:
        groups = [
            [x for x in g if x["cpu"] is not None and 0 <= x["cpu"] <= 20]
            for g in groups
        ]
    pairs = list(match(groups))
    if not pairs:
        raise ValueError("No matching windows")
    for g in zip(*pairs):
        print("matched", describe(g))
