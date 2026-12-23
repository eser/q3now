#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Run from the repository root on macOS arm64 with Release, q3now and png2raw built.
# Both maps call a BSP-local texture plat_top1. CA_ACTIVE alone also passes
# when the stale texture key rejects the second catalog and leaves a black frame.
set -euo pipefail
pack="$PWD/build"
content="${WIRED_CONTENT_ROOT:-$HOME/wired/q3now-preview}/base"
root="$(mktemp -d "$pack/q1-transition.XXXXXX")"
echo "Test artifacts in $root"
home="$root/home"
mkdir -p "$home/base" "$root/fixture.app/Contents/Resources/base"
ln -s "$pack" "$root/fixture.app/Contents/MacOS"
ln -s "$content/pax01.sw3z" "$content/materials" "$pack"/apps/q3now/*.sw3z "$home/base/"
if (( $# == 0 )); then set -- e1m7 e1m1 e1m7; fi
{
    echo 'wait 15'
    i=0
    for map in "$@"; do
        [[ "$map" =~ ^[a-zA-Z0-9_]+$ ]] || exit 2
        printf 'map %s\nwaitForMap\nwait 40\nscreenshot world%d png silent\nwait 10\n' "$map" "$i"
        i=$((i+1))
    done
    echo quit
} >"$home/base/transition.cfg"
WIRED_TEST_HIDDEN=1 SDL_MAC_BACKGROUND_APP=1 python3 tests/run-with-timeout.py \
    --timeout "$((30 + 30 * $#))" --kill-after 5 --cwd "$pack" --stdout "$root/log" -- "$pack/wired.arm64" \
    +set fs_homepath "$home" +set fs_installpath "$root/fixture.app" +set cl_startApp q3now \
    +set com_automated 1 +set com_noHardReboot 1 +set com_maxfpsUnfocused 0 \
    +set vm_game 1 +set vm_cgame 1 +set sv_pure 0 +set g_autoBots 0 +set g_minPlayers 0 \
    +set s_initsound 0 +set s_volume 0 +set net_ip 127.0.0.1 +set net_port 0 \
    +set cl_renderer vulkan +set r_fullscreen 0 +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 \
    +set log_file_severity DEBUG +exec transition.cfg
grep -q 'Initializing Vulkan display' "$root/log"
if grep -E 'RAL frontend submission rejected|catalog material=|material catalog rejected|material resource rejected' "$root/log"; then
    exit 1
fi
python3 - "$root" "$@" <<'PY'
import pathlib, re, subprocess, sys
root = pathlib.Path(sys.argv[1])
loaded = re.findall(r"FIRST GAMEPLAY FRAME mapname=maps/(\w+)\.bsp", (root / "log").read_text(errors="replace"))
if loaded != sys.argv[2:]:
    sys.exit(f"Unexpected load order: {loaded}")
for i, name in enumerate(loaded):
    shot = root / f"home/base/screenshots/world{i}.png"
    pixels = subprocess.check_output(["tools/png2raw/png2raw", "--size", "160x90", shot])
    # Ignore the console and HUD at the top and bottom.
    center = pixels[20*160*3:70*160*3]
    if sum(value > 8 for value in center) < len(center) // 20:
        sys.exit(f"Blank world in {shot}")
    print(f"PASS {i} {name}")
PY
