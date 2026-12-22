#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Check hidden two-app captures and lifetime events, including real VM failure."""
import re
import statistics
import struct
import subprocess
import sys
from pathlib import Path

root = Path(sys.argv[1])
scenario = sys.argv[2]
decoder = Path(__file__).resolve().parents[1] / "tools/png2raw/png2raw"
log = (root / "stdout").read_text(errors="replace")


def require(ok, reason):
    if not ok:
        sys.exit(f"{scenario} failed: {reason}")


if scenario == "views":
    caches = re.findall(
        r"GPU cache basis=(\w+) sharedTextureBytes=(\d+) unknownResources=(\d+) totalGeometryBytes=(\d+)", log)
    geometry = re.findall(r"GPU owner=(\d+) geometryBytes=(\d+) distantBytes=(\d+)", log)
    require(len(caches) == 2 and [row[0] for row in geometry] == ["0", "1", "0"], "GPU owners")
    require(caches[0][:3] == caches[1][:3] and int(caches[0][1]) > 0 and caches[0][2] == "0",
            "shared texture accounting")
    require(geometry[0] == geometry[2], "primary geometry changed at peer teardown")
    for cache, rows in zip(caches, (geometry[:2], geometry[2:])):
        require(sum(int(main) + int(sky) for _, main, sky in rows) == int(cache[3]),
                "unattributed GPU geometry")
        if cache[0] == "allocation":
            require(all(int(main) > 0 for _, main, _ in rows), "missing per-owner allocation")
    owners = re.findall(
        r"runtime owner=(\d+) generation=(\d+) levelGeneration=(\d+) "
        r"appBytes=(\d+)/(\d+) levelBytes=(\d+)/(\d+) worldIDs=(\d+),(\d+)", log)
    require([row[0] for row in owners] == ["0", "1", "0"], "owner lifetime")
    require(owners[0][1:3] == owners[2][1:3] and owners[0][1] != owners[1][1],
            "generation isolation")
    require(len({row[7] for row in owners}) == 1, "same-map world identity")
    for row in owners:
        _, generation, level, app, capacity, used, limit, primary, _ = map(int, row)
        require(generation and level and primary and 0 < app <= capacity and 0 < used <= limit,
                "invalid memory or world report")


def check_image(name):
    image = root / "q3now-preview/base/screenshots" / (name + ".png")
    with image.open("rb") as stream:
        width, height = struct.unpack(">II", stream.read(24)[16:24])
    pixels = subprocess.check_output([decoder, "--size", f"{width}x{height}", image])
    require(len(pixels) == width * height * 3, "RGB decoder")
    # Exclude the HUD, weapon, console and seam. A visible gun is not a world.
    for x0 in (0.08, 0.63):
        samples = [max(pixels[i:i+3])
                   for y in range(height*3//10, height*6//10, 9)
                   for x in range(int(width*x0), int(width*(x0+.19)), 9)
                   for i in [(y*width+x)*3]]
        require(sum(v > 10 for v in samples) > len(samples) // 5, f"{name} dark region at {x0}")


identities = re.findall(r"cgame level slot=(\d+) reused=\d vm=(\S+) module=(\S+) arena=(\S+)", log)
require({v[0] for v in identities} == {"0", "1"}, "missing instance")
for field in (1, 2, 3):
    require(len({v[field] for v in identities}) == 2, "shared VM, module or arena")
require("WiredCore/Scripting: shutdown" in log, "incomplete shutdown")
require("Wired crash" not in log and "VM state at signal" not in log, "crash")
for key, count in (("App:client0", 2), ("Level:client0", 2),
                   ("App:client1", 1), ("Level:client1", 1), ("gamecl", 3)):
    require(len(re.findall(r"\] "+key+r"\s+\d+K", log)) == count, key)
require(len(re.findall(r"vm/gamecl\.(?:aot|wasm) loaded as WASM", log)) == 2, "VM lifetime")
require(len(set(re.findall(r"content-scope released scope=(\d+) cvars=[1-9]", log))) == 2,
        "two private cvar scopes")
expected = {"views-drop": "View test drop", "views-leave": "View test leave",
            "views-trap": "WASM: gamecl trap: Exception: unreachable"}.get(scenario)
if expected:
    require(expected in log and "VIEW count=1" in log.split(expected)[1], "peer recovery")
for line in log.splitlines():
    if "[ERROR]" in line or "[FATAL]" in line:
        require(expected and expected.split(": Exception")[0] in line and "[FATAL]" not in line, line)
check_image("views")
check_image("survivor")
if scenario == "views-demo":
    require(re.findall(r"FIRST GAMEPLAY FRAME mapname=maps/(\w+)", log) == ["arena7","arena1","arena7"], "worlds")
    require("VIEW click=1 slot=0" in log and "VIEW click=2 slot=1" in log, "raise/modal")
    for image in ("floating", "raised", "modal"):
        check_image(image)
else:
    require("VIEW routed controls and listener to peer" in log, "input ownership")
    require("Input focus slot=1" in log and "Input focus slot=0" in log, "focus")
for n in (1, 2):
    values = [int(s)/1000 for s in re.findall(f"VIEW count={n} us=([0-9]+)", log)]
    require(len(values) >= 10, "insufficient timing data")
    print(scenario, n, "VMs", len(values), "samples, median ms", statistics.median(values))
