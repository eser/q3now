# q3now free content inventory

[ADR-004](../decisions/004-q3now-content.md) · TASK-287.1 · 2026-12-24

Wired 0.80.2799 on macOS arm64, Metal, 1280 × 720. The [four inputs](inputs.csv)
were the shared pax01 and the installed pax21 with its client and server WASM
modules. Each map started in a separate home with no retail packages or old
material catalogs. The VFS saw 2,303 files and 1,152 exact aliases.

## Map selection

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
identified by the renderer. TASK-287.2 should start with shared failures.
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
- TASK-287.7 covers music, silent substitutions and 21 generic sound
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
renderers. TASK-287.4 tracks ongoing installation and gameplay checks.
