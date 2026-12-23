#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
set -euo pipefail
engine=$(cd "$(dirname "$0")/.." && pwd)
project=$(mktemp -d)
trap 'rm -rf "$project"' EXIT
cd "$project"
mkdir -p apps/demo/content distros/demo-kit
echo 'include $(WIRED_ROOT)/tools/wired-project/project.mk' > Makefile
echo '{"apps":["demo"],"distros":["demo-kit"]}' > wired.json
sed s/canvasprobe/demo/g "$engine/apps/canvasprobe/app.json" > apps/demo/app.json
cp "$engine/apps/canvasprobe/content/main.lua" apps/demo/content/
printf 'demo-kit_APPS := demo\ndemo-kit_START := demo\n' > distros/demo-kit/Makefile
wired() { make WIRED_ROOT="$engine" "$@"; }
wired package-app
test -s build/apps/demo/pax01.sw3z.manifest.json
wired -n release > plan
grep -Fq "$project/distros/demo-kit/build/release" plan
if wired clean DISTRO=../outside; then exit 1; fi
wired clean
test ! -d build
test -f apps/demo/content/main.lua
echo '{"apps":["../escape"],"distros":["demo-kit"]}' > wired.json
if wired package-app; then exit 1; fi
echo 'PASS external project packaging, staging paths, clean and invalid IDs'
