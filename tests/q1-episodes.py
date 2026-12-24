#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Test locally owned Q1 episode maps with a private macOS arm64 server."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import re
import runpy
import shlex
import shutil
import socket
import struct
import subprocess
import tempfile

tools = runpy.run_path(str(Path(__file__).with_name("monster-poses.py")))
build, content = tools["BUILD"], tools["CONTENT"]
pakdir = Path(os.getenv("WIRED_Q1_ID1", content.parent / "_eser/bare-gamedata/q1/Id1"))


chain = ["start"]
for episode, last, branch in [(1, 7, 4), (2, 6, 3), (3, 6, 4), (4, 7, 5)]:
    for number in range(1, last+1):
        chain.append(f"e{episode}m{number}")
        if number == branch:
            chain.append(f"e{episode}m{last+1}")
    chain.append("start")
chain.append("end")


def maps():
    for pak in ("PAK0.PAK", "PAK1.PAK"):
        data = (pakdir / pak).read_bytes()
        if data[:4] != b"PACK":
            raise ValueError(f"invalid archive {pak}")
        offset, size = struct.unpack_from("<ii", data, 4)
        for path, start, length in struct.iter_unpack("<56sii", data[offset:offset+size]):
            match = re.fullmatch(rb"maps/(start|end|e[1-4]m[1-9])\.bsp", path.split(b"\0")[0])
            if match:
                yield match[1].decode(), data[start:start+length]


def entities(data):
    offset, size = struct.unpack_from("<ii", data, 4)
    for block in re.findall(rb"\{([^{}]+)\}", data[offset:offset+size]):
        ent = dict(re.findall(r'"([^"]+)"\s*"([^"]*)"', block.decode("latin1")))
        if not (int(ent.get("spawnflags", 0)) & 512):
            yield ent


def fast_server(root, exe):
    # Drop wall-clock sleeps after baking. Preserve 20 ms simulation steps.
    cmds = subprocess.check_output(["ninja", "-t", "commands", exe.name], cwd=build, text=True).splitlines()
    args = shlex.split(next(c for c in cmds if c.endswith("/qcommon/common.c")))
    src = Path(args[-1])
    old = args[args.index("-o")+1]
    unit = root / "common.c"
    anchor = "minUsec = SV_FrameMsec() * 1000;"
    assert src.read_text().count(anchor) == 1
    unit.write_text(src.read_text().replace(anchor, "extern int Nav_IsReady(void); minUsec = Nav_IsReady() ? 0 : SV_FrameMsec() * 1000;"))
    obj = root / "common.o"
    subprocess.run(args[:args.index("-MD")] + ["-I", src.parent, "-o", obj, "-c", unit], cwd=build, check=True)
    link = shlex.split(cmds[-1].split("&&")[1])
    link[link.index(old)] = obj
    link[link.index(exe.name)] = exe
    subprocess.run(link, cwd=build, check=True)


def prepare(root):
    base = root / "Contents/Resources/base"
    base.mkdir(parents=True)
    exe = root / "Contents/MacOS/wired-headless.arm64"
    exe.parent.mkdir()
    (root / "system").symlink_to(build / "system")
    for name in ("pax01.sw3z", "pax05.sw3z"):
        package = content / name
        if name == "pax05.sw3z":
            package = Path(os.getenv("WIRED_Q1_RETAIL", package))
        (base / name).symlink_to(package.resolve(strict=True))
    for p in (build / "base").glob("pax21*.sw3z"):
        shutil.copy2(p, base)
    fast_server(root, exe)
    tools["module"](root, base, "gamesv", "g_main.c", [
        ("void G_RunFrame( int levelTime ) {", '#include "q1_episodes.inc"\nvoid G_RunFrame( int levelTime ) {'),
        ("CheckDuel();", "wired_episode_frame();\n\tCheckDuel();"),
    ])
    return exe


def run(root, exe, name, mode, out):
    home = root / (name + "-" + mode)
    home.mkdir(exist_ok=True)
    with socket.socket() as sock:
        sock.bind(("127.0.0.1", 0))
        port = sock.getsockname()[1]
    args = [exe, "+set", "fs_homepath", home, "+set", "fs_basepath", root, "+set", "fs_installpath", root]
    args += (f"+set net_ip 127.0.0.1 +set net_port {port} +set sv_pure 0 +set vm_game 0 "
             "+set com_automated 1 +set com_noHardReboot 1 +set g_autoBots 0 +set g_minPlayers 0 "
             "+set s_initsound 0 +set s_volume 0 +set s_musicVolume 0 +set g_skill 3 "
             "+set sv_fps 50 +set fixedtime 20 +set bot_enable 1 +set sv_maxclients 4 "
             "+set g_gameflags 1 +set g_q1ServerFlags 0 +set sv_seed 41 +set sv_cheats 1 "
             f"+set episodeMap {name} +set episodeMode {mode} +map {name}").split()
    if mode.startswith("hub"):
        args[args.index("g_q1ServerFlags")+1] = mode[3:]
        args[args.index("sv_maxclients")+1] = "1"
    if mode == "chain":
        args[1:1] = ["+set", "episodeRoute", ",".join(chain), "+set", "episodeHop", "0"]
    path = out / f"{name}-{mode}.log"
    with path.open("w") as f:
        try:
            result = subprocess.run(args, cwd=root, stdout=f, stderr=subprocess.STDOUT, timeout=600 if mode == "chain" else 180)
        except subprocess.TimeoutExpired:
            raise RuntimeError(f"{path}: server timeout") from None
    result.check_returncode()


def count(inventory, name):
    classes = [e["classname"] for e in inventory[name]]
    return sum(c.startswith("monster_") for c in classes), classes.count("trigger_secret")


def verify(path, name, mode, inventory):
    log = path.read_text(errors="replace")

    def check(ok, message):
        if not ok:
            raise ValueError(f"{path}: {message}")

    check("==== ShutdownGame ====" in log and not re.search(r"EP missed|\[ERROR|FATAL", log), "server or probe failure")
    exits = re.findall(r"exit reached: bot=(\d+) -> map=(\w+)", log)
    loads = re.findall(r"EP loaded (\w+) (\d+)", log)
    issues = []
    if mode == "encounter":
        check("EP play 15000 " in log or exits, "short encounter")
        match = re.search(r"EP encounter (\d+) (\S+)", log)
        check(match and "Directive sent to" in log, "no placement or order")
        tail = log[match.end():]
        target = match[1]
        battle = bool(re.search(rf"monster {target}: .* -> battle", tail))
        killed = f"monster {target} killed by 1 " in tail
        print(name, match[2], target, "battle", battle, "bot kill", killed)
        return [] if battle else ["target did not enter battle"]
    if mode == "play":
        samples = re.findall(r"EP play (\d+) (\d+) (\d+) (\d+) (\d+) \(([^)]+)\)", log)
        check(samples and "Directive sent to" in log, "missing bot or order")
        ms, killed, spawned, found, secrets, pos = samples[-1]
        check((int(spawned), int(secrets)) == count(inventory, name), "unexpected spawn counts")
        if exits:
            dest = exits[0][1]
            check(exits == [("1", dest)] and dest in destinations(inventory[name]), "wrong exit")
            check(set(loads) == {(dest, str(count(inventory, dest)[0]))}, "wrong destination")
        else:
            check(not loads and int(ms) >= 120000, "short run")
            dest = "timeout"
            issues.append("no exit")
        if found != secrets:
            issues.append("secrets remaining")
        kills = len(re.findall(r"monster \d+ killed by 1 ", log))
        battles = len(set(re.findall(r"monster (\d+): .* -> battle", log)))
        print(f"{name} battle={battles} botKills={kills}/{killed} secrets={found}/{secrets} {pos} {dest}")
        return issues

    hubs = re.findall(r"EP hub (\d+) (\d+) (\d+) \(([^)]+)\)", log)

    def hub(flags):
        origin = "544 1536 41" if flags else "544 288 41"
        return str(flags), str(flags), str(int(flags != 15)), origin

    if mode.startswith("hub"):
        check(hubs == [hub(int(mode[3:]))] * 2, f"hub state {hubs}")
        check("EP registered 3" in log, "retail doors did not open")
        print(mode, hubs[0])
        return []
    if mode == "chain":
        visits = re.findall(r"EP chain (\d+) (\w+)", log)
        check(visits == [(str(i), n) for i, n in enumerate(chain)], "wrong itinerary")
        route = chain
    else:
        check(set(loads) == {(mode, str(count(inventory, mode)[0]))}, "destination not loaded")
        route = [name, mode]
    check(exits == [("0", n) for n in route[1:]], "unexpected transition")
    rows = re.findall(r"EP contacts ([0-9 ]+)", log)
    check(len(rows) == len(route)-1, "missing contact data")
    flags = 0
    expected_hubs = []
    pickups = []
    for src, row in zip(route, rows):
        if src == "start":
            expected_hubs.append(hub(flags))
        monsters, secrets = count(inventory, src)
        values = list(map(int, row.split()))
        check(values[:5] == [monsters, monsters, secrets, secrets, secrets], f"{src} counts {values}")
        for kind, actual in zip(("item_sigil", "func_bossgate"), values[5:], strict=True):
            expected = sum(e["classname"] == kind for e in inventory[src])
            if kind == "func_bossgate" and flags == 15:
                expected = 0
            if actual != expected:
                issues.append(f"{src} {kind} {actual}/{expected}")
        for entity in inventory[src]:
            if entity["classname"] == "item_sigil":
                bit = int(entity["spawnflags"]) & 15
                flags |= bit
                pickups.append((bit, flags))
    if route[-1] == "start":
        expected_hubs.append(hub(flags))
    check(hubs == expected_hubs, f"hub state {hubs}, expected {expected_hubs}")
    runes = re.findall(r"EP rune (\d+) (\d+) (\d+) (\d+)", log)
    check([(int(b), int(v)) for b, v, _, _ in runes] == pickups, f"runes {runes}")
    check(all(int(model) and used == "0" for _, _, model, used in runes), "missing model or repeated pickup")
    for src, models in {"e2m6": ["*75"], "e3m6": ["*60", "*61"]}.items():
        if src in route[:-1]:
            check(all(f"EP open {model}\n" in log for model in models), f"{src} rune doors")
    blocked = re.findall(r"EP obstructed (\S+)", log)
    print(name, mode, len(exits), "transitions", "obstructed", blocked, *issues)
    return issues


def destinations(entities):
    return [e["map"] for e in entities if e["classname"] == "trigger_changelevel"]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("names", nargs="*")
    parser.add_argument("--mode", choices=("play", "encounter", "contacts", "chain", "hub"), default="play")
    parser.add_argument("--verify-only", action="store_true")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--out", type=Path, default=build/"campaign41")
    args = parser.parse_args()
    inventory = {name: list(entities(data)) for name, data in maps()}
    episodes = sorted(set(chain) - {"start", "end"})
    if set(inventory) != set(chain):
        parser.error("expected both original PAKs, including START and END")
    edges = {(n, dest) for n in episodes + ["start"] for dest in destinations(inventory[n])}
    expected = set(zip(chain, chain[1:]))
    for i, n in enumerate(chain):
        if n in {"e1m8", "e2m7", "e3m7", "e4m8"}:
            expected.add((chain[i-1], chain[i+1]))
    if edges != expected:
        parser.error(f"unexpected BSP exit graph {edges ^ expected}")
    if args.mode in ("chain", "hub"):
        if args.names:
            parser.error("mode does not accept map names")
        cases = [("start", "chain")] if args.mode == "chain" else [("start", f"hub{i}") for i in range(16)]
    else:
        allowed = episodes + (["start"] if args.mode == "contacts" else [])
        if set(args.names) - set(allowed):
            parser.error("invalid source map")
        names = sorted(set(args.names or allowed))
        cases = ([(n, args.mode) for n in names] if args.mode != "contacts"
                 else sorted(edge for edge in edges if edge[0] in names))
    if not args.verify_only:
        args.out.mkdir(exist_ok=True, parents=True)
        with tempfile.TemporaryDirectory(prefix="episodes-", dir=build) as tmp:
            root = Path(tmp)
            exe = prepare(root)
            with ThreadPoolExecutor(args.jobs) as pool:
                list(pool.map(lambda case: run(root, exe, *case, args.out), cases))
    incomplete = errors = 0
    for name, mode in cases:
        try:
            incomplete += bool(verify(args.out / f"{name}-{mode}.log", name, mode, inventory))
        except (ValueError, OSError) as exc:
            print(exc)
            errors += 1
    print(f"{len(cases)} cases, {errors} errors, {incomplete} incomplete")
    raise SystemExit(2 if errors else int(bool(incomplete)))
