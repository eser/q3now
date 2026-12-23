#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Derive reviewed Sansman outline corrections from raw FontForge outputs."""
import argparse
from difflib import SequenceMatcher
import json
from pathlib import Path

from normalize_sansman import contour_key, TTFont


def contours(font, code):
    glyph = font["glyf"][font.getBestCmap()[code]]
    coords, ends, flags = glyph.getCoordinates(font["glyf"])
    start = 0
    for end in ends:
        yield [(*coords[i], flags[i]) for i in range(start, end + 1)]
        start = end + 1


def correction(points, target):
    def match(offset):
        return SequenceMatcher(None, points[offset:] + points[:offset], target)

    offset = max(range(len(points)), key=lambda n: match(n).ratio())
    edits = [[i, j - i, target[k:l]]
             for op, i, j, k, l in reversed(match(offset).get_opcodes())
             if op != "equal"]
    return [offset, edits]


def derive(reference, variants):
    rules = {}
    for style in ("medium", "regular", "italic"):
        name = f"sansman-{style}.ttf"
        with TTFont(reference / name) as original:
            for directory in variants:
                with TTFont(directory / name) as other:
                    for code in original.getBestCmap():
                        if code > 0x017F and code != 0x221E:
                            continue
                        pairs = zip(contours(original, code), contours(other, code), strict=True)
                        for index, (target, points) in enumerate(pairs):
                            if points != target:
                                key = contour_key(style, code, index, points)
                                rules[key] = correction(points, target)
    return rules


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", type=Path)
    parser.add_argument("variants", type=Path, nargs="+")
    args = parser.parse_args()
    rules = derive(args.reference, args.variants)
    print("{")
    print(",\n".join(f'  "{k}": {json.dumps(v)}' for k, v in sorted(rules.items())))
    print("}")
