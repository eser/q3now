# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from metal_pass import summarize, windows


class MetalPassTest(unittest.TestCase):
    def test_vertex_tail_is_per_face(self):
        samples = [("shadow_vertex", 0, i) for i in range(1000, 0, -1)]
        samples.append(("shadow_vertex", 1, 2000))
        stages = summarize([(650, samples)])["stages"]
        face = stages["shadow_vertex_face_0"]
        self.assertEqual((face["p95_ms"], face["p99_ms"], face["p999_ms"]), (950, 990, 999))
        self.assertEqual(face["max_ms"], 1000)
        self.assertEqual(stages["shadow_vertex_face_1"]["p99_ms"], 2000)

    @patch("metal_pass.trial")
    def test_complete_intervals_and_per_face_samples(self, validate):
        with TemporaryDirectory() as directory:
            log = Path(directory) / "test.log"
            log.write_text("""START_BENCH
PROBEI 1 0
METAL_PASS motion 0 100000 2
METAL_PASS shadow_gap 1 4000 6
METAL_PASS shadow_vertex 1 11000 6
METAL_PASS shadow 1 6000 6
METAL_PASS shadow 0 2000 4
METAL_PASS resolve 0 800000 7
METAL_PASS shadow 2 9000 8
PROBEI 12 0
END_BENCH""")
            log.with_suffix(".csv").write_text(
                "ns,mhz,temp,thermal\n3,1000,61,0\n8,1020,62,0\n11,900,67,0\n")
            rows = list(windows(log, "2560x1440", "cold"))
            validate.assert_called_once_with(log, "2560x1440")
            result = summarize(rows)
            self.assertEqual(result["windows"], 1)
            self.assertEqual(result["mhz"], 1020)
            stages = result["stages"]
            self.assertEqual(stages["shadow"]["median_ms"], .004)
            self.assertEqual(stages["shadow"]["p95_ms"], .006)
            self.assertEqual(stages["face_0"]["samples"], 1)
            self.assertEqual(stages["resolve"]["median_ms"], .8)
            self.assertEqual(stages["shadow_vertex_face_1"]["median_ms"], .011)
            self.assertEqual(stages["shadow_gap_face_1"]["median_ms"], .004)
            self.assertNotIn("motion", stages)
            self.assertNotIn("face_2", stages)
            self.assertIsNone(summarize([]))
