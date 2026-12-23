# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import unittest

from mac_surface_trace import attribute


class SurfaceTrace(unittest.TestCase):
    def setUp(self):
        self.writes = {"7": [(0, 1000000, "5", 1100000), (12000000, 13000000, "6", None)]}
        self.displays = {("5", "7"): (10000000, False)}

    def test_server_commit_and_encoder(self):
        reads = {"7": [(8000000, 8500000, 7100000)]}
        times = attribute(self.writes, reads, self.displays)["ms"]
        self.assertEqual(times["writer_completion_lag"]["mean"], .1)
        self.assertEqual(times["completion_to_server_commit"]["mean"], 6)
        self.assertEqual(times["server_commit_to_read"]["mean"], .9)
        self.assertEqual(times["server_encoder"]["mean"], .5)
        self.assertEqual(times["after_server_read"]["mean"], 1.5)
        self.assertEqual(times["composited_to_display"]["mean"], 9)

    def test_direct_requires_no_server_read(self):
        self.displays["5", "7"] = (10000000, True)
        result = attribute(self.writes, {}, self.displays)
        self.assertEqual(result["ms"]["completion_to_direct_display"]["mean"], 8.9)
        self.assertFalse(attribute(self.writes, {"7": [(5000000, 6000000, None)]},
                                   self.displays)["ms"])

    def test_skip_missing_or_ambiguous_reads_and_reuse(self):
        for reads in ([], [(2000000, 3000000, None), (4000000, 5000000, None)]):
            self.assertFalse(attribute(self.writes, {"7": reads}, self.displays)["ms"])
        self.displays["5", "7"] = (12000000, True)
        result = attribute(self.writes, {}, self.displays)
        self.assertEqual(result["counts"]["ambiguous_reuse"], 1)
        self.assertFalse(result["ms"])

    def test_never_join_by_frame_alone(self):
        result = attribute(self.writes, {}, {("5", "9"): (10000000, True)})
        self.assertEqual(result["counts"]["unassigned"], 1)
        self.assertFalse(result["ms"])


if __name__ == "__main__":
    unittest.main()
