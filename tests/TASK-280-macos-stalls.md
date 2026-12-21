# TASK-280 · macOS stalls and frequency matching

December 21, 2026. Base 2f77659c1. Same M4 Max, 120 Hz screen,
2560×1440 window backing, arena1, HUD, weapon 2, graphics settings
and SDL-to-presentation receipt rules as the [replay](TASK-280.md#macos-sdl-replay).
No changes to production defaults. The private client adds thread CPU
and slot/acquire timing. GPU queries ran only in a separate diagnostic.

## Stall attribution

The old 122.814 ms uncapped interval has no per-frame fence or GPU
evidence. Its command-to-submit wall time was 122.492 ms. Two 90 s
uncapped trials failed to reproduce that extreme.

- With queries off, the worst 17.620 ms interval included 16.383 ms in
  slot wait/reset and command recycling, 0.033 ms in acquire and 1.123 ms
  of command-to-submit thread CPU. These measures overlap.
- With queries on, 22,597 intervals had a mean first-to-last GPU
  timestamp span of 2.545 ms, P99 3.983 and max 4.591. The worst
  client interval was 15.237 ms, including 14.303 ms in slot handling.
  Frame 6360, two submissions before 6362, had a 1.855 ms GPU span.
  Query spans exclude time before the first timestamp and after the last.
  They do not distinguish driver queueing, scheduler delay or compositor
  backpressure. Never substitute a GPU timestamp for presentation.
- In B1, 72.559 of 75.557 ms went to slot handling, with 0.062 ms
  acquire and 2.749 ms thread CPU. A separate 72.926 ms frame spent
  only 2.209 ms from command to submit. In B2, 21.562 of 24.133 ms
  went to slot handling. Metal A1 spent 49.285 ms before sampling
  in its 51.353 ms interval. A2 spent 14.284 of 18.352 ms in acquire.
  A scheduler trace around a long wait is still needed.

## Rejected experiments

Two synchronous images with split present enabled produced a 117.974 ms
frame including 69.482 ms in slot handling, 0.031 ms acquire and 3.293 ms
thread CPU. The next trial crashed in MoltenVK presentCAMetalDrawable
while Metal copied a block. This stack does not establish the cause.
Reject this combination and keep split off for this protocol.

A second four-run test attempted to switch the fence worker off. Apple
already compiles the direct wait. All four were two-image controls,
so discard the worker comparison. Mean active clocks were 1008, 665,
438 and 449 MHz with 242.57, 220.78, 184.30 and 188.31 FPS. Comparing
only the last two with B1/B2 gives 69 matched windows each at 403–413 MHz.
Two images averaged 18.07–18.33 ms motion vs 26.67–27.31 for three.
Frame P99 was 9.23–9.30 vs 7.25–10.91 ms. Different run lengths and
order make this exploratory. No reliable P99 fix. Leave controls intact.

## Reading the tables

00/03 are Metal A1/A2, 01/02 MoltenVK B1/B2 with three images. Each
ran for 600 s at cap 250 with flags 1111 on AC. Two interrupted B1
attempts were discarded for focus loss. The remaining three ran under
caffeinate -di. Order was preserved across the gap. Background load
was uncontrolled. Receipts/s counts distinct OS presentation times,
not physical refreshes. Physical drops are unknown. Ambiguous timestamps
are excluded. Input times are in ms. Minutes use scheduled input offsets.

The last table uses complete ~1 s IOReport intervals, matched greedily
without reuse by active MHz (max/min ≤1.03), same thermal state and
within 3 °C of A1's PMU maximum. Frequencies are estimated from M4 Max
state residency. No frequency lock. Mean clocks describe the selected
intervals only. Correlations use all complete windows per trial.
Partial intervals at boundaries are excluded only in these sensor
analyses. Temperature correlations have opposite signs for Metal.
The data do not isolate thermal throttling.

## AC endurance measurements

|Trial|Client FPS|Receipts/s|Intervals|P50/95/99/99.9/max ms|SD|Step|≥8 ms|Motion n/mean/P99|Mouse1 n/mean/P99|
|---|---|---|---|---|---|---|---|---|---|
|00|172.542|172.54|103525|5.625/9.024/11.785/15.081/51.353|1.99166|1.769|13084|29872/14.9431/26.4994|1196/13.9203/25.8782|
|01|184.223|182.7|110533|5.298/6.787/12.042/33.33/75.557|2.04298|0.349|2744|28416/27.4374/42.5994|1179/27.6198/46.5522|
|02|199.42|197.61|119651|4.943/6.139/6.953/12.06/24.133|0.72387|0.322|546|29305/26.1788/35.8619|1188/25.8359/36.1367|
|03|176.614|176.61|105967|5.477/8.511/11.242/14.057/18.352|1.77014|1.488|9344|29900/13.8474/22.2943|1196/13.3931/22.1157|

|Trial|Motion P99 per minute|Mouse1 P99 per minute|Unmatched move/press|Zero/missing/incomplete/ambiguous|
|---|---|---|---|---|
|00|26.8726 / 27.1044 / 24.3899 / 26.5201 / 27.5199 / 27.0073 / 26.6724 / 25.6506 / 25.9378 / 26.3443|25.8782 / 29.0601 / 23.7736 / 27.3034 / 25.8862 / 25.138 / 23.6802 / 26.2083 / 25.1192 / 23.8425|28/0|0/0/0/0|
|01|51.232 / 46.989 / 37.962 / 35.3244 / 35.6314 / 49.5736 / 44.6238 / 37.2433 / 35.7128 / 47.6148|48.7827 / 51.3701 / 38.2999 / 34.8765 / 36.4423 / 69.6582 / 60.4605 / 35.91 / 38.5336 / 42.0316|1484/17|0/0/0/1824|
|02|51.563 / 39.0394 / 33.6676 / 33.1193 / 33.6342 / 33.2747 / 33.9056 / 33.8257 / 34.5226 / 33.5202|52.8967 / 39.1331 / 34.0143 / 32.9816 / 32.9675 / 32.9416 / 33.9048 / 32.8948 / 33.8675 / 32.852|595/8|0/0/0/2168|
|03|27.7685 / 21.2687 / 21.0423 / 20.5407 / 20.9596 / 21.7654 / 21.1132 / 20.5814 / 20.6406 / 21.4614|23.9688 / 22.2565 / 18.1873 / 17.9559 / 19.8901 / 19.6492 / 19.471 / 17.8168 / 20.7881 / 18.0608|0/0|0/0/0/0|

|Trial|Minute means, MHz / °C / FPS|FPS correlation with MHz / °C|
|---|---|---|
|00|545/68.7/157.86, 592/68.4/190.81, 514/68.3/185.94, 576/69.1/173.88, 562/69.2/172.36, 547/68.9/172.01, 501/67.7/171.61, 500/68.6/166.7, 513/69.0/167.41, 508/68.7/167.34|0.441 / -0.236|
|01|485/69.3/181.97, 458/69.2/191.85, 400/68.5/188.69, 368/68.8/181.63, 372/68.9/182.93, 439/69.0/177.99, 401/68.5/182.36, 378/67.9/181.78, 401/67.5/190.7, 382/68.2/182.44|0.189 / -0.035|
|02|374/68.4/174.03, 412/68.2/196.19, 416/67.4/203.11, 417/67.3/204.71, 418/67.4/204.07, 427/67.4/207.25, 411/67.8/201.34, 411/67.7/201.66, 405/67.3/198.52, 419/67.4/203.98|0.843 / -0.332|
|03|474/66.6/146.7, 458/66.3/176.16, 465/66.8/182.93, 482/66.9/187.77, 451/66.9/177.87, 457/67.0/180.47, 437/67.1/173.25, 461/67.0/181.92, 452/67.2/178.62, 458/67.0/180.62|0.494 / 0.234|

|Trial|Windows|MHz|°C|FPS|Frame P99|Motion n/mean/P99|Mouse1 n/mean/P99|
|---|---|---|---|---|---|---|---|
|0|106|446|68.4|160.7|12.154|5312/15.3033/25.681|218/14.4151/25.1192|
|1|106|450|68.7|191.22|16.157|5076/26.6676/45.8732|217/27.0608/48.7827|
|2|106|449|67.5|214.27|6.333|5420/24.4755/32.987|220/24.1549/33.8675|
|3|106|447|66.9|172.89|11.444|5256/14.0952/21.9827|219/13.7618/20.7563|

## Replay

From the configured Ninja build, rebuild the private probe with
`python3 -B ../tests/mac_probe_build.py`. Point WIRED_TEST_SENSOR at
the local IOReport sampler taking duration in seconds and emitting
CSV beginning with ns,mhz,temp,thermal (CLOCK_UPTIME_RAW nanoseconds).
Use `caffeinate -di python3 -B ../tests/mac_benchmark.py matched LABEL`.
Use fresh labels and WIRED_TEST_FIRST=1 to resume after A1. Use spike
and gpu for the 90 s uncapped diagnostics. Pass the duration and trial
directories in order to mac_stalls.py and mac_frequency.py. Logs, the
device-specific sampler and binary captures remain local.
