#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Exercise the stock Q1 shareware campaign on macOS arm64 (Release Ninja build).
Run after make package-q3now. The only external content is the local import.
"""
import os
from pathlib import Path
import re
import shlex
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
CONTENT = Path(os.getenv("WIRED_CONTENT_ROOT", Path.home() / "wired/q3now-preview"))
# Door leaves, distinct masters, key pairs, shootable masters (including secrets), secret areas.
EXPECTED = {
    "start": (5, 3, 0, 0, 0),
    "e1m1": (21, 19, 0, 6, 6),
    "e1m2": (27, 22, 1, 2, 3),
    "e1m3": (46, 40, 1, 5, 3),
    "e1m4": (26, 20, 1, 2, 3),
    "e1m5": (23, 20, 2, 2, 5),
    "e1m6": (47, 37, 2, 1, 4),
    "e1m7": (5, 5, 0, 0, 0),
    "e1m8": (11, 10, 1, 2, 2),
}


MONSTERS = dict(start=9, e1m1=23, e1m2=24, e1m3=47, e1m4=42, e1m5=39, e1m6=24, e1m7=21, e1m8=28)


def build_probe(root, base):
    scripts = base / "scripts"
    scripts.mkdir(exist_ok=True)
    for determination in (50, 100):
        (scripts / f"order{determination}.script").write_text(
            f"walktomarker commitment_post {determination}\nhold\naccum 0 inc 1\n"
        )
    # Reuse the game's exact compile flags and objects. Only the console
    # translation unit differs, and no production output is overwritten.
    commands = subprocess.check_output(
        ["ninja", "-t", "commands", "gamesv_base"], cwd=BUILD, text=True
    ).splitlines()
    compile_args = shlex.split(next(c for c in commands if c.endswith("/g_svcmds.c")))
    old = compile_args[compile_args.index("-o") + 1]
    obj = str(root / "probe.o")
    source = str(Path(__file__).with_name("q1_campaign_doors.c").resolve())
    subprocess.run(compile_args[:compile_args.index("-MD")] + ["-o", obj, "-c", source],
                   cwd=BUILD, check=True)
    lib = "base/gamesv_arm64.dylib"
    link = shlex.split(next(c for c in commands if "-o " + lib in c).split("&&")[1])
    link[link.index(old)] = obj
    link[link.index(lib)] = str(base / Path(lib).name)
    subprocess.run(link, cwd=BUILD, check=True)


def verify(name, log):
    def rows(tag):
        return [line.split() for line in re.findall(r"\[INFO *\] " + tag + r" (.*)", log)]

    assert f"PASS monster census {MONSTERS[name]} " in log, log[-1800:]
    if name == "e1m1":
        assert "PASS monster census 23 riders 1" in log
        assert "PASS trigger chains" in log, log[-1600:]
        print("PASS trigger chains")
    if name == "e1m7":
        assert "PASS timed teleport chain" in log, log[-1600:]
        print("PASS timed teleport chain")
    doors = rows("PROBE")
    targets = {master for _, _, _, target, master, *_ in doors if target != "-"}
    keys = {master for kind, _, flags, _, master, *_ in doors
            if kind == "q1_func_door" and int(flags) & 24}
    masters = {d[4] for d in doors}
    free = masters - targets - keys
    areas = rows("AREA")
    counts = len(doors), len(masters), len(keys), len(free), len(areas)
    assert counts == EXPECTED[name], (name, counts)
    for kind, model, flags, target, master, hit, damage, before, after in doors:
        expected = "1" if master in free else "0"
        assert damage == after == expected, (name, model, "shot", damage, after)
        if master == model:
            assert before == "0", (name, model, "already moving")
        # Some START_OPEN brushes are initially inside the world. They still
        # receive a direct damage test, independent of line of sight.
        assert hit == "1" or (master in targets and int(flags) & 1), (name, model, "trace")
    assert sorted(rows("TARGET")) == sorted([d[1], "1"] for d in doors if d[3] != "-"), name
    locked = [d[1] for d in doors if d[4] in keys]
    assert rows("LOCK") == [[m, "0", "0"] for m in locked], (name, "wrong key")
    assert len(rows("PICK")) == len(keys) and all(ok == "1" for _, ok in rows("PICK")), name
    assert rows("UNLOCK") == [[m, "2"] for m in locked], (name, "correct key")
    for model, contact, delta, armed, total in areas:
        assert (contact, delta, armed, int(total)) == ("1", "1", "0", len(areas)), (name, model)
    print(f"PASS {name}   shots {len(free)}   keyed {len(keys)}   targets {len(targets)}   areas {len(areas)}")


def main():
    if not __debug__:
        raise RuntimeError("Run with Python assertions enabled")
    subprocess.run(["ninja", "gamesv_base", "wired-headless.arm64"], cwd=BUILD, check=True)
    with tempfile.TemporaryDirectory(prefix="q1-doors-", dir=BUILD) as tmp:
        root = Path(tmp)
        base = root / "Contents/Resources/base"
        base.mkdir(parents=True)
        (root / "Contents/MacOS").mkdir()
        (root / "system").symlink_to(BUILD / "system")
        (base / "pax01.sw3z").symlink_to((CONTENT / "base/pax01.sw3z").resolve(strict=True))
        retail = CONTENT / "base/pax05.sw3z"
        if retail.is_file():
            (base / retail.name).symlink_to(retail.resolve())
        end = CONTENT / "base/maps/end.bsp"
        test_end = (end.is_file() and retail.is_file()
                    and b"characters/oldone/models/body.mdl" in retail.read_bytes())
        if test_end:
            (base / "maps").mkdir()
            (base / "maps/end.bsp").symlink_to(end.resolve())
        gallery = CONTENT / "base/maps/e3m4.bsp"
        if gallery.is_file():
            (base / "maps").mkdir(exist_ok=True)
            (base / "maps/e3m4.bsp").symlink_to(gallery.resolve())
        for package in (BUILD / "base").glob("pax21*.sw3z"):
            shutil.copy2(package, base / package.name)
        engine = root / "Contents/MacOS/wired-headless.arm64"
        shutil.copy2(BUILD / engine.name, engine)
        build_probe(root, base)
        for name in EXPECTED:
            home = root / name
            home.mkdir()
            args = [engine, "+set", "fs_basepath", root, "+set", "fs_homepath", home,
                    "+set", "fs_installpath", root]
            args += shlex.split("+set net_ip 127.0.0.1 +set net_port 0 +set vm_game 0 +set sv_pure 0 "
                                "+set g_gameflags 1 +set g_skill 3 +set com_automated 1 "
                                "+set com_noHardReboot 1 +set g_autoBots 0 +set s_initsound 0 +set s_volume 0")
            if name == "e1m1":
                for skill, campaign, expected in [(2, 1, 10), (3, 1, 23), (4, 1, 42), (3, 0, 0)]:
                    probe = args.copy()
                    probe[probe.index("g_skill") + 1] = str(skill)
                    probe[probe.index("g_gameflags") + 1] = str(campaign)
                    probe += ["+map", name, "+wait", "20", "+monsterprobe"]
                    if expected == 23:
                        probe.append("lifecycle")
                    result = subprocess.run(probe + ["+quit"],
                                            cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                            text=True, errors="replace", timeout=60)
                    log = result.stdout
                    assert not result.returncode and f"PASS monster census {expected} " in log, log[-1600:]
                    if expected == 23:
                        assert "PASS monster lifecycle and ambush" in log, log[-1600:]
                    print(f"PASS {name} skill {skill} campaign {campaign} monsters {expected}")
                probe = args + ["+map", name, "+wait", "20", "+monsterprobe", "hknight", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=60, check=True)
                label = "Hell Knight combat" if retail.is_file() else "Hell Knight absent"
                assert f"PASS {label}" in result.stdout, result.stdout[-2200:]
                print(f"PASS {label}")
                # Older private imports may contain only part of the roster.
                directory = retail.read_bytes() if retail.is_file() else b""
                for monster in ("fish", "enforcer", "shalrath", "tarbaby"):
                    probe = args + ["+set", "sv_maxclients", "1", "+map", name, "+wait", "20", "+monsterprobe", monster, "+quit"]
                    result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                            text=True, errors="replace", timeout=60, check=True)
                    present = f"characters/{monster}/models/body.mdl".encode() in directory
                    label = monster.title() + (" combat" if present else " absent")
                    assert f"PASS {label}" in result.stdout, result.stdout[-2200:]
                    print(f"PASS {label}")
                for monster in ("ogre", "shambler", "zombie", "wizard", "demon"):
                    probe = args + ["+set", "sv_maxclients", "1", "+map", name, "+wait", "20", "+monsterprobe", monster, "+quit"]
                    result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                            text=True, errors="replace", timeout=60, check=True)
                    assert f"PASS {monster.title()} combat" in result.stdout, result.stdout[-2200:]
                    print(f"PASS {monster.title()} combat")
                cheat = args + ["+set", "sv_cheats", "1"]
                probe = cheat + ["+map", name, "+wait", "20", "+savegame", "lift", "+loadgame", "lift",
                                 "+monsterprobe", "movers", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=60, check=True)
                (BUILD / "q1-movers.log").write_text(result.stdout)
                for label in ("loadgame: save/lift.svg RESUMED", "PASS Q1 mover interactions"):
                    assert label in result.stdout, result.stdout[-2000:]
                print("PASS Q1 lift rides, blocked movers and floor button after reload")
                probe = cheat + ["+set", "g_suppressMonsters", "1", "+map", name, "+wait", "20",
                                 "+monsterprobe", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=60, check=True)
                assert "PASS monster census 0 " in result.stdout, result.stdout[-1600:]
                probe = cheat + ["+set", "g_suppressMonsters", "0", "+map", name, "+wait", "20",
                                 "+monsterprobe", "patrol", "+savegame", "recoil", "+monsterprobe", "forget",
                                 "+loadgame", "recoil", "+monsterprobe", "resume",
                                 "+monsterprobe", "dying", "+savegame", "death",
                                 "+loadgame", "death", "+monsterprobe", "fallen", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=60, check=True)
                for label in ("PASS timed monster patrol", "PASS monster pain and forward", "savegame: wrote",
                              "PASS removed patroller before load", "loadgame: save/recoil.svg RESUMED",
                              "PASS monster world resume", "PASS saved death windup",
                              "loadgame: save/death.svg RESUMED", "PASS restored death drop"):
                    assert label in result.stdout, result.stdout[-2000:]
                print("PASS monster suppression, patrol, pain and savegame resume")
                # A saved single-player profile may still have sv_maxclients=1.
                probe = args + ["+set", "sv_maxclients", "4", "+map", name, "+wait", "20",
                                "+monsterprobe", "attacks", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=60, check=True)
                for label in ("monster shotgun and refire", "monster death chains", "monster bite and leap",
                              "Knight swings, flyby, pain and death", "monster clip events"):
                    assert f"PASS {label}" in result.stdout, result.stdout[-2400:]
                    print(f"PASS {label}")
                probe = args + ["+set", "sv_maxclients", "1", "+map", name, "+wait", "20",
                                "+monsterprobe", "leapsave", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=60, check=True)
                assert "PASS monster leap save" in result.stdout, result.stdout[-2400:]
                print("PASS monster leap save")
                for mode, label in (("squad", "squad pings and reservations"),
                                    ("memory", "blackboard memory"), ("investigate", "independent investigations"),
                                    ("emotions", "monster emotions"), ("personality", "monster personality"),
                                    ("reaction", "panic and rage")):
                    probe = args + ["+set", "sv_maxclients", "1", "+map", name, "+wait", "340" if mode in ("squad", "personality", "reaction") else "20",
                                    "+monsterprobe", mode, "+quit"]
                    result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                            text=True, errors="replace", timeout=60, check=True)
                    assert f"PASS {label}" in result.stdout, result.stdout[-2400:]
                    if mode == "reaction":
                        assert "PASS directive commitment" in result.stdout, result.stdout[-2400:]
                        print("PASS directive commitment")
                    print(f"PASS {label}")
                # Initialize real client brains only after the Recast bake.
                probe = args + ["+set", "sv_maxclients", "4", "+map", name, "+wait", "340",
                                "+monsterprobe", "orders", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=90, check=True)
                assert "PASS agent orders" in result.stdout, result.stdout[-2400:]
                print("PASS agent orders")
                # Exercise retreat with the normal log floor before enabling per-point traces.
                probe = args + ["+map", name, "+wait", "340", "+monsterprobe", "retreat", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=90, check=True)
                for label in ("cover in two rooms", "escape and door replan", "dead end recovery"):
                    assert f"PASS {label}" in result.stdout, result.stdout[-2400:]
                    print(f"PASS {label}")
                assert "tactics actor=" not in result.stdout
                probe = args + ["+log", "game.behavior.tactics", "debug", "+map", name,
                                "+wait", "340", "+monsterprobe", "ambush", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=90, check=True)
                assert "PASS concealed ambush" in result.stdout, result.stdout[-2400:]
                assert "watch=200.0,1520.0" in result.stdout
                print("PASS concealed ambush")
                probe = args + ["+log", "game.behavior.tactics", "debug", "+map", name,
                                "+wait", "340", "+monsterprobe", "coordinate", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=90, check=True)
                assert "PASS coordinated attack" in result.stdout, result.stdout[-2400:]
                roles = re.findall(r"squad=7 leader=(\d+) support=(\d+) wing=(\d+)", result.stdout)
                assert any(a == b != c and any(x != a and y == b and z == c for x, y, z in roles[:i])
                           for i, (a, b, c) in enumerate(roles)), roles
                assert "squad=7 regroup blocked=" in result.stdout, result.stdout[-2400:]
                print("PASS coordinated attack, leader replacement and regroup")
                probe = args + ["+log", "game.behavior.goals", "debug", "+map", name,
                                "+wait", "340", "+monsterprobe", "goals", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=90, check=True)
                assert "PASS utility goals" in result.stdout, result.stdout[-2400:]
                for reason in ("minimum-duration", "switch-margin", "higher-utility"):
                    assert f"reason={reason}" in result.stdout, result.stdout[-2400:]
                for goal in ("survive.cover", "survive.escape", "combat.attack", "combat.engage", "investigate.search"):
                    assert f"goal={goal} " in result.stdout, result.stdout[-2400:]
                print("PASS utility goals")
                # Let the background Recast bake finish before comparing filters.
                probe = args + ["+log", "game.behavior.tactics", "debug", "+map", name,
                                "+wait", "340", "+monsterprobe", "stress", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=90, check=True)
                for label in ("tactical points", "walker routes", "monster steps", "monster stairs", "monster stress"):
                    assert f"PASS {label}" in result.stdout, result.stdout[-2400:]
                for reason in ("blocked", "exposed", "unsupported", "off-mesh", "no-shot", "no-gain"):
                    assert f"result={reason} " in result.stdout, result.stdout[-2400:]
                print(next(line for line in result.stdout.splitlines() if "PASS tactical points" in line))
                print(next(line for line in result.stdout.splitlines() if "MEASURE agents" in line))
            if name == "e1m6":
                probe = args + ["+set", "sv_maxclients", "1", "+map", name, "+wait", "120",
                                "+monsterprobe", "jump", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=60, check=True)
                assert "PASS monsterjump" in result.stdout, result.stdout[-2200:]
                print("PASS monsterjump")
                if gallery.is_file():
                    probe = args + ["+set", "sv_maxclients", "1", "+map", "e3m4", "+wait", "750",
                                    "+monsterprobe", "jumproute", "+quit"]
                    result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                            text=True, errors="replace", timeout=100, check=True)
                    assert "PASS E3M4 monsterjump route" in result.stdout, result.stdout[-2200:]
                    print("PASS E3M4 monsterjump route")
            if name == "e1m7" and test_end:
                probe = args + ["+set", "sv_maxclients", "1", "+map", "end", "+wait", "20",
                                "+monsterprobe", "oldone", "+quit"]
                result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                        text=True, errors="replace", timeout=60, check=True)
                assert "PASS Old One telefrag and finale" in result.stdout, result.stdout[-2200:]
                print("PASS Old One telefrag and finale")
            if name == "e1m7":
                for skill in (2, 3, 4, 5):
                    probe = args.copy()
                    probe[probe.index("g_skill") + 1] = str(skill)
                    probe += ["+set", "sv_maxclients", "1", "+set", "sv_cheats", "1",
                              "+map", name, "+wait", "20", "+monsterprobe", "chthon", "+quit"]
                    result = subprocess.run(probe, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                            text=True, errors="replace", timeout=60, check=True)
                    label = f"PASS Chthon strikes {1 if skill == 2 else 3}"
                    assert label in result.stdout, result.stdout[-2200:]
                    print(label, "g_skill", skill)
            mode = {"e1m1": "chains", "e1m7": "timed"}.get(name, "doors")
            result = subprocess.run(args + ["+map", name, "+wait", "20", "+doorprobe", mode, "+quit"],
                                    cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                    text=True, errors="replace", timeout=60)
            if result.returncode or " PROBE " not in result.stdout:
                raise RuntimeError(result.stdout[-1800:])
            verify(name, result.stdout)


if __name__ == "__main__":
    main()
