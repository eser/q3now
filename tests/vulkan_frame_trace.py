# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Join MoltenVK frame queries, slot reuse and presentation IDs on macOS."""
import math
import re
import statistics
import struct
import sys
from pathlib import Path


def summarize(profile, log, samples, label):
    # Engine time includes sleep. Only subtract engine timestamps from one
    # another. Metal queries and GOOGLE_display_timing use uptime here.
    end = {int(i): int(t) for i, t in re.findall(
        r"frame=(\d+) limiter_ns=\d+ .*?end_ns=(\d+)", samples)}
    gpu = {}
    for key, start, finish, scale, submit in re.findall(
            r"VKTICKS (\d+) (\d+) (\d+) ([\d.]+) (\d+)", log):
        if int(submit) and int(start) < int(finish):
            gpu[int(key)] = (round(int(start)*float(scale)), round(int(finish)*float(scale)), int(submit))
    shown = {key: (request, actual) for key, serial, request, actual in
             struct.iter_unpack("=4Q", (profile / "shown.bin").read_bytes())
             if serial and 0 < actual-request <= 100_000_000}
    rows = []
    for match in re.findall(r"VKWAIT (\d+) (\d+) (\d+) (\d+)", log):
        origin, frame, begin, ready = map(int, match)
        if frame not in end or frame-1 not in end or origin not in shown or origin not in gpu or origin-1 not in gpu:
            continue
        request, actual = shown[origin]
        start, finish, submit = gpu[origin]
        # A slot may already be idle when recycled. Only count time from
        # completion to CPU return while the caller was actually waiting.
        if finish > ready+100_000 or start < submit-100_000 or abs(start-request) > 100_000_000:
            raise ValueError("Incompatible GPU clock or stale frame ID")
        rows.append((end[frame]-end[frame-1], ready-begin, start-submit,
                     max(0, start-max(submit, gpu[origin-1][1])), finish-start, max(0, ready-max(begin, finish)), actual-finish))
    if len(rows) < len(end)//2 or not rows:
        raise ValueError(f"Insufficient joined frames ({len(rows)} of {len(end)})")
    tail = sorted(rows, reverse=True)[:math.ceil(len(rows)/100)]
    print(label, len(rows), "matched, slowest 1% mean ms",
          "(interval, wait, submit-to-start, gap after prior query, GPU span, wake, GPU-to-display)",
          *[round(statistics.mean(col)/1e6, 3) for col in zip(*tail)])
    # Never measure through unsampled intervals or across a mode switch.
    gaps = []
    elapsed = 0
    count = 0
    receipts = []
    for i in sorted(end):
        if i-1 not in end:
            receipts = []
        if i in shown:
            receipts.append(shown[i][1])
            count += 1
        if i+1 not in end and receipts:
            receipts.sort()
            elapsed += receipts[-1]-receipts[0]
            gaps.extend(b-a for a, b in zip(receipts, receipts[1:]) if b-a >= 1_000_000)
    if not gaps:
        raise ValueError("No distinct display timestamps")
    print(label, count, "receipts, gaps >=1 ms", len(gaps),
          "groups/s", round(len(gaps)*1e9/elapsed, 2),
          "P99 gap ms", sorted(gaps)[math.ceil(.99*len(gaps))-1]/1e6)


if __name__ == "__main__":
    for path in sys.argv[1:]:
        profile = Path(path)
        log = (profile / "stdout").read_text()
        blocks = re.split(r"probe-mode=(-?\d+)\s*\n", log)
        if len(blocks) == 1:
            summarize(profile, log, log, profile.name)
        else:
            for mode in ("0", "-1"):
                samples = "\n".join(b for m, b in zip(blocks[1::2], blocks[2::2]) if m == mode)
                summarize(profile, log, samples, "r_presentHz=" + mode)
