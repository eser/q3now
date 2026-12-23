# ADR-002 · Lua console and temporary Q3 input compatibility

**Accepted 2026-12-23** · TASK-285 · [Application model](001-wired-applications.md)

## Context

The native interactive console required a leading backslash for engine
commands. Its LuaJIT REPL already exposed cvars and cmd(rawText). Asking
users to choose a dispatcher made completion confusing. Passing arbitrary
failed Lua to the command buffer could forward typos to a connected server.
Retrying a failed expression as a statement could repeat side effects.

## Decision

Keep one engine Lua VM for the native console. Extend its bindings, leave
application sandboxes separate and keep Lua files and lua_eval pure Lua.
An unprefixed interactive chunk uses Lua syntax. It executes at most once.
A leading backslash explicitly opts into the temporary Q3 input path.
This supersedes the unprefixed shorthand introduced in TASK-285.1.

| Lua console | Temporary legacy input |
| --- | --- |
| `quit()` | `\quit` |
| `map("arena1")` | `\map arena1` |
| `say("merhaba dünya")` | `\say merhaba dünya` |
| `bind("f1", "map arena1")` | `\bind f1 "map arena1"` |
| `s_volume` | `\s_volume` |
| `s_volume = 0.5` | `\s_volume 0.5` |
| `app_open("canvasprobe")` | `\app_open canvasprobe` |

### Phase 1 · Lua bridge (TASK-285.1, revised by TASK-285.2)

1. A bare command name such as `quit` evaluates to a function. A call
   requires Lua syntax. `say "hello"` remains a valid Lua string call.
   `s_volume - 1` computes a difference. `map arena1` is a local syntax
   error. Never forward failed Lua to a server or retry runtime errors.
2. Lua globals take precedence over registered cvars and commands. Use
   `wired.cmd.map("arena1")` or `wired.cvar.s_volume` for explicit lookup.
3. Look up commands dynamically, including cgame registrations. Recheck
   cached functions on use. Queue each native call through Cbuf to retain
   ordering and wait semantics. Keep arguments as data, quote each token
   and reject embedded double quotes, NUL, line breaks and oversized
   calls the legacy tokenizer cannot represent reliably. Explicit cmd()
   and the backslash escape still accept trusted raw command text.
4. Keep cvar reads numeric where possible. Respect write protection and
   latched changes.
   Complete Lua globals, members, commands and cvars together. Complete
   `wired.cmd.` and `wired.cvar.` prefixes from the live registries.
   A backslash limits completion to legacy commands and cvars.
5. Leave cfg, bind playback, startup arguments, stdin, RCON and server
   protocol parsing on the existing command path.

### Phase 2 · Multiline and help (TASK-285.2, implemented)

The REPL probes an expression followed by a statement when needed.
Only an end-of-input syntax diagnostic from LuaJIT requests continuation.
A leading equals sign forces the expression probe. An incomplete chunk
stays editable. Enter runs a complete chunk, Shift+Enter inserts a newline
and Ctrl+C with no selection clears the draft. Backslash input is single-line.

The native field holds up to 510 bytes including line breaks. Show up to
eight rows around the cursor. Paste normalizes line endings, rejects
oversize inserts atomically and never submits. Preserve the full chunk as
one length-prefixed history entry and restore the draft on navigation.

The active line drives the help panel. Show Lua signatures, Tab hints and
cvar current, default and pending values. Complete the first quoted Lua
argument using the existing command completer. Focus and close suggestions
use the live app registry. The backslash path shows migration examples.

### Phase 3 · Lua command registration (TASK-285.3, implemented)

The engine Lua VM exposes `wired.register(name, callback[, options])`.
Choose an unused ASCII Lua identifier up to 63 bytes. Command names are
case-insensitive. Existing Lua globals, commands and cvars reserve their
names. Late native and cgame registrations and new cvars take precedence.
The optional table supports a single-line `help` string up to 191 bytes
and `choices`, an array of up to 32 first-argument tokens of up to 63
bytes each. Tab reads these tokens without running user code. Command
names, descriptions, search results and Tab cycles use the live registry.

```lua
wired.register("greet", function(who)
    print("Hello, " .. who)
end, {help = "Greet a player", choices = {"crew", "captain"}})
greet("crew")
wired.cmd.greet("captain")
wired.unregister("greet")
```

Run these lines in the REPL. A Lua call runs synchronously and preserves
types and multiple results. A cached function checks its generation on
each call. Raw text from cfg or the temporary backslash syntax resolves
by name at execution time and passes strings. A queued call can therefore
observe a later replacement. Command callbacks cannot change registrations.

* The session owns interactive registrations until `wired.unregister(name)`
  or VM shutdown. A file loaded via `lua_exec` or startup owns its commands
  by VFS path. While loading, unregister only affects that file's pending list.
* Publish the complete list when the file succeeds. Dropped names disappear
  even when the new list is empty. During loading, callers still see the
  previous list. A failed load discards pending callbacks and retains the
  previous commands. Other Lua side effects, including global assignments,
  remain visible.
* From the REPL, `wired.unloadCommands("crew.lua")` releases a file's
  commands. Closing the engine VM releases all registrations and callback
  references.

### Phase 4 · Instance exports (TASK-285.4, implemented on native clients)

[ADR-001](001-wired-applications.md) defines the lifetime model. Use
`app_list()` to discover installed definitions and their running instances.
The system Lua VM exposes `wired.instances[id]` with numeric keys and an
`appId` field on each entry. Each launch of a canvas receives
its own table, even when several instances share an application ID.
The example assumes that Canvas Probe has instance ID 2. Use this same
number for `app_focus(2)` and `app_close(2)`.

```lua
local probe = wired.instances[2]
assert(probe.appId == "canvasprobe")
probe.pause()
```

* Publish the app VM's `exports` table at launch. The native game-v1 adapter
  reads the optional `console` entry in `app.json` and loads that relative
  Lua path through the VFS for each instance. q3now declares
  `"console": "scripts/console.lua"` in its shared package. Omitting the
  field skips console exports without probing a default path.
  The canvas adapter snapshots
  exports after loading the save and before starting the worker. Keep
  lifecycle functions and private `commands` outside the public API.
  Use up to 64 functions with ASCII Lua identifiers of up to 63 bytes.
  Reserve `appId` for the definition ID.
* Resolve bare names through real Lua globals, then the focused instance,
  then cvars and registered commands. Tab follows this order and invalidates
  its cycle on focus and lifetime changes. The explicit `wired.instances[id]`,
  `wired.cmd` and `wired.cvar` paths ignore focus. A cached function keeps
  targeting its original instance across focus changes.
* Validate slot, generation and service generation at dispatch. Calls into a
  suspended, stopped or retired instance fail. Remove the entry on retirement.
  Stale closures cannot follow a replacement into its slot. Copy at most
  eight arguments and one result. Accept nil, booleans, finite numbers and
  strings up to 1023 bytes without embedded NUL. Reject tables, functions
  and userdata. Each export validates its own signature.
* Serialize calls with the canvas worker. A 10 ms deadline covers lock wait
  and script execution. Enforce VM instruction and memory limits. Check
  elapsed time at instruction hooks and after return. Native library calls
  cannot be preempted and effects already applied are not rolled back.
* Only game-v1 receives the connection snapshot and `game.requestConnect`.
  The q3now Lua function validates its argument and requests a connection.
  The manager accepts only the original address, queues no command text,
  and revalidates the token before connecting on the next frame. Retiring
  the instance cancels the request. Pending requests expire after one second.
  Each instance has its own pending request. Calls to
  `wired.instances[1].connect(hostA)` and `wired.instances[2].connect(hostB)`
  can run in the same frame. Bare `connect(host)` follows focus.

### Future phases · Proposed APIs

* TASK-285.5 — Consider typed queued arguments end to end for values that cannot
  round-trip through Q3 quoting. Specify replay, wait and wire semantics
  before extending cfg, dedicated or web builds.

## Alternatives and consequences

Implicit shorthand made arithmetic and command names ambiguous. Lua
syntax keeps console input portable to Lua files. A dynamic global command
can change a formerly nil lookup. Use explicit namespaces for collisions.

## Migration and rollback

TASK-285.6 removes the interactive backslash branch after Lua examples,
in-console guidance, player feedback and advance notice. No removal date
is assumed. Preserve the Lua command bridge. Raw cmd(), cfg execution,
bind playback, startup arguments, stdin and RCON have independent contracts.
Restore the explicit escape in isolation if migration needs to be paused.
Never restore automatic retry on Lua errors.

### Verification

On macOS arm64 with the native client, renderer modules and imported
preview assets, run the [console smoke test](../../tests/wired_console_smoke.sh)
from the repository root. It uses a temporary profile, muted local
arena1 server and the real console key handler. It checks echoed chat
messages, intentional errors, command teardown and completion.

```sh
make check-app-packages
bash tests/wired_console_smoke.sh metal
bash tests/wired_console_smoke.sh vulkan
bash tests/app_package_smoke.sh metal q3now
bash tests/app_package_smoke.sh vulkan canvasprobe
bash tests/app_package_smoke.sh metal shell
make standalone-canvasprobe
bash tests/app_standalone_smoke.sh metal
```
