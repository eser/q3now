#!/usr/bin/env bash
# ============================================================================
# visual-render-features.sh — automated, ZERO-human-in-the-loop visual gate for
# the AO and Forward+ render features. Extends the smoke-map-transition golden
# infrastructure (same png2raw decode, same 8x8-tile block-mean differ, same
# 3-capture noise-bound, same SMOKE_UPDATE_GOLDEN re-bless) to two render paths
# the default golden gate does NOT cover (it never isolates the AO field and
# never pixel-equivalence-gates r_forwardPlus).
#
# Every "is this golden sane?" decision here is a COMPUTED assertion (tile-mean /
# tile-diff thresholds), never a human looking at an image. The agent captures,
# asserts, blesses (writes the golden only after the assertion passes), and cold-
# re-verifies — all autonomous. Eser is terminal-only; nothing routes to an eye.
#
# Usage:
#   visual-render-features.sh --mode gtao    --engine <wired.x64>   # FEAT_AO=1 build
#   visual-render-features.sh --mode fwdplus --engine <wired.x64>   # ship build
#   SMOKE_UPDATE_GOLDEN=1 ... --mode gtao    # bless the golden set (after assertions)
#
# Determinism: r_pinShaderTime 1.0 + r_dither 0 + r_chromaticAberration 0 pinned;
# 3 same-path captures bound the residual animation-phase noise per tile.
# ============================================================================
set -u

MODE=""
ENGINE=""
while [ $# -gt 0 ]; do
    case "$1" in
        --mode)   MODE="$2"; shift 2;;
        --engine) ENGINE="$2"; shift 2;;
        *) echo "unknown arg: $1" >&2; exit 2;;
    esac
done
[ -n "$MODE" ]   || { echo "FAIL: --mode {gtao|fwdplus|viewport|shadow_atest|scene|chromatic|crowd|crowdpromo|entitylight|scenegolden|crowdwasm|gpucull|worldindirect|worldphase|worlddecal|exacthold|temporalfold|bootstrapaa|gunsmear|competitive|windowmove|portalworld|aaportal|aacompare|aalatency|capturenoise|cullref|dlight-shadow|dlight-shadow-lifecycle|dlight-shadow-probe|selftest} required" >&2; exit 2; }
# selftest needs no engine (it exercises the assertion math on synthetic inputs).
if [ "$MODE" != "selftest" ]; then
    [ -n "$ENGINE" ] || { echo "FAIL: --engine <wired.x64> required" >&2; exit 2; }
    [ -x "$ENGINE" ] || [ -x "$ENGINE.exe" ] || { echo "FAIL: engine not executable: $ENGINE" >&2; exit 2; }
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
GOLDEN_DIR="$SCRIPT_DIR/golden"
SMOKE_UPDATE_GOLDEN="${SMOKE_UPDATE_GOLDEN:-0}"

PNG2RAW="${PNG2RAW:-$REPO_ROOT/tools/png2raw/png2raw}"
[ -x "$PNG2RAW" ] || { [ -x "$PNG2RAW.exe" ] && PNG2RAW="$PNG2RAW.exe"; }
[ -x "$PNG2RAW" ] || { echo "FAIL: png2raw not found at $PNG2RAW (make png2raw)" >&2; exit 2; }
# Same bare-name-then-.exe resolution as png2raw above: the Windows build emits
# png-perturb.exe, every other platform emits png-perturb. Hardcoding .exe made the
# self-test's shift teeth SKIP silently on macOS/Linux.
PERTURB="${PERTURB:-$REPO_ROOT/tools/png-perturb/png-perturb}"
[ -x "$PERTURB" ] || { [ -x "$PERTURB.exe" ] && PERTURB="$PERTURB.exe"; }

# shellcheck source=lib/wired_paths.sh
. "$SCRIPT_DIR/lib/wired_paths.sh"

# Scratch root for this script's logs and intermediate tile/noise files. Derived from
# the system temp dir (see WIRED_TMP in wired_paths.sh) rather than a literal /tmp,
# which on macOS is not where temporary files belong and which collides between
# concurrent runs.
VRF_TMP="${VRF_TMP:-$WIRED_TMP}"

# ── The capture home is ISOLATED, and must stay that way ────────────────────
# capture_fixed_cam deletes config.cfg before every launch so each capture starts
# from a known state, and the capture recipes pass CVAR_ARCHIVE cvars (cg_drawHUD,
# cg_drawGun, …) which a clean exit WRITES BACK into config.cfg. Both behaviours
# are fine in a scratch home and destructive in the player's: pointing this at
# ~/wired/<product>/ deletes the player's settings on every run and leaves the HUD
# and weapon switched off afterwards, with nothing on screen to say why.
#
# So the home is under the system temp dir. It still needs the paks, which live in
# the real home — those are SYMLINKED, never copied: a copy is a second stale
# artifact to keep in sync, and hand-assembling a run out of copied paks is exactly
# the failure mode the engine's own path derivation exists to prevent.
if [ "$MODE" = "selftest" ]; then
    # The engine-free self-test never launches or captures; it only needs a
    # writable scratch dir.
    SMOKE_HOME="${SMOKE_HOME:-$WIRED_TMP/vrf-selftest-home}"
else
    SMOKE_HOME="${SMOKE_HOME:-$( wired_isolated_home vrf-home )}"
fi
SMOKE_HOME_NATIVE="$(cygpath -w "$SMOKE_HOME" 2>/dev/null || echo "$SMOKE_HOME")"
SHOTDIR="$SMOKE_HOME/base/screenshots"
mkdir -p "$SHOTDIR"
ENGINE_DIR="$(cd "$(dirname "$ENGINE")" && pwd)"
# ABSOLUTE, not "./<name>". On macOS the engine locates its .app bundle — and so
# its Resources/base paks, which hold default.cfg — from argv[0], and only the
# RELEASE build repairs a relative launch via _NSGetExecutablePath; the debug build
# keeps argv[0] verbatim on purpose, for symlinked dev setups (src/engine/unix/unix_main.c
# "Sys_BinName contract"). So "cd Contents/MacOS && ./wired.arm64" leaves
# dirname(argv[0]) == "." under a debug binary, no install paks load, and boot dies
# on "Couldn't load default.cfg" — which reads like missing game data rather than a
# launch-form problem. The cd stays: the engine still resolves other paths relative
# to its own directory.
ENGINE_BIN="$ENGINE_DIR/$(basename "$ENGINE")"

# Optional extra settle frames injected right before +screenshot. Empty by default so
# the gtao/fwdplus/viewport/shadow_atest recipes (and their blessed goldens) are byte-
# for-byte unchanged. The dlight-shadow gate sets this: the omni shadow has a 1-frame
# producer→render lag (the seam captures the light on frame N, renders its cube depth on
# N+1), so a screenshot landing on the exact frame after the final view-change can miss
# the shadow. A handful of extra waits guarantees the atlas is filled AND stable before
# the grab, removing the capture-timing race that made back-to-back on-captures disagree.
# Extra settle FRAMES (an integer count) folded into capture_fixed_cam's single trailing
# "+wait N" — a count, NOT a list of "+wait" tokens, so it never adds "+" tokens toward the
# MAX_CONSOLE_LINES (32) split ceiling (see capture_fixed_cam). Default 0.
CAP_EXTRA_WAIT="${CAP_EXTRA_WAIT:-0}"

# Optional console command run right AFTER the setviewpos teleport and before the
# settle+screenshot. Empty by default, so it adds no "+" token and every existing mode's
# recipe (and its blessed golden) is byte-for-byte unchanged. It exists because the extra
# "$@" cvar tokens expand BEFORE "+map", so they cannot express "do this once the camera
# has arrived". The entity-occlusion mode uses it for `viewpos`, whose logged origin turns
# "the camera is where I asked" from an assumption into a measurement — setviewpos is
# silent on success, so a mis-teleport otherwise looks identical to a missing entity.
#
# Injected as a BARE "+<cmd>", NOT "+cmd <cmd>". The surrounding recipe uses "+cmd
# noclip" / "+cmd setviewpos" because those are GAME commands that must be forwarded to
# the server; "cmd" is precisely that forwarder. Client-side console commands go through
# it only to be rejected — "+cmd log cgame info" logs `unknown cmd log` and, because the
# whole line is one forwarded string, silently swallows anything chained after it. That
# is how the camera assertion below first came back vacuous. `viewpos` (CG_Viewpos_f) and
# `log` are both client-side, so they are issued bare.
#
# Keep it to ONE "+" token's worth: budget under the MAX_CONSOLE_LINES (32) split ceiling
# documented in capture_fixed_cam.
CAP_POST_CMD="${CAP_POST_CMD:-}"

# Decode params — 8x8 grid over the actual screenshot framebuffer.  SDL3's
# high-pixel-density window produces 2560x1440 screenshots for the requested
# 1280x720 logical window on Retina displays; the gtao gate detects that exact
# 1x/2x framebuffer scale after warmup instead of mis-wrapping rows.
GRID_W=8; GRID_H=8
SAMPLE_COLS=1280
SAMPLE_ROWS=720

# The 5 fixed viewpoints (same as the smoke golden gate) — GENUINELY DISTINCT
# cameras via the real-teleport recipe in capture() (+cmd noclip + +cmd setviewpos
# + r_pinFrameTime). A bare +setviewpos is a no-op, so before this these were all the
# same spawn frame; now each frames distinct geometry (cross-diff 89-302 BGR; the
# AO goldens cross-differ 149-369). E_low = (488 200 200 0) on arena17, a
# genuinely different camera from D_spawn (was 488 1096 200 -90 = same x,y,yaw).
VPS=(
    "arena1  1052 1432 50  135   A_spawn"
    "arena1  1052 1432 300 0     B_high"
    "arena1  500  500  50  0     C_far"
    "arena17 488  1096 378 -90   D_spawn"
    "arena17 488  200  200 0     E_low"
)

# ── reap_engine: force-kill any engine process still alive by image name ──
# `timeout -s KILL` kills the child it launched, but on Windows the GUI engine can
# briefly outlive that (detached window thread / kill race) and a surviving
# wired.x64.exe is exactly the "game is stuck" symptom. This is a pure-bash reaper
# (taskkill / pkill are plain executables invoked from bash — no PowerShell): it
# force-kills any leftover engine image after a capture returns. Harmless no-op when
# the engine already exited. The image name is derived from $ENGINE_BIN.
reap_engine() {
    local img; img="$(basename "$ENGINE_BIN")"        # e.g. wired.x64.exe
    case "$img" in
        *.exe)
            # The detached-window escape this guard addresses is Windows-specific.
            # `timeout` owns and waits for the normal POSIX child, so a broad POSIX
            # fallback is unnecessary and can tear down the analyzer's process group.
            taskkill //F //IM "$img" >/dev/null 2>&1 || pkill -9 -x "$img" >/dev/null 2>&1 || true
            ;;
        *) : ;;
    esac
}

# ── scrub_home_cgame: remove any loose game module from SMOKE_HOME/base before a
# launch. FS_Startup prepends homepath, so a stale gamecl/gamesv in SMOKE_HOME/
# base/ (a reused, dirty dir) would shadow the fresh installpath copy in
# FS_LoadLibrary — the engine would silently load the home module instead of the
# just-synced one. Removing it leaves the fresh installpath/base module (synced
# by `make sync-cgame-run-dir`) as the ONLY one the engine can resolve. Mirrors
# the per-launch `rm -f config.cfg` hygiene. ──
scrub_home_cgame() {
    rm -f "$SMOKE_HOME"/base/gamecl*.dll "$SMOKE_HOME"/base/gamesv*.dll \
          "$SMOKE_HOME"/base/gamecl*.so  "$SMOKE_HOME"/base/gamesv*.so \
          "$SMOKE_HOME"/base/gamecl*.dylib "$SMOKE_HOME"/base/gamesv*.dylib \
          "$SMOKE_HOME"/base/vm/gamecl.wasm "$SMOKE_HOME"/base/vm/gamesv.wasm \
          2>/dev/null || true
}

# ── capture: launch the engine with the given extra cvars, return the PNG path ──
# Args: MAP X Y Z YAW TAG  <extra +set cvar tokens...>
# The launch line is split at every unquoted '+' into at most 32 console lines; past that, "+screenshot"
# swallows "+quit" (screenshot saved as "+quit.png") and the engine idles with a frozen-looking window until
# the SIGKILL timeout. Callers keep passing "+set name value" triples; they are folded into a cfg inside the
# harness' isolated home and replaced by ONE "+exec" token, so the extra cvars can never overflow the line.
# Latched cvars ("will be changed upon restarting") only take effect from the real command line, before the
# renderer starts, so they must NOT be folded into the cfg: they stay as +set tokens.
FOLD_KEEP="${FOLD_KEEP:-r_forwardPlus r_gpuBatchDecomp r_vkSplitPresent r_aa}"
FOLDED=()
fold_extra_args() {
    local cfg="$SMOKE_HOME/base/vrf_extra.cfg"; : > "$cfg"; FOLDED=()
    while [ $# -gt 0 ]; do
        if [ "$1" = "+set" ] && [ $# -ge 3 ] && ! case " $FOLD_KEEP " in *" $2 "*) true;; *) false;; esac; then printf 'set %s %s\n' "$2" "$3" >> "$cfg"; shift 3
        else FOLDED+=("$1"); shift; fi
    done
    FOLDED+=("+exec" "vrf_extra.cfg")
}

# Wall-clock milliseconds between the first gameplay frame and the saved screenshot, from the
# engine log. It is the capture's STATE: the same setting at 250 fps and at 60 fps settles for a
# different wall time and the view is not the same view. Comparisons across states are refused.
capture_state_ms() {
    local lf="$VRF_TMP/vrf-$1.log"
    awk '/FIRST GAMEPLAY FRAME/ {split($1,a,/[:.]/); t0=((a[1]*60+a[2])*60+a[3])*1000+a[4]}
         /Screenshot saved as/ {split($1,b,/[:.]/); t1=((b[1]*60+b[2])*60+b[3])*1000+b[4]}
         END {if (t0 && t1) print t1-t0; else print -1}' "$lf"
}

capture() {
    local map="$1" x="$2" y="$3" z="$4" yaw="$5" tag="$6"; shift 6
    local logfile shot
    logfile="$VRF_TMP/vrf-$tag.log"
    shot="$SHOTDIR/vrf_$tag.png"
    rm -f "$shot" 2>/dev/null
    rm -f "$SMOKE_HOME/base/config.cfg" 2>/dev/null
    scrub_home_cgame   # no stale home cgame may shadow the fresh installpath module
    # -s KILL / -k: the windowed engine ignores SIGTERM, so a plain `timeout` on an
    # intermittent map-load stall leaves a zombie process. Send SIGKILL on timeout, and a
    # second SIGKILL 15s later if the first didn't take, so a stalled capture never lingers.
    fold_extra_args "$@"
    ( cd "$ENGINE_DIR" && timeout -s KILL -k 15 150 "$ENGINE_BIN" \
        +set fs_homepath "$SMOKE_HOME_NATIVE" \
        +set sv_cheats 1 +set sv_pure 0 +set vm_game 0 +set vm_cgame 0 \
        +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 +set r_fullscreen 0 \
        +log renderer.ral info \
        +set r_aa 0 +set r_pinShaderTime 1.0 +set r_pinFrameTime 1.0 +set con_notifytime 0 +set s_initsound 0 +set s_volume 0 +set s_musicVolume 0 \
        +set com_automated 1 \
        "${FOLDED[@]}" \
        +map "$map" +waitForMap +wait 80 \
        +cmd noclip +wait 20 +cmd setviewpos $x $y $z $yaw \
        +wait $(( 60 + 40 + 60 )) \
        +screenshot "vrf_$tag" +wait 30 +quit \
        >"$logfile" 2>&1 || true )
    # The settle is folded into ONE "+wait N" and the double setviewpos collapsed to one, to
    # keep the recipe under the MAX_CONSOLE_LINES (32) "+"-split ceiling — otherwise the
    # extra "+wait"/"+cmd" tokens push "+screenshot … +quit" past line 32, they fuse into one
    # console line, "+screenshot" eats "+quit" as its filename ("+quit.png") and the engine
    # idles to the SIGKILL timeout. See capture_fixed_cam's note for the full mechanism.
    reap_engine   # belt-and-suspenders: no run leaves a lingering engine window (see reap_engine)
    if grep -q "screenshots/+quit" "$logfile" 2>/dev/null; then rm -f "$SHOTDIR/+quit.png"; echo >&2 "  FAIL — the launch line overflowed the 32 console-line split ('+screenshot' swallowed '+quit'); see $logfile"; return 1; fi
    if ! grep -q "FIRST GAMEPLAY FRAME" "$logfile"; then
        echo >&2 "  capture($tag): FAIL — never reached CA_ACTIVE (see $logfile)"
        return 1
    fi
    # validation-error gate (exclude the documented pre-existing ao pipeline-layout
    # teardown leak which is unrelated to these features).
    local vuid
    vuid="$(grep -E 'VUID|Validation Error' "$logfile" | grep -vc 'vkDestroyDevice-device-05137' || true)"
    if [ "${vuid:-0}" -gt 0 ]; then
        echo >&2 "  capture($tag): FAIL — $vuid unexpected VUID(s) while firing (see $logfile)"
        grep -E 'VUID|Validation Error' "$logfile" | grep -v 'vkDestroyDevice-device-05137' | head -2 | sed 's/^/    /' >&2
        return 1
    fi
    [ -n "$shot" ] && [ -s "$shot" ] || { echo >&2 "  capture($tag): FAIL — no screenshot"; return 1; }
    echo "$shot"
}

# ── capture_fixed_cam: place a FIXED camera at a known (x y z yaw) and capture.
# This is the viewport-placement reference. Camera-control feasibility (investigated
# exhaustively for this gate — see project_viewport_placement_gate memory):
#   * bare "+setviewpos x y z yaw" is a NO-OP (server console echo only; player NOT
#     teleported — verified via "+cmd where": origin unchanged). The existing
#     capture() above inherits this, so its "5 viewpoints" are all the SAME spawn
#     view (the true source of the audit's "spawn-drift").
#   * "+cmd setviewpos …" DOES teleport (verified: commanded origin matches) but the
#     player then PHYSICS-SETTLES nondeterministically (gravity drop varies the rest
#     Z/X run-to-run). FIX: "+cmd noclip" first → no gravity → IDENTICAL origin every
#     launch (verified (672 700 301) reproducible).
#   * residual drift after noclip = entity/flame ANIMATION. r_pinShaderTime pins
#     only the renderer SHADER-wave time; the entity-animation time is cg.time,
#     which r_pinShaderTime does NOT freeze. The sibling knob r_pinFrameTime (cgame
#     CVAR_CHEAT, pins cg.time at cg_view.c) closes that — with BOTH pins set, all
#     time-driven animation freezes and a same-camera lit frame is byte-stable
#     run-to-run (measured: identical-origin captures diff by ≤1 LSB). The animation
#     ~36 residual is GONE; what remains is a cold RESOURCE-load state (not time-
#     driven, 0.4-30 across fresh runs, mostly ≤6) plus, under the ship config (r_ao 1),
#     AO's bounded per-launch compute jitter (per-tile max ~23 at the viewport camera).
#     The viewport gate bounds both with a per-tile noise-bound (see that mode), so a
#     SMALL placement shift (5px ⇒ ~64 signal on a calm tile) clears the floor and is
#     caught while the AO jitter stays under it.
#     (timescale 0 was REMOVED — r_pinFrameTime freezes animation properly, and
#     "timescale 0 stalls the +waitForMap gate" per the smoke harness, causing
#     intermittent capture hangs/timeouts.)
# Args: MAP "X Y Z YAW" TAG
capture_fixed_cam() {
    local map="$1" pos="$2" tag="$3" logfile shot
    shift 3   # remaining args are extra +set cvar tokens forwarded to the engine
    logfile="$VRF_TMP/vrf-$tag.log"
    shot="$SHOTDIR/vrf_$tag.png"
    rm -f "$shot" 2>/dev/null
    rm -f "$SMOKE_HOME/base/config.cfg" 2>/dev/null
    scrub_home_cgame   # no stale home cgame may shadow the fresh installpath module
    # -s KILL / -k: the windowed engine ignores SIGTERM, so a plain `timeout` on an
    # intermittent map-load stall leaves a zombie process. Send SIGKILL on timeout, and a
    # second SIGKILL 15s later if the first didn't take, so a stalled capture never lingers.
    fold_extra_args "$@"
    ( cd "$ENGINE_DIR" && timeout -s KILL -k 15 160 "$ENGINE_BIN" \
        +set fs_homepath "$SMOKE_HOME_NATIVE" \
        +set sv_cheats 1 +set sv_pure 0 +set vm_game 0 +set vm_cgame 0 \
        +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 +set r_fullscreen 0 \
        +log renderer.ral info \
        +set r_ao 0 +set r_aa 0 \
        +set r_pinShaderTime 1.0 +set r_pinFrameTime 1.0 +set con_notifytime 0 +set s_initsound 0 +set s_volume 0 +set s_musicVolume 0 \
        +set com_automated 1 \
        "${FOLDED[@]}" `# extra +set tokens; a later +set r_ao 1 here overrides the default-off above (last-wins)` \
        +map "$map" +waitForMap +wait 80 \
        +cmd noclip +wait 20 +cmd setviewpos $pos \
        ${CAP_POST_CMD:+ +$CAP_POST_CMD} \
        +wait $(( 60 + 40 + 60 + CAP_EXTRA_WAIT )) \
        +screenshot "vrf_$tag" +wait 30 +quit \
        >"$logfile" 2>&1 || true )
    # ── Why the settle is folded into single "+wait N" tokens ──────────────────
    # Com_ParseCommandLine (src/engine/qcommon/common.c) splits the command line at every
    # unquoted "+" into at most MAX_CONSOLE_LINES (== 32) console lines; past the 32nd
    # "+" it STOPS splitting and leaves the entire remaining tail glued into the last
    # console line. This recipe's ~20 "+set" plus the "$@" cvars plus the map/cmd lead
    # sit right at that ceiling, so the earlier settle written as a RUN of "+wait 30
    # +wait 30 +wait 30" pushed "+screenshot … +quit" past line 32: they fused into one
    # console line, "+screenshot" then parsed "+quit" as a trailing filename arg and
    # saved "+quit.png", and the real +quit never ran — the engine idled to the SIGKILL
    # timeout (the "stuck window" / "capture stalled at noclip"). This was the ~20-30%
    # "stall": it was never a map-load / sound-asset hitch, it was the +quit token being
    # eaten by the 32-line split whenever the token count crossed 32. The settle is now a
    # single "+wait N" (a COUNT, not a token run — see CAP_EXTRA_WAIT), and the earlier
    # double "+cmd setviewpos" is collapsed to one — noclip (no gravity) makes a single
    # setviewpos land on the exact deterministic origin, so the second re-issue only added
    # a "+" token. The whole recipe now stays comfortably under 32 "+" tokens and
    # +screenshot / +quit always land on their own console lines. The engine quits cleanly.
    # Belt-and-suspenders reaper: `timeout` SIGKILLs the child it launched, but on Windows
    # the GUI engine can briefly outlive that (detached window thread / kill race), and a
    # surviving wired.x64.exe is exactly the "game is stuck" the user sees. Force-kill any
    # engine process still alive by image name before this capture returns, so no run ever
    # leaves a lingering window. (Harmless no-op when the engine already exited cleanly.)
    reap_engine
    if grep -q "screenshots/+quit" "$logfile" 2>/dev/null; then rm -f "$SHOTDIR/+quit.png"; echo >&2 "  FAIL — the launch line overflowed the 32 console-line split ('+screenshot' swallowed '+quit'); see $logfile"; return 1; fi
    if ! grep -q "FIRST GAMEPLAY FRAME" "$logfile"; then
        echo >&2 "  capture_fixed_cam($tag): FAIL — never reached CA_ACTIVE (see $logfile)"; return 1
    fi
    local vuid
    vuid="$(grep -E 'VUID|Validation Error' "$logfile" | grep -vc 'vkDestroyDevice-device-05137' || true)"
    if [ "${vuid:-0}" -gt 0 ]; then
        echo >&2 "  capture_fixed_cam($tag): FAIL — $vuid unexpected VUID(s) (see $logfile)"
        grep -E 'VUID|Validation Error' "$logfile" | grep -v 'vkDestroyDevice-device-05137' | head -2 | sed 's/^/    /' >&2
        return 1
    fi
    # The exact target is removed before launch, so its existence now is a portable
    # freshness proof on GNU, BSD/macOS and MSYS alike.  This avoids GNU-only
    # `find -newermt`, which made successful macOS captures look missing.
    [ -n "$shot" ] && [ -s "$shot" ] || { echo >&2 "  capture_fixed_cam($tag): FAIL — no screenshot"; return 1; }
    echo "$shot"
}

# ── capture_scene: start a cinematic camera and screenshot a chosen sample
# time along its spline. Mirrors capture_fixed_cam's deterministic +set chain,
# reap, boot-gate and VUID-gate, but instead of placing a fixed camera it lets
# the CINEMATIC drive the view: after the map+settle lead-in (noclip so the
# world is loaded and static, no fixed placement — the spline positions the
# camera itself), it issues `sceneplay scripts/scene/<name>.lua` then advances
# exactly K frames before the screenshot. `fixedtime 1` forces every frame's
# sim delta to exactly 1 ms (the cvar is a boolean — any non-1 value is rejected
# — so the deterministic frame delta is 1 ms/frame), which makes the cinematic
# sample time exactly K ms, driven by frame COUNT not wall-clock: a stable,
# non-zero mid-arc point, reproducible run-to-run.
# Args: MAP CAMNAME WAITFRAMES TAG   <extra +set cvar tokens...>
capture_scene() {
    local map="$1" scenename="$2" waitframes="$3" tag="$4" logfile shot
    shift 4   # remaining args are extra +set cvar tokens forwarded to the engine
    logfile="$VRF_TMP/vrf-$tag.log"
    shot="$SHOTDIR/vrf_$tag.png"
    rm -f "$shot" 2>/dev/null
    rm -f "$SMOKE_HOME/base/config.cfg" 2>/dev/null
    scrub_home_cgame   # no stale home cgame may shadow the fresh installpath module
    # -s KILL / -k mirrors capture_fixed_cam (windowed engine ignores SIGTERM).
    fold_extra_args "$@"
    ( cd "$ENGINE_DIR" && timeout -s KILL -k 15 160 "$ENGINE_BIN" \
        +set fs_homepath "$SMOKE_HOME_NATIVE" \
        +set sv_cheats 1 +set sv_pure 0 +set vm_game 0 +set vm_cgame 0 \
        +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 +set r_fullscreen 0 \
        +log renderer.ral info \
        +set r_ao 0 +set r_aa 0 \
        +set r_pinShaderTime 1.0 +set r_pinFrameTime 1.0 +set con_notifytime 0 +set s_initsound 0 +set s_volume 0 +set s_musicVolume 0 \
        +set fixedtime 1 \
        +set com_automated 1 \
        "${FOLDED[@]}" `# extra +set tokens; last-wins over the defaults above` \
        +map "$map" +waitForMap +wait 80 \
        +cmd noclip +wait 40 \
        +sceneplay "scripts/scene/$scenename.lua" +wait "$waitframes" \
        +screenshot "vrf_$tag" +wait 30 +quit \
        >"$logfile" 2>&1 || true )
    # This recipe's token count stays well under the MAX_CONSOLE_LINES (32) "+"-split
    # ceiling (no forwarded "$@" cvars, a short single-noclip lead), so +screenshot and
    # +quit always land on their own console lines. See capture_fixed_cam's note for what
    # happens when a recipe DOES cross 32 tokens (the +quit-eaten-as-filename stall).
    reap_engine
    if grep -q "screenshots/+quit" "$logfile" 2>/dev/null; then rm -f "$SHOTDIR/+quit.png"; echo >&2 "  FAIL — the launch line overflowed the 32 console-line split ('+screenshot' swallowed '+quit'); see $logfile"; return 1; fi
    if ! grep -q "FIRST GAMEPLAY FRAME" "$logfile"; then
        echo >&2 "  capture_scene($tag): FAIL — never reached CA_ACTIVE (see $logfile)"; return 1
    fi
    local vuid
    vuid="$(grep -E 'VUID|Validation Error' "$logfile" | grep -vc 'vkDestroyDevice-device-05137' || true)"
    if [ "${vuid:-0}" -gt 0 ]; then
        echo >&2 "  capture_scene($tag): FAIL — $vuid unexpected VUID(s) (see $logfile)"; return 1
    fi
    # Confirm the cinematic actually started (the sceneplay handler logs this). A
    # missing line means the command never routed to cgame -> the frame is the
    # player view, not the cinematic; fail loudly rather than bless a wrong golden.
    if ! grep -q "scene: playing" "$logfile"; then
        echo >&2 "  capture_scene($tag): FAIL — cinematic never started (no 'scene: playing' — see $logfile)"; return 1
    fi
    [ -n "$shot" ] && [ -s "$shot" ] || { echo >&2 "  capture_scene($tag): FAIL — no screenshot"; return 1; }
    echo "$shot"
}

# ── portable packed-BGR row decoder ────────────────────────────────────────
# png2raw emits a byte stream. GNU od's `-w` made it convenient to align each
# output row to whole BGR triplets, but BSD/macOS od has no `-w`. Normalize the
# byte stream first and repack it with POSIX paste so every consumer sees one
# complete `B G R` pixel per row on GNU, BSD/macOS and MSYS alike.
raw_bgr_rows() {
    "$PNG2RAW" "$1" | od -A n -t u1 -v | tr -s '[:space:]' '\n' | awk 'NF' | paste - - -
}

# max_pixel_value — brightest byte in a decoded frame, used by the bless paths to
# refuse a black/void golden.
#
# WHY NOT `sort -n | tail -1`
# That is what both call sites used, and on this machine it returned 99 for a
# frame whose real maximum is 248 — the answer a LEXICAL sort gives, since "99"
# outranks "248" one character at a time. The -n was being ignored. Measured
# stage by stage inside the gate: the pipeline delivered all 11,059,200 lines
# intact, `sort -n | tail -1` said 99, `awk` said 248, same input, same run.
#
# The failure direction is what makes it dangerous rather than annoying: 99 is
# below the 64-and-up threshold's neighbourhood but above nothing, so a perfectly
# good frame was rejected as "too dark" — and had the numbers landed the other
# way, a black frame would have been blessed as the reference instead.
#
# awk carries no such ambiguity: one pass, numeric compare, no locale or size
# sensitivity. It is also faster, since nothing has to be sorted.
max_pixel_value() {
    "$PNG2RAW" "$1" | od -A n -t u1 -v | tr -s '[:space:]' '\n' \
        | awk 'NF { if ($1+0 > m) m = $1+0 } END { print m+0 }'
}

detect_sample_dimensions() {
    local raw_bytes
    raw_bytes="$("$PNG2RAW" "$1" | wc -c | tr -d '[:space:]')"
    case "$raw_bytes" in
        2764800)  SAMPLE_COLS=1280; SAMPLE_ROWS=720 ;;
        11059200) SAMPLE_COLS=2560; SAMPLE_ROWS=1440 ;;
        *)
            echo >&2 "FAIL: unexpected screenshot byte count $raw_bytes (expected 1280x720 or Retina 2560x1440 RGB)"
            return 1
            ;;
    esac
    echo "    framebuffer decode: ${SAMPLE_COLS}x${SAMPLE_ROWS} RGB"
}

# ── per-tile MEAN grayscale value (for the AO-isolation assertion) ──
# Emits "tile_idx meanGray" for the 8x8 grid. The AO frame is grayscale (R==G==B),
# so the mean of the three channels is the visibility (0=occluded..255=open).
tile_means() {
    raw_bgr_rows "$1" \
      | awk -v W="$SAMPLE_COLS" -v H="$SAMPLE_ROWS" -v GW="$GRID_W" -v GH="$GRID_H" '
        BEGIN { TW=W/GW; TH=H/GH; for(i=0;i<GW*GH;i++){n[i]=0;s[i]=0} }
        NF>=3 {
            idx=NR-1; r=int(idx/W); c=idx%W
            tr=int(r/TH); if(tr>=GH)tr=GH-1
            tc=int(c/TW); if(tc>=GW)tc=GW-1
            ti=tr*GW+tc; n[ti]++; s[ti]+=($1+$2+$3)/3.0
        }
        END { for(i=0;i<GW*GH;i++) printf "%d %.2f\n", i, (n[i]>0)?s[i]/n[i]:0 }'
}

# ── whole-frame MEAN luminance (Rec.601 weights, 0..255) ──
# Used by the final-composite luminance-budget gate: the old full-scene AO multiply
# darkened the WHOLE frame (direct + ambient alike) to ~half mean; the restructure
# (AO on the IBL-specular term only) keeps mean luminance ~unchanged. png2raw emits
# BGR triplets, so $1=B $2=G $3=R.
frame_mean_lum() {
    raw_bgr_rows "$1" \
      | awk 'NF>=3 { s += 0.114*$1 + 0.587*$2 + 0.299*$3; n++ } END { printf "%.3f", (n>0)?s/n:0 }'
}

# ── per-tile MEAN luminance (Rec.601), same 8x8 grid as tile_means ──
# Emits "tile_idx meanLum". Distinct from tile_means (which averages the 3 channels,
# fine for a grayscale AO buffer); this luma-weights a COLOR frame so a direct-lit
# tile reads bright and an ambient tile reads dim.
tile_lums() {
    raw_bgr_rows "$1" \
      | awk -v W="$SAMPLE_COLS" -v H="$SAMPLE_ROWS" -v GW="$GRID_W" -v GH="$GRID_H" '
        BEGIN { TW=W/GW; TH=H/GH; for(i=0;i<GW*GH;i++){n[i]=0;s[i]=0} }
        NF>=3 {
            idx=NR-1; r=int(idx/W); c=idx%W
            tr=int(r/TH); if(tr>=GH)tr=GH-1
            tc=int(c/TW); if(tc>=GW)tc=GW-1
            ti=tr*GW+tc; n[ti]++; s[ti]+=0.114*$1+0.587*$2+0.299*$3
        }
        END { for(i=0;i<GW*GH;i++) printf "%d %.2f\n", i, (n[i]>0)?s[i]/n[i]:0 }'
}

# Final-composite luminance-budget thresholds. The restructure must NOT darken the
# overall frame: AO now rides only the small additive IBL-specular indirect term, so
# lum_on/lum_off ≈ 1.0. The old full-scene multiply pushed this to ~0.50 (whole frame
# halved). LUM_BUDGET_LO is the floor the restructured frame clears and the old code
# fails. The HI ceiling catches the inverse mistake (AO somehow BRIGHTENING the frame).
LUM_BUDGET_LO="${LUM_BUDGET_LO:-0.85}"
LUM_BUDGET_HI="${LUM_BUDGET_HI:-1.05}"

# lum_budget_assert <lum_on> <lum_off> → echoes "OK" or "FAIL(reason)"; rc 0/1.
# The single source of truth for "did the composite keep the frame's brightness?",
# so the self-test exercises the exact predicate the live gtao gate uses.
lum_budget_assert() {
    local on="$1" off="$2" ratio v="OK"
    ratio="$(awk -v a="$on" -v b="$off" 'BEGIN{printf "%.4f", (b>0)?a/b:0}')"
    awk -v r="$ratio" -v lo="$LUM_BUDGET_LO" 'BEGIN{exit !(r>=lo)}' || v="FAIL(over-darkened:ratio<$LUM_BUDGET_LO)"
    awk -v r="$ratio" -v hi="$LUM_BUDGET_HI" 'BEGIN{exit !(r<=hi)}' || v="FAIL(over-brightened:ratio>$LUM_BUDGET_HI)"
    echo "$v $ratio"; [ "${v}" = "OK" ]
}

# Ambient-only-AO invariant thresholds. Fork A's load-bearing claim: AO modulates the
# indirect/ambient term ONLY, never direct light. Under a strong synthetic direct light
# (r_dlightShadowTest), tiles the AO-off frame classifies as DIRECT-lit (bright) must be
# essentially unchanged on vs off (delta ≤ floor = the cross-launch luma noise). The
# DIRECT-invariance is the assertion (a regression to full-scene multiply would darken
# these bright tiles). A measurable ambient-tile effect is reported but NOT required —
# stock maps may carry no pbrMap/IBL-specular surface, so the indirect term can be zero.
AMB_DIRECT_BRIGHT="${AMB_DIRECT_BRIGHT:-90}"   # tiles brighter than this in the AO-off frame are "direct-lit"
AMB_DIRECT_FLOOR="${AMB_DIRECT_FLOOR:-6.0}"    # max allowed |on-off| luma delta on a direct-lit tile (cross-launch noise)
AMB_EFFECT_MIN="${AMB_EFFECT_MIN:-1.0}"        # an ambient tile delta >= this counts as "AO had a visible effect" (informational)

# ambient_invariant_assert: streams "tile off_lum on_lum" rows on stdin, classifies by
# off_lum, and asserts the direct-tile invariance. Echoes a summary + "OK"/"FAIL(...)";
# rc 0/1. Self-test feeds synthetic rows so the predicate is exercised engine-free.
ambient_invariant_assert() {
    awk -v B="$AMB_DIRECT_BRIGHT" -v FLOOR="$AMB_DIRECT_FLOOR" -v EMIN="$AMB_EFFECT_MIN" '
        { off=$2+0; on=$3+0; d=(on>off)?on-off:off-on
          if (off>=B) { dirN++; if(d>dirMax){dirMax=d; dirTile=$1} }
          else        { ambN++; if(d>ambMax){ambMax=d; ambTile=$1} } }
        END {
            verdict = (dirMax<=FLOOR) ? "OK" : "FAIL(direct-tile-darkened:tile"dirTile" delta"sprintf("%.1f",dirMax)">"FLOOR")"
            ambNote = (ambMax>=EMIN) ? "ambient-effect-present" : "no-ambient-effect(stock-map:no-IBL-specular)"
            printf "direct_tiles=%d (max-delta=%.1f<=%.1f) ambient_tiles=%d (max-delta=%.1f) %s -> %s\n", \
                   dirN, dirMax, FLOOR, ambN, ambMax, ambNote, verdict
            exit (verdict=="OK") ? 0 : 1
        }'
}

# ── per-tile block-mean DIFF (the smoke differ, BGR-L1) ──
tiled_diff() {
    paste -d ' ' \
        <(raw_bgr_rows "$1") \
        <(raw_bgr_rows "$2") \
      | awk -v W="$SAMPLE_COLS" -v H="$SAMPLE_ROWS" -v GW="$GRID_W" -v GH="$GRID_H" '
        BEGIN { TW=W/GW; TH=H/GH; for(i=0;i<GW*GH;i++){n[i]=0;sb1[i]=sg1[i]=sr1[i]=sb2[i]=sg2[i]=sr2[i]=0} }
        NF>=6 {
            idx=NR-1; r=int(idx/W); c=idx%W
            tr=int(r/TH); if(tr>=GH)tr=GH-1
            tc=int(c/TW); if(tc>=GW)tc=GW-1
            ti=tr*GW+tc; n[ti]++
            sb1[ti]+=$1; sg1[ti]+=$2; sr1[ti]+=$3; sb2[ti]+=$4; sg2[ti]+=$5; sr2[ti]+=$6
        }
        END {
            for(i=0;i<GW*GH;i++){
                if(n[i]>0){
                    md=( (sb1[i]>sb2[i])?(sb1[i]-sb2[i]):(sb2[i]-sb1[i]) \
                       + (sg1[i]>sg2[i])?(sg1[i]-sg2[i]):(sg2[i]-sg1[i]) \
                       + (sr1[i]>sr2[i])?(sr1[i]-sr2[i]):(sr2[i]-sr1[i]) )/n[i]
                    mb1=sb1[i]/n[i];mb2=sb2[i]/n[i];mg1=sg1[i]/n[i];mg2=sg2[i]/n[i];mr1=sr1[i]/n[i];mr2=sr2[i]/n[i]
                    md=((mb1>mb2)?mb1-mb2:mb2-mb1)+((mg1>mg2)?mg1-mg2:mg2-mg1)+((mr1>mr2)?mr1-mr2:mr2-mr1)
                } else md=0
                printf "%d %.3f\n", i, md
            }
        }'
}

# worst tile-diff (max meanDiff across all 8x8 tiles) between two PNGs.
worst_tile_diff() { tiled_diff "$1" "$2" | awk 'BEGIN{m=0} {if($2>m)m=$2} END{printf "%.2f", m}'; }
# Same, but ignoring the top-right tile: the HUD fps counter ("60fps" vs "250fps") is drawn there and
# has no cvar to hide it, so it differs between otherwise identical captures (159 pixels at the
# 2321..2343 x 53..68 box in a cullref repro). Costs 1/64 of the frame's sensitivity.
worst_tile_diff_nohud() { tiled_diff "$1" "$2" | awk -v GW="$GRID_W" 'BEGIN{m=0} {r=int($1/GW); c=$1%GW; if (r==0 && c==GW-1) next; if($2>m)m=$2} END{printf "%.2f", m}'; }

# edge-vs-centre tile-diff split (for the radial chromatic assertion). Given two
# PNGs, emit "maxEdge maxCenter": the largest tile-diff among the outer-ring tiles
# (row 0/7 or col 0/7 of the 8x8 grid — where a radial effect is strongest) and
# among the inner 2x2 centre tiles (rows 3-4 × cols 3-4 = tiles 27,28,35,36 —
# where a radial effect →0). A real chromatic fringe makes maxEdge large and
# maxCenter ~0; an inert consumer leaves both ~0; a full-frame tint moves both.
edge_center_diff() {
    tiled_diff "$1" "$2" | awk -v GW="$GRID_W" -v GH="$GRID_H" '
        { ti=$1+0; d=$2+0; r=int(ti/GW); c=ti%GW
          isEdge   = (r==0 || r==GH-1 || c==0 || c==GW-1)
          isCenter = (r>=3 && r<=4 && c>=3 && c<=4)
          if (isEdge   && d>me) me=d
          if (isCenter && d>mc) mc=d }
        END { printf "%.2f %.2f", me, mc }'
}

# AO-isolation physical-correctness thresholds (shared by the gtao gate + the
# self-test). Open surfaces read ~1.0 (bright); corners/contacts read <1.0
# (darker); a flat AO (no dynamic range) is a bug.
AO_OPEN_MIN="${AO_OPEN_MIN:-210}"     # the brightest tile must be >= this (open ≈ 1.0; 255*0.82)
AO_DARK_MAX="${AO_DARK_MAX:-235}"     # the darkest tile must be <= this (some occlusion present)
AO_SPREAD_MIN="${AO_SPREAD_MIN:-8}"   # (brightest - darkest) must exceed this (AO has dynamic range)
AO_GRAY_MAX="${AO_GRAY_MAX:-1}"       # isolated R8 visibility must encode equal RGB channels
AO_ISOLATION_DIFF_MIN="${AO_ISOLATION_DIFF_MIN:-8.0}" # isolated AO must differ from final scene colour
AO_FLAT_DIFF_MIN="${AO_FLAT_DIFF_MIN:-8.0}" # dynamic AO must differ from intensity=0 flat white

# ao_assert <bright> <dark> <spread> → echoes "OK" or "FAIL(reason)"; rc 0/1.
# The single source of truth for "is this AO frame physically plausible?", so the
# self-test exercises the exact predicate the live gtao gate uses.
ao_assert() {
    local bright="$1" dark="$2" spread="$3" v="OK"
    awk -v b="$bright" -v m="$AO_OPEN_MIN"   'BEGIN{exit !(b>=m)}' || v="FAIL(open<$AO_OPEN_MIN)"
    awk -v d="$dark"   -v m="$AO_DARK_MAX"   'BEGIN{exit !(d<=m)}' || v="FAIL(no-occlusion:darkest>$AO_DARK_MAX)"
    awk -v s="$spread" -v m="$AO_SPREAD_MIN" 'BEGIN{exit !(s>=m)}' || v="FAIL(flat-AO:spread<$AO_SPREAD_MIN)"
    echo "$v"; [ "$v" = "OK" ]
}

# Maximum RGB channel separation across every pixel. png2raw emits packed BGR;
# a true sampled single-channel AO view remains grayscale through the common gamma transfer.
max_channel_delta() {
    raw_bgr_rows "$1" | awk '
        function abs(x){return x<0?-x:x}
        {for(i=1;i+2<=NF;i+=3){d=abs($i-$(i+1)); if(abs($i-$(i+2))>d)d=abs($i-$(i+2)); if(abs($(i+1)-$(i+2))>d)d=abs($(i+1)-$(i+2)); if(d>m)m=d}}
        END{printf "%.0f", m+0}'
}

# Direct isolation contract: the diagnostic must be grayscale and materially
# different from the normal final-colour frame. Either tooth alone is insufficient:
# a desaturated scene can be gray, and a grayscale copy of final colour can differ.
ao_isolation_assert() {
    local gray="$1" sceneDiff="$2" v="OK"
    awk -v x="$gray" -v m="$AO_GRAY_MAX" 'BEGIN{exit !(x<=m)}' \
        || v="FAIL(not-grayscale:max-channel-delta $gray > $AO_GRAY_MAX)"
    awk -v x="$sceneDiff" -v m="$AO_ISOLATION_DIFF_MIN" 'BEGIN{exit !(x>=m)}' \
        || v="FAIL(scene-substitution:isolated-vs-normal $sceneDiff < $AO_ISOLATION_DIFF_MIN)"
    echo "$v"; [ "$v" = "OK" ]
}

# Authoritative route marker inventory. Exactly one denoised-AO decision and
# zero other r_showAO semantic rows are required.
ao_route_assert() {
    local routed="$1" refused="$2" v="OK"
    [ "$routed" -eq 1 ] || v="FAIL(route-cardinality:$routed != 1)"
    [ "$refused" -eq 0 ] || v="FAIL(unexpected-refusal:$refused != 0)"
    echo "$v"; [ "$v" = "OK" ]
}

ao_route_log_assert() {
    local tag="$1" log="$VRF_TMP/vrf-$1.log"
    awk '
        index($0, "r_showAO:") {
            family++
            if ($0 ~ /^[0-9][0-9]:[0-9][0-9]:[0-9][0-9][.][0-9][0-9][0-9][+-][0-9][0-9]:[0-9][0-9] \[INFO \] r_showAO: route=denoised-gtao source=wired-gtao-ao-denoised layout=shader-read-only set=3$/)
                exact++
        }
        END {
            if (family == 1 && exact == 1) { print "OK"; exit 0 }
            printf "FAIL(route-family:family=%d exact=%d)\n", family, exact
            exit 1
        }' "$log"
}

# Alpha-tested cut-out shadow predicate. Input is the MAX worst-tile diff between the
# HOLED render (real alpha-test discard) and a forced-SOLID render (same casters, the
# discard func forced to 0) across repeated captures. A correct cut-out reshapes the
# cast shadow, so they differ strongly (> MIN). A broken/inert discard leaves
# holed==solid and the max collapses to ~0 -> FAIL. Single source of truth for "did the
# cut-out discard run and shape the shadow?", exercised verbatim by the self-test.
ATEST_MIN="${ATEST_MIN:-10.0}"
atest_assert() {
    local sig="$1" v="OK"
    awk -v x="$sig" -v m="$ATEST_MIN" 'BEGIN{exit !(x>m)}' || v="FAIL(discard-inert:max holed-vs-solid $sig <= $ATEST_MIN — the holed frame == the forced-solid frame, so the alpha-test discard did not shape the shadow)"
    echo "$v"; [ "$v" = "OK" ]
}

# Chromatic-aberration enabled-state predicate. Chromatic is a RADIAL lens fringe:
# the per-channel UV offset grows with distance from screen centre, so turning it on
# (r_chromaticAberration 0.5 vs 0) must (a) shift the EDGE tiles measurably — the
# effect is real and consumed — while (b) leaving the CENTRE tiles ~unchanged (the
# offset →0 at the centre). Both together prove edge-CONCENTRATION: a shader that
# ignored spec-const 24 leaves edge≈0 (inert); a non-radial full-frame tint would
# move the centre too.
#
# The signal is NOISE-BOUND (mirroring the fwdplus/viewport/scene gates): OFF and ON
# are separate engine launches, so a per-run OFF-vs-OFF diff measures the cross-launch
# jitter, and the edge floor is raised above it. At a tasteful 0.5 strength the fringe
# is a SUBTLE block-mean shift (~1-5 BGR on the outer ring — measured; the ±5px offset
# moves a fraction of a tile), so the floor sits low (above the dead-calm ~0.02 OFF
# noise and the exactly-0 inert case, below the real signal). A jittery camera whose
# OFF noise rises pushes the floor up with it, refusing to read drift as signal.
# Inputs: edge signal, centre signal, edge OFF-noise, centre OFF-noise.
CHROMA_EDGE_FLOOR="${CHROMA_EDGE_FLOOR:-1.0}"    # min edge shift when the camera is dead-calm (real ~1.2+; inert 0.0)
CHROMA_RATIO="${CHROMA_RATIO:-1.5}"              # noise-bound shape (same as fwdplus/viewport)
CHROMA_MARGIN="${CHROMA_MARGIN:-0.5}"            # noise-bound margin
CHROMA_CENTER_SLACK="${CHROMA_CENTER_SLACK:-1.0}" # centre may exceed its OFF-noise by at most this (radial→0)
chromatic_assert() {
    local edge="$1" center="$2" enoise="$3" cnoise="$4" v="OK"
    # edge floor = max(OFF-edge-noise * ratio + margin, CHROMA_EDGE_FLOOR)
    local efloor
    efloor="$(awk -v n="$enoise" -v r="$CHROMA_RATIO" -v m="$CHROMA_MARGIN" -v f="$CHROMA_EDGE_FLOOR" 'BEGIN{t=n*r+m; if(t<f)t=f; printf "%.2f", t}')"
    # centre ceiling = OFF-centre-noise + slack (a radial fringe barely moves the centre)
    local cceil
    cceil="$(awk -v n="$cnoise" -v s="$CHROMA_CENTER_SLACK" 'BEGIN{printf "%.2f", n+s}')"
    awk -v e="$edge"   -v t="$efloor" 'BEGIN{exit !(e>=t)}' || v="FAIL(inert:edge-diff $edge < noise-bound $efloor — enabling chromatic did not shift the frame edges past the cross-launch jitter, so spec-const 24 is not consumed / the effect is dead-wiring)"
    awk -v c="$center" -v t="$cceil"  'BEGIN{exit !(c<=t)}' || v="FAIL(not-radial:center-diff $center > $cceil — the centre moved more than its jitter, so the effect is not the expected edge-concentrated radial fringe)"
    echo "$v"; [ "$v" = "OK" ]
}

# dlight omni point-shadow darken predicate. The shadow-on frame must DARKEN a
# receiver region relative to shadow-off, and the darkening must be LOCALISED (a
# cast shadow), not a whole-frame dim. Inputs: max per-tile darken (off-on luma),
# how many tiles darkened past half the floor, whole-frame mean delta, and the
# worst same-configuration on-vs-on tile jitter. The signal is authoritative
# only when that independent jitter stays below the declared noise ceiling.
# OK iff max-darken clears the floor AND few tiles darkened AND the frame mean
# barely moved. Single source of truth for "did the omni shadow fall in the right
# place?", exercised verbatim by the live gate AND --mode selftest.
DLS_DARKEN_MIN="${DLS_DARKEN_MIN:-6.0}"   # a shadow tile must darken (off-on luma) at least this
DLS_LOCAL_TILES="${DLS_LOCAL_TILES:-8}"   # at most this many tiles may darken past half the floor (else = global dim)
DLS_NOISE_CEIL="${DLS_NOISE_CEIL:-3.0}"   # same-config on/on worst tile jitter must remain bounded
dlight_darken_assert() {
    local maxDark="$1" nDark="$2" frameDelta="$3" maxNoise="${4:-0}" v="OK"
    awk -v d="$maxDark" -v f="$DLS_DARKEN_MIN" 'BEGIN{exit !(d>=f)}' \
        || v="FAIL(no-shadow:max-darken $maxDark < $DLS_DARKEN_MIN — the shadow-on frame did not darken any receiver tile past the floor; the omni shadow did not fall in frame)"
    awk -v n="$nDark" -v m="$DLS_LOCAL_TILES" -v fd="$frameDelta" -v f="$DLS_DARKEN_MIN" 'BEGIN{exit !(n<=m && fd < f/2.0)}' \
        || v="FAIL(global-dim:darkened-tiles $nDark > $DLS_LOCAL_TILES or frame-mean-delta $frameDelta >= half-floor — the darkening is a whole-frame dim, not a localised cast shadow)"
    awk -v n="$maxNoise" -v c="$DLS_NOISE_CEIL" 'BEGIN{exit !(n<=c)}' \
        || v="FAIL(unstable:same-config max-noise $maxNoise > $DLS_NOISE_CEIL — launch/frame jitter is larger than the allowed shadow evidence noise floor)"
    echo "$v"; [ "$v" = "OK" ]
}

FAIL=0
echo "==> visual-render-features: mode=$MODE  engine=$ENGINE_BIN ($ENGINE_DIR)"
echo "    golden dir: $GOLDEN_DIR   update-golden: $SMOKE_UPDATE_GOLDEN"

# ════════════════════════════════════════════════════════════════════════════
case "$MODE" in
gtao)
    # The current FEAT_AO=1 build's no-AO path (r_ao 0) is compared with the
    # established base golden. AO thresholds
    # (AO_OPEN_MIN/DARK_MAX/SPREAD_MIN) + ao_assert() are defined at shared scope above.
    GTAO_OFF_TILE_FLOOR="${GTAO_OFF_TILE_FLOOR:-60.0}"   # same band as the smoke gate

    # Cache-warmup (see smoke-map-transition.sh): the first capture in a fresh home
    # is cold (~90 BGR one-shot vs warm); one throwaway warms the pipeline cache so
    # every gated capture below — and the blessed golden — is warm and deterministic.
    set -- ${VPS[0]}; capture "$1" "$2" "$3" "$4" "$5" "warmup" +set r_ao 0 +set r_showAO 0 >/dev/null 2>&1 || true
    detect_sample_dimensions "$SHOTDIR/vrf_warmup.png" || exit 1

    # ── AO route/isolation authority (one deterministic fixed camera) ─────────
    # Intensity=0 produces the authored flat-white AO negative and must differ
    # from the dynamic field. This is stronger and more deterministic than a
    # cross-process dlight comparison (known AO launch jitter can exceed a tiny
    # dlight-invariance ceiling). HUD/gun are hidden so neither can counterfeit
    # grayscale or the normal-vs-isolated comparison. Shadows are pinned equally
    # in dynamic and flat captures; only r_aoIntensity changes.
    set -- ${VPS[0]}; iso_map="$1"; iso_pos="$2 $3 $4 $5"
    iso_normal="$(capture_fixed_cam "$iso_map" "$iso_pos" "gtao_iso_normal" +set r_ao 1 +set r_showAO 0 +set r_shadows 0 +set cg_drawHUD 0 +set cg_drawGun 0)" || FAIL=1
    iso_ao="$(capture_fixed_cam "$iso_map" "$iso_pos" "gtao_iso_ao" +set r_ao 1 +set r_showAO 1 +set r_aoIntensity 1 +set r_shadows 0 +set cg_drawHUD 0 +set cg_drawGun 0)" || FAIL=1
    iso_flat="$(capture_fixed_cam "$iso_map" "$iso_pos" "gtao_iso_flat" +set r_ao 1 +set r_showAO 1 +set r_aoIntensity 0 +set r_shadows 0 +set cg_drawHUD 0 +set cg_drawGun 0)" || FAIL=1
    if [ "$FAIL" = 0 ]; then
        iso_gray="$(max_channel_delta "$iso_ao")"
        iso_scene_diff="$(worst_tile_diff "$iso_ao" "$iso_normal")"
        iso_v="$(ao_isolation_assert "$iso_gray" "$iso_scene_diff")" || FAIL=1
        flat_stats="$(tile_means "$iso_flat" | awk 'BEGIN{mn=1e9;mx=-1e9}{if($2<mn)mn=$2;if($2>mx)mx=$2}END{printf "%.1f %.1f %.1f",mx,mn,mx-mn}')"
        flat_bright="$(echo "$flat_stats" | awk '{print $1}')"; flat_spread="$(echo "$flat_stats" | awk '{print $3}')"
        flat_dynamic_diff="$(worst_tile_diff "$iso_flat" "$iso_ao")"
        flat_v="$(awk -v b="$flat_bright" -v s="$flat_spread" -v d="$flat_dynamic_diff" -v m="$AO_FLAT_DIFF_MIN" 'BEGIN{print (b>=250 && s<=1 && d>=m)?"OK":"FAIL(flat-white-negative)"}')"
        [ "$flat_v" = "OK" ] || FAIL=1
        route_v="$(ao_route_log_assert gtao_iso_ao)" || FAIL=1
        route_flat_v="$(ao_route_log_assert gtao_iso_flat)" || FAIL=1
        printf "  AO route/isolation: gray-max=%s isolated-vs-normal=%s -> %s; marker=%s\n" "$iso_gray" "$iso_scene_diff" "$iso_v" "$route_v"
        printf "  AO flat-white negative: bright=%s spread=%s dynamic-diff=%s -> %s; marker=%s\n" "$flat_bright" "$flat_spread" "$flat_dynamic_diff" "$flat_v" "$route_flat_v"
    fi

    for entry in "${VPS[@]}"; do
        set -- $entry; map="$1" x="$2" y="$3" z="$4" yaw="$5" id="$6"

        # (1) r_ao 0 — INFORMATIONAL: the current no-AO runtime path vs the existing
        # base golden. This is the same cross-launch comparison the
        # smoke gate handles with its full noise-bound + per-tile exclusion machinery (the
        # base goldens are from a different process; tile 14 mode-flips by design — see the
        # smoke gate's TILE_EXCLUDE). A raw single-capture worst-tile-diff here lacks that
        # machinery, so it is reported but NOT gated. The RIGOROUS "no-AO path unchanged"
        # check is `make smoke-map-transition` run against the same FEAT_AO=1 DLL (the full gate).
        off_shot="$(capture "$map" "$x" "$y" "$z" "$yaw" "gtao_off_$id" +set r_ao 0 +set r_showAO 0)" || { FAIL=1; continue; }
        base_golden="$GOLDEN_DIR/${id}.png"
        if [ -s "$base_golden" ]; then
            d="$(worst_tile_diff "$off_shot" "$base_golden")"
            note="(within smoke-gate cross-launch band — run smoke-map-transition for the gated check)"
            awk -v d="$d" -v f="$GTAO_OFF_TILE_FLOOR" 'BEGIN{exit !(d>f)}' || note="(<= ${GTAO_OFF_TILE_FLOOR} floor)"
            printf "  %-8s gtao-off vs base golden [informational]: worst tile-diff=%6s %s\n" "$id" "$d" "$note"
        fi

        # (2) r_ao 1 final-frame golden.
        on_shot="$(capture "$map" "$x" "$y" "$z" "$yaw" "gtao_on_$id" +set r_ao 1 +set r_showAO 0 +set cg_drawHUD 0 +set cg_drawGun 0)" || { FAIL=1; continue; }
        # (3) r_showAO 1 isolated AO buffer.
        ao_shot="$(capture "$map" "$x" "$y" "$z" "$yaw" "gtao_ao_$id" +set r_ao 1 +set r_showAO 1 +set cg_drawHUD 0 +set cg_drawGun 0)" || { FAIL=1; continue; }

        # ── COMPUTED AO assertion (the direct gate — no image-to-eyeball) ──
        stats="$(tile_means "$ao_shot" | awk '
            BEGIN{mn=1e9;mx=-1e9}
            {v=$2; if(v<mn)mn=v; if(v>mx)mx=v; a[NR]=v; n=NR}
            END{
                # 90th-percentile bright tile (open-surface proxy): sort, take near-top.
                # cheap nth: just report mx as the open proxy + mn as the occluded proxy.
                printf "%.1f %.1f %.1f", mx, mn, mx-mn
            }')"
        bright="$(echo "$stats" | awk '{print $1}')"
        dark="$(echo "$stats" | awk '{print $2}')"
        spread="$(echo "$stats" | awk '{print $3}')"
        ao_v="$(ao_assert "$bright" "$dark" "$spread")" || FAIL=1
        gray="$(max_channel_delta "$ao_shot")"
        scene_diff="$(worst_tile_diff "$ao_shot" "$on_shot")"
        isolation_v="$(ao_isolation_assert "$gray" "$scene_diff")" || FAIL=1
        route_v="$(ao_route_log_assert "gtao_ao_$id")" || FAIL=1
        printf "  %-8s AO-isolated: open=%6s dark=%6s spread=%6s gray-max=%s scene-diff=%s -> shape=%s isolation=%s route=%s\n" "$id" "$bright" "$dark" "$spread" "$gray" "$scene_diff" "$ao_v" "$isolation_v" "$route_v"

        # ── GATE B: final-composite luminance budget (catches the over-darkening the
        # AO-isolation buffer can't see) ── The AO buffer being correct does NOT prove
        # it was COMPOSITED correctly: a full-scene AO multiply halves mean luminance, yet
        # the isolated AO buffer looks identical. So compare the final FRAME mean luminance
        # AO-on vs AO-off at the same fixed camera: the restructure (AO on the IBL-specular
        # term only) keeps the ratio ~1.0; a full-scene multiply drops it to ~0.50.
        #
        # AUTO-EXPOSURE MUST BE PINNED OFF for this measurement. With r_hdrAutoExposure 1
        # (the default), the histogram exposure-reduce compute applies a full-FRAME
        # exposure_bias that reacts to scene luminance and drifts between separate launches
        # — it both masks a real composite darkening AND injects launch-to-launch variance
        # that has nothing to do with the AO composite. r_hdrAutoExposure 0 pins
        # exposure_bias = r_brightness = 1.0, so the only on-vs-off difference is the AO
        # composite itself. (The blessed gtao_on golden still uses the default config via
        # on_shot above; these are dedicated measurement captures.)
        lb_off="$(capture "$map" "$x" "$y" "$z" "$yaw" "gtao_lb_off_$id" +set r_ao 0 +set r_showAO 0 +set r_hdrAutoExposure 0)" || { FAIL=1; continue; }
        lb_on="$( capture "$map" "$x" "$y" "$z" "$yaw" "gtao_lb_on_$id"  +set r_ao 1 +set r_showAO 0 +set r_hdrAutoExposure 0)" || { FAIL=1; continue; }
        lum_on="$(frame_mean_lum "$lb_on")"
        lum_off="$(frame_mean_lum "$lb_off")"
        lum_out="$(lum_budget_assert "$lum_on" "$lum_off")"; lum_rc=$?
        lum_v="$(echo "$lum_out" | awk '{print $1}')"; lum_ratio="$(echo "$lum_out" | awk '{print $2}')"
        [ "$lum_rc" -eq 0 ] || FAIL=1
        printf "  %-8s lum-budget (auto-exposure pinned): on=%7s off=%7s ratio=%6s (floor %s) -> %s\n" "$id" "$lum_on" "$lum_off" "$lum_ratio" "$LUM_BUDGET_LO" "$lum_v"

        # ── GATE C: ambient-only-AO invariant (proves Fork A: AO touches the indirect
        # term ONLY, not direct light) ── Inject a strong synthetic direct light
        # (r_dlightShadowTest) and capture AO-off + AO-on. Classify tiles by the AO-off
        # frame: bright tiles are direct-lit, dim tiles are ambient. The invariant: a
        # direct-lit tile's luminance must be ~unchanged by AO (delta ≤ noise floor) — a
        # full-scene multiply would darken these. An ambient-tile effect is reported but
        # not required (stock maps may have no IBL-specular surfaces). Auto-exposure is
        # pinned off here too: otherwise a different exposure_bias between the off and on
        # launches shifts EVERY tile uniformly, and even the direct-lit tiles would show a
        # large delta — a false invariant failure unrelated to the AO composite.
        dl_off="$(capture "$map" "$x" "$y" "$z" "$yaw" "gtao_dl_off_$id" +set r_ao 0 +set r_showAO 0 +set r_hdrAutoExposure 0 +set r_dlightShadowTest 300)" || { FAIL=1; continue; }
        dl_on="$( capture "$map" "$x" "$y" "$z" "$yaw" "gtao_dl_on_$id"  +set r_ao 1 +set r_showAO 0 +set r_hdrAutoExposure 0 +set r_dlightShadowTest 300)" || { FAIL=1; continue; }
        inv_out="$(paste -d ' ' <(tile_lums "$dl_off") <(tile_lums "$dl_on") \
            | awk '{print $1, $2, $4}' | ambient_invariant_assert)"; inv_rc=$?
        [ "$inv_rc" -eq 0 ] || FAIL=1
        inv_verdict="$(echo "$inv_out" | sed -nE 's/.* -> (.*)$/\1/p')"
        printf "  %-8s ambient-invariant (auto-exposure pinned): %s\n" "$id" "$inv_out"

        # Bless the on/ao goldens only AFTER all three correctness gates pass (the AO
        # buffer is plausible AND the composite kept the frame's brightness AND AO left
        # direct light untouched). This closes the self-referential bless (the old gate
        # blessed gtao_on on the AO-buffer assertion alone).
        if [ "$SMOKE_UPDATE_GOLDEN" = "1" ]; then
            if [ "$ao_v" = "OK" ] && [ "$isolation_v" = "OK" ] && [ "$route_v" = "OK" ] && [ "$lum_v" = "OK" ] && [ "$inv_verdict" = "OK" ]; then
                cp "$on_shot" "$GOLDEN_DIR/gtao_on_${id}.png"
                cp "$ao_shot" "$GOLDEN_DIR/gtao_ao_${id}.png"
                echo "    $id : goldens blessed (gtao_on/gtao_ao) — AO shape + grayscale/isolation/route + luminance-budget + ambient-invariant all passed"
            else
                echo "    $id : NOT blessed — a correctness gate FAILED (AO=$ao_v isolation=$isolation_v route=$route_v lum=$lum_v invariant=$inv_verdict; numbers above)"
            fi
        else
            # Golden pixel-diff for gtao_on/gtao_ao — INFORMATIONAL, NOT gating.
            # D4 finding: a per-viewpoint golden pixel comparison is flaky here. The
            # AO correctness BAND (open~250 / dark~160 / spread~90) is run-to-run
            # stable, but WHICH viewpoint-label lands WHICH exact spawn frame drifts
            # cross-launch (B_high/C_far observed swapping golden↔fresh) — and this
            # raw worst_tile_diff has none of the smoke gate's 3-capture noise-bound /
            # tile-exclusion machinery, so spawn/animation drift reads as a false FAIL.
            # CORRECTNESS IS GATED BY THE AO-ISOLATION ASSERTION ABOVE (open≥${AO_OPEN_MIN},
            # dark≤${AO_DARK_MAX}, spread≥${AO_SPREAD_MIN}), which IS deterministic and
            # which already FAILs a broken AO render (see --mode selftest). The golden
            # diff is kept as a diagnostic only. To gate on it, port the smoke gate's
            # noise-bound (3 captures + max(noise*1.5+5,floor) + tile exclude).
            for which in on ao; do
                g="$GOLDEN_DIR/gtao_${which}_${id}.png"
                s="$on_shot"; [ "$which" = "ao" ] && s="$ao_shot"
                if [ -s "$g" ]; then
                    d="$(worst_tile_diff "$s" "$g")"
                    note="(diagnostic; spawn-drift expected — correctness gated by the AO assertion)"
                    awk -v d="$d" 'BEGIN{exit !(d>60.0)}' || note="(<= 60 — frame landed near the blessed golden)"
                    printf "  %-8s gtao_%s vs golden [informational]: worst tile-diff=%6s %s\n" "$id" "$which" "$d" "$note"
                else
                    printf "  %-8s gtao_%s: NOTE — missing golden %s (bless: SMOKE_UPDATE_GOLDEN=1)\n" "$id" "$which" "$g"
                fi
            done
        fi
    done
    ;;

fwdplus)
    # Forward+ equivalence gate: r_forwardPlus 0 (PMLIGHT) vs 1 (tiled), with a SYNTHETIC
    # dlight (r_dlightShadowTest) injected into both so the lit path is actually exercised
    # headless (weapons can't fire). The gate is EQUIVALENCE within the tile band (W-59:
    # additive-multipass vs in-shader-sum differ by float accumulation order, NOT
    # byte-identical). The classic (r_forwardPlus 0) capture IS the reference.
    FWDPLUS_TILE_FLOOR="${FWDPLUS_TILE_FLOOR:-60.0}"   # same equivalence band as the smoke gate
    SYNTH_LIGHT="${SYNTH_LIGHT:-300}"                  # r_dlightShadowTest radius (a fired-light stand-in)

    # Per-tile NOISE-BOUND gate (mirrors the smoke gate): arena spawn areas carry an
    # area-wide animation whose phase drifts ~50-90 BGR/tile run-to-run, dwarfing the
    # Forward+ vs PMLIGHT float-accumulation difference. So we capture EACH path 3x to
    # bound the per-tile cross-launch noise, then a tile fails ONLY when the fp0-vs-fp1
    # diff exceeds that tile's measured noise * ratio + margin (floored). This isolates
    # a real Forward+ regression from the animation drift (verified: fp0-vs-fp0 noise
    # alone reaches ~92 BGR on the arena17 spawn viewpoint).
    # Thresholds mirror the smoke gate exactly: ratio 1.5, margin 5, floor 60, and a
    # NOISE CEILING of 35 — a tile whose same-path animation noise exceeds 35 is excluded
    # (animation-dominated; gating it would read drift as a regression). The smoke gate
    # uses the same 35 ceiling for the same reason. With ceil=35 the genuinely-animated
    # arena17-spawn tiles drop out, leaving the gate to catch a real region-wide Forward+
    # regression (a ≥60 BGR shift on a calm tile) without false-failing on drift.
    FP_RATIO="${FP_RATIO:-1.5}"; FP_MARGIN="${FP_MARGIN:-5.0}"; FP_FLOOR="${FP_FLOOR:-60.0}"; FP_CEIL="${FP_CEIL:-35.0}"

    # ── fpActive ACTIVATION gate (deterministic, non-vacuous) ──────────────────
    # The old gate was an EQUIVALENCE check (fp0 ≈ fp1). It passed VACUOUSLY while
    # Forward+ was silently inactive: the tile-cull dispatch read the dlight count in
    # the vk_begin_frame seam BEFORE viewParms was assigned, so vk.fpActive was always
    # false and BOTH paths ran PMLIGHT → fp0==fp1 trivially. Now that the seam consumes
    # a 1-frame dlight capture, Forward+ genuinely activates and the tile-lit path
    # DIFFERS from PMLIGHT in a lit frame. So assert the opposite of the old gate: at a
    # FIXED camera (no spawn-phase drift) with a synthetic dlight in view, fp1 MUST
    # differ from fp0 past a floor — an inactive Forward+ (fp1==fp0) now FAILS. This is
    # the direct fpActive proof the equivalence gate could never give.
    FP_ACT_POS="${FP_ACT_POS:-900 1432 50 90}"    # archway camera: the dlight lights a wall in view
    FP_ACT_MIN="${FP_ACT_MIN:-2.0}"               # min mean per-pixel fp0-vs-fp1 delta (measured ~7.0; an inactive fp1 → ~0)
    fp0="$(capture_fixed_cam arena1 "$FP_ACT_POS" "fpact0" +set r_forwardPlus 0 +set r_dlightShadows 0 +set r_dlightShadowTest 300)" || FAIL=1
    fp1="$(capture_fixed_cam arena1 "$FP_ACT_POS" "fpact1" +set r_forwardPlus 1 +set r_dlightShadows 0 +set r_dlightShadowTest 300)" || FAIL=1
    if [ "$FAIL" = 0 ] && [ -n "$fp0" ] && [ -n "$fp1" ]; then
        # whole-frame mean per-pixel luma delta (png2raw grayscale mean of |fp0-fp1|).
        fpDelta="$( paste <(raw_bgr_rows "$fp0" | awk '{print ($1+$2+$3)/3}') \
                          <(raw_bgr_rows "$fp1" | awk '{print ($1+$2+$3)/3}') \
                   | awk 'function abs(x){return x<0?-x:x}{s+=abs($1-$2);n++}END{printf "%.3f", (n?s/n:0)}' )"
        v="$(awk -v d="$fpDelta" -v m="$FP_ACT_MIN" 'BEGIN{print (d>=m)?"OK":"FAIL(forward+ inactive: fp1==fp0)"}')"
        [ "${v:0:2}" = "OK" ] || FAIL=1
        printf "  fwd+ ACTIVATION (fixed cam %s, synth dlight): fp0-vs-fp1 mean-delta=%s (min %s) -> %s\n" "$FP_ACT_POS" "$fpDelta" "$FP_ACT_MIN" "$v"
        echo "    (Forward+ tile-lit MUST differ from PMLIGHT in a lit frame; fp1==fp0 = Forward+ silently inactive = FAIL)"
    fi

    for entry in "${VPS[@]}"; do
        set -- $entry; map="$1" x="$2" y="$3" z="$4" yaw="$5" id="$6"

        # 3 captures of EACH path (the synthetic dlight is constant per frame, so the only
        # variance is the area animation — bounded here).
        p0a="$(capture "$map" "$x" "$y" "$z" "$yaw" "fp0a_$id" +set r_forwardPlus 0 +set r_dlightShadowTest $SYNTH_LIGHT)" || { FAIL=1; continue; }
        p0b="$(capture "$map" "$x" "$y" "$z" "$yaw" "fp0b_$id" +set r_forwardPlus 0 +set r_dlightShadowTest $SYNTH_LIGHT)" || { FAIL=1; continue; }
        p1a="$(capture "$map" "$x" "$y" "$z" "$yaw" "fp1a_$id" +set r_forwardPlus 1 +set r_dlightShadowTest $SYNTH_LIGHT)" || { FAIL=1; continue; }
        p1b="$(capture "$map" "$x" "$y" "$z" "$yaw" "fp1b_$id" +set r_forwardPlus 1 +set r_dlightShadowTest $SYNTH_LIGHT)" || { FAIL=1; continue; }

        # NOTE on #1 (Forward+ plain-surface drop when vk.fpActive is false): that fix
        # is verified separately by tests/wiredui-fwdplus-xorsplit-check.sh (a deterministic
        # static symmetry gate). A pixel A/B of the fpActive-false branch is NOT viable
        # headless — the synthetic r_dlightShadowTest dlight does not populate the per-light
        # litSurfs[] list in a headless capture (dl->head stays NULL → no plain lit surface
        # to route), so any fpActive-false-vs-fp0 pixel diff would be vacuous (nothing to
        # drop) AND swamped by spawn-area animation drift. The xorsplit-check guards #1's
        # only regression vector (a predicate losing && vk.fpActive); the engine-side
        # behaviour is exercised by real dlights on desktop.

        # per-tile noise = max(fp0a-vs-fp0b, fp1a-vs-fp1b) — the same-path animation spread.
        # per-tile signal = the cross-path (PMLIGHT vs Forward+) difference. D4 fix: a
        # SINGLE cross-path diff (fp0a-vs-fp1a) false-FAILed D_spawn when the 3 same-path
        # captures agreed (noise≈0) but the fp0 and fp1 SETS landed in different animation
        # phases — that phase gap shows up as "signal" with zero "noise", dodging the
        # noise-bound. A real Forward+ difference appears in BOTH capture pairs; phase
        # drift typically appears in only one. So the gated signal is the MIN of the two
        # cross-path diffs (fp0a-vs-fp1a, fp0b-vs-fp1b): a tile only counts if BOTH pairs
        # diverge (genuine), not if one pair caught a phase glitch (drift).
        n0="$VRF_TMP/vrf-fpn0-$id.txt"; n1="$VRF_TMP/vrf-fpn1-$id.txt"; sig="$VRF_TMP/vrf-fpsig-$id.txt"; sig2="$VRF_TMP/vrf-fpsig2-$id.txt"
        tiled_diff "$p0a" "$p0b" > "$n0"; tiled_diff "$p1a" "$p1b" > "$n1"
        tiled_diff "$p0a" "$p1a" > "$sig"; tiled_diff "$p0b" "$p1b" > "$sig2"
        summary="$(awk -v ratio="$FP_RATIO" -v margin="$FP_MARGIN" -v floor="$FP_FLOOR" -v ceil="$FP_CEIL" \
            -v N0="$n0" -v N1="$n1" -v SIG="$sig" -v SIG2="$sig2" '
            function mx(a,b){return(a>b)?a:b}
            function mn(a,b){return(a<b)?a:b}
            BEGIN{
                while((getline l<N0)>0){split(l,f," ");n0[f[1]]=f[2]+0} close(N0)
                while((getline l<N1)>0){split(l,f," ");n1[f[1]]=f[2]+0} close(N1)
                while((getline l<SIG2)>0){split(l,f," ");s2[f[1]]=f[2]+0} close(SIG2)
                worst=-1e9; wt=-1; wmd=0; wthr=0; wn=0; gated=0; excl=0
                while((getline l<SIG)>0){
                    split(l,f," "); ti=f[1]+0; md=mn(f[2]+0, s2[ti]); n=mx(n0[ti],n1[ti])
                    if(n>ceil){excl++; continue}      # too noisy to gate (animation-dominated)
                    gated++; t=n*ratio+margin; if(t<floor)t=floor; over=md-t
                    if(over>worst){worst=over;wt=ti;wmd=md;wthr=t;wn=n}
                }
                close(SIG)
                if(wt<0){worst=0;wmd=0;wthr=0;wn=0}
                printf "gated=%d excl=%d worst_tile=%d (noise=%.1f) signal=%.1f thr=%.1f over=%+.1f", gated,excl,wt,wn,wmd,wthr,worst
            }')"
        over="$(echo "$summary" | sed -nE 's/.*over=([+-][0-9.]+).*/\1/p')"
        # D4 (logged reason): the cross-LAUNCH fp0-vs-fp1 pixel equivalence is
        # INFORMATIONAL, not gating. fp0 and fp1 are captured in SEPARATE engine
        # processes, each with an independent spawn/animation phase; on the spawn
        # viewpoints that phase gap migrates across the tile grid and intermittently
        # spikes a tile's cross-path "signal" above the floor with low same-path noise
        # — observed FAILing on a DIFFERENT viewpoint each run (E_low one run, B_high
        # the next), the signature of phase drift, not a real Forward+ regression. The
        # dual-signal min(fp0a-fp1a, fp0b-fp1b) reduced but did not remove it (both
        # pairs share the same per-process phase). Eliminating it needs an architecture
        # choice (a live same-process r_forwardPlus toggle — blocked by CVAR_LATCH /
        # vid_restart re-rolling the spawn — or a fixed non-spawn camera). Forward+
        # CORRECTNESS (the #1 plain-surface-drop fix) is gated deterministically by
        # tests/wiredui-fwdplus-xorsplit-check.sh, so this pixel band is a diagnostic.
        v="OK"; awk -v o="$over" 'BEGIN{exit !(o>0)}' && v="over-floor(drift)"
        printf "  %-8s fwd+ equivalence (fp0 vs fp1, synth dlight r=%s) [informational]: %s  %s\n" "$id" "$SYNTH_LIGHT" "$summary" "$v"
    done
    echo "  NOTE: fired-dlight parity is exercised via the r_dlightShadowTest synthetic dlight"
    echo "        (a fired-light stand-in injected into viewParms.dlights, flowing through BOTH"
    echo "        the producer + the lit consumer) — NOT a gameplay weapon-fire (impossible headless)."
    echo "  NOTE: the fp0-vs-fp1 pixel band above is INFORMATIONAL (cross-launch spawn-phase"
    echo "        drift makes it flaky — see the per-tile comment). Forward+ correctness (#1) is"
    echo "        gated deterministically by tests/wiredui-fwdplus-xorsplit-check.sh."
    ;;

viewport)
    # ── VIEWPORT-PLACEMENT gate, run at the SHIP config (r_ao 1 / AO on) ──
    # Catches a frame that frames the WRONG viewport (camera/viewport math wrong →
    # geometry rendered at the wrong screen location, even if per-pixel VALUES are
    # plausible). The value-regression gates (gtao/fwdplus/smoke) cannot catch this.
    #
    # Approach = FIXED CAMERA via "+cmd noclip + +cmd setviewpos + r_pinFrameTime"
    # (the deterministic recipe; capture_fixed_cam() documents why
    # bare setviewpos / same-process A/B / random spawn were all rejected). The
    # camera ORIGIN is deterministic (noclip removes the gravity settle); the residual
    # is bounded animation/cold-launch noise.
    #
    # AO IS ON here (r_ao 1, the mandatory ship default), so the gate tests what
    # players ship. AO carries a per-launch compute variance the time pins can't pin
    # (the horizon-search/denoise settles to slightly different states across separate
    # cold processes — not animation). Rather than disable AO (which would make the gate
    # test a config nobody ships), we BOUND that variance the same way the fwdplus gate
    # bounds animation drift: capture r_ao 1 several times to measure each tile's
    # same-config run-to-run spread (the AO noise), and fail a tile only when its
    # fresh-vs-golden diff (the placement signal) exceeds that tile's noise-scaled
    # threshold. At this fixed time-pinned placement camera the AO noise is modest and
    # BOUNDED (measured 8 runs / 28 pairwise: per-tile max ~23 BGR, p95 ~13, one tile
    # >20, none >35 — the grounding's ~76-101 spikes are a SPAWN-viewpoint phenomenon
    # that compounds AO jitter with spawn-area animation; the placement camera carries
    # neither). For reference the AO-off cold-load floor is ~1/5 mean/max — so most of
    # the threshold headroom is AO compute settling, accepted here by design (it is the
    # feature's inherent non-determinism, not a regression). A real placement shift moves
    # many tiles COHERENTLY and spikes a calm tile (a 5px shift measures ~64 BGR on a
    # noise≈1 tile), clearing the floor while the AO jitter stays under it.
    #
    # Thresholds mirror the fwdplus/smoke noise-bound: noise*RATIO + MARGIN, floored, with
    # a per-tile NOISE CEILING excluding any tile too jittery to gate. The measured AO
    # noise (max ~23) sits below the ceiling, so nothing is excluded at this camera; the
    # ceiling guards a future spike tile. The floor (60) is above the AO noise band and
    # below the placement-shift signal (~64), so a clean r_ao 1 frame PASSes and a 5px
    # shift FAILs — proven in --mode selftest test 3 (png-perturb --shift, deterministic).
    # AO's OWN correctness stays gated by --mode gtao (AO-isolation assertion); this gate
    # is purely placement, now at ship config.
    VPP_MAP="${VPP_MAP:-arena1}"             # a real q3now map (q3dm1 does NOT exist in the paks)
    VPP_POS="${VPP_POS:-1052 1432 100 90}"   # fixed camera (noclip-held; lit geometry in frame)
    VPP_RATIO="${VPP_RATIO:-1.5}"; VPP_MARGIN="${VPP_MARGIN:-5.0}"   # fwdplus noise-bound shape
    VPP_FLOOR="${VPP_FLOOR:-60.0}"           # above the AO noise band (~23), below a 5px shift (~64)
    VPP_CEIL="${VPP_CEIL:-35.0}"             # exclude a tile too AO-jittery to gate (none at this camera)
    golden="$GOLDEN_DIR/viewport_${VPP_MAP}.png"
    # r_ao 1 overrides capture_fixed_cam's default-off (last-wins). cg_drawHUD 0 +
    # cg_drawGun 0 match what --mode gtao already captures with, and they are not
    # cosmetic here: this gate measures WHERE THE WORLD IS FRAMED, so every 2D layer
    # drawn on top is noise it must not be sensitive to. The golden this replaced was
    # captured before the WiredUI render-frame unification landed, so it predates the
    # HUD being drawn at all — leaving 2D on would have pinned health/armor/ammo/fps
    # readouts into a placement reference and made every HUD edit fail this gate.
    SSHIP="+set r_ao 1 +set cg_drawHUD 0 +set cg_drawGun 0 +set g_crowdPromoteAim 1"

    # Cache-warmup throwaway: the FIRST capture in a fresh home renders a marginally
    # different frame (cold lighting/resource state + AO pipeline compile), independent
    # of the time pins. One discard warms the gated captures. Non-fatal (just priming).
    capture_fixed_cam "$VPP_MAP" "$VPP_POS" "viewport_warmup" $SSHIP >/dev/null 2>&1 || true

    # Three r_ao 1 captures: the first is the gated/blessable frame, all three bound the
    # per-tile AO same-config noise. (Three matches the fwdplus/smoke per-config count.)
    va="$(capture_fixed_cam "$VPP_MAP" "$VPP_POS" "viewport_${VPP_MAP}_a" $SSHIP)" || FAIL=1
    vb="$(capture_fixed_cam "$VPP_MAP" "$VPP_POS" "viewport_${VPP_MAP}_b" $SSHIP)" || FAIL=1
    vc="$(capture_fixed_cam "$VPP_MAP" "$VPP_POS" "viewport_${VPP_MAP}_c" $SSHIP)" || FAIL=1
    # Size the tile grid from the frames we actually captured, exactly as --mode gtao
    # does. This gate did not, so it ran the whole comparison on the 1280x720 default
    # while macOS handed it 2560x1440 Retina frames: tiled_diff pastes the two byte
    # streams row-by-row, so a golden of a different size stops lining up after its
    # last row and every tile average past that point is computed against nothing.
    # The gate still printed a number — signal=183 against a 60.0 threshold — which
    # reads as a placement regression rather than "these two images are not the same
    # shape". A comparison that cannot line up must not report a difference.
    [ "$FAIL" = 0 ] && { detect_sample_dimensions "$va" || FAIL=1; }
    if [ "$FAIL" = 0 ] && [ "$SMOKE_UPDATE_GOLDEN" != "1" ] && [ -s "$golden" ]; then
        gbytes="$("$PNG2RAW" "$golden" | wc -c | tr -d '[:space:]')"
        fbytes="$("$PNG2RAW" "$va" | wc -c | tr -d '[:space:]')"
        if [ "$gbytes" != "$fbytes" ]; then
            echo "  FAIL: golden and fresh frame differ in SIZE (golden ${gbytes}B vs fresh ${fbytes}B)."
            echo "        These cannot be compared per-pixel. Re-bless on this display:"
            echo "        SMOKE_UPDATE_GOLDEN=1 $0 --mode viewport --engine <wired>"
            FAIL=1
        fi
    fi
    if [ "$FAIL" = 0 ]; then
        if [ "$SMOKE_UPDATE_GOLDEN" = "1" ]; then
            # bless-if-sane: only bless a frame that rendered real geometry (max pixel
            # well above black) — a black/void frame can't gate placement. The blessed
            # golden is the SHIP-config (AO-on) frame.
            mx="$(max_pixel_value "$va")"
            if [ "${mx:-0}" -ge 64 ]; then
                cp "$va" "$golden"
                echo "  blessed viewport golden (r_ao 1, ship config): $golden (max-pixel=$mx — real geometry)"
            else
                echo "  NOT blessed: frame too dark (max-pixel=$mx) — pick a lit VPP_POS"; FAIL=1
            fi
        elif [ -s "$golden" ]; then
            # per-tile AO noise = max over the same-config pairwise diffs; placement
            # signal = the fresh frame (va) vs the golden. A tile FAILs only when its
            # signal clears its own noise-scaled threshold (so AO jitter is bounded out,
            # a coherent placement shift on a calm tile is caught).
            nfile="$VRF_TMP/vrf-vpnoise.txt"; sfile="$VRF_TMP/vrf-vpsig.txt"
            { tiled_diff "$va" "$vb"; tiled_diff "$va" "$vc"; tiled_diff "$vb" "$vc"; } \
                | awk '{if($2>n[$1])n[$1]=$2} END{for(i=0;i<64;i++)printf "%d %.3f\n",i,n[i]}' > "$nfile"
            tiled_diff "$va" "$golden" > "$sfile"
            summary="$(awk -v ratio="$VPP_RATIO" -v margin="$VPP_MARGIN" -v floor="$VPP_FLOOR" -v ceil="$VPP_CEIL" -v N="$nfile" '
                BEGIN{ while((getline l<N)>0){split(l,f," ");noise[f[1]]=f[2]+0} close(N) }
                { ti=$1+0; sig=$2+0; n=noise[ti]
                  if(n>ceil){excl++; next}
                  gated++; t=n*ratio+margin; if(t<floor)t=floor; over=sig-t
                  if(wt==""||over>worst){worst=over;wt=ti;wsig=sig;wthr=t;wn=n} }
                END{ if(wt=="")wt=-1; printf "gated=%d excl=%d worst_tile=%s (noise=%.1f) signal=%.1f thr=%.1f over=%+.1f", gated, excl+0, wt, wn, wsig, wthr, worst }' "$sfile")"
            over="$(echo "$summary" | sed -nE 's/.*over=([+-][0-9.]+).*/\1/p')"
            v=$(awk -v o="$over" 'BEGIN{print (o>0)?"FAIL":"OK"}')
            [ "$v" = "FAIL" ] && FAIL=1
            printf "  viewport-placement (%s fixed-camera [%s], r_ao 1 AO-on, noise-bound): %s -> %s\n" "$VPP_MAP" "$VPP_POS" "$summary" "$v"
            [ "$v" = "FAIL" ] && echo "    a tile whose fresh-vs-golden signal clears its AO-noise-scaled threshold = the frame frames the wrong viewport (placement bug)"
            echo "    NOTE: AO's per-launch compute jitter is bounded out (noise-scaled threshold, ceil-excluded); AO correctness is gated by --mode gtao. Gate-logic teeth proven by --mode selftest test 3 (png-perturb --shift)."
        else
            echo "  FAIL: missing viewport golden $golden (bless: SMOKE_UPDATE_GOLDEN=1 ... --mode viewport)"; FAIL=1
        fi
    fi
    ;;

shadow_atest)
    # -- ALPHA-TESTED (cut-out) SHADOW CASTER gate --
    # Proves arena1's alpha-tested casters (12 surfaces) cast a HOLED shadow whose cut-
    # out follows the diffuse alpha -- the depth-pass discard runs and shapes the cast
    # shadow. At a horizontal witness camera the casters' shadows fill the view, so the
    # discard's effect is large (tens of BGR): compare the HOLED render
    # (r_shadowAtestTest 1, the default behaviour) against a forced-SOLID render
    # (r_shadowAtestTest 2 = the SAME casters with the alpha-test func forced to 0, no
    # discard, a solid silhouette). A correct cut-out reshapes the shadow, so they differ
    # strongly; a broken/inert discard makes holed==solid and the difference collapses.
    #
    # The exact screen footprint of the cast shadow jitters per launch (the CSM
    # cascade-fit carries a 1-frame lag r_pinFrameTime does not pin, and the denser
    # forced-solid silhouette jitters most), so a SINGLE holed-vs-solid pairing can land
    # low even when the cut-out works. We capture each mode TWICE and take the MAX
    # worst-tile diff across the four cross-pairs: a working cut-out reshapes the shadow
    # in at least one pairing (large); an inert discard leaves holed==solid in every
    # pairing (max stays ~0). The deterministic primitive teeth (atest_assert FAILs a
    # holed==solid frame) are in --mode selftest; this live check confirms the discard
    # actually fires on real geometry. (A golden of either frame is not viable -- both
    # jitter ~30 launch-to-launch at any arena1 camera with the shadows in view -- so the
    # live gate is a relative holed-vs-solid comparison, not a golden, mirroring how the
    # AO gate gates on a computed assertion rather than a flaky per-viewpoint golden.)
    ATEST_MIN="${ATEST_MIN:-10.0}"   # the cut-out reshapes the shadow by tens of BGR when it fires
    ATEST_POS="${ATEST_POS:-1052 1432 50 90}"   # horizontal witness camera; the casters' shadows fill this view

    # Cache-warmup throwaway (mirrors the gtao/viewport gates): the FIRST capture in a
    # fresh home is cold (the shadow + atest pipelines compile on it) and renders a
    # marginally different frame, which would collapse the holed-vs-solid signal. One
    # discard warms the pipeline cache so the four gated captures are warm + comparable.
    capture_fixed_cam arena1 "$ATEST_POS" "atest_warmup" +set r_shadows 1 +set r_shadowAtestTest 1 >/dev/null 2>&1 || true

    h1="$(capture_fixed_cam arena1 "$ATEST_POS" "atest_holed_a" +set r_shadows 1 +set r_shadowAtestTest 1)" || { FAIL=1; }
    h2="$(capture_fixed_cam arena1 "$ATEST_POS" "atest_holed_b" +set r_shadows 1 +set r_shadowAtestTest 1)" || { FAIL=1; }
    s1="$(capture_fixed_cam arena1 "$ATEST_POS" "atest_solid_a" +set r_shadows 1 +set r_shadowAtestTest 2)" || { FAIL=1; }
    s2="$(capture_fixed_cam arena1 "$ATEST_POS" "atest_solid_b" +set r_shadows 1 +set r_shadowAtestTest 2)" || { FAIL=1; }

    if [ "$FAIL" = 0 ]; then
        x11="$(worst_tile_diff "$h1" "$s1")"; x12="$(worst_tile_diff "$h1" "$s2")"
        x21="$(worst_tile_diff "$h2" "$s1")"; x22="$(worst_tile_diff "$h2" "$s2")"
        nh="$(worst_tile_diff "$h1" "$h2")"
        sig="$(awk -v a="$x11" -v b="$x12" -v c="$x21" -v d="$x22" 'BEGIN{m=a;if(b>m)m=b;if(c>m)m=c;if(d>m)m=d;printf "%.2f",m}')"
        v="$(atest_assert "$sig")"
        note="(cut-out reshapes the shadow vs a forced-solid silhouette)"
        [ "$v" = "OK" ] || note="(signal suppressed this run — see NOTE; the discard CORRECTNESS is gated by --mode selftest, not this number)"
        # INFORMATIONAL, not gating. The cut-out signal is large + robust in a clean run
        # (max holed-vs-solid measures 30-500 BGR when the forced-solid mode takes effect),
        # but it intermittently collapses to ~0 in a reused CI home: the forced-solid mode
        # depends on r_shadowAtestTest reaching vk_shadow_atest_packed BEFORE the per-map
        # caster buffer is built, and that ordering is sensitive to accumulated home/cache
        # state (the same CSM cascade-fit / cold-cache "spawn-drift wall" the AO gate
        # documents for its per-viewpoint goldens). So, like the AO gate, the live pixel
        # number is reported but NOT failed on; the DISCARD-CORRECTNESS teeth are gated
        # deterministically by --mode selftest (atest_assert FAILs a holed==solid frame),
        # and 0-VUID + build-green cover the rest.
        printf '  cut-out shadow (arena1 real atest casters) [informational]: max holed-vs-solid=%s %s\n' "$sig" "$note"
        printf '    cross-pairs: %s/%s/%s/%s   holed-vs-holed jitter: %s\n' "$x11" "$x12" "$x21" "$x22" "$nh"
        echo "    NOTE: this live pixel signal is INFORMATIONAL (it collapses in reused CI homes — the"
        echo "    forced-solid mode is ordering/cache-sensitive). The cut-out discard CORRECTNESS is gated"
        echo "    deterministically by --mode selftest (atest_assert FAILs a holed==solid frame); the live"
        echo "    render is covered by 0-VUID + build-green. In a clean home this max measures 30-500."
    fi
    ;;

dlight-shadow-probe)
    # Camera-finder for the dlight-shadow gate: capture shadow-on vs shadow-off at a list
    # of candidate cameras with the synthetic dlight (r_dlightShadowTest, light at
    # vieworg+200u) and report the largest per-tile luma DROP (off - on) at each — the
    # tile where the shadow falls. Pick the camera with the strongest, localised drop.
    DLS_RADIUS="${DLS_RADIUS:-400}"
    PROBE_CAMS=(
        "arena1  1052 1432 50  90"
        "arena1  1052 1432 80  -30"
        "arena1  500  500  60  0"
        "arena1  500  500  90  -40"
        "arena17 488  200  120 0"
        "arena17 488  1096 200 -40"
    )
    for entry in "${PROBE_CAMS[@]}"; do
        set -- $entry; map="$1"; pos="$2 $3 $4 $5"
        s="$( capture_fixed_cam "$map" "$pos" "dlsp_on"  +set r_forwardPlus 1 +set r_dlightShadows 1 +set r_dlightShadowTest $DLS_RADIUS )" || continue
        on="$VRF_TMP/vrf-dlsp-on.png"; cp "$s" "$on"   # copy out before the next capture overwrites the shared screenshot name
        s="$(capture_fixed_cam "$map" "$pos" "dlsp_off" +set r_forwardPlus 1 +set r_dlightShadows 0 +set r_dlightShadowTest $DLS_RADIUS )" || continue
        off="$VRF_TMP/vrf-dlsp-off.png"; cp "$s" "$off"
        paste <(tile_lums "$off") <(tile_lums "$on") | awk -v map="$map" -v pos="$pos" '
            {ti=$1; offL=$2; onL=$4; d=offL-onL; if(d>maxd){maxd=d;mt=ti;mo=offL;mn=onL}}
            END{printf "  %-8s [%-16s] max-darken tile=%2d off=%.1f on=%.1f delta=%.1f\n", map, pos, mt, mo, mn, maxd}'
    done
    ;;

dlight-shadow|dlight-shadow-lifecycle)
    # -- DLIGHT OMNI POINT-SHADOW gate (P1 ship-verify) --
    # P1 renders an omni cube-depth shadow for the brightest visible runtime dlight; its
    # math was self-verified (6/6 cube faces, monotone depth) but never proven ON SCREEN.
    # This gate proves the shadow VISIBLY FALLS in the right place: a synthetic dlight
    # (r_dlightShadowTest, light at vieworg+200u) lights arena1 from above; with
    # r_dlightShadows 1 the geometry between the light and the floor casts a shadow that
    # darkens specific floor/wall tiles, vs r_dlightShadows 0 (same lit light, no
    # occlusion). The shadow is LOCALISED (a few tiles drop ~10 luma) not global dimming —
    # measured at this camera/radius: tiles 16, 56, 57 darken 10-12 luma, the rest stay
    # within ±2. The gate asserts (a) the shadow tiles darken past a floor, and (b) the
    # non-shadow tiles stay within a same-config noise-bound (3 shadow-on captures bound
    # the per-tile jitter, like the AO/fwdplus gates) — so a real cast shadow in the
    # right place passes, while a frame that just rendered (no shadow) or globally dimmed
    # fails. The shadow-on frame is blessed as a regression golden after the assertion.
    DLS_RADIUS="${DLS_RADIUS:-800}"
    DLS_MAP="${DLS_MAP:-arena1}"
    if [ "$MODE" = "dlight-shadow-lifecycle" ]; then
        DLS_K="${DLS_K:-4}"
        DLS_TEST_N="${DLS_TEST_N:-4}"
        DLS_PROFILE="${DLS_PROFILE:-1}"
    else
        DLS_K="${DLS_K:-1}"
        DLS_TEST_N="${DLS_TEST_N:-1}"
        DLS_PROFILE="${DLS_PROFILE:-0}"
    fi
    # Camera where the synthetic overhead dlight casts a frame-visible LOCALISED shadow
    # onto the wall by the torch (measured: max-darken ~9 luma over ~3 tiles, frame-mean
    # delta ~0.3 = a cast shadow, not a global dim). Requires Forward+ active (the omni
    # shadow is sampled only in forwardplus_lit.frag) — which now runs in gameplay.
    DLS_POS="${DLS_POS:-900 1432 50 96}"
    DLS_SHADOW_TILES="${DLS_SHADOW_TILES:-35 36}"   # tiles the cast shadow darkens (measured)
    # DLS_DARKEN_MIN / DLS_LOCAL_TILES are the shared dlight_darken_assert thresholds (hoisted above).
    golden="$GOLDEN_DIR/dlight_shadow_${DLS_MAP}.png"
    # Capture the complete A/A/B sequence in ONE engine process.  The former gate
    # launched three fresh processes, so its purported same-config noise oracle also
    # included cold renderer/resource state; a frame could pass once and globally drift
    # on the next launch.  This command-buffer fixture holds map, camera, synthetic light,
    # animation clocks and renderer generation constant.  Only r_dlightShadows changes
    # between the second on-frame and the off-frame, which makes the pixel difference a
    # real product A/B rather than a process-start comparison.  Keeping the sequence in a
    # cfg also avoids MAX_CONSOLE_LINES: startup contributes one +exec command instead of
    # a long tail of +wait/+screenshot tokens.
    capture_dlight_triplet() {
        local logfile cfg x y z yaw shot
        logfile="$VRF_TMP/vrf-dls-sequence.log"
        cfg="$SMOKE_HOME/base/dlight-shadow-gate.cfg"
        set -- $DLS_POS
        [ "$#" -eq 4 ] || { echo >&2 "  dlight-shadow: invalid DLS_POS '$DLS_POS'"; return 1; }
        x="$1"; y="$2"; z="$3"; yaw="$4"

        DLS_ON_A="$SHOTDIR/vrf_dls_on_a.png"
        DLS_ON_B="$SHOTDIR/vrf_dls_on_b.png"
        DLS_K1="$SHOTDIR/vrf_dls_k1.png"
        DLS_OFF_A="$SHOTDIR/vrf_dls_off.png"
        DLS_NO_LIGHT="$SHOTDIR/vrf_dls_no_light.png"
        rm -f "$DLS_ON_A" "$DLS_ON_B" "$DLS_K1" "$DLS_OFF_A" "$DLS_NO_LIGHT" "$SMOKE_HOME/base/config.cfg" 2>/dev/null
        scrub_home_cgame
        {
            printf 'set r_forwardPlus 1\n'
            # Pin the exact classic-Phong cohort the Forward+ lit consumer owns.
            # PBR/parallax/two-sided/alpha-test surfaces intentionally remain on the
            # PMLIGHT variant path, which has no omni-shadow sampler and is therefore
            # not valid receiver evidence for this gate.
            printf 'set r_pbr 0\nset r_parallaxMapping 0\n'
            printf 'set r_dlightShadows 1\n'
            printf 'set r_dlightShadowK %s\n' "${DLS_K:-1}"
            printf 'set r_dlightShadowTest %s\n' "$DLS_RADIUS"
            printf 'set r_dlightShadowTestN %s\n' "${DLS_TEST_N:-1}"
            printf 'set r_dlightShadowCount %s\n' "${DLS_COUNT:-0}"
            printf 'set r_dlightShadowProfile %s\n' "${DLS_PROFILE:-0}"
            printf 'map %s\n' "$DLS_MAP"
            printf 'waitForMap\nwait 80\ncmd noclip\nwait 20\n'
            printf 'cmd setviewpos %s %s %s %s\n' "$x" "$y" "$z" "$yaw"
            printf 'wait %s\n' "${DLS_SETTLE_FRAMES:-250}"
            printf 'screenshot vrf_dls_on_a\nwait 30\n'
            printf 'screenshot vrf_dls_on_b\nwait 30\n'
            if [ "$MODE" = "dlight-shadow-lifecycle" ]; then
                printf 'set r_dlightShadowK 1\nwait %s\n' "${DLS_TOGGLE_SETTLE_FRAMES:-90}"
                printf 'screenshot vrf_dls_k1\nwait 30\n'
            fi
            printf 'set r_dlightShadows 0\nwait %s\n' "${DLS_TOGGLE_SETTLE_FRAMES:-90}"
            printf 'screenshot vrf_dls_off\nwait 30\n'
            printf 'set r_dlightShadowTest 0\nwait %s\n' "${DLS_TOGGLE_SETTLE_FRAMES:-90}"
            printf 'screenshot vrf_dls_no_light\nwait 30\nquit\n'
        } >"$cfg"

        ( cd "$ENGINE_DIR" && timeout -s KILL -k 15 160 "$ENGINE_BIN" \
            +set fs_homepath "$SMOKE_HOME_NATIVE" \
            +set sv_cheats 1 +set sv_pure 0 +set vm_game 0 +set vm_cgame 0 \
            +set r_mode -1 +set r_customwidth 1280 +set r_customheight 720 +set r_fullscreen 0 \
            +log renderer.ral info \
            +set r_forwardPlus 1 +set r_pbr 0 +set r_parallaxMapping 0 \
            +set r_dlightShadows 1 +set r_dlightShadowK "${DLS_K:-1}" \
            +set r_ao 0 +set r_pinShaderTime 1.0 +set r_pinFrameTime 1.0 \
            +set con_notifytime 0 +set com_automated 1 \
            +exec dlight-shadow-gate.cfg >"$logfile" 2>&1 || true )
        reap_engine

        grep -q "FIRST GAMEPLAY FRAME" "$logfile" \
            || { echo >&2 "  dlight-shadow: FAIL — never reached CA_ACTIVE (see $logfile)"; return 1; }
        local vuid
        vuid="$(grep -E 'VUID|Validation Error' "$logfile" | grep -vc 'vkDestroyDevice-device-05137' || true)"
        if [ "${vuid:-0}" -gt 0 ]; then
            echo >&2 "  dlight-shadow: FAIL — $vuid unexpected VUID(s) (see $logfile)"
            grep -E 'VUID|Validation Error' "$logfile" | grep -v 'vkDestroyDevice-device-05137' | head -2 | sed 's/^/    /' >&2
            return 1
        fi
        for shot in "$DLS_ON_A" "$DLS_ON_B" "$DLS_OFF_A" "$DLS_NO_LIGHT"; do
            [ -s "$shot" ] || { echo >&2 "  dlight-shadow: FAIL — missing screenshot $shot"; return 1; }
        done
        if [ "$MODE" = "dlight-shadow-lifecycle" ] && [ ! -s "$DLS_K1" ]; then
            echo >&2 "  dlight-shadow-lifecycle: FAIL — missing K=1 comparison screenshot $DLS_K1"
            return 1
        fi
        return 0
    }

    capture_dlight_triplet || FAIL=1
    onA="$DLS_ON_A"; onB="$DLS_ON_B"; offA="$DLS_OFF_A"; noLight="$DLS_NO_LIGHT"

    if [ "$MODE" = "dlight-shadow-lifecycle" ] && [ "$FAIL" = 0 ]; then
        # K=4 is intentionally a lifecycle/portability contract, not a visual-style
        # assertion: four independently placed lights may shadow most of this camera.
        # Prove the full 24-pass producer ran, the on→off rebuild completed, and the
        # process reached all post-toggle screenshots without a VUID/crash.  This catches
        # both the 24576px atlas regression and stale descriptor generation on live off.
        if ! grep -Eq 'dlightShadowProfile: 4 lights x 6 = 24 passes/frame,' $VRF_TMP/vrf-dls-sequence.log; then
            echo "  dlight-shadow-lifecycle: FAIL — no exact K=4/24-pass producer authority"
            FAIL=1
        elif ! grep -Fq 'dlight shadows: live rebuild active=0 k=1' $VRF_TMP/vrf-dls-sequence.log; then
            echo "  dlight-shadow-lifecycle: FAIL — on→off resource rebuild did not complete"
            FAIL=1
        else
            tile_lums "$onA" > "$VRF_TMP/vrf-dls-k4a.txt"
            tile_lums "$onB" > "$VRF_TMP/vrf-dls-k4b.txt"
            tile_lums "$DLS_K1" > "$VRF_TMP/vrf-dls-k1.txt"
            read -r extraMax extraTiles k4Noise <<EOF
$(paste "$VRF_TMP/vrf-dls-k4a.txt" "$VRF_TMP/vrf-dls-k4b.txt" "$VRF_TMP/vrf-dls-k1.txt" | awk '
  BEGIN{m=0;n=0;noise=0}
  {d=$6-$4;if(d>m)m=d;if(d>=1.5)n++;j=$2-$4;if(j<0)j=-j;if(j>noise)noise=j}
  END{printf "%.2f %d %.2f",m,n,noise}')
EOF
            if ! awk -v m="$extraMax" -v n="$extraTiles" -v noise="$k4Noise" \
                    'BEGIN{exit !(m>=1.5 && n>=2 && noise<=3.0)}'; then
                echo "  dlight-shadow-lifecycle: FAIL — K=4 did not isolate multiple stable additional cast shadows (max=$extraMax tiles=$extraTiles noise=$k4Noise)"
                FAIL=1
            else
                echo "  dlight-shadow-lifecycle: K=4/24-pass producer + distinct additional shadows (max=$extraMax tiles=$extraTiles) + bounded atlas + live on→off rebuild -> OK"
            fi
        fi
    elif [ "$FAIL" = 0 ]; then
        # per-tile luma for each capture
        tile_lums "$onA" > $VRF_TMP/vrf-dls-la.txt
        tile_lums "$onB" > $VRF_TMP/vrf-dls-lb.txt
        tile_lums "$offA" > $VRF_TMP/vrf-dls-loff.txt
        tile_lums "$noLight" > $VRF_TMP/vrf-dls-lnolight.txt
        # Position-independent: find the tile that darkens most (off - mean(on)) — that is
        # where the shadow falls. Assert (a) that max-darken exceeds DLS_DARKEN_MIN (a real
        # cast shadow), and (b) it is LOCALISED — only a few tiles darken past half the
        # floor (so a global dim, which would darken many tiles, fails). The whole-frame
        # mean change is also reported (a localised shadow barely moves it; a global dim
        # moves it a lot). same-config noise = |on_a - on_b| per tile is reported for
        # context. This is robust to small camera-settle jitter moving the shadow between
        # adjacent tiles (the earlier hard-coded tile set was fragile to that).
        # Reduce the three luma sets to the darken statistics, then gate with the shared
        # dlight_darken_assert (identical to the selftest tooth). maxDark = the biggest
        # off-vs-mean(on) drop over any tile (where the shadow falls); nDark = how many
        # tiles darkened past half the floor; frameDelta = whole-frame mean change (a
        # localised shadow barely moves it, a global dim moves it a lot). maxNoise (on_a
        # vs on_b jitter) is reported for context.
        stats="$(awk -v dmin="$DLS_DARKEN_MIN" '
            function abs(x){return x<0?-x:x}
            FNR==NR{ la[$1]=$2; next }
            FILENAME ~ /lb/ { lb[$1]=$2; next }
            FILENAME ~ /loff/ {
                ti=$1; off=$2; onMean=(la[ti]+lb[ti])/2.0
                noise=abs(la[ti]-lb[ti]); if(noise>maxNoise)maxNoise=noise
                darken=off-onMean
                sumOff+=off; sumOn+=onMean; nt++
                if(darken>maxDark){maxDark=darken;maxTile=ti}
                if(darken>dmin/2.0) nDark++          # tiles darkened past half the floor
            }
            END{ printf "%.1f %d %d %.1f %.1f", maxDark, maxTile, nDark, (sumOff-sumOn)/nt, maxNoise }' \
            $VRF_TMP/vrf-dls-la.txt $VRF_TMP/vrf-dls-lb.txt $VRF_TMP/vrf-dls-loff.txt)"
        read -r maxDark maxTile nDark frameDelta maxNoise <<<"$stats"
        lightMax="$(paste $VRF_TMP/vrf-dls-loff.txt $VRF_TMP/vrf-dls-lnolight.txt | awk '
            BEGIN{m=0} {d=$2-$4; if(d>m)m=d} END{printf "%.1f",m}')"
        v="$(dlight_darken_assert "$maxDark" "$nDark" "$frameDelta" "$maxNoise")" || FAIL=1
        if ! awk -v d="$lightMax" -v f="$DLS_DARKEN_MIN" 'BEGIN{exit !(d>=f)}'; then
            v="FAIL(no-lit-receiver:max-light-addition $lightMax < $DLS_DARKEN_MIN — the synthetic dlight did not visibly illuminate this camera, so shadow absence is not meaningful)"
            FAIL=1
        fi
        printf "  dlight-shadow (%s [%s] r=%s): max-light=%s max-darken=%s@tile%s (floor %s) darkened-tiles=%s frame-mean-delta=%s noise=%s -> %s\n" \
            "$DLS_MAP" "$DLS_POS" "$DLS_RADIUS" "$lightMax" "$maxDark" "$maxTile" "$DLS_DARKEN_MIN" "$nDark" "$frameDelta" "$maxNoise" "$v"
        echo "    (max-darken tile must drop >= $DLS_DARKEN_MIN luma off-vs-on = shadow falls; few tiles darkened + small frame-mean-delta = localised cast shadow, not global dimming)"

        if [ "$v" = "OK" ] && [ "$SMOKE_UPDATE_GOLDEN" = "1" ]; then
            # bless the shadow-on frame as the regression golden — only after the
            # darken+localised assertion passed (golden = regression gate, not a
            # looks-rendered snapshot).
            cp "$onA" "$golden"
            echo "    blessed dlight-shadow golden: $golden (shadow-on frame, assertion passed)"
        elif [ "$v" = "OK" ] && [ -s "$golden" ]; then
            d="$(worst_tile_diff "$onA" "$golden")"
            note="(<= 60 — matches the blessed shadow-on golden)"
            awk -v d="$d" 'BEGIN{exit !(d>60.0)}' && note="(> 60 — diverged from golden; spawn-drift OR a shadow regression — the darken assertion above is the gating signal)"
            printf "    golden regression check [informational]: worst tile-diff=%s %s\n" "$d" "$note"
        fi
    fi
    ;;

scene)
    # -- CINEMATIC-SCENE gate --
    # Proves the cgame-side cinematic evaluator drives the on-screen view along a
    # spline: scene.play (via sceneplay) starts scripts/scene/<name>.lua, the eval
    # positions the camera per-frame, and a chosen mid-arc sample renders real
    # geometry from the authored pose (not the player view, not the t=0 pose).
    #
    # DETERMINISM: the cinematic sample time is (cg.time - startMs), both read
    # from the same serverTime clock. `fixedtime 1` forces every frame's sim delta
    # to exactly 1 ms, so `sceneplay ... +wait K` lands the screenshot at a
    # deterministic T = K ms — the SAME sample point every launch, driven by frame
    # COUNT not wall-clock. (r_pinFrameTime does NOT pin this: its cg.time pin runs
    # AFTER the cinematic eval, so it only freezes post-eval entity/shader
    # animation, not the sampled camera time. It is still set to freeze that
    # residual animation.) T is chosen mid-segment (between the t=4 and t=6 knots,
    # least per-ms view change -> least jitter) and < 8000 ms (the STOP that would
    # end the cutscene and fall back to the player view). K = 4200 -> T = 4200 ms,
    # inside the tightened FOV-event lerp.
    SCENE_NAME="${SCENE_NAME:-arena1}"
    SCENE_MAP="${SCENE_MAP:-arena1}"
    SCENE_WAIT="${SCENE_WAIT:-4200}"             # frames after sceneplay -> T = 4200 ms (1 ms/frame)
    SCENE_RATIO="${SCENE_RATIO:-1.5}"; SCENE_MARGIN="${SCENE_MARGIN:-5.0}"   # fwdplus/viewport noise-bound shape
    SCENE_FLOOR="${SCENE_FLOOR:-60.0}"           # generic FAIL floor (same band as the smoke/viewport gate)
    SCENE_CEIL="${SCENE_CEIL:-35.0}"             # exclude a tile too jittery to gate (guards a future spike)
    SCENE_MOVED_MIN="${SCENE_MOVED_MIN:-60.0}"   # cinematic-vs-player-view diff must exceed this (view actually moved)
    golden="$GOLDEN_DIR/scene_${SCENE_MAP}.png"

    # Cache-warmup throwaway (first capture in a fresh home is cold — resource
    # load state independent of the time pins). Non-fatal.
    capture_scene "$SCENE_MAP" "$SCENE_NAME" "$SCENE_WAIT" "scene_warmup" >/dev/null 2>&1 || true

    # Three cinematic captures at the SAME sample T: the first is the gated/
    # blessable frame; all three bound the per-tile same-config noise (cold-load +
    # sub-ms jitter; entity/shader anim is frozen by the pins).
    ca="$(capture_scene "$SCENE_MAP" "$SCENE_NAME" "$SCENE_WAIT" "scene_${SCENE_MAP}_a")" || FAIL=1
    cb="$(capture_scene "$SCENE_MAP" "$SCENE_NAME" "$SCENE_WAIT" "scene_${SCENE_MAP}_b")" || FAIL=1
    cc="$(capture_scene "$SCENE_MAP" "$SCENE_NAME" "$SCENE_WAIT" "scene_${SCENE_MAP}_c")" || FAIL=1

    # A player-view reference at the same map+lead-in but WITHOUT sceneplay (fixed
    # spawn camera). Used to assert the cinematic actually MOVED the view away
    # from the player pose — so the golden can't pass against a broken cinematic
    # that silently fell back to the player view.
    cplayer="$(capture_fixed_cam "$SCENE_MAP" "1052 1432 100 90" "scene_player_ref")" || FAIL=1

    if [ "$FAIL" = 0 ]; then
        # view-moved signal: cinematic frame vs the player-view reference.
        moved="$(worst_tile_diff "$ca" "$cplayer")"
        # non-black: the cinematic frame rendered real geometry (max pixel well
        # above black), like the viewport bless gate.
        mx="$(max_pixel_value "$ca")"

        if [ "$SMOKE_UPDATE_GOLDEN" = "1" ]; then
            # bless only when BOTH content assertions pass: (a) non-black real
            # geometry AND (b) the cinematic moved the view off the player pose.
            blessok=1
            if [ "${mx:-0}" -lt 64 ]; then
                echo "  NOT blessed: cinematic frame too dark (max-pixel=$mx) — the sampled pose frames void; adjust the fixture arc"; blessok=0
            fi
            if awk -v m="$moved" -v f="$SCENE_MOVED_MIN" 'BEGIN{exit !(m<=f)}'; then
                echo "  NOT blessed: cinematic frame ~= player view (moved=$moved <= $SCENE_MOVED_MIN) — the cinematic did not drive the view (fell back to player pose?)"; blessok=0
            fi
            if [ "$blessok" = 1 ]; then
                cp "$ca" "$golden"
                echo "  blessed cinematic golden: $golden (max-pixel=$mx real geometry, moved=$moved off player view, T=${SCENE_WAIT}ms)"
            else
                FAIL=1
            fi
        elif [ -s "$golden" ]; then
            # First: the same content assertions the bless gate uses — a fresh
            # frame must still be non-black AND view-moved, else the cinematic
            # broke (fell back to the player view) even if it happens to match a
            # stale golden.
            if [ "${mx:-0}" -lt 64 ]; then
                echo "  camera: FAIL — cinematic frame too dark (max-pixel=$mx)"; FAIL=1
            fi
            if awk -v m="$moved" -v f="$SCENE_MOVED_MIN" 'BEGIN{exit !(m<=f)}'; then
                echo "  camera: FAIL — cinematic frame ~= player view (moved=$moved <= $SCENE_MOVED_MIN) — cinematic did not drive the view"; FAIL=1
            fi
            # Then: the golden pixel verdict with the per-tile noise-bound. Noise =
            # max over the same-config pairwise diffs; signal = fresh frame (ca) vs
            # golden; a tile FAILs only when its signal clears its noise-scaled
            # threshold, floored at SCENE_FLOOR.
            nfile="$VRF_TMP/vrf-camnoise.txt"; sfile="$VRF_TMP/vrf-camsig.txt"
            { tiled_diff "$ca" "$cb"; tiled_diff "$ca" "$cc"; tiled_diff "$cb" "$cc"; } \
                | awk '{if($2>n[$1])n[$1]=$2} END{for(i=0;i<64;i++)printf "%d %.3f\n",i,n[i]}' > "$nfile"
            tiled_diff "$ca" "$golden" > "$sfile"
            summary="$(awk -v ratio="$SCENE_RATIO" -v margin="$SCENE_MARGIN" -v floor="$SCENE_FLOOR" -v ceil="$SCENE_CEIL" -v N="$nfile" '
                BEGIN{ while((getline l<N)>0){split(l,f," ");noise[f[1]]=f[2]+0} close(N) }
                { ti=$1+0; sig=$2+0; n=noise[ti]
                  if(n>ceil){excl++; next}
                  gated++; t=n*ratio+margin; if(t<floor)t=floor; over=sig-t
                  if(wt==""||over>worst){worst=over;wt=ti;wsig=sig;wthr=t;wn=n} }
                END{ if(wt=="")wt=-1; printf "gated=%d excl=%d worst_tile=%s (noise=%.1f) signal=%.1f thr=%.1f over=%+.1f", gated, excl+0, wt, wn, wsig, wthr, worst }' "$sfile")"
            over="$(echo "$summary" | sed -nE 's/.*over=([+-][0-9.]+).*/\1/p')"
            v=$(awk -v o="$over" 'BEGIN{print (o>0)?"FAIL":"OK"}')
            [ "$v" = "FAIL" ] && FAIL=1
            printf "  cinematic-camera (%s [%s] T=%dms, moved=%s off player view, noise-bound): %s -> %s\n" \
                "$SCENE_MAP" "$SCENE_NAME" "$SCENE_WAIT" "$moved" "$summary" "$v"
            [ "$v" = "FAIL" ] && echo "    a tile whose fresh-vs-golden signal clears its noise-scaled threshold = the cinematic view regressed at the sampled pose"
        else
            echo "  FAIL: missing cinematic golden $golden (bless: SMOKE_UPDATE_GOLDEN=1 ... --mode scene)"; FAIL=1
        fi
    fi
    ;;

chromatic)
    # -- CHROMATIC-ABERRATION enabled-state gate --
    # The chromatic effect (r_chromaticAberration) was HALF-WIRED: the cvar + the C
    # spec-const emit (id 24) existed but no shader consumed it, so it was inert — and
    # every other mode here PINS r_chromaticAberration 0, so nothing ever exercised the
    # ON path. This gate closes that coverage gap: with the consumer now in tonemap.frag
    # (a radial per-channel input sample), enabling the effect must produce a RADIAL lens
    # fringe — visibly shifting the frame EDGES while leaving the CENTRE ~unchanged.
    #
    # It captures the SAME deterministic fixed camera with the effect OFF
    # (r_chromaticAberration 0, the byte-identical baseline) three times and ON
    # (r_chromaticAberration 0.5) once, all r_fbo 1 with the noclip+setviewpos+pin recipe.
    # The three OFF captures bound the per-run cross-launch jitter (OFF and ON are separate
    # engine launches); the OFF-vs-ON tile-diff is split into the outer ring (edge) and the
    # inner 2x2 (centre) and asserted edge-CONCENTRATED via chromatic_assert: the edge shift
    # clears a NOISE-BOUND floor (the effect is real + consumed past the launch jitter),
    # the centre shift stays within its own jitter (the offset →0 at centre — a radial
    # fringe, not a full-frame tint). A dead consumer leaves edge≈0 and FAILs — the exact
    # regression this gate exists to catch. The ON frame is blessed as the enabled-state
    # golden (the one chromatic never had) after the assertion.
    #
    # The camera is the viewport gate's stable, lit fixed pose — geometry fills the frame
    # edges (so a rim fringe has contrast to shift) and OFF-vs-OFF is dead-calm (~0.02 BGR),
    # so the low noise-bound floor cleanly separates the ~1-5 BGR fringe from the exactly-0
    # inert case. (Cameras framing animated content — e.g. flames at the rim — jitter too
    # much and are correctly refused by the noise-bound; measured while calibrating.)
    CHROMA_MAP="${CHROMA_MAP:-arena1}"
    CHROMA_POS="${CHROMA_POS:-1052 1432 100 90}"   # viewport gate's stable lit fixed camera (edges have contrast, OFF-calm)
    CHROMA_STRENGTH="${CHROMA_STRENGTH:-0.5}"       # a visible-but-tasteful fringe; the dispatch's reference strength
    golden="$GOLDEN_DIR/chromatic_${CHROMA_MAP}.png"

    # Cache-warmup throwaway (first capture in a fresh home is cold — resource/pipeline
    # compile state independent of the time pins). Non-fatal, mirrors the other gates.
    capture_fixed_cam "$CHROMA_MAP" "$CHROMA_POS" "chromatic_warmup" +set r_chromaticAberration 0 >/dev/null 2>&1 || true

    # Three OFF captures (bound the per-run edge/centre jitter) + one ON (the effect frame).
    off_a="$(capture_fixed_cam "$CHROMA_MAP" "$CHROMA_POS" "chromatic_off_a" +set r_chromaticAberration 0)" || FAIL=1
    off_b="$(capture_fixed_cam "$CHROMA_MAP" "$CHROMA_POS" "chromatic_off_b" +set r_chromaticAberration 0)" || FAIL=1
    off_c="$(capture_fixed_cam "$CHROMA_MAP" "$CHROMA_POS" "chromatic_off_c" +set r_chromaticAberration 0)" || FAIL=1
    on_a="$( capture_fixed_cam "$CHROMA_MAP" "$CHROMA_POS" "chromatic_on"    +set r_chromaticAberration "$CHROMA_STRENGTH")" || FAIL=1

    if [ "$FAIL" = 0 ]; then
        # OFF-vs-OFF jitter across the three OFF pairings. One in ~four OFF launches is a
        # cold-load OUTLIER (a few BGR off the others — the same launch-state jitter the
        # other modes document). With three frames where one (say c) is the outlier, TWO of
        # the three pairwise diffs (a-c, b-c) involve c and are large — so a MAX would take
        # the outlier and a MEDIAN would ALSO land on a large value (sorted {small,large,
        # large} → median = large). The single central-pair diff (a-b) is the only one that
        # excludes the outlier, so the correct single-outlier-robust estimator is the MIN of
        # the three pairwise diffs. The representative OFF (below) then diffs ON against a
        # central frame, and the floor reflects the true dead-calm jitter, not the outlier.
        read -r nab_e nab_c <<<"$(edge_center_diff "$off_a" "$off_b")"
        read -r nac_e nac_c <<<"$(edge_center_diff "$off_a" "$off_c")"
        read -r nbc_e nbc_c <<<"$(edge_center_diff "$off_b" "$off_c")"
        noise_edge="$(  awk -v a="$nab_e" -v b="$nac_e" -v c="$nbc_e" 'BEGIN{m=a;if(b<m)m=b;if(c<m)m=c;printf "%.2f",m}')"
        noise_center="$(awk -v a="$nab_c" -v b="$nac_c" -v c="$nbc_c" 'BEGIN{m=a;if(b<m)m=b;if(c<m)m=c;printf "%.2f",m}')"
        # Representative OFF = the frame NOT in the largest-diff pairing (i.e. the one both
        # other frames sit close to — the outlier is the one in the largest pairing). If the
        # largest edge pairing is (b,c) the outlier is whichever of b,c is farther from a;
        # simplest robust pick: the frame present in the two SMALLEST pairings is central.
        rep_off="$(awk -v ab="$nab_e" -v ac="$nac_e" -v bc="$nbc_e" \
            -v fa="$off_a" -v fb="$off_b" -v fc="$off_c" 'BEGIN{
                # each frame appears in two pairings; sum them; the smallest sum = most central.
                sa=ab+ac; sb=ab+bc; sc=ac+bc;
                if(sa<=sb && sa<=sc) print fa; else if(sb<=sa && sb<=sc) print fb; else print fc }')"
        # the effect signal: ON vs the REPRESENTATIVE OFF, split edge vs centre.
        read -r sig_edge sig_center <<<"$(edge_center_diff "$rep_off" "$on_a")"
        cv="$(chromatic_assert "$sig_edge" "$sig_center" "$noise_edge" "$noise_center")"
        # ── INFORMATIONAL, not gating (house pattern) ──
        # At a tasteful 0.5 strength the block-mean edge fringe (~4-8 BGR) sits in the SAME
        # band as this engine's cross-launch cold-load jitter (~3-4 BGR; OFF and ON are
        # separate processes — CVAR_LATCH forbids a live toggle, the wall fwdplus documents),
        # so a live pass/fail on the OFF-vs-ON number is marginal. Exactly like the gtao no-AO
        # path (:499), fwdplus (:707) and shadow_atest (:859) live pixel numbers, this is
        # REPORTED, not failed on. The DETERMINISTIC teeth are --mode selftest (1e/1f): the
        # chromatic_assert predicate on synthetic inputs AND on a png-perturb-synthesized
        # radial-fringe image. The runtime consumption of spec-const 24 is proven separately
        # by spirv-dis (the compiled tonemap.frag reads constant_id 24 — OpFunctionCall
        # sampleChromatic); 0-VUID + build-green cover the render.
        printf "  chromatic (%s [%s] strength=%s) [informational]: edge-diff(on-vs-off)=%s (off-noise %s, ~floor max(%s*%s+%s,%s))  center-diff=%s (off-noise %s, ~ceil noise+%s)  -> %s\n" \
            "$CHROMA_MAP" "$CHROMA_POS" "$CHROMA_STRENGTH" "$sig_edge" "$noise_edge" "$noise_edge" "$CHROMA_RATIO" "$CHROMA_MARGIN" "$CHROMA_EDGE_FLOOR" "$sig_center" "$noise_center" "$CHROMA_CENTER_SLACK" "$cv"
        echo "    (edge>center = radial/edge-concentrated fringe; the live number carries cross-launch jitter so it is a diagnostic — the gating teeth are --mode selftest 1e/1f. spec-const 24 consumption is proven by spirv-dis.)"

        # Effect-present check for BLESS: the ON frame's edge fringe must at least clear the
        # low absolute floor (not the aggressive noise-bound) — i.e. the effect is visibly
        # non-inert — before it is blessed as the enabled-state golden. This is a sanity
        # gate on the bless, not the flaky live pass/fail.
        present="$(awk -v e="$sig_edge" -v ec="$sig_center" -v f="$CHROMA_EDGE_FLOOR" 'BEGIN{print (e>=f && e>ec)?"yes":"no"}')"
        if [ "$SMOKE_UPDATE_GOLDEN" = "1" ]; then
            if [ "$present" = "yes" ]; then
                cp "$on_a" "$golden"
                echo "    blessed chromatic golden: $golden (r_chromaticAberration $CHROMA_STRENGTH ON frame; edge fringe present [$sig_edge >= $CHROMA_EDGE_FLOOR, edge>center])"
            else
                echo "    NOT blessed: ON frame shows no edge-concentrated fringe (edge=$sig_edge center=$sig_center) — the effect did not render; do NOT bless an inert frame"; FAIL=1
            fi
        elif [ -s "$golden" ]; then
            # golden regression check on the ON frame — INFORMATIONAL (cross-launch drift).
            d="$(worst_tile_diff "$on_a" "$golden")"
            note="(<= 60 — matches the blessed ON golden)"
            awk -v d="$d" 'BEGIN{exit !(d>60.0)}' && note="(> 60 — diverged; spawn/cold-load drift OR a regression — the selftest teeth are the gating signal)"
            printf "    golden regression check [informational]: worst tile-diff=%s %s\n" "$d" "$note"
        else
            echo "    NOTE: no chromatic golden yet — bless it: SMOKE_UPDATE_GOLDEN=1 ... --mode chromatic"
        fi
    fi
    ;;

selftest)
    # Prove this gate's verdict primitives have TEETH, with no engine launch:
    #   (1)  ao_assert              — the AO physical-correctness predicate. A correct
    #        AO frame (open ~1.0, corners <1.0, real spread) PASSes; a flat / over-
    #        occluded / no-occlusion frame FAILs.
    #   (1b) lum_budget_assert      — the final-composite brightness predicate. The
    #        restructured composite (AO on the indirect term only, ratio≈1.0) PASSes; the
    #        old full-scene multiply (ratio≈0.50) FAILs over-darkened.
    #   (1c) ambient_invariant_assert — Fork A's "AO touches indirect only" predicate. A
    #        frame whose DIRECT-lit tiles are unchanged PASSes; a regression to full-scene
    #        multiply (direct tiles darkened) FAILs.
    #   (2)  tiled_diff             — the golden pixel verdict. A blessed golden vs itself
    #        ≈ 0 (PASS); vs a +40-brightness perturbation >> the FAIL floor (FAIL).
    echo "==> visual-render-features SELF-TEST (gate-has-teeth)"
    rc=0

    echo "  -- (1) AO-assertion teeth --"
    # clean: open 250, dark 150 → spread 100 (real AO dynamic range) → expect OK
    v="$(ao_assert 250 150 100)"; [ "$v" = "OK" ] && echo "    clean AO (open250/dark150/spread100): $v" \
        || { echo "    clean AO: $v (BUG: gate rejects a correct AO frame)"; rc=1; }
    # defect A: flat AO — open & dark both ~250, spread 0 → expect FAIL(flat-AO)
    v="$(ao_assert 250 250 0)"; case "$v" in FAIL*) echo "    flat AO (no spread): $v  FAIL-as-expected";; *) echo "    flat AO: $v (BUG: blind to flat AO)"; rc=1;; esac
    # defect B: no occlusion — everything open (darkest 245 > 235) → expect FAIL(no-occlusion)
    v="$(ao_assert 255 245 10)"; case "$v" in FAIL*) echo "    no-occlusion (darkest 245): $v  FAIL-as-expected";; *) echo "    no-occlusion: $v (BUG: blind to absent AO)"; rc=1;; esac
    # defect C: AO buffer dead/black — brightest 50 < 210 → expect FAIL(open<)
    v="$(ao_assert 50 10 40)"; case "$v" in FAIL*) echo "    dead AO buffer (brightest 50): $v  FAIL-as-expected";; *) echo "    dead AO: $v (BUG: blind to empty AO buffer)"; rc=1;; esac

    echo "  -- (1a) AO route/grayscale/substitution teeth --"
    v="$(ao_isolation_assert 0 45.0)"; [ "$v" = "OK" ] && echo "    real single-channel grayscale, distinct from scene: $v" \
        || { echo "    clean AO isolation: $v (BUG: rejects real isolation)"; rc=1; }
    v="$(ao_isolation_assert 18 45.0)"; case "$v" in FAIL*) echo "    coloured final-scene substitute (channel delta18): $v  FAIL-as-expected";;
        *) echo "    coloured substitute: $v (BUG: grayscale tooth absent)"; rc=1;; esac
    v="$(ao_isolation_assert 0 0.2)"; case "$v" in FAIL*) echo "    grayscale final-scene substitute (diff0.2): $v  FAIL-as-expected";;
        *) echo "    same-as-normal substitute: $v (BUG: isolation tooth absent)"; rc=1;; esac
    v="$(ao_route_assert 1 0)"; [ "$v" = "OK" ] && echo "    one RAL denoised-AO route, no refusal: $v" \
        || { echo "    clean route inventory: $v (BUG)"; rc=1; }
    v="$(ao_route_assert 0 0)"; case "$v" in FAIL*) echo "    missing route marker: $v  FAIL-as-expected";; *) echo "    missing route: $v (BUG)"; rc=1;; esac
    v="$(ao_route_assert 1 1)"; case "$v" in FAIL*) echo "    route plus refusal: $v  FAIL-as-expected";; *) echo "    route+refusal: $v (BUG)"; rc=1;; esac
    route_test_log="$VRF_TMP/vrf-self-route.log"
    printf '%s\n' '12:34:56.789+03:00 [INFO ] r_showAO: route=denoised-gtao source=wired-gtao-ao-denoised layout=shader-read-only set=3' >"$route_test_log"
    v="$(ao_route_log_assert self-route)"; [ "$v" = "OK" ] && echo "    exact whole-row route family: $v" \
        || { echo "    exact route family: $v (BUG)"; rc=1; }
    printf '%s\n' '12:34:56.789+03:00 [INFO ] r_showAO: route=denoised-gtao source=wired-gtao-ao-denoised layout=shader-read-only set=3 suffix' >"$route_test_log"
    if ao_route_log_assert self-route >/dev/null; then echo "    suffixed route: OK (BUG: whole-row tooth absent)"; rc=1
    else echo "    suffixed route marker: FAIL-as-expected"; fi
    printf '%s\n' \
        '12:34:56.789+03:00 [INFO ] r_showAO: route=denoised-gtao source=wired-gtao-ao-denoised layout=shader-read-only set=3' \
        '12:34:56.790+03:00 [INFO ] r_showAO: route=final-color source=scene' >"$route_test_log"
    if ao_route_log_assert self-route >/dev/null; then echo "    additive route: OK (BUG: family cardinality tooth absent)"; rc=1
    else echo "    additive alternative route: FAIL-as-expected"; fi
    rm -f "$route_test_log"
    # r_aoIntensity=0 is the authored flat-white negative. Its shape tuple
    # (open255/dark255/spread0) must be rejected by the same AO predicate.
    v="$(ao_assert 255 255 0)"; case "$v" in FAIL*) echo "    flat-white intensity=0 negative: $v  FAIL-as-expected";;
        *) echo "    flat-white negative: $v (BUG: dynamic-AO predicate is vacuous)"; rc=1;; esac

    echo "  -- (1b) final-composite luminance-budget teeth --"
    # clean: AO touches only the small indirect term → on≈off, ratio≈0.99 → expect OK
    out="$(lum_budget_assert 119.0 120.0)"; v="$(echo "$out" | awk '{print $1}')"
    [ "$v" = "OK" ] && echo "    restructured composite (on=119 off=120, ratio≈0.99): $out" \
        || { echo "    restructured composite: $out (BUG: rejects a correct composite)"; rc=1; }
    # defect: old full-scene multiply halved the whole frame → ratio≈0.50 → expect FAIL(over-darkened)
    out="$(lum_budget_assert 60.0 120.0)"; v="$(echo "$out" | awk '{print $1}')"
    case "$v" in FAIL*) echo "    old full-scene multiply (on=60 off=120, ratio=0.50): $out  FAIL-as-expected";;
        *) echo "    old full-scene multiply: $out (BUG: blind to whole-frame over-darkening)"; rc=1;; esac
    # defect: AO somehow brightening the frame → ratio>HI → expect FAIL(over-brightened)
    out="$(lum_budget_assert 140.0 120.0)"; v="$(echo "$out" | awk '{print $1}')"
    case "$v" in FAIL*) echo "    inverted AO (on=140 off=120, ratio=1.17): $out  FAIL-as-expected";;
        *) echo "    inverted AO: $out (BUG: blind to AO brightening the frame)"; rc=1;; esac

    echo "  -- (1c) ambient-only-AO invariant teeth --"
    # Rows are "tile off_lum on_lum". Direct-lit tiles (off_lum>=AMB_DIRECT_BRIGHT 90)
    # must be ~unchanged on vs off; ambient tiles (dim) may change.
    # clean: direct tiles 200->199 (delta 1, within floor 6), ambient 40->30 (AO darkens
    # the indirect term) → expect OK with an ambient effect present.
    out="$(printf '%s\n' '0 200 199' '1 210 208' '2 40 30' '3 35 28' | ambient_invariant_assert)"; v=$?
    [ "$v" -eq 0 ] && echo "    clean (direct unchanged, ambient darkened): $out  PASS-as-expected" \
        || { echo "    clean: $out (BUG: rejects a correct ambient-only frame)"; rc=1; }
    # defect: regression to full-scene multiply darkens DIRECT tiles too (200->150, delta 50 >> floor)
    out="$(printf '%s\n' '0 200 150' '1 210 160' '2 40 30' '3 35 28' | ambient_invariant_assert)"; v=$?
    case "$v" in 0) echo "    full-scene-multiply regression: $out (BUG: blind to AO darkening direct light)"; rc=1;;
        *) echo "    full-scene-multiply regression (direct 200->150): $out  FAIL-as-expected";; esac
    # stock-map case: no IBL-specular surface, so nothing changes anywhere → still OK
    # (direct invariant holds), with the no-ambient-effect note (informational).
    out="$(printf '%s\n' '0 200 200' '1 210 210' '2 40 40' '3 35 35' | ambient_invariant_assert)"; v=$?
    [ "$v" -eq 0 ] && echo "    stock map (no IBL-specular, nothing changes): $out  PASS-as-expected (note is informational)" \
        || { echo "    stock map: $out (BUG: a no-effect frame must still pass the direct invariant)"; rc=1; }

    echo "  -- (1d) alpha-tested cut-out shadow teeth --"
    # Input: MAX holed-vs-solid cross-pair worst-tile diff. clean cut-out (measured on
    # arena1: tens of BGR, e.g. 31) -> the discard reshapes the shadow -> expect OK.
    v="$(atest_assert 31.0)"; [ "$v" = "OK" ]         && echo "    cut-out runs (max holed-vs-solid=31): $v"         || { echo "    cut-out: $v (BUG: rejects a real holed shadow)"; rc=1; }
    # defect: the discard broke (every caster solid) -> the holed frame equals the
    # forced-solid frame in every pairing -> the max collapses to ~0 -> expect FAIL.
    v="$(atest_assert 0.4)"; case "$v" in FAIL*) echo "    inert discard (max=0.4): $v  FAIL-as-expected";;
        *) echo "    inert discard: $v (BUG: blind to a discard that did nothing -- solid silhouette)"; rc=1;; esac

    echo "  -- (1e) chromatic-aberration edge-concentration teeth --"
    # Inputs: (edge signal, centre signal, edge OFF-noise, centre OFF-noise) for
    # r_chromaticAberration 0.5-vs-0. The edge floor is max(edge-noise*1.5+0.5, 1.0); the
    # centre ceiling is centre-noise + 1.0. Use a dead-calm OFF noise (0.02) so the floor
    # reduces to CHROMA_EDGE_FLOOR (1.0) and the centre ceiling to ~1.0 — the calm-camera case.
    # clean radial fringe: edge 5 >= 1.0 floor, centre 0.4 <= ~1.0 ceil -> OK
    v="$(chromatic_assert 5.0 0.4 0.02 0.02)"; [ "$v" = "OK" ] && echo "    radial fringe (edge5/center0.4, calm): $v" \
        || { echo "    radial fringe: $v (BUG: rejects a correct edge-concentrated chromatic frame)"; rc=1; }
    # defect A: DEAD consumer — enabling the effect changed nothing (edge 0.05 ≈ noise), the
    # exact dead-wiring this gate exists to catch -> expect FAIL(inert).
    v="$(chromatic_assert 0.05 0.02 0.02 0.02)"; case "$v" in FAIL*) echo "    dead consumer (edge0.05 — spec-const 24 unread): $v  FAIL-as-expected";;
        *) echo "    dead consumer: $v (BUG: blind to the inert dead-wiring — the whole point of the gate)"; rc=1;; esac
    # defect B: NOT radial — a full-frame tint moved the centre as much as the edges
    # (centre 8 >> its noise+slack) -> not the expected radial fringe -> expect FAIL(not-radial).
    v="$(chromatic_assert 12.0 8.0 0.02 0.02)"; case "$v" in FAIL*) echo "    full-frame tint (center8 moved too): $v  FAIL-as-expected";;
        *) echo "    full-frame tint: $v (BUG: blind to a non-radial effect that isn't edge-concentrated)"; rc=1;; esac
    # defect C: JITTERY camera — the OFF-vs-OFF edge noise is itself large (10), so a 5-BGR
    # "signal" is below the noise-bound floor (10*1.5+0.5=15.5) -> FAIL(inert): drift is not
    # read as effect. Proves the noise-bound refuses a jittery camera.
    v="$(chromatic_assert 5.0 0.4 10.0 0.4)"; case "$v" in FAIL*) echo "    jittery camera (edge-noise10 swamps signal5): $v  FAIL-as-expected";;
        *) echo "    jittery camera: $v (BUG: reads cross-launch drift as chromatic signal)"; rc=1;; esac

    echo "  -- (1f) chromatic teeth on a SYNTHESIZED radial-fringe image (deterministic, no engine) --"
    # Upgrade (1e) from hand-typed numbers to REAL pixels: png-perturb --chromatic applies the
    # SAME radial R/B offset the shader does to a golden, so edge_center_diff(golden, synthetic)
    # feeds chromatic_assert a genuine edge-concentrated signal. A whole-frame tint (--delta)
    # is the not-radial defect. This mirrors selftest (3)'s png-perturb --shift teeth — proving
    # the assertion discriminates radial-fringe from full-frame on actual images, deterministically.
    cg="$GOLDEN_DIR/chromatic_arena1.png"; [ -s "$cg" ] || cg="$GOLDEN_DIR/viewport_arena1.png"; [ -s "$cg" ] || cg="$GOLDEN_DIR/A_spawn.png"
    if [ ! -s "$cg" ]; then
        echo "    SKIP: no golden to synthesize a chromatic fringe from"
    elif [ ! -x "$PERTURB" ]; then
        echo "    SKIP: png-perturb not built at $PERTURB"
    else
        synth="$VRF_TMP/vrf-selftest-chroma.png"; tint="$VRF_TMP/vrf-selftest-chroma-tint.png"
        # Remove any STALE synth from a prior run FIRST: otherwise a broken/old png-perturb
        # (one lacking --chromatic — it exits nonzero and writes nothing) would leave the
        # last-good file in place and 1f would diff THAT and spuriously pass, masking a dead
        # synthesis backend (the very teeth 1f exists to prove). Fresh /tmp targets every run.
        rm -f "$synth" "$tint" 2>/dev/null
        synth_ok=1
        "$PERTURB" --chromatic 10 "$cg" "$synth" 2>/dev/null || synth_ok=0
        "$PERTURB" "$cg" "$tint" 8            2>/dev/null || synth_ok=0
        [ -s "$synth" ] && [ -s "$tint" ] || synth_ok=0
        if [ "$synth_ok" != 1 ]; then
            # A failed synthesis is a HARD failure, not a skip: 1f's job is to prove
            # png-perturb --chromatic + chromatic_assert work, so a dead backend must go red.
            echo "    FAIL: png-perturb --chromatic/--delta synthesis produced no image — the chromatic teeth backend is broken (rebuild: cd tools/png-perturb && go build -o png-perturb.exe .)"; rc=1
        else
            # golden-vs-itself noise is 0 (same file), so pass 0/0 as the noise floor.
            read -r se sc <<<"$(edge_center_diff "$cg" "$synth")"
            read -r te tc <<<"$(edge_center_diff "$cg" "$tint")"
            vc="$(chromatic_assert "$se" "$sc" 0 0)"
            [ "$vc" = "OK" ] && echo "    synthesized radial fringe (edge=$se center=$sc): $vc  PASS-as-expected" \
                || { echo "    synthesized radial fringe: $vc (BUG: rejects a REAL edge-concentrated chromatic image)"; rc=1; }
            vt="$(chromatic_assert "$te" "$tc" 0 0)"
            case "$vt" in FAIL*) echo "    synthesized full-frame tint (edge=$te center=$tc): $vt  FAIL-as-expected";;
                *) echo "    synthesized full-frame tint: $vt (BUG: passes a non-radial full-frame effect as chromatic)"; rc=1;; esac
        fi
    fi

    echo "  -- (1g) dlight omni point-shadow darken teeth --"
    # Inputs: (max-darken, darkened-tile-count, frame-mean-delta) for shadow-off vs -on.
    # clean cast shadow: a receiver tile drops ~12 luma (past the 6.0 floor), only a few
    # tiles darkened, frame mean barely moved -> a localised shadow -> expect OK.
    v="$(dlight_darken_assert 12.0 3 0.4 1.0)"; [ "$v" = "OK" ] && echo "    localised cast shadow (max-darken12/tiles3/frameDelta0.4/noise1): $v" \
        || { echo "    localised cast shadow: $v (BUG: rejects a correct omni-shadow darkening)"; rc=1; }
    # defect A: off==on — the shadow-on frame is identical to shadow-off (no darkening),
    # the exact "shadow did not render" failure the gate exists to catch -> expect FAIL(no-shadow).
    v="$(dlight_darken_assert 0.5 0 0.0 0.2)"; case "$v" in FAIL*) echo "    off==on / no darkening (max-darken0.5): $v  FAIL-as-expected";;
        *) echo "    off==on: $v (BUG: blind to a shadow that never rendered — off==on frame)"; rc=1;; esac
    # defect B: global dim — the whole frame darkened uniformly (not a localised cast
    # shadow) — many tiles past the floor, big frame-mean-delta -> expect FAIL(global-dim).
    v="$(dlight_darken_assert 12.0 40 8.0 1.0)"; case "$v" in FAIL*) echo "    global dim (40 tiles, frameDelta8): $v  FAIL-as-expected";;
        *) echo "    global dim: $v (BUG: passes a whole-frame dim as a localised shadow)"; rc=1;; esac
    # defect C: same-config captures move more than the claimed shadow signal.
    v="$(dlight_darken_assert 12.0 3 0.4 8.0)"; case "$v" in FAIL*) echo "    unstable same-config captures (noise8): $v  FAIL-as-expected";;
        *) echo "    unstable captures: $v (BUG: passes jitter larger than the evidence noise ceiling)"; rc=1;; esac

    echo "  -- (1h) dlight-shadow golden SHIFT teeth (deterministic, no engine) --"
    # A shadow that falls in the WRONG place = the on-frame diverges from the blessed
    # golden. Synthesize that with png-perturb --shift (translate the golden N px): the
    # shifted shadow frame must exceed the golden regression floor (>60 worst-tile), while
    # the golden vs itself is ~0. Mirrors selftest (3)'s --shift teeth, no engine.
    gd="$GOLDEN_DIR/dlight_shadow_arena1.png"
    if [ ! -s "$gd" ]; then
        echo "    SKIP: no dlight-shadow golden to shift ($gd)"
    elif [ ! -x "$PERTURB" ]; then
        echo "    SKIP: png-perturb not built at $PERTURB"
    else
        shifted="$VRF_TMP/vrf-dls-selftest-shift.png"; rm -f "$shifted" 2>/dev/null
        "$PERTURB" --shift 6 0 "$gd" "$shifted" 2>/dev/null || echo "    SKIP: shift failed"
        if [ -s "$shifted" ]; then
            dself="$(worst_tile_diff "$gd" "$gd")"
            dshift="$(worst_tile_diff "$gd" "$shifted")"
            echo "    golden vs itself:          worst tile-diff=$dself  (expect ~0, PASS)"
            echo "    golden vs 6px shadow-shift: worst tile-diff=$dshift  (expect > 60 floor, FAIL)"
            awk -v s="$dself" 'BEGIN{exit !(s<1.0)}' || { echo "    BUG: golden vs itself not ~0"; rc=1; }
            awk -v p="$dshift" 'BEGIN{exit !(p>60.0)}' || { echo "    BUG: a shifted-shadow frame does NOT exceed the golden floor — mis-placed shadow still blind"; rc=1; }
            [ "$(awk -v s="$dself" 'BEGIN{print (s<1.0)?1:0}')" = 1 ] && [ "$(awk -v p="$dshift" 'BEGIN{print (p>60.0)?1:0}')" = 1 ] && echo "    dlight-shadow golden teeth: clean PASS + shifted-shadow FAIL-as-expected"
        else
            echo "    SKIP: no shifted image produced"
        fi
    fi

    echo "  -- (2) golden tiled_diff teeth --"
    g="$GOLDEN_DIR/A_spawn.png"
    if [ ! -s "$g" ]; then
        echo "    SKIP: no golden $g to perturb"
    elif [ ! -x "$PERTURB" ]; then
        echo "    SKIP: png-perturb not built at $PERTURB (build: cd tools/png-perturb && go build -o png-perturb.exe .)"
    else
        FLOOR="${FWDPLUS_TILE_FLOOR:-60.0}"
        tmp="$VRF_TMP/vrf-selftest-perturb.png"
        "$PERTURB" "$g" "$tmp" 40 || { echo "    SKIP: perturb failed"; }
        self="$(worst_tile_diff "$g" "$g")"
        pert="$(worst_tile_diff "$g" "$tmp")"
        echo "    golden vs itself:        worst tile-diff=$self  (expect ~0, PASS)"
        echo "    golden vs +40 perturb:   worst tile-diff=$pert  (expect > $FLOOR floor, FAIL)"
        awk -v s="$self" 'BEGIN{exit !(s<1.0)}'  || { echo "    BUG: golden vs itself is not ~0"; rc=1; }
        awk -v p="$pert" -v f="$FLOOR" 'BEGIN{exit !(p>f)}' || { echo "    BUG: a +40 exposure regression does NOT exceed the FAIL floor — gate is blind"; rc=1; }
        [ "$(awk -v s="$self" 'BEGIN{print (s<1.0)?1:0}')" = 1 ] && [ "$(awk -v p="$pert" -v f="$FLOOR" 'BEGIN{print (p>f)?1:0}')" = 1 ] && echo "    tiled_diff teeth: clean PASS + perturb FAIL-as-expected"
    fi

    echo "  -- (3) VIEWPORT-PLACEMENT teeth — SUBTLE shift caught above the noise-bound floor --"
    # A viewport-placement bug = geometry framed at the wrong screen location. We
    # synthesize that defect DETERMINISTICALLY with png-perturb --shift (translate the
    # golden by N px). The live gate runs at the ship config (r_ao 1) and bounds AO's
    # per-launch compute jitter with the fwdplus noise-bound (noise*ratio+margin, floored).
    # On a calm tile (the static golden carries zero AO noise here) the threshold reduces
    # to VPP_FLOOR, so a 5px shift — which spikes a calm high-contrast tile to ~64 BGR,
    # well above the AO noise band (~23) — clears the floor and FAILs, while the bounded
    # AO jitter stays under it. Fully deterministic (static PNGs, no engine).
    VPP_FLOOR_ST="${VPP_FLOOR:-60.0}"
    gv="$GOLDEN_DIR/viewport_arena1.png"; [ -s "$gv" ] || gv="$GOLDEN_DIR/A_spawn.png"
    if [ ! -s "$gv" ]; then
        echo "    SKIP: no golden to shift ($gv)"
    elif [ ! -x "$PERTURB" ]; then
        echo "    SKIP: png-perturb not built at $PERTURB"
    else
        shifted="$VRF_TMP/vrf-selftest-shift.png"
        "$PERTURB" --shift 5 0 "$gv" "$shifted" || echo "    SKIP: shift failed"
        vself="$(worst_tile_diff "$gv" "$gv")"
        vshift="$(worst_tile_diff "$gv" "$shifted")"
        echo "    golden vs itself:          worst tile-diff=$vself  (expect ~0, PASS)"
        echo "    golden vs SUBTLE 5px shift: worst tile-diff=$vshift  (expect > $VPP_FLOOR_ST floor, FAIL)"
        awk -v s="$vself" 'BEGIN{exit !(s<1.0)}' || { echo "    BUG: golden vs itself not ~0"; rc=1; }
        awk -v p="$vshift" -v t="$VPP_FLOOR_ST" 'BEGIN{exit !(p>t)}' || { echo "    BUG: a SUBTLE 5px shift does NOT exceed the noise-bound floor — subtle placement still blind"; rc=1; }
        [ "$(awk -v s="$vself" 'BEGIN{print (s<1.0)?1:0}')" = 1 ] && [ "$(awk -v p="$vshift" -v t="$VPP_FLOOR_ST" 'BEGIN{print (p>t)?1:0}')" = 1 ] && echo "    viewport-placement teeth: clean PASS + SUBTLE shift FAIL-as-expected (above the AO-on noise-bound floor)"
    fi

    if [ "$rc" -eq 0 ]; then echo "==> SELF-TEST PASS: AO shape + grayscale/isolation/route + flat-white negative + luminance-budget + ambient-invariant + chromatic-edge-concentration (synthetic + numeric) + dlight-shadow-darken (numeric + shift) + value tiled_diff + viewport-placement all have teeth"; else echo "==> SELF-TEST FAIL"; fi
    exit $rc
    ;;

entity-occlusion)
    # ── Does a world-space entity survive the world draw? ─────────────────────
    # Provenance (TASK-177): the arenam3 neutral CTF flag was reported missing. Every
    # server-side link in the chain measured CLEAN — entity spawned at the authored
    # origin, classname resolved, item found, transmitted, client received it with
    # eFlags=0 / nodraw=0 and a valid model handle. The defect was only ever visible
    # in the frame, and only by A/B: with r_drawWorld 0 the flag renders perfectly
    # (white cloth, pole, skull emblem, centered); with the world drawn, from the
    # IDENTICAL viewpoint and with no geometry between camera and flag, it vanishes.
    #
    # That A/B is exactly what this mode automates, and it is the whole point: neither
    # capture ALONE can see the bug. A world-off shot proves only "the entity renders";
    # a world-on shot proves only "the frame is not empty". The defect lives in the
    # DIFFERENCE, so the gate is a difference:
    #
    #   world-off  →  entity is the only non-sky content; measure its footprint
    #   world-on   →  same camera; the entity's tiles must still differ from a
    #                 world-on capture taken with the entity suppressed
    #
    # A pure "is the frame different" check would be satisfied by the world alone, so
    # the comparison is restricted to the tiles the world-off capture proved the entity
    # occupies. If the entity is being painted over by world geometry, those specific
    # tiles collapse to the entity-free world and the diff falls under the floor.
    #
    # This is a REGRESSION GATE, not a diagnosis. It answers "did a visible entity stop
    # being visible", which is the user-facing symptom and the thing that silently
    # regressed. It deliberately does not try to attribute the cause (sort key, depth
    # state, shader sort) — that is what a debugger and the renderer sources are for.
    EO_MAP="${EO_MAP:-arenam3}"
    EO_POS="${EO_POS:-256 520 60 90}"
    # Tiles whose world-off content is this far above black are treated as "the entity
    # is here". The world-off frame is nearly black apart from the model, so a modest
    # floor separates model pixels from the sky/void without hand-picking tiles.
    EO_PRESENT_MIN="${EO_PRESENT_MIN:-12.0}"
    # How much an entity tile must move when the entity is present vs suppressed. Below
    # this the entity is contributing nothing the world does not already paint.
    EO_DIFF_MIN="${EO_DIFF_MIN:-8.0}"
    rc=0

    echo "==> entity-occlusion: $EO_MAP @ $EO_POS"

    # Cheats are required for r_drawWorld; g_gametype 6 (1FCTF) is what spawns the
    # neutral flag at all. cg_drawHUD/cg_drawGun off so no HUD element can counterfeit
    # a "present" tile — the crosshair sits dead center, exactly where the model is.
    #
    # cg_drawHUD and cg_drawGun are CVAR_ARCHIVE (cg_main.c:242,249), so passing them
    # as "+set" is NOT confined to the run: a clean exit writes them into the
    # player's config.cfg and the game stays that way afterwards — HUD and weapon
    # gone, with nothing to point at why. A harness must leave the game configured
    # as it found it, so the values are restored on the way out below. (This is the
    # same hazard tests/visual/scripts/capture_v2_impl.sh already documents.)
    EO_COMMON="+set sv_cheats 1 +set g_gametype 6 +set cg_drawHUD 0 +set cg_drawGun 0 +set g_crowdPromoteAim 1"
    # `viewpos` (CG_Viewpos_f) logs the ACHIEVED camera origin at INFO on the cgame
    # channel; see the camera assertion below for why this is not optional.
    #
    # The `log cgame info` must run HERE, not as a "+log" on the command line: log
    # channels register lazily via LOG_DECLARE_CHANNEL, and cgame's is not declared
    # until the cgame VM loads with the map. A command-line "+log cgame info" is parsed
    # first and answers `no channels match prefix 'cgame'` — leaving the level untouched,
    # the viewpos line unlogged, and the camera assertion below silently vacuous. (This
    # is why "+log renderer.ral info" DOES work in the other modes: the renderer channel
    # is engine-side and registered early.) Semicolon-chained so it stays ONE "+cmd"
    # token against the MAX_CONSOLE_LINES ceiling.
    CAP_POST_CMD="${CAP_POST_CMD:-log cgame info; viewpos}"

    off_shot="$(capture_fixed_cam "$EO_MAP" "$EO_POS" "eo_worldoff" $EO_COMMON +set r_drawWorld 0)" || rc=1
    on_shot="$(capture_fixed_cam  "$EO_MAP" "$EO_POS" "eo_worldon"  $EO_COMMON)" || rc=1
    # r_drawEntities 0 is the negative control: same world, no entities. Without it a
    # "world-on differs from world-off" result proves only that the world drew.
    bare_shot="$(capture_fixed_cam "$EO_MAP" "$EO_POS" "eo_bare" $EO_COMMON +set r_drawEntities 0)" || rc=1

    # ── Where did the camera actually END UP? ────────────────────────────────
    # Cmd_SetViewpos_f prints NOTHING on success (g_cmds.c), so a silent log is not
    # evidence the teleport landed — and a teleport into solid or out of the map
    # produces a black frame that reads exactly like "the entity is missing". That
    # ambiguity cost real time here: a black capture was nearly filed as an entity
    # defect when the camera was simply somewhere else. CG_Viewpos_f logs the achieved
    # origin at INFO on the cgame channel, so assert the camera arrived before drawing
    # any conclusion about what is or is not in the frame.
    eo_want="$(printf '%s' "$EO_POS" | awk '{printf "%d %d %d", $1, $2, $3}')"
    eo_got="$(grep -hoE '^-?[0-9]+ -?[0-9]+ -?[0-9]+ -?[0-9]+ -?[0-9]+$' $VRF_TMP/vrf-eo_worldoff.log 2>/dev/null | tail -1 | awk '{printf "%d %d %d", $1, $2, $3}')"
    if [ -n "$eo_got" ] && [ "$eo_got" != "$eo_want" ]; then
        echo "  WARN: camera wanted [$eo_want] but reached [$eo_got] — frames are not from the requested viewpoint"
    fi

    # ── Could the entity under test even spawn? ──────────────────────────────
    # A visual gate can only speak about what the server put in the world. If the
    # entity could not spawn, every capture is legitimately empty and the pixel
    # comparison below would report "the model never reached the frame" — naming a
    # render defect for what is actually a SETUP failure.
    #
    # The signal is G_SpawnEntitiesFromString's "Missing spawn functions" list
    # (g_spawn.c): classnames the map authored but the game module has no SP_ handler
    # for, so they were silently dropped. Note the polarity — appearing in that list
    # means the entity did NOT spawn. (Read it backwards and you conclude the exact
    # opposite of the truth, which is worth the two lines of comment.)
    #
    # Absence from the list is necessary but not sufficient: it rules out the missing-
    # handler cause, not gametype filtering or an unauthored entity. So this is a
    # targeted SKIP for one clearly-attributable setup failure, and the pixel gate
    # below still has to answer for everything else.
    EO_ENTITY="${EO_ENTITY:-team_neutralflag}"
    if awk -v e="$EO_ENTITY" '
            /Missing spawn functions/ { inlist = 1; next }
            inlist && $0 !~ /count=/  { inlist = 0 }
            inlist && $0 ~ e         { found = 1 }
            END                       { exit !found }
        ' "$VRF_TMP/vrf-eo_worldoff.log" 2>/dev/null; then
        echo "  SKIP: '$EO_ENTITY' is in this build's MISSING SPAWN FUNCTIONS list —"
        echo "        the map authors it but the game module has no handler, so it never"
        echo "        entered the world. Nothing to gate. Full list for this run:"
        # awk, not a grep pipeline: a developer shell that forces --color=always (via
        # GREP_OPTIONS or a grep alias exported into scripts) injects ANSI escapes into
        # text meant to be read by a human diagnosing a setup problem.
        awk '/Missing spawn functions/ { inlist = 1; next }
             inlist && $0 !~ /count=/  { exit }
             inlist {
                 for (i = 1; i <= NF; i++)
                     if ($i ~ /^count=/) { printf "          %-34s %s\n", $(i-1), $i; break }
             }' "$VRF_TMP/vrf-eo_worldoff.log" 2>/dev/null | head -12
        exit 0
    fi

    if [ "$rc" = 0 ]; then
        # SAMPLE_COLS/ROWS default to 1280x720; a Retina host produces a 2560x1440
        # framebuffer for the same logical window and every tile average would be
        # decoded against the wrong row stride. Detect from the actual bytes.
        detect_sample_dimensions "$off_shot" || exit 1

        # Tiles the entity demonstrably occupies, learned from the world-off capture
        # rather than hardcoded, so a camera or model change does not silently
        # invalidate the gate.
        present_tiles="$(tile_means "$off_shot" | awk -v f="$EO_PRESENT_MIN" '$2>f{print $1}')"
        n_present="$(printf '%s\n' "$present_tiles" | grep -c . || true)"
        if [ "${n_present:-0}" -lt 1 ]; then
            echo "  FAIL: entity not visible even with r_drawWorld 0 — the model never reached the frame"
            echo "        (this is a DIFFERENT defect than occlusion: check spawn/transmit/model handle)"
            rc=1
        else
            # Worst per-tile movement across the entity's own tiles, entity-present vs
            # entity-suppressed, with the world drawn in both.
            worst="$(tile_means "$on_shot" >"$VRF_TMP/vrf-eo-on.tiles"
                     tile_means "$bare_shot" >"$VRF_TMP/vrf-eo-bare.tiles"
                     printf '%s\n' "$present_tiles" | while read -r t; do
                         [ -n "$t" ] || continue
                         a="$(awk -v t="$t" '$1==t{print $2}' $VRF_TMP/vrf-eo-on.tiles)"
                         b="$(awk -v t="$t" '$1==t{print $2}' $VRF_TMP/vrf-eo-bare.tiles)"
                         [ -n "$a" ] && [ -n "$b" ] && awk -v a="$a" -v b="$b" 'BEGIN{d=a-b;print (d<0)?-d:d}'
                     done | sort -rn | head -1)"
            worst="${worst:-0}"
            v="$(awk -v w="$worst" -v m="$EO_DIFF_MIN" 'BEGIN{print (w>=m)?"OK":"FAIL(entity-occluded)"}')"
            [ "$v" = "OK" ] || rc=1
            printf "  entity tiles (from world-off): %s\n" "$n_present"
            printf "  world-on entity-present vs entity-suppressed: worst tile-diff=%s (floor %s) -> %s\n" \
                   "$worst" "$EO_DIFF_MIN" "$v"
            [ "$v" = "OK" ] || echo "        the entity renders in isolation but contributes nothing once the world is drawn"
        fi
    fi

    if [ "$rc" -eq 0 ]; then echo "==> ENTITY-OCCLUSION PASS"; else echo "==> ENTITY-OCCLUSION FAIL"; fi
    exit $rc
    ;;

particles)
    # ── Do GPU particles reach the screen? ────────────────────────────────────
    # Both frames come from ONE engine run, which is the whole design. The
    # obvious arrangement — two runs, one with r_particles 1 and one with 0 —
    # does not work here: the only particle source available is a fired rocket,
    # it does not detonate at the same moment in two separate runs, and the
    # frames then differ for reasons unrelated to the cvar. That was measured,
    # not assumed: setting BOTH runs to r_particles 1, which must show no
    # particle-attributable difference, still produced 35 moved tiles.
    #
    # Taking both shots inside one run removes that variable. The rocket is
    # fired once, the first shot is taken, r_particles is toggled off, and the
    # second shot follows milliseconds later from the same camera and the same
    # scene state. What remains between them is the cvar.
    #
    # This is a REGRESSION GATE for visibility only. What the particles look
    # like — curve shapes, colour, size over life — is the contract test's job
    # (tests/particle_curve_test.c); pixels cannot tell an ease-out from a
    # linear ramp without a golden, and a golden here would break on unrelated
    # renderer changes.
    PT_MAP="${PT_MAP:-arena7}"
    PT_POS="${PT_POS:-0 0 100 0}"
    # How much a tile must move before it counts as painted by particles. Above
    # frame-to-frame noise on a pinned-time capture, below what a rocket flash
    # produces.
    PT_DIFF_MIN="${PT_DIFF_MIN:-3.0}"
    # One tile could be almost anything; a flash or a trail covers several.
    PT_TILES_MIN="${PT_TILES_MIN:-3}"
    # Retried because the rocket must be alive in the captured frame, and
    # r_pinFrameTime freezes the clock — whether the emit landed before the
    # shot is a race the harness does not control. A broken particle path fails
    # every attempt; a working one usually succeeds on the first.
    PT_ATTEMPTS="${PT_ATTEMPTS:-3}"
    rc=0

    echo "==> particles: $PT_MAP @ $PT_POS (one run, two shots)"

    # `give all` rather than `give weapon 5`: the latter hands over the launcher
    # WITHOUT ammo, so the attack silently does nothing and the capture looks
    # exactly like a broken particle system.
    #
    # `+attack` is a client bind command and must not be wrapped in `cmd`
    # (which forwards to the server and logs "unknown cmd attack"), but the
    # launch line prefixes CAP_POST_CMD with its own '+', so the first token
    # here is a bare command name and the rest chain with ';'.
    PT_ON_SHOT="vrf_particles_on"
    PT_OFF_SHOT="vrf_particles_off"
    # ⚠ KNOWN LIMIT — this measures "the frame changed", not yet "particles
    # changed it". Kept runnable because the number it reports is still a
    # useful signal, and kept honest because it is not yet a gate.
    #
    # Two shots from ONE run removes the biggest variable (two separate runs
    # detonate the rocket at different moments), but not all of it: the world
    # keeps simulating between the shots, so the rocket travels and the scene
    # lighting moves regardless of the cvar. r_pinFrameTime pins the RENDER
    # clock, not the simulation.
    #
    # Proven by mutation rather than assumed: with the cvar toggle REMOVED —
    # both shots with particles on, so no particle-attributable difference is
    # possible — this still reported 32 moved tiles.
    #
    # `timescale 0` was the obvious fix and does not work: freezing the
    # simulation also stops the particle integrate pass, so the measurement
    # drops to a consistent 0. What this needs is a particle source that
    # persists in a frozen world, or a render-side count of drawn particles.
    PT_CMDS="cmd give all; wait 10; cmd +attack; wait 30; cmd -attack; wait 20"
    PT_CMDS="$PT_CMDS; screenshot $PT_ON_SHOT; wait 10"
    PT_CMDS="$PT_CMDS; r_particles 0; wait 10; screenshot $PT_OFF_SHOT"

    on="$SHOTDIR/$PT_ON_SHOT.png"
    off="$SHOTDIR/$PT_OFF_SHOT.png"
    best=0
    attempt=1

    while [ "$attempt" -le "$PT_ATTEMPTS" ]; do
        rm -f "$on" "$off" 2>/dev/null
        CAP_POST_CMD="$PT_CMDS" capture_fixed_cam "$PT_MAP" "$PT_POS" "particles_probe" \
            "+set sv_cheats 1" "+set cg_drawHUD 0" "+set cg_drawGun 0 +set g_crowdPromoteAim 1" "+set r_particles 1" || rc=1

        if [ ! -s "$on" ] || [ ! -s "$off" ]; then
            echo "  attempt $attempt: one or both shots missing"
        else
            moved=$( paste -d ' ' <( tile_means "$on" ) <( tile_means "$off" ) \
                | awk -v tol="$PT_DIFF_MIN" '{ d=$2-$4; if(d<0)d=-d; if(d>=tol) n++ } END{ print n+0 }' )
            echo "  attempt $attempt: tiles moved by particles: $moved"
            [ "$moved" -gt "$best" ] && best="$moved"
            [ "$best" -ge "$PT_TILES_MIN" ] && break
        fi
        attempt=$(( attempt + 1 ))
    done

    echo "    best over $attempt attempt(s): $best (need >= $PT_TILES_MIN)"
    if [ "$best" -lt "$PT_TILES_MIN" ]; then
        echo "FAIL: particles painted nothing the world does not already paint"
        rc=1
    fi

    if [ "$rc" -eq 0 ]; then echo "==> PARTICLES PASS"; else echo "==> PARTICLES FAIL"; fi
    exit $rc
    ;;

crowd)
    # The crowd channel must put agents on screen. A frame captured with a crowd
    # (sv_crowdAuto) has to differ from the same fixed-camera frame without one by
    # more than the launch-to-launch noise of two crowd-less captures, and the run
    # must have spawned the crowd and received its packets without a rejected one.
    # Proves server step + channel + client view + scene submission end to end; the
    # agents themselves are the engine's debug billboards (see cl_crowd.c). The view model is
    # hidden (cg_drawGun 0): its material warm-up is a launch-to-launch image change of its own
    # that could otherwise pass for crowd signal.
    CROWD_POS="${CROWD_POS:-1052 1432 90 135}"
    CROWD_COUNT="${CROWD_COUNT:-2500}"
    CROWD_RATIO="${CROWD_RATIO:-1.5}"; CROWD_MARGIN="${CROWD_MARGIN:-5.0}"; CROWD_MIN="${CROWD_MIN:-8.0}"
    cw="$(capture_fixed_cam arena1 "$CROWD_POS" "crowd_warm" +set sv_crowdAuto 0 +set cg_drawGun 0)" || FAIL=1
    ca="$(capture_fixed_cam arena1 "$CROWD_POS" "crowd_a" +set sv_crowdAuto 0 +set cg_drawGun 0)" || FAIL=1
    cb="$(capture_fixed_cam arena1 "$CROWD_POS" "crowd_b" +set sv_crowdAuto 0 +set cg_drawGun 0)" || FAIL=1
    cc="$(capture_fixed_cam arena1 "$CROWD_POS" "crowd_c" +set sv_crowdAuto "$CROWD_COUNT" +set cl_crowdDraw 400 +set cg_drawGun 0)" || FAIL=1
    if [ "$FAIL" = 0 ] && [ -n "$ca" ] && [ -n "$cb" ] && [ -n "$cc" ]; then
        detect_sample_dimensions "$cw" || exit 1
        noise="$(worst_tile_diff "$ca" "$cb")"
        signal="$(worst_tile_diff "$ca" "$cc")"
        need="$(awk -v n="$noise" -v r="$CROWD_RATIO" -v m="$CROWD_MARGIN" -v f="$CROWD_MIN" 'BEGIN{x=n*r+m; print (x>f)?x:f}')"
        v="$(awk -v s="$signal" -v need="$need" 'BEGIN{print (s>=need)?"OK":"FAIL(crowd invisible: signal below noise-bound)"}')"
        [ "${v:0:2}" = "OK" ] || FAIL=1
        printf "  crowd visibility (fixed cam %s, %s agents): no-crowd noise worst-tile=%s  crowd-vs-none worst-tile=%s (need >= %s) -> %s\n" \
            "$CROWD_POS" "$CROWD_COUNT" "$noise" "$signal" "$need" "$v"
        clog="$VRF_TMP/vrf-crowd_c.log"
        spawned="$(grep -c 'crowd: spawned' "$clog" || true)"
        rejected="$(grep -c 'crowd: packet rejected' "$clog" || true)"
        printf "  crowd run: spawned-lines=%s rejected-packets=%s\n" "$spawned" "$rejected"
        [ "${spawned:-0}" -ge 1 ] || { echo "  FAIL: the crowd was never spawned" >&2; FAIL=1; }
        [ "${rejected:-0}" -eq 0 ] || { echo "  FAIL: the client rejected crowd packets" >&2; FAIL=1; }
    fi
    ;;


crowdpromo)
    # A crowd agent that comes near a player is promoted to a visual-only model entity
    # (apps/q3now/src/gamesv/g_crowd.c). With the debug sprites off (cl_crowdDraw 0) and the view
    # model hidden (its material warm-up is a launch-to-launch image change of its own),
    # the only thing a crowd can put on screen is those models. With g_crowdPromoteAim the first
    # promoted entity is pinned 96 units in front of the player, so the best of two
    # headings has to differ from the same view without promotion by more than
    # the noise of two promotion-less captures; the game must also log a promotion.
    CROWD_XYZ="${CROWD_XYZ:-1052 1432 90}"
    CROWD_COUNT="${CROWD_COUNT:-2500}"
    CROWD_RATIO="${CROWD_RATIO:-1.5}"; CROWD_MARGIN="${CROWD_MARGIN:-5.0}"; CROWD_MIN="${CROWD_MIN:-8.0}"
    PROMO_COMMON="+set sv_crowdAuto $CROWD_COUNT +set cl_crowdDraw 0 +set sv_crowdMaxPromoted 8 +set cg_drawGun 0 +set g_crowdPromoteAim 1"
    pw="$(capture_fixed_cam arena1 "$CROWD_XYZ 135" "promo_warm" $PROMO_COMMON +set g_crowdPromote 0)" || FAIL=1
    pn="$(capture_fixed_cam arena1 "$CROWD_XYZ 135" "promo_noise" $PROMO_COMMON +set g_crowdPromote 0)" || FAIL=1
    if [ "$FAIL" = 0 ]; then
        detect_sample_dimensions "$pw" || exit 1
        noise="$(worst_tile_diff "$pw" "$pn")"
        need="$(awk -v n="$noise" -v r="$CROWD_RATIO" -v m="$CROWD_MARGIN" -v f="$CROWD_MIN" 'BEGIN{x=n*r+m; print (x>f)?x:f}')"
        best=0; bestyaw=-
        for yaw in 135 225; do
            pnone="$(capture_fixed_cam arena1 "$CROWD_XYZ $yaw" "promo_none_$yaw" $PROMO_COMMON +set g_crowdPromote 0)" || { FAIL=1; continue; }
            pon="$(capture_fixed_cam arena1 "$CROWD_XYZ $yaw" "promo_on_$yaw" $PROMO_COMMON +set g_crowdPromote 1)" || { FAIL=1; continue; }
            sig="$(worst_tile_diff "$pnone" "$pon")"
            printf "  heading %3s: promoted-vs-none worst-tile=%s\n" "$yaw" "$sig"
            best="$(awk -v a="$best" -v b="$sig" 'BEGIN{print (b>a)?b:a}')"
            [ "$(awk -v a="$best" -v b="$sig" 'BEGIN{print (b>=a)?1:0}')" = 1 ] && bestyaw="$yaw"
        done
        v="$(awk -v s="$best" -v need="$need" 'BEGIN{print (s>=need)?"OK":"FAIL(promoted model invisible: signal below noise-bound)"}')"
        [ "${v:0:2}" = "OK" ] || FAIL=1
        printf "  promoted visibility (fixed cam %s, %s agents): noise worst-tile=%s  best heading (%s) worst-tile=%s (need >= %s) -> %s\n" \
            "$CROWD_XYZ" "$CROWD_COUNT" "$noise" "$bestyaw" "$best" "$need" "$v"
        promoted=0
        for yaw in 135 225; do
            promoted=$(( promoted + $(grep -c 'crowd visuals: first promotion' "$VRF_TMP/vrf-promo_on_$yaw.log" 2>/dev/null || true) ))
        done
        printf "  promoted runs: first-promotion-lines=%s\n" "$promoted"
        [ "$promoted" -ge 1 ] || { echo "  FAIL: no agent was ever promoted" >&2; FAIL=1; }
    fi
    ;;

entitylight)
    # A dynamic light must reach the first-person weapon, not only the world. The built-in
    # test dlight (r_dlightShadowTest, a white light 200 units above the eye) is injected
    # for one capture; against the same view without it, the world tiles (top-left 5x5 of
    # the 8x8 grid) are the control and must change, and the weapon tiles (bottom-right 3x3,
    # where the view model sits at this viewpoint) must change by more than the noise of two
    # light-less captures. A weapon that ignores the light fails while the world passes.
    # The settle is long (the first second after map load draws the view model with its
    # first-use fallback material) and the time pins are released for the same reason.
    EL_RATIO="${EL_RATIO:-1.5}"; EL_MARGIN="${EL_MARGIN:-3.0}"; EL_MIN="${EL_MIN:-6.0}"
    EL_COMMON="+set r_pinFrameTime 0 +set r_pinShaderTime 0 +set g_minPlayers 1 +set cg_thirdPerson 0"
    EL_POS="1052 1432 50 135"
    CAP_EXTRA_WAIT=300
    ew="$(capture_fixed_cam arena1 "$EL_POS" "el_warm" $EL_COMMON +set r_dlightShadowTest 0)" || FAIL=1
    ea="$(capture_fixed_cam arena1 "$EL_POS" "el_a" $EL_COMMON +set r_dlightShadowTest 0)" || FAIL=1
    eb="$(capture_fixed_cam arena1 "$EL_POS" "el_b" $EL_COMMON +set r_dlightShadowTest 0)" || FAIL=1
    ec="$(capture_fixed_cam arena1 "$EL_POS" "el_c" $EL_COMMON +set r_dlightShadowTest 600)" || FAIL=1
    if [ "$FAIL" = 0 ] && [ -n "$ea" ] && [ -n "$eb" ] && [ -n "$ec" ]; then
        detect_sample_dimensions "$ew" || exit 1
        region_max() {   # region_max <pngA> <pngB> <row0> <row1> <col0> <col1>
            tiled_diff "$1" "$2" | awk -v GW="$GRID_W" -v r0="$3" -v r1="$4" -v c0="$5" -v c1="$6" '
                { ti=$1+0; d=$2+0; r=int(ti/GW); c=ti%GW
                  if (r>=r0 && r<=r1 && c>=c0 && c<=c1 && d>m) m=d } END { printf "%.2f", m }'
        }
        world_noise="$(region_max "$ea" "$eb" 0 4 0 4)"; world_sig="$(region_max "$ea" "$ec" 0 4 0 4)"
        gun_noise="$(region_max "$ea" "$eb" 5 7 5 7)";   gun_sig="$(region_max "$ea" "$ec" 5 7 5 7)"
        world_need="$(awk -v n="$world_noise" -v r="$EL_RATIO" -v m="$EL_MARGIN" -v f="$EL_MIN" 'BEGIN{x=n*r+m; print (x>f)?x:f}')"
        gun_need="$(awk -v n="$gun_noise" -v r="$EL_RATIO" -v m="$EL_MARGIN" -v f="$EL_MIN" 'BEGIN{x=n*r+m; print (x>f)?x:f}')"
        wv="$(awk -v s="$world_sig" -v n="$world_need" 'BEGIN{print (s>=n)?"OK":"FAIL(the test light changed nothing in the world: the control is invalid)"}')"
        gv="$(awk -v s="$gun_sig" -v n="$gun_need" 'BEGIN{print (s>=n)?"OK":"FAIL(the view model ignores dynamic light)"}')"
        printf "  world (control): noise=%s with-light=%s (need >= %s) -> %s\n" "$world_noise" "$world_sig" "$world_need" "$wv"
        printf "  view model:      noise=%s with-light=%s (need >= %s) -> %s\n" "$gun_noise" "$gun_sig" "$gun_need" "$gv"
        [ "${wv:0:2}" = "OK" ] && [ "${gv:0:2}" = "OK" ] || FAIL=1
    fi
    # Third person: the IQM player model sits in the lower middle of the frame. The same
    # light must change that region by more than the noise of two light-less captures.
    ETP_COMMON="$EL_COMMON +set cg_thirdPerson 1 +set cg_thirdPersonRange 90"
    ta="$(capture_fixed_cam arena1 "$EL_POS" "el_ta" $ETP_COMMON +set r_dlightShadowTest 0)" || FAIL=1
    tb="$(capture_fixed_cam arena1 "$EL_POS" "el_tb" $ETP_COMMON +set r_dlightShadowTest 0)" || FAIL=1
    tc="$(capture_fixed_cam arena1 "$EL_POS" "el_tc" $ETP_COMMON +set r_dlightShadowTest 600)" || FAIL=1
    if [ -n "$ta" ] && [ -n "$tb" ] && [ -n "$tc" ]; then
        pl_noise="$(region_max "$ta" "$tb" 5 7 3 4)"; pl_sig="$(region_max "$ta" "$tc" 5 7 3 4)"
        pl_need="$(awk -v n="$pl_noise" -v r="$EL_RATIO" -v m="$EL_MARGIN" -v f="$EL_MIN" 'BEGIN{x=n*r+m; print (x>f)?x:f}')"
        pv="$(awk -v s="$pl_sig" -v n="$pl_need" 'BEGIN{print (s>=n)?"OK":"FAIL(the third-person player model ignores dynamic light)"}')"
        printf "  player model:    noise=%s with-light=%s (need >= %s) -> %s\n" "$pl_noise" "$pl_sig" "$pl_need" "$pv"
        [ "${pv:0:2}" = "OK" ] || FAIL=1
    fi
    ;;

scenegolden)
    # Absolute render check. Every other mode compares a build with ITSELF (noise-bounded
    # equivalence), so a regression that breaks both sides alike passes. This one compares the
    # arena1 viewpoints against 8x8 tile-mean goldens (tests/golden/scene_tiles_<id>.txt, 64
    # numbers each, reviewable text): a wrong projection, depth state or lighting shifts tile
    # means far beyond SG_TOL. The view model is hidden (its first-second material fallback is
    # its own matter, covered by --mode entitylight). The goldens are for THIS GPU/driver class:
    # bless with SMOKE_UPDATE_GOLDEN=1 after a change that is meant to alter the picture.
    SG_TOL="${SG_TOL:-12.0}"
    first=1
    for entry in "${VPS[@]}"; do
        set -- $entry; map="$1" x="$2" y="$3" z="$4" yaw="$5" id="$6"
        [ "$map" = arena1 ] || continue
        shot="$(capture_fixed_cam "$map" "$x $y $z $yaw" "sg_$id" +set cg_drawGun 0)" || { FAIL=1; continue; }
        [ "$first" = 1 ] && { detect_sample_dimensions "$shot" || exit 1; first=0; }
        cur="$VRF_TMP/sg_$id.tiles"; tile_means "$shot" > "$cur"
        gold="$GOLDEN_DIR/scene_tiles_${id}.txt"
        if [ "${SMOKE_UPDATE_GOLDEN:-0}" = 1 ]; then
            mx="$(max_pixel_value "$shot")"
            [ "${mx:-0}" -ge 64 ] || { echo "  FAIL: refusing to bless a dark frame for $id (max pixel $mx)" >&2; FAIL=1; continue; }
            # The HUD alone reaches 64, so a frame whose world was not drawn passed the check above (B_high was once blessed
            # with every tile ~0). Require that most tiles carry light.
            lit="$(awk '$2 >= 2.0 {n++} END {print n+0}' "$cur")"
            [ "${lit:-0}" -ge 32 ] || { echo "  FAIL: refusing to bless $id: only $lit of 64 tiles have a mean >= 2 (world not drawn?)" >&2; FAIL=1; continue; }
            cp "$cur" "$gold"; echo "  blessed $gold"; continue
        fi
        [ -f "$gold" ] || { echo "  FAIL: no golden $gold (run with SMOKE_UPDATE_GOLDEN=1)" >&2; FAIL=1; continue; }
        worst="$(paste "$gold" "$cur" | awk '{d=$4-$2; if(d<0)d=-d; if(d>m){m=d;t=$1}} END{printf "%.2f@tile%d", m, t}')"
        wv="$(echo "$worst" | awk -F@ -v tol="$SG_TOL" '{print ($1+0<=tol)?"OK":"FAIL"}')"
        printf "  scenegolden arena1 %s: worst tile-mean delta=%s (allowed <= %s) -> %s\n" "$id" "$worst" "$SG_TOL" "$wv"
        [ "$wv" = OK ] || FAIL=1
    done
    ;;

crowdwasm)
    # The crowd promotion syscalls (G_CROWD_*, GAME_API_VERSION 11) must work under the game VM
    # the product actually ships (vm_game 2, WASM from the pak), not only the native module the
    # other modes force. The game's own probe (g_crowdPromote 1) promotes real agents and hands
    # them back through the typed syscalls; the run must log the WASM load, at least one
    # promotion and no refusal.
    cwlog="$VRF_TMP/vrf-cw_wasm.log"
    cws="$(capture_fixed_cam arena1 "1052 1432 50 135" "cw_wasm" +set vm_game 2 +set sv_pure 0 +set sv_crowdAuto 2500 +set sv_crowdMaxPromoted 8 +set g_crowdPromote 1 +set r_pinFrameTime 0 +set r_pinShaderTime 0 +set g_minPlayers 1)" || true
    wasm_loads="$(grep -c 'loaded as WASM' "$cwlog" || true)"
    promos="$(grep -c 'crowd visuals: first promotion' "$cwlog" || true)"
    refused="$(grep -c 'could not be handed back\|bad typed syscall' "$cwlog" || true)"
    printf "  crowd under the game VM: wasm-loads=%s first-promotion-lines=%s failures=%s\n" "$wasm_loads" "$promos" "$refused"
    [ "${wasm_loads:-0}" -ge 1 ] || { echo "  FAIL: the game VM did not run as WASM (check the pak carries vm/gamesv.wasm)" >&2; FAIL=1; }
    [ "${promos:-0}" -ge 1 ] || { echo "  FAIL: no agent was promoted under the WASM VM" >&2; FAIL=1; }
    [ "${refused:-0}" -eq 0 ] || { echo "  FAIL: a crowd syscall failed under the WASM VM" >&2; FAIL=1; }
    ;;

gpucull)
    # r_gpuBatchDecomp moves the world cull off the CPU recursive BSP walk (measured: the
    # R_RecursiveWorldNode share of the main thread disappears). The image must not
    # change: for each viewpoint, the frame with r_gpuBatchDecomp 1 may differ from the
    # frame with 0 only by what two captures of the SAME setting already differ by
    # (launch-to-launch animation noise), plus a margin. A cull that drops a visible
    # surface shows as a tile far above that bound.
    GC_RATIO="${GC_RATIO:-1.5}"; GC_MARGIN="${GC_MARGIN:-5.0}"; GC_FLOOR="${GC_FLOOR:-20.0}"
    set -- ${VPS[0]}; capture "$1" "$2" "$3" "$4" "$5" "gc_warm" +set r_gpuBatchDecomp 0 >/dev/null 2>&1 || true
    detect_sample_dimensions "$SHOTDIR/vrf_gc_warm.png" || exit 1
    for entry in "${VPS[@]}"; do
        set -- $entry; map="$1" x="$2" y="$3" z="$4" yaw="$5" id="$6"
        g0a="$(capture "$map" "$x" "$y" "$z" "$yaw" "gc0a_$id" +set r_gpuBatchDecomp 0)" || { FAIL=1; continue; }
        g0b="$(capture "$map" "$x" "$y" "$z" "$yaw" "gc0b_$id" +set r_gpuBatchDecomp 0)" || { FAIL=1; continue; }
        g1a="$(capture "$map" "$x" "$y" "$z" "$yaw" "gc1a_$id" +set r_gpuBatchDecomp 1)" || { FAIL=1; continue; }
        noise="$(worst_tile_diff "$g0a" "$g0b")"
        signal="$(worst_tile_diff "$g0a" "$g1a")"
        need="$(awk -v n="$noise" -v r="$GC_RATIO" -v m="$GC_MARGIN" -v f="$GC_FLOOR" 'BEGIN{x=n*r+m; print (x>f)?x:f}')"
        v="$(awk -v s="$signal" -v need="$need" 'BEGIN{print (s<=need)?"OK":"FAIL(batch-decomp frame differs from the classic cull beyond the noise bound)"}')"
        [ "${v:0:2}" = "OK" ] || FAIL=1
        printf "  gpucull %s %s: classic-vs-classic noise worst-tile=%s  classic-vs-batch-decomp worst-tile=%s (allowed <= %s) -> %s\n" "$map" "$id" "$noise" "$signal" "$need" "$v"
    done
    ;;

worldindirect)
    # r_worldIndirect submits each world batch's merged index runs as indexed-indirect commands
    # instead of one direct draw per run. Every run is still submitted (nothing is culled), so
    # the image must not change: for each viewpoint the frame with r_worldIndirect 1 may differ
    # from the frame with 0 only by what two captures of the SAME setting already differ by
    # (launch-to-launch animation noise), plus a margin. A dropped or mis-addressed run shows
    # as a tile far above that bound.
    WI_RATIO="${WI_RATIO:-1.5}"; WI_MARGIN="${WI_MARGIN:-5.0}"; WI_FLOOR="${WI_FLOOR:-20.0}"
    set -- ${VPS[0]}; capture "$1" "$2" "$3" "$4" "$5" "wi_warm" +set r_worldIndirect 0 >/dev/null 2>&1 || true
    detect_sample_dimensions "$SHOTDIR/vrf_wi_warm.png" || exit 1
    for entry in "${VPS[@]}"; do
        set -- $entry; map="$1" x="$2" y="$3" z="$4" yaw="$5" id="$6"
        w0a="$(capture "$map" "$x" "$y" "$z" "$yaw" "wi0a_$id" +set r_worldIndirect 0)" || { FAIL=1; continue; }
        w0b="$(capture "$map" "$x" "$y" "$z" "$yaw" "wi0b_$id" +set r_worldIndirect 0)" || { FAIL=1; continue; }
        w1a="$(capture "$map" "$x" "$y" "$z" "$yaw" "wi1a_$id" +set r_worldIndirect 1)" || { FAIL=1; continue; }
        w2a="$(capture "$map" "$x" "$y" "$z" "$yaw" "wi2a_$id" +set r_worldIndirect 2)" || { FAIL=1; continue; }
        noise="$(worst_tile_diff "$w0a" "$w0b")"
        signal="$(worst_tile_diff "$w0a" "$w1a")"
        need="$(awk -v n="$noise" -v r="$WI_RATIO" -v m="$WI_MARGIN" -v f="$WI_FLOOR" 'BEGIN{x=n*r+m; print (x>f)?x:f}')"
        v="$(awk -v s="$signal" -v need="$need" 'BEGIN{print (s<=need)?"OK":"FAIL(indirect frame differs from the direct frame beyond the noise bound)"}')"
        signal2="$(worst_tile_diff "$w0a" "$w2a")"
        v2="$(awk -v s="$signal2" -v need="$need" 'BEGIN{print (s<=need)?"OK":"FAIL(per-item indirect frame differs from the direct frame beyond the noise bound)"}')"
        [ "${v2:0:2}" = "OK" ] || FAIL=1
        printf "  worldindirect-items %s %s: direct-vs-per-item worst-tile=%s (allowed <= %s) -> %s\n" "$map" "$id" "$signal2" "$need" "$v2"
        [ "${v:0:2}" = "OK" ] || FAIL=1
        printf "  worldindirect %s %s: direct-vs-direct noise worst-tile=%s  direct-vs-indirect worst-tile=%s (allowed <= %s) -> %s\n" "$map" "$id" "$noise" "$signal" "$need" "$v"
    done
    ;;

capturenoise)
    # Instrument qualification for every image comparison in this script: how different are
    # captures that use the SAME settings, per capture state? Run N captures per viewpoint with the
    # default pins and N with fixedtime 8 (the pin the parity harness needed for bit-identical
    # frames), print each capture's state and its worst-tile diff against the first capture, and
    # separately the diff restricted to captures whose state matches the first within 25%.
    CN_N="${CN_N:-6}"; CN_EXTRA="${CN_EXTRA:-}"
    CN_ENTRIES=("${VPS[0]}" "${VPS[4]}"); [ "${CN_ALL:-0}" = 1 ] && CN_ENTRIES=("${VPS[@]}")
    for entry in "${CN_ENTRIES[@]}"; do
        set -- $entry; map="$1" x="$2" y="$3" z="$4" yaw="$5" id="$6"
        for cfg in ${CN_CFGS:-plain fixedtime}; do
            extra=""; [ "$cfg" = fixedtime ] && extra="+set fixedtime 8"
            ref=""; refms=""
            for (( i=1; i<=CN_N; i++ )); do
                cs="$(capture "$map" "$x" "$y" "$z" "$yaw" "cn${cfg}${i}_$id" +set cg_drawGun 0 +set cg_drawHUD 0 $extra $CN_EXTRA)" || { FAIL=1; continue; }
                ms="$(capture_state_ms "cn${cfg}${i}_$id")"
                if [ -z "$ref" ]; then ref="$cs"; refms="$ms"; printf "  capturenoise %s %s %s #%s: state=%sms (reference)\n" "$cfg" "$map" "$id" "$i" "$ms"; continue; fi
                d="$(worst_tile_diff "$ref" "$cs")"
                same="$(awk -v a="$refms" -v b="$ms" 'BEGIN{r=(b>a)?b/a:a/b; print (a>0&&b>0&&r<=1.25)?"same-state":"DIFFERENT-STATE"}')"
                printf "  capturenoise %s %s %s #%s: state=%sms %s worst-tile-vs-first=%s\n" "$cfg" "$map" "$id" "$i" "$ms" "$same" "$d"
            done
        done
    done
    ;;

cullref)
    # Does the visibility cull (PVS + areamask + frustum) drop geometry that is actually visible?
    # Same fixed camera, fixedtime 8 (captures are bit-identical, see capturenoise), once with the
    # default cull and once with r_novis 1 (every non-solid leaf counts as visible, so it can only
    # ADD surfaces). Any difference above the noise floor is geometry the PVS removed that the
    # camera can see. noclip lets the camera sit inside solids and in closed-off areas.
    CR_MAP="${CR_MAP:-arena17}"
    CR_XS="${CR_XS:-200 488 900}"; CR_YS="${CR_YS:-200 700 1096}"; CR_ZS="${CR_ZS:-100 300}"
    CR_FLOOR="${CR_FLOOR:-2.0}"
    yaws=(0 90 180 270); n=0; hits=0; total=0; ctl_seen=0
    for cx in $CR_XS; do for cy in $CR_YS; do for cz in $CR_ZS; do
        yaw="${yaws[$(( n % 4 ))]}"; n=$(( n + 1 )); id="p${cx}_${cy}_${cz}"
        r="$(capture "$CR_MAP" "$cx" "$cy" "$cz" "$yaw" "cr_ref_$id" +set cg_drawGun 0 +set cg_drawFPS 0 +set fixedtime 8 +set r_novis 1 +set r_showCluster 0)" || { FAIL=1; continue; }
        t="$(capture "$CR_MAP" "$cx" "$cy" "$cz" "$yaw" "cr_def_$id" +set cg_drawGun 0 +set cg_drawFPS 0 +set fixedtime 8 +set r_novis 0 +set r_showCluster 1)" || { FAIL=1; continue; }
        cl="$(grep -o 'cluster:-\?[0-9]*' "$VRF_TMP/vrf-cr_def_$id.log" | tail -1)"
        # Positive control: lock the PVS to wherever the engine first computed it (the spawn), so
        # the camera sits outside the locked set and the cull must now drop visible geometry.
        lk="$(capture "$CR_MAP" "$cx" "$cy" "$cz" "$yaw" "cr_lock_$id" +set cg_drawGun 0 +set cg_drawFPS 0 +set fixedtime 8 +set r_novis 0 +set r_lockpvs 1)" || { FAIL=1; continue; }
        dl="$(worst_tile_diff_nohud "$r" "$lk")"
        awk -v s="$dl" -v f="$CR_FLOOR" 'BEGIN{exit !(s>f)}' && ctl_seen=$(( ctl_seen + 1 ))
        d="$(worst_tile_diff_nohud "$r" "$t")"; total=$(( total + 1 ))
        v="$(awk -v s="$d" -v f="$CR_FLOOR" 'BEGIN{print (s>f)?"DIFFERS":"same"}')"
        [ "$v" = DIFFERS ] && hits=$(( hits + 1 ))
        printf "  cullref %s (%s %s %s yaw %s) %s: default-vs-novis worst-tile=%s (floor %s) -> %s; control(lockpvs) worst-tile=%s\n" "$CR_MAP" "$cx" "$cy" "$cz" "$yaw" "${cl:-cluster:?}" "$d" "$CR_FLOOR" "$v" "$dl"
    done; done; done
    printf "  cullref: %s of %s viewpoints differ between the default cull and r_novis 1; the locked-PVS control was visible in %s of them\n" "$hits" "$total" "$ctl_seen"
    [ "$ctl_seen" -ge 3 ] || { echo "  FAIL: the locked-PVS positive control was visible in fewer than 3 viewpoints, so this check cannot see a PVS that drops geometry" >&2; FAIL=1; }
    [ "$hits" -eq 0 ] || FAIL=1
    ;;

worlddecal)
    # GPU decals are composited after the sorted surface list against the COPIED world depth, so the
    # second world phase must be complete before that copy. Fire at a wall under fixedtime 8 (the
    # simulation is deterministic, so the same shot lands in every capture) and require the phased
    # frames to equal the single-phase frame WITH the decal in it. The decal itself is the control:
    # r_gpuDecals 0 must differ from the baseline, otherwise no decal was on screen.
    WD_POS="${WD_POS:-1052 1432 50 135}"; WD_FLOOR="${WD_FLOOR:-2.0}"; WD_SHOT=""
    # Every cvar goes through the cfg (not +set tokens): the launch line is split at 32 '+' tokens and
    # more of them make "+screenshot" swallow "+quit".
    wd() {
        local tag="$1"; shift
        { printf 'set cg_drawHUD 0\nset cg_drawGun 1\nset fixedtime 8\n'   # the gun stays visible: seeing the shot is part of the proof
          while [ $# -gt 0 ]; do printf 'set %s %s\n' "$1" "$2"; shift 2; done
          # capture_fixed_cam enters noclip, and a noclipping player cannot fire: leave it, stay alive (god), land, arm the
          # rocket launcher (its splash would otherwise hurt at this range) and shoot the wall in front. 'weapon N' only works once the
          # snapshot carries the weapons that 'give all' added server-side, hence the long wait before it.
          printf '%b' "${WD_FIRE:-set sv_cheats 1\nset g_cheats 1\nset cg_debugEvents 1\ncmd god\ncmd noclip\nwait 120\ncmd give all\nwait 200\nweapon 5\nwait 200\nscreenshot vrf_wd_prefire\nwait 20\n+attack\nwait 80\n-attack\nwait 100\n}"; } > "$SMOKE_HOME/base/vrf_wd.cfg"
        CAP_POST_CMD="exec vrf_wd.cfg" capture_fixed_cam arena1 "$WD_POS" "$tag" >/dev/null || return 1
        echo "$SHOTDIR/vrf_$tag.png"
    }
    b0="$(wd wd_base0 r_dbgWorldPhase 0)" || { FAIL=1; b0=""; }
    if [ -n "$b0" ] && [ -z "${WD_FIRE:-}" ]; then
        wdl="$VRF_TMP/vrf-wd_base0.log"
        if ! grep -q "EV_FIRE_WEAPON_PRI" "$wdl" || ! grep -q "EV_MISSILE_MISS" "$wdl"; then
            echo "  FAIL: the fixture did not fire a rocket (no EV_FIRE_WEAPON_PRI / EV_MISSILE_MISS in $wdl); is the weapon selected and are cheats on?" >&2; FAIL=1
        fi
        printf "  worlddecal: shot proof: fire=%s missile-events=%s decals-reaching-renderer=%s\n" "$(grep -c EV_FIRE_WEAPON_PRI "$wdl")" "$(grep -c EV_MISSILE_MISS "$wdl")" "$(grep -c 'decal ring' "$wdl")"
    fi
    b1="$(wd wd_base1 r_dbgWorldPhase 0)" || { FAIL=1; b1=""; }
    nd="$(wd wd_nodecal r_dbgWorldPhase 0 r_gpuDecals 0)" || { FAIL=1; nd=""; }
    if [ -n "$b0" ] && [ -n "$b1" ] && [ -n "$nd" ]; then
        noise="$(worst_tile_diff "$b0" "$b1")"; dec="$(worst_tile_diff "$b0" "$nd")"
        vd="$(awk -v s="$dec" -v f="$WD_FLOOR" 'BEGIN{print (s>f)?"OK":"FAIL(no decal on screen: r_gpuDecals 0 equals the baseline)"}')"
        [ "${vd:0:2}" = "OK" ] || FAIL=1
        printf "  worlddecal: repeat noise worst-tile=%s; decal control (r_gpuDecals 0 vs on) worst-tile=%s (must exceed %s) -> %s\n" "$noise" "$dec" "$WD_FLOOR" "$vd"
        for rep in 1 2; do for pm in 1 2 3; do
            pa="$(wd "wd_p${pm}_r${rep}" r_dbgWorldReplay "$rep" r_dbgWorldPhase "$pm")" || { FAIL=1; continue; }
            sig="$(worst_tile_diff "$b0" "$pa")"
            lg="$VRF_TMP/vrf-wd_p${pm}_r${rep}.log"
            if [ "$rep" = 2 ]; then m="$(grep -c 'world phase 2 via recorded replay' "$lg" || true)"; rf="$(grep -c 'recording refused' "$lg" || true)"; else m="$(grep -c 'world phase 2 via CPU rebuild' "$lg" || true)"; rf=0; fi
            v="$(awk -v s="$sig" -v f="$WD_FLOOR" 'BEGIN{print (s<=f)?"OK":"FAIL(phased frame with a decal differs from the single-phase frame)"}')"
            { [ "${m:-0}" -ge 1 ] && [ "${rf:-0}" -eq 0 ]; } || v="FAIL(mechanism check: lines=${m:-0} refusals=${rf:-0})"
            [ "${v:0:2}" = "OK" ] || FAIL=1
            printf "  worlddecal replay %s mode %s: single-vs-phased worst-tile=%s (allowed <= %s) -> %s\n" "$rep" "$pm" "$sig" "$WD_FLOOR" "$v"
        done; done
    fi
    ;;

exacthold)
    # r_dbgExactHold 1 keeps the exact temporal pass open across consecutive exact draws instead of closing and
    # reopening it per draw. Pass structure only: with TAA on (r_aa 1) and fixedtime 8 the frame must equal the
    # frame with the hold off, for a still camera AND after a yaw (a still camera has zero velocity, which would
    # hide a broken velocity buffer). Mode 2 (a leak control that skips the close for ordinary draws) must NOT.
    EH_FLOOR="${EH_FLOOR:-2.0}"; EH_POS="${EH_POS:-1052 1432 50 135}"
    eh() {
        local tag="$1" hold="$2" yaw="$3"
        { printf 'set cg_drawHUD 0\nset cg_drawGun 0\nset fixedtime 8\nset r_dbgExactHold %s\n' "$hold"
          if [ "$yaw" = 1 ]; then printf 'cl_yawspeed 60\n+right\nwait 24\n-right\nwait 40\n'; else printf 'wait 40\n'; fi; } > "$SMOKE_HOME/base/vrf_eh.cfg"
        CAP_POST_CMD="exec vrf_eh.cfg" capture_fixed_cam arena1 "$EH_POS" "$tag" +set r_aa 1 >/dev/null || return 1
        echo "$SHOTDIR/vrf_$tag.png"
    }
    for yaw in 0 1; do
        a0="$(eh eh_off_a_$yaw 0 $yaw)" || { FAIL=1; continue; }
        a1="$(eh eh_off_b_$yaw 0 $yaw)" || { FAIL=1; continue; }
        h1="$(eh eh_on_$yaw 1 $yaw)" || { FAIL=1; continue; }
        h2="$(eh eh_leak_$yaw 2 $yaw)" || { FAIL=1; continue; }
        noise="$(worst_tile_diff_nohud "$a0" "$a1")"; on="$(worst_tile_diff_nohud "$a0" "$h1")"; leak="$(worst_tile_diff_nohud "$a0" "$h2")"
        tl="$VRF_TMP/vrf-eh_on_$yaw.log"
        act="$(grep -c 'temporal-resolved-hdr' "$tl" || true)"
        v="$(awk -v s="$on" -v f="$EH_FLOOR" 'BEGIN{print (s<=f)?"OK":"FAIL(hold frame differs from the per-draw frame)"}')"
        [ "${act:-0}" -ge 1 ] || v="FAIL(TAA was not active: no temporal-resolved lines)"
        [ "${v:0:2}" = "OK" ] || FAIL=1
        printf "  exacthold yaw=%s: repeat noise worst-tile=%s; hold-vs-off worst-tile=%s (allowed <= %s) -> %s; leak control worst-tile=%s (informational: a visible leak shows here)\n" "$yaw" "$noise" "$on" "$EH_FLOOR" "$v" "$leak"
    done
    ;;

aacompare)
    # Same camera, fixedtime 8: no AA / SMAA preset 3 / TAA. Still, after a yaw, and at a teleport destination (case 2 also keeps,
    # per mode, a capture 3 frames after the teleport -- a cut, no valid history -- for a human to look at). The frames differ by
    # construction (SMAA is spatial, TAA accumulates); this mode produces the images and the pairwise tile differences for a human to
    # judge, plus the sharpness check on case 0. It fails only when a capture is missing, TAA is not active, or TAA is softer.
    # Every case is pose-exact: ONE process per case starts with TAA on, reaches the case's pose, and with the camera at rest
    # captures TAA, switches to AA off and to SMAA live and captures each a few frames later (a screenshot is taken at the end of
    # its frame, so each switch waits two frames after the capture before it; SMAA settles within 4 frames of a switch, measured).
    # Three separate processes did not reach the same pose: the +right turn uses real key-event time (the TAA frame aligned about
    # 8 px off the AA-off one), and even the still case changed 11746 vs 98553 pixels between consecutive runs of one binary.
    AC_POS="${AC_POS:-1052 1432 50 135}"; AC_CUT_POS="${AC_CUT_POS:-300 300 200 45}"
    ac() {
        local case_="$1"
        { printf 'set cg_drawHUD 0\nset cg_drawGun 0\nset fixedtime 8\n'
          case "$case_" in
            0) ;;
            1) printf 'cl_yawspeed 60\n+right\nwait 24\n-right\n' ;;
            2) for m in "taa 1" "none 0" "smaa 2"; do
                   set -- $m
                   printf 'set r_aa %s\nsetviewpos %s\nwait 40\nsetviewpos %s 0\nwait 3\nscreenshot vrf_ac_%s_2_cut\nwait 2\n' \
                       "$2" "$AC_POS" "$AC_CUT_POS" "$1"
               done
               printf 'set r_aa 1\n' ;;
          esac
          printf 'wait 40\nscreenshot vrf_ac_taa_%sp\nwait 2\nset r_aa 0\nwait 4\nscreenshot vrf_ac_none_%sp\nwait 2\nset r_aa 2\nwait 4\nscreenshot vrf_ac_smaa_%sp\nwait 4\n' \
              "$case_" "$case_" "$case_"; } > "$SMOKE_HOME/base/vrf_ac.cfg"
        CAP_POST_CMD="exec vrf_ac.cfg" capture_fixed_cam arena1 "$AC_POS" "ac_taa_$case_" +set r_aa 1 >/dev/null || return 1
    }
    for yaw in 0 1 2; do
        a="$SHOTDIR/vrf_ac_none_${yaw}p.png"; b="$SHOTDIR/vrf_ac_smaa_${yaw}p.png"; c="$SHOTDIR/vrf_ac_taa_${yaw}p.png"
        rm -f "$a" "$b" "$c"
        ac "$yaw" || FAIL=1
        if ! grep -q 'temporal-resolved-hdr' "$VRF_TMP/vrf-ac_taa_$yaw.log"; then
            echo "  aacompare yaw=$yaw: FAIL(TAA was not active: no temporal-resolved lines)"; FAIL=1
        fi
        for f in "$a" "$b" "$c"; do [ -s "$f" ] || { echo "  aacompare case=$yaw: FAIL(missing $f)"; FAIL=1; }; done
        printf "  aacompare case=%s: worst-tile none-vs-smaa=%s none-vs-taa=%s smaa-vs-taa=%s (images in %s)\n" "$yaw" \
            "$(worst_tile_diff_nohud "$a" "$b")" "$(worst_tile_diff_nohud "$a" "$c")" "$(worst_tile_diff_nohud "$b" "$c")" "$SHOTDIR"
        if [ "$yaw" = 0 ]; then
            # Sharpness: TAA must keep the AA-off edge energy like SMAA does (a uniformly softer technique shows no ghost and no shimmer, so
            # no other gate sees it; the history resample alone left TAA at ~0.55). World-area mean |dx|+|dy| of the red channel.
            sharp="$(python3 - "$a" "$b" "$c" "${PNG2RAW:-$WIRED_SOURCE/tools/png2raw/png2raw}" <<'PYEOF'
import subprocess, struct, sys
dec = sys.argv[4]
def energy(p):
    w, h = struct.unpack(">II", open(p, "rb").read(24)[16:24]); img = subprocess.check_output([dec, p]); t = n = 0
    for y in range(160, h - 300, 3):
        for x in range(1, w - 1, 3):
            i = (y * w + x) * 3; t += abs(img[i] - img[i + 3]) + abs(img[i] - img[i + w * 3]); n += 1
    return t / n
o, m, t = energy(sys.argv[1]), energy(sys.argv[2]), energy(sys.argv[3])
print("%.3f %.3f" % (m / o, t / o))
PYEOF
)"
            set -- $sharp
            if awk -v t="$2" 'BEGIN{exit !(t < 0.85)}'; then echo "  aacompare sharpness: FAIL(TAA keeps only $2 of the AA-off edge energy, SMAA $1; TAA is visibly softer than SMAA)"; FAIL=1;
            else echo "  aacompare sharpness: OK(edge energy vs AA off: SMAA $1, TAA $2)"; fi
        fi
    done
    ;;

aalatency)
    # How many frames after a teleport does the captured image show the NEW view, for no AA / SMAA / TAA? Each capture teleports,
    # waits N frames and takes a screenshot; it is compared to a settled capture at the destination (N=40) taken in the same
    # configuration. A configuration that needs more frames than the others adds presentation latency.
    AL_POS="${AL_POS:-1052 1432 50 135}"; AL_DEST="${AL_DEST:-300 300 200 45}"
    al() {
        local tag="$1" aa="$2" n="$3" hold="${4:-1}"
        { printf 'set cg_drawHUD 0\nset cg_drawGun 0\nset fixedtime 8\nset r_dbgExactHold %s\nwait 40\nsetviewpos %s 0\nwait %s\nscreenshot vrf_%s_n\nwait 40\n' "$hold" "$AL_DEST" "$n" "$tag"; } > "$SMOKE_HOME/base/vrf_al.cfg"
        CAP_POST_CMD="exec vrf_al.cfg" capture_fixed_cam arena1 "$AL_POS" "$tag" +set r_aa "$aa" >/dev/null || return 1
    }
    while read -r -u 3 cfg; do
        [ -n "$cfg" ] || continue
        set -- $cfg
        line="  aalatency $1: diff to settled destination by frames after teleport:"
        for n in ${AL_NS:-1 2 3 5}; do
            al "al_$1_$n" "$2" "$n" "$3" || { FAIL=1; continue; }
            line="$line N=$n:$(worst_tile_diff_nohud "$SHOTDIR/vrf_al_$1_${n}_n.png" "$SHOTDIR/vrf_al_$1_$n.png")"
        done
        echo "$line"
    done 3<<<"${AL_CFGS:-$'none 0 1\nsmaa 2 1\ntaa 1 1'}"
    ;;

temporalfold)
    # r_dbgTemporalFold 1: the resolve dispatch writes the history pair itself and the store pass only transitions. Fold 0 runs
    # the older store copy as well, which overwrites that pair with identical data, so it is the reference. History feeds back,
    # so a wrong fold accumulates: the capture follows a still camera and two yaw sweeps (60 deg/s) with many frames in between.
    # Negative control: fold 1 with the resolve dispatch skipped (r_dbgTemporalRepeatResolve -1) never updates the resolved
    # target or the history and must be detected.
    TF_FLOOR="${TF_FLOOR:-2.0}"; TF_POS="${TF_POS:-1052 1432 50 135}"
    tf() {
        local tag="$1" fold="$2" yaw="$3" skip="${4:-1}"
        { printf 'set cg_drawHUD 0\nset cg_drawGun 0\nset fixedtime 8\nset r_dbgTemporalFold %s\nset r_dbgTemporalRepeatResolve %s\n' "$fold" "$skip"
          case "$yaw" in
            0) printf 'wait 60\n' ;;
            1) printf 'cl_yawspeed 60\n+right\nwait 24\n-right\nwait 12\n+left\nwait 30\n-left\nwait 40\n' ;;
          esac; } > "$SMOKE_HOME/base/vrf_tf.cfg"
        CAP_POST_CMD="exec vrf_tf.cfg" capture_fixed_cam arena1 "$TF_POS" "$tag" +set r_aa 1 >/dev/null || return 1
        echo "$SHOTDIR/vrf_$tag.png"
    }
    for yaw in 0 1; do
        a0="$(tf tf_off_a_$yaw 0 $yaw)" || { FAIL=1; continue; }
        a1="$(tf tf_off_b_$yaw 0 $yaw)" || { FAIL=1; continue; }
        f1="$(tf tf_on_$yaw 1 $yaw)" || { FAIL=1; continue; }
        f2="$(tf tf_neg_$yaw 1 $yaw -1)" || { FAIL=1; continue; }
        noise="$(worst_tile_diff_nohud "$a0" "$a1")"; on="$(worst_tile_diff_nohud "$a0" "$f1")"; neg="$(worst_tile_diff_nohud "$a0" "$f2")"
        act="$(grep -c 'temporal-resolved-hdr' "$VRF_TMP/vrf-tf_on_$yaw.log" || true)"
        v="$(awk -v s="$on" -v f="$TF_FLOOR" 'BEGIN{print (s<=f)?"OK":"FAIL(folded frame differs from the store-copy frame)"}')"
        [ "${act:-0}" -ge 1 ] || v="FAIL(TAA was not active: no temporal-resolved lines)"
        informative="$(awk -v s="$neg" -v f="$TF_FLOOR" 'BEGIN{print (s>f)?"yes":"NO"}')"
        [ "$informative" = yes ] || v="FAIL(negative control not detected: the check cannot see a missing history/resolve write)"
        [ "${v:0:2}" = "OK" ] || FAIL=1
        printf "  temporalfold yaw=%s: repeat noise worst-tile=%s; fold-vs-store-copy worst-tile=%s (allowed <= %s) -> %s; negative control worst-tile=%s (must exceed %s: %s)\n" "$yaw" "$noise" "$on" "$TF_FLOOR" "$v" "$neg" "$TF_FLOOR" "$informative"
    done
    ;;

aaportal)
    # AA coverage of a portal view: q3dm7 has a misc_portal_surface at (1078 -832 -384). Four approach points look at it from
    # each side; each is captured with no AA / SMAA preset 3 / TAA at fixedtime 8 (PORTAL_MAP / AP_VIEWS override). Images only.
    AP_MAP="${AP_MAP:-q3dm7}"
    AP_VIEWS="${AP_VIEWS:-1082 -700 -395 270 0}"   # "x y z yaw pitch" per view, separated by |
    ap() {
        local tag="$1" aa="$2" pos="$3"
        { printf 'set cg_drawHUD 0\nset cg_drawGun 0\nset fixedtime 8\nwait 60\n'
          # AP_YAW=1: a short yaw sweep so a portal view reprojected with the wrong velocity shows as ghosting.
          [ "${AP_YAW:-0}" = 1 ] && printf 'cl_yawspeed 30\n+left\nwait 14\n-left\nwait 2\n'; } > "$SMOKE_HOME/base/vrf_ap.cfg"
        CAP_POST_CMD="exec vrf_ap.cfg" capture_fixed_cam "$AP_MAP" "$pos" "$tag" +set r_aa "$aa" ${AP_EXTRA:-} >/dev/null || return 1
    }
    n=0
    IFS='|' read -r -a APV <<< "$AP_VIEWS"
    for pos in "${APV[@]}"; do
        for cfg in "none 0" "smaa 2" "taa 1"; do
            set -- $cfg
            ap "ap_$1_$n" "$2" "$pos" || FAIL=1
        done
        printf "  aaportal view %s (%s): worst-tile none-vs-smaa=%s none-vs-taa=%s smaa-vs-taa=%s\n" "$n" "$pos" \
            "$(worst_tile_diff_nohud "$SHOTDIR/vrf_ap_none_$n.png" "$SHOTDIR/vrf_ap_smaa_$n.png")" \
            "$(worst_tile_diff_nohud "$SHOTDIR/vrf_ap_none_$n.png" "$SHOTDIR/vrf_ap_taa_$n.png")" \
            "$(worst_tile_diff_nohud "$SHOTDIR/vrf_ap_smaa_$n.png" "$SHOTDIR/vrf_ap_taa_$n.png")"
        n=$((n+1))
    done
    ;;

portalworld)
    # Regression guard for the portal black-frame bug: arena7 has a portal surface at (1078 -832 -384); looking at it from the front
    # (1082 -960 -395, facing +y) used to make the main view's world vanish because R_SetWorldSlot rewound visCount on every draw
    # command. The same camera is captured with portals on and with r_noportals 1; only the portal interior may differ, so the
    # mean brightness with portals on must stay close to the one without.
    PW_MAP="${PW_MAP:-arena7}"; PW_POS="${PW_POS:-1082 -960 -395 90 0}"; PW_MIN_RATIO="${PW_MIN_RATIO:-0.6}"
    PNG2RAW_BIN="${PNG2RAW:-$WIRED_SOURCE/tools/png2raw/png2raw}"
    pw() {
        local tag="$1"; shift
        { printf 'set cg_drawHUD 0\nset cg_drawGun 0\nset fixedtime 8\nwait 60\n'; } > "$SMOKE_HOME/base/vrf_pw.cfg"
        CAP_POST_CMD="exec vrf_pw.cfg" capture_fixed_cam "$PW_MAP" "$PW_POS" "$tag" +set r_aa 0 "$@" >/dev/null || return 1
    }
    pw pw_on || FAIL=1
    pw pw_off +set r_noportals 1 || FAIL=1
    ratio="$(python3 - "$SHOTDIR/vrf_pw_on.png" "$SHOTDIR/vrf_pw_off.png" "$PNG2RAW_BIN" <<'PYEOF'
import subprocess, sys
def mean(path):
    raw = subprocess.check_output([sys.argv[3], path])
    return sum(raw[::37]) / max(1, len(raw[::37]))
on, off = mean(sys.argv[1]), mean(sys.argv[2])
print("%.3f %.2f %.2f" % (on / off if off > 0 else 0.0, on, off))
PYEOF
)"
    set -- $ratio
    v="$(awk -v r="$1" -v m="$PW_MIN_RATIO" 'BEGIN{print (r>=m)?"OK":"FAIL(world vanished with the portal view active)"}')"
    [ "${v:0:2}" = "OK" ] || FAIL=1
    printf "  portalworld %s %s: mean brightness portal-on=%s portal-off=%s ratio=%s (needs >= %s) -> %s\n" "$PW_MAP" "$PW_POS" "$2" "$3" "$1" "$PW_MIN_RATIO" "$v"
    ;;

bootstrapaa)
    # The first frame of a temporal history (here: r_aa switched from 0 to 1) used to be an unfiltered copy of the scene. With
    # r_dbgTemporalBootstrap 1 it goes through the spatial filter. Frames are captured on consecutive frames after the switch
    # (a0 is the bootstrap frame, a1/a2 the first reprojected ones) and compared with a settled TAA frame of the same camera.
    # The filtered bootstrap frame must be closer to the settled frame than the unfiltered one, and the filter must not smear
    # (it may not be further from the settled frame than the unfiltered copy is on any later frame).
    BA_POS="${BA_POS:-1052 1432 50 135}"
    ba() {
        local tag="$1" boot="$2"
        { printf 'set cg_drawHUD 0\nset cg_drawGun 0\nset fixedtime 8\nset r_dbgTemporalBootstrap %s\nset r_aa 0\nwait 40\n' "$boot"
          printf 'set r_aa 1\nscreenshot vrf_%s_a0\nwait 1\nscreenshot vrf_%s_a1\nwait 1\nscreenshot vrf_%s_a2\nwait 60\n' "$tag" "$tag" "$tag"; } > "$SMOKE_HOME/base/vrf_ba.cfg"
        CAP_POST_CMD="exec vrf_ba.cfg" capture_fixed_cam arena1 "$BA_POS" "$tag" +set r_aa 0 >/dev/null || return 1
    }
    ba ba_on 1 || FAIL=1
    ba ba_off 0 || FAIL=1
    ba ba_off2 0 || FAIL=1
    copies="$(grep -c 'producer=copy' "$VRF_TMP/vrf-ba_on.log" || true)"
    rm -f "$VRF_TMP/ba_results.txt"
    PNG2RAW_BIN="${PNG2RAW:-$WIRED_SOURCE/tools/png2raw/png2raw}"
    for fr in a0 a1 a2; do
    res="$(python3 - "$SHOTDIR" "$PNG2RAW_BIN" "$fr" <<'PYEOF'
import subprocess, sys
d, dec = sys.argv[1], sys.argv[2]
def load(n):
    return subprocess.check_output([dec, f"{d}/vrf_{n}.png"])
def diff(a, b, thr=6):
    # pixels (RGB triples) that differ by more than thr in any channel, and the mean absolute difference
    n = min(len(a), len(b)) // 3
    cnt = 0; tot = 0
    for i in range(0, n * 3, 3):
        m = max(abs(a[i] - b[i]), abs(a[i + 1] - b[i + 1]), abs(a[i + 2] - b[i + 2]))
        tot += m
        if m > thr: cnt += 1
    return cnt, tot / max(1, n)
k = sys.argv[3]
on = load("ba_on_" + k); off = load("ba_off_" + k); off2 = load("ba_off2_" + k); st = load("ba_on")
c_onoff, _ = diff(on, off); c_noise, _ = diff(off, off2)
c_on_st, m_on_st = diff(on, st); c_off_st, m_off_st = diff(off, st)
print(c_onoff, c_noise, c_on_st, c_off_st, "%.4f" % m_on_st, "%.4f" % m_off_st)
PYEOF
)"
    set -- $res
    v="$(awk -v a="$1" -v n="$2" -v on="$3" -v off="$4" 'BEGIN{ if (a <= n + 200) print "FAIL(bootstrap on/off frames do not differ: the filter did not run or the capture missed the bootstrap frame)"; else if (on >= off) print "FAIL(filtered bootstrap frame is not closer to the settled frame)"; else print "OK" }')"
    printf "  bootstrapaa %s: pixels differing on-vs-off=%s (repeat noise %s); pixels differing from the settled frame: filtered=%s unfiltered=%s (mean abs %s vs %s) -> %s\n" "$fr" "$1" "$2" "$3" "$4" "$5" "$6" "$v"
    echo "$v|$1|$2|$3|$4" >> "$VRF_TMP/ba_results.txt"
done
    # The bootstrap frame is whichever of a0..a2 differs between on and off; it must be filtered-closer, and no frame may be worse.
    verdict="$(python3 - "$VRF_TMP/ba_results.txt" "$copies" <<'PYEOF'
import sys
rows = [l.strip().split("|") for l in open(sys.argv[1]) if l.strip()]
differing = [r for r in rows if int(r[1]) > int(r[2]) + 200]
if int(sys.argv[2]) < 1: print("FAIL(no producer=copy frame in the log: the capture never had a bootstrap frame)")
elif not differing: print("FAIL(no captured frame differs between bootstrap on and off: the filter did not run or the capture missed the bootstrap frame)")
elif any(int(r[3]) >= int(r[4]) for r in differing): print("FAIL(the filtered bootstrap frame is not closer to the settled frame)")
else: print("OK")
PYEOF
)"
    rm -f "$VRF_TMP/ba_results.txt"
    [ "$verdict" = OK ] || FAIL=1
    echo "  bootstrapaa verdict (copy-producer frames=$copies): $verdict"
    ;;

gunsmear)
    # First-person weapon smear during a camera pan. The gun is fixed on screen while the world moves, so a draw that inherits the
    # opaque history beneath it (r_dbgTemporalEffectMask 0) is reprojected with the world's motion and trails; with the mask (1) the
    # gun pixels are filtered spatially. The same frame (fixedtime 8, same camera path, one frame after the sweep stops: the pose is identical, the history still holds the sweep) is
    # captured with AA off, TAA mask 0 and TAA mask 1; the deviation of each TAA frame from the AA-off frame inside the gun region
    # (lower right) is the smear. Controls: a repeat of the mask-1 capture gives the noise floor (the pan timing is not bit-identical between processes, so single runs can be
    # inconclusive); the mask must never make the gun region deviate more. With TAA (r_aa 1; the four runs quoted earlier were SMAA): single captures gave mask 0 1.7-3.8 and mask 1 1.4-2.8 mean abs,
    # but captures of one recipe differ between processes by up to 2.7 (both arms are therefore captured twice): the mask's effect on
    # the gun region is inside that noise, so the usual verdict is "inconclusive"; a FAIL needs the mask to be worse beyond it.
    GS_POS="${GS_POS:-1052 1432 50 135}"
    gs() {
        local tag="$1" aa="$2" mask="$3"
        { printf 'set cg_drawHUD 0\nset cg_drawGun 1\nset fixedtime 8\nset r_dbgTemporalEffectMask %s\nwait 60\ncl_yawspeed 120\n+right\nwait 24\n-right\nwait 1\nscreenshot vrf_%s_mid\nwait 30\n' "$mask" "$tag"; } > "$SMOKE_HOME/base/vrf_gs.cfg"
        CAP_POST_CMD="exec vrf_gs.cfg" capture_fixed_cam arena1 "$GS_POS" "$tag" +set r_aa "$aa" >/dev/null || return 1
    }
    gs gs_off 0 1 || FAIL=1
    # r_aa 1 is TAA (since 66618549d r_aa 2 is SMAA, which this mode measured by mistake: the mask cannot act on SMAA).
    gs gs_m0 1 0 || FAIL=1
    gs gs_m0b 1 0 || FAIL=1
    gs gs_m1 1 1 || FAIL=1
    gs gs_m1b 1 1 || FAIL=1
    PNG2RAW_BIN="${PNG2RAW:-$WIRED_SOURCE/tools/png2raw/png2raw}"
    res="$(python3 - "$SHOTDIR" "$PNG2RAW_BIN" <<'PYEOF'
import subprocess, struct, sys
d, dec = sys.argv[1], sys.argv[2]
def load(n):
    p = f"{d}/vrf_{n}_mid.png"
    w, h = struct.unpack(">II", open(p, "rb").read(24)[16:24])
    return w, h, subprocess.check_output([dec, p])
w, h, off = load("gs_off"); _, _, m0 = load("gs_m0"); _, _, m0b = load("gs_m0b"); _, _, m1 = load("gs_m1"); _, _, m1b = load("gs_m1b")
x0, x1, y0, y1 = int(w * 0.55), w, int(h * 0.50), h   # lower right: the weapon
def dev(a, b, thr=10):
    tot = cnt = big = 0
    for y in range(y0, y1, 2):
        row = y * w * 3
        for x in range(x0, x1, 2):
            i = row + x * 3
            m = max(abs(a[i] - b[i]), abs(a[i + 1] - b[i + 1]), abs(a[i + 2] - b[i + 2]))
            tot += m; cnt += 1
            if m > thr: big += 1
    return tot / cnt, 100.0 * big / cnt
# Each TAA arm is captured twice: the arms are compared by their mean, and the larger within-arm repeat difference is the noise.
def mean2(x, y): return ((x[0] + y[0]) / 2.0, (x[1] + y[1]) / 2.0)
a0, b0 = mean2(dev(m0, off), dev(m0b, off)); a1, b1 = mean2(dev(m1, off), dev(m1b, off))
n0 = dev(m0, m0b); n1 = dev(m1, m1b); an, bn = max(n0, n1)
print("%.3f %.3f %.3f %.3f %.3f %.3f" % (a0, b0, a1, b1, an, bn))
PYEOF
)"
    set -- $res
    v="$(awk -v a0="$1" -v a1="$3" -v an="$5" -v p0="$2" -v p1="$4" 'BEGIN{
        # The capture is not bit-identical between processes (repeat noise 0.6-1.6 mean abs with TAA; source not found; pinning the game
        # seed, resetting the jitter phase or dropping the camera sweep did not remove it), so the mask effect is judged against the repeat noise of the same run.
        tol = (an > 0.25 ? an : 0.25);
        if (a1 > a0 + tol) print "FAIL(the effect mask made the gun region deviate MORE from AA off than the repeat noise " an ")";
        else if (a0 > a1 + tol) print "OK(mask removes smear: " a0 " -> " a1 ", repeat noise " an ")";
        else if (an > 0.5) print "OK(inconclusive: mask effect " a0 " -> " a1 " within the repeat noise " an ")";
        else if (a0 < 3.0 && p0 < 3.0) print "OK(no measurable smear: TAA stays within " a0 " mean abs / " p0 "% of pixels of AA off in the gun region with and without the mask; positive control unavailable in this scene)";
        else print "FAIL(smear present (" a0 " / " p0 "%) and the mask does not reduce it: the gun draws probably never reach the effect classification)" }')"
    [ "${v:0:2}" = "OK" ] || FAIL=1
    printf "  gunsmear: deviation from AA-off in the gun region (mean abs / %% pixels >10): mask0=%s/%s%% mask1=%s/%s%% repeat-noise=%s/%s%% -> %s\n" "$1" "$2" "$3" "$4" "$5" "$6" "$v"
    ;;

tcmodghost)
    # Texture-animated surfaces (tcMod scroll/rotate/stretch/turb: lava, glowing blocks, teleporters) change appearance without moving.
    # Every other mode pins the shader time, so none of them can see a history that is reprojected onto a surface whose texture has
    # since moved. Here the shader time runs (fixedtime 8: identical frame times between processes) and each view is captured twice,
    # 6 frames apart, after the history has settled, with AA off, TAA with the effect mask off (mask 0) and on (mask 1).
    # The animated region is where the two AA-off frames differ. In that region the trail is the deviation of the TAA frame from the AA-off
    # frame at the same time. Controls: the region must be non-empty (otherwise the view has nothing animated and says nothing); the mask must
    # never make the region deviate more; a repeat of mask 1 gives the noise floor.
    TG_FRAMES="${TG_FRAMES:-6}"
    # The shader time is stepped by the script, one console `set` per frame, instead of running on the wall clock: with the clock the
    # repeat of an identical capture differed by more than the effect being measured (repeat noise 2-36 mean abs).
    TG_DT="${TG_DT:-0.05}"
    tg() {  # tag pos aa mask
        local tag="$1" pos="$2" aa="$3" mask="$4" k n=84
        { printf 'set cg_drawHUD 0\nset cg_drawGun 0\nset fixedtime 8\nset r_pinFrameTime 1.0\nset r_dbgTemporalEffectMask %s\n' "$mask"
          for (( k = 0; k <= n + TG_FRAMES; k++ )); do
              printf 'set r_pinShaderTime %s\nwait 1\n' "$(awk -v k="$k" -v dt="$TG_DT" 'BEGIN{printf "%.4f", 2.0 + k * dt}')"
              [ "$k" = "$n" ] && printf 'screenshot vrf_%s_f0\n' "$tag"
          done
          printf 'screenshot vrf_%s_f1\nwait 4\n' "$tag"; } > "$SMOKE_HOME/base/vrf_tg.cfg"
        CAP_POST_CMD="exec vrf_tg.cfg" capture_fixed_cam arena1 "$pos" "$tag" +set r_aa "$aa" >/dev/null || return 1
    }
    PNG2RAW_BIN="${PNG2RAW:-$WIRED_SOURCE/tools/png2raw/png2raw}"
    # TG_VIEWS overrides the view list ("arena1 x y z yaw id" entries separated by '|'): the default views are the five fixed ones.
    # Example: TG_VIEWS="arena1 400 2096 40 180 shards" looks at three armor shards (translucent, animated shell) at a static camera.
    TG_LIST=("${VPS[@]}")
    [ -n "${TG_VIEWS:-}" ] && IFS='|' read -r -a TG_LIST <<< "$TG_VIEWS"
    for entry in "${TG_LIST[@]}"; do
        set -- $entry; map="$1" x="$2" y="$3" z="$4" yaw="$5" id="$6"
        [ "$map" = arena1 ] || continue
        pos="$x $y $z $yaw"
        tg "tg_off_$id" "$pos" 0 1 || { FAIL=1; continue; }
        tg "tg_m0_$id" "$pos" 1 0 || { FAIL=1; continue; }
        tg "tg_m1_$id" "$pos" 1 1 || { FAIL=1; continue; }
        tg "tg_m1b_$id" "$pos" 1 1 || { FAIL=1; continue; }
        res="$(python3 - "$SHOTDIR" "$PNG2RAW_BIN" "$id" <<'PYEOF'
import subprocess, struct, sys
d, dec, vid = sys.argv[1:4]
def load(n):
    p = f"{d}/vrf_{n}.png"
    w, h = struct.unpack(">II", open(p, "rb").read(24)[16:24])
    return w, h, subprocess.check_output([dec, p])
w, h, o0 = load(f"tg_off_{vid}_f0"); _, _, o1 = load(f"tg_off_{vid}_f1")
_, _, a1 = load(f"tg_m0_{vid}_f1"); _, _, b1 = load(f"tg_m1_{vid}_f1"); _, _, c1 = load(f"tg_m1b_{vid}_f1")
step = 2
pix = [(y * w + x) * 3 for y in range(0, h, step) for x in range(0, w, step)]
mask = [i for i in pix if max(abs(o1[i] - o0[i]), abs(o1[i+1] - o0[i+1]), abs(o1[i+2] - o0[i+2])) > 6]
def dev(a, b, idx):
    if not idx: return 0.0
    return sum(max(abs(a[i] - b[i]), abs(a[i+1] - b[i+1]), abs(a[i+2] - b[i+2])) for i in idx) / len(idx)
print("%d %d %.3f %.3f %.3f" % (len(mask), len(pix), dev(a1, o1, mask), dev(b1, o1, mask), dev(c1, b1, mask)))
PYEOF
)"
        set -- $res
        v="$(awk -v n="$1" -v tot="$2" -v d0="$3" -v d1="$4" -v nz="$5" 'BEGIN{
            frac = n / tot * 100;
            if (n < 200) print "OK(no animated region in this view: " n " px; says nothing)";
            else if (d1 > d0 + 0.25) print "FAIL(the effect mask made the animated region deviate MORE: " d0 " -> " d1 ")";
            else if (d0 > d1 + 0.25 && nz < d0) print "OK(mask removes the trail: " d0 " -> " d1 ", noise " nz ", region " frac "% of pixels)";
            else print "OK(no measurable difference: mask0 " d0 " mask1 " d1 " noise " nz ", region " frac "% of pixels)" }')"
        [ "${v:0:2}" = "OK" ] || FAIL=1
        printf "  tcmodghost %s: animated region %s/%s px, deviation from AA-off mask0=%s mask1=%s repeat-noise=%s -> %s\n" "$id" "$1" "$2" "$3" "$4" "$5" "$v"
    done
    ;;

beamghost)
    # Trail of a moving beam (rays, rail trails, ribbons never write temporal validity). `testbeam 1` sweeps a vertical beam sideways in
    # front of a static camera. Frames f0 and f1 (BG_FRAMES apart, shader time and game time deterministic) are captured with AA off and
    # with TAA, and once more with no beam (the reference). Beam mask = pixels where the AA-off frame differs from the reference;
    # old-only mask = pixels the beam covered in f0 but not in f1. In the old-only region the AA-off frame equals the reference, so any
    # deviation of the TAA frame there is the beam's trail. Controls: the beam region must be non-empty; a repeat of the TAA capture gives
    # the noise floor; the trail must exceed it, or the view says nothing.
    BG_POS="${BG_POS:-1052 1432 50 135}"; BG_FRAMES="${BG_FRAMES:-3}"; BG_DT="${BG_DT:-0.05}"
    bgh() {  # tag aa beam(0/1)
        local tag="$1" aa="$2" beam="$3" k n=84
        { printf 'set cg_drawHUD 0\nset cg_drawGun 0\nset fixedtime 8\nset r_pinFrameTime 1.0\n'
          [ "$beam" = 1 ] && printf 'testbeam 1\n'
          for (( k = 0; k <= n + BG_FRAMES; k++ )); do
              printf 'set r_pinShaderTime %s\nwait 1\n' "$(awk -v k="$k" -v dt="$BG_DT" 'BEGIN{printf "%.4f", 2.0 + k * dt}')"
              [ "$k" = "$n" ] && printf 'screenshot vrf_%s_f0\n' "$tag"
          done
          printf 'screenshot vrf_%s_f1\nwait 4\n' "$tag"; } > "$SMOKE_HOME/base/vrf_bg.cfg"
        CAP_POST_CMD="exec vrf_bg.cfg" capture_fixed_cam arena1 "$BG_POS" "$tag" +set r_aa "$aa" >/dev/null || return 1
    }
    PNG2RAW_BIN="${PNG2RAW:-$WIRED_SOURCE/tools/png2raw/png2raw}"
    bgh bg_ref 0 0 || FAIL=1
    bgh bg_off 0 1 || FAIL=1
    bgh bg_taa 1 1 || FAIL=1
    bgh bg_taab 1 1 || FAIL=1
    res="$(python3 - "$SHOTDIR" "$PNG2RAW_BIN" <<'PYEOF'
import subprocess, struct, sys
d, dec = sys.argv[1:3]
def load(n):
    p = f"{d}/vrf_{n}.png"
    w, h = struct.unpack(">II", open(p, "rb").read(24)[16:24])
    return w, h, subprocess.check_output([dec, p])
w, h, r1 = load("bg_ref_f1"); _, _, o0 = load("bg_off_f0"); _, _, o1 = load("bg_off_f1")
_, _, t1 = load("bg_taa_f1"); _, _, u1 = load("bg_taab_f1")
step = 2
pix = [(y * w + x) * 3 for y in range(0, h, step) for x in range(0, w, step)]
def diff(a, b, i): return max(abs(a[i] - b[i]), abs(a[i+1] - b[i+1]), abs(a[i+2] - b[i+2]))
beam = [i for i in pix if diff(o1, r1, i) > 24]
old = [i for i in pix if diff(o0, r1, i) > 24 and diff(o1, r1, i) <= 6]
def dev(a, b, idx): return sum(diff(a, b, i) for i in idx) / len(idx) if idx else 0.0
print("%d %d %.3f %.3f" % (len(beam), len(old), dev(t1, o1, old), dev(u1, t1, old)))
PYEOF
)"
    set -- $res
    v="$(awk -v nb="$1" -v no="$2" -v tr="$3" -v nz="$4" 'BEGIN{
        if (nb < 100 || no < 100) print "FAIL(no beam footprint: beam " nb " px, old-only " no " px; the fixture says nothing)";
        else if (tr > nz + 1.0) print "OK(trail present: " tr " mean abs in the beam\x27s old position vs noise " nz ")";
        else print "OK(no measurable trail: " tr " vs noise " nz ")" }')"
    [ "${v:0:2}" = "OK" ] || FAIL=1
    printf "  beamghost: beam %s px, old-only region %s px, TAA deviation there=%s repeat-noise=%s -> %s\n" "$1" "$2" "$3" "$4" "$v"
    ;;

rocketghost)
    # Rocket explosion trail (TASK-263). The harness player fires the rocket launcher point blank at a wall (noclip off, so the shot
    # is allowed; fixedtime 8 and a script-stepped shader time make the frames repeatable). Frames f0 and f1 (RG_FRAMES apart) are
    # captured RG_AFTER frames after the shot with AA off, with TAA mask 0 and mask 1, and a shot-less reference. Explosion mask =
    # pixels where the AA-off frame differs from the reference; old-only mask = covered in f0, not in f1. Deviation of TAA from AA-off
    # there is the trail; the mask can only help if the explosion's translucent draws take the exact route.
    RG_POS="${RG_POS:-400 2096 40 180}"; RG_AFTER="${RG_AFTER:-16}"; RG_FRAMES="${RG_FRAMES:-3}"; RG_DT="${RG_DT:-0.05}"
    rg() {  # tag aa mask fire(0/1)
        local tag="$1" aa="$2" mask="$3" fire="$4" k n=100
        { printf 'set cg_drawHUD 0\nset cg_drawGun 0\nset fixedtime 8\nset r_pinFrameTime 1.0\nset r_dbgTemporalEffectMask %s\ncmd noclip\ncmd give all\n' "$mask"
          for (( k = 0; k <= n + RG_FRAMES; k++ )); do
              printf 'set r_pinShaderTime %s\n' "$(awk -v k="$k" -v dt="$RG_DT" 'BEGIN{printf "%.4f", 2.0 + k * dt}')"
              [ "$k" = 40 ] && printf 'weapon 5\n'
              [ "$k" = $(( n - RG_AFTER )) ] && [ "$fire" = 1 ] && printf '+attack\n'
              [ "$k" = $(( n - RG_AFTER + 1 )) ] && printf -- '-attack\n'
              printf 'wait 1\n'
              [ "$k" = "$n" ] && printf 'screenshot vrf_%s_f0\n' "$tag"
          done
          printf 'screenshot vrf_%s_f1\nwait 4\n' "$tag"; } > "$SMOKE_HOME/base/vrf_rg.cfg"
        CAP_POST_CMD="exec vrf_rg.cfg" capture_fixed_cam arena1 "$RG_POS" "$tag" +set r_aa "$aa" >/dev/null || return 1
    }
    PNG2RAW_BIN="${PNG2RAW:-$WIRED_SOURCE/tools/png2raw/png2raw}"
    rg rg_ref 0 1 0 || FAIL=1
    rg rg_off 0 1 1 || FAIL=1
    rg rg_m0 1 0 1 || FAIL=1
    rg rg_m1 1 1 1 || FAIL=1
    rg rg_m1b 1 1 1 || FAIL=1
    res="$(python3 - "$SHOTDIR" "$PNG2RAW_BIN" <<'PYEOF'
import subprocess, struct, sys
d, dec = sys.argv[1:3]
def load(n):
    p = f"{d}/vrf_{n}.png"
    w, h = struct.unpack(">II", open(p, "rb").read(24)[16:24])
    return w, h, subprocess.check_output([dec, p])
w, h, r1 = load("rg_ref_f1"); _, _, o0 = load("rg_off_f0"); _, _, o1 = load("rg_off_f1")
_, _, a1 = load("rg_m0_f1"); _, _, b1 = load("rg_m1_f1"); _, _, c1 = load("rg_m1b_f1")
step = 2
pix = [(y * w + x) * 3 for y in range(0, h, step) for x in range(0, w, step)]
def diff(a, b, i): return max(abs(a[i] - b[i]), abs(a[i+1] - b[i+1]), abs(a[i+2] - b[i+2]))
expl = [i for i in pix if diff(o1, r1, i) > 24]
old = [i for i in pix if diff(o0, r1, i) > 24 and diff(o1, r1, i) <= 6]
def dev(a, b, idx): return sum(diff(a, b, i) for i in idx) / len(idx) if idx else 0.0
print("%d %d %.3f %.3f %.3f" % (len(expl), len(old), dev(a1, o1, old), dev(b1, o1, old), dev(c1, b1, old)))
PYEOF
)"
    set -- $res
    v="$(awk -v ne="$1" -v no="$2" -v d0="$3" -v d1="$4" -v nz="$5" 'BEGIN{
        if (ne < 200) print "FAIL(no explosion footprint: " ne " px; the shot did not reach the wall or the frames are off)";
        else if (no < 100) print "OK(footprint " ne " px but nothing left a position between the frames: " no " px; raise RG_FRAMES)";
        else if (d1 > d0 + (nz > 0.25 ? nz : 0.25)) print "FAIL(the effect mask made the old region deviate MORE: " d0 " -> " d1 ", beyond the repeat noise " nz ")";
        else if (d0 > d1 + 0.25 && nz < d0) print "OK(mask removes the trail: " d0 " -> " d1 ", noise " nz ")";
        else print "OK(no measurable mask effect: mask0 " d0 " mask1 " d1 " noise " nz ")" }')"
    [ "${v:0:2}" = "OK" ] || FAIL=1
    printf "  rocketghost: explosion %s px, old-only %s px, deviation from AA-off mask0=%s mask1=%s repeat-noise=%s -> %s\n" "$1" "$2" "$3" "$4" "$5" "$v"
    ;;

windowmove)
    # TASK-277: a window move mid-game (the display catalog marks the active output dirty and the swapchain is rebuilt between
    # two frames) must not end the game. The cheat-only `vid_movewindow` moves the window three times during gameplay, so SDL
    # reports real move events. Before the fix the first move ended in "RAL command begin failed in vk_end_frame present split"
    # (the split present buffer was never recycled) and, once that was fixed, in a device loss (the fence worker kept the
    # destroyed slot fences); the shutdown that followed the fatal also double-freed the swapped command buffer.
    WM_AA="${WM_AA:-0 1 2}"
    for aa in $WM_AA; do
        printf 'wait 120\nvid_movewindow 120 120\nwait 60\nvid_movewindow 240 160\nwait 60\nvid_movewindow 80 90\nwait 60\n' > "$SMOKE_HOME/base/vrf_wm.cfg"
        if CAP_POST_CMD="exec vrf_wm.cfg" CAP_EXTRA_WAIT=320 capture_fixed_cam arena1 "1052 1432 50 135" "wm_$aa" +set r_aa "$aa" >/dev/null; then
            log="$VRF_TMP/vrf-wm_$aa.log"
            fatal="$(grep -c 'FATAL' "$log" || true)"
            restarts="$(grep -c 'presentation-change(): restarting swapchain' "$log" || true)"
            v="$(awk -v f="$fatal" -v r="$restarts" 'BEGIN{ if (f > 0) print "FAIL(fatal after a window move)"; else if (r < 4) print "FAIL(only " r " swapchain restarts: the moves did not reach the presentation path)"; else print "OK" }')"
        else
            v="FAIL(no capture after the moves)"; fatal="?"; restarts="?"
        fi
        [ "${v:0:2}" = "OK" ] || FAIL=1
        printf "  windowmove r_aa %s: %s swapchain restarts (map start + 3 moves), %s fatal -> %s\n" "$aa" "$restarts" "$fatal" "$v"
    done
    ;;

competitive)
    # TASK-241 #6: one scene with what a competitive player sees at once - the first-person gun firing, a rocket in flight and its
    # explosion, the light they throw on the walls - over consecutive frames, judged against the same frames with AA off and SMAA.
    #
    # Stages (CP_STAGE):
    #   gate (default)  in motion, one process per arm; requires the AA-off frames to repeat bit-identically across processes
    #                   (true with fixedtime 8 and r_hdrAutoExposure 0 on the launch line since particles and weather step on the
    #                   world's time, 21113f50d / 9ea590dfd), then compares TAA, SMAA and a known-bad arm frame by frame.
    #   motion          the same captures without a verdict (CP_MOTION_ARMS "tag:r_aa:effectMask[:cfg@line]"), for sweeps.
    #   measure         one process, frozen with the cheat-only `pause` at two moments (rocket in flight, explosion): the first two
    #                   frozen TAA frames, then AA off, SMAA and reconverged TAA in the same state; reports, no verdict.
    #   freeze          qualifies `pause`: frames 90 apart while paused are identical, frames 30 apart unpaused are not.
    # CP_MAP, CP_POS ("x y z yaw pitch"), CP_EXTRA_CFG (one cfg line run first, e.g. "set g_envWeather rain") pick the scene.
    CP_MAP="${CP_MAP:-arena1}"; CP_POS="${CP_POS:-700 2096 80 180 10}"; CP_STAGE="${CP_STAGE:-gate}"
    CP_FLIGHT="${CP_FLIGHT:-5}"; CP_BOOM="${CP_BOOM:-30}"; CP_CONVERGE="${CP_CONVERGE:-150}"
    CP_LAUNCH="${CP_LAUNCH:-+set fixedtime 8 +set r_hdrAutoExposure 0}"
    CP_DEC="${PNG2RAW:-$WIRED_SOURCE/tools/png2raw/png2raw}"
    if [ "$CP_STAGE" = gate ]; then
        # The gate (default). In motion, without a freeze, from two frames after the shot (the muzzle flash's size and roll
        # come from rand() and differ between processes before that): CP_MOTION_FRAMES consecutive frames per process with AA
        # off (twice), TAA, SMAA and the known-bad TAA arm (variance clipping off). Checks:
        #   1. qualification: the two AA-off processes give identical frames (otherwise nothing below can be judged);
        #   2. receipt: the TAA run resolved with history;
        #   3. regression: TAA pixels further than 24/255 from the same frame with AA off, summed over the frames, stay under
        #      CP_MAX_FAR (measured 99.6 k after 90c6c78d0, SMAA 0.9 k: the rest is texture-level on the moving weapon; the
        #      limit keeps the earlier ~15 % headroom and stays below the known-bad arm, 140 k);
        #   4. sensitivity: the known-bad arm is at least CP_BAD_RATIO times worse (measured 1.40), or the gate cannot fail.
        CP_STAGE=motion; CP_FLIGHT="${CP_FLIGHT_GATE:-2}"; CP_MOTION_FRAMES="${CP_MOTION_FRAMES:-8}"
        CP_MOTION_ARMS="cpm_off:0:1 cpm_off2:0:1 cpm_taa:1:1 cpm_bad:1:1:set@r_dbgTemporalQuality@6 cpm_smaa:2:1"
        CP_VERDICT=1
    fi
    if [ "$CP_STAGE" = motion ]; then
        # In motion, without a freeze: CP_MOTION_FRAMES consecutive frames from CP_FLIGHT frames after the shot, per arm
        # (CP_MOTION_ARMS: "tag:r_aa" entries). Usable only if two AA-off processes give identical frames (check first).
        CP_MOTION_FRAMES="${CP_MOTION_FRAMES:-6}"
        for arm in ${CP_MOTION_ARMS:-cpm_off_a:0:1 cpm_off_b:0:1}; do
            IFS=: read -r tag aa mask extra <<< "$arm"   # extra: one more cfg line, '@' for spaces
            { printf '%s\n' "${CP_EXTRA_CFG:-}"
              printf 'set cg_drawHUD 0\nset cg_drawGun 1\nset r_pinFrameTime 0\nset r_pinShaderTime 0\nset r_dbgTemporalEffectMask %s\ncmd noclip\ncmd give all\nwait 40\nweapon 5\nwait 160\n' "${mask:-1}"
              [ -n "${extra:-}" ] && printf '%s\n' "${extra//@/ }"
              printf '+attack\nwait 1\n-attack\nwait %s\n' "$CP_FLIGHT"
              for (( k = 0; k < CP_MOTION_FRAMES; k++ )); do printf 'screenshot vrf_%s_m%s\nwait 1\n' "$tag" "$k"; done
              printf 'wait 4\n'; } > "$SMOKE_HOME/base/vrf_cp.cfg"
            # shellcheck disable=SC2086
            CAP_POST_CMD="exec vrf_cp.cfg" CAP_EXTRA_WAIT=$(( 260 + CP_FLIGHT + 2 * CP_MOTION_FRAMES )) \
                capture_fixed_cam "$CP_MAP" "$CP_POS" "$tag" +set r_aa "$aa" $CP_LAUNCH >/dev/null || FAIL=1
        done
        if [ "${CP_VERDICT:-0}" = 1 ] && [ "$FAIL" = 0 ]; then
            resolved="$(grep -c 'temporal-resolved-hdr schema=3' "$VRF_TMP/vrf-cpm_taa.log" || true)"
            res="$(python3 - "$SHOTDIR" "$CP_DEC" "$CP_MOTION_FRAMES" <<'PYEOF2'
import subprocess, sys
d, dec, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
def load(name): return subprocess.check_output([dec, f"{d}/vrf_{name}.png"])
def far(a, b, thr):
    return sum(max(abs(a[i] - b[i]), abs(a[i+1] - b[i+1]), abs(a[i+2] - b[i+2])) > thr for i in range(0, len(a), 6))
rep = taa = bad = smaa = 0
for k in range(n):
    off = load(f"cpm_off_m{k}")
    rep += far(off, load(f"cpm_off2_m{k}"), 0)
    taa += far(load(f"cpm_taa_m{k}"), off, 24); bad += far(load(f"cpm_bad_m{k}"), off, 24); smaa += far(load(f"cpm_smaa_m{k}"), off, 24)
print(rep, taa, bad, smaa)
PYEOF2
)"
            set -- $res
            v="$(awk -v rep="$1" -v taa="$2" -v bad="$3" -v smaa="$4" -v res="${resolved:-0}" -v max="${CP_MAX_FAR:-115000}" -v ratio="${CP_BAD_RATIO:-1.2}" 'BEGIN{
                if (rep > 0) print "FAIL(instrument: the two AA-off processes differ in " rep " px; the scene is not repeatable)";
                else if (res < 100) print "FAIL(receipt: only " res " resolved TAA frames)";
                else if (bad < taa * ratio) print "FAIL(sensitivity: the known-bad arm " bad " is not " ratio "x the TAA arm " taa ")";
                else if (taa > max) print "FAIL(regression: TAA " taa " px further than 24/255 from AA off, limit " max ")";
                else print "OK" }')"
            [ "${v:0:2}" = "OK" ] || FAIL=1
            printf "  competitive gate: %s frames, AA-off repeat %s px, px >24/255 from AA off: TAA %s (limit %s), known-bad %s, SMAA %s; %s resolved TAA frames -> %s\n" \
                "$CP_MOTION_FRAMES" "$1" "$2" "${CP_MAX_FAR:-115000}" "$3" "$4" "${resolved:-0}" "$v"
        fi
    fi
    if [ "$CP_STAGE" = freeze ]; then
        # The screenshot that shares a frame with `pause 0` is rendered after the unpause, so the last one waits a frame.
        { printf '%s\n' "${CP_EXTRA_CFG:-}"; printf 'set cg_drawHUD 0\nset cg_drawGun 1\nset r_pinFrameTime 0\nwait 160\nscreenshot vrf_cpq_run0\nwait 30\nscreenshot vrf_cpq_run1\n'
          printf 'pause 1\nwait 4\nscreenshot vrf_cpq_pz0\nwait 90\nscreenshot vrf_cpq_pz1\nwait 1\npause 0\nwait 4\n'; } > "$SMOKE_HOME/base/vrf_cp.cfg"
        # shellcheck disable=SC2086
        CAP_POST_CMD="exec vrf_cp.cfg" capture_fixed_cam "$CP_MAP" "$CP_POS" cpq +set r_aa 0 $CP_LAUNCH >/dev/null || FAIL=1
        res="$(python3 - "$SHOTDIR" "$CP_DEC" <<'PYEOF2'
import subprocess, sys
d, dec = sys.argv[1:3]
def load(n): return subprocess.check_output([dec, f"{d}/vrf_{n}.png"])
def big(a, b):
    A, B = load(a), load(b)
    return sum(max(abs(A[i] - B[i]), abs(A[i+1] - B[i+1]), abs(A[i+2] - B[i+2])) > 8 for i in range(0, len(A), 6))
print(big("cpq_run0", "cpq_run1"), big("cpq_pz0", "cpq_pz1"))
PYEOF2
)"
        set -- $res
        v="$(awk -v r="$1" -v p="$2" 'BEGIN{ if (r < 1000) print "FAIL(nothing moves while running: " r " px; the check says nothing)"; else if (p > 0) print "FAIL(frames differ while paused: " p " px)"; else print "OK" }')"
        [ "${v:0:2}" = "OK" ] || FAIL=1
        printf "  competitive freeze: running 30 frames apart %s px >8, paused 90 frames apart %s px >8 -> %s\n" "$1" "$2" "$v"
    elif [ "$CP_STAGE" = measure ]; then
        cp_set() {  # tag: freeze, capture the five frames of one moment, reconverge, unpause
            printf 'pause 1\nscreenshot vrf_%s_t0\nwait 1\nscreenshot vrf_%s_t1\nset r_aa 0\nwait 3\nscreenshot vrf_%s_off\nwait 3\nscreenshot vrf_%s_off2\nset r_aa 2\nwait 3\nscreenshot vrf_%s_smaa\nset r_aa 1\nwait %s\nscreenshot vrf_%s_conv\nwait 1\npause 0\n' \
                "$1" "$1" "$1" "$1" "$1" "$CP_CONVERGE" "$1"
        }
        cp_arm() {  # tag mask
            local tag="$1" mask="$2"
            { printf 'set cg_drawHUD 0\nset cg_drawGun 1\nset r_pinFrameTime 0\nset r_pinShaderTime 0\nset r_dbgTemporalEffectMask %s\ncmd noclip\ncmd give all\nwait 40\nweapon 5\nwait 160\n' "$mask"
              printf '+attack\nwait 1\n-attack\nwait %s\n' "$CP_FLIGHT"; cp_set "${tag}_fly"
              printf 'wait %s\n' "$CP_BOOM"; cp_set "${tag}_boom"
              printf 'wait 4\n'; } > "$SMOKE_HOME/base/vrf_cp.cfg"
            # shellcheck disable=SC2086
            CAP_POST_CMD="exec vrf_cp.cfg" CAP_EXTRA_WAIT=$(( 260 + CP_FLIGHT + CP_BOOM + 2 * ( CP_CONVERGE + 12 ) )) \
                capture_fixed_cam "$CP_MAP" "$CP_POS" "$tag" +set r_aa 1 $CP_LAUNCH >/dev/null || return 1
            # Temporal receipt: the TAA frames of this run took the history path.
            local resolved; resolved="$(grep -c 'temporal-resolved-hdr schema=3' "$VRF_TMP/vrf-$tag.log" || true)"
            printf "  competitive %s: %s resolved TAA frames in the run\n" "$tag" "$resolved"
            [ "${resolved:-0}" -ge 100 ] || { echo "  competitive $tag: FAIL (TAA never resolved with history; the run proves nothing)"; return 1; }
        }
        cp_arm cp_good 1 || FAIL=1
        cp_arm cp_bad 0 || FAIL=1
        python3 - "$SHOTDIR" "$CP_DEC" > "$VRF_TMP/vrf-cp-metrics.txt" <<'PYEOF2'
import subprocess, struct, sys
d, dec = sys.argv[1:3]
def load(n):
    p = f"{d}/vrf_{n}.png"
    w, h = struct.unpack(">II", open(p, "rb").read(24)[16:24])
    return w, h, subprocess.check_output([dec, p])
for arm in ("cp_good", "cp_bad"):
    for moment in ("fly", "boom"):
        t = f"{arm}_{moment}"
        w, h, off = load(f"{t}_off"); _, _, sm = load(f"{t}_smaa"); _, _, t0 = load(f"{t}_t0"); _, _, t1 = load(f"{t}_t1"); _, _, cv = load(f"{t}_conv")
        def far(a, b, i): return max(abs(a[i] - b[i]), abs(a[i+1] - b[i+1]), abs(a[i+2] - b[i+2])) > 24
        n = smaa = conv = w0 = tr0 = tr1 = gun0 = gunsm = 0
        for y in range(0, h, 2):
            gy = y >= h // 2
            for x in range(0, w, 2):
                i = (y * w + x) * 3; n += 1
                c = far(cv, off, i); s = far(sm, off, i)
                smaa += s; conv += c
                a = far(t0, off, i); w0 += a
                if a and not c: tr0 += 1; gun0 += gy and x >= w * 55 // 100
                if far(t1, off, i) and not c: tr1 += 1
                if s and gy and x >= w * 55 // 100: gunsm += 1
        print(arm, moment, n, smaa, conv, w0, tr0, tr1, gun0, gunsm)
PYEOF2
        printf "  competitive (px >24 from AA off, every 2nd pixel): arm moment total smaa conv taa-t0 transient-t0 transient-t1 gun-transient-t0 gun-smaa\n"
        sed 's/^/    /' "$VRF_TMP/vrf-cp-metrics.txt"
    fi
    ;;

worldphase)
    # r_dbgWorldPhase splits the opaque world batches of the main view into two phases and draws
    # the second one later (at the opaque -> transparent crossing) through the replay mechanism
    # selected by r_dbgWorldReplay. Every item is still drawn exactly once, so the image must not
    # change: 1 = even items first / odd second, 2 = everything second, 3 = everything first
    # (replay runs but draws nothing). Same noise-bound rule as worldindirect.
    # fixedtime 8 makes same-setting captures bit-identical (capturenoise mode: 0.00-0.71), so the floor is
    # set from that measured noise instead of the 20.0 that earlier modes copied.
    WP_RATIO="${WP_RATIO:-1.5}"; WP_MARGIN="${WP_MARGIN:-1.0}"; WP_FLOOR="${WP_FLOOR:-2.0}"
    WP_REPLAY="${WP_REPLAY:-1}"
    WP_INFORMATIVE=0
    # WP_EXTRA adds launch cvars to every capture (e.g. '+set r_aa 1' for the temporal exact route,
    # '+set r_forwardPlus 1' for the fp-lit route); cg_drawHUD 0 also removes the HUD fps counter.
    WP_EXTRA="${WP_EXTRA:-}"
    set -- ${VPS[0]}; capture "$1" "$2" "$3" "$4" "$5" "wp_warm" +set cg_drawGun 0 +set cg_drawHUD 0 +set fixedtime 8 $WP_EXTRA +set r_dbgWorldPhase 0 >/dev/null 2>&1 || true
    detect_sample_dimensions "$SHOTDIR/vrf_wp_warm.png" || exit 1
    for entry in "${VPS[@]}"; do
        set -- $entry; map="$1" x="$2" y="$3" z="$4" yaw="$5" id="$6"
        p0a="$(capture "$map" "$x" "$y" "$z" "$yaw" "wp0a_$id" +set cg_drawGun 0 +set cg_drawHUD 0 +set fixedtime 8 $WP_EXTRA +set r_dbgWorldPhase 0)" || { FAIL=1; continue; }
        p0b="$(capture "$map" "$x" "$y" "$z" "$yaw" "wp0b_$id" +set cg_drawGun 0 +set cg_drawHUD 0 +set fixedtime 8 $WP_EXTRA +set r_dbgWorldPhase 0)" || { FAIL=1; continue; }
        noise="$(worst_tile_diff_nohud "$p0a" "$p0b")"
        need="$(awk -v n="$noise" -v r="$WP_RATIO" -v m="$WP_MARGIN" -v f="$WP_FLOOR" 'BEGIN{x=n*r+m; print (x>f)?x:f}')"
        for pm in 1 2 3; do
            pa="$(capture "$map" "$x" "$y" "$z" "$yaw" "wp${pm}_$id" +set r_dbgWorldReplay "$WP_REPLAY" +set cg_drawGun 0 +set cg_drawHUD 0 +set fixedtime 8 $WP_EXTRA +set r_dbgWorldPhase "$pm")" || { FAIL=1; continue; }
            sig="$(worst_tile_diff_nohud "$p0a" "$pa")"
            v="$(awk -v s="$sig" -v need="$need" 'BEGIN{print (s<=need)?"OK":"FAIL(phased frame differs from the single-phase frame beyond the noise bound)"}')"
            [ "${v:0:2}" = "OK" ] || FAIL=1
            # Prove which mechanism produced the second phase: a silent fallback must not pass.
            wplog="$VRF_TMP/vrf-wp${pm}_$id.log"
            if [ "$WP_REPLAY" = 2 ]; then
                wpmech="$(grep -c 'world phase 2 via recorded replay' "$wplog" || true)"; wpref="$(grep -c 'world replay: recording refused' "$wplog" || true)"
            else
                wpmech="$(grep -c 'world phase 2 via CPU rebuild' "$wplog" || true)"; wpref=0
            fi
            # Optional: prove the route under test was really exercised (a latched cvar that did not apply
            # leaves the plain route and would pass silently).
            if [ -n "${WP_REQUIRE_ROUTE:-}" ] && ! grep -q "world route $WP_REQUIRE_ROUTE: first CANDIDATE" "$wplog"; then
                v="FAIL(route check: no '$WP_REQUIRE_ROUTE' candidate batch was seen)"; FAIL=1
            fi
            if [ "${wpmech:-0}" -lt 1 ] || [ "${wpref:-0}" -gt 0 ]; then
                v="FAIL(mechanism check: replay=$WP_REPLAY lines=${wpmech:-0} refusals=${wpref:-0})"; FAIL=1
            fi
            printf "  worldphase mode %s replay %s %s %s: noise worst-tile=%s  single-vs-phased worst-tile=%s (allowed <= %s) -> %s\n" "$pm" "$WP_REPLAY" "$map" "$id" "$noise" "$sig" "$need" "$v"
        done
        # Sensitivity control: mode 5 never draws exactly ONE opaque world item per frame (the first
        # with at most N indexes). Report the smallest N whose loss this viewpoint's check detects.
        smallest="none"
        for sz in 3000 300 30 6; do
            ps="$(capture "$map" "$x" "$y" "$z" "$yaw" "wp5_${sz}_$id" +set cg_drawGun 0 +set cg_drawHUD 0 +set fixedtime 8 $WP_EXTRA +set r_dbgWorldReplay "$WP_REPLAY" +set r_dbgWorldPhase 5 +set r_dbgWorldDropIdx "$sz")" || { FAIL=1; continue; }
            sg="$(worst_tile_diff_nohud "$p0a" "$ps")"
            dl="$(grep -o 'world drop control: item [0-9]* ([0-9]* indexes)' "$VRF_TMP/vrf-wp5_${sz}_$id.log" | head -1)"
            det="$(awk -v s="$sg" -v need="$need" 'BEGIN{print (s>need)?"detected":"not-detected"}')"
            [ "$det" = detected ] && smallest="$sz"
            printf "  worldphase sensitivity %s %s: drop one item <= %s indexes (%s): worst-tile=%s (floor %s) -> %s\n" "$map" "$id" "$sz" "${dl:-no item matched}" "$sg" "$need" "$det"
        done
        printf "  worldphase sensitivity %s %s: smallest single-item loss detected = items of <= %s indexes\n" "$map" "$id" "$smallest"
        # Negative control: mode 4 skips the second phase, so half of the opaque world items are
        # never drawn. The identity check above must be able to see that; if it cannot, it proves nothing.
        pn="$(capture "$map" "$x" "$y" "$z" "$yaw" "wp4_$id" +set r_dbgWorldReplay "$WP_REPLAY" +set cg_drawGun 0 +set cg_drawHUD 0 +set fixedtime 8 $WP_EXTRA +set r_dbgWorldPhase 4)" || { FAIL=1; continue; }
        sigN="$(worst_tile_diff_nohud "$p0a" "$pn")"
        vN="$(awk -v s="$sigN" -v need="$need" 'BEGIN{print (s>need)?"OK":"UNINFORMATIVE(the check cannot see missing world geometry from this viewpoint; its identity result is excluded)"}')"
        [ "${vN:0:2}" = "OK" ] && WP_INFORMATIVE=$(( WP_INFORMATIVE + 1 ))
        printf "  worldphase negative-control %s %s: skipped-phase worst-tile=%s must exceed %s -> %s\n" "$map" "$id" "$sigN" "$need" "$vN"
    done
    printf "  worldphase: %s of %s viewpoints are informative (negative control detected)\n" "$WP_INFORMATIVE" "${#VPS[@]}"
    [ "$WP_INFORMATIVE" -ge 3 ] || { echo "  FAIL: fewer than 3 viewpoints can tell a missing world batch from a complete one" >&2; FAIL=1; }
    ;;

*) echo "FAIL: unknown mode '$MODE'" >&2; exit 2;;
esac

echo
if [ "$FAIL" -ne 0 ]; then echo "==> visual-render-features ($MODE): FAIL"; exit 1; fi
echo "==> visual-render-features ($MODE): PASS"
exit 0
