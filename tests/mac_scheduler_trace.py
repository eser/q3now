# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Summarize one xctrace thread-state XML export for a Wired probe."""
import collections
import json
import sys
import xml.etree.ElementTree as ET


def scheduler_summary(path, pid):
    refs = {}
    states = {}
    root = None
    columns = []
    for event, element in ET.iterparse(path, events=("start", "end")):
        if event == "start":
            if element.tag == "node":
                root = element
            continue
        if element.tag == "col":
            columns.append(element.findtext("mnemonic"))
        if "id" in element.attrib and element.tag in {
            "start-time", "thread", "thread-state", "duration", "sched-priority"
        }:
            refs[element.get("id")] = (element.get("fmt") if element.tag == "thread"
                                        else element.text)
        if element.tag != "row":
            continue
        row = dict(zip(columns, (refs.get(x.get("ref", x.get("id"))) for x in element)))
        root.remove(element)
        name = row.get("thread") or ""
        # Exclude the open interval at attach and the trace startup transient.
        if not (name.startswith("Main Thread ") and name.endswith(f"pid: {pid})")
                and int(row["start"]) >= 500_000_000 and row["duration"]):
            continue
        state = states.setdefault(row["state"], dict(priorities=collections.Counter(), max_ms=-1))
        state["priorities"][row["priority"] or "unknown"] += 1
        duration = int(row["duration"]) / 1e6
        if duration > state["max_ms"]:
            state.update(max_ms=duration, start_ms=int(row["start"]) / 1e6)
            if row["state"] == "Preempted":
                state["switched_to"] = row.get("preempted-by-thread")
    if not states:
        raise ValueError("No main thread intervals for this PID")
    return states


if __name__ == "__main__":
    print(json.dumps(scheduler_summary(sys.argv[1], int(sys.argv[2])), indent=2))
