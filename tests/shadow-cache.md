# Wired point shadow measurements

Run `python3 tests/shadow-cache-benchmark.py --help` with an isolated game home,
an install containing the arena1 data and cooked materials, and FFmpeg on PATH.
The client writes its settings into this home. Use separate output directories
for separate runs. The script compares decoded pixels at the same budget.
An unshadowed frame is a timing baseline, not a pixel reference.

## Direct lighting regression

Run the benchmark with `--lighting` and a private home containing Visor IQM.
It disables shadows, bloom and exposure adaptation, then samples the full
frame and a torso crop with zero and two synthetic lights. Use the same
camera, FOV and model for comparisons. Vulkan also repeats the lit capture
with Forward+ disabled in a fresh process. The mean absolute RGB error
must stay below 3 byte levels at 320 × 180. This detects missing additive
lighting on coplanar surfaces. The short captures do not measure FPS.

## Arena7 pass timestamps

Use a separate build with `-DWIRED_GPU_PASS_PROBE=ON` for attribution.
Run `tests/ral_lighting.py --apis vulkan metal` with that build's client,
renderer libraries and content. The benchmark writes `diagnostic_passes`
to `results.json` when the device supplies timestamps. It summarizes
the interval between the first and last frame bucket reports to exclude
startup, capture and shutdown. Keep the probe off for FPS and GPU totals.

Vulkan reports time from the preceding timestamp to each encoder boundary.
`pre_csm` includes work after atmosphere compute. `csm0` through `csm2`
cover the sun cascades. The parent `dlight_shadow_start` still covers
all of them. The separate `dlight_shadow` lane covers point lights.
Bloom extraction, downsampling, upsampling and composition precede
`tonemap` (including exposure work) and `hud`. An interval may include
resource transitions. Never add nested intervals to their parents.

Metal samples at encoder boundaries on devices with stage counters.
Bloom suffixes identify destination widths. Shadow suffixes identify
atlas slices. `csm_span` covers vertex start to fragment end, including
overlap. Other render samples measure the fragment stage. The output
pass may combine tone mapping, bloom composition and HUD. The probe
preserves that fusion and reports the combined name. Compare like stages
within a backend. Metal stages and Vulkan intervals have different scopes.

## Controls

* `r_shadows` gates `r_dlightShadows`. Vulkan retains its enabled default.
  Metal, OpenGL and WebGPU opt into the new portable producer with
  `r_dlightShadows 1`. An explicit value archived in a shared profile follows
  the user across renderer switches.
* `r_dlightShadowK` selects 1–4 eligible lights. Each face is 128².
  Valid depth is reused automatically. `r_shadowCasterCull` controls
  caster rejection independently. Alternate the test light height each frame to exercise a full refresh.
* `r_dlightShadowProfile 1` reports work counters. On Vulkan enable
  `log renderer.timing debug` and `r_gpuSpeeds 1` for GPU timestamps.
  The portable CPU counter measures draw planning, excluding GPU encoding,
  upload, rasterization, receiver shading and log I/O.
  Do not compare CPU producer time directly with GPU pass duration.

## Ownership and invalidation

The shadow plan uses the native atlas width or portable storage limit.
The shared frontend selects by score and preserves matching projections
through rank changes. Cache keys are exact world-space origin and far plane
within one immutable world and atlas lifetime. A changed projection dirties
all six faces of that light. Camera visibility never excludes a caster.
Colour changes can change selection without changing depth.

Metal, OpenGL and WebGPU cache opaque world depth and refresh a separate
model layer from the current pose. The point receiver compares both.
Three texel-snapped directional cascades use separate world, opaque model and shell layers
at 512² with half widths 192, 768 and 3072. The indoor model layer can
darken a floor even under a roof. All four use the same camera snap and projection.
The world and near model visibility factors are 0.88 and 0.48 respectively.

The four world shaders use `wired_csm_receiver` from `ral_csm.glsl`.
A static lighting operand receives the cascade. Vertex-lit props and additive
fire layers have no such operand, so their authored light stays intact.
Point-light visibility and caster selection are independent of this test.

Run `python3 tests/ral_lighting.py` with a matching client and content build.
Repeat with `--mid-flame --out build/ral-lighting-mid` to sample the crossfade
at 5.05 seconds. Both runs use Arena7 with fixed camera and 1280×720 physical
pixels. The crops cover both torches, the bright core, and the dark joint below
the left torch. Each backend is compared to the Vulkan frame from the same run.
Use `--apis vulkan opengl` on a desktop OpenGL host when testing across machines.

The shared `ral_csm.glsl` rejects a model projection when the nearest
world depth lies between the caster and biased receiver. Keep contact
shadows when that depth belongs to a roof above both. A single world
depth cannot resolve every intermediate floor under a roof. Fade the
model factor to 1 over 80–112 units along the light to bound leakage.
Point receivers use a separate direct-light comparison described below.

For the arena17 regression, use CSM and model shadows with no synthetic
lights. Capture the launcher from (300,470,407), pitch 21, yaw 90, then
the floor below from (110,260,90), pitch 14, yaw 90. Wait 40 frames per
view. Compare with a separate model-shadows-off control. At 2560×1440
check x=[200,2250), y=[690,1060) of the lower image. Count grayscale
pixels more than 8 levels darker than the control. Hidden Metal replay
went from 4536 to zero. MoltenVK was zero in both runs at this angle.
The upper launcher still cast a shadow on both. Item rotations differed
between runs, so upper silhouettes need not match pixel for pixel.

### Transmitting shells

The game marks only the outer health pickup mesh with
`WIRED_RF_SHADOW_SHELL`. The shared receiver filters the two model
depths independently. A shell applies 35% of the usual model darkening
(visibility 0.818 in direct light). Where shadows overlap, keep the
darker factor so the solid cross retains 0.48 visibility. The same
world rejection and distance fade apply to both. This is a fixed
thin-shell approximation. It does not accumulate multiple glass layers
or sample the visible material alpha.

For a shadowed point light, test the world and opaque depth first.
A blocked sample contributes zero. Otherwise the shared
`wired_point_transmission` keeps 65% of that light behind glass and
100% outside the shell. This does not scale baked or ambient lighting.
Point faces keep their 128² allocation. Compare the receiver against
each of the four nearest depths before interpolating visibility. For
solid casters, combine world and posed depth per tap. Filter the shell
separately. Clamp the footprint to a single face, including the last
row and column. At a half-texel boundary between solid and unoccluded
samples the expected visibility is 0.5, or 0.325 inside a full shell.
A tie in depth counts as lit. Verify these cases on all six faces.

Metal and Vulkan gather a 2×2 footprint at the texel intersection.
OpenGL and WebGPU index the corresponding four scalar buffer entries.
All use the same row-major PCF weights and transmission formula. The
directional 512² filter still tests intervening floors and contact
distance independently. Compare both light types on the same object.
A magnified 128² point face can still lose small details as it moves.

The shared frontend bounds each posed batch before combining index
ranges. Each 128×256 portable point model tile holds a 128² solid row followed
by a 128² shell row. Range 3 is reserved for the shell. The two rows
share one pass. `config.y` and `config.w` encode presence as 1 plus a
24-bit face mask, or zero for absence. Skip both the draw and the
read on empty faces. Vulkan stores the six shell bits per light in
`shadowLights.w` and uses a second depth row in its native atlas.

For a point-light comparison repeat the arena17 camera below with
`r_dlightShadows 1`, `r_dlightShadowTest 450`,
`r_dlightShadowTestN 1` and `r_dlightShadowTestHeight 200`.
Keep CSM enabled in both variants. Compare the closest item poses
across the 12 captures and check the floor outside the rotating cross.
After collecting the item, verify the previous shell row no longer
affects any receiver. Repeat with only point shadows enabled.

### Arena17 point-light comparison

Background ABBA on Apple M4 Max, with A passing point light through the
glass and B retaining 65%. Both kept directional shell shadows enabled.
The floor darkened around the solid cross on Metal, MoltenVK and WebGPU.
OpenGL compiled but could not initialize on this Mac.

| Counter (ms) | A | B |
| --- | ---: | ---: |
| Metal posed point depth, sum of stage medians | 0.118 | 0.078 |
| Metal world fragment stage, median | 1.612 | 1.877 |
| MoltenVK point depth, mean | 0.0345 | 0.0352 |
| MoltenVK measured GPU interval, mean | 4.540 | 4.712 |
| WebGPU shadow depth span including cascades, median | 0.291 | 0.204 |
| WebGPU canvas, mean | 3.598 | 3.612 |

Native tests used 2560×1440. Metal ran four 15 s legs with 23 pairs
of one-second windows matched within 3% frequency, 3 °C and the same
thermal state. The point estimate sums vertex and fragment medians
for sampled model faces. It does not account for stage overlap or
weight intermittent faces by activity. A second Metal experiment
moving the glass read before the opaque test did not recover the
world cost and was reverted. An earlier run with incomplete input
replay was excluded.

MoltenVK used three 200-frame averages per leg without frequency
matching. The two A legs spanned 4.207–4.872 ms, including substantial
variation in temporal resolve. The total delta cannot be attributed
to point shadows alone. Headless Chromium ran four 200-frame legs at
1280×720 with HDR and bloom enabled. There were 16 valid depth spans
per variant after the camera marker. Canvas timestamps exclude the
offscreen depth encoder. These counters have different scopes and
cannot establish a whole-frame speedup.

### Arena17 point PCF follow-up

A retained the transmitting shell and used one nearest depth sample.
B used the 2×2 visibility filter above. Both ran hidden on M4 Max,
with the same point-light fixture, HDR, bloom, TAA and directional shadows.

| GPU scope in ms | A | B |
| --- | ---: | ---: |
| Metal world fragment, median | 2.118 | 1.535 |
| Metal world fragment, mean | 1.734 | 1.546 |
| Metal posed point depth, sum of stage medians | 0.079 | 0.070 |
| MoltenVK point depth, mean | 0.0344 | 0.0332 |
| MoltenVK opaque to depth interval, mean | 1.679 | 1.488 |
| MoltenVK measured GPU interval, mean | 4.742 | 4.297 |
| WebGPU shadow depth including cascades, median | 0.199 | 0.213 |
| WebGPU canvas, mean | 3.662 | 3.622 |

Metal sampled 139 and 138 world stages in 19 matched window pairs
(497 and 495 MHz median, same matching rule as above). Each of the
four 15 s legs replayed 600 yaw changes and 24 attack edges.
Individual B leg medians were 1.366 and 1.948 ms. The large spread
limits precision. These are GPU stage times at the background cap.
MoltenVK used three 200-frame averages per leg without frequency
matching. Resolve also varied, so the full interval includes unrelated work.

The first Metal attempt failed world pipeline creation. A gather-only
variant worked but regressed the matched world median from 1.357 to
1.645 ms in a separate run. B shares the clamp sampler already used
for all three baked planes. Hardware comparisons handle the shell and
world-only faces. On faces with posed solids, combine world and posed
depth per tap before filtering. Cascades gather four depths together.

For a visual check use the native 2560×1440 captures, camera
(608, 625, 54), pitch 25°, yaw 90°. Across 12 bobbing poses count
vertical neighbour pairs differing by more than 35 levels in FFmpeg
8-bit gray within the 320×130 floor crop at (1120, 830). The median
count fell from 225 to 17 on Metal and 206 to 17 on MoltenVK.
This includes floor texture. Check the light shell and dark core
visually too. The footprint still covers several screen pixels.

Headless Chromium used 1280×720 and four 200-frame legs with 16
valid offscreen shadow spans per variant. Canvas timestamps exclude
those spans. An initial filter raised canvas time from 3.599 to
3.680 ms. The final version skips out-of-range light lookups and
skips shell reads for fully blocked receivers. Depth generation was
unchanged and its measured median rose slightly. Native OpenGL
compiled, but the host lacks the required OpenGL context.

### Metal depth allocation and resolution check

Metal keeps the same logical IDs but binds three depth arrays. Slots
20, 21 and 22 hold 24 world faces at 128×128, 24 posed faces at
128×256 (solid above shell), and nine square cascades respectively.
Check the viewport and slice remap with a single test light and with
four lights. A shell read must use the lower half of a posed face.
The cascade shader takes its texel scale from the bound texture.

Measured M4 Max `allocatedSize` for private Depth32Float arrays,
including allocation padding, in MiB. The uniform allocation was
recreated with the original 57-slice Metal descriptor.

| Cascade edge | Uniform | Separate |
| --- | ---: | ---: |
| 256 (previous) | 14.375 | 6.828 |
| 512 (current) | 57.453 | 13.625 |

The earlier isolated resolution test used the arena17 camera below, no
test light, and changed only the Metal cascade allocation and viewport
to 512. The frontend projection and four PCF taps were unchanged.
In 12 hidden captures at 2560×1440 the median hard-edge count below
was 303 at 256 and 525 at 512. Median dark coverage was 6790.5 and
6712 pixels. Smaller texels refine the silhouette but also narrow
the filter in world space. Inspect the player in third person as
well. The current default also snaps the projection to the 512² grid.

### Directional shell storage

The shared layout in `ral_shadow_layout.h` assigns 24 static 128² faces,
24 posed 128×256 faces and three groups of three 512² cascades. The last
three tiles (54–56) hold the transmitting shells. At four bytes per texel
this takes 1.5 + 3 + 9 = 13.5 MiB, excluding parameters, scratch targets
and alignment. Uniform 512² tiles would require 57 MiB. OpenGL uses one
packed buffer and scissors clears to the copied rectangle. WebGPU reserves
13.5 MiB in each of two lighting buffers. Update the browser host and
WASM together. The host test checks byte offsets against the C layout.

Vulkan uses three 1536×512 layers. Each has world, opaque and shell
depth from left to right. This uses nine square tiles instead of sixteen
at the same resolution. The fourth split component flags shell presence.
Without shells, skip the extra draws
and lookups. Toggle model shadows off and back on and collect the item
to check for stale depth after the last shell leaves the scene.

For the moving health pickup, use (608,625,54), pitch 25, yaw 90 on
arena17. Set `fixedtime 8`, settle for 50 frames and take 12 captures
seven frames apart. Both the outer sphere and the spinning cross must
cast. Verify the broad sphere footprint throughout the bob cycle.
The outer area should be lighter than the cross throughout rotation.
The four model samples share the receiver's
world-depth test in `wired_csm_pcf`. Repeat the launcher checks above
to catch any interpolation across floors.

Compare the floor at x=[910,1390), y=[855,1115) against the same backend
with model shadows disabled. For each grayscale pixel compute
`max(0, (control - sample) / max(control, 12))`. Count horizontal and
vertical neighbour differences above 0.18 per image. This measures
hard edges. Differences between frames include real rotation and bobbing.

Also count pixels above 0.40 darkness to catch thinning silhouettes.
The current filter narrows the transition to half a texel and uses
the weighted variance of the four factors to retain contrast. Keep
the gain below the reciprocal of the 0.52 maximum factor range.
Check uniform samples at partial distance fade as well as full contact.

### Arena17 transmission comparison

Hidden 2560×1440 captures with 256² PCF gave the following median pixel
counts across 12 frames. The pairs show opaque → transmitting. Check
both bands since losing the sphere would also reduce the dark area.
Rotation phases differ slightly between runs.

| Backend | Darkness (0.09, 0.30] | Darkness above 0.40 |
| --- | ---: | ---: |
| Metal | 3696.5 → 34279.5 | 41132.5 → 6676.5 |
| MoltenVK | 5266.5 → 27904.5 | 13530 → 3058.5 |

Background ABBA timings use different counter scopes. Compare within
each row only. A uses opaque glass and B uses the transmitting shell.

| Backend | GPU interval | A → B (ms) |
| --- | --- | ---: |
| Metal | Animated cascade depth, sum of stage medians | 0.086 → 0.136 |
| MoltenVK | Opaque through depth | 0.955 → 1.022 |
| MoltenVK | Total measured GPU interval | 4.422 → 4.616 |
| WebGPU | Chromium canvas pass | 3.209 → 3.183 |

Metal ran four 15 s legs at a 120 FPS cap with 19 paired one-second
windows matched within 3% GPU frequency and 3 °C. MoltenVK ran four
600-frame legs without frequency matching. Chromium ran four 200-frame
legs at 1280×720 with the same atlas allocation in both variants.
Its canvas timing excludes offscreen depth copies and presentation.
The small canvas difference is inconclusive. OpenGL built but failed
at GLimp_Init on this Mac, so visual and timing checks remain open.

### Opaque sphere baseline before transmission

Hidden arena17 captures at 256² with the opaque sphere casting gave these
medians across 12 frames. Each pair compares point sampling with the
current filter. Use a separate control for each backend.

| Backend | Pixels above 0.40 | Hard edges | Pixels changing by over 0.18 between frames |
| --- | --- | --- | --- |
| Metal | 41082 / 41132 | 2458 / 1111.5 | 2214 / 1810 |
| MoltenVK | 12559 / 11138 | 4437.5 / 1821 | 1152 / 804 |

Removing the sphere reduced dark coverage to 6694 on Metal and 2428
on MoltenVK with the current filter. Reject that configuration even if
it lowers the edge count. Animation phases differ between launches.
The lower-floor count stayed zero on both with the sphere restored.

### Initial linear PCF experiment

In a hidden Metal replay the median edge count fell from 987 without
glass at 256² to 159.5 with four comparisons. A 512² near cascade
with the same filter gave 219.5. That trial retained 256². The Metal
512² experiment padded all depth array slices even though only the
nearest world and model layers used the larger viewport.

MoltenVK at 256² went from 684.5 to 232.5 hard edges. The two backends
still differed in projected coverage. Across consecutive captures the
median count of pixels changing by over 0.18 went from 2632 to 2674
on Metal and 1862 to 1680 on MoltenVK. These short runs cannot isolate
flicker from the motion of the cross.

Metal world fragment medians across 13 matched one-second windows
(within 3% GPU clock, same thermal state, within 3 °C of baseline)
were 0.966, 1.010 and 1.002 ms for point 256, PCF 256 and PCF 512.
Near model depth fragment medians were 4.5, 4.5 and 5.1 microseconds.
MoltenVK opaque_to_depth in a separate 256² point/PCF/PCF/point run
averaged 0.924, 0.839, 0.833 and 0.827 ms over 600 frames each.
The first leg was slow and clocks were unmatched. Do not infer a
speedup or compare those intervals directly with Metal fragments.

### Caster buffers

Vulkan packs world and opaque model depth side by side above the shell tile. Its point pass reuses the previous view's CSM caster buffers.
A face touched by a model is dirty now and stays invalid for the next
view, so moving away also clears the old silhouette. Only untouched
faces retain static depth. The shared selection, bounds and draw range
policy lives in render_shadow.h.

Metal, OpenGL and WebGPU consume the same indexed mesh, face
matrices and revision numbers. A backend that missed a submission can
replay all pending faces. The near plane is 4 world units. The stored
depth is 1 − 4 / distance along the major axis. The receiver applies the
world-space bias before converting to this depth.

* Metal renders directly into private Depth32Float array slices.
* OpenGL uses the translated Vulkan depth vertex shader with an identity
  entity transform. The GL projection converts Y and clip Z. Pixel pack
  writes a GPU buffer bound as a lighting SSBO. A driver may serialize
  that copy even though the CPU never maps the data.
* WebGPU renders into a depth32float attachment and copies each changed
  face to the reserved tails of both lighting buffers. A warm static face needs
  no copy. The browser host and WASM use bridge ABI 15.

Vulkan uses a finite far plane and its own point receiver filtering.
Cross-API pixel identity has not been established.

Use `--model-sweep` to capture world-only CSM, CSM with animated
casters, and the combination with one point shadow. The default run
compares caster culling off and on with warm depth at K=1 and K=4.

## Historical model and resolution sweep, 2026-12-15

These measurements predate the fixed 128² point faces and unified CSM.
Portable storage at the time reserved 256² per directional tile.

Native arena1, 1280 × 720 window, 2560 × 1440 drawable, two test lights
of radius 300, height 55, K=1. Visor in third person. 650 frames per
setting with profiling. The second run reversed the order. Chromium used
arena17 at 1280 × 720, K=4, radius 800, 200 frames per size.

| FPS | 64 | 128 | 256 |
|---|---:|---:|---:|
| Metal | 177.8 | 179.8 | 167.4 |
| Metal reverse, presentation limited | 120.0 | 120.0 | 120.0 |
| Vulkan | 242.5 | 251.0 | 234.6 |
| Vulkan reverse | 237.7 | 239.3 | 239.6 |
| WebGPU | 95.7 | 94.5 | 93.8 |

Vulkan point-pass medians in ms were 0.068 / 0.066 / 0.084 and
0.064 / 0.063 / 0.064 on repeat. These runs cannot establish a reliable
FPS ranking. Model switches affected floor pixels on all three measured
backends. With point shadows off, the arena1 indoor Vulkan view was
identical with CSM on and off. OpenGL 4.6 lacked a local GPU test.

## Earlier static GPU depth measurements, 2026-12-15

Arena1 at 1280 × 720, four synthetic lights of radius 800, fixed camera.
Each entry is 650 frames divided by elapsed wall time between log markers.
These are whole-client throughput figures with profiling enabled.

| Backend | Lights selected | Off (FPS) | Full refresh | Culling only | Warm cache + culling |
|---|---:|---:|---:|---:|---:|
| Metal | 1 | 466.6 | 456.8 | 460.7 | 452.3 |
| Metal | 4 | 466.6 | 411.4 | 408.8 | 464.6 |
| Vulkan | 1 | 354.4 | 316.1 | 294.4 | 349.7 |
| Vulkan | 4 | 354.4 | 274.5 | 276.4 | 351.4 |

At four lights Metal submitted 393,648 triangles for full refresh,
285,054 with culling, and zero with 24 warm hits. The extra draw calls
(24 to 47) made culling alone a poor predictor of FPS. Vulkan shadow
timestamps were 0.448, 0.423 and 0.002 ms respectively. Metal CPU planning
took 1, 17 and 0 microseconds at timer precision. It previously included
software rasterization, so that change cannot quantify GPU time saved.

Both native runs passed decoded-pixel comparisons for each budget in
the completed sweep. An earlier Metal K=4 culling comparison differed
at 101.4 dB PSNR. The discrepancy did not recur on the repeat. OpenGL
4.6 was unavailable locally. Only build, shader and host checks ran.

Chromium WebGPU on arena17, 200 frames at K=4, measured 99.6 FPS with
full refresh, 100.7 with warm cache and 100.3 with shadows off. The prior
CPU path measured 82.8, 97.9 and 99.8 respectively. The extra WebGPU
depth submission precedes the scene timestamp interval, so use elapsed
FPS for that comparison. Cached and full frames matched exactly and
the unshadowed control differed. A repeat on the final WASM build measured
99.9, 99.4 and 100.2 FPS respectively, again with 24 warm hits and exact
cached/full pixel equality. The camera remained stationary in both runs.

## Earlier CPU rasterization baseline

Arena1, 1280 × 720 window, fixed camera, four synthetic lights with radius
800. The budget is the number selected from those four. Vulkan figures are
medians of three 200-frame GPU averages. Metal figures are medians of 650
CPU samples. Values in milliseconds.

| Producer | Budget | Full refresh | Culling only | Warm cache + culling |
|---|---:|---:|---:|---:|
| Vulkan GPU | 1 | 0.146 | 0.113 | 0.003 |
| Vulkan GPU | 4 | 0.541 | 0.484 | 0.003 |
| Metal CPU | 1 | 1.110 | 0.692 | 0.001 |
| Metal CPU | 4 | 6.007 | 4.784 | 0.001 |

The first pre-change Vulkan sweep measured 0.003, 0.171, 0.415, 0.655
and 0.756 ms for off and K=1–4. Later full-refresh runs differed, so use
paired controls from the same run. At K=4 the final Vulkan whole-frame
GPU medians were 3.211 ms for full refresh and 3.337 ms for warm cache.
A cheaper pass does not establish an end-to-end speedup.

## Shared page residency

The fixed atlas and the irradiance producer use the same bounded banks in
`src/engine/qcommon/wired/core/vpage.h`. A bit identifies a physical slot within
a bank. Only the producer knows its world-space key, GPU buffer and fence.
Each point-light slot has six fixed pages. Changing the projection drops all
six. A moving caster keeps its affected faces dirty through the next draw.

Each irradiance flight owns a separate raw bank. Backends that retain output
layers (currently Vulkan) also cache exact page and mix variants. Lit and
baked results have distinct eviction ranges so toggling a mix can reuse both.
A miss uses an empty layer first, then the least recently used eligible layer.
Partial strips stay private until the final fence retires with a matching
revision. An editor change discards affected raw and lit entries and keeps
baked entries. There is no allocation on the frame path for this metadata.

Exercise the shared policy with `vpage_contract`, then run
`tests/shadow-cache-benchmark.py` with `--light-cache-refill` and
`--light-cache-stress` separately. The refill run exercises repeated
mix changes. The stress run changes mixes and reloads the world while jobs
are pending. Warm-cache frame times alone cannot establish eviction cost.
