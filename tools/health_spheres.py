#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Generate static MD3 glass shells for the health pickups. No asset inputs."""
from math import cos, sin, pi, tau, dist
from pathlib import Path
from struct import pack, calcsize

ROOT = Path(__file__).resolve().parents[1] / "modfiles/models/powerups/health"
# Mesh name, material, centre and radii in MD3 fixed-point units (1/64).
# Half-unit centres preserve the extrema of odd-width pickup bounds.
SHELLS = {
    "small": ("h_small1", "green_sphere.TGA", (2, -8, 317), (691, 691, 691)),
    "medium": ("h_medium1", "yellow_sphere.TGA", (1.5, -7.5, 318), (767.5, 767.5, 768)),
    "large": ("h_large1", "red_sphere.tga", (2, -7.5, 318), (783, 783.5, 783)),
    "mega": ("h_mega1", "mega1.tga", (-1.5, -7.5, 320.5), (781.5, 781.5, 781.5)),
}


def shell(name, material, centre, radii, segments):
    rings = segments // 2
    uv, vertices, faces = bytearray(), bytearray(), bytearray()
    points = []

    def vertex(u, v):
        theta, phi = (u % 1 - 0.5) * tau, v * pi
        radial = sin(phi) if 0 < v < 1 else 0.0
        normal = (radial * cos(theta), radial * sin(theta), cos(phi))
        point = tuple(round(c + r * n) for c, r, n in zip(centre, radii, normal))
        points.append(tuple(x / 64 for x in point))
        uv.extend(pack("<2f", u, v))
        # MD3 stores polar angle in the low byte, azimuth in the high byte.
        vertices.extend(pack("<3h2B", *point, round(v * 128),
                             round((u - 0.5) * 256) % 256 if 0 < v < 1 else 0))

    # Split the UV seam and give each polar wedge its own UV midpoint.
    # Use the same exact positions and normals on both sides of each split.
    for row in range(1, rings):
        for col in range(segments + 1):
            vertex(col / segments, row / rings)
    north = len(points)
    for v in (0, 1):
        for col in range(segments):
            vertex((col + 0.5) / segments, v)

    stride = segments + 1
    for col in range(segments):
        faces.extend(pack("<3i", north + col, col + 1, col))
        for row in range(rings - 2):
            a = row * stride + col
            b = a + stride
            faces.extend(pack("<6i", a, a + 1, b, b, a + 1, b + 1))
        last = (rings - 2) * stride + col
        faces.extend(pack("<3i", last, last + 1, north + segments + col))

    assert len(set(points)) == (rings - 1) * segments + 2
    assert len(points) < 1000 and len(faces) // 4 < 6000
    shader = pack("<64si", f"models/powerups/health/{material}".encode(), 0)
    surface_fmt = "<4s64s10i"
    shaders = calcsize(surface_fmt)
    indices = shaders + len(shader)
    texcoords = indices + len(faces)
    xyz = texcoords + len(uv)
    surface = pack(surface_fmt, b"IDP3", name.encode(), 0, 1, 1, len(points),
                   len(faces) // 12, indices, shaders, texcoords, xyz, xyz + len(vertices))
    mesh = surface + shader + faces + uv + vertices
    bounds = [op(axis) for op in (min, max) for axis in zip(*points)]
    radius = max(dist((0, 0, 0), p) for p in points)
    frame = pack("<10f16s", *bounds, 0, 0, 0, radius + 1 / 64, b"idle")
    header_fmt = "<4si64s9i"
    frames = calcsize(header_fmt)
    surfaces = frames + len(frame)
    return pack(header_fmt, b"IDP3", 15, name.encode(), 0, 1, 0, 1, 0,
                frames, surfaces, surfaces, surfaces + len(mesh)) + frame + mesh


if __name__ == "__main__":
    ROOT.mkdir(parents=True, exist_ok=True)
    for size, spec in SHELLS.items():
        for suffix, segments in (("", 40), ("_1", 24), ("_2", 16)):
            (ROOT / f"{size}_sphere{suffix}.md3").write_bytes(shell(*spec, segments))
