# m-3 client memory and collision ownership

## TASK-281.2 and TASK-281.3

| Data | Lifetime and evidence |
|---|---|
| clientApp_t slots, recovery and generation metadata | Bounded static table in src/engine/client/client.h. Addresses survive disconnects and arena destruction. CL_ClearState resets gameplay state on gamestate. |
| Reliable command rings and ignore flags | App:clientN. CL_InitAppMemory in cl_main.c allocates once on primary init or secondary spawn. CL_ClearConnection clears contents and sequence numbers together on disconnect or slot reuse. Map rotation keeps both. |
| contentManifests | Replaceable Zone receipt. CL_WiredNetReadContentManifests in cl_parse.c stages variable-size data. Free failed candidates and retire the old receipt via CL_ClearContentManifestReceipt. Repeated replacements would accumulate in a bump arena. |
| Transport, files and mount handles | Connection-owned. CL_Disconnect and CL_ReleaseContentScope release external resources. CL_Crowd_Free releases the Zone view before CL_ClearState clears its pointer. |
| residentCgame and vmArena | App owns the VM via &app->memory. VM_Create in qcommon/vm.c gives it an independent arena so failed loads and policy changes can release module bytes separately. Disconnect ends the content trust scope and frees the VM. |
| cgvm, module execution and registrations | Level. CL_ShutdownCGameLevel in cl_cgame.c retires the callable alias once, invokes CG_SHUTDOWN and sweeps commands, files and providers by owner. Final VM callbacks stay registered once. |
| Per-world renderer allocations and BSP references | Level:clientN via CL_RefWorldLevelAlloc. Unload world slots before releasing map-cache references and resetting the arena in CL_ShutdownLevel. |

Ordinary map changes retain the VM, arena and loaded WASM module.
VM_WasmResetInstance destroys the execution environment and instance before
instantiating fresh memory, tables and globals from the module. Native code
reloads the DLL within the VM. Static reset there depends on the platform
actually unloading the library. The native check exercises reloading and
movement, without inspecting all native static variables.

Build the client, native gamecl_base, renderer libraries and matching
packages. Provide an arm64 wamrc compatible with the vendored WAMR core
(AOT binary version 6). A stock 2.4.3 compiler emitting version 5 failed
to load, so the local run used the vendored core with a compatible CLI.
The analyzer rejects interpreter fallback in AOT or native mode.

```sh
(cd build && WIRED_TEST_COLLISION=1 python3 ../tests/mac_probe_build.py)
export WIRED_CONTENT_ROOT="$HOME/wired/q3now-preview" WIRED_BUILD_ROOT="$PWD/build"
export WIRED_CGAME_AOT="$PWD/build/task280/gamecl.aot"
wamrc --bounds-checks=1 -o "$WIRED_CGAME_AOT" build/base/vm/gamecl.wasm
for mode in 0 1 2; do
  WIRED_CGAME_MODE="$mode" tests/client-app-memory-check.sh build/task280/wired-probe.arm64 || exit 1
done
```

Hidden Metal on macOS arm64, 1280×720, December 22, 2026. Each mode ran
arena7 → arena17 → arena1, then disconnected and started a new connection
on arena1. All four samples used 131328 App bytes and three hooks per VM.
The VM and arena stayed fixed across the two map changes. Native loaded
four times. Both WASM modes loaded once per connection. All four initial
32 MiB images matched within each mode (interpreter 50d8c5eb, AOT 310bf40c).
Only automated test_cgameMemory runs scan the image. Replay with the same
WIRED_CGAME_MODE and --analyze on a retained qconsole.jsonl.

## TASK-281.4 collision ownership

Each connection has one gameplay CM in its Level arena. The server keeps
its own world and allocates its collision arrays in Level:server. VM calls select the executing slot even if another client
has focus. Renderer imports select the calling cgame or the focused app
outside a VM call. Synchronous bindings save and restore the previous
thread-local world. Worker threads default to the server. Any future
client prediction job must bind its owner and finish before Level reset.
World state includes portals, temporary hulls, Q1 data and patch pointers.
Thread-local visit arrays grow to the largest trace and use a new epoch
for each query. Secondary loads do not publish host audio profile cvars.

At each of the four checkpoints the test loaded a different BSP in slot 1,
alternated 64 box/capsule ground and movement samples per slot, then
released slot 1 and checked slot 0 and the server again. Trace, contents,
area and cluster signatures agreed across modes and slot reuse.

| Map | Signature |
|---|---|
| arena7 | 98b02cbe |
| arena17 | d54f87a6 |
| arena1 | 08ebb756 |

Native additionally used Pmove from the loaded DLL with two test VM
dispatch records, routed through the actual cgame collision traps. All
20,480 predicted states matched direct CM references (16 starts × 160
ticks × 2 slots × 4 checkpoints). The paths diverged between maps at
1064, 1064, 878 and 878 ticks. This covers static world movement.
A separate live headless client joined arena1 and reached its first
snapshot. The two-map fixture does not simulate two networked cgames,
moving entities or concurrent worker execution.

### Registration and VM ownership

Rebuild client and renderer modules together for REF_API_VERSION 39.
The RegistrationAlloc import returns zeroed, 64-byte aligned storage from
on-demand 8 MiB chunks, with larger chunks for oversized requests. Shared
models, shaders, Vulkan image records and legacy renderer allocations live
until the last resident world leaves or the renderer shuts down. Release
these chunks after the renderer shutdown callback. Per-world BSP data
continues to use WorldLevelAlloc. Vulkan clears cached bindless image
pointers for every command buffer after waiting for the device in
R_DeleteTextures. Retaining them caused a crash on reconnect.

VM debug symbols use the owning VM arena. Debug compilation covers the
loader, which is currently inactive at runtime. The permanent hunk API,
marks and Hunk_ClearLevel have been removed. File and upload scratch
allocations still require paired frees. The permanent counters in meminfo
stay zero for compatibility.

### Hidden graphics and rotation checks

With the instrumented build and environment above, run each scenario from
the repository root. Each process gets a private game home. The runner
prints the retained roots for replay with `--replay ROOT [ROOT]`.

```sh
python3 tests/client-isolation-check.py same-map --client build/task280/wired-probe.arm64
python3 tests/client-isolation-check.py pair --client build/task280/wired-probe.arm64
python3 tests/client-isolation-check.py rotation --client build/task280/wired-probe.arm64
```

The paired runs use distinct native Metal processes, local listen servers
and ports. Each captures an in-game frame. A single bot per server provides
a moving solid. The live trace check verifies the executing VM's CM binding
and repeats transformed box traces against the explicit owner. Count only
overlapping intervals up to 500 ms between samples in which the living
player and the bot both moved. A visibility gap cannot satisfy the gate.

A separate deterministic test in each native process interleaves two VM
dispatch records against different BSPs. It compares full player states
with direct collision queries for 5,120 static and 5,120 moving steps.
Both slots must register non-penetrating contacts with a translating box.
This checks shared-process state without requiring two graphics windows
inside a single engine instance.

The original AOT baseline below used regular level clearing. It compared
each map to its first visit and tracked allocator usage only.

On December 22, 2026 three hidden arm64 Metal processes ran concurrently.
Two arena1 clients recorded at least 1,057 and 1,185 changed bot origins
and 7.355 s of overlapping motion. Comparing the latter with arena7
(353 or more changes) yielded 3.387 s. All three Pmove checks matched
their direct references, including 15,360 moving steps. Each process
captured a different 2560×1440 PNG. A trial with no overlapping movement
failed as intended. Arena17 produced no navigation polygons and was
retained only in the rotation and deterministic collision checks.

The AOT run passed 101 gameplay loads (initial arena7 plus 100 changes,
ending on arena17) with one module load and identical cold memory checksums.
Client App usage remained 131,328 bytes and gamecl used 812 KiB. Server App
usage remained 7,168 KiB and gamesv used 939 KiB. Every return to the same
map matched its original low and high permanent allocation totals.

| Map | Visits | Client Level KiB | Total hunk bytes |
|---|---:|---:|---:|
| arena7 | 34 | 2002 | 2051840 |
| arena17 | 34 | 312 | 314496 |
| arena1 | 33 | 833 | 852160 |

### Hunk reset disabled before server migration, December 22, 2026

The historical probe skipped resets and counted aligned permanent server
CM allocations. The current probe below only observes level retirement.

**Failed memory stability.** The hidden Metal process completed 100
transitions and shut down cleanly. All 101 loads matched the enabled run's
collision signatures and VM checksum. Both hunk banks had zero outstanding
temporary bytes at all 101 bypasses. Client App stayed at 131,328 bytes
and gamecl at 812 KiB. Every one of the 98 map revisits showed permanent
growth. Each arena7 → arena17 → arena1 cycle added 3,218,496 bytes.

At the final arena17 sample, permanent usage was 108,576,704 bytes
versus 314,496 with clearing enabled. All 101 samples matched the
cumulative server CM allocation counter exactly.

### Server CM lifetime and teardown

SV_Startup registers a 64-byte-aligned Level:server allocator. CM_WorldAlloc
zeroes the selected world's storage, including patches and triangle soups.
Empty arrays get a valid address for submodel offsets. Level:clientN retains
its own allocator. Q1 conversion keeps its explicit Zone frees and temporary
BSP work still uses paired scratch allocations.

On rotation, join navigation, stop game and client level users, release
CM references and clear box and debug pointers before Level_Reset. On full shutdown,
select the server even if a client error interrupted a scoped binding,
stop navigation and VMs, clear CM and detach its allocator before
AppMemory_Destroy. The nav teardown contract checks both sequences.

The Debug headless zone check uses arena1 → e1m1 → arena7. Configure with
USE_WASM=ON when the development build supplies a loose gamesv.wasm.
The harness copies that module into its scratch home alongside the archives.

### Hunk reset disabled after server migration, December 22, 2026

Two hidden arm64 Metal/AOT runs each completed 100 changes and clean
shutdown. The first isolated the allocator change. The final build also
handles empty BSP arrays and selects the host CM on error teardown.
All 101 samples in each run matched the pre-migration collision signatures
and cgame checksum 310bf40c. Both permanent banks stayed at zero and all
101 skipped resets had zero outstanding temporary bytes. All 98 revisits
matched the first sample for their map. Final build measurements follow.

| Map | Visits | Aligned server CM bytes per load | Level:server KiB | Level:client0 KiB |
|---|---:|---:|---:|---:|
| arena7 | 34 | 2052096 | 2351 | 2002 |
| arena17 | 34 | 315712 | 655 | 313 |
| arena1 | 33 | 852160 | 1179 | 833 |

The final probe counted 108,626,752 aligned bytes across all loads.
The peak sampled server Level usage was 2,351 KiB. App:server stayed
at 7,168 KiB, gamesv at 939 KiB, App:client0 at 131,328 bytes and
gamecl at 812 KiB. These are allocator samples, not process RSS.
The Debug zone check passed both transitions and shutdown. Eight contract
tests passed. Reversing either teardown order in a scratch source tree
failed the policy check. The previous growing run failed replay as expected.

### After removal, December 22, 2026

Build the probe with WIRED_TEST_COLLISION=1 and WIRED_TEST_LEVEL_RETIREMENT=1.
The previous WIRED_TEST_NO_LEVEL_CLEAR and --no-level-clear spellings remain
available for existing scripts. Neither changes engine memory management.

```sh
(cd build && WIRED_TEST_COLLISION=1 WIRED_TEST_LEVEL_RETIREMENT=1 python3 ../tests/mac_probe_build.py)
python3 tests/client-isolation-check.py rotation --check-retirement --client build/task280/wired-probe.arm64
```

Set WIRED_RENDERER=vulkan to repeat the default Metal check on Vulkan.
Both hidden arm64 AOT runs completed 100 changes and clean shutdown.
All 101 retirements per run had zero outstanding temporary bytes. The
101 collision probes and 101 VM records matched the previous server
migration run exactly after excluding process-specific pointer addresses.
Each process loaded one AOT module. All 98 revisits matched the first
sample for the map, including registration chunk count and used KiB.

| Map | Metal client Level KiB | Vulkan client Level KiB | Vulkan registration KiB |
|---|---:|---:|---:|
| arena7 | 2002 | 7686 | 4678 |
| arena17 | 313 | 2386 | 2402 |
| arena1 | 833 | 3769 | 4415 |

Vulkan used one registration chunk and Metal used none. These numbers
exclude backend-private allocations. Server Level usage matched the
previous table. Native Vulkan passed 20,480 prediction steps. Metal and
Vulkan passed the AOT reconnect check. Debug headless passed arena1 →
e1m1 → arena7. All 21 selected contract tests passed. The rebuilt native
executables and renderer libraries contained no permanent hunk symbols.

WebGPU passed the five-frame browser lifecycle probe. The broader browser
probe failed the exposure check (64 vs 13), reproduced on a separately
built 21dd314f4. Modern OpenGL could not create its requested context on
this Mac. Both legacy variants rejected image type 78 in gfx/misc/sun.tga
before map load. Repeat the rotation test on supported OpenGL and WebGPU
hosts. Remote reconnect stress, failed loads, game switches and sanitizer
coverage remain open.

## TASK-281.5–10 · Local viewer prototype, December 22, 2026

A mod is an application package. Launches have separate mutable state even
when they load the same package. The current prototype exercises two WASM
instances in one integrated session. It supports one additional drawing
peer. The host still owns the local server, shared HUD and map lifetime.
Closing the peer keeps the host alive. Changing the host level retires the
viewer. Native DLLs with shared module globals cannot start a second view.

### Controls and compositor contract

In an active local game with a free slot use `spawn_view_client` for a
second player or `view_demo name` for a recording in the current profile.
Use `close_view_client` to release the peer. `focus_view_client 0` and
`focus_view_client 1` select the input owner. `cl_soundSource focus` follows
input by default. A numeric slot pins the listener while that slot is live.
The test runs without an audio device and checks selection only.

The existing `world_main.wui` declaration with `type viewport` and
`id "main_scene_full"` defines the desktop bounds. The compositor resolves
the additional provider by slot suffix and verifies VM ownership. Mod code
cannot choose a sibling VM by supplying a window title. Split mode is the
default. `view_window 1` enters the two-surface prototype. Click a surface
to raise and focus it, drag the title bar to move it or the bottom right
corner to resize it. `view_window 2` makes the viewer modal.
`view_window 0` returns to split mode. Menus and the console take precedence.
The game mode owns pause policy. No automatic pause occurs on focus change.

The proposed general .wui surface declaration carries provider ID, title,
initial normalized rectangle, modal parent and input region. Wired owns
z-order and pointer capture. Publish complete layouts at frame boundaries,
retire referenced worlds after EndFrame and redraw live surfaces on every
frame. Persistent per-window textures, dirty regions and independent frame
callbacks remain future work. The prototype draws directly into viewport
rectangles and uses one shared HUD.

### Reproduction

Run on an arm64 macOS build with installed content and a matching AOT
module. Use the existing png2raw tool. The test fixture links a private
interpreter module with a trap in a reserved viewport call. No installed
content changes.

```sh
ninja -C build wired.arm64 wired_metal_arm64.dylib wired_vulkan_arm64.dylib gamecl_wasm
(cd build && python3 ../tests/client-view-trap.py &&
 WIRED_TEST_VIEWS=1 WIRED_TEST_CLIENT_ONLY=1 WIRED_TEST_OUT=views python3 ../tests/mac_probe_build.py)
export WIRED_BUILD_ROOT="$PWD/build" WIRED_CONTENT_ROOT="$HOME/wired/q3now-preview"
export WIRED_CGAME_AOT="$PWD/build/phase1/gamecl.aot"
for api in vulkan metal; do
  for check in instances views views-drop views-leave views-trap views-demo; do
    mode=2
    if [ "$check" = views-trap ]; then mode=1; fi
    WIRED_RENDERER="$api" WIRED_CGAME_MODE="$mode" tests/client-app-memory-check.sh build/views/wired-probe.arm64 "$check" || exit 1
  done
done
```

The ten hidden runs passed. The checker reads both halves away from the
HUD, verifies distinct VM, module and arena addresses, observes scope and
arena retirement and rejects crash logs even when the process exits with
success. The live cases inject forward movement, mouse and joystick events.
The fault cases inject TERM_CLIENT_DROP, TERM_CLIENT_LEAVE or an actual
WASM unreachable instruction. A viewer failure during composition defers
disconnect until EndFrame. Previously Vulkan could retain a pointer into a
released Level and crash on host shutdown. A dismissible viewer notice
allows the host to continue. This is a local disconnect-path test, not a
network outage or an OS process boundary.

### Short hidden measurements

Requested 1280×720, captured 2560×1440. Median client frame interval in ms,
using up to 60 samples per interval after ten warm-up frames. Solo includes
intervals before opening and after closing. Demo samples include map and
layout changes. These are diagnostic wall times with logging enabled and
an unfocused window. They do not measure GPU time or presentation latency.

| Renderer | arena1 solo (48) | arena1 pair (60) | demo solo (99) | arena1 + arena7 demo (60) |
| --- | ---: | ---: | ---: | ---: |
| Metal | 8.150 | 34.402 | 8.068 | 66.121 |
| Vulkan | 7.953 | 8.342 | 8.222 | 8.212 |

Each AOT instance reported 32 MiB linear memory, 812 KiB gamecl arena use
and 131,328 App bytes. Level usage for arena1 and arena7 was 833 and 2,002
KiB on Metal, 3,771 and 7,689 KiB on Vulkan. These are allocator counters,
not total resident memory. The second instance released 96 scoped cvars.
24 associated CTest contracts passed. Metal encodes the first view into the
scene color attachment before the final view and is well over budget.
Profile world resource churn and duplicate encoding before expanding N.
Vulkan uses regular geometry submission while multiple worlds are resident.
Per-stage offsets are saved per world for restoration. Restoring them alone
did not prevent a dark host scene with concurrent static VBO batches.

### Isolation decisions and remaining implementation

TASK-281.8.1 assigns instance generations, lazy independent Lua states,
private preference and command namespaces and connection-local mod cvars.
TASK-281.8.2 covers cgame mounts, pure rules and private writes.
For future derived GPU resources, resolve permissions
before reusing an immutable cache entry keyed by verified content, format,
version and options. Keep data alive through the last reader and GPU fence.
TASK-281.8.3 prepares and validates an operator mod switch in a new context
before replacing the target instance. Preserve the prior context on failure.

Peer cgame file handles check owner, scope and profile. Secondary writes
use private storage. Host console injection remains blocked.
Legacy system Lua and the integrated server retain process scope.
The local view command below switches the peer's cgame root. OpenGL
and WebGPU multi-view output has not been validated.


### TASK-281.8.1 · Application identity and private services

Each client slot gets a new generation on creation. Keep a
`wired_app_token(app, qfalse)` for application work or use `qtrue` to bind
work to the current connection too. On the client thread, dispatch with
`wired_app_call`. A disconnected session or recycled slot rejects its old
token before Lua lookup. The application token survives reconnect.

The first `app_eval` creates a Lua state for the focused application.
The following console commands exercise its private globals and command table.

```cfg
app_eval "label='host' preferences.color=11 commands.read=function(arg) return label..':'..preferences.color..arg end"
app_call read first
```

Focus the other instance and register the same names with different values.
The first instance still returns `host:11first` when focused again. Bot,
RCON and existing system UI scripts keep their original VM. Application
scripts have a limited library set and an instruction hook. This is logical
state isolation within a trusted process.

Cgame commands belong to their registering VM. Eligible archived cgame
preferences live until application teardown. Connection variables retire
on disconnect. The integrated client keeps its public config names and
peers use private in-memory keys. The private write area below covers cgame file calls.

The hidden `instances` scenario in `tests/client-app-memory-check.sh` uses
the instrumented client from `tests/mac_probe_build.py` with WIRED_TEST_VIEWS=1.
Metal and Vulkan passed all five checkpoints on macOS with two arena1
instances. The same Lua command returned `host:11first`, `peer:22second`
and `host:11final`. The probe checked separate cg_zoomfov values, command
removal, Lua error and instruction-limit recovery, slot reuse and reconnect.
Both backends also passed views, views-trap, views-leave, views-drop and
views-demo. See TASK-281.10.1 below for Metal multi-view measurements.


### TASK-281.8.2 · Per-application VFS

The engine binds each client mount to its slot and host-generated profile.
The cgame syscall derives these from the executing VM. A different slot,
profile or connection cannot use an open handle. Replacing a pure policy
preserves the binding. An open file pins its mount until closed.

The host retains legacy engine lookups. Secondary mounts do not publish
their aliases or files to the host. Scoped reads and length probes search
only the bound mount. A private alias catalog stores paths and its content
generation. Every hit rechecks the selected package's role and pure rules.
Changing layers, receipts or pure policy invalidates cached mappings.
Archive metadata can be reused while cursors stay private. A changed
archive still in use is skipped on a new mount.

Cgame writes go under `<fs_homepath>/.wired-apps/<random profile>/`.
The profile survives reconnect within the instance. A new launch receives
a new directory. These files stay on disk. Private writes do not become
shared assets and pure rules can prevent reading loose overrides. This
does not migrate engine config, downloads, asynchronous renderer jobs or
server module loading to independent mod roots. See TASK-281.8.3 for
client module replacement. This boundary assumes a trusted local filesystem.

The hidden `instances` fixture first mounts synthetic PK3 mods A and B
over one common package before connecting to the arena. It checks separate
identities for a colliding path, private aliases, an invisible sibling-only
file, mixed owner rejection, private save round trips, invalid paths and
a busy unmount. After warming both scopes it denies packages and loose
files in B and unmounts B. A must finish its already-open read and resolve
the same identity again. The two live arena clients then run the five
application checks above. For archive ordering, SW3Z, package roles and
independent cursors run `tests/smoke-fs-alias.sh build/wired-headless.arm64`.

Validation on macOS arm64 passed all six hidden cases per backend on
Metal and Vulkan, the headless alias smoke test and 70 distinct CTests.
The full browser WebAssembly build and module contract passed. Browser
multi-view and Windows runtime behavior remain untested. One Vulkan demo
run was interrupted by a harness edit and passed on a clean rerun.

## TASK-281.8.3 — local view mod handoff

Run `app_game 1 mymod` on a non-pure listen server with an active
`spawn_view_client` peer in slot 1. The directory must contain
`vm/gamecl.wasm` or a trusted, policy-compatible `vm/gamecl.aot`.
The command captures the app and connection generation. The next client
frame prepares the new VM in a second slot with a private mount, profile
and cvar scopes. The original VM stays callable until initialization
queries the ABI, requests the current map and returns without a trap.
Open scope handles prevent the switch. Viewport publication waits for
success. The old VM's owner callbacks retire its commands and providers.
The peer retains its connection, reliable command history, BSP and CM.
Successful publication invalidates the old app token and resets the peer's
Lua state and preferences. A failed attempt keeps the old token valid.

This path supports compatible local client mods sharing the existing map,
renderer definitions and server protocol. It excludes slot zero, demo
playback, native DLL replacement and pure sessions. Treat local packages as
trusted. This transaction does not roll back arbitrary renderer cache fills
or sandbox arbitrary mod code. The operator command `game_restart` refuses
a process restart while another app is open.

Rebuild the trap fixture and hidden probe using the commands above.
With the same build, content and AOT environment variables, run

```sh
for api in vulkan metal; do
  WIRED_RENDERER="$api" WIRED_CGAME_MODE=2 tests/client-app-memory-check.sh build/views/wired-probe.arm64 mods || exit 1
done
```

The arena1 host runs alongside a peer alternating between an AOT package
and an instrumented interpreter package. Each of the 50 interpreter
instances must enter its viewport. The test checks 103 checkpoints
(initial state, 100 replacements, malformed AOT and a trap after CG_Init).
It compares host VM, BSP, CM and connection identities, peer world and
transport identities, peer VM replacement and stale token behavior.
The peer app arena must stay constant. After ten checkpoints the process
RSS range must stay within 64 MiB. This is a regression threshold for
the hidden macOS fixture, not a bound on individual module allocations.

| macOS arm64 backend | Successful switches | Rejected candidates | Peer arena bytes | Process RSS range after warmup |
|---|---:|---:|---:|---:|
| Metal | 100 | 2 | 131,328 | 9.91 MiB |
| Vulkan | 100 | 2 | 131,328 | 6.53 MiB |

An earlier Vulkan run alternated two AOT packages 1,000 times. RSS
spanned 12.73 MiB after warmup. That run preceded the mixed WASM test
and removal of temporary App and Level arenas from staging.

### TASK-281.10.1 · Switching worlds on Metal

On macOS arm64 the hidden 1280×720 client alternated two independent worlds.
Publishing a new runtime generation rehashed the same RGBA bytes on every
switch. The shared submission layer now retains one previous factor set
and digest per material record. An exact factor match and an unchanged
snapshot generation permit reuse. Any intervening raster or image change
forces a fresh digest. Ownership, GPU resources and draw settings stay
unchanged. Rotating through more worlds can still miss this cache.

Median client frame intervals in ms, pooled across two runs per version
with the second comparison in reverse order. These are background
measurements. They do not measure display cadence or input latency.

| Scenario | Views | Samples per version | Baseline | Optimized |
|---|---:|---:|---:|---:|
| views | 1 | 96 | 8.4015 | 8.2785 |
| views | 2 × arena1 | 120 | 33.7165 | 8.3915 |
| views-demo | 1 | 198 | 8.3995 | 8.0430 |
| views-demo | arena1 + arena7 | 120 | 63.3725 | 8.4695 |

The reverse comparison used temporary probes. Each cell gives baseline
and optimized medians in ms. CPU measures thread time between BeginFrame
and EndFrame. Selection, material publication and submission use elapsed
time. Queue sums commit-to-GPU-start intervals across command buffers,
which can overlap. GPU measures the union of GPUStartTime to GPUEndTime
intervals per frame. Columns overlap and cannot be added.

| Scenario | Views | CPU | Selection | Catalog and factors | SubmitScene | Queue | GPU |
|---|---:|---:|---:|---:|---:|---:|---:|
| views | 1 | 1.929 → 1.786 | <0.001 both | 0.254 → 0.217 | 0.137 → 0.153 | 0.485 → 0.190 | 5.086 → 5.653 |
| views | 2 | 33.328 → 4.821 | <0.001 both | 28.895 → 0.427 | 2.901 → 2.913 | 1.631 → 0.466 | 7.928 → 5.056 |
| views-demo | 1 | 1.273 → 1.256 | <0.001 both | 0.287 → 0.270 | 0.065 → 0.065 | 0.493 → 0.463 | 3.220 → 4.030 |
| views-demo | 2 | 63.314 → 5.349 | <0.001 both | 58.414 → 0.561 | 3.749 → 3.684 | 1.594 → 0.455 | 6.720 → 4.811 |

Single-view GPU time rose in this pair and the single-view demo interval
went from 8.454 to 8.662 ms. The pooled single-view frame medians improved.
The repeatable gain came from CPU material publication. A separate Metal
catalog cache alone still took 33.77 and 60.77 ms for two views and was removed.

A separate instrumented run recomputed full digests on hits and verified
at least 57,000 matches across the two scenarios with no discrepancy.
The captures used different simulation times and differed in brightness,
so the RGB checks establish visible content in both views, not pixel parity.
After removing instrumentation, the hidden client-app-memory-check.sh
matrix passed with WIRED_TEST_VIEWS=1 probe builds on both backends.
Use AOT for all cases except the WASM trap. Each median below covers
60 two-view frames in ms.

| Backend | views | views-demo | views-drop | views-trap | views-leave |
|---|---:|---:|---:|---:|---:|
| Metal | 8.128 | 8.558 | 8.151 | 8.315 | 8.0735 |
| Vulkan | 8.3995 | 8.190 | 8.3845 | 8.3275 | 8.304 |
