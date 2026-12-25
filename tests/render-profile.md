# Renderer timing on arena1

Use a populated private home and matching install. Run from the repository
root with fresh output directories for each renderer and scenario.

```sh
python3 tests/shadow-cache-benchmark.py build/wired.arm64 "$TEST_HOME" build/vk-first --install "$TEST_INSTALL" --renderer vulkan --light-sweep
python3 tests/shadow-cache-benchmark.py build/wired.arm64 "$TEST_HOME" build/vk-next --install "$TEST_INSTALL" --renderer vulkan --light-sweep --baseline build/vk-first
```

Use `--warm-light-cache` with `--paired-client` to run both builds with
runtime diffuse pages and no file polling. This checks the GPU ready marker
before the measurement window. Measure active edits separately.

Use `--light-cache --profile` for the baked / runtime / runtime / baked sequence.
The shadow sweep varies the shadow budget (1, 2, 4, 4, 2, 1) with four fixed
lights. Warm timings exclude screenshots and initial atlas filling. Neither
sequence measures moving lights or legacy uncached costs.

`com_perfTrace 1` emits integer nanosecond intervals in bounded chunks. The
analyzer verifies them against the histogram, count, maximum and sum. Each
native trial measures 650 frame endpoints and 649 intervals. P95 and P99 use
nearest rank within a trial, then the median across repetitions. WebGPU uses
browser submission intervals in */webgpu/timestamps.json. These values include
pacing and do not measure physical display latency.

`python3 tests/render_profile.py RUN --baseline BASE` fails above 1% mean,
2% P95 or 3% P99 frame-time growth. Keep device, resolution, refresh, power
mode and scene fixed. Repeat borderline results on an idle machine. The script
checks scenario names and renderer. Machine identity is the caller's responsibility.

Set `r_gpuSpeeds 1` and enable renderer logging before loading the map to capture
irradiance jobs. Native measurements include the atlas copy, WebGPU measures
only compute. Missing or quantized timestamps are unavailable samples. The
admission rule estimates separate costs for shading, baked output and resident
copies. It targets 200 microseconds per frame and keeps the page count cap.
A single job may exceed the target. The default light cache remains off.

## Frame timeline

Run `frameTimeline` in the client console after a sample. The command prints
completed entries from a 128-frame ring. Each entry uses a client frame ID
and monotonic nanoseconds. A zero timestamp means the stage was skipped or
has yet to arrive. Async WebGPU submissions can follow CPU EndFrame.
Rebuild the client and renderer modules together for REF_API_VERSION 40.

- `limiter_ns` marks the queue check before pacing. `backlog` is 1 for an
  outstanding older slot, 0 when ready and -1 when unavailable. WebGPU
  reports outstanding canvas work at callback entry. `deferred_us` is the
  native catch-up adjustment in microseconds.
- `cl_frameAdmission` defaults to 1 on Windows and macOS and 0 elsewhere.
  Setting it to 0 disables admission and sparse mouse pacing. The separate
  mouse wake and motion pacing options still default to 0 on macOS.
  On the predictive path, `admission_us` reports the additional interval
  in the main limiter. The renderer reports elapsed display time per
  request across up to eight coalesced receipts. Under sustained pressure
  the limiter tracks cadence in steps of at most 1/64 of the target period.
  The extension is capped at three quarters of the period.
- Metal and Vulkan on macOS default to `r_highDpi 1`. Setting
  `r_highDpi 0` and running `vid_restart` requests one pixel per
  logical point for the whole SDL window, including UI and scene.
  This can reduce GPU cost on Retina displays at the expense of detail.
  The display mode and desktop settings stay unchanged.
  Vulkan's `r_ext_supersample 1` with `r_fbo 1` doubles both dimensions
  of the internal 3D target. The window, UI and capture keep their
  presentation dimensions. Disabling supersampling keeps Retina density.
- The macOS client polls loadable Metal and Vulkan modules before final
  event dispatch for game periods from 1 to 16 ms. This works in a
  visible unfocused game window without enabling mouse wake or late
  sampling. Minimized windows, menus, demos and uncapped frames bypass
  the extra poll. Network and event processing continue during the poll.
  The interval from limiter entry to input includes pacing and polling.
  `admission_us` stays zero because the poll replaces prediction.
  Metal allows up to half a period (8 ms maximum) for the pending
  drawable. Overshoot carried by the limiter reduces that allowance.
  Metal can recover up to a quarter period while encoding the next scene.
  On macOS, `cl_frameAdmission 2` prioritizes lower Metal latency. It
  retains the original interval plan, polls up to three quarters of a
  period (8 ms maximum) and can reduce throughput. Vulkan uses the
  same policy for values 1 and 2. The setting resets on restart.
  Use `cl_frameAdmission 3` to prioritize the client rate when the
  display falls behind. The macOS limiter keeps up to three periods of
  overshoot and recovers up to a quarter period per frame. Gaps of
  four periods or longer clear the balance. With three unsynced Metal
  drawables and a busy reuse slot, the client polls before sampling input
  for up to two additional periods (8 ms maximum under normal load).
  When the slot is busy on consecutive frames and the last interval
  reached that budget, the poll can use one additional measured interval
  up to 20 ms total. Gaps of 50 ms or more discard this extension.
  Polling ends as soon as that slot frees up. The newer submission can
  still be running.
  With two unsynced drawables Metal polls for up to a quarter period.
  When the next image is still unavailable, a scene with
  unchanged controls can be superseded by the next scene. Captures
  retain their image. Automatic MoltenVK deferral preserves frames
  carrying changed controls. Neither policy guarantees that a compositor
  will show every submitted frame. Record client FPS and presentation
  counts separately. Leave experimental drawable overrides unset.
  The default borrowed two-image unsynced layer requests
  its next drawable asynchronously. In modes 0–2, if still pending at output,
  the renderer completes that request and keeps the frame. Set
  `WIRED_METAL_ASYNC_DRAWABLE=0` for direct acquisition.
  `WIRED_METAL_ASYNC_DRAWABLE=1` prefetches one drawable on an immediate
  borrowed layer. Mode `2` also counts a pending drawable as backpressure
  in the backlog poll. In that mode the client also waits for the newest
  native command to reach Scheduled before admitting another frame, subject
  to the same deadline. GPU completion of that command can overlap CPU work.
  Mode `3` keeps three drawables on unsynchronized windows and checks
  the newest command's scheduling status under sustained RAL pressure.
  While at least two recent requests are still unshown it polls until
  display feedback catches up, the newest GPU command completes or the
  normal admission budget expires. A stale or missing callback cannot
  hold the poll open. These overrides are launch-time experiments. See [Metal measurements](TASK-280-metal.md).
- With automatic immediate presentation, MoltenVK checks the newer
  submission only when the oldest reuse slot is free. If the newer fence
  is busy, the client polls for up to one eighth of a period (500 µs at
  250 FPS). With a free reuse slot it can recover up to a quarter period.
  A busy oldest fence suppresses catch-up and gets no extra poll.
  Only the renderer consumes the fence at reuse.
- Metal and MoltenVK can limit outstanding work after submission on
  unsynchronized swapchains with more than two images. Two consecutive
  delays of at least 1 ms and one third of the reference interval arm
  the limit. Six quiet samples release it. Only the predecessor is
  eligible for this wait. The timeout is capped at 4 ms and one GPU
  interval on Metal (whole milliseconds), or one target interval on
  MoltenVK. Windowed Vulkan retains its separate frame slack policy.
  This backend control is independent of `cl_frameAdmission`.
- `predicted_request_ns` projects the previous CPU presentation request
  forward one cap period. With an outstanding slot, subtract the filtered
  input-to-request duration to estimate admission time. Recover at most
  1/16 period of existing credit (250 µs at 250 FPS). Stale, missing and
  uncapped samples reset the estimator. Browser callbacks keep their own
  fixed deadline and never wait for GPU work.
- The macOS hybrid limiter tracks sleep overshoot with a 90–300 µs spin
  reserve. Packet wakeups do not count as timer overshoot. Pure busy wait
  bypasses this logic.
- `display_delay_us` is the latest completed request-to-presentation duration
  on unsynchronized native macOS Metal and MoltenVK with GOOGLE display
  timing. It belongs to an older frame. `predicted_display_ns` adds its
  smoothed estimate to the next CPU request prediction. Delayed presentation
  reduces catch-up credit only when an older GPU slot is still outstanding.
  Missing feedback expires after four frames. Never subtract the OS clock
  directly from the engine clock. For input latency, join the actual drawable
  to its own command and input sample, excluding unpresented images.
- `input_ns` and `cmd_ns` bracket command generation after sampling relative
  mouse motion. The late pump preserves key ordering and skips journal I/O.
- `render_ns` and `end_ns` bracket CPU rendering. `submit_ns` and
  `present_request_ns` mark CPU handoffs. Metal reports both after its
  combined submission call. Use platform presentation feedback for actual
  display timing. These fields alone cannot establish input-to-display latency.

## Motion and refill sweeps

Replace `--light-sweep` with `--moving` to oscillate the four test lights between
heights 40 and 240 over a 50-frame cycle. The shadow budget follows the same
1/2/4/4/2/1 order. Each reported sample must redraw six faces per selected
light with no cache hits. Use `--refill-sweep` for two trials with five different
mixes at 130-frame intervals. The fixed arena1 camera must finish 45 page
copies in each timed window. Use a clean directory per sweep.

For the separate browser camera run
`python3 tests/ral-gpu-benchmark.py --apis webgpu --arena1 --chrome "$CHROME" --out build/browser-motion`.
This records two warm trials without shadows and two with four moving shadows.
Compare like cases within this harness only. The browser uses a 300-unit
radius, third person and browser submission timing. Native uses 800 units.

The shared scheduler splits shaded 128x128 pages into four 32-row dispatches
and publishes only the last one. Baked and resident copies stay whole.
A mix-only edit can recombine cached, unblended RGB with the original page in
one dispatch. Each flight keeps 16 direct-mapped slots (132x132 including
the largest guard band). Light changes invalidate these slots. Report cold
strip costs separately from warm remix costs. A refill sweep exercises the
mix change after warmup, not five independent cold starts.
The same soft allowance limits sky radiance batches after page work, with
one slice admitted on the fourth consecutive deferral. Critical shadows
stay current. GPU times are diagnostic. Compare only matching scopes.
Metal samples stage boundaries, OpenGL uses elapsed queries, WebGPU samples
pass boundaries and Vulkan reports a point-shadow window mean. Portable
shadow batches can include cascades. GPU summaries include warmup, while
the frame regression gate uses the timed window only.

## Paired two-light check

Keep the reference client and its renderer in a separate install. Use the
same data and private home for both. Run on an idle host with a fixed display
configuration. The order is ABBA BAAB, with A as the reference. The gate
compares medians over four trials per arm. Inspect the individual traces
for pacing changes before attributing a difference to the renderer.

```sh
python3 tests/shadow-cache-benchmark.py build/wired.arm64 "$TEST_HOME" build/paired-vk \
  --install "$TEST_INSTALL" --renderer vulkan \
  --paired-client "$OLD_CLIENT" --paired-install "$OLD_INSTALL"
```

Paired shadow runs report the median shadow depth time in milliseconds and
draw count inside each measured window. Missing GPU samples yield a null
cost. If the slowest trial's mean frame time exceeds the fastest by more
than 10% within either build, the comparison exits as inconclusive. Keep
all eight logs and repeat the full sequence under stable load.

For native refill trials, the JSON `pages` field reports summed GPU intervals
per completed page during initial shading and during the timed mix changes.
Missing samples give a null cost. These sums can include overlapping GPU work
and are separate from the frame-time percentiles.

## Live lighting on arena1

Use an isolated local profile. Set cheats and cache mix before loading the
primary world so the lightmap atlas is writable. It needs 128 × 128 RGB pages
and an existing UV layout without multi-style lightmaps.

```cfg
set sv_cheats 1
set r_lightCache 1
log renderer debug
map arena1
waitForMap
lightEdit list
lightEdit create 897 1600 115 0 1 0 2000
```

### In-game WiredUI panel

With the same map prerequisites, open the game menu and click **Light editor**
or press **L**. The console shortcut is `wui_push lighteditor`. Escape or
right-click returns to the previous menu. The renderer and client must
both use REF_API_VERSION 40.

- Click a marker or use the arrows to cycle through lights. Markers include
  lights behind walls. The panel shows the selected ID and pending pages.
- **Add** places a point 128 units along the camera axis. Drag its marker
  across the view plane. Scroll to move in depth or drag X, Y and Z for
  individual world axes. The RGB sliders and logarithmic power slider
  update the same light state as the console and WiredScript.
- Click **Delete**, **Save** or **Reload** twice to confirm. Edits remain
  live on closing the menu. Save replaces the complete editable list in
  `maps/<map>.lights.ent` in the current home profile, then reloads it.
  This compacts deleted IDs and omits comments and unrelated properties.
  Reload discards pending edits when a valid file exists. Browser saves
  target the virtual filesystem with no guarantee of persistence across sessions.
  The BSP and server entity file are left intact.

To measure the panel with the two moving shadow lights, run
`python3 tests/shadow-cache-benchmark.py build/wired.arm64 build/test-home build/editor-results --install build/test-install --renderer metal --editor-scale 2`.
Use 1 for a 1280×720 framebuffer or 2 for 2560×1440. The test enters from
the pause menu, creates and moves a light, edits RGB and power, and compares
the open panel with one slider update every ten frames. Vulkan takes 1300
frames to cover its one-second counter window. Other native renderers take
650. The test does not save.

### Console and WiredScript

Use the ID printed by create. For example, with 77 eligible BSP lights

```cfg
lightEdit move 77 897 1500 65
lightEdit rgb 77 1 0.25 0
lightEdit power 77 500
lightEdit delete 77
```

IDs start at zero in entity order. Deletion preserves other IDs. Creation
reuses the first free ID. RGB accepts 0–1 and power accepts 0–1000000.
Zero power retains the ID. Only untargeted, unmodulated point lights are
editable (512 maximum). Ambient probes, model lighting, scene lights and
any baked contribution below mix 1 can still illuminate the scene.

WiredScript queues the same commands in order on the system VM through
`light.create(x,y,z,r,g,b,power)`, `light.move(id,x,y,z)`,
`light.rgb(id,r,g,b)`, `light.power(id,value)`, `light.delete(id)`,
`light.list()` and `light.reload()`. They return no values.
Try `lua_eval light.rgb(77,0,0,1)` before deleting the light.

Place a full snapshot at `maps/arena1.lights.ent` under the active base
directory. Leave the server override `maps/arena1.ent` untouched.

```text
{"classname" "worldspawn"}
{"classname" "light" "origin" "897 1600 115" "_color" "0 1 0" "light" "2000"}
```

Use `lightEdit reload` or set `r_lightWatch 1` for 250 ms polling while
rendering. Publish by atomic rename. A valid snapshot replaces the entire
editable list in file order, including unsaved changes. A worldspawn alone
clears the list. Missing, empty, truncated or oversized files (over 1 MiB)
leave the last valid snapshot in place. Browser edits require changed bytes
in the virtual filesystem. Disable watching and reload the map to restore
the original BSP lights. The renderer writes no map data.

Changed light volumes include old and new positions and one diffuse bounce.
At world load, the cache takes linear RGB reflectance from material lighting
metadata when available. Otherwise each ray interpolates base UVs at its
nearest triangle hit, including walls without lightmap islands. It samples
a linear RGB8 copy of the opaque base texture (up to 32 × 32) with bilinear
filtering and repeat or clamp addressing. Animated shader transforms are
excluded. The material mean handles unavailable UVs or missing mip data.
Missing colour data uses the legacy 0.32 grey. Reload after material changes.

Each active point light starts with six axis rays. An octant gets a diagonal
ray if its three axis rays disagree on hit visibility, differ in distance
by more than a factor of two or differ by over 0.2 in a linear RGB channel.
The extra ray takes one eighth of each axis sample's weight. The first GPU
page log reports total rays, extra rays (refined) and textured hits (uvHits).
For N active lights expect 6N to 14N rays and rays = 6N + refined.
The render_submission_contract test moves a light across a two-colour wall
behind a blocker and checks a second wall reachable only by a diagonal.

### Emissive surfaces

With `r_lightCache 1`, surface injection defaults to on. Set
`r_lightCacheEmissive 0` before loading a map for a comparison without
surface sources. The first GPU page log reports `emitters`, the number of
area samples, including both sides of two-sided surfaces. They use no
`lightEdit` IDs. Maps with only surface sources still need a supported
lightmap atlas for receivers. The emitting surface needs no lightmap.

Place this block at material scope in a shader declaration to specify
linear RGB radiance and the first segment's range in world units.

```text
wiredLighting {
    diffuse 0.4 0.2 0.1
    emissive 4 0.6 0.1
    mobility static
    range 384
    staticBake 1
}
```

The cache uses static and stationary world declarations with staticBake
enabled. Dynamic declarations can emit at runtime with staticBake disabled.
An explicit proxy owns direct light when `explicitProxyAuthority 1` is set.
Reflected paths still receive the surface radiance. A wiredLighting block
takes precedence over legacy `q3map_surfacelight`. For the legacy directive
the engine multiplies the linear mean base colour by intensity / 256
(intensity capped at one million) and uses a range of 256. Reload the world
after editing material definitions.

The frontend samples live sources at most once per 50 ms of scene time.
It waits for visible dirty pages and partial GPU strips to finish. The page
budget and GPU latency can reduce the update rate and short flashes can be
missed. The first change of each kind logs `light-cache: dynamic sources`
and `animated samples`. The counts cover scene sources and changed world
samples at that update.

For animMap, the selected frame's linear RGB mean modulates explicit
radiance or replaces the legacy base colour. rgbGen and alphaGen waves
modulate the result. Multiple animated stages are averaged. This approximates
brightness without compositing the raster passes. Static geometry reuses
its bounce paths when only the flux changes.

Up to 16 scene sources share the budget in submission order, entities first.
Sprites and models with emitting materials use six faces at the sprite or
override origin, or near the first emitting mesh batch's centre. Models
use an eight-unit radius. Mesh discovery requires a frontend model snapshot.
Vulkan's legacy model path can use a custom shader or a submitted point light.
Point lights contribute reflections only. Authored proxy commands, line
lights and cones are skipped. Moving or removing a source invalidates its
old footprint, and moving it also invalidates the new one. Set `r_lightCacheEmissive 0` before map load to
disable both surface and scene injection.

Sampling uses original triangle areas, with up to four samples per emitting
side and 512 samples per world in batch order. Sky and nodraw batches are
excluded. The direct term and reflected paths share the gather budget and
visibility queries. Check the ceiling-only, blocked, range, backface and
proxy cases in `render_submission_contract`.

### Dynamic GI occlusion

With the light cache active, `r_lightCacheOcclusion 1` (default) tests up
to 32 submitted models in scene order. Toggle it to 0 to compare the same
view without moving blockers. It works independently of surface injection.
The first nonempty submission logs `light-cache: dynamic occluders`.

The frontend samples selected opaque triangles with the same pose functions
as model drawing, including skeletal animation and frame interpolation.
It builds a world-space bounding volume hierarchy per model. The CPU and
all four compute targets test the same triangles. Changing the pose can
invalidate a page even when the model's outer bounds stay fixed. Repeated
poses reuse the tree. A moving emitter skips only its own model.

The scene budget is 131,072 triangles. A model that cannot fit as a whole,
or has no usable mesh snapshot, falls back to its transformed local bounds.
First-person, depth-hacked, no-shadow and translucent overrides are excluded.
Vulkan registers frontend snapshots for legacy models when the cache is enabled. Material selection
can differ where the legacy renderer lacks frontend surface bindings.
The first log includes the number of triangles used. In the submission
test, a child bone moves a panel across a gap. Both endpoint poses leave
the gap open and the interpolated pose blocks it.

The same 50 ms sampling interval and visible-page budget apply. Moving
blockers attenuate light by cutting direct visibility and individual
bounce segments. Static paths retain their unoccluded flux so removal
restores lighting without restarting temporal accumulation. Baked probes
are unchanged.

### Reflected light from moving models

With dynamic occlusion enabled, `r_lightCacheModelBounce 1` (default)
lets the same opaque triangles return diffuse light to the lightmap.
Set it to 0 to keep moving shadows while disabling model colour bleeding.
Bounds-only fallbacks have no surface material and cast shadows only.

The frontend shares `r_lightCacheModelSamples` across the scene (default
512, clamped to 32–4096 at world load). A flat sheet requests one sample
per 384 square world units, rounded up. Variation in posed face normals
raises the density up to twofold. Each additional nondegenerate opaque
batch adds one request. Under pressure each eligible mesh keeps one
sample and shares the rest in proportion to its remaining demand.

Samples follow equal-area strata in source triangle order. A large face
can receive multiple distinct points. Each point represents its share of
the model area. The first model bounce log reports total samples, the
peak on one model and the scene budget. The sampling test scales a panel,
adds a second instance, then removes it to check budget redistribution.

Each point uses authored diffuse reflectance or the linear
base texture sampled at its interpolated UV. Missing UVs use the image
mean. Unresolved materials use neutral grey. Changing a skin can update
the reflected colour without rebuilding the mesh hierarchy.

Static points, surface emitters and moving lights illuminate each side
separately. The frontend checks visibility to each source. A model skips
its own emission. These samples count as the first bounce and can continue
through static world surfaces and other moving models up to `r_lightCacheBounces`. Receivers still
use the shared gather budget. Look for `light-cache: model bounce patches`
when the first illuminated model contributes. The submission test uses a
black shelf to hide the direct source and checks red and blue returns,
an absorbing override, motion, a bone pose change and light removal.

### Light exchange between moving models

Set `r_lightCache 1`, `r_lightCacheOcclusion 1`, `r_lightCacheModelBounce 1`
and `r_lightCacheBounces 4` before loading the map. Depth one includes
only the initial model returns. Depths two through four let each lit side
send light to other models within 256 units. The first model bounce log
shows the counts of new model patches at those depths in `exchange`.
A zero means no qualifying transfer at that update.

Each source side ranks receiver samples by projected solid angle and
distance, retaining up to `r_lightCacheGather` candidates. The sum of
the outgoing fractions is capped at one before tracing against the world
and posed meshes. Each depth reads only the preceding depth. A return
can continue through the world with the remaining depth budget.

### Per-pixel model GI

With light exchange active, `r_lightCacheModelPixelGI 1` (default)
keeps received radiance separate from the light grid and local SH.
The frontend sums incident light by sample and side over depths two
through four. Each draw gets up to four representative points, selected
by brightness and distance from previously selected points with similar
normals. This limit applies to fragment shading only. The adaptive
solver still uses the entire scene sample budget.

At each fragment the shader weights each point by the squared positive
normal alignment and a distance falloff based on its sampled area.
It normalizes overlapping contributions and applies linear albedo.
Normal-mapped IQM surfaces use the perturbed normal and ORM factors.
Generic Vulkan single-texture diffuse draws use a geometric normal
derived from the posed triangle. Special material passes that bypass
these shaders do not receive the additional term. No per-pixel rays are
traced. Visibility comes from the sampled inter-model paths.

Set `r_lightCacheModelPixelGI 0` to compare the previous area mean
through local irradiance on models with a valid probe or grid fallback.
Neither mode changes the patches sent to the world lightmap. The
submission test checks opposite normals, multiple locations on one
triangle, receiver order, an intervening absorber, light removal,
restoration and depth limits.

### Indirect light

Set `r_lightCacheBounces` before loading the world. The default is 2 and
values are clamped to 1–4. Use 1 to compare against the original single
diffuse bounce. The first GPU page log lists patch counts in bounce order.
For a four-bounce check, run the arena1 commands above with
`set r_lightCacheBounces 4` before `map arena1`. Confirm four populated
generations, edit a light, then check that the temporal passes finish again.

Each first hit sends two rays into its hemisphere, one along the normal
and one at 45 degrees. Later generations continue each path with one
oblique ray. Each segment has a 256-unit range. A miss loses its share.
The transfer uses both surface cosines, distance falloff and the next
surface's linear albedo. Each generation receives only its parent's
contribution. Temporal updates reuse the traced paths and replace the
propagated flux. Light edits rebuild paths and expand the affected radius
by the maximum travel distance. All generations share the same gathering budget.

Set `r_lightCacheGather` before loading the map to limit each surface to
1–16 candidate patches (default 16). The first GPU page log shows the cap
and the largest candidate list packed so far. This is an upper bound on
visibility queries, not a count of rays traced at every texel.

The frontend ranks candidates by estimated contribution. Each texel sums
the potential unoccluded light from the selected patches, then checks
visibility in rank order. It stops when the remaining potential is at most
5% of the visible indirect light in **each** RGB channel. This bound applies
only to the selected list. Bright direct light, ambient probes and occluded
patches cannot conceal a weak colour channel. The CPU and compute paths use
the same rule. Compare limits 4 and 16 with the same camera and bounce count
after the last temporal pass and pending page updates have finished.

After editing `src/engine/render/ral/core/ral_light_page.comp`, rebuild the
four backend shader sources with
`python3 src/engine/render/ral/generate_light_page.py`.

The render_submission_contract fixture places a shelf between the light
and a receiver. The tilted red reflector is also hidden from the receiver.
A second white wall returns red light around the shelf. Switching that wall
to black or turning the light off must remove the red contribution.

With r_lightCache enabled, r_lightCacheTemporal defaults to 1. Set it to 0
before loading a map to keep only the first estimate. A static bounce patch
accumulates linear RGB flux from up to seven more rays around the initial
hit. Rays that miss or disagree on material, normal or depth are rejected.
The anchor position stays fixed. Direct light and baked data are unchanged.

The frontend traces at most 64 additional rays per world per frame, between
page jobs. It publishes running means after 2, 4 and 8 attempts, including
the centre ray. Look for `light-cache: temporal pass=8` with renderer logging
enabled. A light edit clears the history of that light. Other lights keep
their estimates. Camera movement does not reset world-space history.

The existing page budget controls when visible pages refresh. Measure
file reads and bounce preparation separately from warm frame timings.

## TASK-280 · Native Windows Vulkan presentation

Build on the same main revision in MSYS2 CLANG64 as described in
[BUILD.md](../BUILD.md). Rebuild the client, Vulkan DLL and game modules
together. Use an isolated, populated home with a base directory and an install
containing arena1. The benchmark changes archived settings. Run from the
repository root in PowerShell with Windows Python 3.10+.

The client loads `wired_<api>_x86_64.dll` from `fs_installpath`, not from its
own directory. Copy the renderer DLLs into the install root and `build/base`
(the `pax21` packs and `vm/`) into its `base`, next to `pax01.sw3z`. Refresh
both after every rebuild. Outside the CLANG64 shell, copy `SDL3.dll`,
`libcrypto-4-x64.dll` and `libiconv-2.dll` from `C:\msys64\clang64\bin` next
to `build/wired.x64.exe`.

```powershell
git switch main
git pull --ff-only origin main
git submodule update --init --recursive
# Build with make in MSYS2 CLANG64 before running the next line.
py -3 tests/shadow-cache-benchmark.py build/wired.x64.exe C:/Wired/test-home build/vk-abba --install C:/Wired/test-install --presentation-abba
```

Use short local paths and an empty results directory. Warm the GPU first,
stay on AC power and leave the borderless window focused for all four runs.
Start the command from a focused PowerShell window: a background launch may
not gain focus, and `com_maxfpsUnfocused` then caps the client at 60 FPS.
Record the driver, GPU clocks, refresh rate, VRR and actual drawable size.
The Windows target is 250 FPS on a 1920 × 1080 non-Retina desktop.
Document any other output size.
The client requests 1280 × 720 before switching to borderless desktop output.
A trial must sustain roughly 105 FPS to record 151000 frames inside the
1500 s timeout. An Intel Iris Xe at 1920 × 1200 measured 80 FPS and cannot
complete it.
Each run uses arena1, four moving lights, a two-light shadow budget, a warm GPU light cache, a 250 FPS cap and swap interval zero.

A1/A2 request synchronous presentation and B1/B2 request the asynchronous
worker. Windows supports r_asyncPresent 0 and 1; the worker uses native
Win32 threads and needs no extra runtime DLL. The Mac experiment used
2, which also changes the windowed drawable policy. Verify IMMEDIATE mode
and the worker in the logs. Keep all four logs and JSON reports. The first
600 seconds of validated client intervals give FPS and P95/P99/P99.9 in ms.
Each trial records 151000 frames to cover that window. A focus loss or
missing evidence invalidates the run.

For a synchronous Vulkan versus OpenGL comparison, follow the
[TASK-280 handoff](TASK-280.md). Use `--renderer-abba` in place of
`--presentation-abba`. Each JSON identifies the requested and verified
renderer. OpenGL records a null `r_asyncPresent`. Unusable ETW data
leaves the validated frame metrics intact and adds an `etw_error`.

### Capture ETW in the same run

Run this in a focused, elevated PowerShell after building and installing the
matching client and Vulkan DLL. Use the Intel PresentMon 2.6.1 console build.

First use a fresh directory for a single short probe. Keep the client
focused and move the mouse slightly after the map settles.

```powershell
py -3 tests/shadow-cache-benchmark.py build/wired.x64.exe C:/Wired/test-home build/vk-probe --install C:/Wired/test-install --etw-probe --presentmon C:/Wired/tools/presentmon/PresentMon-2.6.1-x64.exe
```

The probe runs 3000 frames and checks the first ten seconds. Inspect
`probe.json` for the device, matching PID, present count, displayed FPS,
and input sample count. A missing or invalid display trace causes a
nonzero exit. A valid display trace can still lack input samples. Check
`probe.etw.txt` for capture warnings and `probe.etw.stop.txt` for shutdown
diagnostics. Use `--renderer opengl` in a second directory to test native GL.
Only run the long comparison after the short checks succeed.

For repeatable synthetic motion, add `--replay-mouse` to both Windows
probes and the ABBA command with `--presentmon`. Keep Wired in front and
leave the physical mouse still. The harness uses Windows SendInput for
relative horizontal motion only. It checks the foreground PID before
each event and aborts on focus loss or a missed 20 ms deadline.
By default each minute starts with one second at rest followed by eight seconds
at 50 Hz (25 steps of +2 then 25 of −2 per second). The probe uses the
first burst. Each long trial uses ten bursts against the live QPC anchor.
The per-trial `.motion.csv` records target offsets, deltas, QPC before
injection and scheduling lateness. At 50 Hz the two mouse
distributions require a unique send in the 10 ms preceding the inferred
SDL timestamp and a single matching motion frame for that send.
`mouse_sample_frames` still counts all observed movement. Inspect
`mouse_replay` and compare with the number of displayed SDL samples.
The harness stops if the
counts differ by over 5%. Equal counts alone cannot rule out interference
from physical input. At a 250 FPS cap, the 20 ms period can align with
every fifth frame. Report the SDL-to-sample component separately and
keep synthetic results separate from physical mouse measurements.

Use `--mouse-pattern sweep` for a separate 50 Hz control that shifts
successive half-sweeps by 0, 1, 2 and 3 ms. Use `--mouse-pattern dense`
to target 1,000 relative reports per second with 100 steps of +1 then
100 of −1. Check the actual spacing in the CSV. Multiple reports can
merge in one client frame. Dense mode accepts the most recent send
within 10 ms of the SDL timestamp as a time gate and checks coverage
against eight seconds of moving frames per burst (±5%). Its latency
starts at the latest SDL event and excludes earlier coalesced events.
Compare each pattern only with the same pattern.

Windows Vulkan and OpenGL default to `cl_frameAdmission 1`,
`cl_motionPacing 1`, `cl_inputWake 1` and `cl_inputWakeSpread 1`. These settings are temporary.
Use `+set cl_inputWake 0` to disable early releases independently of
sparse pacing. A primary press or sparse motion can end a limiter wait
early. The limiter repays that advance over subsequent frames, so frame
intervals can vary even at a stable average FPS. The presentation harness
sets motion pacing and input wake to zero unless explicitly enabled.
For the current defaults use `--motion-pacing --input-wake --input-wake-spread` with
`--aim-fire` or `--live-input`. To disable wake, omit both wake flags.
With `--renderer-abba --aim-fire`, add `--aim-seconds 600` for four
10-minute runs instead of four 90-second runs.

In focused play with an idle older GPU slot and a 2–10 ms frame period,
the client tracks regular SDL reports spaced at least three frames
apart. A pair with a late second sample can start a tentative correction.
The limiter spreads the shift over available frames, capped at 10% of
a period per frame. On a predicted frame it can pump events for up to
one third of a period (at most 1.5 ms), ending immediately on motion.
When a recurring phase change could put the report in either of two
adjacent frames, each gets up to one sixth of a period. A missed report can
therefore stretch a frame. Check frame P99 and P99.9 alongside SDL
latency. Use a fresh folder for each comparison.

On Windows, `com_perfTrace` marks frames with fresh, nonzero mouse
motion at client command sampling. Check three distinct timing sources:

- `input_to_display` uses PresentMon's own positive `msSinceInput`.
  A column of zeros means unavailable, even if the camera moved.
- `mouse_sample_to_display` starts when Wired samples movement after
  pumping input. Its count can be lower than `mouse_sample_frames`.
  Only a single displayed present between that sample and the next
  command sample qualifies. Driver events may arrive after EndFrame.
- `sdl_motion_to_display` adds the age of the latest SDL motion timestamp
  at sampling. The timestamp must be fresh and within the measured window.
  This estimates software input age. It excludes any latency before SDL's
  timestamp and cannot prove which pixel responded to the movement.

Compare like sources across trials. For asynchronous presentation verify
frame association independently before interpreting these estimates.

If PresentMon starts but writes no CSV, check for a leftover real-time
session in the elevated PowerShell:

```powershell
logman query -ets | Select-String 'WiredPM|Wired-'
Get-Process *PresentMon* -ErrorAction SilentlyContinue
logman query WiredPM -ets
```

On this Windows host the legacy `WiredPM` session remained active after
its consumer exited. Only if the session is your abandoned trace and no
collector is using it, run `logman stop WiredPM -ets` and repeat the short
probe in a fresh directory. Leave other sessions alone. The benchmark
uses a unique session per trial and stops only its own session.

```powershell
py -3 tests/shadow-cache-benchmark.py build/wired.x64.exe C:/Wired/test-home build/vk-etw --install C:/Wired/test-install --presentation-abba --presentmon C:/Wired/tools/presentmon/PresentMon-2.6.1-x64.exe
```

Each trial starts a private session and saves its CSV, diagnostic log and
JSON. The client logs a QPC anchor at the first measured endpoint. Analysis
selects the client PID and a single swapchain over the same 600 seconds of
present requests. Dropped presents count separately. The displayed FPS
uses elapsed time between the first and last displayed requests.

Move the mouse slightly in each trial to produce real input events. This
option enables mouse input and can change the camera. Omit the flag for
the original fixed-camera comparison. PresentMon v1 reports time since the
associated input at present start and time from present to display. The sum
is an ETW input-to-display estimate for those frames. A null distribution
means no usable input sample. Check the sample count before comparing runs.
ETW cannot establish which event changed a pixel or measure panel response.
Keep the Mac synthetic-input results separate and compare A and B on the
same machine first.

### Windows result, 2026-12-17

Main at 461258f7d, MSYS2 CLANG64 build. The GPU was an NVIDIA RTX 4070 Ti
(Windows driver 32.0.16.1088, Vulkan 1.4.341) on AC power, driving a
2560 × 1440 240 Hz display. The drawable was 2560 × 1440, not the 1080p
target. GPU clocks and VRR state were not recorded. All four trials were
valid: 755 of 755 buckets focused, IMMEDIATE present mode, the worker active
only in B and the light page ready before START_BENCH.

| Trial | r_asyncPresent | FPS | P95 ms | P99 ms | P99.9 ms | Max ms |
|---|---|---|---|---|---|---|
| A1 | 0 | 250.001 | 4.067 | 4.122 | 4.237 | 5.15 |
| B1 | 1 | 250.001 | 4.066 | 4.119 | 4.219 | 6.41 |
| B2 | 1 | 250.001 | 4.066 | 4.117 | 4.219 | 4.61 |
| A2 | 0 | 249.552 | 4.067 | 4.122 | 4.236 | 1086.25 |

At the 250 FPS cap the arms match within 0.02 ms at every percentile. The
worker reduces the main-thread present call from 38 µs to 3 µs per frame,
and acquire and submit stay unchanged. A2 has one 1.09 s interval at frame
436. The Vulkan pacing counters attribute it to time outside acquire,
submit and present, and the GPU counters show no spike, so it points to a
CPU or OS stall. It accounts for A2's lower FPS. This sequence had no ETW
capture.

A second full sequence on the same machine repeated the result. A1, B1,
B2 and A2 gave 250.001, 249.999, 249.998 and 250.001 FPS, with P99 of
4.124, 4.125, 4.128 and 4.126 ms and P99.9 of 4.234, 4.236, 4.274 and
4.236 ms. Each B trial had one interval above 8 ms (12.8 and 14.0 ms), and
neither A trial had any. The present call again fell from 38 µs to 3 µs.

A third sequence ran with ETW from an elevated PowerShell. The client JSON
gave 250.001, 250.001, 250.001 and 249.999 FPS, with P99 of 4.119, 4.116,
4.120 and 4.121 ms. Use the Intel PresentMon console build (2.6.1 was used).
The copy in the NVIDIA FrameView SDK exits without writing a CSV. Capture
needs administrator rights.

```powershell
$pmExe = "C:\Wired\tools\presentmon\PresentMon-2.6.1-x64.exe"
$pmProc = Start-Process -PassThru -WindowStyle Minimized $pmExe -ArgumentList '--session_name','WiredPM','--stop_existing_session','--process_name','wired.x64.exe','--output_file','C:\Wired\results\etw\pm.csv','--multi_csv','--v1_metrics','--no_console_stats'
# Run the --presentation-abba command, then stop the session.
& $pmExe --session_name WiredPM --terminate_existing_session
```

Each trial writes one CSV per process. The NVIDIA Vulkan driver presented
through DXGI in hardware independent flip for every frame after startup.
The steady window skips the first 30 s and the last 5 s of each capture.

| Trial | Dropped | Displayed FPS | Present P99 ms | Present P99.9 ms | Present → display P50 / P99 ms |
|---|---|---|---|---|---|
| A1 | 0 | 250.0 | 4.125 | 4.218 | 4.116 / 4.855 |
| B1 | 0 | 250.0 | 4.128 | 4.216 | 4.097 / 4.834 |
| B2 | 0 | 250.0 | 4.132 | 4.226 | 4.120 / 4.868 |
| A2 | 0 | 250.0 | 4.127 | 4.239 | 4.121 / 4.864 |

No present was dropped in any trial, and every frame reached the display.
Present-to-display latency matches across the arms within 0.04 ms. On this
machine the asynchronous worker changes neither displayed frame rate nor
display latency at the 250 FPS cap. Its only measured effect is the shorter
present call on the main thread.

A client launched from a non-interactive background process never received
an SDL focus event, so the first attempt failed on B1. Calling
SetForegroundWindow and SetFocus from a helper did not deliver the event.
Start the command from a focused PowerShell window.

## TASK-280 · Native macOS SDL replay

Use a release arm64 Ninja build on a 2× Retina desktop. Allow System Events
to foreground the test client. Keep AC connected. From the build directory,
use a fresh task280 directory and local paths to your private game content.
No physical input is needed.

```sh
ninja wired.arm64 wired_metal_arm64.dylib wired_vulkan_arm64.dylib
python3 -B ../tests/mac_probe_build.py
mkdir -p task280/install/Contents
ln -s ../.. task280/install/Contents/MacOS
ln -s "$RESOURCES" task280/install/Contents/Resources
ln -s "$PRIVATE_BASE" task280/base
ln -s ../libMoltenVK.dylib task280/libMoltenVK.dylib
python3 -B ../tests/mac_benchmark.py smoke verify
python3 -B ../tests/mac_benchmark.py short rates
python3 -B ../tests/mac_benchmark.py aim fixed
python3 -B ../tests/mac_benchmark.py queue buffers
python3 -B ../tests/mac_benchmark.py images sync
python3 -B ../tests/mac_benchmark.py long endurance
```

RESOURCES must be the absolute installed Contents/Resources path.
PRIVATE_BASE must contain pax01.sw3z and materials. Use a separate label
for each new series. Smoke runs for 10 s per renderer. Inspect summary.json
and both input counts before advancing. Short runs include the Windows
rate patterns and an isolated press. Aim compares five policies plus
500 FPS and uncapped. Queue and images are Vulkan-only diagnostics. Long
runs 12 × 600 s. The probe verifies the arena1 spawn used in these runs,
the 2560×1440 backing extent, effective controls, HUD, weapon and releases.
It uses a private process and home directory. Losing focus cancels the
producer and invalidates the sample. A power transition invalidates the run.

The build script instruments copies of matching Ninja sources, leaving
the production client and renderer binaries untouched. It fails on changed
insertion points. Keep traces and private binaries under build/. The four
controls are temporary and independently opt-in on Mac. See the
[method, limitations and results](TASK-280.md#macos-sdl-replay).
