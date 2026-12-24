#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Exercise the authored actions in a disposable home, including a cold restore.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/lib/wired_paths.sh"
engine="${1:-$WIRED_BINARY}"
engine="$(cd "$(dirname "$engine")" && pwd)/$(basename "$engine")"
root="$(mktemp -d "$WIRED_TMP/wired-campaign-XXXXXX")"
trap 'if [[ ${KEEP_ARTIFACTS:-0} == 1 ]]; then echo "$root"; else rm -rf "$root"; fi' EXIT
wired_link_content_into_home "$root" "$WIRED_BASE"
run_menu_case() {
    cat >"$root/base/check.cfg"
    python3 "$here/run-with-timeout.py" --timeout 120 --cwd "$root" --stdout "$root/$1.log" -- \
        "$engine" +set fs_homepath "$root" +set fs_installpath "${Q3DIR:-$WIRED_INSTALL}" \
        +set com_automated 1 +set com_noHardReboot 1 +set cl_startApp q3now +set s_initsound 0 +set s_volume 0 +set s_musicVolume 0 +set net_port 0 \
        +set cl_renderer "${BACKEND:-metal}" +set r_fullscreen 0 +set r_mode -1 \
        +set r_customwidth 1280 +set r_customheight 720 +exec check.cfg
}
run_menu_case new <<'CFG'
set attract_enabled 0
set g_q1ServerFlags 15
set g_gameflags 0
set sv_cheats 0
set g_minPlayers 4
set g_maprotation "arena7 arena1"
wait 80
wui_push main
wait 20
wui_menu_nav enter
wait 20
echo BEFORE_LAUNCH
g_gameflags
sv_cheats
g_minPlayers
g_maprotation
wui_menu_nav enter
wait 300
echo IN_GAME
g_q1ServerFlags
g_gameflags
sv_cheats
g_minPlayers
sv_maxclients
wui_push ingame dim
wait 20
wui_menu_nav focus btn_save
wui_menu_nav enter
wait 45
wui_push ingame dim
wait 15
wui_menu_nav focus btn_leave
wui_menu_nav enter
wait 100
echo AFTER_LEAVE
g_gameflags
sv_cheats
g_minPlayers
g_maprotation
quit
CFG
test -s "$root/base/save/campaign.map"
run_menu_case cards <<'CFG'
set attract_enabled 0
set log_severity DEBUG
wait 80
wui_push main
wait 50
wui_pointer_item card_profile
wait 3
wui_pointer_click
wait 40
wui_menu_nav back
wait 40
wui_pointer_item card_arena
wait 3
wui_pointer_click
wait 40
wui_menu_nav back
wait 40
wui_pointer_item card_campaign
wait 3
wui_pointer_click
wait 320
quit
CFG
run_menu_case load <<'CFG'
set attract_enabled 0
wait 80
wui_push main
wait 20
wui_menu_nav enter
wait 20
wui_menu_nav down
wui_menu_nav enter
wait 320
quit
CFG
run_menu_case host <<'CFG'
set attract_enabled 0
wait 80
set g_skill 1
set g_maprotationIndex 1
wui_push main
wait 20
wui_menu_nav focus menu_host
wui_menu_nav enter
wait 30
wui_pointer_item card_map_preview
wait 3
wui_pointer_click
wait 24
echo PLAN_OPEN
wui_store_get ui_hostPreviewHint
wui_menu_nav enter
wait 24
echo PLAN_CLOSED
wui_store_get ui_hostPreviewHint
// Keep arena1 in the pool but explicitly select arena17 for launch.
wui_menu_nav focus btn_clear
wui_menu_nav enter
wui_menu_nav focus btn_pool
wui_menu_nav enter
wui_menu_nav focus maplist
wui_menu_nav down
wui_menu_nav down
wait 10
wui_store_get ui_selectedMap
wui_store_get ui_hostMapRotation
wui_menu_nav focus row_skill
wui_menu_nav enter
wui_menu_nav down
wui_menu_nav enter
wait 4
echo HOST_FORM
g_skill
g_maprotationIndex
wui_store_get ui_hostSkill
wui_menu_nav focus btn_start
wait 4
wui_menu_nav enter
wait 320
echo HOST_GAME
g_skill
g_maprotation
g_maprotationIndex
sv_cheats
g_gameflags
quit
CFG
python3 - "$root" <<'PY'
from pathlib import Path
import re, sys
root = Path(sys.argv[1])
new = (root / "new.log").read_text()
load = (root / "load.log").read_text()
before, rest = new.split("BEFORE_LAUNCH")[1].split("IN_GAME")
game, after = rest.split("AFTER_LEAVE")
def check(section, **expected):
    for key, value in expected.items():
        if f'"{key}" is:"{value}^7"' not in section:
            raise SystemExit(f"Expected {key}={value} in {section[:500]}")
for section in before, after:
    check(section, g_gameflags=0, sv_cheats=0, g_minPlayers=4, g_maprotation="arena7 arena1")
check(game, g_q1ServerFlags=0, g_gameflags=1, sv_cheats=1, g_minPlayers=0, sv_maxclients=1)
entry, time = re.search(r"Campaign saved: save/campaign_(start|e1m1)\.svg at (\d+)", game).groups()
base = root / "base"
chapter, info, title = (base / "save/campaign.map").read_text().splitlines()
seconds, stamp, tick = info.split()
assert chapter == entry and title.strip() and int(seconds) >= 0
png = (base / f"screenshots/thumb_campaign_{stamp}_{tick}.png").read_bytes()
assert png.startswith(b"\x89PNG\r\n\x1a\n") and png[16:24] == bytes.fromhex("000001e0 0000010e")
for side in (128, 512):
    plans = list((base / "cache").glob(f"plan_*_{side}.tga"))
    assert plans, f"No {side}px map preview"
    for plan in plans:
        alpha = plan.read_bytes()[21::4]
        assert len(alpha) == side**2 and side < sum(a > 0 for a in alpha) < side**2
cards = (root / "cards.log").read_text()
for target in ("playersettings", "startserver"):
    assert f"WiredUI: push menu '{target}'" in cards, target
assert f"Campaign resumed: save/campaign_{entry}.svg at {time}" in cards
print("PASS profile, daily arena, campaign thumbnail and click-to-continue")
if f"Campaign resumed: save/campaign_{entry}.svg at {time}" not in load or not re.search(
        rf"FIRST GAMEPLAY FRAME mapname=maps/{entry}.bsp serverTime={time}\b", load):
    raise SystemExit("Saved simulation time was not restored before the first snapshot")
host = (root / "host.log").read_text()
opened, closed = host.split("PLAN_OPEN")[1].split("PLAN_CLOSED")
assert "<  LEVELSHOT" in opened and "VIEW PLAN" in closed
print("PASS host map preview opens by click and returns by Enter")
form, started = host.split("HOST_FORM")[1].split("HOST_GAME")
check(form, g_skill=1, g_maprotationIndex=1)
if not re.search(r'text:\s+"4"', form) or "FIRST GAMEPLAY FRAME mapname=maps/arena17.bsp " not in form:
    raise SystemExit("Expected staged difficulty 4 and a successful server launch")
check(started, g_skill=4, g_maprotation="arena1", g_maprotationIndex=-1, sv_cheats=0, g_gameflags=0)
print("PASS selected arena17 starts without overwriting the arena1 pool")
print("PASS server settings applied only on launch")
print(f"PASS campaign launch, save, settings restore and cold load at {time} ms")
PY
