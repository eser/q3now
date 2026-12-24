#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Compare Q1 monster attack and recovery frames on Metal and Vulkan (macOS arm64).

Run python3 tests/monster-poses.py from a configured Ninja checkout. Set
WIRED_CONTENT_ROOT to a local profile containing base/pax01.sw3z and cooked
materials. The optional base/pax05.sw3z enables retail monsters. For Old One,
also provide base/maps/end.bsp and the END catalog (see docs/q1-monster-ai.md).
WIRED_TEST_BASTION points at the unpacked Bastion character.
The IQM run uses Bastion as a stand-in for Soldier. Only private copies under
build/poses-*/ are modified. Keep those files, captures and traces local.
"""
import json
import os
import zipfile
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
    for path in [CONTENT / "pax01.sw3z", CONTENT / "materials"]:
        (base / path.name).symlink_to(path.resolve(strict=True))
    # A concurrent package build can rewrite the archive under a running VFS.
    for package in (BUILD / "base").glob("pax21*.sw3z"):
        shutil.copy2(package, base / package.name)
    if (CONTENT / "pax05.sw3z").is_file():
        (base / "pax05.sw3z").symlink_to(CONTENT / "pax05.sw3z")
    # Loose BSP resource IDs include the temporary directory. Use a stable
    # member identity for the embedded textures in the cooked END catalog.
    if (CONTENT / "maps/end.bsp").is_file():
        with zipfile.ZipFile(base / "end-test.pk3", "w") as archive:
            archive.write(CONTENT / "maps/end.bsp", "maps/end.bsp")
    if (CONTENT / "progs/player.mdl").is_file():
        (base / "progs").mkdir(exist_ok=True)
        (base / "progs/player.mdl").symlink_to(CONTENT / "progs/player.mdl")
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


def capture_light(home, frame):
    # Sample the fixed E1M1 camera at a common size on Retina and 1x displays.
    decoder = TESTS.parent / "tools/png2raw/png2raw"
    if not decoder.is_file():
        subprocess.run(["make", "png2raw"], cwd=TESTS.parent, check=True)

    image = home / "base/screenshots" / f"shot{int(frame)}.png"
    return subprocess.check_output([decoder, "--size", "512x288", image])


def check_lighting_parity(root):
    # Compare patch means so subpixel animation and texture filtering can differ.
    patches = {"wall": (26, 142, 65, 64), "floor": (166, 239, 67, 30),
               "platform": (160, 191, 55, 35), "soldier": (250, 105, 25, 21),
               "right wall": (396, 124, 54, 55)}
    for frame in (84, 85):
        metal, vulkan = (capture_light(root / backend / "mdl", frame)
                         for backend in ("metal", "vulkan"))
        for name, (x, y, w, h) in patches.items():
            offsets = [3*(512*j+i) for j in range(y, y+h) for i in range(x, x+w)]
            delta = max(abs(sum(metal[k+c] - vulkan[k+c] for k in offsets)) / (w*h)
                        for c in range(3))
            print(f"frame {frame} {name} max RGB mean difference {delta:.2f}")
            assert delta <= 14, (root, frame, name, delta)


def check_soldier_light(home):
    before, shot = capture_light(home, 84), capture_light(home, 85)
    # The muzzle is a fullbright patch in the MDL skin, independent of scene lights.
    muzzle = [shot[3*(512*y+x)] for y in range(155, 159) for x in range(236, 240)]
    assert min(muzzle) > 160, (home, "dark muzzle", muzzle)
    # Coplanar depth rejection leaves unlit tiles. Check coverage on the left
    # wall and both sides of the floor, allowing texture and shading differences.
    for x, y, w, h in ((26, 142, 65, 64), (166, 239, 67, 30), (292, 239, 58, 30)):
        offsets = (3*(512*j+i) for j in range(y, y+h) for i in range(x, x+w))
        lit = sum(shot[k] - before[k] > 10 for k in offsets) / (w*h)
        assert lit > 0.90, (home, "incomplete light coverage", x, y, lit)


def run(root, exe, renderer, mode):
    chthon = mode == "chthon"
    oldone = mode == "oldone"
    map_name = "end" if oldone else "e1m7" if chthon else "e1m1"
    tarbaby = mode == "jump"
    shalrath = mode == "vore"
    enforcer = mode == "laser"
    fish = mode == "fish"
    demon = {"attacka": 1, "leap": 2}.get(mode, 0)
    wizard = mode == "magatt"
    zombie = {"atta": 1, "attb": 2, "attc": 3, "paine": 4}.get(mode, 0)
    sham = {"pound": 1, "claw_r": 2, "claw_l": 3, "magic": 4}.get(mode, 0)
    ogre = {"saw": 1, "chop": 2, "grenade": 3}.get(mode, 0)
    hell = {"slice": 1, "volley": 2}.get(mode, 0)
    knight = {"swing": 1, "flyby": 2}.get(mode, 0)
    home = root / renderer / mode
    (home / "base").mkdir(parents=True)
    (home / "base/poses.cfg").write_text(
        f"set pose_oldone {int(oldone)}\nset pose_chthon {int(chthon)}\nset pose_tarbaby {int(tarbaby)}\nset pose_shalrath {int(shalrath)}\nset pose_enforcer {int(enforcer)}\nset pose_fish {int(fish)}\nset pose_demon {demon}\nset pose_wizard {int(wizard)}\nset pose_zombie {zombie}\nset pose_shambler {sham}\nset pose_ogre {ogre}\nset pose_hell {hell}\nset pose_knight {knight}\nset pose_dog {int(mode == 'dog')}\nwait 15\nwhich characters/poseiqm/models/poseiqm_natural.iqm\nmap {map_name}\nwaitForMap\nwait 35\nteam free\nwait 40\nscreenshot baseline png silent\nwait 10\nset cg_drawGun 0\nset com_blood {int(oldone)}\nset cg_fov 75\nset pose_probe 1\n"
    )
    args = [exe, "+set", "fs_homepath", home, "+set", "fs_installpath", root,
            "+set", "fs_basepath", root, "+set", "cl_startApp", "q3now",
            "+set", "pose_iqm", str(int(mode == "iqm"))]
    args += shlex.split(
        "+set net_ip 127.0.0.1 +set net_port 0 +set sv_pure 0 +set vm_game 0 +set vm_cgame 0 "
        "+set com_automated 1 +set com_noHardReboot 1 +set g_autoBots 0 +set g_minPlayers 0 "
        "+set s_initsound 0 +set s_volume 0 +set s_musicVolume 0 +set g_gameflags 1 +set g_skill 3 "
        f"+set cl_renderer {renderer} +set r_fullscreen 0 +set r_mode -1 +set r_customwidth 1280 "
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
    assert f"Initializing {renderer.title()} display" in log
    assert "model rejected" not in log and "present failure" not in log
    if oldone:
        assert "cooked material catalog rejected" not in log, "Cook END from end-test.pk3 before the Release test"
        timeline = [row[1] for row in server]
        assert timeline[-49:] == list(range(46, 61)) * 3 + list(range(61, 65)), timeline
        visible = [row for row in client if row[0] == actor]
        # The setup tick relocates the camera. Its current idle pose may
        # precede the first snapshot in the new visibility set.
        frames = [row[1] for row in visible]
        assert frames[-(len(timeline) - 1):] == timeline[1:], frames
        assert set(range(46)).issubset(frames)
        assert all(frame in (old, new) for _, frame, old, new in visible)
        for shot in ("shot10", "shot49", "shot62", "burst"):
            assert (home / "base/screenshots" / f"{shot}.png").stat().st_size > 10000
        print(renderer, mode, "PASS", len(timeline) - 1, "poses after camera placement", flush=True)
        return {"server": server}
    if chthon:
        timeline = [row[1] for row in server]
        assert timeline[:40] == list(range(17)) + list(range(57, 80)), server
        for sequence in (list(range(80, 90)), list(range(90, 96)) + list(range(90, 94)),
                         list(range(96, 106)) + list(range(48, 57))):
            start = timeline.index(sequence[0])
            assert timeline[start:start+len(sequence)] == sequence
        assert [row[1] for row in client if row[0] == actor] == timeline, client
        assert all(frame in (old, new) for who, frame, old, new in client if who == actor)
        for pose in (10, 66, 77, 84, 94, 99, 54):
            assert (home / "base/screenshots" / f"shot{pose}.png").stat().st_size > 10000
        print(renderer, mode, "PASS", len(timeline), "poses", flush=True)
        return {"server": server}
    dog = mode == "dog"
    first, count, contact = (0, 8, 3) if dog else (81, 9, 4)
    if tarbaby:
        first, count, contact = 50, 10, 6
        assert "POSE tar death 60 100\n" in log
        assert (home / "base/screenshots/burst.png").stat().st_size > 10000
        assert "POSE range jump 50 6\n" in log and "POSE range fly 56 4\n" in log, server
        expected = [[100*i, first+i, 0, 0, 0] for i in range(9)]
        assert 10 <= server[contact][2] <= 20
        expected.insert(contact, [520, 55, server[contact][2], 1, 0])
    elif shalrath:
        first, count, contact = 0, 11, 8
        assert "POSE range attack 0 11\n" in log, server
        expected = [[100*i, i, 0, int(i in (0, 8)), int(i == 8)] for i in range(count)]
    elif enforcer:
        contact = 5
        frames = [31, 32, 33, 34, 35, 36, 37, 38, 35, 36, 37, 38, 39, 40]
        assert "POSE range attack 31 10\n" in log, server
        expected = [[100*i, pose, 0, int(i in (5, 9)), int(i in (5, 9))] for i, pose in enumerate(frames)]
    elif fish:
        first, count, contact = 0, 18, 2
        hits = (2, 8, 14)
        assert "POSE range attack 0 18\n" in log, server
        assert len(server) == count and all(1 <= server[i][2] <= 6 for i in hits), server
        expected = [[100*i, i, server[i][2] if i in hits else 0, int(i in hits), 0] for i in range(count)]
    elif demon == 1:
        first, count, contact = 54, 15, 4
        assert "POSE range attacka 54 15\n" in log, server
        assert len(server) == count and all(10 <= server[i][2] <= 15 for i in (4, 10)), server
        expected = [[100*i, first+i, server[i][2] if i in (4, 10) else 0, int(i in (4, 10)), 0]
                    for i in range(count)]
    elif demon == 2:
        first, count, contact = 27, 12, 3
        assert "POSE range leap 27 12\n" in log, server
        # Physics contacts occur between animation ticks. Landing at
        # 720 ms skips the last two airborne poses in this short lane.
        assert len(server) == 11 and 40 <= server[5][2] <= 50, server
        expected = [[100*i, first+i, 0, int(i == 0), 0] for i in range(8)]
        expected.insert(5, [440, 31, server[5][2], 0, 0])
        expected.extend([[820, 37, 0, 0, 0], [920, 38, 0, 0, 0]])
        contact = 5
    elif wizard:
        contact = 3
        frames = [29, 30, 31, 32, 33, 34, 33, 32, 31, 30]
        expected = [[100*i, pose, 0, int(i == 0), 0] for i, pose in enumerate(frames)]
        assert "POSE range magatt 29 13\n" in log
        assert re.findall(r"POSE spike (-?\d+)", log) == ["300", "800"], server
    elif zombie:
        first, count = {1: (52, 13), 2: (65, 14), 3: (79, 12), 4: (162, 30)}[zombie]
        assert f"POSE range {mode} {first} {count}\n" in log, (mode, server)
        if zombie == 4:
            contact = 11
            expected = [[100*i + (5000 if i >= 11 else 0), first+i, 0, int(i in (0, 9, 11)), 0]
                        for i in range(count)]
        else:
            contact = count - 1
            expected = [[100*i, first+i-int(zombie == 2 and i == contact), 0, int(i == contact), 0]
                        for i in range(count)]
    elif sham:
        first, count, label = {1: (35, 12, "smash"), 2: (47, 9, "swingr"),
                               3: (56, 9, "swingl"), 4: (65, 12, "magic")}[sham]
        assert f"POSE range {label} {first} {count}\n" in log, (mode, server)
        if sham == 4:
            contact = 5
            expected = [[i*100, frame, 10 if 7 <= i <= 9 else 0, int(i in (0, 7)), int(i == 2)]
                        for i, frame in enumerate((65,66,67,None,None,68,69,70,73,74,75,76)) if frame]
        else:
            contact = 9 if sham == 1 else 6
            assert 0 < server[contact][2] <= (120 if sham == 1 else 60), server
            expected = [[i*100, first+i, server[i][2] if i == contact else 0,
                         int(i in (0, contact)), 0] for i in range(count)]
    elif ogre:
        first, count, label = {1: (33, 14, "swing"), 2: (47, 14, "smash"), 3: (61, 6, "shoot")}[ogre]
        assert f"POSE range {label} {first} {count}\n" in log, (mode, server)
        assert len(server) == count, server
        if ogre == 3:
            contact = 2
            expected = [[ms, first+i, 0, int(i == 2), int(i == 2)]
                        for i, ms in enumerate((0, 100, 300, 400, 500, 600))]
        else:
            contact = 4 if ogre == 1 else 5
            delay = server[11][0] - 1100
            assert 0 <= delay <= (200 if ogre == 2 else 0)
            assert all(1 <= server[i][2] <= 12 for i in range(contact, 11)), server
            expected = [[i*100 + (delay if i >= 11 else 0), first+i,
                         server[i][2] if contact <= i <= 10 else 0, int(i == 0), 0] for i in range(count)]
    elif hell:
        first, count, label = (112, 10, "slice") if hell == 1 else (155, 11, "magicc")
        assert f"POSE range {label} {first} {count}\n" in log, (mode, server)
        assert len(server) == count, server
        if hell == 1:
            assert all(1 <= server[i][2] <= 9 for i in range(4, 9)), server
            expected = [[i*100, first+i, server[i][2] if 4 <= i <= 8 else 0, int(i == 0), 0]
                        for i in range(count)]
            contact = 4
        else:
            expected = [[i*100, first+i, 0, int(i >= 5), 0] for i in range(count)]
            contact = 5
    elif knight:
        first, count, label, strikes = ((42, 10, "attackb", range(5, 8)) if knight == 1
                                         else (17, 11, "runattack", range(4, 9)))
        # The MDL contains an unused attackb11 after knight_atk10.
        assert f"POSE range {label} {first} 11\n" in log
        assert len(server) == count and any(server[i][2] for i in strikes), server
        expected = [[i*100, first+i, server[i][2] if i in strikes else 0, int(i == 0), 0]
                    for i in range(count)]
        assert all(0 <= row[2] <= 9 for row in server)
        contact = strikes.start
    else:
        if mode != "iqm":
            label = "attack" if dog else "shoot"
            assert f"POSE range {label} {first} {count}\n" in log
        damage = server[contact][2] if dog else 16
        assert 1 <= damage <= 24
        expected = [[i*100, first+i, damage if i == contact else 0,
                     int(i == contact), int(i == contact and not dog)] for i in range(count)]
    assert server == expected, (mode, server)
    poses = expected[:-1] if zombie == 2 else expected  # attb13 repeats
    if tarbaby:
        poses = expected[:contact] + expected[contact+1:]
    if demon == 2:
        poses = expected[:5] + expected[6:]  # impact during leap5
    assert [row[1] for row in client] == [row[1] for row in poses], (mode, client)
    for i, (number, frame, segmented, old, new, back, age) in enumerate(client):
        assert number == actor and segmented == (mode == "iqm")
        if sham == 4 and frame in (67, 70):
            assert back == 1
            age += 200 if frame == 67 else 100
        if (ogre == 3 and i == 1) or (zombie == 2 and frame == 77):
            assert back == 1
            age += 100
        assert 0 <= age < 100 and 0 <= back <= 1, (mode, client[i])
        shot = home / "base/screenshots" / f"shot{i+1 if wizard or enforcer or tarbaby else int(frame)}.png"
        assert shot.stat().st_size > 10000, shot
        if wizard or enforcer:
            assert old == frame and new == frames[min(i+1, len(frames)-1)], client[i]
        elif zombie == 4:
            assert old == max(first, frame-1) and new == frame, client[i]
        elif mode != "iqm":
            assert old == frame and new == min(frame + 1, first+count-1), client[i]
        elif i <= contact:
            assert old == client[0][3] + i, client[i]
    if mode == "mdl":
        check_soldier_light(home)
    print(renderer, mode, "PASS", len(client), "poses, contact", server[contact], flush=True)
    return {"server": server, "client": client}


if __name__ == "__main__":
    if not __debug__:
        raise RuntimeError("Run with Python assertions enabled")
    subprocess.run(["ninja", "gamesv_base", "gamecl_base", "wired.arm64", "wired_metal_arm64.dylib",
                    "wired_vulkan_arm64.dylib"], cwd=BUILD, check=True)
    root = Path(tempfile.mkdtemp(prefix="poses-", dir=BUILD))
    print(root, flush=True)
    exe = prepare(root)
    extra = ("chthon", "attacka", "leap", "magatt", "atta", "attb", "attc", "paine", "pound", "claw_r", "claw_l", "magic", "saw", "chop", "grenade")
    if (CONTENT / "pax05.sw3z").is_file():
        extra += ("slice", "volley")
        # Earlier imports contain only a subset of the retail monsters.
        retail = (CONTENT / "pax05.sw3z").read_bytes()
        if b"characters/oldone/models/body.mdl" in retail and (CONTENT / "maps/end.bsp").is_file():
            extra += ("oldone",)
        if b"characters/tarbaby/models/body.mdl" in retail:
            extra += ("jump",)
        if b"characters/shalrath/models/body.mdl" in retail:
            extra += ("vore",)
        if b"characters/enforcer/models/body.mdl" in retail:
            extra += ("laser",)
        if b"characters/fish/models/body.mdl" in retail:
            extra += ("fish",)
    traces = {renderer: {mode: run(root, exe, renderer, mode) for mode in extra + ("swing", "flyby", "dog", "mdl", "iqm")}
              for renderer in ("metal", "vulkan")}
    for mode in extra + ("dog", "swing", "flyby"):
        assert traces["metal"][mode]["server"] == traces["vulkan"][mode]["server"]
    for runs in traces.values():
        assert runs["mdl"]["server"] == runs["iqm"]["server"] == traces["metal"]["mdl"]["server"]
    check_lighting_parity(root)
    (root / "traces.json").write_text(json.dumps(traces, indent=2) + "\n")
