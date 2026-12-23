#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""TASK-283.1. Guard engine imports and list primary-slot assumptions."""
import argparse
import collections
import posixpath
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ENGINE = {"client", "server", "qcommon", "render", "sdl", "unix", "win32", "botlib"}
INCLUDE = re.compile(r'^\s*#\s*(?:include|import)\s*[<"]([^">]+)[">]', re.M)
COMMENTS = re.compile(r'''("(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')|//[^\n]*|/\*.*?\*/''', re.S)
PRIMARY = re.compile(r'\bclientApps\s*\[\s*0\s*\]')


def clean(source):
    return COMMENTS.sub(lambda m: m[1] or ' ' + '\n' * m[0].count('\n'),
                        source.replace('\\\n', ''))


def imports(source):
    for name in INCLUDE.findall(clean(source)):
        path = posixpath.normpath(name.replace('\\', '/'))
        if (set(path.split('/')[:-1]) & {'game', 'cgame'} or
                posixpath.basename(path) in {'bg_public.h', 'cg_public.h', 'g_public.h'}):
            yield path


def audit(code):
    edges = collections.Counter()
    slots = []
    for directory in sorted(code.iterdir()):
        if directory.name not in ENGINE and not directory.name.startswith('renderer'):
            continue
        for file in sorted(directory.rglob('*')):
            if file.suffix not in {'.h', '.c', '.inc', '.cpp', '.cc', '.hpp', '.m', '.mm', '.inl'}:
                continue
            path = file.relative_to(code).as_posix()
            source = file.read_text(errors='replace')
            edges.update((path, name) for name in imports(source))
            for n, line in enumerate(clean(source).splitlines(), 1):
                if PRIMARY.search(line):
                    slots.append(f'{path}:{n} {line.strip()}')
    for slot in slots:
        print(slot)
    print('Explicit primary-slot lines:', len(slots))
    return edges


def inventory(build, output):
    # POSIX nm output. Writable/linker-common candidates include static locals.
    objects = [p for target, root in (('client', 'src/engine'), ('qcommon', 'src/engine'), ('botlib', 'code'))
               for p in sorted((build / 'CMakeFiles' / (target + '.dir') / root).rglob('*.o'))]
    if not objects:
        sys.exit('Build the client with CMake before requesting an inventory')
    rows = []
    # Mach-O uses S for both read-only literals and uninitialized storage.
    mac = sys.platform == 'darwin'
    pattern = (r'^(.+?\.o):\s+\w+ \((common|__DATA,__(?:common|bss|data|thread_bss|thread_data))\).* (\S+)$'
               if mac else r'^(.+?\.o):\s*(\S+)\s+([bBcCdDgGsS])\s')
    for i in range(0, len(objects), 64):
        data = subprocess.check_output(['nm', '-A', '-m' if mac else '-P', *objects[i:i+64]], text=True)
        for line in data.splitlines():
            match = re.match(pattern, line)
            if match:
                obj, symbol, kind = match.groups()
                if mac:
                    kind, symbol = symbol, kind
                file = re.split(r'\.dir/(?:code|src/engine)/', obj)[-1]
                rows.append((file.split('/')[0], file, kind, symbol))
    if not rows:
        sys.exit('No data symbols found. Check nm format and build flags.')
    output.write_text('domain\tobject\ttype\tsymbol\n' +
                      ''.join('\t'.join(row) + '\n' for row in sorted(rows)))
    print(len(objects), 'objects', collections.Counter(row[0] for row in rows))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--inventory', nargs=2, type=Path, metavar=('BUILD', 'TSV'))
    args = parser.parse_args()
    fixture = r'''// #include "game/ignored.h"
    # include /* gap */ <../game/a.h>
    #import "..\cgame\b.h"
    #include "bg_public.h"
    #include "../qcommon/game_api.h"'''
    if list(imports(fixture)) != ['../game/a.h', '../cgame/b.h', 'bg_public.h']:
        sys.exit('Import detector self-test failed')
    errors = audit(ROOT / 'code') + audit(ROOT / 'src/engine')
    if errors:
        sys.exit(f'Unexpected engine dependencies on game headers: {errors}')
    if args.inventory:
        inventory(*args.inventory)
