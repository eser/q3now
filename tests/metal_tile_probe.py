# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Generate a test-only Metal resolve source without editing the portable catalog."""
import sys
from pathlib import Path


def packed_tile(source):
    # The Metal TAA entry point requires RGBA16Float. Keep the tile at this
    # format, expanding to float before any tap arithmetic. Depth stays float.
    edits = (
        ('spvUnsafeArray<float4, 100>& tileColor', 'spvUnsafeArray<half4, 100>& tileColor', 2),
        ('spvUnsafeArray<float4, 100> tileColor;', 'spvUnsafeArray<half4, 100> tileColor;', 1),
        ('float3 c = tileColor[index].xyz;', 'float3 c = float3(tileColor[index].xyz);', 1),
        ('((threadgroup float*)&tileColor[tileIndex])[3u]', 'float(tileColor[tileIndex].w)', 1),
        ('tileColor[i] = spvDescriptorSet0.currentColor.read(uint2(q), 0);',
         'tileColor[i] = half4(spvDescriptorSet0.currentColor.read(uint2(q), 0));', 1),
    )
    for old, new, count in edits:
        if source.count(old) != count:
            raise ValueError(f'Unexpected Metal resolve layout at {old}')
        source = source.replace(old, new)
    return source


def interior_tile(source):
    """Skip coordinate clamps only when the entire 10x10 halo fits."""
    loop = 'for (uint i = gl_LocalInvocationIndex; i < 100u; i += 64u)'
    tap = 'int2 q = clamp(tileOrigin + int2(int(i % 10u), int(i / 10u)), int2(0), imageHi);'
    if source.count(loop) != 1 or source.count(tap) != 1:
        raise ValueError('Unexpected Metal tile loop')
    return source.replace(loop, (
        'bool interior = all(tileOrigin >= int2(0)) && all(tileOrigin + int2(9) <= imageHi);'
        '\n    #pragma unroll\n    ' + loop
    )).replace(tap, (
        'int2 q = tileOrigin + int2(int(i % 10u), int(i / 10u));'
        '\n        if (!interior) q = clamp(q, int2(0), imageHi);'
    ))



def wide_tile(source):
    """Share an 18x10 halo across a 16x8 dispatch. Resolve only."""
    edits = (
        (', 100> tile', ', 180> tile', 2),
        (', 100>& tile', ', 180>& tile', 3),
        ('gl_WorkGroupID.xy) * int2(8)', 'gl_WorkGroupID.xy) * int2(16, 8)', 1),
        ('i < 100u; i += 64u', 'i < 180u; i += 128u', 1),
        ('i % 10u', 'i % 18u', 1),
        ('i / 10u', 'i / 18u', 1),
        ('tileIndex - 10', 'tileIndex - 18', 3),
        ('tileIndex + 10', 'tileIndex + 18', 3),
        ('y * 10)', 'y * 18)', 1),
        ('gl_LocalInvocationID.y) + 1) * 10', 'gl_LocalInvocationID.y) + 1) * 18', 1),
    )
    for old, new, count in edits:
        if source.count(old) != count:
            raise ValueError(f'Unexpected Metal resolve tile at {old}')
        source = source.replace(old, new)
    return source


if __name__ == '__main__':
    if '--wide' in sys.argv[2:]:
        print(wide_tile(Path(sys.argv[1]).read_text()))
        sys.exit(0)
    source = packed_tile(Path(sys.argv[1]).read_text())
    print(interior_tile(source) if '--interior' in sys.argv[2:] else source)
