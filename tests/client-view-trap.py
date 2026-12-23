#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Build a private interpreter module for the peer or mixed application fault probe."""
from pathlib import Path
import shlex
import sys
import subprocess

build = Path.cwd()
out = Path(sys.argv[1]) if len(sys.argv) > 1 else build / 'views'
out.mkdir(exist_ok=True)
src = build.parent / 'apps/q3now/src/gamecl/cg_main.c'
marker = 'case CG_RENDER_VIEWPORT:'
text = src.read_text()
if text.count(marker) != 1:
    raise SystemExit('unexpected viewport dispatcher')
fixture = out / 'cg_main.c'
init = 'CG_Init( arg0, arg1, arg2 );'
if text.count(init) != 1:
    raise SystemExit('unexpected init dispatcher')
text = text.replace(init, init + """
        {
            char dir[MAX_QPATH];
            trap_Cvar_VariableStringBuffer("fs_game", dir, sizeof(dir));
            if (!Q_stricmp(dir, "trapmod")) __builtin_trap();
            if (!Q_stricmp(dir, "modb")) trap_Print("private modb initialized\\n");
        }""")
fault = """            char fault[16];
            trap_Cvar_VariableStringBuffer("test_appFault", fault, sizeof(fault));
            if (!Q_stricmp(fault,"drop")) __builtin_trap();
            if (!Q_stricmp(fault,"slow") || !Q_stricmp(fault,"stall")) {
                int duration = !Q_stricmp(fault,"stall") ? 1000 : 125;
                int start = trap_Milliseconds();
                while (trap_Milliseconds() - start < duration) {}
            }
""" if len(sys.argv) > 1 else ""
fixture.write_text(text.replace(marker, marker + """
        {
            static int rendered;
""" + fault + """            if (arg0 == -281) __builtin_trap();
            if (!rendered++) trap_Print("probe viewport entered\\n");
        }"""))
commands = subprocess.check_output(['ninja', '-t', 'commands', 'gamecl_wasm'], text=True).splitlines()
compile_cmd, = [part for line in commands for part in line.split(' && ') if '-c ' + str(src) in part]
args = shlex.split(compile_cmd)
obj = out / 'cg_main.c.o'
subprocess.run([a for a in args[:args.index('-MMD')] if a] + ['-c', fixture, '-o', obj], check=True)
link = shlex.split(commands[-1].split(' && ')[-1])
link[link.index('-o')+1] = out / 'trap.wasm'
objects = shlex.split(Path(link[-1].removeprefix('@')).read_text())
index, = [i for i, name in enumerate(objects) if name.endswith('/cg_main.c.o')]
objects[index] = obj
subprocess.run(link[:-1] + objects, check=True)
