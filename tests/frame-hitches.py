#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Reprocess one existing trial, including older TASK-280 Windows captures.

For Windows OpenGL, capture GPUView-Present while running r_asyncPresent 1
with r_gpuSpeeds 1 and renderer.timing debug. For each tid in the renderer's
"opengl swap stall v1" records, export that worker's QPC events before running
this script, e.g. for run.log and tid 1234:

    hitch_etw.exe 1234 capture.etl > run.swap-1234.csv
    python tests/frame-hitches.py run.log

Use the matching trace from the same run. A missing sidecar leaves scheduler
timings unknown. peak_second counts all logged slow swap starts in the
densest half-open second per worker, including those outside the top 32.
The worker's swap overlaps the main thread's join.
last_present_complete_to_ready_us measures the gap from the last completed
DxgKrnl present packet submitted by the worker during or before the stall
to ReadyThread, counting only completions during the longest deschedule.
present_completion_interval_ms spans the previous two observed worker packet
completions up to that wake. On supported 64-bit GPUView traces,
other_dma_overlap_ms measures the largest overlap with one non-preempted
DMA packet from another process on the same adapter and node as the latest
worker present. Only packets ending in that wait by the matched completion
qualify. Context metadata, DMA events and scheduler coverage are required.
These timings do not measure display latency
or establish causality. Missing evidence stays null.
"""
import argparse
import json
from pathlib import Path

from lib.frame_hitches import summarize_hitches, attach_scheduler, swap_stalls
from lib.frame_interval_evidence import exact_frame_intervals
from lib.presentation_etw import summarize


def report(log):
    text = log.read_text(errors='replace')
    samples = exact_frame_intervals([line.split('] ', 1)[-1].strip() for line in text.splitlines()])
    trial = log.with_suffix('.json')
    data = json.loads(trial.read_text()) if trial.exists() else {}
    samples = samples[:data.get('intervals', len(samples))]
    result = summarize_hitches(text, samples)
    csv = log.with_suffix('.etw.csv')
    if csv.exists():
        if not data.get('etw'):
            raise ValueError('The saved trial JSON must identify the ETW process')
        # Preserve the original input analysis. Here we only add neighbouring
        # present, completion and display times for the selected frame windows.
        etw = summarize(csv, data['etw']['pid'], text, data['seconds'], hitches=result)
        scheduler = log.with_suffix('.scheduler.csv')
        if scheduler.exists():
            attach_scheduler(result, scheduler, etw['qpc_hz'])
    swaps = swap_stalls(text, log)
    if swaps:
        result['swap_workers'] = swaps
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('log', type=Path)
    print(json.dumps(report(parser.parse_args().log), indent=2))
