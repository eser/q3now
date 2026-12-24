# q3now free content inventory

[ADR-004](../decisions/004-q3now-content.md) · TASK-287.1 · 2026-12-24

## TASK-287.4 · Build and test the free package

`make -C apps/q3now package` builds the WASM modules and packages the free
catalogs in `build/apps/q3now/pax21.sw3z`. Supply the launcher-generated
`base/pax01.sw3z` on the build machine. The default follows the channel.
`Q3NOW_FREE_PACK` overrides `WIRED_BASE_CONTENT` and `WEB_BASE_CONTENT`.
A missing input stops packaging. Keep private data and generated files out
of Git. Publishing any derived content still requires a rights review.

The native `cook-materials` target uses Wired's VFS, image decoders and RAL
project compiler without opening a window. Build it with Lua and the
`ral_opengl` library enabled. For cross builds and prebuilt runners, set
`Q3NOW_MATERIAL_COOK` to a compatible executable built for the host.
CI must provision both the free file and a host build or compiler.

[The packaging script](../../apps/q3now/tools/free_materials.py) mounts a
copy of pax01 and a temporary uncooked pax21 under an empty home. It
checks the map list, excluding the b_explob brush model, and rejects
pre-existing catalogs. A SHA-256 stamp tracks the compiler and free pack
even when timestamps go backwards. Source changes also rebuild the shared
archive. Only a successful cook replaces pax21. The normal manifest step
then hashes the finished archive.

### Offline installation check

On macOS arm64 use a matching Release app with the launcher, a preview
profile with the user's existing demo EULA acceptance, and the cached
id-quakepack.zip and verified Visor and Bastion WVD2 patches.

```sh
make test-q3now-free-content Q3NOW_TEST_APP=/path/to/q3now-preview.app
```

The test uses a new directory under `build/free-content.*`. It replays
launcher setup from those three inputs, forces a fresh cook, then stages
only the app binaries, four archives and three manifests. Every run has
a fresh home. Use a Release binary built with the current map feeder.
The test reads the mode list from the packaged host form and drives
WiredUI focus, dropdown and button events. It checks the server mode,
selected map, WASM loading, first gameplay frame and clean shutdown.

| Menu route | Verified result on macOS arm64 Metal |
| --- | --- |
| Campaign → New Game | E1M1 with campaign flags enabled |
| Host → Deathmatch, Duel, King of the Hill, Last Man Standing, Team Deathmatch | arena1 with the selected game type |
| Host → Capture the Flag | arenam3 with red and blue flag entities |
| Host → One Flag CTF | arenam3 with red, blue and neutral flag entities |
| Player settings | Two Bastion skins, one Grunt skin and five Visor skins |

The free map sidecars declare supported modes. Both flag tests add arena1
to the pool before changing modes and check that it leaves the rotation.
Campaign maps and the explosive brush model stay out of the host list.
The separate map rotations use console commands to check all 31 worlds.
Inspect `release/{campaign,host0…host6,players}/test.log` for menu runs
and `release/{arena1,start}/rotation/test.log` for transitions.

The audit checks the 15 pinned character patch outputs, arena and E1M1
previews, first rune, nine encountered monster models and 66 manifest
sound references. It runs extract-meta on the same archives and fails on
missing surface, music or sound dependencies. The exceptions recorded
in [references.csv](references.csv) describe the original inventory only.
[The indicator generator](../../apps/q3now/tools/indicators.py) supplies
six teammate markers, three flag markers, two keys and green armor.
The test checks registration and selection. Listening tests and playing
complete matches are separate checks.

### TASK-287.3 · Original runestones

[Source and rebuild instructions](../../assets/_sources/runes/README.md)
cover the three original pickups in `pax21`. The campaign keeps the first
rune from `pax01`. Bits 2, 4 and 8 select `models/runes/rune2.iqm`,
`rune3.iqm` and `rune4.iqm` even with the optional archive mounted.
The old optional inventory below records legacy file paths.

The free campaign has no placements for those three bits. The package
test stages a private copy of E1M7 with three sigils and cooks its changed
checksum separately. Only the test home sees the fixture and catalog.
The test checks each iron silhouette and its openings, then collects the pickups in order,
expecting campaign flags 0, 2, 6 and 14. Inspect
`release/runes/metal/home/base/screenshots/runes.png`.
The same probe passed on Metal and Vulkan both with and without pax05.
This exercise does not require or redistribute the later episode maps.

### TASK-287.7 · Map and character audio

The [q3now alias catalog](../../apps/q3now/content/fs-aliases.lua) records
each source and selected clip. No retail archives or additional recordings
are required. No missing cue was intentionally left silent.

- All eight soundtrack paths use the complete 60-second Vault mix from
  pax21. Intro and loop names select the same track. These maps share a
  soundtrack. The Campaign stem alone would omit the base arrangement.
- The 26 world cues reuse machinery, electrical, fire, water, wind and
  other effects in pax01. The misspelled thunder path points to the
  actual Phantgothic thunder clip.
- Nine monster taunts use their encounter calls, including the Zombie's
  idle call. Bastion and Grunt share Visor's taunt. With sound disabled,
  registration returned zero even for existing clips, which inflated
  the original inventory of character fallbacks.

The [launcher recipe](../../distros/q3now/launcher/internal/pipeline/proc_q3copy_entries_pax01.go)
accounts for all 38 effect and character routes. Counting repeated targets,
22 come from id1/pak0.pak, 12 from demoq3/pak0.pk3, three from demota/pak0.pk3
and one from map_phantq3dm4/phantq3dm4.pk3.

The package test enables miniaudio for both map rotations with master and
music volumes at zero. After returning to arena1 it opens all eight music
streams individually and checks the resolved clip and decoded frame count
for every effect and taunt. This checks loading and playback registration.
It does not assess the mix by ear.

### TASK-287.6 · Pickup icons

The classic HUD now gets its armor icon from the same item registration
as the pickup. Previously the jacket slot explicitly requested yellow
combat armor even when the green texture was available.

The offline installation check waits out the 30-second armor spawn delay
in simulated time and moves the player onto the actual map items.
It checks the server pickup sequence and six screenshots using png2raw
at 1280 × 720 logical resolution. On E1M5 the gold key starts in the lower
slot and moves up when the silver key arrives. Both stay visible after
the player collects green armor. ArenaX5 checks the same jacket pickup
without keys. Inspect `release/pickups/<map>/home/base/screenshots/`.

On 2026-12-24 the Metal Release run passed both maps with 100 armor.
The same ArenaX5 check caught the yellow icon in the previous client.

The 2026-12-24 Metal run passed all 22 arenas and start plus E1M1–E1M8,
including returns to arena1 and start. The 2,080 material products, 31
packages and 31 references matched the in-game compiler byte for byte.
Players still need the free data prepared by setup. No retail installation,
external material directory or Debug renderer is required to play.

## TASK-287.2 · Free arena results

[After the changes](maps-after.csv), all 22 arenas and all nine Q1 maps
published their own material catalogs and passed Metal Release world
registration. The [original inventory](maps.csv) below remains the baseline.
The free inputs are unchanged except for the rebuilt shared pax21.

| Check | Before | After |
| --- | ---: | ---: |
| Arenas accepted in Release | 3 | 22 |
| Unresolved shader references on surfaces | 368 | 0 |
| Unresolved image references on surfaces | 226 | 0 |
| Unused shader table references | 65 | 50 |
| Unresolved music references | 10 | 10 |
| Sounds mapped to silence | 39 | 39 |

The [alias catalog](../../apps/q3now/content/fs-aliases.lua) adds 402 exact
mappings to packaged images. The [arena shaders](../../apps/q3now/content/scripts/arenas.shader)
define 19 materials including skies, fog, lava and portals. The video screen
in arenam3 uses a pulsing console. ArenaX2 uses compact instruments on its
billboards so the lightmaps fit the 128 MiB world image budget. The free
appearance intentionally differs from the retail artwork. The aliases are
app-wide and can take precedence over optional images at the same virtual
paths. This run did not mount retail content.

The shared renderer now passes the final sky box flags to registration and
checks the ordered face resources when binding a derived atlas. This fixes
the two-stage failure on arenam3 and arenax2 where cooking could succeed
while the Release renderer rejected the atlas. A dense flare view on arena9
also filled all 128 beam slots. Extra layers count as dropped for that frame.
Malformed beam descriptors still fail validation.

The packed Metal Release test completed 23 loads in a single process on
macOS arm64, including the return to arena1. All 22 arena package records,
22 references and 1,629 compiled materials came from the clean cook. VFS
reported 3,977 files in four archives. No external material cache was mounted.
The test checks registration and transitions. It does not measure visual
parity with retail maps or certify complete matches.

### Test a packaged arena rotation

Build the current Release renderer, shared content and manifest in a local
app bundle. Use a matching Debug Metal module and the same tools as in
[Reproduce](#reproduce). Point the test at the rebuilt app.

```sh
WIRED_STRICT_MAP_MATERIALS=1 bash tests/shader-resource-audit-check.sh
python3 tests/q3now-free-content.py --output build/free-rotation \
  --app /path/to/q3now-preview.app --metal-debug /path/to/wired_metal_arm64.dylib \
  --verify-arenas
```

The strict shader check covers all 734 implicit materials and the reachable
shader stages. The runtime test builds the catalogs from the four free
archives, validates each map in isolation and copies the app under
`packed/`. It adds only the newly cooked arena products to that copy's
pax21 and refreshes the manifest. The final client uses a fresh home with
pax01 and no loose material catalog. It loads all arenas in one process
and returns to arena1. The test checks the ordered frame and completion
markers and rejects renderer failures even after a first gameplay frame.

This older test isolates the arena cook for diagnostics. Use the package
test above for a clean installation.

## TASK-287.1 · Original inventory

Wired 0.80.2799 on macOS arm64, Metal, 1280 × 720. The [four inputs](inputs.csv)
were the shared pax01 and the installed pax21 with its client and server WASM
modules. Each map started in a separate home with no retail packages or old
material catalogs. The VFS saw 2,303 files and 1,152 exact aliases.

### Original map selection

All 31 maps reached the first gameplay frame and the end of the probe.
Only **12** published a fresh material catalog and passed Release world
registration. A frame alone can hide a rejected world and failed inline models.

| Maps | Count | Result |
| --- | ---: | --- |
| start, e1m1–e1m8 | 9 | Accepted. Three HUD icons are missing across E1. |
| arena1, arena7, arena17 | 3 | Accepted. Each has unused BSP references. Arena7 also logs a noDraw fog material. |
| arena6, arena9, arena13, arenam3, arenat4, arenat7, arenax1–6, arenax8–9, arenax11–12 | 16 | World material rejected |
| arenat2, arenax7, arenax10 | 3 | Project cook rejected a shader and Release rejected the catalog |

[Map results](maps.csv) give the first blocking shader and any stage image
identified by the renderer. Several maps share the same failure.
For example, three maps fail on `textures/base_light/ceil1_30.blend.tga`
and two on `textures/skies/topclouds.tga`. Retest after each fix because
another dependency can fail later.

**arenam3** has zero unresolved surface references in the BSP audit.
The renderer rejects `textures/proto2/mpteam3_movie`. The packaged
`scripts/proto2.shader` uses a videoMap and [video/mpteam3.roq is absent](checks.csv).
Investigate video stage support and resolution before attributing the
rejection to that file. The renderer did not identify a failed image.

## What the counts mean

The strict VFS audit covered 32 BSPs including the explosive brush model
`b_explob`. Of 3,286 references, 2,578 resolved directly, including 444
embedded textures. The remaining 708 split as follows.

| Class | Map references | Distinct paths within class |
| --- | ---: | ---: |
| Shader on a BSP surface | 368 | 263 |
| Texture on a BSP surface | 226 | 160 |
| Shader or texture with no BSP surface | 65 | 60 typed paths |
| Music | 10 | 8 |
| Sound redirected to sound/misc/null | 39 | 27 |

The first four rows total 669 unresolved references, all on arenas.
[References](references.csv) groups them and the 39 substitutions by kind,
lowercase path, usage and resolution. Expand the space-separated maps to
recover individual occurrences. A path can occur in both used and unused
groups. A shader and its stage image can describe the same visual gap.

The recipe_match column compares launcher pax02 and pax04 output names
without common image or sound extensions. All 160 surface texture paths
and 182 of 263 surface shader paths match a retail recipe by name. The
other 81 shader names need investigation. A name match proves neither
runtime resolution nor permission to distribute a file.

## Runtime and campaign dependencies

- [Release diagnostics](runtime.csv) group named unresolved materials,
  noDraw diagnostics and default sound lookups by map. Empty material
  names have no actionable path and are omitted. The client requests
  `icons/iconr_green`, `icons/key_gold` and `icons/key_silver` from the item
  definitions. E1M5 exercises all three. The green armor icon is also
  missing on arenax5. See TASK-287.6.
- The original probe reported 21 generic sound
  lookup patterns per character for eight characters. Some patterns
  represent multiple footsteps. The client reports using defaults.
  No audio was played. Visor also reports unmapped Q3 animation enums
  25–30. Check animation mappings separately from missing files.
- [Monster coverage](monsters.csv) uses raw Q1 BSP classnames across all
  skills and checks body files and literal sound paths in the packaged
  Lua manifests. All nine types referenced by start and E1 have models
  and all 66 per-character sound references are present. The first rune,
  its pickup sound and the Visor and Bastion IQMs are present.
- [Optional Q1 content](optional.csv) lists all 73 absent outputs of the
  pax05 recipe. They include 23 maps (E2–E4 and END), rune models 2–4,
  six bodies (Enforcer, Fish, Hell Knight, Old One, Shalrath and Tarbaby),
  seven other models and 34 sounds. None of those six actors occurs in
  the free BSP entity lists. TASK-287.3 can plan original replacements
  independently of the free E1 fixes.

## Reproduce

Use Python 3.11+, a prepared preview profile and the installed Release app.
Build the SW3Z CLI in tools/sw3z-archiver/cmd/sw3z, extract-meta in
build/tools/extract-meta, build/wired.arm64 and a matching Debug Metal
module with project material cooking enabled. From the repository root,
supply the actual Debug module path and a fresh output directory.

```sh
python3 tests/q3now-free-content.py --output build/free-audit \
  --metal-debug /path/to/wired_metal_arm64.dylib
python3 tests/q3now-free-content.py --output build/free-audit --report-only
```

Use `--app` and `--profile` to override the preview paths. The first command
runs strict extract-meta, extracts the two data archives for file checks
outside the game search paths, then runs a silent cook and Release probe
for each map. Only the matching cook output is exposed to Release.
The second command regenerates the CSVs in the output's report directory
from logs, extracted files and the current launcher recipes. Keep the
private workspace under build. Commit only reviewed metadata.

This measures startup through 35 frames after waitForMap with bots and
audio disabled. It does not certify menu visibility, visual fidelity,
every skill, combat, objectives, transitions, patch installation or other
renderers. See the offline installation check above for current coverage.
