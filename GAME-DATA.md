# Game data

How a machine with **no game files at all** gets to a running q3now, what you
do and do not need to own, and where everything lands.

---

## 1. Building the q3now packages

Run `make -C apps/q3now package` to compile the VMs and package the game.
The app supplies its own `default.cfg` from `apps/q3now/content/`. The Wired
shell can start independently with `system/pax01.sw3z`.

---

## 2. Two independent pack layers

Both are required; neither substitutes for the other. `FS_Startup` scans the
install resource directory first, then the home path.

| Pack | Contents | Produced by | Lands in |
|---|---|---|---|
| `pax21.sw3z` | `default.cfg`, `ui/`, `scripts/`, fonts | `make create-q3now-packs` (from `apps/q3now/content/` and `assets/runtime/`) | `<app>/Contents/Resources/base/` (macOS) · `base/` next to the binary elsewhere |
| `pax21-client.sw3z`, `pax21-server.sw3z` | `vm/gamecl.wasm`, `vm/gamesv.wasm` respectively | `make create-q3now-packs` | alongside `pax21.sw3z` |
| `pax01.sw3z` | art, maps, sounds | the launcher, from the redistributable bundle | `~/wired/q3now-preview/base/` |

`pax21` sorts after `pak0`–`pak8`, so game logic in it overrides stock content.

The launcher applies a private Visor delta during `pax01.sw3z` import.
The local pack retains the original MD3s alongside the IQM, material maps
and `characters/visor/source/visor_natural.blend`. Preserve the original
install and keep these files and the delta out of `apps/q3now/content/` and releases.
See [local conversion and distribution](WIRED-ASSETS.md#local-conversion-and-distribution).

---

## 3. You do not need to own Quake III Arena

The launcher downloads a redistributable bundle:

```
distros/q3now/launcher/internal/pipeline/orchestrate.go:25
	IDQuake3PackURL = "https://objects.eser.live/quakedata/id-quakepack.zip"
```

It is cached and extracted under `~/wired/q3now-preview/downloaded/`, then
repacked into `pax01.sw3z`. EULA acceptance is recorded in `settings.json`.

**What the bundle contains:** the Quake III demo pak (`demoq3/pak0.pk3`), the
Team Arena demo pak, the Q3/Q3TA point-release patch paks (`baseq3/pak1..pak8`,
`missionpack/pak1..pak3`), the **Quake 1 shareware** pak (`id1/pak0.pak`), CPMA,
HQQ, a weapon-remodel pack, and 13 community maps.

**What it does not contain:** the retail content paks `baseq3/pak0.pk3` and
`missionpack/pak0.pk3`.

### Playable without owning anything

* Renamed Q3 arenas — `arena1` (q3dm1), `arena6` (pro-q3dm6), `arena7` (q3dm7),
  `arena17` (q3dm17), and others
* `arenat*` Team Arena maps, `arenax*` community maps
* **Quake 1 shareware episode 1: `e1m1`–`e1m8` and `start`**, sourced from
  `id1/pak0.pak` inside the bundle
  (`distros/q3now/launcher/internal/pipeline/proc_q3copy_entries_pax01.go:2038-2049`)

> `e1m1` — the map the WiredIntel navigation work targets — comes from the
> bundle's Quake 1 shareware pak. **No separate Quake 1 installation is needed.**

### What owning retail Quake III Arena adds

The GUI and CLI use the same local import path. Without a selected
installation, the launcher creates only `pax01.sw3z`. For a local install,
run `q3now assets import --q3path "/path/to/Quake 3 Arena"` after the
normal bundle download.

| Source under the selected install root | Local output |
|---|---|
| `baseq3/pak0.pk3` | `pax02.sw3z` |
| `missionpack/pak0.pk3` | `pax04.sw3z` |

The importer reads each selected PK3 archive index before starting
any package job. It skips absent packs and rejects an explicit root with
neither archive. Patch files and unrelated mods cannot supply either retail
job. An optional cooked material snapshot requires the base game archive.
Keep both outputs and their source assets local and out of releases.

The two retail packs cover the stock map roster including `q3dm0`–`q3dm19`,
`q3ctf1`–`q3ctf4`, `q3tourney1`–`q3tourney6`, `mpteam1`–`mpteam8` and
`mpterra1`–`mpterra3`. The demo and shareware maps above remain playable
without a retail installation.

Auto-detection requires **all** of `baseq3/pak0.pk3` … `pak8.pk3` to be present.
Search locations are per-platform (`distros/q3now/launcher/internal/config/paths_{darwin,linux,windows}.go`);
on macOS:

* `~/Library/Application Support/Steam/SteamApps/common/Quake 3 Arena`
* `~/Library/Application Support/GOG.com/Games/Quake III Arena`
* `~/q3now/old-q3`

### Interpreting the 32-map visual audit

The original audit used local `pax01.sw3z` and the q3now `pax21.sw3z` with VFS
aliases enabled. Of 604 missing surface references, 512 had a same-stem
candidate in the retail import tables. Matching a filename alone cannot
establish shader equivalence or grant redistribution rights.

For the other 92 map/reference pairs, the local source archives explain
two distinct causes.

* **82 shader references on 11 community maps.** The original map PK3s
  contain the declarations in 15 shader scripts. The pax01 import list
  omits these scripts. Static inspection found 51 references whose texture
  inputs match local paths or aliases, 17 with extension mismatches, 13
  with potential retail dependencies, and one fog shader with no external
  texture. Keep shader definitions and their dependencies separate when
  auditing. Any future local import must account for duplicate definitions
  across packs.
* **10 texture references on six Q1 maps.** The Q1 adapter maps lava
  and slime to `textures/liquids/lavacrust` and `textures/liquids/slime2`.
  The Team Arena demo's `scripts/liquid.shader` requested three image paths
  missing from the original pack combination. The BSPs contain valid 64×64
  textures, but the adapter intentionally selects animated materials.

Counts refer to one occurrence per map and path. The 92 pairs cover
84 distinct paths. These results describe static dependencies only.

### Rebuilding the q3now liquid materials

Run `node apps/q3now/tools/liquids.mjs` with Node 22 or later, then
`make package-q3now`. Use `node apps/q3now/tools/liquids.mjs --check` to
verify periodicity and compare the generated pixels with the committed PNGs.

The generator uses math and fixed seeds without reading any game images.
It writes three 1024×1024 tiles under `apps/q3now/content/textures/liquids/`.
The q3now shader blends a drifting `lavacrust.png` layer over `lava.png`
and animates two samples of `slime7e4.png`. All three ship in `pax21.sw3z`.
VFS aliases resolve the demo shader's corresponding `.tga` requests.
The repeat audit cleared all ten pairs across `start`, `e1m1`, `e1m4`,
`e1m6`, `e1m7` and `e1m8`, leaving 594 missing surface references.
Retail imports remain separate.

For Release builds, refresh the local material catalog for each affected
map after updating the package. Load the map with a development renderer
and run `projectCookMaterials` in the same profile before testing Release.
A stale catalog can cause Metal to reject the world and show a black frame.

---

## 4. Per-user layout

Engine state lives under `~/wired/<PRODUCT_NAME><CHANNEL_SUFFIX>/`, which by
default is `~/wired/q3now-preview/`. The names are set at the top of
`CMakeLists.txt`; override with `-DPRODUCT_NAME=` / `-DCHANNEL_SUFFIX=`.

```
~/wired/q3now-preview/
├── base/
│   ├── pax01.sw3z          ← launcher-produced art/maps/sounds
│   ├── settings.json       ← EULA acceptance, launcher config
│   └── qconsole.jsonl      ← structured log sink
└── downloaded/             ← id-quakepack.zip cache + extraction
```

`fs_installpath` is separate: it is where the engine binary and `pax21.sw3z`
live. Do **not** override `fs_installpath` to work around a missing map — the
game resolves its own asset paths, and overriding it produces `Can't find map`.

The install root differs per platform, and `Q3DIR` in the Makefile (`:137-157`)
is the authority:

| | install root | binaries | paks |
|---|---|---|---|
| macOS | `/Applications/<app>.app` | `Contents/MacOS/` | `Contents/Resources/base/` |
| Windows | `%LOCALAPPDATA%/Programs/<app>` | same dir | `base/` |
| Linux | `~/.local/share/<app>` | same dir | `base/` |

`~/wired/<product><channel>/` (the home dir above) is **the same shape on every
platform** — only `$HOME` changes. Binaries carry an arch suffix: `wired.arm64`,
`wired.x64[.exe]`.

### Writing a script that needs these paths

Source the helper — do not re-derive, and never hardcode:

```bash
. "$(git rev-parse --show-toplevel)/tests/lib/wired_paths.sh"
echo "$WIRED_BASE"      # ~/wired/q3now-preview/base — screenshots, qconsole.jsonl
echo "$WIRED_BINARY"    # GUI binary, arch- and platform-resolved
echo "$WIRED_BINARY_HEADLESS"  # headless binary
echo "$WIRED_GAMEDATA"   # installed paks
```

Every value honours a pre-set environment variable, so a caller can still point
a run elsewhere without editing the script.

This helper exists because ~14 test scripts each invented their own answer and
most baked in one developer's Windows layout (`/c/Users/<name>/...`). That broke
every non-Windows run and leaked a personal directory structure into a public
repo. If you find yourself typing an absolute path into a script, that is the
bug — the layout is fixed and documented, so there is nothing to guess.

Two related traps, both of which have cost real debugging time:

- **Do not hand-assemble a run** (copying paks into a scratch dir, setting
  `fs_homepath` yourself, writing a `.cfg` and `+exec`-ing it). Use
  `make run-game` / `make run-q3now-headless`, or call an existing script in `tests/`.
  If none fits, extend one (add a `--mode`) rather than starting a new one.
- **`_DEBUG`-only functionality is invisible in release builds.** `USE_ZONE_ID`
  (`common.c:409-412`) and `wui_test_dump_clay` are compiled out, so a release
  binary cannot witness a zone-consistency failure or emit a Clay dump. A probe
  that "found nothing" on release found nothing because nothing could be found.
  Check with `strings <binary> | grep -c '<the assertion text>'` before trusting
  a green result.
- **Screenshots always land in `$WIRED_BASE/screenshots/`** —
  `~/wired/q3now-preview/base/screenshots/`, no matter which directory the
  engine was launched from. The `screenshot` command logs a path relative to
  `fs_homepath` (`Screenshot saved as screenshots/<stamp>.png`), which reads
  like a cwd-relative path and is not one. Go straight to the fixed location;
  do not go hunting for it with `find`. Two ways this has cost real time:
  reading a truncated `ls | head` as an empty directory and concluding the
  write had failed, and treating the "saved" line as proof a file exists — it
  is printed without checking `FS_WriteFile`'s result
  (`src/engine/render/ral/backends/vulkan/renderer/tr_init.c:1164`), so it says the write was *attempted*, not that
  it landed. Stat the file.
- **Never put two quoted strings next to each other in a `.wui`.** botlib
  concatenates adjacent quoted strings the way C concatenates string literals
  (`botlib/l_precomp.c:2756`, inside `PC_ReadToken`), and it does so
  recursively — a run of four collapses into *one* token, not two pairs. So
  `setstate "ui_settingsSection" "network"` reaches the handler as a single
  argument `ui_settingsSectionnetwork`, and handlers that guard with
  `if ( numArgs < 2 ) return;` do nothing at all, without a warning. The same
  fusion empties `cvarStrList { "Label" "value" ... }` lists and collapses
  `showCvar { "4" "5" }` into `45`, which matches neither value.

  Write list entries and script arguments **unquoted**
  (`setstate ui_settingsSection network`, `showCvar { 4 5 }`). A bare token
  between two quoted ones also breaks the run, which is why
  `cvarFloatList { "Beginner" 1 "Casual" 2 }` is unaffected — the numbers
  separate the strings. `cvarStrList` now warns when it ends up empty; the
  other shapes are still silent.

---

## 5. Walkthrough

```bash
# 1. build (see BUILD.md) — produces pax21.sw3z
make all

# 2. build and run the launcher; accept the EULA, let it download and import
#    (one-time per machine: skip this when pax01.sw3z already exists, see step 3)
make run-q3now-launcher

# 3. verify the data landed
ls -l ~/wired/q3now-preview/base/pax01.sw3z

# 4. run
make run-game MAP=arena1
make run-game MAP=e1m1
```

`make run-q3now-launcher` needs the Wails CLI:
`go install github.com/wailsapp/wails/v2/cmd/wails@latest`, with `$(go env GOPATH)/bin`
on `PATH`.

### What `make run-game` does and does not need

`make run-game` builds the engine and packs (`pax21.sw3z`), installs them into
the app bundle (`/Applications/<app>.app` on macOS), then starts the engine
directly. It does **not** download game data and does not need the launcher
to have been run *in the same session*: it only needs `pax01.sw3z` to already
be in `~/wired/q3now-preview/base/`. So:

| Situation | What to run |
|---|---|
| New machine, no `pax01.sw3z` | `make run-q3now-launcher` once (after a successful build), then `make run-game` |
| `pax01.sw3z` already present | `make run-game` alone |

If `make run-game` stops before the game starts, it is a build failure, not a
data problem. Read the first `FAILED:` line. On macOS the two known causes
are a missing Metal Toolchain and an empty `CMAKE_OSX_SYSROOT`; both are
described under *macos* in [BUILD.md](BUILD.md).

### Verifying a specific map is present

```bash
unzip -l ~/wired/q3now-preview/base/pax01.sw3z | grep 'maps/e1m1'
```

A map that resolves in the pack but still fails to load is an engine or entity
problem, not a data problem — do not go hunting for asset directories. Paths are
fixed by `CMakeLists.txt` and the `FS_Get*Path` family in
`src/engine/qcommon/qcommon.h`.
