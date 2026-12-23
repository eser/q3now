#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# SPDX-License-Identifier: GPL-3.0-or-later
# Exercise shell navigation through CL_KeyEvent against two private packages.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
if [[ ${1:-} == --self-test ]]; then
    exec cmake -DROOT="$repo" -P "$repo/cmake/game_restart_scope_policy_check.cmake"
fi
binary=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
cd "$repo"
root=$(mktemp -d "$repo/build/shell-picker.XXXXXX")
echo "$root"
trap 'if [[ ${WIRED_KEEP_ARTIFACTS:-0} != 1 ]]; then rm -rf "$root"; fi' EXIT
home="$root/home"
install="$root/fixture.app"
resources="$install"
if [[ $(uname -s) == Darwin ]]; then
    resources="$install/Contents/Resources"
    mkdir -p "$resources"
    ln -s "$(dirname "$binary")" "$install/Contents/MacOS"
fi
mkdir -p "$home/system" "$resources/system" "$resources/apps/invalid" "$root/source"
cp build/system/pax01.sw3z "$resources/system/"
sw3z=tools/sw3z-archiver/cmd/sw3z/sw3z
for id in alpha beta; do
    app="$resources/apps/$id"
    mkdir -p "$app"
    sed "s/canvasprobe/$id/g" apps/canvasprobe/app.json > "$root/source/app.json"
    echo "function commands.load() end
function commands.frame() return '$id' end" > "$root/source/main.lua"
    "$sw3z" a "$app/pax01.sw3z" "$root/source"
    "$sw3z" manifest create --id "$id.content.client" --owner "$id" --version 1 \
        --role client --os any --arch any --abi wired-content-v1 --provides "$id.client" \
        --file "pax01.sw3z=$app/pax01.sw3z" --out "$app/pax01.sw3z.manifest.json"
done
# Right, Enter, return to shell, Right, Enter. The running app is first
# on re-entry. Number 1 switches back without opening another instance.
cat > "$home/system/check.cfg" <<'CFG'
wait 8
app_list
wui_test_keydown 135
wui_test_keydown 13
wait 8
app_focus shell
wui_test_keydown 135
wui_test_keydown 13
wait 8
app_focus shell
wui_test_keydown 49
app_list
quit
CFG
SDL_MAC_BACKGROUND_APP=1 python3 tests/run-with-timeout.py --timeout 35 --kill-after 4 \
    --cwd "$root" --stdout "$root/log" -- "$binary" \
    +set fs_game invalid +set fs_homepath "$home" +set fs_installpath "$install" +set com_automated 1 \
    +set com_noHardReboot 1 +set s_initsound 0 +set s_volume 0 +set net_port 0 \
    +set r_fullscreen 0 +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 \
    +set cl_renderer "${WIRED_RENDERER:-vulkan}" +exec check.cfg
python3 - "$root/log" <<'PY'
from pathlib import Path
import re, sys
log = Path(sys.argv[1]).read_text(errors="replace")
ids = re.findall(r'(\w+)  \(lua-canvas-v1\)  0 instances', log)
assert sorted(ids) == ["alpha", "beta"], ids
opened = re.findall(r'app\[\d+\] opened (\w+) generation=(\d+)', log)
assert [name for name, _ in opened] == ids[::-1], opened
assert "Running instances: 2" in log
assert f"focused  wired.instances[{opened[0][1]}]" in log
assert "FATAL" not in log and "app_open rejected" not in log
print("PASS shell application launch and instance focus")
PY
