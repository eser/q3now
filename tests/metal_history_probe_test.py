# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import unittest
from pathlib import Path
from metal_history_probe import control


class HistoryProbeTest(unittest.TestCase):
    def test_display_and_reads_survive(self):
        source = (Path(__file__).resolve().parents[1] /
                  "src/engine/render/ral/backends/vulkan/renderer/shaders/portable/temporal_resolve_comp_spv.msl").read_text()
        result = control(source)
        self.assertEqual(result.splitlines(), [line for line in source.splitlines()
                                               if "historyOut" not in line or ".write(" not in line])
        self.assertIn("resolvedColor.write(", result)
        with self.assertRaises(ValueError):
            control(result)
        with self.assertRaises(ValueError):
            control(source + source)
