## Build Instructions

### First-time setup

After cloning, initialize submodules:

```
git submodule update --init --recursive
```

This initializes the vendored libraries and the nested MSDF generator.
Wired and q3now packages use generated fonts. Follow the
[font setup guide](tools/msdf/README.md) and run `make check-fonts`.
Windows builders can reuse verified host output with `FONT_PREBUILT=1`.

Some of those submodules carry Wired-specific changes that are **not** upstream. They are kept as patch files under `patches/` and applied automatically at CMake configure time — you do not run anything by hand. If you ever need to edit a file under `src/libs/`, read [SUBMODULE-PATCHES.md](SUBMODULE-PATCHES.md) first: a superproject records only a submodule's *commit*, never its *content*, so edits made in place are invisible to `git add -A` and are lost on the next clone.

The native and WASM builds also require the following tools.

* **CMake ≥ 3.25 and Ninja** — `make` is a thin wrapper around them, not a standalone build.
* **wasi-sdk** for q3now. The client and server role archives contain
  `vm/gamecl.wasm` and `vm/gamesv.wasm`. See [WASM.md](WASM.md) for the
  pinned version and install locations. Canvas Probe uses Lua and builds
  its runtime with WASM disabled.

### Root commands

Run `make` or `make help` to list public targets without starting a build.
Use `make all` for the engine and refreshed q3now packages, or `make build`
to refresh the role archives without the final manifest validation.
The root forwards `make app-<id>-<action>` to
`make -C apps/<id> <action>` and `make distro-<id>-<action>` to
`make -C distros/<id> <action>`. Command-line variables follow the action.

```sh
make app-canvasprobe-package
make distro-scratch-build
make distro-q3now-launcher
make distro-q3now-release DISTRO_APPS="q3now canvasprobe"
```

Root actions shared across components use the form `<verb>-<owner>[-<object>]`.
Use `wired` for engine resources, the app ID for app content and the
distribution ID for launchers, staging and release archives. For example,
`make package-wired-system` builds shared content, `make package-q3now`
packages existing VM outputs, and `make stage-q3now` assembles a runnable
distribution. Use `make run-q3now-launcher` to build, install to `Q3DIR` and
open the launcher. Use `make release-<id>` to select a distribution explicitly.

`make clean-all` and `make clean-distros` operate across owners.
`make run-shell` starts the empty shell and `make run-game` aliases
`make run-q3now`.

### Application packages and releases

An app owns its code, content and package recipe in `apps/<id>/`.
A distribution selects zero or more apps and owns the startup policy,
launcher, installer and release files in `distros/<id>/`. The reusable
packages live under `build/apps/<id>/`. The system package lives at
`build/system/pax01.sw3z`.

| Command from the repository root | Result |
|---|---|
| `make -C src/engine package` | Shared Wired system package |
| `make -C apps/q3now package` | Shared, client and server packages with manifests |
| `make -C apps/canvasprobe package` | Canvas Probe package with manifest |
| `make -C distros/scratch release` | Empty Wired shell |
| `make -C distros/q3now release` | Wired, q3now and its Wails launcher |
| `make -C distros/canvasprobe release` | Wired and Canvas Probe, starting Canvas Probe |
| `make -C distros/q3now launcher` | Wails developer install in `distros/q3now/launcher/build/bin/` |

Each distribution Makefile declares its app list and startup app.
Use `make -C distros/<id> package` to assemble just the selected VFS
tree under `distros/<id>/build/content/`. The `build` target assembles
a runnable tree under `build/release/` inside that distribution.
The `release` target also writes a versioned archive to the distribution's
`build/` directory. Linux uses tar.gz and Windows uses ZIP. macOS uses
DMG for q3now and ZIP for the two shell distributions.

To package both apps, run
`make -C distros/q3now release DISTRO_APPS="q3now canvasprobe"`.
The launcher starts q3now. Use `app_open canvasprobe` in the engine command
interface to open the second app. The game-v1 adapter requires the q3now
distribution and its `base/` mount, which already includes shared resources.
The shell distributions use `system/` and can select a bundled canvas app
with `DISTRO_START=canvasprobe` or leave `DISTRO_START=` empty.

Root aliases are `make release-scratch`, `make release-q3now` and `make release-canvasprobe`.
Use `DEV=0` (the default).
The default channel is preview. Pass `CHANNEL=public` to omit the channel
suffix and `VERSION=...` to pin the artifact version. No release target
publishes the result. macOS uses ad-hoc signing unless you supply
`CODESIGN_IDENTITY`. Distributing outside local development also requires
the appropriate platform signing and notarization steps.

**q3now.** Install Go, Node.js with npm and the Wails v2 CLI along with
the native dependencies below. The launcher module lives in
`distros/q3now/launcher/` and uses the repository's SW3Z Go module.
On a fresh checkout, run `make distro-q3now-launcher` before running Go
tests or invoking Vite directly. Wails generates `frontend/wailsjs/` from
the Go API and builds `frontend/dist/` for embedding. Both directories
are ignored. Rebuild after changing the exported Go API.
Run `(cd distros/q3now/launcher && go test ./...)` and
`bash tests/smoke-launcher.sh` after building the launcher.
The release runs the host checks and assembles the game under
`distros/q3now/build/release/` by default. Use a fresh dedicated directory
if overriding `Q3DIR`. Relative overrides resolve from the repository root.
Keep imported data in the user's profile. See [GAME-DATA.md](GAME-DATA.md).
GitHub Actions invokes the q3now release target and uploads its archives.

**Canvas Probe.** The release builds Wired in `distros/canvasprobe/build/runtime/`
with its own product name and profile. It requires the native Wired
toolchain, Go for SW3Z and the font tools. The release uses the
`wired_runtime` target and ships the client with `system/pax01.sw3z`
and `apps/canvasprobe/pax01.sw3z`. The startup entry point passes
`+set cl_startApp canvasprobe`. Open the extracted app on macOS,
`canvasprobe.cmd` on Windows or `./canvasprobe` on Linux. Linux requires the
runtime shared libraries from the target distribution.
For a macOS smoke test, pass the exact ZIP path to
`bash tests/distro-release-smoke.sh <zip>`. It verifies the signature,
starts Metal with an empty profile and checks that one Canvas Probe instance
reaches the home screen. Pass the scratch ZIP to the same test to check
that the shell starts with zero instances. Scratch uses a separate build
in `distros/scratch/build/runtime/`. Canvas Probe has no automatic publication job.

**Validation and cleanup.** After building the q3now VMs, run
`make check-app-packages` to verify package isolation. Run
`bash tests/release-provenance-check.sh --self-test` for the q3now
platform recipes and `bash tests/distro-packages.sh` for all four app
combinations and invalid selections. Use `make -C apps/<id> clean` to clear
an app's package outputs or `make -C distros/<id> clean` for one distribution.
Cleaning the q3now distribution also clears the Wails binary output.
Root `make clean` removes all of `build/`, including local experiments.
`make clean-all` also clears all three distribution outputs and launcher binaries.
Keep any irreplaceable data outside these trees.

---

### windows/cmake

Wired uses CMake as its build system, and **clang is the only compiler family across every platform**: Apple clang on macOS, clang on Linux, and llvm-mingw clang for Windows targets. MSVC is not supported.

**Windows binaries are cross-compiled from Linux.** The shipped `wired.x64.exe` comes from the `cross-windows` CI job (llvm-mingw inside a Debian container), not from compiling on a Windows machine. The Windows CI job consumes that artifact: it runs the cross-built tests, then builds only the launcher and packages the zip. See [Cross-compiling Windows binaries](#cross-compiling-windows-binaries-linux-windows) for the exact command.

**Building on Windows directly** remains supported for local development via MSYS2 CLANG64 (see [windows/msys2](#windowsmsys2)):
```
make all
```

This wraps `cmake` + `ninja` and produces `wired.x64.exe` and `wired-headless.x64.exe` in `build/` along with renderer DLLs and game modules. Copy resulting binaries from the created `build` directory. This path is not the one CI seals — if your results differ from a release build, reproduce with the cross container before filing.

**Platform backend:** the window/input/surface backend is SDL3 (`src/engine/sdl`) on every platform; SDL3 is a required build dependency. Audio is handled by miniaudio across all platforms.

---

### Cross-compiling Windows binaries (Linux → Windows)

The canonical path for shipping Windows artifacts. Needs only Docker:

```
docker build -t wired-cross-windows docker/cross-windows
docker run --rm -v "$PWD:/src" wired-cross-windows /src/docker/cross-windows/build.sh
```

Output lands in `build/cross-windows-docker/`: `wired.x64.exe`, `wired-headless.x64.exe`, the Vulkan and OpenGL renderer DLLs, `gamecl.wasm` / `gamesv.wasm`, and the `*_test.exe` suite (the container configures with `BUILD_TESTING=ON`).

The image pins llvm-mingw (UCRT flavour) and wasi-sdk; submodule patches under `patches/` are applied automatically at configure time. The toolchain file is `cmake/toolchains/llvm-mingw-x86_64.cmake`.

**A cross build proves compilation, not execution** — the resulting `.exe` cannot run on the build host. Runtime verification happens in the Windows CI job, which downloads the cross artifacts and runs the test executables *before* packaging, so a binary whose tests fail never reaches the zip.

**UCRT vs msvcrt:** llvm-mingw links against UCRT. This is the only meaningful runtime difference from the historical MSYS2-gcc builds, and it is a non-issue on Windows 10 and later.

---

### windows/msys2

Use the **CLANG64** environment, not MINGW64 — the single-toolchain policy (2026-08-14) means every
lane compiles with clang. The `clang64` repo carries the same library set under the
`mingw-w64-clang-x86_64-*` prefix. Its `gcc-compat` package provides the `cc`/`gcc` shims that point at clang;
LuaJIT's own Makefile calls `gcc`, so the build needs it.

Install the build dependencies from an `MSYS2 MSYS` shell:

* pacman -Syu
* pacman -S mingw-w64-clang-x86_64-toolchain mingw-w64-clang-x86_64-cmake mingw-w64-clang-x86_64-sdl3 mingw-w64-clang-x86_64-openssl mingw-w64-clang-x86_64-opus mingw-w64-clang-x86_64-opusfile mingw-w64-clang-x86_64-pkg-config mingw-w64-clang-x86_64-gcc-compat mingw-w64-clang-x86_64-ninja make git

CI installs only the `mingw-w64-clang-x86_64-*` libraries and toolchain from this list, without
`gcc-compat` and `ninja`: its Windows job consumes the cross-built engine instead of compiling it. A local engine build additionally needs `nasm`, and the
launcher needs `go` and `nodejs` — install those from the same `mingw-w64-clang-x86_64-*` prefix.

Then build from the `MSYS2 CLANG64` shell and copy the resulting binaries from the created `build`
directory, or install them directly:

`make install DESTDIR=<path_to_game_files>`

This produces a locally compiled engine. Release artifacts come from the cross container instead —
see [Cross-compiling Windows binaries](#cross-compiling-windows-binaries-linux-windows).

---

### generic/ubuntu linux/bsd

You may need to run the following commands to install packages (using a fresh Ubuntu installation as example):

* sudo apt install make clang cmake ninja-build libssl-dev mesa-common-dev
* sudo apt install libxxf86dga-dev libxrandr-dev libxxf86vm-dev libasound-dev
* sudo apt install libsdl3-dev

CI builds this lane with clang (installed from apt.llvm.org, matching the pinned clang-tidy major).
gcc is not exercised by the build system.

Build with `make all`

Copy the resulting binaries from created `build` directory or use command:

`make install DESTDIR=<path_to_game_files>`

---

### Arch Linux

The package `q3now-git` can either be installed through your favourite AUR helper, or manually using these commands:

Download the snapshot from AUR:

`curl -O https://aur.archlinux.org/cgit/aur.git/snapshot/q3now-git.tar.gz`

Extract the snapshot:

`tar xfz q3now-git.tar.gz`

Enter the extracted directory:

`cd q3now-git`

Build and install `q3now-git`:

`makepkg -risc`

---

### raspberry pi os

Install the build dependencies:

* apt install libsdl3-dev libxxf86dga-dev libssl-dev

Build with `make all`

Copy the resulting binaries from created `build` directory or use command:

`make install DESTDIR=<path_to_game_files>`

---

### macos

Apple Silicon (arm64) is the profile these steps were walked through on: macOS 26.6, Xcode command-line toolchain (Apple clang 21), Homebrew at `/opt/homebrew`. Intel Macs are not currently verified.

**1 — Toolchain and libraries**

```
brew install cmake ninja pkg-config sdl3 molten-vk openssl@3 opus opusfile
```

`openssl@3` is a hard configure requirement (`FIND_PACKAGE(OpenSSL REQUIRED)` — picoquic's TLS backend); it is easy to miss because CI's macOS runners preinstall it.

**Metal needs the full Xcode, not just the command-line tools.** The native Metal renderer (`ral_metal`) compiles `.metal` shaders with `xcrun metal`, which ships as a separate Xcode component. Install it once:

```
xcodebuild -downloadComponent MetalToolchain
```

Without it the build stops at the first shader step with `error: cannot execute tool 'metal' due to missing Metal Toolchain`.

`SDL3` is the only library CMake resolves from the system (`find_package(SDL3 REQUIRED)`); everything else heavy — zlib-ng, libjpeg-turbo, LuaJIT, picoquic/picotls, Recast/Detour — is a submodule built in-tree. MoltenVK is a *runtime* dependency of the Vulkan renderer: `src/engine/sdl/sdl_glimp.c` points SDL at a MoltenVK dylib before `SDL_Init`, preferring the copy next to the binary (`make copy-q3now-libs` places it there via `otool -L` discovery) and falling back to the Homebrew one. There is no `libvulkan.dylib` loader in this setup and none is needed.

**2 — Submodules**

```
git submodule update --init --recursive
```

**3 — wasi-sdk** (required — see *First-time setup* above)

Install the pinned release for `arm64-macos` under `/opt/wasi-sdk`, or point `WASI_SDK_PATH` at it. Verify with `/opt/wasi-sdk/bin/clang --version`.

**4 — Build**

```
make all
```

`make` wraps `cmake` + `ninja`. Invoking CMake directly is also supported via presets — `cmake --preset release && cmake --build --preset release` — which carry the same configuration `make` uses (a bare `cmake -B build` does **not**: it would silently configure without WASM). On macOS CMake assembles a single product bundle rather than loose binaries:

```
build/q3now-preview.arm64.app/Contents/MacOS/{wired.arm64, wired-headless.arm64}
build/wired_{metal,opengl,vulkan}_arm64.dylib
build/base/pax21.sw3z
```

**Verifying the build actually succeeded.** `make`'s exit status is not a reliable health signal — a failing `ninja` sub-command can still leave a zero exit at the top of a pipeline. Check for the artefacts instead:

```
test -x build/q3now-preview.arm64.app/Contents/MacOS/wired.arm64 && echo OK
```

To collect *all* compile errors rather than stopping at the first, run `ninja -k 0` inside `build/`.

**Troubleshooting: Xcode SDK headers fail under `-Werror`.** If `ral_metal` fails with errors from *Apple's* headers rather than ours — for example `NSURLHandle.h: method has no return type specified` or `Script.h: 'ScriptTokenType' is deprecated` — CMake has not been given an SDK sysroot. Check `grep CMAKE_OSX_SYSROOT build/CMakeCache.txt`: when the value is empty, the Xcode SDK reaches the compiler through a plain `-F` framework path, clang does not treat those headers as system headers, and `-Werror` turns their deprecation warnings into errors. This was seen with Xcode 27.2. Pass the sysroot explicitly (`CMAKE_EXTRA_FLAGS` is appended to the configure line):

```
make all CMAKE_EXTRA_FLAGS="-DCMAKE_OSX_SYSROOT=$(xcode-select -p)/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk"
```

The value is cached in `build/CMakeCache.txt`, so later `make` invocations do not need the flag. Do not use `xcrun --show-sdk-path` for this when `xcode-select -p` points at Xcode but the command-line tools are also installed: it can return the `/Library/Developer/CommandLineTools` SDK instead. (Verified on an Apple Silicon Mac with Xcode 27.2, building in an existing `build/` directory, after installing the Metal Toolchain: `make run-game CMAKE_EXTRA_FLAGS=… MAP=arena1` completed all 2858 build steps and reached `CA_ACTIVE` on `arena1`.)

**Per-user state.** Config, screenshots and the `qconsole.jsonl` structured log live under `~/wired/<PRODUCT_NAME><CHANNEL_SUFFIX>/` — by default `~/wired/q3now-preview/`. The names come from `PRODUCT_NAME` / `CHANNEL_SUFFIX` at the top of `CMakeLists.txt`.

**Running the test harness.** Several scripts under `tests/` call GNU `timeout` and use `mapfile`, neither of which exists in the macOS base system (BSD userland, bash 3.2). Install `brew install coreutils bash` and put `/opt/homebrew/opt/coreutils/libexec/gnubin` ahead of `/usr/bin` on `PATH`.

---

### ppc64le / ppc64 (PowerPC 64-bit)

Install the build dependencies (same as generic linux above), then build with:

`make all`

The JIT compiler (`vm_powerpc.c`) supports optional ISA-level optimizations that are enabled automatically based on compiler target flags:

* **ISA 2.07 (POWER8)**: Uses direct-move instructions (`mtvsrwa`, `mfvsrwz`, `xscvdpsxws`) to eliminate memory round-trips in float/int conversions (`OP_CVIF`, `OP_CVFI`)
* **ISA 3.0 (POWER9)**: Uses hardware modulo instructions (`modsw`, `moduw`) to replace 3-instruction sequences for `OP_MODI` and `OP_MODU`

To enable these optimizations, pass the appropriate `-mcpu` flag:

`make CFLAGS='-mcpu=power8'` - enable ISA 2.07 optimizations

`make CFLAGS='-mcpu=power9'` - enable ISA 2.07 + ISA 3.0 optimizations

`make CFLAGS='-mcpu=native'` - auto-detect based on build machine (note: resulting binary may not be portable to older hardware)

Without explicit `-mcpu`, the optimizations depend on the compiler/distro defaults. The JIT gracefully falls back to baseline instruction sequences when the target ISA level is not available.

---

Several Makefile options are available for linux/mingw/macos builds:

`BUILD_CLIENT=1` - build unified client/server executable, enabled by default

`BUILD_HEADLESS=1` - build headless server executable, enabled by default

CMake defaults to `USE_RENDERER_DLOPEN=ON`. The native client loads
Vulkan by default. Set `cl_renderer` to `metal` on macOS or `opengl` on
a system supporting OpenGL 4.6 Core to select another native backend.
WebGPU is part of the browser build.

For a static client, pass `-DUSE_RENDERER_DLOPEN=OFF` to CMake.
`-DUSE_VULKAN=ON` selects Vulkan and `-DUSE_VULKAN=OFF` selects RAL OpenGL.

`USE_SYSTEM_JPEG=0` - use current system JPEG library, disabled by default

Example:

```sh
cmake -S . -B build/static -G Ninja -DCMAKE_BUILD_TYPE=Release -DUSE_WASM=ON -DUSE_RENDERER_DLOPEN=OFF
cmake --build build/static --target wired_runtime
```
