#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Run after make check-app-packages. Build the faulting module only in the fixture.
set -eu
root="$(mktemp -d "$PWD/build/timing.XXXXXX")"
echo "$root"
home="$root/home"
content="${WIRED_CONTENT_ROOT:-$HOME/wired/q3now-preview}/base"
resources="$root/fixture.app/Contents/Resources"
mkdir -p "$home/base" "$resources/apps" "$resources/base" "$root/src/vm"
ln -s "$PWD/build" "$root/fixture.app/Contents/MacOS"
ln -s "$content/pax01.sw3z" "$PWD"/apps/q3now/build/q3now/{pax21,pax21-server}.sw3z "$home/base/"
ln -s "$content/materials" "$home/base/materials"
cp -R apps/canvasprobe/build/canvasprobe "$resources/apps/"
(cd build && python3 ../tests/client-view-trap.py "$root/module")
cp "$root/module/trap.wasm" "$root/src/vm/gamecl.wasm"
# Both packages contain the same two virtual paths. Force Canvas Probe to
# read its packaged manifest and entry point while the game owns base.
if [[ -f "$resources/apps/canvasprobe/app.json" ]]; then
    mv "$resources/apps/canvasprobe/app.json" "$root/loose-app.json"
fi
echo '{"id":"wrong-owner"}' > "$root/src/app.json"
echo 'error("wrong script owner")' > "$root/src/main.lua"
tools/sw3z-archiver/cmd/sw3z/sw3z a "$home/base/pax21-client.sw3z" "$root/src"
cat > "$home/base/timing.cfg" <<'CFG'
map arena1
waitForMap
wait 80
app_timing
wait 120
frameTimeline
app_open canvasprobe
app_focus canvasprobe
wait 40
app_timing
wait 60
app_timing
app_focus shell
wait 10
app_timing
wait 60
app_timing
app_focus q3now
wait 40
app_timing
app_eval @canvasprobe "savedFrame=commands.frame commands.frame=function(a,...) resumeStep=resumeStep or tonumber(a:match('^%d+')) return savedFrame(a,...) end"
app_focus canvasprobe
wait 10
app_timing
app_eval @canvasprobe "commands.frame=savedFrame return 'resume-step='..tostring(resumeStep)"
CFG
trace_controls() {
    cat <<'CFG'
app_eval @canvasprobe "baseFrame=commands.frame history='controls' kinds={} commands.frame=function(a,age,kind) if kind then kinds[kind]=(kinds[kind] or 0)+1 end local result=baseFrame(a,age,kind) local event=a:match('^%d+ %d+ %d+ (%d+)') if event~='0' and #history<500 then history=history..' '..event..'/'..commands.ui():match('view=(%w+)') end return result end"
CFG
}
if [[ "${WIRED_LONG_STALL:-0}" == 1 ]]; then
    if [[ "$(uname)" == Darwin ]]; then
        trace_controls >> "$home/base/timing.cfg"
        cat >> "$home/base/timing.cfg" <<'CFG'
app_input_probe 80 0 49 click
app_input_probe 145 0 0 up
app_input_probe 210 0 0 down
app_input_probe 275 0 0 enter
app_input_probe 345 -440 -53 click
app_input_probe 875 0 0 escape
set test_appFault stall
wait 1
app_eval @canvasprobe "commands.frame=baseFrame return history..string.char(32)..commands.volley()"
app_eval @canvasprobe "return 'pointer tap='..(kinds.tap or 0)..' click='..(kinds.click or 0)..' unknown='..(kinds.unknown or 0)"
app_input_probe 0 0 0 click
app_input_probe 0 0 0 up
app_input_probe 0 0 0 down
app_input_probe 0 0 0 enter
app_input_probe 0 0 0 click
app_input_probe 0 0 0 escape
CFG
    else
        printf 'set test_appFault stall\nwait 1\n' >> "$home/base/timing.cfg"
    fi
else
    printf 'set test_appFault slow\nwait 3\n' >> "$home/base/timing.cfg"
fi
cat >> "$home/base/timing.cfg" <<'CFG'
set test_appFault off
app_timing
app_eval @canvasprobe "original=commands.frame commands.frame=function(a) local v=0 for i=1,6000000 do v=v+i end return original(a) end"
wait 100
app_timing
frameTimeline
app_ui
app_eval @canvasprobe "commands.frame=function() while true do end end"
wait 80
app_timing
app_list
set user_vm_instruction_limit 100000
app_open canvasprobe
wait 40
app_timing
CFG
# Exercise both a background fault and a foreground fault that must
# transfer focus to the surviving offline owner.
if [[ "${2:-q3now}" == canvasprobe ]]; then
    echo 'app_focus q3now' >> "$home/base/timing.cfg"
fi
cat >> "$home/base/timing.cfg" <<'CFG'
set test_appFault drop
wait 30
app_timing
wait 50
app_timing
app_ui
app_close canvasprobe
CFG
timeout=60
if [[ "${WIRED_APP_STRESS:-0}" == 1 ]]; then
    timeout=480
    python3 - "$home/base" >> "$home/base/timing.cfg" <<'PYGEN'
import random, sys
from pathlib import Path
rng = random.Random(28312)
print('set test_appFault off')
import os
for i in range(int(os.getenv("WIRED_ROTATIONS","100"))):
    path = Path(sys.argv[1]) / f'rotation{i}.cfg'
    print('exec', path.name)
    with path.open('w') as cfg:
        print('map arena' + ('17' if i%2 else '1'), file=cfg)
        print('waitForMap', file=cfg)
        for _ in range(10):
            print('app_open canvasprobe', file=cfg)
            print('app_focus',rng.choice(['canvasprobe','q3now','shell']), file=cfg)
            print('wait 2', file=cfg)
            print('app_close canvasprobe', file=cfg)
        print('wait 5', file=cfg)
        print('app_timing', file=cfg)
PYGEN
fi
if [[ "${WIRED_APP_STRESS:-0}" != 1 ]]; then
    # Separate samples keep the original fault and rotation indices stable.
    cat >> "$home/base/timing.cfg" <<'CFG'
echo begin-isolation
set test_appFault off
set user_vm_memory_mb 2
map arena1
waitForMap
wait 60
which app.json
which main.lua
app_open canvasprobe
app_focus canvasprobe
wait 40
echo begin-refocus
app_timing
CFG
    # Reasserting the same owner every frame must not restart its clock.
    for i in {1..60}; do printf 'app_focus canvasprobe\nwait 1\n'; done >> "$home/base/timing.cfg"
    cat >> "$home/base/timing.cfg" <<'CFG'
app_timing
echo end-refocus
app_timing
which app.json
which main.lua
app_eval @canvasprobe "large=string.rep('x',4194304)"
app_eval @canvasprobe "assert(large==nil) return 'budget-recovered'"
app_eval @canvasprobe "commands.frame=function() large=string.rep('x',4194304) end"
wait 80
app_timing
app_open canvasprobe
app_focus canvasprobe
wait 40
app_timing
CFG
    if [[ "${WIRED_TIMING_TIMEOUT:-0}" == 1 ]]; then
        # Force the real timeout path after six checks, even over loopback.
        echo 'set cl_timeout -1' >> "$home/base/timing.cfg"
    else
        echo disconnect >> "$home/base/timing.cfg"
    fi
    cat >> "$home/base/timing.cfg" <<'CFG'
wait 40
app_timing
wait 40
app_timing
app_ui
app_close canvasprobe
echo end-isolation
CFG
fi
echo quit >> "$home/base/timing.cfg"
automated=1
if [[ "${WIRED_PHYSICAL_INPUT:-0}" == 1 ]]; then
    automated=0
    {
        echo 'set in_tapToClick 1'
        if [[ "${WIRED_PRESSURE_PROBE:-0}" == 1 ]]; then echo 'set in_pressureClick 1'; fi
        echo 'map arena1'
        echo waitForMap
        echo 'wait 80'
        echo 'app_open canvasprobe'
        echo 'app_focus canvasprobe'
        trace_controls
        cat <<'CFG'
wait 30
set test_appFault stall
CFG
        for i in {1..28}; do echo 'wait 1'; echo app_timing; echo app_ui; done
        echo 'set test_appFault off'
        echo 'app_eval @canvasprobe "commands.frame=baseFrame return history..string.char(32)..commands.volley()"'
        cat <<'CFG'
app_eval @canvasprobe "return 'pointer tap='..(kinds.tap or 0)..' click='..(kinds.click or 0)..' unknown='..(kinds.unknown or 0)"
CFG
        echo quit
    } > "$home/base/timing.cfg"
fi
SDL_MAC_BACKGROUND_APP="$automated" python3 tests/run-with-timeout.py --timeout "$timeout" --kill-after 4 \
    --cwd "$PWD/build" --stdout "$root/stdout" -- "$PWD/build/wired.arm64" \
    +set fs_homepath "$home" +set fs_installpath "$root/fixture.app" +set com_automated "$automated" \
    +set com_noHardReboot 1 +set com_maxfpsUnfocused 0 +set vm_game 1 +set vm_cgame 1 \
    +set sv_pure 0 +set g_autoBots 0 +set g_minPlayers 0 +set s_initsound 0 \
    +set cl_renderer "${1:-metal}" +set r_fullscreen 0 +set r_mode -1 \
    +set r_customwidth 1280 +set r_customheight 720 +set net_ip 127.0.0.1 +set net_port 0 \
    +set cl_startApp "${2:-q3now}" +set user_vm_instruction_limit 30000000 +exec timing.cfg
if [[ "${WIRED_REQUIRE_DISPLAY:-0}" == 1 && "$(uname -s)" == Darwin ]] &&
   { [[ "$automated" == 0 ]] || [[ "${WIRED_LONG_STALL:-0}" == 1 && "${WIRED_SDL_PROBE:-0}" == 1 ]]; }; then
    python3 tests/app_input_latency.py "$root/stdout"
fi
if [[ "$automated" == 0 ]]; then
    grep -E 'Timing canvasprobe|UI canvasprobe|controls |pointer tap=|Surface press|Client Shutdown' "$root/stdout"
    grep -Eq 'moves=[1-9][0-9]* clicks=[1-9][0-9]* presses=([2-9]|[1-9][0-9]+)' "$root/stdout"
    grep -Eq 'controls .*1/boost .*5/play .*1/play .*2/pause .*fired=[1-9][0-9]* damage=[1-9]' "$root/stdout"
    grep -q 'view=pause modal=pause' "$root/stdout"
    exit 0
fi
grep -E 'Timing |frame failed|WASM: .*trap|Application .* disconnected|Client Shutdown' "$root/stdout"
python3 - "$root/stdout" <<'PY'
import math, os, re, statistics, sys
from pathlib import Path
log = Path(sys.argv[1]).read_text()
if os.getenv('WIRED_APP_STRESS') != '1':
    prefix, section = log.split('begin-isolation', 1)
    section, suffix = section.split('end-isolation', 1)
    assert '[FATAL]' not in section and 'budget-recovered' in section
    setup, repeated = section.split('begin-refocus', 1)
    repeated, rest = repeated.split('end-refocus', 1)
    section = setup + rest
    clocks = [tuple(map(int, row)) for row in re.findall(
        r'Timing canvasprobe generation=(\d+) running=1 ticks=(\d+) sim=(\d+)', repeated)]
    assert len(clocks) == 2 and clocks[0][0] == clocks[1][0], clocks
    assert clocks[1][1] > clocks[0][1] and clocks[1][2] > clocks[0][2], clocks
    print('Repeated focus keeps simulation running', clocks)
    before_open, after_open = section.split('opened canvasprobe generation=', 1)
    # The host can list several archives for a path. Their search order
    # must survive opening and focusing the private app.
    for path in ('main.lua', 'app.json'):
        pattern = r'File "' + re.escape(path) + r'" found in "([^"]+)"'
        owners = re.findall(pattern, before_open)
        assert any(o.endswith('/base/pax21-client.sw3z') for o in owners), owners
        assert re.findall(pattern, after_open) == owners, path
        assert all('/apps/canvasprobe/' not in o for o in owners), owners
    assert 'wrong script owner' not in section and 'not enough memory' in section
    assert section.count('App frame failed: frame memory budget exceeded') == 1
    peers = [tuple(map(int, row)) for row in re.findall(
        r'Timing q3now generation=(\d+) server=(\d+) snapshot=(\d+) cmd=(\d+)', section)]
    offline = [tuple(map(int, row)) for row in re.findall(
        r'Timing canvasprobe generation=(\d+) running=(\d+) ticks=(\d+)', section)]
    assert len(peers) == 5 and len(set(p[0] for p in peers)) == 1, peers
    assert all(peers[2][i] > peers[1][i] > peers[0][i] for i in (1,2,3)), peers
    assert len(offline) == 4 and offline[0][0] != offline[1][0], offline
    reason = 'Server connection timed out.' if os.getenv('WIRED_TIMING_TIMEOUT') == '1' else 'Disconnected from '
    assert reason in section and peers[-1][1:] == (0,0,0), peers
    assert all(o[:2] == (offline[1][0],1) for o in offline[1:]), offline
    assert offline[3][2] > offline[2][2] > offline[1][2], offline
    assert 'UI canvasprobe theme=' in section
    print('Allocation failure and disconnect isolated', peers, offline)
    log = prefix + suffix
def samples(pattern):
    return [tuple(map(int, values)) for values in re.findall(pattern, log)]
game = samples(r'Timing q3now generation=(\d+) server=(\d+) snapshot=(\d+) cmd=(\d+)')
ship = samples(r'Timing canvasprobe generation=(\d+) running=(\d+) ticks=(\d+) sim=(\d+) overruns=(\d+)')
if len(ship) == 12: ship = ship[1:]  # Canvas Probe launched before the map
assert len(game) == 13 + (int(os.getenv('WIRED_ROTATIONS','100')) if os.getenv('WIRED_APP_STRESS')=='1' else 0) and len(ship) == 11, (game,ship)
assert len({g[0] for g in game}) == 1
assert ship[2] == ship[3] == ship[4] and not ship[2][1], ship
assert re.search(r'resume-step=0\b', log), 'first resumed step included time spent paused'
assert all(s[0] == ship[0][0] for s in ship[:8]), ship
assert ship[5][1] and 0 <= ship[5][3]-ship[4][3] <= 50*(ship[5][2]-ship[4][2])
long_stall = os.getenv('WIRED_LONG_STALL') == '1'
assert ship[6][3] - ship[5][3] >= (900 if long_stall else 250), ship
if sys.platform == 'darwin':
    if long_stall:
        assert re.search(r'controls 1/boost 3/boost 4/boost 5/play 1/play 2/pause fired=1 damage=[1-9]', log), 'expected one damaging shot during the stall'
        if os.getenv('WIRED_TAP_PROBE') and os.getenv('WIRED_SDL_PROBE'):
            assert 'pointer tap=1 click=1 unknown=0' in log, 'lost or duplicated pointer source'
        else:
            assert 'pointer tap=0 click=0 unknown=2' in log, 'untagged probe classified as a physical press'
        assert 'view=pause modal=pause' in log, 'SDL replay changed the paused surface'
        if os.getenv('WIRED_SDL_PROBE') and os.getenv('WIRED_REQUIRE_DISPLAY') == '1':
            ages = [float(v) for v in re.findall(r'Surface SDL age ([0-9.]+) ms', log)]
            print('SDL queue age ms', ages)
            assert len(ages) == 6 and max(ages) < 16.67, ages
    surfaces = samples(r'presented=(\d+) completed=(\d+)')
    surfaces = surfaces[-len(ship):]
    shown, completed = [b-a for a,b in zip(surfaces[5],surfaces[6])]
    print('During game stall: GPU completed',completed,'display receipts',shown)
    assert completed >= 9, surfaces
    if os.getenv('WIRED_REQUIRE_DISPLAY') == '1':
        assert shown >= 9, surfaces
        # Use the same Core Animation clock at both ends of the stall.
        # Include the initial handoff and the tail, even if a callback ran late.
        markers = []
        stamp = None
        for line in log.splitlines():
            if line.startswith('Surface sample '):
                stamp = float(line.split()[-1])
            if 'Timing canvasprobe generation=' in line:
                markers.append(stamp)
                stamp = None
        start, end = markers[-len(ship):][5:7]
        assert start and end and end-start >= (.99 if long_stall else .35), markers
        # Several callbacks may name the same refresh. Count it only once.
        draws = sorted({float(t): rgb for t,rgb in re.findall(r'Surface display ([0-9.]+) (\d+)', log)
                        if start <= float(t) <= end}.items())
        changes = [t for i,(t,rgb) in enumerate(draws) if not i or rgb != draws[i-1][1]]
        points = [start, *changes, end]
        gaps = [(b-a)*1000 for a,b in zip(points,points[1:])]
        print('Window ms',round((end-start)*1000,2),'changed frames',len(changes),
              'median and max gap ms',round(statistics.median(gaps),2),round(max(gaps),2))
        assert len(changes) >= (48 if long_stall else 16) and max(gaps) <= 50, gaps
assert ship[7][4] > ship[6][4], ship
for a,b in [(1,2),(3,4),(4,5),(7,8),(8,9)]:
    assert all(game[b][i] > game[a][i] for i in (1,2,3)), game
assert 'App frame failed: frame instruction limit exceeded' in log
assert ship[8][0] != ship[7][0] and ship[8][0] == ship[-1][0]
assert 'Application q3now disconnected: WASM: gamecl trap' in log
assert ship[-1][1] == 1 and 'UI canvasprobe theme=' in log
assert game[12][1:] == (0,0,0) and ship[-1][2] > ship[-2][2] > ship[-3][2]
assert 'Client Shutdown (Client quit)' in log and '[FATAL]' not in log
if os.getenv('WIRED_APP_STRESS') == '1':
    import random
    rotations = int(os.getenv('WIRED_ROTATIONS','100'))
    opened = re.findall(r'opened canvasprobe generation=(\d+)',log)
    closed = re.findall(r'closed canvasprobe generation=(\d+)',log)
    assert len(opened) == len(set(opened)) == 2 + 10*rotations and opened == closed
    assert log.count('FIRST GAMEPLAY FRAME mapname=maps/arena') == 1 + rotations
    assert log.count('App frame failed') == 1
    # Match each focus transition to its live generation. Equal totals alone
    # also accept overlapping lifetimes or a focus command sent after close.
    rng = random.Random(28312)
    runs = re.split(r'executing rotation(\d+)\.cfg\b', log)
    assert len(runs) == 1 + rotations*2
    for i in range(rotations):
        number, section = runs[1+2*i:3+2*i]
        assert int(number) == i
        events = re.findall(r'(?:opened|closed) canvasprobe generation=\d+|UI focus \w+', section)
        expected = []
        for generation in opened[2+10*i:12+10*i]:
            owner = rng.choice(['canvasprobe','q3now','shell'])
            expected.extend([f'opened canvasprobe generation={generation}', f'UI focus {owner}',
                             f'closed canvasprobe generation={generation}'])
        assert events == expected, (i, events, expected)
    print('Verified', rotations, 'rotations and', rotations*10, 'ordered focus and retirement cycles')
    if sys.platform == 'darwin' and rotations >= 40:
        memory = samples(r'App memory rss=(\d+) footprint=(\d+) heap=(\d+) allocated=(\d+) blocks=(\d+)')
        assert len(memory) >= rotations
        # Compare like maps after warmup. Ignore transient navigation and
        # GPU allocations by comparing medians over ten visits per map.
        for offset, name in enumerate(('arena1','arena17')):
            visits = memory[-rotations:][offset::2]
            delta = [statistics.median(col[-10:])-statistics.median(col[5:15])
                     for col in zip(*visits)]
            print(name,'median change MiB (RSS, footprint, live heap, reserved)',
                  [round(x/2**20,2) for x in delta[:4]], 'blocks',delta[4])
            assert delta[2] < 32*2**20 and delta[4] < 2000, (name, delta)

frames = samples(r'frame=(\d+) limiter_ns=\d+ .*?end_ns=(\d+)')
for name,run in [('initial',frames[:100]), ('slow Lua',frames[-96:])]:
    ms = [(b[1]-a[1])/1e6 for a,b in zip(run,run[1:]) if b[0]==a[0]+1]
    assert len(ms) >= 90
    print(name, 'samples', len(ms), 'mean ms', round(statistics.mean(ms),3),
          'p99 ms', round(sorted(ms)[math.ceil(.99*len(ms))-1],3))
PY
