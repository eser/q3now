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

BIN = Path("task280").resolve()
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


def run(folder, api, switches, seconds, cap, rates, async_mode, gpu_trace=False, profile="background"):
    folder = folder.resolve()
    if profile not in ("foreground", "background"):
        raise ValueError(profile)
    hidden = profile == "background"
    env = os.environ.copy()
    env.pop("WIRED_TEST_HIDDEN", None)
    env.pop("SDL_MAC_BACKGROUND_APP", None)
    if hidden:
        env.update(WIRED_TEST_HIDDEN="1", SDL_MAC_BACKGROUND_APP="1")
    base = folder / "home/base"
    base.mkdir(parents=True)
    for name in ("materials", "pax01.sw3z"):
        (base / name).symlink_to((BIN / "base" / name).resolve(strict=True))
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
        "s_volume": 0,
        "s_musicVolume": 0,
        "con_notifytime": 0,
        "r_gpuSpeeds": 50000 if gpu_trace else 0,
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
    cfg += "bind MOUSE1 +attack\nmap arena1\nwaitForMap\nwait 260\nviewpos\nwait 500\n"
    cfg += f"set r_dlightShadowProfile 0\nlog renderer.ral warn\nset wired_trial {seconds}\n"
    (base / "trial.cfg").write_text(cfg)
    opts = {
        "cl_renderer": api,
        "fs_installpath": BIN / "install",
        "fs_homepath": base.parent,
        "r_mode": -1,
        "r_customwidth": 1280,
        "r_customheight": 720,
        "r_fullscreen": 0,
        "r_swapInterval": 0,
        "r_renderScale": 0,
        "com_automated": int(hidden),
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
        "r_lightWatch": 0,
        "r_shadowCasterCull": 1,
        "r_shadowModels": 0,
    }
    env.pop("WIRED_TEST_TWO_IMAGES", None)
    split = int(async_mode in (-2, -3))
    if async_mode in (-1, -2):
        env["WIRED_TEST_TWO_IMAGES"] = "1"
        async_mode = 0
    elif async_mode == -3:
        async_mode = 0
    if api == "vulkan":
        opts.update(r_asyncPresent=async_mode, r_vkSplitPresent=split, r_presentHz=0)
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
            time.sleep(1.4)
            if not hidden and proc.poll() is None:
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
        return (-2, -3)[n]
    if n in (1, 2):
        return {"queue": 2, "images": -1}.get(phase, 0)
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
    elif phase in ("queue", "images"):
        for _ in range(4):
            yield "vulkan", 4, 90, 250, 0
    elif phase == "passes":
        yield "metal", 4, 90, 250, 0
    elif phase == "guard":
        for _ in range(2):
            yield "vulkan", 4, 90, 250, 0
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


def main():
    from mac_results import report

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("phase")
    parser.add_argument("label")
    parser.add_argument("--profile", choices=["background", "foreground"], default="background")
    parser.add_argument("--api", choices=APIS, default="metal")
    parser.add_argument("--compare", nargs=2, metavar=("BASE", "CANDIDATE"))
    args = parser.parse_args()
    phase, label = args.phase, args.label
    if not label or Path(label).name != label or label == "..":
        raise ValueError("Use a new run name under task280")
    first = int(os.getenv("WIRED_TEST_FIRST", "0"))
    if first and (phase != "matched" or not 0 < first < 4):
        raise ValueError("Resume only a matched ABBA run")
    for n, (api, i, seconds, cap, rates) in enumerate(trials(args)):
        if n < first:
            continue
        path = BIN / label / f"{n:02}-{api}-{POLICY[i]}-{cap}"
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
                run(path, api, POLICY[i], seconds, cap, rates,
                    mode_for_trial(phase, n), phase == "gpu", args.profile)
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
            expected = f"TASK280 images={2 + n} requested=1 split={n}"
            if expected not in result["meta"]:
                raise RuntimeError(f"Expected {expected}, saw {result['meta']}")
        print(result, flush=True)
        if result["profile"] != args.profile or set(result["weapons"]) != {2}:
            raise RuntimeError("Wrong profile or weapon")
        if args.profile == "background":
            continue
        if result["releases"] != result["press"]["scheduled"]:
            raise RuntimeError("Missing button release")
        if not result["eligible"]:
            print(
                "Rejected for target validation: insufficient unique display coverage",
                flush=True,
            )


if __name__ == "__main__":
    main()
