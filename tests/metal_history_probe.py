# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Build the diagnostic-only history controls from the shipped resolve."""
from pathlib import Path
import argparse
import subprocess
import tempfile


def control(source, mode="stores"):
    # The replay reads a separate slot. The last, unmodified dispatch
    # overwrites both destinations before either can be consumed.
    if mode in ("single", "reads"):
        head = "float4 samplePreviousColor("
        if source.count(head) != 1 or source.count("previousColor.sample(") != 2:
            raise ValueError("unexpected temporal filter")
        if mode == "single":
            start = source.index("{", source.index(head))
            end = source.index("\n}", start)
            return source[:start] + """{
    float4 tap = previousColor.sample(nearestSampler, (texel + float2(0.5)) / float2(pc.extent), level(0.0));
    tapMin = tap.xyz;
    tapMax = tap.xyz;
    centreCount = tap.w;
    return tap;""" + source[end:]
        # Substitute a spatially varying value to keep downstream bounds
        # and history weighting live. This measures a marginal cost only.
        for name, value in (("float4 tap", "float4(texel / float2(pc.extent), 0.5, 1.0)"),
                            ("float3 tap", "float3((texel + o) / float2(pc.extent), 0.5)")):
            prefix = name + " = previousColor.sample("
            if source.count(prefix) != 1:
                raise ValueError("unexpected history tap")
            start = source.index(prefix)
            source = source[:start] + name + " = " + value + source[source.index(";", start):]
        return source
    if mode != "stores":
        raise ValueError(mode)
    # Preserve all bindings and history reads. Never publish this standalone
    # control as a replacement for the canonical resolve.
    for texture in ("historyOutColor", "historyOutLinearDepth"):
        prefix = f"spvDescriptorSet0.{texture}.write("
        lines = source.splitlines(keepends=True)
        stores = [line for line in lines if line.strip().startswith(prefix)
                  and line.strip().endswith(");")]
        if len(stores) != 1:
            raise ValueError(f"unexpected {texture} store count")
        source = source.replace(stores[0], "")
    if "spvDescriptorSet0.resolvedColor.write(" not in source:
        raise ValueError("missing display output")
    return source


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output_dir", type=Path)
    parser.add_argument("--control", choices=("stores", "single", "reads"), default="stores")
    args = parser.parse_args()
    root = Path(__file__).resolve().parents[1]
    shader = root / "src/engine/render/ral/backends/vulkan/renderer/shaders/portable/temporal_resolve_comp_spv.msl"
    output = args.output_dir.resolve() / "wired_metal_history_probe.h"
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "control.msl"
        path.write_text(control(shader.read_text(), args.control))
        air = path.with_suffix(".air")
        lib = path.with_suffix(".metallib")
        subprocess.run(["xcrun", "-sdk", "macosx", "metal", "-x", "metal", "-c", path, "-o", air], check=True)
        subprocess.run(["xcrun", "-sdk", "macosx", "metallib", air, "-o", lib], check=True)
        subprocess.run(["cmake", f"-DINPUT={lib}", f"-DOUTPUT={output}",
                        "-DSYMBOL=wired_metal_history_probe", "-P", root / "cmake/embed_binary.cmake"], check=True)
