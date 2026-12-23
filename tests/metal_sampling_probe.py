# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Build isolated Metal shader candidates without editing the portable catalog."""
from pathlib import Path
import argparse
import subprocess
import tempfile


def depth_gather(source):
    start = source.index("    int2 base =", source.index("float samplePreviousDepthLinear("))
    end = source.index("    float param = d00;", start)
    if source[start:end].count("previousLinearDepth.read(") != 4:
        raise ValueError("unexpected history depth footprint")
    # Gather at the intersection of the four texels. Keep the original
    # FP32 mix operations and clamp-to-edge sampler, including border pixels.
    return source[:start] + """    float2 f = spvFSub(texel, baseFloat);
    float4 d = previousLinearDepth.gather(nearestSampler,
        (baseFloat + float2(1.0)) / float2(pc.extent), int2(0), component::x);
    float d00 = d.w, d10 = d.z, d01 = d.x, d11 = d.y;
""" + source[end:]


def skip_dark(source):
    marker = "float4 q = wired_shadow_texel(offset,"
    if source.count(marker) != 1:
        raise ValueError("unexpected shadow lookup")
    # Shadowed point lights use no ambient term. A back-facing surface
    # can still have a legacy specular highlight.
    return source.replace(marker, """float3 toLight = normalize(-offset);
            if (dot(surfaceNormal, toLight) <= 0.0 &&
                (iqmPbr || dot(surfaceNormal, toLight + viewDirection) <= 0.0)) continue;
            """ + marker)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    backends = root / "src/engine/render/ral/backends"
    output = args.directory.resolve()
    output.mkdir(parents=True, exist_ok=True)
    for name, shader, transform in (
        ("ui", backends / "metal/shaders/ui_solid.msl", skip_dark),
        ("temporal_resolve_comp", backends / "vulkan/renderer/shaders/portable/temporal_resolve_comp_spv.msl", depth_gather),
    ):
        symbol = f"ral_metal_{name}_metallib"
        with tempfile.TemporaryDirectory() as tmp:
            src = Path(tmp) / shader.name
            src.write_text(transform(shader.read_text()))
            air, lib = src.with_suffix(".air"), src.with_suffix(".metallib")
            subprocess.run(["xcrun", "-sdk", "macosx", "metal", "-x", "metal", "-I", shader.parent,
                            "-c", src, "-o", air], check=True)
            subprocess.run(["xcrun", "-sdk", "macosx", "metallib", air, "-o", lib], check=True)
            subprocess.run(["cmake", f"-DINPUT={lib}", f"-DOUTPUT={output / (symbol + '.h')}",
                            f"-DSYMBOL={symbol}", "-P", root / "cmake/embed_binary.cmake"], check=True)
