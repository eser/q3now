#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Native macOS arm64 Soldier pose comparison. Private test modules only."""
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import tempfile

TESTS = Path(__file__).resolve().parent
BUILD = TESTS.parent / "build"
CONTENT = Path(os.getenv("WIRED_CONTENT_ROOT", Path.home() / "wired/q3now-preview")) / "base"
BASTION = Path(os.getenv("WIRED_TEST_BASTION", BUILD / "base/characters/bastion"))


def module(root, base, target, unit, hooks):
    commands = subprocess.check_output(
        ["ninja", "-t", "commands", target + "_base"], cwd=BUILD, text=True
    ).splitlines()
    args = shlex.split(next(c for c in commands if c.endswith("/" + unit)))
    old = args[args.index("-o") + 1]
    src = Path(args[-1])
    text = src.read_text()
    for anchor, replacement in hooks:
        assert text.count(anchor) == 1, anchor
        text = text.replace(anchor, replacement)
    copy = root / unit
    copy.write_text(text)
    obj = str(copy.with_suffix(".o"))
    subprocess.run(args[:args.index("-MD")] + ["-I", src.parent, "-I", TESTS,
                   "-o", obj, "-c", copy], cwd=BUILD, check=True)
    lib = "base/" + target + "_arm64.dylib"
    link = shlex.split(next(c for c in commands if "-o " + lib in c).split("&&")[1])
    link[link.index(old)] = obj
    link[link.index(lib)] = str(base / Path(lib).name)
    subprocess.run(link, cwd=BUILD, check=True)


def prepare(root):
    base = root / "Contents/Resources/base"
    base.mkdir(parents=True)
    exe = root / "Contents/MacOS/wired.arm64"
    exe.parent.mkdir()
    shutil.copy2(BUILD / exe.name, exe)
    (root / "system").symlink_to(BUILD / "system")
    for file in [BUILD / "libMoltenVK.dylib", *BUILD.glob("wired_*_arm64.dylib")]:
        (exe.parent / file.name).symlink_to(file)
    for path in [CONTENT / "pax01.sw3z", CONTENT / "materials", *(BUILD / "base").glob("pax21*.sw3z")]:
        (base / path.name).symlink_to(path.resolve(strict=True))
    fixture = base / "characters/poseiqm"
    shutil.copytree(BASTION, fixture)
    manifest = fixture / "main.lua"
    manifest.write_text(manifest.read_text().replace("Bastion", "poseiqm").replace("bastion_natural", "poseiqm_natural"))
    # Alias the original torso animation to Soldier's shoot binding, keeping
    # all poses and weights intact. Only the disposable copy changes.
    iqm = fixture / "models/poseiqm_natural.iqm"
    (fixture / "models/bastion_natural.iqm").rename(iqm)
    data = iqm.read_bytes()
    assert data.count(b"\0TORSO_ATTACK\0") == 1
    iqm.write_bytes(data.replace(b"\0TORSO_ATTACK\0", b"\0shoot" + bytes(8)))
    module(root, base, "gamesv", "g_main.c", [
        ("void G_RunFrame( int levelTime ) {", '#include "monster_pose_server.inc"\nvoid G_RunFrame( int levelTime ) {'),
        ("G_CrowdFrame( levelTime );", "wired_probe_start();\n\tG_CrowdFrame( levelTime );"),
        ("G_RunBehavior( ent );", "wired_probe_behavior(ent);"),
    ])
    module(root, base, "gamecl", "cg_creature.c", [
        ("static clientInfo_t *CG_CreatureInfo(", '#include "monster_pose_client.inc"\nstatic clientInfo_t *CG_CreatureInfo('),
        ("CG_LoadCharacter( ci, charName )", "CG_LoadCharacter( ci, wired_probe_model(charName) )"),
        ("wired_iqm_parts( cent, ci,", "(wired_probe_capture(cent, ci, torso.oldframe, torso.frame, torso.backlerp), qtrue) && wired_iqm_parts( cent, ci,"),
        ("CG_CharacterMesh( cent, &body,", "wired_probe_capture(cent, ci, oldframe, frame, backlerp);\n\tCG_CharacterMesh( cent, &body,"),
    ])
    return exe


def run(root, exe, mode):
    home = root / mode
    (home / "base").mkdir(parents=True)
    (home / "base/poses.cfg").write_text(
        "wait 15\nwhich characters/poseiqm/models/poseiqm_natural.iqm\nmap e1m1\nwaitForMap\nwait 35\nteam free\nwait 40\nscreenshot baseline png silent\nwait 10\nset cg_drawGun 0\nset com_blood 0\nset cg_fov 75\nset pose_probe 1\n"
    )
    args = [exe, "+set", "fs_homepath", home, "+set", "fs_installpath", root,
            "+set", "fs_basepath", root, "+set", "cl_startApp", "q3now",
            "+set", "pose_iqm", str(int(mode == "iqm"))]
    args += shlex.split(
        "+set net_ip 127.0.0.1 +set net_port 0 +set sv_pure 0 +set vm_game 0 +set vm_cgame 0 "
        "+set com_automated 1 +set com_noHardReboot 1 +set g_autoBots 0 +set g_minPlayers 0 "
        "+set s_initsound 0 +set s_volume 0 +set s_musicVolume 0 +set g_gameflags 1 +set g_skill 3 "
        "+set cl_renderer vulkan +set r_fullscreen 0 +set r_mode -1 +set r_customwidth 1280 "
        "+set r_customheight 720 +set sv_fps 50 +set sv_cheats 1 +set fixedtime 20 "
        "+set com_maxfpsUnfocused 0 +exec poses.cfg"
    )
    with (home / "log").open("w") as out:
        subprocess.run(args, cwd=root, env=dict(os.environ, WIRED_TEST_HIDDEN="1", SDL_MAC_BACKGROUND_APP="1"),
                       stdout=out, stderr=subprocess.STDOUT, timeout=35, check=True)
    log = (home / "log").read_text(errors="replace")
    actor = int(re.search(r"POSE spawn (\d+)", log)[1])
    server = [list(map(int, line.split())) for line in re.findall(r"POSE server ([^\n]+)", log)]
    client = [list(map(float, line.split())) for line in re.findall(r"POSE client ([^\n]+)", log)]
    expected = [[i*100, 81+i, 16 if i == 4 else 0, int(i == 4), int(i == 4)] for i in range(9)]
    assert server == expected, (mode, server)
    assert [row[1] for row in client] == list(range(81, 90)), (mode, client)
    for i, (number, frame, segmented, old, new, back, age) in enumerate(client):
        assert number == actor and segmented == (mode == "iqm")
        assert 0 <= age < 100 and 0 <= back <= 1, (mode, client[i])
        shot = home / "base/screenshots" / f"shot{i+81}.png"
        assert shot.stat().st_size > 10000, shot
        if mode == "mdl":
            assert old == frame and new == min(frame + 1, 89), client[i]
        elif i <= 4:
            assert old == client[0][3] + i, client[i]
    print(mode, "PASS", len(client), "poses, contact", client[4], flush=True)
    return {"server": server, "client": client}


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run with Python assertions enabled")
    subprocess.run(["ninja", "gamesv_base", "gamecl_base", "wired.arm64"], cwd=BUILD, check=True)
    root = Path(tempfile.mkdtemp(prefix="poses-", dir=BUILD))
    print(root, flush=True)
    exe = prepare(root)
    traces = {mode: run(root, exe, mode) for mode in ("mdl", "iqm")}
    assert traces["mdl"]["server"] == traces["iqm"]["server"]
    (root / "traces.json").write_text(json.dumps(traces, indent=2) + "\n")
