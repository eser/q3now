#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Align known FontForge weight variants with the original x86_64 outlines."""
from array import array
import hashlib
import json
from pathlib import Path
import sys

from fontTools.ttLib import TTFont
from fontTools.ttLib.tables._g_l_y_f import GlyphCoordinates


def contour_key(style, code, index, contour):
    digest = hashlib.sha256(repr(contour).encode()).hexdigest()[:24]
    return f"{style}/{code:04X}/{index}/{digest}"


def normalize(path, rules):
    font = TTFont(path, recalcTimestamp=False)
    glyf = font["glyf"]
    style = path.stem.removeprefix("sansman-")
    for code, name in font.getBestCmap().items():
        glyph = glyf[name]
        if glyph.numberOfContours <= 0:
            continue
        points, ends = [], []
        changed = False
        start = 0
        for index, end in enumerate(glyph.endPtsOfContours):
            contour = [(*glyph.coordinates[i], glyph.flags[i]) for i in range(start, end + 1)]
            start = end + 1
            # A cyclic rotation alone can change the MSDF edge colours. Apply
            # adjustments only to the precise input contour they describe.
            rule = rules.get(contour_key(style, code, index, contour))
            if rule:
                changed = True
                offset, edits = rule
                contour = contour[offset:] + contour[:offset]
                for pos, count, replacement in edits:
                    contour[pos:pos + count] = replacement
            points.extend(contour)
            ends.append(len(points) - 1)
        if not changed:
            continue
        glyph.coordinates = GlyphCoordinates((x, y) for x, y, _ in points)
        glyph.flags = array("B", (flag for _, _, flag in points))
        glyph.endPtsOfContours = ends
        # FontForge uses the leftmost outline point for the side bearing.
        advance, _ = font["hmtx"][name]
        font["hmtx"][name] = advance, min(x for x, _, _ in points)
    font.save(path)
    font.close()


if __name__ == "__main__":
    rules = json.loads(Path(sys.argv[1]).read_text())
    for filename in sys.argv[2:]:
        normalize(Path(filename), rules)
