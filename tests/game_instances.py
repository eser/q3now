# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Exercise simultaneous native game-v1 connections from the source root."""
import os
from pathlib import Path
import re
import socket
import subprocess
import sys
import tempfile
import time

build = Path('build').resolve()
root = Path(tempfile.mkdtemp(prefix='games-', dir=build))
print(root, flush=True)
content = Path(os.environ.get('WIRED_CONTENT_ROOT', Path.home() / 'wired/q3now-preview')) / 'base'
install = root / 'fixture.app'
(install / 'Contents/Resources/base').mkdir(parents=True)
(install / 'Contents/MacOS').symlink_to(build)
servers = []
same = sys.argv[3:] == ['same']
arenas = ('arena1',) if same else ('arena1', 'arena17')


def launch(name, port, *args):
    home = root / name
    base = home / 'base'
    base.mkdir(parents=True, exist_ok=True)
    for f in [content / 'pax01.sw3z', content / 'materials', *(build / 'apps/q3now').glob('*.sw3z')]:
        (base / f.name).symlink_to(f)
    if name == 'client':
        for lib in (build / 'base').glob('gamecl_*.dylib'):
            (base / lib.name).symlink_to(lib)
    binary = 'wired.arm64' if name == 'client' else 'wired-headless.arm64'
    with (root / (name + '.log')).open('w') as log:
        return subprocess.Popen([build / binary, '+set', 'fs_homepath', home, '+set', 'fs_installpath', install,
            *f"""+set net_ip 127.0.0.1 +set net_port {port} +set com_automated 1 +set com_noHardReboot 1
            +set vm_game 1 +set vm_cgame {sys.argv[2] if len(sys.argv) > 2 else 0} +set test_cgameMemory 1 +set sv_pure 0 +set g_autoBots 0 +set g_minPlayers 0
            +set s_initsound 0 +set s_volume 0 +set log_file_severity DEBUG""".split(), *args],
            cwd=build, stdout=log, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL,
            env=dict(os.environ, SDL_MAC_BACKGROUND_APP='1'))


try:
    addresses = []
    for arena in arenas:
        with socket.socket(type=socket.SOCK_DGRAM) as sock:
            sock.bind(('127.0.0.1', 0))
            port = sock.getsockname()[1]
        addresses.append(f'127.0.0.1:{port}')
        rules = '+set sv_cheats 1 +set g_forceRespawn 1 +set g_instagib 1'.split() if same else []
        servers.append(launch(arena, port, *rules, '+map', arena))
    for arena, process in zip(arenas, servers):
        deadline = time.monotonic() + 12
        while 'InitGame:' not in (root / (arena + '.log')).read_text(errors='replace'):
            if process.poll() is not None or time.monotonic() > deadline:
                raise RuntimeError(f'Check {root / (arena + ".log")}')
            time.sleep(0.1)
    prepare = duel = ""
    if same:
        addresses.append(addresses[0])
        # q3now may spawn a second player directly on the first. Move off
        # the spawn and let either player respawn before checking input.
        prepare = """app_focus 1
cmd setviewpos 1052 1432 24 180
app_focus 2
cmd setviewpos 700 1432 24 0
wait 200"""
        duel = """app_focus 1
cmd setviewpos 1052 1432 24 180
app_focus 2
cmd setviewpos 700 1432 24 0
wait 60
app_focus 1
cmd give weapons
cmd give ammo
wait 15
weapon 7
wait 40
set con_notifytime 0
wait 3
screenshot duel png silent
wait 6
app_focus 1
+attack
wait 65
-attack
wait 20
app_focus 2"""
    cfg = root / 'client/base/pair.cfg'
    cfg.parent.mkdir(parents=True)
    cfg.write_text(f"""wait 10
app_open q3now
app_list
lua_eval "a=wired.instances[1]; b=wired.instances[2]; a.connect('{addresses[0]}'); b.connect('{addresses[1]}')"
wait 350
{prepare}
app_list
lua_eval "print('PAIR',a.status(),a.server(),b.status(),b.server())"
wui_test_surface 320 360
wui_test_surface 960 360
app_timing
wui_test_surface 320 360 click
lua_eval "assert(status==a.status); print('LEFT_FOCUSED')"
+left
wait 18
-left
wait 14
app_timing
set con_notifytime 0
wait 3
screenshot pair png silent
wait 10
app_focus 2
+right
wait 18
-right
wait 14
app_timing
{duel}
app_close 1
wait 60
app_list
lua_eval "print('SURVIVOR',b.status(),server())"
wui_test_surface 640 360
app_timing
screenshot survivor png silent
wait 10
app_open q3now
wait 2
lua_eval "c=wired.instances[3]; assert(c and status==c.status and wired.instances[1]==nil); connect('{addresses[0]}')"
wait 300
app_list
app_timing
lua_eval "print('REOPEN',c.status(),c.server(),b.status(),b.server())"
wui_test_surface 320 360
wui_test_surface 960 360
set con_notifytime 0
wait 3
screenshot reopen png silent
wait 10
app_focus 2
disconnect
wait 10
lua_eval "assert(b.status()=='disconnected' and c.status()=='playing'); print('DETACHED')"
reconnect
wait 190
lua_eval "assert(b.status()=='playing' and b.server()=='{addresses[1]}' and c.status()=='playing'); print('REJOINED')"
app_close 2
wait 30
app_timing
lua_eval "print('LAST',status(),server())"
quit
""")
    client = launch('client', 0, *f''' +set cl_renderer {sys.argv[1] if len(sys.argv) > 1 else 'metal'} +set r_fullscreen 0 +set r_mode -1
        +set r_customwidth 1280 +set r_customheight 720 +set com_maxfps 60 +set com_maxfpsUnfocused 0
        +set cl_startApp q3now +exec pair.cfg'''.split())
    try:
        if client.wait(timeout=60) != 0:
            raise RuntimeError(f'Check {root / "client.log"}')
    finally:
        if client.poll() is None:
            client.kill()
            client.wait()
finally:
    for process in servers:
        if process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=3)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()


log = (root / 'client.log').read_text(errors='replace')
for marker in (
    f'PAIR\tplaying\t{addresses[0]}\tplaying\t{addresses[1]}',
    'Surface hit 320,360 slot=0 count=2', 'Surface hit 960,360 slot=1 count=2',
    'DETACHED', 'REJOINED',
    'LEFT_FOCUSED', 'Surface hit 640,360 slot=1 count=1',
    f'SURVIVOR\tplaying\t{addresses[1]}',
    f'REOPEN\tplaying\t{addresses[0]}\tplaying\t{addresses[1]}',
    f'LAST\tplaying\t{addresses[0]}', 'Client Shutdown (Client quit)',
):
    assert marker in log, marker
for name in ('pair', 'survivor', 'reopen'):
    assert (cfg.parent / 'screenshots' / (name + '.png')).stat().st_size > 0

# Check the authoritative player angles returned by each server.
def samples(instance, arena):
    rows = re.findall(rf'Timing q3now generation={instance} server=(\d+) snapshot=(\d+) cmd=(\d+) yaw=([-.0-9]+) map=maps/{arena}\.bsp', log)
    for before, after in zip(rows, rows[1:]):
        assert all(int(before[i]) < int(after[i]) for i in range(3)), (before, after)
    return [float(row[3]) for row in rows]


left = samples(1, 'arena1')
right = samples(2, arenas[-1])
assert len(left) == 3 and left[0] != left[1] == left[2], left
assert len(right) == 5 and right[0] == right[1] != right[2], right
assert len(samples(3, 'arena1')) == 2
if same:
    server = (root / 'arena1.log').read_text(errors='replace')
    first_match = server.split('ClientDisconnect:', 1)[0]
    players = re.findall(r'ClientBegin: (\d+)', first_match)
    assert len(set(players)) == 2, players
    assert any({attacker, victim} == set(players) for attacker, victim in
               re.findall(r'Kill: (\d+) (\d+) .*?MOD_RAILGUN', first_match)), first_match[-1000:]
    assert (cfg.parent / 'screenshots/duel.png').stat().st_size > 0
print('PASS two game instances, isolated controls, close and reopen')
