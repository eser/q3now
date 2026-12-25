# GTAO comparison

The shared renderer default is `r_ao 1`. An explicit `r_ao 0` is archived and
takes effect at a frame boundary. Radius, intensity, quality and the cheat-only
debug view also apply live. Use `--live` to start disabled, enable the debug
route, turn AO back off, then apply each requested state after map load.
Vulkan also switches `r_asyncCompute` off and back on before capture.
All changes run before capture and GPU timing. The probe rejects latched controls.

Use a private native probe built with `tests/mac_probe_build.py` and matching
renderer libraries. The probe must honor `WIRED_TEST_HIDDEN=1`. WebGPU uses
Chrome headless shell and a current browser content manifest. Never treat
a failed renderer launch as a sample from another API.

```sh
python3 tests/ral_gtao.py --engine build/gtao-bin/wired-probe.arm64 --output build/ao --apis vulkan metal
python3 tests/ral_gtao.py --engine build/gtao-bin/wired-probe.arm64 --output build/ao --apis webgpu --chrome "$CHROME_HEADLESS_SHELL"
python3 tests/ral_gtao.py --engine build/gtao-bin/wired-probe.arm64 --output build/ao-reverse --apis vulkan metal --modes on off
python3 tests/ral_gtao.py --output build/ao --repeat build/ao-reverse --report
```

Run OpenGL separately with `--apis opengl` on a GL 4.6 host with a hidden
probe. Set `--scale 1` on a non-Retina host. Check physical capture dimensions
and viewpos before comparing machines. The report requires ffmpeg. It compares
RGB bytes excluding the outer 70 rows at 720p or 140 rows at 1440p to avoid HUD timers.
Use `--resolution 2560x1440` on all capture invocations for QHD. The harness
disables custom scene scaling, checks PNG dimensions and requires the Vulkan
render, capture and output domains to agree. Use separate output directories
for each resolution.
At 2560×1440 the static arena17 comparison includes an unscaled wall crop
and mean 8-bit luma for the 400×64 region at (0,420). Compare the disabled
frames first to isolate lighting differences that persist without AO.
The upper ledge in arena17 sits over the vertical metal wall. With
`r_shadowModels 0` and AO off, toggling CSM must not apply a second world
visibility factor to the baked wall. The control crop at (0,420) is below
the upper edge. Check the lower platform separately with model shadows on.
Inspect the full images for remaining transient content.

The three modes launch separate clients to isolate their timing windows. The normal result uses the previous resolve in the world pass.
The history stores linear view depth with visibility. The prepare pass
reduces 2×2 blocks to a far-biased half-resolution depth level and packs
validated visibility in the second RG16F channel. This costs an additional
0.88 MiB at 1280×720 or 3.52 MiB at 2560×1440. Taps at least eight pixels away use this level.
GPU timestamps can include synchronization between passes. The Vulkan
horizon workgroup stages the depth samples between adjacent pixel centres,
including a left and top border. Raster adapters use the same integer offsets
with hardware texture caching. The adaptive radial count is selected before
the slice loop without changing the full search radius.

The common camera transform projects current view positions into the previous
frame. With identical view axes, position and projection, the prepare shader
reads the same pixel directly and still rejects depth mismatches. Otherwise
it derives camera motion vectors from depth and samples
the previous pixel at the reprojected coordinate. It rejects behind-camera
and off-image samples, normalized motion of 0.1 or more and depth differences
of at least the smaller of 2% of previous view Z and 15% of the AO radius.
Cold starts and rejected samples use all directions. Valid samples alternate
two direction sets, with at least two slices per frame. History contributes
60% of the visibility residual clamped to ±0.12.

Where history exceeds 0.998 and both depth second differences are less than
0.02% of view Z, use at most two radial steps. Keep the full radius. Test
thin occluders during turns as well as stationary views.

The separate world material lookup still samples the last resolve at the
current pixel and fades it between 2.5% and 12% relative depth error. The
prepare pass does not include independent object velocities. A camera sweep
cannot rule out ghosting on moving objects or coplanar surfaces.

Pass `--baseline build/ao-final` to compare against a previously generated
static metrics.json. Vulkan logs prepare, horizon and denoise deltas on the graphics queue.
Older two-lane captures include preparation in the horizon time. Metal samples every 32nd frame when supported, from the start of the
prepare vertex stage to the end of the filter fragment stage. A busy
counter buffer skips the next sample. Metal also records the fragment interval
of each stage separately. These exclude vertex processing and inter-pass gaps. WebGPU uses the existing pass timestamp
pairs on the canvas encoder. Only a complete, ordered prepare, horizon and
resolve sequence contributes to its span. The span can include inter-pass
synchronization. WebGPU render pass intervals can overlap on tile GPUs.
Use the span for comparisons and never add the individual intervals. Missing or invalid timestamps leave the measurement absent.
Never substitute the total frame delta for the isolated GPU span.
Use `--web-build` with a private copy of the WASM, JS and browser-content
when another build may overwrite the default output. Run each backend
serially to avoid GPU contention.

On macOS, build the optional lab sensor with
`clang -framework Foundation -framework IOKit -lIOReport tests/mac_gpu_clock.m -o build/gpu-clock`.
Pass `--sensor build/gpu-clock` on both capture runs. The sensor runs in
a separate process. Keep complete one-second intervals within the timed
window using the final native frame bucket or last browser submission.
The raw clock.csv includes warmup. Reported MHz and system CPU load
exclude warmup. Use the reversed run to find comparable frequencies and
check thermal state and sample counts in metrics.json. Do not interpret
unmatched frame deltas as isolated shader cost.

Use a separate output directory for a turn. Add `--turn --maps arena1
--modes off on` to each capture invocation and pass that directory to
`--motion` when generating the static report. The camera holds +right at
24 degrees per second of simulated time. Captures precede timed frames.
Check for a change in yaw in the viewpos logs. Compare the arch and torch
edges. The report links an amplified absolute RGB difference that also
includes incidental changes in HUD or animation.

Legacy lightmaps combine direct and diffuse indirect energy. Limit the
albedo-dependent multi-bounce correction to a 50% share of the lightmapped
term before emission, additive lighting and fog. Reduce that share smoothly
from 50% to 20% as baked luminance falls from 0.22 to 0.02. This is a heuristic.
The environment specular term still uses scalar visibility. Vulkan additionally
marches toward the sun on facing receivers if directional contact is enabled.

With AO enabled, debug forces evaluation and replaces the scene with filtered visibility. Differences
in the output path mean the total GPU time delta is not an isolated pass
timer. Use the individual lanes in metrics.json only when all stages are present. Native results may be presentation limited. Metal samples
a subset of command buffers, while the browser measures GPU timestamp pairs.
Compare within each backend.

## Shader maintenance

Run `python3 src/engine/render/ral/backends/generate_gtao.py --check` with
glslangValidator on PATH and Naga at build/naga or pass `--naga PATH`.
Omit `--check` to regenerate. The forward adapters use the Vulkan horizon
integral, depth normal and bilateral weights. The horizon kernel reads device depth directly at even pixel centres.
The search uses integer pixel offsets. Below 10 and 24 pixels of projected
radius the radial step count is capped at two and three respectively. The
world-space search radius is unchanged. The full-size
bilateral filter keeps samples within two pixels on each axis, giving 9,
6, 6 and 4 taps over a 2×2 block. The half-size intermediate stores one
RG16F pair per sample. Raster shaders use the same fixed bounds and parity masks to allow unrolling. Vulkan stages a
10×6 input tile per 16×8 output group and masks the unused taps in a fixed
loop. All lanes reach the barrier, including partial edge groups. For each axis the normalized filter factors out the common odd-pixel
spatial weight and uses exp(-0.72) for even-pixel neighbours. A matching
threshold correction keeps the rejection criterion unchanged. The resolve
returns full visibility at the 65000 depth sentinel.
The legacy diffuse curve increases midrange contact
contrast before albedo compensation. A scalar gain after bounce preserves
the ratios between RGB channels and both visibility endpoints. Vulkan uses reversed depth. The forward variants adapt
projection and coordinate origin before applying the same formulas.
The GPU oracle checks both channels against a scalar reference at even,
odd and one-pixel extents. It also exercises the translated depth reduction
on a 19×9 depth step, with cold, matching, shifted, cut and rejected history. Refresh the portable shader catalogs when
changing SPIR-V and run `ral_gtao_denoise_gpu_contract`.

For the arena17 wall, run the same 2560×1440 command again with
`--maps arena17 --modes baked steady` and optionally
`--apis vulkan --maps arena17 --modes unpacked` before reporting. These
diagnostics keep AO off, changing only r_lightCache, r_lightCacheTemporal
or r_mergeLightmaps respectively. Compare against off, never against on.
The report samples x=0..399, y=420..483 in 8-bit grayscale and keeps
these controls out of performance pairs. Use a fresh directory per build.
