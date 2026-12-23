#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Build a fresh Linux server checkout. See BUILD.md for dependencies.
# Set Q3NOWREMOTE and DCMAKE_INSTALL_PREFIX to override the defaults.
# Pass additional CMake flags as individual arguments, e.g. -DWASI_SDK_PATH=/opt/wasi-sdk.
set -euo pipefail

remote=${Q3NOWREMOTE:-https://github.com/eser/q3now.git}
prefix=${DCMAKE_INSTALL_PREFIX:-"$HOME/wired"}
export CC=${CC:-clang} CXX=${CXX:-clang++}
for tool in git cmake ninja make go python3 fontforge "$CC" "$CXX"; do
    command -v "$tool" >/dev/null || { echo "Missing build tool: $tool" >&2; exit 1; }
done

# Match the Linux executable suffix in CMakeLists.txt.
case $(uname -m) in
    arm64|aarch64) suffix=.aarch64 ;;
    arm*)          suffix=.arm ;;
    x86_64|riscv64) suffix=.$(uname -m) ;;
    *)             suffix= ;;
esac
server=wired-headless$suffix

printf 'Build from %s and install the q3now server in %s? [y/N] ' "$remote" "$prefix"
read -r answer
case "$answer" in
    [Yy]*) ;;
    *) exit 0 ;;
esac

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
git clone --recurse-submodules -- "$remote" "$work/source"
# Keep relative installation paths anchored at the caller's directory.
case "$prefix" in /*) ;; *) prefix="$PWD/$prefix" ;; esac
cd "$work/source"

# Preserve simple legacy CMAKE_OPTS lists without evaluating shell code.
# Use positional arguments for values containing whitespace.
if [[ -n ${CMAKE_OPTS:-} ]]; then
    read -r -a options <<< "$CMAKE_OPTS"
    set -- "${options[@]}" "$@"
fi
cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DUSE_OPENGL=OFF -DUSE_VULKAN=OFF -DUSE_RENDERER_DLOPEN=OFF \
    -DBUILD_GAME_LIBRARIES=ON -DUSE_WASM=ON "$@"
cmake --build build --parallel "${JOBS:-$(nproc)}" --target "$server" gamesv_base gamesv_wasm
make build/base/pax21.sw3z.manifest.json build/base/pax21-server.sw3z.manifest.json
tools/sw3z-archiver/cmd/sw3z/sw3z manifest validate build/base/pax21{,-server}.sw3z.manifest.json

# The Linux start_server.sh entry point expects the unsuffixed executable.
# Only update server artifacts. Leave imported maps and local configs alone.
modules=(build/base/gamesv_*.so)
[[ ${#modules[@]} == 1 && -s ${modules[0]} && -x build/$server ]] || {
    echo "Missing or ambiguous server build outputs" >&2
    exit 1
}
install -d "$prefix/base"
install -m 755 "build/$server" "$prefix/wired-headless"
install -m 755 "${modules[0]}" "$prefix/base/"
install -m 644 build/base/pax21{,-server}.sw3z{,.manifest.json} "$prefix/base/"
printf 'Installed %s/wired-headless. Use +map <name> with your own map data.\n' "$prefix"
