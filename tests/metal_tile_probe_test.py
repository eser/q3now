# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
from pathlib import Path
import unittest

from metal_tile_probe import interior_tile, packed_tile, wide_tile


class TileProbeTest(unittest.TestCase):
    def test_wide_halo(self):
        shaders = Path(__file__).resolve().parents[1] / "src/engine/render/ral/backends/vulkan/renderer/shaders/portable"
        wide = wide_tile((shaders / "temporal_resolve_comp_spv.msl").read_text())
        self.assertIn("i < 180u; i += 128u", wide)
        self.assertIn("int2(16, 8)", wide)
        self.assertNotIn(" * 10)", wide)
        self.assertNotIn("100> tile", wide)
        with self.assertRaises(ValueError):
            wide_tile(wide)

    def test_only_colour_storage_changes(self):
        shaders = Path(__file__).resolve().parents[1] / "src/engine/render/ral/backends/vulkan/renderer/shaders/portable"
        source = (shaders / "temporal_resolve_comp_spv.msl").read_text()
        result = packed_tile(source)
        self.assertEqual(result.count("spvUnsafeArray<half4, 100>"), 3)
        self.assertIn("threadgroup spvUnsafeArray<float, 100> tileDepth;", result)
        self.assertIn("float3 c = float3(tileColor[index].xyz);", result)
        self.assertIn("float(tileColor[tileIndex].w)", result)
        self.assertNotIn("(threadgroup float*)&tileColor", result)
        optimized = interior_tile(result)
        self.assertIn("all(tileOrigin + int2(9) <= imageHi)", optimized)
        self.assertIn("if (!interior) q = clamp(q, int2(0), imageHi);", optimized)
        with self.assertRaises(ValueError):
            interior_tile(optimized)
        with self.assertRaises(ValueError):
            packed_tile(result)


if __name__ == "__main__":
    unittest.main()
