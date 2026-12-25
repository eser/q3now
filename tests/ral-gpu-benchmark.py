#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Opt-in Arena17 GPU benchmark. Build wired, its renderers and build-q3now-web-client first."""
import argparse
import json
import math
import os
import re
import shutil
import statistics
import struct
import subprocess
import sys
import tempfile
import threading
import zlib
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
CONTENT = BUILD / "browser-content"
POSE = "453 -873 378 109 0"
SETTINGS = dict(r_fullscreen=0, r_mode=-1, r_customwidth=1280, r_customheight=720,
                r_hdr=0, r_hdrDisplay=0, r_hdrAutoExposure=0, r_bloom=0, r_renderScale=1,
                r_pinShaderTime=1, r_pinFrameTime=1, r_dither=0, r_chromaticAberration=0,
                r_textureMode="GL_LINEAR_MIPMAP_LINEAR", r_ext_texture_filter_anisotropic=1,
                r_ext_max_anisotropy=8, r_aa=1, r_swapInterval=0, com_maxfps=0, s_initsound=0,
                con_notifytime=0, g_minplayers=0, g_autoBots=0, g_gameflags=0, cg_drawHUD=0,
                cg_fov=90, fixedtime=10, sv_cheats=1, sv_pure=0)


def flags(settings):
    return [arg for k, v in settings.items() for arg in ("+set", k, str(v))]


def native_pacing(log, frames):
    """Only publish percentiles for a complete, contiguous sample window."""
    values = []
    offsets = {}
    for bucket, first, raw in re.findall(r"frame samples v1: bucket=(\d+) first=(\d+) ns=([0-9,]+)", log):
        if int(first) != offsets.get(bucket, 0):
            return {}
        batch = list(map(int, raw.split(",")))
        offsets[bucket] = int(first) + len(batch)
        values.extend(batch)
    if len(values) != frames - 1 or len(values) < 2 or min(values) <= 0:
        return {}
    q = statistics.quantiles(values, n=100, method="inclusive")
    return dict(p95_interval_ms=q[94] / 1e6, p99_interval_ms=q[98] / 1e6)


def check_native_capture(data):
    """Reject blank Wired RGB captures even when the map and pose logged correctly."""
    if data[:8] != b"\x89PNG\r\n\x1a\n" or data[16:29] != struct.pack(">IIBBBBB", 1280, 720, 8, 2, 0, 0, 0):
        raise ValueError("Expected a 1280x720 RGB screenshot")
    chunks = bytearray()
    pos = 8
    while pos + 12 <= len(data):
        size, tag = struct.unpack_from(">I4s", data, pos)
        if tag == b"IDAT":
            chunks.extend(data[pos + 8:pos + 8 + size])
        pos += size + 12
        if tag == b"IEND":
            break
    pixels = zlib.decompress(chunks)
    stride = 1280 * 3 + 1
    # All PNG row predictors yield zero residuals on an all-black RGB image.
    if len(pixels) != stride * 720 or not any(pixels[i + 1:i + stride].strip(b"\0")
                                             for i in range(0, len(pixels), stride)):
        raise ValueError("Incomplete or black benchmark frame")


def metal_nested_calls(log, frames):
    # These are already included in the CPU phases. Never add to execution_ns.
    rows = re.findall(r"metal nested calls v1: frames=(\d+) scene_commit_ns=(\d+) "
                      r"present_ns=(\d+) output_commit_ns=(\d+)", log)
    if not frames or sum(int(row[0]) for row in rows) != frames:
        return {}
    return {key: sum(int(row[i]) for row in rows) / frames / 1e6 for i, key in
            enumerate(("scene_commit_ms", "present_call_ms", "output_commit_ms"), 1)}


def native_frame_stages(log):
    """Recent client timeline only. Display feedback belongs to older frames."""
    rows = [dict((k, int(v)) for k, v in re.findall(r"(\w+)=(-?\d+)", line))
            for line in log.splitlines() if "limiter_ns=" in line and "input_ns=" in line]
    if not rows:
        return {}
    result = {"timeline_frames": len(rows)}
    for stage in ("submit", "present_request"):
        values = [(row[stage + "_ns"] - row["input_ns"]) / 1e6 for row in rows
                  if 0 < row["input_ns"] <= row.get(stage + "_ns", 0) <= row.get("end_ns", 0)]
        result[stage + "_samples"] = len(values)
        if values:
            result["sample_to_" + stage + "_ms"] = statistics.mean(values)
    delays = [row["display_delay_us"] / 1000 for row in rows if row.get("display_delay_us", 0) > 0]
    if delays:
        result.update(display_feedback_samples=len(delays), request_to_display_ms=statistics.mean(delays))
    return result


def vulkan_lanes(text):
    for count, body in re.findall(r"gpu \((\d+)f avg, ms\):(.*)", text):
        yield int(count), {name: float(value) for name, value in re.findall(r"(\w+)=([\d.]+)", body)}


def vulkan_temporal(log):
    blocks = list(vulkan_lanes(log))
    frames = sum(n for n, _ in blocks)
    if not frames:
        return {}
    keys = ("temporal_pre", "temporal_resolve", "temporal_store")
    if all("scene_tail" in lanes and "submit_gap" not in lanes for _, lanes in blocks):
        keys += ("scene_tail", "present_prep")
    return {key + "_ms": sum(n * lanes[key] for n, lanes in blocks) / frames
            for key in keys
            if all(key in lanes for _, lanes in blocks)}


def vulkan_blocks(text):
    """Separate the cross-submit gap from GPU work, preserving the full span."""
    rows, split = [], []
    for n, lanes in vulkan_lanes(text):
        if "submit_gap" in lanes:
            split.append(dict(frames=n, span_ms=lanes["total"], submit_gap_ms=lanes["submit_gap"],
                              scene_tail_ms=lanes["scene_tail"], present_prep_ms=lanes["present_prep"]))
        rows.append((n, lanes["total"] - lanes.get("submit_gap", 0)))
    if split and len(split) != len(rows):
        raise RuntimeError("Vulkan submission layout changed during measurement")
    return rows, split


def vulkan_pacing(log, samples):
    """Keep renderer start-to-start spikes separate from engine intervals."""
    rows = re.findall(r"vkPacing v1: frames=(\d+) over4ms=(\d+) dominant=acquire:(\d+),"
                      r"slot_wait:(\d+),submit:(\d+),present:(\d+),other:(\d+) ", log)
    if not rows:
        return {}
    names = ("acquire", "slot_wait", "submit", "present", "other")
    counts = dict.fromkeys(names, 0)
    intervals = 0
    for i, row in enumerate(rows):
        frames, spikes, *dominant = map(int, row)
        if frames != (200 if i else 199) or sum(dominant) != spikes or spikes > frames:
            raise RuntimeError("Vulkan pacing bucket contains invalid or pre-roll intervals")
        intervals += frames
        for key, count in zip(names, dominant):
            counts[key] += count
    if intervals != samples - 1:
        raise RuntimeError("Incomplete Vulkan pacing window")
    return dict(renderer_intervals=intervals, renderer_over4ms=sum(counts.values()),
                renderer_over4ms_dominant=counts)


def vulkan_slot_wait(log, samples):
    """Report CPU wait only for a complete window of valid frame samples."""
    blocks = re.findall(r"vk perf v2: .*?count=(\d+) valid=(\d+) .*?main_slot_wait_total_us=(\d+)", log)
    if not samples or sum(int(n) for n, _, _ in blocks) != samples:
        return None
    if any(n != valid for n, valid, _ in blocks):
        return None
    return sum(int(t) for _, _, t in blocks) / (1000 * samples)


def native(args, api, out, settings, actions):
    with tempfile.TemporaryDirectory() as tmp:
        home = Path(tmp)
        install = args.install
        if not install and sys.platform == "darwin":
            install = home / "fixture.app"
            (install / "Contents").mkdir(parents=True)
            for folder in ("Resources", "MacOS"):
                (install / "Contents" / folder).symlink_to(args.engine.resolve().parent)
        base = home / "base"
        (base / "screenshots").mkdir(parents=True)
        package = (getattr(args, "pax01", None) or CONTENT / "pax01.sw3z").resolve(strict=True)
        if sys.platform == "win32":
            # Windows developer mode is not required for the benchmark.
            shutil.copyfile(package, base / "pax01.sw3z")
        else:
            (base / "pax01.sw3z").symlink_to(package)
        lighting = getattr(args, "lighting", False)
        if lighting:
            materials = args.engine.resolve().parent / "base/materials"
            if materials.is_dir():
                if sys.platform == "win32":
                    shutil.copytree(materials, base / "materials")
                else:
                    (base / "materials").symlink_to(materials, target_is_directory=True)
        commands = [f"set {k} {settings.pop(k)}" for k in (
            "con_notifytime", "g_minplayers", "g_autoBots", "g_gameflags", "cg_drawHUD",
            "cg_drawGun", "cg_fov", "fixedtime", "sv_cheats", "com_maxfps")]
        # Keep the trailing +exec inside the native startup command limit.
        if "r_lightCacheTemporal" in settings or "r_mergeLightmaps" in settings:
            # r_mergeLightmaps is latched. Move only live controls to bench.cfg.
            for key in ("r_lightCacheTemporal", "r_lightCache"):
                if key in settings:
                    commands.append(f"set {key} {settings.pop(key)}")
        if lighting and api == "vulkan":
            commands.extend(["log renderer.init info", "log renderer.vk info", "gfxinfo"])
        if api == "vulkan" and args.vk_split is not None:
            commands.append(f"set r_vkSplitPresent {args.vk_split}")
        commands.extend(["set attract_enabled 0", "map " + getattr(args, "arena", "arena7") if lighting else "map arena17", "waitForMap", "wait 180"])
        for command, delay in actions:
            commands.extend([command, f"wait {delay}"])
        commands.extend(["screenshot bench png silent", "wait 30", "log renderer.timing debug",
                         "set r_gpuSpeeds 1", "set r_vkDebugTiming 1", "set com_perfTrace 1",
                         f"wait {args.frames}", "set com_perfTrace 0", "frameTimeline", "wait 12",
                         "set r_gpuSpeeds 0", "set r_vkDebugTiming 0", "-attack", "wiredFxStats",
                         "wait 10", "quit"])
        (base / "bench.cfg").write_text("\n".join(commands) + "\n")
        settings = dict(fs_installpath=install or BUILD, fs_homepath=home, cl_renderer=api, **settings)
        settings.update(r_customwidth=settings["r_customwidth"] // args.scale,
                        r_customheight=settings["r_customheight"] // args.scale,
                        net_port=0,
                        com_automated=1, com_noHardReboot=1, com_maxfpsUnfocused=0, log_file_severity="DEBUG")
        log = out / "log"
        with log.open("w") as stream:
            subprocess.run([args.engine.resolve(), *flags(settings), "+exec", "bench.cfg"],
                           env={**os.environ, "WIRED_TEST_HIDDEN": "1", "SDL_MAC_BACKGROUND_APP": "1"} if lighting else None,
                           cwd=BUILD, stdout=stream, stderr=subprocess.STDOUT, timeout=120, check=True)
        (out / "frame.png").write_bytes((base / "screenshots/bench.png").read_bytes())
    text = log.read_text(errors="replace")
    if api == "opengl":
        rows = [(200, int(ns) / 200e6) for ns in re.findall(
            r"opengl gpu timeline v1: frames=200 execution_ns=(\d+)", text)]
    elif api == "metal":
        rows = [(int(n), int(ns) / int(n) / 1e6) for n, ns in re.findall(
            r"metal gpu timeline v1: frames=200 samples=(\d+) .*?execution_ns=(\d+)", text) if int(n)]
    else:
        rows, split = vulkan_blocks(text)
        (out / "submission.json").write_text(json.dumps(split, indent=2) + "\n")
    intervals = re.findall(r"frame intervals v1: bucket=\d+ count=(\d+) invalid=0 total_ns=(\d+)", text)
    if sum(int(n) for n, _ in intervals) != args.frames - 1:
        raise RuntimeError(f"Incomplete frame intervals in {log}")
    return rows, (args.frames - 1) * 1e9 / sum(int(ns) for _, ns in intervals)


def webgpu_presentation(events):
    # Browser UI and benchmark renderers have separate presentation streams.
    # Use feedback timestamps from the renderer that emitted both marks.
    start, end = ([e for e in events if e["name"] == name] for name in ("wired-start", "wired-end"))
    if len(start) != 1 or len(end) != 1 or start[0]["pid"] != end[0]["pid"]:
        raise RuntimeError("Missing or ambiguous benchmark trace markers")
    first, last = start[0]["ts"], end[0]["ts"]
    times = sorted({e["ts"] for e in events if e["name"] == "SwapEndToPresentationCompositorFrame"
                    and e["pid"] == start[0]["pid"] and first <= e["ts"] < last})
    if len(times) < 3:
        raise RuntimeError("Insufficient compositor presentation feedback")
    gaps = [(b - a) / 1000 for a, b in zip(times, times[1:])]
    median = statistics.median(gaps)
    percentiles = statistics.quantiles(gaps, n=100, method="inclusive")
    return dict(presentations=len(times), presented_fps=len(times) * 1e6 / (last - first),
                mean_present_ms=statistics.mean(gaps), median_present_ms=median,
                p95_present_ms=percentiles[94], p99_present_ms=percentiles[98],
                max_present_ms=max(gaps), long_intervals=sum(g > 1.5 * median for g in gaps))


def browser(args, api, out, settings, actions):
    width, height = settings["r_customwidth"], settings["r_customheight"]
    # Browser defaults already specify window size and sv_pure. No swapchain cvar.
    for key in ("r_fullscreen", "r_mode", "r_customwidth", "r_customheight", "sv_pure", "r_swapInterval",
                "r_ext_texture_filter_anisotropic", "r_ext_max_anisotropy"):
        settings.pop(key)
    settings["com_maxfps"] = args.webgpu_fps_limit
    launch = flags(settings)
    if args.arena1:
        launch.extend(["+map", getattr(args, "arena", "arena7") if getattr(args, "lighting", False) else "arena1"])
    options = dict(args=launch, actions=actions, frames=args.frames, width=width, height=height,
                   arena1=args.arena1, motion=out.parent.name.startswith("motion"),
                   framesInFlight=args.webgpu_frames_in_flight, throughput=args.webgpu_throughput,
                   mouseProbe=getattr(args, "webgpu_mouse_probe", False),
                   refreshCanvas=getattr(args, "webgpu_refresh_canvas", False),
                   taskCanvas=getattr(args, "webgpu_task_canvas", False), windowed=args.webgpu_windowed)
    done = threading.Event()
    web_build = getattr(args, "web_build", BUILD).resolve()
    assets = json.loads((web_build / "browser-content/manifest.json").read_text())["assets"]
    allowed = {"/build/browser-content/" + a["url"].removeprefix("./") for a in assets}
    allowed.update(["/build/browser-content/manifest.json", "/build/wired_web_client.mjs",
                    "/build/wired_web_client.wasm", "/tests/ral_gpu_benchmark.mjs"])
    for source in (ROOT / "src/engine/web", ROOT / "src/engine/render"):
        allowed.update("/" + str(p.relative_to(ROOT)) for p in source.rglob("*.mjs"))

    class Handler(SimpleHTTPRequestHandler):
        def end_headers(self):
            self.send_header("Cross-Origin-Opener-Policy", "same-origin")
            self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
            super().end_headers()

        def log_message(self, *values):
            pass

        def translate_path(self, path):
            if path in allowed and path.startswith("/build/"):
                relative = Path(path.removeprefix("/build/"))
                if not relative.is_absolute() and ".." not in relative.parts:
                    return str(web_build / relative)
            return super().translate_path(path)

        def do_GET(self):
            if self.path in allowed:
                return super().do_GET()
            if self.path == "/":
                data = b'<style>body{margin:0;overflow:hidden}</style><canvas width="1280" height="720"></canvas><pre></pre><script type="module" src="/tests/ral_gpu_benchmark.mjs"></script><img src="/hold">'
            elif self.path == "/options":
                data = json.dumps(options).encode()
            elif self.path == "/hold":
                done.wait(100)
                data = b""
            else:
                return self.send_error(404)
            self.send_response(200)
            self.send_header("Content-Type", "text/html" if self.path == "/" else "application/json")
            self.end_headers()
            self.wfile.write(data)

        def do_POST(self):
            size = int(self.headers.get("Content-Length", "0"))
            if self.path not in ("/image", "/result") or not 0 < size < 8_000_000:
                return self.send_error(400)
            target = out / ("frame.png" if self.path == "/image" else "timestamps.json")
            target.write_bytes(self.rfile.read(size))
            self.send_response(204)
            self.end_headers()
            if self.path == "/result":
                done.set()

    with ThreadingHTTPServer(("127.0.0.1", 0), lambda *a: Handler(*a, directory=ROOT)) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        with (out / "log").open("w") as log:
            url = f"http://127.0.0.1:{server.server_port}/"
            if args.webgpu_windowed:
                with tempfile.TemporaryDirectory() as profile:
                    subprocess.run(["node", ROOT / "tests/ral_webgpu_window.mjs", args.chrome,
                                    profile, url, out / "presentation.json"], stderr=log,
                                   timeout=105, check=True)
            else:
                subprocess.run([args.chrome, "--headless", "--enable-unsafe-webgpu", "--enable-gpu",
                                "--use-angle=metal", "--disable-frame-rate-limit", "--disable-gpu-vsync",
                                "--enable-logging=stderr", "--dump-dom", url],
                               stderr=log, stdout=subprocess.DEVNULL, timeout=110, check=True)
        server.shutdown()
    if not done.is_set():
        raise RuntimeError(f"WebGPU timeout, see {out / 'log'}")
    result = json.loads((out / "timestamps.json").read_text())
    if "error" in result:
        raise RuntimeError(result["error"])
    ns = result["gpuNs"]
    if len(ns) != args.frames or any(t <= 0 for t in ns):
        raise RuntimeError("Incomplete WebGPU timestamp series")
    return [(200, statistics.mean(ns[i:i+200]) / 1e6) for i in range(0, len(ns), 200)], result["fps"]


def webgpu_intervals(values, samples):
    if len(values) != samples - 1 or samples < 3 or any(not math.isfinite(v) or v <= 0 for v in values):
        raise ValueError("Incomplete WebGPU frame intervals")
    return dict(mean_interval_ms=statistics.mean(values),
                p99_interval_ms=statistics.quantiles(values, n=100, method="inclusive")[98])


def compare_webgpu(before, after):
    """Apply TASK-283.6 limits to archived windowed Arena17 captures."""
    if before.resolve() == after.resolve():
        raise ValueError("Need independent captures")
    failed = False
    for scene in ("fx", "static"):
        rows = []
        for root in (before, after):
            key = scene + "/webgpu"
            meta = json.loads((root / "gpu.json").read_text())[key]
            path = root / key
            timing = json.loads((path / "timestamps.json").read_text())
            if meta["dropped_events"] or not meta.get("presentations"):
                raise ValueError(f"Invalid windowed capture in {path}")
            config = meta["samples"], meta["fps_limit"], timing["adapter"]
            rows.append((config, webgpu_intervals(timing["intervalsMs"], meta["samples"])))
        if rows[0][0] != rows[1][0]:
            raise ValueError(f"Incompatible {scene} captures")
        for metric, limit in (("mean_interval_ms", 1.01), ("p99_interval_ms", 1.03)):
            old, new = (row[metric] for _, row in rows)
            print(scene, metric, f"{old:.4f} -> {new:.4f} ({new / old - 1:+.2%})")
            failed |= new > old * limit
    return failed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine", type=Path, default=BUILD / "wired.arm64")
    parser.add_argument("--install", type=Path)
    parser.add_argument("--chrome", default="chrome-headless-shell")
    parser.add_argument("--scale", type=int, choices=(1, 2), default=1, help="Native display pixel scale")
    parser.add_argument("--vk-split", type=int, choices=(0, 1),
                        help="Override Vulkan split submission for a pacing comparison")
    parser.add_argument("--webgpu-frames-in-flight", type=int, choices=(1, 2), default=2)
    parser.add_argument("--webgpu-fps-limit", type=int, default=0, help="Browser com_maxfps (0 for uncapped)")
    parser.add_argument("--webgpu-mouse-probe", action="store_true",
                        help="Measure synthetic motion enqueue to next canvas submission after timing")
    parser.add_argument("--webgpu-windowed", action="store_true",
                      help="Run visible Chromium with normal vsync and compositor feedback")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--webgpu-task-canvas", action="store_true",
                      help="Run HTML canvas submissions on browser tasks instead of animation callbacks")
    mode.add_argument("--webgpu-refresh-canvas", action="store_true",
                      help="Schedule one late WebGPU task per visible browser refresh")
    mode.add_argument("--webgpu-throughput", action="store_true",
                        help="Measure offscreen WebGPU submission capacity independently of display refresh")
    parser.add_argument("--arena1", action="store_true", help="WebGPU warm cache and moving shadow pairs")
    parser.add_argument("--frames", type=int, default=600)
    parser.add_argument("--apis", nargs="+", choices=["metal", "vulkan", "webgpu"], default=["metal", "vulkan", "webgpu"])
    parser.add_argument("--out", type=Path, default=BUILD / "ral-gpu-benchmark")
    parser.add_argument("--compare-webgpu", nargs=2, type=Path, metavar=("BEFORE", "AFTER"),
                        help="Compare two saved windowed Arena17 runs without launching a browser")
    args = parser.parse_args()
    if args.compare_webgpu:
        sys.exit(int(compare_webgpu(*args.compare_webgpu)))
    if args.webgpu_refresh_canvas and not args.webgpu_windowed:
        parser.error("Refresh scheduling requires --webgpu-windowed")
    if args.webgpu_windowed and args.webgpu_throughput:
        parser.error("Offscreen throughput cannot measure windowed presentation")
    if args.webgpu_windowed and "headless-shell" in Path(args.chrome).name:
        parser.error("--webgpu-windowed requires --chrome pointing to a desktop Chromium browser")
    if args.webgpu_fps_limit < 0:
        parser.error("Use a nonnegative FPS limit")
    if args.frames < 200 or args.frames % 200:
        parser.error("Use a positive multiple of 200 frames")
    args.out.mkdir(parents=True, exist_ok=True)
    report = {}
    (args.out / "gpu.json").write_text("{}\n")
    if args.arena1 and args.apis != ["webgpu"]:
        parser.error("Use --apis webgpu for --arena1 and shadow-cache-benchmark.py for native")
    scenes = ("on1", "on2", "motion1", "motion2") if args.arena1 else ("fx", "static")
    for scene in scenes:
        settings = dict(SETTINGS, cg_drawGun=int(scene == "fx"), r_pinFrameTime=int(scene != "fx"))
        actions = [["setviewpos 488 -968 354 110 0", 160], ["viewpos", 8]]
        if scene == "fx":
            actions[1:] = [["viewpos; give all; weapon 2", 120], ["+attack", 4]]
        if args.arena1:
            moving = scene.startswith("motion")
            for key in ("r_hdr", "r_hdrDisplay", "r_renderScale", "r_textureMode"):
                settings.pop(key)
            settings.update(r_gpuSpeeds=1, r_lightCache=int(not moving), r_ao=0, r_opticalSpread=0)
            dynamic = {k: settings.pop(k) for k in list(settings) if k.startswith("cg_")}
            dynamic.update(cg_thirdPerson=1, cg_thirdPersonRange=115, cg_thirdPersonAngle=25,
                           r_dlightShadowTest=300, r_dlightShadowTestHeight=55, r_dlightShadowTestN=2,
                           r_dlightShadowProfile=1, r_dlightShadows=1, r_dlightShadowK=4,
                           r_csm=0, r_shadows=int(moving))
            actions = [["log renderer debug; set r_lightCache 0; " +
                        "; ".join(f"set {k} {v}" for k, v in dynamic.items()), 30],
                       ["set r_lightCache 1", 30], ["setviewpos 900 1432 50 96 32", 160], ["viewpos", 8]]
            if moving:
                actions.append(["set r_dlightShadowTestN 4", 12])
                actions.extend([f"set r_dlightShadowTestHeight {40+8*abs(i%50-25)}", 1] for i in range(100))
            else:
                actions.append(["set r_shadowModels 0; set r_shadowCasterCull 1; set r_dlightShadows 0", 12])
        for api in args.apis:
            out = args.out / scene / api
            out.mkdir(parents=True, exist_ok=True)
            for filename in ("frame.png", "timestamps.json"):
                (out / filename).unlink(missing_ok=True)
            run = browser if api == "webgpu" else native
            rows, fps = run(args, api, out, settings.copy(), actions)
            log = (out / "log").read_text(errors="replace")
            pose = "846 1478 86 70 18" if args.arena1 else POSE
            if args.arena1 and "mapname=maps/arena1.bsp" not in log:
                raise RuntimeError(f"Missing arena1 in {out}")
            if not re.search(re.escape(pose) + r"\s*$", log, re.M) or struct.unpack(">II", (out / "frame.png").read_bytes()[16:24]) != (1280, 720):
                raise RuntimeError(f"Camera or resolution mismatch in {out}")
            if len(rows) != args.frames // 200 or any(ms <= 0 for _, ms in rows):
                raise RuntimeError(f"Missing GPU timestamps in {out}: {rows}")
            fx = re.search(r"flash candidates=(\d+) submitted=(\d+) .*?hybrid=(\d+)", log)
            if scene == "fx" and (not fx or int(fx[3]) == 0 or "loadFailures=0" not in log):
                raise RuntimeError(f"Missing FX work in {out}")
            samples = sum(n for n, _ in rows)
            report[scene + "/" + api] = dict(samples=samples, blocks=rows, fps=fps,
                gpu_ms=sum(n * ms for n, ms in rows) / samples, hybrid=int(fx[3]) if fx else 0,
                dropped_events=sum(map(int, re.findall(r"droppedEvents=(\d+)", log))))
            # Estimate work at the measured producer rate, even when the
            # compositor presents only a subset of submitted frames.
            entry = report[scene + "/" + api]
            entry["gpu_ms_per_second_estimate"] = entry["gpu_ms"] * fps
            if api != "webgpu":
                check_native_capture((out / "frame.png").read_bytes())
                report[scene + "/" + api].update(native_pacing(log, args.frames))
                report[scene + "/" + api].update(native_frame_stages(log))
                if api == "metal":
                    report[scene + "/" + api].update(metal_nested_calls(log, args.frames))
            if api == "webgpu":
                timing = json.loads((out / "timestamps.json").read_text())
                entry = report[scene + "/" + api]
                depths = timing["depths"]
                if len(depths) != samples or any(n not in range(1, args.webgpu_frames_in_flight + 1) for n in depths):
                    raise RuntimeError("Invalid WebGPU in-flight frame count")
                entry["fps_limit"] = args.webgpu_fps_limit
                if args.webgpu_mouse_probe:
                    motion = timing["mouseToNextSubmitMs"]
                    if len(motion) != 32 or any(not math.isfinite(t) or t < 0 for t in motion):
                        raise RuntimeError("Invalid WebGPU mouse probe")
                    entry.update(mouse_probe_samples=len(motion), mouse_to_next_submit_ms=statistics.mean(motion),
                                 mouse_to_next_submit_p95_ms=statistics.quantiles(motion, n=100, method="inclusive")[94])
                entry["peak_in_flight"] = max(depths)
                entry["overlap_samples"] = depths.count(2)
                if args.webgpu_windowed:
                    entry.update(webgpu_presentation(json.loads((out / "presentation.json").read_text())))
                    entry["submission_fps"] = entry.pop("fps")
                if args.webgpu_refresh_canvas:
                    entry["refresh_callbacks"] = timing["callbacks"]
                elif args.webgpu_task_canvas:
                    if not args.webgpu_windowed:
                        entry["canvas_submits_per_second"] = entry.pop("fps")
                    entry["task_callbacks"] = timing["callbacks"]
                elif args.webgpu_throughput:
                    entry["offscreen_submits_per_second"] = entry.pop("fps")
                else:
                    entry["animation_callbacks"] = timing["callbacks"]
                entry["client_to_submit_ms"] = statistics.mean(timing["clientToSubmitMs"])
                entry.update(webgpu_intervals(timing["intervalsMs"], samples))
                entry["p95_interval_ms"] = statistics.quantiles(timing["intervalsMs"], n=100)[94]
                entry["tick_to_submit_ms"] = statistics.mean(timing["tickToSubmitMs"])
                entry["timestamp_readback_ms"] = statistics.mean(timing["readbackMs"])
            if api == "vulkan":
                split = json.loads((out / "submission.json").read_text())
                entry = report[scene + "/" + api]
                entry.update(vulkan_temporal(log))
                entry.update(vulkan_pacing(log, samples))
                entry["split_timestamps"] = bool(split)
                if args.vk_split is not None and bool(args.vk_split) != bool(split):
                    raise RuntimeError("Vulkan submission mode did not match the request")
                wait = vulkan_slot_wait(log, samples)
                if wait is not None:
                    entry["main_slot_wait_ms"] = wait
                if split:
                    for key in ("span_ms", "submit_gap_ms", "scene_tail_ms", "present_prep_ms"):
                        entry[key] = sum(block[key] * block["frames"] for block in split) / samples
            print(scene, api, report[scene + "/" + api], flush=True)
            (args.out / "gpu.json").write_text(json.dumps(report, indent=2) + "\n")


if __name__ == "__main__":
    main()
