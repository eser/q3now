#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# macOS arm64, from the source root after make check-app-packages.
set -eu
root="$(mktemp -d "$PWD/build/console.XXXXXX")"
echo "$root"
home="$root/home"
content="${WIRED_CONTENT_ROOT:-$HOME/wired/q3now-preview}/base"
mkdir -p "$home/base" "$root/fixture.app/Contents/Resources/base"
ln -s "$PWD/build" "$root/fixture.app/Contents/MacOS"
ln -s "$content/pax01.sw3z" "$content/materials" "$PWD"/apps/q3now/build/q3now/*.sw3z "$home/base/"
printf "do\r\n\tlocal x = 40 -- keep newline\r\n\tprint('PASTE_'..(x+2))\r\nend" > "$home/base/console-paste.txt"
cat > "$home/base/probe.lua" <<'LUA'
local stage = probe_stage
if stage == 4 then return end
wired.register('probeShip', function(x) return stage, x end,
    {help='Select ship '..stage, choices={stage == 1 and 'frigate' or 'sloop'}})
if stage == 1 then
    wired.register('probeGone', function() return true end)
elseif stage == 2 then
    wired.register('probePartial', function() end)
    error('rollback probe')
end
LUA
cat > "$home/base/repl.cfg" <<'CFG'
set con_anim 0
wait 15
wui_test_console ""
wait 2
wui_test_console "wired.register('probeLocal',function(x) print('ARG_'..x); return x end)" submit
wui_test_console "assert(probeLocal(42)==42); savedLocal=probeLocal" submit
wui_test_console "assert(not pcall(wired.register,'probeLOCAL',print) and not pcall(wired.register,'echo',print))" submit
wui_test_console "assert(not pcall(wired.register,'s_volume',print) and not pcall(wired.register,'print',print))" submit
wui_test_console "\probeLocal legacy" submit
wui_test_console "probe_stage=1" submit
lua_exec probe.lua
help probeShip
searchhelp "Select ship"
wui_test_console "savedShip=probeShip; assert(probeGone() and not pcall(wired.unregister,'probeShip'))" submit
wui_test_console "probeGon" tab
wui_test_console "wired.cmd.probeShi" tab
wui_test_console "probeShip('fr" tab
wui_test_console "probeShip"
wui_test_console "probe_stage=2" submit
lua_exec probe.lua
wui_test_console "assert(savedShip()==1 and not probePartial and probeGone()); probe_stage=3" submit
lua_exec probe.lua
wui_test_console "local n,x=wired.cmd.probeShip({42}); assert(n==3 and x[1]==42 and not probeGone and not pcall(savedShip))" submit
wui_test_console "probeGon" tab
wui_test_console "probeShip('fr" tab
wui_test_console "wired.cmd.probeShip('sl" tab
wui_test_console "\probeShip sl" tab
wui_test_console "probeShip"
wui_test_console "wired.unloadCommands('probe.lua'); assert(not probeShip)" submit
wui_test_console "wired.cmd.probeShi" tab
lua_exec probe.lua
wui_test_console "assert(probeShip()==3); probe_stage=4" submit
lua_exec probe.lua
wui_test_console "assert(not probeShip); print('LIFECYCLE_'..'OK')" submit
wui_test_console "wired.register('probeCvar',print); oldCvarCommand=probeCvar" submit
set probeCvar 7
wui_test_console "assert(probeCvar==7 and not pcall(oldCvarCommand))" submit
wui_test_console "wired.register('probeShutdown',function() error('callback error') end)" submit
wui_test_console "assert(not pcall(probeShutdown))" submit
probeShutdown
wui_test_console "app_lis" tab
wui_test_console "math.sqr" tab
wui_test_console "s_volum" tab
wui_test_console "wired.cmd.app_lis" tab
wui_test_console "wired.cvar.s_volum" tab
wui_test_console "\app_lis" tab
wui_test_console "app_" tab
wui_test_console "app_list()" submit
wui_test_console "app_focus('q3" tab
wui_test_console "wired.cmd.set('s_volum" tab
wui_test_console "\map arena1"
wui_test_console "\set s_volume"
wui_test_console "\s_volume 0.5"
wui_test_console "wired.cvar.s_volume"
wui_test_console "r_mode = 4" submit
wui_test_console "r_mode"
wui_test_console "r_mode = -1" submit
wui_test_console "function twice(x)" submit
wui_test_console "  return x * 2" line
wait 4
screenshot repl png silent
wait 4
wui_test_console "end" line
wui_test_console "draft"
wui_test_console "" prev
wui_test_console "" next
wui_test_console "print('BLOCK_'..twice(21))" submit
wui_test_console "40 +" submit
wui_test_console "2" line
wui_test_console ""
wui_test_console "" paste
echo before_paste_submit
wui_test_console "" line
wui_test_console "" prev
wui_test_console "quit" submit
wui_test_console "map arena1" submit
wui_test_console "s_volume 0.7" submit
wui_test_console "echo BAD_SHORTHAND" submit
wui_test_console "cmd('echo raw_ok')" submit
wui_test_console "echo('lua spaced arg', 123)" submit
wui_test_console "\set console_test_token from_set" submit
wui_test_console "\echo legacy_ok" submit
wui_test_console "wired.cmd.echo('literal; echo BAD_SPLIT')" submit
wui_test_console "echo('bad'..string.char(34)..';echo BAD_QUOTE')" submit
wui_test_console "echo('bad'..string.char(10)..'echo BAD_NEWLINE')" submit
wui_test_console "echo('bad'..string.char(0)..'echo BAD_NUL')" submit
wui_test_console "echo(string.rep('x',1050))" submit
wui_test_console "n=0; function failonce() n=n+1; error('single failure') end" submit
wui_test_console "failonce()" submit
wui_test_console "assert(n==1); print('ONCE_OK'..n)" submit
wui_test_console "s_volume = 0.25" submit
wui_test_console "s_volume" submit
wui_test_console "assert(s_volume==0.25); s_volume=s_volume/2" submit
wui_test_console "assert(wired.cvar.s_volume==0.125); wired.cvar.s_volume=0" submit
wui_test_console "cl_startApp='bad'" submit
wui_test_console "assert(cl_startApp=='q3now'); print('CVAR_'..'OK')" submit
wui_test_console "con_notifytime = -1" submit
wui_test_console "=con_notifytime - 1" submit
wui_test_console "echo=function(x) print('shadow_'..x) end" submit
wui_test_console "echo('ok')" submit
wui_test_console "wired.cmd.echo('native_ok')" submit
wui_test_console "map('arena1')" submit
wui_test_console "\waitForMap" submit
wui_test_console "\wait 25" submit
wui_test_console "\exec chat.cfg" submit
CFG
cat > "$home/base/chat.cfg" <<'CFG'
wui_test_console "wired.unregister('probeLocal'); assert(not pcall(savedLocal) and probeLocal==nil)" submit
wui_test_console "assert(type(say)=='function'); cached_say=say" submit
wui_test_console "assert(console_test_token=='from_set')" submit
wui_test_console "\say chat_shorthand" submit
wui_test_console "say('chat_lua; echo BAD_CHAT')" submit
wui_test_console "say('raw_chat; echo BAD_RAW')" submit
wui_test_console "say('-1')" submit
wui_test_console "not_a_registered_cmd test_typo" submit
wui_test_console "\wait 30" submit
wui_test_console "\disconnect" submit
wui_test_console "\wait 15" submit
wui_test_console "\exec teardown.cfg" submit
CFG
cat > "$home/base/teardown.cfg" <<'CFG'
wui_test_console "assert(not pcall(cached_say,'stale')); print('REMOVED_'..'OK')" submit
wui_test_console "do" submit
wui_test_console "  print('HISTORY_'..'OK')" line
wui_test_console "end" line
wui_test_console "quit()" submit
CFG
SDL_MAC_BACKGROUND_APP=1 python3 tests/run-with-timeout.py --timeout 35 --kill-after 4 \
    --cwd "$PWD/build" --stdout "$root/stdout" -- "$PWD/build/wired.arm64" \
    +set fs_homepath "$home" +set fs_installpath "$root/fixture.app" +set com_automated 1 \
    +set com_noHardReboot 1 +set com_maxfpsUnfocused 0 +set vm_game 1 +set vm_cgame 1 \
    +set sv_pure 0 +set sv_floodProtect 0 +set g_autoBots 0 +set g_minPlayers 0 +set s_initsound 0 +set s_volume 0 \
    +set cl_renderer "${1:-metal}" +set r_fullscreen 0 +set r_mode -1 \
    +set r_customwidth 1280 +set r_customheight 720 +set net_ip 127.0.0.1 +set net_port 0 \
    +set cl_startApp q3now +set log_file_severity DEBUG +exec repl.cfg
python3 - "$root/stdout" <<'PY'
import re
import sys
from pathlib import Path

log = Path(sys.argv[1]).read_text()
lines = [line.split("[INFO ] ", 1)[1] for line in log.splitlines() if "[INFO ] " in line]
assert "ARG_legacy" in lines and "ARG_42" in lines and "LIFECYCLE_OK" in lines
assert "rollback probe" in log
assert "  Select ship 1" in lines
assert re.search(r"Lua command error: .*callback error", log)
for token in ("probeGone ", "probeGon", "wired.cmd.probeShip ", "wired.cmd.probeShi",
              "probeShip('frigate", "probeShip('fr", "wired.cmd.probeShip('sloop", r"\probeShip sloop "):
    assert f"Console field: {token} height=" in log, token
for stage in (1, 3):
    assert re.search(rf"Console hint: .*probeShip\(.*Select ship {stage}", log)
for token in ("app_list", "math.sqrt", "s_volume", "wired.cmd.app_list",
              "wired.cvar.s_volume", r"\app_list"):
    assert any(line.startswith(f"Console field: {token}  height=") for line in lines), token
for message in ("    app_list", "Running instances: 1", "BLOCK_42", "PASTE_42", "42", "legacy_ok",
                "raw_ok", "lua spaced arg 123", "0.25",
                "literal; echo BAD_SPLIT", "ONCE_OK1", "CVAR_OK", "-2", "shadow_ok", "native_ok"):
    assert message in lines, message
assert "Console field: function twice(x)\n  return x * 2\nend height=" in log
assert log.count("Console field: draft height=") == 2
assert lines.count("PASTE_42") == 1 and lines.index("before_paste_submit") < lines.index("PASTE_42")
assert log.count("Console field: do\n\tlocal x = 40 -- keep newline\n") == 2
assert "Console field: app_focus('q3now height=" in log
assert "Console field: wired.cmd.set('s_volume height=" in log
assert 'Console hint: Lua  map("arena1")' in log
assert "Console hint: Lua  s_volume = value" in log
assert "Console hint: Lua  s_volume = 0.5  |" in log
history = (Path(sys.argv[1]).parent / "home/base/history").read_bytes()
block = b"do\n  print('HISTORY_'..'OK')\nend"
assert str(len(block)).encode() + b" " + block + b" " in history
assert lines.count("HISTORY_OK") == 1
assert re.search(r"Console hint: r_mode = -1 +default \S+ +pending 4", log)
assert log.count("FIRST GAMEPLAY FRAME mapname=maps/arena1.bsp") == 1
for text in ("chat_shorthand", "chat_lua; echo BAD_CHAT", "raw_chat; echo BAD_RAW", "-1"):
    assert any(line.endswith(": ^2" + text) for line in lines), text
assert not any(line.startswith("BAD_") or ": ^2not_a_registered_cmd" in line for line in lines)
errors = re.findall(r"Lua error: (.*)", log)
assert errors.count("Unrepresentable argument 1 for echo") == 3, errors
assert errors.count("Command too long") == 1, errors
assert sum("single failure" in e for e in errors) == 1, errors
assert len(errors) == 9 and "test_typo" in errors[-1], errors
assert "REMOVED_OK" in lines and "Client Shutdown (Client quit)" in log
assert "[FATAL]" not in log
print("Wired REPL, history, paste, help, completion, chat and command teardown passed")
PY
