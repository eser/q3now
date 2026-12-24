# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Rasterize original q3now HUD and world indicators into the shared staging tree."""
from pathlib import Path
import struct
import sys

COLORS = dict(Blue="529aff", Cyan="39e5ff", Green="54ec86", Yellow="ffdd49",
              Orange="ff9439", Red="ff5156", Neutral="f0f2ff")

# Coordinates on a 32-unit square, y down. The optional second contour cuts a hole.
CHEVRON = [(3, 9), (9, 9), (16, 16), (23, 9), (29, 9), (29, 14),
           (16, 27), (3, 14)]
FLAG = [(6, 3), (27, 3), (23, 10), (27, 17), (10, 17), (10, 29), (6, 29)]
ARMOR = [(3, 8), (10, 4), (13, 9), (19, 9), (22, 4), (29, 8),
         (25, 16), (24, 25), (16, 29), (8, 25), (7, 16)]
VENT = [(10, 14), (16, 17), (22, 14), (22, 17), (16, 20), (10, 17)]
KEY = [(3, 8), (8, 3), (15, 3), (20, 8), (20, 15), (30, 25), (27, 29),
       (23, 29), (23, 25), (19, 25), (19, 21), (15, 18), (8, 18), (3, 13)]
HOLE = [(7, 9), (10, 6), (14, 9), (11, 13), (7, 12)]


def mask(points):
    pixels = set()
    for y in range(128):
        v = (y + .5) / 4
        crossings = sorted(x + (v - a) * (z - x) / (b - a)
                           for (x, a), (z, b) in zip(points, points[1:] + points[:1])
                           if min(a, b) <= v < max(a, b))
        for left, right in zip(crossings[::2], crossings[1::2]):
            pixels.update((x, y) for x in range(round(left * 4), round(right * 4)))
    return pixels


def write(path, color, shape, cutout=()):
    fill = mask(shape) - mask(cutout)
    edge = {(x + dx, y + dy) for x, y in fill for dx in (-4, 0, 4) for dy in (-4, 0, 4)}
    bgr = bytes.fromhex(color)[::-1]
    data = bytearray(struct.pack("<BBB9xHHBB", 0, 0, 2, 64, 64, 32, 8))
    for y in reversed(range(0, 128, 2)):
        for x in range(0, 128, 2):
            samples = ((x, y), (x+1, y), (x, y+1), (x+1, y+1))
            ink = sum(p in fill for p in samples)
            coverage = sum(p in edge for p in samples)
            for c in bgr:
                data.append(12 + (c - 12) * ink // max(1, coverage))
            data.append(255 * coverage // 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("xb") as stream:
        stream.write(data)


def generate(root):
    for name, color in COLORS.items():
        if name != "Neutral":
            write(root / f"sprites/friendI{name}.tga", color, CHEVRON)
        if name in ("Red", "Blue", "Neutral"):
            write(root / f"sprites/flagI{name}.tga", color, FLAG)
    write(root / "icons/iconr_green.tga", COLORS["Green"], ARMOR, VENT)
    write(root / "icons/key_gold.tga", "ffcc43", KEY, HOLE)
    write(root / "icons/key_silver.tga", "cadff4", KEY, HOLE)


if __name__ == "__main__":
    generate(Path(sys.argv[1]))
