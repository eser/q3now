# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Correlate Metal input intervals with the preceding submission and IOReport."""
import argparse
import bisect
import csv
import math
from pathlib import Path
import re
import statistics as st

from metal_abba import frame_records, input_times, trial


def events(path, extent):
    full, _ = trial(path, extent)  # Reject unfocused, resized or incomplete runs.
    text = path.read_text(errors="replace")
    intervals = full[1]
    # Hitch records are sparse, 1-based offsets from the previous frame end.
    # Release includes the regular frame limiter as well as admission polling.
    hitches = {}
    for line in re.findall(r"hitch v1: ([^\n]+)", text):
        fields = {key: int(value) for key, value in re.findall(r"(\w+)=(-?\d+)", line)}
        index = fields.get("interval", 0) - 1
        if not 0 <= index < len(intervals):
            continue
        if "end" not in fields or abs(fields["end"] - intervals[index] / 1000) > 2:
            continue
        if 0 <= fields.get("limiter", -1) <= fields.get("release", -1) <= fields["end"]:
            hitches[index] = {
                "limiter_to_release_ms": (fields["release"] - fields["limiter"]) / 1000,
                "after_release_ms": (fields["end"] - fields["release"]) / 1000,
                "backlog": fields.get("backlog", -1),
            }
            # Only compare markers from this hitch. Absent stages use -1.
            for begin, end, key in (
                ("command", "render", "command_to_render_ms"),
                ("command", "send_end", "command_to_send_ms"),
                ("send_end", "game_time_end", "send_to_game_time_ms"),
                ("game_time_end", "screen", "game_time_to_screen_ms"),
                ("screen", "render", "screen_to_render_ms"),
                ("render", "acquire_begin", "render_to_acquire_ms"),
                ("acquire_begin", "acquire_end", "acquire_ms"),
                ("acquire_end", "submit", "acquire_to_submit_ms"),
            ):
                if fields["release"] <= fields.get(begin, -1) <= fields.get(end, -1) <= fields["end"]:
                    hitches[index][key] = (fields[end] - fields[begin]) / 1000
            cpu = fields.get("pre_render_cpu", -1)
            if cpu >= 0 and "command_to_render_ms" in hitches[index]:
                hitches[index]["pre_render_cpu_ms"] = cpu / 1000
                # Off-CPU time includes waiting and preemption. These
                # markers cannot distinguish scheduler delays from I/O.
                wall = fields["render"] - fields["command"]
                hitches[index]["pre_render_wait_ms"] = max(0, wall - cpu) / 1000
    run = frame_records(text)
    inputs = input_times(text)
    gpu = {int(k): (int(a), int(b)) for k, a, b in re.findall(
        r"PROBEGPU (\d+) (\d+) (\d+)", text)}
    shown = {int(k): int(t) for k, t in re.findall(r"PROBED (\d+) (\d+)", text)}
    requests = {bisect.bisect_right(inputs, int(t))-1: (int(t), int(k))
                for k, t in re.findall(r"PROBER (\d+) (\d+)", run)}
    with path.with_suffix(".csv").open() as source:
        sensors = list(csv.DictReader(source))
    times = [int(row["ns"]) for row in sensors]
    for i, (start, end) in enumerate(zip(inputs, inputs[1:])):
        # GPU and compositor work can overlap subsequent CPU intervals.
        # Never attribute the sum of these durations to the input gap.
        row = {"gap": (end-start)/1e6, "frame_ms": intervals[i]/1e6}
        # Engine frames end after submission. Input gap i spans two samples.
        # Keep the prior GPU work separate from CPU work at the new endpoint.
        row.update(hitches.get(i, {}))
        row["miss"] = int(i not in requests)
        if i + 1 in requests:
            row["endpoint_cpu_ms"] = (requests[i + 1][0] - end) / 1e6
        j = bisect.bisect_left(times, end)
        if 0 < j < len(times) and 0 < times[j]-times[j-1] <= 1500000000:
            for key in ("mhz", "cpu", "gpu", "temp", "thermal"):
                val = float(sensors[j][key])
                if math.isfinite(val) and val >= 0:
                    row[key] = val
        if i in requests:
            request, serial = requests[i]
            row["cpu_ms"] = (request-start)/1e6
            if serial in gpu:
                a, b = gpu[serial]
                if request <= a <= b:
                    row["submit_ms"] = (a-request)/1e6
                    row["gpu_ms"] = (b-a)/1e6
                    if shown.get(serial, 0) >= b:
                        row["post_ms"] = (shown[serial]-b)/1e6
                        row["slack_ms"] = (end-shown[serial])/1e6
        yield row


def describe(label, rows):
    if not rows:
        return
    print(label, len(rows), end=" ")
    for key in ("frame_ms", "limiter_to_release_ms", "after_release_ms", "backlog",
                "command_to_render_ms", "pre_render_cpu_ms", "pre_render_wait_ms",
                "command_to_send_ms", "send_to_game_time_ms", "game_time_to_screen_ms",
                "screen_to_render_ms", "render_to_acquire_ms", "acquire_ms", "acquire_to_submit_ms",
                "gap", "miss", "cpu_ms", "endpoint_cpu_ms", "submit_ms", "gpu_ms", "post_ms", "slack_ms",
                "mhz", "cpu", "gpu", "temp", "thermal"):
        values = [r[key] for r in rows if key in r]
        if values:
            print(f"{key}={st.mean(values):.3f}({len(values)})", end=" ")
    print()


def frame_tail(rows):
    """Return frames at or above the nearest-rank P99.9, including ties."""
    if not rows:
        return []
    limit = sorted(r["frame_ms"] for r in rows)[math.ceil(len(rows)*.999)-1]
    return [r for r in rows if r["frame_ms"] >= limit]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("extent")
    parser.add_argument("logs", type=Path, nargs="+")
    args = parser.parse_args()
    samples = sorted((r for path in args.logs for r in events(path, args.extent)),
                     key=lambda r: r["gap"])
    describe("all", samples)
    describe("frame P99.9 and above", frame_tail(samples))
    describe("slowest input gaps 0.1%", samples[-math.ceil(len(samples)*.001):])
    for state in sorted({r["thermal"] for r in samples if "thermal" in r}):
        describe(f"thermal {state}", [r for r in samples if r.get("thermal")==state])
