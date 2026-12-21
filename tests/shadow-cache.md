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
Three texel-snapped directional cascades use separate world and model layers
at 256² with half widths 192, 768 and 3072. The indoor model layer can
darken a floor even under a roof. All four use the same camera snap and projection.
The world and near model visibility factors are 0.88 and 0.48 respectively.
The shared `ral_csm.glsl` rejects a model projection when the nearest
world depth lies between the caster and biased receiver. Keep contact
shadows when that depth belongs to a roof above both. A single world
depth cannot resolve every intermediate floor under a roof. Fade the
model factor to 1 over 80–112 units along the light to bound leakage.
Point lights are unchanged.

For the arena17 regression, use CSM and model shadows with no synthetic
lights. Capture the launcher from (300,470,407), pitch 21, yaw 90, then
the floor below from (110,260,90), pitch 14, yaw 90. Wait 40 frames per
view. Compare with a separate model-shadows-off control. At 2560×1440
check x=[200,2250), y=[690,1060) of the lower image. Count grayscale
pixels more than 8 levels darker than the control. Hidden Metal replay
went from 4536 to zero. MoltenVK was zero in both runs at this angle.
The upper launcher still cast a shadow on both. Item rotations differed
between runs, so upper silhouettes need not match pixel for pixel.
Vulkan packs the two layers side by side in each cascade. Its point pass reuses the previous view's CSM caster buffers.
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
Portable storage still reserves space for 256² tiles for the directional layers.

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
`code/qcommon/wired/core/vpage.h`. A bit identifies a physical slot within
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
