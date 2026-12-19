# TASK-280 follow-up · Cross-platform renderer profiling with RenderDoc

In progress. Investigate the OpenGL GPU saturation and visual differences in
[TASK-280](TASK-280.md). Identify the costly passes and verify any
improvement in normal gameplay with the capture tools detached.

## Test matrix

| Platform | Wired backends | Evidence |
|---|---|---|
| Windows | Vulkan, native OpenGL 4.6 | RenderDoc frames, separate PresentMon ETW and client traces |
| Linux | Vulkan, native OpenGL 4.6 | RenderDoc frames and separate client and GPU timing traces |
| macOS | Metal, MoltenVK where available | Compare against Xcode GPU captures and existing presentation telemetry |

Start on the same RTX 4070 Ti in Windows and Linux where possible. Record
the actual render device and display adapter separately. Include driver,
OS, build SHA, cache state, resolution, refresh, VRR, AA, HDR and swap
policy. Follow the [RenderDoc platform and API support list](https://github.com/baldurk/renderdoc).
Record unavailable combinations explicitly.

## Work and acceptance criteria

- [ ] Reproduce arena1 with the TASK-280 settings, fixed camera, no mouse,
  four moving lights and two shadow slots. Start at 1280 × 720 before
  switching to the test output. Match the light animation frame and
  warm the material and light caches before capturing.
- [ ] Capture a representative frame per supported backend on Windows
  and Linux. Compare the torch, arch floor and pickups at the same
  exposure. Inspect sRGB conversion, material bindings, shadow reuse,
  render targets, overdraw, barriers and postprocessing. Record pass and
  draw counts and available GPU timings with the capture event ranges.
- [ ] Rank measured costs per backend. Test one change at a time and
  repeat the same capture to explain how it affected GPU work. Retain
  image quality, compare fixed-camera PNGs and report any regressions.
- [ ] With RenderDoc detached, run short timing checks, including the
  Windows ETW probe. Confirm displayed frames and input samples before
  longer latency experiments. Compare equivalent baseline and candidate
  runs for FPS, frame P95/P99/P99.9, GPU completion, drops and display
  latency where available. Keep uncapped throughput separate from the
  250 FPS latency target. Check drift with ABBA.
- [ ] Publish the findings and remaining bottlenecks here. Keep raw
  captures, images and traces local. Document the hardware and timing
  source for each result and distinguish replay measurements from live
  presentation.

## Windows captures · 2026-12-19

Local CLANG64 Release builds at `107b36a39510` plus TASK-280 work.
Same arena1 profile as the 250 FPS comparison, RTX 4070 Ti, 610.88,
2560 × 1440 borderless at 240 Hz. Windows previously assigned the
active display to AMD. Both Wired backends reported NVIDIA in detached
tests. RenderDoc replay used NVIDIA. A temporary client command triggered
capture at step 75 of the moving light sequence after 500 warm-up frames,
with fixed time, fixed camera and input off. The Vulkan startup capture
was disabled in the capture build only. Local evidence lives under
`build/rd280/{base,opt1,opt2,opt3}`. Use the median of three RenderDoc
EventGPUDuration readings per event. These are replay costs, subject
to timestamp granularity and replay overhead.

### OpenGL frame 873

- The original frame had 2,203 actions, including 2,180 indexed draws.
  The 16 leading sky draws at EIDs 183–603 summed to 4.061 ms. EID 407
  alone took 1.446 ms. Pipeline inspection showed SkyMaterial with two
  stages. The scene shaded the background before drawing walls over it.
- In opt1 the opaque depth-writing run precedes the leading sky. Sky
  uses clear depth with depth writes off. EIDs 27066–27486 summed to
  0.080 ms for the same 16 draws. Blended draws retain their order.
  The distant-world path retains its separate depth clear and sky order.
- Opt2 culled conservative surface spheres outside the jittered view,
  leaving 733 indexed draws. Opt3 also applied the frontend BSP visibility
  result, leaving 658 indexed draws and 681 actions. Shadow casters still
  use the full geometry. The largest remaining replay costs were temporal
  resolve (EID 8510, 0.358 ms) and motion (8490, 0.152 ms).

### OpenGL spawn view after primary fire

With the camera at spawn, six visible sky draws dominated frame 987.
The material uses two cloud layers with scroll followed by scale. The
first replaces the background and the second adds to it. Replay used
the median of three GPU duration readings per draw on the RTX 4070 Ti.

| Local capture | Sum of EIDs 5215, 5243, 5271, 5299, 5327, 5355 |
| --- | ---: |
| aimbase | 1.275 ms |
| aimopt2, shader branch | 0.855 ms |
| aimopt3, program selected per draw | 0.032 ms |

All three captures contained 887 actions. The selected program shares the
cloud UV and display functions with the translated shader. Other material
programs, physical blends and atlas layers retain the general path. Replay
timings exclude presentation. The two leading remaining dispatches in
aimopt3 took 0.353 and 0.151 ms.

The fixed-time spawn view with HUD, weapon and firing off matched the
earlier pace4 DLL byte for byte (PNG SHA-256 prefix `a47a894f3788`).
With firing, HUD and weapon on, differences were confined to the central
68 × 40 pixel rectangle. This second comparison does not prove exact
equivalence.

### Vulkan spawn view after primary fire

The embedded capture trigger changed the output path to
`build/wn_capture_frame971.rdc`. NVIDIA replay returned 518 actions and
457 durations. Median GPU times over three queries were 0.275 ms each
for particle integration (EID 19, 256 workgroups) and temporal resolve
(3837). Drawing the full 16,384 particle slots cost 0.070 ms (3790).
The child dispatch at EID 30 had zero workgroups. The associated fill,
finalization and telemetry copy took only 0.005 ms combined. The candidate
skips these operations until a profiled spawn can produce child events.
It retains the full integration and draw ranges, slot rotation and barriers.
There was no measurable improvement in aggregate particle time in aim90g
(0.328 ms versus 0.322 ms in aim90d over the last 107 full GPU buckets).

### Vulkan frame 857

- EID 18 integrated all 16,384 particle slots in 0.320 ms before the
  first spawn. EID 2815 drew 16,384 instances in 0.084 ms. Opt1 defers
  compute and drawing until spawning begins. After that point GPU-spawned
  children can keep the pool active independently of CPU submissions.
  Detached 200-frame GPU traces showed about 1.70 → 1.28 ms total.
- Opt3 removed three 4,096-instance decal draws from the empty scene.
  New decals extend the drawn range up to the highest written slot.
  The range stays valid when the allocation cursor wraps. Scene depth
  copying still happens before checking the count. The original 416
  actions fell to 406. Temporal resolve (EID 2819, 0.283 ms) and the
  20 × 12 dispatch (148, 0.100 ms) were the largest remaining events.

Within each API, the exported presented PNG matched the original byte
for byte at every captured step (OpenGL SHA-256 prefix `2d0ba99a3f73`,
Vulkan `1fc154e27e26`). This covers one scene and camera angle only.
Check open sky, moving portals, first spawn, child emitters and decal
wrap in further gameplay tests. Linux and macOS remain open.
