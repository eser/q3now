# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Check a wired.app/v1 directory against its physical SW3Z artifacts."""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile


def check(tool, root):
    descriptor = root / 'app.json'
    app = json.loads(descriptor.read_text()) if descriptor.exists() else None
    canvas = root / 'pax01.sw3z'
    if canvas.is_file():
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run([tool, 'x', canvas, tmp], check=True, stdout=subprocess.DEVNULL)
            packed = Path(tmp) / 'app.json'
            if packed.exists():
                embedded = json.loads(packed.read_text())
                if app is not None and app != embedded:
                    raise ValueError('conflicting application descriptors')
                app = embedded
    if not isinstance(app, dict):
        raise ValueError('missing application descriptor')
    if (app['schema'] != 'wired.app/v1' or app['id'] != root.name or
            not re.fullmatch('[a-z0-9_-]{1,32}', root.name)):
        raise ValueError('invalid app identity')
    roles = {'game-v1': {'shared', 'client', 'server'}, 'lua-canvas-v1': {'client'}}
    packages = app['packages']
    if set(packages) != roles[app['runtime']] or len(set(packages.values())) != len(packages):
        raise ValueError('invalid role set')
    if app['runtime'] == 'lua-canvas-v1' and packages['client'] != 'pax01.sw3z':
        raise ValueError('expected pax01.sw3z')
    if set(packages.values()) != {p.name for p in root.glob('*.sw3z')}:
        raise ValueError('archive inventory mismatch')
    manifests = []
    for role, name in packages.items():
        archive = root / name
        manifest = root / (name + '.manifest.json')
        meta = json.loads(manifest.read_text())
        if meta['compatibility']['abi'] != 'wired-content-v1':
            raise ValueError(f'{name}: unsupported content ABI')
        if meta['owner'] != app['id'] or meta['role'] != role:
            raise ValueError(f'{name}: owner or role mismatch')
        sha = hashlib.sha256()
        with archive.open('rb') as stream:
            for chunk in iter(lambda: stream.read(1024 * 1024), b''):
                sha.update(chunk)
        digest = sha.hexdigest()
        if meta['files'] != [dict(path=name, size=archive.stat().st_size, sha256=digest)]:
            raise ValueError(f'{name}: file receipt mismatch')
        if role == 'shared' and 'console' in app:
            entry = app['console']
            if (not isinstance(entry, str) or len(entry) >= 64 or '..' in entry or
                    not re.fullmatch(r'(?:[a-zA-Z0-9_-][a-zA-Z0-9_.-]*/)*[a-zA-Z0-9_-][a-zA-Z0-9_.-]*\.lua', entry)):
                raise ValueError('invalid console entry')
        elif role in ('client', 'server'):
            entry = app[role]
            if app['runtime'] == 'lua-canvas-v1' and entry != 'main.lua':
                raise ValueError('unsupported canvas entry')
        else:
            entry = None
        if entry is not None:
            listing = subprocess.check_output([tool, 'l', archive], text=True)
            if not any(line.split()[:1] == [entry] for line in listing.splitlines()):
                raise ValueError(f'{name}: missing {entry}')
        manifests.append(manifest)
    subprocess.run([tool, 'manifest', 'validate', *manifests], check=True)


if __name__ == '__main__':
    try:
        check(sys.argv[1], Path(sys.argv[2]))
    except (KeyError, ValueError, TypeError, OSError, subprocess.CalledProcessError) as error:
        sys.exit(f'Invalid app package: {error}')
