# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import json
import runpy
import subprocess
import tempfile
from unittest.mock import MagicMock, patch
import unittest
from pathlib import Path

from lib.presentation_etw import capture, summarize


class Evidence(unittest.TestCase):
    def analyze(self, rows):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / 'capture.csv'
            path.write_text('ProcessID,SwapChainAddress,QPCTime,Dropped,msUntilDisplayed,msSinceInput\n' + rows)
            return summarize(path, 3, 'frame clock v1: qpc=500 hz=1000', 2)

    def test_window(self):
        result = self.analyze('4,x,502,0,100,0\n3,x,499,0,100,0\n3,x,504,0,4,1\n'
                              '3,x,508,1,0,5\n3,x,2496,0,3,2\n3,x,2500,0,100,0\n')
        self.assertEqual(result['dropped'], 1)
        self.assertEqual(result['input_to_display']['mean_ms'], 5)
        self.assertEqual(result['present_to_display']['mean_ms'], 3.5)

    def test_no_input(self):
        self.assertIsNone(self.analyze('3,x,502,0,1,0\n3,x,2490,0,2,NA\n')['input_to_display'])

    def test_mixed_swapchains(self):
        with self.assertRaises(ValueError):
            self.analyze('3,x,502,0,1,0\n3,y,2490,0,2,NA\n')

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

    def test_abba_drivers(self):
        script = Path(__file__).with_name('shadow-cache-benchmark.py')
        for mode, expected in (
            ('--renderer-abba', [('vulkan', 0), ('opengl', None), ('opengl', None), ('vulkan', 0)]),
            ('--presentation-abba', [('vulkan', 0), ('vulkan', 1), ('vulkan', 1), ('vulkan', 0)]),
        ):
            with self.subTest(mode=mode), tempfile.TemporaryDirectory() as tmp:
                base = Path(tmp) / 'base'
                base.mkdir()
                out = Path(tmp) / 'out'
                launches = []

                def launch(argv, stdout, **kwargs):
                    api = argv[argv.index('cl_renderer') + 1]
                    cfg = (base / argv[-1]).read_text()
                    self.assertIn('set com_maxfps 250', cfg)
                    self.assertEqual(cfg.count('_loop.cfg'), 302)
                    worker = None
                    if api == 'opengl':
                        for flag in ('r_vk', 'r_asyncPresent', 'r_presentHz', 'renderer.vk'):
                            self.assertNotIn(flag, ' '.join(argv) + cfg)
                    else:
                        worker = int(argv[argv.index('r_asyncPresent') + 1])
                    launches.append((api, worker))
                    print(f'Initializing {api} display\nlight-cache: GPU page ready', file=stdout)
                    if worker:
                        print('Vulkan async presentation: active', file=stdout)
                    print('frame window context v1: bucket=1 count=151000 focused=151000 minimized=0 automated=0', file=stdout)
                    proc = MagicMock()
                    proc.__enter__.return_value.wait.return_value = 0
                    return proc

                with patch('sys.argv', [str(script), 'wired.exe', tmp, str(out), mode]), \
                     patch('subprocess.Popen', side_effect=launch), patch('sys.stdout'), \
                     patch('render_profile.exact_frame_intervals', return_value=[4000000] * 150999), \
                     self.assertRaises(SystemExit) as done:
                    runpy.run_path(str(script), run_name='__main__')
                self.assertIsNone(done.exception.code)
                self.assertEqual(launches, expected)
                for label, (api, worker) in zip(('A1', 'B1', 'B2', 'A2'), expected):
                    result = json.loads((out / f'{label}.json').read_text())
                    self.assertEqual((result['renderer'], result['r_asyncPresent']), (api, worker))
                    self.assertEqual(result['p999_ms'], 4)
                self.assertFalse(list(base.glob('*.cfg')))


if __name__ == '__main__':
    unittest.main()
