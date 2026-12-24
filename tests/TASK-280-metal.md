# TASK-280 · Metal drawable timing

Wired, arena1, fixed camera position, two moving shadow lights, 250 FPS cap,
swap interval zero, identical shaders and output settings. A uses normal late
acquisition. B sets `WIRED_METAL_ASYNC_DRAWABLE=1` at process launch.
The worker holds one outstanding layer request. When the request is ready,
the current scene uses it. There is no FIFO of saved scenes. Metal schedules
presentation on the output command as usual. A failed frame has no presentation
receipt. With both GPU slots occupied the renderer consumes the pending request
instead of feeding an unbounded stream of offscreen scenes into the GPU.

## Matched runs

Each trial contains 4,000 focused frames after warm-up. Fullscreen ran first at
3600×2260, followed by a 1280×720 window at 2560×1440 backing resolution.
Compare A and B within each mode. Times are ms. The merged rows pool raw
intervals and use nearest-rank percentiles. Display FPS counts distinct
Metal presentation timestamps per elapsed presentation time. It does not
measure the physical refresh rate.

| Mode | Trial | Engine FPS | Display FPS | P95 | P99 | P99.9 | ≥8 ms | Missed | Distinct displays | Input mean | Input P99 | Next display mean |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Fullscreen | A3 | 212.418 | 210.632 | 5.113 | 6.386 | 10.010 | 22 | 0 | 3965 | 11.656 | 18.738 | 11.713 |
| Fullscreen | B3 | 201.933 | 200.665 | 5.679 | 6.921 | 10.080 | 33 | 15 | 3975 | 12.934 | 20.811 | 12.959 |
| Fullscreen | B4 | 201.145 | 199.104 | 5.326 | 6.628 | 10.042 | 29 | 13 | 3958 | 12.478 | 19.530 | 12.525 |
| Fullscreen | A4 | 195.245 | 194.290 | 5.571 | 6.429 | 10.225 | 21 | 0 | 3979 | 12.377 | 20.363 | 12.410 |
| Fullscreen | A pooled | 203.470 | 202.117 | 5.516 | 6.392 | 10.171 | 43 | 0 | 7944 | 12.017 | 19.735 | 12.062 |
| Fullscreen | B pooled | 201.538 | 199.883 | 5.591 | 6.727 | 10.053 | 62 | 28 | 7933 | 12.707 | 20.433 | 12.742 |
| Window | A3 | 244.980 | 244.923 | 6.361 | 8.650 | 11.511 | 81 | 0 | 4000 | 7.930 | 15.964 | 7.930 |
| Window | B3 | 249.973 | 194.872 | 4.438 | 4.652 | 5.910 | 0 | 881 | 3119 | 7.181 | 15.148 | 8.102 |
| Window | B4 | 185.514 | 154.194 | 10.407 | 13.050 | 15.339 | 780 | 676 | 3324 | 15.362 | 22.854 | 15.773 |
| Window | A4 | 150.006 | 150.015 | 11.467 | 13.496 | 16.372 | 1172 | 0 | 4000 | 17.727 | 24.911 | 17.727 |
| Window | A pooled | 186.075 | 186.065 | 10.065 | 12.808 | 15.431 | 1253 | 0 | 8000 | 12.829 | 24.250 | 12.829 |
| Window | B pooled | 212.973 | 171.527 | 9.000 | 11.834 | 14.446 | 780 | 1557 | 6443 | 11.401 | 22.055 | 11.938 |

## Average time by stage

| Mode | Trial | Input → request | Request → GPU start | Output GPU | GPU end → display | Input → GPU end | Display interval P99 |
|---|---|---:|---:|---:|---:|---:|---:|
| Fullscreen | A3 | 2.168 | 2.784 | 6.024 | 0.680 | 10.976 | 5.872 |
| Fullscreen | B3 | 2.416 | 3.475 | 6.361 | 0.683 | 12.252 | 6.267 |
| Fullscreen | B4 | 2.282 | 3.110 | 6.393 | 0.693 | 11.785 | 9.055 |
| Fullscreen | A4 | 2.215 | 2.954 | 6.525 | 0.683 | 11.694 | 6.196 |
| Fullscreen | A pooled | 2.191 | 2.869 | 6.275 | 0.681 | 11.336 | 6.192 |
| Fullscreen | B pooled | 2.349 | 3.293 | 6.377 | 0.688 | 12.019 | 6.358 |
| Window | A3 | 2.107 | 0.289 | 1.459 | 4.076 | 3.855 | 12.377 |
| Window | B3 | 1.299 | 0.580 | 2.410 | 2.892 | 4.288 | 13.418 |
| Window | B4 | 4.725 | 3.260 | 5.838 | 1.538 | 13.823 | 13.245 |
| Window | A4 | 6.252 | 2.969 | 6.904 | 1.602 | 16.125 | 11.203 |
| Window | A pooled | 4.180 | 1.629 | 4.181 | 2.839 | 9.990 | 11.859 |
| Window | B pooled | 3.066 | 1.963 | 4.178 | 2.194 | 9.208 | 13.314 |

The local instrumented build injects one horizontal mouse delta per tick,
reversing every 40 ticks. Sampling starts immediately before CL_MouseEvent.
Each sample has one subsequent request or miss before the next sample.
The request serial joins output command GPUStartTime, GPUEndTime and
drawable.presentedTime. Request → GPU start includes CPU submission and any
remaining scene dependency. GPU end → display includes system presentation
delay. Neither interval isolates an individual operating system service.

Input mean and P99 use the latest input for each distinct display timestamp.
Next display mean also counts missed inputs through the next presented frame
that could include their cumulative effect. This is a proxy, as a later movement
can cancel an earlier one. Neither measure includes physical mouse, OS input
delivery or panel response. Missed counts unavailable drawables. Zero or
duplicate display timestamps also reduce distinct displays.

## First experiment

A first implementation drained the submitted scene on each unavailable drawable.
680 of 697 fullscreen intervals of at least 8 ms coincided with missed acquisitions.
The revised path tracks a superseded scene in the two-slot GPU history and keeps
the normal failure drain for failed submissions. The first experiment ran window
first. GPU clocks were not controlled, so compare within each ABBA block.

## Decision and visual checks

Keep B opt-in. In the window B missed 1,557 of 8,000 acquisition opportunities.
In the fast pair B3 produced 249.97 engine FPS and 194.87 distinct presentations
per second. A3 produced 244.98 and 244.92 respectively. GPU times increased
during B4 and remained high during A4 despite AC power. Power state alone does
not establish the cause. The pooled averages are descriptive, not a stable
performance gain. In fullscreen both modes spent over 11 ms before GPU
completion on average, with under 0.7 ms remaining until presentation.

Captures taken separately with a fixed view matched byte for byte in the
window. The 3600×2260 fullscreen pair scored SSIM 1.000000 rounded to six
digits and PSNR 99.45 dB. Excluded a 3600×2196 capture during a window
transition. All fullscreen measurement runs used 3600×2260. A static capture
does not establish equivalent motion smoothness.

Run the delayed drawable and recovery check with
`ctest --test-dir build -R ral_metal_async_drawable_contract --output-on-failure`.
The timing probes were compiled into private benchmark binaries only.

## TASK-280 follow-up · Frequency-matched Metal output

Both arms opt into asynchronous acquisition. A uses the previous standalone
additive bloom composite. B samples the same two mip inputs during tone mapping.
Automatic exposure stays off in both benchmark arms, as in the original
fixed-exposure setup. With automatic exposure enabled the meter still requires
the composited HDR target. SMAA also uses the existing path. No changes to
render resolution, AA settings, bloom levels, optical kernel or shadows.

The first experiment also let the worker finish for up to 600 µs before
abandoning a frame. At matched windowed clocks (1537 vs 1531 MHz) this raised
distinct presentations from 197.05 to 210.46 per second but pushed P99.9
from 4.85 to 6.19 ms and mean input from 6.49 to 6.68 ms. We removed the
wait. Do not compare the two experiments by absolute FPS across runs.

### Method

Each trial has 4,000 foreground samples and 3,999 engine intervals. Each input
is an injected yaw event before command creation. Input ends at the distinct
Metal drawable presentation timestamp for the latest corresponding sample.
The next-display proxy also includes superseded samples. No OS device or
panel response is measured. All times below are milliseconds. A missed
acquire is distinct from the OS merging presentation timestamps.

The GPU monitor sampled GPU state residency and GPU energy deltas at about
one-second intervals using the same uptime clock as the client. Frequencies
are active-state weighted estimates on this host. Power is estimated from
energy per interval. The machine was connected to AC at the checks.
For each mode, sort complete intervals within each arm by active MHz.
Pair the lowest remaining two when the smaller is at least 97% of the larger.
Otherwise discard the lower one. Never reuse an interval. Pool raw engine
intervals by input index and use nearest ranks. Display rate on the matched
subset counts distinct displays attributed to the selected inputs per
elapsed engine time. Short samples make P99.9 particularly noisy.

### Independent GPU and image checks

In separate fullscreen stage-counter runs at 1014 and 1015 MHz, median
scene fragment spans were 2.801 and 2.773 ms. The output span grew from
0.151 to 0.206 ms. Full-size bloom fragment samples fell from 130 to 66
over 1,500 frames with one in 23 encoders sampled. The standalone full-size
samples mix extraction and composition. These spans cannot be added to
infer end-to-end frame savings.

Fixed-tick screenshots compared with FFmpeg SSIM and PSNR gave 0.999995
and 73.25 dB at 2560×1440, 0.999995 and 74.20 dB at 3600×2260. The images
are close but not pixel-identical. Excluded captures at different ticks or
extents. The synthetic bloom test covers the deferred mip bindings, untouched
scene texture, and clearing the bindings when disabled.

### Frequency-matched results

Final B has no grace period. The first fullscreen repeat mixed 3600×2196
and 3600×2260 and was rejected. The replacement series used 3600×2260 in
all four trials. The window was 2560×1440 throughout. Window and fullscreen
have 24 and 50 matched sensor intervals per arm respectively.

| Mode | Arm | Frames | MHz | GPU W | Engine FPS | Display FPS | P95 | P99 | P99.9 | Input mean | Next display |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Window | A | 6037 | 933 | 17.33 | 244.33 | 187.22 | 4.788 | 8.310 | 10.213 | 8.380 | 9.337 |
| Window | B | 6027 | 928 | 16.83 | 244.61 | 185.48 | 4.645 | 8.100 | 11.657 | 8.422 | 9.410 |
| Fullscreen | A | 6995 | 864 | 18.28 | 135.70 | 135.66 | 8.636 | 9.380 | 11.875 | 22.866 | 22.868 |
| Fullscreen | B | 7125 | 865 | 18.35 | 138.18 | 138.16 | 8.622 | 9.184 | 10.524 | 22.277 | 22.278 |

Across all complete one-second samples in the final series, Pearson r between
frequency and mean interval was −0.70/−0.69 in the window and −0.98/−0.99
fullscreen (A/B). Power correlations were −0.28/−0.23 and −0.89/−0.25.
Clock changes track throughput, but these observations do not establish
the cause of the clock changes. Temperature proxies averaged 70.5/70.6 °C
in the matched window subset and 68.6/68.7 °C fullscreen.

### Unfiltered trials

Trials 5 and 6 include the discarded 600 µs wait in B. Trials 7 through 10
use fusion alone in B. Rows with two IDs pool raw intervals.

| Trial | Engine FPS | Display FPS | P95 | P99 | P99.9 | Input mean | Input P99 | Missed |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| wA5 | 250.000 | 197.618 | 4.440 | 4.577 | 4.765 | 6.437 | 14.313 | 838 |
| wB5 | 249.991 | 211.727 | 4.654 | 4.764 | 5.897 | 6.566 | 14.330 | 612 |
| wB6 | 249.967 | 200.016 | 4.672 | 4.827 | 7.845 | 7.318 | 15.613 | 801 |
| wA6 | 249.997 | 196.131 | 4.465 | 4.641 | 5.175 | 6.537 | 14.498 | 861 |
| fA5 | 186.863 | 185.115 | 6.007 | 6.884 | 10.456 | 13.440 | 21.850 | 9 |
| fB5 | 171.351 | 170.885 | 6.911 | 7.745 | 10.787 | 14.623 | 25.058 | 2 |
| fB6 | 130.401 | 130.317 | 9.551 | 10.253 | 11.737 | 23.986 | 33.131 | 1 |
| fA6 | 97.651 | 97.669 | 13.214 | 14.339 | 15.418 | 34.652 | 48.702 | 0 |
| wA5,wA6 | 249.999 | 196.874 | 4.450 | 4.600 | 4.836 | 6.487 | 14.388 | 1699 |
| wB5,wB6 | 249.979 | 205.873 | 4.663 | 4.788 | 6.143 | 6.931 | 15.048 | 1413 |
| fA5,fA6 | 128.271 | 127.678 | 12.596 | 13.933 | 15.231 | 24.098 | 47.554 | 9 |
| fB5,fB6 | 148.097 | 147.844 | 9.188 | 10.053 | 11.137 | 19.311 | 32.406 | 3 |
| fA9 | 141.477 | 141.397 | 8.320 | 8.754 | 10.619 | 21.595 | 27.652 | 2 |
| fB9 | 137.810 | 137.826 | 8.659 | 9.194 | 11.692 | 22.286 | 28.841 | 0 |
| fB10 | 138.917 | 138.917 | 8.581 | 9.156 | 11.201 | 22.196 | 28.412 | 0 |
| fA10 | 133.547 | 133.493 | 8.920 | 9.555 | 12.666 | 23.345 | 30.706 | 1 |
| wA7 | 244.881 | 191.542 | 4.708 | 8.302 | 10.213 | 7.859 | 16.532 | 871 |
| wB7 | 246.319 | 188.099 | 4.563 | 7.754 | 10.435 | 8.086 | 15.886 | 945 |
| wB8 | 244.915 | 181.221 | 4.623 | 8.145 | 11.738 | 8.644 | 16.975 | 1039 |
| wA8 | 238.157 | 179.309 | 6.520 | 9.110 | 11.868 | 9.564 | 18.027 | 988 |
| fA9,fA10 | 137.397 | 137.331 | 8.672 | 9.374 | 11.875 | 22.470 | 29.976 | 3 |
| fB9,fB10 | 138.361 | 138.369 | 8.621 | 9.184 | 11.201 | 22.241 | 28.629 | 0 |
| wA7,wA8 | 241.472 | 185.340 | 5.631 | 8.768 | 11.283 | 8.695 | 17.460 | 1859 |
| wB7,wB8 | 245.615 | 184.650 | 4.597 | 7.887 | 11.338 | 8.361 | 16.618 | 1984 |

**Decision.** Keep the existing default. The final B had no missed acquisitions
in fullscreen but still spent 9.47 ms on average between the presentation
request and the GPU start of the output command, followed by a 9.65 ms
GPU span and 0.70 ms after completion. These spans can include dependencies
on earlier work. Windowed B missed 1,984 acquisitions in 8,000 attempts and
its matched P99.9 regressed. Neither mode met the 6 ms mean goal. The fusion
candidate is now gated at pipeline creation with `WIRED_METAL_FUSED_BLOOM=1`.
Use `WIRED_METAL_ASYNC_DRAWABLE=1` in both arms to reproduce this comparison.

## Same-resolution Metal ABBA · 250 FPS cap

Both modes settled at **3600×2260** backing pixels. Windowed mode used an
1800×1130 logical borderless window. Each trial contributed 4,000 focused
samples and 3,999 intervals on AC, using the same fixed-time arena1 camera,
two moving shadow lights, fixed exposure, asynchronous acquisition, no fused
bloom and swap interval zero. The harness rejected a different final extent,
missing samples or loss of focus. No desktop resolution switch was required.

The initial experiment (11/12) restricted fullscreen to two drawables.
It missed 1,842 and 1,334 acquisitions in its B trials. We discarded that
setting and retained three fullscreen and two windowed drawables.

Final order was fA13, wA13, wB13, fB13, fB14, wB14, wA14, fA14.
A used the previous Metal renderer, `WIRED_METAL_ASYNC_DRAWABLE=1` and
`cl_frameAdmission 0`. B used the solid world specialization, mode 2 and
`cl_frameAdmission 1`. The latter polls slot availability before the final
input pump, bounded by the cap deadline plus 8 ms at 250 Hz. Polls preserve
incoming presentation feedback. Queue readiness adapts to GPU throughput.
Clock telemetry is external and never controls rendering quality.
The experiment measures the combined effect of these changes.

### Common clocks across all four groups

At each step match the four lowest remaining one-second samples when the
minimum active GPU MHz is at least 97% of the maximum, otherwise discard
the lowest. Each group supplied 17 matched intervals from both trials.
P99.9 is sensitive to just a few samples. The CPU column is system utilization.

| Mode | Arm | Frames | MHz | CPU % | FPS | Display FPS | P95 ms | P99 ms | P99.9 ms | Input ms |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Window | A | 1760 | 760 | 17.24 | 100.47 | 100.24 | 11.825 | 13.281 | 17.505 | 29.136 |
| Window | B | 1899 | 755 | 16.19 | 108.95 | 108.78 | 10.556 | 11.377 | 12.383 | 17.765 |
| Fullscreen | A | 2182 | 771 | 19.83 | 124.48 | 124.42 | 9.598 | 11.169 | 16.168 | 25.713 |
| Fullscreen | B | 2365 | 765 | 17.42 | 135.42 | 135.37 | 8.355 | 9.266 | 10.213 | 15.227 |

An independent wired-headless process remained running. Excluding samples
above 25% system CPU before matching left 15 intervals per group. Mean
input was 28.97 → 17.62 ms windowed and 25.47 → 15.19 ms fullscreen.
Within-mode matching alone retained 53 window and 32 fullscreen intervals,
giving 28.80 → 17.49 and 23.84 → 14.47 ms respectively.

### All focused frames, before clock matching

| Trial | Engine FPS | Display FPS | P95 | P99 | P99.9 | Input mean | Input P99 | Missed |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| wA13 | 103.579 | 103.464 | 11.243 | 12.600 | 17.256 | 28.233 | 33.386 | 5 |
| wA14 | 100.797 | 100.761 | 11.985 | 12.726 | 14.198 | 29.049 | 36.081 | 1 |
| wB13 | 108.475 | 108.343 | 10.528 | 11.503 | 12.341 | 17.824 | 20.925 | 5 |
| wB14 | 108.560 | 108.380 | 10.778 | 11.667 | 12.303 | 17.827 | 21.678 | 6 |
| fA13 | 114.441 | 114.470 | 11.230 | 13.143 | 15.461 | 28.421 | 45.259 | 1 |
| fA14 | 139.585 | 139.575 | 8.684 | 9.276 | 12.095 | 21.657 | 29.783 | 0 |
| fB13 | 143.969 | 143.906 | 8.042 | 8.543 | 10.923 | 14.377 | 16.899 | 1 |
| fB14 | 141.535 | 141.503 | 8.126 | 9.171 | 10.213 | 14.621 | 18.639 | 1 |
| wA13,wA14 | 102.169 | 102.094 | 11.760 | 12.663 | 16.707 | 28.641 | 35.788 | 6 |
| wB13,wB14 | 108.517 | 108.361 | 10.667 | 11.564 | 12.303 | 17.826 | 21.313 | 11 |
| fA13,fA14 | 125.768 | 125.782 | 10.644 | 12.381 | 14.689 | 25.039 | 41.257 | 1 |
| fB13,fB14 | 142.742 | 142.694 | 8.082 | 9.015 | 10.376 | 14.499 | 17.820 | 2 |

Windowed input to request fell from 9.65 to 1.01 ms across all trials.
Fullscreen request to GPU start fell from 11.13 to 3.93 ms. The final
output command GPU spans averaged 10.65 ms windowed and 8.99 ms fullscreen
and may include earlier scene dependencies. GPU end to display averaged
2.72 and 0.69 ms respectively. Missed acquisitions rose from 6 to 11
windowed and 1 to 2 fullscreen. Neither mode reached 250 FPS or 6 ms.
The injected-event metric omits any delay before input sampling, including
events arriving during admission. Physical device-to-panel latency remains
unverified.

Fixed-time screenshot pairs at the same extent reached SSIM 0.999998 and
PSNR 79.75 dB in both modes. One 3600×2196 capture was rejected and repeated.
The queue controls remain opt-in. The solid shader uses the regular pipeline
for sky, masked, blended, non-depth-writing or alpha-tested surfaces and
when specialization is unavailable.

## Opaque lighting and command scheduling at two drawable sizes

A and B use the same opt-in paced drawable path (mode 2), frame admission,
250 FPS cap, HDR settings, bloom composite and shadow budget. Four test
lights move on arena1 with two shadow slots. B specializes the opaque
pipeline for draws without an ordered material program. Ordered materials
skip unused static lighting. Point shadows check the shared direct-light
cutoff before fetching depth. Full light lists skip candidates below or tied
with the last entry. The admission poll also treats a just-enqueued command
as busy until scheduled, within the existing deadline. The two command
history slots and drawable count stay unchanged.

In a separate diagnostic build, removing only direct lights on plain opaque
draws reduced the median 3600×2260 main fragment span from 2.441 to
1.900 ms (196 and 195 samples). Disabling them for one/two-stage and longer
programs gave 2.459 and 2.487 ms. This is an alternating sensitivity test.
It includes all other work in the pass. A sampled frame contained 505 plain,
5 short and 2 longer opaque draws. No diagnostic light suppression ran in ABBA.

The 2560×1440 fullscreen test pins the private client's host receipt, UI,
and actual Metal drawable to that extent and lets the compositor fit it to
the native panel. The desktop mode stays unchanged. Only private probes
contain this override. The 3600×2260 test uses native backing dimensions.
Windowed runs use a borderless window. Check focus and size through all
4,000 endpoints per trial. The previous warm-up is excluded. Mode order
alternates within each ABBA pair. The input measurement starts at synthetic
mouse sampling and ends at the distinct drawable presentation timestamp.
It excludes the physical device, pre-sampling waits and panel response.

For each profile run the following on the private probe exports. Each log
requires its sibling IOReport CSV with ns and mhz columns.

```sh
python3 -B tests/metal_abba.py 2560x1440 A1.log B1.log B2.log A2.log
python3 -B tests/metal_abba.py 3600x2260 A1.log B1.log B2.log A2.log
```

The analyzer returns all intervals and a separate subset matched to within
3% GPU clock per whole sensor interval without reuse. It associates each
frame interval with its ending sample. Percentiles use nearest rank.
Small matched subsets make P99.9 especially sensitive to individual stalls.

### Results by clock range

Each row pools raw intervals. The first 1440p window ABBA had no overlap
at 3%, so both 1440p modes ran a second ABBA. The common comparison uses
`--both-modes` with window A1 B1 B2 A2 followed by fullscreen A1 B1 B2 A2
for each round, pooling the two 1440p rounds. The matching applies within
each resolution. Load and thermal state varied. These are descriptive results.

| Extent | Round | Mode | Arm | Scope | Frames | MHz | FPS | P95 | P99 | P99.9 | Mean input ms | Below 6 ms % |
|---|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 2560x1440 | 1+2 | window | A | common | 1564 | 936 | 190.252 | 9.080 | 11.073 | 12.081 | 8.529 | 21.049 |
| 2560x1440 | 1+2 | window | B | common | 1545 | 928 | 187.507 | 8.966 | 11.293 | 12.247 | 8.627 | 19.948 |
| 2560x1440 | 1+2 | fullscreen | A | common | 2004 | 935 | 243.453 | 4.909 | 5.643 | 6.495 | 5.952 | 70.665 |
| 2560x1440 | 1+2 | fullscreen | B | common | 2008 | 935 | 243.998 | 4.697 | 6.617 | 8.799 | 5.769 | 74.825 |
| 2560x1440 | 1 | window | A | pooled | 7998 | — | 191.137 | 9.064 | 10.880 | 12.062 | 8.420 | 28.054 |
| 2560x1440 | 1 | window | B | pooled | 7998 | — | 207.446 | 8.079 | 10.438 | 12.019 | 7.262 | 48.094 |
| 2560x1440 | 1 | fullscreen | A | matched | 3790 | 1259 | 245.661 | 4.530 | 5.826 | 9.381 | 4.770 | 91.720 |
| 2560x1440 | 1 | fullscreen | B | matched | 3792 | 1241 | 245.827 | 4.233 | 6.617 | 10.089 | 4.615 | 94.133 |
| 2560x1440 | 1 | fullscreen | A | pooled | 7998 | — | 238.328 | 5.347 | 7.096 | 8.479 | 5.951 | 69.651 |
| 2560x1440 | 1 | fullscreen | B | pooled | 7998 | — | 243.005 | 4.205 | 7.957 | 21.670 | 4.750 | 95.348 |
| 2560x1440 | 2 | window | A | matched | 3450 | 825 | 186.706 | 9.108 | 11.075 | 12.126 | 8.929 | 4.754 |
| 2560x1440 | 2 | window | B | matched | 3538 | 823 | 191.096 | 8.739 | 10.951 | 12.058 | 8.679 | 5.232 |
| 2560x1440 | 2 | window | A | pooled | 7998 | — | 189.563 | 9.040 | 11.136 | 12.078 | 8.582 | 18.272 |
| 2560x1440 | 2 | window | B | pooled | 7998 | — | 189.301 | 8.818 | 11.212 | 12.693 | 8.709 | 9.083 |
| 2560x1440 | 2 | fullscreen | A | matched | 4478 | 1102 | 241.952 | 4.810 | 6.994 | 8.569 | 5.471 | 75.626 |
| 2560x1440 | 2 | fullscreen | B | matched | 4455 | 1097 | 241.166 | 5.225 | 6.801 | 8.941 | 5.347 | 79.499 |
| 2560x1440 | 2 | fullscreen | A | pooled | 7998 | — | 231.999 | 6.422 | 8.545 | 12.092 | 6.064 | 71.511 |
| 2560x1440 | 2 | fullscreen | B | pooled | 7998 | — | 240.960 | 5.232 | 6.509 | 8.835 | 5.651 | 71.907 |
| 3600x2260 | 1 | window | A | common | 2183 | 654 | 96.711 | 12.088 | 12.792 | 21.207 | 20.479 | 0.000 |
| 3600x2260 | 1 | window | B | common | 2233 | 657 | 98.917 | 11.862 | 12.481 | 19.059 | 19.809 | 0.000 |
| 3600x2260 | 1 | fullscreen | A | common | 2690 | 659 | 118.853 | 9.878 | 10.476 | 13.203 | 17.317 | 0.000 |
| 3600x2260 | 1 | fullscreen | B | common | 2736 | 659 | 121.055 | 9.577 | 10.326 | 12.184 | 16.997 | 0.000 |
| 3600x2260 | 1 | window | A | matched | 4954 | 669 | 98.458 | 12.106 | 15.217 | 21.859 | 20.211 | 0.000 |
| 3600x2260 | 1 | window | B | matched | 5053 | 670 | 100.396 | 12.008 | 13.839 | 16.334 | 19.782 | 0.000 |
| 3600x2260 | 1 | window | A | pooled | 7998 | — | 93.374 | 13.023 | 16.324 | 21.859 | 22.491 | 0.000 |
| 3600x2260 | 1 | window | B | pooled | 7998 | — | 104.107 | 11.629 | 13.209 | 15.953 | 18.899 | 0.000 |
| 3600x2260 | 1 | fullscreen | A | matched | 5397 | 630 | 113.863 | 10.137 | 11.034 | 12.281 | 18.017 | 0.000 |
| 3600x2260 | 1 | fullscreen | B | matched | 5569 | 639 | 117.526 | 9.620 | 10.409 | 12.348 | 17.481 | 0.000 |
| 3600x2260 | 1 | fullscreen | A | pooled | 7998 | — | 112.027 | 10.194 | 11.806 | 14.266 | 18.359 | 0.000 |
| 3600x2260 | 1 | fullscreen | B | pooled | 7998 | — | 122.350 | 9.678 | 11.293 | 14.354 | 16.885 | 0.000 |

The common sets contain eight sensor intervals per arm at 1440p and
22 per arm at native size. The 1440p fullscreen tail grew even as mean
input latency improved. No profile sustained both targets. Do not enable
experimental admission by default from this evidence.

Separate fixed-tick captures scored SSIM 1.000000 rounded in all four
pairs. PSNR was 90.82 and 90.47 dB at 1440p, 91.66 and 92.40 dB at native
size (window then fullscreen). Rejected one transitional 3600×2196 capture.
These are close static images, not proof of temporal parity.

## Metal output, admission and display feedback

Base commit 4e138b33f contains the Windows report. Both Metal builds
include the local work described above. The experiment uses the same
private client, quality settings, moving-light workload, synthetic yaw
and 250 FPS cap. The runs use AC power and a shared machine. A competing
controlplane.test process reached about eight CPU cores during the first
series. The sensor readings and timings vary enough to affect conclusions.

### Isolate the previous scheduling check

At 2560×1440 fullscreen run the earlier shader, the new opaque shader and
light selection alone, then the same changes with the newest-command
scheduling check. Repeat in reverse order. Match all three arms within
3% clock, yielding 19 sensor windows each. Durations are in milliseconds.

| Arm | MHz | FPS | P95 | P99 | P99.9 | Mean sample to presentation |
|---|---:|---:|---:|---:|---:|---:|
| Earlier | 1254 | 248.14 | 4.139 | 4.299 | 8.653 | 4.370 |
| Opaque and lights | 1235 | 249.44 | 4.119 | 4.233 | 8.280 | 4.264 |
| Opaque, lights and scheduling | 1228 | 249.07 | 4.122 | 4.269 | 8.875 | 4.253 |

Comparing only the two scheduling arms yields 28 pairs with P99.9 at
8.592 and 8.538 ms. The direction changes with the sample subset.
This experiment cannot establish scheduling as the cause of the earlier tail.

### Window queue experiment

A uses the last row above with mode 2. The first candidate kept three
drawables in the window and checked the newest command's scheduled state
only under sustained RAL pressure. Both experimental versions use exact
1:1 texel reads in the final fullscreen pass, skip its redundant clear,
and sample both sky maps only during an environment transition.

In the first native window ABBA, 49 matched windows per arm gave 83.51
and 84.31 FPS but mean latency increased from 28.34 to 30.44 ms. Request
to output GPU start increased from 4.76 to 9.61 ms. GPU end to display
was 3.15 and 3.18 ms. At 1440p only two window intervals matched.
An additional drawable alone does not control queue latency.

The final mode 3 also checks the displayed request sequence before
sampling new input. It releases this extra pressure on GPU completion
or when the display is within one request. Sequence rollover, stale
feedback and missing samples are covered by the policy tests. The
existing client timeout applies. Ordinary mode and mode 2 remain available.

### Final validation

The final ABBA uses the previous mode 2 build (A) and the candidate
with mode 3 and the output shader changes (B). All runs have 4,000
focused endpoints after warm-up. Sequence per resolution is window A,
fullscreen A, fullscreen B, window B, window B, fullscreen B, fullscreen A,
window A. The UI and drawable must match for the entire measured span.
The low-resolution fullscreen result includes panel scaling.

Matched rows keep non-reused sensor intervals within 3% frequency
inside each mode. CPU rows further retain existing pairs within ten
percentage points of total CPU utilization. Full rows pool all accepted
trials. Display FPS uses distinct presented timestamps. Mean input
measures the latest injected event in each shown frame. Next includes
superseded samples through the next shown frame. Neither measures
physical device-to-panel latency. Timing columns use ms.

| Extent | Mode | Scope | Arm | Windows | Frames | Shown | MHz | FPS | Display FPS | P95 | P99 | P99.9 | Display P99 | Input | Next | Under 6 ms % |
|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 2560x1440 | window | matched | A | 25 | 5067 | 5067 | 948 | 196.922 | 196.988 | 8.483 | 10.673 | 12.230 | 12.519 | 8.217 | 8.217 | 16.558 |
| 2560x1440 | window | matched | B | 25 | 6039 | 4958 | 955 | 235.157 | 192.928 | 5.346 | 6.162 | 7.193 | 12.589 | 6.862 | 7.836 | 20.351 |
| 2560x1440 | window | cpu | A | 16 | 3423 | 3423 | 962 | 208.044 | 207.936 | 8.009 | 9.790 | 12.167 | 12.310 | 7.618 | 7.618 | 24.160 |
| 2560x1440 | window | cpu | B | 16 | 3876 | 3172 | 971 | 236.009 | 193.033 | 5.289 | 6.168 | 7.367 | 12.728 | 6.798 | 7.796 | 25.126 |
| 2560x1440 | window | full | A | – | 7998 | 7999 | – | 189.002 | 188.987 | 8.899 | 11.345 | 13.864 | 12.793 | 8.699 | 8.700 | 13.314 |
| 2560x1440 | window | full | B | – | 7998 | 6593 | – | 235.061 | 193.740 | 5.372 | 6.162 | 7.193 | 12.551 | 6.873 | 7.826 | 21.356 |
| 2560x1440 | fullscreen | matched | A | 19 | 4835 | 4826 | 1263 | 247.668 | 247.270 | 4.222 | 5.570 | 8.045 | 5.706 | 4.503 | 4.512 | 94.074 |
| 2560x1440 | fullscreen | matched | B | 19 | 4815 | 4795 | 1248 | 246.271 | 245.192 | 4.186 | 6.604 | 8.597 | 6.832 | 4.443 | 4.472 | 95.746 |
| 2560x1440 | fullscreen | cpu | A | 16 | 4068 | 4060 | 1265 | 247.333 | 246.964 | 4.262 | 5.597 | 8.008 | 5.791 | 4.479 | 4.488 | 93.522 |
| 2560x1440 | fullscreen | cpu | B | 16 | 4045 | 4027 | 1249 | 245.576 | 244.425 | 4.238 | 6.717 | 8.597 | 6.926 | 4.493 | 4.526 | 94.934 |
| 2560x1440 | fullscreen | full | A | – | 7998 | 7968 | – | 240.015 | 239.059 | 5.426 | 7.788 | 9.675 | 8.202 | 5.292 | 5.319 | 83.145 |
| 2560x1440 | fullscreen | full | B | – | 7998 | 7963 | – | 246.818 | 245.673 | 4.195 | 6.322 | 8.748 | 6.720 | 4.495 | 4.531 | 92.013 |
| 3600x2260 | window | matched | A | 57 | 6658 | 6650 | 779 | 113.805 | 113.668 | 10.320 | 11.249 | 12.202 | 10.926 | 16.966 | 16.980 | 0.000 |
| 3600x2260 | window | matched | B | 57 | 6753 | 6750 | 781 | 115.504 | 115.462 | 9.837 | 10.403 | 12.288 | 10.305 | 16.841 | 16.843 | 0.000 |
| 3600x2260 | window | cpu | A | 52 | 6064 | 6056 | 778 | 113.628 | 113.451 | 10.336 | 11.253 | 12.202 | 10.964 | 16.995 | 17.011 | 0.000 |
| 3600x2260 | window | cpu | B | 52 | 6151 | 6148 | 780 | 115.329 | 115.285 | 9.852 | 10.444 | 12.288 | 10.305 | 16.868 | 16.870 | 0.000 |
| 3600x2260 | window | full | A | – | 7998 | 7992 | – | 114.288 | 114.169 | 10.319 | 11.150 | 12.191 | 10.860 | 16.890 | 16.902 | 0.000 |
| 3600x2260 | window | full | B | – | 7998 | 7995 | – | 116.056 | 115.978 | 9.798 | 10.369 | 12.288 | 10.270 | 16.760 | 16.763 | 0.000 |
| 3600x2260 | fullscreen | matched | A | 47 | 7227 | 7222 | 851 | 149.770 | 149.669 | 7.775 | 8.131 | 9.784 | 8.333 | 13.854 | 13.857 | 0.000 |
| 3600x2260 | fullscreen | matched | B | 47 | 7211 | 7207 | 850 | 149.350 | 149.262 | 7.911 | 8.339 | 12.149 | 8.333 | 12.880 | 12.884 | 0.000 |
| 3600x2260 | fullscreen | cpu | A | 47 | 7227 | 7222 | 851 | 149.770 | 149.669 | 7.775 | 8.131 | 9.784 | 8.333 | 13.854 | 13.857 | 0.000 |
| 3600x2260 | fullscreen | cpu | B | 47 | 7211 | 7207 | 850 | 149.350 | 149.262 | 7.911 | 8.339 | 12.149 | 8.333 | 12.880 | 12.884 | 0.000 |
| 3600x2260 | fullscreen | full | A | – | 7998 | 7995 | – | 150.146 | 150.050 | 7.758 | 8.104 | 9.784 | 8.333 | 13.822 | 13.825 | 0.000 |
| 3600x2260 | fullscreen | full | B | – | 7998 | 7996 | – | 147.671 | 147.601 | 8.189 | 8.567 | 12.149 | 8.472 | 13.030 | 13.033 | 0.000 |

Mean durations for the frequency-matched displayed samples, in ms. Output
GPU span may include dependencies on earlier work in the same queue.
After GPU includes compositor scheduling. This is not a compositor-only trace.

| Extent | Mode | Arm | Sample to request | Request to GPU start | Output GPU span | After GPU |
|---|---|---|---:|---:|---:|---:|
| 2560×1440 | Window | A | 1.398 | 0.712 | 2.739 | 3.368 |
| 2560×1440 | Window | B | 1.204 | 0.595 | 2.672 | 2.390 |
| 2560×1440 | Fullscreen | A | 0.973 | 0.639 | 2.182 | 0.710 |
| 2560×1440 | Fullscreen | B | 0.921 | 0.587 | 2.193 | 0.741 |
| 3600×2260 | Window | A | 1.001 | 3.115 | 10.179 | 2.671 |
| 3600×2260 | Window | B | 0.963 | 2.960 | 10.267 | 2.650 |
| 3600×2260 | Fullscreen | A | 0.885 | 3.687 | 8.551 | 0.730 |
| 3600×2260 | Fullscreen | B | 0.887 | 2.857 | 8.431 | 0.705 |

Keep mode 3 experimental. At 1440p windowed, mode 3 showed 4,958 of
6,039 samples. Its higher render rate did not translate to more displayed
frames. Matching CPU load as well reverses the improvement in the next
visible sample metric (7.618 to 7.796 ms). At native size GPU utilization
averaged over 99% in both modes. The fullscreen reduction in queue delay
came with worse frame-time tails. No tested configuration sustained both
250 FPS and mean input below 6 ms.

Fixed-tick validation of the final candidate produced identical RGB pixels
in all four pairs (SSIM 1, PSNR infinite). One transitional 3600×2196
fullscreen capture was discarded and repeated. This checks the static
camera at the sampled tick. Presentation cadence is measured separately.

### Metal solid BSP specialization

The ABBA uses mode 3 for both the previous build (A) and the candidate
with the narrower solid shader (B). All runs have 4,000
focused endpoints after warm-up. Sequence per round is window A,
fullscreen A, fullscreen B, window B, window B, fullscreen B, fullscreen A,
window A. The UI and drawable must match for the entire measured span.
There are two 1440p rounds and one native round. The low-resolution fullscreen result includes panel scaling.

Matched rows keep non-reused sensor intervals within 3% frequency
inside each mode. CPU rows further retain existing pairs within ten
percentage points of total CPU utilization. Full rows pool all accepted
trials. Display FPS uses distinct presented timestamps. Mean input
measures the latest injected event in each shown frame. Next includes
superseded samples through the next shown frame. Neither measures
physical device-to-panel latency. Timing columns use ms.

| Extent | Mode | Scope | Arm | Windows | Frames | Shown | MHz | FPS | Display FPS | P95 | P99 | P99.9 | Display P99 | Input | Next | Under 6 ms % |
|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 2560x1440 | window | matched | A | 27 | 6819 | 5616 | 1360 | 245.992 | 202.599 | 4.496 | 5.873 | 7.312 | 12.862 | 5.917 | 6.797 | 65.420 |
| 2560x1440 | window | matched | B | 27 | 6792 | 5526 | 1341 | 244.904 | 199.218 | 4.591 | 6.168 | 7.658 | 13.102 | 5.869 | 6.831 | 66.468 |
| 2560x1440 | window | cpu | A | 25 | 6311 | 5195 | 1362 | 245.875 | 202.389 | 4.507 | 5.873 | 7.312 | 12.998 | 5.930 | 6.814 | 64.889 |
| 2560x1440 | window | cpu | B | 25 | 6290 | 5124 | 1341 | 244.888 | 199.490 | 4.594 | 6.168 | 7.658 | 13.040 | 5.846 | 6.808 | 67.311 |
| 2560x1440 | window | full | A | – | 15996 | 13135 | – | 243.868 | 200.193 | 4.808 | 6.129 | 7.527 | 12.966 | 6.030 | 6.936 | 60.381 |
| 2560x1440 | window | full | B | – | 15996 | 13058 | – | 245.073 | 200.029 | 4.539 | 6.116 | 7.538 | 13.140 | 5.873 | 6.813 | 66.427 |
| 2560x1440 | fullscreen | matched | A | 17 | 4373 | 4365 | 1346 | 249.781 | 249.296 | 4.098 | 4.253 | 7.118 | 5.216 | 4.077 | 4.086 | 99.702 |
| 2560x1440 | fullscreen | matched | B | 17 | 4315 | 4278 | 1351 | 247.581 | 245.452 | 4.158 | 4.743 | 11.924 | 8.329 | 4.178 | 4.236 | 98.527 |
| 2560x1440 | fullscreen | cpu | A | 15 | 3860 | 3854 | 1337 | 249.878 | 249.479 | 4.096 | 4.241 | 7.118 | 5.185 | 4.074 | 4.082 | 99.715 |
| 2560x1440 | fullscreen | cpu | B | 15 | 3804 | 3767 | 1338 | 247.264 | 244.850 | 4.158 | 5.251 | 12.014 | 8.333 | 4.185 | 4.251 | 98.328 |
| 2560x1440 | fullscreen | full | A | – | 15996 | 15933 | – | 248.930 | 247.893 | 4.137 | 4.324 | 8.820 | 5.378 | 4.114 | 4.145 | 99.291 |
| 2560x1440 | fullscreen | full | B | – | 15996 | 15939 | – | 249.213 | 248.268 | 4.129 | 4.279 | 8.492 | 5.363 | 4.099 | 4.122 | 99.423 |
| 3600x2260 | window | matched | A | 57 | 6130 | 6129 | 697 | 104.826 | 104.811 | 10.891 | 12.091 | 12.814 | 12.137 | 18.646 | 18.647 | 0.000 |
| 3600x2260 | window | matched | B | 57 | 6605 | 6598 | 688 | 112.835 | 112.721 | 10.004 | 10.991 | 12.178 | 10.860 | 17.246 | 17.249 | 0.000 |
| 3600x2260 | window | cpu | A | 54 | 5839 | 5838 | 701 | 105.377 | 105.366 | 10.714 | 11.937 | 12.494 | 11.586 | 18.518 | 18.520 | 0.000 |
| 3600x2260 | window | cpu | B | 54 | 6284 | 6277 | 692 | 113.293 | 113.172 | 9.936 | 10.882 | 12.155 | 10.718 | 17.175 | 17.177 | 0.000 |
| 3600x2260 | window | full | A | – | 7998 | 7998 | – | 105.857 | 105.825 | 10.989 | 12.081 | 12.814 | 12.137 | 18.451 | 18.454 | 0.000 |
| 3600x2260 | window | full | B | – | 7998 | 7990 | – | 112.928 | 112.783 | 10.095 | 11.832 | 12.303 | 11.443 | 17.236 | 17.244 | 0.000 |
| 3600x2260 | fullscreen | matched | A | 48 | 6656 | 6651 | 755 | 135.083 | 134.989 | 8.582 | 9.410 | 12.027 | 9.382 | 14.283 | 14.288 | 0.000 |
| 3600x2260 | fullscreen | matched | B | 48 | 7286 | 7277 | 751 | 147.914 | 147.718 | 8.009 | 8.662 | 11.937 | 8.368 | 13.003 | 13.010 | 0.000 |
| 3600x2260 | fullscreen | cpu | A | 47 | 6520 | 6515 | 755 | 135.138 | 135.050 | 8.585 | 9.414 | 12.027 | 9.382 | 14.276 | 14.281 | 0.000 |
| 3600x2260 | fullscreen | cpu | B | 47 | 7137 | 7128 | 751 | 147.999 | 147.810 | 8.006 | 8.628 | 11.937 | 8.341 | 12.994 | 13.001 | 0.000 |
| 3600x2260 | fullscreen | full | A | – | 7998 | 7994 | – | 137.339 | 137.241 | 8.523 | 9.356 | 12.016 | 9.382 | 14.041 | 14.045 | 0.000 |
| 3600x2260 | fullscreen | full | B | – | 7998 | 7990 | – | 146.299 | 146.107 | 8.205 | 8.961 | 12.047 | 8.828 | 13.154 | 13.161 | 0.000 |

#### Metal counter breakdown

Separate fullscreen runs sampled every seventh render pass per translation
unit using MTLCommonCounterSetTimestamp on M4 Max. Resolve ran after
completion. The device exposed stage timing but no fragment invocation
or texture byte counters. The table reports median fragment durations
in ms, including all draws in each pass. Do not sum these medians.
A and B used 10 matched sensor intervals each at 1492/1475 MHz for
1440p and 12 at 869/867 MHz for native. A native trial at 3600×2196
was rejected and repeated. These clocks differ from the throughput runs.

| Pass | 1440p A | 1440p B | Native A | Native B |
|---|---:|---:|---:|---:|
| World | 0.7496 | 0.5848 | 2.7234 | 2.1241 |
| Shadow depth per face | 0.0046 | 0.0046 | 0.0073 | 0.0073 |
| Bloom extract | 0.0278 | 0.0279 | 0.0804 | 0.0806 |
| Downsample 1 | 0.0543 | 0.0541 | 0.1772 | 0.1771 |
| Downsample 2 | 0.0241 | 0.0239 | 0.0578 | 0.0576 |
| Upsample | 0.0255 | 0.0262 | 0.0774 | 0.0766 |
| Composite | 0.0514 | 0.0513 | 0.1811 | 0.1814 |
| FX | 0.0289 | 0.0279 | 0.0602 | 0.0581 |
| Output | 0.0431 | 0.0431 | 0.1526 | 0.1529 |

In a separate native sensitivity run, rotating ten-frame blocks gave
world medians of 3.9377 ms normally, 3.9444 ms with duplicated solid
draws and 3.8930 ms with fallback base and lightmap textures. These
perturbations cannot quantify natural overdraw, texture bandwidth or
attachment traffic. Neither shipping nor timed ABBA builds use them.

Fixed-tick RGB checks in both modes gave SSIM 1.000000 at six decimals,
PSNR 103.80 dB at 1440p and 102.01 dB at native resolution. Differences
remain at pixel level. One transitional fullscreen capture was repeated.

The native runs were GPU saturated near 700–755 MHz. Both modes gained
throughput but missed the latency target. At 1440p the matched fullscreen
P99.9 rose from 7.118 to 11.924 ms while the pooled value fell from
8.820 to 8.492 ms. The matched regression persists with the CPU filter.
There is no consistent tail improvement. Windowed mean input to the next
shown frame still exceeded 6 ms when superseded events were included.
The 1440p and native clock bands differ, so these results do not isolate
the cost of resolution alone.

### Metal lighting and frame pacing experiments after 9a1c90d23

A is the local Metal work integrated with the Windows latency update.
The experiments use the same arena1 view, four moving test lights, two
point shadow slots, fixed tick and exposure, and drawable mode 3.
Each ABBA trial includes 4,000 focused endpoints. In the first two
rounds the candidate included an experimental 300 µs compositor grace
after two outstanding requests. The second round suppressed this grace
under sustained queue pressure. Both experiments retained image quality.
The fixed-tick comparisons had identical RGB in all four view configurations.

Median world fragment stage duration in separate diagnostic runs (ms)

| Resolution | Normal | Skip point shadow tests | Omit BSP direct lights |
|---|---:|---:|---:|
| 2560×1440 | 0.8409 | 0.8167 | 0.6042 |
| 3600×2260 | 1.2414 | 1.2010 | 0.8809 |

The probe alternated ten-frame blocks and sampled stage boundaries.
Removing shadow reads also changes how much occluded shading runs.
These are sensitivity tests, not additive hardware costs. Shipping code
and all throughput trials retain the full lighting and shadow settings.

Reusing the squared point distance for attenuation and shadow cutoff
increased median world time from 0.6539 to 0.6747 ms in 14 matched
1440p intervals, and from 1.4601 to 1.5136 ms in five native intervals.
Unrolling the four-light loop alone yielded 0.6522 to 0.6442 ms at
1440p and 1.2443 to 1.2885 ms at native (only three native pairs).
Neither shader edit was retained.

The second round at 1440p windowed yielded 5.739 to 5.730 ms for
presented samples, 6.603 to 6.596 ms through the next shown frame
and 5.992 to 6.211 ms P99. Fullscreen P99.9 rose from 8.517 to
9.430 ms. The grace period was removed. Run tests/metal_timeline.py
with the extent and trial logs to correlate consecutive input samples
with the preceding output command. At 1440p fullscreen in that candidate,
the slowest eight input gaps had 0.939 ms CPU to request, 0.590 ms request
to GPU start, 3.473 ms GPU span and 14.727 ms GPU end to display on average.
The corresponding overall means were 0.894, 0.542, 1.908 and 0.751 ms.
Presentation can finish after the next input. This association does not
identify a unique cause or measure compositor execution alone.

### Native fullscreen clock control

After cooling on AC with low power mode off, the same A build, panel,
map and 250 FPS limiter reached 244.40 render FPS, 243.42 displayed FPS,
4.594/5.954/7.337 ms P95/P99/P99.9 and 7.133 ms mean latency. The GPU
averaged about 1437 MHz at 95% utilization and system thermal state 0.
Warm native fullscreen trials A41 and A42 yielded 127.92 and 154.46 FPS
with 15.12 and 12.42 ms latency. A41 saturated the GPU near 639 MHz
and 12.3 W in thermal state 1. The observed frequency drop coincides
with reduced power under sustained load, even as GPU utilization stays
high. The measurements do not expose a specific hardware throttle reason.
The cold control is excluded from matched ABBA results.

### Metal depth lifetime validation

The ABBA uses mode 3 for both the previous build (A) and the candidate
with tile depth and deferred scene depth allocation (B). All runs have 4,000
focused endpoints after warm-up. Sequence per resolution is window A,
fullscreen A, fullscreen B, window B, window B, fullscreen B, fullscreen A,
window A. The UI and drawable must match for the entire measured span.
The low-resolution fullscreen result includes panel scaling.

Matched rows keep non-reused sensor intervals within 3% frequency
inside each mode. CPU rows further retain existing pairs within ten
percentage points of total CPU utilization. Full rows pool all accepted
trials. Display FPS uses distinct presented timestamps. Mean input
measures the latest injected event in each shown frame. Next includes
superseded samples through the next shown frame. Neither measures
physical device-to-panel latency. Timing columns use ms.

| Extent | Mode | Scope | Arm | Windows | Frames | Shown | MHz | FPS | Display FPS | P95 | P99 | P99.9 | Display P99 | Input | Next | Under 6 ms % |
|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 2560x1440 | window | matched | A | 9 | 2256 | 1841 | 1102 | 244.835 | 199.728 | 4.619 | 5.928 | 7.562 | 12.936 | 6.151 | 7.099 | 60.130 |
| 2560x1440 | window | matched | B | 9 | 2270 | 1882 | 1106 | 245.807 | 203.747 | 4.546 | 5.696 | 7.441 | 12.415 | 5.980 | 6.882 | 67.535 |
| 2560x1440 | window | cpu | A | 9 | 2256 | 1841 | 1102 | 244.835 | 199.728 | 4.619 | 5.928 | 7.562 | 12.936 | 6.151 | 7.099 | 60.130 |
| 2560x1440 | window | cpu | B | 9 | 2270 | 1882 | 1106 | 245.807 | 203.747 | 4.546 | 5.696 | 7.441 | 12.415 | 5.980 | 6.882 | 67.535 |
| 2560x1440 | window | full | A | – | 7998 | 6543 | – | 237.563 | 194.299 | 5.301 | 6.382 | 7.623 | 12.828 | 6.787 | 7.744 | 34.770 |
| 2560x1440 | window | full | B | – | 7998 | 6582 | – | 246.185 | 202.599 | 4.485 | 5.897 | 7.369 | 12.932 | 5.887 | 6.790 | 67.745 |
| 2560x1440 | fullscreen | matched | A | 28 | 7179 | 7158 | 1258 | 249.285 | 248.566 | 4.110 | 4.242 | 8.346 | 5.293 | 4.065 | 4.082 | 99.539 |
| 2560x1440 | fullscreen | matched | B | 28 | 7165 | 7149 | 1256 | 249.194 | 248.635 | 4.115 | 4.233 | 8.388 | 5.278 | 4.077 | 4.091 | 99.538 |
| 2560x1440 | fullscreen | cpu | A | 27 | 6922 | 6901 | 1260 | 249.271 | 248.531 | 4.112 | 4.240 | 8.350 | 5.293 | 4.064 | 4.082 | 99.536 |
| 2560x1440 | fullscreen | cpu | B | 27 | 6907 | 6892 | 1258 | 249.165 | 248.621 | 4.114 | 4.233 | 8.435 | 5.278 | 4.078 | 4.092 | 99.521 |
| 2560x1440 | fullscreen | full | A | – | 7998 | 7970 | – | 249.066 | 248.137 | 4.118 | 4.256 | 8.460 | 5.312 | 4.071 | 4.095 | 99.423 |
| 2560x1440 | fullscreen | full | B | – | 7998 | 7976 | – | 248.662 | 247.923 | 4.118 | 4.264 | 8.518 | 5.336 | 4.117 | 4.140 | 99.310 |
| 3600x2260 | window | matched | A | 33 | 3923 | 3918 | 709 | 115.753 | 115.648 | 9.921 | 10.630 | 12.041 | 10.513 | 16.799 | 16.802 | 0.000 |
| 3600x2260 | window | matched | B | 33 | 3878 | 3874 | 704 | 114.651 | 114.520 | 9.915 | 10.581 | 12.325 | 10.409 | 16.974 | 16.978 | 0.000 |
| 3600x2260 | window | cpu | A | 31 | 3685 | 3680 | 709 | 115.715 | 115.603 | 9.936 | 10.650 | 12.041 | 10.548 | 16.804 | 16.807 | 0.000 |
| 3600x2260 | window | cpu | B | 31 | 3641 | 3637 | 704 | 114.579 | 114.436 | 9.928 | 10.591 | 12.325 | 10.409 | 16.985 | 16.989 | 0.000 |
| 3600x2260 | window | full | A | – | 7998 | 7961 | – | 123.754 | 123.143 | 9.882 | 10.689 | 12.172 | 10.756 | 15.682 | 15.701 | 0.000 |
| 3600x2260 | window | full | B | – | 7998 | 7993 | – | 117.029 | 116.915 | 9.797 | 10.338 | 12.274 | 10.201 | 16.620 | 16.624 | 0.000 |
| 3600x2260 | fullscreen | matched | A | 43 | 6973 | 6966 | 810 | 158.022 | 157.851 | 7.689 | 8.101 | 11.505 | 8.071 | 12.129 | 12.135 | 0.000 |
| 3600x2260 | fullscreen | matched | B | 43 | 6900 | 6891 | 800 | 156.283 | 156.069 | 7.716 | 8.297 | 12.062 | 8.318 | 12.274 | 12.281 | 0.000 |
| 3600x2260 | fullscreen | cpu | A | 42 | 6804 | 6797 | 809 | 157.837 | 157.669 | 7.696 | 8.103 | 11.505 | 8.090 | 12.144 | 12.149 | 0.000 |
| 3600x2260 | fullscreen | cpu | B | 42 | 6734 | 6725 | 799 | 156.158 | 155.942 | 7.723 | 8.307 | 12.062 | 8.322 | 12.284 | 12.291 | 0.000 |
| 3600x2260 | fullscreen | full | A | – | 7998 | 7993 | – | 159.046 | 158.901 | 7.681 | 8.103 | 11.505 | 8.071 | 12.046 | 12.051 | 0.000 |
| 3600x2260 | fullscreen | full | B | – | 7998 | 7987 | – | 156.282 | 156.026 | 7.709 | 8.291 | 12.082 | 8.283 | 12.270 | 12.278 | 0.000 |

All four fixed-tick pairs were pixel-identical (SSIM 1, PSNR infinite).
A transitional 3600×2196 screenshot was rejected and repeated. The final
B probe logged the depth storage mode on transitions. All eight arena1
B trials used private depth, with a required snapshot, TAA and seven
lens sources. The matched differences cannot be credited to memoryless
storage. In the isolated Metal contract harness, attachment-only passes
used memoryless depth and later consumers correctly selected private
depth. This saves the backing allocation for transient-only scenes.
There is no measured reduction in arena1 attachment traffic.

For the final fullscreen B at 1440p, the slowest eight input gaps averaged
9.542 ms. The associated mean CPU, submission, GPU and post-GPU durations
were 0.929, 0.705, 5.506 and 15.362 ms respectively, with overlap.
Mean latency through the next shown frame exceeded 6 ms in the window.
The target remains open for that mode and both native modes.

Nine of ten targeted CTest checks passed. Both A and B failed the same
OrderedSkyProjection radiance revision assertion in ral_metal_present_test.mm.
The five Python analyzer checks passed.

## Metal thermal ABBA, T47 vs T53

A uses the previous build. B skips the opaque depth snapshot for unfogged
sprites with no particle or weather consumers, retains depth for TAA motion
and lens visibility and uses GPU execution and queue feedback to bound CPU
lead before input in adaptive mode. Both use WIRED_METAL_ASYNC_DRAWABLE=3,
cl_frameAdmission 1, no vsync and a 250 FPS cap. The arena1 probe confirmed
snapshot 1 to 0 with TAA enabled and seven lens sources. This saves a logical
depth copy. Net DRAM traffic was not measured. Fixed tick RGB comparisons
in all four display configurations gave SSIM 1 and infinite PSNR. This
does not test all weather, fog or motion histories.

Each ABBA leg requires 4,000 focused frames at the requested drawable size.
Four moving lights, two shadow slots, fixed time, AO, CSM and model shadows
off in both builds. The smaller fullscreen drawable is scaled to fit the panel.
Cold starts require nominal thermal state and die temperature <=60 C.
Hot starts require >=68 C or macOS thermal state >=1. Cold sensor intervals
require nominal and <=65 C at both ends. Hot intervals use the hot start
rule at both ends. Match one-second intervals within 3% GPU frequency
without reuse per resolution and display mode using metal_abba.py --thermal.
Full trials include thermal transitions. Use the clean repeat for cold 1440p
fullscreen since the first A overlapped compilation. Pool both hot native
window ABBA sets since the first had just seven matched intervals per arm.

Input measures synthetic yaw sampling to Metal presentedTime for shown
frames. Next includes samples superseded before display, carried to the next
shown frame. Neither measures physical input to photons. P columns are render
intervals in ms. Short matched sets give unstable P99.9 estimates.
Window and fullscreen are w and f. N counts intervals or whole legs.

### Frequency matched

|Start|Extent|Mode|Set|Build|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input ms|Next ms|Under 6 %|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| cold | 2560x1440 | w | pair | A | 25 | 6335 | 1376 | 246.775 | 203.377 | 4.357 | 5.874 | 7.265 | 5.771 | 6.635 | 67.975 |
| cold | 2560x1440 | w | pair | B | 25 | 6345 | 1355 | 246.864 | 203.285 | 4.339 | 5.816 | 6.958 | 5.738 | 6.608 | 69.761 |
| cold | 2560x1440 | f | pair | A | 21 | 5396 | 1236 | 249.929 | 249.558 | 4.109 | 4.202 | 5.095 | 4.026 | 4.034 | 99.889 |
| cold | 2560x1440 | f | pair | B | 21 | 5357 | 1224 | 248.486 | 247.338 | 4.136 | 4.327 | 9.309 | 4.112 | 4.149 | 99.156 |
| cold | 3600x2260 | w | pair | A | 8 | 1639 | 1496 | 199.574 | 189.488 | 6.23 | 6.694 | 7.439 | 9.181 | 9.391 | 0.0 |
| cold | 3600x2260 | w | pair | B | 8 | 1646 | 1478 | 200.226 | 189.729 | 6.254 | 6.794 | 8.004 | 9.128 | 9.354 | 0.0 |
| cold | 3600x2260 | f | pair | A | 11 | 2816 | 1511 | 248.418 | 247.922 | 4.371 | 5.566 | 6.538 | 6.571 | 6.578 | 9.712 |
| cold | 3600x2260 | f | pair | B | 11 | 2810 | 1521 | 248.483 | 247.722 | 4.59 | 6.119 | 7.718 | 6.513 | 6.525 | 21.271 |
| hot | 2560x1440 | w | pair | A | 14 | 3347 | 898 | 232.712 | 191.431 | 5.593 | 6.463 | 7.552 | 6.978 | 7.917 | 25.635 |
| hot | 2560x1440 | w | pair | B | 14 | 3363 | 893 | 234.1 | 194.793 | 5.534 | 6.364 | 7.393 | 6.833 | 7.713 | 28.377 |
| hot | 2560x1440 | f | pair | A | 21 | 5371 | 1271 | 248.689 | 247.486 | 4.115 | 4.261 | 8.954 | 4.111 | 4.146 | 99.326 |
| hot | 2560x1440 | f | pair | B | 21 | 5394 | 1247 | 249.887 | 249.568 | 4.098 | 4.196 | 5.463 | 4.014 | 4.021 | 99.851 |
| hot | 3600x2260 | w | pair | A | 57 | 7064 | 748 | 120.667 | 120.468 | 10.28 | 11.098 | 12.186 | 16.11 | 16.117 | 0.0 |
| hot | 3600x2260 | w | pair | B | 57 | 7195 | 757 | 122.913 | 122.678 | 10.402 | 11.308 | 12.287 | 15.776 | 15.785 | 0.0 |
| hot | 3600x2260 | f | pair | A | 29 | 4131 | 696 | 138.749 | 138.621 | 8.575 | 9.234 | 11.826 | 13.892 | 13.898 | 0.0 |
| hot | 3600x2260 | f | pair | B | 29 | 4114 | 685 | 138.17 | 138.13 | 8.715 | 9.292 | 11.999 | 13.944 | 13.947 | 0.0 |

### All focused frames

|Start|Extent|Mode|Set|Build|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input ms|Next ms|Under 6 %|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| cold | 2560x1440 | w | all | A | 2 | 7998 | — | 246.274 | 201.0 | 4.393 | 5.994 | 7.558 | 5.832 | 6.743 | 66.325 |
| cold | 2560x1440 | w | all | B | 2 | 7998 | — | 246.894 | 202.723 | 4.336 | 5.777 | 6.933 | 5.744 | 6.624 | 69.641 |
| cold | 2560x1440 | f | all | A | 2 | 7998 | — | 249.606 | 248.499 | 4.119 | 4.223 | 6.739 | 4.04 | 4.067 | 99.674 |
| cold | 2560x1440 | f | all | B | 2 | 7998 | — | 248.964 | 248.039 | 4.126 | 4.28 | 8.735 | 4.102 | 4.13 | 99.385 |
| cold | 3600x2260 | w | all | A | 2 | 7998 | — | 193.808 | 183.904 | 6.489 | 7.278 | 7.965 | 9.527 | 9.751 | 0.0 |
| cold | 3600x2260 | w | all | B | 2 | 7998 | — | 196.361 | 186.302 | 6.37 | 7.184 | 7.819 | 9.394 | 9.617 | 0.0 |
| cold | 3600x2260 | f | all | A | 2 | 7998 | — | 245.069 | 244.158 | 4.532 | 5.722 | 7.65 | 6.974 | 6.99 | 7.402 |
| cold | 3600x2260 | f | all | B | 2 | 7998 | — | 244.275 | 243.305 | 4.666 | 6.145 | 8.428 | 7.019 | 7.036 | 10.328 |
| hot | 2560x1440 | w | all | A | 2 | 7998 | — | 231.117 | 191.663 | 5.843 | 6.765 | 8.165 | 6.993 | 7.868 | 31.168 |
| hot | 2560x1440 | w | all | B | 2 | 7998 | — | 237.083 | 195.131 | 5.323 | 6.305 | 7.613 | 6.68 | 7.616 | 34.954 |
| hot | 2560x1440 | f | all | A | 2 | 7998 | — | 246.192 | 245.327 | 4.192 | 6.347 | 8.413 | 4.372 | 4.396 | 94.87 |
| hot | 2560x1440 | f | all | B | 2 | 7998 | — | 249.47 | 248.506 | 4.106 | 4.223 | 8.306 | 4.034 | 4.062 | 99.598 |
| hot | 3600x2260 | w | all | A | 4 | 15996 | — | 127.577 | 125.932 | 10.126 | 10.92 | 12.159 | 15.198 | 15.193 | 0.0 |
| hot | 3600x2260 | w | all | B | 4 | 15996 | — | 99.478 | 99.229 | 15.467 | 16.706 | 18.583 | 24.545 | 24.544 | 0.0 |
| hot | 3600x2260 | f | all | A | 2 | 7998 | — | 161.007 | 160.637 | 8.405 | 8.962 | 11.103 | 11.901 | 11.911 | 0.0 |
| hot | 3600x2260 | f | all | B | 2 | 7998 | — | 144.55 | 144.293 | 8.637 | 9.376 | 12.049 | 13.308 | 13.316 | 0.0 |

Only 1440p fullscreen approaches 250 FPS with mean latency below 6 ms
for both thermal groups including superseded samples. Cold fullscreen P99.9
worsened while hot improved. Avoid a general speedup claim. Native window
hot B fell to 99.48 FPS and 24.54 ms across full trials. The much smaller
matched difference coincides with strong GPU clock variation on AC power.
The comparison cannot isolate the effect of either change individually.

A separate 1440p fullscreen Metal System Trace on instrumented T51 linked
628 surface swaps to preceding presentation requests and GPU buffer IDs.
Request to swap averaged 3.353 ms (P99 4.391, max 4.645). GPU activity
spanned 2.508 ms on average for the output buffer. Last GPU activity to
swap averaged 0.744 ms (P99 1.538, max 2.610). Of 627 display intervals,
626 were direct. The longest was 9.413 ms. No separate compositor
intervals were available. This short trace did not capture a severe hitch.

Six analyzer tests passed. Nine of ten targeted CTests passed. The existing
OrderedSkyProjection revision assertion still fails at ral_metal_present_test.mm:2678.

## Metal direct TAA output and independent CPU lead experiment

The render comparison uses T53 (A) and T80 (B). The separate lead comparison
uses T80 with its lead deadline disabled (A) and unchanged T80 (B). No shipping
switch was added. Both use adaptive drawable mode 3, frame admission on, a
250 FPS cap and the same arena1 harness, thermal thresholds and lighting settings
as the preceding section. Only the corrected opaque-only shader is reported.
The first prototype failed particle alpha equivalence and was discarded.

Each experiment has eight ABBA groups plus a second hot native window group.
Each of the 72 legs has 4,000 focused input samples. A/B frequency matching
uses one-second intervals within 3%, without replacement, inside each thermal
band and display mode. All rows include every focused leg in the given start
condition, including transitions. N counts matched intervals or whole legs.
The interval count is small for cold native window. Tail percentiles are
sensitive to which seconds survive matching. Input and Next use synthetic
yaw to presentedTime and to the next visible frame respectively, in ms.
Next includes superseded samples. Neither includes hardware input or scanout.

The resolved HDR texture now feeds bloom, exposure and tone mapping directly.
Removing the RGBA16F copy avoids a logical read and write of 56.25 MiB at
1440p and 124.15 MiB at native per frame, without a measured DRAM byte count.
No render pass was fused. A trust-only frame uses an R16Float attachment.
The cohort keeps both variants once used, costing up to 15.52 MiB more at
native resolution. Object motion was present in all 4,000 measured frames of
each counter run, so no steady-state savings from the compact attachment can
be claimed in this scene. The GPU test alternates both formats on a 17x9
constant field and checks each output pixel through bootstrap and resolve.

### GPU counters on T80

Median fragment durations in ms, sampled separately from the timed ABBA runs.
World covers the full scene pass. Depth is per shadow face. The measurements
do not isolate opaque draws or include TAA compute time. Do not add medians.

|Extent|Mode|Start|MHz|World|Depth|Trust|Bloom composite|Output|
|---|---|---|---:|---:|---:|---:|---:|---:|
|2560x1440|f|cold|1207|0.7168|0.0049|0.0678|0.0692|0.0657|
|2560x1440|f|hot|1244|0.7016|0.0049|0.0674|0.0686|0.0650|
|3600x2260|f|cold|1506|1.2160|0.0047|0.1195|0.2110|0.2244|
|3600x2260|f|hot|1235|1.5566|0.0053|0.1362|0.2158|0.2281|
|3600x2260|f|hot|662|2.9190|0.0083|0.2320|0.2686|0.2471|
|3600x2260|w|hot|664|2.8486|0.0921|0.2182|0.2687|0.2472|

The large windowed depth sample warrants a separate repeated capture. It
does not establish a compositor or shadow bottleneck on its own. The world
pass showed the largest absolute increase in the fullscreen frequency sweep.

Fixed tick RGB matched exactly in both 1440p modes and native fullscreen.
In native window four pixels differed by one code value (PSNR 115.99 dB).
All four SSIM values round to 1.000000. A transitional 3600x2196 capture was
rejected. Six analyzer tests and ten of eleven targeted CTests passed. The
existing OrderedSkyProjection assertion at ral_metal_present_test.mm:2678
still fails. The particle lifetime test passed after the alpha correction.

Hot native window T80 averaged 15.108 ms at matched clocks but 29.783 ms
across all legs. The large clock imbalance prevents a causal attribution.
The CPU deadline alone did not consistently improve latency. Keep it opt-in.

### Render at matched clocks

|Start|Extent|Mode|Arm|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|21|5333|1339|247.201|203.973|4.304|5.813|7.425|5.679|6.533|71.756|
|cold|2560x1440|w|B|21|5322|1320|246.636|203.896|4.361|5.91|7.177|5.719|6.585|70.594|
|cold|2560x1440|f|A|18|4602|1217|249.094|247.981|4.098|4.23|8.504|4.095|4.127|99.411|
|cold|2560x1440|f|B|18|4593|1209|248.837|247.436|4.138|4.301|10.147|4.073|4.112|99.212|
|cold|3600x2260|w|A|7|1455|1515|202.523|191.393|6.203|6.704|7.037|8.996|9.237|0.0|
|cold|3600x2260|w|B|7|1453|1502|201.846|190.467|6.223|6.682|7.903|9.03|9.271|0.0|
|cold|3600x2260|f|A|14|3588|1509|248.237|247.728|4.375|5.87|7.003|6.502|6.511|16.28|
|cold|3600x2260|f|B|14|3585|1504|248.599|248.099|4.341|5.804|6.545|6.476|6.484|15.176|
|hot|2560x1440|w|A|22|5309|942|234.776|193.858|5.553|6.462|7.357|6.765|7.677|34.794|
|hot|2560x1440|w|B|22|5367|935|237.785|199.242|5.349|6.329|7.299|6.612|7.463|38.239|
|hot|2560x1440|f|A|22|5651|1218|249.897|249.44|4.106|4.209|4.86|4.034|4.043|99.876|
|hot|2560x1440|f|B|22|5629|1202|248.729|247.392|4.13|4.332|8.683|4.09|4.129|99.214|
|hot|3600x2260|w|A|58|7490|773|125.787|125.363|8.995|9.984|11.955|15.431|15.447|0.0|
|hot|3600x2260|w|B|58|7641|772|128.305|127.896|8.628|9.661|12.293|15.108|15.125|0.0|
|hot|3600x2260|f|A|25|3811|750|148.48|148.225|8.317|8.797|11.964|12.936|12.946|0.0|
|hot|3600x2260|f|B|25|3887|743|151.148|151.002|8.275|8.714|12.007|12.681|12.686|0.026|

### Lead at matched clocks

|Start|Extent|Mode|Arm|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|19|4798|1316|246.195|202.613|4.406|5.985|8.449|5.809|6.689|66.7|
|cold|2560x1440|w|B|19|4808|1298|246.873|204.781|4.349|5.821|8.102|5.813|6.643|67.068|
|cold|2560x1440|f|A|24|6122|1196|248.314|247.208|4.123|4.296|8.848|4.145|4.172|99.032|
|cold|2560x1440|f|B|24|6149|1193|248.793|247.66|4.113|4.25|8.534|4.088|4.117|99.248|
|cold|3600x2260|w|A|13|2669|1470|199.526|189.722|6.351|6.989|8.138|9.15|9.348|0.0|
|cold|3600x2260|w|B|13|2673|1474|200.115|190.54|6.329|6.924|7.599|9.116|9.324|0.0|
|cold|3600x2260|f|A|14|3582|1505|248.386|247.952|4.4|6.13|6.701|6.523|6.53|12.919|
|cold|3600x2260|f|B|14|3582|1510|248.434|248.048|4.529|6.053|6.544|6.532|6.539|21.029|
|hot|2560x1440|w|A|20|5011|1139|243.86|202.719|4.787|6.054|7.593|5.995|6.866|59.059|
|hot|2560x1440|w|B|20|5011|1128|243.878|200.071|4.786|5.968|7.323|6.098|7.006|55.51|
|hot|2560x1440|f|A|23|5890|1207|249.091|248.251|4.117|4.248|8.778|4.052|4.084|99.472|
|hot|2560x1440|f|B|23|5889|1199|248.939|247.536|4.116|4.257|8.501|4.087|4.125|99.249|
|hot|3600x2260|w|A|87|10123|664|113.307|113.207|10.035|10.886|12.203|17.174|17.178|0.0|
|hot|3600x2260|w|B|87|10102|662|113.161|113.087|10.084|10.899|12.199|17.197|17.199|0.0|
|hot|3600x2260|f|A|26|3963|715|148.193|148.126|8.099|8.376|11.887|12.982|12.985|0.0|
|hot|3600x2260|f|B|26|3913|709|146.392|146.125|8.136|8.502|11.979|13.163|13.17|0.0|

### Render across all focused legs

|Start|Extent|Mode|Arm|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|2|7998|—|246.962|203.295|4.31|5.844|7.72|5.707|6.575|70.413|
|cold|2560x1440|w|B|2|7998|—|246.688|203.708|4.358|5.91|7.27|5.723|6.586|70.466|
|cold|2560x1440|f|A|2|7998|—|248.904|247.908|4.115|4.252|8.427|4.097|4.124|99.385|
|cold|2560x1440|f|B|2|7998|—|249.278|248.257|4.12|4.263|8.475|4.077|4.104|99.423|
|cold|3600x2260|w|A|2|7998|—|195.841|186.133|6.366|7.227|8.096|9.412|9.621|0.0|
|cold|3600x2260|w|B|2|7998|—|196.985|186.305|6.371|7.105|8.554|9.337|9.575|0.0|
|cold|3600x2260|f|A|2|7998|—|245.512|244.581|4.536|5.824|7.727|6.854|6.87|9.536|
|cold|3600x2260|f|B|2|7998|—|246.866|245.722|4.431|5.724|7.801|6.669|6.69|12.885|
|hot|2560x1440|w|A|2|7998|—|234.747|194.705|5.582|6.462|7.622|6.815|7.696|33.856|
|hot|2560x1440|w|B|2|7998|—|239.63|199.667|5.28|6.28|7.299|6.415|7.282|46.52|
|hot|2560x1440|f|A|2|7998|—|249.105|248.205|4.112|4.252|8.901|4.077|4.107|99.435|
|hot|2560x1440|f|B|2|7998|—|249.084|248.001|4.121|4.282|8.492|4.071|4.102|99.385|
|hot|3600x2260|w|A|4|15996|—|134.369|132.518|9.309|10.21|12.178|14.38|14.394|0.0|
|hot|3600x2260|w|B|4|15996|—|90.812|90.589|18.93|23.162|26.344|29.783|29.771|0.0|
|hot|3600x2260|f|A|2|7998|—|175.528|175.064|8.105|8.589|11.579|10.843|10.852|0.025|
|hot|3600x2260|f|B|2|7998|—|147.528|147.199|8.674|9.381|11.975|12.996|13.004|0.013|

### Lead across all focused legs

|Start|Extent|Mode|Arm|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|2|7998|—|245.458|202.054|4.587|6.023|7.972|5.896|6.801|64.702|
|cold|2560x1440|w|B|2|7998|—|246.823|204.318|4.336|5.866|7.136|5.814|6.661|67.11|
|cold|2560x1440|f|A|2|7998|—|248.687|247.818|4.127|4.272|8.848|4.158|4.178|99.172|
|cold|2560x1440|f|B|2|7998|—|249.044|248.152|4.114|4.247|8.534|4.083|4.106|99.348|
|cold|3600x2260|w|A|2|7998|—|198.683|188.395|6.331|7.006|8.138|9.248|9.467|0.0|
|cold|3600x2260|w|B|2|7998|—|197.656|187.752|6.366|7.101|8.143|9.302|9.524|0.0|
|cold|3600x2260|f|A|2|7998|—|245.281|244.314|4.598|6.363|7.502|6.915|6.932|9.035|
|cold|3600x2260|f|B|2|7998|—|245.837|244.809|4.618|6.143|8.181|6.786|6.804|14.61|
|hot|2560x1440|w|A|2|7998|—|236.541|196.758|5.658|6.944|8.469|6.499|7.356|47.641|
|hot|2560x1440|w|B|2|7998|—|243.2|199.399|4.883|6.128|7.704|6.149|7.075|55.877|
|hot|2560x1440|f|A|2|7998|—|249.097|248.047|4.115|4.248|8.778|4.068|4.101|99.41|
|hot|2560x1440|f|B|2|7998|—|249.225|248.17|4.113|4.247|8.432|4.071|4.099|99.448|
|hot|3600x2260|w|A|4|15996|—|125.969|124.442|9.889|10.701|12.126|15.396|15.384|0.0|
|hot|3600x2260|w|B|4|15996|—|104.868|104.683|12.025|13.19|15.685|19.034|19.053|0.0|
|hot|3600x2260|f|A|2|7998|—|168.516|168.147|8.058|8.455|11.622|11.355|11.364|0.0|
|hot|3600x2260|f|B|2|7998|—|152.26|152.133|8.012|8.406|10.941|12.625|12.629|0.0|

## Metal T100 opaque specialization and latency breakdown

A uses T80. B compiles a narrower plain opaque BSP fragment variant when
fog, cascades and directional lightmaps are absent. General materials retain
the existing path. The variant is enabled in this working tree. The data
do not establish a consistent frame time improvement.

Nine focused ABBA blocks include a repeat of hot native windowed mode.
Each leg contains 4,000 frames at a 250 FPS cap, with a scripted camera,
no mouse input, fixed simulation time, four moving arena1 lights and two
shadow slots. Both builds keep the same profile with AO, CSM, model shadows
and automatic exposure off. The lower fullscreen run uses an aspect-fit
2560x1440 drawable on the native display in the test harness.
Input times measure engine sampling to Metal presentedTime for displayed
frames. Next includes superseded inputs through the next visible frame.
Neither measures hardware input to photons. Times are in ms.

### Matched clocks

N counts paired sensor intervals without reuse, within 3% of the higher
clock. Cold intervals require both endpoints at most 65 C with nominal
thermal state. Hot intervals require at least 68 C or elevated thermal state
at each endpoint. The seven cold native window pairs give a particularly
unstable P99.9 estimate. Only 1440p fullscreen stays close to the cap
with both latency means below 6 ms in both thermal conditions.

|Start|Extent|Mode|Build|N|Intervals|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Input under 6 (%)|
|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|cold|2560x1440|w|A|26|6567|1280|245.832|202.312|4.44|6.012|7.475|5.782|6.68|69.578|
|cold|2560x1440|w|B|26|6580|1269|246.665|203.489|4.357|5.955|7.318|5.766|6.638|68.884|
|cold|2560x1440|f|A|26|6635|1200|248.441|247.616|4.113|4.291|8.442|4.119|4.143|99.183|
|cold|2560x1440|f|B|26|6627|1174|248.323|247.387|4.121|4.268|8.709|4.123|4.151|99.243|
|cold|3600x2260|w|A|7|1452|1510|202.67|191.364|6.215|6.837|7.558|8.987|9.219|0.0|
|cold|3600x2260|w|B|7|1464|1507|203.922|193.623|6.192|6.594|10.5|8.938|9.163|0.0|
|cold|3600x2260|f|A|13|3326|1512|248.658|248.044|4.398|6.073|6.572|6.473|6.482|21.398|
|cold|3600x2260|f|B|13|3336|1515|249.072|248.39|4.272|5.664|7.622|6.295|6.306|24.527|
|hot|2560x1440|w|A|21|5095|968|236.194|194.433|5.513|6.619|8.261|6.607|7.515|38.665|
|hot|2560x1440|w|B|21|5133|970|237.888|197.311|5.434|6.29|7.75|6.572|7.436|42.136|
|hot|2560x1440|f|A|25|6416|1177|249.65|248.457|4.112|4.231|6.511|4.054|4.079|99.546|
|hot|2560x1440|f|B|25|6401|1160|249.113|248.49|4.117|4.25|8.361|4.089|4.104|99.499|
|hot|3600x2260|w|A|73|8503|666|113.473|113.368|10.838|12.07|12.4|17.189|17.197|0.0|
|hot|3600x2260|w|B|73|8624|669|115.09|115.082|11.073|12.131|13.106|17.069|17.072|0.0|
|hot|3600x2260|f|A|28|3919|650|136.19|136.138|8.973|9.644|12.125|14.168|14.17|0.0|
|hot|3600x2260|f|B|28|3968|651|138.029|137.86|8.987|9.503|12.038|13.976|13.982|0.0|

### Whole focused legs

N counts legs. These include clock drift and thermal transitions. Native
hot window B falls to 95 FPS and 26 ms. Matched clocks remove most of
the difference but cannot rule out an effect of the variant on power
or sustained clocks.

|Start|Extent|Mode|Build|N|Intervals|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Input under 6 (%)|
|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|cold|2560x1440|w|A|2|7998|—|246.239|203.823|4.402|5.95|7.475|5.737|6.607|71.111|
|cold|2560x1440|w|B|2|7998|—|246.744|203.458|4.344|5.867|7.238|5.773|6.641|68.89|
|cold|2560x1440|f|A|2|7998|—|248.695|247.919|4.117|4.258|8.44|4.116|4.138|99.31|
|cold|2560x1440|f|B|2|7998|—|248.589|247.753|4.122|4.264|8.709|4.106|4.131|99.31|
|cold|3600x2260|w|A|2|7998|—|197.403|187.02|6.367|7.14|8.382|9.307|9.532|0.0|
|cold|3600x2260|w|B|2|7998|—|198.357|187.715|6.308|7.042|8.395|9.271|9.51|0.0|
|cold|3600x2260|f|A|2|7998|—|245.71|244.699|4.529|6.119|7.109|6.864|6.879|12.111|
|cold|3600x2260|f|B|2|7998|—|247.558|246.375|4.411|5.782|7.68|6.521|6.544|17.659|
|hot|2560x1440|w|A|2|7998|—|229.571|191.555|6.115|7.516|9.097|6.915|7.734|38.646|
|hot|2560x1440|w|B|2|7998|—|237.18|195.769|5.448|6.301|7.567|6.647|7.543|38.498|
|hot|2560x1440|f|A|2|7998|—|249.501|248.435|4.122|4.25|6.514|4.091|4.113|99.397|
|hot|2560x1440|f|B|2|7998|—|248.816|247.91|4.118|4.284|9.239|4.096|4.125|99.398|
|hot|3600x2260|w|A|4|15996|—|125.102|123.652|10.427|11.912|12.341|15.519|15.508|0.0|
|hot|3600x2260|w|B|4|15996|—|95.133|94.977|15.952|18.156|19.967|26.136|26.148|0.0|
|hot|3600x2260|f|A|2|7998|—|163.179|162.922|8.602|9.367|10.808|11.743|11.747|0.013|
|hot|3600x2260|f|B|2|7998|—|150.92|150.759|8.925|9.717|11.966|12.729|12.734|0.0|

### Long frame correlation across whole legs

Select engine intervals at or above P99.9. Gap is input spacing. CPU
covers the new input to its request. Queue, GPU and post refer to the
previous input's request to GPU start, execution and completion to
presentation. Columns after max are means or sample counts. Spans overlap.
Post excludes missing or invalid presentation times. Hot 1440p fullscreen
B shows post at 15.76 ms on seven observations versus 0.77 ms overall.
Hot native fullscreen B shows 9.30 ms execution. Neither observation alone
assigns causality.

|Start|Extent|Mode|Build|N|P99.9|Max|Gap|CPU|Queue|GPU|Post|Post N|All post|
|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|cold|2560x1440|w|A|8|7.475|9.668|6.163|2.916|0.761|1.712|5.605|8|2.428|
|cold|2560x1440|w|B|8|7.238|9.439|6.509|1.513|0.456|1.678|6.825|8|2.524|
|cold|2560x1440|f|A|8|8.44|12.197|9.653|0.955|0.656|5.006|11.137|8|0.778|
|cold|2560x1440|f|B|8|8.709|15.978|7.4|3.736|0.319|1.89|7.441|8|0.773|
|cold|3600x2260|w|A|8|8.382|11.742|8.33|1.159|0.785|5.123|7.981|8|2.338|
|cold|3600x2260|w|B|8|8.395|11.542|7.44|1.704|0.711|4.627|5.881|8|2.367|
|cold|3600x2260|f|A|8|7.109|11.83|7.792|1.244|1.308|4.115|2.928|8|0.688|
|cold|3600x2260|f|B|8|7.68|10.256|7.132|1.986|1.09|4.082|1.802|7|0.698|
|hot|2560x1440|w|A|8|9.097|9.851|9.234|1.085|2.222|5.801|2.341|8|2.451|
|hot|2560x1440|w|B|9|7.567|9.808|6.945|1.451|0.681|2.799|6.506|9|2.517|
|hot|2560x1440|f|A|8|6.514|27.693|6.933|5.277|0.443|1.984|4.829|8|0.724|
|hot|2560x1440|f|B|8|9.239|12.184|10.883|1.05|0.576|3.566|15.762|7|0.773|
|hot|3600x2260|w|A|16|12.341|14.879|10.986|1.611|7.429|13.27|3.907|16|2.754|
|hot|3600x2260|w|B|16|19.967|21.746|17.867|15.227|28.49|20.723|4.55|16|3.238|
|hot|3600x2260|f|A|8|10.808|14.609|11.384|1.403|3.187|11.845|2.161|8|0.708|
|hot|3600x2260|f|B|8|11.966|12.289|11.543|1.041|3.336|9.296|0.975|8|0.686|

### Independent stage probes

Build with WIRED_METAL_PASS_PROBE and use tests/metal_pass.py on focused
logs with IOReport CSV files. One in 17 encoders sampled per stream,
skipping occupied counter slots. Values are median / P95 ms. World covers
the scene fragment stage. Shadow measures one updated face fragment span.
These spans can include stalls and overlap. Do not sum them.

|Extent|Mode|Pairs|MHz|World|Motion|Resolve|Shadow|Face 1|Face 9|
|---|---|---:|---:|---|---|---|---|---|---|
|2560x1440|window|9|1149|0.70787 / 0.97062|0.11404 / 0.18346|0.79942 / 0.98208|0.00537 / 0.00846|0.00781 / 0.01112|0.00762 / 0.00912|
|2560x1440|fullscreen|9|1142|0.70700 / 1.03621|0.11296 / 0.15417|0.76763 / 1.00113|0.00517 / 0.00842|0.00752 / 0.01075|0.00744 / 0.01046|
|3600x2260|window|27|751|2.43227 / 3.07150|0.34387 / 0.42079|2.30075 / 2.75108|0.04779 / 0.31508|0.01192 / 0.01550|0.31133 / 0.38800|
|3600x2260|fullscreen|27|762|2.21548 / 2.82375|0.34213 / 0.41317|2.20273 / 2.67200|0.00775 / 0.01279|0.01196 / 0.01592|0.01100 / 0.01388|

### Shadow order control

The previous 11x depth ratio varies with clock and sampling. Below 700 MHz
two native window legs yielded 0.0595 and 0.0584 ms per face versus 0.0084
and 0.0088 fullscreen. Reverse both shadow traversal loops in EncodePointDepth
for a diagnostic build, retaining the slice IDs and existing profile endpoints.
A separate normal-order control and the reverse runs shared three sensor
intervals across all four conditions within 3%.

|Mode|Order|MHz|Face 1 median ms|Face 9 median ms|
|---|---|---:|---:|---:|
|Window|Normal|1335|0.00746|0.07458|
|Window|Reverse|1344|0.11779|0.00721|
|Fullscreen|Normal|1356|0.00725|0.00721|
|Fullscreen|Reverse|1361|0.00729|0.00692|

The expensive span follows late encoder order in windowed mode. Geometry
on a particular face cannot explain the effect alone. The data do not
identify a particular GPU scheduling, resource or compositor stall.

### Depth coverage and quality checks

Separate 1440p fullscreen diagnostic runs used visibility counting every
61st frame and a duplicate depth-disabled draw without depth writes.
Only plain opaque world draws with the normal depth state were counted.
Both runs sampled 65 frames, 33,452 specialized draws and 411,384,660
unconditional samples. Original order passed 285,658,131 samples.
Stable sorting contiguous visible opaque depth-writing groups by projected
center minus radius passed 308,385,841. Depth rejection fell from 30.56%
to 25.04%. Keep original order. This measures coverage, not shader
invocations. Duplicate draws invalidate these frames for visual or FPS tests.

Separate fixed tick captures differ by at most one 8-bit channel level.
Both 1440p modes differ at 13 pixels (107.43 dB). Native window differs at
35 pixels (106.44 dB), fullscreen at 24 (108.20 dB). SSIM rounds to 1.000000
for all four. This check does not cover temporal artifacts.

Eight Python tests passed. Ten of eleven targeted CTests passed. The
previous OrderedSkyProjection radiance revision failure persists in
ral_metal_present_contract at tests/ral_metal_present_test.mm line 2678.

## Metal T110 depth reuse and frame pacing

A is T100. B combines TAA velocity dilation and the depth range scan in
the shared resolve and applies the existing sustained queue pressure signal
to Metal's lead deadline. Both retain the plain BSP specialization. Neither
lowers visual settings. Counter sampling is off for the timing runs.

The harness uses the T100 arena1 configuration above at a 250 FPS cap.
Ten focused ABBA blocks of four 4,000-frame legs include a second hot block
for both native modes. The first hot native window block had just two
matched intervals. Cold legs start at or below 60 C with nominal state.
Matched intervals require both sensor endpoints at most 65 C and nominal
or both hot (at least 68 C or elevated thermal state). Match within 3%
without reusing intervals. Six matched cold native window intervals leave
only about 1,250 frames per variant, so their P99.9 reflects very few frames.

Input measures scripted input sampling to presentedTime for displayed
frames. Next includes superseded samples through the next visible frame.
These are engine measurements without physical mouse or panel latency.
P95 through P99.9 measure engine frame times in ms. GPU power covers the
device, including other processes. Energy integrates sensor watts over
elapsed sensor time and divides by rendered frames in those intervals.

### Matched sensor intervals (N)

|Start|Extent|Mode|Build|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 (%)|GPU W|mJ/frame|
|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|cold|2560x1440|w|A|18|4548|1266|245.954|200.966|4.438|5.97|7.146|5.773|6.705|69.68|18.589|75.593|
|cold|2560x1440|w|B|18|4538|1251|245.401|202.399|4.449|6.248|7.138|5.726|6.643|71.131|17.317|70.592|
|cold|2560x1440|f|A|25|6391|1169|249.031|248.026|4.114|4.262|8.419|4.088|4.115|99.387|6.062|24.338|
|cold|2560x1440|f|B|25|6401|1168|249.498|248.529|4.106|4.237|8.39|4.061|4.078|99.514|6.246|25.032|
|cold|3600x2260|w|A|6|1253|1497|203.676|193.067|6.107|6.58|7.244|8.961|9.196|0.0|55.295|271.508|
|cold|3600x2260|w|B|6|1260|1499|203.944|193.892|6.091|6.52|7.581|8.948|9.162|0.0|55.396|271.375|
|cold|3600x2260|f|A|13|3343|1518|249.433|249.057|4.24|5.546|6.244|6.297|6.304|20.282|52.944|212.181|
|cold|3600x2260|f|B|13|3337|1522|249.246|248.606|4.315|5.852|6.381|6.304|6.313|23.46|53.061|212.796|
|hot|2560x1440|w|A|18|4280|878|231.797|191.852|5.771|6.932|8.35|6.994|7.881|28.688|14.268|61.562|
|hot|2560x1440|w|B|18|4297|879|232.424|192.917|5.686|6.796|7.883|6.945|7.82|29.498|14.49|62.37|
|hot|2560x1440|f|A|22|5631|1161|248.976|247.961|4.107|4.24|8.888|4.087|4.113|99.233|6.674|26.803|
|hot|2560x1440|f|B|22|5640|1157|249.222|248.812|4.106|4.237|8.343|4.075|4.087|99.609|6.191|24.833|
|hot|3600x2260|w|A|48|5857|693|118.897|118.747|10.146|11.893|12.252|16.35|16.357|0.0|14.475|121.753|
|hot|3600x2260|w|B|48|5867|695|119.078|118.917|9.972|12.133|15.11|16.51|16.522|0.0|15.256|128.163|
|hot|3600x2260|f|A|75|11827|738|153.557|153.288|8.2|8.678|12.072|12.499|12.509|0.0|14.609|95.139|
|hot|3600x2260|f|B|75|11691|726|151.711|151.467|8.344|9.193|11.926|12.667|12.676|0.0|14.734|97.128|

### All focused legs (N)

Thermal transitions matter. Whole hot native window B averaged 96.83 FPS
and 25.28 ms versus A at 127.14 FPS and 15.24 ms. Matching greatly reduces
the gap, but the native window P99.9 regression persists. The combined
experiment does not attribute this regression to a single change.


|Start|Extent|Mode|Build|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 (%)|GPU W|mJ/frame|
|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|cold|2560x1440|w|A|2|7998|—|245.079|199.255|4.585|6.195|7.262|5.857|6.826|67.595|—|—|
|cold|2560x1440|w|B|2|7998|—|245.697|202.059|4.428|6.176|7.45|5.753|6.665|70.158|—|—|
|cold|2560x1440|f|A|2|7998|—|248.529|247.576|4.122|4.328|8.636|4.146|4.174|99.209|—|—|
|cold|2560x1440|f|B|2|7998|—|248.935|247.979|4.121|4.295|8.62|4.135|4.16|99.122|—|—|
|cold|3600x2260|w|A|2|7998|—|198.184|188.006|6.318|7.044|8.431|9.283|9.514|0.0|—|—|
|cold|3600x2260|w|B|2|7998|—|199.071|188.569|6.246|6.919|7.943|9.253|9.486|0.0|—|—|
|cold|3600x2260|f|A|2|7998|—|247.03|245.991|4.43|6.016|8.214|6.604|6.625|15.815|—|—|
|cold|3600x2260|f|B|2|7998|—|247.655|246.588|4.418|5.967|7.52|6.508|6.527|20.763|—|—|
|hot|2560x1440|w|A|2|7998|—|222.596|186.426|6.519|7.638|9.378|7.389|8.172|29.507|—|—|
|hot|2560x1440|w|B|2|7998|—|235.672|195.212|5.512|6.574|7.865|6.773|7.661|35.461|—|—|
|hot|2560x1440|f|A|2|7998|—|249.27|248.462|4.114|4.24|8.561|4.066|4.086|99.436|—|—|
|hot|2560x1440|f|B|2|7998|—|248.676|247.751|4.117|4.298|8.426|4.113|4.138|99.335|—|—|
|hot|3600x2260|w|A|4|15996|—|127.139|125.371|9.986|11.144|12.166|15.244|15.241|0.0|—|—|
|hot|3600x2260|w|B|4|15996|—|96.834|96.621|15.772|18.967|23.083|25.279|25.29|0.0|—|—|
|hot|3600x2260|f|A|4|15996|—|164.072|163.737|8.072|8.596|11.987|11.665|11.676|0.0|—|—|
|hot|3600x2260|f|B|4|15996|—|152.301|152.096|8.534|9.321|11.904|12.612|12.62|0.0|—|—|
### Probe runs

Separate focused A/B measurements with median / P95 in ms. Only B samples
vertex timing and positive gaps between vertex end and fragment start.
A gap can include other GPU work. It cannot be interpreted as idle time.
Both probes sample one in 17 passes, and differences in probe overhead
can matter for small deltas. Final two rows match B window against B
fullscreen directly instead of matching A and B within each mode.

|Extent|Mode or build|Build or mode|Pairs|MHz|Resolve|Motion|World|Shadow fragment|Shadow vertex|Gap|Face 9 fragment|Face 9 vertex|Face 9 gap|
|---|---|---|---:|---:|---|---|---|---|---|---|---|---|---|
|2560x1440|w|A|24|969|0.9018 / 1.2306|0.1357 / 0.1925|0.8978 / 1.3265|0.0062 / 0.0105|—|—|0.0091 / 0.0122|—|—|
|2560x1440|w|B|24|961|0.8958 / 1.2186|0.1349 / 0.1896|0.9000 / 1.3277|0.0062 / 0.0107|0.0079 / 0.0137|0.0001 / 0.0008|0.0092 / 0.0126|0.0088 / 0.0131|0.0001 / 0.0004|
|2560x1440|f|A|23|1173|0.7734 / 0.8315|0.1126 / 0.1255|0.7028 / 0.7995|0.0050 / 0.0078|—|—|0.0073 / 0.0089|—|—|
|2560x1440|f|B|23|1163|0.7914 / 0.8480|0.1133 / 0.1249|0.7060 / 0.7942|0.0050 / 0.0079|0.0063 / 0.0091|0.0003 / 0.0005|0.0073 / 0.0088|0.0070 / 0.0091|0.0003 / 0.0003|
|3600x2260|w|A|56|685|2.5407 / 2.8404|0.3530 / 0.5105|2.7360 / 3.1680|0.0685 / 0.3861|—|—|0.3231 / 0.3902|—|—|
|3600x2260|w|B|56|678|2.5186 / 2.8342|0.3508 / 0.5090|2.7541 / 3.2257|0.0599 / 0.3864|0.0118 / 0.2146|4.2138 / 5.5330|0.3631 / 0.3908|0.0130 / 0.2288|4.6227 / 5.5270|
|3600x2260|f|A|46|735|2.3010 / 2.7442|0.3482 / 0.4266|2.2207 / 2.8313|0.0079 / 0.0129|—|—|0.0112 / 0.0140|—|—|
|3600x2260|f|B|46|728|2.2906 / 2.8146|0.3507 / 0.4573|2.2239 / 2.8467|0.0079 / 0.0130|0.0108 / 0.0231|3.7497 / 5.0480|0.0114 / 0.0140|0.0121 / 0.0215|3.7052 / 4.9655|
|3600x2260|B|w|30|672|2.5567 / 2.8342|0.4048 / 0.5170|2.7865 / 3.2031|0.0675 / 0.3862|0.0121 / 0.2159|4.2668 / 5.5858|0.3698 / 0.3907|0.0133 / 0.2273|4.5961 / 5.8530|
|3600x2260|B|f|30|682|2.5264 / 2.8986|0.4068 / 0.4809|2.6286 / 3.0227|0.0082 / 0.0135|0.0120 / 0.0239|4.0526 / 5.2317|0.0121 / 0.0145|0.0134 / 0.0225|3.9685 / 5.1258|

Face 9 median vertex duration is almost identical across native modes.
Windowed median fragment span is 0.370 ms versus 0.012 ms fullscreen.
This supports a late-stage delay. It does not establish a specific
compositor or GPU resource dependency. Resolve median changed by less
than 0.023 ms in each comparison. No consistent performance win.

### Tail observations before clock matching

Engine intervals at or above P99.9. Same overlapping spans as T100.
In hot 1440p fullscreen B the preceding frame's mean post-GPU duration
was 11.8 ms for eight tail samples versus 0.774 ms overall. Throttling
the CPU after one isolated stall would not address that delay.

|Start|Extent|Mode|Build|N|P99.9|Max|Gap|CPU|Queue|GPU|Post|Post N|All post|
|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|cold|2560x1440|w|A|8|7.262|10.839|6.411|1.606|1.172|1.748|5.797|8|2.508|
|cold|2560x1440|w|B|8|7.45|11.692|6.818|2.532|0.423|1.708|6.713|8|2.497|
|cold|2560x1440|f|A|8|8.636|11.976|9.319|0.993|0.598|4.233|12.644|7|0.786|
|cold|2560x1440|f|B|8|8.62|12.21|9.318|1.653|0.801|4.388|12.609|8|0.763|
|cold|3600x2260|w|A|8|8.431|11.846|7.573|1.742|1.079|5.223|4.618|8|2.362|
|cold|3600x2260|w|B|8|7.943|12.134|8.721|1.501|1.155|4.866|10.667|8|2.374|
|cold|3600x2260|f|A|8|8.214|11.947|9.064|0.991|1.182|6.273|7.302|8|0.705|
|cold|3600x2260|f|B|8|7.52|10.981|7.18|1.131|0.937|4.565|2.531|8|0.694|
|hot|2560x1440|w|A|8|9.378|11.735|8.744|1.596|3.384|5.56|2.651|8|2.518|
|hot|2560x1440|w|B|8|7.865|11.264|8.13|0.989|0.861|3.061|6.714|8|2.527|
|hot|2560x1440|f|A|8|8.561|12.096|8.883|1.159|0.618|4.253|8.269|7|0.746|
|hot|2560x1440|f|B|8|8.426|11.263|9.077|1.042|0.69|5.544|11.8|8|0.774|
|hot|3600x2260|w|A|16|12.166|20.138|11.757|1.45|4.615|11.507|4.198|16|2.749|
|hot|3600x2260|w|B|16|23.083|25.809|21.465|18.471|30.476|30.76|5.8|16|3.207|
|hot|3600x2260|f|A|16|11.987|13.152|11.206|1.274|2.44|9.701|3.302|16|0.7|
|hot|3600x2260|f|B|16|11.904|13.691|11.415|1.089|2.429|9.846|2.078|16|0.693|

### Isolated opaque specialization energy check

Reanalysis of T80 (A) versus T100 (B) logs using the same energy estimator.
Hot 1440p fullscreen drops from 24.98 to 23.25 mJ/frame. Hot native window
drops from 123.15 to 121.01 mJ/frame at matched clocks. Across full hot
native window sensor intervals A averaged 765 MHz, B 548 MHz. Retain
the specialization provisionally. Matched samples cannot rule out
sustained power effects or establish a causal frequency difference.

|Start|Extent|Mode|Build|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 (%)|GPU W|mJ/frame|
|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|cold|2560x1440|w|A|26|6567|1280|245.832|202.312|4.44|6.012|7.475|5.782|6.68|69.578|18.626|75.775|
|cold|2560x1440|w|B|26|6580|1269|246.665|203.489|4.357|5.955|7.318|5.766|6.638|68.884|18.667|75.68|
|cold|2560x1440|f|A|26|6635|1200|248.441|247.616|4.113|4.291|8.442|4.119|4.143|99.183|6.646|26.75|
|cold|2560x1440|f|B|26|6627|1174|248.323|247.387|4.121|4.268|8.709|4.123|4.151|99.243|5.987|24.105|
|cold|3600x2260|w|A|7|1452|1510|202.67|191.364|6.215|6.837|7.558|8.987|9.219|0.0|65.448|323.027|
|cold|3600x2260|w|B|7|1464|1507|203.922|193.623|6.192|6.594|10.5|8.938|9.163|0.0|56.574|277.275|
|cold|3600x2260|f|A|13|3326|1512|248.658|248.044|4.398|6.073|6.572|6.473|6.482|21.398|53.103|213.481|
|cold|3600x2260|f|B|13|3336|1515|249.072|248.39|4.272|5.664|7.622|6.295|6.306|24.527|53.335|214.041|
|hot|2560x1440|w|A|21|5095|968|236.194|194.433|5.513|6.619|8.261|6.607|7.515|38.665|16.07|68.04|
|hot|2560x1440|w|B|21|5133|970|237.888|197.311|5.434|6.29|7.75|6.572|7.436|42.136|16.22|68.202|
|hot|2560x1440|f|A|25|6416|1177|249.65|248.457|4.112|4.231|6.511|4.054|4.079|99.546|6.238|24.978|
|hot|2560x1440|f|B|25|6401|1160|249.113|248.49|4.117|4.25|8.361|4.089|4.104|99.499|5.792|23.25|
|hot|3600x2260|w|A|73|8503|666|113.473|113.368|10.838|12.07|12.4|17.189|17.197|0.0|13.972|123.149|
|hot|3600x2260|w|B|73|8624|669|115.09|115.082|11.073|12.131|13.106|17.069|17.072|0.0|13.922|121.011|
|hot|3600x2260|f|A|28|3919|650|136.19|136.138|8.973|9.644|12.125|14.168|14.17|0.0|12.788|93.912|
|hot|3600x2260|f|B|28|3968|651|138.029|137.86|8.987|9.503|12.038|13.976|13.982|0.0|12.817|92.876|

### Image comparison

The fixed-tick RGB captures matched exactly in both 1440p modes and native
fullscreen after rejecting a transitional extent. Native window had 188
differing pixels, at most one 8-bit level per channel (PSNR 99.24 dB).
SSIM rounded to 1.000000 throughout. These checks cannot detect all
temporal artifacts.

### Validation

Metal, OpenGL and Vulkan modules built. The translation and portable
manifest checks passed for all 381 entries. Nine Python tests and 12/15
targeted CTests passed. Metal OrderedSkyProjection still fails its radiance
revision assertion. Both Vulkan failures reproduced against HEAD in an
isolated export. The source policy expects an inline bloom condition where
the backend calls vk_bloom(). Reflection expects one OpFDiv, while both
revisions emit four. No test expectations were relaxed. Only Metal ran
the timing and image comparisons.

## Metal T120 isolation runs

A reproduces T110 with the merged depth scan and sustained-pressure
admission filter. B reverts both to T100. C keeps only the merged scan.
D keeps only the admission filter. The specialized opaque shader stays
enabled throughout. All four use the same client, settings and view.
No diagnostic pass is enabled in these four builds.

For each extent and thermal condition, run wA fA fB wB wC fC fD wD
and its reverse. Each mode has an outer ABBA comparison and an inner
CDDC comparison. 64 focused 4,000-frame legs, 256,000 frames total.
The T110 temperature and 3% frequency criteria apply. N counts matched
sensor windows or whole legs. The frequencies are estimates from
IOReport GPU performance state residency. Elevated macOS thermal state
also counts as hot when die temperature falls below 68 C.

The timed sample starts at the scripted client input and ends at Metal
presentedTime. Input includes displayed frames only. Next includes samples
superseded before presentation. Neither measures mouse hardware or panel
scanout. Frame percentiles refer to engine times in ms, not input percentiles.
The 250 FPS cap is the target.

### Matched A versus B

Only five intervals match in cold native window and hot 1440p window.
Treat P99.9 as descriptive, especially with so few observations.


|State|Extent|Mode|Group|Build|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 (%)|GPU W|mJ/frame|
|---|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|cold|2560x1440|w|pair|A|29|7337|1218|246.699|203.817|4.324|6.064|7.558|5.74|6.611|72.34|18.014|73.021|
|cold|2560x1440|w|pair|B|29|7322|1208|246.11|201.586|4.38|6.263|8.09|5.75|6.675|72.307|18.671|75.878|
|cold|2560x1440|f|pair|A|18|4616|1100|249.836|249.283|4.125|4.245|5.894|4.149|4.16|99.739|7.233|28.957|
|cold|2560x1440|f|pair|B|18|4612|1088|249.8|249.158|4.118|4.228|5.861|4.14|4.153|99.761|7.254|29.035|
|cold|3600x2260|w|pair|A|5|1058|1519|206.137|194.106|5.951|6.421|7.236|8.777|9.013|0.0|70.006|339.747|
|cold|3600x2260|w|pair|B|5|1056|1509|205.531|191.701|6.072|6.606|7.131|8.775|9.052|0.0|56.63|275.62|
|cold|3600x2260|f|pair|A|14|3595|1535|249.435|248.809|4.236|5.276|6.792|6.262|6.272|17.652|54.29|217.631|
|cold|3600x2260|f|pair|B|14|3582|1523|248.346|247.639|4.329|5.964|9.835|6.338|6.351|20.129|57.007|229.534|
|hot|2560x1440|w|pair|A|5|1267|1248|246.115|202.245|4.306|6.573|8.715|5.685|6.607|74.544|21.53|87.48|
|hot|2560x1440|w|pair|B|5|1263|1234|246.416|205.066|4.293|6.193|7.584|5.672|6.509|73.384|14.828|60.155|
|hot|2560x1440|f|pair|A|26|6673|1179|249.825|248.889|4.109|4.213|5.871|4.02|4.039|99.774|6.293|25.193|
|hot|2560x1440|f|pair|B|26|6673|1176|249.274|248.675|4.111|4.234|8.329|4.067|4.082|99.564|6.333|25.408|
|hot|3600x2260|w|pair|A|13|1534|664|114.849|114.72|9.973|10.986|12.205|16.944|16.956|0.0|13.731|119.56|
|hot|3600x2260|w|pair|B|13|1524|655|113.968|113.977|9.856|10.249|11.354|17.078|17.078|0.0|14.428|126.6|
|hot|3600x2260|f|pair|A|27|4453|776|160.381|160.146|7.461|7.953|10.945|11.946|11.953|0.0|15.772|98.352|
|hot|3600x2260|f|pair|B|27|4389|765|158.284|158.076|7.348|7.825|12.136|12.09|12.098|0.0|15.792|99.778|

### Four-way matched samples

Use tests/metal_abba.py with --factorial --drift and eight logs in
ABCDDCBA order for one extent and mode. Drift uses all valid intervals
in chronological order, before the thermal and frequency filters.
These four-way samples are a different subset from the two-way table.
No individual change reproduced the large hot native window regression
at equal clocks. The test cannot exclude effects on sustained clocks.


|State|Extent|Mode|Group|Build|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 (%)|GPU W|mJ/frame|
|---|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|cold|2560x1440|w|four|A|21|5314|1235|246.923|204.375|4.303|6.03|7.558|5.729|6.574|72.159|18.243|73.931|
|cold|2560x1440|w|four|B|21|5301|1245|245.927|200.163|4.373|6.352|7.986|5.735|6.684|72.455|16.614|67.553|
|cold|2560x1440|w|four|C|21|5316|1223|246.582|204.071|4.351|5.974|7.057|5.692|6.572|74.523|19.044|77.21|
|cold|2560x1440|w|four|D|21|5334|1236|247.181|204.395|4.28|5.983|7.396|5.676|6.531|73.323|18.349|74.201|
|cold|2560x1440|f|four|A|10|2566|1134|249.965|249.667|4.124|4.209|4.421|4.078|4.084|99.922|7.136|28.558|
|cold|2560x1440|f|four|B|10|2561|1141|249.649|248.996|4.115|4.238|6.435|4.063|4.078|99.608|6.801|27.243|
|cold|2560x1440|f|four|C|10|2566|1130|249.72|248.755|4.113|4.221|7.238|4.08|4.1|99.726|6.608|26.465|
|cold|2560x1440|f|four|D|10|2565|1142|249.871|249.452|4.115|4.21|4.558|4.048|4.054|99.883|6.618|26.5|
|cold|3600x2260|w|four|A|5|1058|1519|206.137|194.106|5.951|6.421|7.236|8.777|9.013|0.0|70.006|339.747|
|cold|3600x2260|w|four|B|5|1058|1515|205.952|192.99|6.018|6.562|7.464|8.753|9.012|0.0|57.206|277.739|
|cold|3600x2260|w|four|C|5|1056|1510|205.518|193.408|6.022|6.928|7.445|8.782|9.013|0.0|56.134|273.338|
|cold|3600x2260|w|four|D|5|1050|1499|204.44|193.188|6.187|6.797|7.469|8.831|9.056|0.0|42.868|209.981|
|cold|3600x2260|f|four|A|8|2054|1532|249.615|248.642|4.221|4.511|6.792|6.239|6.254|15.249|54.19|217.114|
|cold|3600x2260|f|four|B|8|2041|1545|247.637|246.65|4.306|6.06|9.943|6.294|6.312|18.495|54.52|220.042|
|cold|3600x2260|f|four|C|8|2051|1542|249.292|248.171|4.227|5.59|7.47|6.231|6.248|22.233|54.673|219.367|
|cold|3600x2260|f|four|D|8|2052|1559|249.185|248.926|5.586|6.177|6.301|6.311|6.315|28.537|55.311|221.893|
|hot|2560x1440|w|four|A|5|1267|1248|246.115|202.245|4.306|6.573|8.715|5.685|6.607|74.544|21.53|87.48|
|hot|2560x1440|w|four|B|5|1265|1236|246.874|206.061|4.259|6.088|7.588|5.643|6.443|73.819|11.173|45.237|
|hot|2560x1440|w|four|C|5|1275|1237|247.82|205.098|4.262|5.458|6.308|5.581|6.435|75.071|21.879|88.26|
|hot|2560x1440|w|four|D|5|1270|1248|247.251|205.981|4.271|5.811|7.187|5.581|6.393|77.127|19.04|77.096|
|hot|2560x1440|f|four|A|23|5903|1171|249.798|248.82|4.101|4.212|6.327|4.028|4.048|99.745|6.362|25.475|
|hot|2560x1440|f|four|B|23|5916|1164|249.871|249.449|4.104|4.211|5.697|4.035|4.044|99.848|6.071|24.305|
|hot|2560x1440|f|four|C|23|5906|1167|249.747|249.102|4.116|4.21|6.334|4.03|4.042|99.644|6.05|24.23|
|hot|2560x1440|f|four|D|23|5899|1168|249.413|248.317|4.104|4.215|8.685|4.06|4.086|99.455|5.763|23.11|
|hot|3600x2260|w|four|A|10|1170|658|113.725|113.555|10.088|11.196|12.205|17.112|17.127|0.0|13.569|119.264|
|hot|3600x2260|w|four|B|10|1159|645|112.685|112.696|9.906|10.27|11.042|17.275|17.275|0.0|14.472|128.401|
|hot|3600x2260|w|four|C|10|1164|651|113.09|113.125|9.911|10.468|12.418|17.204|17.204|0.0|13.31|117.62|
|hot|3600x2260|w|four|D|10|1148|644|111.842|111.758|9.995|10.657|12.132|17.403|17.407|0.0|14.518|129.836|
|hot|3600x2260|f|four|A|11|1662|692|147.061|146.67|7.698|8.118|12.113|13.07|13.081|0.0|13.516|91.918|
|hot|3600x2260|f|four|B|11|1647|687|145.933|145.707|7.504|7.955|18.887|13.138|13.144|0.0|13.729|94.059|
|hot|3600x2260|f|four|C|11|1635|685|144.482|144.42|8.128|8.423|9.734|13.315|13.319|0.0|14.344|99.276|
|hot|3600x2260|f|four|D|11|1626|680|143.515|143.491|8.269|8.589|9.963|13.423|13.423|0.0|13.186|91.942|

### Unfiltered legs and sustained frequency

The first hot native window A leg started at high clocks. The first
window B leg fell to 397 MHz on average. Later, the same B version ran
at 594 MHz. Comparing unfiltered means alone would assign thermal drift
and test order effects to code. IOReport alone cannot establish causality.

|Order|Mode and build|First MHz|Mean MHz|Last MHz|Mean GPU W|FPS|Input ms|P99.9 ms|
|---:|---|---:|---:|---:|---:|---:|---:|---:|
|1|wA|1483|1325|1249|42.5|192.5|9.61|8.19|
|2|fA|1132|1092|966|29.4|211.1|8.94|8.63|
|3|fB|1045|794|771|17.0|163.7|11.67|12.14|
|4|wB|435|397|368|7.5|69.9|48.24|20.2|
|5|wC|372|498|548|9.7|88.1|25.67|18.36|
|6|fC|653|634|625|12.1|135.5|14.23|11.79|
|7|fD|675|665|649|12.8|141.1|13.66|11.97|
|8|wD|638|649|674|13.3|112.7|17.28|12.31|
|9|wD|648|652|685|13.4|113.3|17.18|12.4|
|10|fD|737|616|592|11.8|134.2|14.39|12.16|
|11|fC|566|586|579|11.1|128.9|15.0|12.05|
|12|wC|671|594|543|12.0|104.7|18.63|12.9|
|13|wB|651|594|671|12.3|104.1|18.75|12.38|
|14|fB|692|745|755|14.8|155.2|12.36|12.14|
|15|fA|643|748|698|14.8|155.3|12.35|11.14|
|16|wA|680|692|701|14.4|118.8|16.36|12.21|


|State|Extent|Mode|Group|Build|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 (%)|GPU W|mJ/frame|
|---|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|cold|2560x1440|w|all|A|2|7998|—|246.631|203.867|4.327|6.079|7.614|5.741|6.609|72.232|—|—|
|cold|2560x1440|w|all|B|2|7998|—|246.081|201.725|4.383|6.255|8.172|5.763|6.683|71.821|—|—|
|cold|2560x1440|w|all|C|2|7998|—|246.381|203.749|4.368|5.988|7.267|5.716|6.601|73.492|—|—|
|cold|2560x1440|w|all|D|2|7998|—|247.07|203.737|4.282|6.034|7.396|5.705|6.575|72.048|—|—|
|cold|2560x1440|f|all|A|2|7998|—|248.85|248.013|4.128|4.29|8.435|4.201|4.223|99.348|—|—|
|cold|2560x1440|f|all|B|2|7998|—|249.077|247.956|4.118|4.25|8.612|4.197|4.229|99.422|—|—|
|cold|2560x1440|f|all|C|2|7998|—|248.952|247.87|4.113|4.246|8.707|4.181|4.211|99.41|—|—|
|cold|2560x1440|f|all|D|2|7998|—|249.228|248.105|4.118|4.246|8.412|4.072|4.101|99.448|—|—|
|cold|3600x2260|w|all|A|2|7998|—|199.651|189.32|6.212|6.943|7.829|9.188|9.402|0.0|—|—|
|cold|3600x2260|w|all|B|2|7998|—|199.374|188.888|6.242|7.002|8.233|9.205|9.429|0.0|—|—|
|cold|3600x2260|w|all|C|2|7998|—|200.649|190.689|6.188|6.994|7.98|9.136|9.335|0.0|—|—|
|cold|3600x2260|w|all|D|2|7998|—|200.86|189.991|6.237|6.954|8.003|9.117|9.35|0.0|—|—|
|cold|3600x2260|f|all|A|2|7998|—|248.053|246.995|4.37|5.667|7.977|6.468|6.486|17.361|—|—|
|cold|3600x2260|f|all|B|2|7998|—|246.487|245.513|4.488|6.119|9.058|6.589|6.608|17.844|—|—|
|cold|3600x2260|f|all|C|2|7998|—|247.102|245.932|4.462|5.99|8.087|6.584|6.602|17.883|—|—|
|cold|3600x2260|f|all|D|2|7998|—|246.827|246.02|4.908|6.205|7.412|6.704|6.717|17.534|—|—|
|hot|2560x1440|w|all|A|2|7998|—|243.853|200.778|4.768|6.277|7.617|6.103|7.029|60.301|—|—|
|hot|2560x1440|w|all|B|2|7998|—|246.614|204.21|4.312|6.0|7.584|5.677|6.552|73.331|—|—|
|hot|2560x1440|w|all|C|2|7998|—|246.302|203.148|4.437|5.85|7.448|5.858|6.762|68.915|—|—|
|hot|2560x1440|w|all|D|2|7998|—|243.03|201.17|4.904|5.916|7.743|6.192|7.099|55.27|—|—|
|hot|2560x1440|f|all|A|2|7998|—|249.304|248.303|4.11|4.232|8.33|4.053|4.076|99.536|—|—|
|hot|2560x1440|f|all|B|2|7998|—|249.305|248.442|4.112|4.244|8.373|4.064|4.085|99.523|—|—|
|hot|2560x1440|f|all|C|2|7998|—|249.31|248.484|4.12|4.246|8.493|4.07|4.089|99.222|—|—|
|hot|2560x1440|f|all|D|2|7998|—|249.513|248.609|4.108|4.217|8.46|4.048|4.069|99.548|—|—|
|hot|3600x2260|w|all|A|2|7998|—|146.931|143.432|8.963|10.055|12.064|13.066|13.088|0.0|—|—|
|hot|3600x2260|w|all|B|2|7998|—|83.637|83.511|17.15|18.529|20.064|33.49|33.524|0.0|—|—|
|hot|3600x2260|w|all|C|2|7998|—|95.715|95.551|12.73|14.883|16.8|22.144|22.164|0.0|—|—|
|hot|3600x2260|w|all|D|2|7998|—|113.016|112.953|10.041|10.825|12.31|17.229|17.233|0.0|—|—|
|hot|3600x2260|f|all|A|2|7998|—|178.974|178.507|7.336|7.852|10.779|10.648|10.658|0.0|—|—|
|hot|3600x2260|f|all|B|2|7998|—|159.336|159.043|7.329|7.797|12.136|12.016|12.026|0.0|—|—|
|hot|3600x2260|f|all|C|2|7998|—|132.122|132.013|8.502|9.205|12.043|14.618|14.623|0.0|—|—|
|hot|3600x2260|f|all|D|2|7998|—|137.521|137.441|8.393|9.723|12.139|14.026|14.03|0.0|—|—|

### Diagnostic probes

Define WIRED_METAL_PASS_PROBE to collect stage timestamps. P uses one
depth array. R also defines WIRED_METAL_SHADOW_ROTATION_PROBE and rotates
two independent depth arrays and revision tables. Each additional 54-slice
128-square depth array costs 3.375 MiB of texels before allocation overhead.
Sixteen focused probe legs sample the two paths. Median / P95 in ms.
The positive vertex-to-fragment gap can include other work on the GPU.
The improvement in late shadow timestamps was accompanied by longer world
fragment spans in native window. Do not sum these overlapping stages.

|Extent|Mode|Build|N|MHz|Shadow|Face 9|Face 9 vertex|Face 9 gap|World|Resolve|
|---|---|---|---:|---:|---|---|---|---|---|---|
|3600x2260|w|P|27|753|0.0562 / 0.3835|0.3117 / 0.3898|0.0115 / 0.0185|4.1738 / 5.5175|2.4762 / 3.1090|2.2757 / 2.8031|
|3600x2260|w|R|27|748|0.0118 / 0.2760|0.0144 / 0.3855|0.0142 / 0.0245|0.8206 / 1.9110|3.4271 / 4.5520|2.2908 / 2.7216|
|3600x2260|f|P|34|865|0.0071 / 0.0115|0.0101 / 0.0132|0.0106 / 0.0223|3.3268 / 4.2706|2.0003 / 2.8175|2.0595 / 2.6290|
|3600x2260|f|R|34|866|0.0078 / 0.1842|0.0104 / 0.0182|0.0117 / 0.0233|0.4279 / 3.8999|1.9875 / 2.7955|2.0540 / 2.6511|
|2560x1440|w|P|26|921|0.0065 / 0.0121|0.0094 / 0.0138|0.0095 / 0.0140|0.0001 / 0.0006|0.9333 / 1.4561|0.9741 / 1.2659|
|2560x1440|w|R|26|923|0.0065 / 0.0113|0.0094 / 0.0124|0.0096 / 0.0138|0.0001 / 0.0007|0.9156 / 1.3746|0.9731 / 1.2772|
|2560x1440|f|P|28|1201|0.0050 / 0.0077|0.0072 / 0.0083|0.0069 / 0.0089|0.0003 / 0.0003|0.7027 / 0.7825|0.7718 / 0.8177|
|2560x1440|f|R|28|1201|0.0049 / 0.0076|0.0071 / 0.0082|0.0069 / 0.0088|0.0003 / 0.0003|0.7036 / 0.7837|0.7572 / 0.8137|

Generate wired_metal_history_probe.h with tests/metal_history_probe.py
and include its output directory when compiling Metal TAA with
WIRED_METAL_HISTORY_PROBE and WIRED_METAL_PASS_PROBE. H uses four extra
focused legs. It replays the same read slot in alternating order with
and without the two history stores every seventeenth frame. The actual
resolve runs last, preserving the next frame and display. The difference
of medians includes eliminated store-side calculations and cache effects.
The RGBA16Float and R32Float stores logically write 12 bytes per pixel,
44.24 MB per 1440p frame and 97.63 MB at native resolution. At 250 FPS
this is 11.06 and 24.41 GB/s respectively, excluding history reads and
display output. These figures describe payload, not measured DRAM traffic.

|Extent|Mode|Build|N|MHz|Full samples|Control samples|Full ms|Control ms|Delta ms|
|---|---|---|---:|---:|---:|---:|---:|---:|---:|
|3600x2260|w|H|35|652|231|231|2.6305|2.5087|0.1218|
|3600x2260|f|H|27|675|226|226|2.5544|2.431|0.1234|
|2560x1440|w|H|16|800|223|223|1.0012|0.944|0.0572|
|2560x1440|f|H|14|1160|211|211|0.7527|0.7012|0.0515|

### Rotation with timestamps disabled

Eight additional hot native legs in ABBA order. X rotates depth arrays
while A keeps one. In window mode X saves 0.17 ms of mean input but
regresses P99.9 and energy per frame. Fullscreen GPU utilization varied
sharply, with only one pair left when requiring at least 90% utilization.
The fullscreen comparison is inconclusive. Keep rotation diagnostic only.


|State|Extent|Mode|Group|Build|N|Frames|MHz|FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 (%)|GPU W|mJ/frame|
|---|---|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
|hot|3600x2260|w|pair|A|37|4241|653|111.656|111.486|10.447|11.906|12.264|17.477|17.483|0.0|13.455|120.556|
|hot|3600x2260|w|pair|X|37|4277|655|112.539|111.851|10.97|12.112|12.479|17.307|17.335|0.0|13.622|121.099|
|hot|3600x2260|f|pair|A|56|6671|1287|115.791|115.595|9.269|17.464|29.096|24.761|24.763|0.0|3.716|32.105|
|hot|3600x2260|f|pair|X|56|6647|1291|115.343|115.266|8.973|20.864|33.297|24.943|24.943|0.0|3.669|31.79|

### Visual checks

The four A/B fixed-tick RGB pairs match exactly, including a retry for
native fullscreen size. A/X native window and fullscreen differed at
329 and 188 pixels respectively by at most one code value per channel.
Static comparisons cannot rule out motion artifacts. No quality setting
changed. The measured production path remains A.

Eleven Python tests and ten of eleven targeted CTests passed. The existing
OrderedSkyProjection radiance revision assertion at ral_metal_present_test.mm
line 2678 remains unresolved. The Metal client and module built with all
diagnostic options disabled.

## T130 · Display backlog after GPU completion

Keep A. B regressed cold 1440p window P99 by 0.408 ms for a 0.049 ms
reduction in mean visible latency. Neither met both goals. B was a build-only
change in wired_metal_frame_backlog. For the display-behind test only,
allow a completed newest command when the last display receipt is at most
6000 us old (unsigned low-word subtraction). Retain the client deadline,
adaptive drawable mode 3 and the 2–8 outstanding request check.

Arena1, 250 FPS target, swap interval zero, fixed simulation, synthetic yaw,
four moving test lights and two shadow slots. CSM, AO, model shadows and
automatic exposure stayed off as in T120. Borderless window w and fullscreen f,
with the 1440p fullscreen harness override. Each ABBA block used 4000 focused
frames per leg. Cold admission at nominal state and up to 60 C, hot admission
at 68 C or elevated system thermal state. Pair rows use complete sensor intervals
in the same band (nominal up to 65 C for cold), within 3% estimated frequency
without reuse. All rows include temperature transitions. Missing MHz and power
are marked with a dash. N counts legs for all and intervals for pair.

Input measures synthetic sampling to a distinct drawable timestamp. Next
includes superseded samples through the next visible frame. Neither measures
physical input to photons. Present FPS uses distinct timestamps. Short subsets
do not support stable tail estimates, particularly the two cold 1440p
fullscreen pairs. No hot 1440p fullscreen pairs qualified. Separate repeat
runs confirmed sync disabled and three buffers in all eight legs. The 120 Hz
cadence persists despite this setting. The cause of the shift from T120 is
unresolved. Do not attribute the entire post-GPU interval to the compositor.

|Band|Pixels|Mode|Set|Variant|N|Intervals|MHz|Render FPS|Present FPS|P95 ms|P99 ms|P99.9 ms|Input ms|Next ms|Under 6 %|GPU W|mJ/frame|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|all|A|2|7998|—|246.806|203.442|4.311|5.994|7.346|5.746|6.644|72.657|—|—|
|cold|2560x1440|w|all|B|2|7998|—|245.099|202.381|4.753|6.386|8.051|5.707|6.605|74.19|—|—|
|cold|2560x1440|w|pair|A|29|7349|1202|246.807|203.114|4.312|5.975|7.249|5.748|6.658|72.929|17.764|71.974|
|cold|2560x1440|w|pair|B|29|7303|1219|245.273|202.722|4.706|6.383|8.022|5.699|6.589|74.234|17.664|72.022|
|cold|2560x1440|f|all|A|2|7998|—|120.045|119.97|8.534|8.765|12.037|23.999|23.999|0.0|—|—|
|cold|2560x1440|f|all|B|2|7998|—|119.91|119.91|8.475|8.62|12.095|18.917|18.917|0.0|—|—|
|cold|2560x1440|f|pair|A|2|246|1366|120.006|119.512|8.9|9.173|11.957|24.038|24.058|0.0|1.123|9.369|
|cold|2560x1440|f|pair|B|2|245|1329|120.0|120.0|8.44|8.621|8.665|18.908|18.908|0.0|5.735|47.911|
|cold|3600x2260|w|all|A|2|7998|—|197.868|182.169|6.328|6.865|8.836|9.5|9.962|0.0|—|—|
|cold|3600x2260|w|all|B|2|7998|—|190.958|181.238|8.129|8.468|9.881|9.825|10.02|0.0|—|—|
|cold|3600x2260|w|pair|A|7|1446|1490|201.339|190.291|6.222|6.824|7.371|8.991|9.215|0.0|54.503|270.725|
|cold|3600x2260|w|pair|B|7|1448|1504|202.237|191.749|6.135|6.652|7.877|9.009|9.223|0.0|55.832|276.316|
|cold|3600x2260|f|all|A|2|7998|—|120.063|119.955|8.529|8.76|11.994|23.904|23.905|0.0|—|—|
|cold|3600x2260|f|all|B|2|7998|—|119.97|119.955|8.485|8.598|11.945|18.9|18.9|0.0|—|—|
|cold|3600x2260|f|pair|A|34|4192|1532|120.086|119.914|8.545|8.931|11.994|23.904|23.906|0.0|0.863|7.189|
|cold|3600x2260|f|pair|B|34|4189|1532|119.944|119.914|8.488|8.6|12.103|18.908|18.909|0.0|7.835|65.302|
|hot|2560x1440|w|all|A|2|7998|—|233.629|194.333|5.717|6.829|8.226|6.837|7.727|37.391|—|—|
|hot|2560x1440|w|all|B|2|7998|—|236.334|196.406|5.694|6.765|8.28|6.579|7.476|44.653|—|—|
|hot|2560x1440|w|pair|A|11|2608|832|230.645|191.446|5.866|6.842|8.748|7.133|8.031|27.042|15.982|69.283|
|hot|2560x1440|w|pair|B|11|2602|831|230.248|191.263|5.996|6.847|7.981|7.05|7.974|31.374|12.501|54.298|
|hot|2560x1440|f|all|A|2|7998|—|120.061|119.97|8.543|8.869|12.113|23.974|23.973|0.0|—|—|
|hot|2560x1440|f|all|B|2|7998|—|119.955|119.955|8.48|8.61|12.032|18.906|18.906|0.0|—|—|
|hot|3600x2260|w|all|A|2|7998|—|134.151|128.772|10.913|12.112|12.392|14.515|14.541|0.0|—|—|
|hot|3600x2260|w|all|B|2|7998|—|84.027|83.887|16.27|19.365|29.921|31.743|31.75|0.0|—|—|
|hot|3600x2260|w|pair|A|13|1308|576|98.041|97.467|12.103|12.214|12.31|20.071|20.103|0.0|11.601|118.381|
|hot|3600x2260|w|pair|B|13|1295|561|97.109|97.195|12.05|12.55|13.219|20.578|20.578|0.0|10.217|105.315|
|hot|3600x2260|f|all|A|2|7998|—|114.135|114.092|9.989|21.254|33.431|25.018|25.017|0.0|—|—|
|hot|3600x2260|f|all|B|2|7998|—|102.3|102.274|12.496|21.461|33.345|23.059|23.064|0.0|—|—|
|hot|3600x2260|f|pair|A|27|2928|958|105.196|105.193|16.678|29.145|37.636|27.024|27.025|0.0|6.518|61.941|
|hot|3600x2260|f|pair|B|27|3091|951|111.533|111.555|12.159|16.82|29.001|20.825|20.825|0.0|6.606|59.256|

### 1440p fullscreen repeat

|Band|Pixels|Mode|Set|Variant|N|Intervals|MHz|Render FPS|Present FPS|P95 ms|P99 ms|P99.9 ms|Input ms|Next ms|Under 6 %|GPU W|mJ/frame|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|f|all|A|2|7998|—|120.091|119.88|8.558|8.976|12.163|23.91|23.913|0.0|—|—|
|cold|2560x1440|f|all|B|2|7998|—|119.993|119.97|8.482|8.627|11.562|18.902|18.901|0.0|—|—|
|hot|2560x1440|f|all|A|2|7998|—|120.0|119.97|8.534|8.838|11.873|23.989|23.99|0.0|—|—|
|hot|2560x1440|f|all|B|2|7998|—|119.977|119.955|8.48|8.598|11.895|18.904|18.904|0.0|—|—|

### Receipt and power accounting

All 8000 input samples per row from the first block. Zero is a callback
with no positive display time. It does not identify which stage dropped
the frame. GPU command and end-to-display averages cover valid timestamp
triples only. Load bins use thermal-filtered sensor sample count / mean MHz /
device GPU watts, with busy defined as at least 90% utilization. These
estimates do not establish a power policy cause. AC power at startup.
The hot native window comparison fell from a raw 50 FPS gap to under 1 FPS
in the matched subset. The subset represents low clocks and cannot predict
performance at sustained high clocks.

|Band|Pixels|Mode|Variant|No drawable|Missing|Zero|Duplicate|Unique|Timed|GPU ms|After GPU ms|Busy|Other|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|0|0|1406|0|6594|6594|1.941|2.431|—|29/1202/17.76|
|cold|2560x1440|w|B|0|0|1394|0|6606|6606|1.922|2.411|—|30/1224/17.75|
|cold|2560x1440|f|A|5|0|0|0|7995|7995|6.32|15.938|—|64/1502/1.03|
|cold|2560x1440|f|B|0|0|0|0|8000|8000|1.129|15.71|—|64/1353/5.77|
|cold|3600x2260|w|A|0|0|635|0|7365|7365|4.524|3.03|9/1505/56.14|—|
|cold|3600x2260|w|B|0|0|406|0|7594|7594|4.592|3.254|7/1504/55.83|—|
|cold|3600x2260|f|A|6|0|0|0|7994|7994|5.697|15.787|—|34/1532/0.86|
|cold|3600x2260|f|B|1|0|0|0|7999|7999|2.812|13.684|—|38/1506/7.7|
|hot|2560x1440|w|A|0|0|1346|0|6654|6654|2.708|2.538|12/667/10.87|19/999/16.74|
|hot|2560x1440|w|B|0|0|1351|0|6649|6649|2.512|2.534|7/664/11.99|23/1021/15.5|
|hot|2560x1440|f|A|6|0|0|0|7994|7994|6.303|15.939|—|64/1506/0.93|
|hot|2560x1440|f|B|0|0|0|0|8000|8000|1.108|15.736|—|62/1384/6.08|
|hot|3600x2260|w|A|0|0|320|0|7680|7680|7.688|3.625|56/858/22.39|—|
|hot|3600x2260|w|B|0|0|15|5|7980|7980|14.453|4.826|41/539/10.6|50/444/8.29|
|hot|3600x2260|f|A|4|0|0|0|7996|7996|6.413|14.559|2/691/11.34|64/1315/2.88|
|hot|3600x2260|f|B|1|0|0|0|7999|7999|8.608|9.129|23/453/8.19|52/858/6.09|

### Separate counter runs

L skips the solid direct light loop including shadow work. S substitutes
constant base and lightmap samples on the solid path. These diagnostic
shaders alter shading and are excluded from image and FPS comparisons.
N counts paired sensor intervals for the world fragment span.
H substitutes one nearest tap for the five-tap history reconstruction,
keeping blur. J substitutes procedural values for previous color samples,
keeping depth history. Both replay on the same frame in alternating order
before a final normal dispatch. N is the smaller sample count for the two
resolve passes. Differences of medians include compiler and downstream
effects. They overlap and cannot be added.

|Pixels|Mode|Control|N|Reference MHz|Control MHz|Reference ms|Control ms|Delta ms|
|---|---|---|---|---|---|---|---|---|
|3600x2260|w|L|8|679|672|2.7857|2.0253|0.7605|
|3600x2260|w|S|9|679|684|2.7732|2.569|0.2042|
|3600x2260|w|H|228|606|606|2.7066|2.4128|0.2938|
|3600x2260|w|J|228|630|630|2.6734|2.2183|0.455|
|3600x2260|f|L|28|1490|1502|1.1505|0.8017|0.3488|
|3600x2260|f|S|30|1286|1295|1.2172|1.1242|0.093|
|3600x2260|f|H|225|1045|1045|1.5775|1.4435|0.1339|
|3600x2260|f|J|233|991|991|1.663|1.3228|0.3402|
|2560x1440|w|L|6|1062|1048|0.75|0.5524|0.1976|
|2560x1440|w|S|11|1202|1203|0.6994|0.6481|0.0513|
|2560x1440|w|H|222|1249|1249|0.7423|0.6813|0.061|
|2560x1440|w|J|223|1271|1271|0.735|0.5938|0.1412|
|2560x1440|f|L|30|1505|1503|0.5386|0.3799|0.1587|
|2560x1440|f|S|32|1505|1505|0.5386|0.4928|0.0458|
|2560x1440|f|H|232|1510|1510|0.6608|0.6162|0.0445|
|2560x1440|f|J|224|1507|1507|0.6611|0.5183|0.1428|

All four fixed-view RGB comparisons reached SSIM 1.000000. Native window
PSNR was 122.006 dB and the other three pairs matched exactly. No shipping
shader or pacing change. Thirteen Python tests passed. Ten of eleven CTests
passed with the existing OrderedSkyProjection failure at line 2678.

## T140 · Fullscreen recovery and sampling experiment

After integrating origin/main through 4aa4ee292, replayed the preserved T130
A binary on the same 1440p fullscreen workload. It reached 248.976 FPS and
4.314 ms mean input. The rebuilt baseline reached 249.139 FPS and 4.272 ms.
The former 120 Hz condition therefore cleared independently of the code
change. No permanent fix has been demonstrated. The original cold leg
had 3088 consecutive distinct display intervals between 8.000 and 8.667 ms.
Both replays had at most two. Mean GPU end to visible time fell from 15.934
to 0.751 and 0.755 ms respectively. This clock span includes downstream
queueing. It does not identify the process responsible. Use metal_delivery.py
to measure each leg's longest streak if the condition returns.

A is the updated default. B combines three experimental changes.

* The RAL pending count discounts one confirmed zero-time receipt without
  feeding it into cadence. Define WIRED_METAL_RETIREMENT_PROBE in the Metal
  present translation unit for the experiment.
* The solid shader skips point shadow lookup on noncontributing fragments.
  The legacy material also needs a nonpositive half-vector term.
* Gather the four R32 history depths together and retain the original
  interpolation. This reduces shader instructions, with no claim of fewer
  external memory transfers. tests/metal_sampling_probe.py generates the two
  private headers for a probe build. Keep them out of product includes.

Same settings and temperature gates as T130. One ABBA block per cell and
a second block at 3600×2260. Each of the 48 accepted legs covered 4000
focused frames. Match within each block at 3% estimated GPU frequency
tolerance before pooling intervals. Cold and hot refer to sensor windows,
including elevated OS thermal state for hot. N counts sensor windows.
The shortest tail estimates depend on very few frames. Input is synthetic
sampling to visible presentation. Next includes superseded samples.
All times are milliseconds. w means window and f means fullscreen.

|Band|Pixels|Mode|Variant|N|Intervals|MHz|Render FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|28|7097|1265|246.895|202.835|4.268|6.09|7.766|5.746|6.615|69.949|
|cold|2560x1440|w|B|28|7117|1265|247.241|204.855|4.265|5.888|7.913|5.637|6.487|73.8|
|cold|2560x1440|f|A|26|6660|1166|249.229|248.135|4.114|4.218|8.57|4.069|4.099|99.532|
|cold|2560x1440|f|B|26|6663|1167|249.043|248.411|4.113|4.235|8.566|4.087|4.105|99.534|
|cold|3600x2260|w|A|12|2516|1502|204.528|193.501|6.03|6.649|7.582|8.856|9.077|0.0|
|cold|3600x2260|w|B|12|2500|1486|203.037|191.725|6.117|6.671|7.265|8.906|9.136|0.0|
|cold|3600x2260|f|A|26|6675|1529|249.339|248.727|4.278|5.675|6.817|6.229|6.239|27.692|
|cold|3600x2260|f|B|26|6556|1517|244.913|239.021|4.526|6.909|11.716|6.486|6.623|25.851|
|hot|2560x1440|w|A|21|4913|812|227.563|189.852|5.95|7.001|7.946|7.247|8.079|22.932|
|hot|2560x1440|w|B|21|4880|808|226.165|189.33|6.127|7.311|8.694|7.281|8.1|25.838|
|hot|2560x1440|f|A|27|6908|1172|249.066|247.839|4.115|4.249|8.533|4.082|4.114|99.404|
|hot|2560x1440|f|B|27|6905|1184|249.118|248.534|4.108|4.225|8.404|4.069|4.085|99.565|
|hot|3600x2260|w|A|60|7049|663|114.425|114.337|10.233|11.832|12.224|17.016|17.019|0.0|
|hot|3600x2260|w|B|60|7078|666|114.925|114.813|10.249|11.674|12.202|16.935|16.94|0.0|
|hot|3600x2260|f|A|63|9756|727|150.694|150.482|8.452|9.215|11.967|12.734|12.742|0.01|
|hot|3600x2260|f|B|63|9708|728|149.848|148.492|8.67|9.655|12.075|12.78|12.809|0.01|

All four fixed-view comparisons matched exactly in RGB (SSIM 1, infinite
PSNR). This does not cover every moving edge or material. Keep A in normal
builds. The combined B result lost 4.43 render FPS and 9.71 present FPS in
cold native fullscreen, with P99 increasing from 5.675 to 6.909 ms.
This experiment does not isolate which of the three changes caused it.

## T150–T170 Metal fullscreen pacing

128 accepted foreground runs of 4,000 frames each. Use the T140 arena1
preset with four moving lights, two shadow slots, fixed exposure, no AO,
CSM or model shadows, VSync off and a 250 FPS cap. All main comparisons
use WIRED_METAL_ASYNC_DRAWABLE=3. The shipping default is 0. Input is
synthetic yaw with in_mouse 0. Input measures sample to distinct Metal
presentation timestamp for shown frames. Next includes skipped samples
through the next shown frame. Neither measures physical mouse-to-photon
latency. Present FPS uses distinct presentation times, not panel refresh.

Windowed (w) and fullscreen (f) runs use identical target pixel counts.
The harness forces 2560x1440 for the smaller target. Without a separate
Space the desktop changed from 3600x2260 to 3600x2338. Four mismatched
starts were rejected. Only the test harness constrains B to 3600x2260
for the larger fullscreen comparison. Check HUD safe areas on displays
with a camera housing separately.

Cold starts require nominal state at or below 60 °C, hot starts at least
68 °C or elevated thermal state. Pair rows use non-reused sensor windows
within 3% estimated GPU frequency, with both endpoints in band (cold up
to 65 °C). N counts matched windows per variant or complete legs for all.
GPU power is device-wide. Times are milliseconds. Few matches make tail
estimates unstable, especially four cold 3600 window pairs. Fullscreen
1440 had no cold pairs and one hot pair. Use whole legs there and avoid
attributing the entire delta to the policy at equal clocks.

### T150 isolated changes

At 29a39aebf plus local work, run A L G R R G L A in each condition.
L skips shadow lookup without diffuse or specular contribution, G gathers
TAA depth, R discounts one zero-time callback in pending accounting.
60 denotes 2560x1440 and 62 denotes 3600x2260. Deltas are variant minus A.
Fullscreen pacing near 120 Hz confounds this comparison. R improved
windowed 1440 delivery but lost about 18 present FPS in cold 3600 windowed.
No single change reliably explains T140. Leave all three off.

|Band|Size|Mode|Variant|Pairs|A MHz|A FPS|Test FPS|Δ present FPS|Δ P95|Δ P99|Δ P99.9|Δ input|Δ next|120 Hz streak|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|60|w|L|26|1223|246.2|245.3|-13.847|0.091|-0.48|-0.818|1.403|2.288|445|
|cold|60|w|G|24|1242|245.8|246.9|1.498|-0.101|-0.399|-0.143|0.023|-0.037|2|
|cold|60|w|R|20|1258|245.9|247.2|2.1|-0.117|-0.451|-0.598|-0.049|-0.098|2|
|cold|60|f|L|61|1508|120.0|120.0|0.0|-0.003|-0.136|-0.081|0.012|0.013|3088|
|cold|60|f|G|61|1508|120.0|120.0|-0.032|-0.003|-0.136|0.036|-0.008|-0.006|3089|
|cold|60|f|R|61|1508|120.0|120.1|-0.016|0.002|-0.07|-0.028|-0.005|-0.005|3088|
|cold|62|w|L|8|1500|201.9|200.3|-2.274|0.032|0.011|-0.601|0.111|0.126|106|
|cold|62|w|G|7|1490|201.1|200.8|-1.207|-0.061|-0.022|-0.413|0.065|0.085|85|
|cold|62|w|R|7|1508|202.4|199.4|-17.918|0.15|0.133|1.007|1.003|1.682|95|
|cold|62|f|L|34|1532|120.1|120.0|-0.0|0.003|0.061|-0.214|0.015|0.017|3091|
|cold|62|f|G|37|1533|120.1|120.0|0.026|-0.013|-0.016|0.003|0.008|0.007|3089|
|cold|62|f|R|37|1533|120.1|120.2|-0.079|0.012|0.094|0.184|-0.017|-0.017|3091|
|hot|60|w|L|12|1020|237.1|239.2|1.298|-0.283|-0.423|-0.841|-0.023|-0.023|2|
|hot|60|w|G|17|1064|238.0|240.5|4.244|-0.504|-0.133|-0.276|0.052|-0.034|2|
|hot|60|w|R|14|1115|244.2|246.8|6.612|-0.369|-0.601|0.027|-0.106|-0.25|2|
|hot|60|f|L|56|1506|120.0|120.0|-0.035|-0.011|0.01|0.196|0.012|0.014|3092|
|hot|60|f|G|56|1506|120.0|120.1|-0.035|-0.008|0.03|0.271|0.005|0.006|3091|
|hot|60|f|R|46|1505|120.0|120.0|-0.042|-0.013|-0.001|0.182|-0.003|-0.002|3091|
|hot|62|w|L|39|553|96.4|94.9|-1.433|0.057|0.817|1.422|0.746|0.748|34|
|hot|62|w|G|38|552|96.2|94.2|-1.904|0.006|-0.001|-0.579|0.093|0.091|34|
|hot|62|w|R|34|560|97.5|98.0|0.428|-0.051|-0.034|1.539|-0.196|-0.188|34|
|hot|62|f|L|39|1119|117.0|110.9|-7.258|3.217|16.935|0.154|1.995|2.003|1742|
|hot|62|f|G|37|883|118.2|113.5|-5.69|2.67|8.778|25.955|1.41|1.409|1742|
|hot|62|f|R|33|928|119.5|117.7|-2.015|0.413|1.733|29.328|0.095|0.095|1742|

### T160 bounded recovery

ABBA with native Spaces. B combines R with a half-period pre-input
poll budget for transient backlog. Sustained pressure keeps its original
budget. Cold windowed 1440 delivered 201.69 vs 200.57 FPS with identical
5.753 ms input. Keep recovery experimental. Sparse hitch records now
separate time to limiter release from the remainder of the interval.

|Band|Pixels|Mode|Set|Variant|N|Intervals|MHz|Render FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|GPU W|mJ/frame|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|all|A|2|7998|—|246.233|201.468|4.375|6.141|7.505|5.757|6.688|72.181|—|—|
|cold|2560x1440|w|all|B|2|7998|—|246.021|201.031|4.375|6.102|7.694|5.755|6.717|72.467|—|—|
|cold|2560x1440|w|band|A|29|7335|1262|246.057|200.916|4.383|6.195|7.505|5.771|6.714|71.927|17.677|71.846|
|cold|2560x1440|w|band|B|28|7093|1268|246.156|200.571|4.366|6.116|7.535|5.753|6.723|72.417|18.206|73.956|
|cold|2560x1440|w|pair|A|28|7087|1259|246.217|201.687|4.373|6.141|7.505|5.753|6.682|72.519|17.622|71.585|
|cold|2560x1440|w|pair|B|28|7093|1268|246.156|200.571|4.366|6.116|7.535|5.753|6.723|72.417|18.206|73.956|
|cold|2560x1440|f|all|A|2|7998|—|120.061|119.955|8.536|8.778|12.01|23.99|23.991|0.0|—|—|
|cold|2560x1440|f|all|B|2|7998|—|120.045|119.955|8.528|8.802|11.823|24.003|24.004|0.0|—|—|
|cold|2560x1440|f|band|A|64|7888|1484|120.061|119.954|8.535|8.778|12.01|23.99|23.99|0.0|0.875|7.286|
|cold|2560x1440|f|band|B|63|7763|1505|120.03|119.954|8.529|8.794|11.798|24.004|24.005|0.0|0.787|6.556|
|cold|2560x1440|f|pair|A|62|7642|1507|120.063|119.953|8.535|8.778|12.01|23.99|23.991|0.0|0.833|6.939|
|cold|2560x1440|f|pair|B|62|7640|1505|120.03|119.953|8.527|8.794|11.798|24.004|24.006|0.0|0.785|6.541|
|cold|3600x2260|w|all|A|2|7998|—|197.376|182.529|6.294|6.94|7.812|9.622|10.115|0.0|—|—|
|cold|3600x2260|w|all|B|2|7998|—|197.848|181.748|6.368|7.031|9.149|9.468|9.951|0.0|—|—|
|cold|3600x2260|w|band|A|7|1462|1507|202.828|190.904|6.084|6.612|7.503|8.945|9.189|0.0|55.908|275.645|
|cold|3600x2260|w|band|B|10|2078|1503|202.294|189.913|6.195|6.717|7.248|8.932|9.184|0.0|50.562|250.024|
|cold|3600x2260|w|pair|A|7|1462|1507|202.828|190.904|6.084|6.612|7.503|8.945|9.189|0.0|55.908|275.645|
|cold|3600x2260|w|pair|B|7|1446|1484|201.277|189.096|6.223|6.722|7.267|8.991|9.237|0.0|46.573|231.484|
|cold|3600x2260|f|all|A|2|7998|—|120.052|119.97|8.504|8.664|12.058|23.914|23.915|0.0|—|—|
|cold|3600x2260|f|all|B|2|7998|—|120.031|119.955|8.506|8.659|12.156|23.92|23.921|0.0|—|—|
|cold|3600x2260|f|band|A|46|5671|1532|120.042|119.958|8.506|8.664|12.058|23.914|23.914|0.0|0.679|5.659|
|cold|3600x2260|f|band|B|41|5050|1532|120.024|119.929|8.505|8.676|12.157|23.926|23.928|0.0|0.661|5.512|
|cold|3600x2260|f|pair|A|41|5056|1532|120.048|119.953|8.507|8.666|12.058|23.917|23.917|0.0|0.643|5.357|
|cold|3600x2260|f|pair|B|41|5050|1532|120.024|119.929|8.505|8.676|12.157|23.926|23.928|0.0|0.661|5.512|
|hot|2560x1440|w|all|A|2|7998|—|216.327|182.407|6.923|7.986|9.293|7.708|8.484|32.444|—|—|
|hot|2560x1440|w|all|B|2|7998|—|237.217|197.355|5.463|6.602|7.9|6.645|7.551|41.926|—|—|
|hot|2560x1440|w|band|A|19|3729|537|191.075|165.046|7.455|8.373|9.465|9.437|10.12|0.031|9.896|51.783|
|hot|2560x1440|w|band|B|30|7308|896|236.825|196.848|5.48|6.617|7.883|6.672|7.584|40.698|14.687|62.015|
|hot|2560x1440|w|pair|A|4|870|621|212.012|177.822|6.407|7.177|10.232|8.369|9.275|0.0|11.214|52.917|
|hot|2560x1440|w|pair|B|4|875|626|213.306|183.121|6.525|7.258|8.185|8.24|9.017|0.933|11.492|53.939|
|hot|2560x1440|f|all|A|2|7998|—|120.016|119.955|8.534|8.763|12.057|24.003|24.005|0.0|—|—|
|hot|2560x1440|f|all|B|2|7998|—|120.016|119.955|8.539|8.802|11.97|23.999|24.001|0.0|—|—|
|hot|2560x1440|f|band|A|64|7894|1494|120.015|119.954|8.534|8.765|12.057|24.003|24.005|0.0|0.954|7.949|
|hot|2560x1440|f|band|B|64|7893|1509|120.015|119.954|8.538|8.802|11.97|23.998|24.0|0.0|0.954|7.946|
|hot|2560x1440|f|pair|A|63|7771|1505|120.015|119.954|8.533|8.762|12.057|24.003|24.005|0.0|0.937|7.805|
|hot|2560x1440|f|pair|B|63|7769|1509|120.015|119.954|8.538|8.808|11.97|23.999|24.001|0.0|0.953|7.94|
|hot|3600x2260|w|all|A|2|7998|—|130.736|123.409|11.34|12.108|12.346|15.084|15.102|0.0|—|—|
|hot|3600x2260|w|all|B|2|7998|—|75.716|75.438|18.356|20.391|22.391|39.456|39.443|0.0|—|—|
|hot|3600x2260|w|band|A|57|7626|832|130.145|122.771|11.389|12.111|12.346|15.173|15.191|0.0|22.324|171.536|
|hot|3600x2260|w|band|B|101|7861|440|75.675|75.414|18.366|20.408|22.391|39.509|39.497|0.0|8.282|109.469|
|hot|3600x2260|w|pair|A|10|943|528|91.737|90.781|12.143|12.296|14.777|21.811|21.961|0.0|10.477|114.189|
|hot|3600x2260|w|pair|B|10|915|515|88.841|88.378|12.28|13.788|17.026|23.616|23.691|0.0|9.024|101.52|
|hot|3600x2260|f|all|A|2|7998|—|117.836|117.79|8.705|12.148|37.446|22.758|22.76|0.0|—|—|
|hot|3600x2260|f|all|B|2|7998|—|110.143|110.07|12.124|25.054|41.716|23.743|23.75|0.0|—|—|
|hot|3600x2260|f|band|A|65|7870|1120|117.845|117.799|8.701|12.145|37.446|22.803|22.805|0.0|5.914|50.184|
|hot|3600x2260|f|band|B|69|7808|848|110.11|110.042|12.12|25.066|41.716|23.785|23.792|0.0|7.973|72.412|
|hot|3600x2260|f|pair|A|40|4791|968|116.585|116.64|8.878|12.537|37.559|22.614|22.615|0.0|7.462|64.021|
|hot|3600x2260|f|pair|B|40|4731|961|114.964|114.643|9.67|16.64|37.812|23.03|23.038|0.0|7.456|64.776|

### T170 fullscreen policy

ABBA at 97f6545ab plus local work. Both variants use stock shaders and
normal admission. B sets SDL_VIDEO_MAC_FULLSCREEN_SPACES=0 before video
initialization on interactive unsynced Metal fullscreen launches unless
already specified. Set it to 1 in the environment to restore native Spaces.
The hint had no effect when applied only at window creation. Windowed
A and B are controls with identical policy. Their spread is run variance.

Cold fullscreen 1440 intervals over 8 ms fell from 7,927 to 5 out of
7,998. Hot counts fell from 7,874 to 27. The hot B tail still exceeds
8 ms. The eight longest hot B intervals averaged 8.56 ms to limiter
release including pacing and waits. Do not add that to overlapping GPU time.
Static RGB comparisons were exact at 1440. Larger window and fullscreen
PSNR were 96.76 and 99.24 dB respectively. SSIM rounded to 1.000000
in all four views. This check does not cover motion.

|Band|Pixels|Mode|Set|Variant|N|Intervals|MHz|Render FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|GPU W|mJ/frame|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|all|A|2|7998|—|244.099|185.574|4.54|6.227|7.949|7.022|8.744|60.977|—|—|
|cold|2560x1440|w|all|B|2|7998|—|246.65|203.109|4.327|5.997|7.306|5.738|6.637|71.671|—|—|
|cold|2560x1440|w|band|A|30|7518|1272|243.975|184.688|4.543|6.227|7.949|7.112|8.878|60.183|17.94|73.531|
|cold|2560x1440|w|band|B|29|7348|1247|246.694|203.366|4.324|5.997|7.306|5.733|6.622|71.678|17.724|71.844|
|cold|2560x1440|w|pair|A|27|6769|1262|244.061|185.738|4.546|6.241|7.949|7.033|8.744|60.345|17.794|72.896|
|cold|2560x1440|w|pair|B|27|6845|1244|246.815|203.335|4.326|5.902|7.131|5.723|6.616|71.874|17.639|71.457|
|cold|2560x1440|f|all|A|2|7998|—|120.017|119.97|8.531|8.731|12.05|24.006|24.007|0.0|—|—|
|cold|2560x1440|f|all|B|2|7998|—|249.018|235.877|4.127|4.894|6.672|4.266|4.506|95.157|—|—|
|cold|2560x1440|f|band|A|64|7891|1505|120.014|119.97|8.53|8.731|12.011|24.007|24.008|0.0|0.801|6.677|
|cold|2560x1440|f|band|B|28|7163|1162|248.98|236.144|4.127|4.921|6.571|4.259|4.496|95.245|6.263|25.153|
|cold|3600x2260|w|all|A|2|7998|—|196.148|180.954|6.418|7.125|9.997|9.591|10.073|0.0|—|—|
|cold|3600x2260|w|all|B|2|7998|—|194.307|179.426|6.474|7.154|9.661|9.576|9.976|0.0|—|—|
|cold|3600x2260|w|band|A|10|2077|1507|202.129|190.332|6.225|6.679|7.587|8.945|9.194|0.0|55.534|274.703|
|cold|3600x2260|w|band|B|4|819|1458|198.581|187.293|6.393|7.01|12.059|9.116|9.356|0.0|49.939|251.393|
|cold|3600x2260|w|pair|A|4|822|1468|200.001|187.584|6.31|6.687|7.587|9.097|9.358|0.0|51.312|256.769|
|cold|3600x2260|w|pair|B|4|819|1458|198.581|187.293|6.393|7.01|12.059|9.116|9.356|0.0|49.939|251.393|
|cold|3600x2260|f|all|A|2|7998|—|120.036|119.94|8.524|8.692|12.076|23.905|23.906|0.0|—|—|
|cold|3600x2260|f|all|B|2|7998|—|242.077|224.625|5.683|7.402|9.54|6.738|7.019|18.467|—|—|
|cold|3600x2260|f|band|A|35|4314|1532|120.067|119.889|8.527|8.712|12.072|23.911|23.913|0.0|0.697|5.803|
|cold|3600x2260|f|band|B|11|2786|1538|246.16|228.135|5.5|6.242|8.379|6.293|6.581|34.779|53.424|217.055|
|cold|3600x2260|f|pair|A|9|1111|1531|119.985|120.0|8.498|8.677|12.229|23.933|23.933|0.0|0.799|6.652|
|cold|3600x2260|f|pair|B|9|2283|1560|246.667|228.651|5.478|5.967|8.032|6.238|6.523|38.026|55.283|224.142|
|hot|2560x1440|w|all|A|2|7998|—|211.802|180.19|6.808|8.081|9.625|8.171|8.914|16.909|—|—|
|hot|2560x1440|w|all|B|2|7998|—|200.732|173.876|7.032|8.162|9.484|8.957|9.631|1.544|—|—|
|hot|2560x1440|w|band|A|35|7613|712|211.754|179.952|6.794|8.081|9.625|8.192|8.943|15.768|12.672|59.837|
|hot|2560x1440|w|band|B|36|7417|570|200.6|173.656|7.023|8.14|9.482|8.99|9.669|0.156|10.523|52.467|
|hot|2560x1440|w|pair|A|23|4787|584|202.756|174.412|6.929|8.057|9.123|8.908|9.63|0.316|10.131|49.979|
|hot|2560x1440|w|pair|B|23|4797|578|202.9|175.075|6.899|7.909|9.044|8.865|9.58|0.169|10.657|52.528|
|hot|2560x1440|f|all|A|2|7998|—|120.016|119.94|8.548|8.938|12.101|23.98|23.981|0.0|—|—|
|hot|2560x1440|f|all|B|2|7998|—|244.954|232.73|4.267|6.985|10.645|4.591|4.831|89.789|—|—|
|hot|2560x1440|f|band|A|64|7890|1506|120.015|119.939|8.549|8.94|12.101|23.98|23.981|0.0|1.038|8.65|
|hot|2560x1440|f|band|B|29|7291|1117|244.599|232.352|4.338|7.13|10.003|4.625|4.867|89.168|5.986|24.473|
|hot|2560x1440|f|pair|A|1|121|1467|119.002|119.016|8.663|21.092|24.527|24.003|24.003|0.0|1.089|9.195|
|hot|2560x1440|f|pair|B|1|248|1442|242.973|227.764|4.266|8.683|12.191|4.651|4.984|89.451|5.36|22.168|
|hot|3600x2260|w|all|A|2|7998|—|125.28|120.421|11.995|12.209|14.911|15.817|15.829|0.0|—|—|
|hot|3600x2260|w|all|B|2|7998|—|77.704|77.563|18.138|20.953|22.772|36.962|36.959|0.0|—|—|
|hot|3600x2260|w|band|A|60|7647|791|123.99|119.209|12.002|12.211|14.911|16.01|16.021|0.0|20.452|164.953|
|hot|3600x2260|w|band|B|98|7812|450|77.534|77.391|18.167|20.986|22.772|37.157|37.154|0.0|8.476|109.348|
|hot|3600x2260|w|pair|A|35|3328|530|92.538|92.433|12.122|12.549|16.252|21.574|21.59|0.0|10.485|113.313|
|hot|3600x2260|w|pair|B|35|3248|521|90.507|90.275|12.251|14.643|16.705|22.938|22.971|0.0|10.172|112.521|
|hot|3600x2260|f|all|A|2|7998|—|113.288|113.244|9.79|25.108|41.819|25.06|25.06|0.0|—|—|
|hot|3600x2260|f|all|B|2|7998|—|131.374|130.67|9.557|10.827|12.214|14.696|14.721|0.0|—|—|
|hot|3600x2260|f|band|A|66|7667|1250|113.014|112.969|9.906|25.168|41.819|25.111|25.111|0.0|3.713|32.857|
|hot|3600x2260|f|band|B|58|7839|617|131.668|130.949|9.511|10.65|12.214|14.662|14.687|0.0|11.93|90.611|
|hot|3600x2260|f|pair|A|11|1198|652|105.469|104.099|12.492|37.567|41.821|23.643|23.643|0.0|10.254|96.776|
|hot|3600x2260|f|pair|B|11|1528|642|135.702|134.345|9.463|10.827|12.205|14.179|14.225|0.0|12.548|92.632|

### Delivery diagnostics

Counts span both full legs per variant. Busy (at least 90%) and other
sensor bins show sample count / MHz / W. Hot 3600 fullscreen B spent
10.776 ms on GPU and 0.701 ms from GPU end to presentation. The busy
bin averaged 617 MHz compared with 1538 MHz cold. This exceeds the
4 ms frame budget before presentation. Frequency and throughput covary,
but the observations alone cannot establish thermal throttling. In cold
1440 windowed B, 1,413 zero-time callbacks remain despite no missing
drawable. Changing the polling budget did not reliably close this gap.

|Band|Pixels|Mode|Variant|No drawable|Missing|Zero|Duplicate|Unique|Timed|GPU ms|After GPU ms|Busy|Other|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|0|0|1919|0|6081|6081|1.859|3.784|—|30/1272/17.94|
|cold|2560x1440|w|B|0|0|1413|0|6587|6587|1.886|2.493|—|29/1247/17.73|
|cold|2560x1440|f|A|3|0|0|0|7997|7997|6.36|15.941|—|64/1505/0.8|
|cold|2560x1440|f|B|1|0|421|0|7578|7578|1.946|0.943|—|28/1162/6.26|
|cold|3600x2260|w|A|1|0|619|0|7380|7380|4.552|3.07|10/1507/55.53|—|
|cold|3600x2260|w|B|0|0|612|0|7388|7388|4.675|2.937|4/1458/49.94|—|
|cold|3600x2260|f|A|6|0|0|0|7994|7994|5.696|15.791|—|35/1532/0.7|
|cold|3600x2260|f|B|0|0|576|0|7424|7424|4.054|0.744|11/1538/53.43|—|
|hot|2560x1440|w|A|0|0|1193|0|6807|6807|3.523|2.632|26/582/10.61|9/1086/18.6|
|hot|2560x1440|w|B|0|0|1070|0|6930|6930|4.118|2.624|36/570/10.52|—|
|hot|2560x1440|f|A|5|0|0|0|7995|7995|6.299|15.932|—|64/1506/1.04|
|hot|2560x1440|f|B|2|0|398|0|7600|7600|2.13|0.968|1/527/9.14|28/1138/5.87|
|hot|3600x2260|w|A|0|0|310|0|7690|7690|8.609|3.749|60/791/20.46|—|
|hot|3600x2260|w|B|0|0|12|3|7985|7985|16.393|5.063|43/512/10.0|55/401/7.29|
|hot|3600x2260|f|A|3|0|0|0|7997|7997|6.497|14.385|3/590/10.19|63/1281/3.4|
|hot|3600x2260|f|B|2|0|40|0|7958|7958|10.776|0.701|58/617/11.93|—|

### Default drawable smoke test

One additional 4,000-frame leg each at 2560x1440 fullscreen with
WIRED_METAL_ASYNC_DRAWABLE=0. No frequency matching or thermal gating.
A to B went from 119.82 to 249.82 render FPS, 119.79 to 236.58 present
FPS, 9.019/9.363/22.426 to 4.138/4.384/8.074 ms P95/P99/P99.9,
31.96 to 4.43 ms shown input and 31.96 to 4.68 ms next shown.

## T180 Direct drawable ABBA

Retain A. The strongest A case was hot fullscreen 1440p at 249.86 render
FPS, 236.21 present FPS and 4.32 ms shown input in matched intervals.
Even the matched cold fullscreen 3600x2260 A case missed 6 ms. B reduced
windowed latency in all matched groups, with a cold 1440p render loss of
6.16 FPS. Fullscreen tails regressed in all four matched groups. No new
timing policy or shader is enabled in production.

At 0af7cd7ad with local changes, both builds used the T170 desktop
fullscreen fix and direct drawable mode (WIRED_METAL_ASYNC_DRAWABLE=0).
The harness constrained both variants to the same target drawable extents.
T170 scene, synthetic input, thermal and frequency gates apply. Each of
the eight cells ran A B B A, 4,000 focused frames per leg. Within each
resolution the sequence was wA fA fB wB wB fB fA wA. Cold ran small
then large, hot ran large then small. These are short runs, not endurance
tests. Keep full legs separate from the paired portions. Clock matching
can select a small fraction of a leg and 7–8 cold high-resolution pairs
give particularly sparse tail estimates.

A uses normal production policy. B enables WIRED_METAL_DIRECT_PACING_PROBE
in ral_metal_present.mm to check for at least two unshown requests while
the most recent direct command is still executing. It also enables
WIRED_METAL_RECOVERY_PROBE in cl_main.c for bounded transient admission.
Generate B's temporal_resolve_comp_spv.msl via tests/metal_tile_probe.py
with the portable MSL file as input. Compile its stdout through the same
Metal and embed_binary steps in a private directory and point only B's
ral_metal_taa.mm at that header. This stores the 100 RGBA16Float taps
in 800 instead of 1600 bytes of threadgroup memory. Tap arithmetic and
depth remain float. Main results measure these changes together.

### FPS and latency

All includes complete legs. Band includes thermally eligible intervals.
Pair matches band intervals within 3% estimated GPU MHz without reuse.
N counts legs for all and sensor windows otherwise. Frame percentiles,
shown input and next shown input are in ms. Next includes superseded
samples. Neither measures physical input-to-photon delay. GPU W is
device-wide. Presentation rates count distinct reported timestamps.

|Band|Pixels|Mode|Set|Variant|N|Intervals|MHz|Render FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|GPU W|mJ/frame|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|all|A|2|7998|—|245.373|245.424|6.111|8.659|10.837|8.015|8.015|36.425|—|—|
|cold|2560x1440|w|all|B|2|7998|—|237.727|237.772|6.38|9.01|11.393|7.894|7.894|38.837|—|—|
|cold|2560x1440|w|band|A|27|6802|1334|245.38|245.409|6.124|8.677|10.962|7.975|7.975|36.857|21.632|88.153|
|cold|2560x1440|w|band|B|30|7315|1231|237.317|237.338|6.409|9.04|11.364|7.95|7.95|37.867|18.82|79.307|
|cold|2560x1440|w|pair|A|12|3017|1282|244.617|244.76|6.112|8.531|10.776|7.956|7.956|38.648|18.819|76.902|
|cold|2560x1440|w|pair|B|12|2938|1255|238.456|238.308|6.336|9.088|11.393|7.831|7.831|40.129|19.608|82.183|
|cold|2560x1440|f|all|A|2|7998|—|249.62|237.465|4.126|4.355|8.271|4.423|4.664|94.494|—|—|
|cold|2560x1440|f|all|B|2|7998|—|247.996|234.497|4.145|4.58|8.154|4.371|4.642|93.865|—|—|
|cold|2560x1440|f|band|A|28|7172|1102|249.581|237.68|4.128|4.38|8.271|4.43|4.668|94.422|7.401|29.655|
|cold|2560x1440|f|band|B|29|7429|1149|247.853|234.342|4.145|4.572|8.154|4.368|4.638|94.021|6.474|26.119|
|cold|2560x1440|f|pair|A|19|4873|1137|249.688|237.481|4.127|4.424|7.92|4.387|4.636|94.067|6.62|26.511|
|cold|2560x1440|f|pair|B|19|4862|1127|246.747|232.628|4.154|4.643|13.165|4.425|4.714|93.847|6.48|26.259|
|cold|3600x2260|w|all|A|2|7998|—|191.584|191.571|7.703|10.391|11.903|12.961|12.961|0.0|—|—|
|cold|3600x2260|w|all|B|2|7998|—|192.299|192.276|7.057|8.514|11.718|9.876|9.876|0.0|—|—|
|cold|3600x2260|w|band|A|9|1817|1484|196.412|196.447|7.203|8.784|11.083|12.628|12.628|0.0|61.675|314.132|
|cold|3600x2260|w|band|B|8|1625|1509|198.106|198.091|6.747|8.221|9.096|9.554|9.554|0.0|63.355|319.698|
|cold|3600x2260|w|pair|A|7|1422|1500|197.563|197.625|7.202|9.064|11.083|12.572|12.572|0.0|65.344|330.899|
|cold|3600x2260|w|pair|B|7|1419|1502|197.677|197.656|6.747|8.221|9.096|9.571|9.571|0.0|72.215|365.339|
|cold|3600x2260|f|all|A|2|7998|—|248.179|233.063|4.585|6.181|9.449|7.087|7.316|11.272|—|—|
|cold|3600x2260|f|all|B|2|7998|—|246.088|229.077|5.532|6.377|8.772|6.485|6.752|24.319|—|—|
|cold|3600x2260|f|band|A|10|2568|1500|249.802|231.351|5.615|6.222|6.396|6.733|7.02|20.807|51.332|205.436|
|cold|3600x2260|f|band|B|15|3824|1535|247.643|230.422|5.476|5.923|7.682|6.31|6.575|31.535|52.179|210.708|
|cold|3600x2260|f|pair|A|8|2054|1522|249.825|232.123|4.832|6.179|6.378|6.537|6.812|24.948|52.979|212.038|
|cold|3600x2260|f|pair|B|8|2037|1507|247.634|230.393|5.463|6.067|7.345|6.368|6.63|28.391|50.347|203.402|
|hot|2560x1440|w|all|A|2|7998|—|190.789|190.746|9.284|12.449|20.665|12.646|12.646|2.163|—|—|
|hot|2560x1440|w|all|B|2|7998|—|208.353|208.33|7.651|9.151|12.276|9.283|9.283|6.838|—|—|
|hot|2560x1440|w|band|A|38|7462|590|190.908|191.056|9.162|11.79|16.972|12.652|12.652|1.193|11.356|59.499|
|hot|2560x1440|w|band|B|35|7435|677|206.634|206.63|7.71|9.226|12.276|9.369|9.369|5.205|11.94|57.78|
|hot|2560x1440|w|pair|A|18|3569|578|192.462|192.458|8.909|11.618|13.551|12.613|12.613|0.0|11.34|58.917|
|hot|2560x1440|w|pair|B|18|3601|589|194.835|194.828|8.074|9.815|12.618|9.94|9.94|0.222|10.903|55.961|
|hot|2560x1440|f|all|A|2|7998|—|249.763|236.247|4.124|4.511|8.016|4.322|4.584|94.053|—|—|
|hot|2560x1440|f|all|B|2|7998|—|246.12|232.919|4.42|6.089|8.755|4.684|4.938|87.095|—|—|
|hot|2560x1440|f|band|A|28|7193|1160|249.735|236.195|4.124|4.52|8.016|4.33|4.594|93.826|6.647|26.62|
|hot|2560x1440|f|band|B|29|7331|1054|245.779|232.694|4.512|6.113|8.755|4.717|4.97|86.443|6.434|26.178|
|hot|2560x1440|f|pair|A|24|6168|1143|249.863|236.21|4.106|4.492|6.566|4.321|4.583|94.016|6.463|25.874|
|hot|2560x1440|f|pair|B|24|6163|1145|249.626|236.21|4.135|4.417|7.067|4.317|4.582|93.844|5.962|23.884|
|hot|3600x2260|w|all|A|2|7998|—|124.741|124.724|12.831|14.734|16.429|19.808|19.808|0.0|—|—|
|hot|3600x2260|w|all|B|2|7998|—|74.089|74.089|17.132|19.002|20.558|36.11|36.11|0.0|—|—|
|hot|3600x2260|w|band|A|60|7628|806|123.705|123.701|12.886|14.791|16.429|19.985|19.985|0.0|21.152|170.997|
|hot|3600x2260|w|band|B|103|7848|441|74.087|74.09|17.09|18.951|20.542|36.141|36.141|0.0|8.233|111.136|
|hot|3600x2260|w|pair|A|17|1504|507|85.953|85.897|14.572|15.942|16.849|29.525|29.525|0.0|9.967|115.735|
|hot|3600x2260|w|pair|B|17|1461|494|83.777|83.766|13.993|14.986|16.325|28.455|28.455|0.0|9.431|112.706|
|hot|3600x2260|f|all|A|2|7998|—|161.521|159.77|9.097|9.84|11.053|12.892|12.937|0.0|—|—|
|hot|3600x2260|f|all|B|2|7998|—|137.28|136.366|9.574|10.544|12.486|14.034|14.053|0.0|—|—|
|hot|3600x2260|f|band|A|46|7636|819|161.403|159.726|9.128|9.882|11.053|12.905|12.952|0.0|19.875|123.137|
|hot|3600x2260|f|band|B|55|7706|644|136.495|135.635|9.583|10.542|12.486|14.12|14.138|0.0|12.513|91.692|
|hot|3600x2260|f|pair|A|32|4230|606|128.513|127.78|9.364|10.284|11.238|16.069|16.135|0.0|11.448|89.069|
|hot|3600x2260|f|pair|B|32|4219|597|128.397|128.218|9.582|10.365|12.82|15.068|15.077|0.0|11.177|87.071|

### Delivery

All 32,000 windowed submissions returned distinct display times in direct
mode. Late delivery still matters. The fullscreen 1440p A hot runs had
409 zero timestamps and 24 duplicates, leaving 7,567 distinct times.
These are whole-leg counts and durations. Busy and other bins show sensor
count / MHz / W as in T170. Hot 3600 windowed A and B averaged very
different clocks. Whole-leg FPS dropped from 124.74 to 74.09. Matched
intervals averaged 507 and 494 MHz and yielded 85.95 and 83.78 FPS.
Do not assign the entire raw loss to the candidate.

|Band|Pixels|Mode|Variant|No drawable|Missing|Zero|Duplicate|Unique|Timed|GPU ms|After GPU ms|Busy|Other|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|0|0|0|0|8000|8000|1.362|4.213|—|27/1334/21.63|
|cold|2560x1440|w|B|0|0|0|0|8000|8000|1.482|4.239|—|30/1231/18.82|
|cold|2560x1440|f|A|0|0|357|33|7610|7610|2.051|0.964|—|28/1102/7.4|
|cold|2560x1440|f|B|0|0|404|33|7563|7563|1.95|0.993|—|29/1149/6.46|
|cold|3600x2260|w|A|0|0|0|0|8000|8000|6.236|2.817|9/1484/61.67|—|
|cold|3600x2260|w|B|0|0|0|0|8000|8000|4.72|3.001|8/1509/63.33|—|
|cold|3600x2260|f|A|0|0|261|225|7514|7514|4.276|0.72|10/1500/51.33|—|
|cold|3600x2260|f|B|0|0|305|248|7447|7447|3.964|0.726|15/1535/52.18|—|
|hot|2560x1440|w|A|0|0|0|0|8000|8000|4.79|3.035|34/572/11.26|4/743/12.15|
|hot|2560x1440|w|B|0|0|0|0|8000|8000|3.078|3.679|28/635/11.47|7/845/13.8|
|hot|2560x1440|f|A|0|0|409|24|7567|7567|1.949|0.976|—|28/1160/6.64|
|hot|2560x1440|f|B|0|0|369|60|7571|7571|2.287|0.958|2/527/8.83|27/1093/6.26|
|hot|3600x2260|w|A|0|0|0|0|8000|8000|9.958|3.559|60/806/21.14|—|
|hot|3600x2260|w|B|0|0|0|0|8000|8000|17.107|5.147|21/442/8.45|82/441/8.18|
|hot|3600x2260|f|A|0|0|61|24|7915|7915|8.659|0.682|46/819/19.88|—|
|hot|3600x2260|f|B|0|0|22|30|7948|7948|10.32|0.699|55/644/12.51|—|

### Long frames and load sensitivity

N, FPS and input below additionally restrict matched intervals to CPU
load differences up to ten percentage points. The remaining columns
include both entire legs (7,998 intervals) with no outlier removal.
Durations describe the single longest interval per row, in ms.

Cold fullscreen 1440 B leg two, interval 466, took 208.926 ms. Command
was ready at 4.183 ms and rendering started at 203.358 ms. Acquire took
0.056 ms. CPU scheduling, trace I/O and client work are not separated
within that 199.175 ms span. The available markers cannot identify its
cause. A render limiter change alone cannot account for this span.
The CPU-load sensitivity subset excludes the spike, which remains in
both the full and clock-paired results. Windowed A's worst hot 1440
interval spent 23.184 ms acquiring a drawable.

|Band|Pixels|Mode|Variant|N|FPS|Input|Over 8 ms|Max|Limiter to release|Command to render|Render to acquire|Acquire|
|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|12|244.617|7.956|139|12.446|1.828|0.01|1.342|9.027|
|cold|2560x1440|w|B|12|238.456|7.831|171|12.159|2.101|0.007|1.134|8.795|
|cold|2560x1440|f|A|14|249.577|4.403|9|14.925|2.496|0.009|1.03|11.155|
|cold|2560x1440|f|B|14|249.466|4.343|8|208.926|4.114|199.175|4.693|0.056|
|cold|3600x2260|w|A|7|197.563|12.572|321|16.718|3.586|0.012|0.991|11.875|
|cold|3600x2260|w|B|7|197.677|9.571|176|16.949|4.597|0.009|1.062|11.027|
|cold|3600x2260|f|A|7|249.814|6.564|11|11.057|0.239|0.01|1.06|9.499|
|cold|3600x2260|f|B|7|247.556|6.379|14|12.061|5.57|0.007|0.94|5.205|
|hot|2560x1440|w|A|18|192.462|12.613|741|24.484|0.008|0.009|1.089|23.184|
|hot|2560x1440|w|B|18|194.835|9.94|263|13.904|0.424|0.007|1.229|12.093|
|hot|2560x1440|f|A|24|249.863|4.321|8|17.281|0.005|4.351|0.859|0.003|
|hot|2560x1440|f|B|24|249.626|4.317|12|17.004|11.034|0.009|1.128|4.698|
|hot|3600x2260|w|A|17|85.953|29.525|4092|18.975|0.005|0.009|1.091|17.749|
|hot|3600x2260|w|B|17|83.777|28.455|7991|22.391|1.094|0.008|0.921|20.196|
|hot|3600x2260|f|A|32|128.513|16.069|1474|15.457|6.706|4.788|1.001|0.01|
|hot|3600x2260|f|B|32|128.397|15.068|2019|15.819|11.015|0.009|0.984|3.684|

### Separate T182 counter ABBA

Four additional 4,000-frame hot 3600x2260 windowed runs enabled
WIRED_METAL_PASS_PROBE in both Metal translation units. Both arms used
B admission and only Q packed the color tile. 71 matched windows per
arm averaged 604.77 MHz (P) and 607.38 MHz (Q). Median resolve fell by
0.044 ms, while the unchanged world span fell by 0.053 ms. Evidence for
a repeatable improvement is weak. Spans may overlap. Do not add medians
or treat the shadow gap as shader execution.

|Stage|P samples|P median ms|P P95 ms|Q samples|Q median ms|Q P95 ms|
|---|---|---|---|---|---|---|
|world|437|3.26063|4.49117|442|3.20788|4.46821|
|motion|436|0.41054|0.65367|442|0.41217|0.59521|
|resolve|436|2.73571|3.62071|442|2.69144|3.5215|
|shadow|5230|0.0615|0.38917|5272|0.09746|0.39004|
|shadow_vertex|5230|0.01346|0.4445|5272|0.01308|0.03533|
|shadow_gap|5230|4.07715|6.20458|5272|4.39777|6.26337|

### Image check

Fixed-camera RGB SSIM rounded to 1.000000 in all four comparisons.
1440p fullscreen matched exactly. Windowed 1440p PSNR was 101.67 dB.
Both larger views measured 99.68 dB. Static comparisons cannot establish
temporal stability during motion.

## T190 Metal input stalls and window admission

Adopt C for direct, unsynced two-drawable windows. Keep A for fullscreen
and retain production shaders. On matched windows C reduced mean shown
input and P99.9 in all four cells. Cold 1440p cost 3.02 FPS and P95 rose
0.204 ms. Hot 3600x2260 saved 4.17 ms of latency but still averaged
17.11 ms. Only 1440p fullscreen approached both 250 render FPS and less
than 6 ms. This is a synthetic input-to-presentation proxy, not a physical
mouse-to-photon observation.

The T190 matrix used 0af7cd7ad with local changes. f7b094e6f arrived
during testing and changed Windows Vulkan input wake. The final build
includes it. Same T180 arena1 settings, direct drawable mode, constrained
pixel extents, foreground checks and 250 FPS cap. Main ABBA ran cold
then hot with window/fullscreen interleaved, 32 legs. The separate
window-only A C C A experiment ran hot then cold, 16 legs. T192 counters
used another four legs. Each accepted leg has 4,000 focused frames.
Cold admission required nominal thermal state at or below 60 °C, hot
required at least 68 °C or elevated thermal state. Pair uses complete
same-band sensor intervals (cold up to 65 °C), matched within 3% GPU
MHz without reuse. All includes temperature transitions. N is the number
of paired intervals or complete legs. Times are ms. Input uses unique
drawable timestamps. Next includes superseded input samples. Present
counts distinct reported presentation times. Rates can differ from
panel refresh. GPU power is device-wide.

### Window-only follow-up with stock shaders

A uses the original admission policy. C checks for two to eight unshown
requests with a fresh request-to-display delay of at least 6000 us.
It defers sampling only while the newest Metal command is unfinished.
The normal bounded slot poll remains in charge. No additional wait on a
display callback. Synchronized presentation, asynchronous acquisition and
three-drawable fullscreen bypass this rule. This is the selected path.

|Band|Pixels|Mode|Set|Variant|N|Intervals|MHz|Render FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|GPU W|mJ/frame|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|all|A|2|7998|—|244.808|244.817|6.06|8.707|10.1|8.14|8.14|34.737|—|—|
|cold|2560x1440|w|all|C|2|7998|—|241.94|241.951|6.162|8.64|10.078|7.688|7.688|40.587|—|—|
|cold|2560x1440|w|pair|A|21|5291|1283|244.948|244.942|5.988|8.789|10.793|8.001|8.001|37.346|20.793|84.901|
|cold|2560x1440|w|pair|C|21|5227|1269|241.927|241.827|6.192|8.652|9.872|7.672|7.672|40.788|19.699|81.406|
|cold|3600x2260|w|all|A|2|7998|—|193.026|193.025|7.593|10.52|11.713|12.873|12.873|0.0|—|—|
|cold|3600x2260|w|all|C|2|7998|—|192.772|192.767|7.078|8.563|11.55|9.861|9.861|0.0|—|—|
|cold|3600x2260|w|pair|A|11|2217|1484|195.625|195.74|7.406|10.422|11.247|12.684|12.684|0.0|49.988|255.223|
|cold|3600x2260|w|pair|C|11|2215|1497|196.659|196.659|6.697|7.996|8.765|9.625|9.625|0.0|54.523|277.248|
|hot|2560x1440|w|all|A|2|7998|—|213.652|213.618|8.149|10.745|13.264|11.157|11.157|3.237|—|—|
|hot|2560x1440|w|all|C|2|7998|—|221.638|221.671|7.449|8.609|11.367|8.86|8.86|12.488|—|—|
|hot|2560x1440|w|pair|A|17|3768|695|215.926|215.622|8.262|10.456|12.401|11.118|11.118|2.787|12.576|58.313|
|hot|2560x1440|w|pair|C|17|3746|699|214.648|214.643|7.579|8.706|11.367|9.279|9.279|3.15|13.69|63.79|
|hot|3600x2260|w|all|A|2|7998|—|113.542|113.543|10.874|12.232|14.035|21.162|21.162|0.0|—|—|
|hot|3600x2260|w|all|C|2|7998|—|114.673|114.672|10.686|11.782|12.291|17.006|17.006|0.0|—|—|
|hot|3600x2260|w|pair|A|59|6838|680|112.877|112.87|10.927|12.401|14.035|21.279|21.279|0.0|13.917|123.272|
|hot|3600x2260|w|pair|C|59|6909|687|114.031|114.028|10.635|11.733|12.477|17.108|17.108|0.0|14.391|126.161|

### Main ABBA including experimental shaders

A uses stock settings. B uses the original T180 direct pressure check
restricted to two unsynced drawables, without the T180 recovery budget
or C's 6 ms gate. B also enables WIRED_METAL_POWER_PROBE when compiling
ui_solid.msl and uses metal_tile_probe.py with --interior for the temporal
resolve. The lighting experiment multiplies to the tenth power for the
classic specular lobe. The TAA experiment unrolls the tile fill and
skips clamping only for a fully interior halo. The half tile stores the
source format. All math, depth and tap counts remain unchanged in precision.
The shipping shaders do not enable these experiments.

The hot 3600 windowed subset had just eight matched windows (710 and
704 intervals). P99.9 there is the maximum. Frequency drift was severe.
Full-leg A and B delivered 129.90 and 65.14 FPS respectively. Avoid
inferring a shader regression of that magnitude from unmatched legs.

|Band|Pixels|Mode|Set|Variant|N|Intervals|MHz|Render FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|GPU W|mJ/frame|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|all|A|2|7998|—|245.95|245.942|6.091|8.652|10.11|8.008|8.008|35.45|—|—|
|cold|2560x1440|w|all|B|2|7998|—|239.099|239.13|6.216|8.632|11.322|7.732|7.732|41.688|—|—|
|cold|2560x1440|w|pair|A|13|3287|1276|246.382|246.61|5.923|8.845|11.339|7.803|7.803|39.033|15.611|63.388|
|cold|2560x1440|w|pair|B|13|3224|1256|241.146|241.297|6.168|8.361|10.456|7.628|7.628|42.339|19.626|81.351|
|cold|2560x1440|f|all|A|2|7998|—|249.952|237.43|4.122|4.288|5.14|4.307|4.548|94.723|—|—|
|cold|2560x1440|f|all|B|2|7998|—|249.817|236.681|4.123|4.36|5.951|4.304|4.566|94.604|—|—|
|cold|2560x1440|f|pair|A|20|5139|1174|249.917|236.892|4.116|4.295|5.14|4.278|4.528|94.478|6.173|24.706|
|cold|2560x1440|f|pair|B|20|5127|1157|249.711|235.664|4.114|4.347|6.089|4.313|4.592|94.814|6.016|24.093|
|cold|3600x2260|w|all|A|2|7998|—|191.801|191.79|7.675|10.456|11.818|12.995|12.995|0.0|—|—|
|cold|3600x2260|w|all|B|2|7998|—|192.881|192.89|6.976|8.416|11.67|9.834|9.834|0.0|—|—|
|cold|3600x2260|w|pair|A|8|1631|1508|198.442|198.454|7.184|9.263|11.213|12.622|12.622|0.0|56.628|285.341|
|cold|3600x2260|w|pair|B|8|1617|1494|197.305|197.254|6.849|7.98|8.941|9.564|9.564|0.0|54.277|275.251|
|cold|3600x2260|f|all|A|2|7998|—|247.857|233.519|4.365|6.092|7.108|7.045|7.258|9.166|—|—|
|cold|3600x2260|f|all|B|2|7998|—|248.538|233.012|4.425|6.018|6.67|6.847|7.082|15.56|—|—|
|cold|3600x2260|f|pair|A|9|2315|1539|249.921|233.072|4.22|5.581|6.78|6.385|6.65|14.497|54.588|218.355|
|cold|3600x2260|f|pair|B|9|2316|1547|249.966|232.07|4.336|5.877|6.229|6.382|6.669|23.978|54.377|217.537|
|hot|2560x1440|w|all|A|2|7998|—|196.874|196.867|8.921|11.369|13.226|12.187|12.187|2.263|—|—|
|hot|2560x1440|w|all|B|2|7998|—|217.904|217.883|7.251|8.575|12.075|8.876|8.876|11.637|—|—|
|hot|2560x1440|w|pair|A|12|2579|643|209.115|208.885|8.238|10.866|12.372|11.656|11.656|0.775|12.59|60.184|
|hot|2560x1440|w|pair|B|12|2559|651|207.561|207.268|7.683|8.831|11.551|9.339|9.339|2.423|12.11|58.374|
|hot|2560x1440|f|all|A|2|7998|—|250.002|236.939|4.123|4.301|5.15|4.254|4.502|95.239|—|—|
|hot|2560x1440|f|all|B|2|7998|—|250.002|237.47|4.12|4.292|5.085|4.306|4.542|94.157|—|—|
|hot|2560x1440|f|pair|A|26|6681|1167|249.998|236.699|4.123|4.322|5.18|4.259|4.513|95.084|6.775|27.102|
|hot|2560x1440|f|pair|B|26|6678|1169|250.001|237.682|4.116|4.292|4.99|4.301|4.534|94.423|5.597|22.386|
|hot|3600x2260|w|all|A|2|7998|—|129.902|129.909|12.071|14.382|17.19|18.836|18.836|0.0|—|—|
|hot|3600x2260|w|all|B|2|7998|—|65.137|65.12|23.151|27.868|32.632|41.523|41.53|0.0|—|—|
|hot|3600x2260|w|pair|A|8|710|515|86.124|86.114|15.166|16.931|18.857|29.224|29.224|0.0|11.736|136.131|
|hot|3600x2260|w|pair|B|8|704|502|85.575|85.616|13.846|14.668|16.754|25.864|25.864|0.0|8.516|99.605|
|hot|3600x2260|f|all|A|2|7998|—|166.171|164.312|8.776|9.197|9.933|12.524|12.55|0.0|—|—|
|hot|3600x2260|f|all|B|2|7998|—|145.821|144.285|9.554|10.476|11.076|14.143|14.16|0.0|—|—|
|hot|3600x2260|f|pair|A|31|4757|737|149.443|147.796|8.9|9.31|9.901|13.88|13.905|0.0|17.146|114.757|
|hot|3600x2260|f|pair|B|31|4796|740|150.357|149.053|9.025|9.508|10.514|13.708|13.691|0.0|16.697|111.109|

### T192 hot 3600 windowed GPU counters

P and Q share B window admission. Q alone has the experimental shaders.
68 clock pairs averaged 613.03 and 618.88 MHz. World median fell 0.88%
and resolve 0.72% with 0.95% higher clocks. This does not establish a
gain at constant frequency. Stages may overlap. The shadow gap is not a
shader duration. Fixed RGB views were identical except for windowed
3600x2260 at 99.65 dB PSNR. SSIM rounded to 1.000000 in all four views.
These views do not cover temporal artifacts in motion.

|Stage|P samples|P median ms|P P95 ms|Q samples|Q median ms|Q P95 ms|
|---|---|---|---|---|---|---|
|world|424|3.18748|4.555|429|3.15929|4.35192|
|motion|424|0.41112|0.53325|429|0.41029|0.55442|
|resolve|424|2.71612|3.46042|429|2.6965|3.39875|
|shadow|5063|0.06304|0.38912|5127|0.09175|0.38842|
|shadow_vertex|5063|0.01337|0.13112|5127|0.01312|0.06475|
|shadow_gap|5063|3.99846|6.03492|5127|4.194|6.00263|

### T180 interval 466 follow-up

The original 208.926 ms frame had 199.175 ms between command ready and
render start. The synchronous input trace write was inside that span.
The new test injection calls wired_probe_input from metal_input_probe.h
after command creation with the sample timestamp, yaw and trace flag.
It buffers all 4000 inputs and emits the batch after tracing stops.
The harness grouped timestamps back into the benchmark section offline.
The reader also accepts a marked deferred dump. Other GPU callback logs
remain active. No reproduction proves the cause of the original stall.

Hitch records now split send, client game time, UI publication and screen
entry. The main thread CPU clock estimates CPU time across the full
command-to-render span. Residual time includes preemption and waiting,
without identifying a specific I/O call. Sparse records can overflow.
Additional aggregate stage costs retain maxima independently of row
retention. Two final 1440 smoke legs verified those aggregates over 3999
intervals each. Windowed maximum pre-render wall time was 0.016 ms and
fullscreen 0.010 ms. The longest main matrix frame lasted 39.529 ms,
including 38.347 ms in drawable acquisition and 0.003 ms before rendering.

Below, the first group of durations describes the longest frame in each
pair of whole legs. The second group describes the largest recorded
pre-render span, which can belong to another frame. W is the window-only
follow-up. M is the main matrix.

|Run|Band|Pixels|Mode|Variant|Over 8 ms|Max|Limiter to release|Pre-render|Acquire|Peak pre-render|CPU|Residual|Send|Game time|UI|Screen entry|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|M|cold|2560x1440|w|A|147|12.644|0.005|0.005|11.587|0.017|0.017|0.0|0.015|0.001|0.001|0.0|
|M|cold|2560x1440|w|B|122|13.816|1.778|0.001|11.031|0.01|0.008|0.002|0.006|0.001|0.002|0.001|
|M|cold|2560x1440|f|A|4|14.015|3.108|0.002|9.951|0.007|0.006|0.001|0.004|0.002|0.001|0.0|
|M|cold|2560x1440|f|B|3|24.483|2.855|0.004|20.346|0.004|0.003|0.001|0.003|0.0|0.0|0.001|
|M|cold|3600x2260|w|A|308|13.643|3.266|0.007|9.174|0.011|0.01|0.001|0.006|0.003|0.001|0.001|
|M|cold|3600x2260|w|B|158|15.435|4.344|0.004|9.689|0.013|0.011|0.002|0.009|0.002|0.001|0.001|
|M|cold|3600x2260|f|A|5|10.863|2.963|0.002|6.869|0.004|0.003|0.001|0.002|0.001|0.0|0.001|
|M|cold|3600x2260|f|B|5|16.666|0.006|0.002|15.54|0.007|0.006|0.001|0.004|0.002|0.0|0.001|
|M|hot|2560x1440|w|A|634|14.778|2.145|0.002|11.505|0.013|0.012|0.001|0.002|0.01|0.0|0.001|
|M|hot|2560x1440|w|B|156|15.287|3.732|0.002|10.279|0.01|0.008|0.002|0.009|0.0|0.001|0.0|
|M|hot|2560x1440|f|A|2|9.322|3.065|0.002|5.345|0.007|0.006|0.001|0.005|0.001|0.0|0.001|
|M|hot|2560x1440|f|B|4|9.77|2.934|0.002|5.536|0.005|0.004|0.001|0.003|0.001|0.0|0.001|
|M|hot|3600x2260|w|A|3999|20.756|6.503|0.005|13.069|0.011|0.007|0.004|0.008|0.001|0.001|0.001|
|M|hot|3600x2260|w|B|7993|39.529|0.007|0.003|38.347|0.01|0.003|0.007|0.008|0.001|0.0|0.001|
|M|hot|3600x2260|f|A|1578|12.549|10.902|0.003|0.087|0.011|0.01|0.001|0.01|0.001|0.0|0.0|
|M|hot|3600x2260|f|B|2126|13.954|6.662|0.002|6.477|0.008|0.002|0.006|0.007|0.0|0.001|0.0|
|W|cold|2560x1440|w|A|159|12.32|1.72|0.003|8.923|0.013|0.012|0.001|0.008|0.003|0.001|0.001|
|W|cold|2560x1440|w|C|130|13.105|0.005|0.002|12.058|0.01|0.009|0.001|0.006|0.003|0.001|0.0|
|W|cold|3600x2260|w|A|290|17.492|3.836|0.004|12.336|0.011|0.01|0.001|0.007|0.002|0.001|0.001|
|W|cold|3600x2260|w|C|158|14.075|6.252|0.007|6.411|0.015|0.015|0.0|0.013|0.001|0.001|0.0|
|W|hot|2560x1440|w|A|431|16.137|5.326|0.003|9.749|0.009|0.004|0.005|0.006|0.002|0.0|0.001|
|W|hot|2560x1440|w|C|185|13.317|0.547|0.001|11.711|0.009|0.009|0.0|0.007|0.001|0.0|0.001|
|W|hot|3600x2260|w|A|6118|20.56|6.278|0.007|12.998|0.008|0.005|0.003|0.005|0.002|0.001|0.0|
|W|hot|3600x2260|w|C|5861|15.513|10.918|0.004|3.32|0.009|0.002|0.007|0.007|0.001|0.0|0.001|

## T200 Metal drawable waits, world indices and TAA depth

A used f7b094e6f plus the local T190 changes. B kept draw order, packed
world indices relative to each batch when representable and read the
scene depth directly in the temporal kernels. B also tried overlapping
the next eight direct drawable acquisitions with scene encoding after
a 4 ms wait. Drop that scheduling experiment. In the hot 3600 window
the largest acquisition grew from 12.614 to 25.788 ms and matched mean
input rose by 1.034 ms. The results combine all three changes.

T190 arena1 protocol with 32 foreground legs of 4,000 frames. Run cold
then hot, interleaving window (w) and fullscreen (f) in ABBA order for
each. Cold starts at nominal state and up to 60 °C, hot at 68 °C or above
or elevated thermal state. Match same-band intervals within 3% GPU MHz
without reuse. N counts matched intervals. Short matches, particularly
the five cold high-resolution fullscreen intervals, give unstable P99.9.
Input measures synthetic sampling to distinct Metal presented timestamps.
Next includes superseded samples. Neither measures physical input latency.
Times in ms. Present FPS counts distinct timestamps, independent of panel Hz.

|Band|Pixels|Mode|Set|Variant|N|Frames|MHz|Render FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|GPU W|mJ/frame|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|pair|A|26|6454|1239|241.759|241.852|6.315|8.839|10.563|7.745|7.745|39.17|19.319|79.918|
|cold|2560x1440|w|pair|B|26|6511|1256|244.161|244.179|6.245|8.611|11.878|7.498|7.498|41.56|20.061|82.152|
|cold|2560x1440|f|pair|A|25|6414|1097|249.862|237.124|4.148|4.39|7.103|4.398|4.654|93.92|7.402|29.62|
|cold|2560x1440|f|pair|B|25|6418|1082|249.992|235.656|4.122|4.337|5.814|4.382|4.657|94.761|7.142|28.57|
|cold|3600x2260|w|pair|A|8|1612|1476|196.9|196.93|6.737|8.139|9.882|9.675|9.675|0.0|46.675|237.054|
|cold|3600x2260|w|pair|B|8|1591|1450|194.49|194.522|6.675|7.795|8.762|9.752|9.752|0.0|58.125|299.186|
|cold|3600x2260|f|pair|A|5|1277|1458|249.458|233.285|4.412|5.9|6.333|6.777|7.019|24.288|48.282|193.467|
|cold|3600x2260|f|pair|B|5|1278|1465|249.232|235.821|5.183|5.958|6.933|7.047|7.239|26.716|48.542|194.713|
|hot|2560x1440|w|pair|A|19|4486|1043|230.367|230.391|7.007|8.846|11.783|8.221|8.221|29.313|16.995|73.768|
|hot|2560x1440|w|pair|B|19|4516|1025|231.888|231.937|7.01|8.915|10.766|7.97|7.97|32.329|16.75|72.218|
|hot|2560x1440|f|pair|A|24|6150|1042|250.001|236.822|4.143|4.306|5.346|4.509|4.753|94.028|7.902|31.608|
|hot|2560x1440|f|pair|B|24|6154|1042|249.998|235.706|4.151|4.371|5.231|4.552|4.831|93.83|7.774|31.099|
|hot|3600x2260|w|pair|A|31|3114|572|98.074|98.044|12.138|13.598|19.358|20.104|20.104|0.0|11.421|116.421|
|hot|3600x2260|w|pair|B|31|3086|568|97.346|97.262|12.642|14.045|16.066|21.138|21.138|0.0|11.361|116.891|
|hot|3600x2260|f|pair|A|28|4124|687|143.795|143.449|8.584|9.029|9.801|14.432|14.454|0.0|13.763|95.697|
|hot|3600x2260|f|pair|B|28|4075|681|142.004|141.58|8.829|9.827|12.22|14.6|14.624|0.0|14.277|100.531|

### GPU counters and image checks

Separate hot 3600×2260 window ABBA at 672 versus 676 MHz across 62
matched intervals per variant. Median world time fell by 0.039 ms.
Motion and resolve medians rose slightly. Direct depth removes a full
R32Float allocation and its write (14.06 or 31.04 MiB per image).
This is a storage saving. No reduction in overdraw was demonstrated.
All four static image pairs reached SSIM 1.000000 rounded to six places.
Three matched exactly. The 3600 window pair measured PSNR 99.68 dB.

|Pass|A samples|A median|A P95|B samples|B median|B P95|
|---|---|---|---|---|---|---|
|world|429|2.851|3.83567|425|2.81171|3.71612|
|motion|429|0.37125|0.47742|425|0.37504|0.47504|
|resolve|429|2.51837|3.19425|425|2.58004|3.14358|
|shadow|5098|0.05233|0.38658|5077|0.05071|0.38654|
|shadow_vertex|5098|0.01167|0.02558|5077|0.012|0.16237|
|shadow_gap|5098|4.31035|6.08479|5077|4.27112|6.0135|

### Long frames

Whole legs include all thermal transitions. In A, hot 3600 window leg
two, interval 1459 took 128.498 ms. Acquire lasted 0.008 ms. From its
end to the engine submit marker elapsed 116.550 ms. The corresponding
200-frame window logged 144.219 ms cumulative Metal CPU submission and
3.560 ms post-acquire encoding. The engine marker includes Metal calls
and probe overhead. Attribution to the driver remains open. The updated
timing log records the slowest submission per 200 frames with nested
presentDrawable and commit call durations and the remaining time.

|Band|Pixels|Mode|Variant|Frames over 8 ms|Worst frame|Acquire in worst frame|Max acquire|
|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|159|13.858|2.324|10.296|
|cold|2560x1440|w|B|143|12.391|9.775|10.354|
|cold|2560x1440|f|A|4|9.542|5.603|7.446|
|cold|2560x1440|f|B|3|10.129|6.203|6.203|
|cold|3600x2260|w|A|156|16.179|10.064|10.116|
|cold|3600x2260|w|B|106|14.19|10.438|10.903|
|cold|3600x2260|f|A|8|11.182|6.949|9.155|
|cold|3600x2260|f|B|4|12.004|7.867|7.867|
|hot|2560x1440|w|A|270|12.53|9.543|10.936|
|hot|2560x1440|w|B|173|12.075|8.81|10.969|
|hot|2560x1440|f|A|8|16.807|12.928|12.928|
|hot|2560x1440|f|B|3|9.685|5.776|5.776|
|hot|3600x2260|w|A|3974|128.498|0.008|12.614|
|hot|3600x2260|w|B|7977|27.225|25.788|25.788|
|hot|3600x2260|f|A|959|14.466|5.462|6.361|
|hot|3600x2260|f|B|1321|15.77|10.24|10.24|

### Direct acquisition follow-up

C uses eb174fd0e with local changes, direct T190 acquisition, packed
indices, direct depth and the nested submit timers. Both runners pinned
cl_inputWake to 0 to reproduce the prior default. A C C A ran hot in a
3600×2260 window. All-leg render FPS rose from 100.49 to 135.39 at very
different frequencies. Compare only the 17 matched intervals below.
The observed 1.14% render FPS loss misses the 1% guardrail. There is
no demonstrated speedup. The largest C submission lasted 3.201 ms,
including 0.004 ms in presentDrawable and 0.008 ms in commit. The
remainder includes synchronous diagnostic output in the probe. The
128 ms event did not recur and its cause is unresolved.

|Variant|MHz|Render FPS|Present FPS|P95|P99|P99.9|Input ms|
|---|---|---|---|---|---|---|---|
|A|1157|168.348|168.331|11.662|13.457|15.233|11.813|
|C|1161|166.422|166.456|11.444|13.260|15.304|11.863|

## T210 Metal on AC power with deferred presentation traces

Keep the 32×4 threadgroup for independent motion-vector pixels on
32-wide Metal pipelines supporting 128 threads. Keep the 8×8 fallback
and the original 8×8 resolve tile. Four static camera pairs (both
resolutions and both modes) matched pixel for pixel. Moving frames
were used for timing. Mean shown latency decreased in all eight
matched cells, but P99.9 increased in four. Cold 3600 fullscreen P99
rose from 4.930 to 5.583 ms. Only 1440p fullscreen approached both
250 render FPS and mean shown latency below 6 ms.

The two private builds used eb174fd0e with local changes and the T200
direct acquisition path. A uses 8×8 motion and B uses 32×4. Both use
tests/metal_frame_probe.py and tests/metal_frame_probe.h to defer
request, GPU completion and presentation output until teardown. Only
the measured frames consume slots. Keep tests/metal_input_probe.h for
input. The new timing log splits the worst submission per 200 frames
into setup, handler, presentation, commit and remaining work. Thread CPU
time is measured separately and includes timer overhead. The later
664a801b8 opt-in input change was compiled after the matrix.

Use the T200 arena1 and thermal protocol. Run each leg with
tests/metal_ac_trial.py and reject battery events or missing power
evidence. The first hot 3600 fullscreen A trial switched to battery for
about one second at 20:36:23 local time. Its replacement and all other
accepted legs stayed on AC. There were 32 accepted foreground legs
of 4,000 frames each, plus four separate counter legs. Interleave
window (w) and fullscreen (f) as wA fA fB wB wB fB fA wA. Match
complete same-band intervals within 3% GPU MHz without reuse.
N counts intervals. The small cold 3600 window sample limits tail
precision. Input measures synthetic input to unique Metal presented
timestamps. Next includes superseded samples. Neither measures a
physical click to visible light. All times are ms.

|Band|Pixels|Mode|Set|Variant|N|Frames|MHz|Render FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|GPU W|mJ/frame|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|pair|A|28|6913|1219|240.948|240.898|6.153|8.655|11.032|7.993|7.993|36.482|18.757|77.843|
|cold|2560x1440|w|pair|B|28|7018|1225|244.484|244.422|5.85|8.48|9.904|7.512|7.512|41.664|18.496|75.632|
|cold|2560x1440|f|pair|A|23|5893|1062|249.731|227.602|4.164|4.492|8.224|4.749|5.171|89.294|9.018|36.11|
|cold|2560x1440|f|pair|B|23|5880|1046|249.465|236.029|4.147|4.344|8.549|4.572|4.823|94.192|6.958|27.892|
|cold|3600x2260|w|pair|A|11|2240|1462|198.551|198.477|6.458|7.997|8.551|9.606|9.606|0.0|51.219|257.805|
|cold|3600x2260|w|pair|B|11|2304|1478|204.157|204.146|6.625|7.904|8.431|9.321|9.321|0.0|54.13|265.055|
|cold|3600x2260|f|pair|A|19|4877|1521|249.646|232.098|4.267|4.93|7.381|6.232|6.516|36.913|52.609|210.741|
|cold|3600x2260|f|pair|B|19|4887|1515|249.969|232.207|4.262|5.583|6.124|6.026|6.322|61.211|51.663|206.67|
|hot|2560x1440|w|pair|A|21|4716|849|218.508|218.359|7.315|8.958|10.786|8.937|8.937|16.476|15.245|69.749|
|hot|2560x1440|w|pair|B|21|4805|851|222.655|222.68|7.237|8.876|11.165|8.624|8.624|18.148|14.536|65.295|
|hot|2560x1440|f|pair|A|26|6675|1169|249.916|239.823|4.126|4.237|4.649|4.41|4.612|93.552|7.199|28.804|
|hot|2560x1440|f|pair|B|26|6683|1157|249.998|238.649|4.134|4.259|4.852|4.395|4.618|93.997|5.386|21.545|
|hot|3600x2260|w|pair|A|37|3792|580|99.773|99.751|12.116|13.451|16.282|19.924|19.924|0.0|11.608|116.328|
|hot|3600x2260|w|pair|B|37|3829|570|100.717|100.67|12.15|13.536|15.209|19.797|19.797|0.0|11.993|118.937|
|hot|3600x2260|f|pair|A|32|4683|673|142.525|141.549|8.337|8.901|9.679|14.548|14.591|0.0|13.055|91.603|
|hot|3600x2260|f|pair|B|32|4724|662|143.945|143.348|8.339|8.814|10.095|14.405|14.434|0.0|13.551|94.12|

### Long frames across complete runs

The 128.498 ms interval did not recur. The longest observed frame
was 20.825 ms. The maximum CPU submission across 640 buckets was
0.054292 ms, including 0.011500 ms in presentDrawable and 0.035625 ms
in commit. Deferred output removes synchronous probe writes from
the submit path. The previous stall cannot be attributed to those
writes from these results. Both variants used deferred output.
High-resolution hot clocks remained low on AC. No direct inference
about the cause of the earlier power drop is possible.

|Band|Pixels|Mode|Variant|Frames over 8 ms|Worst frame|Acquire in worst frame|Max acquire|Max submit|
|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|A|157|12.038|10.792|10.792|0.028959|
|cold|2560x1440|w|B|132|12.167|9.353|10.199|0.030708|
|cold|2560x1440|f|A|12|18.104|14.241|14.241|0.041083|
|cold|2560x1440|f|B|11|15.434|11.384|11.384|0.0225|
|cold|3600x2260|w|A|89|20.825|13.088|13.088|0.026125|
|cold|3600x2260|w|B|83|12.529|7.567|8.581|0.021542|
|cold|3600x2260|f|A|5|14.077|12.94|12.94|0.054292|
|cold|3600x2260|f|B|5|12.19|8.948|8.948|0.026709|
|hot|2560x1440|w|A|204|12.783|9.562|9.609|0.023375|
|hot|2560x1440|w|B|189|14.146|7.588|11.061|0.023708|
|hot|2560x1440|f|A|2|15.454|11.505|11.505|0.021833|
|hot|2560x1440|f|B|5|13.181|11.99|11.99|0.020167|
|hot|3600x2260|w|A|4025|16.814|14.235|15.007|0.046833|
|hot|3600x2260|w|B|7899|18.553|17.175|17.175|0.048083|
|hot|3600x2260|f|A|764|16.217|8.371|8.371|0.023833|
|hot|3600x2260|f|B|994|12.139|5.592|5.592|0.019542|

### Hot 3600×2260 window GPU counters

60 matched intervals per variant, 647.25 vs 644.93 MHz. The median
motion cost fell 54.7%. Resolve stayed near 2.66 ms. The shadow vertex
P95 rose sharply in this separate sample. Repeat before attributing
it to motion dispatch or claiming an across-the-board improvement.

|Pass|A samples|A median|A P95|B samples|B median|B P95|
|---|---|---|---|---|---|---|
|world|400|2.90683|3.87533|407|2.899|4.00087|
|motion|400|0.42815|0.51246|408|0.19381|0.33367|
|resolve|400|2.66035|3.28279|408|2.66092|3.32812|
|shadow|4771|0.05871|0.38771|4861|0.05646|0.38754|
|shadow_vertex|4771|0.01225|0.02754|4861|0.01275|0.24279|
|shadow_gap|4771|4.55992|6.35612|4861|4.18133|6.186|

## T220 · Power-checked Metal comparison before SDL replay

The pre-pull build used 5389a591d plus local Metal work. As in T210,
32 accepted foreground legs ran 4,000 frames each on AC. Compare A
against F (precomputed world frustum planes and 16-bit static shadow
indices where possible). Match same-band intervals within 3% GPU
frequency without reuse. Arena1 static index storage fell from 196,824
to 98,412 bytes. Posed and large meshes keep the 32-bit path. Results
vary by temperature and mode. The cold 1440 window lost 5.27 FPS while
the hot one gained 4.74. Do not infer a general speedup. The two 1440
and fullscreen 3600 static views matched exactly. Windowed 3600 PSNR
was 112.98 dB. This older protocol uses synthetic samples with HUD and
gun hidden. It cannot validate the SDL latency target.

|Band|Pixels|Mode|Set|Variant|N|Frames|MHz|Render FPS|Present FPS|P95|P99|P99.9|Input|Next|Under 6 %|GPU W|mJ/frame|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|cold|2560x1440|w|pair|A|26|6443|1208|241.917|241.921|6.166|8.569|10.277|7.867|7.867|37.405|18.671|77.192|
|cold|2560x1440|w|pair|F|26|6305|1194|236.645|236.569|6.519|8.834|11.012|8.531|8.531|31.308|18.447|77.95|
|cold|2560x1440|f|pair|A|19|4862|997|249.622|234.023|4.159|4.559|9.278|4.701|5.005|93.089|7.844|31.418|
|cold|2560x1440|f|pair|F|19|4868|988|249.821|234.027|4.169|4.404|8.043|4.638|4.932|93.735|8.35|33.408|
|cold|3600x2260|w|pair|A|10|2056|1468|200.783|200.759|6.535|7.753|8.526|9.411|9.411|0.0|53.499|266.628|
|cold|3600x2260|w|pair|F|10|2067|1477|201.292|201.221|6.758|7.796|8.352|9.395|9.395|0.0|54.307|269.763|
|cold|3600x2260|f|pair|A|16|4122|1529|249.982|231.476|4.294|5.713|5.98|6.114|6.415|54.193|49.25|197.032|
|cold|3600x2260|f|pair|F|16|4120|1519|249.98|231.883|4.26|5.579|5.964|6.075|6.372|56.567|51.876|207.522|
|hot|2560x1440|w|pair|A|23|5328|860|225.987|225.931|7.819|9.729|12.546|10.424|10.424|10.942|14.399|63.738|
|hot|2560x1440|w|pair|F|23|5439|858|230.729|230.694|6.766|8.592|11.616|9.005|9.005|16.694|15.222|65.97|
|hot|2560x1440|f|pair|A|27|6913|1045|249.64|235.415|4.156|4.411|8.398|4.577|4.86|93.664|7.388|29.596|
|hot|2560x1440|f|pair|F|27|6918|1028|249.821|236.322|4.153|4.337|7.19|4.589|4.845|93.888|8.59|34.381|
|hot|3600x2260|w|pair|A|54|6613|706|119.255|119.256|10.324|11.175|14.092|16.331|16.331|0.0|14.76|123.803|
|hot|3600x2260|w|pair|F|54|6583|703|118.66|118.67|10.246|11.181|14.939|16.375|16.375|0.0|14.766|124.425|
|hot|3600x2260|f|pair|A|37|6250|781|164.411|163.279|7.203|7.584|8.472|12.697|12.742|0.0|15.967|97.134|
|hot|3600x2260|f|pair|F|37|6237|782|164.081|163.231|7.174|7.643|8.335|12.708|12.741|0.0|15.935|97.147|

Rejected the 16×8 TAA resolve tile. Median went from 2.495 to 2.503 ms
and P99.9 from 3.529 to 4.077 ms. Reverted the 4 ms window pressure
threshold. Hot 1440 input improved from 9.282 to 9.117 ms but FPS fell
from 219.47 to 214.94 and P99.9 rose from 11.09 to 11.74 ms. Reversing
shadow face order moved vertex P95 from face 0 to face 11 without
improving total P99.9 (2.593 vs 2.616 ms). Keep the original order.

### Metal fullscreen on battery · world shadow branch and temporal filter loops

Arena1 at 3600×2338, three unsynced images, 250 FPS cap, HUD and weapon
enabled, 4 × 8 s focused ABBA. Both builds used the bounded oldest-slot
poll. The candidate skipped shell and direct lighting at exactly zero
opaque PCF visibility and requested full unrolling of the five- and
four-tap Metal history filters. Both edits were reverted together.
The test cannot attribute a change to either edit independently.

Apple M4 Max, 120 Hz. Despite the AC label from pmset, AppleSmartBattery
reported ExternalConnected=No and IsCharging=No, with falling capacity.
Treat these as battery results. The first A and B runs missed the 95%
input coverage threshold. The last B and A runs each matched 294 of 300
movements and all 12 presses to drawable presentedTime. Match full sensor
intervals inside the replay by thermal state and nearest active frequency
within 3%, without reuse. Three pairs survived in those two eligible runs.

|Build|MHz|Render FPS|Command ms/frame|Move ms (n)|Fire ms (n)|
|---|---:|---:|---:|---:|---:|
|A|1141.3|206.50|8.073|12.589 (160)|12.794 (6)|
|B|1142.9|205.43|8.136|12.643 (159)|12.981 (6)|

Command time merges scene and output intervals within each frame.
Intervals overlap across frames and include stalls. GPU command coverage
over the two complete eligible runs was 999.91 and 999.38 ms/s respectively.
Neither the 250 FPS nor the 6 ms target was met. The small differences do
not establish a speedup. The static 900×700 crop at (2020,700) had SSIM
0.9966–0.9971. Animated elements differed in phase.

### Metal world depth reuse in TAA

The CMake option `WIRED_METAL_FUSED_MOTION` now defaults to ON. Use OFF for the separate motion baseline or history replay probe.
It reuses the resolve tile's world depth for camera motion and reads the
object mask directly. It retains the RG16F velocity and R8 trust rounding.
At 3600×2338 this removes 40.13 MiB of full-size intermediates and one
depth traversal. Cache behavior and additional neighbor mask reads affect
actual bandwidth. No DRAM byte counter was sampled. Opaque rasterization
and material shading are unchanged. Use the separate path for history replay.

Foreground fullscreen ABBA, 8 seconds per leg, 250 cap, HUD and gun on,
three drawables, 120 Hz, battery discharging. A1/B1 ran at 239.90/225.98
client FPS and both missed the input coverage threshold (258/300 moves,
10/12 presses). B2/A2 ran at 206.18/204.29 FPS. Only the latter two passed.
Five complete one-second pairs matched within 3% GPU frequency and the same
thermal state without reuse. Means below use those pairs and pooled events
matched to drawable presentedTime.

| Path | MHz | Client FPS | GPU command ms/frame | Motion ms (n) | Press ms (n) |
|---|---:|---:|---:|---:|---:|
| Separate | 1108.84 | 201.84 | 8.456 | 12.813 (263) | 12.653 (10) |
| Fused | 1109.54 | 206.14 | 8.193 | 12.520 (255) | 13.123 (10) |

GPU spans include stalls and overlap across frames. Full A2/B2 command
coverage was 999.98/999.59 ms/s. Static 900×700 crops at (2020,700)
scored SSIM 0.99819 and 0.99843. This does not establish temporal parity.
The measured prototype retained two unused 1×1 bindings. Both final builds
passed TAA, material GPU and both presentation policy contracts after those
bindings were removed. Repeat on stable power before enabling by default.
Neither target was met.

### Default fused motion and hidden pacing check

Metal now defaults to inline reprojection. Reconfigure an existing OFF
build with `-DWIRED_METAL_FUSED_MOTION=ON`. The standalone history replay
diagnostic still requires OFF. No change to foreground presentation.

AC power, arena1, 2560×1440, 250 cap, hidden unpresented two-target
output, 4 × 8 s ABBA. Pooled client frame intervals exclude run boundaries.
GPU work merges scene and output intervals per frame. Coverage counts
overlap across frames once. Both include stalls.

| TAA | FPS | P95 ms | P99 ms | P99.9 ms | Max ms | ≥8 ms | GPU ms/frame | Coverage ms/s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Separate | 248.25 | 4.243 | 5.268 | 12.515 | 15.175 | 13 | 2.338 | 579.04 |
| Fused | 248.05 | 4.223 | 4.897 | 13.777 | 22.995 | 13 | 2.129 | 526.98 |

Eight one-second pairs within 3% GPU frequency and matching thermal state
averaged 1322/1329 MHz, 249.84/250.04 FPS and 2.179/2.086 GPU ms/frame.
Full-image SSIM was 0.99990 and 0.99507 for the two screenshot pairs.
Hidden output provides no input-to-display evidence.

All 26 hitches occurred in A1/B1. Seven had scene commit-to-GPU-start
delays above 4 ms even though the preceding output command had finished
before commit. The longest B1 interval included 11.836 ms before input,
3.043 ms through submit and 8.116 ms until the next limiter marker.
The 8.139 ms GPU queue delay overlaps host work. Only two of B1's 13
hitches had GPU command work above 4 ms. Inspect scheduler and Metal queue
traces together before attributing these events to OS contention or TAA.

### Hidden Metal submission and limiter timing

Build the private probe with `WIRED_TEST_LIMITER=1 WIRED_TEST_METAL_QUEUE=1`
for both variants. Add `WIRED_TEST_METAL_SINGLE=1` only to B. Keep the
same fused TAA build. The single command experiment skips the scene/output
split for hidden runs only. It reuses the existing unsplit lens path.
The result parser accepts an output-only interval only with explicit
hidden single-command evidence. No displayed timestamps were generated.

Arena1, 2560×1440, AC power, 250 cap, 4 × 8 s, HUD and weapon on.
All 7,998 measured frames had command timestamps. No interval reached
8 ms. Full-image SSIM was 1.000000 (rounded) and 0.999698.

| Sample | Client FPS | P95 ms | P99 ms | P99.9 ms | GPU ms/frame | GPU coverage ms/s |
|---|---:|---:|---:|---:|---:|---:|
| Split, all | 249.95 | 4.142 | 4.300 | 5.078 | 2.120 | 529.48 |
| Single, all | 249.99 | 4.126 | 4.250 | 4.517 | 1.904 | 475.86 |
| Split, matched | 249.89 | 4.132 | 4.247 | 4.431 | 1.942 | 485.23 |
| Single, matched | 249.93 | 4.129 | 4.276 | 4.678 | 1.918 | 478.85 |

Matched 10 full sensor intervals per variant without reuse, same thermal
state, within 3% frequency (1398 vs 1416 MHz). Pooled client intervals
start in their selected windows. GPU coverage counts overlapping command
intervals once and includes stalls. The smaller matched GPU difference
and mixed tail results do not justify changing the default split.

Matched P99 deadline overrun was 0 ms, P99.9 0.005 ms in both groups.
First command commit-to-start P99 was 0.607/0.613 ms. The largest interval
in each run occurred 1.177–1.189 s into replay following the 1.103 s
press. In the 7.687 ms frame the limiter met its deadline. Command to
submit took 4.569 ms with 2.727 ms thread CPU. The difference includes
blocking and descheduling. GPU work lasted 2.662 ms and may overlap CPU
work. No evidence isolates the OS scheduler or a specific impact effect.
Next capture server, effect creation and render encoding around first
impact with a shifted press to separate time-based and input-based work.

### First bullet impact in hidden Metal replays

Build the client and Metal probe with WIRED_TEST_IMPACT=1 and
WIRED_TEST_METAL_QUEUE=1. Run a short background replay and use
`python3 tests/mac_impact_probe.py <run-directory>` on the resulting
frames, events and impact files. Stay below 32768 frame IDs including
loading. The press is the attack bit in the replay. In this single-shooter
scene the first following WiredFX decal identifies the impact frame.
This proxy is unsuitable for simultaneous shooters. Dispatch and encoding
values measure host elapsed time, including possible descheduling. The GPU
measurements cover the entire frame, not individual effect actions.

Two hidden ABBA blocks, 8 seconds per leg, 2560×1440, cap 250, HUD and gun
enabled, no drawable presentation, AC power. A used lazy particle creation.
B prepared the HDR pipelines and particle pools on first class registration
and stored atmosphere uniforms at an aligned offset in the existing upload.
The draw still checks the target format. This brings memory use forward even
when an app registers particles and never draws them.

| Run | Press frame ms | Impact frame ms | Impact setup ms | Registration setup ms |
|---|---:|---:|---:|---:|
| FA25 | 7.027 | 11.846 | 4.469 | 0 |
| FB25 | 7.687 | 8.282 | 0 | 5.317 |
| FB26 | 6.336 | 6.209 | 0 | 2.551 |
| FA26 | 22.699 | 128.413 | 5.604 | 0 |
| FA27 | 11.170 | 11.713 | 4.220 | 0 |
| FB27 | 30.853 | 74.990 | 0 | 3.008 |
| FB28 | 7.271 | 13.469 | 0 | 2.608 |
| FA28 | 6.296 | 12.064 | 3.268 | 0 |

Within each block, match complete sensor intervals by nearest GPU clock
within 3% and identical thermal state without replacement. Nine pairs
survived. FPS and GPU columns average the interval measurements. Percentiles
pool frame intervals by start time. GPU span combines scene and output
command intervals per frame without counting their overlap twice. Coverage
unions intervals across frames too. Neither measures exclusive GPU work.

| Variant | MHz | Frames | FPS | P95 ms | P99 ms | P99.9 ms | GPU span ms/frame | Coverage ms/s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| A | 454.34 | 1223 | 134.98 | 11.183 | 18.701 | 44.925 | 25.248 | 889.08 |
| B | 453.91 | 1202 | 132.72 | 13.244 | 26.390 | 67.419 | 26.567 | 815.39 |

Setup moved out of all four B impacts. Overall pacing remains unresolved.
Mean first-command queue wait was 35.88/93.00 ms. Clock matching alone did
not control queue pressure. Short tails and alternating run winners make
these results unsuitable for a throughput claim. Check outstanding command
count and completion backlog before changing the limiter. Each replay had
12 attacks, 36 particle dispatches and 12 decals. Pre-shot SSIM ranged
from 0.900 to 0.968 across A/B captures at different times. These images
cannot verify impact shading. Use synchronized impact captures for that.

### Bounded hidden Metal submission

The hidden benchmark retained two drawables and skipped presentation.
Alternating the two texture references did not enforce the layer's normal
limit on pending work. Counting earlier frames at first commit in the old
FA27 trace found 31 still outstanding throughout the measured window.
The two-slot bookkeeping alone replaced references without enforcing a
completion boundary. Only the hidden probe now waits for the older slot
before encoding the next frame. The final output command follows the scene
on the same queue. No shipping code or quality setting changed.

AC power, same 2560×1440 scene, HUD, weapon and replay, four 8 s legs.
QB31/QC31/QC32/QB32 used the same particle prewarm and TAA. QB is the
control. QC includes the bound. Within this block nine sensor intervals
paired without reuse at equal thermal state and within 3% GPU frequency.
FPS and GPU figures average those windows. Frame percentiles pool intervals.

| Probe | MHz | FPS | P95 ms | P99 ms | P99.9 ms | GPU span ms/frame | Coverage ms/s | First queue ms |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| QB | 1359 | 249.83 | 4.183 | 4.317 | 4.897 | 2.042 | 509.68 | 0.331 |
| QC | 1370 | 250.00 | 4.223 | 4.416 | 4.746 | 2.088 | 521.26 | 0.294 |

Both variants had at most one prior frame at 250 FPS. The previous low
clock backlog did not recur in the control. Across complete legs QB/QC
averaged 249.91/249.69 FPS with P99.9 of 5.079/6.308 ms. QC32 had three
intervals over 8 ms, two with first queue time above 5 ms and one with
7.589 ms before input. QB had none. Pre-shot SSIM was 0.9997 and 0.9889.
Both probes issued 12 attacks per run. Five-second 500 FPS checks returned
498.61/499.57 FPS with at most one earlier frame each.

A separate five-second uncapped stress pair UB31/UC31 reproduced saturation.
Across 1619/1482 recorded frames, maximum prior frames fell from 31 to 1,
mean commit-to-GPU-start from 84.081 to 0.093 ms and P99 from 103.387
to 0.898 ms. Client throughput was 323.61/296.42 FPS. This pair did not
control clock frequency. Backpressure can move waiting to the CPU before
commit. This validates bounded depth, not a display latency or speed gain.

### Metal scene vertex fetch and temporal motion

The world, entity, sky and TAA vertex descriptors now fetch three floats
for each position and normal. Their shaders use xyz. The stride falls from
80 to 68 bytes without changing UVs, colour precision or index order.
Discarded a 56-byte experiment after both screenshots showed coloured
rectangles over the sky. Beam endpoints need four floating-point colours.
A two-slot upload cache retains previous object positions until scene
completion. The fused resolve reads the native half mask, bypasses camera
reprojection on zero trust and uses stored velocity directly for objects.
The history, colour and depth formats and sample counts are unchanged.

Hidden arena1, AC, 2560×1440, HUD and gun enabled, 250 FPS cap, four
8 s legs per block with 12 attacks each. WC is the bounded control.
WD43/WC43/WC44/WD44 measured vertex and upload changes only. Nine matched
sensor pairs at 1057/1062 MHz gave 2.480/2.465 ms per frame. The final
WC45/WD45/WD46/WC46 block includes the fused mask changes. Match complete
sensor intervals once within 3% GPU clock at equal thermal state. Five
such pairs included all legs. Use pooled frame intervals for percentiles
and interval means for matched throughput and Metal command times.

| Selection | MHz | Client FPS | P95 ms | P99 ms | P99.9 ms | GPU span ms/frame | Coverage ms/s |
|---|---:|---:|---:|---:|---:|---:|---:|
| Matched WC | 1184 | 250.09 | 4.261 | 4.412 | 4.749 | 2.418 | 603.95 |
| Matched WD | 1182 | 249.88 | 4.229 | 4.391 | 5.029 | 2.400 | 599.09 |
| Full WC | 1258 | 249.82 | 4.261 | 4.464 | 5.822 | 2.315 | 577.94 |
| Full WD | 1200 | 249.95 | 4.223 | 4.355 | 4.927 | 2.369 | 591.89 |

Neither full group had intervals at or above 8 ms. The matched GPU span
fell in three of five pairs. The sign reverses on unfiltered runs, as
does P99.9. No reliable throughput gain or per-pass attribution follows
from these short command traces. Pre-shot full image SSIM was 0.99767
and 0.99883. The native TAA test covers fractional trust and nonzero
object motion. Still images alone cannot establish temporal equivalence.

### Hidden Metal encoder sampling and plain BSP trial

Set `WIRED_TEST_PASSES=native` when building with `tests/mac_probe_build.py`
to sample the original encoder layout, including combined tonemap/HUD.
Value `1` retains the split-UI experiment. Omit the variable for throughput.
Use `python3 tests/mac_pass_cost.py RUN_DIRECTORY 8` with the adjacent
sensor CSV. World vertex and fragment samples share a pass. Encoder
spans can overlap, so do not sum them to estimate frame cost.

Arena1, hidden unpresented 2560×1440, 250 cap, HUD and weapon on,
12 attack edges per 8-second run, AC power. The candidate specialized
plain BSP vertex projection and skipped point PCF for exact zero light
contributions. The diagnostic ABBA matched nine one-second pairs at
705.3 vs 705.5 MHz. Median / P95 GPU times in ms follow.

| Stage | Control | Candidate |
|---|---:|---:|
| World fragment | 1.278 / 1.776 | 1.134 / 2.349 |
| World vertex | 0.069 / 0.139 | 0.059 / 0.126 |
| TAA resolve | 1.003 / 2.078 | 0.953 / 1.245 |
| TAA trust | 0.311 / 0.597 | 0.294 / 0.385 |
| Effects | 0.332 / 0.504 | 0.290 / 0.644 |
| Bloom composite | 0.101 / 0.223 | 0.100 / 0.221 |
| Tonemap and HUD | 0.088 / 0.190 | 0.089 / 0.191 |

No shadow-face sample landed in those intervals. Receiver filtering
is included in world shading. TAA code stayed fixed across both arms.

Two separate ABBA blocks without encoder counters yielded only two
matching pairs each within block. Pooling across blocks and matching
each one-second window once by thermal state and frequency within 3%
gave nine pairs. FPS and GPU command span per frame are window means.
Percentiles pool client frame intervals in ms.

| Arm | MHz | Frames | FPS | P95 | P99 | P99.9 | GPU ms/frame | GPU coverage ms/s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Control | 724.2 | 1948 | 214.98 | 6.875 | 13.746 | 23.485 | 4.848 | 832.2 |
| Candidate | 727.8 | 1955 | 215.76 | 7.028 | 11.316 | 21.670 | 5.260 | 837.9 |

Full block FPS went from 210.43 to 163.85 and from 231.09 to 232.47.
System load varied substantially. Command spans include stalls and
can overlap across frames. Pre-shot SSIM ranged from 0.9125 to 0.9993
with unsynchronized effects. Neither visual parity nor consistent GPU
savings were established. Reverted both shader experiments and retained
only the diagnostic changes. This profile cannot measure display latency.

### Metal resolve halo reuse and motion overdraw

The resolve dispatch now covers 8×16 pixels with a 10×18 shared tile.
Two former 8×8 groups read 200 colour/depth pairs, the new group reads
180. At 2560×1440 that saves 576,000 logical pairs (6.59 MiB/frame).
Cache reuse and compression affect physical bandwidth, which was not
measured. Bootstrap and separate motion keep their original dispatch.
Object velocity draws share colour-pass face culling, including two-sided
and model-preview exceptions. BSP order and depth writes are unchanged.

Hidden Metal arena1 ABBA, AC, 2560×1440, HUD and weapon enabled, 12
attack edges per eight-second leg, 250 cap. Pooled frame percentiles
are milliseconds. GPU spans include stalls. Full results include a
slower final control leg. Five one-second pairs matched within 3% MHz
and thermal state without reuse. All five candidate spans were lower,
but candidate clocks were also higher in all five.

| Run | MHz | FPS | P95 | P99 | P99.9 | GPU ms/frame |
|---|---:|---:|---:|---:|---:|---:|
| A1 | 1268 | 248.80 | 4.513 | 5.682 | 15.409 | 2.277 |
| B1 | 1360 | 249.93 | 4.234 | 4.393 | 5.507 | 2.139 |
| B2 | 1031 | 249.14 | 4.418 | 5.241 | 9.929 | 2.673 |
| A2 | 937 | 226.25 | 6.852 | 9.026 | 17.185 | 3.976 |
| A matched | 1316 | 248.59 | 4.343 | 5.189 | 7.146 | 2.246 |
| B matched | 1335 | 249.47 | 4.236 | 4.451 | 5.507 | 2.144 |

A separate counter ABBA experienced high system load (last control
87.44 FPS). Resolve medians 0.9324/0.9332 ms and trust 0.2710/0.2762
do not establish a per-pass gain. No input-to-display measurement.

The native test now spans 17×19. A private nonuniform eight-frame HDR
fixture with edge lines, motion, trust and history changes produced
identical RGBA16F bytes (20,672) for both resolve kernels. Game SSIM
was 0.98943/0.91363 full-frame and 0.99824/0.99694 on the static wall
(640×360 at 1800,500). Animated scenes were not frame-locked. This
does not prove equal coverage for all moving geometry.

### Opaque world coverage specialization on Metal

The plain solid pipelines already compile out fragment discard. Constant
24 extends that guarantee to otherwise general opaque materials with
LEQUAL depth writes and no alpha-tested stage, plus opaque sky where a
failed cloud test skips a layer. It leaves drawing order, depth, material
evaluation, blending, TAA and resolution unchanged. An unavailable
specialization falls back to the original pipeline.

Arena1, 2560×1440, AC, hidden unpresented, HUD and weapon on, 250 cap,
12 attack edges per 8 s leg. Full ABBA client FPS was 199.64, 235.36,
227.26, 216.38. One command sample was missing in the final control leg
outside the complete sensor intervals. Eight one-second pairs matched
within 3% MHz and thermal state without reuse, with complete GPU samples.
Frame interval percentiles pool the matched frames. GPU is the mean
per-frame union of scene and output command spans, including stalls.

| Arm | MHz | Frames | Client FPS | P95 ms | P99 ms | P99.9 ms | GPU ms/frame | Coverage ms/s |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Control | 786.1 | 1695 | 210.20 | 7.587 | 10.979 | 35.922 | 3.431 | 709.0 |
| Specialized | 788.3 | 1847 | 229.19 | 6.586 | 9.084 | 15.011 | 2.975 | 677.0 |

GPU spans fell in all eight pairs. Excluding the pair containing the
87.602 ms control hitch gave 216.81 vs 227.53 FPS and 3.435 vs 2.983 ms.
Scheduling varied. Treat the tail as descriptive for this run only.

Separate timestamp ABBA, five pairs at 714/720 MHz. World fragment
median/P95 fell from 1.332/1.759 ms (63 samples) to 0.840/1.416 (59).
Matched diagnostic throughput went from 211.75 to 200.67 FPS with
counters active. The device exposed only timestamps, so the number
of fragments avoided is unknown. The diagnostic build observed the
new pipeline for both sky and non-sky batches.

Separate fixed 4 ms simulation step image checks yielded full-frame SSIM
0.999913 before firing, 0.975371 during firing (visible casing position
difference), and 0.999911 afterwards. Live screenshots were unsynchronized
(0.91451 and 0.93425 full-frame, 0.99591 and 0.99713 on the static wall).
No display latency is measured by this profile.

### Hidden Metal hitch 1077 and scheduling experiment

Reprocessed WH62 with the same frame boundaries as the FPS report.
Frame 1077 took 87.602 ms. Limiter entry to input took 7.612 ms,
input to command 0.001, command to submit 79.729 and post-submit 0.260.
The limiter trace shows 0.054 ms from begin to release with no sleep.
Thread CPU during command to submit was 3.052 ms, leaving 76.677 ms
of blocking or descheduling. Acquire began 79.663 ms after command
sampling and took 0.008 ms. GPU work for this frame was 3.148 ms and
queue delay 5.125 ms. Do not add these to host frame time. No deferred
particle pipeline creation was recorded. The original trace cannot
identify the wait site or distinguish scheduler delays from blocking.

New hidden reports include worst_client_frame_ms in summary.json. With
WIRED_TEST_IMPACT=1, the short Metal probe buffers monotonic and thread
CPU timestamps at nine boundaries and dumps impact-phases.bin at shutdown.
metal_host reports only adjacent valid spans. Its timestamps use elapsed
differences, never absolute comparisons against Sys_NanoTime. The first
world cohort is isolated. Further cohorts fall into effects_post.
The 32768 ID limit includes loading. Missing markers stay absent.
This instrumentation is diagnostic only. No binary traces ship.

Short ABBA at arena1, AC, hidden unpresented 2560×1440, HUD and weapon
on, 12 attack edges per 8 s leg, cap 250. Both variants used the same
render code and private wall-clock markers. B requested NSProcessInfo
latency-critical user-initiated activity allowing idle sleep. Six pairs
matched within 3% GPU clock in the same thermal state without reuse.
Client intervals and mean GPU command spans are in ms.

| Arm | MHz | FPS | P95 | P99 | P99.9 | Max | GPU ms/frame |
|---|---:|---:|---:|---:|---:|---:|---:|
| A matched | 1253 | 249.90 | 4.238 | 4.322 | 4.453 | 4.512 | 1.949 |
| B matched | 1260 | 249.84 | 4.224 | 4.301 | 4.407 | 4.415 | 1.945 |
| A1 | 1171 | 249.97 | 4.252 | 4.369 | 4.863 | 5.074 | 2.108 |
| B1 | 1221 | 249.96 | 4.243 | 4.375 | 4.546 | 5.052 | 2.089 |
| B2 | 883 | 249.78 | 4.234 | 4.376 | 5.889 | 9.436 | 2.710 |
| A2 | 1180 | 249.96 | 4.226 | 4.342 | 4.512 | 5.071 | 2.045 |

No control interval reached 8 ms. The sole B2 hitch spent 2.912 ms
from command to submit and did not reproduce the previous stall.
Do not enable B. The original 810 MHz interval was outside this matched
range. A separate diagnostic run with the final phase probe reached
249.962 FPS with a 6.352 ms maximum. No confirmed root cause or runtime
fix for WH62. Recheck under comparable contention if it recurs.

### WH62 follow-up under contention

AC, arena1, 2560×1440, hidden unpresented Metal, 250 cap, identical
HUD, weapon, 12 attacks per 8 s leg. A uses the existing policy and B
adds latency-critical user-initiated activity only in the lab binary.
No rendering changes. Client intervals and mean GPU command span per
frame in ms. Spans can overlap. No display latency evidence.

| Series / arm | MHz | FPS | P95 | P99 | P99.9 | Max | GPU ms/frame |
|---|---:|---:|---:|---:|---:|---:|---:|
| Added utility load A, matched | 638 | 242.33 | 5.272 | 6.170 | 7.756 | 7.756 | 4.496 |
| Added utility load B, matched | 638 | 244.28 | 5.480 | 6.820 | 9.816 | 9.816 | 3.900 |
| External load A, matched | 622 | 188.28 | 8.091 | 13.552 | 22.821 | 22.821 | 5.701 |
| External load B, matched | 621 | 171.14 | 11.383 | 15.930 | 21.989 | 21.989 | 5.491 |
| Final A1 | 771 | 244.39 | 4.967 | 7.133 | 10.423 | 11.382 | 2.922 |
| Final B1 | 775 | 237.82 | 5.634 | 8.263 | 12.059 | 16.555 | 3.065 |
| Final B2 | 699 | 239.63 | 5.595 | 6.998 | 7.557 | 7.575 | 3.953 |
| Final A2 | missing | 249.91 | 4.217 | 4.331 | 4.854 | 5.167 | 2.976 |

First two series match 4 and 5 one-second pairs respectively within
3% clock and the same thermal state, no reuse. With additional limits
of 10 percentage points CPU busy and 6 load-average units only 0 and 2
pairs survive. Tail estimates are sparse. Final series shows entire legs,
including A2 with no clock evidence. A1 and B1 differ in thermal state.
Reject B. No causal performance claim.

A second A leg under external load (WQ79 frame 1920) reached 57.245 ms,
49.573 ms off CPU between command and submit, 0.007 ms acquire.
Only 2.944 ms elapsed between first world preparation marker and the
post-submit replay stamp. At least 46.629 ms off CPU therefore preceded
that marker. WS73 frame 2322 instead spent 23.878 ms off CPU in world
encoding. The separate scheduler sampling run peaked at 8.472 ms.
No observation distinguishes blocking from preemption during either
long stall. WH62's 87.602 ms remains unresolved. Capture thread states
and stacks during a future recurrence before changing queue policy.

The private impact report now lists individual consecutive intervals
at least 8 ms within phase storage. The lab clock includes host CPU busy
and one-minute load, skips transient incomplete counters and fails on
three consecutive incomplete samples. Exclude gaps from matching.

### Hidden Metal main-thread samples and queue admission

Build the private Apple Silicon probe with WIRED_TEST_IMPACT=1 and
WIRED_TEST_HITCH_STACK=1. The observer starts only in the hidden profile.
It checks for a 5 ms submission gap, samples Mach state and a best-effort
frame-pointer chain without suspending the main thread, and resolves
symbols at shutdown. The last 4096 samples go to hitch-stacks.tsv.
Stacks are bracketed by adjacent raw replay timestamps, so an observation
can include the previous frame's tail. Missing samples do not imply idle
time. Keep the observer out of performance runs.

WT87 frame 2377 took 16.962 ms with 15.027 ms off CPU. Twelve waiting
samples agreed on __psynch_cvwait → MTLCommandBuffer waitUntilCompleted
→ RenderAndSubmit. The return site minus four (image offset 0xd344 in
that build) resolves to the private two-frame guard. World preparation
followed the older GPU tail by 0.155 ms. WH62 frame 1075 had already
finished on GPU approximately 12.5 ms before frame 1077's command start.
GPU execution of that predecessor alone cannot explain the historical
87.602 ms interval. No stack was available for WH62.

AC, hidden arena1, 2560×1440, 250 cap, HUD and gun, 12 attacks per
8 s leg. B (WIRED_TEST_METAL_LATE_SLOT=1) overlaps CPU encoding with
the old frame and checks the same two-frame limit before the first
commit. A keeps the original early guard. Observer off. One-second
pairs within 3% MHz at equal thermal state, no reuse. GPU column is
mean command work per frame in ms. Client percentiles in ms.

| ABBA | Arm | MHz | FPS | P95 | P99 | P99.9 | Max | GPU |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| 11 pairs | A | 953 | 249.89 | 4.158 | 4.391 | 5.266 | 5.644 | 2.474 |
| 11 pairs | B | 963 | 249.89 | 4.182 | 4.357 | 5.757 | 6.277 | 2.500 |
| 9 pairs, utility load | A | 721 | 249.80 | 4.110 | 4.312 | 5.167 | 5.444 | 3.081 |
| 9 pairs, utility load | B | 728 | 249.98 | 4.105 | 4.288 | 5.227 | 5.584 | 3.053 |

All eight full legs stayed below 8 ms. No repeatable gain, so retain
the early guard by default. Keep the late guard experimental. Neither
changes the shipping renderer. The rare original stall remains open.

### WH62 follow-up with stack sampling and material publication reuse

A 24 s private hidden stack run (WW94) reached 247.894 FPS, 13 intervals
at least 8 ms, max 10.901 ms. The main thread was sampled rebuilding
a cooked plan through SelectWorld → RalMetal_PresentSetMaterialRuntimeCatalog
→ RenderMaterialRuntimeCatalog_ResolveTexture → Ral_MaterialRuntimePlanValid.
The repeated work is removable. This observation does not explain WH62.

Reprocessing the original raw replay stamps found 37.903 ms of maximum
synthetic producer lateness between adjacent stamps around WH62 #1077.
WQ79 #1920 had 26.793 ms, WT87 #2377 only 0.001 ms. The replay producer
uses a separate thread. A delayed event can reflect a previous blocked
push or scheduling, so this does not establish an OS cause. The hidden
report now exposes replay_schedule_slip_ms and replay_slip_between_stamps.
Neither is display latency.

A starts with the existing Metal path, B reuses a successful catalog
publication while world index, owner, lifecycle, manifest and material
revision agree. The revision is recorded after publishing factors.
The resident-world check still runs. The final fast path additionally
checks the catalog schema, entries and count. No shader or quality changes.

Arena1, AC, hidden unpresented 2560×1440, 250 cap, HUD and gun, 12
attacks per 8 s leg. Stack observer disabled. Ten pairs of one-second
windows from ABBA under utility load matched within 3% GPU clock in
the same thermal state, without reuse. Durations in ms.

| Arm | MHz | FPS | P95 | P99 | P99.9 | Max | GPU/frame | Command-to-submit CPU |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| A | 838 | 249.80 | 4.260 | 4.497 | 5.490 | 6.290 | 2.862 | 1.182 |
| B | 851 | 249.37 | 4.318 | 5.104 | 7.967 | 10.453 | 2.791 | 0.988 |

Full legs had zero A and two B hitches. Reverse BAAB without injected
load only matched one second per arm due to GPU clock drift (498–942
MHz leg means). Whole-leg CPU time still dropped from 1.311 to 1.026 ms.
P99 was 6.341 vs 6.093 ms, with one hitch each. No repeatable tail or
GPU improvement established. Fixed-time RGB PSNR before firing was
87.93 and 59.78 dB, after firing 58.96 and 65.51 dB. Firing itself
varied across runs (26.40 and 25.76 dB across builds, 26.66 and 25.55
dB within builds). Do not treat those frames as pixel-identical.

### Runnable stalls under CPU contention

With the cache enabled and the stack observer active, WY101 #1121 took
81.970 ms. Command to submit consumed 79.707 ms wall time, 2.607 ms
thread CPU and 77.101 ms off CPU. Acquire was 0.009 ms. The older
tracked GPU command had already finished. The sampler found 27
consecutive observations over 25.93 ms at Cvar_Validate via BeginFrame,
then 35 over 36.52 ms at __sincos_stret via VM_Call. In each span Mach
reported TH_STATE_RUNNING with unchanged CPU time. Both stacks showed
runnable starvation, not expensive execution inside those functions.
Summing same-CPU runnable sample gaps up to 2 ms gives 65.38 ms in
this replay bracket versus zero on WT87 #2377. The synthetic producer
was late by at most 0.428 ms here. The older WH62 event lacks stack
evidence, so the exact cause there remains unconfirmed.

The report adds sampled_runnable_without_cpu_ms to distinguish this
signature from GPU waits. Sampling cannot prove uninterrupted thread
state between observations. No real-time policy or global priority
change was applied.

Final hidden ABBA repeated the 8 s workload with the catalog fast path
and reuse of live light-control handles in BeginFrame. No stack sampler
during ABBA. Five one-second pairs matched within 3% GPU clock and same
thermal state. Mean CPU and GPU times and client interval tails in ms.

| Arm | MHz | FPS | P95 | P99 | P99.9 | Max | GPU/frame | Command-to-submit CPU |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| A | 952 | 246.06 | 4.898 | 5.778 | 11.494 | 16.707 | 4.179 | 1.478 |
| B | 973 | 246.85 | 4.893 | 5.957 | 12.635 | 18.082 | 3.539 | 1.250 |

Full runs A/B had 3/23 intervals at least 8 ms with CPU busy
54.9/78.6/76.2/81.4% in ABBA order. No stable pacing win. Both runtime
experiments were removed and Metal rebuilt. Preserve diagnostics only.
For a subsequent occurrence, correlate the runnable spans with scheduler
switches, effective thread priority and thermal constraints in a system
trace. Do not infer a lock from a stationary instruction pointer.

### Hidden Metal scheduling and priority

WQ104 used an 8 s System Trace attachment in a separate 24 s trial.
Use mac_benchmark.run with trace="scheduler" for a 4 s capture. Export
/trace-toc/run[@number="1"]/data/table[@schema="thread-state"] with
xctrace export --xpath and pass the XML and probe PID to
tests/mac_scheduler_trace.py. Ignore the first 500 ms of attach.
The stack observer now records current/base Mach priority per sample
when available. W5A110 verified main QoS 33 and pri=31/31 on device.

23,825 of 23,853 running intervals used priority 31. Maximum preemption
was 7.163 ms at a browser display-link switch, followed by 6.541 ms
at a virtual CPU switch. Runnable and blocked maxima were 3.385 and
7.945 ms. These are independent intervals. The incoming thread need
not occupy the entire gap. The trace peak frame was 12.741 ms.
Neither the earlier 87.602 ms nor 81.970 ms event was captured here.

Two hidden 4 × 8 s ABBA blocks on battery, arena1, 2560×1440, cap 250,
HUD and gun on, 12 attacks per leg. No trace or stack sampling in ABBA.
A was unchanged. B scoped NSActivityUserInitiatedAllowingIdleSystemSleep
plus NSActivityLatencyCritical to hidden Metal lifetime. A separate
pthread QoS reassertion succeeded but also left base priority at 31.
Frame percentiles pool intervals per arm. GPU is command work per frame.
Host CPU busy averaged 53–60% per leg, below the previous worst load.

| Utility workers | Arm | MHz | FPS | P95 | P99 | P99.9 | Max | GPU ms | ≥8 ms |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 14 | A | 738 | 249.977 | 4.116 | 4.296 | 5.253 | 5.417 | 3.017 | 0 |
| 14 | B | 743 | 249.972 | 4.130 | 4.315 | 5.149 | 5.548 | 3.007 | 0 |
| 12 | A | 733 | 249.962 | 4.133 | 4.309 | 5.147 | 5.746 | 3.041 | 0 |
| 12 | B | 728 | 249.966 | 4.125 | 4.279 | 4.995 | 5.817 | 3.054 | 0 |

No consistent P95/P99 or GPU gain. Both maxima increased slightly.
Keep runtime scheduling unchanged. This does not establish a fix for
rare starvation or measure displayed FPS. No rendering settings changed.

### TASK-280.1 · Deferred macOS Metal stall investigation

Resume on recurrence of the 87.602 ms WH62 stall. Keep the current
scheduling policy. Capture main-thread stacks and effective/base priorities
under comparable CPU contention, recording power, thermal state and GPU
clocks. Correlate scheduler switches, replay timing, limiter and GPU waits
with the affected frame. Verify any fix with unchanged hidden 2560×1440
arena1 ABBA at 250 FPS, including FPS, P95/P99/P99.9, maximum frame time,
hitch count and GPU work. Clean short runs alone cannot close this issue.
