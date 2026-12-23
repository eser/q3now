# ADR-001 · Peer applications on Wired

**Accepted 2026-12-22** · TASK-283 · [Implementation evidence](../../tests/TASK-283.md)

## Context

Wired originally booted a Quake-compatible client in slot zero. The global
`base` search path supplied its defaults, fonts and menus. Other slots
could already own independent VM and level state. An early canvas prototype
used one such slot but shipped in q3now's shared archive, captured input
globally and painted after the compositor. Packaging, lifetime and focus
therefore described three different notions of an application.

## Decision

Wired hosts peer applications in one process. A game is an application.
A mod extends a particular application under its own compatibility rules.
Wired starts in the shell with no running applications when `cl_startApp`
is unset or empty, even if a game package is installed. A distribution
can select q3now explicitly with `+set cl_startApp q3now`. The shell can
launch it later with `app_open("q3now")`. No slot, filesystem root or service
contract grants it permanent ownership of the process.

| Object | Owner and lifetime |
| --- | --- |
| Application definition | A stable ID and manifest select runtime, entry points and packages. |
| Package | Immutable code or data identified by digest. Readers may share the same verified content until the last reference ends. |
| Instance | Application Manager assigns a generation-checked handle. Each launch owns its VM, App arena, UI state, preferences and scoped mounts. Saves persist by application and user profile. |
| Session | Optional connection, recording or local play session. Reconnect invalidates session callbacks. A level reset retires only that session's mutable level data. |
| World | Share immutable map data by content identity and permissions. Portals, simulation, view history and mutable collision state stay private. |
| Surface | An instance submits output. The compositor owns placement, clipping, input regions, ordering and presentation. Resource retirement waits for the last CPU and GPU reader. |

### Application discovery and instance addressing

A definition can exist with zero instances. The native manager discovers
the mounted game definition and verifies private canvas packages without
executing their entry points. `app_list()` groups the running instances
under each definition. Discovery does not imply that initialization will
succeed. `app_open` accepts a definition ID. Each launch of a Lua canvas
creates a new instance. The shared four-slot pool includes the game
transport cursor and any secondary views, leaving up to three canvases.
Native game-v1 launches also create independent instances. The integrated
client may use the native library. Additional clients use separate WASM
instances because loading the same native library would share its globals.
Each game owns its connection, cgame state, world and viewport. Focus
selects the Lua exports and input destination without moving a connection.
The integrated listen server and local map commands remain process-wide.

The shell uses the same definition list as the console. Arrow keys select
a definition and Enter queues an application launch. Number keys focus
running instances. The VFS has no application directory selector. A server
can still identify connection-scoped content with the protocol key `fs_game`.

WiredNet assigns each outgoing QUIC connection a stable transport slot.
Multiple instances can play on one server over the same UDP socket.
The remote address narrows the candidates. Picoquic checks the destination
connection ID against each client's current IDs, including rotated IDs.
Outbound game traffic uses the instance's connection handle. An address-only
lookup fails if more than one connection matches. Closing an instance
releases its slot while other instances keep their IDs and connections.

On macOS arm64 with the built client, server, q3now packages and game data,
run `python3 tests/game_instances.py metal 0 same` or
`python3 tests/game_instances.py vulkan 1 same` to exercise two players on
one server. Omit `same` to test separate servers and maps.

Each canvas reserves the lowest available save number for its definition.
The first uses the original `apps/<id>/save.txt` path. Additional copies
use `save2.txt`, `save3.txt` and so on. A surviving instance keeps its
file and VM when another copy closes. The compositor orders canvases by
launch generation. Focus changes input ownership without reordering views.

The process-wide launch generation is the numeric instance ID. A slot can
be reused. A generation cannot be reused within that process. The manager
uses the same number for `app_focus(2)`, `app_close(2)` and `wired.instances[2]`.
It accepts an application name only
for a unique running match. The shell has no instance ID. Secondary network
views are internal to the game. See [ADR-002](002-wired-lua-console.md)
for Lua lookup, ownership and cancellation.

### UI and presentation

Engine services remain alive across application changes. The shell owns
launch, focus, system settings, console and window policy. WiredUI supplies
widgets, layout, text and event routing. Each instance owns its menu stack,
HUD, pause policy, theme and dialogs. Server hosting, networking, prediction
and world rendering are optional services. Keep one local server for now.
Headless hosts need no shell or visible surface.

Use one primary surface per visible instance for TASK-283. Leave room for
additional editor surfaces without requiring multiple cgame viewports.
The compositor can draw a single opaque full-screen view directly and use
direct clipped views where possible. Retained surfaces can present the last
completed frame when overlapping or updating at different rates. Avoid a
mandatory offscreen pass. Route input to the focused owner with local
coordinates, respecting capture and shell shortcuts. Visibility, focus,
execution and lifetime change independently. An online session may need
network service while hidden. An offline game may elect to pause.

Prepare candidates privately, validate content and entry contracts, publish
at a frame boundary and retire old owners after readers finish. Failure
before publication leaves the running instance intact. Pass opaque handles
across VM boundaries. Separate budgets and generations provide logical
isolation inside a trusted process. Third-party code requires capability
enforcement and a separate trust decision.

### Optional canvas mesh library

On unified-memory Macs a canvas launch may read one sealed `scene.glb`
from its verified package before retiring the private mount. The instance
owns its vertex and index buffers, depth and colour attachments, queue and
three pictures. A worker renders the background offscreen with Metal before
publishing each picture. The main compositor consumes RGBA in an app slot
above the cinematic range. The independent surface copies the same picture
before adding text and controls. This path incurs a readback and upload.
An absent or unsupported library leaves the original drawing API available.

The standalone browser host embeds a single app script at build time. Lua
5.4 runs inside WebAssembly with a fixed heap and instruction hook. WebGPU
renders the named meshes directly, with an HTML canvas for controls and a
per-app local save. This host is separate from the general web game client,
its console, network sessions and package discovery. It loads the GLB from
the static build directory and does not check a native SW3Z receipt.

The render frontend owns GLB validation, linear ORM decoding and animation
sampling in both hosts. Each canvas has its own pose palette and shadow map.
Both GPU passes skin vertices with the same palette. The single directional
depth pass uses Wired's CSM comparison filter, and the colour pass uses the
IQM lighting equation. A canvas does not register these assets as game
models or change the IQM compiler. The app chooses day or night and can
append a world-space light position and intensity to the eight view values.
The light radius scales with the wake diameter.

A scene can supply a `canvas.bin` art bundle with named PNGs and a display
font. Each record has a 32-byte null-terminated name, little-endian uint32
byte count and payload. The native worker composites onto the resolved RGBA
picture. The browser uses the overlay canvas and crops the projection to
the visible width. Both hosts run WiredFX profile validation, admission and
scheduling per VM. The canvas particle sink integrates short-lived bursts
in screen space without accessing global game renderer state.

See the [mesh subset](../../tools/wired-assets/README.md#canvas-mesh-libraries)
and [external projects](../../tools/wired-project/README.md).

### Native scheduling under TASK-283.12

Each offline Lua instance has a private worker. It reads a snapshot of local
input and builds a bounded list of rectangles and copied labels. The
compositor pins the newest complete list while the worker writes another.
A third buffer allows a newer result to replace an unread picture. The
main thread owns renderer calls, writes the latest save and joins the
worker before closing its VM. Explicit console commands serialize with
the VM. The compositor never waits for Lua execution.

All canvases advance while one canvas has focus. Moving focus between
canvases preserves pending input and deadlines. Focus moving to the game
or shell stops new simulation steps after any in-flight step.
Resuming resets the monotonic deadline. The target is 60 Hz with early
input wakeups, a 50 ms step cap and no backlog replay. An online session
continues network service when the shell or another app has focus.
Recoverable game viewport errors defer disconnection until the submitted
frame has ended. Lua frame errors retire only that launch.

Private Lua commands and frame callbacks enforce `user_vm_memory_mb`
on allocation growth during protected execution. The guard counts existing
VM memory and forwards accepted requests to LuaJIT's allocator. A single
library call can exhaust the budget between instruction hooks. The guard
restores the allocator on every return, including memory errors. A failed
console command leaves the VM available for the next command. A failed
frame stops that instance. VM setup, script compilation, native allocations
and GPU resources are outside this call-level limit.

The game VM and input pump still share the main thread. On macOS the
compositor also mounts a transparent Metal layer over the focused offline
surface in a split view. If the main renderer misses an offline interval,
a serial queue replays the same bounded picture into that layer. It accepts
one pending picture and drops excess work. After three intervals without
a miss it clears the layer. Focus loss, console activation, resize, renderer
shutdown and application close retire the attachment. The queue owns its
copy independently of the Lua VM. GPU completion and actual display receipts
are separate counters.

This path handles both native Metal and MoltenVK windows. The temporary
layer uses Core Text for labels. Other platforms still rely on main-thread
presentation. Process faults and GPU device loss are outside this recovery
boundary.

On macOS, a game viewport sharing the screen with a focused offline view
can service SDL at host calls during rendering. A four millisecond timer
limits how often this runs. Only mapped presses and pointer movement go
to the worker. The normal loop handles focus, console and window changes
after the viewport returns. This is cooperative. A long native call or
VM code without host calls cannot pump SDL.

While the focused offline view is attached on macOS, a serial device queue
receives GameController mouse and keyboard events. After one offline tick
without client service, it can move the pointer and enqueue application
actions directly. The worker coalesces motion at up to 120 Hz and keeps 32 presses with
their own coordinates. The next SDL drain consumes matching presses once
and adopts the device pointer position after a stall. Retiring the attachment invalidates
the worker reference before releasing handlers. The game VM, console,
focus management, unsupported devices and devices with an existing handler
continue through the main event pump. Automated profiles feed synthetic
actions to the same serial queue without grabbing devices.

Canvas input keeps the original frame string as the first argument to
`commands.frame(args, ageMs, kind)`. The optional age in milliseconds
describes how long the action has waited since its event timestamp, or
zero if unavailable. Each primary press retains its own provenance in the
same queue entry as its coordinates. The third argument is `tap` for a
recognized trackpad gesture, `click` for a pressure-confirmed press,
`unknown` when the source cannot be established and nil for other events.
Applications decide whether these actions are equivalent. The engine
does not infer a physical click from a generic SDL button event.

## Alternatives and consequences

Keeping applications under the global mod root makes installs interdependent
and allows asset names to collide. A process per app provides stronger fault
containment but adds transport and presentation costs. A thread per app
conflicts with single-writer services. Shared services require explicit
ownership, scheduling and retirement tests instead.

## Migration and rollback

The following increments extend the [TASK-283 baseline](../../tests/TASK-283.md).
Keep its completed phase numbers and their evidence intact.

| Increment | Deliverable and exit condition |
| --- | --- |
| 1 · Packaging | Build independent [q3now](../../apps/q3now/app.json) and [Canvas Probe](../../apps/canvasprobe/app.json) sets. Verify package ownership, entry points and absence of cross-app content. Keep the legacy q3now launch path. |
| 2 · Manager | Route both definitions through the same lifecycle. Launch in either order and retire either owner. |
| 3 · Services | Move bootstrap resources to system scope. Start Canvas Probe without q3now installed. Isolate VFS, profile, console command and service namespaces. |
| 4 · UI | Separate shell and per-instance UI contexts. Verify independent menus, HUD and modal input. |
| 5 · Composition | Replace the foreground canvas bypass with compositor surfaces. Verify side-by-side views, focus and retirement under TASK-283.4. |
| 6 · Scheduling | Exercise hidden, focused and suspended instances under TASK-283.5 and the regression gates of TASK-283.6. |
| 7 · 3D canvas | Port the 3D game through shared services with game-specific behavior in the app. |

Keep each increment independently reversible. During packaging, omit the
optional app bundle to restore the q3now-only distribution. Later switches
must retain the previous provider until its replacement passes the same
single-app and isolation tests. The final runtime must boot a shell alone
or a selected app directly. Package independence alone does not establish
standalone boot, concurrent simulation or GPU isolation.
