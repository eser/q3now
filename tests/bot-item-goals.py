#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Run after make package-q3now on macOS arm64. --web-output writes a private
browser gamesv side module for the WebGPU probe, without changing shipping files.
"""
import argparse
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
CONTENT = Path(os.getenv("WIRED_CONTENT_ROOT", Path.home() / "wired/q3now-preview"))
SOURCE = Path(__file__).resolve().with_name("bot_item_goals.c")


def commands(target):
    return subprocess.check_output(["ninja", "-t", "commands", target], cwd=BUILD, text=True).splitlines()


def web_module(output, tmp, missionpack):
    args = shlex.split(commands("browser-content/gamesv_wasm32.wasm")[-1].split("&&")[-1])
    rsp = BUILD / "wired_web_gamesv_sources.rsp"
    sources = rsp.read_text().splitlines()
    sources[sources.index(str(ROOT / "apps/q3now/src/gamesv/g_items.c"))] = str(SOURCE)
    private = tmp / "sources.rsp"
    private.write_text("\n".join(sources) + "\n")
    args[args.index("@" + str(rsp))] = "@" + str(private)
    if missionpack:
        args.insert(-2, "-DMISSIONPACK")
    args[args.index("-o") + 1] = str(output.resolve())
    subprocess.run(args, cwd=BUILD, check=True)


def native_module(root, base):
    cmds = commands("gamesv_base")
    args = shlex.split(next(c for c in cmds if c.endswith("/g_items.c")))
    old = args[args.index("-o") + 1]
    obj = str(root / "items.o")
    subprocess.run(args[:args.index("-MD")] + ["-o", obj, "-c", SOURCE], cwd=BUILD, check=True)
    lib = "base/gamesv_arm64.dylib"
    link = shlex.split(next(c for c in cmds if "-o " + lib in c).split("&&")[1])
    link[link.index(old)] = obj
    link[link.index(lib)] = str(base / Path(lib).name)
    subprocess.run(link, cwd=BUILD, check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--web-output", type=Path)
    parser.add_argument("--missionpack", action="store_true", help="Build web gamesv with Portal and Harvester")
    args = parser.parse_args()
    if args.missionpack and not args.web_output:
        parser.error("--missionpack requires --web-output")
    with tempfile.TemporaryDirectory(prefix="item-goals-", dir=BUILD) as tmp:
        root = Path(tmp)
        if args.web_output:
            web_module(args.web_output, root, args.missionpack)
            return
        subprocess.run(["ninja", "gamesv_base", "wired-headless.arm64"], cwd=BUILD, check=True)
        base = root / "Contents/Resources/base"
        base.mkdir(parents=True)
        engine = root / "Contents/MacOS/wired-headless.arm64"
        engine.parent.mkdir()
        shutil.copy2(BUILD / engine.name, engine)
        (base / "pax01.sw3z").symlink_to((CONTENT / "base/pax01.sw3z").resolve(strict=True))
        (base / "pax21.sw3z").symlink_to(BUILD / "base/pax21.sw3z")
        native_module(root, base)
        cmd = [engine, "+set", "fs_homepath", root / "home", "+set", "fs_installpath", root]
        cmd += shlex.split("+set net_ip 127.0.0.1 +set net_port 0 +set sv_pure 0 +set vm_game 0 "
                           "+set s_volume 0 +set s_initsound 0 +set com_automated 1 +set bot_enable 1 "
                           "+set g_autoBots 0 +map arena17 +wait 40 +quit")
        proc = subprocess.run(cmd, cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                              text=True, errors="replace", timeout=60)
        if proc.returncode or "PASS item goals" not in proc.stdout or "FAIL item goals" in proc.stdout:
            raise SystemExit(proc.stdout[-3000:])
        print(next(line for line in proc.stdout.splitlines() if "PASS item goals" in line))


if __name__ == "__main__":
    main()
