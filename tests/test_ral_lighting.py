# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Synthetic checks for the Vulkan-relative screenshot gate."""
import argparse
import unittest

from ral_lighting import gl_display_path, gl_output_matches, async_present_profile, frame_count, swap_under_budget, compare, pass_profile, REGIONS


class PassProfileTest(unittest.TestCase):
    def test_gl_display_path(self):
        gpu = "000000000000f783"
        other = "0000000000010a37"
        row = f"OpenGL display path v1: render={gpu} source={gpu} target={gpu}\n"
        self.assertIsNone(gl_display_path(""))
        self.assertIsNone(gl_display_path(row.replace(gpu, "0" * 16)))
        self.assertTrue(gl_display_path(row)["same_adapter"])
        device = "Wired native OpenGL RAL: registration ready logical=1280x720 version=4.6 device=GPU A driver=4.6\n"
        self.assertTrue(gl_output_matches(gl_display_path(row + device), "gpu a"))
        self.assertFalse(gl_output_matches(gl_display_path(row + device), "GPU B"))
        self.assertFalse(gl_output_matches(gl_display_path(row), "GPU A"))
        self.assertFalse(gl_output_matches(None, "GPU A"))
        for field in ("source", "target", "render"):
            mixed = row.replace(f"{field}={gpu}", f"{field}={other}")
            self.assertFalse(gl_display_path(row + mixed)["same_adapter"])
            self.assertFalse(gl_output_matches(gl_display_path(device + mixed), "GPU A"))

    def test_async_present(self):
        row = "opengl async present v1: frames=200 swap_us=50000 wait_us=6000\n"
        self.assertEqual(async_present_profile(row * 2, 400),
                         dict(frames=400, swap_ms=0.25, wait_ms=0.03))
        for log in ("", row, row * 2 + "OpenGL async swap failed"):
            with self.assertRaises(ValueError):
                async_present_profile(log, 400)

    def test_swap_stall_distribution(self):
        row = ("opengl async present v1: frames=200 swap_us=50000 wait_us=6000 "
               "max_swap_us={} max_wait_us=3600 swap_gt4ms={} wait_gt4ms=0\n")
        burst = async_present_profile(row.format(5100, 2) + row.format(3900, 0), 400)
        spread = async_present_profile(row.format(5100, 1) * 2, 400)
        self.assertEqual(burst["swap_gt4ms"], spread["swap_gt4ms"])
        self.assertEqual((burst["swap_stall_buckets"], burst["max_swap_stalls_per_200"]), (1, 2))
        self.assertEqual((spread["swap_stall_buckets"], spread["max_swap_stalls_per_200"]), (2, 1))

    def test_async_present_peaks(self):
        row = "opengl async present v1: frames=200 swap_us=50000 wait_us=6000"
        a = row + " max_swap_us=5100 max_wait_us=3600 swap_gt4ms=2 wait_gt4ms=0\n"
        b = row + " max_swap_us=4500 max_wait_us=4090 swap_gt4ms=1 wait_gt4ms=1\n"
        self.assertEqual(async_present_profile(a + b, 400),
                         dict(frames=400, swap_ms=0.25, wait_ms=0.03, max_swap_ms=5.1,
                              max_wait_ms=4.09, swap_gt4ms=3, wait_gt4ms=1,
                              swap_stall_buckets=2, max_swap_stalls_per_200=2))
        for log in (a + row, a + b.replace("swap_gt4ms=1", "swap_gt4ms=201")):
            with self.assertRaises(ValueError):
                async_present_profile(log, 400)

    def test_async_present_cpu(self):
        row = "opengl async present v1: frames=200 swap_us=50000 wait_us=6000\n"
        cpu = "frame trace (200f): bucket=1 count=200 valid=200 cpu_work_total=180000us scr_end_total=80000us\n"
        profile = async_present_profile(row + cpu, 200)
        self.assertEqual(profile["cpu_work_ms"], 0.9)
        self.assertEqual(profile["end_frame_ms"], 0.4)
        with self.assertRaises(ValueError):
            async_present_profile(row * 2 + cpu, 400)

    def test_strict_swap_budget(self):
        self.assertTrue(swap_under_budget(dict(max_swap_ms=3.999, swap_gt4ms=0)))
        self.assertFalse(swap_under_budget(dict(max_swap_ms=4.0, swap_gt4ms=0)))
        self.assertFalse(swap_under_budget(dict(max_swap_ms=4.1, swap_gt4ms=1)))
        self.assertFalse(swap_under_budget(dict(swap_ms=0.3)))

    def test_long_frame_window(self):
        self.assertEqual(frame_count("26000"), 26000)
        for count in ("0", "-200", "201"):
            with self.assertRaises(argparse.ArgumentTypeError):
                frame_count(count)
        row = "opengl async present v1: frames=200 swap_us=50000 wait_us=6000\n"
        a = "frame intervals v1: bucket=1 count=199 invalid=0 total_ns=230000000 max_ns=5020100 gt4ms=2\n"
        b = "frame intervals v1: bucket=2 count=200 invalid=0 total_ns=210000000 max_ns=4100000 gt4ms=1\n"
        profile = async_present_profile(row * 2 + a + b, 400)
        self.assertEqual(profile["max_interval_ms"], 5.0201)
        self.assertEqual(profile["intervals_gt4ms"], 3)
        for log in (a, b + a, a + a, a + b.replace("invalid=0", "invalid=1")):
            with self.assertRaises(ValueError):
                async_present_profile(row * 2 + log, 400)

    def test_partial_and_uninstrumented(self):
        self.assertEqual(pass_profile("VK_PASS csm0 120000"), {})
        self.assertEqual(pass_profile("frame intervals v1: bucket=1\nframe intervals v1: bucket=2"), {})

    def test_window_and_layers(self):
        rows = pass_profile("""METAL_PASS world 0 900000 10
frame intervals v1: bucket=1
METAL_PASS bloom_down 320 10000 100
METAL_PASS bloom_down 640 30000 101
VK_PASS csm0 100000
VK_PASS csm0 200000
frame intervals v1: bucket=2
VK_PASS csm0 900000""")
        self.assertEqual(rows["csm0"], dict(samples=2, median_ms=0.15, mean_ms=0.15))
        self.assertEqual(rows["bloom_down/320"]["mean_ms"], 0.01)
        self.assertEqual(rows["bloom_down/640"]["mean_ms"], 0.03)
        self.assertNotIn("world/0", rows)


def paint(frame, bounds, value):
    left, top, right, bottom = bounds
    for row in range(top, bottom):
        offset = 3 * (1280 * row + left)
        frame[offset:offset+3*(right-left)] = bytes([value, 40, 10]) * (right-left)


class LightingTest(unittest.TestCase):
    def setUp(self):
        self.reference = bytearray(1280 * 720 * 3)
        paint(self.reference, (285, 380, 455, 410), 144)
        paint(self.reference, (285, 390, 455, 400), 112)

    def test_identical(self):
        self.assertTrue(all(r["passed"] for r in compare(self.reference, self.reference).values()))

    def test_flattened_joint_with_same_mean(self):
        altered = self.reference.copy()
        paint(altered, (285, 380, 455, 410), 134)
        paint(altered, (285, 390, 455, 400), 132)
        self.assertEqual(sum(self.reference), sum(altered))
        self.assertFalse(compare(self.reference, altered)["torch_shadow"]["passed"])

    def test_independent_regions(self):
        for name in REGIONS:
            with self.subTest(region=name):
                altered = self.reference.copy()
                paint(altered, REGIONS[name][0], 255)
                self.assertFalse(compare(self.reference, altered)[name]["passed"])


if __name__ == "__main__":
    unittest.main()
