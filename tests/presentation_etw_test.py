# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import json
import runpy
import subprocess
import tempfile
from unittest.mock import MagicMock, patch
import unittest
from pathlib import Path

from lib.presentation_etw import capture, mouse_samples, summarize
from lib.presentation_motion import aim_fire_schedule, aim_fire_ticks, anchor, schedule


class Evidence(unittest.TestCase):
    def test_swap_worker_clock(self):
        from lib.frame_hitches import swap_stalls
        text = 'opengl swap stall v1: tid=7 start_qpc=100 end_qpc=160 hz=10000 join_ticks=43'
        with tempfile.TemporaryDirectory() as folder:
            log = Path(folder) / 'run.log'
            self.assertNotIn('scheduler', swap_stalls(text, log)[7]['slowest'][0])
            log.with_suffix('.swap-7.csv').write_text('qpc,event\n90,in\n110,out\n140,ready\n150,in\n180,out\n')
            row = swap_stalls(text, log)[7]['slowest'][0]
            self.assertEqual((row['swap_ms'], row['join_ms']), (6, 4.3))
            self.assertEqual(row['scheduler']['off_cpu_ms'], 4)
            self.assertEqual(row['scheduler']['observed_ready_ms'], 1)
            self.assertIsNone(row['scheduler']['last_present_complete_to_ready_us'])
            sidecar = log.with_suffix('.swap-7.csv')
            with sidecar.open('a') as f:
                f.write('109,present_complete\n119,present_complete\n138,present_complete\n141,present_complete\n')
            row = swap_stalls(text, log)[7]['slowest'][0]
            self.assertEqual(row['scheduler']['last_present_complete_to_ready_us'], 200)
            self.assertEqual(row['scheduler']['present_completion_interval_ms'], 1.9)
            self.assertEqual(row['scheduler']['off_cpu_ms'], 4)
            self.assertIsNone(row['scheduler']['other_dma_overlap_ms'])
            sidecar.write_text(sidecar.read_text().replace('qpc,event', 'qpc,event,start_qpc')
                               + '137,other_dma,100\n135,other_dma,120\n139,other_dma,90\n')
            row = swap_stalls(text, log)[7]['slowest'][0]
            self.assertEqual(row['scheduler']['other_dma_overlap_ms'], 2.7)
            with sidecar.open('a') as f:
                f.write('130,other_dma,140\n')
            with self.assertRaisesRegex(ValueError, 'Invalid DMA'):
                swap_stalls(text, log)
            with self.assertRaises(ValueError):
                swap_stalls(text.replace('hz=10000', 'hz=0'), log)

    def test_swap_burst_before_truncation(self):
        from lib.frame_hitches import swap_stalls
        def swap(t, duration):
            return (f'opengl swap stall v1: tid=7 start_qpc={t} end_qpc={t+duration} '
                    'hz=1000 join_ticks=3')
        lines = [swap(t, 5) for t in (10, 500, 999, 1010)]
        lines.extend(swap(3000+i*2000, 10) for i in range(32))
        with tempfile.TemporaryDirectory() as folder:
            worker = swap_stalls('\n'.join(reversed(lines)), Path(folder)/'log')[7]
            self.assertEqual(len(worker['slowest']), 32)
            self.assertEqual(worker['peak_second'], dict(qpc_start=10, count=3,
                                                         join_ms=9, max_swap_ms=5))

    def test_aim_fire_replay(self):
        actions = list(aim_fire_schedule())
        self.assertEqual(sum(dx for _, _, dx in actions), 0)
        self.assertEqual([kind for _, kind, _ in actions if kind != 'move'], ['down', 'up'] * 176)
        self.assertTrue(all(1000 <= t < 90000 for t, _, _ in actions))
        with tempfile.TemporaryDirectory() as tmp:
            trace = Path(tmp) / 'probe.aim.csv'
            lines = ['offset_ms,kind,dx,qpc,late_ms\n'] + [
                f'{t},{kind},{dx},{t * 1000},0\n' for t, kind, dx in actions]
            trace.write_text(''.join(lines))
            moves, presses = aim_fire_ticks(trace)
            self.assertEqual((len(moves), len(presses)), (4400, 176))
            self.assertEqual(presses, [t * 1000 for t, kind, _ in actions if kind == 'down'])
            trace.write_text(''.join(lines[:-1]))
            with self.assertRaises(ValueError):
                aim_fire_ticks(trace)

    def test_ten_minute_aim_fire_replay(self):
        actions = list(aim_fire_schedule(600))
        self.assertEqual(actions[:4752], list(aim_fire_schedule()))
        self.assertEqual(sum(dx for _, _, dx in actions), 0)
        self.assertTrue(all(1000 <= t < 599000 for t, _, _ in actions))
        with tempfile.TemporaryDirectory() as tmp:
            trace = Path(tmp) / 'long.aim.csv'
            trace.write_text('offset_ms,kind,dx,qpc,late_ms\n' + ''.join(
                f'{t},{kind},{dx},{t * 1000},0\n' for t, kind, dx in actions))
            moves, presses = aim_fire_ticks(trace, 600)
            self.assertEqual((len(moves), len(presses)), (29900, 1196))
            with self.assertRaises(ValueError):
                aim_fire_ticks(trace)

    def test_primary_replay_excludes_unrelated_presses(self):
        text = ('primary sample v1: frame=1 qpc=505 next=509 click_age_ns=1000000\n'
                'primary sample v1: frame=2 qpc=525 next=529 click_age_ns=1000000\n')
        observed, _, dist = mouse_samples(text, 500, 540, 1000, [506, 526], [3, 9],
                                          primary=True, replay_ticks=[503])
        self.assertEqual((observed, dist['count'], dist['mean_ms']), (2, 1, 5))

    def test_replay_rates_and_reversals(self):
        for name, count in [('125hz', 1000), ('500hz', 4000), ('dense', 8000), ('irregular', 320)]:
            trial = list(schedule(True, name))
            self.assertEqual(len(trial), count)
            self.assertEqual(sum(x for _, x in trial), 0)
            self.assertTrue(all(t < u for (t, _), (u, _) in zip(trial, trial[1:])))
            self.assertLess(trial[-1][0], 9000)

    def test_live_tid(self):
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / 'client.log'
            log.write_bytes(b'frame clock v1: qpc=123 hz=10000000 tid=777\r\n')
            client = MagicMock()
            client.poll.return_value = None
            self.assertEqual(anchor(client, log, thread=True), 777)
            self.assertEqual(anchor(client, log), (123, 10000000))

    def test_latency_evidence(self):
        from lib.presentation_etw import latency_goal
        self.assertIsNone(latency_goal(None)['motion'])
        result = latency_goal(dict(sdl_motion_to_display=dict(count=100, mean_ms=5, p99_ms=6),
                                   sdl_primary_to_display=dict(count=1, mean_ms=7, p99_ms=7)))
        self.assertTrue(result['motion']['mean_under_6ms'])
        self.assertFalse(result['motion']['p99_under_6ms'])
        self.assertFalse(result['primary']['mean_under_6ms'])
        self.assertIsNone(result['primary']['p99_under_6ms'])

    def test_click_and_motion_are_separate(self):
        text = ('primary sample v1: frame=1 qpc=501 next=505 click_age_ns=500000\n'
                'mouse sample v2: frame=2 qpc=505 next=509 motion_age_ns=1000000\n')
        count, _, click = mouse_samples(text, 500, 520, 1000, [503, 507], [3, 4], primary=True)
        self.assertEqual(count, 1)
        self.assertEqual(click['mean_ms'], 5.5)

    def test_hitch_correlation(self):
        from lib.frame_hitches import summarize_hitches, attach_presents, attach_scheduler
        data = summarize_hitches('hitch v1: interval=2 frame=9 end=67657\n'
                                 'stage cost v1: stage=slot n=2 total_ns=200000 max_ns=140000\n',
                                 [4000000, 67657300, 8000000, 16000000])
        self.assertEqual(data['counts_ge_ms'], {'8': 3, '16': 2, '32': 1})
        self.assertEqual(data['full_trace_costs']['slot']['mean_ms'], .1)
        with self.assertRaises(ValueError):
            summarize_hitches('hitch v1: interval=1 frame=9 end=4', [16000000])
        attach_presents(data, 1000, 10000, [1020, 1700, 1740], [4, 5, None], [3, 4, None])
        slow = data['slowest'][0]
        self.assertEqual(slow['qpc_start'], 1040)
        self.assertEqual(slow['qpc_end'], 1717)
        self.assertEqual(slow['nearby_presents'][1]['gap_ms'], 68)
        self.assertIsNone(slow['nearby_presents'][2]['after_gpu_ms'])
        with tempfile.TemporaryDirectory() as tmp:
            trace = Path(tmp) / 'trace.csv'
            trace.write_text('qpc,event\n1000,out\n1050,in\n1100,out\n1101,hard_fault\n'
                             '1110,disk_read\n1120,ready\n1700,in\n1800,out\n')
            attach_scheduler(data, trace, 10000)
            self.assertEqual(slow['scheduler']['off_cpu_ms'], 61)
            self.assertEqual(slow['scheduler']['observed_ready_ms'], 58)
            self.assertEqual(slow['scheduler']['hard_fault'], 1)
            self.assertEqual(slow['scheduler']['disk_read'], 1)

    def test_mouse_schedule(self):
        probe = list(schedule(True))
        full = list(schedule(False))
        self.assertEqual(len(probe), 400)
        self.assertEqual(len(full), 4000)
        for minute in range(10):
            block = full[400 * minute:400 * (minute + 1)]
            self.assertEqual(block, [(minute * 60000 + t, x) for t, x in probe])
        self.assertEqual([t for t, _ in probe], list(range(1000, 9000, 20)))
        self.assertEqual([x for _, x in probe], ([2] * 25 + [-2] * 25) * 8)

    def test_live_mouse_anchor(self):
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / 'client.log'
            log.write_bytes(b'START_BENCH\r\nframe clock v1: qpc=123 hz=10000000\r\n')
            client = MagicMock()
            client.poll.return_value = None
            self.assertEqual(anchor(client, log), (123, 10000000))
            client.poll.return_value = 1
            with self.assertRaisesRegex(RuntimeError, 'No live QPC'):
                anchor(client, log)

    def test_mouse_phase_and_dense_controls(self):
        fixed = list(schedule(True))
        sweep = list(schedule(True, 'sweep'))
        self.assertEqual([dx for _, dx in sweep], [dx for _, dx in fixed])
        self.assertEqual([t % 4 for t, _ in sweep[::25]], list(range(4)) * 4)
        dense = list(schedule(True, 'dense'))
        self.assertEqual([t for t, _ in dense], list(range(1000, 9000)))
        self.assertEqual(sum(dx for _, dx in dense), 0)
        text = 'mouse sample v2: frame=1 qpc=505 next=509 motion_age_ns=500000'
        args = (text, 500, 520, 1000, [506], [3])
        ticks = [501, 502, 503, 504]
        self.assertIsNone(mouse_samples(*args, replay_ticks=ticks)[2])
        self.assertEqual(mouse_samples(*args, replay_ticks=ticks, dense=True)[2]['mean_ms'], 4.5)

    def analyze(self, rows):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'capture.csv'
            path.write_text('ProcessID,SwapChainAddress,QPCTime,Dropped,msUntilDisplayed,msSinceInput,msUntilRenderComplete\n' + rows)
            return summarize(path, 3, 'frame clock v1: qpc=500 hz=1000', 2)

    def test_window(self):
        result = self.analyze('4,x,502,0,100,0\n3,x,499,0,100,0\n3,x,504,0,4,1\n'
                              '3,x,508,1,0,5\n3,x,2496,0,3,2\n3,x,2500,0,100,0\n')
        self.assertEqual(result['dropped'], 1)
        self.assertEqual(result['input_to_display']['mean_ms'], 5)
        self.assertEqual(result['present_to_display']['mean_ms'], 3.5)

    def test_no_input(self):
        result = self.analyze('3,x,502,0,1,0\n3,x,2490,0,2,NA\n')
        self.assertIsNone(result['input_to_display'])
        self.assertIsNone(result['render_complete_to_display'])

    def test_gpu_completion_pairs(self):
        result = self.analyze('3,x,502,0,4,0,3\n3,x,506,1,4,0,1\n3,x,510,0,5,0,NA\n'
                              '3,x,514,0,2,0,3\n3,x,2490,0,2,0,2\n')
        self.assertEqual(result['present_to_render_complete']['count'], 2)
        self.assertEqual(result['present_to_render_complete']['mean_ms'], 2.5)
        self.assertEqual(result['render_complete_to_display']['mean_ms'], .5)

    def test_mouse_clock_domains_and_pairing(self):
        text = ('mouse sample v2: frame=1 qpc=501 next=505 motion_age_ns=500000\n'
                'mouse sample v2: frame=2 qpc=505 next=509 motion_age_ns=0\n'
                'mouse sample v2: frame=3 qpc=509 next=513 motion_age_ns=1000\n'
                'mouse sample v2: frame=4 qpc=513 next=517 motion_age_ns=-1\n'
                'mouse sample v2: frame=5 qpc=517 next=521 motion_age_ns=0\n')
        count, client, motion = mouse_samples(text, 500, 520, 1000,
                                               [502, 505, 510, 511, 515], [4, None, 1, 1, 2])
        self.assertEqual(count, 5)
        self.assertEqual(client['count'], 2)
        self.assertEqual(client['mean_ms'], 4.5)
        self.assertEqual(motion['count'], 1)
        self.assertEqual(motion['mean_ms'], 5.5)

    def test_mixed_swapchains(self):
        with self.assertRaises(ValueError):
            self.analyze('3,x,502,0,1,0\n3,y,2490,0,2,NA\n')

    def test_replay_excludes_unrelated_and_ambiguous_motion(self):
        text = ''.join(f'mouse sample v2: frame={i} qpc={t} next={t+4} motion_age_ns=1000000\n'
                       for i, t in enumerate([501, 521, 525, 541, 561]))
        count, client, motion = mouse_samples(
            text, 500, 600, 1000, [502, 522, 526, 542, 562], [4] * 5,
            replay_ticks=[500, 520, 555, 560])
        self.assertEqual(count, 5)
        self.assertEqual(client['count'], 1)
        self.assertEqual(motion['count'], 1)
        self.assertEqual(motion['mean_ms'], 6)

    def test_missing_csv_reports_windows_event_loss(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'probe.etw.csv'
            path.with_suffix('.txt').write_text('warning: 336218 ETW events were lost.\n', encoding='utf-16')
            with self.assertRaisesRegex(ValueError, '336218 lost ETW events'):
                summarize(path, 3, 'frame clock v1: qpc=500 hz=1000', 2)

    def test_cleanup_after_client_error(self):
        with tempfile.TemporaryDirectory() as tmp, patch('subprocess.Popen') as popen, patch('subprocess.run') as stop:
            worker = popen.return_value
            worker.wait.side_effect = [subprocess.TimeoutExpired('pm', 1), 0]
            worker.poll.side_effect = [None, 0]
            with self.assertRaisesRegex(RuntimeError, 'client error'):
                with capture(Path('pm.exe'), Path('wired.exe'), Path(tmp) / 'trial.csv'):
                    raise RuntimeError('client error')
            self.assertEqual(stop.call_args.args[0], popen.call_args.args[0][:3] + ['--terminate_existing_session'])

    def test_incomplete(self):
        with self.assertRaises(ValueError):
            self.analyze('3,x,502,0,1,0\n3,x,520,0,2,1\n')

    def test_unreported_display(self):
        with self.assertRaises(ValueError):
            self.analyze('3,x,502,0,0,1\n3,x,2490,0,0,1\n')

    def test_short_probe_rejects_missing_etw(self):
        script = Path(__file__).with_name('shadow-cache-benchmark.py')
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp) / 'base'
            base.mkdir()
            out = Path(tmp) / 'out'

            def launch(argv, stdout, **kwargs):
                self.assertEqual((base / argv[-1]).read_text().count('_loop.cfg'), 6)
                print('Initializing Vulkan display\nlight-cache: GPU page ready', file=stdout)
                print('frame window context v1: bucket=1 count=3000 focused=3000 minimized=0 automated=0', file=stdout)
                print('frame clock v1: qpc=500 hz=1000', file=stdout)
                proc = MagicMock()
                proc.__enter__.return_value.wait.return_value = 0
                return proc

            with patch('sys.argv', [str(script), 'wired.exe', tmp, str(out), '--etw-probe',
                                    '--presentmon', str(script)]), patch('sys.platform', 'win32'), \
                 patch('lib.presentation_etw.capture'), \
                 patch('subprocess.Popen', side_effect=launch) as client, patch('sys.stdout'), \
                 patch('render_profile.exact_frame_intervals', return_value=[4000000] * 2999), \
                 self.assertRaisesRegex(SystemExit, 'ETW probe failed'):
                runpy.run_path(str(script), run_name='__main__')
            self.assertEqual(client.call_count, 1)
            result = json.loads((out / 'probe.json').read_text())
            self.assertEqual(result['seconds'], 10)
            self.assertIsNone(result['etw'])
            self.assertIn('probe.etw.csv', result['etw_error'])

    def test_aim_duration_requires_replay(self):
        script = Path(__file__).with_name('shadow-cache-benchmark.py')
        argv = [str(script), 'wired.exe', '.', '.', '--renderer-abba', '--aim-seconds', '600']
        with patch('sys.argv', argv), patch('sys.stderr') as stderr, self.assertRaises(SystemExit) as done:
            runpy.run_path(str(script), run_name='__main__')
        self.assertEqual(done.exception.code, 2)
        self.assertIn('--aim-seconds requires --aim-fire', str(stderr.write.call_args))

    def test_single_submit_is_standalone_vulkan_only(self):
        script = Path(__file__).with_name('shadow-cache-benchmark.py')
        for options in ([], ['--aim-fire', '--renderer', 'opengl'], ['--aim-fire', '--renderer-abba']):
            argv = [str(script), 'wired.exe', '.', '.', '--vk-split-present', '0', *options]
            with self.subTest(options=options), patch('sys.argv', argv), patch('sys.platform', 'win32'), \
                 patch('sys.stderr') as stderr, self.assertRaises(SystemExit) as done:
                runpy.run_path(str(script), run_name='__main__')
            self.assertEqual(done.exception.code, 2)
            self.assertIn('--vk-split-present 0 requires', str(stderr.write.call_args))

    def test_abba_drivers(self):
        script = Path(__file__).with_name('shadow-cache-benchmark.py')
        for mode, seconds, expected in (
            ('--renderer-abba', 600, [('vulkan', 0), ('opengl', None), ('opengl', None), ('vulkan', 0)]),
            ('--renderer-abba', 90, [('vulkan', 0), ('opengl', None), ('opengl', None), ('vulkan', 0)]),
            ('--renderer-abba', None, [('vulkan', 0), ('opengl', None), ('opengl', None), ('vulkan', 0)]),
            ('--presentation-abba', None, [('vulkan', 0), ('vulkan', 1), ('vulkan', 1), ('vulkan', 0)]),
        ):
            aim = seconds is not None
            with self.subTest(mode=mode, seconds=seconds), tempfile.TemporaryDirectory() as tmp:
                base = Path(tmp) / 'base'
                base.mkdir()
                out = Path(tmp) / 'out'
                launches = []
                frames = 23000 if seconds == 90 else 151000
                options = ['--aim-fire', '--input-wake'] if aim else []
                if seconds == 600:
                    options += ['--aim-seconds', '600', '--motion-pacing', '--input-wake-spread']

                def launch(argv, stdout, **kwargs):
                    api = argv[argv.index('cl_renderer') + 1]
                    cfg = (base / argv[-1]).read_text()
                    self.assertIn('set com_maxfps 250', cfg)
                    self.assertIn(f'set cl_inputWakeSpread {int(seconds == 600)}', cfg)
                    self.assertEqual(cfg.count('_loop.cfg'), 0 if aim else 302)
                    if aim:
                        self.assertIn(f'set com_perfTraceQuitFrames {frames}', cfg)
                        self.assertIn('bind MOUSE1 +attack', cfg)
                        print('mouse sample v2: frame=1 motion_age_ns=500', file=stdout)
                        print('primary sample v1: frame=2 click_age_ns=600', file=stdout)
                    self.assertLess(cfg.index('set r_dlightShadowProfile 0'), cfg.index('echo START_BENCH'))
                    worker = None
                    if api == 'opengl':
                        for flag in ('r_vk', 'r_asyncPresent', 'r_presentHz', 'renderer.vk'):
                            self.assertNotIn(flag, ' '.join(argv) + cfg)
                    else:
                        self.assertIn('log renderer.init info; gfxinfo', cfg)
                        self.assertEqual(argv[argv.index('r_vkSplitPresent') + 1], '1')
                        worker = int(argv[argv.index('r_asyncPresent') + 1])
                    launches.append((api, worker))
                    print(f'Initializing {api} display\nlight-cache: GPU page ready', file=stdout)
                    print('VK_RENDERER: Discrete Test GPU, 0x0001' if api == 'vulkan' else
                          'Wired native OpenGL RAL: registration ready logical=1280x720 version=4.6 device=Test GPU driver=1',
                          file=stdout)
                    if worker:
                        print('Vulkan async presentation: active', file=stdout)
                    print(f'frame window context v1: bucket=1 count={frames} focused={frames} minimized=0 automated=0', file=stdout)
                    proc = MagicMock()
                    proc.__enter__.return_value.wait.return_value = 0
                    return proc

                with patch('sys.argv', [str(script), 'wired.exe', tmp, str(out), mode, *options]), \
                     patch('sys.platform', 'win32'), \
                     patch('lib.presentation_motion.replay', return_value={'events': 1, 'presses': 1}), \
                     patch('subprocess.Popen', side_effect=launch), patch('sys.stdout'), \
                     patch('render_profile.exact_frame_intervals', return_value=[4000000] * (frames - 1)), \
                     self.assertRaises(SystemExit) as done:
                    runpy.run_path(str(script), run_name='__main__')
                self.assertIsNone(done.exception.code)
                self.assertEqual(launches, expected)
                for label, (api, worker) in zip(('A1', 'B1', 'B2', 'A2'), expected):
                    result = json.loads((out / f'{label}.json').read_text())
                    self.assertEqual((result['renderer'], result['r_asyncPresent']), (api, worker))
                    self.assertEqual(result['seconds'], seconds or 600)
                    self.assertEqual(result['input_wake'], aim)
                    self.assertEqual(result['input_wake_spread'], seconds == 600)
                    self.assertIn('Test GPU', result['device'])
                    self.assertEqual(result['p999_ms'], 4)
                    self.assertEqual(result['frame_stddev_ms'], 0)
                self.assertFalse(list(base.glob('*.cfg')))


if __name__ == '__main__':
    unittest.main()
