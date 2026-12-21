# TASK-280 · Metal TAA and world submission

December 21, 2026. M4 Max, macOS 27.0.1, base b34b5de03.

## Findings

Metal allocated one uniform packet per scene batch but consumed another
packet for each entity redrawn into the TAA effect mask. Culled world
batches could hide the overrun. On arena9, the original run logged 4992
taa-effect-mask failures. Rebinding each immutable scene packet by its
one-based slot eliminated these failures and a 4096-byte copy per replay.
The slot belongs to the current frame. Keep separate fog and depth bindings.

The installed package lacked arena9 surfaces and sky textures. The release
Metal world was still black after the packet fix. A private local full-data
profile rendered it with a debug Metal module. Release material cooking
rejected bouncepad01_block17. No installed data or fallback rules changed.

Reviewed 12 s Wired window captures at up to 60 Hz, 640×360. Ranked 16×16
tiles in x=[16,400), y=[72,280) by pixels whose middle green sample differed
from both neighbors by >32 while the neighbors differed by <10. In arena7
the largest counts were 48 Metal and 64 Vulkan across 704 and 718 triplets.
No repeat of the arena1 floor jump was evident in the inspected frames.
This screen-space check can miss brief or moving defects. In arena9 the Metal
peak coincided with muzzle flash. MoltenVK showed a large gray polygon at
frame 397 between clear frames while firing. Reproduce separately with the
same weapon and camera before attributing it to shadows. Spawn views differed.

The 08:33:25 crash matches the fire1 client log by timestamp and instruction address
in the MoltenVK callback. Two images, split off. Thread 2 hit SIGSEGV in
objc_msgSend inside MVKPresentableSwapchainImage::presentCAMetalDrawable
while the main thread slept in NET_Sleep. Object lifetime remains unproven.
Keep three images for MoltenVK. No crash occurred during the completed ABBA.

## Decision

The tables below cover the combined candidate, including narrow world
texture and sampler binding ranges. Reverted that part. Compared with
[the prior series](TASK-280-macos-visibility.md), 100 disjoint seconds per
leg matched across eight legs at 367–369 MHz. Metal went from 147.86/143.77
to 143.33/142.31 FPS and frame P99 from 12.465/13.375 to 13.804/13.739 ms.
Unchanged Vulkan also slowed from 183.21/180.97 to 180.13/178.78 FPS.
There is no demonstrated speedup or isolated cause. A subsequent TAA-only
series stopped after one Metal leg (146.772 FPS, 16.853 ms frame P99,
19.363/19.276 ms mean motion/press). Exclude it from ABBA.

Release rebuild succeeded. 56 Python checks passed. Four of six Metal
contracts passed. Existing runtime shader compilation policy and
OrderedSkyProjection radiance revision failures remain open.

## Protocol

Same [SDL replay](TASK-280.md#macos-sdl-replay), arena1, 2560×1440, AC,
250 FPS cap, all four controls on, weapon 2, HUD, four radius-800 lights,
two shadow slots. Four focused 600 s legs, Metal 00/03 and MoltenVK 01/02.
No screen recording during timing. Latencies in ms use presentedTime or
VK_GOOGLE_display_timing. Receipts/s can exceed the 120 Hz panel rate.
Physical drops and photon time remain unknown. Last table matches one-second
intervals without reuse, CPU ≤20%, GPU spread ≤3%, equal thermal state,
temperature within 3 °C of the anchor. Neither backend met both targets.

## AC endurance measurements

|Trial|Client FPS|Receipts/s|Intervals|P50/95/99/99.9/max ms|SD|Step|≥8 ms|Motion n/mean/P99|Mouse1 n/mean/P99|
|---|---|---|---|---|---|---|---|---|---|
|00|162.701|162.7|97619|6.026/10.43/14.006/18.156/26.71|2.47382|1.356|18809|29898/16.2517/36.294|1196/16.6088/38.8176|
|01|173.91|171.46|104346|5.683/7.098/7.985/9.12/12.867|0.78025|0.335|1019|29013/28.5562/36.8301|1164/28.7459/36.5833|
|02|169.713|167.41|101827|5.729/7.608/8.893/11.991/14.595|0.93359|0.348|3330|29072/29.0848/41.5634|1167/28.9814/42.3636|
|03|145.636|145.63|87381|6.745/10.39/13.893/16.715/23.075|2.09955|1.568|19710|29900/17.024/27.7189|1196/17.8472/28.1867|

|Trial|Motion P99 per minute|Mouse1 P99 per minute|Unmatched move/press|Zero/missing/incomplete/ambiguous|
|---|---|---|---|---|
|00|18.311 / 18.1029 / 27.0799 / 48.555 / 30.5419 / 26.6257 / 23.8567 / 22.6717 / 23.4309 / 26.8877|17.2987 / 18.436 / 26.2824 / 50.7694 / 29.4 / 24.7391 / 23.8029 / 21.1112 / 23.2304 / 23.2331|2/0|0/0/0/0|
|01|36.1582 / 37.1857 / 36.1633 / 36.1507 / 36.7982 / 36.116 / 36.0936 / 41.5135 / 35.9025 / 40.2062|32.544 / 32.5282 / 32.5119 / 32.4937 / 37.1623 / 32.4583 / 32.4402 / 45.8832 / 34.5717 / 36.5389|887/32|0/0/0/2946|
|02|48.5247 / 43.2091 / 42.518 / 46.8473 / 40.1581 / 37.4765 / 36.4541 / 37.3815 / 42.4144 / 36.2317|50.7176 / 42.3636 / 42.028 / 44.0644 / 37.4918 / 35.4795 / 37.4494 / 36.428 / 41.5818 / 33.2331|828/29|0/0/0/2764|
|03|37.1484 / 30.1672 / 25.1647 / 29.343 / 23.434 / 22.2671 / 28.2899 / 27.2892 / 23.7088 / 23.0115|45.3781 / 29.6756 / 25.7687 / 26.3074 / 24.205 / 22.2541 / 26.2152 / 25.6673 / 23.3324 / 23.8036|0/0|0/0/0/0|

|Trial|Minute means, MHz / °C / FPS|FPS correlation with MHz / °C|
|---|---|---|
|00|1433/65.5/241.52, 1124/73.5/241.65, 576/73.5/184.09, 339/69.0/102.07, 350/66.0/124.69, 358/65.5/137.81, 368/65.6/146.12, 374/65.8/149.8, 378/66.0/150.85, 375/66.0/147.82|0.897 / 0.368|
|01|503/66.7/199.34, 353/66.8/173.28, 349/66.5/169.37, 350/66.3/168.44, 351/66.1/168.79, 353/66.1/171.56, 356/66.2/172.79, 358/66.1/171.66, 357/66.4/173.68, 353/66.4/169.05|0.808 / -0.028|
|02|438/66.4/175.73, 345/66.3/167.58, 354/66.1/161.64, 358/66.1/165.52, 351/66.2/166.15, 353/66.2/169.33, 356/66.3/172.49, 358/66.5/172.94, 355/66.6/171.33, 358/66.5/174.22|0.657 / 0.003|
|03|448/65.7/131.49, 370/65.7/142.07, 374/65.8/148.61, 379/66.0/147.73, 381/66.0/151.5, 379/66.1/151.53, 368/66.2/142.38, 369/65.9/141.97, 374/65.9/148.51, 374/65.9/149.36|0.675 / -0.05|

|Trial|Windows|MHz|°C|FPS|Frame P99|Motion n/mean/P99|Mouse1 n/mean/P99|
|---|---|---|---|---|---|---|---|
|0|228|357|66.1|134.3|14.941|11582/18.6995/35.2329|456/18.9328/37.2144|
|1|228|358|66.4|174.02|7.854|11201/28.5442/36.1926|452/28.8101/33.0869|
|2|228|358|66.3|173.61|8.304|11487/28.5617/37.4443|443/28.3556/37.5625|
|3|228|361|65.9|139.8|13.786|11580/17.6053/27.3414|468/18.5684/28.3943|
