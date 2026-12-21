# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Join endpoint intervals to nearby presents without assuming one present per frame."""
from bisect import bisect_left
import re


def summarize_hitches(text, samples):
    rows = {}
    for match in re.finditer(r'hitch v1: ((?:\w+=-?\d+ *)+)', text):
        row = {k: int(v) for k, v in re.findall(r'(\w+)=(-?\d+)', match[1])}
        index = row.pop('interval')
        if index <= len(samples):
            if index <= 0 or samples[index - 1] // 1000 != row['end']:
                raise ValueError('Hitch timestamp disagrees with interval')
            rows[index] = row
    costs = {}
    for name, n, total, maximum in re.findall(
            r'stage cost v1: stage=(\w+) n=(\d+) total_ns=(\d+) max_ns=(\d+)', text):
        if int(n):
            costs[name] = dict(count=int(n), mean_ms=int(total)/int(n)/1e6, max_ms=int(maximum)/1e6)
    thresholds = {str(t): 0 for t in (8, 16, 32)}
    evidence = re.search(r'hitch counts v1: ge8=\d+ ge16=\d+ ge32=\d+ overflow=(\d+)', text)
    elapsed, events = 0, []
    for index, duration in enumerate(samples, 1):
        if duration >= 8_000_000:
            for t in thresholds:
                thresholds[t] += int(duration >= int(t) * 1_000_000)
            events.append(dict(interval=index, start_ns=elapsed, duration_ns=duration))
        elapsed += duration
    # Retain the slowest incidents even on machines running below 125 FPS.
    events.sort(key=lambda event: -event['duration_ns'])
    return dict(counts_ge_ms=thresholds, slowest=events[:32], stages_us=rows, full_trace_costs=costs,
                stage_rows_overflow=int(evidence[1]) if evidence else None)


def attach_presents(hitches, start, hz, requests, delays, gpu):
    for event in hitches['slowest']:
        first = start + round(event['start_ns'] * hz / 1e9)
        last = first + round(event['duration_ns'] * hz / 1e9)
        event.update(qpc_start=first, qpc_end=last)
        lo = max(0, bisect_left(requests, first) - 2)
        hi = min(len(requests), bisect_left(requests, last) + 2)
        event['nearby_presents'] = [
            dict(qpc=requests[i], gap_ms=(requests[i]-requests[i-1])*1000/hz if i else None,
                 display_ms=delays[i], gpu_complete_ms=gpu[i],
                 after_gpu_ms=delays[i]-gpu[i] if gpu[i] is not None else None)
            for i in range(lo, hi)]


def attach_scheduler(hitches, path, hz):
    """Intersect observed switch-out/in spans with each incident. Unknown stays null."""
    import csv
    from bisect import bisect_right
    with path.open(newline='') as f:
        events = sorted((int(r['qpc']), r['event']) for r in csv.DictReader(f))
    completed = [tick for tick, kind in events if kind == 'present_complete']
    events = [(tick, kind) for tick, kind in events if kind != 'present_complete']
    if not any(kind == 'in' for _, kind in events):
        raise ValueError('No thread scheduling evidence')
    spans = []
    left = ready = None
    for tick, kind in events:
        if kind == 'out':
            left, ready = tick, None
        elif kind == 'ready' and left is not None and ready is None:
            ready = tick
        elif kind == 'in' and left is not None:
            spans.append((left, ready, tick))
            left = ready = None
    for event in hitches['slowest']:
        a, b = event['qpc_start'], event['qpc_end']
        if a < events[0][0] or b > events[-1][0]:
            event['scheduler'] = None
            continue
        off, runnable = 0, None
        longest, gap, interval = 0, None, None
        for left, ready, right in spans:
            overlap = min(b, right) - max(a, left)
            if overlap > 0:
                off += overlap
                # Correlate only the longest deschedule. A nearby packet
                # completion is timing evidence, not proof of a dependency.
                if overlap > longest:
                    longest, gap, interval = overlap, None, None
                    if ready is not None and a <= ready < b:
                        i = bisect_right(completed, ready)
                        if i and completed[i-1] >= max(a, left):
                            gap = (ready - completed[i-1])*1e6/hz
                            if i >= 2:
                                interval = (completed[i-1] - completed[i-2])*1000/hz
                if ready is not None:
                    runnable = (runnable or 0) + max(0, min(b, right) - max(a, ready))
        event['scheduler'] = dict(off_cpu_ms=off*1000/hz,
                                  observed_ready_ms=None if runnable is None else runnable*1000/hz,
                                  **{k: sum(a <= t < b and kind == k for t, kind in events)
                                     for k in ('hard_fault', 'disk_read', 'disk_write')})
        if 'swap_ms' in event:
            event['scheduler']['last_present_complete_to_ready_us'] = gap
            event['scheduler']['present_completion_interval_ms'] = interval


def swap_stalls(text, log):
    """Match each WGL worker to its own optional hitch_etw CSV, independent of PresentMon."""
    workers = {}
    for row in re.finditer(r'opengl swap stall v1: tid=(\d+) start_qpc=(\d+) end_qpc=(\d+) '
                           r'hz=(\d+) join_ticks=(\d+)', text):
        tid, start, end, hz, wait = map(int, row.groups())
        if not tid or not hz or end <= start:
            raise ValueError('Invalid swap timing')
        worker = workers.setdefault(tid, dict(qpc_hz=hz, slowest=[]))
        if worker['qpc_hz'] != hz:
            raise ValueError('Inconsistent swap clock')
        worker['slowest'].append(dict(qpc_start=start, qpc_end=end, swap_ms=(end-start)*1000/hz,
                                      join_ms=wait*1000/hz))
    for tid, worker in workers.items():
        rows = worker['slowest']
        worker['count'] = len(rows)
        rows.sort(key=lambda r: -r['swap_ms'])
        del rows[32:]
        csv = log.with_suffix(f'.swap-{tid}.csv')
        if csv.exists():
            attach_scheduler(worker, csv, worker['qpc_hz'])
    return workers
