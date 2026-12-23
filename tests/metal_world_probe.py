# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Generate diagnostic-only solid world fragment controls for Metal counters."""
import argparse
from pathlib import Path


def control(source, mode):
    if mode == "lights":
        edits = [("lightIndex < min(material.directLightMeta.x, 4u)",
                  "!wired_solid && lightIndex < min(material.directLightMeta.x, 4u)")]
    elif mode == "textures":
        edits = [(sample, f"(wired_solid ? float4(0.5) : {sample})") for sample in (
            "baseImage.sample(baseSampler, baseUv, level(0.0))",
            "baseImage.sample(baseSampler, baseUv)",
            "lightmapImage.sample(lightmapSampler, in.lightmapCoord)")]
    else:
        raise ValueError(mode)
    for old, new in edits:
        if source.count(old) != 1:
            raise ValueError(f"expected one occurrence of {old}")
        source = source.replace(old, new)
    return source


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("textures", "lights"))
    args = parser.parse_args()
    shader = Path(__file__).resolve().parents[1] / "src/engine/render/ral/backends/metal/shaders/ui_solid.msl"
    print(control(shader.read_text(), args.mode))
