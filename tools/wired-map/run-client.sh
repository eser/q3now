#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
set -euo pipefail
root=$1
map=$2
[[ "$map" =~ ^[a-zA-Z0-9_-]+$ ]] || exit 2
case "$3" in
    cook) commands=$'projectCookMaterials\nprojectCookLighting' ;;
    play) commands='wait 10' ;;
    *) exit 2 ;;
esac
pack="$(cd "${WIRED_BUILD_ROOT:?Set WIRED_BUILD_ROOT}" && pwd)"
probe="${WIRED_MAP_CLIENT:?Set WIRED_MAP_CLIENT to the absolute hidden client path}"
content="$(cd "${WIRED_CONTENT_ROOT:?Set WIRED_CONTENT_ROOT}/base" && pwd)"
home="$root/q3now-preview"
mkdir -p "$home/base" "$root/fixture.app/Contents"
ln -s "$pack" "$root/fixture.app/Contents/Resources"
ln -s "$pack" "$root/fixture.app/Contents/MacOS"
for file in "$content"/*.sw3z "$content"/*.pk3 "$pack/base"/*.sw3z; do
    if [[ -e "$file" && ! -e "$home/base/${file##*/}" ]]; then ln -s "$file" "$home/base/"; fi
done
cp "$root/input.pk3" "$home/base/zzzz_project.pk3"
printf 'map %s\nwaitForMap\nwait 10\n%s\nwait 3\nquit\n' "$map" "$commands" > "$home/base/cook.cfg"
cd "$pack"
exec env WIRED_TEST_HIDDEN=1 SDL_MAC_BACKGROUND_APP=1 "$probe" \
    +set fs_homepath "$home" +set fs_installpath "$root/fixture.app" +set com_automated 1 \
    +set com_noHardReboot 1 +set com_maxfpsUnfocused 0 +set s_initsound 0 \
    +set cl_renderer metal +set r_fullscreen 0 +set r_mode -1 \
    +set r_customwidth 1280 +set r_customheight 720 +set net_ip 127.0.0.1 +set net_port 0 \
    +set vm_cgame 1 +set sv_pure 0 +set g_autoBots 0 +set g_minPlayers 0 +exec cook.cfg
