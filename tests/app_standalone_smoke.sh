#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# macOS arm64, after make standalone-canvasprobe.
set -eu
root="$(mktemp -d "$PWD/build/system-test.XXXXXX")"
echo "$root"
install="$root/standalone"
cp -R build/standalone "$install"
home="$root/home"
apps="$install/Contents/Resources/apps"
mkdir -p "$home/system" "$home/apps/canvasprobe" "$home/apps/probe" "$apps/probe" "$root/src"
test ! -e "$install/Contents/Resources/base"
test ! -e "$apps/q3now"
# The shell and both private archives contain main.lua. Only the requested
# archive may define commands, and writes must stay under its own profile.
echo 'error("global main.lua")' > "$home/system/main.lua"
printf '%s' 'v2 12 1234 0 0 0 0 5 0 0 0 0 0 0 0' > "$home/apps/canvasprobe/save.txt"
cp "$home/apps/canvasprobe/save.txt" "$root/original"
printf 'private' > "$home/apps/probe/save.txt"
test ! -e "$apps/canvasprobe/app.json"
sed s/canvasprobe/probe/g apps/canvasprobe/app.json > "$apps/probe/app.json"
cat > "$root/src/main.lua" <<'LUA'
local profile
function commands.load(save) profile = save end
function commands.identify() return "probe-" .. profile end
function commands.frame() return profile .. "-updated" end
exports = {
    echo = function(x) return x end,
    private = function() return wired == nil and game == nil and os == nil and io == nil end,
    bad = function() return commands end,
    spin = function() while true do end end,
    connect = function(x) return x end,
}
LUA
sw3z=tools/sw3z-archiver/cmd/sw3z/sw3z
"$sw3z" a "$apps/probe/pax01.sw3z" "$root/src"
"$sw3z" manifest create --id probe.content.client --owner probe --version 1 \
    --role client --os any --arch any --abi wired-content-v1 --provides probe.client \
    --file "pax01.sw3z=$apps/probe/pax01.sw3z" --out "$apps/probe/pax01.sw3z.manifest.json"
cat > "$home/system/check.cfg" <<'CFG'
path
app_list
app_eval "commands.identify=function() return 'first-canvas' end"
app_call identify
wait 24
screenshot canvas png silent
wait 8
app_close 1
app_open q3now
app_list
wait 12
screenshot shell png silent
wait 8
wui_test_console ""
wait 2
wui_test_console "app_open('pro" tab
app_open probe
lua_eval "pid,p=next(wired.instances); assert(p.appId=='probe' and p.private() and not p.identify and not next(wired.instances,pid))"
lua_eval "assert(p.echo(3.25)==3.25 and p.echo(false)==false and p.echo(nil)==nil and p.echo('a;b')=='a;b')"
lua_eval "assert(not pcall(p.bad) and not pcall(p.echo,function() end) and p.connect('localhost')=='localhost')"
lua_eval "local ok,err=pcall(p.spin); assert(not ok and err:find('budget') and p.echo(42)==42); print('APP_'..'BUDGET')"
app_call identify
wait 3
app_close probe
lua_eval "assert(not wired.instances[pid] and not pcall(p.echo,1))"
app_open canvasprobe
lua_eval "local id,v=next(wired.instances); assert(v.appId=='canvasprobe' and v.status()=='home' and status()=='home' and id~=pid); print('APP_'..'STANDALONE')"
app_eval "assert(commands.identify==nil) return 'clean-reopen'"
wait 10
app_list
quit
CFG
renderer="${1:-metal}"
launch() {
    SDL_MAC_BACKGROUND_APP=1 python3 tests/run-with-timeout.py --timeout 28 --kill-after 4 \
    --cwd "$install" --stdout "$root/$1" -- "$install/Contents/MacOS/wired.arm64" \
    +set fs_homepath "$home" +set fs_installpath "$install" +set com_automated 1 \
    +set com_noHardReboot 1 +set com_maxfpsUnfocused 0 +set s_initsound 0 +set s_volume 0 \
    +set cl_renderer "$renderer" +set r_fullscreen 0 +set r_mode -1 \
    +set r_customwidth 1280 +set r_customheight 720 +set net_ip 127.0.0.1 +set net_port 0 \
    +set log_file_severity DEBUG "${@:2}"
}

# The system package must also boot before any app is installed.
mv "$apps" "$root/parked"
launch shell-log +set con_scale 0.5 +set con_lineheight 1 +app_list +app_ui +wait 18 +screenshot empty png silent +wait 6 \
    +set con_anim 0 +wui_test_console "app_list" +wait 12 +screenshot prompt png silent +wait 6 +quit
grep -F 'Console field: app_list' "$root/shell-log"
# A populated console buffer alone does not prove the prompt was drawn.
python3 -B - "$home/system/screenshots/prompt.png" "$root/shell-log" <<'PY'
from tools.hud_crop import read_png
from pathlib import Path
import re, sys
height = int(re.search(r'Console field: app_list height=(\d+)', Path(sys.argv[2]).read_text())[1])
w,h,ch,pixels = read_png(sys.argv[1])
# The input baseline occupies the third row from the bottom. Skip the bracket.
assert height > 0
lit = sum(pixels[(y*w+x)*ch] > 130 for y in range(h-3*height, h-2*height)
          for x in range(2*height, 5*height))
assert lit > height, f'Console input missing ({lit} lit pixels)'
PY
grep -F 'UI shell theme=system view=wired_shell modal=none hud=0' "$root/shell-log"
grep -F 'Running instances: 0' "$root/shell-log"
test -s "$home/system/screenshots/empty.png"
if grep -E 'FATAL|opened |startup rejected' "$root/shell-log"; then exit 1; fi
mv "$root/parked" "$apps"
launch stdout +set cl_startApp canvasprobe +exec check.cfg
grep -F "Console field: app_open('probe height=" "$root/stdout"
grep -F APP_BUDGET "$root/stdout"
grep -F APP_STANDALONE "$root/stdout"
if grep -E 'Lua error:|localhost resolved to' "$root/stdout"; then exit 1; fi
test ! -e "$home/base"
if grep -F "$home/base/" "$root/stdout"; then exit 1; fi
cmp "$root/original" "$home/apps/canvasprobe/save.txt"
test "$(cat "$home/apps/probe/save.txt")" = private-updated
grep -F 'app[0] first-canvas' "$root/stdout"
grep -F 'app[0] probe-private' "$root/stdout"
grep -F 'app[0] clean-reopen' "$root/stdout"
grep -E 'MSDF: [1-9][0-9]* fonts loaded' "$root/stdout"
test -s "$home/system/screenshots/canvas.png"
test -s "$home/system/screenshots/shell.png"
grep -F 'app_open rejected: q3now' "$root/stdout"
grep -F 'Running instances: 0' "$root/stdout"
test "$(grep -c 'canvasprobe  (lua-canvas-v1)  1 instance' "$root/stdout")" = 2
if grep -E 'App frame failed|FATAL|opened q3now' "$root/stdout"; then exit 1; fi
grep -F 'Client Shutdown (Client quit)' "$root/stdout"

# Reuse the packaged standalone client. Queue native calls from the REPL
# before the next cfg so the test observes the same ordering as a player.
cat > "$home/system/pair.cfg" <<'CFG'
wait 12
lua_eval "app_open('canvasprobe'); exec('side-by-side.cfg')"
CFG
cat > "$home/system/side-by-side.cfg" <<'CFG'
wait 25
app_list
app_timing
lua_eval "a=wired.instances[1]; b=wired.instances[2]; assert(a~=b and a.appId=='canvasprobe' and b.appId==a.appId and status==b.status)"
lua_eval "assert(b.theme('moon')=='moon' and a.theme()=='sunset')"
app_close canvasprobe
wait 8
wui_test_surface 320 385
wui_pointer_click
wait 12
lua_eval "assert(status==a.status and a.status()=='boost' and b.status()=='home')"
wui_test_keydown 13
wait 12
lua_eval "assert(a.status()=='play' and b.status()=='home')"
wui_test_surface 960 385
wui_pointer_click
wait 12
wui_test_keydown 13
wait 12
lua_eval "assert(status==b.status and a.status()=='play' and b.status()=='play')"
screenshot pair png silent
wait 10
wui_test_keydown 27
wait 10
lua_eval "assert(b.status()=='pause' and a.status()=='play')"
app_timing
wui_test_console ""
wait 3
wui_test_console "app_focus(1" tab
wui_test_console "app_close(2" tab
wui_test_console "app_focus(1); exec('pair-focus.cfg')" submit
CFG
cat > "$home/system/pair-focus.cfg" <<'CFG'
lua_eval "assert(status==a.status and pause()=='pause' and b.status()=='pause')"
lua_eval "app_focus(2); exec('pair-close.cfg')"
CFG
cat > "$home/system/pair-close.cfg" <<'CFG'
lua_eval "assert(status==b.status and back()=='play' and a.status()=='pause')"
app_eval @1 "commands.frame=function() return 'left-save' end"
app_eval @2 "commands.frame=function() return 'right-save' end"
wait 20
lua_eval "app_close(1); exec('pair-survivor.cfg')"
CFG
cat > "$home/system/pair-survivor.cfg" <<'CFG'
wait 12
lua_eval "assert(not wired.instances[1] and not pcall(a.status) and status==b.status and theme()=='moon')"
app_open canvasprobe
wait 20
lua_eval "assert(wired.instances[3] and not pcall(a.status) and b.theme()=='moon')"
wui_test_surface 320 385
wui_test_surface 960 385
app_eval @3 "commands.frame=function() error('isolated failure') end"
wait 25
exec pair-final.cfg
CFG
cat > "$home/system/pair-final.cfg" <<'CFG'
wait 10
lua_eval "assert(status==b.status and not wired.instances[3]); app_close(2); exec('pair-empty.cfg')"
CFG
cat > "$home/system/pair-empty.cfg" <<'CFG'
app_list
lua_eval "assert(not next(wired.instances) and not pcall(b.status)); print('PAIR_'..'OK')"
quit
CFG
launch pair-log +set cl_startApp canvasprobe +exec pair.cfg
test "$(cat "$home/apps/canvasprobe/save.txt")" = left-save
test "$(cat "$home/apps/canvasprobe/save2.txt")" = right-save
test -s "$home/system/screenshots/pair.png"
python3 -B - "$root/pair-log" "$home/system/screenshots/pair.png" <<'PY'
import re, sys
from pathlib import Path
log = Path(sys.argv[1]).read_text()
assert not re.findall(r'Lua error: .*|FATAL.*', log), log[-3000:]
assert log.count('App frame failed:')==1 and 'isolated failure' in log
assert 'Running instances: 0' in log
from tools.hud_crop import read_png
w,h,ch,pixels = read_png(sys.argv[2])
def sky(left):
    return [pixels[(y*w+x)*ch] for y in range(h*33//100,h*36//100,4)
            for x in range(left+w//30,left+w//4,4)]
day, night = sky(0), sky(w//2)
assert sum(day) > 2*sum(night) > 0, 'Expected two painted panels with distinct palettes'
assert 'PAIR_OK' in log and 'canvasprobe  (lua-canvas-v1)  2 instances' in log
assert 'Console field: app_focus(1 height=' in log and 'Console field: app_close(2 height=' in log
hits = re.findall(r'Surface hit \d+,385 slot=(\d+) count=2', log)
assert len(hits)==4 and hits[0]!=hits[1] and hits[:2]==hits[2:][::-1], hits
for ident in (1,2):
    ticks = re.findall(rf'Timing canvasprobe generation={ident} running=1 ticks=(\d+)',log)
    assert len(ticks)==2 and int(ticks[1])>int(ticks[0]), ticks
print("Side-by-side Canvas Probe input, simulation, identity, saves and teardown passed")
PY
