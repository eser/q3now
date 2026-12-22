# TASK-79 · Acoustic routing

## World and mix ownership

- The game publishes door transitions through trap_AdjustAreaPortalState
  (game/entities/g_mover_q3.c). The server links entity bounds to two BSP
  areas in sv_world.c. CM_AdjustAreaPortalState updates reference counts
  and flood connectivity. sv_snapshot.c sends the inverted area mask.
  This is listener reachability, possibly combined across viewpoints.
  The wire format has no individual portal state or path length.
- Navigation's Nav_Get_DoorBoxes and nav_offmesh.c serve movement queries.
  Their passability and agent dimensions do not define acoustic transmission.
  Audio uses the selected connection's collision context and snapshot.
  It never reads the server's CM or loads another BSP.
- Per level, collect two-area portal brushes. If none survive compilation,
  infer candidate edges from inline rest bounds overlapping exactly two areas.
  A solid inline mover covering the portal center closes that edge. This is
  an approximation for wide, partial or rotating doors. A changed mask or
  edge advances the connection-local generation, invalidating cached paths.
  Moving emitters still get a fresh direct ray when sampled.
- A clear path uses unity gain. A masked area or blocking door uses 0.24
  gain and a 1250 Hz low-pass. A blocked direct path with an open alternate
  route uses 6400 Hz and gain 0.84 / (1 + 0.12 × hops). Other blocked rays
  use 0.48 and 2800 Hz. These are initial tuning values, independent of HRTF.
  Missing areas retain dry playback. Single-area maps still use solid traces.
- Each listener update allows 16 source queries and four uncached searches
  over at most 256 areas and 128 portals. The 64-entry cache also stores
  misses. Each source query tests the BSP and up to 32 inline solids after
  broad-phase rejection. Exhausted trace budgets use dry playback, search
  overflow retains direct obstruction. New voices sample at start. Existing
  loops refresh one of eight slot groups per listener update. Short one-shots
  keep their initial route. No per-sample CM calls or Lua execution.
- snd_dma.c chooses the route on the client thread. snd_miniaudio.c routes
  the spatialized voice into one of three shared second-order LPF nodes or
  directly into the endpoint. Filter creation failure retains gain. The
  graph is rebuilt for device/capture changes. Music, UI and relative sounds
  bypass world filtering. There is no reverberation tail or zone solver.

## Events

CG_S_REGISTERSOUND accepts an @name for a one-shot. The native client
reads scripts/sounds/name.lua through the caller's mounted view, executes
the script in a fresh restricted application Lua state, closes it, and
retains only plain values and decoded handles. A level has 32 event slots.
Scripts are limited to 4096 bytes. Each event table supplies up to eight
variants in round-robin order, gain/gainMax (0–2), pitch/pitchMax (0.5–2),
attenuation (near, normal, far), and send (dry or world). The first sample
defines nominal duration. The global decoder accepts only variants resolving
to the same source and path in both views. App-private sample decoding is
not implemented. Existing looping sounds still take sample handles.

The initial q3now consumers are jumppad, ricochet and rocket_impact.
The direct sample fallback covers absent events and legacy content.
Native gamecl and WASM gamecl hosted by the desktop client both use Lua.
The browser client has no application Lua VM and uses the fallback.
The WebGPU module contract checks the web build only, not browser audio.

## Verification

Run from the repository root with a configured build and local content.

```sh
ninja -C build wired.arm64 gamecl_base gamecl_wasm wired_web_full_client_wasm_module \
  cm_clip_position_test snd_acoustic_test snd_doppler_test app_memory_test wiredui_audio_test
ctest --test-dir build --output-on-failure -R '^(cm_clip_position|snd_acoustic|snd_doppler|app_memory|wiredui_audio|ral_webgpu_browser_wasm_module)_contract$'
(cd build && WIRED_TEST_CLIENT_ONLY=1 WIRED_TEST_OUT=acoustic python3 ../tests/mac_probe_build.py)
bash tests/client-acoustic-check.sh build/acoustic/wired-probe.arm64
```

The CM fixture translates a solid inline door closed → open → closed,
checking generation, reachability, trace results and restoration of the
previous world with explicit and inferred portals. The graph fixture checks
a two-hop bend, disconnected areas, mask updates, budgets and variants.
At 48 kHz stereo, the device-less miniaudio test measured gain-normalized
8 kHz RMS of 0.176777 dry, 0.090356 around a bend, 0.018121 through a wall,
0.003565 behind a door and 0.176777 after reopening.

The hidden Metal smoke test checks registration of 1 / 3 / 1 variants
on arena1 and arena7, then engine shutdown. The installed versions of these
maps had no usable explicit portal brushes. Door behavior was verified in
the synthetic world. The muted smoke test does not evaluate subjective
mix quality, gameplay latency or frame cost.
