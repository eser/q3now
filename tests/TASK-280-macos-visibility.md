# TASK-280 · Floor flicker and GPU clocks

December 21, 2026. M4 Max, AC, 120 Hz. Base 0b0fb8d00.

## MoltenVK reproduction

In arena1, look toward the statue from 212 2360 82 at yaw −45.
Use the matched replay with four 800-unit lights and two shadow slots.
The floor in front of the pedestal briefly lost lighting on camera turns.
The same transition occurred with motion alone. Both selected origins
remained fixed during the sweep and the point cache refreshed zero faces.
The two-image and three-image paths both showed it.

On Apple, increase reversed-Z constant/slope bias from 8/0.002 to
16/0.02 during the Forward+ additive receiver pass. It reads scene depth
without writing it. Keep the original bias restoration, shadow maps,
materials, TAA and resolution. This targets coplanar depth rejection.
No per-fragment GPU trace proved the precise rejection mechanism.

Record only the Wired window via ScreenCaptureKit at 640×360 BGRA,
including the title bar, for 12 seconds at up to 60 Hz. For each adjacent
pair, average the absolute green-channel delta over x=[290,340),
y=[260,270). Count deltas above 25 on the 8-bit scale. These are
transitions, including recovery, and can miss single-frame glitches.
Compare captures separately from performance measurements.

| Three images | Frames | Transitions | Maximum |
|---|---:|---:|---:|
| Original, motion and fire | 691 | 2 | 50.58 |
| Original, motion only | 674 | 6 | 47.82 |
| Candidate, motion and fire | 684 | 0 | 19.32 |
| Candidate, motion only | 682 | 0 | 8.81 |
| Candidate, split submit, motion and fire | 666 | 0 | 20.33 |
| Rebuilt, motion and fire | 672 | 0 | 18.27 |

Check thin occluders and grazing angles on more maps for light leaks.
The crops do not establish full-frame parity or rule out separate texture issues.
The forced two-image, split-off probe crashed inside MoltenVK
`MVKPresentableSwapchainImage::presentCAMetalDrawable` during startup.
Reject this configuration for endurance testing. The split guard alone
cannot address that crash. Keep the reference on three images.

## Metal pass samples

From the Ninja build directory, build the private probe with
`WIRED_TEST_PASSES=1 python3 -B ../tests/mac_probe_build.py`. Use the
existing sensor with the `passes` phase and read each 90 s trial with
`python3 -B ../tests/mac_pass_cost.py task280/LABEL/00-metal-1111-250 90`.
Rebuild without the variable before timing. Splitting HUD and tonemap
introduces an extra store/load every 34 frames. Durations can overlap.
Group completion timestamps by device-wide sensor interval. The two
runs differed in thermal state, so clock alone cannot explain the gap.

| Metal stage | ≥1000 MHz median/P95 ms | <600 MHz median/P95 ms |
|---|---:|---:|
| World fragments | 0.9977/1.2771 | 2.0456/3.2769 |
| World vertices | 0.0292/0.0512 | 0.1402/1.4020 |
| TAA resolve | 0.6850/0.8638 | 1.2145/2.1083 |
| Tonemap | 0.0644/0.0800 | 0.1011/0.1838 |
| HUD | 0.0108/0.0138 | 0.0191/0.0325 |
| Combined output | 0.0678/0.0839 | 0.1055/0.1911 |

World sample counts were 1200 and 704. HUD counts were 600 and 351.
Batching adjacent compatible UI quads removed about 78.5% of UI draws.
In 90 s ABBA order, FPS was 200/148/161.7/152.9 and frame P99 was
10.836/20.224/11.475/13.746 ms. Only three seconds matched across
conditions. Reverted the candidate for lack of reproducible benefit.
World shading and TAA deserve investigation before further HUD work.

## Interpretation

The first preflight timed out under background load. All four subsequent
600 s legs passed preflight on AC with continuous focus, 250 FPS cap,
all four client controls, HUD and gun, 2560×1440 backing, no pass
counters or screen recording. Runs 00 and 03 used Metal. Runs 01 and
02 used MoltenVK with three images and split off. Follow the
[SDL replay protocol](TASK-280.md#macos-sdl-replay). Receipts count
distinct OS presentation timestamps. A 120 Hz panel cannot scan out
that many full frames. Unmatched events and missing receipts cannot
reliably identify physical drops. Latency is SDL to OS presentation
in ms. Input-to-photon latency remains unknown.

The last table matches 217 sensor intervals per trial without reuse,
CPU ≤20%, frequency spread ≤3%, equal thermal state and temperature
within 3 °C of the first Metal run. At 382–383 MHz, Metal delivered
lower latency and MoltenVK more frames with tighter tails. Neither
passed. These runs cannot isolate a performance effect of the bias
change. Windows RTX 4070 Ti motion P99 was 5.406–5.431 ms and Mouse1
P99 was 5.401–5.572 ms across Vulkan and OpenGL. Different hardware
and presentation APIs prevent attributing the difference to MoltenVK.
Retain all pacing controls. Retest on Windows separately and investigate
drawable lifetime at the two-image crash before resuming that experiment.

## AC endurance measurements

|Trial|Client FPS|Receipts/s|Intervals|P50/95/99/99.9/max ms|SD|Step|≥8 ms|Motion n/mean/P99|Mouse1 n/mean/P99|
|---|---|---|---|---|---|---|---|---|---|
|00|163.379|163.38|98027|6.112/8.587/11.322/14.036/22.746|1.69895|1.438|10383|29898/14.9724/22.4816|1196/15.5236/23.6788|
|01|186.726|184.41|112035|5.308/6.557/7.424/8.622/12.662|0.69767|0.31|359|29109/27.4469/35.8694|1171/27.3965/35.2655|
|02|183.872|181.51|110323|5.396/6.617/7.359/8.291/10.674|0.67353|0.323|221|29097/27.6956/35.1778|1167/27.8892/33.6284|
|03|154.25|154.25|92549|6.42/9.254/12.373/15.444/27.539|1.79398|1.436|13387|29899/15.906/25.5581|1196/15.8749/26.0512|

|Trial|Motion P99 per minute|Mouse1 P99 per minute|Unmatched move/press|Zero/missing/incomplete/ambiguous|
|---|---|---|---|---|
|00|21.492 / 20.2239 / 20.3392 / 20.8088 / 28.4026 / 22.4456 / 23.0991 / 21.6284 / 24.887 / 21.0346|20.8472 / 24.1983 / 20.4066 / 20.4071 / 25.9589 / 22.8154 / 24.6096 / 23.0839 / 23.6788 / 20.6802|2/0|1/0/0/2|
|01|39.2654 / 35.5725 / 36.2362 / 36.3539 / 35.1837 / 35.1558 / 35.1532 / 35.7654 / 35.7842 / 34.7629|36.2668 / 35.2493 / 35.234 / 35.2164 / 35.1926 / 35.1826 / 35.1633 / 34.1254 / 36.124 / 35.0931|791/25|0/0/0/2778|
|02|34.645 / 35.2815 / 35.9419 / 35.2285 / 34.5783 / 34.8932 / 34.8785 / 34.8544 / 35.8455 / 34.824|38.4782 / 33.6376 / 33.6126 / 33.5988 / 33.5738 / 33.5604 / 33.5471 / 33.5216 / 33.5115 / 33.4858|803/29|0/0/0/2838|
|03|33.8541 / 23.351 / 21.3093 / 21.4769 / 23.9154 / 21.3334 / 25.1584 / 21.9659 / 22.05 / 23.3868|42.116 / 24.2243 / 20.2807 / 20.29 / 23.393 / 19.5464 / 24.0924 / 19.9545 / 22.1911 / 22.8905|1/0|2/0/0/0|

|Trial|Minute means, MHz / °C / FPS|FPS correlation with MHz / °C|
|---|---|---|
|00|452/64.9/159.37, 501/66.4/190.65, 460/67.0/181.82, 416/66.9/167.13, 393/66.6/156.6, 382/66.2/154.19, 385/66.1/155.24, 388/66.0/156.39, 383/65.8/152.48, 395/66.2/159.8|0.884 / 0.336|
|01|570/66.9/218.95, 369/67.2/185.56, 361/66.7/176.52, 366/66.5/179.78, 373/66.6/183.87, 378/66.6/186.8, 373/66.7/183.72, 375/66.6/183.72, 372/66.5/182.33, 375/66.6/185.38|0.841 / -0.032|
|02|524/66.7/208.51, 362/66.8/178.6, 360/66.4/175.74, 362/66.3/178.04, 368/66.3/180.96, 372/66.4/182.71, 369/66.5/181.96, 368/66.6/181.71, 376/66.3/182.63, 384/66.1/187.33|0.844 / -0.053|
|03|463/65.7/136.24, 389/65.6/152.14, 399/65.7/159.96, 402/65.9/161.31, 399/66.0/158.67, 400/66.1/160.33, 390/66.0/153.92, 376/66.0/151.95, 378/66.4/152.52, 387/66.4/154.55|0.67 / -0.067|

|Trial|Windows|MHz|°C|FPS|Frame P99|Motion n/mean/P99|Mouse1 n/mean/P99|
|---|---|---|---|---|---|---|---|
|0|217|382|66.2|153.82|11.945|11147/15.7964/22.4475|444/16.3651/23.2991|
|1|217|382|66.7|189.24|6.878|10853/27.206/34.2579|428/27.3049/35.1633|
|2|217|383|66.4|188.32|6.903|10986/27.3214/34.2803|421/27.43/33.5883|
|3|217|382|66.0|150.44|12.701|10990/16.2765/25.8599|442/16.3208/28.3026|
