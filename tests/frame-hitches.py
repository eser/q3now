#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Reprocess one existing trial, including older TASK-280 Windows captures."""
import argparse
import json
from pathlib import Path

from lib.frame_hitches import summarize_hitches, attach_scheduler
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
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('log', type=Path)
    print(json.dumps(report(parser.parse_args().log), indent=2))
