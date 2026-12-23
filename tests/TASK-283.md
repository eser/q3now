# TASK-283 · Application Runtime Hardening

Milestone m-4 follows the isolation work in [TASK-281](TASK-281.md).
The local backlog holds the acceptance criteria. The phase sequence is
recorded here too so it can travel with the source.

| Phase | Task | Exit evidence |
|---|---|---|
| 0 | TASK-283.1 | Ownership inventory, engine dependency checks, app memory and renderer world inspection |
| 1 | TASK-283.2 | Application Manager, stale callback rejection across app/connection/level lifetimes, CM worker retirement |
| 2 | TASK-283.3 | Independently managed applications, four views and isolated HUD state |
| 3 | TASK-283.4 | WiredUI compositor, surfaces, focus and game-owned pause policy |
| 4 | TASK-283.5 | Scheduling and resource budgets with single-app cost checks |
| 5 | TASK-283.6 | Repeated teardown, fault isolation and performance regression tests |

## Phase 0 · ownership baseline

Run `python3 -B tests/app_runtime_audit.py --inventory build build/runtime.tsv`
against a built CMake client. The inventory is a local artifact. It groups
writable symbol candidates by domain and object, including function statics.
On the local macOS arm64 build, 187 objects yielded 487 client, 188 qcommon,
61 botlib and 57 server candidates. Optimizers can merge or remove symbols.
These figures exclude renderer DLLs, heap objects and dynamically loaded VMs.
They are starting points for source review, not counts of isolation bugs.

| State | Current owner | Constraint to preserve or verify |
|---|---|---|
| clientApps, memory.appArena, residentCgame | Application slot and generation | Reset level state without destroying the app |
| cl, clc, CM prediction, content scope | Connection in the app | Reject work from an older connection even when the slot survives |
| memory.levelArena, renderer primary and distant worlds | App level generation | Retire readers before reset. Both world indices map to one owner |
| clientActiveApp, cl_frameApp, inputSlot | Primary app, current service context, input routing respectively | Focus must not choose the recipient of a delayed result or error |
| cls, renderer exports, device budget | Process | Keep the device shared. Review UI and HUD state before independent windows |
| svs, sv | Server instance and its level | Client focus changes must not replace server collision or game VM state |
| botlib globals and function statics | Server-side library | Audit separately before parallel server instances |

The source scan found five explicit clientApps[0] lines in cl_main.c.
Two initialize clientActiveApp and cl_frameApp. Two in CL_MountContentLayers
choose primary versus private install and home mounts. One bootstraps primary
app memory. Review those mount decisions when extracting the manager.
The scan does not catch implicit zero indices, macros or pointer aliases.

### Engine boundary

The server and navigation code consume qcommon/game_api.h. The client consumes
qcommon/cgame_api.h. The original game module headers forward to the shared
contracts. The character manifest uses wired/character_abi.h. Score and follow
flags are protocol values. The two read-only HUD and map queries forward to
the existing game registry implementations linked into qcommon. This preserves
the current linkage. Independent per-mod registries are outside this check.

The wired_app_runtime_contract test and the wired-app-runtime CI job reject
literal game header imports with no legacy exception. This lexical scan does
not expand macro includes or resolve arbitrary compiler search paths.
The local macOS check covered 262 translation units. The native cgame and
WASM cgame built successfully. Rebuild the host and all renderer modules
together for REF_API_VERSION 40. The network protocol stays at 75.

### Resident worlds and memory

The synchronous /meminfo query reports used and reserved App and Level arena
bytes, primary and distant world IDs and the current geometry buffers per
owner. A separate total includes every renderer slot, even after client
teardown. Shared texture aliases count once by live resource identity.
The device-wide budget can overlap both categories and must not be added
to them. The query does no work on normal frames.

Metal reads allocatedSize. Vulkan reads committedSize from RAL receipts.
OpenGL and WebGPU report logical buffer and RGBA8 mip payloads, labelled
payload. OpenGL retains a single geometry pair for the most recent world.
Unknown sizes are counted explicitly. The scope is resident world geometry
and the shared material/image cache. It excludes transient targets, pipeline
objects, deferred frees and driver overhead. It cannot measure physical VRAM
release or apportion the whole device budget.

Run the hidden views recipe from TASK-281 with WIRED_TEST_OUT=task283,
WIRED_CGAME_MODE=1 and build/task283/wired-probe.arm64. The macOS arm64
arena1 WASM interpreter runs both passed. The two slots had distinct
generations and identical nonzero world IDs. The checker verifies both
snapshots, primary lifetime, shared texture stability and the sum across
all geometry slots before and after closing the second app.

| Backend | App used each | Level used each | Geometry before | Geometry after | Shared textures both times |
|---|---:|---:|---:|---:|---:|
| Metal | 131328 | 853992 | 3244032 | 1622016 | 188911232 |
| Vulkan | 131328 | 3862112 | 3878400 | 1939200 | 195926656 |

All figures are bytes. Distant geometry and unknown resource counts were
zero. The host cache test exercises aliases, distinct resources with the
same size, missing sizes, saturation and non-square mip chains. OpenGL
and WebGPU passed module tests without live multi-view measurements.

## Phase 1 · Application lifetime (TASK-283.2)

The application manager handles creation, suspension, resumption and
retirement. Slot zero hosts the primary client. For a connected secondary
view, `app_suspend 1` keeps the connection, memory and VM alive, sends
neutral input and stops view updates, rendering and listener selection.
The primary client regains focus. After `app_resume 1`, reopen any
dismissed modal and explicitly focus the view if needed.

Deferred mod changes and viewport errors resolve their owner at delivery.
The token covers the app, connection scope and generation, Level and
service generation. Suspension and resumption each advance the service
generation so queued work cannot cross a pause. Unpublished views and
reused slots cannot receive a previous occupant's work.

The navigation bake binds the server collision world explicitly and
restores the previous binding. Server teardown requests cancellation
and joins the worker before resetting or destroying Level storage.
Cancellation is cooperative. An active Recast call can still delay teardown.

### macOS arm64 verification

With the preview content and WASM client module, all six hidden scenarios
passed on both Metal and Vulkan. The instance probe exercises independent
Level and connection changes, modal focus, Lua state retention, closure
while suspended and slot reuse. No stale token was accepted. The view
tests cover teardown, disconnect, VM faults and demo playback.

A separate Metal probe forced navigation cache misses on arena1, arena7
and arena17. It held the worker with the server world bound until
cancellation, checked binding restoration and observed a join before
each subsequent server reset and on shutdown. Only the probe injects
the wait. Live OpenGL and WebGPU runs were outside this check.

Run from the repository root with a configured build and installed content.

```sh
ninja -C build wired.arm64 wired-headless.arm64 wired_metal_arm64.dylib wired_vulkan_arm64.dylib gamecl_wasm
(
  set -e
  cd build
  python3 ../tests/client-view-trap.py
  export WIRED_TEST_VIEWS=1 WIRED_TEST_CLIENT_ONLY=1
  WIRED_TEST_OUT=task283 python3 ../tests/mac_probe_build.py
  WIRED_TEST_NAV_RETIRE=1 WIRED_TEST_OUT=task283/nav python3 ../tests/mac_probe_build.py
) || exit 1
export WIRED_BUILD_ROOT="$PWD/build" WIRED_CONTENT_ROOT="$HOME/wired/q3now-preview" WIRED_CGAME_MODE=1
for api in metal vulkan; do
  for check in instances views views-drop views-leave views-trap views-demo; do
    WIRED_RENDERER="$api" bash tests/client-app-memory-check.sh build/task283/wired-probe.arm64 "$check" || exit 1
  done
done
WIRED_RENDERER=metal bash tests/client-app-memory-check.sh build/task283/nav/wired-probe.arm64 nav-retire
```

## Phase 2 · TASK-283.3

The hidden macOS grid uses one local player and three independent demo
connections in one compositor. It records arena7, arena17 and e1m5 and
plays them together with arena1. The probe checks map identity, collision
context presence, viewport ownership, nonempty HUD bindings and advancing
peer clocks before and after a host map change, host disconnect and
selective closure of slot 2. A host disconnect leaves the engine running.
Local network viewers tied to the listen server still follow its lifetime.
The grid uses compact HUD captions. Independent desktop surfaces and focus
policy belong to phase 3.

The primary-mod probe switches slot zero on a local non-pure WASM session.
It checks two successful publications and rollback after a VM trap and a
broken package. The peer VM, connections, collision and world pointers
must survive. Native DLL hot-swapping and remote pure sessions are excluded.

Use the phase 1 probe, trap fixture and environment above. Supply a compatible
arm64 AOT build of gamecl as described in TASK-281.md.

```sh
export WIRED_CGAME_AOT="$PWD/build/phase1/gamecl.aot"
for api in metal vulkan; do
  for check in grid primary-mod; do
    WIRED_RENDERER="$api" WIRED_CGAME_MODE=2 bash tests/client-app-memory-check.sh build/task283/wired-probe.arm64 "$check" || exit 1
  done
  WIRED_RENDERER="$api" WIRED_CGAME_MODE=1 bash tests/client-app-memory-check.sh build/task283/wired-probe.arm64 character || exit 1
done
```

Both Metal and Vulkan passed all four grid checkpoints, the five mod
snapshots and the six phase 1 scenarios. Replaying the same recordings
after the inline-model fix also passed without inline BSP rejections.
The character check rejects an unknown manifest before either userinfo
field changes. On Vulkan a separate fixture without Bastion reproduced
the missing character selection on arena1 and retained Visor/default.
No live OpenGL or WebGPU validation was performed for this phase.

## TASK-283.4 · WiredUI application surfaces

The `apps:main_scene_full` viewport resolves the registered provider family
once per draw. Existing panels using the legacy full-view id also work.
The single primary dispatches directly. Multiple views use level tokens,
per-owner callbacks and reverse-order hit testing. Damage conservatively
includes previous bounds and every visible animated viewport. These are
direct views. The compositor does not allocate a texture for each panel.

The hidden macOS Metal and Vulkan AOT grid probes passed four checkpoints
with 4, 4, 3 and 2 owners. They checked damage extent, panel centres, level
ownership, map selection and independent HUD clocks. The native instances,
views, views-drop, views-leave, views-trap and views-demo scenarios ran on
both backends. The OpenGL probe could not initialize its context. Live WebGPU
composition and GPU retirement across all backends remain unverified.
The transient texture cohort tests alone cannot establish that a particular
world's last GPU borrower has finished.

### Character import check

On macOS the installed preview launcher's `assets import` recreated both
characters from id-quakepack. A cold bundled import, cached offline repeat
and recovery of two corrupt cache files over loopback yielded byte-identical
pax01.sw3z archives. The archive test verified 1939 entries. The hidden
native Metal and Vulkan character probes loaded Bastion IQM Natural without
a loose character directory. No private patch or game archive is a fixture
in this repository.

## Peer applications · ADR-001

[ADR-001](../docs/decisions/001-wired-applications.md) extends the six
existing phases. Their numbering and evidence remain unchanged. The
local backlog tracks packaging (TASK-283.7), instance management (.8),
system bootstrap and scopes (.9), UI contexts (.10), compositor integration
(.11) and scheduling (.12). TASK-284 tracks the separate 3D game port.

### TASK-283.7 · Manifest and package boundary

A `wired.app/v1` descriptor names the application, runtime, entry points
and role-to-archive mapping. Each archive retains its existing
`wired.sw3z.package/v1` sidecar. Package ownership, ABI, size, digest and
entry points are checked at build time. The native canvas adapter checks
the installed descriptor and client receipt inside a temporary private
mount, rejects other mounted archives, disables loose script reads and
releases the mount before starting Lua. This checks installation consistency.
The local manifests do not authenticate third-party publishers.

From the repository root after a native build with both WASM modules:

```sh
make package-canvasprobe BUILD_DIR=build/adr-clean
make check-app-packages
bash tests/external-project.sh
ctest --test-dir build -R '^wired_app_runtime_contract$' --output-on-failure
bash tests/app_package_smoke.sh metal
bash tests/app_package_smoke.sh vulkan
```

2026-12-22, macOS arm64. A fresh build of the legacy canvas app contained only
`app.json`, `<app>.sw3z` and its sidecar. The q3now set contained three
role archives without the legacy canvas app. Negative tests covered declaration, role
ownership, missing artifact and changed bytes. Both native runs loaded
arena1, rejected an absent app despite a global legacy script, rejected a
bad digest, opened the legacy canvas app twice in slot 1 and shut down cleanly.
The harness uses temporary homes and a local content installation
(`WIRED_CONTENT_ROOT`, default `~/wired/q3now-preview`). Inspect the printed
directory for screenshots. OpenGL and WebGPU were not exercised.

At this stage the q3now descriptor drove package validation only.

### TASK-283.8 · Application Manager

The shared game archive now carries the installed game definition.
Older installations without a descriptor use the legacy product ID.
The manager publishes both runtimes into the same generation-checked
registry. A game can launch disconnected and acquire its cgame VM on map
load. A canvas validates its package, runs Lua initialization and checks
the frame callback before publication. It needs no game VM.

The integrated connection still uses WiredNet lane zero. A reversible
mapping exchanges that lane with the game owner's slot. This lets a
network view use application slot zero when the game occupies slot one.
Closing the game disconnects its client. The listen server has a separate
lifetime. System defaults and UI resources still come from the base
installation until TASK-283.9. The single foreground canvas remains until
TASK-283.11.

With both packages installed, verify shell startup and both explicit
launch orders. The shell case omits `cl_startApp`, checks for zero running
applications and the system UI, then launches q3now with `app_open`.

```sh
for renderer in metal vulkan; do
    bash tests/app_package_smoke.sh "$renderer" shell
    bash tests/app_package_smoke.sh "$renderer" q3now
    bash tests/app_package_smoke.sh "$renderer" canvasprobe
done
```

2026-12-22, macOS arm64, WASM. All four runs exercised both close orders,
reopened each application with a fresh generation and reached gameplay
on arena1 and arena17. Missing content, a bad digest and a valid package
with a failing Lua load callback left the original game generation and
VM running. A network view reused the vacated canvas slot, received focus
and returned it to the game on suspension. Each run ended with an empty
registry and clean shutdown. Inspect `skull.png`, `back.png` and
`survivor.png` under the temporary home's `base/screenshots/`.

### TASK-283.9 · System root and application namespaces

Native clients select the installed `system/pax01.sw3z` before scanning
home content. The VFS keeps the selection across restarts and exposes
`system` through the legacy `fs_basegame` accessor for renderer caches.
Explicit `fs_basegame` or nonempty `fs_game` startup options select game
compatibility mode. Existing game distributions and headless hosts keep
their previous defaults. System mode has no implicit game definition.

`make package-wired-system` builds the shell from `system/` with an allowlist
of shared font and UI assets. The configured client and renderer binaries
are prerequisites for the local staging target. See the
[build instructions](../tools/wired-project/README.md).

```sh
make standalone-canvasprobe
bash tests/app_standalone_smoke.sh metal
bash tests/app_standalone_smoke.sh vulkan
ctest --test-dir build --output-on-failure -R '^(fs_mount_scope_source_policy_contract|wired_app_runtime_contract|app_memory_contract|wiredui_audio_contract)$'
```

2026-12-22, macOS arm64. Both renderers launched the legacy canvas app with no
`base`, game VM or q3now installation in the test roots. The shell
loaded four fonts, rejected `app_open q3now` and reopened the legacy canvas app.
The Vulkan cache landed in `home/system/`. The standalone test supplies
three different `main.lua` files and two profiles named `save.txt`.
The probe read and updated its own profile. The original legacy canvas app
save remained byte-identical. Inspect `home/system/screenshots/` under
the printed test directory for the game and shell.

The TASK-283.8 matrix also exercises simultaneous `identify` commands
and independent Lua preferences. `app_eval` and `app_call` accept
`@<id>` before their payload. Without it they use the foreground canvas
or input owner. An unknown or retired target cannot fall through to
another instance. Only one foreground canvas is supported in this phase.

### TASK-283.10 · Shell and application UI contexts

The system and canvas distributions each start numbering at `pax01.sw3z`.
The packaged canvas resolves its definition and entry point through its
private VFS. The standalone tree omits loose `app.json`. The probe still
uses a loose definition with the same archive name. The sidecar remains
external. Multiple receipt layers are future work.

The manager holds a generation-checked foreground token. Shell selection
leaves the running instances intact. WiredUI shares parsing, text and
rendering services. The native application's context owns its menu stack,
return focus, pointer and popup queue. Its HUD snapshot, chat and kill
feed follow the game slot. The legacy canvas app owns its navigation, palette, pause
sheet and gameplay HUD in Lua. Launch and retirement reset instance data.
Focus changes discard pending pointer presses and outgoing paint commands.

Run the standalone and combined tests from the previous two sections after
`make standalone-canvasprobe check-app-packages`. The standalone test moves
the entire apps directory out of the temporary installation before a cold
shell boot. The combined run pauses a voyage before its first physics tick,
opens q3now preferences over its in-game menu and pushes a popup. It visits
the shell, resumes the voyage and returns to the original q3now stack.
Menu commands issued while another owner is foreground must leave that
stack and popup unchanged. Inspect `empty.png` in the standalone test and
`shell.png`, `voyage.png` and `restored.png` in the combined test.

2026-12-22, macOS arm64. Metal and Vulkan passed the standalone boot and
both combined launch orders. Lua simulation, package isolation and 13 host
contracts passed. TASK-283.11 covers simultaneous compositor surfaces.

## TASK-283.11 · Shared application surfaces

The main viewport resolves level tokens for 3D providers and a launch token
for the Lua provider. Both publish bounds for damage and hit testing. The
Lua callback receives local coordinates in its 1280 × 720 design space.
The compositor draws the pointer and clips Lua output against the panel
and its parent. There is no per-window render target. A single world keeps
the direct VM call. A single script paints the entire viewport.

Run the package smoke tests in both orders on Metal and Vulkan. They use
the normal mouse and button entry points to switch to the game, click the
letterbox without activating a button, then enter the booster screen.
The logical 1280 × 720 test window also ran at 2560 × 1440 backing pixels.
Inspect skull.png and left.png for the active edge and the two panels.
Closing either owner must leave a full-sized hit region for its survivor.
The standalone smoke test also reads the screenshot pixels in the third
console row from the bottom. This catches a missing prompt even when the
input buffer still receives characters. The default 3498 × 2196 Vulkan
shell reproduced the missing prompt before the fix and displayed it after.

World retirement checks the renderer result before freeing BSP storage.
Metal drains tracked scene and presentation commands at world unload.
OpenGL finishes the resident world before dropping its resources. Vulkan
already waits before VBO destruction. WebGPU rejects in-flight product
unloads. Script primitives use renderer-owned UI storage.

2026-12-22, macOS arm64. Both combined launch orders and standalone runs
passed on Metal and Vulkan. OpenGL 4.6 failed to create a visual on this
host. The browser client does not run this native WiredUI application
manager. The OpenGL and WebGPU module contracts passed. Live composition
on those two backends and GPU completion tracing across all four remain
open.

## TASK-283.12 · Scheduling and failure isolation

After building the native client, WASM modules and application packages,
run these from the repository root on macOS arm64.

```sh
bash tests/app_timing_smoke.sh metal q3now
bash tests/app_timing_smoke.sh vulkan canvasprobe
WIRED_APP_STRESS=1 bash tests/app_timing_smoke.sh metal q3now
bash tests/app_timing_compare.sh metal /absolute/path/to/previous/wired.arm64
bash tests/app_timing_compare.sh vulkan /absolute/path/to/previous/wired.arm64
```

The smoke test builds a private interpreter fixture from the same cgame
sources. A real viewport stalls for three 125 ms intervals and later traps
with an unreachable instruction. A slow Lua loop exercises missed deadlines,
then an infinite Lua loop hits the instruction limit. Assertions compare
generation, ticks, simulation time, received snapshot numbers and outgoing
command numbers. Shell and game focus both freeze the offline clock. No
paused interval is replayed. The script also checks that the console queue
survives the VM trap. The optional stress run uses a fixed random seed for
focus changes while alternating arena1 and arena17. Launch generations and
matching closes detect stale registrations. On macOS the stress test also
samples live allocations five frames after the tenth close on each map.
Set `WIRED_ROTATIONS` to shorten a diagnostic run. For 40 or more rotations
the test compares per-map medians for visits 6–15 and the final ten visits.
Growth of 32 MiB of live heap or 2,000 live blocks fails the test.

The macOS probe requires at least nine independent GPU completions across
the three stalls. Run with `WIRED_REQUIRE_DISPLAY=1` on an unlocked display
to verify positive drawable timestamps and sample the raster before upload.
Keep the window visible. Transparent clears do not count. The probe compares
successive pixel signatures and measures gaps including the handoff and
the end of the stall. It requires at least 16 changed frames over the
three 125 ms callbacks, or 48 for a single one-second callback with
`WIRED_LONG_STALL=1`. A gap above 50 ms fails either probe. These are
regression thresholds for this fixture, separate from input latency.

The comparison uses an unmodified q3now package. By default the renderer
is shared. Set `WIRED_BASELINE_RENDERER` to the absolute path of the old
dylib to compare a renderer change alongside the client. Run before, after, after and before at a 250 FPS cap, with a
1280 × 720 logical window. Each launch warms up for 200 frames then takes
ten frameTimeline samples spaced 160 frames apart by default. Set
`WIRED_TIMING_SAMPLES=30` for the longer run. Only consecutive native
EndFrame timestamps count, excluding gaps between samples. The script
fails above +1% mean or +3% P99. These timings do not measure physical
input-to-display latency.

2026-12-22, macOS arm64. The initial 1260-interval comparison showed
Metal +1.38% mean and +2.59% P99, Vulkan +0.07% and −10.51%. After caching
the generation-checked offline owner and skipping its service when absent,
the 2520-interval comparison per binary gave the following results.

| Renderer | Mean before / after (ms) | P99 before / after (ms) | Result |
| --- | --- | --- | --- |
| Metal | 5.020 / 4.714 | 11.535 / 10.221 | Within limits |
| Vulkan | 4.207 / 4.301 | 6.467 / 12.589 | Above both limits |

The two runs differ considerably, especially in the tail. The Vulkan
result remains open. Neither renderer demonstrated a sustained 250 FPS
or measured input-to-display latency under 6 ms. OpenGL 4.6 and WebGPU
still have the live-test limitations described under TASK-283.11.

In the mixed Metal probe the three slow game callbacks spanned 23 Lua
ticks (387 ms of simulation). During ten missed Lua deadlines the game
advanced from snapshot 62 to 74 and sent another 100 commands. Its
generation survived the Lua instruction-limit failure. After reopening
the legacy canvas app, a game VM trap disconnected the game and left the offline
generation intact. The Vulkan probe also exercised the trap with game
focus and checked that input ownership returned to the legacy canvas app.

During the longer Vulkan comparison, the two new-client runs had P99
render-start to submit durations of 6.95 and 12.48 ms. The comparable
baseline runs measured 6.48 and 5.12 ms. The command-to-render interval
stayed under 10 microseconds at P99. This localizes the largest observed
variation without attributing it to a specific driver or code change.

Metal completed 100 additional map rotations and 1000 additional Skull
Bay launch/close pairs. Including the two fault probe launches, all 1002
generations were unique and retired in order. The shell harness changed
during execution and failed after client shutdown. Rerunning its complete
analysis on the captured log passed. Three process RSS samples around
rotations 24, 50 and 82 were 2228064, 2427792 and 2658960 KiB. They cover
different loading phases and include renderer caches. The rising footprint
needs allocation profiling before the no-leak criterion can be closed.

### Follow-up on macOS arm64

Allocation traces identified 11,440,000 bytes of log slots allocated by
`LogBuffer_Append` from a short-lived navigation bake worker. The engine now
unregisters and releases each worker ring on exit, after any active dump.
The macOS client also drains temporary Cocoa objects once per frame.

The repeated Metal run completed 100 map rotations and 1,000 extra launches.
All 1,002 generations closed in order. The same-map median changes were

| Map | RSS MiB | Physical footprint MiB | Live heap MiB | Reserved heap MiB | Live blocks |
|---|---:|---:|---:|---:|---:|
| arena1 | +11.84 | −1.15 | −0.55 | +4.03 | −84.5 |
| arena17 | +8.20 | −3.41 | +2.76 | +5.03 | −61.5 |

This removes the repeated allocation pattern. RSS includes reusable pages.
The stress run used the memory fixes before the final presentation counters
were added. Both final mixed probes completed 22 independent GPU draws
during the three slow game callbacks. The locked display returned zero
positive presentation timestamps. Visible cadence remains unverified.

The instrumented Vulkan control at 120 FPS measured 7.82 and 8.07 ms
P99 in slot reuse, versus 0.099 and 0.073 ms in image acquisition.
A trial moved the pacing correction until scene commands were ready.
That change was reverted. The current macOS renderer computes the
correction after slot reuse. The frame timeline includes both waits.

The final Vulkan ABBA compared the pre-scheduling client and saved original
Vulkan dylib against the new client and renderer, 2,520 consecutive
intervals per variant. Mean frame time changed from 8.335 to 8.338 ms
(+0.034%) and P99 from 9.591 to 9.449 ms (−1.48%). The new slot and
acquire P99 values were 7.439 and 0.076 ms. Both relative limits passed
in this regime. Although the client cap was 250 FPS, both variants ran
near 120 FPS with the screen locked. Repeat unlocked before drawing a
conclusion about the earlier high-rate regression.

### Unlocked display follow-up

The first Vulkan handoff took 51.92 ms. Triggering the independent
presentation after half a 60 Hz tick leaves time for rasterization and
the next refresh. Each row covers three 125 ms stalls with the legacy canvas app
focused. Times use Core Animation's clock and positive Metal drawable
presentation timestamps. The signature samples one in 17 pixels before
upload. The probe measures visible animation cadence, not physical input
latency or visual fidelity.

| Renderer | First app | Window ms | Receipts | Changed pictures | Median gap ms | Max gap ms |
|---|---|---:|---:|---:|---:|---:|
| Metal | q3now | 378.95 | 22 | 22 | 16.67 | 38.58 |
| Metal | Legacy canvas | 378.75 | 22 | 22 | 16.67 | 35.36 |
| Vulkan | q3now | 377.84 | 21 | 21 | 16.67 | 39.78 |
| Vulkan | Legacy canvas | 377.40 | 21 | 20 | 16.67 | 39.66 |

With `WIRED_LONG_STALL=1 WIRED_REQUIRE_DISPLAY=1` the private game
module blocks for a full second inside a single viewport callback.

| Renderer | First app | Window ms | Receipts | Changed pictures | Median gap ms | Max gap ms |
|---|---|---:|---:|---:|---:|---:|
| Metal | q3now | 1001.55 | 58 | 56 | 16.67 | 36.20 |
| Vulkan | Legacy canvas | 1000.92 | 59 | 57 | 16.67 | 33.33 |

Both surfaces continued to animate. Occasional intervals exceeded one
60 Hz tick. The main input pump still waits for the game callback.

Vulkan ABBA with the prior renderer and client, 1280 × 720 logical
window, 250 FPS cap, on the unlocked display. Each count is per variant.

| Intervals | Before / after FPS | Mean ms | P99 ms | P99 change |
|---:|---:|---:|---:|---:|
| 2,520 | 240.03 / 240.04 | 4.166 / 4.166 | 4.986 / 5.141 | +3.11% |
| 7,560 | 239.75 / 239.89 | 4.171 / 4.169 | 5.238 / 5.928 | +13.17% |

Both exceeded the 3% P99 limit. In the longer comparison the individual
P99 values in execution order were 5.176, 6.441, 4.854 and 5.368 ms.
The first new-client run had 4.075 ms P99 slot wait and 0.047 ms acquire,
the second 3.295 and 0.038 ms. The variation warrants further profiling.
Neither variant sustained 250 FPS. This single-application comparison
does not create a legacy canvas app layer.

### Input during a blocked game callback and Vulkan isolation

Use `WIRED_LONG_STALL=1 WIRED_REQUIRE_DISPLAY=1 bash tests/app_timing_smoke.sh metal q3now`
and repeat with `vulkan canvasprobe`. A private fixture stalls a single
viewport for one second. During that callback, the automated input command
schedules a move and click at 80 ms, Up at 145 ms, Down at 210 ms and Enter
at 275 ms without moving the pointer. At 345 ms click the moving building
at (200, 356) and pause at 875 ms. Verify one shot and positive damage. Lua must observe home, boost, play and pause in order before
the main thread resumes. Replaying those six presses through the desktop
must leave the same launch paused. This probe exercises the device queue,
worker, real game script and presentation. It does not exercise physical
hardware or require a system input monitor.

For the Vulkan controls, both legs ran the same client with the same content.
Changing only the renderer from the saved pre-fix dylib to the instrumented
renderer with split submission still enabled moved P99 from 5.176 to
5.304 ms (+2.47%, 6,048 intervals per variant). Next, changing only
`r_vkSplitPresent` on the instrumented renderer gave the following results.

| Order (A split, B combined) | Intervals per variant | P99 A / B ms | Slot wait P99 A / B ms | Mean change |
|---|---:|---:|---:|---:|
| ABBA | 5,040 | 5.741 / 5.311 | 3.628 / 3.612 | +0.74% |
| BAAB | 6,048 | 6.594 / 5.991 | 4.361 / 3.954 | −0.35% |

Both submissions share the same slot fence. Combined submission avoids
the second queue submission. The measured P99 reduction was 7.49% and
9.14% respectively. This identifies a contributor, not a complete
explanation of every outlier. The macOS default is now 0. Existing
archived overrides and other platforms retain their behavior.

The first full 30-sample ABBA with independent profiles failed. Mean was
4.429 / 4.557 ms, P99 was 5.894 / 13.183 ms and one interval reached
182 ms. The new runs had slot wait P99 of 7.398 ms and acquisition P99
of 0.067 ms. Preserve the failure when comparing subsequent runs.
Use `WIRED_TIMING_BALANCED=1 WIRED_TIMING_SAMPLES=15` for ABBA followed
by BAAB with the same overall number of intervals. Each launch gets a
fresh copy of the same profile so an archived setting cannot cross legs.

The balanced comparison used a 250 FPS limit and 1,890 intervals per leg.
Each pair below is measured FPS and P99 in ms, in launch order.

| Leg | Previous | New |
|---|---:|---:|
| 1 | 250.0 / 4.261 | |
| 2 | | 249.9 / 4.282 |
| 3 | | 250.0 / 4.266 |
| 4 | 225.6 / 18.328 | |
| 5 | | 240.0 / 5.290 |
| 6 | 240.0 / 4.808 | |
| 7 | 240.0 / 4.871 | |
| 8 | | 240.0 / 5.385 |

Across 7,560 intervals each, mean was 4.192 / 4.083 ms and P99 was
6.330 / 5.111 ms. The pooled result passed, but the outlier in leg 4
favours the new build. The 240 FPS legs still show an increase, while
the three near 250 FPS agree within 1%. The cause of the largest stalls
remains unresolved. Do not infer a stable 19% improvement.

With the original three-press input probe the Metal and Vulkan runs both logged
`input home boost play pause` and remained paused after the duplicate
presses. Metal showed 58 changed pictures with a maximum gap of 40.03 ms.
Vulkan showed 59 with a maximum gap of 33.33 ms. Both median gaps were
16.67 ms. An earlier pair also passed the input checks but failed the
display threshold, with gaps over 350 ms despite 61 GPU completions on
Vulkan. Count simultaneous presentation timestamps as one refresh.

### Physical controls during repeated stalls

Run `WIRED_PHYSICAL_INPUT=1 WIRED_REQUIRE_DISPLAY=1 bash tests/app_timing_smoke.sh vulkan q3now`
in a foreground desktop session. The private game callback blocks for one
second 28 times. Click Oyna once, leave the pointer there, press Enter
on Yelken aç, shoot the shore buildings with the mouse and press Escape.
The separate automated case checks Up and Down. The counters
cover asynchronous device events only. Check the visible ring as well as
the paused view. Display receipts for frames carrying an action report
callback-to-presentation time. This excludes hardware polling and cannot
establish end-to-end latency. A busy surface can skip an action frame.

The first manual session registered motion, clicks and Escape. A second
click started the voyage. The old menu did not handle arrow navigation
and resolved Enter against the mouse coordinates. The automated test requires
`controls 1/boost 3/boost 4/boost 5/play 1/play 2/pause` with a damaging shot. Lua tests also exercise
keyboard-only play, wraparound, pause, shop and small pointer drift.

Automated macOS display probes request a non-focusable window above
normal windows only with `WIRED_REQUIRE_DISPLAY=1`. With background
windows, 61 GPU completions produced just 2 and 7 positive display
receipts. With exposed windows and display sync on, Metal and Vulkan
showed 58 and 59 different frames in one second. With sync disabled
on the worker layer, both showed 60. The respective maximum gaps were
33.96 and 41.67 ms. Callback-to-display ranges for five injected presses
were 3.81–14.61 and 12.47–29.13 ms. This is a small synthetic sample.

### Vulkan slot timing follow-up

The 250 FPS fixture now reports each launch separately. In one exposed
ABBA with a fixed client, the two combined-submit runs had P99 frame
times of 5.884 and 4.252 ms. Slot wait P99 changed from 4.052 to 0.058 ms,
while acquire P99 stayed at 0.041 and 0.029 ms. The pooled result was
4.294 to 5.294 ms (+23.29%). The slot stage includes fence wait, reset
and command recycling. These data do not isolate GPU execution from
driver scheduling. Moving pacing from before submission to after present
gave 5.508 and 5.526 ms in a separate control. Neither experimental
placement was retained. Keep display visibility consistent across both
clients when comparing results.

The following balanced ABBA/BAAB used the same current client with an
exposed window and the saved and current Vulkan libraries, 5,040 intervals
each at a 250 FPS limit. Mean went from 4.034 to 4.017 ms (247.89 to
248.96 FPS), P99 from 5.569 to 4.486 ms. The first baseline leg was slower
at 242.51 FPS. This passes the pooled threshold in that run only.

After adding pointer drift tolerance, Vulkan with q3now first and Metal
with the legacy canvas app first both logged all five controls in order. The one-second
stall had 59 and 57 changed frames, with maximum gaps of 37.48 and 33.85 ms.
The five press receipts ranged from 16.21 to 20.83 ms and 3.98 to 9.26 ms
respectively. Physical keyboard navigation still needs a repeat.

### Shooting during a stall

The next physical run reached play via the keyboard and paused with
Escape. The tester did not press Up. Two gameplay clicks reached Lua
but the tester reported no effective shot. The trace did not yet record
launch or impact, so the cause of that particular miss is unknown.
The device counters cover only the asynchronous path. Three primary
presses on that path and five total clicks in Lua do not prove replay.

A Lua regression reproduced a miss at (210, 356) on the first building
because the shore moved during flight. Direct clicks now track the
moving shore object. A click in open water still targets a fixed point.
The automated one-second stall registered `fired=1 damage=205` on both
backends (damage in basis points). Vulkan showed 60 changed pictures
with a maximum gap of 42.94 ms and Metal showed 59 with 30.53 ms.

In the physical Vulkan repeat, the player navigated both ways, entered
play, paused, resumed and fired. The final counters were `fired=3 damage=411`.
The strict sequence check failed because Escape preceded the shots and the
session ended in play. The 20 timestamped action frames had a median
callback-to-presentation interval of 18.80 ms (11.29–24.83 ms). Among
1,904 changed pictures the median gap was 16.67 ms and the maximum was
41.67 ms. These measurements cover the mixed-app stall fixture only.

### SDL queue during a long viewport

Add `WIRED_SDL_PROBE=1` to the long stall display command to push the same
actions into the SDL queue for a synthetic window ID. No system event
is posted. The viewport's host calls pump the queue and consume each
mapped event once, so the device echo replay is omitted in this variant.
The device-queue probe still runs without this flag. Escape moved from
950 to 875 ms after one delayed callback missed the one-second window.

The SDL run showed 60 changed pictures on each backend, one launch and
205 basis points of damage. Maximum SDL queue ages for the six presses
were 2.27 ms on Vulkan and 3.49 ms on Metal. Event-to-presentation ranges
were 16.13–27.56 ms and 5.97–13.18 ms. Event age starts at the SDL
timestamp. It cannot measure delays before timestamp assignment.

The physical Vulkan repeat with cooperative SDL pumping recorded 71
primary presses and 7 keyboard presses. The voyage reached the result
screen with 68 shots and 63.01% damage. The scripted final pause assertion
failed because the trace ended at the result screen without Escape.
Median SDL timestamp age at handling was 52.03 ms across 78 events,
maximum 64.82 ms. For 75 action frames the median time from SDL timestamp
to presentation was 72.21 ms, maximum 86.14 ms. The median changed-picture
gap was 16.67 ms and the maximum 41.67 ms. This demonstrates a delay
before handling that the SDL push probe misses. The timestamp alone
does not distinguish OS delivery from time inside SDL.

### Trackpad timing and primary press provenance

In the physical Vulkan trace with 70 primary presses, GameController,
the AppKit local monitor, SDL enqueue and SDL consumption all observed
70 presses. Median interval from the native event timestamp to AppKit
was 51.98 ms. AppKit to SDL was 0.074 ms and SDL queue residence was
0.099 ms. The GameController callback already lagged the translated SDL
timestamp by 50.52 ms. These observations locate the delay before
application delivery. They cannot measure the exact moment of physical
contact or distinguish the hardware from macOS gesture recognition.

In a subsequent run the player reported missed light taps. The native
click traces had no matching clicks in the six-second gap. 17 shots
and 34.93% damage were recorded. The Lua regression now verifies a press
52 ms old against the shore's earlier position and flight progress.
The legacy canvas app caps the correction at 100 ms and keeps its cooldown unchanged.

Use `WIRED_TAP_PROBE=1 WIRED_SDL_PROBE=1 WIRED_REQUIRE_DISPLAY=1 WIRED_LONG_STALL=1 bash tests/app_timing_smoke.sh vulkan q3now`
to check simulated pressure evidence and one tap followed by an SDL echo.
Vulkan and Metal each reported `pointer tap=1 click=1 unknown=0` with
one shot and 2.05% damage. The untagged control must report two unknown
presses. These probes check queue semantics independently of the native
recognizer. The physical test profile opts in with `in_tapToClick 1`.

With `in_tapToClick 1` in the temporary physical profile, the player
confirmed four taps, three physical clicks and three taps in play. The
Vulkan run produced exactly ten shots, 12.33% damage and a final pause.
Including Oyna, the live source totals were seven taps, three confirmed
clicks and one unknown. Four pressure beginnings preceded their mouse-down
timestamps by 3.94–8.06 ms. Matching both event orders within 12 ms
classified all four physical presses on replay of the recorded times.
The corrected matcher has not had another live trackpad run.


### Allocation failures, overlapping paths and disconnects

Use `WIRED_LONG_STALL=1 WIRED_REQUIRE_DISPLAY=1 WIRED_SDL_PROBE=1 bash tests/app_timing_smoke.sh vulkan q3now`.
Repeat with Metal and both starting apps. The fixture puts an unusable
`app.json` and `main.lua` in the game's client archive and moves the loose
legacy canvas app manifest aside. Both apps must open. The global `which` results
must retain their search order after the legacy canvas app opens and takes focus.

A single 4 MiB `string.rep` under a 2 MiB Lua budget must fail before
assigning its result. A follow-up command verifies recovery. Repeating
the allocation inside a frame must close only the offline instance.
The same q3now generation advances server time, snapshots and commands.
After reopening the legacy canvas app, an explicit game disconnect must clear those
three counters while the new offline generation continues ticking.
Set `WIRED_TIMING_TIMEOUT=1` to replace the explicit disconnect with
`cl_timeout -1` in the isolated profile. This forces the client through
its six timeout checks even on loopback. It does not simulate packet loss.
Vulkan starting with q3now and Metal starting with the legacy canvas app both logged
the timeout. The legacy canvas app generation 5 advanced from tick 11 to 50 and
from 17 to 67 respectively.

All four variants passed. The following measurements cover the one-second
game stall in each run. Queue age starts at the synthetic SDL timestamp.
It excludes physical input processing and presentation.

| Renderer | First app | Changed pictures | Median gap ms | Max gap ms | Max queue age ms |
|---|---|---:|---:|---:|---:|
| Metal | q3now | 61 | 16.67 | 38.05 | 2.893 |
| Metal | Legacy canvas | 61 | 16.61 | 25.00 | 3.447 |
| Vulkan | q3now | 58 | 16.67 | 38.81 | 3.391 |
| Vulkan | Legacy canvas | 61 | 16.67 | 31.37 | 3.974 |

### Vulkan slot reuse at a 250 FPS limit

Each balanced comparison below uses 5,040 consecutive intervals per
variant over eight launches. The first run measured 4.168 / 4.174 ms
mean and 4.953 / 5.164 ms P99 (+4.26%). One leg alternated between
roughly 2 and 6 ms. Long intervals included both limiter and slot waits.
Lowering the slack threshold for sustained alternation yielded 4.173 /
4.182 ms mean and 4.796 / 5.362 ms P99 (+11.80%). That change was reverted.

`frameTimeline` now records `slot_wait_ns` through fence wait and reset.
Subtracting it from `slot_ns` isolates the remaining slot work, including
command recycling. The comparison reports the mean of each component
over the same slowest 1% of consecutive intervals.


The instrumented run failed both relative limits. Mean changed from
4.682 to 5.130 ms (+9.57%) and P99 from 8.446 to 12.753 ms (+50.99%).
The previous client ranged from 168 to 239 FPS and the new one from
163 to 233 FPS. At a cap of 250 FPS they averaged 213.58 and 194.92 FPS.
For the new client's slowest 1%, mean interval was 20.258 ms. Fence
wait and reset took 17.521 ms, recycling 0.066 ms and acquisition 0.036 ms.
This locates the CPU wait. Identifying why the fence was late requires
correlated GPU completion and presentation measurements. These samples
cannot separate GPU work, compositor backpressure and wakeup delay.

### Matching Vulkan work to presentation on macOS

Build the normal client and Vulkan module first. From the repository root
run the following commands. Use a visible desktop, with the window exposed
for both modes. The trace module lives only in the test fixture.

```sh
(cd build && WIRED_TEST_VULKAN_ONLY=1 WIRED_TEST_OUT=vk283 python3 ../tests/mac_probe_build.py)
WIRED_REQUIRE_DISPLAY=1 WIRED_VK_TRACE=1 WIRED_TIMING_INTERLEAVED=1 bash tests/app_timing_compare.sh vulkan "$PWD/build/wired.arm64"
WIRED_REQUIRE_DISPLAY=1 WIRED_TIMING_INTERLEAVED=1 bash tests/app_timing_compare.sh vulkan "$PWD/build/wired.arm64"
```

Each eight-block cycle uses ABBA then BAAB on one swapchain in arena1.
A selects `r_presentHz 0` and B selects `r_presentHz -1`. Both render at
a 250 FPS cap, 1280×720. Each sampled block contains 126 consecutive
intervals after settling. The default five cycles give 2,520 intervals
per mode. This isolates the presentation policy. The separate binary
comparison still measures the overall scheduling change.

The private probe records the frame ID at submit and resolves the slot's
previous owner before recycling. Its first and last bottom-of-pipe queries
bound GPU work. The last query precedes the fence signal. Fence return
also includes reset, so the remaining interval bounds CPU wakeup delay.
The present call maps the acquired image to a frame ID, then the native
request ID links that frame to `actualPresentTime`. The analyzer uses
uptime for Metal and MoltenVK timestamps and differences engine timestamps
separately. It rejects mismatched clocks. The trace is buffered until
teardown. Run `python3 tests/vulkan_frame_trace.py <profile>` to reanalyze.

For each measured interval the trace describes the older submission that
released its slot. The reported durations overlap. Only frames with both
a GPU query and a display receipt enter this breakdown. All frames count
in the engine statistics. Offscreen renders have no presentation receipt.
The display statistic excludes gaps under 1 ms and block boundaries.
Closely grouped reports are evidence of coalescing. Counting them cannot
establish how many unique pictures reached the panel.

On a loaded control leg the slowest 1% averaged 13.699 ms. Submit to
first GPU query took 14.123 ms, including 12.595 ms after both submission
and the prior frame's final GPU query. GPU span averaged 2.783 ms and
the residual CPU wakeup took 0.185 ms. These are different frames in
flight. The wait lies mainly before GPU work starts. Synchronous MoltenVK
submission moved the wait to the producer. A fixed 120 Hz request rate
reduced slot waits but sometimes increased display gaps.

In adaptive mode a recent pair of display receipts less than 1 ms apart
and a rising slot wait allow one offscreen render before the next image
acquisition. A long wait leaves the current frame due and enables brief
catch-up control. A new request is required before another deferral.
Explicit rates, async presentation, loading, screenshots, synchronized
presentation and already borrowed images keep their original paths.
The decision expires with the swapchain. Without timing feedback, the
renderer requests every frame.

#### Visible-window measurements with the initial slot threshold

| Interleaved trial | Intervals per mode | FPS A / B | Engine P99 ms A / B | Slot P99 ms A / B | Display gap P99 ms A / B |
|---|---:|---:|---:|---:|---:|
| Trace, five cycles | 2,520 | 246.33 / 250.19 | 10.654 / 6.332 | 6.921 / 2.687 | 22.349 / 23.077 |
| Normal, five cycles | 2,520 | 246.22 / 250.03 | 10.743 / 6.314 | 6.923 / 2.793 | unavailable |
| Trace, seven cycles | 3,528 | 246.08 / 249.90 | 10.588 / 6.455 | 6.980 / 3.151 | 22.481 / 23.076 |

In the longer trace, 3,528 / 3,401 intervals had matching prior GPU and
display data. In the slowest 1% of matched intervals, average submit to
first query fell from 11.736 to 8.050 ms. GPU span changed from 2.019
to 2.127 ms. Residual wake time was 0.079 / 0.077 ms. The number of
display gaps of at least 1 ms changed from 2,137 to 2,087. The P99 of
these gaps increased by 0.595 ms. The engine improvement does not
establish better display cadence or an end-to-end latency of 6 ms.

Earlier trials without catch-up control were inconsistent. Two separate
launch comparisons regressed by 4.77% and 26.40% at P99. Another
interleaved trial had a cluster of 19–28 ms delays between the limiter
and input stages with near-zero slot waits. This separate source of
outliers remains possible. No samples were removed from the engine
percentiles.

With the default adaptive renderer in the mixed Vulkan test, a one-second
q3now stall yielded 58 changed legacy canvas app pictures starting with q3now and
60 starting with the legacy canvas app. The respective maximum gaps were 36.60 and
34.97 ms. Both passed the SDL, timeout-independent disconnect, VM trap,
allocation and overlapping-path checks.


#### Fence-only decision

With the initial threshold the eight-launch comparison against the saved
client and renderer reached 250.00 / 250.01 FPS, with P99 of 4.237 /
4.520 ms (+6.68%). One leg showed a wait building on alternate slots
about every 25 frames. For example, waits of 252, 296 and 549 µs on
successive uses of the same slot crossed the old 333 µs threshold only
on the last use. The new decision takes its timestamp immediately after
wait/reset. It excludes command recycling and reacts at the larger of
100 µs and 1/32 of the target interval (125 µs at 250 FPS). It still
requires a recent coalesced receipt and a recent presentation request.

In a visible five-cycle comparison of the fence-only decision the trace
matched 2,520 / 2,415 intervals to prior GPU work and display receipts.
The 250 FPS target exceeds the observed display cadence. Counting gaps
of at least 1 ms per second of sampled presentation time yielded 120.00 /
120.11 groups per second. Their P99 was 8.129 / 8.135 ms. This is
presentation feedback, not a physical scanout measurement.

| Build | FPS A / B | Mean ms A / B | Engine P99 ms A / B | Slot P99 ms A / B |
|---|---:|---:|---:|---:|
| Trace | 239.86 / 250.03 | 4.169 / 4.000 | 5.119 / 4.616 | 3.464 / 0.530 |
| Normal | 239.80 / 250.02 | 4.170 / 4.000 | 5.181 / 4.666 | 3.428 / 0.475 |

The normal run reduced P99 by 9.94%. The trace showed the average
fence wait in the slowest 1% of matched samples falling from 2.754 to
0.309 ms. GPU timestamp spans were 2.871 and 2.225 ms in those samples.
The 240-request regime is consistent with a 250 FPS producer accumulating
backpressure. The experiment cannot distinguish driver scheduling from
window-system scheduling inside MoltenVK.

The final ABBA/BAAB comparison against the saved pre-scheduling client
and renderer measured 5,040 intervals per variant. Both averaged 250.00
FPS. Mean was 4.00007 / 3.99997 ms (−0.003%). P99 was 4.234 / 4.265 ms
(+0.73%), within the +3% budget. New slot P99 was only 0.070 ms. This
run checks low-pressure overhead. The visible interleaved runs above
measure the effect when presentation pressure is present.

The final mixed Vulkan rerun produced 57 / 60 changed pictures during
one second of q3now blockage, with 16.67 ms median gaps and 42.73 /
34.95 ms maxima (q3now first / the legacy canvas app first). Maximum synthetic SDL
queue ages were 3.708 / 3.787 ms. All 27 selected contracts passed.

### Renderer checks and physical input on macOS, December 22

Metal at 1280×720 with a 250 FPS limit produced 5,040 intervals per
variant in each ABBA/BAAB comparison. With a shared renderer the mean
rose from 5.432 to 5.569 ms and P99 from 8.629 to 10.222 ms. With the
saved client and its matching renderer against the current pair, mean
rose from 5.270 to 5.316 ms (+0.89%) and P99 fell from 10.218 to 9.939 ms
(−2.73%). Only the second comparison met both relative budgets. Throughput
was 189.77 and 188.10 FPS in that comparison. The variation across runs
precludes a consistent performance claim.

The WebAssembly client now builds with the native Lua worker excluded.
Brave WebGPU ran q3now alone with a 250 FPS limit. Browser feedback from
the benchmark renderer PID gave 400 presentations at 120.07 Hz in fx
and 401 at 120.24 Hz in static. The respective presentation interval
P99s were 10.992 and 10.864 ms (inclusive percentiles). The browser
still lacks the Lua app adapter for a mixed run with the legacy canvas app. Native OpenGL
4.6 Core was unavailable on this Mac. After correcting texture bindings
and the material buffer in the OpenGL shader fixture, 1,188 translated
shader cases passed on Metal. The renderer suite passed 53 tests with
one native OpenGL skip. All 27 selected integration contracts passed.

The split surface reserves a second snapshot for input while an animation
job is pending. Two reusable upload buffers are released for reuse by GPU
completion. With a one-second game stall, both Metal (the legacy canvas app first)
and Vulkan (q3now first) presented all six synthetic controls, including
one pressure event and one tap with delayed SDL echoes. Each run registered
one damaging shot. Maximum SDL queue ages were 0.867 and 0.980 ms. The
independent Metal layer showed 61 and 57 changing frames with maximum
gaps of 27.04 and 38.12 ms. Synthetic offsets exercise deduplication only.

```sh
WIRED_PRESSURE_PROBE=1 WIRED_TAP_PROBE=1 WIRED_SDL_PROBE=1 WIRED_REQUIRE_DISPLAY=1 WIRED_LONG_STALL=1 bash tests/app_timing_smoke.sh metal canvasprobe
WIRED_PRESSURE_PROBE=1 WIRED_TAP_PROBE=1 WIRED_SDL_PROBE=1 WIRED_REQUIRE_DISPLAY=1 WIRED_LONG_STALL=1 bash tests/app_timing_smoke.sh vulkan q3now
WIRED_PHYSICAL_INPUT=1 WIRED_REQUIRE_DISPLAY=1 bash tests/app_timing_smoke.sh metal q3now
```

The physical run matched 62/62 trackpad presses and 5/6 keyboard actions
to separate drawable receipts during repeated game stalls. One click
opened the menu and 61 fired. The pointer event timestamp to presentation
median was 25.632 ms and P99 was 34.036 ms. Zero clicks met 6 ms. Median
time to AppKit observation was 16.830 ms, to worker enqueue 16.869 ms.
From enqueue to GPU completion the median was 0.849 ms (P99 1.179 ms).
GPU completion to presentation took another 6.965 ms at the median.
These are independent percentiles. Keyboard median was 6.141 ms among
matched receipts. Run `python3 tests/app_input_latency.py PATH/TO/stdout`
to check the stages. Neither hardware contact time nor pixel illumination
is measured. A 120 Hz display has an 8.33 ms refresh period.

Pressure began before mouse-down in all 62 pairs. The experimental
`in_pressureClick` option defaults off. The trackpad investigation is
closed. No further physical trackpad checks are required for this task.

### TASK-283.12 closure · mixed scheduling and failure isolation

Reasserting the same focus 60 times advanced the Lua tick count from 14
to 74 while simulation time stayed at 200 ms. The manager now skips the
handoff for the same live owner. A genuine handoff clears pending motion
and actions. On resume the first Lua step receives zero elapsed time.

Run the four cases on a visible macOS desktop with the native packages built.

```sh
for api in metal vulkan; do
    WIRED_TIMING_TIMEOUT=1 WIRED_LONG_STALL=1 WIRED_SDL_PROBE=1 WIRED_REQUIRE_DISPLAY=1 bash tests/app_timing_smoke.sh "$api" q3now
    WIRED_LONG_STALL=1 WIRED_SDL_PROBE=1 WIRED_REQUIRE_DISPLAY=1 bash tests/app_timing_smoke.sh "$api" canvasprobe
done
```

| Game renderer | First app | Simulation gain across 60 focus requests (ms) | Changed frames during 1 s stall | Max gap (ms) |
|---|---|---:|---:|---:|
| Metal | q3now | 365 | 61 | 24.79 |
| Metal | legacy canvas | 316 | 62 | 26.04 |
| Vulkan | q3now | 235 | 58 | 42.79 |
| Vulkan | legacy canvas | 250 | 59 | 49.09 |

All four runs kept the same offline generation and a frozen simulation
while the shell and then q3now held focus. Server time, snapshots and
commands advanced during background play. Each run presented all six
synthetic actions during the game stall. All met the 48-frame minimum
and 50 ms maximum gap. Lua instruction and allocation failures, game
VM traps, timeouts and explicit disconnects left the other app operational.
All 27 selected contracts passed.

Reanalysis of the saved matched client and renderer comparisons (5,040
intervals per variant) passed the single-app +1% mean and +3% P99 limits.
Metal measured +0.887% and −2.730%, Vulkan −0.003% and +0.732%. These
captures predate the repeated-focus fix. The four mixed tests above ran
on the rebuilt client. TASK-283.6 retains the full renderer and hardware
qualification, including the 250 FPS and 6 ms targets.

## TASK-283.6 · Durability and performance gates

### Lifecycle stress and failure isolation

On December 22 the current macOS arm64 Metal client completed 100
alternating arena1/arena17 map rotations with 10 additional launches per
rotation. Seed 28312 selected q3now, the legacy canvas app or the shell. The checker
verified every open, focus and close in sequence, all 1,002 distinct
generations including the fault setup, and 101 gameplay starts. Counting
the opens and closes independently would miss out-of-order retirement.

```sh
WIRED_APP_STRESS=1 WIRED_LONG_STALL=1 WIRED_SDL_PROBE=1 WIRED_REQUIRE_DISPLAY=1 bash tests/app_timing_smoke.sh metal q3now
```

Per-map changes compare median visits 6–15 with visits 41–50. The existing
live allocation thresholds are 32 MiB and 2,000 blocks.

| Map | Live heap MiB | Live blocks | RSS MiB | Physical footprint MiB | Reserved heap MiB |
|---|---:|---:|---:|---:|---:|
| arena1 | +0.72 | +39 | +374.63 | −356.80 | +505.89 |
| arena17 | +18.46 | +474 | +655.60 | −5.54 | +502.02 |

Both maps passed the live allocation limits. Arena17 live heap fell from
1,169.44 MiB at visits 31–40 to 1,146.26 MiB at visits 41–50. The rise in
reserved space and RSS deserves tracking separately. The physical footprint
did not rise with it. This is a bounded live allocation check. It cannot
exclude small leaks or identify the owner of reserved pages. WebAssembly
compilation overlapped part of this run. Use separate runs for frame timing.

The current instance probe passed phases 1, 7, 8, 9, 2, 3, 4 and 5 on
both Metal and Vulkan. It attempted stale calls after suspension, level
and connection changes and slot reuse. The host Lua values survived and
the private mount collision assertions passed. Explicitly select the
q3now base when a combined install also contains the Wired system package.

```sh
(cd build && WIRED_TEST_OUT=t2836/views WIRED_TEST_CLIENT_ONLY=1 WIRED_TEST_VIEWS=1 python3 ../tests/mac_probe_build.py)
for api in metal vulkan; do
    WIRED_BUILD_ROOT="$PWD/build" WIRED_CONTENT_ROOT="$HOME/wired/q3now-preview" WIRED_CGAME_MODE=1 WIRED_RENDERER="$api" bash tests/client-app-memory-check.sh build/t2836/views/wired-probe.arm64 instances
done
```

The mixed scheduling matrix above used the same native client. Together
these cases cover timeout and explicit disconnect, a WASM trap, Lua
allocation failure, random focus and colliding private paths. Keep the
broader sanitizer and VM backend matrices under TASK-282.1 and TASK-282.2.

### Automated SDL to display measurement

Build the private macOS probes from the configured Ninja directory. Use
a new label per run. Each invocation tests one renderer and returns a
failure on a missed gate. The window is visible and non-focusable.
The replay injects only SDL events from its synthetic device range.
Foreground-only wake and late input paths stay disabled. This is a
separate profile from the foreground A/B policy in TASK-280.

```sh
cd build
export WIRED_TEST_OUT=t2836
python3 -B ../tests/mac_probe_build.py
test -e t2836/libMoltenVK.dylib || ln -s ../libMoltenVK.dylib t2836/libMoltenVK.dylib
python3 -B ../tests/mac_benchmark.py runtime trial1 --api vulkan --profile windowed
python3 -B ../tests/mac_benchmark.py runtime trial1 --api metal --profile windowed
```

Arena1 ran for 15 seconds per backend on AC at 1280×720 logical,
2560×1440 drawable, 120 Hz and a 250 FPS client limit. The gate requires
250 client FPS, at least 95% exact SDL timestamp → command → frame →
presentation matches for each input class and both mean and P99 strictly
below 6 ms. The analyzer rejects duplicate receipts, focus changes and
missing presentation evidence. A receipt can occur more frequently than
a physical refresh. The test measures API presentation timestamps,
without measuring hardware contact, scanout or pixel response.

| API | Client FPS | Request to display mean ms | Motion matched | Motion mean / P99 ms | Fire matched | Fire mean / P99 ms |
|---|---:|---:|---:|---:|---:|---:|
| Metal | 159.608 | 11.696 | 600/600 | 21.244 / 27.576 | 24/24 | 21.070 / 26.417 |
| Vulkan | 248.856 | 21.398 | 570/600 | 24.919 / 29.150 | 24/24 | 27.283 / 85.716 |

Both failed the absolute targets. Vulkan lost four unique command
matches and 26 display matches for motion. All matched events exceeded
6 ms. With 24 fire events the nearest-rank P99 is the maximum. A focused
hardware qualification remains open.

### Single-application comparisons

Compare native binaries using the same preview data, q3now packages and
1280×720 window. The saved standalone bundle contains the pre-fix client
and matching modules. Use an absolute path to the baseline MacOS directory.

```sh
for api in vulkan metal; do
    WIRED_TIMING_BALANCED=1 WIRED_BASELINE_RENDERER="$previous/wired_${api}_arm64.dylib" bash tests/app_timing_compare.sh "$api" "$previous/wired.arm64"
done
```

For WebGPU use the same browser and adapter on both builds. Save each
windowed capture separately. The comparison reads the two scenes without
overwriting either report. It compares submission intervals. Presentation
feedback is recorded independently using the PID of the benchmark marks.

```sh
python3 tests/ral-gpu-benchmark.py --apis webgpu --frames 400 --webgpu-windowed --webgpu-fps-limit 250 --chrome "$browser" --out "$after"
python3 tests/ral-gpu-benchmark.py --compare-webgpu "$before" "$after"
```

On the rebuilt WebAssembly client, Brave gave 120.00 and 120.05
presentations/s in fx and static. Presentation interval P99 changed from
10.992 to 10.767 ms and 10.864 to 10.954 ms. Both scenes reported zero
dropped events. The WebGPU baseline is the earlier TASK-283.12 browser
capture, separate from the native standalone baseline.

The OpenGL/WebGPU selection passed 53 contracts with one skip. The native
OpenGL 4.6 Core adapter returned unsupported on this Mac. Translated
shaders on Metal provide no native OpenGL frame-time evidence. The live
OpenGL comparison requires a host with the canonical 4.6 Core adapter.

Both native variants accumulated 5,040 intervals each over eight
alternating launches per backend. The relative limits are +1% mean
and +3% P99. The strict FPS and input gates above are separate.

| Renderer | Mean ms before / after | P99 ms before / after | Mean change | P99 change |
|---|---:|---:|---:|---:|
| WebGPU fx | 8.329 / 8.334 | 10.271 / 10.206 | +0.06% | −0.63% |
| WebGPU static | 8.338 / 8.329 | 10.310 / 10.296 | −0.10% | −0.14% |
| Vulkan | 4.172 / 4.007 | 5.088 / 5.136 | −3.95% | +0.94% |
| Metal | 6.461 / 6.869 | 15.182 / 18.185 | +6.30% | +19.78% |

The new native builds averaged 249.54 FPS on Vulkan and 145.59 FPS on
Metal in this single-app fixture. Metal exceeded both relative limits.
Leg means ranged from 5.846 to 7.599 ms for the baseline and 5.840 to
8.205 ms for the candidate. This result differs from the earlier passing
Metal run. The data establish a failed comparison without isolating the
cause. Retain both results and repeat with host-load and GPU timing
samples when investigating Metal.

The 24 host tests in `mac_results_test` and `ral_gpu_benchmark_test`
passed. The stress analyzer also rejected two altered copies of the run,
one containing an incorrect focus and one containing a stale close.

### December 22 follow-up on the native presentation queues

The initial Metal regression did not follow one binary consistently.
Crossing client and renderer builds in the same arena1 fixture gave
the following results over 1,512 intervals per combination. These
short diagnostic runs do not replace the eight-launch comparison.

| Client | Renderer | Mean ms | P99 ms |
|---|---|---:|---:|
| Standalone | Standalone | 5.049 | 9.218 |
| Standalone | Pre-change | 5.066 | 9.331 |
| Pre-change | Standalone | 5.371 | 13.427 |
| Pre-change | Pre-change | 5.124 | 8.922 |

In a separate Metal trace the slowest 1% of intervals spent an average
7.915 ms acquiring the drawable. Thread CPU time averaged 1.955 ms
on those same intervals. With two unsynced images the client could
sample input, prepare the scene, then wait for the compositor to
return an image. The borrowed layer now requests it in parallel after
submission. If the image is still pending at output the renderer joins
the request and keeps the frame. The delayed-layer contract holds the
second request across submission and checks the generation on capture.

A fixed 3 ms pre-input allowance improved P99 by 12.60% but cost
4.75% in mean frame time. A fixed 1 ms trial under heavier load
regressed by 10.47% and 45.36% respectively. That trial included
a standalone leg at 33.052 ms P99. The client now subtracts the
limiter's accumulated overrun from a half-period allowance and permits
bounded recovery while the offscreen scene can progress.

On MoltenVK the oldest slot may be reusable while the newer submission
is still in flight. Polling the newer fence for at most 500 µs at
250 FPS lets some of that work drain before final event dispatch.
The slot owner still performs the only consuming fence wait.

For latency attribution, build the probes above and set
`WIRED_REQUIRE_DISPLAY=1 WIRED_TEST_GPU_END=1` on each runtime command.
Use a fresh result directory per build. The probe joins Metal command
completion or the last Vulkan GPU query to a presentation by client
frame ID. Vulkan queries measure the last instrumented GPU operation.
A negative offset from the request is valid. The analyzer counts and
excludes GPU times later than presentation from the split. Capture
these timestamps separately from the native frame-time comparison.

Each native comparison below used 5,040 intervals per build, with
the same standalone baseline and balanced launch order as above.
Both relative gates passed on this run. System load and presentation
cadence varied between runs, so the results cannot assign the original
percentage change to any single source change.

| API | Mean ms before / after | P99 ms before / after | Mean change | P99 change |
|---|---:|---:|---:|---:|
| Metal | 5.645 / 5.444 | 14.548 / 11.511 | −3.56% | −20.88% |
| Vulkan | 4.423 / 4.397 | 8.954 / 6.214 | −0.59% | −30.60% |

The following 15-second runs used the windowed automated SDL profile.
The first two Metal policies use the same two-image layer. The optional
`cl_frameAdmission 2` retains the 3 ms poll at 250 FPS. To reproduce it
set `WIRED_TEST_METAL_LOW_LATENCY=1` on the Metal runtime command.
The probe labels that configuration `2111`. The other three switches
are foreground-only in this fixture.

| API and policy | Client FPS | Request to display ms | Request to GPU end ms | GPU end to display ms | Motion matched | Motion mean / P99 ms | Fire matched | Fire mean / P99 ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Metal before | 191.53 | 9.71 | 1.19 | 8.52 | 600 | 17.52 / 24.46 | 24 | 17.14 / 23.54 |
| Metal balanced | 190.74 | 9.80 | 1.74 | 8.06 | 600 | 17.41 / 24.23 | 24 | 17.24 / 21.91 |
| Metal low latency | 191.33 | 7.72 | 2.88 | 4.83 | 600 | 12.06 / 18.96 | 24 | 12.35 / 17.06 |
| Vulkan before | 235.04 | 17.95 | 5.68 | 12.27 | 526 | 22.92 / 35.44 | 19 | 27.09 / 92.45 |
| Vulkan balanced | 245.19 | 17.22 | 4.15 | 13.08 | 591 | 21.03 / 31.47 | 24 | 19.23 / 26.98 |

Each run scheduled 600 motions and 24 presses. The original Vulkan
sample missed 95% coverage for both classes. Treat its input results
as diagnostic. The new Vulkan build reduced mean slot time from 0.743
to 0.131 ms. Most of the remaining delay follows the last GPU query.
Metal balanced preserved throughput in the native comparison but had
no measurable presentation gain here. Metal low latency moved waiting
ahead of event sampling. In the slowest 1% of probe intervals, drawable
acquisition fell from 8.476 to 2.342 ms. Neither API met the absolute
250 FPS and sub-6 ms input gates.

During a separate one-second q3now stall, the mixed SDL smoke test
recorded 62 Metal presentations with 61 changed legacy canvas app frames and
61 Vulkan presentations with 59 changed frames. Maximum gaps were
32.19 and 33.72 ms respectively. Both runs verified a damaging shot.

### High client rate under drawable pressure

On macOS `cl_frameAdmission 3` preserves limiter recovery credit and
prioritizes frames carrying a change in aim, view angles, movement,
buttons or weapon. The client compares consecutive commands and ignores
server time. A missing command, initial command or mismatched input
owner cannot authorize replacement. Metal may retire a completed scene
without presenting it when controls are unchanged, a drawable is pending
and a GPU slot is available. The next scene consumes the pending request.
Vulkan keeps three swapchain images and protects changes from its
automatic offscreen deferral. The default remains 1. High client rate
can cost visible updates even when a stationary player sees a moving world.

Use the windowed probe setup above. Build both client and modules.
The following commands run separate 15-second trials. Repeat with
`WIRED_TEST_GPU_END=0` and a fresh label to disable extra Vulkan queries.

```sh
cd build
export WIRED_TEST_OUT=t36rate
python3 -B ../tests/mac_probe_build.py
test -e t36rate/libMoltenVK.dylib || ln -s ../libMoltenVK.dylib t36rate/
for api in metal vulkan; do
    WIRED_REQUIRE_DISPLAY=1 WIRED_TEST_GPU_END=1 python3 -B ../tests/mac_benchmark.py runtime candidate --profile windowed --api "$api" --prioritize-input
done
```

Two diagnostic controls isolated the cost of waiting for images.
An auxiliary 1280×720 backing at the same logical size gave 189.33
Metal and 244.80 Vulkan FPS. Those runs failed the required 2560×1440
extent check and are excluded from acceptance. A three-drawable Metal
experiment reached 239.92 client FPS but only 120 distinct presentation
timestamps per second. Only 264 of 600 motions matched. A fixed 120 Hz
Vulkan request cadence matched 331. Neither policy was selected.

These are 2560×1440 measurements on the 120 Hz Mac. Receipts count
distinct presentation timestamps per second. They can cluster within a
refresh. They do not count physical scans. Inputs are synthetic SDL
events, each joined to its command and exact presented frame.

| Run | Client FPS | Receipts/s | Motion matches | Mean / P99 ms | Fire matches | Mean / P99 ms |
|---|---:|---:|---:|---:|---:|---:|
| Metal | 250.008 | 184 | 600/600 | 12.80 / 17.72 | 24/24 | 12.24 / 17.15 |
| Metal repeat | 250.000 | 181 | 600/600 | 13.08 / 17.67 | 24/24 | 11.98 / 17.74 |
| Vulkan | 250.011 | 248 | 596/600 | 11.57 / 26.65 | 24/24 | 9.92 / 18.96 |
| Vulkan repeat | 250.013 | 249 | 593/600 | 11.41 / 25.24 | 24/24 | 11.82 / 18.16 |

Both builds reached the client-rate and 95% matching thresholds in
these trials. All four failed the latency threshold. An adjacent
Vulkan mode 1 control reached 249.529 FPS and 10.98 ms mean motion
latency. Load variation limits causal comparisons across sessions.

For each matched class, `request_to_display.over` counts events for
which presentation alone took at least 6 ms. With GPU tracing enabled
`pipeline_ms` partitions the same matched events, including the slowest
1% by total latency. A signed middle interval allows GPU work to finish
before the request. Missing GPU evidence never removes an event from
the end-to-end gate.

| Motion cohort | SDL to request ms | Request to last GPU timestamp ms | GPU timestamp to display ms | Total ms |
|---|---:|---:|---:|---:|
| Metal mean | 4.07 | 2.52 | 6.21 | 12.80 |
| Metal slowest six | 6.20 | 0.95 | 11.21 | 18.36 |
| Vulkan mean | 3.51 | 3.29 | 4.77 | 11.57 |
| Vulkan slowest six | 3.51 | 3.42 | 20.78 | 27.72 |

Request to presentation alone took at least 6 ms for 565/600 matched
Metal motions and 374/596 Vulkan motions. Even eliminating all work
before that request would leave the measured P99 above budget. The
trace cannot separate driver, compositor and panel scheduling after
the final GPU timestamp. Keep criterion 4 open.

### GPU completion and the macOS display path

Use an Instruments Metal System Trace to distinguish command completion
from a WindowServer read or direct display. The trace attaches to the
probe PID during the replay. Recording affects timing. Keep these runs
separate from the untraced 250 FPS and 6 ms checks. Keep the recordings
local because Instruments also records system activity.

```sh
cd build
export WIRED_TEST_OUT=t36rate WIRED_REQUIRE_DISPLAY=1 WIRED_TEST_GPU_END=1
# Build the probes as above. Use a new directory per capture.
python3 -B ../tests/mac_surface_trace.py t36rate/mtl --capture metal
python3 -B ../tests/mac_surface_trace.py t36rate/mvk --capture vulkan
# Analyze a saved export without launching the client.
python3 -B ../tests/mac_surface_trace.py t36rate/mvk
```

The analyzer uses a single Instruments clock. It links the client
IOSurface write to a unique Core Animation present request within
that generation, then joins the command buffer, frame and surface
to the start of the displayed surface interval. MoltenVK can issue
a separate present command. Use the later of its completion and the
writer's completion. Reject ambiguous surface reuse and mismatched
WindowServer reads. The last writes at the trace boundary lack a full
reuse interval. The GPU span of a WindowServer encoder reading an
IOSurface includes any other work in that encoder. The final timestamp
is an Instruments display event, without a physical pixel measurement.

On December 22, the 120 Hz internal display and 2560×1440 drawable
gave these results with mode 3. On the two-image Metal path Instruments
reported display rejection for direct presentation. Of 693 distinct
display assignments, 684 had an unambiguous WindowServer read.

| Metal stage | Mean ms | P99 ms |
|---|---:|---:|
| Last active writer GPU interval to command completion | 0.093 | 0.369 |
| Completion to WindowServer command commit | 5.810 | 13.172 |
| Commit to WindowServer encoder start | 0.516 | 1.315 |
| WindowServer encoder span | 0.387 | 0.792 |
| Encoder end to display interval | 1.367 | 2.110 |
| Whole GPU end to display interval | 8.173 | 15.530 |

The main delay on this path precedes the WindowServer commit. The trace
cannot separate surface availability, scheduling and display policy
within that gap. Changing the Metal output to unorm in a private probe
still produced 694 composited assignments. With three images and
adaptive acquisition, Instruments marked 567 direct assignments. The
360 unambiguous samples averaged 10.88 ms from GPU end to display.
Switching to direct display alone did not resolve the delay.

For three-image MoltenVK, Instruments marked 590 direct assignments.
Only 159 passed the strict join. Command completion averaged 0.150 ms
after the last writer GPU interval. Display followed completion by
9.385 ms on average and 17.541 ms at P99. The selected subset cannot
represent skipped or ambiguously reused images. A slow completion
notification cannot account for most of the measured gap. The direct
path also incurs display scheduling delay without an intervening
WindowServer GPU read. These events cannot assign every remaining
microsecond to the driver or the OS.

A second Vulkan capture with the automated command above recorded
398 direct assignments. The 55 unambiguous joins averaged 0.150 ms
to completion and another 8.035 ms to display. This confirms the
ordering in a second sample with limited coverage.

Without Instruments, a private queue experiment deferred replaceable
frames when two recent presentations remained outstanding. It also
used three images on Metal. Metal dropped to 239.635 client FPS with
19/24 matched presses and 22.23 ms mean motion latency. Vulkan reached
250.002 FPS but delivered 135 distinct timestamps/s and averaged
20.23 ms for motion. The experiment was discarded.

| Untraced mode 3 control | FPS | Motion mean / P99 ms | Fire mean / P99 ms |
|---|---:|---:|---:|
| Metal borderless | 249.604 | 15.31 / 21.37 | 16.18 / 23.70 |
| Vulkan borderless | 250.007 | 13.53 / 20.30 | 12.82 / 17.37 |
| Vulkan normal window | 248.379 | 22.86 / 32.08 | 20.50 / 24.91 |
| Metal normal window | 171.250 | 23.08 / 34.95 | 23.77 / 32.95 |

These single legs show variable throughput. They do not isolate a
window-decoration effect. All four missed 6 ms. Keep the existing
runtime policy and criterion 4 open.

### Fullscreen cadence and latency

Use the private probe build above with a fresh output directory. Keep the
window focused. The probe checks SDL fullscreen and focus on every sample
and compares the backing size with the settled client resolution. This
profile leaves the windowed acceptance run separate.

```sh
# From build/ after building the probe with WIRED_TEST_OUT set
export WIRED_REQUIRE_DISPLAY=1 WIRED_TEST_GPU_END=0
for api in vulkan metal; do
    python3 -B ../tests/mac_benchmark.py runtime retina --profile fullscreen --api "$api" --prioritize-input
done
for api in metal vulkan; do
    python3 -B ../tests/mac_benchmark.py runtime long --profile fullscreen --api "$api" --prioritize-input --logical-pixels --seconds 60
done
```

The commands continue after a failed latency gate in a shell without
`errexit`. Both profiles use policy 3111 and a 250 FPS limit. In mode 3
the limiter carries up to 12 ms of short overruns at that rate, recovering
at most 1 ms per frame. A gap of 16 ms or more resets recovery.
The 1× profile trades scene and UI detail for throughput with
`r_highDpi 0`. Native density remains the default.

| Backend and backing | Seconds | Client FPS | Frames per second, min–max | Interval P99 ms | Unique presentation times/s, rounded |
|---|---:|---:|---:|---:|---:|
| Vulkan 3600×2260 | 15 | 247.202 | 220–251 | 4.971 | 247 |
| Metal 3600×2338 | 15 | 151.472 | 138–160 | 8.414 | 151 |
| Metal 1800×1169 | 60 | 250.023 | 250–251 | 4.466 | 238 |
| Vulkan 1800×1130 | 60 | 250.009 | 249–251 | 5.415 | 250 |

Synthetic SDL event to matched presentation, in milliseconds. Counts show
which events contributed to the mean and P99. Unique timestamps measure
presentation receipts and cannot establish physical panel refresh rate.

| Backend | Motion matched | Mean / P99 | Fire matched | Mean / P99 |
|---|---:|---:|---:|---:|
| Vulkan 2× | 591/600 | 10.15 / 22.08 | 24/24 | 16.88 / 139.33 |
| Metal 2× | 599/600 | 28.93 / 38.01 | 24/24 | 29.88 / 37.17 |
| Metal 1× | 2773/2900 | 5.21 / 8.89 | 112/116 | 6.10 / 9.61 |
| Vulkan 1× | 2899/2900 | 7.00 / 9.46 | 116/116 | 8.06 / 10.48 |

In the slowest Metal 2× frame, drawable acquisition took 11.92 of
13.95 ms. Vulkan 2× had a 125.40 ms frame near the first shot, with
122.97 ms between command and submission and only 0.01 ms in acquisition.
This sample does not identify the blocking operation. The longest 1×
intervals were 8.19 ms on Metal and 10.10 ms on Vulkan. The 1× runs
sustained the target client rate over one-second windows. Neither backend
passed the 6 ms gate. Keep criterion 4 open.

### Retina fullscreen follow-up

All runs below use the native backing, policy 3111 and the same arena1
inputs, lighting, TAA, HUD and weapon. Each measurement lasts 15 seconds.
Use the retina commands above. The visible report now includes
`stages.acquire_wait` when stage records are available. The first scheduled
attack has its own `first_press` receipt, `first_press_interval_ms` and
`first_press_cmd_to_submit_ms`. A missing display match stays missing.

On Vulkan (3600×2260), temporary timings around lazy pipeline creation
found a 3.061 ms build on the first shot for the front-sided linear light
without polygon offset, fog or absolute lighting. In that replay the
first interval took 7.16 ms including 4.24 ms from command to submit.
The earlier 125.40 ms interval did not have a pipeline timer. We cannot
attribute all of that stall to compilation. macOS now prepares that
main-pass variant at the end of registration. In two diagnostic runs
creation took 1.773 and 1.525 ms during loading. Neither run recreated
it on the shot. First-shot intervals fell to 3.85 and 4.33 ms.

The regular Vulkan probe measured 249.992 FPS and 4.415 ms interval P99.
The first attack took 0.738 ms from command to submission in a 3.59 ms
interval, with 7.77 ms from SDL to presentation. Motion mean/P99 was
7.57/9.59 ms (599/600) and fire was 8.91/10.63 ms (24/24).
A separate GPU query run measured 2.97 ms from request to GPU end and
3.67 ms from GPU end to presentation on average.

On Metal (3600×2338), build the private probe with
`WIRED_TEST_PASSES=1` and use
`python3 -B ../tests/mac_benchmark.py passes gpu --profile fullscreen --prioritize-input --api metal`
for stage counters. Keep that run separate from acceptance. Median world
fragment time was 1.498 ms and temporal resolve took 1.476 ms. These
counters can overlap. Changing to two images with async replacement
produced 213 client FPS but only 110 unique presentation times/s.
Direct two-image acquisition reached 204 FPS with 36.49 ms motion P99.
Waiting for the newest submission reduced throughput to 161 FPS.
All three alternatives were discarded.

For unsynced three-image Metal in mode 3 the renderer reports a busy
reuse slot to the client. The client polls that slot before sampling
input, bounded by two periods and 8 ms. The poll keeps pumping events.
This moves some waiting earlier and limits queue depth. It does not
reduce the GPU cost of the scene. The two-image policy is unchanged.

| Metal run in order | FPS | Interval P99 ms | Acquire mean / P99 ms | Motion mean / P99 ms | Fire mean / P99 ms |
|---|---:|---:|---:|---:|---:|
| Reuse poll | 154.541 | 6.981 | 0.028 / 0.049 | 16.61 / 20.59 | 16.91 / 19.73 |
| Old policy | 161.420 | 7.342 | 1.126 / 5.086 | 20.17 / 30.92 | 20.31 / 30.16 |
| Reuse poll | 156.076 | 6.967 | 0.020 / 0.041 | 16.44 / 20.45 | 15.85 / 21.09 |

Motion matches were 596, 597 and 598 of 600. Fire matches were 23,
24 and 24 of 24. The new policy improved acquisition and input tails
with a 3.3–4.3% client rate loss against the middle run. The final
request-to-GPU-end mean was 11.20 ms, followed by 0.70 ms to the
presentation timestamp. A shorter 3 ms poll hit 159.69 and 159.66 FPS
against a 159.36 FPS control, but motion P99 rose to 33.22 and 33.99 ms
against 31.13 ms. Discarded that variant. The strict rate and latency
gates remain open on Retina. No resolution or effect settings changed.

Validation passed 34 Python tests and 15 of 16 selected CTests. The
raw API boundary check flagged the existing Metal queue in
`src/engine/macosx/wired_surface.mm`. The platform adapter and policy were left
unchanged.

### Metal world and TAA at Retina density

Run the fullscreen retina and pass-counter profiles above with the same
arena1 replay. Keep `r_highDpi 1`, motion, temporal history, point
shadows, HUD, lighting and post processing enabled. The backing was
3600×2338 throughout. The command for the longer sample is

```sh
WIRED_TEST_GPU_END=0 WIRED_REQUIRE_DISPLAY=1 python3 -B ../tests/mac_benchmark.py runtime run2 --profile fullscreen --prioritize-input --api metal --seconds 30
```

The clear-world specialization now covers lightmapped opaque BSP with
dynamic lights. The sampled frame contained 408 such draws with one to
four lights and 47 without direct lights. The specialized path retains
the point-light shadow calculation. It excludes vertex modulation,
directional lightmaps, distant geometry, local and global media and
active cascades. The general paths remain available for those cases.

Metal reads current RGBA16F texels at storage precision, expands them
before arithmetic and gathers the four R32F history depths at their
shared corner. The existing interpolation, history taps and flash mask
remain in place. The build imports the fixed quality flags and weight
from the shared resolve header. Tests exercise odd-sized edge tiles,
HDR values, both mask layouts, rejected history and a flash footprint.

Separate process runs varied with GPU load. For attribution a local
counter build alternated the regular solid and specialized world pipeline
on successive frames, sampling every 17th frame. The TAA history probe
replayed the old and new resolve in alternating order before the final
dispatch, using the same input and history. Compare the median of paired
relative changes after dropping eight warm-up pairs. Exclude the extra
dispatches from throughput measurements. The combined resolve saved
2.14% in the first comparison. Loop unrolling had no consistent gain and
was discarded. The gather alone and the source format alone were within
0.05% of baseline. Constant parameters alone saved 0.78%.

| Fixed 8 ms tick comparison | RGB pixels changed / 8,416,800 | Max channel delta / 255 | SSIM | PSNR dB |
|---|---:|---:|---:|---:|
| Spawn | 13,454 | 1 | 0.999998 | 80.74 |
| Lights | 667 | 1 | 1.000000 | 93.88 |
| Moving | 172 | 1 | 1.000000 | 99.80 |

For captures only, hide HUD and gun, pin shader time and wait 320 frames
after arena1 loads. Capture spawn, wait 40 frames, enter noclip, wait 20
frames, set view position to 900 1432 50 96 and wait 240 frames. Capture
lights, wait 40 frames, then move forward for 18 frames and capture again.
The comparisons bound differences for these frames only.

| Runtime in order | FPS | Interval P99 ms | Motion matched | Mean / P99 ms | Fire matched | Mean / P99 ms |
|---|---:|---:|---:|---:|---:|---:|
| Candidate 15 s | 150.099 | 7.215 | 564/600 | 16.96 / 20.68 | 24/24 | 17.08 / 19.47 |
| Previous 15 s | 162.580 | 8.541 | 597/600 | 16.04 / 22.32 | 24/24 | 16.03 / 19.10 |
| Candidate 30 s | 163.335 | 7.703 | 1391/1400 | 15.85 / 20.75 | 56/56 | 16.21 / 19.01 |

The first candidate missed the 95% motion coverage requirement. The last
run averaged 10.66 ms from presentation request to GPU completion, including
queued work, and 0.68 ms from completion to the presentation timestamp.
Acquisition averaged 0.013 ms. The per-pass improvements do not establish
a sustained client throughput gain. Both the 250 FPS and 6 ms gates remain
open. All 13 selected Metal contracts passed.

Final paired verification measured a 5.30% median reduction across 89
adjacent world sample pairs and 1.67% across 183 same-frame TAA pairs.
TAA improved in both execution orders (1.46% and 2.46%).

### Metal command overlap and queue pressure

Reprocessing the previous 30-second Retina trace gave 4,873 unique
receipts. Of 10.6593 ms from request to GPU completion, 4.5366 ms
elapsed while the preceding frame was outstanding and 6.1227 ms after
its completion. The older trace lacks GPU starts. The first number is
an upper bound on time which removing the previous frame could recover
at the same completion rate. It includes concurrent work.

To record both commands, set `WIRED_TEST_METAL_QUEUE=1` when building
a fresh probe with `mac_probe_build.py`. Run the fullscreen profile as
above with `WIRED_TEST_SENSOR=./lens-review/drawABBA/system`. The optional
`metal-commands.bin` rows contain seven unsigned 64-bit values, frame ID
and two triples of pre-commit, GPU start and GPU end timestamps in ns.
The scene is submitted before the presentation request. The output
command follows it. The report uses only exact frame matches.

- `metal_completion_ms` partitions the request window at the previous
  frame's GPU end. This also works on earlier logs with GPU end records.
- `metal_queue_ms` clips the union of both command intervals to the
  request window. Its three additive means are `outside_commands`,
  `overlapping_previous` and `current_without_previous`. Only the
  immediately preceding frame is compared. Intervals can include
  synchronization and contention on the GPU. They cannot identify
  arithmetic busy time. Do not add command spans or independent P99s.
- In a diagnostic control the client polled the latest submission
  before sampling input. Of 1,496 measured frames, 1,487 began after
  the prior GPU completion. Those frames averaged 6.843 ms from
  request to completion with 6.462 ms inside the command union and
  0.381 ms outside. This control averaged 884 MHz. It measures a
  different workload schedule and cannot retroactively split the old
  trace into exact driver stalls and shader execution.

With sustained GPU pressure the 8 ms poll limit could expire before
the reuse slot became available. Mode 3 now extends that limit only for
consecutive busy frames on unsynced three-image Metal surfaces. Polling
still stops when the older command completes and remains bounded at
20 ms. The newer command may overlap. Fixed extra sleep and predicting
future completion from a smoothed interval were not retained.

Six non-reused one-second windows per run matched within 3% GPU frequency
and 3 °C at the same thermal state using `mac_frequency.match`. The
intervening control lost focus, so both candidates use the preceding
valid control. These short comparisons cannot establish sustained FPS.

| Build | MHz | FPS | Interval P99 ms | Motion mean / P99 ms | Fire mean / P99 ms |
|---|---:|---:|---:|---:|---:|
| Control | 495 | 91.63 | 12.73 | 34.59 / 55.33 | 35.49 / 51.23 |
| Adaptive A | 497 | 92.71 | 12.65 | 27.28 / 34.71 | 26.82 / 35.11 |
| Adaptive C | 500 | 92.20 | 12.87 | 27.55 / 35.31 | 29.45 / 34.94 |

Across the full candidate C run, 1,449 matched requests averaged
18.006 ms to GPU completion. Command gaps contributed 0.043 ms,
overlap with the preceding frame 7.626 ms and the remainder 10.337 ms.

Final 30-second runtime without the two-command probe averaged 537 MHz
over 28 sensor intervals. At 3600×2338 the client ran at 96.304 FPS
(92–102 per second), interval P99 11.719 ms. Synthetic SDL motion
matched 1399/1400, 26.24/32.35 ms mean/P99. Fire matched 56/56,
27.13/33.24 ms. GPU request to end averaged 17.63 ms plus 0.67 ms
to presentation. The previous 163.335 FPS trace lacks frequency samples
for a like-for-like comparison. Keep criterion 4 open.

### Metal GPU frequency and isolated command cost on M4 Max

All rows use AC power, arena1, 3600×2338, policy 3111, 250 FPS cap,
unchanged TAA, lights, shadows, gun and HUD. CPU is host utilization.
MHz excludes GPUPH OFF. Sensor columns average complete one-second
intervals within the replay. FPS and isolated spans use the full run.

| Run | Seconds | CPU % | MHz | GPU W | FPS | Isolated frames | Mean / P99 ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| Earlier runtime | 30 | 52.03 | 537 | 10.58 | 96.30 | — | — |
| Earlier serialized | 15 | 44.71 | 884 | 6.34 | 99.87 | 1487 | 6.462 / 7.553 |
| Normal queue with counters | 15 | 18.38 | 924 | 21.13 | 160.53 | 0 | — |
| Serialized with counters | 15 | 13.20 | 1086 | 13.32 | 136.40 | 2011 | 5.514 / 8.522 |

The earlier 537 MHz is a residency-weighted average. The first two
nonzero hardware states are 338 and 618 MHz. The earlier recording lacks
controller states. In the new normal-queue recording BSTGPUPH was at
P10 throughout all 14 complete intervals, GPUPH OFF never exceeded 0.02%,
PWRCTRL spent at least 99.98% in PWR_ZONE and GPU_CLTM spent at least
99.97% outside NO_CLTM. The lowest interval was 820 MHz. This points to
power management limiting sustained clocks even at thermal state 0.
It does not identify a specific thermal sensor, adapter limit or process
responsible for the earlier drop. The host load varied without intervention.

Only one isolated frame took less than 4 ms. At 728 MHz the 106 complete
isolated submissions averaged 7.772 ms. At 1419 MHz the 154 submissions
averaged 4.530 ms. The change from 6.462 to 5.514 ms is across different
clock distributions with the same shaders. A depth-neighborhood test
crossed an AC/battery transition and was rejected. A separate battery
tile-loading experiment overlapped another probe and cannot establish a
gain. Neither shader change ships. Criterion 4 remains open.

For reproduction run from the Ninja build directory. The standalone
sensor uses private IOReport channels and checks the M4 Max pmgr layout.
Use a fresh output directory per build. Omit WIRED_TEST_METAL_SERIAL
for normal admission. Serialization is a diagnostic and the runtime gate
still reports any throughput or latency failures.

```sh
clang -framework Foundation -framework IOKit -lIOReport ../tests/mac_gpu_clock.m -o gpu-clock
export WIRED_TEST_OUT=clock-serial WIRED_REQUIRE_DISPLAY=1
WIRED_TEST_METAL_QUEUE=1 WIRED_TEST_METAL_SERIAL=1 python3 -B ../tests/mac_probe_build.py
WIRED_TEST_SENSOR=./gpu-clock python3 -B ../tests/mac_benchmark.py runtime sample --profile fullscreen --prioritize-input --api metal --seconds 15
python3 -B ../tests/mac_gpu_clock.py 15 "$WIRED_TEST_OUT/sample/00-metal-3111-250"
```

The join requires a complete scene commit through output completion in
one sensor interval. The reported span retains the request-clipped union
definition above. Controller percentages are fractions of each channel's
own reported ticks. OFF is a power state, not a utilization measurement.
Older frequency-only CSV files show dashes for unavailable counters.

### Clock-matched Metal bloom at 3600×2338

The unsynced three-image borrowed Metal layer now uses the fused bloom
and tone-map pipeline by default outside adaptive acquisition. It samples
the same glow and wide textures, rounds the sum through half precision
and avoids the separate full-resolution additive composite. Metered
exposure and SMAA still require the separate path. Two-image windows,
owned layers and synchronized presentation retain their previous defaults.
WIRED_METAL_FUSED_BLOOM=0 forces separate composition at pipeline creation.
The fallback also covers a failed fused pipeline build.

To repeat the within-run test, add WIRED_TEST_BLOOM_ABBA=1 to the serial
probe build above. Run the same replay in a fresh directory. The probe
records the path taken by each eligible frame. Only consecutive isolated
A/B/B/A groups entirely inside the same complete AC sensor interval count.
A is separate, B fused. These share a measured frequency window, not a
locked hardware clock. The private build never supplies acceptance FPS.

```sh
python3 -B ../tests/mac_gpu_clock.py --bloom-abba 15 "$WIRED_TEST_OUT/sample/00-metal-3111-250"
python3 -B ../tests/mac_gpu_clock.py --compare 15 "$CONTROL" "$CANDIDATE"
```

Separate captures match without reuse, closest active MHz first, within
1% at the same thermal state and at most five percentage points apart
in GPU OFF residency. In four matched seconds at 583.32 vs 582.13 MHz,
mean fell from 9.547 to 9.265 ms but P99 rose from 10.913 to 11.477 ms.
Unrolling the world light loop yielded just one matched second and no
gain. Moving history color sampling ahead of the depth check slowed TAA
by a median 2.52% over 228 alternating same-frame pairs. Neither change
was retained.

The verified 15-second interleaved replay yielded 531 complete groups
(1,062 frames per path). Mean isolated span fell from 4.3340 to 4.0816 ms,
median paired change −5.884%, P99 5.7367 to 5.6074 ms. Seven of fourteen
complete intervals averaged under 4 ms with fusion. At 1577.23 MHz the
42 groups averaged 4.2209 vs 3.9709 ms. At 1391.66 MHz the 36 groups
averaged 4.7017 vs 4.4546 ms.

Replayed the three fixed-tick captures above on the same binary with
fusion forced off and with defaults. An initial cross-build spawn
comparison gave only 29.83 dB. The two standalone controls differed by
the same amount, so use the same-build comparison to isolate fusion.

| View | RGB SSIM | PSNR dB | Max channel delta / 255 |
|---|---:|---:|---:|
| Spawn | 0.999981 | 68.17 | 2 |
| Lights | 0.999979 | 67.57 | 1 |
| Moving | 0.999976 | 67.87 | 1 |

Across all verified groups, 515 fused frames and zero standalone frames
finished below 4 ms. As a descriptive breakdown, intervals at or above
1550 MHz contained 474 frames per arm, averaging 4.2207 vs 3.9710 ms
(P99 4.3658 vs 4.1270 ms). This frequency subset is not an acceptance
criterion. Sensor MHz excludes OFF and cannot identify instantaneous
per-frame clocks.

Independent default runs matched five complete seconds at 1539.98 vs
1540.44 MHz. The separate composite took 4.2178 ms on 817 isolated
frames, P99 4.7467 ms. Fusion took 4.0064 ms on 840 frames, P99 4.2731 ms.
The whole 15-second fused run averaged 4.1006 ms with P99 4.8447 ms
and 1219/2527 frames below 4 ms. A follow-up shader using a constant
sampler and a half-precision scene read lacked matching sensor windows
and was not retained.

With ordinary admission and no command instrumentation, the client
reached 218.76 FPS, frame interval P99 5.549 ms. Motion coverage was
569/600 and fire coverage 23/24, with P99 15.10 and 13.66 ms respectively.
The motion coverage and rate and latency gates still fail.

A second 15-second default serialized run after an idle interval had
478–1223 MHz across 13 full sensor intervals. PWR_ZONE residency was
82.54–99.96%. No matching control intervals were available. All 1809
isolated spans exceeded 4 ms (mean 6.4859 ms, P99 13.0168 ms). Sustained
sub-4 ms rendering remains open alongside criterion 4.

### Metal thermal controller and silent replay

The M4 Max lab sensor now records FAST_DIE from PWRCTRL, SLOWCLTM and
the numbered zones from PZRSDNCY, and time in the 100% GPU_PPM target
bucket. Missing channels produce blank cells. Each percentage uses its
own channel's tick total. The channels overlap and must not be summed.
GPU_PPM reports a target, not actual watts or a promise of maximum clocks.

An exploratory 60-second AC run with the previous audio configuration
recorded 9,021 isolated submissions averaging 4.6178 ms. The first five
complete sensor intervals averaged 1535 MHz and 3.950 ms with neither
FAST_DIE nor SLOWCLTM active. During intervals 41–45, FAST_DIE averaged
99.7%, clocks averaged 1321 MHz and spans averaged 5.077 ms. The highest
sampled PMU tdie reading rose from a mean of 60.4 to 74.0 °C between
these groups. GPU_PPM reported the full target throughout. Separate
intervals showed SLOWCLTM. These state transitions implicate thermal
management without identifying the limiting physical sensor or a fixed
temperature threshold. Some misses preceded both states.

The private macOS harness now starts with s_initsound 0 and sets s_volume
and s_musicVolume to zero before map load. Verify "Sound disabled." in
client.log. These runs exclude audio device work. Keep them separate from
previous audio-enabled comparisons. Run the serial commands above with
--seconds 60 and pass the same duration to mac_gpu_clock.py. Only the
private renderer harness sets this policy.

| Silent 3600×2338 run | Complete windows | Mean MHz | SLOWCLTM majority | Isolated frames | Mean / P99 ms | Under 4 ms |
|---|---:|---:|---:|---:|---:|---:|
| Automatic 60 s | 58 | 1124 | 49 | 8031 | 5.5806 / 9.3162 | 10 |
| High Power 30 s | 28 | 1172 | 27 | 4128 | 5.0729 / 7.6936 | 3 |

The first 30 seconds of Automatic averaged 5.1806 ms. The runs began in
different thermal conditions and host load varied. Do not attribute the
difference to the power mode. Both recorded the full GPU_PPM target
throughout and both missed the deadline. High Power was temporary and
AC and battery modes were verified back at Automatic. No host power
settings are changed by the renderer or test harness.

Two fullscreen shader trials lost focus. A separate 2560×1440 window
compared reading RG16F motion at storage precision, declaring the 64-thread
resolve limit and fetching the detail taps earlier. Across 269 same-input
pairs after warmup the candidate was 1.30% slower at the median. Both
execution orders regressed. Discarded the shader experiment. The sustained
4 ms GPU target remains open.

### Metal point lighting and TAA motion selection

Silent fullscreen arena1, 3600×2338, 250 FPS cap, AC, Automatic. These
paired GPU counter experiments measure individual stages. They do not
establish frame time or display coverage. Discard the first eight pairs
and alternate execution order to check for an advantage to running second.

| Stage | Comparison | Pairs | Median time saved | Repeat pairs | Repeat saving |
| --- | --- | ---: | ---: | ---: | ---: |
| World fragment | Original vs point-only specialization | 119 | 4.99% | 99 | 4.75% |
| Temporal resolve | Sequential vs parallel motion reads | 238 | 1.98% | 230 | 2.30% |

For the world comparison, sample consecutive frames at sequence offsets
0 and 1 modulo 32, alternating which uses the specialization each block.
Reject incomplete pairs and callbacks more than 30 ms apart. The test
specialized only clear lightmapped draws with zero type in every packed
light endpoint. The production pipeline keeps the ordinary clear variant
for mixed lights and as fallback. Shadow indices and PCF are unchanged.

For TAA, dispatch both kernels against the same inputs and history every
17th frame. Both orders improved in both runs. Fetch validity and velocity
at the clamped depth winner together. Invalid vectors still fall back to
the center. Keep FP32 reductions and the full reconstruction filter.

Two captures per build in reverse run order used fixed 8 ms steps, pinned
shader time, four test lights and fixed exposure. Light and moving views
were byte-identical across all four captures. Spawn varied even between
control repeats (72.93 dB PSNR). Across builds the two spawn comparisons
gave 83.28 and 71.96 dB PSNR, SSIM 0.999999 and 0.999986.

The 60 s serialized diagnostic measured 9,478 isolated submissions.
Mean GPU time was 4.5520 ms, P99 5.7259 ms and 1,575 were under 4 ms.
The last 15 complete sensor intervals averaged 1334 MHz and 5.0297 ms.
None of their 2,336 submissions met the deadline. Across 36 intervals
with majority SLOWCLTM residency the mean was 4.8208 ms. Four intervals
with neither limiter dominant and classified as none averaged 3.9401 ms
but still reached 4.7615 ms P99. The prior Automatic run above had no
matching sensor windows under the existing clock, idle and thermal
criteria. Its 5.5806 ms mean cannot establish the shader speedup.

A fresh 60 s serialized control also yielded no matched windows. Use
the paired stage results above for relative cost. A separate 60 s run
with normal admission produced 87.11 client FPS and 87.08 unique
presentations/s. Replay movement and press mean/P99 were 30.28/51.24 ms
and 30.65/50.58 ms. All final 15 complete intervals had majority SLOWCLTM
residency and averaged 514 MHz. No submissions were isolated in this run.
The thermal conditions differ too much to infer queue overhead by
subtracting the runs. The 4 ms, 250 FPS and 6 ms targets remain open.
