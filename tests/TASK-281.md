# m-3 client memory and collision ownership

## TASK-281.2 and TASK-281.3

| Data | Lifetime and evidence |
|---|---|
| clientApp_t slots, recovery and generation metadata | Bounded static table in code/client/client.h. Addresses survive disconnects and arena destruction. CL_ClearState resets gameplay state on gamestate. |
| Reliable command rings and ignore flags | App:clientN. CL_InitAppMemory in cl_main.c allocates once on primary init or secondary spawn. CL_ClearConnection clears contents and sequence numbers together on disconnect or slot reuse. Map rotation keeps both. |
| contentManifests | Replaceable Zone receipt. CL_WiredNetReadContentManifests in cl_parse.c stages variable-size data. Free failed candidates and retire the old receipt via CL_ClearContentManifestReceipt. Repeated replacements would accumulate in a bump arena. |
| Transport, files and mount handles | Connection-owned. CL_Disconnect and CL_ReleaseContentScope release external resources. CL_Crowd_Free releases the Zone view before CL_ClearState clears its pointer. |
| residentCgame and vmArena | App owns the VM via &app->memory. VM_Create in qcommon/vm.c gives it an independent arena so failed loads and policy changes can release module bytes separately. Disconnect ends the content trust scope and frees the VM. |
| cgvm, module execution and registrations | Level. CL_ShutdownCGameLevel in cl_cgame.c retires the callable alias once, invokes CG_SHUTDOWN and sweeps commands, files and providers by owner. Final VM callbacks stay registered once. |
| Renderer allocations and BSP references | Level:clientN via CL_RefWorldLevelAlloc. Unload world slots before releasing map-cache references and resetting the arena in CL_ShutdownLevel. |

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

### Hunk_Alloc inventory

Code-relative lines include conditional builds and both deprecated renderer
trees. Exclude comments, declarations, definitions and temp blocks.
CL_InitRef wires the renderer import and its debug variant. Registration
arenas must survive until the last referencing world and GPU submission retire.

| File | Lines | Target |
|---|---|---|
| qcommon/vm.c | 408 | VM arena (debug symbols) |
| render/ral/backends/vulkan/renderer/vk_image.c | 948, 1294, 1736, 3215, 3223, 3282, 3300, 3303 | Client renderer registration |
| render/ral/backends/vulkan/renderer/vk_model_iqm.c | 865 | Client renderer registration |
| render/ral/backends/vulkan/renderer/vk_shader.c | 2951, 2967, 2973, 5015, 5070 | Client renderer registration |
| render/renderer/tr_model.c | 242, 416, 672 | Client renderer registration |
| renderer/tr_curve.c | 288, 291, 294 | Client world Level |
| renderer/tr_image.c | 777, 1695, 1705, 1764, 1782, 1785 | Client renderer registration |
| renderer/tr_init.c | 1941 | Renderer device and registration |
| renderer/tr_map.c | 381, 472, 509, 548, 605, 675, 868, 921, 1628, 1631, 1634, 1679, 1777, 1857, 1969, 2001, 2033, 2079, 2230, 2259, 2423, 2467 | Client world Level |
| renderer/tr_model.c | 246, 417, 673 | Client renderer registration |
| renderer/tr_model_iqm.c | 646 | Client renderer registration |
| renderer/tr_shader.c | 2546, 2562, 2568, 3756, 3811 | Client renderer registration |
| renderer/tr_vbo.c | 871, 875, 890, 895, 899 | Client world Level |
| renderer2/tr_curve.c | 374, 377, 381, 385 | Client world Level |
| renderer2/tr_fbo.c | 89 | Renderer device and registration |
| renderer2/tr_image.c | 2097, 3099, 3109, 3168, 3186, 3189 | Client renderer registration |
| renderer2/tr_init.c | 1549 | Renderer device and registration |
| renderer2/tr_map.c | 286, 289, 600, 739, 742, 919, 922, 1690, 1695, 1700, 1705, 1744, 1748, 1749, 1750, 1779, 1782, 1785, 1788, 1857, 1927, 1997, 2026, 2055, 2102, 2233, 2260, 2286, 2324, 2535, 2586, 2817, 3060 | Client world Level |
| renderer2/tr_model.c | 254, 432, 454, 470, 485, 495, 549, 569, 581, 613, 692, 901 | Client renderer registration |
| renderer2/tr_model_iqm.c | 644, 1040 | Client renderer registration |
| renderer2/tr_shader.c | 2872, 2894, 2900, 3993, 4048 | Client renderer registration |
| renderer2/tr_vbo.c | 117, 184 | Renderer device and registration |

### Exit criteria for Hunk_ClearLevel

1. Move remaining VM symbols and renderer registrations. Preserve zero initialization
   and alignment. Require zero permanent callers including callbacks and debug
   builds. Remove imports and ensure every enabled backend links.
2. Require zero outstanding temp blocks on both banks at reset. Replace the
   startup reset in common.c with explicit initialization preserving statistics
   and mark semantics.
3. Alternate traces, point contents and portal queries on two different BSPs.
   Require identical hit fractions, normals, visibility and contents against
   isolated runs, including while switching maps and reusing a sibling slot.
4. Run 100 rotations and reconnects with clearing disabled on local and remote
   clients, headless server and four renderers. Require zero permanent hunk
   growth, stable warmed App and VM usage, zero stale handles or sanitizer
   findings. Include failed loads and game switches. Only then remove the
   calls in SV_SpawnServer and CL_ClearMemory and retire the symbol.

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

The AOT rotation scenario keeps the regular level clear enabled. Compare
each map's permanent hunk usage and arena usage to its first visit. This
does not cover the future clearing-disabled gate or total process RSS.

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

The test-only build keeps hunk initialization, skips subsequent
Hunk_ClearLevel resets and counts aligned permanent server CM allocations.
Normal engine builds are unchanged. Use the same AOT file and environment
as the enabled run above. Rebuild without WIRED_TEST_NO_LEVEL_CLEAR for
the regular probe afterwards.

```sh
(cd build && WIRED_TEST_COLLISION=1 WIRED_TEST_NO_LEVEL_CLEAR=1 python3 ../tests/mac_probe_build.py)
python3 tests/client-isolation-check.py rotation --no-level-clear --client build/task280/wired-probe.arm64
```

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
CM references and clear box and debug pointers before Level_Reset. The
legacy hunk clear follows the reset in regular builds. On full shutdown,
select the server even if a client error interrupted a scoped binding,
stop navigation and VMs, clear CM and detach its allocator before
AppMemory_Destroy. The nav teardown contract checks both sequences.

The Debug headless zone check uses arena1 → e1m1 → arena7. Configure with
USE_WASM=ON when the development build supplies a loose gamesv.wasm.
The harness copies that module into its scratch home alongside the archives.
Keep regular hunk clearing enabled until the remaining exit criteria hold.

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
This covers a local listen server. Remote reconnects and the other
renderers remain separate gates for removal of Hunk_ClearLevel.
