# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Verify the shell and application archives against their source trees."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

tool = sys.argv[1]
system, fonts, q3now, canvasprobe = map(Path, sys.argv[2:])


def source_files(directory):
    files = {}
    for path in directory.rglob('*'):
        if not path.is_file() or path.name in ('.DS_Store', '.gitkeep'):
            continue
        key = path.relative_to(directory).as_posix().lower()
        assert key not in files, (files.get(key), path)
        files[key] = path
    return files


def check_content(archive, *directories, descriptor=None):
    expected = {}
    for directory in directories:
        files = source_files(Path(directory))
        overlap = expected.keys() & files.keys()
        assert not overlap, (archive, 'multiple owners', overlap)
        expected.update(files)
    if 'assets/runtime' in directories:
        assert not any(key.startswith('fonts/') for key in expected)
        names = ('sansman-regular sansman-medium sansman-bold sansman-italic '
                 'sansman-bold-italic oxanium oxanium-medium sharetechmono jetbrainsmono wui_icons')
        for name in names.split():
            for suffix in ('.json', '.png'):
                key = 'fonts/' + name + suffix
                expected[key] = fonts / (name + suffix)
    if 'apps/q3now/content' in directories:
        with tempfile.TemporaryDirectory() as temp:
            subprocess.run([sys.executable, 'apps/q3now/tools/indicators.py', temp], check=True)
            indicators = source_files(Path(temp))
            assert len(indicators) == 12 and not expected.keys() & indicators.keys()
            for key, source in indicators.items():
                staged = q3now.parents[1] / 'pak-staging/shared' / source.relative_to(temp)
                assert source.read_bytes() == staged.read_bytes(), key
                expected[key] = staged
        # Generated files must match the isolated cook exactly, including bytes.
        cooked = q3now.parents[1] / 'pak-staging/shared/materials/cooked'
        products = source_files(cooked)
        assert products and all('/' not in key and Path(key).suffix in
                                ('.wrmat', '.wrmatref', '.wrmatpkg') for key in products)
        assert not any(key.startswith('materials/cooked/') for key in expected)
        expected.update({'materials/cooked/' + key: path for key, path in products.items()})
    if descriptor:
        assert 'app.json' not in expected
        expected['app.json'] = Path(descriptor)
    with tempfile.TemporaryDirectory() as output:
        subprocess.run([tool, 'x', archive, output], stdout=subprocess.DEVNULL, check=True)
        actual = source_files(Path(output))
        assert 'description.txt' not in actual, archive
        for name in actual:
            if name.startswith('fonts/'):
                assert Path(name).suffix in ('.png', '.json'), (archive, name)
                sibling = '.png' if name.endswith('.json') else '.json'
                assert Path(name).with_suffix(sibling).as_posix() in actual, (archive, name)
        assert actual.keys() == expected.keys(), (archive, actual.keys() ^ expected.keys())
        for key, path in expected.items():
            assert actual[key].read_bytes() == path.read_bytes(), (archive, key)


check_content(system, 'assets/runtime', 'src/engine/system')
check_content(q3now / 'pax21.sw3z', 'assets/runtime', 'apps/q3now/content',
              descriptor='apps/q3now/app.json')
check_content(canvasprobe / 'pax01.sw3z', 'apps/canvasprobe/content',
              descriptor='apps/canvasprobe/app.json')

for app in (q3now, canvasprobe):
    app_id = app.name
    assert (app / 'app.json').read_bytes() == (Path('apps') / app_id / 'app.json').read_bytes()
    for archive in app.glob('*.sw3z'):
        listing = subprocess.check_output([tool, 'l', archive], text=True)
        if app_id == 'q3now':
            assert 'canvasprobe' not in listing.lower(), archive
            definition = json.loads((app / 'app.json').read_text())
            shared = definition['packages']['shared']
            assert definition['console'] == 'scripts/console.lua'
            assert (definition['console'] in listing.split()) == (archive.name == shared)
            assert not any(path.startswith(('app/', 'apps/')) for path in listing.split())
            assert ('app.json' in listing.split()) == (archive.name == shared), archive
        else:
            assert 'q3now' not in archive.with_suffix('.sw3z.manifest.json').read_text()


def rejected():
    result = subprocess.run([sys.executable, 'tools/check_app_package.py', tool, candidate],
                            capture_output=True, text=True)
    assert result.returncode and 'Invalid app package' in result.stderr, result


with tempfile.TemporaryDirectory() as tmp:
    candidate = Path(tmp) / 'q3now'
    candidate.mkdir()
    for path in q3now.glob('*.sw3z*'):
        (candidate / path.name).symlink_to(path.resolve())
    definition = json.loads((q3now / 'app.json').read_text())
    for entry in ('../escape.lua', '/absolute.lua', 'scripts/missing.lua', 1):
        (candidate / 'app.json').write_text(json.dumps({**definition, 'console': entry}))
        rejected()

    candidate = Path(tmp) / 'canvasprobe'
    shutil.copytree(canvasprobe, candidate)
    desc = candidate / 'app.json'
    original = json.loads(desc.read_text())
    for key, value in [('schema', 'unknown'), ('id', 'q3now'), ('runtime', 'game-v1'),
                       ('client', '../main.lua'), ('packages', {'client': 'other.sw3z'})]:
        desc.write_text(json.dumps({**original, key: value}))
        rejected()
    desc.unlink()
    subprocess.run([sys.executable, 'tools/check_app_package.py', tool, candidate], check=True)
    sidecar = candidate / 'pax01.sw3z.manifest.json'
    receipt = json.loads(sidecar.read_text())
    sidecar.write_text(json.dumps({**receipt, 'owner': 'q3now'}))
    rejected()
    sidecar.write_text(json.dumps(receipt))
    archive = candidate / 'pax01.sw3z'
    damaged = bytearray(archive.read_bytes())
    damaged[-1] ^= 1
    archive.write_bytes(damaged)
    rejected()
    archive.unlink()
    rejected()

print('Application package isolation and rejection checks passed')
