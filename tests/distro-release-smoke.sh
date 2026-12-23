#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Launch the extracted macOS distribution with no profile or game install.
set -euo pipefail
archive=${1:?pass a scratch or Canvas Probe macOS zip}
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
ditto -x -k "$archive" "$root"
apps=("$root"/*.app)
test "${#apps[@]}" = 1
app=${apps[0]}
codesign --verify --deep --strict "$app"
resources="$app/Contents/Resources"
test -f "$resources/system/pax01.sw3z"
case "${app##*/}" in
    scratch*.app) test ! -e "$resources/apps" ;;
    canvasprobe*.app) test -f "$resources/apps/canvasprobe/pax01.sw3z" ;;
    *) exit 1 ;;
esac
test ! -e "$resources/base"
test ! -e "$resources/apps/q3now"
test ! -e "$app/Contents/MacOS/q3now-launcher"
entry=$(plutil -extract CFBundleExecutable raw "$app/Contents/Info.plist")
mkdir "$root/home"
trap 'tail -60 "$root/log" >&2 || true' ERR
SDL_MAC_BACKGROUND_APP=1 python3 tests/run-with-timeout.py --timeout 30 --kill-after 4 \
    --cwd "$root" --stdout "$root/log" -- "$app/Contents/MacOS/$entry" \
    +set fs_homepath "$root/home" +set com_automated 1 +set com_maxfpsUnfocused 0 \
    +set s_initsound 0 +set s_volume 0 +set cl_renderer metal +set r_fullscreen 0 \
    +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 \
    +set net_ip 127.0.0.1 +set net_port 0 +wait 24 +app_list +app_ui +quit
if [[ ${app##*/} == scratch*.app ]]; then
    grep -F 'Running instances: 0' "$root/log"
    exit 0
fi
grep -F 'canvasprobe  (lua-canvas-v1)  1 instance' "$root/log"
grep -F 'Running instances: 1' "$root/log"
grep -E 'UI canvasprobe theme=[^ ]+ view=home' "$root/log"
