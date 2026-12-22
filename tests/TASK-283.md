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
