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

    def test_backend_order(self):
        self.assertEqual(
            list(matrix("matched")),
            [(api, 4, 600, 250, 0) for api in ("metal", "vulkan", "vulkan", "metal")],
        )
