#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Run from the repository root after building the macOS preview.
set -euo pipefail
arch=$(uname -m)
build=${1:-build}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
skeleton="$tmp/stale.app"
target="$tmp/target.app"
mkdir -p "$skeleton/Contents/MacOS"
cp "$build/q3now-preview.$arch.app/Contents/Info.plist" "$skeleton/Contents/"
for file in wired.$arch wired-headless.$arch wired_{metal,vulkan,opengl}_$arch.dylib; do
    echo stale > "$skeleton/Contents/MacOS/$file"
done
mkdir -p "$target/Contents/MacOS"
touch "$target/Contents/MacOS/"wired_{opengl2,opengl_legacy}_$arch.dylib
make -o build copy-q3now-libs BUILD_DIR="$build" BUILT_APP="$skeleton" Q3DIR="$target"
bin="$target/Contents/MacOS"
for retired in "$bin/"wired_{opengl2,opengl_legacy}_$arch.dylib; do
    [[ ! -e $retired ]] || exit 1
done
# install_name_tool changes the bytes but preserves linker UUIDs.
uuid() { otool -l "$1" | awk '$1 == "uuid" {print $2}'; }
for src in "$skeleton/Contents/MacOS/"*; do
    name=${src##*/}
    dest=$name
    if [[ $name == wired-headless.$arch ]]; then dest=wired-headless; fi
    expected=$(uuid "$build/$name")
    [[ -n $expected && $(uuid "$bin/$dest") == "$expected" ]] || exit 1
    while read -r lib; do
        [[ -f "$bin/$lib" ]]
        otool -L "$bin/$dest" | grep -Fq "@executable_path/$lib "
    done < <(otool -L "$build/$name" | awk '/\/lib(SDL3|crypto).*dylib / {sub(/^.*\//,"",$1); print $1}')
done
[[ ! -e "$bin/wired-headless.$arch" ]]
