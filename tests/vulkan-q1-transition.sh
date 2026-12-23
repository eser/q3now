#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Run from the repository root on macOS arm64 with Release, q3now and png2raw built.
# Set RENDERER=metal or RENDERER=opengl to run the same checks on those native adapters.
# Pass --lighting for an E1M1 camera sweep with switch activation and explosive damage.
# Pass --doors to shoot both E1M1 split doors and the secret above the lift.
# Both maps call a BSP-local texture plat_top1. CA_ACTIVE alone also passes
# when the stale texture key rejects the second catalog and leaves a black frame.
set -euo pipefail
renderer=${RENDERER:-vulkan}
case "$renderer" in
    vulkan) marker='Initializing Vulkan display' ;;
    metal) marker='Initializing Metal display' ;;
    opengl) marker='Initializing OpenGL display' ;;
    *) echo "Unsupported native renderer $renderer" >&2; exit 2 ;;
esac
engine=${WIRED_BINARY:-$PWD/build/wired.arm64}
pack="$(cd "$(dirname "$engine")" && pwd)"
engine="$pack/$(basename "$engine")"
[[ -x "$engine" ]] || { echo "Missing Wired binary $engine" >&2; exit 1; }
content="${WIRED_CONTENT_ROOT:-$HOME/wired/q3now-preview}/base"
root="$(mktemp -d "$pack/q1-transition.XXXXXX")"
echo "Test artifacts in $root"
home="$root/home"
mkdir -p "$home/base" "$root/fixture.app/Contents/Resources/base"
install="$pack"
if [[ $(uname -s) == Darwin ]]; then
    install="$root/fixture.app"
    ln -s "$pack" "$install/Contents/MacOS"
fi
ln -s "$content/pax01.sw3z" "$content/materials" "$pack"/apps/q3now/*.sw3z "$home/base/"
mode=transition
cheats=0
case "${1:-}" in
    --doors|--lighting) mode=${1#--}; cheats=1; set -- e1m1 ;;
esac
if (( $# == 0 )); then set -- e1m7 e1m1 e1m7; fi
{
    echo 'wait 15'
    i=0
    for map in "$@"; do
        [[ "$map" =~ ^[a-zA-Z0-9_]+$ ]] || exit 2
        printf 'map %s\nwaitForMap\nwait 40\nscreenshot world%d png silent\nwait 10\n' "$map" "$i"
        i=$((i+1))
    done
    if [[ $mode == lighting ]]; then
        # Settle the spawn and camera before sampling. Keep the weapon
        # and the first muzzle flash outside the lighting measurements.
        echo 'cg_drawGun 0; team free; waitms 700; noclip; waitms 300'
        echo 'setviewpos 455 1960 -181 52 22; waitms 500'
        for yaw in 52 55 58 61 64 67 70 73; do
            printf 'setviewpos 455 1960 -181 %d 22\nwaitms 800\nscreenshot lift%d png silent\n' "$yaw" "$yaw"
        done
        echo 'g_debugDamage 1; cg_debugEvents 1'
        echo 'setviewpos 88 1944 -180 90 7; wait 40; noclip; wait 55; entitylist'
        echo 'screenshot crate png silent; wait 10; +attack; waitms 450; -attack; waitms 700; entitylist'
        echo 'noclip; setviewpos 548 2016 -164 180 -31; wait 40; noclip; waitms 500'
        echo '+attack; waitms 135; -attack; waitms 900; noclip; cg_debugEvents 0; g_debugDamage 0'
        echo 'setviewpos 455 1960 -136 52 24; wait 45; screenshot raised png silent'
        for yaw in 90 92 94 96; do
            printf 'setviewpos 480 -446 96 %d 26\nwait 30\nscreenshot pad%d png silent\n' "$yaw" "$yaw"
            printf 'setviewpos 416 1890 -140 %d 0\nwait 30\nscreenshot strip%d png silent\n' "$yaw" "$yaw"
        done
        echo 'setviewpos 24 576 21 180 0; wait 60'
        for i in {0..9}; do
            printf 'screenshot blink%d png silent\nwaitms %d\n' "$i" "$((50 + 13*i))"
        done
        echo 'setviewpos 0 576 28 180 0; wait 16; noclip; +forward; waitms 450; -forward'
        echo 'noclip; setviewpos 24 576 21 180 0; waitms 650; screenshot pressed png silent; wait 10'
    elif [[ $mode == doors ]]; then
        # Fire from beyond the proximity triggers, then shoot the secret from the lift.
        echo 'cg_drawGun 0; team free; waitms 700; noclip; waitms 300; cg_debugEvents 1; entitylist'
        for door in entrance outer panel; do
            case "$door" in
                entrance) echo 'setviewpos 480 576 28 180 0' ;;
                outer) echo 'setviewpos 128 1550 -180 90 0' ;;
                panel)
                    echo 'setviewpos 548 2016 -164 180 -31; wait 30; noclip; waitms 500'
                    echo '+attack; waitms 135; -attack; waitms 1000; noclip; setviewpos 544 2138 -100 90 0' ;;
            esac
            echo "wait 40; noclip; waitms 400; screenshot ${door}closed png silent; wait 6"
            echo "echo fire-$door"
            echo '+attack; waitms 220; -attack; waitms 620'
            if [[ $door == panel ]]; then echo 'waitms 2900'; fi
            echo "screenshot ${door}open png silent; wait 10; noclip"
        done
    fi
    echo quit
} >"$home/base/transition.cfg"
WIRED_TEST_HIDDEN=1 SDL_MAC_BACKGROUND_APP=1 python3 tests/run-with-timeout.py \
    --timeout "$((30 + 30 * $#))" --kill-after 5 --cwd "$pack" --stdout "$root/log" -- "$engine" \
    +set fs_homepath "$home" +set fs_installpath "$install" +set cl_startApp q3now \
    +set com_automated 1 +set com_noHardReboot 1 +set com_maxfpsUnfocused 0 \
    +set sv_cheats "$cheats" +set vm_game 1 +set vm_cgame 1 +set sv_pure 0 +set g_autoBots 0 +set g_minPlayers 0 \
    +set s_initsound 0 +set s_volume 0 +set net_ip 127.0.0.1 +set net_port 0 \
    +set cl_renderer "$renderer" +set r_fullscreen 0 +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 \
    +set log_file_severity DEBUG +exec transition.cfg
grep -q "$marker" "$root/log"
if [[ $renderer != vulkan ]] && grep -q 'Initializing Vulkan display' "$root/log"; then
    echo "Unexpected Vulkan fallback during $renderer test" >&2
    exit 1
fi
if grep -E 'RAL frontend submission rejected|catalog material=|material catalog rejected|material resource rejected' "$root/log"; then
    exit 1
fi
python3 - "$root" "$mode" "$@" <<'PY'
import pathlib, re, subprocess, sys
root = pathlib.Path(sys.argv[1])
loaded = re.findall(r"FIRST GAMEPLAY FRAME mapname=maps/(\w+)\.bsp", (root / "log").read_text(errors="replace"))
if loaded != sys.argv[3:]:
    sys.exit(f"Unexpected load order: {loaded}")
for i, name in enumerate(loaded):
    shot = root / f"home/base/screenshots/world{i}.png"
    pixels = subprocess.check_output(["tools/png2raw/png2raw", "--size", "160x90", shot])
    # Ignore the console and HUD at the top and bottom.
    center = pixels[20*160*3:70*160*3]
    if sum(value > 8 for value in center) < len(center) // 20:
        sys.exit(f"Blank world in {shot}")
    print(f"PASS {i} {name}")
if sys.argv[2] != "transition":
    def sample(tag):
        shot = root / f"home/base/screenshots/{tag}.png"
        data = subprocess.check_output(["tools/png2raw/png2raw", "--size", "320x180", shot])
        return [data[i:i+3] for i in range(0, len(data), 3)]

    if sys.argv[2] == "doors":
        log = (root / "log").read_text(errors="replace")
        doors = re.findall(r"(\d+):ET_MOVER +q1_func_door health=0\s*$", log, re.M)
        panels = re.findall(r"(\d+):ET_MOVER +q1_func_door_secret health=10000", log)
        if len(doors) != 4 or len(panels) < 2:
            sys.exit("Unexpected E1M1 split door or secret panel list")
        for name, entity in zip(("entrance", "outer", "panel"), (doors[0], doors[2], panels[1])):
            sounds = list(re.finditer(rf"ent:\s*{entity}\s+event:.*EV_GENERAL_SOUND", log))
            fire = log.find(f"fire-{name}")
            if len(sounds) < 2 or fire < 0 or "EV_FIRE_WEAPON_PRI" not in log[fire:sounds[0].start()]:
                sys.exit(f"{name} did not start and finish travel after firing")
            before, after = sample(name+"closed"), sample(name+"open")
            changed = sum(max(abs(a-b) for a,b in zip(before[i], after[i])) > 20
                          for y in range(65,115) for i in range(y*320+140,y*320+180))
            if changed < 400:
                sys.exit(f"{name} remained closed ({changed} changed pixels)")
            print(f"PASS {name} opened ({changed} changed pixels)")
        sys.exit(0)

    def red_mean(tag, x, y, width, height):
        pixels = sample(tag)
        return sum(pixels[row*320+col][0] for row in range(y, y+height)
                   for col in range(x, x+width)) / (width*height)

    # The lowered brush must reveal the wall shadow baked into the floor.
    # Compare to the adjacent lit floor to tolerate backend exposure.
    lift = [red_mean(f"lift{yaw}", 262, 96, 32, 25) for yaw in range(52, 74, 3)]
    floor = [red_mean(f"lift{yaw}", 201, 96, 32, 25) for yaw in range(52, 74, 3)]
    if any(lit < 4 or shade > 0.85 * lit for lit,shade in zip(floor,lift)):
        sys.exit(f"Missing wall shadow on lowered lift: {list(zip(floor,lift))}")
    # Sample the casing above the emissive symbol, before any muzzle flash.
    if red_mean("crate", 151, 65, 18, 26) < 10:
        sys.exit("Dark explosive casing")
    crate = sample("crate")
    if sum(r > 120 and r > 2*g for y in range(89,124)
           for r,g,b in crate[y*320+143:y*320+177]) < 30:
        sys.exit("Missing explosive model or emission")
    print("PASS Q1 lift shadow and prop lightmap")

    log = (root / "log").read_text(errors="replace")
    trigger = re.search(r"(\d+):ET_GENERAL +q1_trigger_multiple health=\d+ target=t4\b", log)
    if not trigger or not re.search(rf"client:{trigger[1]} health:\d+ damage:8", log):
        sys.exit("Shot missed the wall switch controlling the lift")
    mover = re.search(r"(\d+):ET_MOVER +q1_func_door health=\d+ targetname=t4\b", log)
    if not mover or len(re.findall(rf"ent:\s*{mover[1]}\s+event:.*EV_GENERAL_SOUND", log)) < 2:
        sys.exit("Lift did not report both travel start and arrival")
    if red_mean("raised", 200, 86, 80, 32) < 12:
        sys.exit("Missing raised lift side after wall trigger hit")
    print("PASS Q1 shootable wall trigger and raised lift")
    crates = re.findall(r"(\d+):ET_MOVER +q1_misc_explobox health=\d+", log)
    if len(crates) != 1 or not all(f"client:{crates[0]} health:{hp} damage:8" in log for hp in (20,12,4)):
        sys.exit(f"Expected three hits and removal of one explosive box: {crates}")
    if log.count("free-air 1 at 88 2072 -176") != 1 or not re.search(r"client:0 health:100 damage:[1-9]", log):
        sys.exit("Expected one free-air explosion and splash damage")
    print("PASS Q1 explosive box damage, blast and removal")

    for yaw in (90, 92, 94, 96):
        pad = sample(f"pad{yaw}")
        strip = sample(f"strip{yaw}")
        # Count both red banks and the two vertical tubes, excluding HUD text.
        red = sum(r > 160 and g < 120 and b < 130 for r,g,b in pad[85*320:150*320])
        rows = sum(any(r > 145 and g > 135 for r,g,b in strip[y*320+100:y*320+220])
                   for y in range(20,160))
        if red < 230 or rows < 85:
            sys.exit(f"Missing emission at yaw {yaw}: {red} red pixels, {rows} lit rows")
    center = 90*320 + 160
    levels = [sample(f"blink{i}")[center][0] for i in range(10)]
    if min(levels) >= 120 or max(levels) <= 150:
        sys.exit(f"Expected both idle phases: {levels}")
    r,g,b = sample("pressed")[center]
    if "button pressed:" not in (root / "log").read_text(errors="replace") or not (g > 40 and g > 2*b and g > r*0.6):
        sys.exit(f"Missing pressed switch state: {r,g,b}")
    print("PASS Q1 fullbright sweep, idle blink and pressed switch")
PY
