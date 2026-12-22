# TASK-80 · Map projects v1

## Boundaries

| Existing tool | Missing link | Wired v1 owner |
|---|---|---|
| External TrenchBroom and hand-authored definitions | Game entity names and lighting fields drift | `tools/wired-map/schema.py` reads spawn, item and metadata declarations and emits an editor profile |
| Separate q3map2 invocations | One project command and reproducible output like rbdmap | `tools/wired-map/wired-map` owns staging, validation, compiler invocation, hashing and publication |
| TASK-83.2 project cook | Authored probes need retained BSP pages and visibility | The hidden client runs the existing renderer material and lighting producers |
| Standalone ImGui profiler | Authors need to see the current build and its errors | `wired_profile_host --map-report` reads the same report after each build. Runtime menus and HUD remain in WiredUI |

```text
q3now spawn table + items + game fields + lighting metadata
                 |
                 v
           schema.py -----> GameConfig.cfg + wired.fgd + properties.md
                 |
project.json + editable map + textures + scripts
                 |
             wired-map ---------> report.json -----> tool-only ImGui
                 |
        staged q3map2 BSP + VIS
                 |
       +---------+---------------------------+
       |                                     |
 geometry cache                  authored probes, retained pages
       |                         material cook + lighting cook
       +------------------+------------------+
                          |
                     atomic PK3
```

## Project layout

Put the recipe in the project's `base/` folder beside its maps, textures and scripts.
Use a separate output directory per project. An example recipe is

```json
{
  "map": "maps/room.map",
  "textures": ["textures/test/stone.tga"],
  "scripts": ["scripts/room.shader"]
}
```

```sh
tools/wired-map/wired-map validate base/project.json --out build/room
tools/wired-map/wired-map build base/project.json --out build/room
build/tools/wired_profile_host --map-report build/room/report.json
```

Use Python 3.9+ and set `WIRED_Q3MAP2` to the executable if it is outside PATH.
Copy the generated `TrenchBroom/` directory into TrenchBroom's games directory
and point the game path at the parent of `base/`. The profile follows
[TrenchBroom's Quake 3 configuration](https://raw.githubusercontent.com/TrenchBroom/TrenchBroom/master/app/TrenchBroom/resources/games/Quake3/GameConfig.cfg).
Select Quake3 (legacy). V1 reads one property, brace or plane per line,
ordinary convex brush syntax and material names relative to textures.
Scripts are optional. Patches, brush primitives, Valve axes, group entities
and arbitrary mod-specific keys are outside this subset. The registry reader
expects the current C declarations. Recheck generated classes after registry
format or game feature changes.

The report records relative inputs, SHA-256 identities, classes, typed fields,
source entities, diagnostics, package contents and hashes. File-wide failures
use line 1. A rejected build replaces the report and preserves the previous
package. The geometry cache checks the package digest on reuse. Remove a
reported corrupt cache entry before retrying. The tool normalizes the known
NetRadiant clock marker in unused header padding before cooking sidecars.
Compare clean outputs with the same compiler, material catalog and renderer.
Logs are local evidence and can contain absolute paths.

Geometry-only builds run headlessly and produce an intermediate package.
A map with a wired_probe_volume requests the full project cook. Supply
materials with wiredLighting and staticBake enabled. The driver generates
lightmap pages internally and runs projectCookMaterials and projectCookLighting
in a temporary home. Both sidecars and the material catalog travel together
inside the PK3. This path always recooks because the installed material
corpus can change. The macOS adapter needs a hidden client, a matching Debug
Metal renderer and a graphics session. The Release renderer requires the
finished catalog at world load. The existing fixed-point patch builder rejects
triangle areas above 32767.99998 square map units. Split oversized faces
when authoring a probe test. No runtime geometry is modified by the cook.

## Verification

```sh
python3 -B tests/wired_map_test.py
cmake -S . -B build/tools -G Ninja -DWIRED_BUILD_IMGUI_TOOLS=ON -DCMAKE_EXPORT_COMPILE_COMMANDS=ON -DBUILD_TESTING=ON
cmake --build build/tools --target wired_profile_host
WIRED_MAP_INSPECTOR="$PWD/build/tools/wired_profile_host" python3 -B tests/wired_map_test.py
```

The portable CI process test uses a compiler double when WIRED_Q3MAP2 is
absent. It checks validation, profile fields, BSP entity recovery, two clean
packages, a warm hit, invalid class/property/texture locations and corrupt
cache rejection. The optional inspector check renders indexed ImGui geometry
on the CPU without opening a window.

For the macOS integration test, export absolute paths for WIRED_Q3MAP2,
WIRED_MAP_CLIENT (hidden probe executable), WIRED_BUILD_ROOT (Debug renderer
directory with matching base game modules and packages), WIRED_CONTENT_ROOT
(profile containing base) and WIRED_MAP_RELEASE_ROOT (matching Release build).
Run the same Python test. The last stage starts a fresh hidden Metal process
and requires the packaged room to reach gameplay and quit without recooking
or reporting a presentation failure.

On 2026-12-22 NetRadiant-custom q3map2 2.5.17n-git-8216133 produced
byte-identical packages across independent cooks of the synthetic room.
The temporary local compiler build used a Clang copy-assignment compatibility
change and a loader-relative Assimp path. The toolchain is external.
The room exposed reversed BSP winding (120 visible pairs, zero transfer
links before normal alignment, 120 afterwards), unordered emissive proxy
IDs, and a Metal count mismatch for mirror-only entities. The corrected
Release Metal run passed. Interactive TrenchBroom import and other GPU
backends remain unverified.
