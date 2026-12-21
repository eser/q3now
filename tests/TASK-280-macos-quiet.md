# TASK-280 · low-load preflight and macOS presentation

December 21, 2026. Base cdac91e56. M4 Max on AC, 120 Hz internal
display. Same [arena1 workload and display receipts](TASK-280.md#macos-sdl-replay)
as the preceding run. No resolution, HUD, scene, post-processing or
quality change. Each 600 s leg used all four controls, cap 250, windowed
2560×1440 backing. Metal used two drawables. The Vulkan reference used
three images and split off. The new two-image fallback cannot affect
these ABBA timings. Neither backend met both targets.

## Timing evidence

Instruments captured Wired with Metal System Trace separately from
the endurance trials. Match the process ID in ca-client-buffer-wait-interval
and intersect waits with the union of depth-zero Active intervals in
metal-gpu-intervals. Group the latter by command buffer ID. Join
metal-application-command-buffer-submissions by ID for the time from
submission end to first traced GPU activity.

|Backend|Trace limit|Wait count|Sum / max wait ms|Overlap with Wired GPU ms|Submission to first activity median / P99 ms|
|---|---|---|---|---|---|
|MoltenVK|8 s|757|1642.98 / 60.29|187.00|0.542 / 3.012|
|Metal|4 s|262|1360.85 / 81.24|665.13|0.721 / 14.618|

Profiler overhead was substantial. Metal capture overlapped export
of the Vulkan trace. Do not compare throughput across these captures.
An uncovered wait does not identify the compositor or establish GPU idle.
A separate 3 s System Trace on MoltenVK recorded 2120 main-thread
Runnable intervals (4.45 ms total, 0.013 ms max) and 2120 Blocked
intervals (2162 ms total, 6.40 ms max). The template also labeled one
320.64 ms span Running. Capture boundaries and overhead prevent
assigning it to a game hitch. This sample does not establish scheduler
starvation or identify the historical 122.814 ms event.

Worst frame in B1 spent 14.220 of 16.454 ms in slot handling. B2 spent
21.212 of 23.977 ms there, including fence wait/reset and recycling.
Acquire was 0.045 ms on both. Metal A1/A2 spent 7.627/8.444 ms acquiring
a drawable in their worst frames. Request-to-receipt means were
8.56/17.04/17.04/9.23 ms in ABBA order. Input times include earlier
pipeline stages. Receipts/s may exceed panel refresh and cannot count
physical drops.

## Decisions

- MoltenVK previously crashed inside presentCAMetalDrawable with two
  swapchain images and split submissions. On Apple, use one submission
  when the live swapchain has two images. Re-evaluate on every frame
  without changing the cvar. Keep the same gamma pass. The driver-level
  cause remains open. Both 90 s guard trials completed with split
  requested. Submission 200 reported split=0 with two images and
  split=1 with three. FPS was 208.87/233.39 and motion mean was
  15.21/20.78 ms respectively. These checks vary both image count
  and submission mode and cannot isolate a speedup.
- Reject moving Metal window pressure admission from 6 to 4 ms. In four
  90 s runs at 6/4/4/6 ms, client FPS was 159.83/178.86/175.71/175.29.
  In 38 matched intervals per arm at 466–471 MHz it was
  173.62/168.97/168.49/170.29. Retain the original policy.
- Clock and FPS moved together on Metal. A1 went from 805 MHz and
  232 FPS in minute two to 391 MHz and 163 FPS in minute ten.
  These readings cannot establish why the clock changed. Avoid
  busy-looping or submitting dummy work to force clocks higher.

## Reproduction

Use the [private build and IOReport sampler](TASK-280-macos-stalls.md#replay)
with WIRED_TEST_QUIET=1. Run phase matched for ABBA and guard for
the two/three-image split checks. Use mac_frequency.py 600 followed by
the four ABBA paths and --quiet for the final table.

Preflight discards the cumulative reading, then requires five samples
with mean host CPU ≤15%, peak ≤20% and GPU ≤30%. Accepted CPU means
were 14.21/13.94/14.76/14.59%, GPU maxima 24/23/27/26%. Other jobs
including a headless server were left alone. Whole-run host CPU including
Wired averaged 18.64/20.71/20.67/18.66%. Full results include all
intervals. The final table filters host CPU ≤20% before matching complete
sensor intervals without reuse, same thermal state, within 3 °C of A1
and max/min GPU frequency ≤1.03. This selects part of each run and
does not hold clocks fixed. 00/03 are Metal, 01/02 MoltenVK. Times in ms.

## AC endurance measurements

|Trial|Client FPS|Receipts/s|Intervals|P50/95/99/99.9/max ms|SD|Step|≥8 ms|Motion n/mean/P99|Mouse1 n/mean/P99|
|---|---|---|---|---|---|---|---|---|---|
|00|185.37|185.37|111221|5.168/8.468/10.657/13.827/17.375|1.87451|1.577|9952|29900/13.3093/21.0117|1196/14.3527/21.6681|
|01|213.118|212.28|127870|4.443/6.592/8.745/13.593/16.454|1.17054|0.349|2153|29648/22.7121/38.1874|1191/20.8105/37.3086|
|02|209.346|208.45|125607|4.538/6.759/8.932/14.212/23.977|1.2353|0.353|2506|29610/23.0208/38.7824|1178/25.632/38.127|
|03|174.48|174.48|104688|5.538/8.75/11.107/14.171/20.948|1.86489|1.653|11741|29900/14.0148/22.8585|1196/14.5541/23.2608|

|Trial|Motion P99 per minute|Mouse1 P99 per minute|Unmatched move/press|Zero/missing/incomplete/ambiguous|
|---|---|---|---|---|
|00|20.2217 / 21.7888 / 19.5949 / 20.3438 / 20.7686 / 20.4141 / 21.8877 / 22.0388 / 21.0003 / 21.2576|21.5253 / 20.5238 / 18.9828 / 21.4807 / 20.8633 / 20.8133 / 25.9086 / 20.4587 / 21.3686 / 21.6681|0/0|0/0/0/0|
|01|37.9841 / 36.2803 / 36.6247 / 35.581 / 35.5052 / 43.5652 / 40.87 / 36.8592 / 49.4967 / 37.4605|37.3198 / 34.7846 / 37.2654 / 37.2481 / 34.7333 / 51.5155 / 37.207 / 34.9232 / 43.2236 / 36.0595|252/5|0/0/0/1012|
|02|69.8588 / 36.8384 / 36.159 / 38.8047 / 44.4461 / 36.7649 / 37.0784 / 42.4013 / 35.935 / 35.6884|77.8595 / 34.8637 / 37.1631 / 38.127 / 38.4203 / 36.1043 / 38.074 / 37.6248 / 36.0572 / 34.5993|290/18|0/0/0/1076|
|03|31.8257 / 21.9243 / 21.0415 / 19.8674 / 20.6286 / 21.0047 / 20.3431 / 22.38 / 20.1289 / 20.4716|24.3523 / 23.4986 / 20.8658 / 23.2608 / 22.7238 / 20.8142 / 20.7557 / 22.7538 / 22.2555 / 22.0333|0/0|0/0/0/0|

|Trial|Minute means, MHz / °C / FPS|FPS correlation with MHz / °C|
|---|---|---|
|00|675/65.0/217.41, 805/68.1/232.1, 612/69.1/222.42, 464/68.8/188.23, 424/68.0/175.07, 401/67.5/167.23, 389/67.1/161.69, 392/66.8/163.37, 390/66.6/162.46, 391/66.7/163.25|0.916 / 0.181|
|01|606/66.7/214.75, 490/66.6/210.91, 432/66.3/199.74, 451/66.2/207.29, 486/66.2/210.7, 549/66.3/213.69, 524/66.5/210.04, 482/66.7/212.61, 688/66.5/227.01, 606/66.1/224.63|0.77 / -0.024|
|02|630/66.1/207.4, 554/66.0/216.04, 422/66.2/199.0, 565/66.2/214.33, 548/66.4/214.92, 493/66.3/212.24, 489/66.4/208.35, 476/66.4/204.79, 483/66.5/209.67, 456/66.4/206.65|0.758 / -0.134|
|03|483/65.7/144.63, 414/65.8/166.89, 411/65.8/170.29, 457/66.2/186.14, 459/66.4/187.19, 458/66.4/186.36, 424/66.9/175.24, 427/66.6/175.79, 425/66.5/175.61, 424/66.4/175.19|0.65 / 0.13|

|Trial|Windows|MHz|°C|FPS|Frame P99|Motion n/mean/P99|Mouse1 n/mean/P99|
|---|---|---|---|---|---|---|---|
|0|146|416|67.6|171.61|11.459|7172/14.2528/21.8547|297/15.3424/24.5334|
|1|146|424|66.4|199.22|9.009|7447/23.7249/38.1571|295/22.076/37.3198|
|2|146|419|66.3|196.61|9.338|7415/23.7276/38.6545|283/26.4386/38.1205|
|3|146|417|66.2|166.32|11.669|7446/14.837/24.143|296/15.2955/23.6755|
