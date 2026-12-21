# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import struct
import tempfile
import unittest
from pathlib import Path

from mac_benchmark import actions, matrix
from mac_results import report


class MacLatency(unittest.TestCase):
    def setUp(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        self.path = Path(d.name) / "00-metal-1111-250"
        self.path.mkdir()
        (self.path / "client.log").write_text(
            "pixels=2560x1440\n212 2360 82 -45 0\nTASK280 flags=1111 cap=250 HUD=1 gun=1"
        )
        (self.path / "events.txt").write_text(
            "1000000000 0 3\n3000000 13000000 1\n7000000 17000000 100\n9000000 19000000 101\n"
        )
        self.rows = []
        for i in range(4):
            raw = 1000000000 + i * 4000000
            ticks = raw - 990000000
            self.rows.append(
                [
                    i + 1,
                    raw,
                    ticks,
                    raw,
                    13000000 if i == 1 else 0,
                    17000000 if i == 2 else 0,
                    2,
                    3,
                    4,
                    1,
                    1 + i * 4000000,
                    2,
                    1,
                    int(i == 2),
                    2,
                    int(i > 0),
                ]
            )
        self.rows[-1][1] = 2000000001
        self.display = [
            [1, 91, 1000000000, 1001000000],
            [2, 92, 1004000000, 1008000000],
            [3, 93, 1008000000, 1010000000],
        ]

    def check_rows(self):
        for name, fmt, rows in [
            ("frames", "<16Q", self.rows),
            ("shown", "<4Q", self.display),
        ]:
            if name == "shown":
                rows = reversed(rows)
            (self.path / (name + ".bin")).write_bytes(
                b"".join(struct.pack(fmt, *row) for row in rows)
            )
        return report(self.path, 1)

    def test_hidden_is_not_display_evidence(self):
        with (self.path / "client.log").open("a") as log:
            log.write("\nTASK280 activation=prohibited\nTASK280 profile=background\n")
        for row in self.rows:
            row[9] = 2
        (self.path / "stages.bin").write_bytes(b"".join(
            struct.pack("<7Q", row[0], 0, 0, 10, 20, 0, 1100000)
            for row in self.rows
        ))
        result = self.check_rows()
        self.assertEqual(result["profile"], "background")
        self.assertEqual(result["stages"]["thread_cpu"]["mean"], 1.1)
        self.assertFalse(result["eligible"])
        for field in ("move", "press", "displayed", "receipts"):
            self.assertNotIn(field, result)
        from mac_frequency import windows
        self.path.with_suffix(".power").write_text("AC Power")
        self.path.with_suffix(".csv").write_text(
            "ns,mhz,temp,thermal,cpu\n1000000000,900,66,0,5\n2000000000,920,65,0,6\n"
        )
        window, = windows(self.path, 1)
        self.assertEqual(window["cpu_ms"], [1.1, 1.1])
        self.rows[2][13] = 0
        with self.assertRaisesRegex(ValueError, "Incomplete hidden"):
            self.check_rows()
        self.rows[1][9] = 1
        with self.assertRaisesRegex(ValueError, "focus loss"):
            self.check_rows()

    def test_screen_policy(self):
        from argparse import Namespace
        from mac_benchmark import gains, trials

        args = Namespace(profile="background", phase="screen", compare=None, api="metal")
        self.assertEqual(list(trials(args)), [("metal", 4, 15, 250, 0)] * 2)
        args.profile = "foreground"
        with self.assertRaisesRegex(ValueError, "requires screen"):
            trials(args)
        a = dict(fps=120, p99=10, cpu_ms=2)
        self.assertFalse(gains(a, dict(a, fps=125)))
        self.assertEqual(gains(a, dict(a, fps=126)), {"fps"})
        from unittest.mock import patch
        args.compare = ["before", "after"]
        with patch("mac_benchmark.check_gain") as check:
            self.assertEqual(trials(args), [("metal", 4, 15, 250, 0)])
            check.assert_called_once_with("before", "after", "metal")
        self.assertTrue(gains(a, dict(a, p99=9)))
        self.assertTrue(gains(a, dict(a, cpu_ms=1.8)))
        self.assertFalse(gains(a, dict(a, cpu_ms=1.7, fps=118)))
        self.assertFalse(gains(a, dict(a, fps=130, p99=10.4)))

    def test_exact_frame_and_clock(self):
        d = self.check_rows()
        self.assertEqual((d["move"]["p99"], d["press"]["mean"]), (5, 3))
        self.assertTrue(d["eligible"])

    def test_sensor_interval(self):
        from mac_frequency import windows

        self.check_rows()
        self.path.with_suffix(".power").write_text("AC Power")
        self.path.with_suffix(".csv").write_text(
            "ns,mhz,temp,thermal\n1000000000,900,66,0\n2000000000,920,65,0\n"
        )
        (window,) = windows(self.path, 1)
        self.assertEqual(window["frame"], [4, 4])
        self.assertEqual(window["move"], [5])
        self.assertEqual(window["press"], [])
        self.path.with_suffix(".power").write_text("AC Power Battery Power")
        with self.assertRaises(ValueError):
            list(windows(self.path, 1))

    def test_duplicate_and_missing(self):
        self.display[2][3] = self.display[1][3]
        d = self.check_rows()
        self.assertEqual(d["receipts"]["ambiguous"], 2)
        self.assertFalse(d["eligible"])
        self.display.pop()
        self.assertEqual(self.check_rows()["press"]["n"], 0)

    def test_zero_and_no_attack(self):
        self.display[1][3] = 0
        self.rows[2][13] = 0
        d = self.check_rows()
        self.assertEqual(d["receipts"]["zero"], 1)
        self.assertEqual(d["press"]["lost"]["no_unique_command"], 1)
        self.assertEqual(d["move"]["n"], 0)

    def test_focus_loss(self):
        self.rows[1][9] = 0
        with self.assertRaises(ValueError):
            self.check_rows()

    def test_long_plan(self):
        events = list(actions(600, False))
        self.assertEqual(sum(a == 100 for _, a in events), 1196)
        self.assertEqual(sum(a < 100 for _, a in events), 29900)
        self.assertEqual(
            [a for a, *_ in matrix("long")][-4:], ["metal", "vulkan", "vulkan", "metal"]
        )


class MatchedTrials(unittest.TestCase):
    def test_frequency_and_thermal_gates_without_reuse(self):
        from mac_frequency import match

        a = {"mhz": 1000, "state": 0, "temp": 65}
        b = dict(a, mhz=1030)
        self.assertEqual(list(match([[a, a], [b]])), [[a, b]])
        for invalid in (dict(b, mhz=1031), dict(b, temp=69), dict(b, state=1)):
            self.assertFalse(list(match([[a], [invalid]])))
        self.assertFalse(list(match([[a], [b], [dict(a, mhz=990)]])))

    def test_quiet_preflight(self):
        from mac_benchmark import quiet_host

        self.assertTrue(quiet_host([(12, 9)] * 5))
        for bad in (
            [(16, 8)] * 5,
            [(10, -1)] * 5,
            [(8, 0)] * 4,
            [(9, 1)] * 4 + [(26, 1)],
            [(10, 40)] * 5,
        ):
            self.assertFalse(quiet_host(bad))

    def test_pass_windows(self):
        from mac_pass_cost import costs

        with tempfile.TemporaryDirectory() as tmp:
            trial = Path(tmp) / "trial"
            trial.mkdir()
            (trial / "events.txt").write_text("100 0")
            (trial / "client.log").write_text(
                "METAL_PASS world 0 800000 100\n"
                "METAL_PASS world 0 1200000 200\n"
                "METAL_PASS bloom 320 100000 300\n"
                "METAL_PASS hud 0 800000 301\n"
            )
            csv = trial.with_suffix(".csv")
            csv.write_text("ns,mhz\n0,0\n100,400\n200,500\n300,1100\n2000000300,400\n")
            result = costs(trial, 3)
            self.assertEqual(set(result), {("low", "world"), ("high", "bloom_320")})
            self.assertEqual(result["low", "world"]["mean"], 1.2)
            csv.write_text("ns,mhz\n300,500\n200,500\n")
            with self.assertRaisesRegex(ValueError, "non-monotonic"):
                costs(trial, 3)

    def test_probe_isolation(self):
        from mac_benchmark import mode_for_trial

        self.assertEqual(list(matrix("guard")), [("vulkan", 4, 10, 250, 0)] * 2)
        self.assertEqual([mode_for_trial("guard", i) for i in range(2)], [2, 2])
        with self.assertRaises(ValueError):
            list(matrix("images"))
        self.assertEqual(list(matrix("passes")), [("metal", 4, 90, 250, 0)])
        self.assertEqual([mode_for_trial("matched", i) for i in range(4)], [0] * 4)

    def test_backend_order(self):
        self.assertEqual(
            list(matrix("matched")),
            [(api, 4, 600, 250, 0) for api in ("metal", "vulkan", "vulkan", "metal")],
        )
