# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
import unittest
from pathlib import Path
from metal_delivery import receipts, cadence_120
from metal_world_probe import control as world
from metal_history_probe import control as history


class DeliveryTest(unittest.TestCase):
    def test_cadence(self):
        text = "START_BENCH " + " ".join(f"PROBER {i} 1" for i in range(6)) + " END_BENCH "
        text += " ".join(f"PROBED {i} {t}" for i, t in enumerate(
            (0, 1, 8333334, 16666667, 20666667, 29000000, 37333333)))
        self.assertEqual(cadence_120(text), 2)

    def test_late_receipts(self):
        counts, spans = receipts("""START_BENCH
PROBEMISS 1
PROBER 2 2
PROBER 3 3
PROBER 4 4
PROBER 5 5
PROBER 6 6
END_BENCH
PROBED 2 0
PROBED 4 5000000
PROBED 5 5000000
PROBED 6 6000000
PROBEGPU 5 1000000 3000000
PROBEGPU 6 1000000 7000000""")
        self.assertEqual(counts, dict(unavailable=1, zero=1, missing=1, duplicate=1, unique=2))
        self.assertEqual(spans, [(2, 2)])

    def test_controls(self):
        root = Path(__file__).resolve().parents[1] / "src/engine/render/ral/backends"
        source = (root / "metal/shaders/ui_solid.msl").read_text()
        self.assertIn("!wired_solid && lightIndex", world(source, "lights"))
        self.assertEqual(world(source, "textures").count("wired_solid ? float4(0.5)"), 3)
        taa = (root / "vulkan/renderer/shaders/portable/temporal_resolve_comp_spv.msl").read_text()
        for mode, count in (("single", 2), ("reads", 0)):
            result = history(taa, mode)
            self.assertEqual(result.count("previousColor.sample("), count)
            self.assertIn("historyOutColor.write(", result)
            if mode == "single":
                self.assertNotIn("tap * w[i]", result)

    def test_sampling_candidates(self):
        from metal_sampling_probe import depth_gather, skip_dark
        root = Path(__file__).resolve().parents[1] / "src/engine/render/ral/backends"
        shader = (root / "vulkan/renderer/shaders/portable/temporal_resolve_comp_spv.msl").read_text()
        candidate = depth_gather(shader)
        self.assertEqual(candidate.count("previousLinearDepth.gather("), 1)
        self.assertNotIn("previousLinearDepth.read(", candidate)
        self.assertEqual(candidate.count("mixFast("), shader.count("mixFast("))
        solid = skip_dark((root / "metal/shaders/ui_solid.msl").read_text())
        self.assertLess(solid.index("toLight + viewDirection"), solid.index("wired_shadow_texel(offset,"))
