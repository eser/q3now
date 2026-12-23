#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

"""Run after building extract-meta and the SW3Z archiver. No game data needed."""

import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile


def fixture():
    entities = b'{\n"classname" "worldspawn"\n"music" "music/intro.wav music/loop.wav"\n}\n\0'
    shader = struct.pack("<64sii", b"textures/test.tga", 0, 0)
    directory = [(144, len(entities)), (144 + len(entities), len(shader))] + [(144, 0)] * 15
    return (b"IBSP" + struct.pack("<i", 46)
            + b"".join(struct.pack("<ii", *entry) for entry in directory)
            + entities + shader)


def check(exe, archiver, root):
    src = root / "seed"
    base = root / ("Contents/Resources/base" if sys.platform == "darwin" else "base")
    base.mkdir(parents=True)
    for name in ["maps", "textures", "music"]:
        (src / name).mkdir(parents=True)
    (src / "maps/test.bsp").write_bytes(fixture())
    for name in ["textures/test.png", "music/intro.opus", "music/loop.opus"]:
        (src / name).write_bytes(b"fixture")
    archive = base / "pax01.sw3z"

    def audit(lua, code, *expected):
        (src / "fs-aliases.lua").write_text(lua)
        archive.unlink(missing_ok=True)
        subprocess.run([archiver, "a", archive, src], check=True, stdout=subprocess.DEVNULL)
        # Each case replaces the archive, so use a fresh VFS cache.
        home = Path(tempfile.mkdtemp(dir=root))
        result = subprocess.run(
            [exe, "--audit-only", "--strict", "--all-maps"], cwd=root,
            env=dict(os.environ, HOME=str(home), USERPROFILE=str(home)),
            text=True, capture_output=True, timeout=10)
        if result.returncode != code or any(s not in result.stderr for s in expected):
            raise AssertionError(result.stderr)
        assert not list(root.rglob("*.meta")) and not list(root.rglob("*.ent"))

    audit("return {files={}}", 1, "textures/test.tga [no BSP surface]",
          "music/intro.wav\n", "music/loop.wav\n", "missing:    3")
    audit("""return {files={
        ["textures/test.tga"]="textures/test.png",
        ["music/intro.wav"]="music/intro.opus",
        ["music/loop.wav"]="music/loop.opus"
    }}""", 0, "available:  3", "missing:    0")
    audit("return {files={['textures/test.tga']='textures/absent.png'}}",
          3, "cannot load VFS aliases")
    audit("while true do end", 3, "cannot load VFS aliases")


if __name__ == "__main__":
    repo = Path(__file__).resolve().parents[1]
    exe = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else repo / "build/tools/extract-meta/extract-meta"
    archiver = repo / "tools/sw3z-archiver/cmd/sw3z/sw3z"
    with tempfile.TemporaryDirectory() as tmp:
        check(exe, archiver, Path(tmp))
    print("extract-meta audit: PASS")
