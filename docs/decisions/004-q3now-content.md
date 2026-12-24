# ADR-004 · A playable q3now installation without retail game data

**Accepted 2026-12-24** · [Package ownership](003-repository-layout.md) · [Character pipeline](../../WIRED-ASSETS.md)

## Decision

A player should be able to install q3now, let the launcher prepare the
free data set and press Play. Every map, encounter and menu offered in
that installation must work without a separate Quake installation. Players
who own additional games can opt into extra content. The launcher handles
source archives, conversions and patches. Wired loads the resulting VFS paths.

Keep the shared data in `base/pax01.sw3z` and ship q3now's own content in
`pax21.sw3z` alongside the client and server modules. Use **Blender MCP to
author original q3now assets** for missing visuals such as runes and monster
models. Ship their runtime files in `pax21`. This is the production strategy
for new assets. The replacements have yet to be made.

## How the design evolved

The early numbering scheme paired each demo with its retail release.
Over time the launcher combined selected Q3 Arena and Team Arena demo
assets, point releases, Q1 shareware and community content into one
playable data set. Its recipes already choose specific versions of files.
For example, `arena9.bsp` comes from `baseq3/pak2.pk3` and `arena6.bsp`
from `baseq3/pak6.pk3`.

We considered restoring one archive per edition, moving Team Arena demo
data to `pax03`, moving Q1 shareware to `pax05`, renumbering Q1 retail to
`pax06` and adding a general resolver for different point releases.
That would make the launcher maintain an edition and patch matrix for
content that players already receive together. It would give existing
`pax05` archives two incompatible meanings
and require migration, dependency checks and catalog rebuilds. Splitting
the archives would still leave a free map with missing textures.

We chose to keep the existing numbers. Track source versions and permission
to distribute each input in the build and import recipes. Keep the choice
of point release out of the player's setup. No renumbering, general patch
resolver or remastered edition slot is part of this decision.

## Current packages

All paths below are relative to q3now's `base/`. Wired's
`system/pax01.sw3z` belongs to a separate scope.

| Archive | Producer and contents |
| --- | --- |
| `pax01.sw3z` | The launcher builds the shared free data set from selected entries in `id-quakepack.zip` and the character patches described below. |
| `pax02.sw3z` | Optional local Q3 Arena retail import from `baseq3/pak0.pk3`. May include a supplied cooked material catalog. |
| `pax03.sw3z` | Unused. The launcher includes selected Team Arena demo assets in `pax01`. |
| `pax04.sw3z` | Optional local Team Arena retail import from `missionpack/pak0.pk3`. |
| `pax05.sw3z` | Optional local Q1 retail import from `PAK1.PAK`. Includes E2–E4, END, three rune models and additional monster assets. |
| `pax21.sw3z` | The q3now build packages the app descriptor, UI, Lua manifests, scripts, aliases, game assets, shared runtime resources and free material catalogs compiled against the launcher’s pax01. |
| `pax21-client.sw3z` | `vm/gamecl.wasm` |
| `pax21-server.sw3z` | `vm/gamesv.wasm` |

The [launcher pipeline](../../distros/q3now/launcher/internal/pipeline/orchestrate.go)
and [Q1 retail importer](../../distros/q3now/launcher/internal/pipeline/q1_retail.go)
own local imports. Keep retail archives and their derived assets out of Git,
the public download and the app bundle. A demo or patch filename alone
does not establish redistribution rights.

## Visor and Bastion today

The launcher currently requires two WVD2 deltas in addition to the ZIP.
The [patch catalog](../../distros/q3now/launcher/internal/pipeline/visor_download.go)
checks the cache, bundled patches and configured download sources.
[Import](../../distros/q3now/launcher/internal/pipeline/proc_visor.go) applies
each patch independently to the same five verified Visor files from
`demoq3/pak0.pk3`. Bastion does not depend on the reconstructed Visor.
The launcher verifies sizes and SHA-256 digests before writing the seven
Visor and eight Bastion outputs into `pax01`. The original MD3s remain
available. A failed verification aborts the import.

The goal is a single setup action. Today a ZIP alone cannot reproduce
that import without both patches. WVD2 is reversible with the demo inputs.
Keep the separate publication review in [WIRED-ASSETS.md](../../WIRED-ASSETS.md).
This decision grants no permission to publish the deltas.

## Filling content gaps

1. Reproduce the gap in a clean profile with the free data and q3now
   packages only. Check VFS aliases, embedded textures and the Release
   material catalog before commissioning an asset.
2. For missing models, use Blender MCP during development to create an
   original design from q3now's gameplay requirements. Record authorship,
   source inputs and distribution permissions. Keep the editable project
   with the authoring sources outside the runtime package. Never trace,
   extract or repackage a retail model as a free replacement.
3. Export the supported runtime model, skins and materials under
   `apps/q3now/content/`. Use distinct q3now paths. Connect them through
   the existing character manifests or item registration. A player needs
   neither Blender nor MCP. A new original asset needs no Visor delta.
4. Keep the original game behavior. Verify scale, bounds and pickup
   visibility for runes. For monsters verify poses, animation events,
   attacks and sounds against the server. A missing sound needs its own
   cleared source. An original model does not make a retail map available.
5. Test the free profile first, then repeat with optional packages mounted.
   Select any optional original explicitly so archive ordering cannot hide
   the free asset. Rebuild affected material catalogs and verify Release
   rendering, including map transitions.

## Long-term goal · q3now with its own game data

Over time, replace dependencies on legacy game data with original q3now
work. The first milestone is one playable map and encounter in a clean
profile using only Wired runtime resources and the q3now packages. Test
without `base/pax01`, retail archives, demo-derived deltas, loose files
or a pre-existing material cache. Build any required Release catalogs
from the same original inputs.

Track the remaining dependencies per map and encounter, including geometry,
textures, characters, animations, weapons, items, sounds, fonts and UI.
Expand that test as each dependency is replaced. Once the entire default
experience passes, a fresh installation can skip the legacy data download
and import. Existing Quake content can remain an optional compatibility
feature. The current launcher still requires the shared data set.

## Release criteria and known gaps

The free profile is the release baseline. Check it without cached retail
assets or catalogs. Every advertised free map must load, render and support
its gameplay objectives. Supply cleared dependencies or keep an incomplete
map out of the free selection until it passes. Test optional content separately.

At adoption, 19 arena maps failed material generation in the preview profile
without Q3 retail packages. Their presence in `pax01` does not establish
playability. The [Q1 campaign checks](../q1-episode-validation.md) used
`pax05` for the full campaign. They do not certify the free profile.

See the [free profile inventory](../free-content/README.md) for the per-map
Release results, missing paths and reproduction steps tracked in TASK-287.
