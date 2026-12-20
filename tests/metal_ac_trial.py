# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Reject battery-powered Metal trials, including transitions during the run."""
import subprocess
import time


def ac_power():
    line = subprocess.check_output(["pmset", "-g", "batt"], text=True).splitlines()[0]
    return line.strip() == "Now drawing from 'AC Power'"


def run_on_ac(command, path):
    if not ac_power():
        raise RuntimeError("AC power required")
    with path.open("w") as log:
        watcher = subprocess.Popen(["pmset", "-g", "pslog"], stdout=log, stderr=log)
        try:
            start = time.monotonic()
            subprocess.run(command, check=True, stdout=subprocess.DEVNULL)
            valid = ac_power() and watcher.poll() is None
            log.write(f"\nElapsed {time.monotonic()-start:.3f}s\n")
        finally:
            watcher.terminate()
            watcher.wait()
    events = path.read_text()
    if not valid or "Battery Power" in events or "AC Power" not in events:
        raise RuntimeError(f"unverified AC power in {path}")
