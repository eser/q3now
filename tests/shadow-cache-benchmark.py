#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Point shadows on arena1. Pass the client binary and a populated private test home.
Example: python3 tests/shadow-cache-benchmark.py build/wired.arm64 build/test-home build/results --install build/test-install
"""
import argparse
from contextlib import nullcontext
import json
import math
from datetime import datetime
import re
import shutil
import statistics
import subprocess
import sys
import uuid
from pathlib import Path

from lib import presentation_etw, presentation_motion
from lib.frame_hitches import summarize_hitches, attach_scheduler


def presentation_metrics(text, frames, seconds=600):
    from render_profile import exact_frame_intervals, metrics
    lines = [line.split('] ', 1)[-1].strip() for line in text.splitlines()]
    samples = exact_frame_intervals(lines)
    contexts = re.findall(
        r'frame window context v1: bucket=(\d+) count=(\d+) focused=(\d+) minimized=(\d+) automated=(\d+)', text)
    if len(samples) != frames - 1 or sum(int(c[1]) for c in contexts) != frames:
        raise RuntimeError('Incomplete presentation trial')
    for i, (bucket, count, focused, minimized, automated) in enumerate(contexts, 1):
        if int(bucket) != i or count != focused or minimized != '0' or automated != '0':
            raise RuntimeError(f'Invalid focus or context in bucket {bucket}')
    elapsed = 0
    for n, interval in enumerate(samples, 1):
        elapsed += interval
        if elapsed >= seconds * 1_000_000_000:
            window = samples[:n]
            return dict(metrics(window), hitches=summarize_hitches(text, window), seconds=elapsed / 1e9, intervals=n,
                        frame_stddev_ms=statistics.pstdev(window) / 1e6,
                        p999_ms=sorted(window)[math.ceil(.999 * n) - 1] / 1e6)
    raise RuntimeError(f'Less than {seconds} seconds of frame evidence')


def sample_frames(args):
    # Vulkan publishes shadow work once per second. An uncapped editor
    # can finish 650 frames before the first counter is available.
    return 1300 if args.editor_scale and args.renderer == 'vulkan' else 650


def measure(args, budget, label, cull, *, models=0, csm=0, forward=1, radius=300, cache=0):
    base = args.home / 'base'
    token = f'{label}_{uuid.uuid4().hex[:12]}'
    commands = [
        'set s_volume 0', 'set s_musicVolume 0', f'set com_maxfps {args.fps_limit}', 'set r_swapInterval 0',
        'set fixedtime 8', 'set cg_drawHUD 0', 'set cg_drawGun 0', 'set g_autoBots 0',
        'set g_minplayers 0', 'set con_notifytime 0', 'set r_dlightShadowTest 800',
        'set r_dlightShadowTestN 4', 'set r_dlightShadowProfile 1', 'set r_pinShaderTime 1',
        'set r_hdrAutoExposure 0', 'map arena1', 'waitForMap', 'wait 120', 'cmd noclip',
        'wait 20', 'cmd setviewpos 900 1432 50 96', 'wait 120', 'viewpos',
        'log renderer.timing debug', 'set r_gpuSpeeds 1',
        'echo START_BENCH', 'wait 650', 'echo END_BENCH', 'set r_gpuSpeeds 0', 'wait 20',
        f'screenshot {token} png silent', 'wait 15', 'quit'
    ]
    if args.live_input or args.aim_fire:
        # Use normal simulation and visibility for manual aim and single shots.
        commands.remove('cmd noclip')
        commands.remove('cmd setviewpos 900 1432 50 96')
        for key, value in [('fixedtime', 0), ('cg_drawGun', 1), ('cg_drawHUD', 1), ('r_pinShaderTime', 0)]:
            i = next(i for i, cmd in enumerate(commands) if cmd.startswith(f'set {key} '))
            commands[i] = f'set {key} {value}'
    settings = dict(cl_renderer=args.renderer, fs_homepath=args.home, r_fullscreen=0,
                    r_mode=-1, r_swapInterval=0, r_renderScale=0, com_maxfps=args.fps_limit, r_shadowModels=0, r_customwidth=1280, r_customheight=720, com_automated=1,
                    sv_cheats=1, sv_pure=0, r_forwardPlus=forward, r_ao=0, r_shadows=1,
                    r_dlightShadows=int(budget > 0), r_dlightShadowK=max(budget, 1),
                    r_csm=csm, r_shadowCasterCull=cull, r_gpuSpeeds=0)
    # A prior split-present experiment may have archived its setting in
    # the benchmark home. Pin the production path for comparable sweeps.
    if args.renderer == "vulkan":
        settings["r_vkSplitPresent"] = args.vk_split_present
        commands.insert(commands.index('set r_gpuSpeeds 1'), 'set r_vkDebugTiming 1')
    if args.warm_light_cache:
        settings.update(r_lightCache=1, r_lightWatch=0)
    if args.light_cache:
        settings.update(r_lightCache=cache, r_lightCacheBudget=2)
        # A mutable atlas must be requested before map load. Toggle after the
        # camera settles, keeping restore/refill work outside the warm timing.
        start = commands.index('log renderer.timing debug')
        commands[start:start] = [
            'set r_lightCache 0', 'wait 30', 'echo START_REFILL',
            f'set r_lightCache {cache}', 'wait 10', 'echo END_REFILL', 'wait 30']
    if args.light_cache_refill:
        settings.update(r_lightCache=1, r_lightCacheBudget=2)
        start = commands.index('log renderer.timing debug')
        # A new mix can reuse raw RGB. Repeating it immediately after a
        # restore isolates layer reuse in the same process and camera.
        trials = []
        for step in range(6):
            for kind in ('MISS', 'HIT'):
                trials += ['set r_lightCache 0', 'wait 30', f'echo BEGIN_{kind}',
                           f'set r_lightCache {0.93 + step * 0.01:.2f}', 'wait 10',
                           f'echo DONE_{kind}', 'wait 30']
        commands[start:start] = trials
    if args.light_cache_stress:
        settings.update(r_lightCache=1, r_lightCacheBudget=2)
        # Cross frame boundaries with jobs pending, then destroy the world.
        start = commands.index('echo START_BENCH')
        commands[start:start] = (
            ['set r_lightCache 0', 'wait 1', 'set r_lightCache 1', 'wait 1',
             'set r_lightCache 0.5', 'wait 2', 'set r_lightCache 1', 'wait 10'] * 12 +
            ['set r_lightCache 0', 'wait 10', 'set r_lightCache 1', 'wait 1',
             'map arena1', 'waitForMap', 'wait 90'])
    if args.model_sweep or args.lighting:
        settings.update(r_shadowModels=models,
                        cg_thirdPerson=1, cg_thirdPersonRange=115, cg_thirdPersonAngle=25, r_dlightShadowTestHeight=55,
                        model='visor/default')
        commands[commands.index('cmd setviewpos 900 1432 50 96')] = 'cmd setviewpos 900 1432 50 96 32'
        commands[commands.index('cmd noclip')] = 'wait 1'
        commands[commands.index('set r_dlightShadowTest 800')] = f'set r_dlightShadowTest {radius}'
        commands[commands.index('set r_dlightShadowTestN 4')] = 'set r_dlightShadowTestN 2'
    if args.lighting:
        settings.update(r_shadows=0, r_hdr=1, r_bloom=0, r_opticalSpread=0)
        commands[commands.index('wait 650')] = 'wait 85'
        commands.insert(0, 'set cg_visorIQM 1')
        commands.insert(0, 'set r_pbr 1')
    if args.presentation_abba:
        if args.renderer == 'vulkan':
            settings.update(r_asyncPresent=args.async_mode, r_presentHz=0)
        settings.update(cl_frameAdmission=1,
                        r_fullscreen=1, r_windowPolicy='borderless', com_automated=0,
                        in_mouse=int(bool(args.presentmon or args.aim_fire)), r_lightCache=1, r_lightWatch=0)
        # Keep the unpaced control explicit even when the client defaults to on.
        if sys.platform == 'win32':
            settings['cl_motionPacing'] = int(args.motion_pacing)
            commands.insert(0, f'set cl_inputWake {int(args.input_wake)}')
            commands.insert(0, f'set cl_inputWakeSpread {int(args.input_wake_spread)}')
        # Keep each exec below the engine command buffer limit.
        loop = base / f'{token}_loop.cfg'
        motion = [f'set r_dlightShadowTestHeight {40+8*abs(i%50-25)}; wait 1' for i in range(500)]
        start = commands.index('wait 650')
        seconds = args.aim_seconds if args.aim_fire else 10 if args.etw_probe else 600
        # Each block is two seconds at 250 FPS. Leave room for clock drift.
        loops = seconds // 2 + (2 if seconds == 600 else 1)
        commands[start:start+1] = [f'exec {loop.name}'] * loops
        # The portable shadow profiler writes a warning per frame. Keep
        # the startup cache evidence but exclude disk/console I/O from ABBA.
        commands.insert(commands.index('echo START_BENCH'), 'set r_dlightShadowProfile 0')
        if args.renderer == 'vulkan' and args.aim_fire:
            # Keep initialization evidence, then stop printing two temporal
            # receipts per frame during the latency trial.
            commands.insert(commands.index('echo START_BENCH'), 'log renderer.ral warn')
        commands.insert(commands.index('echo START_BENCH'), 'wait 500' if args.etw_probe or args.aim_fire else 'wait 2500')
        # Stay below MAX_CONSOLE_LINES with both +log commands and +exec.
        for key in ('com_maxfps', 'r_gpuSpeeds', 'r_presentHz', 'r_lightWatch', 'r_shadowModels'):
            if key in settings:
                commands.insert(0, f'set {key} {settings.pop(key)}')
        if args.renderer == 'vulkan':
            commands.insert(0, 'log renderer.vk info')
            # Startup logs are filtered before the console processes +log.
            commands.insert(0, 'log renderer.init info; gfxinfo')
    if args.moving:
        # Four vertically oscillating lights. Reverse without repeating endpoints.
        motion = [f'set r_dlightShadowTestHeight {40+8*abs(i%50-25)}; wait 1' for i in range(sample_frames(args))]
        start = commands.index('wait 650')
        commands[start:start+1] = motion
    if args.editor_scale:
        # Exercise the pause menu entry and actual pixel hit targets. Do not
        # write a sidecar in the benchmark profile.
        scale = args.editor_scale

        def pointer(x, y):
            return f'wui_pointer {x * scale} {y * scale}'

        settings.update(r_lightCache=1, r_lightWatch=0, r_uiDpiScaleTest=scale)
        start = commands.index('echo START_BENCH')
        commands[start:start] = [
            'log renderer debug', 'wui_push ingame', 'wait 100', pointer(1178, 35), 'wui_pointer_click',
            'wait 100', pointer(1054, 438), 'wui_pointer_click', 'wait 10',
            pointer(640, 360), 'wui_pointer_button down', pointer(521, 310),
            'wui_pointer_button up', pointer(1090, 268), 'wui_pointer_click',
            pointer(1120, 388), 'wui_pointer_button down', 'wait 100']
        if label.endswith('_drag'):
            start = commands.index('echo START_BENCH') + 1
            for i in range(0, sample_frames(args), 10):
                offset = start + i
                commands[offset] = pointer(1130 + (i // 10 % 5) * 7, 388) + '; ' + commands[offset]
        commands.insert(commands.index('echo END_BENCH') + 1, 'wui_pointer_button up')
    if args.refill_sweep:
        settings.update(r_lightCache=1, r_lightCacheBudget=2)
        start = commands.index('wait 650')
        commands[start:start+1] = [f'set r_lightCache {v}; wait 130' for v in (.91,.93,.95,.97,.99)]
    if args.profile:
        commands[commands.index('echo START_BENCH')] = 'set com_perfTrace 1; echo START_BENCH'
        commands[commands.index('echo END_BENCH')] = 'echo END_BENCH; set com_perfTrace 0'
        if args.aim_fire or args.live_input:
            # A long chain of wait commands would queue +attack behind quit.
            start = commands.index('set com_perfTrace 1; echo START_BENCH')
            commands[start:] = [f'set com_perfTraceQuitFrames {loops * len(motion)}',
                                'bind MOUSE1 +attack', commands[start]]
        settings.update(r_gpuSpeeds=1)
    if args.install:
        settings['fs_installpath'] = args.install.resolve()
    cfg = base / f'{token}.cfg'
    shot = base / 'screenshots' / f'{token}.png'
    with cfg.open('x') as stream:
        stream.write('\n'.join(commands) + '\n')
    argv = [str(args.client.resolve()), '+log', 'renderer.ral', 'info']
    for name, value in settings.items():
        argv.extend(['+set', name, str(value)])
    log = args.out / f'{label}.log'
    if args.presentation_abba:
        if args.renderer == 'vulkan':
            argv.extend(['+log', 'renderer.vk', 'info'])
        loop.write_text('\n'.join(motion) + '\n')
    etw = args.out / f'{label}.etw.csv'
    capture = (presentation_etw.capture(args.presentmon, args.client, etw)
               if args.presentmon else nullcontext())
    try:
        with capture, log.open('w') as stream:
            with subprocess.Popen(argv + ['+exec', cfg.name], cwd=args.client.resolve().parent,
                                  stdin=subprocess.DEVNULL, stdout=stream, stderr=subprocess.STDOUT) as client:
                try:
                    with presentation_etw.kernel_capture(args.kernel_etw, client, log):
                        if args.aim_fire:
                            replay = presentation_motion.replay(client, log, True, aim_fire=True, aim_seconds=args.aim_seconds)
                        elif args.replay_mouse:
                            replay = presentation_motion.replay(client, log, args.etw_probe, args.mouse_pattern)
                        status = client.wait(timeout=1500 if args.presentation_abba and not args.etw_probe else 180)
                except BaseException:
                    client.kill()
                    raise
                if status:
                    raise subprocess.CalledProcessError(status, client.args)
    finally:
        cfg.unlink(missing_ok=True)
        if args.presentation_abba:
            loop.unlink(missing_ok=True)
    text = log.read_text(errors='replace')
    if args.presentation_abba:
        if 'light-cache: GPU page ready' not in text.split('START_BENCH')[0] or 'light-cache: GPU unavailable' in text:
            raise RuntimeError(f'Check GPU light cache in {log}')
        displays = re.findall(r'Initializing (\w+) display', text)
        if not displays or displays[-1].lower() != args.renderer:
            raise RuntimeError(f'Check requested renderer {args.renderer} in {log}')
        if args.renderer == 'vulkan':
            active = 'Vulkan async presentation: active' in text
            if active != bool(args.async_mode) or 'Vulkan async presentation: unavailable' in text:
                raise RuntimeError(f'Check Vulkan IMMEDIATE swapchain and worker in {log}')
        result = presentation_metrics(text, loops * len(motion), seconds)
        device = re.findall(r'VK_RENDERER: ([^\r\n]+)' if args.renderer == 'vulkan' else
                            r'Wired native OpenGL RAL: registration ready .*? device=(.+?) driver=', text)
        result['device'] = device[-1].strip() if device else None
        if args.aim_fire:
            result['sdl_to_client'] = {
                key: presentation_etw.distribution([int(ns) / 1e6 for ns in re.findall(pattern, text)])
                for key, pattern in [('motion', r'mouse sample v2: .*?motion_age_ns=(\d+)'),
                                     ('primary', r'primary sample v1: .*?click_age_ns=(\d+)')]}
        if shot.is_file():
            shutil.move(str(shot), args.out / f'{label}.png')
        if args.presentmon:
            try:
                ticks = (presentation_motion.read_ticks(log.with_suffix('.motion.csv'), args.etw_probe, args.mouse_pattern)
                         if args.replay_mouse else None)
                primary_ticks = None
                if args.aim_fire:
                    ticks, primary_ticks = presentation_motion.aim_fire_ticks(log.with_suffix('.aim.csv'), args.aim_seconds)
                result['etw'] = presentation_etw.summarize(etw, client.pid, text, result['seconds'],
                                                           primary_ticks=primary_ticks,
                                                           replay_ticks=ticks, dense=args.mouse_pattern in ('125hz', '500hz', 'dense'),
                                                           hitches=result['hitches'])
            except (KeyError, ValueError, FileNotFoundError) as exc:
                result.update(etw=None, etw_error=str(exc))
                print(f'{label}: ETW unavailable ({exc}). Check {etw.with_suffix(".txt")}', flush=True)
            else:
                if args.kernel_etw:
                    attach_scheduler(result['hitches'], log.with_suffix('.scheduler.csv'), result['etw']['qpc_hz'])
                if not result['etw']['input_to_display']:
                    print('PresentMon reported no input ages. Check the separate SDL and client sample metrics.',
                          flush=True)
        if args.replay_mouse or args.aim_fire:
            result['mouse_replay'] = replay
        return result
    if args.editor_scale:
        setup, window = text.split('START_BENCH', 1)
        for action in ('create', 'move', 'rgb', 'power'):
            if f'lightEdit {action} id=' not in setup:
                raise RuntimeError(f'Missing editor action {action} in {log}')
        if window.split('END_BENCH')[0].count('lightEdit power id=') != (sample_frames(args) // 10 if label.endswith('_drag') else 0):
            raise RuntimeError(f'Unexpected number of slider edits in {log}')
    if args.warm_light_cache and ('light-cache: GPU page ready' not in text.split('START_BENCH')[0]
                                  or 'light-cache: GPU unavailable' in text):
        raise RuntimeError('Expected a warm GPU light cache before measuring')
    if args.light_cache_refill:
        if 'light-cache: GPU unavailable' in text or 'light-cache: GPU page ready' not in text:
            raise RuntimeError(f'No GPU page production in {log}')
        for kind in ('MISS', 'HIT'):
            markers = re.findall(r'^(\d\d:\d\d:\d\d\.\d+)\S* .*?\b(?:BEGIN|DONE)_' + kind + r'\b', text, re.M)
            if len(markers) != 12:
                raise RuntimeError(f'Incomplete {kind} trials in {log}')
            times = [datetime.strptime(t, '%H:%M:%S.%f') for t in markers]
            samples = [round((b-a).total_seconds() % 86400 * 1000, 2)
                       for a, b in zip(times[::2], times[1::2])]
            print(kind, 'first ten frames (ms)', samples, 'median', statistics.median(samples))
    if args.light_cache_stress or (args.light_cache and cache):
        required = 2 if args.light_cache_stress else 1
        if text.count('light-cache: GPU page ready') < required or 'light-cache: GPU unavailable' in text:
            raise RuntimeError(f'GPU page production failed in {log}')
    if args.light_cache:
        if 'portable upload transaction rejected' in text:
            raise RuntimeError(f'Lightmap update failed in {log}')
        refill = re.findall(r'^(\d\d:\d\d:\d\d\.\d+)\S* .*?\b(?:START|END)_REFILL\b', text, re.M)
        if len(refill) != 2:
            raise RuntimeError(f'Missing refill timing in {log}')
        start, end = (datetime.strptime(t, '%H:%M:%S.%f') for t in refill)
        print(label, 'first 10 frames (ms)', round((end-start).total_seconds() % 86400 * 1000, 2))
    if args.lighting and 'Visor model: IQM' not in text:
        raise RuntimeError(f'Expected Visor IQM in {log}')
    if text.count('START_BENCH') != 1:
        raise RuntimeError(f'Missing or duplicate benchmark marker in {log}')
    markers = re.findall(r'^(\d\d:\d\d:\d\d\.\d+)\S* .*?\b(?:START|END)_BENCH\b', text, re.M)
    if not args.lighting and len(markers) == 2:
        start, end = (datetime.strptime(t, '%H:%M:%S.%f') for t in markers)
        seconds = (end-start).total_seconds() % 86400
        if seconds:
            print(label, f'{sample_frames(args)/seconds:.1f} fps, {seconds*1000/sample_frames(args):.3f} ms/frame')
    if args.refill_sweep or args.moving:
        from render_profile import verify_sweep
        verify_sweep(label, text)
    text = text.split('START_BENCH')[1]
    if 'END_BENCH' not in text or not shot.is_file():
        raise RuntimeError(f'Incomplete capture in {log}')
    text = text.split('END_BENCH')[0]
    work = re.findall(r'shadow-work backend=\w+ faces=(\d+) hits=(\d+).*', text)
    expected = (6*budget, 0) if args.moving else (0, 6*budget)
    if budget and (not work or (not args.model_sweep and tuple(map(int, work[-1])) != expected)):
        raise RuntimeError(f'Unexpected cache activity in {log}: {work[-1:]}')
    if budget and set(re.findall(r'shadow-work .*edge=(\d+)', text)) != {'128'}:
        raise RuntimeError(f'Unexpected point face size in {log}')
    if args.model_sweep and budget:
        counter = 'model-draws' if args.renderer == 'vulkan' else 'model-tris'
        counts = re.findall(rf'shadow-work .*{counter}=(\d+) edge=128\b', text)
        if not counts or bool(int(counts[-1])) != bool(models):
            raise RuntimeError(f'Missing resolution or unexpected caster count in {log}')
    pattern = (r'dlightShadowGpuProfile: .*gpu-ms=([\d.]+)' if args.renderer == 'vulkan'
               else r'shadow-work .*cpu-us=(\d+)')
    samples = list(map(float, re.findall(pattern, text)))
    if budget and not samples:
        raise RuntimeError(f'Missing profile in {log}')
    if not args.lighting:
        print(label, 'GPU ms' if args.renderer == 'vulkan' else 'CPU plan us',
              statistics.median(samples) if samples else 'off', 'samples', len(samples))
    output = args.out / f'{label}.png'
    with shot.open('rb') as stream:
        header = stream.read(24)
        if not header.startswith(b'\x89PNG\r\n\x1a\n') or shot.stat().st_size < 36:
            raise RuntimeError(f'Invalid screenshot in {shot}')
        stream.seek(-8, 2)
        if stream.read(4) != b'IEND':
            raise RuntimeError(f'Truncated screenshot in {shot}')
    shutil.move(str(shot), str(output))
    return output


def lighting_probe(args):
    def sample(label, **options):
        path = measure(args, 0, label, 1, **options)
        rgb = subprocess.check_output(['ffmpeg', '-loglevel', 'error', '-i', path,
            '-vf', 'scale=320:180', '-pix_fmt', 'rgb24', '-f', 'rawvideo', '-'])
        # Center of the third-person torso, excluding the floor and doorway.
        torso = b''.join(rgb[(y*320+154)*3:(y*320+166)*3] for y in range(93, 116))
        print(label, 'scene', round(statistics.mean(rgb), 2), 'torso', round(statistics.mean(torso), 2))
        return rgb, torso

    base = sample('base', radius=0)
    lit = sample('lit')
    for region, dark, bright in zip(('scene', 'torso'), base, lit):
        if statistics.mean(bright) - statistics.mean(dark) < 10:
            raise RuntimeError(f'Insufficient {region} response to direct light')
    if args.renderer == 'vulkan':
        classic = sample('classic', forward=0)
        for region, reference, actual in zip(('scene', 'torso'), classic, lit):
            error = statistics.mean(abs(a-b) for a, b in zip(reference, actual))
            print(region, 'Forward+ mean absolute error', round(error, 2))
            if error > 3:
                raise RuntimeError(f'Forward+ {region} differs from classic lighting')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('client', 'home', 'out'):
        parser.add_argument(name, type=Path)
    parser.add_argument('--renderer', choices=['vulkan', 'metal', 'opengl'], default='vulkan')
    parser.add_argument('--install', type=Path)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--light-cache-refill', action='store_true', help='Pair uncached mixes with repeat restores')
    mode.add_argument('--light-cache-stress', action='store_true', help='Stress GPU job lifetime across toggles and reload')
    mode.add_argument('--light-cache', action='store_true', help='Compare baked and runtime diffuse pages on arena1')
    mode.add_argument('--model-sweep', action='store_true')
    mode.add_argument('--lighting', action='store_true', help='Check scene and IQM response to two white lights')
    parser.add_argument('--profile', action='store_true', help='Record exact frame intervals and GPU page timings')
    mode.add_argument('--editor-scale', type=int, choices=(1, 2), help='WiredUI light editor at 1x or 2x window density')
    mode.add_argument('--renderer-abba', action='store_true',
                      help='Four focused 250 FPS trials (600s or 90s by default with --aim-fire): Vulkan, OpenGL, OpenGL, Vulkan')
    mode.add_argument('--etw-probe', action='store_true',
                      help='One short 10s presentation check with --presentmon and --renderer vulkan or opengl')
    mode.add_argument('--presentation-abba', action='store_true',
                      help='Four focused 600s Vulkan trials at 250 FPS with async presentation 0/1/1/0')
    mode.add_argument('--moving', action='store_true', help='1/2/4 shadow sweep with continuous vertical motion')
    mode.add_argument('--refill-sweep', action='store_true', help='Publish five atlas mixes after initial shading')
    mode.add_argument('--light-sweep', action='store_true', help='Profile 1/2/4 cached shadow lights in alternating order')
    parser.add_argument('--baseline', type=Path, help='Compare a sweep with a previous directory from the same device')
    mode.add_argument('--paired-client', type=Path, help='Alternate against this reference client with two moving lights')
    parser.add_argument('--paired-install', type=Path, help='Matching reference install for --paired-client')
    parser.add_argument('--warm-light-cache', action='store_true', help='Use runtime light pages in both paired builds')
    parser.add_argument('--fps-limit', type=int, default=0, help='Client frame cap (0 for uncapped)')
    parser.add_argument('--presentmon', type=Path, help='Intel PresentMon console executable for Windows ETW')
    parser.add_argument('--replay-mouse', action='store_true',
                        help='Send balanced relative mouse sweeps to the focused Windows client during ETW capture')
    parser.add_argument('--mouse-pattern', choices=list(presentation_motion.RATES), default='fixed',
                        help='Replay timing: fixed 50 Hz, phase sweep at 50 Hz, irregular, 125hz, 500hz or dense (1000 Hz)')
    parser.add_argument('--live-input', action='store_true',
                        help='Manual aim and primary fire with normal simulation, weapon and HUD')
    parser.add_argument('--aim-fire', action='store_true',
                        help='Windows probe with automatic aim and isolated Mouse1 presses')
    parser.add_argument('--aim-seconds', type=int, choices=(90, 600),
                        help='Duration per --aim-fire trial in seconds (default 90)')
    parser.add_argument('--kernel-etw', type=Path, help='Optional hitch_etw.exe helper for separate scheduler diagnostic runs')
    parser.add_argument('--motion-pacing', action='store_true', help='Enable Windows sparse mouse frame pacing')
    parser.add_argument('--input-wake', action='store_true', help='Test early frame release on Mouse1 and sparse motion')
    parser.add_argument('--input-wake-spread', action='store_true',
                        help='Spread input wake recovery as in the Windows client (omitting this flag forces spread off)')
    parser.add_argument('--vk-split-present', type=int, choices=(0, 1), default=1,
                        help='Vulkan aim probe: submit the scene and present together (0) or separately (1)')
    args = parser.parse_args()
    if args.aim_seconds and not args.aim_fire:
        parser.error('--aim-seconds requires --aim-fire')
    args.aim_seconds = args.aim_seconds or 90
    if not args.vk_split_present and (not args.aim_fire or args.renderer != 'vulkan' or args.renderer_abba):
        parser.error('--vk-split-present 0 requires a standalone Vulkan --aim-fire probe')
    if args.input_wake_spread and not (args.input_wake and args.motion_pacing):
        parser.error('--input-wake-spread requires --input-wake and --motion-pacing')
    if args.input_wake and not (args.aim_fire or args.live_input):
        parser.error('--input-wake requires --aim-fire or --live-input')
    if args.aim_fire and (sys.platform != 'win32' or args.live_input or args.replay_mouse
                         or args.presentation_abba or args.renderer == 'metal'):
        parser.error('--aim-fire requires Windows Vulkan or OpenGL and excludes other input modes and --presentation-abba')
    if args.live_input and (args.replay_mouse or not args.presentmon):
        parser.error('--live-input requires --presentmon and excludes --replay-mouse')
    if args.kernel_etw:
        if not args.presentmon or not args.kernel_etw.is_file():
            parser.error('--kernel-etw requires --presentmon and a built helper')
        args.kernel_etw = args.kernel_etw.resolve()
    if args.motion_pacing and not (args.presentmon or args.aim_fire):
        parser.error('--motion-pacing requires --presentmon')
    if args.replay_mouse and not args.presentmon:
        parser.error('--replay-mouse requires --presentmon')
    if args.mouse_pattern != 'fixed' and not args.replay_mouse:
        parser.error('--mouse-pattern requires --replay-mouse')
    if args.etw_probe and (not args.presentmon or args.renderer == 'metal'):
        parser.error('--etw-probe requires --presentmon and Vulkan or OpenGL')
    args.etw_probe = args.etw_probe or (args.aim_fire and not args.renderer_abba)
    args.presentation_abba = args.presentation_abba or args.renderer_abba or args.etw_probe
    if args.presentmon:
        if sys.platform != 'win32' or not args.presentation_abba or not args.presentmon.is_file():
            parser.error('--presentmon requires Windows, a presentation mode and a valid executable')
        args.presentmon = args.presentmon.resolve()
    if args.fps_limit < 0:
        parser.error('--fps-limit must be nonnegative')
    if args.warm_light_cache and not args.paired_client:
        parser.error('--warm-light-cache requires --paired-client')
    if bool(args.paired_client) != bool(args.paired_install):
        parser.error('Provide both --paired-client and --paired-install')
    if args.baseline:
        if not (args.light_cache or args.light_sweep or args.moving or args.refill_sweep) or args.baseline.resolve() == args.out.resolve():
            parser.error('Use a separate baseline directory with --light-cache or --light-sweep')
        args.profile = True
    args.home = args.home.resolve()
    if not (args.home / 'base').is_dir():
        parser.error('Expected an isolated test home with a base directory')
    args.out.mkdir(exist_ok=True, parents=True)
    if args.presentation_abba:
        if (not args.etw_probe and args.renderer != 'vulkan') or args.fps_limit not in (0, 250) or any(args.out.iterdir()):
            parser.error('Use 250 FPS, an empty results directory and the default renderer for ABBA')
        args.fps_limit, args.profile = 250, True
        for label in (('probe',) if args.etw_probe else ('A1', 'B1', 'B2', 'A2')):
            variant = label.startswith('B')
            if not args.etw_probe:
                args.renderer = 'opengl' if variant and args.renderer_abba else 'vulkan'
            args.async_mode = int(variant) if args.renderer == 'vulkan' else None
            print(label, args.renderer, 'r_asyncPresent', args.async_mode, flush=True)
            result = measure(args, 2, label, 1)
            result['motion_pacing'] = args.motion_pacing
            result['input_wake'] = args.input_wake
            result['input_wake_spread'] = args.input_wake_spread
            if args.renderer == 'vulkan':
                result['vk_split_present'] = args.vk_split_present
            result['live_input'] = args.live_input
            if args.presentmon:
                result['latency_goal'] = presentation_etw.latency_goal(result['etw'])
            result.update(renderer=args.renderer, r_asyncPresent=args.async_mode)
            (args.out / f'{label}.json').write_text(json.dumps(result, indent=2))
            print({**result, 'hitches': result['hitches']['counts_ge_ms']}, flush=True)
            if args.aim_fire:
                for channel, field in (('motion', 'events'), ('primary', 'presses')):
                    samples = (result['etw'][f'sdl_{channel}_to_display'] if result.get('etw')
                               else result['sdl_to_client'][channel])
                    if not samples or samples['count'] < .95 * result['mouse_replay'][field]:
                        raise SystemExit(f'{label}: insufficient {channel} replay coverage')
            if args.replay_mouse:
                motion = (result['etw'] or {}).get('sdl_motion_to_display')
                expected = result['mouse_replay']['events']
                if args.mouse_pattern in ('500hz', 'dense'):
                    # SDL reports the latest motion per moving frame.
                    expected = result['fps'] * (8 if args.etw_probe else 80)
                if not motion or abs(motion['count'] / expected - 1) > .05:
                    raise SystemExit(f'{label}: check mouse replay coverage before continuing')
            if (args.etw_probe or args.aim_fire) and args.presentmon and not result['etw']:
                raise SystemExit(f'ETW probe failed. Check {label}.json and {label}.etw.txt before continuing.')
        raise SystemExit
    def finish_profile():
        if args.profile:
            command = ['python3', str(Path(__file__).with_name('render_profile.py')), str(args.out)]
            if args.baseline:
                command.extend(['--baseline', str(args.baseline)])
            subprocess.run(command, check=True)

    if args.editor_scale:
        args.moving = args.profile = True
        from render_profile import exact_frame_intervals, metrics, shadow_trial
        for index, case in enumerate(('panel', 'drag', 'drag', 'panel')):
            label = f'moving2_{index}_{case}'
            measure(args, 2, label, 1)
            text = (args.out / f'{label}.log').read_text(errors='replace')
            samples = exact_frame_intervals([line.split('] ', 1)[-1].strip() for line in text.splitlines()])
            if len(samples) != sample_frames(args) - 1:
                raise RuntimeError(f'Incomplete editor timing for {label}')
            row = metrics(samples)
            print(label, row, shadow_trial(label, text, row['mean_ms']))
        raise SystemExit

    if args.paired_client:
        from argparse import Namespace
        from render_profile import regressions, paired_shadow_report
        args.profile = args.moving = True
        # Reverse the order halfway through to balance warm-up and drift.
        a, b = Namespace(**vars(args)), Namespace(**vars(args))
        a.client, a.install = args.paired_client, args.paired_install
        a.out, b.out = args.out / "before", args.out / "after"
        for arm in (a, b):
            arm.out.mkdir()
        for i, arm in enumerate((a, b, b, a, b, a, a, b)):
            measure(arm, 2, f"moving2_run{i}", 1)
        trials = {}
        before, trials["before"] = paired_shadow_report(a.out)
        after, trials["after"] = paired_shadow_report(b.out)
        print(json.dumps(dict(before=before, after=after, trials=trials), indent=2))
        if any(t["spread_pct"] > 10 for t in trials.values()):
            raise SystemExit("Inconclusive: frame time spread exceeds 10% within one build")
        failures = regressions(before, after)
        if failures:
            raise SystemExit("\n".join(failures))
        raise SystemExit

    if args.refill_sweep:
        args.profile = True
        for i in range(2):
            measure(args, 1, f'refill_run{i}', 1)
        finish_profile()
        raise SystemExit
    if args.light_sweep or args.moving:
        args.profile = True
        prefix = "moving" if args.moving else "lights"
        for i, k in enumerate((1, 2, 4, 4, 2, 1)):
            measure(args, k, f'{prefix}{k}_run{i}', 1)
        finish_profile()
        raise SystemExit
    if args.light_cache_refill:
        args.model_sweep = True
        measure(args, 1, 'refill', 1, models=1, csm=1)
        raise SystemExit
    if args.light_cache_stress:
        measure(args, 0, 'reload', 1)
        raise SystemExit
    if args.light_cache:
        args.model_sweep = True
        for i, cache in enumerate((0, 1, 1, 0)):
            measure(args, 1, f'cache{cache}_run{i}', 1, models=1, csm=1, cache=cache)
        finish_profile()
        raise SystemExit
    if args.lighting:
        lighting_probe(args)
        raise SystemExit
    if args.model_sweep:
        world = measure(args, 0, 'world', 1, csm=1)
        models = measure(args, 0, 'models', 1, models=1, csm=1)
        if world.read_bytes() == models.read_bytes():
            raise RuntimeError('No visible model shadows')
        measure(args, 1, 'point', 1, models=1, csm=1)
        raise SystemExit
    measure(args, 0, 'shadow_off', 0)
    for k in (1, 4):
        for name, cull in [('reference', 0), ('culled', 1)]:
            path = measure(args, k, f'shadow_{k}_{name}', cull)
            if name == 'reference':
                reference = path
            else:
                result = subprocess.run(['ffmpeg', '-i', reference, '-i', path, '-lavfi', 'psnr',
                                         '-f', 'null', '-'], capture_output=True, check=True)
                if b'average:inf' not in result.stderr:
                    raise RuntimeError(f'Pixel mismatch between {reference} and {path}')
