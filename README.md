# q3now

[![build](../../workflows/build/badge.svg)](../../actions?query=workflow%3Abuild)

q3now runs on Wired, a game engine forked from id Tech 3. The client is
`wired` and the dedicated server is `wired-headless`. The shared core,
client, server, bot library, native platform adapters and renderers live
under `src/engine/`. The [Render Abstraction Layer](#render-abstraction-layer-ral)
connects the shared renderer to four graphics APIs. The browser adapter lives
in `src/engine/web/`.
q3now server and client modules live in `apps/q3now/src/gamesv/` and `apps/q3now/src/gamecl/`.

| Component | Package command | Runtime content |
|---|---|---|
| Wired | `make -C src/engine package` | `src/engine/system/`, `assets/runtime/` and generated fonts |
| q3now | `make -C apps/q3now package` | `apps/q3now/content/`, shared resources and role-specific VMs |

Run [the font setup and verification](tools/msdf/README.md) before packaging.
Use `make -C src/engine build` for the native binaries and `make check-app-packages`
to verify the archives after building the VMs. See [repository layout](docs/decisions/003-repository-layout.md)
for current C/C++ paths and the migration plan.

## q3now vs Quake III Arena

|                  | Quake III Arena (1999)   | q3now (2026)                     |
|------------------|--------------------------|----------------------------------|
| Gameplay         | Vanilla Quake 3          | New q3now Competitive Gameplay   |
| Map Formats      | Q3 Maps                  | Q3 + Q1 Maps                     |
| Map Navigation   | Static AAS Files Needed  | Runtime Recast Navmesh           |
| Model Formats    | MD3                      | IQM, MD3                         |
| Image Formats    | JPEGLIB, Targa, PCX, BMP | PNG, JPEG Turbo, Targa, PCX, BMP |
| Sound Formats    | Wave                     | Ogg Opus, Wave                   |
| Archive Formats  | PK3                      | SW3z, PK3                        |
| Compression      | ZIP Deflate              | LZ4, Zlib-NG                     |
| Fonts            | Bitmap Fonts             | MSDF Fonts                       |
| Network Protocol | UDP                      | HTTP/3                           |
| Virtual Machine  | QVM                      | WASM                             |
| Scripting        | Quake Scripts            | LUA Scripting (LuaJIT)           |
| Window System    | Win32 + XLib             | SDL3                             |
| Input System     | DirectInput + X11        | SDL3 Input                       |
| Sound System     | DMA (DirectSound + OSS)  | miniaudio (WASAPI + PulseAudio)  |
| Renderer         | OpenGL                   | [RAL](#render-abstraction-layer-ral) with four backends |

## Gameplay Features

### Game Modes

- **King of the Hill (KOTH)** — custom game type: control the marked zone to
  score
- **Last Man Standing (LMS)** — survival game type with limited lives

### Movement

- **Pro physics** — thanks to ancient knowledge of QuakeWorld, QWFix, Promode,
  CPMA, etc. adjusted physics for providing best competitive match experience
- **Wall jumps** — strafe into a wall to gain a vertical boost

### Combat

- **Weapon rebalancing** — plasma, rocket, grenade, machinegun, shotgun all
  tuned
- **Instagib mode** — `g_instagib 1` for one-shot railgun kills, players spawn
  with railgun only
- **Excessive mode** — over-the-top weapon damage and fire rates for chaotic fun
- **New armor system** — health/armor caps rebalanced; armor shards replaced
  with +5 health pickups
- **Spawn Protection** — attacker gets no points for spawnkills

### Weapons

- **Grappling hook** — bind `+button5` to fire the hook
- **Nailgun replaced** by plasma rifle; chaingun removed
- **Proximity launcher and BFG removed** — cleaner weapon roster
- **Lightning gun discharge** — touch enemies to discharge the LG
- **Teleporting missiles** — missiles can pass through teleportation devices

### HUD / UI

- **Colored player names** — extended 17-color palette (A–P codes)
- **Third-person mode** — allows third-person view
- **Weather conditions** — Rain, snow, clear weather modes
- **Lens flares** — Lens flares on missiles and light areas
- **Detailed scoreboards** — Keeps the weapon-specific stats

## Running multiple apps

A Wired **distribution** bundles the engine with zero or more **apps**.
Each launch creates an **instance** with its own numeric ID. One distribution
can run different apps side by side or open multiple instances of one app.

After [building Wired](BUILD.md), use `make run-shell` to start with no
active app. Use `make run-q3now` to start q3now directly. When launching
the Wired binary, `+set cl_startApp <id>` selects an installed app at startup.

To build a local distribution with q3now and a second canvas app, replace
`<id>` with the app ID from its `apps/<id>/app.json` file.

```sh
make distro-q3now-build DISTRO_APPS="q3now <id>"
```

Open the launcher in `distros/q3now/build/release/` and start q3now.
Press `~` to open the [Lua console](docs/decisions/002-wired-lua-console.md).
Enter each command separately, using the second app's ID in `app_open`.

```lua
app_list()
app_open("<id>")
app_list()
```

The first call lists installed apps, including those with no running
instances. The second listing shows the new instance under its app.
If its numeric ID is `2`, use `app_focus(2)` to send it keyboard input,
`wired.instances[2]` to access its Lua exports and `app_close(2)` to
close just that instance. Use `app_focus("shell")` to return to Wired.

See [application lifecycle and focus](docs/decisions/001-wired-applications.md)
for how Wired manages running instances.

## Engine Features

Built on [Quake3e](https://github.com/ec-/Quake3e), with significant additions:

- relative (raw-delta) mouse input via SDL3, enabled with **\in_mouse 1**
  (0 disables mouse input)
- unlagged mouse events processing, can be reverted by setting **\in_lagged 1**
- **\in_minimize** - hotkey for minimize/restore main window (win32-only, direct
  replacement for Q3Minimizer)
- **\video-pipe** - to use external ffmpeg binary as an encoder for better
  quality and smaller output files
- significantly reworked VM system (WASM via WAMR, with native-module fallback)
- game modules run as `.wasm` or platform AOT, with explicit interpreter-only
  and AOT-preferred policies ([details](WASM.md))
- improved server-side DoS protection, much reduced memory usage
- raised filesystem limits (up to 20,000 maps can be handled in a single
  directory)
- reworked Zone memory allocator, no more out-of-memory errors
- SDL3 backend (video, audio, input) with gamepad/controller support and Wayland
  preference on Linux
- audio device selection via `\s_sdlDevice` cvar (lists available playback
  devices at startup)
- SDL version printed at engine startup for diagnostics
- tons of bug fixes and other improvements

## Wired UI

Wired draws the [shell](assets/runtime/ui/shell.wui) and
[console](assets/runtime/ui/console_panel.wui) even when no app is running.
Each [app instance](docs/decisions/001-wired-applications.md) keeps its own
navigation stack, focus, cursor and dialogs. The compositor places app
surfaces in the window and draws system overlays above them. Two instances can show different screens while
sharing font atlases and menu definitions.

In q3now, the [Lua menu manifest](apps/q3now/content/scripts/menus.lua)
loads `.wui` files. The [main menu](apps/q3now/content/ui/main.wui) arranges
reusable widgets in a column. The [in-game HUD](apps/q3now/content/ui/classic.wui)
uses the same layout system for gameplay information.

- **Layout.** Size elements relative to a parent or viewport, use pixels for
  fine details and change the arrangement at responsive breakpoints.
- **Appearance.** [Design tokens](assets/runtime/ui/_tokens.wui) give colors,
  fonts and spacing shared names. Themes can override individual values.
- **Behavior.** Lua bindings supply data and actions. Conditions select which
  elements appear, and repeating items turn a collection into a list.

See the [layout reference](docs/wired/ui/wired-layout.md) for worked examples
and the [design system](docs/wired/ui/wired-ui-v2.md) for themes and animation.

## Render Abstraction Layer (RAL)

Quake III Arena's renderer sent drawing commands directly to OpenGL.
Wired separates scene preparation from the graphics API. A map, model or
HUD can use the same rendering code across Vulkan, Metal, OpenGL 4.6 Core
and WebGPU.

1. The [shared frontend](src/engine/render/frontend/) prepares scene data.
   It handles tasks such as decoding images, preparing model geometry and
   determining how lighting applies to world surfaces.
2. The [RAL core](src/engine/render/ral/core/ral.h) defines buffers, textures,
   pipelines and commands. Passes that use the [frame graph](src/engine/render/ral/core/frame_graph/)
   declare which resources they read and write so the graph can order the work.
3. The [backend](src/engine/render/ral/backends/) translates that work into
   native GPU commands and presents the frame. Device capabilities determine
   which features and formats are available.

For example, when q3now loads a Quake 1 map, all four backends use the
[same code](src/engine/render/frontend/r_q1_texture.c) to expand embedded
textures. Fixing a palette error there corrects the map across graphics APIs.
Each backend still controls how it uploads those pixels to the GPU.

Select a native backend with `+set cl_renderer <name>`, for example
`+set cl_renderer metal` or `+set cl_renderer vulkan` on macOS.
The browser client uses WebGPU.

## Build & Release

See [application packages and releases](BUILD.md#application-packages-and-releases) for setup, output paths and validation.

**First-time setup** — after cloning, initialize submodules before building:
```
git submodule update --init --recursive
```


| Command                    | What it does                                                   |
|----------------------------|----------------------------------------------------------------|
| `make`                     | List app, distribution and root targets |
| `make all` | Build Release and refresh the q3now packages |
| `make build DEV=1`         | Reconfigure the shared build tree + build Debug                    |
| `make -C distros/q3now launcher`     | Build the Go/Wails launcher                                    |
| `make create-q3now-packs`        | Package apps/q3now/content/ + VM modules into q3now pack                   |
| `make run-q3now-launcher`        | Build + assemble + codesign + open launcher                    |
| `make run-game`            | Build + assemble + run engine (main menu)                      |
| `make run-game MAP=arena7` | Build + run + load map                                         |
| `make run-game DEV=1`      | Debug build, native dylibs, developer mode                     |
| `make run-game VM=1`       | VM game modules (sv_pure 1)                                    |
| `make check`               | Verify VM modules, dylibs, q3now pack, codesign, JIT entitlement |
| `make -C distros/scratch release` | Package Wired with no applications |
| `make -C distros/q3now release` | Build q3now with its [Wails launcher](distros/q3now/launcher/), check, sign and package (root alias `make release-q3now`) |
| `make bundle-q3now-dmg`          | Package signed `q3now-<version>-<arch>.dmg` (macOS)            |
| `make bundle-q3now-tar`          | Package `q3now-<version>-<arch>.tar.gz` (Linux)                |
| `make bundle-q3now-docker`       | Build Docker image for headless server                         |
| `make bench DEMO=four`     | Timedemo benchmark                                             |

**VM backend:** Set `USE_WASM=1` to compile VM game modules via WAMR.
See [WASM.md](WASM.md) for architecture, build instructions, and design
decisions.

**Archive format:** Set `USE_SW3Z=1` for sw3z archives (default: legacy pk3).

**Code signing:** `make bundle-q3now-codesign` applies ad-hoc codesigning with
`com.apple.security.cs.allow-jit` on macOS, enabling the ARM64 JIT interpreter
at full speed.

**In-game diagnostics:** type `\q3now_engine` in the server console to print
engine version, active renderer, `vm_rtChecks`, and `com_maxfps`.

## Docker Headless Server

[![Docker Hub](https://img.shields.io/docker/pulls/eserozvataf/q3now)](https://hub.docker.com/r/eserozvataf/q3now)

Run a q3now headless server with Docker:

```bash
docker run -d -p 27960:27960/udp \
  -v /path/to/your/base:/home/wired/base \
  -e WIRED_HOSTNAME="My Server" \
  -e WIRED_MAXCLIENTS=16 \
  eserozvataf/q3now +map arena7
```

Mount your game assets (`pak0.pk3`, custom maps, `server.cfg`) into the
`base` volume. See `docker/docker-compose.yml` for a complete example with
all available environment variables.

QUIC transport is enabled by default. A self-signed TLS certificate is
auto-generated in `/home/wired/certs/` on first start. For production,
mount a real cert via `WIRED_WIREDNET_CERT` / `WIRED_WIREDNET_KEY`.

| Environment Variable | Engine Cvar            | Description                   |
|----------------------|------------------------|-------------------------------|
| `WIRED_HOSTNAME`        | `sv_hostname`          | Server name                   |
| `WIRED_MAXCLIENTS`      | `sv_maxclients`        | Max players                   |
| `WIRED_RCONPASSWORD`    | `sv_wiredRconPassword` | Wired RCON password           |
| `WIRED_GAMETYPE`        | `g_gametype`           | 0=DM, 1=Duel, 3=TDM, 4=CTF    |
| `WIRED_SCORELIMIT`      | `g_scorelimit`         | Score limit                   |
| `WIRED_TIMELIMIT`       | `g_timelimit`          | Time limit (minutes)          |
| `WIRED_WIREDNET_CERT`   | `sv_wirednetCertFile`  | Path to TLS certificate (PEM) |
| `WIRED_WIREDNET_KEY`    | `sv_wirednetKeyFile`   | Path to TLS private key (PEM) |
| `WIRED_EXEC`            | `+exec`                | Execute a config file         |
| `WIRED_EXTRA_ARGS`      | _(verbatim)_           | Arbitrary engine arguments    |

## Documentation

| Document | Covers |
|---|---|
| [BUILD.md](BUILD.md) | Per-platform build setup and toolchain prerequisites |
| [WIRED-ASSETS.md](WIRED-ASSETS.md) | Browser sandbox architecture, shared model and map assets, and runtime formats |
| [Wired UI layout](docs/wired/ui/wired-layout.md) | Coordinates, layout, transitions and Lua bindings |
| [Wired UI design system](docs/wired/ui/wired-ui-v2.md) | Tokens, themes, glyphs and animation curves |
| [Wired map metadata](docs/wired/maps/meta-format.txt) | Map catalog and loading screen formats |
| [Model compiler guide](tools/wired-assets/README.md) | Compile GLB to IQM in Node or a browser worker and package the results |
| [GAME-DATA.md](GAME-DATA.md) | Getting game data from zero — what you need to own, and where files land |
| [SUBMODULE-PATCHES.md](SUBMODULE-PATCHES.md) | How `src/libs/` submodule changes are carried — **read this before editing anything under `src/libs/`** |
| [WASM.md](WASM.md) | WASM VM backend and the wasi-sdk pin |
| [BUILD-RUST.md](BUILD-RUST.md) | Rust component build |

_This repository contains no game art, maps or sounds._ You do **not** need to
own Quake III Arena: the launcher downloads a redistributable bundle that
includes the Q3 and Team Arena demo paks, the point-release patch paks, and the
Quake 1 shareware episode. Owning retail Q3A adds the stock map roster on top.
Building the repository is still required regardless — `default.cfg` ships only
in the repo-built pack. See [GAME-DATA.md](GAME-DATA.md).

## Contacts

Discord channel: https://discordapp.com/invite/X3Exs4C

## Thanks

q3now contains code from;

- better-gibs-mod
- BrightArena
- CNQ3
- ioEF engine
- ioquake3
- NetRadiant's q3map2
- OpenArena
- OpenMoHAA
- OSP2
- OSP2-BE
- Quake 3 Arena
- Quake 3 Team Arena
- [Quake-III-Arena-Kenny-Edition](https://github.com/kennyalive/Quake-III-Arena-Kenny-Edition)
- Quake3e
- RTCW MP
- RTCW SP
- spearmint
- Tremulous
- Unlagged
- Wolfenstein: Enemy Territory
- World of Padman
- Xreal
- ZEQ2-lite
- ZNudge
