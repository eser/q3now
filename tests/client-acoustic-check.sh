#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# macOS hidden client from mac_probe_build.py. Use the matching native
# gamecl and fresh WASM module rather than the installed game package.
set -eo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/lib/wired_paths.sh"
pack="$(cd "${WIRED_BUILD_ROOT:-$here/../build}" && pwd)"
probe="${1:?pass the hidden wired-probe.arm64 path}"
probe="$(cd "$(dirname "$probe")" && pwd)/$(basename "$probe")"
content="${WIRED_CONTENT_ROOT:-$WIRED_HOME}/base"
root="$(mktemp -d)"
trap 'if [[ ${WIRED_KEEP_ARTIFACTS:-0} == 1 ]]; then echo "$root"; else rm -rf "$root"; fi' EXIT
mkdir -p "$root/fixture.app/Contents"
ln -s "$pack" "$root/fixture.app/Contents/Resources"
ln -s "$pack" "$root/fixture.app/Contents/MacOS"
for mode in 0 1; do
    home="$root/$mode/q3now-preview"
    wired_link_content_into_home "$home" "$content" "$pack/base"
    if [[ -d "$content/materials" ]]; then ln -s "$content/materials" "$home/base/materials"; fi
    mkdir -p "$home/base/scripts" "$home/base/vm"
    cp -R "$here/../apps/q3now/content/scripts/sounds" "$home/base/scripts/"
    cp "$pack/base/vm/gamecl.wasm" "$home/base/vm/"
    (cd "$home/base" && zip -q -r zzzz_audio.pk3 vm/gamecl.wasm scripts/sounds)
    cat >"$home/base/ac.cfg" <<'CFG'
log cgame debug
map arena1
waitForMap
wait 40
+attack
wait 40
-attack
wait 10
map arena7
waitForMap
wait 40
quit
CFG
    WIRED_TEST_HIDDEN=1 SDL_MAC_BACKGROUND_APP=1 python3 "$here/run-with-timeout.py" \
        --timeout 85 --kill-after 5 --cwd "$pack" --stdout "$root/stdout-$mode" -- "$probe" \
        +set fs_homepath "$home" +set fs_installpath "$root/fixture.app" +set com_automated 1 \
        +set com_noHardReboot 1 +set com_maxfpsUnfocused 0 +set s_initsound 1 +set s_volume 0 +set s_musicVolume 0 \
        +set cl_renderer "${WIRED_RENDERER:-metal}" +set r_fullscreen 0 +set r_mode -1 \
        +set r_customwidth 1280 +set r_customheight 720 +set net_ip 127.0.0.1 +set net_port 0 \
        +set vm_cgame "$mode" +set sv_pure 0 +set g_autoBots 0 +set g_minPlayers 0 \
        +set log_file_mode overwrite_synced +exec ac.cfg
    python3 - "$root/stdout-$mode" "$mode" <<'PY'
from pathlib import Path
import sys
text = Path(sys.argv[1]).read_text(errors="replace")
marker = ("VM_LoadDll(gamecl): loaded", "vm/gamecl.wasm loaded as WASM interpreter")[int(sys.argv[2])]
for token in (marker, "ma_engine:", "maps/arena1.bsp", "maps/arena7.bsp", "Closing ma_engine"):
    if token not in text:
        sys.exit(f"Missing {token}")
for name, count in (("jumppad",1), ("ricochet",3), ("rocket_impact",1)):
    if text.count(f"Sound event @{name} variants={count}") != 2:
        sys.exit(f"Missing or repeated event registration for {name}")
print("PASS", marker, "arena1 and arena7 sound catalogs")
PY
done
