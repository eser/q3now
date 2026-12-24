# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Private macOS SDL to display measurement. Run from the Ninja build."""

import argparse
import hashlib
import csv
import os
import statistics
import subprocess
import time
from pathlib import Path

from lib.presentation_motion import aim_fire_schedule, schedule
from metal_ac_trial import on_ac

BIN = Path(os.getenv("WIRED_TEST_OUT", "task280")).resolve()
POLICY = ["0000", "1000", "1100", "1110", "1111"]
APIS = ["metal", "vulkan"]


def quiet_host(samples):
    # Discard the first cumulative CPU reading. GPU utilization may be
    # unavailable (-1), which cannot establish a quiet preflight.
    return (
        len(samples) == 5
        and all(0 <= cpu <= 20 and 0 <= gpu <= 30 for cpu, gpu in samples)
        and statistics.mean(cpu for cpu, _ in samples) <= 15
    )


def wait_for_quiet_host(sensor, path):
    if not sensor:
        raise ValueError("Low-load trials require WIRED_TEST_SENSOR")
    with path.open("x") as log:
        for _ in range(50):
            data = subprocess.check_output(
                [sensor, "6"], text=True, stderr=subprocess.DEVNULL, timeout=15
            )
            print(data, file=log, flush=True)
            rows = list(csv.DictReader(data.splitlines()))[1:]
            if quiet_host([(float(row["cpu"]), float(row["gpu"])) for row in rows]):
                return
    raise RuntimeError("No quiet preflight in five minutes")


def actions(seconds, rates):
    if rates:
        for i, pattern in enumerate(("125hz", "500hz", "dense", "irregular", "sweep")):
            for ms, dx in schedule(True, pattern):
                yield i * 10000 + ms, dx
        yield 51000, 100
        yield 51040, 101
    offset = 52000 if rates else 0
    for ms, kind, dx in aim_fire_schedule(seconds - offset // 1000):
        yield offset + ms, {"move": dx, "down": 100, "up": 101}[kind]


def run(folder, api, switches, seconds, cap, rates, async_mode, gpu_trace=False, profile="background", split=0, trace=False, logical_pixels=False, focused_runtime=False):
    folder = folder.resolve()
    if profile not in ("foreground", "background", "windowed", "fullscreen"):
        raise ValueError(profile)
    focused_metal = focused_runtime and profile in ("foreground", "fullscreen") and api == "metal"
    hidden = profile == "background"
    env = os.environ.copy()
    env.pop("WIRED_TEST_HIDDEN", None)
    env.pop("WIRED_TEST_WINDOWED", None)
    env.pop("SDL_MAC_BACKGROUND_APP", None)
    fullscreen = profile == "fullscreen"
    env.pop("WIRED_TEST_FULLSCREEN", None)
    if fullscreen:
        env["WIRED_TEST_FULLSCREEN"] = "1"
    windowed = profile == "windowed"
    if windowed:
        env.update(WIRED_TEST_WINDOWED="1", SDL_MAC_BACKGROUND_APP="1")
        # The non-activating window can be behind another application even
        # when AppKit considers a sliver visible. Allow an explicit A/B control.
        env.setdefault("WIRED_TEST_ORDER_FRONT", "1")
    if hidden:
        env.update(WIRED_TEST_HIDDEN="1", SDL_MAC_BACKGROUND_APP="1")
    base = folder / "home/base"
    base.mkdir(parents=True)
    install = BIN / "install"
    content = BIN / "base"
    if windowed or fullscreen or focused_metal:
        # Use the current packages and private probe modules in a fresh bundle.
        content = Path(os.getenv("WIRED_CONTENT_ROOT", Path.home() / "wired/q3now-preview")) / "base"
        install = folder / "fixture.app"
        (install / "Contents").mkdir(parents=True)
        (install / "Contents/MacOS").symlink_to(BIN)
        # Resolve modules and cooked packages from the same installation.
        pack = BIN if (BIN / "base/pax21.sw3z").is_file() else Path.cwd()
        (install / "Contents/Resources").symlink_to(pack)
        for package in (pack / "base").glob("pax21*.sw3z"):
            (base / package.name).symlink_to(package.resolve(strict=True))
    for name in ("materials", "pax01.sw3z"):
        (base / name).symlink_to((content / name).resolve(strict=True))
    (folder / "schedule.txt").write_text(
        "".join(f"{ms * 1000000} {action}\n" for ms, action in actions(seconds, rates))
    )
    config = {
        "com_maxfps": cap,
        "r_dlightShadowTest": 800,
        "r_dlightShadowTestN": 4,
        "r_dlightShadowProfile": 1,
        "r_pinShaderTime": 0,
        "r_hdrAutoExposure": 0,
        "fixedtime": 0,
        "cg_drawHUD": 1,
        "cg_drawGun": 1,
        "g_autoBots": 0,
        "g_minplayers": 0,
        "r_lightWatch": 0,
        "r_shadowCasterCull": 1,
        "s_volume": 0,
        "s_musicVolume": 0,
        "con_notifytime": 0,
        "r_gpuSpeeds": 50000 if gpu_trace or ((windowed or fullscreen) and api == "vulkan" and os.getenv("WIRED_TEST_GPU_END") == "1") else 0,
    }
    config.update(
        zip(
            (
                "cl_frameAdmission",
                "cl_inputWake",
                "cl_motionPacing",
                "cl_inputWakeSpread",
            ),
            switches,
        )
    )
    cfg = "".join(f"set {k} {v}\n" for k, v in config.items())
    if focused_metal:
        cfg += "set attract_enabled 0\nset g_gameflags 0\n"
    cfg += "bind MOUSE1 +attack\nmap arena1\nwaitForMap\n"
    if focused_metal:
        cfg += ("wait 120\nchar visor/default\nwait 80\nwait 60\nviewpos\n"
                "screenshot checklive png silent\ncl_paused\nsv_paused\ng_gameflags\ncl_freelook\ncg_draw2D\n")
    else:
        cfg += "wait 260\n"
    cfg += "viewpos\nwait 500\n"
    cfg += f"set r_dlightShadowProfile 0\nlog renderer.ral warn\nset wired_trial {seconds}\n"
    (base / "trial.cfg").write_text(cfg)
    opts = {
        # Do not open a playback device during private renderer trials.
        "s_initsound": 0,
        "cl_renderer": api,
        "fs_installpath": install,
        "fs_homepath": base.parent,
        "r_mode": -1,
        "r_customwidth": 1280,
        "r_customheight": 720,
        "r_fullscreen": int(fullscreen),
        "r_swapInterval": 0,
        "r_renderScale": 0,
        "com_automated": int(hidden or windowed),
        "com_maxfpsUnfocused": 0,
        "in_mouse": 1,
        "sv_cheats": 1,
        "sv_pure": 0,
        "r_forwardPlus": 1,
        "r_ao": 0,
        "r_shadows": 1,
        "r_dlightShadows": 1,
        "r_dlightShadowK": 2,
        "r_csm": 0,
        "r_lightCache": 1,
        "r_shadowModels": 0,
    }
    if windowed and api == "metal" and env.get("WIRED_TEST_METAL_SYNC") == "1":
        opts["r_swapInterval"] = 1
    if logical_pixels:
        opts["r_highDpi"] = 0
    if windowed or fullscreen or focused_metal:
        opts.update(fs_basegame="base", cl_startApp="q3now", vm_game=1, vm_cgame=0 if focused_metal else 1, net_ip="127.0.0.1", net_port=0)
    elif api == "vulkan":
        opts.update(r_asyncPresent=async_mode, r_vkSplitPresent=split, r_presentHz=0)
    # The engine counts the initial segment and the final +exec.
    if len(opts) + 2 > 32:
        raise ValueError("Too many startup commands for MAX_CONSOLE_LINES")
    args = (
        [BIN / "wired-probe.arm64"]
        + [x for k, v in opts.items() for x in ("+set", k, str(v))]
        + ["+exec", "trial.cfg"]
    )
    with (
        (folder / "client.log").open("w") as log,
        subprocess.Popen(
            args,
            cwd=folder,
            env=env,
            stdout=log,
            stderr=subprocess.STDOUT,
            stdin=subprocess.DEVNULL,
        ) as proc,
    ):
        try:
            if trace:
                # Diagnostic only. Attaching Instruments disturbs frame timing.
                (folder / "pid").write_text(str(proc.pid))
                time.sleep(7)
                if proc.poll() is not None:
                    raise RuntimeError("Client exited before trace attachment")
                with (folder / "trace.log").open("w") as trace_log:
                    subprocess.run(["xcrun", "xctrace", "record", "--template",
                                    "System Trace" if trace == "scheduler" else "Metal System Trace",
                                    "--attach", str(proc.pid),
                                    "--time-limit", "4s", "--output", str(folder / "capture.trace")],
                                   stdout=trace_log, stderr=subprocess.STDOUT, check=True, timeout=120)
            else:
                time.sleep(1.4)
            if (profile == "foreground" or focused_metal) and proc.poll() is None:
                subprocess.run(
                    [
                        "osascript",
                        "-e",
                        f'tell application "System Events" to set frontmost of first application process whose unix id is {proc.pid} to true',
                    ],
                    check=True,
                )
            if proc.wait(seconds + 45):
                raise RuntimeError(folder)
        finally:
            if proc.poll() is None:
                proc.kill()


def mode_for_trial(phase, n):
    if phase == "guard":
        # Exercise legacy r_asyncPresent 2 with the safe image count.
        return 2
    if n in (1, 2):
        return 1 if phase == "queue" else 0
    return 0


def matrix(phase):
    if phase in ("spike", "gpu"):
        yield "vulkan", 4, 90, 0, 0
    elif phase == "matched":
        for api in APIS + APIS[::-1]:
            yield api, 4, 600, 250, 0
    elif phase == "long":
        for api in APIS:
            for i in (3, 4, 4, 3):
                yield api, i, 600, 250, 0
        for api in APIS + APIS[::-1]:
            yield api, 4, 600, 250, 0
    elif phase in ("short", "aim"):
        for cap in (250,) if phase == "short" else (250, 500, 0):
            for i in range(5) if cap == 250 else [4]:
                for api in APIS:
                    yield api, i, 90, cap, int(phase == "short" and cap == 250)
    elif phase == "queue":
        for _ in range(4):
            yield "vulkan", 4, 90, 250, 0
    elif phase == "passes":
        yield "metal", 4, 90, 250, 0
    elif phase == "guard":
        for _ in range(2):
            yield "vulkan", 4, 10, 250, 0
    elif phase == "smoke":
        for api in APIS:
            yield api, 0, 10, 250, 0
    else:
        raise ValueError(phase)


def gains(before, after):
    # Do not reward lower thread time bought with worse throughput or tails.
    if after["fps"] < before["fps"] * 0.99 or after["p99"] > before["p99"] * 1.03:
        return set()
    metrics = set()
    if after["fps"] >= before["fps"] * 1.05:
        metrics.add("fps")
    if after["p99"] <= before["p99"] * 0.90:
        metrics.add("p99")
    if 0 < after["cpu_ms"] <= before["cpu_ms"] * 0.90:
        metrics.add("cpu_ms")
    return metrics


def binary_id(api):
    digest = hashlib.sha256()
    for name in ("wired-probe.arm64", f"wired_{api}_arm64.dylib"):
        digest.update((BIN / name).read_bytes())
    return digest.hexdigest()


def check_gain(baseline, candidate, api):
    from mac_frequency import match, windows
    from mac_results import stats

    groups = []
    for label in (baseline, candidate):
        for i in range(2):
            trial = BIN / label / f"{i:02}-{api}-1111-250"
            if label == candidate and trial.with_suffix(".build").read_text() != binary_id(api):
                raise ValueError("Re-screen the current build")
            if "TASK280 profile=background" not in (trial / "client.log").read_text(errors="replace"):
                raise ValueError("Expected a hidden screening run")
            groups.append([x for x in windows(trial, 15) if 0 <= x["cpu"] <= 20])
    pairs = list(match(groups))
    if len(pairs) < 5:
        raise ValueError("Need five matched low-load seconds per trial")
    metrics = []
    for group in zip(*pairs):
        frame = stats([t for w in group for t in w["frame"]])
        metrics.append(dict(fps=1000/frame["mean"], p99=frame["p99"],
                            cpu_ms=statistics.mean(t for w in group for t in w["cpu_ms"])))
    print("Matched seconds", len(pairs), metrics, flush=True)
    if not (gains(metrics[0], metrics[2]) & gains(metrics[1], metrics[3])):
        raise ValueError("No repeatable gain, keeping Wired in the background")


def trials(args):
    if args.profile == "foreground" and args.phase == "runtime" and args.api == "metal" and not args.compare:
        return [("metal", 4, args.seconds, 250, 0)]
    if args.profile in ("windowed", "fullscreen"):
        diagnostic = args.phase == "passes" and args.api == "metal"
        if (args.phase != "runtime" and not diagnostic) or args.compare:
            raise ValueError("Visible replay requires runtime or Metal passes")
        return [(args.api, 4, getattr(args, "seconds", 15), 250, 0)]
    if args.profile == "foreground":
        if args.phase != "screen" or not args.compare:
            raise ValueError("Foreground requires screen --compare BASE CANDIDATE")
        try:
            check_gain(*args.compare, args.api)
        except ValueError as error:
            print(error, flush=True)
            return []
        return [(args.api, 4, 15, 250, 0)]
    if args.compare:
        raise ValueError("Use --compare with foreground")
    if args.phase == "screen":
        return [(args.api, 4, 15, 250, 0)] * 2
    return matrix(args.phase)


def runtime_failures(result):
    """TASK-283.6 uses real display receipts even for synthetic SDL events."""
    failures = []
    if result["profile"] not in ("windowed", "fullscreen", "foreground") or not result.get("displayed"):
        return ["missing visible presentation evidence"]
    if result.get("occluded_frames"):
        failures.append("window occluded during measurement")
    if result["fps"] < 250:
        failures.append("client below 250 FPS")
    for key in ("move", "press"):
        stats = result[key]
        if not stats["n"] or stats["n"] < .95 * stats["scheduled"]:
            failures.append(f"{key} below 95% matched")
        elif stats["mean"] >= 6 or stats["p99"] >= 6:
            failures.append(f"{key} mean or P99 at least 6 ms")
    return failures


def main():
    from mac_results import report

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phase")
    parser.add_argument("label")
    parser.add_argument("--profile", choices=["background", "foreground", "windowed", "fullscreen"], default="background")
    parser.add_argument("--api", choices=APIS, default="metal")
    parser.add_argument("--compare", nargs=2, metavar=("BASE", "CANDIDATE"))
    parser.add_argument("--prioritize-input", action="store_true",
                        help="exercise cl_frameAdmission 3 with the normal runtime gates")
    parser.add_argument("--logical-pixels", action="store_true", help="request 1x fullscreen backing")
    parser.add_argument("--seconds", type=int, choices=(8, 15, 30, 60), default=15)
    args = parser.parse_args()
    if args.logical_pixels and args.profile != "fullscreen":
        parser.error("--logical-pixels requires fullscreen")
    if args.seconds != 15 and args.phase != "runtime":
        parser.error("--seconds requires runtime")
    phase, label = args.phase, args.label
    if not label or Path(label).name != label or label == "..":
        raise ValueError("Use a new run name under the probe directory")
    if args.prioritize_input and (phase not in ("runtime", "passes") or args.profile not in ("windowed", "fullscreen")):
        raise ValueError("--prioritize-input requires a visible runtime or passes test")
    first = int(os.getenv("WIRED_TEST_FIRST", "0"))
    if first and (phase != "matched" or not 0 < first < 4):
        raise ValueError("Resume only a matched ABBA run")
    for n, (api, i, seconds, cap, rates) in enumerate(trials(args)):
        if n < first:
            continue
        switches = POLICY[i]
        if args.prioritize_input:
            switches = "3" + switches[1:]
        elif phase == "runtime" and api == "metal" and os.getenv("WIRED_TEST_METAL_LOW_LATENCY") == "1":
            switches = "2" + switches[1:]
        path = BIN / label / f"{n:02}-{api}-{switches}-{cap}"
        if (path / "summary.json").exists():
            raise FileExistsError("Use a fresh run label to avoid mixing builds")
        path.parent.mkdir(exist_ok=True)
        print(path, flush=True)
        sensor = os.getenv("WIRED_TEST_SENSOR")
        if phase == "screen":
            sensor = sensor or "./lens-review/drawABBA/system"
            if path.exists():
                raise FileExistsError(path)
            path.with_suffix(".build").write_text(binary_id(api))
        if os.getenv("WIRED_TEST_QUIET") == "1":
            wait_for_quiet_host(sensor, path.with_suffix(".preflight"))
        monitor = None
        if sensor:
            with path.with_suffix(".csv").open("w") as out:
                monitor = subprocess.Popen(
                    [sensor, str(seconds + 60)],
                    stdout=out,
                    stderr=subprocess.DEVNULL,
                )
        try:
            with on_ac(path.with_suffix(".power")):
                run(path, api, switches, seconds, cap, rates,
                    mode_for_trial(phase, n), phase == "gpu", args.profile,
                    split=n if phase == "guard" else 0, logical_pixels=args.logical_pixels,
                    focused_runtime=phase == "runtime")
        finally:
            if monitor:
                monitor.terminate()
                monitor.wait()
        if monitor and not path.with_suffix(".csv").stat().st_size:
            raise RuntimeError("Missing sensor data")
        result = report(path, seconds)
        has_passes = "METAL_PASS world " in (path / "client.log").read_text(
            errors="replace"
        )
        if has_passes != (phase == "passes"):
            raise RuntimeError(
                "Rebuild private probe with WIRED_TEST_PASSES=1 only for passes"
            )
        if (
            api == "vulkan"
            and phase == "matched"
            and "TASK280 images=3 requested=0 split=0" not in result["meta"]
        ):
            raise RuntimeError("Unexpected swapchain or split submission")
        if phase == "guard":
            expected = f"TASK280 images=3 requested={n} split={n}"
            if expected not in result["meta"]:
                raise RuntimeError(f"Expected {expected}, saw {result['meta']}")
        print(result, flush=True)
        if result["profile"] != args.profile or set(result["weapons"]) != {2}:
            raise RuntimeError("Wrong profile or weapon")
        if args.profile == "background":
            continue
        if result["releases"] != result["press"]["scheduled"]:
            raise RuntimeError("Missing button release")
        if phase == "runtime":
            failures = runtime_failures(result)
            if failures:
                raise SystemExit("TASK-283.6 failed — " + ", ".join(failures))
        if not result["eligible"]:
            print(
                "Rejected for target validation: insufficient unique display coverage",
                flush=True,
            )


if __name__ == "__main__":
    main()
