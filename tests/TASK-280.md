# TASK-280 · Native Windows presentation latency

In progress. This is the tracked handoff for the Windows agent. Update this
file with the revision tested, results, limitations and next experiment.
The local backlog directory does not travel with Git.

## Next run on Windows

- [ ] Pull main with `git pull --ff-only origin main`. Record `git rev-parse HEAD`.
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
py -3 tests/shadow-cache-benchmark.py build/wired.x64.exe C:/Wired/test-home build/api-abba --install C:/Wired/test-install --renderer-abba --presentmon C:/Wired/tools/presentmon/PresentMon-2.6.1-x64.exe
```

- [ ] Leave Wired focused for all four trials (over 40 minutes).
  A1 and A2 use synchronous Vulkan. B1 and B2 use native OpenGL.
  Order is A1, B1, B2, A2. Each measures 600 seconds at a 250 FPS target
  on arena1 with a warm GPU cache, four moving lights, two shadow slots,
  borderless desktop and swap interval zero. Keep image quality unchanged.
  Use comparable small mouse movements in each run for input samples.
  Inspect the final PNGs for camera drift and rendering discrepancies.
  For a fixed camera control, repeat without `--presentmon` in a new folder.
- [ ] Report all four JSONs separately below. Include render FPS,
  frame P95/P99/P99.9 in ms, displayed FPS, dropped presents, mean and
  median present-to-display, mean input-to-display and input sample count.
  Compare A1 vs A2 for drift before interpreting the API difference.
  Check the raw CSV for GPU completion timestamps and separate completion
  from display where supported. Keep raw traces, logs and images local.
  Missing ETW data, `etw_error` or null input means unavailable.
  If OpenGL has incomplete ETW events, inspect the session log and
  swapchain identifiers before drawing latency conclusions.
- [ ] Evaluate mean input-to-display below 6 ms at 250 FPS. ETW estimates
  event age at display, with no proof of which event affected a pixel.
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

Pending native Vulkan and OpenGL ABBA.
