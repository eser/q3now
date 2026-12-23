# Wired asset architecture

**Decision recorded 2026-12-15.** Wired will support a browser sandbox with
a model editor and a map editor sharing one project. Authors should be able
to change a model once, preview it wherever it appears, and rebuild the game
without losing the editable source.

The model compiler, Node CLI, browser worker and local IQM playback on
Metal and Vulkan are working. The editors, project storage, automatic
launcher conversion and KTX2 model textures are planned work.

## What to save and what to build

| Data | Owner | Lifetime |
|---|---|---|
| Original authoring files such as Blender scenes | Artist | Preserve for further authoring |
| Editable glTF 2.0 binary (`.glb`) and import recipe | Model editor | Save and version with the project |
| Map geometry, entities, collision, lighting and model placements | Map editor | Save in a separate map document |
| IQM v2, PNG textures and JSON build manifest | Shared model compiler | Regenerate from source and recipe |
| SW3Z package | Packaging tool | Rebuild from staged runtime files |

GLB carries a scene graph, rig, animation tracks and material inputs across
tools. It fits the browser because one file can contain its binary data and
images. IQM fits the existing renderers and character animation code.
Compilation samples animation curves and quantizes joint data. Editing that
result repeatedly would lose information. Preserve the original GLB on
import, especially when a feature cannot be compiled.

The browser and CLI share the conversion code. Filesystem access, network
requests, packaging, persistence and user interaction belong to their hosts.

```text
Blender or model editor
        │
        ▼
 editable GLB + recipe + stable asset ID
        │
        ├── browser worker ──┐
        └── Node CLI ────────┴── compileGLB
                                      │
                           IQM + PNGs + JSON manifest
                                      │
                           preview or stage for SW3Z
```

See the [compiler guide](tools/wired-assets/README.md) for commands, worker
messages, supported features and limits. The current compiler accepts a
restricted GLB profile. Full glTF editing fidelity is a separate goal.

## How the editors should share a project

Use a stable project-relative asset ID such as `props/stone_arch`. A map
can place the same arch twice, with distinct instance IDs and transforms.
Changing the arch should update both placements while preserving their
positions, rotations and any per-instance overrides. Moving one arch should
change only the map document.

- **Model editor.** Keep the editable document, import recipe and revision.
  Save edits to the project and send a copy to the worker for compilation.
  Leave unsupported input intact and report the feature that blocked export.
- **Map editor.** Store an asset ID per placement. Keep brushes, collision,
  gameplay properties and lighting editable independently of the model.
  Existing game maps still use BSP. The model compiler does not build maps.
- **Project host.** Resolve IDs to sources and maintain dependencies.
  Keep identity stable across renames of source files. Key cached builds by
  source content, asset ID, recipe and compiler version. Discard stale worker
  responses and keep the last successful preview if a rebuild fails.
- **Preview and runtime.** Resolve materials and meshes through the build
  output. Treat the generated JSON as build metadata. It cannot reconstruct
  the editor project or replace the game's character manifest.

The map document format and browser storage backend remain open decisions.
A useful first integration test places two instances, edits the shared model,
then closes and reopens the project. Both placements should retain their
transforms and display the edited model.

## Engine and game responsibilities

Wired owns generic conversion and rendering. q3now owns character names,
animation conventions, team skins and fallback behavior. Keep Visor-specific
rules in the game, asset recipes and local import tools. Engine code must
respect the [dependency boundary](AGENTS.md#hard-architectural-rule).

Visor exercises the pipeline with one rig, three ordered meshes, 43 joints,
25 clips and 250 frames. All cosmetic variants share one skeleton.
In glTF terminology a skin describes skeletal binding. Here the game selects
a different color atlas for each cosmetic variant. Keep that distinction
when extending the editor.

- The [game manifest](apps/q3now/content/characters/visor/main.lua) defines `default`,
  `original`, `deadlight`, `shade` and `neutral`. The local default uses the natural
  material. The alternatives reuse installed albedos and shared normal and
  ORM maps. Preserve the existing team-mode preference for paintable skins.
- Mesh order and the waist and neck joints let the game combine locomotion
  with aim. Full-body death clips remain intact. See the
  [Visor test procedure](AGENTS.md#testing-local-iqm-skins-on-metal-and-vulkan).
- Vulkan skins vertices on the GPU. Metal currently expands poses during
  registration and interpolates cached frames. Keep the same animation,
  material and coordinate conventions on both paths.

## Local conversion and distribution

Keep licensed source data and conversions derived from it out of Git,
`apps/q3now/content/`, public samples and release packages. Use synthetic fixtures in
tests. Keep local Visor experiments in ignored directories and preserve the
original MD3 data and backups until the owner explicitly requests deletion.

The [MD3 fitting tool](tools/visor_iqm.py) is for initial rig fitting.
The GUI and CLI require both Visor and Bastion patches on download and
import. Each uses the same original Visor bytes independently. The launcher
checks length and SHA-256 against visor_targets.go and bastion_targets.go in
`distros/q3now/launcher/internal/pipeline/`. It checks `downloaded/`, then `patches/`
beside the launcher (under Contents/Resources on macOS), then
`https://objects.eser.live/quakedata/patches/` plus the pinned filename.
For testing, `WIRED_VISOR_PATCH_URL` and `WIRED_BASTION_PATCH_URL` override
the bundle and remote source on a cache miss. Use HTTPS or loopback HTTP.
The expected digest stays fixed.
A failed fetch or validation aborts before replacing an installed archive.
The original MD3s remain selectable in a successful import.

WVD2 uses the five verified files from `id-quakepack/demoq3/pak0.pk3`
in table order. Concatenate lower, upper and head MD3s, animation.cfg and
visor.jpg to obtain B. Concatenate target bytes in table order to obtain T.
Write ASCII `WVD2`, then XOR T with repeated B and the first len(T) bytes of
SHAKE256 over ASCII `Wired/Visor/WVD2`, one zero byte and B. This prevents
literal runs even at zero-filled source offsets. There are no literal records.
The launcher verifies every output size and SHA-256 before writing SW3Z.
Import requires neither Blender nor the authoring toolchain.

This reversible encoding carries the full information needed alongside the
public demo. It provides no confidentiality or proof of ownership. Keep
patches private pending a separate distribution decision. The configured
endpoint does not imply the file has been published. Preserve older patches
and tables with their matching launchers.

## Rebuilding Visor

1. Recover `characters/visor/source/visor_natural.blend` from the local
   `pax01.sw3z` using `sw3z x` into a new private directory. Edit a copy.
   Keep the three mesh object names, one armature, bone `wired_axes`,
   timeline markers and their matching rig properties (first, last, FPS,
   loop). Apply transforms and non-armature modifiers. Keep one UV set and
   one to four weights per vertex. Bake and pack the five named images
   `visor_basecolor`, `visor_normal`, `visor_roughness`, `visor_metallic`
   and `visor_paint`. Paint the last as a linear mask. Use white for the
   shoulder plates, pelvis, thigh plates and boot trim, black for unchanged
   regions. The second material slot previews the mask. Save before export.
2. With Blender, Node, the wired-assets dependencies, Python 3 and Go
   available, run from the repository root with a new output directory.

   ```sh
   home="$HOME/wired/q3now-preview"
   export BLENDER=/Applications/Blender.app/Contents/MacOS/Blender
   tools/visor_build.sh "$home/downloaded/id-quakepack/demoq3/pak0.pk3" \
     assets/_sources/Visor-IQM/Visor-Editable.blend build/visor/revision-02
   ```

3. The script exports GLB, invokes the shared IQM compiler, adds the
   neutral atlas and packed source, and writes a versioned private delta.
   Review `distros/q3now/launcher/internal/pipeline/visor_targets.go`, then rebuild the
   launcher. Copy the new delta to the profile's `downloaded/` directory.
   Back up the previous package, source and delta. Run the new launcher's
   `assets import` twice and compare archives with `cmp`. Run `sw3z t` and
   repeat the build with the extracted Blender source. Always use the same
   original demo as the base, never the last patched output.
4. Check `which characters/visor/models/visor_natural.iqm` and the 25/25
   animation log. Select `skin neutral`. The red channel of the Blender
   paint mask becomes the neutral atlas's straight alpha. Metal and Vulkan
   multiply linear albedo by the per-entity sRGB colour decoded to linear
   light, weighted by coverage. Zero coverage preserves albedo. The result
   stays opaque. Try `cg_playerTint 00d399` and `cg_playerTint 000000`.
   An empty override uses the player's `color1` (legacy index or RRGGBB).
   Team play prefers the neutral atlas and reads `cg_teamTint<N>` by team
   number. Colours are runtime inputs. No delta change is needed for a new
   colour. Keep `cg_visorIQM 0` available for MD3 rollback.

## Verification and next steps

1. Run the [synthetic compiler tests](tools/wired-assets/test.mjs). After
   installing dependencies, reconfigure CMake to register `wired_glb_iqm_contract`.
2. For a browser parity check, compile identical bytes with the same ID and
   recipe through the worker and CLI. Compare virtual paths and SHA-256 for
   every file. The initial Visor check matched all five files in Chromium
   and Node. Repeat this check on each target platform.
3. Validate the SW3Z package, then test the model in both native renderers.
   Check clip names, skin changes, aiming, moving shadows and MD3 rollback.
   A successful browser compile alone does not verify browser rendering.
4. Add project persistence, model editing and map placement incrementally.
   Introduce KTX2 once the model texture paths support it on both backends.
   Preserve color-space handling and verify fallback on unsupported devices.
   Before accepting untrusted uploads, add resource isolation and input
   validation appropriate to a public service.

When a decision changes, update this document, the compiler guide and
[agent instructions](AGENTS.md#wired-browser-asset-pipeline) together.

### Local humanoid motion library

Run from the repository root with the wired-assets dependencies installed.
Keep the bank, retargeted clips, and all derived models private under build/.
The source is the verified local Visor authoring export. Revisions should use
a new bank filename. The extractor refuses to overwrite an existing bank.

```sh
mkdir -p build/bastion/motion
node tools/wired-assets/humanoid.mjs extract build/visor/release1878/export/source.glb build/bastion/motion/bank.json
/Applications/Blender.app/Contents/Resources/5.2/python/bin/python3.13 tools/bastion/install.py
```

The second command builds a bank of named joint transforms. The final command
needs the existing private Bastion study and reflectance inputs. It writes
full.glb and compact.glb in the motion directory and stages the compact IQM
only under build/bastion/home/base. Use a separate home path with the installed
data and cooked materials for tests. Generate the second patch locally.

```sh
python3 -B tools/bastion_delta.py ~/wired/q3now-preview/downloaded/id-quakepack/demoq3/pak0.pk3 build/bastion/home/base/characters/bastion build/task283/patches
```

Keep only the generated Go verification table in Git. Rebuild the launcher.
For private macOS builds pass `WIRED_CHARACTER_PATCH_DIR=build/task283/patches`
to `make bundle-q3now-codesign` with both pinned deltas in that directory. The
staging step verifies each digest before copying to Contents/Resources/patches. Back up the existing archive
and run `/Applications/q3now-preview.app/Contents/MacOS/q3now-launcher assets import`.
Verify both characters in `~/wired/q3now-preview/base/pax01.sw3z` with no
loose character overrides. Compare cold and offline imports byte for byte.

The authoring rig keeps 58,156 vertices and 250 frames. The runtime export
samples fewer shell columns after UV layout (42,948 vertices, 74,592
triangles) and retains all 250 frames. The shared submission frontend stores
one bind mesh, four influences per vertex and one matrix per joint per frame.
It samples positions and normals on demand for presentation and motion.
Run `build/render_submission_test --check-iqm <path-to-iqm>` to check all
poses and report model bytes excluding textures and GPU allocations.
The compiler limits bounds work to 16 million vertex-frame pairs. Preserve all eight frames of each
jump and ten planted idle poses over three seconds. Check backward movement
plus jump from the side, including the inverted pose. Keep both six-frame attacks
and the consecutive five-frame drop and four-frame raise. The first-person
mapper treats the nine frames starting at drop as one transition. Verify idle
and firing in first person and check particle falloff and HUD text after the
map loads. Keep Bastion's test albedos at 1024 and normal/ORM at 512.

## External map projects

[TASK-80](tests/TASK-80.md) defines the external Quake3 legacy map recipe.
Keep the map, textures and material scripts editable. Its generated editor
profile, BSP, cooked lighting and PK3 are derived files. The native map
driver owns compiler processes and temporary staging outside the browser worker.
