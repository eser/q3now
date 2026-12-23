# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Attribute Wired IOSurface handoffs in a Metal System Trace export."""

import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
import subprocess
import xml.etree.ElementTree as ET

from mac_results import stats


def tables(path, name):
    # A multi-table export shares one reference pool and emits only the
    # first schema. Read the other names from this recording's own TOC.
    toc = ET.parse(path / "toc.xml").findall(".//data/table")
    root = ET.parse(path / name)
    ids = {n.get("id"): n for n in root.iter() if n.get("id")}
    for node in root.findall("node"):
        index = int(re.search(r"/table\[(\d+)\]$", node.get("xpath"))[1])
        schema = toc[index - 1].attrib["schema"]
        if node.find("schema") is not None and node.find("schema").get("name") != schema:
            raise ValueError("Mismatched trace export and TOC")
        yield schema, ([ids.get(x.get("ref"), x) for x in row] for row in node.findall("row"))


def gpu_spans(path):
    spans = {}
    for schema, rows in tables(path, "work.xml"):
        if schema != "metal-gpu-intervals":
            raise ValueError(schema)
        for row in rows:
            if row[7].get("fmt") != "Active":
                continue
            start = int(row[0].text)
            end = start + int(row[1].text)
            for col in (15, 16):
                key = (col, row[col].text)
                if key[1] in (None, "0"):
                    continue
                lo, hi = spans.get(key, (start, end))
                spans[key] = min(start, lo), max(end, hi)
    return spans


def attribute(writes, reads, displays):
    """Only accept a reader between one completed write and the next write."""
    counts = Counter()
    values = defaultdict(list)
    for surface, events in writes.items():
        ordered = sorted(events)
        for (_, end, frame, completed), following in zip(ordered, ordered[1:]):
            next_start = following[0]
            if not frame or (frame, surface) not in displays:
                counts["unassigned"] += 1
                continue
            shown, direct = displays[frame, surface]
            if not end <= shown < next_start:
                counts["ambiguous_reuse"] += 1
                continue
            matches = [(a, b, commit) for a, b, commit in reads.get(surface, ())
                       if end <= a <= b <= shown]
            if direct and not matches:
                values["direct_to_display"].append(shown - end)
                if completed and end <= completed <= shown:
                    values["direct_completion_lag"].append(completed - end)
                    values["completion_to_direct_display"].append(shown - completed)
            elif not direct and len(matches) == 1:
                a, b, commit = matches[0]
                if completed and commit and end <= completed <= commit <= a:
                    values["writer_completion_lag"].append(completed - end)
                    values["completion_to_server_commit"].append(commit - completed)
                    values["server_commit_to_read"].append(a - commit)
                values["before_server_read"].append(a - end)
                values["server_encoder"].append(b - a)
                values["after_server_read"].append(shown - b)
                values["composited_to_display"].append(shown - end)
            else:
                counts["ambiguous_reader"] += 1
    return dict(counts=counts, ms={k: stats([ns / 1e6 for ns in v]) for k, v in values.items()})


def report(path):
    pid = (path / "pid").read_text().strip()
    pattern = re.compile(r"\(" + re.escape(pid) + r"\):Frame ([\d,]+):Surface ([\d,]+)")
    spans = gpu_spans(path)
    frames, displays = {}, {}
    commits, completions = {}, {}
    reads, writes = defaultdict(set), defaultdict(list)
    requests, access = defaultdict(list), defaultdict(list)
    for schema, rows in tables(path, "handoff.xml"):
        if schema == "displayed-surfaces-interval":
            for row in rows:
                match = pattern.search(row[9].get("fmt", ""))
                if match:
                    key = tuple(x.replace(",", "") for x in match.groups())
                    displays.setdefault(key, (int(row[0].text), row[12].text == "1"))
        elif schema == "metal-command-buffer-completed":
            for row in rows:
                completions[row[1].text] = int(row[0].text)
        elif schema == "metal-command-buffer-frame-assignment":
            for row in rows:
                commits[row[1].text] = int(row[2].text)
                if row[13].text == pid and row[7].text == "1":
                    frames[row[1].text, row[10].text] = row[4].text
        elif schema == "ca-client-present-request":
            for row in rows:
                if row[6].get("fmt", "").endswith(f"({pid})"):
                    requests[row[2].text].append((int(row[0].text), row[1].text))
        elif schema == "metal-io-surface-access":
            for row in rows:
                surface = row[8].text
                if row[13].text == pid and row[12].text == "1":
                    access[surface].append((int(row[0].text), row[1].text))
                if row[14].get("fmt", "").startswith("WindowServer (") and row[12].text == "0":
                    span = spans.get((16, row[2].text))
                    if span:
                        reads[surface].add((*span, row[1].text))
    for surface, records in reads.items():
        reads[surface] = {(a, b, commits.get(cmd)) for a, b, cmd in records}
    if not displays or not requests or not frames or not access:
        raise ValueError("Missing display, request, frame or surface evidence")
    for surface, events in access.items():
        # MoltenVK can present via a separate command buffer. Require
        # one request for this surface during the write generation.
        events.sort()
        for (t, cmd), following in zip(events, events[1:]):
            req = [c for time, c in requests[surface] if t <= time < following[0]]
            span = spans.get((15, cmd))
            if not span:
                writes[surface].append((t, t, None, None))
                continue
            frame = frames.get((req[0], surface)) if len(req) == 1 else None
            # Metal presents in the writer. For MoltenVK, use the later
            # completion of the writer and the separate present command.
            done = None
            if frame and cmd in completions and req[0] in completions:
                done = max(completions[cmd], completions[req[0]])
            writes[surface].append((*span, frame, done))
    result = attribute(writes, reads, displays)
    result["display_routes"] = Counter("direct" if d else "composited" for _, d in displays.values())
    return result


def export(path):
    tables = ("metal-io-surface-access", "displayed-surfaces-interval",
              "ca-client-present-request", "metal-command-buffer-frame-assignment",
              "metal-command-buffer-completed")
    for name, schemas in (("toc", ()), ("handoff", tables), ("work", ("metal-gpu-intervals",))):
        selector = " or ".join(f'@schema="{schema}"' for schema in schemas)
        args = ["--xpath", f'/trace-toc/run[@number="1"]/data/table[{selector}]'] if schemas else ["--toc"]
        subprocess.run(["xcrun", "xctrace", "export", "--input", str(path / "capture.trace"),
                        *args, "--output", str(path / (name + ".xml"))], check=True,
                       stdout=subprocess.DEVNULL)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("path", type=Path)
    parser.add_argument("--capture", choices=["metal", "vulkan"],
                        help="record a diagnostic replay in a fresh directory and export it")
    parser.add_argument("--export", action="store_true", help="export an existing capture.trace")
    args = parser.parse_args()
    if args.capture:
        import mac_benchmark
        args.path.mkdir(parents=True)
        mac_benchmark.run(args.path, args.capture, "3111", 15, 250, 0, 0,
                          profile="windowed", trace=True)
    if args.capture or args.export:
        export(args.path)
    print(json.dumps(report(args.path), indent=2))
