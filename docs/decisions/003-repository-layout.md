# ADR 003 — Wired and application source layout

Accepted on 2026-12-23 for TASK-13 and TASK-153. The first phase covers
packages and source inventory. The second phase moves one source module group at a time.

## Ownership

A source path describes who maintains a file. The VFS path inside an archive
describes how it is loaded. Changing one does not require changing the other.

| Source | Owner and purpose |
|---|---|
| `src/engine/` | `qcommon/`, `client/`, `server/`, `botlib/`, build rules, guest SDK and shell defaults in `system/` |
| `src/engine/web/` | Browser platform adapter and JavaScript client modules |
| `apps/q3now/web/content/` | Browser-only q3now content for the web package |
| `src/engine/sdl/` | Shared window, input and surface backends |
| `src/engine/{unix,macosx,win32}/` | Platform entry points and OS services |
| `src/engine/render/` | Shared frontend, render abstraction layer (RAL) and backend implementations |
| `docs/wired/` | Wired developer references, kept outside runtime packages |
| `distros/q3now/packaging/` | Platform packaging, signing, installation and service files |
| `assets/runtime/` | Shared runtime files, including font shaders, UI tokens, shell, console and debug panels |
| `assets/_sources/` | Authoring inputs, including fonts and glyph lists. [Generated atlases](../../tools/msdf/README.md) go in `build/generated/fonts/`. Font intermediates go in `build/fonts/`. Local `assets/_sources/models/` stays out of Git and runtime packages. |
| `apps/<id>/` | Application Makefile, `app.json` and app-specific VFS tree in `content/` |
| `distros/q3now/launcher/` | q3now Go/Wails launcher, frontend, game data imports and installer resources |
| `apps/q3now/src/{gamesv,gamecl}/` | q3now server, client and shared game sources for native, WASI and browser modules |
| `src/libs/` | Vendored dependencies |
| `cmake/`, `tools/`, `tests/` | Shared build logic, developer tools and tests |
| `build/` | Shared engine and tool builds, fonts, system archive, engine-adjacent `base/` for native and VM workflows |
| `build/apps/<id>/` | Reusable app packages and sidecar manifests |
| `distros/common/` | Shared staging, shell startup and platform packaging helpers |
| `distros/<id>/` | App selection, startup policy and distribution-specific packaging |
| `distros/<id>/build/` | Ignored content tree, staged runtime and release archives |

Keep application menus, music, characters, maps, game settings and scripts
with the application. A shared file has one source owner even when two
archives need it. The package test rejects overlapping virtual paths within
a package. No engine header may depend on a game implementation header.

## Packaging

Each component Makefile exposes `build`, `package` and `run`. It reuses the
root Makefile for tool discovery, CMake configuration and build paths.
Run from the repository root with `make -C <component> package`.

* `src/engine` combines generated atlases, `assets/runtime/` and `src/engine/system/` in
  `system/pax01.sw3z`. Build native binaries separately before running.
* `apps/canvasprobe` packs its descriptor and content in `apps/canvasprobe/pax01.sw3z`.
  It gets common resources from Wired and requires no q3now data.
* `apps/q3now` builds both WASM modules. The shared `pax21.sw3z` carries
  the descriptor, content and a copy of shared resources for legacy
  `base/` installs. The client and server modules ship in `pax21-client.sw3z`
  and `pax21-server.sw3z`. The app package set also includes sidecar manifests.

## Distributions

An app can ship in multiple distributions. Each distribution declares its
app list and startup app independently. Scratch includes zero apps. The
q3now and Canvas Probe distributions each include their namesake by default.
The q3now distribution can also include Canvas Probe. Its launcher owns game
data import and starts q3now through the game-v1 adapter. That adapter
uses the existing `base/` mount. Shell builds mount `system/` and use
private CMake caches for their product profiles.

Compose the content tree from the selected packages on every build.
Never collect every app from a build cache or copy a user's profile.
Each distribution ignores its own `/build/`. Wails stores source icons
and Windows installer assets in `distros/q3now/launcher/build/`, so only
`bin/` is ignored there. See [release commands](../../BUILD.md#application-packages-and-releases).

Run `make check-app-packages` after the VM build. Preserve archive names,
mount points and save paths when moving source files.

## q3now source migration

The former `code/game` and `code/cgame` trees now live in `gamesv/` and
`gamecl/` respectively. These directory names match the server and client
module names. Both modules use `gamesv/bg_public.h`. CMake uses `Q3NOW_SRC`
for the application source root. Game modules resolve engine headers such
as `qcommon/q_shared.h` from the engine include root. The existing MCP
integration still compiles `bg_weapons.c`, `bg_misc.c` and `bg_gametypes.c`
in `qcommon_engine_shared`. Separating that integration is follow-up work.

The packaged WASI modules are `vm/gamecl.wasm` and `vm/gamesv.wasm`.
The browser loads Emscripten side modules under `/base/gamecl_wasm32.wasm`
and `/base/gamesv_wasm32.wasm`. Native libraries use the same
`<module>_<architecture>.<extension>` convention, for example
`gamecl_arm64.dylib`, `gamesv_x86_64.so` and `gamesv_x86_64.dll`.

## Wired source migration

The first engine move put `qcommon`, `client` and `server` together under
`src/engine/`. Keep their sibling includes relative. Use `WIRED_ENGINE_SRC`
in CMake for the engine include root. The build stamp is generated
under `src/engine/qcommon/wired/` and remains ignored.

The shared frontend and RAL live in `src/engine/render/`. Use
`ral/backends/` there for Vulkan, Metal, OpenGL 4.6 Core and WebGPU.
The `opengl` module requests a core context through `GLimp_InitOpenGL46`.

The native client defaults to Vulkan. For a missing Vulkan module or a
recoverable initialization failure, the next choice is Metal on macOS and
OpenGL 4.6 Core on Windows and Linux. WebGPU powers the browser client.
Static clients compile Vulkan or the same RAL OpenGL sources into Wired.
Keep `render/renderer/` (shared scene code) and
`render/ral/backends/vulkan/renderer/` (Vulkan drawing code) separate.

SDL3 owns windows, input and presentation integration. macOS combines
`unix/` system services with `macosx/` thread policy and surface code.
Windows uses `win32/` for native startup, system services and consoles.
The server exposes `botlib/` to the game VM. Recast/Detour supplies native
navigation while bot input, chat and goal handling still use `botlib/`.

Keep tests, CI filters, compiler response files and source-policy scans in
sync with each move. Compare the configured target inventory before and
after replacing the expected path prefix. For assertions that embed an
absolute path, a separate build with a diagnostic prefix map can distinguish
a changed file name from a code change. Keep real paths in the normal build.

## Source inventory

Use the same checkout configuration, generator, build path and platform for
both snapshots. Generate the compilation database with CMake and build both
VM targets before recording each snapshot.

```sh
python3 tools/source_layout.py build > build/before.tsv
# Move one module, update consumers, reconfigure and rebuild.
python3 tools/source_layout.py build > build/after.tsv
diff -u build/before.tsv build/after.tsv
```

The inventory lists working files under the engine, application, resource and migrated tool trees, every native
target/input pair in the compilation database and each WASM response-file
input. Check each removed row against the planned rename for the same
target. A source present on disk can still disappear from a glob. Compare the VM
response files in link order as well. Both modules must still compile the
same six shared game sources (misc, weapons, gametypes, pmove, slidemove
and tracemap).

For TASK-13 the macOS baseline had 2,759 native target/input pairs.
Retiring the two legacy OpenGL modules and their build helper removed
165 renderer pairs and one helper pair. All 2,593 remaining pairs matched
after path substitution. Both VM lists kept their original order (82 server
inputs and 51 client inputs). These counts describe that configuration.
Other platforms and browser builds need their own checks.

### Tool ownership

| Location | Role and verification |
|---|---|
| `src/engine/render/cook/lighting/` and `material/` | Shared filesystem adapters called by the renderer frontend. The lighting OPFS adapter has a Node contract test. |
| `tools/profile_imgui/` | Developer profiler. `WIRED_BUILD_IMGUI_TOOLS=ON` builds the standalone `wired_profile_host`. Keep it out of runtime packages. |
| `tools/shader_xlate/` | Offline shader translator used by `compile_xlate.mjs`. Build with `WIRED_BUILD_SHADER_XLATE=ON`. |

Build and test the web client with `make test-web-client`. The web package
takes Visor animation metadata from `apps/q3now/web/content/` without
adding the browser fallback to the native package.

Review explicit lists and discovery in `CMakeLists.txt`, `cmake/basegame.cmake`
and `cmake/utils/wasm_tools.cmake`. Check relative includes, ABI headers,
extract-meta, generated shaders, web cooking, Makefiles, Docker, CI, source
policy tests, formatter filters and ignore rules. Classify deployment scripts
under `ops/` only when their purpose is operating a deployment. Keep standard
build entry points in place. Start broad moves on a clean tree and keep
formatting changes separate.

## External projects

A separate checkout may own its own apps, distribution definitions and build
outputs. Its Makefile includes [the Wired project entry point](../../tools/wired-project/README.md)
through WIRED_ROOT. The engine never scans sibling repositories. Only the
consumer selects an external project. Public tests use the canvasprobe fixture.
