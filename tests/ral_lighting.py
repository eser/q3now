#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Hidden Arena7 comparison. Requires the native benchmark client, web build and ffmpeg.

python3 tests/ral_lighting.py --engine build/wired.arm64 --scale 2 --chrome chrome-headless-shell
For split hosts use --apis vulkan metal webgpu, then --apis vulkan opengl
on the second host. Each invocation requires its own Vulkan reference.
"""
import argparse
import json
import re
import runpy
import statistics
import struct
import subprocess
from pathlib import Path

bench = runpy.run_path(str(Path(__file__).with_name("ral-gpu-benchmark.py")))
APIS = ("vulkan", "metal", "opengl", "webgpu")
# 720p crops exclude the ticking clock. Limits are per-channel mean shift
# and mean absolute pixel error in 8-bit screenshot space.
REGIONS = {
    "name": ((460, 17, 660, 47), 2, 4),
    "wall": ((394, 160, 534, 377), 3, 6),
    "torch": ((310, 220, 390, 330), 2, 2.5),
    "flame": ((328, 180, 373, 222), 2, 2.5),
    # The broad crop can hide a dim flame core behind a brighter wall.
    "flame_core": ((328, 222, 373, 258), 3, 3),
    "torch_right": ((889, 280, 944, 333), 2, 2),
    "flame_right": ((895, 212, 939, 279), 4, 4),
    "fog": ((103, 404, 394, 444), 2, 2),
    "lava": ((185, 518, 460, 636), 4, 7),
    "corpse": ((608, 266, 665, 360), 5, 10),
}


def decode(path):
    if struct.unpack(">II", path.read_bytes()[16:24]) != (1280, 720):
        raise ValueError(f"Expected 1280x720 physical pixels in {path}")
    data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-frames:v", "1",
                                    "-f", "rawvideo", "-pix_fmt", "rgb24", "-"])
    if len(data) != 1280 * 720 * 3:
        raise ValueError(path)
    return data


def crop(data, rect):
    x, y, right, bottom = rect
    return b"".join(data[(i*1280+x)*3:(i*1280+right)*3] for i in range(y, bottom))


def shadow_contrast(frame):
    # The ten-pixel strip immediately below the stone joint must stay darker
    # than both neighbours. Whole-crop means can hide a flattened transition.
    def red(y):
        strip = crop(frame, (285, y, 455, y + 10))[::3]
        return sum(strip) / len(strip)
    return (red(380) + red(400)) / 2 - red(390)


def compare(reference, candidate):
    result = {}
    for name, (rect, bias, error) in REGIONS.items():
        a, b = crop(reference, rect), crop(candidate, rect)
        shift = [(sum(b[i::3])-sum(a[i::3])) / len(a[i::3]) for i in range(3)]
        mae = sum(abs(x-y) for x, y in zip(a, b)) / len(a)
        result[name] = dict(delta_rgb=shift, mae=mae,
                            passed=max(map(abs, shift)) <= bias and mae <= error)
    expected = shadow_contrast(reference)
    actual = shadow_contrast(candidate)
    result["torch_shadow"] = dict(reference=expected, actual=actual,
                                  passed=expected > 15 and abs(actual - expected) <= 4)
    return result


def pass_profile(log):
    """Read only the settled interval between full benchmark buckets.

    Metal callbacks also cover loading and shutdown. Never add stage samples
    to the parent GPU time or count unsampled passes as zero.
    """
    boundaries = list(re.finditer(r"frame intervals v1: bucket=\d+", log))
    if len(boundaries) < 2:
        return {}
    window = log[boundaries[0].end():boundaries[-1].start()]
    samples = {}
    for name, ns in re.findall(r"\bVK_PASS (\w+) (\d+)", window):
        samples.setdefault(name, []).append(int(ns))
    for name, layer, ns in re.findall(r"\bMETAL_PASS (\w+) (\d+) (\d+) \d+", window):
        samples.setdefault(f"{name}/{layer}", []).append(int(ns))
    return {key: dict(samples=len(values), median_ms=statistics.median(values) / 1e6,
                      mean_ms=statistics.mean(values) / 1e6)
            for key, values in samples.items()}


def frame_count(raw):
    count = int(raw)
    if count <= 0 or count % 200:
        raise argparse.ArgumentTypeError("Use a positive multiple of 200 frames")
    return count


def async_present_profile(log, frames):
    rows = re.findall(r"opengl async present v1: frames=200 swap_us=(\d+) wait_us=(\d+)", log)
    if not rows or len(rows) * 200 != frames or "OpenGL async swap failed" in log:
        raise ValueError("Incomplete asynchronous OpenGL presentation")
    # The worker runs concurrently. The main thread's join is part of EndFrame.
    result = dict(frames=frames, **{key: sum(map(int, lane)) / (1000 * frames)
                  for key, lane in zip(("swap_ms", "wait_ms"), zip(*rows))})
    # Older renderers report means only. Never treat missing peaks as zero.
    if "max_swap_us=" in log or "swap_gt4ms=" in log:
        peaks = re.findall(r"opengl async present v1: frames=200 swap_us=\d+ wait_us=\d+ "
                           r"max_swap_us=(\d+) max_wait_us=(\d+) swap_gt4ms=(\d+) wait_gt4ms=(\d+)", log)
        if len(peaks) != len(rows):
            raise ValueError("Incomplete OpenGL presentation peaks")
        swap, wait, slow_swap, slow_wait = (list(map(int, lane)) for lane in zip(*peaks))
        if max(slow_swap + slow_wait) > 200:
            raise ValueError("Invalid OpenGL presentation count")
        result.update(max_swap_ms=max(swap) / 1000, max_wait_ms=max(wait) / 1000,
                      swap_gt4ms=sum(slow_swap), wait_gt4ms=sum(slow_wait))
        # Retain the distribution across equal 200-frame windows. A burst
        # in one window can dominate a whole run's slow swap count.
        result.update(swap_stall_buckets=sum(n > 0 for n in slow_swap),
                      max_swap_stalls_per_200=max(slow_swap))
    cpu = re.findall(r"frame trace \(200f\): bucket=\d+ count=200 valid=200 "
                     r"cpu_work_total=(\d+)us scr_end_total=(\d+)us", log)
    if cpu:
        if len(cpu) != len(rows):
            raise ValueError("Incomplete OpenGL CPU timings")
        work, end = zip(*cpu)
        result.update(cpu_work_ms=sum(map(int, work)) / (1000 * frames),
                      end_frame_ms=sum(map(int, end)) / (1000 * frames))
    # Compare presentation stalls against complete frame intervals. A short
    # join alone can also mean the driver blocked earlier in the next frame.
    intervals = re.findall(r"frame intervals v1: bucket=(\d+) count=(\d+) invalid=(\d+) "
                           r"total_ns=\d+ max_ns=(\d+) gt4ms=(\d+)", log)
    if intervals:
        if len(intervals) != len(rows):
            raise ValueError("Incomplete frame interval coverage")
        for index, (bucket, count, invalid, _, slow) in enumerate(intervals, 1):
            expected = 199 if index == 1 else 200
            if int(bucket) != index or int(count) != expected or int(invalid) or int(slow) > expected:
                raise ValueError("Invalid frame interval bucket")
        result.update(max_interval_ms=max(int(r[3]) for r in intervals) / 1e6,
                      intervals_gt4ms=sum(int(r[4]) for r in intervals))
    return result


def gl_display_path(log):
    """Compare Windows adapter IDs at GL startup, without inferring scanout mode."""
    paths = re.findall(r"OpenGL display path v1: render=([0-9a-f]{16}) "
                       r"source=([0-9a-f]{16}) target=([0-9a-f]{16})\b", log)
    if not paths or any(int(device, 16) == 0 for row in paths for device in row):
        return None
    devices = re.findall(r"Wired native OpenGL RAL: registration ready .*? device=(.+?) driver=", log)
    return dict(devices=sorted(set(devices)),
                same_adapter=all(render == source == target for render, source, target in paths),
                paths=[dict(render=r, source=s, target=t) for r, s, t in sorted(set(paths))])


def gl_output_matches(display, gpu):
    return bool(display and display["same_adapter"] and display["devices"] and gpu.strip()
                and all(gpu.casefold() in name.casefold() for name in display["devices"]))


def swap_under_budget(profile):
    # Peaks are truncated to whole microseconds. 4000 us itself is out of budget.
    return (profile.get("max_swap_ms", 4) < 4 and profile.get("swap_gt4ms") == 0)


def capture(args, api, folder):
    folder.mkdir(parents=True, exist_ok=True)
    for name in ("frame.png", "timestamps.json"):
        (folder / name).unlink(missing_ok=True)
    settings = dict(bench["SETTINGS"], r_lightCache=1, fixedtime=8, r_hdr=1,
                    r_bloom=1, cg_drawHUD=1, r_dither=1, r_pinFrameTime=0, r_pinShaderTime=5.05 if args.mid_flame else 5)
    actions = [["set r_csm 1; set r_shadowModels 1; set r_shadows 1; set r_dlightShadows 1; "
                "set r_dlightShadowTest 0; set cg_drawGun 1; set r_ao 0", 20],
               ["noclip; setviewpos 1250 -210 -210 169 0", 100],
               ["setviewpos 1250 -210 -210 169 0", 395], ["viewpos", 12]]
    async_gl = api == "opengl" and getattr(args, "gl_async_present", False)
    if async_gl:
        settings["r_asyncPresent"] = 1
    if api == "webgpu":
        run = bench["browser"]
    else:
        settings.update(cg_drawGun=1)
        run = bench["native"]
    rows, fps = run(args, api, folder, settings, actions)
    log = (folder / "log").read_text(errors="replace")
    if "maps/arena7.bsp" not in log or not re.search(r"1224 -204 -183 168 0\s*$", log, re.M):
        raise ValueError("Unexpected map or camera")
    if len(rows) != args.frames // 200 or any(n <= 0 or ms <= 0 for n, ms in rows):
        raise ValueError(f"Incomplete GPU timing in {folder}")
    samples = sum(n for n, _ in rows)
    result = dict(fps=fps, gpu_samples=samples,
                  gpu_ms=sum(n * ms for n, ms in rows)/samples if samples else None)
    if api == "opengl":
        result["startup_display"] = gl_display_path(log)
    if async_gl:
        result["async_present"] = async_present_profile(log, args.frames)
    details = pass_profile(log)
    if details:
        result["diagnostic_passes"] = details
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", type=Path, default=bench["BUILD"] / "wired.arm64")
    parser.add_argument("--install", type=Path)
    parser.add_argument("--pax01", type=Path, help="Native content package (default build/browser-content/pax01.sw3z)")
    parser.add_argument("--web-build", type=Path, default=bench["BUILD"],
                        help="Directory with wired_web_client.mjs, WASM and matching browser-content")
    parser.add_argument("--chrome", default="chrome-headless-shell")
    parser.add_argument("--scale", type=int, choices=(1, 2), default=1)
    parser.add_argument("--apis", nargs="+", choices=APIS, default=APIS)
    parser.add_argument("--out", type=Path, default=bench["BUILD"] / "ral-lighting")
    parser.add_argument("--mid-flame", action="store_true",
                        help="Capture halfway through the 10 Hz flame crossfade instead of at its boundary")
    parser.add_argument("--frames", type=frame_count, default=600,
                        help="Timed frames per API, in complete 200-frame blocks")
    parser.add_argument("--gl-async-present", action="store_true",
                        help="Require a successful Windows OpenGL worker swap for every timed frame")
    parser.add_argument("--require-gl-output-gpu", metavar="NAME",
                        help="Require a Windows GL device matching NAME and the same display adapter at startup")
    parser.add_argument("--require-gl-swap-under-4ms", action="store_true",
                        help="Fail the live OpenGL comparison if any async swap reaches 4 ms or peak data is absent")
    parser.add_argument("--compare-only", action="store_true")
    parser.set_defaults(lighting=True, arena1=True, vk_split=None,
                        webgpu_fps_limit=0, webgpu_frames_in_flight=2,
                        webgpu_throughput=False, webgpu_windowed=False)
    args = parser.parse_args()
    if "vulkan" not in args.apis or len(set(args.apis)) < 2:
        parser.error("Include vulkan and at least one other backend")
    if args.require_gl_output_gpu is not None and (args.compare_only or "opengl" not in args.apis):
        parser.error("The adapter check requires a live OpenGL run")
    if args.require_gl_swap_under_4ms and (args.compare_only or "opengl" not in args.apis or not args.gl_async_present):
        parser.error("The swap budget requires a live OpenGL run with --gl-async-present")
    args.out.mkdir(parents=True, exist_ok=True)
    report = {}
    failed = False
    reference = None
    for api in APIS:
        if api not in args.apis:
            continue
        folder = args.out / api
        try:
            row = {} if args.compare_only else capture(args, api, folder)
            if api == "opengl" and args.require_gl_output_gpu is not None:
                if not gl_output_matches(row["startup_display"], args.require_gl_output_gpu):
                    row["error"] = "Missing or mismatched OpenGL display adapter evidence"
                    failed = True
            if api == "opengl" and args.require_gl_swap_under_4ms:
                row["swap_under_4ms"] = swap_under_budget(row["async_present"])
                failed |= not row["swap_under_4ms"]
            data = decode(folder / "frame.png")
            if api == "vulkan":
                if shadow_contrast(data) <= 15:
                    raise ValueError("Vulkan torch shadow is flat")
                if max(crop(data, REGIONS["name"][0])) < 100 or max(crop(data, REGIONS["flame"][0])) < 150:
                    raise ValueError("Missing reference HUD or flame")
                reference = data
            elif reference is None:
                raise ValueError("Missing valid Vulkan reference")
            else:
                row["regions"] = compare(reference, data)
                failed |= any(not r["passed"] for r in row["regions"].values())
        except (OSError, ValueError, RuntimeError, subprocess.SubprocessError, struct.error) as exc:
            row = dict(error=str(exc))
            failed = True
        report[api] = row
        print(api, row, flush=True)
        target = "comparison.json" if args.compare_only else "results.json"
        (args.out / target).write_text(json.dumps(report, indent=2) + "\n")
    raise SystemExit(int(failed))


if __name__ == "__main__":
    main()
