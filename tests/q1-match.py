#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Observe a four-bot arena and a native player, bot and map monsters on E1M1."""
from pathlib import Path
from collections import defaultdict
from math import dist
import argparse
import os
import re
import runpy
import shutil
import socket
import subprocess
import tempfile

probe = runpy.run_path(str(Path(__file__).with_name("monster-poses.py")))
build, content = probe["BUILD"], probe["CONTENT"]


def run(root, name):
    mixed = name == "e1m1"
    base = root / "Contents/Resources/base"
    base.mkdir(parents=True)
    exe = root / "Contents/MacOS" / ("wired.arm64" if mixed else "wired-headless.arm64")
    exe.parent.mkdir()
    shutil.copy2(build / exe.name, exe)
    (root / "system").symlink_to(build / "system")
    for path in [content / "pax01.sw3z", *content.glob("pax05.sw3z")]:
        (base / path.name).symlink_to(path)
    for path in (build / "base").glob("pax21*.sw3z"):
        shutil.copy2(path, base)
    probe["module"](root, base, "gamesv", "g_main.c", [
        ("void G_RunFrame( int levelTime ) {", '#include "q1_match.inc"\nvoid G_RunFrame( int levelTime ) {'),
        ("CheckDuel();", "wired_match_sample();\n\tCheckDuel();"),
    ])
    home = root / "home"
    (home / "base").mkdir(parents=True)
    args = [exe, "+set", "fs_homepath", home, "+set", "fs_basepath", root, "+set", "fs_installpath", root]
    # WiredNet interprets zero as the standard server port.
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    args += (f"+set net_ip 127.0.0.1 +set net_port {port} +set sv_pure 0 +set vm_game 0 +set vm_cgame 0 "
             "+set com_automated 1 +set com_noHardReboot 1 +set g_autoBots 0 "
             "+set s_initsound 0 +set s_volume 0 +set s_musicVolume 0 +set g_skill 3 "
             "+set sv_fps 50 +set fixedtime 20 +set bot_enable 1 +set sv_maxclients 8 "
             "+set sv_seed 41").split()
    if mixed:
        # Use the same private home for the warm pass and the listen server.
        headless = exe.parent / "wired-headless.arm64"
        shutil.copy2(build / headless.name, headless)
        with (root / "warm.log").open("w") as out:
            subprocess.run([headless, *args[1:], "+set", "g_gameflags", "1", "+map", name,
                            "+wait", "700", "+quit"], cwd=root, stdout=out, stderr=subprocess.STDOUT,
                           timeout=90, check=True)
        assert (home / "base/navmesh/e1m1.nav").is_file(), root
        (base / "materials").symlink_to(content / "materials")
        shutil.copy2(build / "base/gamecl_arm64.dylib", base)
        lib = build / "wired_metal_arm64.dylib"
        (exe.parent / lib.name).symlink_to(lib)
        args += ("+set cl_startApp q3now +set sv_cheats 1 +set g_gameflags 1 +set cl_renderer metal +set r_fullscreen 0 "
                 "+set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 +set com_maxfpsUnfocused 0 "
                 "+exec mixed.cfg").split()
        (home / "base/mixed.cfg").write_text(
            "wait 15\nmap e1m1\nwaitForMap\nwait 35\nteam free\nwait 40\n+forward\nwait 35\n-forward\naddbot visor 4 free 0\n"
            "wait 40\nbot_teleport visor 180 526 24 180\nsetviewpos 115 565 24 175\n"
            "wait 5\n+back\nwait 20\n-back\n+attack\nwait 1450\n-attack\nstatus\nwait 10\nquit\n")
    else:
        # Otherwise the warmup's map_restart sits behind the long wait
        # in the command buffer and sampling stops at the countdown.
        args += "+set g_minPlayers 0 +set g_gameflags 0 +map arena6 +wait 2".split()
        for bot in ("visor", "grunt", "visor", "grunt"):
            args += ["+addbot", bot, "4", "free", "0"]
        args += "+wait 3000 +status +quit".split()
    log = root / "match.log"
    with log.open("w") as out:
        subprocess.run(args, cwd=root, env=dict(os.environ, WIRED_TEST_HIDDEN="1", SDL_MAC_BACKGROUND_APP="1"),
                       stdout=out, stderr=subprocess.STDOUT, timeout=125, check=True)
    try:
        verify(name, log.read_text(errors="replace"))
    except AssertionError:
        failed = build / f"{name}-match-failed.log"
        shutil.copy2(log, failed)
        print(f"Failed run saved in {failed}")
        raise


def verify(name, log):
    assert "WiredCore/Scripting: shutdown" in log, log[-800:]
    assert f"navmesh ready for '{name}'" in log
    assert not re.search(r"\[(?:ERROR|FATAL)|BotAISetupClient failed|failed to bind port|no active bot named|was squished", log)
    frames = defaultdict(dict)
    actors = defaultdict(list)
    positions = defaultdict(dict)
    for row in re.findall(r"MATCH41 (.*)", log):
        tick, kind, slot, x, y, z, hp, target, shots, hits, score, attacker = row.split()
        ident = int(slot)
        frames[int(tick)][ident] = kind
        positions[int(tick)][ident] = float(x), float(y), float(z)
        actors[kind, ident].append((int(tick), positions[int(tick)][ident],
                                    int(target), int(shots), int(hits)))

    def moved(rows):
        # Ignore teleports, placement commands and respawns.
        return sum(d for (t, a, *_), (u, b, *_) in zip(rows, rows[1:])
                   if u-t == 100 and (d := dist(a, b)) < 80)

    def targets(rows, kind):
        return {enemy for t, _, enemy, *_ in rows if frames[t].get(enemy) == kind}

    bots = {i for k, i in actors if k == "B"}
    if name == "arena6":
        assert "processing 4 pending bot requests" in log
        assert "Warmup:" not in log and max(frames) >= 60000
        assert len(bots) == 4 and all(k == "B" for k, _ in actors)
        for i in sorted(bots):
            rows = actors["B", i]
            shots, hits = max(r[3] for r in rows), max(r[4] for r in rows)
            assert moved(rows) > 500 and targets(rows, "B") - {i} and shots and hits, (i, shots, hits)
            print(f"bot {i} moved {moved(rows):.0f} units, {shots} shots, {hits} hits")
        kills = [mod for a, b, mod in re.findall(r"Kill: (\d+) (\d+) \d+: .* by (MOD_\w+)", log)
                 if int(a) in bots and int(b) in bots and a != b and mod != "MOD_TELEFRAG"]
        assert kills
        print(f"PASS arena6 with {len(kills)} combat kills")
        return

    assert "level: 23 monsters spawned" in log and re.search(r"bot_teleport: .* placed at", log)
    assert bots == {1} and ("P", 0) in actors
    player, bot = actors["P", 0], actors["B", 1]
    together = [t for t, slots in frames.items() if {"P", "B", "M"} <= set(slots.values())]
    assert len(together) >= 50
    # Require all three actors in the same encounter.
    nearby = [t for t in together if dist(positions[t][0], positions[t][1]) < 256
              and any(kind == "M" and dist(positions[t][0], positions[t][i]) < 256
                      for i, kind in frames[t].items())]
    assert len(nearby) >= 3, nearby
    assert moved(player) > 64 and max(r[3] for r in player) > 0
    assert moved(bot) > 256 and max(r[3] for r in bot) > 0 and targets(bot, "M")
    monsters = [rows for (kind, _), rows in actors.items() if kind == "M"]
    assert any(moved(rows) > 16 and (targets(rows, "P") or targets(rows, "B")) for rows in monsters)
    kills = re.findall(r"monster \d+ killed by ([01]) ", log)
    assert "1" in kills
    print(f"PASS e1m1 with {len(together)} shared samples ({len(nearby)} nearby), monster kills by player {kills.count('0')}, "
          f"by bot {kills.count('1')}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("map", nargs="?", choices=("arena6", "e1m1"))
    args = parser.parse_args()
    for name in ([args.map] if args.map else ["arena6", "e1m1"]):
        with tempfile.TemporaryDirectory(prefix=name+"-", dir=build) as temp:
            run(Path(temp), name)
