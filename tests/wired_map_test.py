# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import zipfile

CLI = Path(__file__).resolve().parents[1] / "tools/wired-map/wired-map"


def box(low, high):
    lines = ["{"]
    for axis in range(3):
        for top in (False, True):
            a = list(low)
            if top:
                a[axis] = high[axis]
            b, c = a.copy(), a.copy()
            b[(axis+1)%3] += 16
            c[(axis+2)%3] += 16
            points = [a, c, b] if top else [a, b, c]
            lines.append(" ".join("( %d %d %d )" % tuple(p) for p in points)
                         + " test/stone 0 0 0 1 1 0 0 0")
    return "\n".join(lines + ["}"])


def fixture(root, probes=False):
    for folder in ("maps", "textures/test"):
        (root / folder).mkdir(parents=True, exist_ok=True)
    source = root / "maps/room.map"
    texture = "textures/test/stone.tga"
    (root / texture).write_bytes(struct.pack("<BBB9xHHBB", 0, 0, 2, 16, 16, 24, 0)
                                 + bytes([32, 64, 128])*256)
    brushes = []
    for axis in range(3):
        for outside in (-96, 80):
            low, high = [-96]*3, [96]*3
            low[axis], high[axis] = outside, outside+16
            brushes.append(box(low, high))
    source.write_text('{\n"classname" "worldspawn"\n' + "\n".join(brushes) + """
}
{
"classname" "info_player_deathmatch"
"origin" "0 0 0"
}
{
"classname" "light"
"origin" "0 0 48"
"light" "200"
}
""" + ("""{
"classname" "wired_probe_volume"
"origin" "-8 -8 8"
"probe_spacing" "16 16 16"
"probe_bounds_min" "-8 -8 8"
"probe_bounds_max" "8 8 24"
"probe_dimensions_x" "2"
"probe_dimensions_y" "2"
"probe_dimensions_z" "2"
"probe_priority" "3"
"probe_blend_distance" "8"
"probe_fallback" "1"
}
""" if probes else ""))
    (root / "scripts").mkdir(exist_ok=True)
    (root / "scripts/room.shader").write_text("""textures/test/stone
{
    wiredLighting { diffuse 0.5 0.5 0.5 emissive 0.25 0.1 0.05 staticBake 1 }
    {
        map $lightmap
    }
    {
        map textures/test/stone.tga
        blendFunc filter
    }
}
""")
    (root / "project.json").write_text(json.dumps(dict(map="maps/room.map", textures=[texture], scripts=["scripts/room.shader"])))
    return source


def check(root):
    source = fixture(root)
    original = source.read_text()
    out = root / "out"
    compiler = os.getenv("WIRED_Q3MAP2")
    if not compiler:
        # A process double for CI without an installed q3map2. Only the real
        # backend run below exercises geometry and the renderer's cook driver.
        tool = root / "compiler"
        tool.write_text('''#!/usr/bin/env python3
import struct, sys
from pathlib import Path
path = Path(sys.argv[-1])
if "-meta" in sys.argv:
    entities = b'{"classname" "worldspawn"}\\0'
    path.with_suffix(".bsp").write_bytes(b"IBSP" + struct.pack("<III",46,144,len(entities))
                                         + bytes(128) + entities)
else:
    assert "-vis" in sys.argv and path.exists()
''')
        tool.chmod(0o755)
        compiler = str(tool)

    def run(action="build", folder=out, failure=None):
        result = subprocess.run([sys.executable, CLI, action, root / "project.json",
                                 "--out", folder, "--q3map2", compiler], capture_output=True)
        assert result.returncode == int(bool(failure)), result.stderr
        report = json.loads((folder / "report.json").read_bytes())
        if failure:
            error = report["diagnostics"][0]
            assert error["category"] == failure and error["line"] > 0, error
            assert f"maps/room.map:{error['line']}:".encode() in result.stderr
        if os.getenv("WIRED_MAP_INSPECTOR"):
            subprocess.run([os.environ["WIRED_MAP_INSPECTOR"], "--check-report",
                            folder / "report.json"], check=True)
        return report

    validated = run("validate")
    config = json.loads((out / "TrenchBroom/GameConfig.cfg").read_bytes())
    definitions = (out / "TrenchBroom" / config["entities"]["definitions"][0]).read_text()
    for name in ["worldspawn", "info_player_deathmatch", "light", "wired_probe_volume",
                 "func_door", "item_health_25"]:
        assert f" = {name} :" in definitions, name
    assert "probe_spacing(string)" in definitions
    first = run()
    assert first["entities"] == validated["entities"]
    assert first == run() == run(folder=root / "second")
    path = out / "room.pk3"
    before = path.read_bytes()
    assert before == (root / "second/room.pk3").read_bytes()
    with zipfile.ZipFile(path) as archive:
        bsp = archive.read("maps/room.bsp")
        offset, length = struct.unpack_from("<II", bsp, 8)
        assert b"worldspawn" in bsp[offset:offset+length]
        assert archive.read("textures/test/stone.tga") == (root / "textures/test/stone.tga").read_bytes()
    for old, new, category in [("light\"", "bad_entity\"", "entity"),
                               ("0 0 48", "0 nan 7", "property"),
                               ("test/stone", "test/missing", "material")]:
        source.write_text(original.replace(old, new, 1))
        error = run(failure=category)["diagnostics"][0]
        assert new in source.read_text().splitlines()[error["line"]-1]
        assert before == path.read_bytes()
    source.write_text(original)
    next((out / "cache").glob("*/map.pk3")).write_bytes(b"broken")
    run(failure="derived-cache")
    assert before == path.read_bytes()
    if os.getenv("WIRED_MAP_CLIENT") and os.getenv("WIRED_Q3MAP2"):
        fixture(root, True)
        cooked = run()
        assert cooked == run(folder=root / "independent")
        assert path.read_bytes() == (root / "independent/room.pk3").read_bytes()
        assert {"maps/room.wlight", "maps/room.wprobe"} <= cooked["artifacts"].keys()
        print("PASS independent renderer lighting cooks")
        if os.getenv("WIRED_MAP_RELEASE_ROOT"):
            play = root / "play"
            play.mkdir()
            (play / "input.pk3").write_bytes(path.read_bytes())
            env = dict(os.environ, WIRED_BUILD_ROOT=os.environ["WIRED_MAP_RELEASE_ROOT"])
            result = subprocess.run(["bash", CLI.with_name("run-client.sh"), play, "room", "play"],
                                    env=env, capture_output=True, timeout=60, check=True)
            log = result.stdout + result.stderr
            for expected in (b"Initializing Metal display", b"FIRST GAMEPLAY FRAME mapname=maps/room.bsp",
                             b"Client Shutdown"):
                assert expected in log, expected
            for failure in (b"present failure", b"lifecycle failure", b"projectCook", b"[ERROR]"):
                assert failure not in log, failure
            print("PASS release playback")
    print("PASS wired-map", compiler)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        check(Path(tmp))
