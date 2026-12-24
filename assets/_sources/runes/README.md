# q3now runestones

The Wired Engine contributors authored Tide, Corona and Rift for q3now
under GPL-3.0-or-later. This covers the procedural geometry, glyphs, color
atlases, editable files and exported IQMs and PNGs. See
[the license](../../../LICENSES/GPL-3.0-or-later.txt).
Blender MCP built the scene from the pickup volume, procedural shapes
and colors in [forge.py](forge.py). No imported meshes, fonts, reference
textures or retail data were used.

The three marks are freestanding castings. Each is 24 units high, 3.3 units
thick and anchored at its foot, like the first campaign pickup. They share
a weathered iron finish. No backing plate, emissive material or color code
is needed to identify them.

| Bit | Name | Silhouette |
| --- | --- | --- |
| 2 | Tide | Forked stem |
| 4 | Corona | Pierced diamond |
| 8 | Rift | Broken diagonal |

Edit the three named objects in `runestones.blend` or adjust the outlines in
`forge.py`. Each outline lies in the YZ plane. Inner loops form openings.
The exporter places each mark at its local origin. Keep each surface
below 1,000 vertices after UV and normal splits. Keep the geometry inside
the pickup box from (-16, -16, -24) to (16, 16, 32).

## Rebuild

From the repository root, use Blender 5.2 in a separate background process.
Exporting updates the three self-contained GLB sources. Skip this step when
compiling the checked-in GLBs. To regenerate the initial design from code,
call `forge(directory)` in a fresh background process with an empty output
directory, then open the resulting blend file for export.

```sh
blender -b --factory-startup assets/_sources/runes/runestones.blend --python-exit-code 1 \
  --python-expr 'import runpy; runpy.run_path("assets/_sources/runes/forge.py")["export"]("assets/_sources/runes")'
```

Use Node 22+ and the [Wired compiler](../../../tools/wired-assets/README.md).
Only the runtime pairs belong in the shared package.

```sh
set -e
npm ci --ignore-scripts --prefix tools/wired-assets
out=$(mktemp -d)
for i in 2 3 4; do
  node tools/wired-assets/cli.mjs "assets/_sources/runes/rune$i.glb" "$out/$i" "models/runes/rune$i"
  cp "$out/$i/models/runes/"*.iqm "$out/$i/models/runes/"*.png apps/q3now/content/models/runes/
done
make package-q3now
```
