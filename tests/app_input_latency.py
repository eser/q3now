# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Break down the split surface's event-to-presentation timeline in ms."""
import math
import re
import statistics
import sys
from pathlib import Path


def summarize(path):
    log = Path(path).read_text()
    records = {}
    for kind, fields in re.findall(r"Surface (action|picture|gpu|shown|early) ([\d. ]+)", log):
        stamp, *values = map(float, fields.split())
        record = records.setdefault(stamp, {})
        if kind in record:
            raise ValueError(f"Duplicate {kind} at {stamp}")
        record[kind] = values
    actions = sum("action" in record for record in records.values())
    if not actions:
        raise ValueError("No surface actions found")
    print(path, actions, "actions")
    for group in ("pointer", "pressure", "key"):
        rows = []
        total = 0
        for stamp, record in records.items():
            if "action" not in record:
                continue
            queued, event = record["action"]
            category = "pressure" if "early" in record else "pointer" if event == 1 else "key"
            if group != category:
                continue
            total += 1
            if not all(key in record for key in ("picture", "gpu", "shown")):
                continue
            start, ready, covered = record["picture"]
            begin, acquired, painted, encoded, gpu, done = record["gpu"]
            shown, = record["shown"]
            if not covered or not (stamp <= queued <= start <= ready <= begin <= acquired <=
                                    painted <= encoded <= gpu <= done <= shown):
                raise ValueError(f"Inconsistent action timestamps at {stamp}")
            rows.append([(b-a)*1000 for a, b in (
                (stamp, queued), (queued, start), (start, ready), (ready, begin),
                (begin, acquired), (acquired, painted), (painted, gpu), (gpu, done),
                (done, shown), (queued, done), (stamp, shown))])
        if not total:
            continue
        print(group, len(rows), "shown of", total,
              "event-to-queue wake lua dispatch acquire paint submit GPU display queue-to-GPU-end total")
        if rows:
            print("shown within 6 ms", sum(row[-1] <= 6 for row in rows), "of", total)
            for label, func in (("median", statistics.median),
                                ("P99", lambda a: sorted(a)[math.ceil(len(a)*.99)-1])):
                print(label, *[round(func(col), 3) for col in zip(*rows)])


if __name__ == "__main__":
    for path in sys.argv[1:]:
        summarize(path)
