# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Exercise the real menu and palette with a synthetic RenderDoc readback."""
import unittest
from unittest.mock import patch

import vr_check


class MainMenuTest(unittest.TestCase):
    def test_title_strokes(self):
        scene, _ = vr_check.load_scene("menu_main")
        args = vr_check.capture_driver.build_engine_args(scene)
        self.assertEqual(args[args.index("cl_startApp") + 1], "q3now")
        expected, _ = vr_check.compute_expected(scene)
        self.assertEqual(expected["hero_title"], [200, 64, 48, 255])
        layout = {"hero_title": dict(x=80, y=100, w=480, h=160)}
        capture = dict(rdc="test.rdc", layoutdump="test.jsonl")

        def read_pixels(path, points, **kwargs):
            self.assertEqual(len(points), len(set(points)))
            self.assertTrue(all(80 <= x < 560 and 100 <= y < 260 for x, y in points))
            return dict(ok=True, pixels=[
                {"byte": expected["hero_title"] if i < hits else [0, 0, 0, 255]}
                for i in range(len(points))])

        with patch.object(vr_check.capture_driver, "run_capture", return_value=capture), \
             patch.object(vr_check.capture_driver, "load_layoutdump", return_value=layout), \
             patch.object(vr_check.readback, "read_pixels", side_effect=read_pixels):
            for hits in (0, 3, 4):
                self.assertEqual(vr_check.run_scene(scene)["ok"], hits >= 4)


if __name__ == "__main__":
    unittest.main()
