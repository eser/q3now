# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors

import unittest

from metal_abba import frame_records, drift, input_times, match, metrics, similar_load, thermal_band


class MetalAbbaTest(unittest.TestCase):
    def test_frame_dump(self):
        text = "START_BENCH\nEND_BENCH\nPROBE_FRAMES_BEGIN 4000\n"
        rows = "".join(f"PROBER {i+1} {i+2}\n" for i in range(4000))
        dump = text + rows + "PROBE_FRAMES_END\n"
        self.assertIn(rows, frame_records(dump))
        for bad in (text, dump.replace("PROBER 1 2", ""), dump + dump,
                    dump.replace("END_BENCH", "PROBER 1 2\nEND_BENCH")):
            with self.assertRaises(ValueError):
                frame_records(bad)

    def test_deferred_inputs(self):
        trial = "START_BENCH\nEND_BENCH\n"
        dump = "PROBE_INPUT_BEGIN\nPROBEI 12 1\nPROBEI 31 0\nPROBE_INPUT_END\n"
        self.assertEqual(input_times(trial + dump), [12, 31])
        with self.assertRaises(ValueError):
            input_times(trial + dump + dump)
        with self.assertRaises(ValueError):
            input_times(trial + "PROBEI_COUNT_ERROR 1")

    def test_thermal_bands(self):
        def band(temp, state=0):
            return thermal_band(dict(temp=str(temp), thermal=str(state)))
        self.assertEqual(band(65), "cold")
        self.assertIsNone(band(66))
        self.assertEqual(band(68), "hot")
        self.assertEqual(band(62, 1), "hot")
        for invalid in (-1, float("nan"), float("inf"), ""):
            self.assertIsNone(band(invalid))
        self.assertIsNone(band(62, -1))
        self.assertIsNone(thermal_band({}))

    def test_energy_uses_sensor_duration(self):
        sample = (900, [4000000] * 250, [], 20, [], [])
        rows = [sample + (6, 1000000000), sample + (12, 500000000)]
        self.assertEqual(metrics(rows)["gpu_w"], 8)
        self.assertEqual(metrics(rows)["gpu_mj_per_frame"], 24)
        for bad in (sample, sample + (float("nan"), 1000), sample + (-1, 1000)):
            self.assertIsNone(metrics(rows + [bad])["gpu_mj_per_frame"])

    def test_drift_preserves_order(self):
        self.assertIsNone(drift([]))
        result = drift([(f, [4000000], []) for f in (900, 1100, 600, 750)])
        self.assertEqual(result["first"]["mhz"], 900)
        self.assertEqual(result["last"]["mhz"], 750)
        self.assertEqual(result["overall"]["frames"], 4)

    def test_pairing(self):
        a = [(f, [], []) for f in (800, 600, 970, 1080)]
        b = [(f, [], []) for f in (1000, 820, 1100, 820)]
        left, right = match([a, b])
        self.assertEqual([x[0] for x in left], [800, 970, 1080])
        self.assertEqual([x[0] for x in right], [820, 1000, 1100])
        self.assertEqual(match([a[:1], b[:1]]), [[], []])
        self.assertIsNone(metrics([]))

    def test_load_filter_preserves_pairs(self):
        a = [(800, [], [], cpu) for cpu in (25, 30, 40, 50)]
        b = [(800, [], [], cpu) for cpu in (35, 19, float("nan"), 54)]
        self.assertEqual(similar_load([a, b]), [[a[0], a[3]], [b[0], b[3]]])
        self.assertEqual(similar_load([[], []]), [[], []])

    def test_superseded_sample(self):
        result = metrics([(1000, [4000000] * 2, [5000000], 20,
                           [9000000, 5000000], [8000000])])
        self.assertEqual(result['input_ms'], 5)
        self.assertEqual(result['next_shown_ms'], 7)
        self.assertEqual(result['present_fps'], 125)
        self.assertEqual(result['present_p99_ms'], 8)

    def test_raw_intervals_and_partial_display(self):
        rows = [(850, [4000000] * 99, [5000000]), (860, [14000000], [])]
        result = metrics(rows)
        self.assertEqual(result['ms'], [4, 4, 14])
        self.assertEqual(result['shown'], 1)
        self.assertEqual(result['input_ms'], 5)
        self.assertAlmostEqual(result['fps'], 100000 / 410)


if __name__ == '__main__':
    unittest.main()
