#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Compare the runtime font set with reviewed pixels and glyph metrics."""
import argparse
import hashlib
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from hud_crop import read_png


def digest(path):
    if path.suffix == '.png':
        w, h, channels, pixels = read_png(path)
        value = f'{w}x{h}x{channels}\n'.encode() + pixels
    else:
        value = json.dumps(json.loads(path.read_bytes()), sort_keys=True).encode()
    return hashlib.sha256(value).hexdigest()


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    parser.add_argument('--print-reference', action='store_true')
    args = parser.parse_args()
    actual = {p.name: digest(p) for p in sorted(args.directory.iterdir())
              if p.suffix in ('.png', '.json')}
    if args.print_reference:
        print(json.dumps(actual, indent=2))
    else:
        expected = json.loads(Path(__file__).with_name('reference.json').read_text())
        changed = sorted(k for k in actual.keys() | expected.keys()
                         if actual.get(k) != expected.get(k))
        if changed:
            sys.exit('Atlas reference mismatch: ' + ', '.join(changed))
        print(f'Verified {len(actual)} font files against reference pixels and metrics')
