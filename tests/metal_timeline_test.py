# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from metal_timeline import events, frame_tail


class TimelineTest(unittest.TestCase):
    def test_frame_tail_includes_ties(self):
        rows = [{"frame_ms": 4, "gap": 12}] * 1997 + [{"frame_ms": 8, "gap": 4}] * 3
        self.assertEqual(frame_tail(rows), rows[-3:])
        self.assertEqual(frame_tail([]), [])

    @patch("metal_timeline.trial")
    def test_overlapping_and_missed_requests(self, validate):
        with TemporaryDirectory() as folder:
            path = Path(folder) / "trial.log"
            path.write_text("""START_BENCH
PROBEI 1000000 1
PROBER 51 2000000
PROBEI 5000000 2
PROBEMISS 5500000
PROBEI 9000000 3
PROBER 52 10000000
PROBEI 15000000 4
END_BENCH
PROBED 51 8000000
PROBEGPU 51 2500000 6000000
PROBEGPU 52 12000000 13000000
PROBED 52 0
hitch v1: interval=2 frame=99 backlog=1 limiter=20 release=4800 command=4900 render=5800 acquire_begin=5900 acquire_end=5950 submit=-1 end=6000 send_end=5300 game_time_end=5450 screen=5700 pre_render_cpu=125
hitch v1: interval=3 frame=100 backlog=0 limiter=10 release=3500 end=7000
""")
            path.with_suffix(".csv").write_text(
                "ns,mhz,cpu,gpu,temp,thermal\n0,0,0,0,0,0\n10000000,900,9,90,68,1\n")
            validate.return_value = ((None, [4000000, 6000000, 5000000]), [])
            first, missed, dropped = events(path, "2560x1440")
            validate.assert_called_once_with(path, "2560x1440")
            self.assertEqual(first["gap"], 4)
            self.assertNotIn("limiter_to_release_ms", first)
            self.assertEqual(missed["limiter_to_release_ms"], 4.78)
            self.assertEqual(missed["after_release_ms"], 1.2)
            self.assertEqual(missed["backlog"], 1)
            self.assertEqual(missed["command_to_render_ms"], .9)
            self.assertEqual(missed["command_to_send_ms"], .4)
            self.assertEqual(missed["send_to_game_time_ms"], .15)
            self.assertEqual(missed["game_time_to_screen_ms"], .25)
            self.assertEqual(missed["screen_to_render_ms"], .1)
            self.assertEqual(missed["pre_render_cpu_ms"], .125)
            self.assertEqual(missed["pre_render_wait_ms"], .775)
            self.assertEqual(missed["render_to_acquire_ms"], .1)
            self.assertEqual(missed["acquire_ms"], .05)
            self.assertNotIn("acquire_to_submit_ms", missed)
            self.assertNotIn("limiter_to_release_ms", dropped)
            self.assertEqual([e["frame_ms"] for e in (first, missed, dropped)], [4, 6, 5])
            self.assertEqual([e["miss"] for e in (first, missed, dropped)], [0, 1, 0])
            self.assertEqual(first["cpu_ms"], 1)
            self.assertEqual(first["submit_ms"], .5)
            self.assertEqual(first["gpu_ms"], 3.5)
            self.assertEqual(first["post_ms"], 2)
            self.assertEqual(first["slack_ms"], -3)
            self.assertNotIn("endpoint_cpu_ms", first)
            self.assertEqual(missed["endpoint_cpu_ms"], 1)
            self.assertEqual(missed["mhz"], 900)
            self.assertNotIn("gpu_ms", missed)
            self.assertNotIn("mhz", dropped)
            self.assertNotIn("post_ms", dropped)
            self.assertEqual(dropped["gpu_ms"], 1)


if __name__ == "__main__":
    unittest.main()
