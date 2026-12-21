#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Run hidden Metal probes or replay their isolated home directories."""
import argparse
import datetime
import json
import os
from pathlib import Path
import re
import subprocess


def require(ok, message):
    if not ok:
        raise ValueError(message)


def read(root):
    rows = []
    with (root / "q3now-preview/qconsole.jsonl").open() as stream:
        for line in stream:
            row = json.loads(line)
            msg = row["msg"].strip()
            require(row["sev"] not in ("ERROR", "FATAL"), msg)
            rows.append((row["ts"], msg))
    require(any(msg == "WiredCore/Scripting: shutdown" for _, msg in rows), "incomplete run")
    return rows


def rotation(root):
    rows = read(root)
    messages = [msg for _, msg in rows]
    require(sum(msg.startswith("vm/gamecl.aot loaded as WASM AOT ") for msg in messages) == 1,
            "expected one AOT load")
    starts = [i for i, m in enumerate(messages) if m.startswith("cgame level slot=")]
    require(len(starts) == 101, f"expected cold load and 100 changes, found {len(starts)} loads")
    identity = messages[starts[0]]
    require("slot=0 reused=0 " in identity and "hooks=3 " in identity, identity)
    samples = {}
    signatures = {}
    for i, (begin, end) in enumerate(zip(starts, starts[1:] + [len(messages)])):
        name = ("arena7", "arena17", "arena1")[i % 3]
        block = messages[begin:end]
        expected = identity.replace("reused=0", "reused=1") if i else identity
        require(block[0] == expected, f"VM changed at load {i}: {block[0]}")
        require(any("FIRST GAMEPLAY FRAME mapname=maps/" + name + ".bsp " in m for m in block)
                and block.count("waitForMap: map ready, releasing Cbuf") == 1, f"map not ready at {i}")
        probes = [m.split() for m in block if m.startswith("collision probe ")]
        require(len(probes) == 1, f"missing or duplicate probe at {i}")
        _, _, a, first, b, second = probes[0]
        sibling = "arena17" if name == "arena7" else "arena7"
        require(a == f"maps/{name}.bsp" and b == f"maps/{sibling}.bsp" and first != second
                and signatures.setdefault(a, first) == first and signatures.setdefault(b, second) == second,
                f"wrong collision signature at {i}")
        sample = {}
        for key in ("low permanent", "high permanent", "total hunk in use"):
            values = [int(m.split()[0]) for m in block if m.endswith(" " + key)]
            require(len(values) == 1, f"{key} at load {i}: {values}")
            sample[key] = values[0]
        for key in ("App:client0", "Level:client0", "gamecl", "App:server", "Level:server", "gamesv"):
            values = [int(m.split()[2][:-1]) for m in block if re.match(rf"^{key}\s+\d+K\s+\d+K ", m)]
            require(len(values) == 1, f"{key} at load {i}: {values}")
            sample[key] = values[0]
        require(samples.setdefault(name, sample) == sample, f"memory drift at {i}: {sample} vs {samples[name]}")
    print("PASS 100 transitions", samples, signatures)


def graphical(root, name):
    rows = read(root)
    messages = [m for _, m in rows]
    require(any("FIRST GAMEPLAY FRAME mapname=maps/" + name + ".bsp " in m for m in messages),
            f"{name} never active")
    require(any("Mover has entered the game" in m for m in messages), "no bot")
    contacts = [m for m in messages if re.fullmatch(r"moving probe 5120 steps, contacts [1-9]\d* [1-9]\d*", m)]
    require(len(contacts) == 1 and any(m.startswith("collision probe maps/" + name + ".bsp ") for m in messages),
            f"{name} missing movement evidence")
    events = [(datetime.datetime.fromisoformat(t), m.split()) for t, m in rows if m.startswith("live mover ")]
    require(len(events) >= 2 and len({tuple(m[3:6]) for _, m in events}) > 1
            and len({tuple(m[7:10]) for _, m in events}) > 1, f"{name} requires both bot and player motion")
    image = root / "q3now-preview/base/screenshots/isolation.png"
    require(image.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"), "missing frame")
    print(name, contacts[0], "live origin changes >=", events[-1][1][2], image)
    # A bot leaving the PVS can produce a long gap. Only count adjacent
    # samples that show motion on both sides, at most half a second apart.
    return [(t, u) for (t, a), (u, b) in zip(events, events[1:])
            if 0 < (u - t).total_seconds() <= 0.5 and a[3:6] != b[3:6] and a[7:] != b[7:]]


def run(client, cases):
    script = Path(__file__).with_name("client-app-memory-check.sh")
    env = dict(os.environ, WIRED_KEEP_ARTIFACTS="1", WIRED_CGAME_MODE="2" if len(cases) == 1 else "0")
    procs = [subprocess.Popen([script, client, case], env=env, stdout=subprocess.PIPE, text=True)
             for case in cases]
    outputs = [p.communicate()[0].strip() for p in procs]
    print(*outputs, sep="\n")
    require(all(p.returncode == 0 for p in procs), "client failed")
    return [Path(s.splitlines()[-1]) for s in outputs]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("scenario", choices=["pair", "same-map", "rotation"])
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--client", type=Path)
    source.add_argument("--replay", type=Path, nargs="+")
    args = parser.parse_args()
    cases = ["rotation"] if args.scenario == "rotation" else ["arena7", "arena1"]
    if args.scenario == "same-map":
        cases = ["arena1-peer", "arena1"]
    roots = args.replay or run(args.client, cases)
    require(len(roots) == len(cases), "provide one root per case")
    if args.scenario == "rotation":
        rotation(roots[0])
    else:
        require(roots[0].resolve() != roots[1].resolve(), "shared client home")
        intervals = [graphical(root, case.removesuffix("-peer")) for root, case in zip(roots, cases)]
        overlap = sum(max(0, (min(b, d) - max(a, c)).total_seconds())
                      for a, b in intervals[0] for c, d in intervals[1])
        require(overlap >= 0.5, "no concurrent movement")
        print(f"PASS live movement overlap {overlap:.3f}s")


if __name__ == "__main__":
    main()
