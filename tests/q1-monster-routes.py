#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Require E1M1 completion in both nav-trace-gate playthroughs, before and after."""
import argparse
from pathlib import Path
import re


def result(path, order):
    log = path.read_text(errors="replace")
    seed = re.search(r"\+map e1m1\s+seed=(\d+)", log)
    run = re.search(r"REPORT run: order=(\d+) wait=(\d+) frames .*bot-client=(\d+) exit=\(([^)]+)\)", log)
    kills = re.search(r"GATE combat: PASS \(kills=(\d+)", log)
    if not (seed and run and int(run[1]) == order and kills
            and "GATE navval-enforce: PASS" in log and "GATE nav-progress: PASS" in log
            and "GATE completion: PASS (exit-reached=1" in log and "PASS (strong)" in log):
        raise SystemExit(f"{path} lacks a successful E1M1 exit for order={order}")
    print(f"{path} order={order} exit reached, {kills[1]} kills")
    return seed[1], run[2], run[4]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for version in ("before", "after"):
        parser.add_argument(version, type=Path, help="log prefix, followed by -0.log and -1.log")
    args = parser.parse_args()
    for order in (0, 1):
        before, after = (result(Path(f"{prefix}-{order}.log"), order)
                         for prefix in (args.before, args.after))
        if before != after:
            raise SystemExit(f"Different seed, time budget or exit for order={order}")
