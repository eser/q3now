# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Synthetic checks for the Vulkan-relative screenshot gate."""
import unittest

from ral_lighting import compare, REGIONS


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
