#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Use the hidden mac_probe_build client on macOS.
set -eo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/lib/wired_paths.sh"
analyze() {
python3 - "$1" <<'PY'
import json, os, re, sys

mode = int(os.environ.get("WIRED_CGAME_MODE", "1"))
loads = {0: "VM_LoadDll(gamecl): loaded,", 1: "vm/gamecl.wasm loaded as WASM interpreter ",
         2: "vm/gamecl.aot loaded as WASM AOT "}
worlds = {}
pairs = []
predictions = 0

events = []
usage = []
instances = []
with open(sys.argv[1]) as log:
    for line in log:
        row = json.loads(line)
        msg = row["msg"].strip()
        if row["sev"] in ("ERROR", "FATAL"):
            sys.exit(msg)
        if msg.startswith(tuple(loads.values())):
            if not msg.startswith(loads[mode]):
                sys.exit(f"Wrong execution mode: {msg}")
            events.append("load")
        elif re.fullmatch(r"prediction probe 5120 steps, [1-9]\d* distinct positions", msg):
            predictions += 1
        elif msg.startswith("collision probe "):
            _, _, a, first, b, second = msg.split()
            if first == second or worlds.setdefault(a, first) != first or worlds.setdefault(b, second) != second:
                sys.exit(f"Collision isolation failed: {msg}")
            pairs.append((a,b))
        elif mode == 0 and msg.startswith("cgame native "):
            match = re.fullmatch(r"cgame native slot=0 reused=([01]) vm=(\S+) arena=(\S+) hooks=3 appBytes=([1-9]\d*)", msg)
            if not match:
                sys.exit(f"Malformed DLL evidence: {msg}")
            events.append("reuse" if match[1] == "1" else "new")
            instances.append((match[2], "native", match[3], match[4]))
        elif mode != 0 and row["cat"] == "client" and msg.startswith("cgame level "):
            match = re.fullmatch(
                r"cgame level slot=0 reused=([01]) vm=(\S+) module=(\S+) arena=(\S+) "
                r"hooks=3 appBytes=([1-9]\d*) bytes=([1-9]\d*) checksum=([a-f0-9]{8})", msg)
            if not match:
                sys.exit(f"Malformed VM evidence: {msg}")
            events.append("reuse" if match[1] == "1" else "new")
            instances.append(match.groups()[1:])
        elif row["cat"] == "network" and msg.startswith("in-mem: app 0 connected "):
            events.append("connect")
        elif row["cat"] == "client" and msg == "Disconnected from localhost":
            events.append("disconnect")
        elif row["cat"] == "client" and msg.startswith("cls.state: -> CA_ACTIVE (FIRST GAMEPLAY FRAME"):
            events.append(re.search(r"mapname=maps/(\w+)\.bsp ", msg)[1])
        elif msg.startswith("headless client primed (no cgame VM): mapname=maps/arena1.bsp"):
            events.append("headless")
        elif row["cat"] == "system" and msg == "waitForMap: map ready, releasing Cbuf":
            events.append("ready")
        elif row["cat"] == "system" and msg.startswith("App:client0 "):
            events.append("memory")
            usage.append(tuple(int(k.removesuffix("K")) for k in msg.split()[1:4]))
expected = ("connect load new arena7 ready memory reuse arena17 ready memory reuse arena1 ready memory "
            "disconnect connect load new arena1 ready memory headless arena1").split()
if mode == 0:
    expected = " ".join(expected).replace(" reuse", " load reuse").split()
if pairs != [(f"maps/arena{i}.bsp", f"maps/arena{j}.bsp") for i,j in [(7,17),(17,7),(1,7),(1,7)]]:
    sys.exit(f"Missing collision probe evidence: {pairs}. Build with WIRED_TEST_COLLISION=1")
if mode == 0 and predictions != 4:
    sys.exit(f"Missing native Pmove verification: {predictions}/4")
print("Collision signatures", worlds, "native movement steps", predictions * 5120)
if events != expected or len(set(usage)) != 1 or not usage[0][1]:
    sys.exit(f"FAIL {events} {usage}")
if len(set(instances[:3])) != 1 or instances[3][3:] != instances[0][3:]:
    sys.exit(f"VM identity or initial state changed: {instances}")
if int(instances[0][3]) // 1024 != usage[0][1]:
    sys.exit("App allocation changed after CG_INIT")
print(loads[mode], "App bytes" if not mode else "App bytes, WASM bytes, initial checksum", *instances[0][3:])
print("PASS", " ".join(events), "App:client0 capacity/used/peak KiB", usage)
PY
}

if [[ ${1:-} == --analyze ]]; then
    analyze "$2"
    exit
fi
client="${1:?pass the path to wired-probe.arm64}"
client="$(cd "$(dirname "$client")" && pwd)/$(basename "$client")"
pack="${WIRED_BUILD_ROOT:-$(dirname "$client")}"
pack="$(cd "$pack" && pwd)"
content="${WIRED_CONTENT_ROOT:-$WIRED_HOME}/base"
root="$(mktemp -d)"
trap 'if [[ ${WIRED_KEEP_ARTIFACTS:-0} == 1 ]]; then echo "$root"; else rm -rf "$root"; fi' EXIT
home="$root/q3now-preview"
wired_link_content_into_home "$home" "$content" "$pack/base"
if [[ ${WIRED_CGAME_MODE:-1} == 2 ]]; then
    mkdir -p "$home/base/vm"
    cp "${WIRED_CGAME_AOT:?provide compiled gamecl.aot}" "$home/base/vm/gamecl.aot"
fi
if [[ ${2:-} == views-trap ]]; then
    [[ ${WIRED_CGAME_MODE:-1} == 1 ]] || exit 2
    mkdir -p "$home/base/vm"
    cp "$pack/views/trap.wasm" "$home/base/vm/view_trap.wasm"
    export WIRED_TEST_TRAP=1
fi
install="$pack"
if [[ $(uname) == Darwin ]]; then
    install="$root/fixture.app"
    mkdir -p "$install/Contents"
    ln -s "$pack" "$install/Contents/Resources"
    ln -s "$pack" "$install/Contents/MacOS"
fi
if [[ -d "$content/materials" ]]; then ln -s "$content/materials" "$home/base/materials"; fi
timeout=90
port=0
scenario="${2:-memory}"
case "$scenario" in
character)
    cat >"$home/base/appcheck.cfg" <<'CFG'
set attract_enabled 0
map arena1
waitForMap
wait 15
char visor/default
wait 15
echo character_check_start
char missing_test_character/invalid_skin
wait 20
char
skin
echo character_check_end
quit
CFG
    ;;
grid)
    cat >"$home/base/appcheck.cfg" <<'CFG'
set attract_enabled 0
set sv_seed 42
map arena7
waitForMap
wait 15
record grid7
waitms 9500
stoprecord
map arena17
waitForMap
wait 15
record grid17
waitms 9500
stoprecord
map e1m5
waitForMap
wait 15
record grid5
waitms 9500
stoprecord
map arena1
waitForMap
wait 20
view_demo grid7
view_demo grid17
view_demo grid5
wait 45
test_instance 10 arena1 arena7 arena17 e1m5
screenshot grid png silent
wait 5
map arena17
waitForMap
wait 25
test_instance 10 arena17 arena7 arena17 e1m5
disconnect
wait 25
test_instance 10 - arena7 arena17 e1m5
close_view_client 2
wait 20
test_instance 10 - arena7 - e1m5
close_view_client
wait 10
quit
CFG
    ;;
mods|primary-mod)
    timeout=240
    python3 - "$home" "$pack/views/trap.wasm" "$scenario" <<'PYMOD'
from pathlib import Path
import sys, zipfile
home = Path(sys.argv[1])
module = (home / "base/vm/gamecl.aot").read_bytes()
for name in ("moda", "modb", "broken", "trapmod"):
    root = home / name
    root.mkdir()
    with zipfile.ZipFile(root / "probe.pk3", "w") as pak:
        if name in ("modb", "trapmod"):
            pak.write(sys.argv[2], "vm/gamecl.wasm")
        else:
            pak.writestr("vm/gamecl.aot", b"invalid module" if name == "broken" else module)
        pak.writestr("probe/local.dat", name[-1])
with (home / "base/appcheck.cfg").open("w") as cfg:
    print("set attract_enabled 0\nset sv_maxclients 8\nmap arena1\nwaitForMap\nwait 20\nspawn_view_client\nwait 70\ngame_restart broken", file=cfg)
    if sys.argv[3] == "primary-mod":
        print("test_instance 11", file=cfg)
        for name, expected in (("moda","moda"), ("trapmod","moda unchanged"), ("broken","moda unchanged"), ("modb","modb")):
            print(f"app_game 0 {name}\nwait 8\ntest_instance 11 {expected}", file=cfg)
        print("wait 10\nquit", file=cfg)
        sys.exit()
    print("test_instance 6", file=cfg)
    for i in range(100):
        name = "moda" if i % 2 == 0 else "modb"
        print(f"app_game 1 {name}\nwait 3\ntest_instance 6 {name}", file=cfg)
        if i == 0:
            print("app_game 1 trapmod\nwait 3\ntest_instance 6 moda unchanged", file=cfg)
            print("app_game 1 broken\nwait 3\ntest_instance 6 moda unchanged", file=cfg)
    print("wait 10\nquit", file=cfg)
PYMOD
    ;;
instances)
    python3 - "$home" <<'PYFIXTURE'
from pathlib import Path
import sys, zipfile
for mod, value in (("commonprobe", "123"), ("moda", "A"), ("modb", "B")):
    root = Path(sys.argv[1]) / mod
    root.mkdir()
    with zipfile.ZipFile(root / "probe.pk3", "w") as pak:
        if mod == "commonprobe":
            pak.writestr("probe/common.dat", value)
        else:
            pak.writestr("probe/local.dat", value)
            pak.writestr(f"probe/{mod}.dat", value)
            pak.writestr("fs-aliases.lua", "return {files={['probe/alias.dat']='probe/%s.dat'}}" % mod)
            if mod == "modb":
                pak.writestr("probe/other.dat", value)
PYFIXTURE
    cat >"$home/base/appcheck.cfg" <<'CFG'
set attract_enabled 0
set sv_maxclients 8
test_instance 0
map arena1
waitForMap
wait 20
spawn_view_client
wait 70
test_instance 1
app_eval "label='host' preferences.color=11 commands.read=function(arg) return label..':'..preferences.color..arg end"
app_call read first
focus_view_client 1
app_eval "assert(label==nil and commands.read==nil and preferences.color==nil) label='peer' preferences.color=22 commands.read=function(arg) return label..':'..preferences.color..arg end"
app_call read second
view_window 2
test_instance 7
app_suspend 1
focus_view_client 1
wait 10
test_instance 8
app_resume 1
wait 10
test_instance 9
test_instance 2
close_view_client
wait 10
test_instance 3
spawn_view_client
wait 70
focus_view_client 1
app_eval "assert(label==nil and preferences.color==nil) commands.read=function(arg) return 'new'..arg end"
test_instance 4
app_suspend 1
close_view_client
wait 10
disconnect
wait 15
map arena1
waitForMap
wait 20
test_instance 5
app_call read final
quit
CFG
    ;;
views-demo)
    cat >"$home/base/appcheck.cfg" <<'CFG'
set attract_enabled 0
set sv_maxclients 8
set sv_seed 42
map arena7
waitForMap
wait 15
record viewtest
waitms 8500
stoprecord
map arena1
waitForMap
wait 25
view_demo viewtest
wait 50
meminfo
screenshot views png silent
wait 5
view_window 1
wait 10
screenshot floating png silent
wait 5
set test_pointer 1
wait 10
screenshot raised png silent
wait 5
view_window 2
set test_pointer 2
wait 10
screenshot modal png silent
wait 5
close_view_client
wait 25
screenshot survivor png silent
wait 5
meminfo
quit
CFG
    ;;
views|views-drop|views-leave|views-trap)
    cat >"$home/base/appcheck.cfg" <<CFG
set attract_enabled 0
set sv_maxclients 8
set sv_seed 42
map arena1
waitForMap
wait 20
spawn_view_client
wait 70
focus_view_client 1
+forward
wait 15
-forward
wait 5
focus_view_client 0
wait 15
meminfo
screenshot views png silent
wait 5
set test_view_fault ${scenario#views}
wait 10
close_view_client
wait 40
screenshot survivor png silent
wait 5
meminfo
quit
CFG
    ;;
nav-retire)
    cat >"$home/base/appcheck.cfg" <<'CFG'
set attract_enabled 0
map arena1
waitForMap
wait 15
map arena7
waitForMap
wait 15
map arena17
waitForMap
wait 15
quit
CFG
    ;;
rotation)
    timeout=1400
    {
        echo 'set attract_enabled 0'
        maps=(arena7 arena17 arena1)
        for ((i=0;i<=100;i++)); do
            printf 'map %s\nwaitForMap\nwait 15\nmeminfo\n' "${maps[i%3]}"
        done
        echo quit
    } >"$home/base/appcheck.cfg"
    ;;
arena7|arena1|arena1-peer)
    map=${scenario%-peer}
    port=$((29000 + ${map#arena}))
    seed=42
    if [[ $scenario == arena1-peer ]]; then port=29002; seed=43; fi
    if [[ $scenario == arena7 ]]; then seed=0; fi
    cat >"$home/base/appcheck.cfg" <<CFG
set attract_enabled 0
set com_maxfps 90
set bot_enable 1
set sv_maxclients 8
set g_gametype 0
set sv_seed $seed
map $map
waitForMap
wait 15
waitms 18000
+forward
+moveright
waitms 380
-moveright
addbot grunt 4 free 0 Mover
-forward
waitms 200
$(for ((j=0;j<10;j++)); do
    printf '+attack\nwait 4\n-attack\n+forward\nwaitms 600\n-forward\n+moveleft\nwaitms 400\n-moveleft\n+back\nwaitms 600\n-back\n+moveright\nwaitms 400\n-moveright\n'
    if (( j == 3 )); then echo 'screenshot isolation png silent'; fi
done)
quit
CFG
    ;;
memory)
cat >"$home/base/appcheck.cfg" <<'CFG'
set attract_enabled 0
map arena7
waitForMap
wait 15
meminfo
map arena17
waitForMap
wait 15
meminfo
map arena1
waitForMap
wait 15
meminfo
disconnect
wait 15
map arena1
waitForMap
wait 15
meminfo
spawn_headless_client
wait 150
quit
CFG
    ;;
*) exit 2 ;;
esac
WIRED_TEST_HIDDEN=1 SDL_MAC_BACKGROUND_APP=1 python3 "$here/run-with-timeout.py" \
    --timeout "$timeout" --kill-after 5 --cwd "$pack" --stdout "$root/stdout" -- "$client" \
    +set fs_homepath "$home" +set fs_installpath "$install" +set fs_basegame base +set com_automated 1 \
    +set com_noHardReboot 1 +set com_maxfpsUnfocused 0 +set s_initsound 0 \
    +set cl_renderer "${WIRED_RENDERER:-metal}" +set r_fullscreen 0 +set r_mode -1 \
    +set r_customwidth 1280 +set r_customheight 720 +set net_ip 127.0.0.1 +set net_port "$port" \
    +set vm_cgame "${WIRED_CGAME_MODE:-1}" +set test_cgameMemory 1 +set sv_pure 0 +set g_autoBots 0 +set g_minPlayers 0 +set log_file_severity DEBUG \
    +set log_file_mode overwrite_synced +exec appcheck.cfg
# /reconnect ignores localhost and /connect kills a listen server. A fresh
# /map after disconnect must establish a second in-process connection.
if [[ $scenario == memory ]]; then
    analyze "$home/qconsole.jsonl"
elif [[ $scenario == nav-retire ]]; then
    python3 - "$root/stdout" <<'PYRETIRE'
from pathlib import Path
import re, sys
log = Path(sys.argv[1]).read_text(errors="replace")
events = re.findall(r"probe nav cancelled and joined|probe server reset|nav: baking '[^']+'", log)
expected = []
for name in ("arena1", "arena7", "arena17"):
    expected += ["probe server reset", f"nav: baking '{name}'", "probe nav cancelled and joined"]
if events != expected:
    sys.exit(f"nav teardown order failed: {events}")
print("Server CM binding and cancellation passed", events)
PYRETIRE
elif [[ $scenario == character ]]; then
    sed -n '/character_check_start/,/character_check_end/p' "$root/stdout" >"$root/selection"
    grep -F "no loaded character definition for 'missing_test_character'" "$root/selection"
    grep -F 'char is set to visor' "$root/selection"
    grep -F 'skin is set to default' "$root/selection"
    if grep -E 'ClientUserinfoChanged|Failed to load|DEFAULT_MODEL|not found in registry' "$root/selection"; then exit 1; fi
elif [[ $scenario == grid ]]; then
    if grep -E 'stage=inline-bsp|rejected material-runtime-catalog' "$root/stdout"; then exit 1; fi
    [[ $(grep -c "grid verified" "$root/stdout") == 4 ]]
elif [[ $scenario == primary-mod ]]; then
    grep -E 'app_game 0|MOD verified' "$root/stdout"
    [[ $(grep -c "MOD verified" "$root/stdout") == 5 ]]
    [[ $(grep -Ec 'app_game 0 (trapmod|broken) rejected' "$root/stdout") == 2 ]]
    [[ $(grep -Ec 'app_game 0 mod[ab] published' "$root/stdout") == 2 ]]
    for evidence in "probe viewport entered" "private modb initialized" "WASM: gamecl trap"; do
        grep -q "$evidence" "$root/stdout"
    done
elif [[ $scenario == mods ]]; then
    python3 - "$root/stdout" <<'PYMOD'
from pathlib import Path
import re, sys
log = Path(sys.argv[1]).read_text(errors="replace")
rows = re.findall(r"MOD verified (\w+) rss=(\d+) arena=(\d+)", log)
if log.count("probe viewport entered") != 50:
    sys.exit("replacement viewport did not render")
if "game_restart: close peers" not in log or log.count("private modb initialized") != 50 or log.count("app_game 1 trapmod rejected") != 1 or "WASM: gamecl trap" not in log:
    sys.exit("scoped interpreter or init rollback failed")
if len(rows) != 103 or log.count("app_game 1 broken rejected") != 1 or len(re.findall("app_game 1 mod[ab] published", log)) != 100:
    sys.exit(f"mod switch failure, verified {len(rows)} checkpoints")
rss = [int(row[1]) for row in rows[10:]]
if max(rss) - min(rss) > 64 * 1024 * 1024 or len(set(row[2] for row in rows)) != 1:
    sys.exit("mod memory bound exceeded")
print("100 switches and rollback passed, RSS range", max(rss)-min(rss), "app bytes", rows[-1][2])
PYMOD
elif [[ $scenario == instances ]]; then
    python3 - "$root/stdout" <<'PY'
import re, sys
from pathlib import Path
log = Path(sys.argv[1]).read_text(errors="replace")
phases = re.findall(r"INSTANCE passed (\d+)", log)
results = re.findall(r"app\[(\d+)\] (\w+:\w+)", log)
if ("app FS isolation passed" not in log or phases != list("17892345") or results != [("0","host:11first"), ("1","peer:22second"), ("0","host:11final")]
        or "WiredCore/Scripting: shutdown" not in log or re.search(r"Wired crash|\[(ERROR|FATAL)\]",log)):
    sys.exit(f"instance isolation failed {phases=} {results=}")
print("Instance isolation passed", phases, results)
PY
elif [[ $scenario == views* ]]; then
    python3 "$here/client-view-check.py" "$root" "$scenario"
else
    # The paired/rotation runner checks both logs after the clients exit.
    [[ ${WIRED_KEEP_ARTIFACTS:-0} == 1 ]] || exit 2
fi
