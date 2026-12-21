# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Synthetic checks for the Vulkan-relative screenshot gate."""
import unittest

from ral_lighting import async_present_profile, compare, pass_profile, REGIONS


class PassProfileTest(unittest.TestCase):
    def test_async_present(self):
        row = "opengl async present v1: frames=200 swap_us=50000 wait_us=6000\n"
        self.assertEqual(async_present_profile(row * 2, 400),
                         dict(frames=400, swap_ms=0.25, wait_ms=0.03))
        for log in ("", row, row * 2 + "OpenGL async swap failed"):
            with self.assertRaises(ValueError):
                async_present_profile(log, 400)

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
