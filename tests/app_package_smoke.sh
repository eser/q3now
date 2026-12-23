#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# macOS arm64, from the source root after make check-app-packages.
set -eu
root="$(mktemp -d "$PWD/build/app-package.XXXXXX")"
echo "$root"
home="$root/home"
content="${WIRED_CONTENT_ROOT:-$HOME/wired/q3now-preview}/base"
resources="$root/fixture.app/Contents/Resources"
mkdir -p "$home/base/apps/absent" "$resources/apps" "$resources/base"
bin="$root/fixture.app/Contents/MacOS"
if [[ "${1:-}" == fallback ]]; then
    mkdir -p "$bin"
    ln -s "$PWD/build/wired_metal_arm64.dylib" "$bin/"
else
    ln -s "$PWD/build" "$bin"
fi
ln -s "$content/pax01.sw3z" "$PWD"/apps/q3now/build/q3now/*.sw3z "$home/base/"
ln -s "$content/materials" "$home/base/materials"
cp -R apps/canvasprobe/build/canvasprobe "$resources/apps/"
# A working copy at the old global path must never satisfy an absent app.
cp apps/canvasprobe/content/main.lua "$home/base/apps/absent/main.lua"
# Valid receipt and Lua source, failing initialization before publication.
broken="$resources/apps/broken"
sw3z=tools/sw3z-archiver/cmd/sw3z/sw3z
mkdir -p "$broken" "$root/src"
sed s/canvasprobe/broken/g apps/canvasprobe/build/canvasprobe/app.json > "$broken/app.json"
echo 'commands = { load = function() error("fixture failure") end, frame = function() end }' > "$root/src/main.lua"
"$sw3z" a "$broken/pax01.sw3z" "$root/src"
"$sw3z" manifest create --id broken.content.client --owner broken --version 1 \
    --role client --os any --arch any --abi wired-content-v1 --provides broken.client \
    --file "pax01.sw3z=$broken/pax01.sw3z" --out "$broken/pax01.sw3z.manifest.json"
# Use the loose descriptor fixture so its embedded ID cannot mask a bad digest.
cp -R "$broken" "$resources/apps/damaged"
python3 - "$resources/apps/damaged" <<'PY'
import json, pathlib, sys
for path in pathlib.Path(sys.argv[1]).glob('*.json'):
    data = json.loads(path.read_text().replace('broken', 'damaged'))
    if 'files' in data:
        data['files'][0]['sha256'] = '0' * 64
    path.write_text(json.dumps(data))
PY
renderer="${1:-metal}"
requested="$renderer"
if [[ "$renderer" == fallback ]]; then renderer=vulkan; fi
start="${2:-q3now}"
set -- +set cl_startApp "$start"
case "$start" in
    shell) first=canvasprobe; game=0; canvas=1
        set -- +wait 18 +app_list +app_ui +wui_test_keydown 13 ;;
    q3now) first=canvasprobe; game=0; canvas=1 ;;
    canvasprobe) first=q3now; game=1; canvas=0 ;;
    *) exit 2 ;;
esac
# In the shell case, overlay a different console path. The original
# script still exists in pax21, so a hardcoded loader cannot pass.
if [[ "$start" == shell ]]; then
    mkdir -p "$root/overlay/hooks"
    sed 's|scripts/console.lua|hooks/exports.lua|' apps/q3now/build/q3now/app.json > "$root/overlay/app.json"
    cp apps/q3now/content/scripts/console.lua "$root/overlay/hooks/exports.lua"
    echo 'function exports.manifestProbe() return true end' >> "$root/overlay/hooks/exports.lua"
    "$sw3z" a "$home/base/pax99.sw3z" "$root/overlay"
fi
cat > "$home/base/check-app.cfg" <<CFG
app_list
app_open $first
app_focus 1
lua_eval "assert(status==wired.instances[1].status)"
lua_eval "if '$start'=='shell' then assert(wired.instances[1].manifestProbe()); print('MANIFEST_'..'PROBE') end"
lua_eval "function findId(app) for id,v in pairs(wired.instances) do if v.appId==app then return id end end end"
lua_eval "sid=findId('canvasprobe'); qid=findId('q3now'); assert(sid~=qid and type(sid)=='number' and type(qid)=='number')"
app_focus canvasprobe
wui_test_console ""
wait 2
wui_test_console "sai" tab
wui_test_console "them" tab
wui_test_console "wired.instances[1" tab
wui_test_console "wired.instances[1].statu" tab
lua_eval "assert(status()== 'home' and theme==wired.instances[sid].theme and pause==wired.instances[sid].pause)"
lua_eval "status=function() return 'global' end; assert(status()=='global'); status=nil; assert(status()=='home')"
app_focus q3now
wui_test_console ""
wait 2
wui_test_console "sai" tab
lua_eval "assert(status()== 'disconnected' and server==wired.instances[qid].server and not sail)"
app_focus canvasprobe
app_eval @q3now "preferences.color=11 commands.identify=function() return 'game-'..preferences.color end"
app_eval @canvasprobe "assert(preferences.color==nil and commands.identify==nil) preferences.color=22 commands.identify=function() return 'canvas-'..preferences.color end"
app_call @q3now identify
app_call @canvasprobe identify
app_call @missing identify
lua_eval "sb=wired.instances[sid]; q3=wired.instances[qid]; assert(sb and q3 and q3.status()=='disconnected')"
lua_eval "assert(not sb.frame and not sb.load and not sb.identify and not sb.connect and not q3.pause and not q3.identify)"
lua_eval "assert(not pcall(q3.connect,'localhost;quit') and not pcall(sb.theme,{}) and not pcall(sb.theme,'bad'))"
lua_eval "assert(not pcall(sb.theme,0/0) and not pcall(sb.theme,string.rep('x',1024)) and sb.status()=='home')"
map arena1
waitForMap
wait 15
app_list
screenshot skull png silent
wait 8
wui_test_surface 320 360
wui_pointer_click
wait 3
app_ui
screenshot left png silent
wait 5
wui_test_surface 960 80
wui_pointer_click
wait 3
app_ui
wui_test_surface 960 385
wui_pointer_click
wait 3
app_ui
app_call navigate back
lua_eval "assert(q3.status()=='playing' and sb.theme('moon')=='moon')"
lua_eval "assert(play()=='boost' and sail()=='play' and pause()=='pause')"
lua_eval "assert(sb.status()=='pause' and q3.status()=='playing'); print('APPS_'..'ISOLATED')"
app_ui
app_focus q3now
lua_eval "assert(connect==q3.connect and connect~=wired.cmd.connect); shortConnect=connect"
set ui_palette_accent violet
wait 8
app_ui
wui_push ingame
wui_push preferences
wui_popup popup_message
wait 6
app_ui
app_focus shell
lua_eval "assert(connect~=q3.connect and not sail and status~=sb.status and status~=q3.status)"
wui_popup dismiss
wui_menu_nav back
wait 6
app_ui
screenshot shell png silent
wait 6
app_focus canvasprobe
wui_popup dismiss
wui_push main
wait 6
app_ui
screenshot voyage png silent
wait 6
app_call navigate back
app_ui
app_focus q3now
wait 6
app_ui
screenshot restored png silent
wait 6
wui_popup dismiss
wui_menu_nav back
app_ui
wui_menu_nav back
wait 6
app_focus canvasprobe
lua_eval "assert(connect~=q3.connect)"
app_close canvasprobe
lua_eval "assert(not wired.instances[sid] and not pcall(sb.status) and q3.status()=='playing')"
app_call @canvasprobe identify
app_call @q3now identify
app_list
app_open absent
app_open damaged
app_open broken
app_list
wait 10
wui_test_surface 640 360
screenshot back png silent
wait 8
spawn_view_client
wait 80
focus_view_client $canvas
app_suspend $canvas
app_resume $canvas
close_view_client $canvas
wait 10
app_open canvasprobe
app_eval @canvasprobe "assert(preferences.color==nil and commands.identify==nil) return 'fresh-canvas'"
app_list
lua_eval "sid2=findId('canvasprobe'); assert(sid2~=sid and not wired.instances[sid] and not pcall(sb.theme,'moon') and wired.instances[sid2].theme()=='sunset')"
lua_eval "assert(q3.connect('localhost')=='queued')"
app_close q3now
lua_eval "assert(not wired.instances[qid] and not pcall(q3.status) and wired.instances[sid2].status()=='home')"
wait 10
app_list
wui_test_surface 640 360
screenshot survivor png silent
wait 8
app_open q3now
lua_eval "qid2=findId('q3now'); assert(qid2~=qid and not wired.instances[qid])"
lua_eval "assert(not pcall(shortConnect,'localhost') and not pcall(q3.connect,'localhost') and wired.instances[qid2].status()=='disconnected'); print('APPS_'..'REOPEN')"
map arena17
waitForMap
wait 25
app_list
wui_test_console "wired.instances[1].statu" tab
app_close canvasprobe
wait 10
app_focus q3now
wui_test_console "assert(connect==wired.instances[qid2].connect and connect('localhost')=='queued')" submit
wait 2
lua_eval "assert(wired.instances[qid2].server()=='localhost')"
app_close q3now
app_list
quit
CFG
SDL_MAC_BACKGROUND_APP=1 python3 tests/run-with-timeout.py --timeout 60 --kill-after 4 \
    --cwd "$PWD/build" --stdout "$root/stdout" -- "$PWD/build/wired.arm64" \
    +set fs_homepath "$home" +set fs_installpath "$root/fixture.app" +set com_automated 1 +set test_cgameMemory 1 \
    +set com_noHardReboot 1 +set com_maxfpsUnfocused 0 +set vm_game 1 +set vm_cgame 1 \
    +set sv_pure 0 +set g_autoBots 0 +set g_minPlayers 0 +set s_initsound 0 +set s_volume 0 \
    +set cl_renderer "$renderer" +set r_fullscreen 0 +set r_mode -1 \
    +set r_customwidth 1280 +set r_customheight 720 +set net_ip 127.0.0.1 +set net_port 0 \
    "$@" +set log_file_severity DEBUG +exec check-app.cfg
if [[ "$requested" == fallback ]]; then
    grep -F "Renderer 'vulkan' unavailable, trying 'metal'" "$root/stdout"
fi
grep -F 'Missing or invalid canvas package: absent' "$root/stdout"
grep -F 'Missing or invalid canvas package: damaged' "$root/stdout"
grep -F 'Cannot start broken:' "$root/stdout"
python3 - "$root/stdout" "$game" "$canvas" "$start" <<'PY'
from pathlib import Path
import re, sys
log = Path(sys.argv[1]).read_text()
game, canvas, start = sys.argv[2:]
assert "Lua error:" not in log, re.findall(r"Lua error: .*", log)
assert log.count("localhost resolved to") == 1
assert "APPS_ISOLATED" in log and "APPS_REOPEN" in log
assert "Console hint: sail(...)  [focused instance]" in log
for name in ("sail ", "theme ", "sai", "wired.instances[1]", "wired.instances[1].status ", "wired.instances[1].statu"):
    assert f"Console field: {name} height=" in log, name
if start == 'shell':
    assert 'MANIFEST_PROBE' in log
    boot, opened, _ = log.partition('app[0] opened q3now')
    assert opened and 'Running instances: 0' in boot
    assert 'UI shell theme=system view=wired_shell modal=none hud=0' in boot
    assert 'Application startup rejected' not in boot
assert f'Surface hit 320,360 slot={game} count=2' in log
assert f'Surface hit 960,80 slot={canvas} count=2' in log
assert f'Surface hit 960,385 slot={canvas} count=2' in log
assert f'Surface hit 640,360 slot={game} count=1' in log
assert f'Surface hit 640,360 slot={canvas} count=1' in log
assert re.findall(r'UI (q3now|canvasprobe) theme=\S+ view=(\w+)',log)[:3] == [
    ('q3now','none'), ('canvasprobe','home'), ('canvasprobe','boost')]
assert log.count(f'app[{game}] game-11') == 2
assert log.count(f'app[{canvas}] canvas-22') == 1
assert log.count(f'app[{canvas}] fresh-canvas') == 1
assert log.count('UI canvasprobe theme=moon view=pause modal=pause hud=1') == 2
assert 'UI canvasprobe theme=moon view=play modal=none hud=1' in log
assert 'UI shell theme=system view=wired_shell modal=none hud=0' in log
assert log.count('UI q3now theme=violet view=preferences modal=popup_message hud=1 depth=2') == 2
assert 'UI q3now theme=violet view=ingame modal=none hud=1 depth=1' in log
events = re.findall(r'app\[(\d+)\] (opened|closed) (\w+) generation=(\d+)', log)
assert events and events[0][0]=='0'
assert all(name in ('q3now','canvasprobe') for _,_,name,_ in events)
q,q2 = [g for i,e,name,g in events if i==game and e=='opened' and name=='q3now']
a,b = [g for i,e,name,g in events if i==canvas and e=='opened' and name=='canvasprobe']
assert len({q,q2,a,b})==4
assert events[-2:]==[(canvas,'closed','canvasprobe',b),(game,'closed','q3now',q2)]
# Each row is grouped under its own definition, including installed but idle apps.
rows = re.findall(r'(q3now|canvasprobe)  \([^)]+\)  1 instance\n[^\n]*? (\d+)  (?:running|focused)  wired\.instances\[(\d+)\]', log)
assert all(i==key for _,i,key in rows)
assert rows.count(('q3now',q,q)) == (4 if start=='canvasprobe' else 5), rows
assert ('q3now',q2,q2) in rows and ('canvasprobe',b,b) in rows
after_close = log.split(f'app[{game}] closed q3now generation={q}\n')[1].split('Running instances: 1')[0]
assert 'q3now  (game-v1)  0 instances' in after_close and f'wired.instances[{b}]' in after_close
assert 'canvasprobe  (lua-canvas-v1)  0 instances' in log
assert 'damaged  (lua-canvas-v1)' not in log
for arena in ('arena1', 'arena17'):
    assert f'FIRST GAMEPLAY FRAME mapname=maps/{arena}.bsp' in log
assert 'Running instances: 0' in log
assert f'cgame level slot={game} ' in log
assert f'cgame level slot={canvas} ' in log
assert f'Input focus slot={canvas}' in log and f'Input focus slot={game}' in log
PY
if grep -E 'App frame failed|FATAL|requires an eligible secondary view slot' "$root/stdout"; then exit 1; fi
for picture in shell voyage restored skull; do
    test -s "$home/base/screenshots/$picture.png"
done
test -s "$home/base/screenshots/back.png"
test -s "$home/base/screenshots/survivor.png"
grep -F 'Client Shutdown (Client quit)' "$root/stdout"
