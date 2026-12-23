#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

make >"$tmp/default"
make help >"$tmp/help"
cmp "$tmp/default" "$tmp/help"
grep -q 'make <target>' "$tmp/help"
make -np _help-index | awk '/^\.PHONY:/ {for (i=2;i<=NF;i++) if ($i ~ /^[a-z]/) print $i}' |
    LC_ALL=C sort -u >"$tmp/public"
tr -s '[:space:]' '\n' <"$tmp/help" | LC_ALL=C sort -u >"$tmp/listed"
LC_ALL=C comm -23 "$tmp/public" "$tmp/listed" >"$tmp/missing"
if test -s "$tmp/missing"; then cat "$tmp/missing" >&2; exit 1; fi

# Component-specific root actions identify their owner. Derive app and
# distro names from the checkout so a new distro needs no test allowlist.
owners="wired "
for manifest in apps/*/app.json distros/*/Makefile; do
    owner=${manifest%/*}
    owners+="${owner##*/} "
done
while read -r target; do
    case "$target" in
        clean-all|clean-distros|run-game|run-shell) continue ;;
        release|rebuild|bundle-*|dist-*|build-*|rebuild-*|stage-*|standalone-*|clean-*|create-*|copy-*|package-*|release-*|run-*)
            rest=${target#*-}
            found=false
            for owner in $owners; do
                if [[ $rest == "$owner" || $rest == "$owner"-* ]]; then found=true; break; fi
            done
            if [[ $found == false ]]; then echo "Missing owner in $target" >&2; exit 1; fi ;;
    esac
done <"$tmp/public"
for target in run-q3now-launcher run-q3now-headless create-q3now-launcher \
              copy-q3now-all build-wired package-wired-system release-q3now; do
    grep -Fxq "$target" "$tmp/public"
done
make -n run-q3now-launcher >"$tmp/launcher"
grep -Fq 'wails build' "$tmp/launcher"

# The non-bundle launch command must execute the copy staged next to Wired.
for platform in Linux MINGW64_NT; do
    exe=q3now-launcher
    if [[ $platform == MINGW* ]]; then exe+=.exe; fi
    make -n run-q3now-launcher UNAME_S="$platform" UNAME_M=x86_64 Q3DIR="$tmp/stage" >"$tmp/run"
    grep -Fq "cp \"distros/q3now/launcher/build/bin/$exe\" \"$tmp/stage/$exe\"" "$tmp/run"
    grep -Fxq "\"$tmp/stage/$exe\"" "$tmp/run"
done

check_forwarding() {
    local kind=$1 id=$2 action
    shift 2
    for action in "$@"; do
        make -n "$kind-$id-$action" >"$tmp/plan"
        grep -Fq -- "-C ${kind}s/$id $action" "$tmp/plan"
    done
}
for id in q3now canvasprobe; do check_forwarding app "$id" build package run clean; done
for id in scratch q3now canvasprobe; do check_forwarding distro "$id" build package release clean; done
check_forwarding distro q3now launcher
make -n distro-q3now-package DISTRO_APPS="q3now canvasprobe" >"$tmp/plan"
grep -Fq 'for app in canvasprobe' "$tmp/plan"
make -n all >"$tmp/plan"
grep -Fq 'pax21.sw3z' "$tmp/plan"
echo "PASS root help and component dispatch"
