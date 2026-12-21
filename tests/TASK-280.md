# TASK-280 · Input and presentation latency

[December 21 · TAA packet reuse, crash and arena checks](TASK-280-macos-taa.md).
Retain the Metal correctness fix. No demonstrated FPS improvement.
Use short reproductions before authorizing another endurance run.

## Arena7 and Metal GPU pass costs · December 21

On arena7, the first synthetic emitter entered solid brush 265 near
camera x=1320. Sweep each test light from the camera with five units
of clearance for the four-unit near plane. Preserve the original position
if the trace is unavailable or starts in solid. This changes the illumination
and potentially the ranking of obstructed test lights. Ordinary game lights
are unaffected. Rebaseline synthetic comparisons on both sides of a change.

Hidden 2560×1440 replay, four radius-800 lights, height 200, two shadow
slots, fixedtime 8, yaw -90, eye (1352 - 2i, -1376, 51), i=0..31.
Using the arena17 grayscale crop below, peak adjacent mean change fell
from 17.66 to 0.39 on Metal and 15.84 to 0.54 on MoltenVK. The absolute
floor brightness changed. Compared with clipping alone, final mean absolute
grayscale differences over all frames were 0.225 and 0.121 respectively.
These captures include moving content and do not establish pixel identity.

M4 Max on AC, hidden arena1, 2560×1440, HUD and weapon on, 250 cap,
15 s SDL replays with Metal pass counters. Both variants used clipping.
Reject forced light loop expansion, compute pipeline limits and history
tap unrolling after inconsistent results. Keep independent static and
dynamic depth reads with a minimum comparison. Keep the resolve colour
tile in the input RGBA16Float format (800 instead of 1600 bytes), expanding
before arithmetic. Depth and accumulation stay FP32.

Final then reference, nine matched one-second windows (within 3% GPU
clock, same thermal state, within 3 °C, no CPU filter). Sample medians
in ms. The background client ran near 120 FPS. No display latency inference.

| Build | MHz | World fragment | TAA motion | TAA resolve | Full run client FPS |
|---|---:|---:|---:|---:|---:|
| Reference | 633 | 1.4531 | 0.0932 | 1.2855 | 120.001 |
| Final | 647 | 1.3515 | 0.0918 | 1.1816 | 119.762 |

Do not attribute the full between-run difference to the shaders.
Two separate same-frame history replays substituted the packed kernel
for the diagnostic control, retaining all stores. Alternate dispatch
order and use the same read slot. Median paired ratios were 0.9870
and 0.9855 (106 pairs each). Both orders favored packing in both legs.
The world change also reduced matched medians in two screening pairs
(1.4551 to 1.3705 and 1.4337 to 1.3724 ms). No foreground tests.

## Shadow selection and MoltenVK crash follow-up · December 21

Reproduced the floor pulsing with four white test lights of radius 800
and two shadow slots. At fractional camera positions, subtracting world
coordinates perturbed equal scores. Slot stabilization only runs after
selection, so it could not prevent a different pair from winning.
Keep submission order for scores within 10 ppm, including at the cutoff.
The shared selector now keeps the same pair through 1,000 fractional
steps from the arena17 start (496 membership changes before, zero after).
The frontend regression also checks that a 0.1% advantage still wins.

Hidden Metal and MoltenVK replays used arena17, arena1 and arena7 at
2560×1440. For the walking check, set fixedtime 8, wait 30 frames,
capture 48 consecutive game screenshots, +moveright at index 3 and
-moveright at 41. For arena17 start at 488 -968 378, yaw 90. Convert to
160×90 grayscale with ffmpeg. Measure the maximum adjacent change of
the mean in x=[0,87), y=[52,81) on the 0–255 scale.

| arena17 | Before | After |
|---|---:|---:|
| Metal | 13.30 | 0.35 |
| MoltenVK | 12.94 | 0.44 |

In arena1, count pixels across rows [14,82) where both neighbors differ
by more than 15 from the middle sample but less than 6 from one another.
The peak per triplet fell from 1418 to 30 on Metal and 88 to 30 on
MoltenVK. Motion affects this heuristic. Endpoints varied slightly.
Arena7 had different spawns. A brightness step persisted under moving
synthetic lights. Its cause remains unverified. With test lights off,
CSM and model shadows on, all six 36-frame moving and firing captures
completed without a crash. No comparable persistent step was evident
in the sampled arena7 crop. Screenshots serialize work and do not qualify
as timing or asynchronous presentation evidence.

Both fire1 and bias11 crashed inside presentCAMetalDrawable with two
images and split off. Remove the two-image override from the client
and private probe. The legacy r_asyncPresent 2 clamps to 1. Keep the
normal frames-in-flight plus one request, subject to surface limits.
From build, run python3 -B ../tests/mac_benchmark.py guard NEW_LABEL
for two hidden 10 s replays, split off then on. Both must negotiate
three images. This avoids the observed trigger. The precise MoltenVK
object lifetime fault remains unproven.

## macOS benchmark profiles

Use **background** by default. Keep long trials off unless explicitly requested.
From the configured Ninja build with the existing task280 assets and sensor,
run the following commands. Replace metal with vulkan for MoltenVK.
Use new labels for each build. WIRED_TEST_SENSOR overrides the local
./lens-review/drawABBA/system path.

```sh
ninja wired.arm64 wired_metal_arm64.dylib wired_vulkan_arm64.dylib
python3 -B ../tests/mac_probe_build.py
python3 -B ../tests/mac_benchmark.py screen base1 --api metal
# After the change, rebuild the three targets and private probe as above.
python3 -B ../tests/mac_benchmark.py screen candidate1 --api metal
python3 -B ../tests/mac_benchmark.py screen check1 --api metal --profile foreground --compare base1 candidate1
```

Each screen consists of two 15 s replays plus loading and warmup. Only the
private wired-probe.arm64 uses the window changes. Background requests
prohibited macOS activation, a hidden non-focusable SDL window and no
frontmost AppleScript. Reject frames without hidden status or with input
focus. Keep normal rendering, synthetic aim and fire, HUD and weapon checks.
Frame row field 9 is 2 for hidden, 1 for focused, 0 for invalid.
Thread CPU covers command to submission. Slot and drawable waits are
elapsed times. Missing samples mean unavailable. Do not compare hidden
client FPS directly with focused FPS. Focus-dependent pacing paths can be
inactive and the compositor may throttle hidden drawables. Hidden summaries
omit displayed FPS and input-to-display metrics, even if callbacks fire.

Foreground requires explicit comparison and a matching candidate executable
and renderer. Match at least five non-reused one-second intervals per leg
across all four AC runs (CPU ≤20%, GPU frequency spread ≤3%, same thermal
state, within 3 °C of the anchor). Both pairs must improve the same metric, FPS by ≥5%,
frame P99 by ≥10%, or mean command-to-submit thread CPU by ≥10%.
Allow at most 1% FPS loss and 3% P99 increase. Passing admits one focused
15 s trial. Only that profile joins actual presentation timestamps to
input. Historical focused runs below predate these defaults.

December 21 validation on the internal 120 Hz display at a 250 FPS cap
produced 120.005/120.010 client FPS on Metal and 119.974/119.981 on
MoltenVK. Each hidden leg recorded 600 yaw changes and 24 attack edges.
Excluded a separate MoltenVK run on a power transition. Identical Metal
inputs failed the gain check. The MoltenVK comparison lacked enough
matched low-load intervals. No foreground window was requested.

## macOS visibility follow-up · December 21, 2026

[MoltenVK floor flicker, Metal counters and 600 s ABBA](TASK-280-macos-visibility.md)
covers the camera-turn regression and 217 matched windows per leg.
Keep three images on MoltenVK. Forced two-image presentation crashed
even with split disabled. Both renderers missed the pacing and latency
targets. Keep the Windows regression handoff and existing controls.

## macOS low-load follow-up · December 21, 2026

[Metal System Trace, guarded split presentation and ABBA results](TASK-280-macos-quiet.md)
cover four 600 s trials and 146 comparable low-load windows per leg.
The worst full-run frame took 23.977 ms. Metal had lower input latency,
MoltenVK higher throughput. Keep the four controls and the Windows
handoff. The Apple two-image guard is independent of the three-image
benchmark path.

## macOS stall follow-up · December 21, 2026

[AC ABBA and stall breakdown](TASK-280-macos-stalls.md) shows 106 matched
sensor intervals per arm at 446–450 MHz. Neither backend met 250 FPS
or sub-6 ms mean and P99. Slot reuse dominated the worst MoltenVK
interval in both ten-minute runs. The original 122.814 ms event remains
unattributed. Keep the four controls and the Windows regression handoff
below. Windows validation runs on the separate device.

## macOS SDL replay

December 20–21, 2026. **The 250 FPS and sub-6 ms gate failed.** Keep
the four diagnostic controls. Do not promote the Windows defaults on Mac.
[All 44 accepted runs](TASK-280-macos-results.md) include frame percentiles,
SD, median step, hitches, receipt losses, input counts, minutes and stage
timings. [Earlier Metal work](TASK-280-metal.md) includes the AC-controlled
cold/hot comparison, pass counters and rejected experiments. Its synthetic
sample times and the older 5.334/7.847 ms estimates cannot serve as this
baseline.

### Setup and evidence

Mac16,6, M4 Max 40 GPU cores, macOS 27.0.1 (26A434), internal 120 Hz
display, AC power mode 0. Release arm64 Ninja build based on dfb8d6a67
plus local TASK-280 work in the existing development tree. The baseline
uses the instrumented client with all four controls off (F00/F01).
It does not isolate the overhead of the port from an untouched binary.
The initial mixed-rate series preceded the final reset and feedback
preservation changes. The fixed-weapon series and all long runs include them.

Windowed arena1 at 1280×720 logical, 2560×1440 backing, view
212 2360 82 -45 0, weapon 2, HUD and gun visible, normal simulation,
four test lights, two shadow slots, Forward+ and light cache on.
Metal uses two drawables and display sync off. MoltenVK uses IMMEDIATE
with three images, synchronous present and split present off except for
the specified Q/S trials. The game warmed for 760 frames before replay.
A long Vulkan trial with a two-degree view change was rejected and rerun.
Early capacity trials switched weapons on depletion and were discarded.
The replacement and long trials refill ammo every 20 s without queuing
wait commands. The 10 s verification matched 400/400 and 398/400 moves,
16/16 presses and all releases on both backends. A separate Metal
trial lost focus to Finder and cancelled replay with clean shutdown.

Replay pushes timestamped SDL3 events using the Windows aim schedule.
The client must consume the stamp, change command yaw or assert the
attack bit, complete that command and submit and request presentation
for the same timeline ID. Metal captures that ID at handler registration.
Vulkan carries the image's client ID to the present request and matches
the returned VK_GOOGLE_display_timing ID before slot reuse. Polling,
submission and GPU completion never substitute for a display receipt.
The median of bracketed CLOCK_UPTIME_RAW minus SDL_GetTicksNS samples
aligns the epochs. Worst per-run P99 residual was 625 ns. Raw values
remain unchanged. The replay measures SDL to reported presentation,
excluding peripheral, scanout and pixel response. A press is the command
edge, not proof of muzzle flash during weapon cooldown.

The APIs may report more distinct presentation times than physical
refreshes with sync disabled. At 120 Hz a full refresh is 8.33 ms.
These data do not prove that 240 distinct complete frames reached the
panel each second. Duplicate presentation times are ambiguous and zero
receipts have no measured display. Actual physical drops need independent
display evidence. High-rate motion can merge before command generation.
Only the last uniquely identified stamp qualifies. The dense rows under
95% coverage are diagnostic and cannot qualify the latency goal.

### Final 600 s renderer ABBA at 250 FPS

All four controls enabled. Latency pairs give mean and P99 in ms.
All twelve endurance runs passed both 95% matching gates, included
1,196 releases each, and stayed on AC in focused play.

|Trial|Client FPS|Present/s|Frame P95/P99/P99.9|Motion|Primary|≥8 ms|
|---|---:|---:|---|---|---|---:|
|Metal A1|242.882|242.883|6.547/8.464/11.384|9.009/17.942|10.369/18.077|2423|
|MoltenVK B1|246.729|246.178|5.214/6.188/8.168|19.766/30.769|19.889/28.529|178|
|MoltenVK B2|246.936|246.450|5.259/6.182/8.317|19.785/30.653|19.921/29.712|189|
|Metal A2|243.254|243.252|6.559/8.453/10.867|8.902/17.444|9.363/18.876|2451|

The Vulkan request-to-display mean alone was 17.34–17.40 ms versus
5.68–5.71 ms for Metal. Command-to-submit was about 1.00 ms versus
1.81 ms. These intervals can overlap. They cannot separate GPU execution
from compositor waiting. The Windows RTX 4070 Ti results in the next
section used different hardware, presentation APIs and input injection.

### Decisions and next investigations

- At 250 FPS, F00/F01 delivered 242.23/248.59 FPS. Admission alone
  delivered 240.04/247.16. F08/F09 with all controls delivered
  240.66/247.11. The 500 cap yielded 271.16/274.11, uncapped
  243.85/258.19. Capacity varies with operating conditions. This series
  has no matched GPU frequency evidence. Avoid attributing the entire
  difference to the limiter. No FPS counter smoothing was applied.
- Spread had no consistent win. Metal movement P99 was 24.45–24.61 ms
  off and 24.73–25.36 on. Vulkan was 30.74–31.02 off and 30.78–30.80 on.
  Metal ran much slower in L00–03 than in L08/11. Separate thermal,
  scheduling and renderer effects before changing defaults.
- Q reduced Vulkan motion mean from 19.69 to 11.05 ms with async
  two-image presentation. S isolated two synchronous images, lowering
  motion from 20.37 to 10.57 ms and primary from 21.26 to 9.73 ms.
  Frame P99 worsened from 6.12 to 7.26 ms and FPS fell from 246.90
  to 244.53. Keep this experiment private. Do not force a swapchain
  change or enable async by default.
- L00's 63.890 ms frame spent 62.762 ms between command and submit.
  The worst L01–03 intervals spent 56–58 ms before sampling. Uncapped
  Vulkan F13 peaked at 122.814 ms, including 122.492 ms between command
  and submit. Capture CPU scheduling, drawable acquisition, fences and
  GPU execution around these intervals before attributing a cause.
  Recheck HUD uploads, pipeline changes and allocation churn with pass
  counters on the same replay. These runs did not isolate those costs.
- Keep admission separate from input timing. A no-input comparison and
  motion-only comparison remain prerequisites for consolidation. Preserve
  OpenGL's calibrated Windows phase. WebGPU still reports canvas backlog
  and follows browser callback deadlines without enabling native wake.
  No new Windows or WebGPU performance claim follows from the Mac run.
- Windows handoff: rebuild on this revision, verify all four defaults
  and live toggles, focus/resize resets, OpenGL phase and Vulkan busy-slot
  handling. Repeat the 90 s rates and 600 s spread and renderer ABBA
  trials with PresentMon. Check weapon changes, actual attack edges,
  minute tails, drops and command coverage. Do not remove old cvars.
- Local checks passed the pacing, async drawable, bloom, TAA and
  submission contracts. Two existing Metal checks remain red. The
  runtime shader policy rejects newLibraryWithSource in light page
  creation. OrderedSkyProjection fails its radiance revision assertion.
  Neither check was disabled or relaxed to turn this result green.

## Automatic aim and fire with spread enabled · 2026-12-20

Windows now defaults to `cl_inputWakeSpread 1`. Fresh Vulkan and OpenGL
launches confirmed the default and the runtime toggle after rebuilding.
`cl_inputWake 0` disables early release and clears outstanding recovery.
Leave wake enabled and set `cl_inputWakeSpread 0` to compare the previous
recovery policy. Regular reports, motion pacing, frame admission and
an empty renderer queue are needed for the distributed payments.
Spread also changes OpenGL's target phase at 250 FPS from 375 to 250 µs.

Build 5389a591d with the switches explicitly on, RTX 4070 Ti, 2560×1440,
250 FPS cap, PresentMon 2.6.1. Raw local runs in `build/spread600a/abba`.
Each 600 s trial matched 29,900 moves and 1,196 primary presses to
150,001 presents. All 755 focus windows per trial passed, with zero
drops and zero client intervals ≥8 ms. Recomputed SDL-to-display times
from the replay schedule, SDL ages, QPC timestamps and PresentMon CSV.
This measures synthetic input from SDL through the reported display
event. It excludes physical device and panel delays.

| Trial | Display FPS | Motion mean / P95 / P99 ms | Primary mean / P95 / P99 ms | Motion / primary ≥6 ms |
|---|---:|---:|---:|---:|
| Vulkan A1 | 250.0006 | 4.1827 / 5.0843 / 5.4056 | 4.0232 / 5.0443 / 5.4010 | 10 / 1 |
| OpenGL B1 | 250.0013 | 4.2938 / 5.1876 / 5.4198 | 4.1517 / 5.1603 / 5.4527 | 11 / 1 |
| OpenGL B2 | 250.0012 | 4.3005 / 5.2121 / 5.4312 | 4.1988 / 5.1880 / 5.5718 | 16 / 2 |
| Vulkan A2 | 250.0012 | 4.2155 / 5.1038 / 5.4247 | 3.9969 / 4.9663 / 5.4104 | 9 / 1 |

| Trial | Client SD / median step ms | Frame P95 / P99 / P99.9 / max ms | Worst minute P99 motion / primary ms |
|---|---:|---:|---:|
| Vulkan A1 | 0.2282 / 0.0896 | 4.1567 / 4.4982 / 4.9981 / 5.4671 | 5.7185 / 5.9304 |
| OpenGL B1 | 0.2330 / 0.1135 | 4.2032 / 4.5696 / 4.9836 / 5.6338 | 5.6703 / 5.7441 |
| OpenGL B2 | 0.2271 / 0.1058 | 4.1832 / 4.5371 / 4.9659 / 5.4825 | 5.7066 / 5.7191 |
| Vulkan A2 | 0.2279 / 0.0906 | 4.1586 / 4.5006 / 4.9917 / 5.4841 | 5.6509 / 5.7728 |

All eight trial P99s and all 80 one-minute P99s passed. The ABBA
comparison varied the renderer with spread on throughout. It cannot
isolate the effect of spread or guarantee the same result on other GPUs.
Use the 600 s command in Hitch and live input checks to reproduce.
Omitting `--input-wake-spread` explicitly selects the old control.

## Follow-up · macOS validation and cvar consolidation

The long-term goal is one user-facing input wake control wherever the
same policy works. Keep the four switches independently testable until
the macOS comparison below is complete. The Windows results alone do
not establish a portable default. Earlier Mac trials used different
input timestamps and cannot qualify this change.

### macOS test plan · see [macOS SDL replay](#macos-sdl-replay)

- [x] Port the Windows-only wake and motion controls and automated aim
  replay to macOS. Reuse the client pacing logic. Verify sparse movement,
  isolated Mouse1 presses and releases, focus loss and clean cancellation.
  The current Windows `--aim-fire` driver cannot run this test on Mac.
- [x] Record the build, Mac model, GPU, OS, power mode, drawable size,
  refresh rate, sync mode and swapchain settings. Keep scene, HUD, weapon,
  warmup and replay identical. Use a 250 FPS cap. Report client and
  displayed FPS separately when the compositor limits presentation.
- [x] Start with focused 90 s runs on Metal and Vulkan via MoltenVK.
  Check wake off, wake only, wake with motion pacing, then add spread.
  Keep frame admission on for these comparisons. Test admission alone
  and all controls off separately. Include 125/500/1000 Hz, irregular
  movement and the first press after an idle period.
- [ ] On each backend run four 600 s automatic aim and fire trials in
  spread off/on/on/off order with wake and motion pacing on. Then run
  Metal/MoltenVK/MoltenVK/Metal with the candidate policy enabled for
  four more 600 s trials. Repeat the Windows comparison on the same
  revision before removing any controls.
- [ ] Require 250 FPS client throughput and **both mean and P99 below
  6 ms** for motion and primary separately in every eligible trial.
  Report one-minute P99s, counts at or above 6 ms, matched versus
  scheduled events (29,900 moves and 1,196 presses per long trial),
  drops, focus, frame SD, median step, P95/P99/P99.9, maximum and
  intervals ≥8 ms. Reject lost focus or less than 95% coverage per
  channel. Investigate regressions against the paired control before
  promotion. Mark missing display evidence as unverified.

### Requirements for every renderer

- Keep input sampling, early release and bounded repayment in the client.
  Report outstanding work through `FrameBacklog` without a blocking wait
  before sampling. Unknown backlog must not grant an early release.
  Preserve GPU admission delays, swapchain limits and the FPS budget.
  Reset stale timing state on focus, renderer or swapchain changes.
- Match SDL events to their own command, submitted frame and actual
  presentation in a calibrated clock domain. Use Metal drawable
  `presentedTime`, MoltenVK presentation IDs and actual times from
  `VK_GOOGLE_display_timing` where available, or PresentMon on Windows.
  Count dropped, unmatched and ambiguous samples separately. Never
  substitute predicted display, GPU completion or submit time for display.
  See [presentation timing](render-profile.md).
- For other native backends, repeat the paired control and candidate
  trials before adoption. For browser WebGPU preserve callback deadlines
  and avoid blocking or spinning. Report only the stages that can be
  measured. Select behavior by verified capabilities and queue state.

### Consolidation after validation

- [ ] Fold `cl_inputWakeSpread` into `cl_inputWake` first if the paired
  tests pass. Check OpenGL's phase change separately from repayment.
  Retain a diagnostic override for regression comparisons.
- [ ] Fold `cl_motionPacing` into the same automatic policy only if its
  independent use with wake off has no measurable advantage. Preserve
  `cl_frameAdmission` as a separate GPU queue control while it benefits
  workloads without mouse input. Test those workloads before considering
  a single master switch.
- [ ] Preserve the off path, migrate old configs and benchmark flags,
  and record effective settings in results. Verify fresh launches and
  runtime toggles on Windows and macOS before retiring legacy names.

## Earlier sparse motion summary

The [50 Hz replay ABBA](#long-sparse-motion-abba--2026-12-19) met the
6 ms mean and P99 goal in all four 600-second trials. The input clock
starts at SDL motion and ends at the corresponding PresentMon display
timestamp. Physical device and panel latency remain unmeasured.

| Renderer | Trials | Matched inputs | Mean ms | Median ms | P95 ms | P99 ms | P99.9 ms | ≥ 6 ms |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Vulkan | A1 + A2 | 8,000 | 4.7891 | 4.8472 | 5.4635 | 5.7339 | 8.4536 | 38 |
| OpenGL | B1 + B2 | 8,000 | 4.8123 | 4.8758 | 5.4933 | 5.7944 | 8.4922 | 40 |

Each row pools the two trials' raw matched samples before computing
nearest-rank percentiles. The Windows client enables frame admission, sparse mouse pacing
and input wake by default. See the [aim and fire ABBA](#ten-minute-aim-and-fire-abba--2026-12-20)
for the wake trade-off. Earlier results below describe the
settings and limitations at the time of each experiment.

[Cross-platform RenderDoc profiling](TASK-280-renderdoc.md) tracks the
per-pass performance and image-quality investigation separately.

## Hitch and live input results · 2026-12-19

Tested `9a55300b893b9d82e0a8b49929d01f94b26a5eca` in MSYS2 CLANG64
Release. Rebuilt Wired, both renderer DLLs and the scheduler helper.
The DLL hashes matched the isolated install in `build/rd280/install`.
Used a temporary high-performance GPU preference on a byte copy of
the client, RTX 4070 Ti, 2560 × 1440 borderless, 250 FPS, swap interval
zero, synchronous Vulkan and native OpenGL. Frame admission and motion
pacing were enabled. The new harness disables the per-frame shadow
profile after loading. Historical runs include different logging costs.
Times below are ms. A pass requires strictly less than 6 ms for the
specified statistic. At least 100 matches are required to judge P99.

### Historical Vulkan A2

Reprocessed `build/longpace1/A2.log` with its JSON and CSV. Interval
6,605 ran from 26.416509 to 26.484166 s (67.6573 ms). It was the only
interval ≥8 ms. Present requests were 67.6865 ms apart. The preceding
request completed on the GPU in 3.6458 ms with another 0.0392 ms to
display. The following request completed in 2.3385 ms with zero extra
display delay. The gap precedes that request. The old trace cannot
distinguish CPU work, a blocking call or descheduling. No scheduler
data from a later trial can establish the cause of this incident.

### Short automated input checks

Local `build/hitch01`, 10 s per run, all 15 focus checks passed per
run. No dropped presents or frames ≥8 ms. Each rate used an eight-second
burst. Send spacing is measured from QPC timestamps. Each moving frame
contributes its latest SDL event. Counts compare observed moving frames
with matched presents. There were no primary presses in these probes.

| API | Pattern | FPS | Frame P95 | P99 | P99.9 | Max | Sends | Send spacing median / P95 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Vulkan | 125 Hz | 250.141 | 4.137 | 4.248 | 4.490 | 4.535 | 1,000 | 8.023 / 8.071 |
| OpenGL | 125 Hz | 250.156 | 4.166 | 4.324 | 4.851 | 5.077 | 1,000 | 8.024 / 8.065 |
| Vulkan | 500 Hz | 250.144 | 4.124 | 4.208 | 4.331 | 4.386 | 4,000 | 2.008 / 2.042 |
| OpenGL | 500 Hz | 250.148 | 4.141 | 4.260 | 4.417 | 4.738 | 4,000 | 2.008 / 2.041 |
| Vulkan | 1,000 Hz | 250.144 | 4.146 | 4.300 | 4.568 | 4.735 | 8,000 | 1.016 / 1.198 |
| OpenGL | 1,000 Hz | 250.144 | 4.147 | 4.304 | 4.619 | 4.784 | 8,000 | 1.015 / 1.203 |
| Vulkan | Irregular | 250.012 | 4.113 | 4.252 | 5.401 | 5.475 | 320 | 18.062 / 69.129 |
| OpenGL | Irregular | 249.997 | 4.158 | 4.285 | 5.379 | 5.925 | 320 | 18.179 / 68.888 |

| API | Pattern | Observed / matched | SDL → display mean | P95 | P99 | P99.9 | Mean goal | P99 goal |
|---|---|---:|---:|---:|---:|---:|---|---|
| Vulkan | 125 Hz | 1,000 / 1,000 | 5.376 | 6.163 | 6.401 | 6.546 | Pass | Fail |
| OpenGL | 125 Hz | 1,000 / 1,000 | 8.181 | 9.221 | 9.415 | 9.525 | Fail | Fail |
| Vulkan | 500 Hz | 1,962 / 1,962 | 5.420 | 6.261 | 6.447 | 6.801 | Pass | Fail |
| OpenGL | 500 Hz | 1,976 / 1,976 | 5.457 | 7.161 | 7.395 | 7.702 | Pass | Fail |
| Vulkan | 1,000 Hz | 1,998 / 1,998 | 5.192 | 6.224 | 6.476 | 6.754 | Pass | Fail |
| OpenGL | 1,000 Hz | 2,000 / 2,000 | 5.065 | 6.196 | 6.435 | 6.611 | Pass | Fail |
| Vulkan | Irregular | 320 / 320 | 6.765 | 8.483 | 8.948 | 9.126 | Fail | Fail |
| OpenGL | Irregular | 320 / 320 | 6.801 | 8.571 | 8.970 | 9.258 | Fail | Fail |

At 125 Hz the mean SDL age at sampling was 0.732 ms on Vulkan and
3.533 ms on OpenGL. The 2.801 ms age difference accounts for almost
the entire 2.805 ms mean latency gap. At 250 FPS, 8 ms is two frames.
`wired_motion_interval` requires at least three, so a two-frame stream
can retain its initial phase. Vary the starting phase before attributing
this difference to the backend. On irregular motion, sampling age
averaged 2.080 / 2.202 ms and rose to 3.887 / 3.775 ms among events at
or above P99 (Vulkan / OpenGL). The post-GPU delay averaged just
0.031 / 0.032 ms. Investigate event polling and command timing first.

### Focused live-input ABBA

Local `build/hitch02/live-abba`. Four 600 s windows with normal spawn
and simulation, HUD and weapon visible, no injected movement. Verified
`bind MOUSE1 "+attack"` in the isolated profile. Physical report rate
unknown. Each trial passed 755 focus checks and used one DXGI swapchain.
The client logs and raw CSVs give the following results. Counts are
observed / matched. Primary requires both a left press and a new attack
command at sampling time.

| Trial | Render FPS | Displayed FPS | Frame P95 | P99 | P99.9 | Max | ≥8/16/32 ms | Drops | Motion | Primary |
|---|---:|---:|---:|---:|---:|---:|---|---:|---:|---:|
| A1 Vulkan | 250.003 | 249.870 | 4.138 | 4.249 | 4.527 | 7.526 | 0/0/0 | 80 | 0/0 | 0/0 |
| B1 OpenGL | 250.001 | 249.825 | 4.146 | 4.298 | 4.626 | 5.809 | 0/0/0 | 105 | 0/0 | 0/0 |
| B2 OpenGL | 250.001 | 249.866 | 4.137 | 4.282 | 4.558 | 5.594 | 0/0/0 | 80 | 6/6 | 0/0 |
| A2 Vulkan | 250.001 | 250.001 | 4.122 | 4.228 | 4.464 | 6.314 | 0/0/0 | 0 | 0/0 | 0/0 |

Only B2 had motion samples, all within 0.51 s near 440 s. Mean
8.139 ms failed the goal (2.015 SDL age + 2.086 sample to present +
4.038 present to display). The empirical P95/P99/P99.9 were all the
maximum, 9.725 ms. P99 goal unscored with six samples. All other motion
goals and every firing goal are unavailable. The live ABBA establishes
frame timing only. There is insufficient evidence to compare physical
input latency or determine how many shots were attempted.

#### Work at the cap

Full-trace stage means include the harness tail. Render is CPU elapsed
through submission. Vulkan slot and acquire are inside render. Present
is CPU time to renderer return. ETW columns use the 600 s display window.

| Trial | Limiter | Server | Render | Slot / acquire | Present | Present → GPU complete | GPU complete → display |
|---|---:|---:|---:|---:|---:|---:|---:|
| A1 Vulkan | 2.468 | 0.037 | 1.425 | 0.005 / 0.003 | 0.045 | 3.392 | 0.026 |
| B1 OpenGL | 1.744 | 0.036 | 1.888 | — | 0.305 | 4.074 | 0.010 |
| B2 OpenGL | 1.737 | 0.036 | 1.893 | — | 0.307 | 4.070 | 0.010 |
| A2 Vulkan | 2.444 | 0.037 | 1.447 | 0.005 / 0.003 | 0.046 | 3.400 | 0.026 |

- OpenGL spent about 0.45 ms more in render and 0.26 ms more in the
  CPU present stage. Compare the HUD and weapon passes in a fixed-view
  capture. Vulkan slot waits and acquire were small on this workload.
- The 265 drops cluster in A1 at 145.58–147.83 s, B1 at 352.96–355.89 s
  and B2 at 562.44–564.60 s. All stayed in hardware independent flip.
  During each cluster, mean request spacing stayed at 4.000 ms while
  displayed spacing rose to 4.65–4.69 ms. Mean GPU-active time changed
  by less than 0.03 ms versus the preceding three seconds. Check display
  cadence and flip behavior separately from CPU hitches.
- Each Vulkan log contains 153,796 pairs of temporal resolve and history
  messages (about 120 MB per log versus 2.3 MB on OpenGL). The harness
  enables `renderer.ral` info. Compare with that channel reduced after
  startup, retaining the initial cache evidence. The measurements do
  not establish that logging caused the historical A2 stall.

### Separate scheduler ETW

The 10 s Vulkan preflight in `build/hitch01/kernel-probe` ran at
250.070 FPS (frame P95/P99/P99.9 4.141/4.289/4.558, max 4.599).
It recorded 67 paired switch spans in the measured window. The longest
was 0.074 ms. The helper reported no event loss in the preflight or any
long run. No trace overflow was reported.

Local `build/hitch02/kernel-abba` used a separate system ETW session
per 600 s trial with the automated 50 Hz phase sweep. The camera,
simulation, draw settings and input differ from the live ABBA. Keep
these results separate. All four trials passed 755 focus checks each,
with zero dropped presents and zero intervals ≥8, ≥16 or ≥32 ms.

| Trial | Render FPS | Displayed FPS | Frame P95 | P99 | P99.9 | Max | Render CPU | Present CPU |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| A1 Vulkan | 250.001 | 250.002 | 4.133 | 4.290 | 4.636 | 5.341 | 1.069 | 0.044 |
| B1 OpenGL | 250.001 | 250.000 | 4.157 | 4.312 | 4.723 | 5.486 | 1.446 | 0.296 |
| B2 OpenGL | 250.001 | 250.000 | 4.177 | 4.343 | 4.736 | 5.594 | 1.455 | 0.296 |
| A2 Vulkan | 250.001 | 250.002 | 4.131 | 4.287 | 4.594 | 5.432 | 1.052 | 0.044 |

| Trial | Motion observed / matched | SDL → display mean | P95 | P99 | P99.9 | ≥6 ms | Mean goal | P99 goal |
|---|---:|---:|---:|---:|---:|---:|---|---|
| A1 Vulkan | 4,000 / 4,000 | 4.750 | 5.465 | 5.746 | 8.596 | 17 | Pass | Pass |
| B1 OpenGL | 4,000 / 4,000 | 4.703 | 5.468 | 5.703 | 6.500 | 8 | Pass | Pass |
| B2 OpenGL | 4,000 / 4,000 | 4.785 | 5.499 | 5.867 | 8.878 | 33 | Pass | Pass |
| A2 Vulkan | 4,000 / 4,000 | 4.750 | 5.436 | 5.705 | 8.973 | 18 | Pass | Pass |

Recomputed means and nearest-rank P99 from SDL timestamps and raw
PresentMon rows. All 16,000 matches reproduced. No firing input was
scheduled. A1 to A2 motion P99 fell 0.041 ms. B1 to B2 rose 0.164 ms.
The 50 Hz result does not generalize to the other rates or live aim.

The table includes only switch-out/in pairs inside the measurement
window. Ready time runs from the first observed wake to the switch in.
Spans without a ready event are unknown and excluded from ready totals.
The maxima can refer to different spans. No individual hitch reached the
threshold for a per-hitch scheduler join.

| Trial | Paired spans | With ready | Off CPU total / max | Observed ready total / max | Hard faults | Disk reads / writes |
|---|---:|---:|---:|---:|---:|---:|
| A1 Vulkan | 3,728 | 913 | 44.146 / 0.9552 | 6.206 / 0.0312 | 424 | 0 / 0 |
| B1 OpenGL | 11,259 | 6,075 | 116.300 / 0.4598 | 35.983 / 0.0550 | 8 | 0 / 0 |
| B2 OpenGL | 10,583 | 5,542 | 103.052 / 0.1677 | 33.189 / 0.0444 | 8 | 0 / 0 |
| A2 Vulkan | 3,753 | 905 | 43.738 / 0.8188 | 6.123 / 0.0268 | 429 | 0 / 0 |

OpenGL had more switches and observed ready time. Even the largest
observed ready delay was only 0.055 ms. Vulkan had more hard-fault
markers, with no 8 ms hitch. Aligning the scheduler QPCs with the first
subsequent timestamped log line uncovered a repeatable pattern. The
median interval between faults was 1.40 s on Vulkan and 71.20 s on
OpenGL, but the median log growth was approximately 256 KiB on both
(262,189 / 263,090 / 263,098 / 262,180 bytes in ABBA order). Test the
logging hypothesis by reducing temporal output while keeping ETW and
the scene fixed. The helper captures no filenames or stacks. These
correlations cannot explain the old 67.6573 ms gap.

Repeat the live input check with verified motion and
isolated presses before comparing firing or drawing conclusions about
device rate. Hold the view fixed when testing logging and HUD costs.

### Automated aim and primary input · aim90c

RTX 4070 Ti, 2560×1440, 250 FPS cap, 90 seconds per API. The previous
wait loop held +attack behind quit. With the frame-count exit enabled,
the following SDL events matched unique replay sends within 10 ms.
Windows denied ETW access. These times end at client sampling and do
not establish either 6 ms display goal. The earlier movement-only
PresentMon data cannot be paired with these runs.

| API | Input | Matched / sent | Mean ms | P95 ms | P99 ms |
| --- | --- | ---: | ---: | ---: | ---: |
| Vulkan | Motion | 4399 / 4400 | 0.1534 | 0.3379 | 3.7864 |
| Vulkan | Primary | 176 / 176 | 2.2609 | 4.0408 | 4.0986 |
| OpenGL | Motion | 4400 / 4400 | 1.6554 | 4.5171 | 5.5428 |
| OpenGL | Primary | 175 / 176 | 2.4606 | 5.1092 | 5.8926 |

| API | FPS | Frame P95 ms | P99 ms | P99.9 ms | Max ms | ≥8 / ≥16 / ≥32 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Vulkan | 249.91 | 4.2943 | 4.4685 | 5.2641 | 29.3305 | 2 / 2 / 0 |
| OpenGL | 225.13 | 6.2778 | 6.6804 | 6.7159 | 6.8264 | 0 / 0 / 0 |

### Automated aim and primary input with PresentMon · aim90d

Same RTX 4070 Ti setup and replay as aim90c. Each focused 90-second
window used its own SDL timestamps and PresentMon QPC display matches.
PresentMon reported no native input ages. These figures measure the
display of the command frame, excluding device latency. No muzzle flash
or physical display response was measured.

| API | Input | Matched / sent | Mean ms | P95 ms | P99 ms | ≥6 ms | Mean / P99 <6 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| Vulkan | Motion | 4400 / 4400 | 5.2874 | 6.1747 | 8.7089 | 436 | Yes / No |
| Vulkan | Primary | 176 / 176 | 7.3358 | 9.8426 | 10.2006 | 144 | No / No |
| OpenGL | Motion | 4400 / 4400 | 11.4623 | 16.2426 | 17.0141 | 4226 | No / No |
| OpenGL | Primary | 175 / 176 | 12.3820 | 16.4457 | 16.8299 | 175 | No / No |

Vulkan averaged 249.996 FPS and OpenGL 225.242 FPS. Neither run had
dropped presents or frame intervals ≥8 ms. Across all presents, mean
present-to-display was 3.694 ms on Vulkan and 7.685 ms on OpenGL.
Present-to-render-complete accounted for 3.673 and 7.683 ms respectively.
Investigate OpenGL queue depth and GPU work separately. Vulkan primary
events averaged 2.255 ms before client sampling versus 0.143 ms for motion.

### Early input release and sky specialization · aim90f through aim90h

Windows elevation timed out for aim90e. The following focused 90-second
trials ran without PresentMon on the same RTX 4070 Ti at 2560×1440.
Each row matched 4,400 motion events and 176 primary presses to the
replay within 10 ms. The input measurements end at client sampling.
These client-only runs cannot verify the mean or P99 display goal.
Do not combine these samples with display times from aim90d.

| Trial | API | FPS | Frame P95 / P99 / P99.9 ms | Motion mean / P99 ms | Primary mean / P99 ms |
| --- | --- | ---: | ---: | ---: | ---: |
| aim90f | Vulkan | 249.995 | 4.307 / 4.604 / 6.036 | 0.147 / 3.789 | 0.890 / 3.989 |
| aim90f | OpenGL | 250.005 | 4.332 / 4.612 / 5.928 | 0.126 / 0.513 | 1.323 / 4.160 |
| aim90g | Vulkan | 249.996 | 4.325 / 5.814 / 7.056 | 0.119 / 1.811 | 0.683 / 1.969 |
| aim90g | OpenGL | 250.005 | 4.379 / 5.675 / 7.167 | 0.126 / 1.915 | 0.784 / 2.253 |
| aim90h | Vulkan | 250.007 | 4.380 / 5.042 / 5.378 | 0.091 / 1.642 | 0.644 / 1.884 |
| aim90h | OpenGL | 250.005 | 4.421 / 5.021 / 5.503 | 0.099 / 1.457 | 0.800 / 2.509 |

No interval reached 8 ms. All three variants used the OpenGL scrolling
cloud specialization and reused a confirmed motion cadence once after
short pauses. The first woke the limiter for primary input. The second
also woke for sparse motion, preserved late button timestamps through
the SDL pump and skipped Vulkan child work before profiled spawns.
The last spread repayment over multiple frames. This reduced frame P99.9
but OpenGL primary P99 rose by 0.256 ms versus aim90g. These are single
runs. The follow-up display measurements are in aim90i below.
To repeat aim90h with ETW, add `--input-wake` to the `--aim-fire` commands
below and use new output directories. See [GPU captures](TASK-280-renderdoc.md).

### PresentMon with cl_inputWake enabled · aim90i

Both focused 90-second runs used the aim90h candidate with
`--motion-pacing --etw-probe --aim-fire --input-wake` and PresentMon
2.6.1 on the RTX 4070 Ti at 2560×1440 with a 250 FPS cap. Vulkan used
synchronous presentation. Both configurations set cl_inputWake to 1.
Each run matched all 4,400 motion events and 176 primary presses.
PresentMon supplied display times but no native input ages. The times
below start at SDL and end at display of the matched command frame.
They exclude device latency and do not verify the first visible weapon effect.

| API | Input | Matched | Mean ms | P95 ms | P99 ms | ≥6 ms | Mean / P99 <6 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- |
| Vulkan | Motion | 4400 | 5.2326 | 6.2067 | 6.5951 | 485 | Yes / No |
| Vulkan | Primary | 176 | 5.6427 | 7.3752 | 8.8531 | 60 | Yes / No |
| OpenGL | Motion | 4400 | 4.9583 | 5.7760 | 6.1255 | 72 | Yes / No |
| OpenGL | Primary | 176 | 5.3056 | 6.6089 | 7.1711 | 39 | Yes / No |

| API | Displayed FPS | Presents | Dropped | Frame P95 / P99 / P99.9 ms | Max ms | Mean present-to-display ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Vulkan | 250.004 | 22501 | 0 | 4.3928 / 5.0589 / 5.4169 | 6.1969 | 3.6771 |
| OpenGL | 250.005 | 22501 | 0 | 4.4014 / 5.0270 / 5.4330 | 6.1885 | 2.9499 |

No frame interval reached 8 ms. All four means met the goal. All four
P99 values improved over aim90d but missed the goal, so cl_inputWake
remains opt-in. The comparison includes renderer and pacing changes.
It cannot isolate the effect of cl_inputWake alone. Raw CSV and client
logs were checked independently in build/aim90i and kept out of git.

### Sparse input phase and recovery · aim90mLocal

Windows elevation timed out before PresentMon started. These focused
90-second runs measure **SDL to client sample only**. Neither display
P99 nor displayed FPS was observed on this revision. The last verified
display results are in aim90i above. Keep cl_inputWake opt-in.

The comparison uses the previous client-only aim90h runs as the baseline.
Each API ran at 2560×1440 on the RTX 4070 Ti with a 250 FPS cap, motion
pacing and input wake enabled. Each final run matched 4,400 movements
and 176 presses against its own replay timestamps. SD is the population
standard deviation of frame intervals over the same window as FPS.

| Trial | API | Client FPS | Frame SD ms | Frame P95 / P99 / P99.9 ms | Max ms | Motion mean / P99 ms | Primary mean / P99 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| aim90h | Vulkan | 250.007 | 0.314 | 4.380 / 5.042 / 5.378 | 6.040 | 0.0913 / 1.6418 | 0.6444 / 1.8839 |
| aim90mLocal | Vulkan | 250.006 | 0.243 | 4.269 / 4.574 / 5.347 | 5.784 | 0.0822 / 1.2579 | 0.2379 / 1.6032 |
| aim90h | OpenGL | 250.005 | 0.324 | 4.421 / 5.021 / 5.503 | 5.883 | 0.0992 / 1.4574 | 0.8002 / 2.5087 |
| aim90mLocal | OpenGL | 250.004 | 0.216 | 4.247 / 4.495 / 5.374 | 5.784 | 0.0696 / 0.1432 | 0.4431 / 2.0933 |

The limiter accounts for pending repayment when aligning sparse reports.
At 250 FPS the primary release floor is 1.6 ms and the motion floor is
2 ms. Repayment runs before GPU admission and adds up to 0.4 ms per
frame under normal conditions. In aim90lLocal, the earlier one-third
period button floor and repayment after admission produced Vulkan frame
pairs near 1.5 and 6.8 ms. Frame P99.9 fell from 6.810 to 5.347 ms
in the final run. No final interval reached 8 ms.

The Vulkan aim probe now reduces renderer.ral logging to warnings after
startup to exclude per-frame temporal receipts. This changes the logging
load versus aim90h. Single runs cannot isolate the effect of each change.
Repeat the aim90i PresentMon protocol with new output directories to
check the 6 ms target for each input channel.

### PresentMon baseline before renderer changes · aim90n

Commit `270952bc3`, RTX 4070 Ti, arena1, 2560×1440 borderless, 250 FPS cap,
`cl_motionPacing 1` and `cl_inputWake 1`. Each 90 s automated replay
matched 4,400 movements and 176 primary presses to displayed frames.
Both traces recorded 22,501 presents and zero drops. Times are in ms
from SDL event to PresentMon display, excluding physical device delay
and monitor response. The primary metric tracks the frame consuming
the press, without checking the muzzle flash.

| Renderer | Display FPS | Frame SD | Frame P95 / P99 / P99.9 / max | Motion mean / P95 / P99 | Press mean / P95 / P99 | ≥6 ms motion / press |
|---|---:|---:|---:|---:|---:|---:|
| Vulkan | 250.006 | 0.246 | 4.272 / 4.576 / 5.478 / 5.844 | 5.086 / 6.077 / 6.501 | 5.272 / 6.815 / 7.732 | 285 / 35 |
| OpenGL | 250.009 | 0.228 | 4.253 / 4.566 / 5.388 / 5.691 | 4.870 / 5.772 / 6.041 | 4.890 / 6.176 / 6.713 | 64 / 9 |

All four means passed the strict 6 ms gate. All four P99s missed it.
Mean present-to-display time was 3.728 ms on Vulkan and 2.969 ms on
OpenGL. Mean motion sample-to-present time was 1.290 and 1.866 ms,
respectively. These are single runs with a small press tail.

### Renderer and prediction follow-up

Vulkan now indexes the Forward+ union by surface and entity and prefers
cached coherent readback memory when available. OpenGL reuses blend,
depth-write and cull state across consecutive world batches. With input
wake enabled the ordinary predicted report wait is capped at 0.500 ms
at 250 FPS, down from 1.333 ms. Early double polling remains unchanged.

Fixed-time arena1 screenshots with four dynamic lights matched byte for
byte before and after within each API. The Vulkan profile reported 1,321
lit surfaces and 503 union entries. An isolated CPU comparison with
1,321 synthetic inserts cycling over 503 surfaces took about 72 µs per
union before and 4 µs after (250 iterations, Clang -O2). Surface order
and sort keys matched, including separate instance and capacity cases.
This microbenchmark excludes GPU and presentation time. Keep input
wake opt-in pending a focused repeat of aim90n.

### Sparse motion and primary presses · 4aa4ee292

Two independent repeats used the aim90n protocol. Each row matched
4,400 SDL movements and 176 primary presses to 22,501 presents with
zero drops. Input-to-display values are mean / P95 / P99 in ms.

| Trial | API | Display FPS | Motion | Primary | ≥6 ms motion / press |
|---|---|---:|---:|---:|---:|
| aim90p | Vulkan | 250.003 | 4.998 / 5.913 / 6.547 | 5.103 / 6.949 / 7.680 | 165 / 29 |
| aim90p | OpenGL | 250.009 | 4.887 / 5.752 / 6.027 | 4.796 / 5.733 / 6.001 | 50 / 2 |
| aim90q | Vulkan | 250.009 | 4.920 / 5.910 / 6.551 | 5.134 / 6.376 / 7.234 | 161 / 26 |
| aim90q | OpenGL | 250.005 | 4.743 / 5.656 / 5.972 | 4.559 / 5.585 / 6.527 | 37 / 5 |

All means passed. Only one movement P99 passed and neither API met the
press P99 target consistently. For the 26 late Vulkan presses in aim90q,
the preceding frame averaged 5.447 ms from present to display. The
five late OpenGL presses averaged 1.744 ms from SDL to client sampling.

### Recovery between reports

If a button wakes a frame between regular motion reports and the GPU
slot is ready, distribute the advance over the remaining predicted
intervals. At 250 FPS the maximum repayment rises from 0.4 to 0.8 ms
per frame in this case. Keep the normal limit with an occupied slot
or without a prediction. The 26 s client-only check (due26a, 1,200 moves
and 48 presses per API) recorded 250.021 FPS on Vulkan and 250.015 on
OpenGL before the lighting changes. These timings cannot establish
display latency. Fixed-time four-light arena1 screenshots matched exactly
within each API after the lighting changes.

The post-change Windows elevation request was cancelled. The local
ABBA and short retry both stopped before sending input because a
Windows system dialog held focus. No post-change display P99 or full
ABBA result is available. Keep `cl_inputWake` opt-in. For the automatic
ABBA command below, check A1 and A2 separately for Vulkan and B1 and
B2 for OpenGL. Require both input channels to pass in every run on
the same GPU, with the 250 FPS cap and valid display timestamps.

### Automated aim ABBA · aim90s · 29a39aebf

RTX 4070 Ti, 2560×1440, 250 FPS cap, input wake and motion pacing on.
Each 90 s run matched all 4,400 SDL movements and 176 presses to 22,501
PresentMon presents. The four runs had zero drops and zero frame
intervals ≥8 ms. Latencies below are SDL-to-display mean / P95 / P99
in ms. The frame distribution uses client intervals.

| Run | API | Display FPS | Motion | Primary | ≥6 ms motion / primary | Frame SD / P99 / P99.9 |
|---|---|---:|---:|---:|---:|---:|
| A1 | Vulkan | 250.007 | 4.837 / 5.780 / 6.192 | 4.925 / 6.333 / 7.202 | 87 / 21 | 0.220 / 4.552 / 5.021 |
| B1 | OpenGL | 250.003 | 4.685 / 5.579 / 5.856 | 4.651 / 5.711 / 6.231 | 20 / 2 | 0.220 / 4.577 / 5.033 |
| B2 | OpenGL | 250.003 | 4.683 / 5.569 / 5.794 | 4.650 / 5.579 / 6.062 | 14 / 2 | 0.215 / 4.573 / 4.962 |
| A2 | Vulkan | 250.002 | 4.856 / 5.793 / 6.116 | 4.959 / 6.341 / 6.807 | 83 / 24 | 0.214 / 4.508 / 5.025 |

All means passed. Only OpenGL motion met the strict 6 ms P99 target in
both runs. Of the 45 late Vulkan presses, 35 were in the replay phase
with a press scheduled 1 ms after motion. On OpenGL, the four late
presses spent 1.74–2.09 ms waiting for client sampling. With 176 presses
the nearest-rank P99 is the second largest observation.

### Wake timing and contiguous OpenGL draws

The first 26 s client-only probe (wake26t) lowered the press and motion
floors to 1.333 and 1.600 ms. Vulkan motion sampling P99 was 1.489 ms
and frame SD was 0.272 ms. Reverted the global change. The next probe
(wake26u) gave only the first movement after a pause of over 100 ms the
button budget. A busy slot at limiter entry gets one nonblocking recheck
when real input arrives, provided GPU admission did not extend the wait.
Vulkan sample P99 was 1.200 ms and frame SD 0.239 ms. Each API had
1,200 movements and 48 presses per short probe. Use the focused ETW
runs below for display latency.

OpenGL combines adjacent triangle index ranges while their draw state
is unchanged. A fixed-time four-light arena1 screenshot matched the
previous DLL byte for byte. The fake GL test checks consecutive ranges,
a depth-write change and native versus logical draw accounting.

The following trials repeat aim90s on the same RTX with the same replay
and cap. All times are in ms. Compare P99 per run, without pooling
presses across repeats.

| Trial | Run | Display FPS | Motion mean / P95 / P99 | Primary mean / P95 / P99 | ≥6 ms motion / primary | Frame SD / P99 / P99.9 |
|---|---|---:|---:|---:|---:|---:|
| aim90u | Vulkan A1 | 250.006 | 4.875 / 5.836 / 6.376 | 5.067 / 6.355 / 6.986 | 123 / 22 | 0.238 / 4.589 / 5.133 |
| aim90u | OpenGL B1 | 250.006 | 4.682 / 5.581 / 5.848 | 4.582 / 5.734 / 6.461 | 21 / 3 | 0.218 / 4.598 / 5.022 |
| aim90u | OpenGL B2 | 250.005 | 4.684 / 5.554 / 5.802 | 4.709 / 5.604 / 6.527 | 5 / 5 | 0.213 / 4.580 / 5.018 |
| aim90u | Vulkan A2 | 250.004 | 4.859 / 5.863 / 6.305 | 4.978 / 6.377 / 6.848 | 114 / 22 | 0.227 / 4.547 / 5.137 |
| aim90v | Vulkan A1 | 250.007 | 4.891 / 5.827 / 6.102 | 4.849 / 5.805 / 6.849 | 94 / 7 | 0.197 / 4.498 / 4.938 |
| aim90v | OpenGL B1 | 250.001 | 4.562 / 5.524 / 5.770 | 4.480 / 5.519 / 5.977 | 8 / 1 | 0.268 / 4.542 / 4.876 |
| aim90v | OpenGL B2 | 250.002 | 4.582 / 5.537 / 5.796 | 4.506 / 5.455 / 5.971 | 8 / 1 | 0.268 / 4.549 / 4.857 |
| aim90v | Vulkan A2 | 250.006 | 4.875 / 5.800 / 6.041 | 4.972 / 5.949 / 7.085 | 62 / 7 | 0.204 / 4.516 / 4.954 |

In aim90u Vulkan A1/A2, when consecutive presents were 1.50 to <1.75 ms
apart, the preceding present took 5.347/5.289 ms to display on average
(63/60 pairs). At 2.00 to <2.25 ms apart this fell to 4.276/4.205 ms
(26/21 pairs). This association motivated testing a 2 ms minimum
interval for Vulkan presses. OpenGL retained the 1.6 ms press floor
and tested a 0.375 ms target after predicted motion instead of 0.125 ms.
The limiter can still release early on actual input.

All eight 90 s trials matched all 4,400 movements and 176 presses per
row to 22,501 presents each. No drops or intervals ≥8 ms. Independently
checked the raw SDL/QPC and PresentMon CSV joins. All means passed.
In aim90v, OpenGL met both P99 goals twice, with only one press ≥6 ms
per trial. Frame SD increased by about 0.05 ms on OpenGL even though
frame P99 and P99.9 fell. Vulkan press exceedances fell from 22 to 7
per trial and frame SD improved. Both Vulkan P99s still missed the goal.
The press tail is sensitive to individual samples, so keep input wake
opt-in and retain per-run results. A Vulkan-only follow-up (aim90w)
with the wider OpenGL phase offset did not start because Windows
elevation was cancelled. Reverted that unmeasured change and retained
the aim90v settings.

### Vulkan timing follow-ups · RTX 4070 Ti

Each pair below uses two standalone 90 s Vulkan runs at 2560×1440 with
the 250 FPS limit, synchronous presentation, motion pacing and input wake.
The replay has 4,400 moves and 176 primary presses per run. Times in ms
are SDL-to-display via QPC and PresentMon. Frame SD and percentiles use
client intervals. Compare each run separately with aim90v above.

- The later aim90w retry completed with the OpenGL timing target (+0.375 ms)
  and split presentation. The two press P99s improved over aim90v but
  motion P99 did not improve consistently and frame SD rose.
- aim90x used the committed +0.125 ms target and a single submission
  (`--vk-split-present 0`). Both motion P99s were higher than in the
  corresponding aim90v runs. Retain the normal split path.

| Run | Display FPS | Motion mean / P95 / P99 | Press mean / P95 / P99 | ≥6 ms motion / press | Frame SD / P99 / P99.9 |
|---|---:|---:|---:|---:|---:|
| aim90w A1 | 250.009 | 4.786 / 5.844 / 6.071 | 4.812 / 5.859 / 6.545 | 95 / 5 | 0.267 / 4.503 / 4.796 |
| aim90w A2 | 250.008 | 4.818 / 5.859 / 6.127 | 4.790 / 5.742 / 6.531 | 108 / 4 | 0.266 / 4.518 / 4.831 |
| aim90x A1 | 250.010 | 4.908 / 5.884 / 6.143 | 5.015 / 6.174 / 7.742 | 129 / 13 | 0.213 / 4.575 / 4.988 |
| aim90x A2 | 250.007 | 4.893 / 5.798 / 6.096 | 4.852 / 5.967 / 6.338 | 94 / 8 | 0.207 / 4.536 / 5.019 |

Both pairs matched all scheduled samples to displayed frames. Each run
recorded 22,501 presents, zero dropped frames and no intervals ≥8 ms.
One extra moving frame in aim90w A1 was outside the matched replay.

### Vulkan wake recovery · client measurements

The candidate spreads advances of up to 10% of a frame across the
intervals before the next predicted motion. At 250 FPS this covers
up to 400 µs. With no reliable forecast or a busy slot, use the existing
bounded repayment. The OpenGL path is unchanged.

These runs used the same 90 s sequence without ETW. The control was
the saved aim90v client (cf76de7e2). aim90yLocal used a target 0.250 ms
after expected movement versus 0.125 ms in the control. Each row covers
4,400 moves and 176 presses. Times below end at client sampling. They
cannot establish input-to-display P99.

| Trial | FPS | Frame SD / P95 / P99 / P99.9 ms | Frames ≥5 ms | Motion mean / P99 ms | Press mean / P99 ms |
|---|---:|---:|---:|---:|---:|
| aim90vLocal A1 | 250.006 | 0.202 / 4.219 / 4.505 / 4.916 | 17 | 0.061 / 0.142 | 0.330 / 1.969 |
| aim90vLocal A2 | 250.007 | 0.210 / 4.225 / 4.586 / 5.076 | 32 | 0.065 / 0.159 | 0.405 / 1.976 |
| aim90yLocal A1 | 250.006 | 0.209 / 4.220 / 4.464 / 4.823 | 5 | 0.056 / 0.130 | 0.340 / 1.462 |
| aim90yLocal A2 | 250.006 | 0.212 / 4.226 / 4.486 / 4.805 | 5 | 0.055 / 0.128 | 0.348 / 1.783 |
| aim90zLocal A1 | 250.006 | 0.201 / 4.227 / 4.523 / 4.925 | 17 | 0.058 / 0.128 | 0.362 / 2.002 |
| aim90zLocal A2 | 250.007 | 0.201 / 4.191 / 4.515 / 4.972 | 21 | 0.059 / 0.138 | 0.360 / 1.977 |

The run order was Y, control, Z, with two consecutive trials per build.
Z kept the 0.125 ms target with the new repayment. It had lower frame
SD than Y, but its press P99 was higher in both trials. Retain Y for the
opt-in Vulkan wake path. Relative to control it reduced the number of
frames ≥5 ms from 49 to 10 over two runs, lowered both input sampling
P99s and improved frame P99 and P99.9. Small fluctuations increased:
frame SD rose from 0.202/0.210 to 0.209/0.212 ms. No interval reached
8 ms. The PresentMon elevation request for Y timed out. Repeat the
two ETW aim probes with split presentation enabled before judging the
6 ms display goal. Do not combine client timings with older ETW runs.

### Vulkan particle work and input tails · 2026-12-20

The focused control (aim90y, 97f6545ab) used the RTX 4070 Ti, PresentMon,
motion pacing and input wake at 250 FPS. Each 90 s run matched 4,400 moves
and 176 primary presses, with 22,501 presents, zero drops and no frame
interval ≥8 ms. Each latency cell gives SDL-to-display mean / P95 / P99 in ms.

| Run | Display FPS | Frame SD / P95 / P99 / P99.9 ms | Motion | Primary |
|---|---:|---:|---:|---:|
| A1 | 250.007 | 0.212 / 4.227 / 4.504 / 4.783 | 4.772 / 5.774 / 6.039 | 4.869 / 5.781 / 6.679 |
| A2 | 250.010 | 0.213 / 4.232 / 4.511 / 4.798 | 4.788 / 5.788 / 6.045 | 4.844 / 5.959 / 6.236 |

All four means passed 6 ms. All four P99s missed. With 176 presses,
the second slowest press determines nearest-rank P99.

The candidate preserves the 4,096-slot child reservation and original draw
order. Until GPU children become possible or cumulative CPU spawns reach
4,096, it integrates and draws only a conservative prefix of each of four
bands. The prefix grows for the pool lifetime. Dense or profiled effects
still cost a full pass. The fast path trades three extra dispatches and
six extra draws for fewer invocations. No input or frame cap settings changed.

The Windows elevation request timed out. Two local SDL replay attempts
stopped at the first input deadline with Wired out of focus. No new
input-to-display result is available. Repeat aim90y with the candidate
in focus before judging the 6 ms target.

For an isolated GPU check, both ABBA sets used arena1, fixedtime 4,
32 in-engine attack cycles (14 frames held, 111 released), a 250 FPS
unfocused cap and 3,999 frame intervals per run. A is the saved control
DLL, B the candidate. No desktop input was sent. GPU columns average
the final 19 complete 200-frame timing reports on the RTX 4070 Ti.

| Set / run | FPS | Frame SD / P95 / P99 / P99.9 / max ms | Particle compute / total GPU ms |
|---|---:|---:|---:|
| gpuabba1 A1 | 250.003 | 0.056 / 4.077 / 4.148 / 4.414 / 4.855 | — |
| gpuabba1 B1 | 250.003 | 0.061 / 4.085 / 4.164 / 4.412 / 4.486 | — |
| gpuabba1 B2 | 250.005 | 0.061 / 4.089 / 4.175 / 4.417 / 4.752 | — |
| gpuabba1 A2 | 250.004 | 0.053 / 4.068 / 4.120 / 4.335 / 4.958 | — |
| gpuabba2 A1 | 250.005 | 0.090 / 4.125 / 4.250 / 4.647 / 5.434 | 0.316 / 1.635 |
| gpuabba2 B1 | 250.003 | 0.064 / 4.097 / 4.185 / 4.391 / 4.603 | 0.013 / 1.243 |
| gpuabba2 B2 | 250.003 | 0.066 / 4.089 / 4.213 / 4.439 / 4.686 | 0.013 / 1.254 |
| gpuabba2 A2 | 250.004 | 0.054 / 4.072 / 4.154 / 4.310 / 4.466 | 0.306 / 1.618 |

Total GPU time fell about 23% for this sparse workload. All eight runs
held 250 FPS without intervals ≥8 ms. Frame SD and P99 did not improve
consistently. Two control captures differed in 815 pixels around the
impact, versus 955 for control and candidate. The captures do not prove
pixel equivalence. Host tests check slot coverage, draw ordering and the
single final barrier.

### Vulkan primary wake with CPU headroom · 2026-12-20

On 0af7cd7ad (aim90ac), three of the four presses at or above 6 ms
spent 1.69–1.82 ms waiting for sampling. In aim90ad, Windows Vulkan
allows an actual press to use the 40% interval floor (1.6 ms at 250 FPS)
when admission is unadjusted, the slot is ready at limiter entry and
the filtered input-to-present-request time is positive and at most 35%
of a period. Otherwise the 50% floor still applies. Motion retains its
50% floor even after a pause. The carry cap and repayment are unchanged.

Two focused 90 s runs per build on the RTX 4070 Ti with motion pacing
and cl_inputWake 1. Each row matched 4,400 moves and 176 primary presses
to 22,501 presents with no drops or intervals ≥8 ms. Independently
recomputed the SDL-to-display results from the SDL/QPC samples and
PresentMon CSV. PresentMon supplied display times, SDL supplied input
timestamps. These are automated inputs, excluding physical device delay.

| Run | Display FPS | Motion mean / P95 / P99 ms | Primary mean / P95 / P99 ms | ≥6 ms motion / primary | Frame SD / P95 / P99 / P99.9 / max ms |
|---|---:|---:|---:|---:|---:|
| aim90ac A1 | 250.010 | 4.387 / 5.385 / 5.633 | 4.413 / 5.517 / 6.019 | 6 / 2 | 0.212 / 4.213 / 4.510 / 4.785 / 5.205 |
| aim90ac A2 | 250.008 | 4.402 / 5.410 / 5.629 | 4.404 / 5.525 / 6.082 | 3 / 2 | 0.215 / 4.225 / 4.491 / 4.822 / 5.469 |
| aim90ad A1 | 250.011 | 4.389 / 5.396 / 5.573 | 4.255 / 5.302 / 5.640 | 4 / 0 | 0.223 / 4.230 / 4.503 / 4.925 / 5.251 |
| aim90ad A2 | 250.009 | 4.379 / 5.403 / 5.621 | 4.260 / 5.473 / 5.970 | 7 / 1 | 0.226 / 4.219 / 4.485 / 5.001 / 5.642 |

Both means and both P99s passed in each candidate run. Mean primary
sampling age fell from 0.334/0.346 to 0.166/0.203 ms. Frame P99 was
slightly lower, but frame SD and P99.9 rose in both runs. The second
primary P99 had only 0.030 ms of margin and one press took 6.176 ms.
Keep input wake opt-in pending longer runs with more primary samples.

## Ten-minute aim and fire ABBA · 2026-12-20

On the RTX 4070 Ti at 2560×1440 (NVIDIA 610.88), all four 600 s
runs held 250 FPS and met the strict 6 ms mean and P99 goals for both
movement and primary fire. The client at f7b094e6f ran with frame
admission, motion pacing and input wake enabled, Vulkan synchronous
presentation and split submission. Each trial had 150,001 presents,
zero drops, no frame interval ≥8 ms and 755 fully focused 200-frame
buckets including the capture margin. Timings below use only the
600 s window. Raw local evidence is in `build/aim600a/abba`.

Each latency cell lists mean / P95 / P99 / P99.9 in ms. Counts are
unique matches and the number of those matches ≥6 ms. Each row was
checked separately against the SDL/QPC log, SendInput schedule and
PresentMon CSV. The end point is the display of the command frame.
Neither physical mouse delay nor visible weapon response was measured.

| Trial | Display FPS | Movement | Matched / ≥6 ms | Primary | Matched / ≥6 ms |
|---|---:|---:|---:|---:|---:|
| Vulkan A1 | 250.0007 | 4.211 / 5.080 / 5.469 / 6.024 | 29,900 / 32 | 4.151 / 4.994 / 5.485 / 6.186 | 1,196 / 3 |
| OpenGL B1 | 250.0003 | 4.422 / 5.351 / 5.517 / 5.828 | 29,900 / 8 | 4.239 / 5.315 / 5.519 / 5.982 | 1,196 / 1 |
| OpenGL B2 | 250.0001 | 4.444 / 5.372 / 5.541 / 5.850 | 29,862 / 13 | 4.334 / 5.311 / 5.565 / 6.779 | 1,196 / 3 |
| Vulkan A2 | 250.0010 | 4.202 / 5.067 / 5.395 / 5.694 | 29,900 / 6 | 4.083 / 5.059 / 5.434 / 6.258 | 1,196 / 2 |

| Trial | Frame SD ms | P95 ms | P99 ms | P99.9 ms | Max ms | First minute motion / primary P99 ms |
|---|---:|---:|---:|---:|---:|---:|
| Vulkan A1 | 0.228 | 4.223 | 4.521 | 4.958 | 5.495 | 6.024 / 6.186 |
| OpenGL B1 | 0.275 | 4.359 | 4.545 | 4.901 | 5.413 | 5.799 / 5.973 |
| OpenGL B2 | 0.271 | 4.352 | 4.527 | 4.865 | 5.746 | 5.757 / 6.109 |
| Vulkan A2 | 0.226 | 4.213 | 4.511 | 4.951 | 5.465 | 5.669 / 6.258 |

All 29,900 scheduled moves in B2 had candidates. The matcher excluded
38 ambiguous moves with two to four samples each and 41 other samples
outside the matching window. The other trials matched every move.
P99 exceeded 6 ms in some first-minute windows. Across minutes 2–10,
the highest one-minute P99 was 5.599 ms for motion and 5.671 ms for
primary fire. No warm-up samples were removed from the full trial.

### Wake on/off controls and default decision

Fresh Windows launches of the rebuilt client reported current and default
values of 1 for `cl_inputWake`, `cl_motionPacing` and `cl_frameAdmission`
on both renderers. The benchmark explicitly sets wake to 0 unless
`--input-wake` is present. For the controls in `build/wakecompare1`, use
the 90 s standalone aim command below with motion pacing enabled and
toggle only `--input-wake`. The table gives execution order. All 176
presses and 4,400 moves per run matched except for 22 moves in Vulkan
off. No presents dropped and no interval reached 8 ms.

| API / wake | Display FPS | Motion mean / P99 ms | Primary mean / P99 ms | Frame SD / P95 / P99 / P99.9 ms | Frames <3 / ≥5 ms |
|---|---:|---:|---:|---:|---:|
| Vulkan off | 249.997 | 4.530 / 6.925 | 6.647 / 9.226 | 0.209 / 4.281 / 4.575 / 5.363 | 85 / 86 |
| Vulkan on | 250.008 | 4.359 / 5.580 | 4.289 / 5.608 | 0.228 / 4.217 / 4.519 / 4.964 | 126 / 16 |
| OpenGL on | 250.000 | 4.546 / 5.738 | 4.461 / 5.808 | 0.268 / 4.352 / 4.514 / 4.851 | 137 / 3 |
| OpenGL off | 250.007 | 4.825 / 6.054 | 6.914 / 9.577 | 0.186 / 4.289 / 4.448 / 5.398 | 44 / 46 |

Wake reduced mean primary age at command sampling from 2.316 to 0.233 ms
on Vulkan and 2.262 to 0.321 ms on OpenGL. Early release and subsequent
repayment also increased frame interval variance on both APIs. OpenGL
frame P99 rose by 0.066 ms. Both frame P99.9 values improved and both
APIs saw fewer intervals ≥5 ms. These are single paired controls on one
host, so the magnitude of the trade-off may vary.

Enable `cl_inputWake` by default on Windows given the full-run P99 and
FPS results. Use `+set cl_inputWake 0` to opt out at launch. Keep the
existing admission checks and 2–10 ms period gate. Recheck first-minute
tails and frame pacing on other GPUs and display configurations.

### Spreading early wake recovery · 2026-12-20

At this stage Windows Vulkan and OpenGL could opt into
the pace90e policy with `+set cl_inputWakeSpread 1`. It reduced typical
OpenGL frame variation but missed the primary latency goal in B1.
The small Vulkan improvement in the local comparison did not repeat
consistently with ETW. No candidate passed every gate. Re-run the
90 s automatic ABBA command below with `--input-wake-spread` added
to `--motion-pacing --input-wake`. The harness records the switch
in each result. Both renderers started with wake on and spread off
and accepted the toggle in a fresh launch.

Spread applies the same recovery rule to both renderers. When the
limiter has a stable motion forecast, divide the advance across the
intervals before the next predicted report if each payment fits 10%
of a period. The default checks the entire advance against 10% on
Vulkan and uses the regular recovery path on OpenGL. At 250 FPS a
900 µs advance can now be recovered in three 300 µs steps instead of
400, 400 and 100. The carry cap, button floors and backlog checks
remain unchanged. The prediction targets 250 µs after motion at 250 FPS,
the existing Vulkan target. The OpenGL default is 375 µs.

Focused 90 s controls without ETW, using the same RTX 4070 Ti, arena1
and 4,400 moves / 176 presses per run. The baseline is eb174fd0e.
Median step is the median absolute difference between consecutive frame
intervals. The input columns end at client sampling. These are exploratory builds. The first candidate
(pace90c) targeted only 125 µs after the report. It increased OpenGL
primary sampling P99 and was discarded.

| Build / API | FPS | Frame SD / median step ms | Frame P95 / P99 / P99.9 ms | Motion / primary sample P99 ms | Frames ≥5 ms |
|---|---:|---:|---:|---:|---:|
| pace90base Vulkan | 250.006 | 0.226 / 0.094 | 4.221 / 4.483 / 4.961 | 0.133 / 1.603 | 14 |
| pace90c Vulkan | 250.006 | 0.221 / 0.056 | 4.234 / 4.560 / 5.038 | 0.128 / 1.578 | 34 |
| pace90d Vulkan | 250.007 | 0.221 / 0.085 | 4.157 / 4.479 / 4.979 | 0.121 / 1.421 | 20 |
| pace90base OpenGL | 250.004 | 0.273 / 0.216 | 4.357 / 4.557 / 4.900 | 0.125 / 1.495 | 11 |
| pace90c OpenGL | 250.005 | 0.217 / 0.087 | 4.239 / 4.575 / 5.056 | 0.136 / 1.956 | 35 |
| pace90d OpenGL | 250.005 | 0.221 / 0.114 | 4.193 / 4.515 / 4.893 | 0.123 / 1.387 | 4 |

The second candidate (pace90d, repeated with PresentMon as pace90e)
targeted 250 µs after predicted motion on both APIs. Its 90 s ABBA
held 250 FPS with no drops or intervals ≥8 ms, but OpenGL B1 missed
the primary P99 goal. Each run matched 176 presses and 4,400 moves
except A1 with 4,397 moves. Do not use these as a guarantee of performance with the toggle enabled.

| pace90e | Display FPS | Frame SD / P99 / P99.9 ms | Motion mean / P99 ms | Primary mean / P99 ms |
|---|---:|---:|---:|---:|
| Vulkan A1 | 250.005 | 0.231 / 4.549 / 4.984 | 4.054 / 5.266 | 4.053 / 5.212 |
| OpenGL B1 | 250.003 | 0.218 / 4.504 / 4.895 | 4.561 / 5.717 | 4.574 / 6.104 |
| OpenGL B2 | 250.009 | 0.223 / 4.532 / 4.873 | 4.574 / 5.762 | 4.508 / 5.849 |
| Vulkan A2 | 250.006 | 0.227 / 4.492 / 4.981 | 4.412 / 5.756 | 4.263 / 5.679 |

A further experiment (pace90g) varied the sampling offset with CPU
handoff. Vulkan A1 reached 0.264 ms frame SD and motion / primary
P99 of 6.286 / 7.619 ms. OpenGL B1 stopped at 32.742 s on the focus
or deadline guard. Discarded that offset change.

The last rejected variant (pace90k) restored the original offsets
and front-loaded repayment when filtered CPU handoff exceeded 35%
of the period. FPS held, but three runs missed both P99 goals. Display
interval P99 was 6.23–6.26 ms in those runs and 5.22 ms in A2. No
same-session control with the original binary was available because
Windows elevation timed out. The traces do not isolate the cause.

| pace90k | Display FPS | Frame SD / P99 / P99.9 ms | Motion mean / P99 ms | Primary mean / P99 ms |
|---|---:|---:|---:|---:|
| Vulkan A1 | 250.007 | 0.267 / 4.664 / 5.158 | 4.089 / 6.210 | 4.498 / 7.408 |
| OpenGL B1 | 250.003 | 0.291 / 4.690 / 5.132 | 4.314 / 6.476 | 4.811 / 7.557 |
| OpenGL B2 | 250.002 | 0.288 / 4.697 / 5.049 | 4.343 / 6.423 | 4.826 / 7.424 |
| Vulkan A2 | 250.011 | 0.223 / 4.482 / 4.957 | 4.427 / 5.642 | 4.355 / 5.497 |

Each complete ETW run used the RTX 4070 Ti and 22,501 presents with
no drops or frame intervals ≥8 ms. The K runs matched all 176 presses
and 4,400 moves except B2 with 4,392 moves. ETW results measure SDL
to display of the command frame, excluding physical input latency.

### Input wake spread on/off comparison · 2026-12-20

Build 664a801b8, Windows RTX 4070 Ti, 2560×1440, 250 FPS cap. Each
90 s run used the same automated aim and fire sequence with frame
admission, motion pacing and input wake enabled. Only spread changed
within each renderer pair. Run the standalone aim probes below with
`--input-wake` and add `--input-wake-spread` for the on rows. Raw local
evidence is under `build/spread90a`. Rows follow execution order.

All 115 focus buckets per run passed. Each run matched 4,400 moves and
176 primary presses to 22,501 presents with no drops and no intervals
≥8 ms. Independently checked the SDL timestamps and PresentMon CSV
against the recorded input schedule. Latencies measure the time from
the SDL event to display of the command frame. They exclude physical
mouse latency and do not verify when a muzzle flash appears.

| Renderer / spread | Display FPS | Motion mean / P95 / P99 ms | Primary mean / P95 / P99 ms | ≥6 ms motion / primary |
|---|---:|---:|---:|---:|
| Vulkan off | 250.0115 | 4.398 / 5.400 / 5.612 | 4.308 / 5.525 / 6.269 | 9 / 2 |
| Vulkan on | 250.0062 | 4.375 / 5.393 / 5.613 | 4.271 / 5.504 / 5.626 | 5 / 0 |
| OpenGL on | 250.0057 | 4.605 / 5.542 / 5.754 | 4.548 / 5.627 / 6.068 | 6 / 2 |
| OpenGL off | 250.0012 | 4.534 / 5.483 / 5.765 | 4.496 / 5.452 / 6.011 | 8 / 2 |

Frame statistics use client intervals. Median step is the median absolute
difference between consecutive frame intervals. The final column uses
PresentMon msBetweenDisplayChange for the same measurement window.

| Renderer / spread | SD / median step ms | P95 / P99 / P99.9 / max ms | Frames ≥5 ms | Display interval SD / P99 ms |
|---|---:|---:|---:|---:|
| Vulkan off | 0.2269 / 0.09985 | 4.220 / 4.461 / 4.964 / 5.473 | 19 | 0.871 / 5.286 |
| Vulkan on | 0.2262 / 0.08980 | 4.165 / 4.515 / 5.002 / 5.336 | 23 | 0.869 / 5.303 |
| OpenGL on | 0.2164 / 0.11400 | 4.191 / 4.499 / 4.885 / 5.366 | 9 | 0.893 / 5.364 |
| OpenGL off | 0.2716 / 0.21010 | 4.349 / 4.545 / 4.848 / 5.276 | 7 | 0.914 / 5.408 |

Vulkan primary P99 fell by 0.644 ms with spread. Median step fell
about 10%, but SD barely changed and frame P99 rose by 0.055 ms.
OpenGL SD fell 20.3% and median step fell 45.7%. Primary P99 rose by
0.057 ms and exceeded 6 ms in both OpenGL runs. Only Vulkan with spread
passed both P99 goals. All means passed. With one run per configuration
and the second slowest press setting nearest-rank P99, keep spread
opt-in. Repeat the comparison with longer samples before promotion.

### OpenGL HUD upload and FPS readout · 2026-12-20

OpenGL now uploads UI vertices and indices once per view, instead of
creating two buffers and a vertex array for every material run. Indexed
draws still preserve the original alpha order, 64-quad batch limit, MSDF
flag and preview insertion point. Rebind the UI vertex array after the
preview. No change to the cap, sampling timestamps, wake policy or defaults.

The HUD and console used to round the rate over the last four intervals.
At 250 FPS, just 33 µs extra across 16 ms can round that reading to 249.
The new rate divides completed intervals by actual elapsed time over
four roughly 250 ms buckets. A one-FPS change needs a second reading.
This trades response time for stability. Long frames remain in the
window. Replaying the spread90a OpenGL spread-on interval log through
both C counters after two seconds of warmup, the old reading changed
17,435 times. The new reading stayed at 250 for all 22,499 samples.
The contract also checks a stall, sustained 249 FPS and a rise to 500.

Focused RTX 4070 Ti, OpenGL 2560×1440 borderless, swap interval 0,
arena1, fixed camera, HUD and gun on, four test lights, no bots,
wake, motion pacing and spread on. Each run used 10,000 traced frames
after warmup with +attack for 12 frames every 125 frames. Attack rate
therefore scales with FPS. These are client intervals, without ETW.
Each cap was run once per build, in order 250, 500, 0.

| Build | com_maxfps | FPS | Frame SD ms | P95 / P99 / P99.9 / max ms |
|---|---:|---:|---:|---:|
| c689e2101 | 250 | 250.001 | 0.080 | 4.115 / 4.230 / 4.487 / 4.922 |
| Shared upload | 250 | 250.001 | 0.090 | 4.133 / 4.254 / 4.623 / 4.975 |
| c689e2101 | 500 | 497.131 | 0.094 | 2.142 / 2.369 / 2.961 / 4.075 |
| Shared upload | 500 | 499.275 | 0.079 | 2.105 / 2.252 / 2.759 / 3.374 |
| c689e2101 | 0 | 518.961 | 0.079 | 2.058 / 2.194 / 2.395 / 2.766 |
| Shared upload | 0 | 535.732 | 0.070 | 1.984 / 2.094 / 2.288 / 2.417 |

At cap 0, mean EndFrame fell from 1.312 to 1.253 ms and client
throughput rose 3.2%. At 250 the fixed-view SD and P99 rose slightly.
These single runs do not establish a repeatable gain in every scene.

Focused 90 s OpenGL --aim-fire runs, same GPU, 250 FPS, spread on.
Each run recorded 4,400 motions and 176 primary presses. Every focus
window passed. All timings below end at **client sampling**. Windows
elevation timed out, so there is no new PresentMon measurement. The
previous spread90a primary display P99 was 6.068 ms. The sub-6 ms
display target remains unverified. Do not add a constant presentation
delay to the sample percentiles.

| Upload / phase / recovery | FPS | Frame SD / median step ms | Frame P95 / P99 / P99.9 / max ms | ≥5 ms | Motion mean / P99 ms | Primary mean / P99 ms |
|---|---:|---:|---:|---:|---:|---:|
| Shared 250 µs even B1 | 250.005 | 0.220 / 0.109 | 4.197 / 4.516 / 4.893 / 5.435 | 10 | 0.054 / 0.129 | 0.273 / 1.789 |
| Shared 250 µs even B2 | 250.005 | 0.222 / 0.109 | 4.189 / 4.517 / 4.913 / 5.292 | 14 | 0.057 / 0.127 | 0.278 / 1.811 |
| Shared 375 µs even B1 | 250.006 | 0.248 / 0.134 | 4.222 / 4.518 / 4.877 / 5.348 | 9 | 0.055 / 0.129 | 0.261 / 1.685 |
| Shared 375 µs even B2 | 250.005 | 0.246 / 0.125 | 4.212 / 4.514 / 4.859 / 5.189 | 5 | 0.054 / 0.122 | 0.285 / 1.432 |
| Shared 250 µs half first B1 | 250.005 | 0.224 / 0.117 | 4.215 / 4.512 / 4.919 / 5.303 | 12 | 0.055 / 0.120 | 0.274 / 1.958 |
| Shared 250 µs half first B2 | 250.005 | 0.228 / 0.117 | 4.218 / 4.546 / 4.944 / 5.387 | 15 | 0.058 / 0.127 | 0.272 / 1.678 |

Keep the first pair's 250 µs phase and even recovery. The later phase
raised frame SD in both runs. Repaying half of small advances on the
first interval produced worse primary P99 in B1. Neither experiment
ships. There were no frames ≥8 ms. The retained build's primary sample
P99 was higher than spread90a's 1.659 ms, despite the lower mean.
Repeat with PresentMon before drawing conclusions about display latency.

## Hitch and live input checks

The 67.6573 ms A2 interval remains open. First run this on the original Windows
machine. It reads the existing LOG, JSON and PresentMon CSV without changing them.

```powershell
py -3 tests/frame-hitches.py build/longpace1/A2.log > build/A2-hitches.json
```

Look at the incident near 26.48 s. A long gap between present requests
with normal completion times points upstream of presentation. A late GPU
completion or a large delay after completion needs a different investigation.
The old capture cannot reconstruct scheduler events or individual CPU stages.
Keep events as observations until a trace explains the delay.

### New trials

Rebuild the client and renderer DLLs together and refresh the isolated install.
Use the paths from the Windows comparison below. In elevated PowerShell run

```powershell
$clientArgs = @('tests/shadow-cache-benchmark.py', 'build/wired.x64.exe', 'C:/Wired/test-home')
$options = @('--install', 'C:/Wired/test-install', '--motion-pacing', '--presentmon', 'C:/Wired/tools/presentmon/PresentMon-2.6.1-x64.exe')
foreach ($pattern in '125hz','500hz','dense','irregular') {
    foreach ($api in 'vulkan','opengl') {
        py -3 @clientArgs "build/$api-$pattern" @options --renderer $api --etw-probe --replay-mouse --mouse-pattern $pattern
        if ($LASTEXITCODE) { throw "Check $api $pattern before continuing" }
    }
}
foreach ($api in 'vulkan','opengl') {
    py -3 @clientArgs "build/$api-aim" @options --renderer $api --etw-probe --aim-fire
    if ($LASTEXITCODE) { throw "Check $api aim and fire coverage" }
}
# Four 90 s automatic trials, synchronous Vulkan / OpenGL / OpenGL / Vulkan
py -3 @clientArgs build/aim-abba @options --renderer-abba --aim-fire --input-wake --input-wake-spread
# Four 600 s automatic trials with the same input pattern
py -3 @clientArgs build/aim-600 @options --renderer-abba --aim-fire --aim-seconds 600 --input-wake --input-wake-spread
# Optional physical mouse comparison
py -3 @clientArgs build/live-abba @options --renderer-abba --live-input
```

Use a separate empty output directory each time. The short probes target
125, 500 and 1000 Hz (dense), plus irregular reversals and pauses.
Inspect the motion CSV for actual send spacing. Multiple events can land
in one frame. The client timestamps the latest motion used per moving frame.
Keep the physical mouse idle during replays.

The 90-second aim probe uses Windows SendInput for 4,400 relative moves
and 176 Mouse1 presses held for 40 ms each. The 600-second option repeats
the same two-second cycle 299 times for 29,900 moves and 1,196 presses.
Both aim modes leave the
command buffer free for +attack by using com_perfTraceQuitFrames instead
of scripted light animation and wait commands. The automated probe checks
coverage against the recorded send times in probe.aim.csv. Latency starts
at the SDL timestamp and ends at the matched PresentMon display event.
Primary input measures the command frame, excluding physical switch delay
and without verifying a visible muzzle flash.
For an unprivileged client-only run, use `--aim-fire` without
`--presentmon` or `--etw-probe`. The `sdl_to_client` distributions stop
at command sampling and cannot establish the display latency goal.

During live ABBA use the same physical mouse settings, route and actions
in each trial. The live run uses normal simulation, visible gun and HUD,
and a regular spawn. Verify Mouse1 is bound to +attack. Move, flick,
stop and fire isolated shots throughout each trial. Record the device
rate. Compare `sdl_motion_to_display` and `sdl_primary_to_display`
separately with their observed and matched counts. The primary channel
requires an SDL left press and a new primary command in the same sample.
`latency_goal` checks mean and P99 below 6 ms, leaving P99 unset below
100 matches. This reporting floor alone cannot establish confidence.
Retain all samples and compare repeats. These estimates stop at the
display timestamp of one matched present. They exclude device transit
and panel response and cannot prove when a shot changed a pixel.

### Separate scheduler diagnostic

Build the optional Windows helper in MSYS2 CLANG64.

```sh
clang -O2 tests/hitch_etw.c -ladvapi32 -lole32 -o build/hitch_etw.exe
```

In the same elevated PowerShell use a fresh output directory.

```powershell
py -3 @clientArgs build/kernel-probe @options --renderer vulkan --etw-probe --kernel-etw build/hitch_etw.exe
py -3 @clientArgs build/kernel-abba @options --renderer-abba --kernel-etw build/hitch_etw.exe --replay-mouse --mouse-pattern sweep
```

The optional system ETW session adds load. Keep its runs separate from
performance baselines. It starts after the first QPC anchor and saves
only main-thread switches, ready notifications, hard faults and disk
completion markers. Compare `off_cpu_ms` with `observed_ready_ms`.
A ready thread may wait for CPU time. Missing wake events remain unknown.
I/O markers are correlations. Do not infer causality from a count.
Discard sessions reporting event loss. Keep raw traces local.

### Reading the timelines

The presentation harness now turns off `r_dlightShadowProfile` after
loading the scene. Earlier portable runs logged shadow work every frame.
Keep this instrumentation change in mind when comparing historical data.
Dedicated shadow sweeps retain the work counters.

With `com_perfTrace 1`, stop with `com_perfTrace 0` to flush. The harness
does this automatically. All backends use the same 8/16/32 ms counters.
`hitches.slowest` lists the longest 32 intervals and adjacent ETW presents.
`stages_us` stores endpoint offsets since the previous frame, with two
neighbours on each side, up to 256 rows plus the peak. Missing stages
use -1. The full trace cost means include normal frames and the harness
tail beyond the first 600 seconds. Render covers CPU elapsed time from
render start through submission, including Vulkan slot wait/recycling and
acquire. Present covers submission through renderer return. Avoid adding
overlapping stages or treating them as GPU execution time. Monitor these
costs even at the FPS cap. Windows retains up to 152,000 moving or clicking
frames and rejects overflow for latency analysis.

## Reproduce the Windows comparison

- [x] Pull main with `git pull --ff-only origin main`. Record `git rev-parse HEAD`.
  Follow [Windows setup](render-profile.md#capture-etw-in-the-same-run)
  and the build instructions immediately above it. Rebuild the client,
  game and **both** renderers in MSYS2 CLANG64. Refresh the Vulkan and
  OpenGL DLLs in the test install root and the base packs and VM.
  Confirm OpenGL 4.6 support. Use an isolated home and the same desktop mode
  for all trials. Run `py -3 tests/presentation_etw_test.py` first.
- [ ] Warm the GPU on AC. Record GPU, driver, clock range, power profile,
  resolution, refresh rate, VRR, present mode and any driver overrides.
  Use a focused elevated PowerShell with PresentMon console 2.6.1.
  From the repository root, choose a fresh output directory and run

```powershell
py -3 tests/shadow-cache-benchmark.py build/wired.x64.exe C:/Wired/test-home build/api-abba --install C:/Wired/test-install --renderer-abba --presentmon C:/Wired/tools/presentmon/PresentMon-2.6.1-x64.exe --replay-mouse --mouse-pattern sweep --motion-pacing
```

- [x] Leave Wired focused for all four trials (over 40 minutes).
  A1 and A2 use synchronous Vulkan. B1 and B2 use native OpenGL.
  Order is A1, B1, B2, A2. Each measures 600 seconds at a 250 FPS target
  on arena1 with a warm GPU cache, four moving lights, two shadow slots,
  borderless desktop and swap interval zero. Keep image quality unchanged.
  Leave the physical mouse idle during the automated replay.
  Inspect the final PNGs for camera drift and rendering discrepancies.
  For a fixed camera control, repeat without `--presentmon` in a new folder.
- [x] Report all four JSONs separately below. Include render FPS,
  frame P95/P99/P99.9 in ms, displayed FPS, dropped presents, mean and
  median present-to-display, mean input-to-display and input sample count.
  Compare A1 vs A2 for drift before interpreting the API difference.
  Check the raw CSV for GPU completion timestamps and separate completion
  from display where supported. Keep raw traces, logs and images local.
  Missing ETW data, `etw_error` or null input means unavailable.
  If OpenGL has incomplete ETW events, inspect the session log and
  swapchain identifiers before drawing latency conclusions.
- [x] Evaluate mean and P99 SDL input-to-display below 6 ms at 250 FPS.
  The timing match cannot prove which event affected a pixel.
  If Vulkan trails OpenGL, repeat with `--presentation-abba` in a fresh
  folder to isolate the Vulkan worker (0/1/1/0). Keep the same build.
  This API comparison alone cannot isolate the shared residency change.

## Evidence so far

[Previous Windows results](render-profile.md#windows-result-2026-12-17)
on the RTX 4070 Ti at 2560×1440, 240 Hz showed about 250 FPS and about
4.1 ms median present-to-display on native Vulkan. Input latency remains
unmeasured there. On macOS, short shared residency trials averaged
5.334 ms on Metal and 7.847 ms on MoltenVK from synthetic input sampling
to drawable presentation. Different timestamps and hardware preclude a
direct comparison. The source of the MoltenVK delay remains open.

## New Windows results

### 2026-12-18 · RTX 4070 Ti, native Vulkan and OpenGL

Tested `107b36a39510ef36699cb18aeb97a7319a3e57c4` plus local changes.
MSYS2 CLANG64 Release, Windows high performance on AC, NVIDIA 610.88,
Vulkan 1.4.341 and OpenGL 4.6. Both APIs reported the RTX 4070 Ti.
The borderless drawable was 2560 × 1440 on a 240 Hz desktop. Windows
assigned the active display to AMD Radeon Graphics. OpenGL initially chose
that adapter and ran at 21.2 FPS in a 500-frame probe. Vulkan selected
the RTX even without an override. For **all four** trials a temporary
copy of the same client had the Windows high-performance GPU preference
(`GpuPreference=2;`). The preference and copy were removed after A2.
VRR and driver control panel overrides were not verified. Vulkan reported
IMMEDIATE, sync, three images, two frames in flight. Both requested swap
interval zero. OpenGL's effective presentation mode is unknown.

Each trial passed all 755 focus checks and warmed the GPU light cache
before START_BENCH. The table uses the first 600 seconds of each JSON
in local `build/api280a/`. GPU samples every 15 seconds within those
windows reported 2775 MHz throughout.

| Trial | Renderer | Render FPS | P95 ms | P99 ms | P99.9 ms | Max ms | Mean GPU load |
|---|---|---:|---:|---:|---:|---:|---:|
| A1 | Vulkan | 250.001 | 4.089 | 4.161 | 4.312 | 5.880 | 77.3% |
| B1 | OpenGL | 184.643 | 7.688 | 7.872 | 7.902 | 8.456 | 100% |
| B2 | OpenGL | 190.412 | 7.631 | 7.666 | 7.697 | 8.754 | 100% |
| A2 | Vulkan | 249.986 | 4.096 | 4.175 | 4.320 | 26.745 | 77.0% |

A2 was 0.015 FPS below A1 and P99 increased by 0.0133 ms. A2 had
23.225 and 26.7445 ms spikes in buckets 151 and 153. Vulkan sustained
the cap. OpenGL saturated the GPU and gained 5.77 FPS between B1 and B2.
The final PNGs show different camera angles, especially the vertical
framing in B1. The floor under the arch looks lighter in OpenGL and
the torch differs. A fixed-camera control is needed to assess the images
and separate scene variation from API cost.

**ETW unavailable for A1, B1, B2 and A2.** Each JSON has null `etw`
and a missing CSV error. Each elevated PresentMon 2.6.1 session logged
“Started recording.” No swapchain rows were available. Displayed FPS,
dropped presents, mean and median present-to-display, completion timing,
mean input-to-display and input sample counts are all unknown for each
trial. The 6 ms target remains open. Render FPS cannot establish a latency
lead or the impact of shared residency.

### Reproduction and next experiments

- Build packages and manifests together after WASM compilation. Parallel
  make previously left old manifests beside new archives. Verify each
  installed SHA-256. For an empty profile, run `projectCookMaterials` on
  arena1 using a matching Debug renderer first. This produced 88 files
  under `base/materials/cooked`. Release requires the catalog to load it.
- This run includes the Windows OpenGL sRGB check. The AMD default buffer
  reported GL_LINEAR but encoded 0.5 gray as 188. The first frame verifies
  conversion on such buffers. Keep the renderer device names in the JSON.
- The short checks and subsequent API comparison are recorded below.
  Repeat the Vulkan worker comparison only if display evidence warrants it.

### Short ETW diagnostics · 2026-12-18

Windows build 26300, same RTX and driver. Elevated PresentMon 2.6.1 ran
for 26 seconds. Three simultaneous Wired-only sessions produced no CSV.
The full session reported 336,218 lost events, GPU tracking disabled
reported 311,424, and display, GPU and input tracking disabled reported
10,408. These loss counts cover the sessions, not just the game. The
Windows session was running and the DXGI provider listed the Wired PID.

A separate Windows file trace in local `build/pmcheck3/` had 791,060
events, 310,964 lost events and zero lost buffers. OpenTrace counted
3,702 DxgKrnl PresentQueuePacket starts (ID 469) for PID 40844.
Exactly 2,501 occurred in the ten seconds from the game's QPC anchor
2382732605503 at 10 MHz. No DXGI Present start/stop pair (42/43) or
DxgKrnl Present (184) appeared in the file. PresentMon also produced
no rows replaying the ETL without a process filter. Queue submission
alone cannot establish display time or the input latency target.

Use the [single short probe](render-profile.md#capture-etw-in-the-same-run)
to validate the capture path before any longer runs. Capture and stop
messages go to distinct logs. The probe fails if ETW evidence is missing
and reports the lost event count when available.

### Recovery verified · 2026-12-18

A narrower 15-second trace still lost 28,901 events. An elevated
`logman query -ets` showed the legacy `WiredPM` trace running with no
PresentMon process. It was a real-time DXGI and DxgKrnl session with
274,039 buffers written. Stopping only this abandoned session restored
CSV output immediately. No driver, display mode or PresentMon change
was necessary. See [recovery steps](render-profile.md#capture-etw-in-the-same-run).

Three consecutive Vulkan probes on the RTX 4070 Ti each produced 2,501
displayed presents in a ten-second QPC window, a single swapchain and
zero drops. All measured rows used DXGI hardware independent flip.

| Local run | PID | Render FPS | Displayed FPS | Mean present → display ms | Median ms | Mean present → render complete ms |
|---|---:|---:|---:|---:|---:|---:|
| pmcheck6 | 36908 | 250.072 | 250.135 | 3.938 | 4.066 | 3.920 |
| pmcheck7 | 11724 | 250.070 | 250.100 | 3.933 | 4.063 | 3.915 |
| pmcheck8 | 29876 | 250.061 | 250.108 | 3.889 | 4.038 | 3.871 |

Checks before and after the last two probes found no lingering Wired
sessions. All three CSVs contained only zero `msSinceInput` values, and
all final PNG hashes matched. These probes have no usable input observations.
The previous long runs still lack ETW data.

### Short mouse probes · 2026-12-18

Two synchronous Vulkan runs with deliberate mouse motion confirmed that
Wired received nonzero motion, even with zero `msSinceInput` throughout.
In the second run PresentMon 2.6.1 also recorded a simultaneous v2 CSV.
Its `AllInputToPhotonLatency` was unavailable throughout the measured
window. Changing the CSV format alone did not fix the problem.

An independent check matched each client sample to the first subsequent
present in the same QPC window. The zero-based CSV row index minus the
Wired frame number was exactly 11 for every matched frame in both runs.
The largest sample-to-present gap was 1.914 ms. Many DXGI events were
logged just after EndFrame returned, so the final instrumentation uses
the next client sample as the exclusive upper bound.

| Local run | Moving frames | Mean sample → display ms | Median ms | P95 ms |
|---|---:|---:|---:|---:|
| input280a | 1,913 | 4.849 | 4.881 | 5.781 |
| input280b | 1,824 | 4.781 | 4.804 | 5.721 |

These are estimates from client command sampling, excluding earlier
input delivery. Keep them separate from the original ETW input metric.

### SDL motion timing verified · 2026-12-19

The stationary control (`build/input280d`) reported no movement samples.
With deliberate motion, `build/input280e/probe.json` recorded 250.064
render FPS and 2,501 displayed presents in 10.001 seconds on synchronous
Vulkan, RTX 4070 Ti. All used a single DXGI independent-flip swapchain
for PID 22220, with zero drops. Of 2,226 frames with motion, 2,225
matched a unique present in the measurement window. The CSV index minus
the frame number was 11 throughout. 2,224 also had a valid in-window
SDL motion timestamp.

| Start of interval ending at ETW display | Samples | Mean ms | Median ms | P95 ms | P99 ms |
|---|---:|---:|---:|---:|---:|
| Latest SDL motion timestamp | 2,224 | 5.217 | 5.245 | 6.483 | 7.888 |
| Wired command sampling | 2,225 | 4.931 | 5.033 | 5.750 | 5.886 |
| Present request | 2,501 | 3.877 | 4.020 | 4.676 | 4.767 |

A live counter on the PresentMon trace saw 8,031 Win32k device-read
completions (event 73, system-wide), zero RetrieveInputMessage events
(63) for Wired and 2,501 Wired DXGI Present starts. PresentMon 2.6.1
uses the retrieval event to associate device reads with a process.
This explains the zero input ages despite confirmed movement. Retain
`input_to_display: null`. The SDL estimate is below 6 ms on average
in this short probe. It does not establish hardware-to-photon latency.
No long run was performed for this check.

### Renderer ABBA with SDL and PresentMon · 2026-12-19

Local `build/sdl280abba1/{A1,B1,B2,A2}.json`, revision
`107b36a39510ef36699cb18aeb97a7319a3e57c4` plus local changes including
SDL motion timestamps. Same install, home, desktop, settings and temporary
GPU preference as the previous renderer comparison. Both renderers logged
RTX 4070 Ti. Windows High performance, NVIDIA 610.88, 2560 × 1440 at
240 Hz, 250 FPS cap. VRR and driver overrides remain unverified.
Vulkan used synchronous IMMEDIATE. Removed the test copy and preference
after A2. Each trial warmed the GPU light cache before timing, passed
755/755 focus checks and used its first 600 seconds for analysis.
GPU clock range was 2775–2790 MHz across 40 readings per trial.

| Trial | API | Render FPS | P95 ms | P99 ms | P99.9 ms | Max ms | Mean GPU load |
|---|---|---:|---:|---:|---:|---:|---:|
| A1 | Vulkan | 249.997 | 4.108 | 4.194 | 4.423 | 14.036 | 76.1% |
| B1 | OpenGL | 190.659 | 7.628 | 7.650 | 7.677 | 8.174 | 100% |
| B2 | OpenGL | 190.801 | 7.629 | 7.649 | 7.678 | 8.136 | 100% |
| A2 | Vulkan | 249.999 | 4.113 | 4.196 | 4.397 | 11.489 | 77.0% |

PresentMon 2.6.1 produced one DXGI independent-flip swapchain per PID,
sync interval 0, tearing allowed. Times below are milliseconds from
present request to ETW display or render completion. The last column
averages the per-frame difference. Coincident timestamps on OpenGL
limit interpretation of the GPU/display split.

| Trial | Displayed FPS | Presents | Drops | Display mean | Display median | Completion mean | Completion → display |
|---|---:|---:|---:|---:|---:|---:|---:|
| A1 | 249.998 | 149,999 | 0 | 3.8754 | 4.0311 | 3.8584 | 0.0169 |
| B1 | 190.660 | 114,396 | 0 | 8.6857 | 8.8798 | 8.6857 | 0.0000 |
| B2 | 190.800 | 114,481 | 0 | 8.6935 | 8.8883 | 8.6935 | 0.0000 |
| A2 | 250.000 | 150,000 | 0 | 3.8993 | 4.0365 | 3.8848 | 0.0145 |

A2 gained 0.002 FPS over A1 and mean present-to-display rose 0.024 ms.
A1 ended facing farther left. B1, B2 and A2 snapshots share framing,
with warmer torch lighting in A2. In those stationary trials Vulkan
held the cap and averaged about 4.79 ms less present-to-display than
GPU-saturated OpenGL. These runs do not isolate shared residency.

**Partial input coverage.** PresentMon input ages were unavailable in
all four trials. A1 had 48,086 moving client frames averaging 4.836 ms
from sampling to display. Of these, 48,085 had valid SDL timestamps,
all with the same frame-to-CSV index offset in the measured window.
SDL motion to ETW display averaged **5.547 ms** (median 5.497, P95
7.210, P99 8.476). B1, B2 and A2 each had zero moving frames and
unavailable SDL latency. Only A1 demonstrated a mean below 6 ms at
250 FPS. This measures software timing and excludes physical input
and panel latency.

The separate 10-second OpenGL preflight in `build/sdl280gl1/probe.json`
on the RTX verified 1,739 matched SDL samples at 220.764 FPS, mean
9.966 ms, median 9.089 ms and P95 14.629 ms. Keep this outside the ABBA
comparison. For paired input evidence, repeat with deliberate motion
inside each 600-second window and check live movement counts per trial.

### Automated relative motion ABBA · 2026-12-19

Same local Release binaries, RTX 4070 Ti, 610.88, 2560 × 1440, 240 Hz
desktop and 250 FPS cap as above. Temporary GPU preference and copy
removed. Added `--replay-mouse` to the Windows PresentMon harness.
Both short probes matched all 400 sends. Each 600-second trial replayed
the same 4,000 relative Windows SendInput events in ten eight-second
bursts at 50 Hz. All four CSV schedules matched exactly in offset and
delta. Maximum observed scheduling lateness was 0.998 ms. Every trial
passed 755 focus checks, warmed the light cache, used a single DXGI
swapchain and recorded zero drops. GPU clocks covered 2775–2790 MHz.

Use local `build/replay280a/abba/{A1,B1,B2,A2}.matched.json`. The
original JSONs predate the replay filter. Reprocessing the original
logs and traces matched one SDL timestamp within 10 ms of each send
to one displayed present in the corresponding client frame. Each row
has 4,000 matched samples. Times in milliseconds.

| Trial | API | SDL → sample mean | Sample → display mean | SDL → display mean | Median | P95 | P99 |
|---|---|---:|---:|---:|---:|---:|---:|
| A1 | Vulkan | 3.577 | 5.027 | 8.604 | 8.676 | 9.465 | 9.637 |
| B1 | OpenGL | 2.722 | 12.236 | 14.958 | 14.964 | 17.983 | 19.712 |
| B2 | OpenGL | 2.699 | 12.314 | 15.013 | 15.011 | 17.887 | 19.469 |
| A2 | Vulkan | 3.592 | 5.101 | 8.693 | 8.803 | 9.511 | 9.702 |

| Trial | Render FPS | Frame P95 / P99 / P99.9 ms | Displayed FPS | Presents | Present → display mean / median ms | GPU load |
|---|---:|---|---:|---:|---|---:|
| A1 | 250.001 | 4.115 / 4.206 / 4.380 | 250.002 | 150,001 | 3.904 / 4.042 | 77% |
| B1 | 190.617 | 7.634 / 7.657 / 7.688 | 190.616 | 114,370 | 8.690 / 8.895 | 100% |
| B2 | 190.790 | 7.628 / 7.650 / 7.679 | 190.789 | 114,474 | 8.762 / 8.942 | 100% |
| A2 | 250.001 | 4.109 / 4.188 / 4.365 | 250.002 | 150,001 | 3.891 / 4.034 | 77% |

A1 had 23 extra motion frames outside the schedule after burst two.
Filtering removes those samples but cannot undo the changed camera
angle visible in A1's final screenshot. A2 averaged 0.089 ms above A1.
B1, B2 and A2 ended with matching framing. Comparing only these three,
Vulkan averaged 6.293 ms less SDL-to-display time than OpenGL. Including
A1 gives 8.649 vs 14.986 ms. PresentMon reported one implausible input
age of about 488 seconds in A1 and none elsewhere. Ignore that channel.

Neither API met 6 ms mean SDL-to-display under this synthetic schedule.
The 20 ms period aligned with every fifth Vulkan frame, so SDL events
typically waited nearly a full frame before sampling. A physical mouse
can deliver many events per frame and the metric uses the latest one.
These timings exclude pre-SDL and panel latency. For a follow-up, vary
the start phase across bursts while preserving identical schedules across
APIs and discard trials with unscheduled camera movement.

### RenderDoc optimization checks · 2026-12-19

See [GPU events and image checks](TASK-280-renderdoc.md). Same RTX,
desktop, quality, cache and 250 FPS target. All performance probes
below ran with RenderDoc detached. Each used the first ten seconds of
3,000 frames after warm-up. The long post-change ABBA follows below.

Local `build/rdtrial1` used PresentMon and the first changes only
(OpenGL sky order and Vulkan empty particles). The 50 Hz sweep replay
shifted the target offset by 0–3 ms across successive half-sweeps.
Each matched 400 samples with no dropped presents. Per-trial means
and P95 are milliseconds. These are latest SDL motion timestamps to
ETW display, with command sampling and present timing shown separately.

| API and variant | FPS | SDL mean | SDL P95 | Sample → display | Present → display |
|---|---:|---:|---:|---:|---:|
| Vulkan base | 250.072 | 7.171 | 9.273 | 5.124 | 3.919 |
| Vulkan opt1 | 250.069 | 6.851 | 8.884 | 4.722 | 3.515 |
| OpenGL base | 189.956 | 14.812 | 18.032 | 12.106 | 8.527 |
| OpenGL opt1 | 249.462 | 8.316 | 10.472 | 6.414 | 2.924 |

Separate opt1 fixed 50 Hz probes averaged 8.276 ms on Vulkan and
8.828 ms on OpenGL. Keep these separate from the phase sweep.

Local `build/fixed1` compared the base and final DLLs with motion off
and no ETW. Final includes frustum and BSP visibility in the OpenGL
main world and the written decal range in Vulkan. Within each API,
base and final screenshots had identical SHA-256 hashes. The final
Vulkan 200-frame GPU trace ended at 1.244 ms total.

| API and variant | FPS | Frame P95 ms | P99 ms | P99.9 ms |
|---|---:|---:|---:|---:|
| Vulkan base | 250.069 | 4.100 | 4.186 | 4.288 |
| OpenGL base | 190.416 | 7.638 | 7.667 | 7.713 |
| OpenGL final | 250.117 | 4.179 | 4.347 | 4.669 |
| Vulkan final | 250.071 | 4.105 | 4.193 | 4.449 |

### Final DLLs with automated SDL motion · 2026-12-19

Local `build/rdtrial3`, eight ten-second probes on RTX 4070 Ti with
RenderDoc detached. Both DLLs in `build/rd280/install` matched the
Release build by SHA-256. The original `C:/Wired/test-install` retains
the baseline. Each trial passed all 15 focus checks and had one
swapchain. Across 20,009 presents there were zero drops. Independent
checks of the raw logs, motion CSVs and PresentMon rows reproduced
all 9,600 matched frame samples. PresentMon input ages were unavailable.

| Trial | Displayed FPS | Samples | SDL → display mean ms | P95 ms | P99 ms | Sample → display mean ms |
|---|---:|---:|---:|---:|---:|---:|
| Vulkan fixed | 250.219 | 400 | 5.441 | 6.196 | 6.451 | 4.677 |
| OpenGL fixed | 249.984 | 400 | 8.970 | 9.831 | 10.067 | 5.302 |
| OpenGL sweep | 250.002 | 400 | 7.396 | 9.406 | 9.867 | 5.182 |
| Vulkan sweep | 250.104 | 400 | 6.695 | 8.774 | 9.095 | 4.632 |
| Vulkan dense A1 | 250.103 | 2,000 | 5.229 | 6.070 | 6.279 | 4.567 |
| OpenGL dense B1 | 250.005 | 2,000 | 5.873 | 6.807 | 6.978 | 5.210 |
| OpenGL dense B2 | 249.973 | 2,000 | 5.851 | 6.754 | 7.026 | 5.184 |
| Vulkan dense A2 | 250.104 | 2,000 | 5.175 | 6.024 | 6.239 | 4.591 |

Dense ABBA averaged 5.202 ms on Vulkan and 5.862 ms on OpenGL.
Each eight-second burst sent 8,000 relative steps with a mean interval
of 1.000 ms. Only the latest SDL event per moving frame contributes.
Both APIs met the 6 ms mean target in both dense probes. Neither met
it in the 50 Hz phase sweep or at P95. Fixed 50 Hz timing is sensitive
to frame alignment. The fixed Vulkan result included only 0.764 ms
waiting for the client sample versus 3.668 ms for OpenGL. Use the
sweep for sparse input comparisons. Against the base sweep, Vulkan
improved by 0.476 ms and OpenGL by 7.415 ms. These short software
measurements do not establish sustained or physical input latency.

### Sparse input pacing · 2026-12-19

Opt-in Windows experiment on the same RTX 4070 Ti and 250 FPS profile.
Use `--motion-pacing` with the ETW harness to enable
`cl_frameAdmission 1` and `cl_motionPacing 1`. Both default to off.
The limiter tracks regular motion arrivals, shifts the frame phase in
bounded steps and polls for the expected report. It uses actual SDL
events. Isolated and irregular inputs can still wait a full frame.
OpenGL now reuses immutable world buffers across frames, dropping them
on level reset, registration reset, geometry replacement or destruction.

First revision in local `build/pace1`. Both controls used the same
renderer DLLs as the enabled trials. Each ten-second probe matched 400
SDL samples with a stable CSV index offset. All 3,200 matches verified
against the raw traces with zero dropped presents. Times in ms.

| API and pattern | Pacing | FPS | SDL → display mean | P95 | P99 | Frame P99.9 |
|---|---|---:|---:|---:|---:|---:|
| Vulkan sweep | off | 250.068 | 6.868 | 8.947 | 9.168 | 4.489 |
| OpenGL sweep | off | 250.040 | 7.240 | 9.248 | 9.598 | 4.647 |
| OpenGL sweep | on | 249.950 | 5.198 | 6.370 | 8.486 | 5.045 |
| Vulkan sweep | on | 249.985 | 4.830 | 5.885 | 8.097 | 5.032 |
| Vulkan fixed | on | 250.160 | 4.852 | 5.631 | 6.030 | 4.519 |
| OpenGL fixed | on | 250.034 | 5.174 | 6.044 | 6.540 | 4.639 |
| OpenGL sweep repeat | on | 249.950 | 5.171 | 6.111 | 8.182 | 5.072 |
| Vulkan sweep repeat | on | 249.983 | 4.889 | 5.761 | 8.308 | 5.053 |

The first revision met the mean and P95 thresholds on Vulkan. OpenGL
met the mean threshold only. Sweep frame P99.9 increased by about
0.4–0.6 ms. Check this trade-off before considering a default change.

Second revision reuses material records and indexed texture lookup in
OpenGL. The limiter opens the event window earlier and tolerates one
report in an adjacent frame.
Local `build/pacecheck2` covers SDL → client sampling only. With 400
sweep samples per API, Vulkan averaged 0.120 ms (P95 0.254) and OpenGL
0.120 ms (P95 0.246). Frame P99.9 was 5.336 and 5.329 ms respectively.
The OpenGL fixed-camera PNG in `build/paceimg` matched `build/fixed1`
byte for byte. All 24 selected native checks and 15 Python tests passed.

Second revision ETW results in local `build/pace3` with pacing enabled.
The executable and both renderer DLLs matched the current build by SHA-256.
Each 50 Hz pattern ran in Vulkan/OpenGL/OpenGL/Vulkan order on the RTX
4070 Ti. All eight ten-second runs stayed focused with zero dropped
presents. Recomputing mean and nearest-rank P95 from raw SDL timestamps
and PresentMon display times confirmed all 400 matches per run. Times in ms.

| API and pattern | FPS | SDL → display mean | P95 | P99 | Frame P99.9 |
|---|---:|---:|---:|---:|---:|
| Vulkan sweep | 249.989 | 4.785 | 5.519 | 7.201 | 5.326 |
| OpenGL sweep | 249.971 | 5.113 | 5.716 | 7.764 | 5.488 |
| OpenGL sweep repeat | 250.075 | 5.038 | 5.760 | 6.482 | 5.431 |
| Vulkan sweep repeat | 249.985 | 4.805 | 5.454 | 6.804 | 5.348 |
| Vulkan fixed | 250.170 | 4.783 | 5.378 | 5.505 | 4.756 |
| OpenGL fixed | 250.047 | 5.003 | 5.700 | 5.906 | 5.026 |
| OpenGL fixed repeat | 250.049 | 5.028 | 5.735 | 5.943 | 4.835 |
| Vulkan fixed repeat | 250.066 | 4.763 | 5.388 | 5.640 | 4.821 |

Mean and P95 were below 6 ms in every run. Across all runs, 39 of
3,200 events took at least 6 ms. Sweep frame P99.9 rose to 5.33–5.49 ms
compared with 4.49–4.65 ms in the first revision's unpaced controls.
PresentMon supplied no input ages. These results cover automated regular
motion from SDL to displayed present. Physical latency and irregular
input remain unverified.

### Sparse P99 and frame variation

Of the 39 slow events in `build/pace3`, 19 occurred in the first three
reports and 12 at early phase changes. The shared limiter now spreads
the correction, can start on a stale second report and learns recurring
phase changes from SDL timestamps. No replay schedule is passed to the
engine. Both experimental switches remain off by default.

Local `build/pace4`, same RTX 4070 Ti setup and ABBA order per pattern.
Each row includes all 400 events, including acquisition. Raw ETW and SDL
records reproduced the mean and nearest-rank P95 and P99 with zero
dropped presents. Step is the median absolute change between consecutive
frame times. All durations are in ms.

| API and pattern | FPS | SDL → display mean | P95 | P99 | Step | Frame P99.9 |
|---|---:|---:|---:|---:|---:|---:|
| Vulkan sweep | 249.980 | 4.643 | 5.422 | 5.708 | 0.130 | 5.294 |
| OpenGL sweep | 250.022 | 5.060 | 5.839 | 6.073 | 0.145 | 4.999 |
| OpenGL sweep repeat | 250.026 | 4.980 | 5.743 | 5.986 | 0.144 | 5.170 |
| Vulkan sweep repeat | 250.059 | 4.692 | 5.479 | 5.743 | 0.126 | 4.986 |
| Vulkan fixed | 250.056 | 4.754 | 5.511 | 5.700 | 0.124 | 4.702 |
| OpenGL fixed | 250.042 | 5.015 | 5.728 | 6.032 | 0.138 | 4.735 |
| OpenGL fixed repeat | 250.041 | 4.991 | 5.730 | 5.997 | 0.142 | 4.630 |
| Vulkan fixed repeat | 250.168 | 4.762 | 5.450 | 5.652 | 0.140 | 4.660 |

Step and frame P99.9 fell in all eight paired comparisons with pace3.
Vulkan met the P99 goal in all four probes. OpenGL missed twice.

The subsequent OpenGL revision batches consecutive UI primitives with
the same material, preserving character preview insertion order. It also
skips redundant texture binds and uniform uploads between world draws.
The sky invalidates this state. Fixed-camera PNGs from `build/batchimg`
and `build/stateimg` matched `build/paceimg` byte for byte. All 24 selected
native and source checks and 15 Python tests passed.

### OpenGL P99 after batching and world state reuse

Local `build/pace5`, same RTX 4070 Ti and 250 FPS profile with
`cl_frameAdmission 1` and `cl_motionPacing 1`. The executable and OpenGL
DLL matched the latest build by SHA-256. Each ten-second probe matched
400 automated 50 Hz motion events. Raw SDL timestamps and PresentMon
display times reproduced the mean and nearest-rank P95 and P99 in ms.

| Pattern | FPS | SDL → display mean | P95 | P99 | Step | Frame P99.9 |
|---|---:|---:|---:|---:|---:|---:|
| Sweep | 250.134 | 4.742 | 5.481 | 5.743 | 0.149 | 5.020 |
| Sweep repeat | 250.046 | 4.824 | 5.529 | 5.800 | 0.140 | 5.052 |
| Fixed | 250.033 | 4.790 | 5.503 | 5.872 | 0.137 | 4.761 |
| Fixed repeat | 250.052 | 4.751 | 5.435 | 5.609 | 0.131 | 4.620 |

All four P99 values were below 6 ms. Eleven of 1,600 individual events
took at least 6 ms. No presents dropped. Frame P99.9 improved in two
of the four comparisons with pace4. PresentMon supplied no input ages.
These short software measurements exclude physical mouse and panel latency.

### Long sparse-motion ABBA · 2026-12-19

Local `build/longpace1`, Release based on `e28499ec5` plus the TASK-280
changes before switching the defaults. RTX 4070 Ti, NVIDIA 610.88,
2560 × 1440 borderless on a 240 Hz desktop, 250 FPS cap, synchronous
Vulkan and native OpenGL 4.6. Ran `--renderer-abba --presentmon <exe> --replay-mouse
--mouse-pattern sweep --motion-pacing` with both settings explicitly on.
Each 600 s window included ten 8 s bursts of 50 Hz relative motion.
Recomputing from raw SDL and ETW timestamps confirmed 4,000 matches per
run, one swapchain per process, full focus and zero dropped presents.
All durations below are in ms.

#### Input-to-display by trial

The replay filter requires a unique send within 10 ms before the SDL
event and a single displayed present in the client sample interval.
The first distribution uses `etw.sdl_motion_to_display`. Each trial
sent 4,000 movements. The sample column counts matched events only.

| Trial | Samples | Mean | Median | P95 | P99 | P99.9 | ≥ 6 ms |
|---|---:|---:|---:|---:|---:|---:|---:|
| A1 Vulkan | 4,000 | 4.7844 | 4.8396 | 5.4584 | 5.6855 | 8.4354 | 15 |
| B1 OpenGL | 4,000 | 4.7938 | 4.8577 | 5.4806 | 5.7542 | 8.5878 | 21 |
| B2 OpenGL | 4,000 | 4.8308 | 4.8942 | 5.5027 | 5.8130 | 8.2564 | 19 |
| A2 Vulkan | 4,000 | 4.7938 | 4.8520 | 5.4704 | 5.7540 | 8.4536 | 23 |

Client sampling starts later than the SDL event. PresentMon's separate
`etw.input_to_display` channel had only four usable input ages in total.
Its samples cannot characterize this replay or establish a P99.
A dash indicates an unavailable mean.

| Trial | Moving frames | SDL → sample mean | Sample → display mean | PresentMon input samples | PresentMon input → display mean |
|---|---:|---:|---:|---:|---:|
| A1 Vulkan | 4,000 | 0.0898 | 4.6947 | 2 | 7.0111 |
| B1 OpenGL | 4,282 | 0.0936 | 4.7002 | 0 | — |
| B2 OpenGL | 4,000 | 0.0984 | 4.7323 | 0 | — |
| A2 Vulkan | 4,000 | 0.0954 | 4.6984 | 2 | 6.8629 |

#### Frame times and presentation

Step is the median absolute change in adjacent frame intervals.

| Trial | Render FPS | Step | Frame P95 | P99 | P99.9 | Max |
|---|---:|---:|---:|---:|---:|---:|
| A1 Vulkan | 249.998 | 0.0591 | 4.1098 | 4.2630 | 4.5657 | 8.3313 |
| B1 OpenGL | 250.000 | 0.0634 | 4.1190 | 4.2662 | 4.6808 | 5.7867 |
| B2 OpenGL | 250.002 | 0.0625 | 4.1239 | 4.2916 | 4.6961 | 6.6973 |
| A2 Vulkan | 249.975 | 0.0599 | 4.1100 | 4.2582 | 4.6480 | 67.6573 |

| Trial | Displayed FPS | Presents | Drops | Present → display mean / median | Present → GPU complete mean | GPU complete → display mean |
|---|---:|---:|---:|---:|---:|---:|
| A1 Vulkan | 249.9982 | 149,999 | 0 | 3.5283 / 3.6197 | 3.5039 | 0.0245 |
| B1 OpenGL | 249.9985 | 150,000 | 0 | 3.0668 / 3.1770 | 3.0392 | 0.0275 |
| B2 OpenGL | 250.0012 | 150,002 | 0 | 3.0701 / 3.1835 | 3.0423 | 0.0279 |
| A2 Vulkan | 249.9752 | 149,985 | 0 | 3.5193 / 3.6124 | 3.4955 | 0.0238 |

From A1 to A2, mean SDL latency rose 0.0094 ms and P99 rose 0.0685 ms.
The pooled P99 difference between APIs was 0.0605 ms, smaller than
that Vulkan drift. This run supports the threshold for both renderers
without establishing a reliable speed ranking.

All four trial P99 values passed the 6 ms goal. Of 16,000 events,
78 took at least 6 ms. Three individual bursts exceeded the P99 goal
(B1 minute 4 at 6.105, B2 minute 1 at 6.019, A2 minute 7 at 6.051).
B1 had 282 additional motion samples at 575–582 s, outside the replay
bursts and excluded by the send matching rule. A2 had a single 67.657 ms
frame at 26.48 s during idle input. Its cause remains unknown.

Enabled `cl_frameAdmission` and `cl_motionPacing` by default on Windows
for Vulkan and OpenGL after these runs. Both switches remain temporary.
Fresh launches in `build/defaults280` confirmed both current and default
values of 1 on each renderer without command-line overrides. Use
`+set cl_motionPacing 0` for the unpaced control. Results cover regular
synthetic motion from SDL to display on this machine.

### Appendix · Earlier Vulkan presentation worker ABBA

These four complete baseline series measured the Vulkan worker before
the renderer comparison. Each row covers 600 seconds. A is synchronous
and B is asynchronous Vulkan. The local JSONs have no matched SDL
input-to-display channel, so the input sample count and latency are
unavailable. The percentiles below describe client frame intervals in ms.
See [Windows presentation traces](render-profile.md#windows-result-2026-12-17)
for the separate steady-window PresentMon results.

| Local build folder | Trial | Async | FPS | P95 | P99 | P99.9 | Max |
|---|---|---:|---:|---:|---:|---:|---:|
| vk-abba | A1 | 0 | 250.0012 | 4.0673 | 4.1217 | 4.2366 | 5.1462 |
| vk-abba | B1 | 1 | 250.0013 | 4.0661 | 4.1194 | 4.2190 | 6.4145 |
| vk-abba | B2 | 1 | 250.0013 | 4.0657 | 4.1167 | 4.2188 | 4.6147 |
| vk-abba | A2 | 0 | 249.5515 | 4.0670 | 4.1222 | 4.2355 | 1086.2546 |
| vk-abba-etw | A1 | 0 | 250.0013 | 4.0674 | 4.1237 | 4.2336 | 5.0863 |
| vk-abba-etw | B1 | 1 | 249.9987 | 4.0677 | 4.1254 | 4.2362 | 12.7536 |
| vk-abba-etw | B2 | 1 | 249.9983 | 4.0671 | 4.1278 | 4.2739 | 13.9783 |
| vk-abba-etw | A2 | 0 | 250.0012 | 4.0693 | 4.1260 | 4.2360 | 4.8025 |
| vk-abba-etw2 | A1 | 0 | 250.0013 | 4.0642 | 4.1185 | 4.2226 | 4.9818 |
| vk-abba-etw2 | B1 | 1 | 250.0013 | 4.0635 | 4.1140 | 4.2081 | 4.7595 |
| vk-abba-etw2 | B2 | 1 | 250.0013 | 4.0633 | 4.1176 | 4.2085 | 5.3252 |
| vk-abba-etw2 | A2 | 0 | 250.0013 | 4.0660 | 4.1227 | 4.2282 | 5.3529 |
| vk-abba-etw3 | A1 | 0 | 250.0013 | 4.0669 | 4.1193 | 4.2106 | 4.7555 |
| vk-abba-etw3 | B1 | 1 | 250.0013 | 4.0661 | 4.1156 | 4.2017 | 4.8004 |
| vk-abba-etw3 | B2 | 1 | 250.0013 | 4.0670 | 4.1196 | 4.2109 | 4.9161 |
| vk-abba-etw3 | A2 | 0 | 249.9985 | 4.0665 | 4.1209 | 4.2277 | 13.2837 |
