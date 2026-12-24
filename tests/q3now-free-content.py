# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Inventory a clean macOS arm64 Metal profile. See docs/free-content/README.md."""

import argparse
import csv
import hashlib
import json
import os
import re
import shutil
import struct
import subprocess
import sys
from collections import Counter, defaultdict
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
PIPELINE = REPO / "distros/q3now/launcher/internal/pipeline"
PACKS = {"pax01.sw3z", "pax21.sw3z", "pax21-client.sw3z", "pax21-server.sw3z"}
BUILD = REPO / "build"
SW3Z = REPO / "tools/sw3z-archiver/cmd/sw3z/sw3z"


def prepare(root, app, profile):
    root.mkdir(parents=True, exist_ok=False)
    base = root / "Contents/Resources/base"
    base.mkdir(parents=True)
    resources = app / "Contents/Resources/base"
    if {p.name for p in resources.glob("*.sw3z")} != PACKS - {"pax01.sw3z"}:
        raise ValueError("Expected only pax21 and its two modules in the app")
    for name in sorted(PACKS):
        source = profile / "base" if name == "pax01.sw3z" else resources
        shutil.copyfile(source / name, base / name)
    home = root / "profile"
    home.mkdir()
    with (root / "strict.log").open("w") as log:
        # A strict audit returns 1 when it reports missing references.
        rc = subprocess.run(
            [BUILD / "tools/extract-meta/extract-meta", "--strict", "--audit-only", "--all-maps"],
            cwd=root, env=dict(os.environ, HOME=str(home)), stdout=log, stderr=subprocess.STDOUT
        ).returncode
        if rc not in (0, 1):
            raise RuntimeError("extract-meta failed")
    for name in ("pax01.sw3z", "pax21.sw3z"):
        subprocess.run([SW3Z, "x", base / name, "data"],
                       cwd=root, check=True, stdout=subprocess.DEVNULL)


def audio_routes():
    # Exercise each historical map spelling, even dormant entity keys and
    # second tracks which a short rotation cannot reach through natural EOF.
    refs = REPO / "docs/free-content/references.csv"
    paths = [row["path"] for row in csv.DictReader(refs.read_text().splitlines())
             if row["kind"] in ("music", "sound")]
    paths.extend(f"characters/{name}/sounds/taunt1.opus" for name in (
        "boss", "demon", "dog", "knight", "ogre", "shambler", "soldier",
        "wizard", "zombie", "bastion", "grunt"))
    return paths


def audio_commands():
    # Pace long ambient samples so the 16 one-shot voices can recycle.
    commands = ["s_stop", "s_volume", "s_musicVolume", "com_maxfps 40"]
    for path in audio_routes():
        commands.append(f"echo AUDIO_PATH_{path}")
        if path.startswith("music/"):
            commands += [f"music {path}", "s_info", "stopmusic"]
        else:
            commands += [f"s_enginePlay {path}", "wait 24"]
    return commands + ["echo AUDIO_END", "wait 20", "s_engineLevels"]


def check_audio(log, data, check_routes):
    for marker in ("Sound initialization successful.", "Using miniaudio-engine subsystem",
                   '"s_volume" is:"0^7"', '"s_musicVolume" is:"0^7"',
                   "s_engineLevels: peak=0.00000 last=0.00000"):
        if marker not in log:
            raise ValueError(f"Missing audio marker: {marker}")
    for line in log.splitlines():
        if any(error in line for error in ("default beep", "not found, using default",
                                          "did not play", "WARNING: music file")):
            raise ValueError(line)
    if not check_routes:
        return
    catalog = (data / "fs-aliases.lua").read_text()
    aliases = dict(re.findall(r'\["([^"]+)"\]\s*=\s*"([^"]+)"', catalog))
    blocks = re.split(r"AUDIO_PATH_(\S+)", log.partition("AUDIO_END")[0])
    if blocks[1::2] != audio_routes() or "AUDIO_END" not in log:
        raise ValueError("Incomplete free audio probe")
    for source, block in zip(blocks[1::2], blocks[2::2]):
        target = aliases.get(source, "")
        if not target.endswith(".opus") or "misc/null" in target or not (data / target).is_file():
            raise ValueError(f"Missing free audio target for {source}: {target}")
        if source.startswith("music/"):
            if target != "ui/sounds/vault.opus" or f"Background file: {source}" not in block:
                raise ValueError(f"Missing background stream for {source}")
        elif not re.search(rf"S_EnginePlaySfx: {re.escape(target)} \([1-9]\d* frames, [12] ch\) played", block):
            raise ValueError(f"Could not play {source} as {target}")
    print(f"Checked {len(audio_routes())} free audio paths", flush=True)


def probe(root, app, debug_metal, index, name, cook, rotation=(), audio=False):
    work = root / "rotation" if rotation else root / (("cook" if cook else "release") + str(index))
    home = work / "home"
    base = home / "base"
    base.mkdir(parents=True)
    if not (app / "Contents/Resources/base/pax01.sw3z").is_file():
        (base / "pax01.sw3z").symlink_to(root / "Contents/Resources/base/pax01.sw3z")
    if cook:
        bundle = work / "test.app"
        binary = bundle / "Contents/MacOS"
        binary.mkdir(parents=True)
        (bundle / "Contents/Resources").symlink_to(app / "Contents/Resources")
        for path in (app / "Contents/MacOS").iterdir():
            if path.name != "wired.arm64":
                (binary / path.name).symlink_to(
                    debug_metal if path.name == "wired_metal_arm64.dylib" else path)
        shutil.copy2(BUILD / "wired.arm64", binary / "wired.arm64")
    else:
        bundle = app
        materials = root / f"cook{index}/home/base/materials"
        if not rotation and materials.exists():
            (base / "materials").symlink_to(materials)
    commands = ["set attract_enabled 0", "set g_q1ServerFlags 0", "wait 10",
                f"map {name}", "waitForMap", "wait 35"]
    if cook:
        commands.append("projectCookMaterials")
    commands.extend(["wait 5", f"echo VERIFIED_{name}"])
    for next_map in rotation:
        commands.extend([f"map {next_map}", "waitForMap", "wait 40", f"echo VERIFIED_{next_map}"])
    if audio:
        if name.startswith("arena"):
            commands += audio_commands()
        else:
            commands += ["s_volume", "s_musicVolume", "s_engineLevels"]
    commands.append("quit")
    run_client(work, bundle, index, commands, s_initsound=int(audio), g_gameflags=int(not name.startswith("arena")),
               sv_maxclients=1, g_minPlayers=0, g_autoBots=0, sv_pure=0)


def run_client(work, bundle, index, commands, s_initsound=0, renderer="metal", **overrides):
    home = work / "home"
    base = home / "base"
    base.mkdir(parents=True, exist_ok=True)
    binary = bundle / "Contents/MacOS"
    (base / "check.cfg").write_text("\n".join(commands) + "\n")
    settings = dict(fs_homepath=home, fs_installpath=bundle, fs_basepath=bundle,
                    cl_startApp="q3now", bot_enable=0, **overrides,
                    com_automated=1, com_noHardReboot=1, s_initsound=s_initsound, s_volume=0,
                    s_musicVolume=0, net_ip="127.0.0.1", net_port=29821 + index,
                    cl_renderer=renderer, r_fullscreen=0, r_mode=-1,
                    r_customwidth=1280, r_customheight=720)
    args = [binary / "wired.arm64"]
    for key, value in settings.items():
        args.extend(["+set", key, str(value)])
    with (work / "test.log").open("w") as log:
        subprocess.run(args + ["+exec", "check.cfg"], cwd=work, timeout=450, check=True,
                       env=dict(os.environ, WIRED_TEST_HIDDEN="1", SDL_MAC_BACKGROUND_APP="1",
                                HOME=str(home)), stdout=log, stderr=subprocess.STDOUT)


def check_pickup_pixels(path, keys, jacket):
    """Check the classic HUD at a single logical size on Retina and standard displays."""
    rgb = subprocess.check_output([REPO / "tools/png2raw/png2raw", "--size", "1280x720", path])
    if len(rgb) != 1280 * 720 * 3:
        raise ValueError(f"Bad screenshot dimensions: {path}")

    def check(label, x, y, size, color, expected):
        # Sample the solid interior, allowing for HUD tint and filtered edges.
        hits = 0
        for row in range(y, y + size):
            for col in range(x, x + size):
                start = (row * 1280 + col) * 3
                if all(abs(a - b) <= 18 for a, b in zip(rgb[start:start+3], color)):
                    hits += 1
        coverage = hits / (size * size)
        if (expected and not 0.14 <= coverage <= 0.55) or (not expected and coverage > 0.07):
            raise ValueError(f"{path}: {label} expected={expected}, coverage={coverage:.1%}")

    check("jacket", 175, 644, 20, (84, 236, 134), jacket)
    # A single key occupies the lower slot. The stack grows upward.
    check("gold (upper)", 1200, 309, 33, (232, 185, 62), keys == 2)
    check("gold (lower)", 1200, 343, 33, (232, 185, 62), keys == 1)
    check("silver", 1200, 343, 33, (184, 203, 230), keys == 2)


def verify_runes(root, bundle, renderer="metal"):
    # E1 has no episode 2–4 pickups. Only the throwaway home gets this
    # entity fixture and a material catalog for the changed BSP checksum.
    work = root / "runes" / renderer
    base = work / "home/base"
    base.mkdir(parents=True)
    maps = work / "fixture/maps"
    maps.mkdir(parents=True)
    bsp = bytearray((root / "data/maps/e1m7.bsp").read_bytes())
    offset, size = struct.unpack_from("<II", bsp, 4)
    entities = bsp[offset:offset+size]
    entities = entities[:entities.index(b"}")+1]
    entities += b'\n{\n"classname" "info_player_start"\n"origin" "-448 64 56"\n"angle" "0"\n}\n'
    positions = ["-328 112 64", "-328 64 64", "-328 16 64"]
    for bit, pos in zip((2, 4, 8), positions):
        entities += (f'{{\n"classname" "item_sigil"\n"origin" "{pos}"\n'
                     f'"spawnflags" "{bit}"\n}}\n').encode()
    entities += b"\0"
    struct.pack_into("<II", bsp, 4, len(bsp), len(entities))
    (maps / "e1m7.bsp").write_bytes(bsp + entities)
    subprocess.run([SW3Z, "a", base / "pax90.sw3z", maps.parent], check=True, stdout=subprocess.DEVNULL)

    cook = work / "cook"
    packages = cook / "Contents/Resources/base"
    packages.mkdir(parents=True)
    for pack in [base / "pax90.sw3z", *(bundle / "Contents/Resources/base").glob("*.sw3z")]:
        os.link(pack, packages / pack.name)
    out = work / "stage/materials/cooked"
    out.mkdir(parents=True)
    env = dict(os.environ, HOME=str(cook), WIRED_FS_INSTALLPATH=str(cook), WIRED_FS_HOMEPATH=str(cook))
    with (work / "cook.log").open("w") as log:
        subprocess.run([BUILD / "tools/extract-meta/cook-materials", out, "maps/e1m7.bsp"],
                       cwd=cook, env=env, check=True, stdout=log, stderr=subprocess.STDOUT)
    subprocess.run([SW3Z, "a", base / "pax91.sw3z", work / "stage"], check=True, stdout=subprocess.DEVNULL)
    commands = ["set attract_enabled 0", "wait 20", "map e1m7", "waitForMap", "wait 60",
                "cg_drawGun 0", "cg_fov 75", "wait 90", "screenshot runes png silent",
                "wait 20", "g_q1ServerFlags"]
    for pos in positions:
        commands += [f"cmd setviewpos {pos} 0", "wait 25", "g_q1ServerFlags"]
    run_client(work, bundle, 155, commands + ["echo VERIFIED_e1m7", "quit"],
               renderer=renderer, g_gameflags=1, sv_maxclients=1, g_minPlayers=0,
               g_autoBots=0, sv_pure=0, sv_cheats=1, fixedtime=50)
    log = (work / "test.log").read_text(errors="replace")
    flags = re.findall(r'"g_q1ServerFlags" is:"(\d+)\^7"', log)
    if flags != ["0", "2", "6", "14"] or material_failure(log) or "VERIFIED_e1m7" not in log:
        raise ValueError(f"Rune pickup failure {flags} in {work}")
    shot = base / "screenshots/runes.png"
    rgb = subprocess.check_output([REPO / "tools/png2raw/png2raw", "--size", "1280x720", shot])
    # Sample both the metal and the open space at the fixed E1M7 camera.
    # A solid pedestal, a swapped glyph or a missing model must fail.
    silhouettes = [
        ("Tide", [(362, 366), (414, 366), (388, 430)], [(363, 405), (411, 405)]),
        ("Corona", [(610, 382), (669, 382), (640, 415)], [(625, 382), (654, 382)]),
        ("Rift", [(883, 347), (902, 373), (880, 391)], [(867, 362), (915, 353)]),
    ]
    for name, metal, gaps in silhouettes:
        for x, y in metal + gaps:
            hits = 0
            for row in range(y-4, y+5):
                for col in range(x-4, x+5):
                    start = (row*1280 + col)*3
                    red, green, blue = rgb[start:start+3]
                    if red >= green >= blue > 70:
                        hits += 1
            if ((x, y) in metal and hits < 32) or ((x, y) in gaps and hits > 12):
                raise ValueError(f"{name} silhouette at {x},{y}: {hits}/81 metal pixels in {shot}")
    print(f"Rune visibility and pickup flags passed on {renderer}", flush=True)


def verify_pickup_hud(root, bundle):
    # Land on actual BSP pickups after the server's 30-second armor spawn delay.
    routes = {
        "arenax5": [("item_armor_jacket", "-544 -304 158")],
        "e1m5": [("q1_item_key2", "704 1688 48"), ("q1_item_key1", "-776 1912 328"),
                 ("item_armor_jacket", "-544 1736 -246")],
    }
    for index, (name, pickups) in enumerate(routes.items()):
        work = root / "pickups" / name
        commands = ["set attract_enabled 0", "wait 20", f"map {name}", "waitForMap", "wait 40",
                    "god", "wait 630", "screenshot before png silent", "wait 15"]
        for i, (_, position) in enumerate(pickups):
            commands += [f"cmd setviewpos {position} 0", "wait 16", f"screenshot pickup{i} png silent",
                         "wait 20"]
        run_client(work, bundle, 100 + index, commands + [f"echo VERIFIED_{name}", "quit"],
                   g_gameflags=int(name == "e1m5"), sv_maxclients=1, g_minPlayers=0,
                   g_autoBots=0, sv_pure=0, sv_cheats=1, fixedtime=50)
        log = read_log(work / "test.log", name)
        if material_failure(log):
            raise ValueError(f"{name}: {material_failure(log)} in {work}/test.log")
        base = work / "home/base"
        events = re.findall(r"Item: 0 (q1_item_key[12]|item_armor_jacket)\b",
                            (base / "games.log").read_text(errors="replace"))
        if events != [item for item, _ in pickups]:
            raise ValueError(f"{name}: unexpected pickups {events}")
        shots = base / "screenshots"
        check_pickup_pixels(shots / "before.png", 0, False)
        for i, event in enumerate(events):
            jacket = event == "item_armor_jacket"
            check_pickup_pixels(shots / f"pickup{i}.png", i if jacket else i + 1, jacket)
        print(f"HUD pickups passed on {name}: {events}", flush=True)


def verify_player_menu(root, bundle):
    work = root / "players"
    skins = {"bastion": {"default", "neutral"}, "grunt": {"default"},
             "visor": {"default", "neutral", "original", "deadlight", "shade"}}
    focus = "wui_menu_nav focus "
    up, down = "wui_menu_nav up", "wui_menu_nav down"
    commands = ["set attract_enabled 0", "wait 20", "wui_push playersettings", "wait 30",
                focus + "charlist", *([up] * len(skins))]
    for i, variants in enumerate(skins.values()):
        if i:
            commands += [focus + "charlist", down, "wait 12"]
        commands += [focus + "skinlist", *([up] * len(variants))]
        for j in range(len(variants)):
            if j:
                commands.append(down)
            commands += ["wait 18", "char", "skin"]
    run_client(work, bundle, 85, commands + ["quit"])
    log = read_log(work / "test.log")
    pairs = re.findall(r"char is set to (\w+)\n[^\n]*skin is set to (\w+)", log)
    expected = {(name, skin) for name in skins for skin in skins[name]}
    if (set(pairs) != expected or material_failure(log)
            or "WiredCore/Scripting: shutdown" not in log):
        raise ValueError(f"Check {work}/test.log: {expected ^ set(pairs)}, {material_failure(log)}")
    print(f"Player menu passed: {len(pairs)} character and skin combinations", flush=True)


def menu_probe(root, bundle, mode):
    work = root / ("campaign" if mode is None else f"host{mode}")
    commands = ["set attract_enabled 0", "wait 20", "wui_push main", "wait 20"]
    nav = "wui_menu_nav "
    enter = nav + "enter"
    if mode is None:
        commands += [nav + "focus menu_campaign", enter, "wait 30", nav + "focus btn_new"]
    else:
        commands += [nav + "focus menu_host", enter, "wait 30"]
        if mode in (5, 6):
            commands += [nav + "focus btn_pool", enter, "wait 5"]
        commands += [nav + "focus row_gametype", enter, *([nav + "down"] * mode), enter, "wait 10",
                     "wui_store_get ui_netGameType", "wui_store_get ui_selectedMap",
                     nav + "focus btn_start"]
    commands += [enter, "wait 30", "waitForMap", "wait 60", "g_gameflags", "g_gametype"]
    if mode in (5, 6):
        commands += ["g_maprotation", "entitylist"]
    commands += ["mapname", "echo MENU_COMPLETE", "quit"]
    run_client(work, bundle, 50 + (mode if mode is not None else 7), commands)


def check_menu(work, mode):
    path = work / "test.log"
    log = read_log(path)
    name = "e1m1" if mode is None else "arenam3" if mode in (5, 6) else "arena1"
    required = ["FS startup: 0 cached pak(s)", "WiredUI: initialized", "vm/gamecl.wasm loaded",
                "vm/gamesv.wasm loaded", "MENU_COMPLETE", "WiredCore/Scripting: shutdown",
                f'"g_gameflags" is:"{int(mode is None)}^7"', f'"g_gametype" is:"{mode or 0}^7"']
    if mode is not None:
        required.append(f"WiredUI: host launch handoff gt={mode} ")
        if not re.search(rf'key:\s+ui_selectedMap\n[^\n]*text:\s+"{name}"', log):
            raise ValueError(f"Host preview does not match {name} in {path}")
    missing = [marker for marker in required if marker not in log]
    frames = re.findall(r"FIRST GAMEPLAY FRAME mapname=maps/(\w+)\.bsp", log)
    if missing or frames != [name] or material_failure(log):
        raise ValueError(f"{path}: expected {name}, got {frames}, missing {missing}, {material_failure(log)}")
    if mode in (5, 6):
        required_pool = "WiredUI: ToggleMapPool 'arena1'"
        if required_pool not in log or '"g_maprotation" is:"^7"' not in log:
            raise ValueError(f"Incompatible map pool after switching mode in {path}")
        flags = sorted(re.findall(r"ET_ITEM\s+team_CTF_(\w+)flag\b", log))
        expected = ["blue", "red"] if mode == 5 else ["blue", "neutral", "red"]
        if flags != expected:
            raise ValueError(f"Flag entities on {name} in {path}: {flags}, expected {expected}")


def verify_free_assets(root, bundle, arenas, maps):
    # Keep extraction and diagnostics outside the game search path.
    base = bundle / "Contents/Resources/base"
    data = root / "data"
    for pack in ("pax01.sw3z", "pax21.sw3z"):
        subprocess.run([SW3Z, "x", base / pack, data], check=True, stdout=subprocess.DEVNULL)
    for actor, count in (("visor", 7), ("bastion", 8)):
        targets = (PIPELINE / f"{actor}_targets.go").read_text()
        entries = re.findall(r'\{"(characters/[^"]+)", (\d+), "([0-9a-f]{64})"\}', targets)
        if len(entries) != count:
            raise ValueError(f"Check patch inventory for {actor}")
        for name, size, digest in entries:
            raw = (data / name).read_bytes()
            if len(raw) != int(size) or hashlib.sha256(raw).hexdigest() != digest:
                raise ValueError(f"Patch output mismatch for {name}")
    for name in (*arenas, "e1m1"):
        if not any((data / f"levelshots/{name}.{ext}").is_file() for ext in ("png", "jpg")):
            raise ValueError(f"Missing levelshots/{name}")
    q1_inventory(data, root)
    for row in csv.DictReader((root / "monsters.csv").read_text().splitlines()):
        if row["maps"] and (row["body_present"] != "1" or row["absent_paths"]):
            raise ValueError(f"Missing monster assets: {row}")
    for name in ("progs/end1.mdl", "sound/misc/runekey.opus"):
        if not (data / name).is_file():
            raise ValueError(f"Missing E1 rune dependency {name}")

    home = root / "audit-home"
    home.mkdir()
    path = root / "strict.log"
    with path.open("w") as log:
        result = subprocess.run(
            [BUILD / "tools/extract-meta/extract-meta", "--strict", "--audit-only", "--all-maps"],
            cwd=bundle, env=dict(os.environ, HOME=str(home)), stdout=log, stderr=subprocess.STDOUT)
    if result.returncode not in (0, 1):
        raise RuntimeError(f"extract-meta failed, see {path}")
    blocks = re.split(r"^extract-meta: (\w+)$", read_log(path), flags=re.M)
    expected = {Path(p).stem for p in maps} | {"b_explob"}
    if set(blocks[1::2]) != expected:
        raise ValueError(f"Unexpected audit maps in {path}: {expected ^ set(blocks[1::2])}")
    for name, block in zip(blocks[1::2], blocks[2::2]):
        refs = re.findall(r"^  (shader|texture|sound|music)\s+(.+)$", block, re.M)
        if len(refs) != int(re.search(r"missing:\s+(\d+)", block)[1]):
            raise ValueError(f"Unclassified dependency on {name} in {path}")
        for kind, raw in refs:
            if kind in ("shader", "texture") and raw.endswith(" [no BSP surface]"):
                continue
            raise ValueError(f"Missing {kind} on {name}: {raw}")
    print("Free asset audit passed, including all map audio", flush=True)
    menu = (data / "ui/startserver.wui").read_text()
    options = re.search(r'cvar "ui_netGameType"\s+cvarFloatList\s*\{([^}]+)\}', menu)[1]
    modes = re.findall(r'"([^"]+)"\s+(\d+)', options)
    if [int(n) for _, n in modes] != list(range(7)):
        raise ValueError(f"Review the advertised game modes: {modes}")
    return modes


def read_log(path, name=None):
    log = path.read_text(errors="replace")
    if "published alias generation" not in log:
        raise ValueError(f"Missing VFS aliases in {path}")
    if re.findall(r"FS startup: \d+ cached pak\(s\), \d+ files in (\d+) pak", log) != ["4"]:
        raise ValueError(f"Unexpected package count in {path}")
    if name:
        markers = [f"FIRST GAMEPLAY FRAME mapname=maps/{name}.bsp", f"VERIFIED_{name}",
                   "vm/gamecl.wasm loaded", "vm/gamesv.wasm loaded", "WiredCore/Scripting: shutdown"]
        if "FATAL" in log or not all(marker in log for marker in markers):
            raise ValueError(f"Incomplete probe for {name} in {path}")
    return log


def material_failure(log):
    # The client can reach CA_ACTIVE with a rejected world or missing lightmaps.
    if "world material rejected" in log:
        return "world rejected"
    if "catalog rejected" in log or "lifecycle failure (world-material-catalog)" in log:
        return "catalog rejected"
    if "lightmap rejected" in log:
        return "lightmap rejected"
    if "lifecycle failure (world-" in log or "model rejected path=*" in log:
        return "world rejected"
    if "FATAL" in log or "lifecycle failure" in log or "[ERROR]" in log or "model rejected path=" in log:
        return "runtime failure"
    if re.search(r"unresolved material name=(textures|models|icons|sprites)/\S+ .*noDraw=0", log):
        return "unresolved surface"
    return ""


def verify_arenas(root, app, maps):
    """Build a local Release copy, then rotate arenas without a loose material cache."""
    names = [name for name in maps if name.startswith("arena")]
    if len(names) != 22:
        raise ValueError(f"Expected all 22 free arenas, got {len(names)}")
    if any(re.search(r"^  (shader|texture)\s+", line) and "[no BSP surface]" not in line
           for name in names for line in maps[name].splitlines()):
        raise ValueError("Unresolved arena surface in strict.log")
    packed = root / "packed"
    packed.mkdir()
    bundle = packed / app.name
    shutil.copytree(app, bundle)
    base = bundle / "Contents/Resources/base"
    archive = base / "pax21.sw3z"
    if (base / "materials").exists() or {p.name for p in base.glob("*.sw3z")} != PACKS - {"pax01.sw3z"}:
        raise ValueError("Expected a clean app bundle with only the three pax21 packages")
    for name in PACKS - {"pax01.sw3z"}:
        if (base / name).read_bytes() != (root / "Contents/Resources/base" / name).read_bytes():
            raise ValueError(f"App changed since the audit ({name})")
    stage = packed / "shared"
    subprocess.run([SW3Z, "x", archive, stage], check=True, stdout=subprocess.DEVNULL)
    target = stage / "materials/cooked"
    if target.exists():
        shutil.rmtree(target)  # Discard built catalogs in the isolated legacy replay.
    target.mkdir(parents=True)
    for i, name in enumerate(maps):
        if name not in names:
            continue
        cook = read_log(root / f"cook{i}/test.log", name)
        release = read_log(root / f"release{i}/test.log", name)
        failure = material_failure(cook) or material_failure(release)
        if "projectCookMaterials: published" not in cook or failure:
            raise ValueError(f"Cannot publish {name} ({failure or 'missing catalog'})")
        for source in (root / f"cook{i}/home/base/materials/cooked").iterdir():
            if source.suffix not in (".wrmat", ".wrmatpkg", ".wrmatref"):
                raise ValueError(f"Unexpected product {source}")
            dest = target / source.name
            if dest.exists() and dest.read_bytes() != source.read_bytes():
                raise ValueError(f"Conflicting material {source.name}")
            shutil.copyfile(source, dest)
    manifest = base / "pax21.sw3z.manifest.json"
    version = json.loads(manifest.read_text())["version"]
    subprocess.run([SW3Z, "a", archive, stage], check=True, stdout=subprocess.DEVNULL)
    subprocess.run([SW3Z, "manifest", "create", "--id", "q3now.content.core", "--version", version,
                    "--owner", "q3now", "--role", "shared", "--os", "any", "--arch", "any",
                    "--abi", "wired-content-v1", "--provides", "q3now.content",
                    "--file", f"pax21.sw3z={archive}", "--out", manifest], check=True)
    subprocess.run([SW3Z, "manifest", "validate", *sorted(base.glob("*.sw3z.manifest.json"))], check=True)
    # Revisit the first map after every other world has been retired.
    probe(root, bundle, None, len(maps), names[0], False, names[1:] + names[:1])
    log = read_log(root / "rotation/test.log", names[0])
    expected = names + names[:1]
    if (re.findall(r"FIRST GAMEPLAY FRAME mapname=maps/(\w+)\.bsp", log) != expected
            or re.findall(r"VERIFIED_(\w+)", log) != expected
            or material_failure(log)):
        raise ValueError(f"Check rotation/test.log ({material_failure(log)})")
    print(f"Packed Release rotation passed for {len(names)} arenas")


def table(out, name, header, rows):
    with (out / (name + ".csv")).open("w", newline="") as file:
        writer = csv.writer(file, lineterminator="\n")
        writer.writerow(header.split())
        writer.writerows(rows)


def q1_inventory(data, out):
    actors = defaultdict(set)
    for path in (data / "maps").glob("*.bsp"):
        raw = path.read_bytes()
        if raw[:4] != struct.pack("<i", 29):
            continue
        start, size = struct.unpack_from("<ii", raw, 4)
        for entity in re.findall(rb'"classname"\s*"monster_(\w+)"', raw[start:start + size]):
            name = entity.decode()
            actors[{"army": "soldier", "demon1": "demon"}.get(name, name)].add(path.stem)
    extras = ["progs/end1.mdl", "sound/misc/runekey.opus",
              "characters/visor/models/visor_natural.iqm",
              "characters/bastion/models/bastion_natural.iqm", "video/mpteam3.roq"]
    table(out, "checks", "path present_in_free",
          [(path, int((data / path).is_file())) for path in extras])
    recipe = (PIPELINE / "q1_retail.go").read_text()
    optional = re.findall(r'\{"[^"]+", "([^"]+)", \d+\}', recipe)
    counts = re.search(r'range \[\]int\{([\d, ]+)\}', recipe)[1]
    optional.extend(f"maps/e{e}m{m}.bsp" for e, count in enumerate(counts.split(","), 2)
                    for m in range(1, int(count) + 1))
    if len(set(optional)) != len(optional) or "maps/end.bsp" not in optional:
        raise ValueError("Check the Q1 retail recipe")
    table(out, "optional", "pax05_path present_in_free",
          [(path, int((data / path).is_file())) for path in sorted(optional)])
    rows = []
    for name in sorted(set(actors) | {p.split("/")[1] for p in optional if p.startswith("characters/")}):
        folder = data / "characters" / name
        lua = re.sub(r"--.*", "", (folder / "main.lua").read_text())
        sounds = set(re.findall(r'"(sound/[^"]+\.opus)"', lua))
        absent = sorted(path for path in sounds if not (data / path).is_file())
        rows.append([name, " ".join(sorted(actors[name])), int((folder / "models/body.mdl").is_file()),
                     len(sounds), " ".join(absent)])
    table(out, "monsters", "character maps body_present sound_paths absent_paths", rows)


def stem(path):
    return re.sub(r"\.(tga|jpg|jpeg|png|wav|opus|ogg)$", "", path.lower())


def inventory(root, audit, maps):
    out = root / "report"
    out.mkdir(exist_ok=True)
    inputs = []
    for pack in sorted((root / "Contents/Resources/base").glob("*.sw3z")):
        with pack.open("rb") as file:
            inputs.append([pack.name, pack.stat().st_size, hashlib.file_digest(file, "sha256").hexdigest()])
    if {row[0] for row in inputs} != PACKS:
        raise ValueError("Unexpected input packages")
    table(out, "inputs", "archive bytes sha256", inputs)
    candidates = defaultdict(list)
    for pack in ("pax02", "pax04"):
        source = (PIPELINE / f"proc_q3copy_entries_{pack}.go").read_text()
        for path in set(map(stem, re.findall(r'^\s*"([^"]+)":\s*\{', source, re.M))):
            candidates[path].append(pack)
    groups = defaultdict(list)
    runtime = defaultdict(set)
    rows = []
    for i, (name, block) in enumerate(maps.items()):
        counts = Counter()
        for kind, raw in re.findall(r"^  (shader|texture|sound|music)\s+(.+)$", block, re.M):
            path, _, substitute = raw.partition(" -> ")
            path = path.removesuffix(" [no BSP surface]").replace("\\", "/").lower()
            usage = "unused" if "[no BSP surface]" in raw else kind
            counts[usage] += 1
            groups[kind, path, usage, substitute, " ".join(candidates[stem(path)])].append(name)
        if sum(counts.values()) != int(re.search(r"missing:\s+(\d+)", block)[1]):
            raise ValueError(f"Unclassified references on {name}")
        cook = read_log(root / f"cook{i}/test.log", name)
        release = read_log(root / f"release{i}/test.log", name)
        rejected = re.search(r"world material rejected map=\S+ shader=(\S+)", cook)
        invalid = re.search(r"material project cook rejected: reason=\d+ shader=\d+ '([^']+)'", cook)
        shader = (rejected or invalid)[1] if rejected or invalid else ""
        images = re.findall(r"material '([^']+)': unresolved stage image '([^']+)'", cook)
        status = material_failure(release) or "accepted"
        published = "projectCookMaterials: published" in cook
        if not published and not shader and not material_failure(cook):
            raise ValueError(f"Unknown cook failure on {name}")
        rows.append([name, *(counts[k] for k in ("shader", "texture", "unused", "music", "sound")),
                     "published" if published else "failed", shader, dict(images).get(shader, ""), status])
        for material, image, nodraw in re.findall(
                r"unresolved material name=(\S+) image=(\S*) .*?noDraw=(\d)", release):
            runtime["noDraw" if nodraw == "1" else "material", material, image].add(name)
        for path in re.findall(r"(characters/\S+) not found, using default", release):
            runtime["default sound", path, ""].add(name)
    table(out, "maps", "map shader texture unused music sound cook failed_shader stage_image release", rows)
    table(out, "references", "kind path usage substitute recipe_match maps",
          [(*key, " ".join(names)) for key, names in sorted(groups.items())])
    table(out, "runtime", "diagnostic path image maps",
          [(*key, " ".join(sorted(names))) for key, names in sorted(runtime.items())])
    q1_inventory(root / "data", out)
    print(audit.split("extract-meta aggregate:")[-1].strip())
    print(Counter(row[-1] for row in rows))


def prepare_free_pack(root, app, profile):
    """Replay the launcher's offline setup with the same user's existing consent."""
    accepted = json.loads((profile / "settings.json").read_text()).get("eulaAcceptedAt")
    if not accepted:
        raise ValueError("The launcher profile has no recorded demo EULA acceptance")
    root.mkdir(parents=True, exist_ok=False)
    dest = root / "wired" / profile.name
    cache = dest / "downloaded"
    cache.mkdir(parents=True)
    (dest / "settings.json").write_text(json.dumps({"eulaAcceptedAt": accepted}))
    for name in ("id-quakepack.zip", "visor-v2-35e777204ff12090.delta",
                 "bastion-v2-47535974e4d80aca.delta"):
        shutil.copyfile(profile / "downloaded" / name, cache / name)
    env = dict(os.environ, HOME=str(root), WIRED_VISOR_PATCH_URL="offline:",
               WIRED_BASTION_PATCH_URL="offline:")
    for action in ("download", "import"):
        with (root / f"{action}.log").open("w") as log:
            subprocess.run([app / "Contents/MacOS/q3now-launcher", "assets", action],
                           cwd=root, env=env, check=True, stdout=log, stderr=subprocess.STDOUT)
    pack = dest / "base/pax01.sw3z"
    if list(pack.parent.glob("*.sw3z")) != [pack]:
        raise ValueError(f"Unexpected launcher output in {pack.parent}")
    print(pack)


def verify_package(root, app, packages, free):
    sys.path.insert(0, str(REPO / "apps/q3now/tools"))
    from free_materials import ARENAS, CAMPAIGN, MAPS, check_content

    root.mkdir(parents=True, exist_ok=False)
    bundle = root / "test.app"
    binary = bundle / "Contents/MacOS"
    shutil.copytree(app / "Contents/MacOS", binary)
    base = bundle / "Contents/Resources/base"
    base.mkdir(parents=True)
    for name in sorted(PACKS):
        if name == "pax01.sw3z":
            shutil.copyfile(free, base / name)
        else:
            shutil.copyfile(packages / name, base / name)
            manifest = name + ".manifest.json"
            shutil.copyfile(packages / manifest, base / manifest)
    subprocess.run([SW3Z, "manifest", "validate", *sorted(base.glob("*.manifest.json"))], check=True)
    check_content(SW3Z, base / "pax01.sw3z")
    modes = verify_free_assets(root, bundle, ARENAS, MAPS)
    verify_player_menu(root, bundle)
    verify_pickup_hud(root, bundle)
    verify_runes(root, bundle)
    for label, mode in [("Campaign", None)] + [(label, int(n)) for label, n in modes]:
        menu_probe(root, bundle, mode)
        check_menu(root / ("campaign" if mode is None else f"host{mode}"), mode)
        print(f"Menu passed: {label}", flush=True)
    listing = subprocess.check_output([SW3Z, "l", base / "pax21.sw3z"], text=True)
    for ext in ("wrmatref", "wrmatpkg"):
        if len(re.findall(rf"^materials/cooked/\S+\.{ext}\s", listing, re.M)) != len(MAPS):
            raise ValueError(f"Incomplete {ext} set in pax21")
    for i, names in enumerate((ARENAS, CAMPAIGN)):
        run = root / names[0]
        expected = list(names + names[:1])
        probe(run, bundle, None, i, names[0], False, expected[1:], audio=True)
        path = run / "rotation/test.log"
        log = read_log(path, names[0])
        check_audio(log, root / "data", names == ARENAS)
        frames = re.findall(r"FIRST GAMEPLAY FRAME mapname=maps/(\w+)\.bsp", log)
        completed = re.findall(r"VERIFIED_(\w+)", log)
        pending = expected[len(completed):len(completed) + 1]
        if (frames != expected or completed != expected
                or "FS startup: 0 cached pak(s)" not in log
                or "WiredUI: initialized" not in log or material_failure(log)
                or (run / "rotation/home/base/materials").exists()):
            raise ValueError(f"Check {path} near {pending or frames[-1:]} ({material_failure(log)})")
        print(f"Release passed {len(names)} maps and returned to {names[0]}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--app", type=Path, default=Path("/Applications/q3now-preview.app"))
    parser.add_argument("--profile", type=Path, default=Path.home() / "wired/q3now-preview")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--prepare-free-pack", action="store_true",
                      help="replay launcher setup using only cached ZIP and verified patches")
    mode.add_argument("--verify-package", type=Path, metavar="DIR",
                      help="test packaged catalogs and WASM with a clean Release Metal install")
    parser.add_argument("--free-pack", type=Path)
    mode.add_argument("--metal-debug", type=Path)
    mode.add_argument("--report-only", action="store_true")
    parser.add_argument("--verify-arenas", action="store_true",
                        help="pack the new arena catalogs and test Release map changes")
    args = parser.parse_args()
    root, app = args.output.resolve(), args.app.resolve()
    if args.prepare_free_pack:
        return prepare_free_pack(root, app, args.profile.resolve())
    if args.verify_package:
        free = args.free_pack or args.profile / "base/pax01.sw3z"
        return verify_package(root, app, args.verify_package.resolve(), free.resolve())
    if not args.report_only:
        if not args.metal_debug.is_file():
            parser.error("Missing Debug Metal module")
        prepare(root, app, args.profile.resolve())
    audit = read_log(root / "strict.log")
    blocks = re.split(r"^extract-meta: (\w+)$", audit, flags=re.M)
    maps = dict(zip(blocks[1::2], blocks[2::2]))
    if not maps or len(maps) != int(re.search(r"extract-meta aggregate:\s+maps:\s+(\d+)", audit)[1]):
        raise ValueError("Incomplete map audit")
    if "b_explob" in maps and not re.search(r"unresolved:\s+0\b", maps.pop("b_explob")):
        raise ValueError("Check explosive brush model dependencies")
    if not args.report_only:
        for i, name in enumerate(maps):
            for cook in (True, False):
                probe(root, app, args.metal_debug.resolve(), i, name, cook)
    inventory(root, audit, maps)
    if args.verify_arenas:
        verify_arenas(root, app, maps)


if __name__ == "__main__":
    main()
