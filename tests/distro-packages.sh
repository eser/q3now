#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Run after building the q3now VMs. Keep the release trees untouched.
set -euo pipefail
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
content="$root/content"
package() {
    make -C "distros/$1" package WIRED_PREBUILT=1 DISTRO_BUILD="$root" "${@:2}"
}
reject() {
    if package "$@" >"$root/rejected.log" 2>&1; then
        echo "Unexpectedly accepted $*" >&2
        exit 1
    fi
    grep -F '***' "$root/rejected.log" | grep -E 'DISTRO_(APPS|START)'
}

package canvasprobe
test -f "$content/system/pax01.sw3z"
test -f "$content/apps/canvasprobe/pax01.sw3z"
test ! -e "$content/base"
package scratch
test -f "$content/system/pax01.sw3z"
test ! -e "$content/apps"
test ! -e "$content/base"

package q3now DISTRO_APPS="q3now canvasprobe"
test -f "$content/apps/canvasprobe/pax01.sw3z"
test -f "$content/base/pax21.sw3z"
test ! -e "$content/system"
package q3now
test ! -e "$content/apps"
test ! -e "$content/system"
for archive in pax21 pax21-client pax21-server; do
    test -f "$content/base/$archive.sw3z"
    test -f "$content/base/$archive.sw3z.manifest.json"
done
reject scratch DISTRO_APPS=absent
reject canvasprobe DISTRO_APPS="canvasprobe canvasprobe"
reject scratch DISTRO_START=canvasprobe
echo 'PASS distribution contents and app selection'
