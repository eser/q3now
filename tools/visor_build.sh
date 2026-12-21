#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Produce one private authoring revision. Existing revisions stay untouched.
set -euo pipefail
if [[ $# != 3 ]]; then
    echo "Usage: $0 demoq3/pak0.pk3 packed.blend new-output-directory" >&2
    exit 2
fi
tools_dir=$(cd "$(dirname "$0")" && pwd)
out=$3
models="$out/runtime/characters/visor/models"
"${BLENDER:-blender}" -b -t 4 --factory-startup --disable-autoexec "$2" \
    --python-exit-code 1 -P "$tools_dir/visor_export.py" -- "$out"
node "$tools_dir/wired-assets/cli.mjs" "$out/source.glb" "$out/runtime" \
    characters/visor/models/visor_natural "$out/recipe.json"
cp "$out/visor_neutral.png" "$models/"
python3 "$tools_dir/visor_delta.py" "$1" "$models" "$2" "$out"
