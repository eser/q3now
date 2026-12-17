# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""python3 tests/render_profile.py RUN_DIR [--baseline SAME_HOST_RUN_DIR]"""
import argparse
import json
import math
import re
import statistics
from pathlib import Path

from lib.frame_interval_evidence import exact_frame_intervals

LIMITS = {"mean_ms": 1, "p95_ms": 2, "p99_ms": 3}


def metrics(samples):
    samples = list(samples)
    ordered = sorted(samples)
    if len(ordered) < 100:
        raise ValueError("Need at least 100 intervals")
    mean = statistics.mean(ordered)
    result = {"fps": 1e9 / mean, "mean_ms": mean / 1e6, "max_ms": ordered[-1] / 1e6}
    # A fast/slow pair can have a good mean even when every frame stutters.
    result["median_step_ms"] = statistics.median(
        abs(b - a) for a, b in zip(samples, samples[1:])) / 1e6
    for p in (50, 95, 99):
        result[f"p{p}_ms"] = ordered[math.ceil(len(ordered) * p / 100) - 1] / 1e6
    return result


def verify_sweep(label, text):
    if not label.startswith(("moving", "refill")):
        return
    start, end = "START_BENCH", "END_BENCH"
    if text.count(start) != 1 or text.count(end) != 1 or text.index(start) >= text.index(end):
        raise ValueError(f"Missing benchmark window for {label}")
    window = text.split(start)[1].split(end)[0]
    if label.startswith("refill"):
        completed = re.findall(r'gpu-pass v1: pass=irradiance work=(?:shade|strip|remix) scope=compute_copy ', window)
        if len(completed) != 5 * 9:
            raise ValueError(f'Expected five complete nine-page fills in {label}, got {len(completed)} pages')
    else:
        budget = int(label.split("_")[0].removeprefix("moving"))
        observed = set(re.findall(r'shadow-work backend=\w+ faces=(\d+) hits=(\d+)', window))
        if observed != {(str(6 * budget), "0")}:
            raise ValueError(f'Unexpected moving shadow work in {label}: {observed}')


def shadow_trial(label, text, mean_ms):
    window = text.split("START_BENCH", 1)[1].split("END_BENCH", 1)[0]
    gpu = [int(ns) / 1e6 for ns in re.findall(
        r"gpu-pass v1: pass=shadow work=depth scope=\w+ valid=1 ns=(\d+)", window)
           if int(ns) > 0]
    draws = [int(n) for n in re.findall(r"shadow-work .*? draws=(\d+)", window)]
    return dict(run=label, mean_ms=mean_ms,
                shadow_ms=statistics.median(gpu) if gpu else None,
                draws=statistics.median(draws) if draws else None)


def paired_shadow_report(directory):
    rows = []
    summary = report(directory, shadow_trials=rows)
    if len(rows) != 4:
        raise ValueError("Expected four trials per arm")
    times = [row["mean_ms"] for row in rows]
    costs = [row["shadow_ms"] for row in rows]
    return summary, dict(runs=rows, spread_pct=100*(max(times)/min(times)-1),
                         shadow_ms=statistics.median(costs) if all(costs) else None)


def report(directory, *, shadow_trials=None):
    runs = {}
    for path in sorted(directory.glob("*/webgpu/timestamps.json")):
        timing = json.loads(path.read_text())
        intervals = timing["intervalsMs"]
        if len(intervals) != len(timing["gpuNs"]) - 1 or any(
                not math.isfinite(v) or v <= 0 for v in intervals):
            raise ValueError(f"Invalid WebGPU intervals in {path}")
        case = re.sub(r"\d+$", "", path.parent.parent.name)
        runs.setdefault(f"WebGPU/{case}", []).append(metrics([v * 1e6 for v in intervals]))
    logs = sorted(directory.glob("*_run*.log"))
    if logs:
        cases = [f"lights{k}_run{i}" for i, k in enumerate((1, 2, 4, 4, 2, 1))]
        cache = [f"cache{k}_run{i}" for i, k in enumerate((0, 1, 1, 0))]
        moving = {s.replace("lights", "moving") for s in cases}
        pairs = [{f"moving2_run{i}" for i in indices} for indices in ((0, 3, 5, 6), (1, 2, 4, 7))]
        if {log.stem for log in logs} not in (set(cases), set(cache), moving, *pairs, {"refill_run0", "refill_run1"}):
            raise ValueError("Use one complete sweep per directory")
    for log in logs:
        text = log.read_text(errors="replace")
        verify_sweep(log.stem, text)
        lines = [line.split("] ", 1)[-1].strip() for line in text.splitlines()]
        samples = exact_frame_intervals(lines)
        if len(samples) != 649 or text.count("END_BENCH") != 1:
            raise ValueError(f"Incomplete sweep in {log}")
        apis = set(re.findall(r"Initializing (\w+) display", text))
        if len(apis) != 1:
            raise ValueError(f"Missing or ambiguous renderer in {log}")
        case = apis.pop() + "/" + log.stem.split("_run")[0]
        row = metrics(samples)
        runs.setdefault(case, []).append(row)
        if shadow_trials is not None and log.stem.startswith("moving2_run"):
            shadow_trials.append(shadow_trial(log.stem, text, row["mean_ms"]))
    if not runs or any(len(rows) < 2 for rows in runs.values()):
        raise ValueError("Need repeated runs per case")
    return {case: {key: statistics.median(r[key] for r in rows) for key in rows[0]}
            for case, rows in runs.items()}


def page_costs(directory):
    """Keep initial shading separate from changes of the baked/runtime mix."""
    phases = {}
    for path in sorted(directory.glob("refill_run*.log")):
        text = path.read_text(errors="replace")
        verify_sweep(path.stem, text)
        cold, timed = text.split("START_BENCH")
        for phase, window in (("initial", cold), ("mix", timed.split("END_BENCH")[0])):
            jobs = re.findall(r"gpu-pass v1: pass=irradiance work=(shade|strip|remix) "
                              r"scope=(compute|compute_copy) valid=(\d) ns=(\d+)", window)
            pages = sum(scope == "compute_copy" for _, scope, _, _ in jobs)
            if pages != (9 if phase == "initial" else 45):
                raise ValueError(f"Incomplete {phase} pages in {path}")
            valid = all(ok == "1" and int(ns) > 0 for _, _, ok, ns in jobs)
            cost = sum(int(ns) for _, _, _, ns in jobs) / pages / 1e6 if valid else None
            phases.setdefault(phase, []).append(dict(pages=pages, dispatches=len(jobs),
                remixes=sum(work == "remix" for work, *_ in jobs), gpu_ms_per_page=cost))
    return phases


def gpu_passes(directory):
    samples = {}
    missing = {}
    for log in [*directory.glob("*_run*.log"), *directory.glob("*/webgpu/log")]:
        for name, work, scope, valid, ns in re.findall(
                r"gpu-pass v1: pass=(\w+) work=(\w+) scope=(\w+) valid=(\d) ns=(\d+)",
                log.read_text(errors="replace")):
            key = f"{name}/{work}/{scope}"
            values = samples.setdefault(key, [])
            if valid == "1" and int(ns) > 0:
                values.append(int(ns) / 1e6)
            else:
                missing[key] = missing.get(key, 0) + 1
    return {k: {"samples": len(v), "unavailable": missing.get(k, 0),
                "median_ms": statistics.median(v) if v else None} for k, v in samples.items()}


def regressions(base, candidate):
    if set(base) != set(candidate) or not base:
        raise ValueError("Mismatched scenarios")
    return [f"{case} {key} +{100*(candidate[case][key]/base[case][key]-1):.2f}%"
            for case in base for key, pct in LIMITS.items()
            if candidate[case][key] > base[case][key] * (1 + pct / 100)]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("run", type=Path)
    parser.add_argument("--baseline", type=Path)
    args = parser.parse_args()
    current = report(args.run)
    print(json.dumps({"frames": current, "gpu": gpu_passes(args.run), "pages": page_costs(args.run)}, indent=2))
    if args.baseline:
        failures = regressions(report(args.baseline), current)
        if failures:
            raise SystemExit("\n".join(failures))
