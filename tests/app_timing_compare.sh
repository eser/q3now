#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
# Compare two native clients with isolated profiles, identical packages and window.
set -eu
root="$(mktemp -d "$PWD/build/timing.XXXXXX")"
echo "$root"
interleave="${WIRED_TIMING_INTERLEAVED:-0}"
home="$root/home"
content="${WIRED_CONTENT_ROOT:-$HOME/wired/q3now-preview}/base"
resources="$root/fixture.app/Contents/Resources"
baseline="${2:?provide the absolute path to the previous client binary}"
mkdir -p "$home/base" "$resources/base"
macos="$root/fixture.app/Contents/MacOS"
mkdir -p "$macos"
for lib in "$PWD"/build/*.dylib; do ln -s "$lib" "$macos/"; done
ln -s "$content/pax01.sw3z" "$PWD"/apps/q3now/build/q3now/*.sw3z "$home/base/"
ln -s "$content/materials" "$home/base/materials"
{
    echo "map arena1"
    echo waitForMap
    if [[ "${WIRED_VK_TRACE:-0}" == 1 ]]; then echo 'set r_gpuSpeeds 100'; fi
    echo "wait 200"
    if [[ "$interleave" == 1 ]]; then
        # Each block excludes 33 settling frames. Use both orders on
        # the same swapchain to control for desktop cadence changes.
        for ((i=0; i<${WIRED_TIMING_SAMPLES:-5}; ++i)); do
            for hz in 0 -1 -1 0 -1 0 0 -1; do
                echo "set r_presentHz $hz"
                echo "wait 160"
                echo "echo probe-mode=$hz"
                echo frameTimeline
            done
        done
    else
        for ((i=0; i<${WIRED_TIMING_SAMPLES:-10}; ++i)); do echo "wait 160"; echo frameTimeline; done
    fi
    echo quit
} > "$home/base/timing.cfg"
# Isolate archived renderer settings. An earlier launch must not overwrite
# the other binary's defaults, even when their cvar names match.
leg=0
order=(before after after before)
if [[ "${WIRED_TIMING_BALANCED:-0}" == 1 ]]; then
    order+=(after before before after)
fi
if [[ "$interleave" == 1 ]]; then
    test "${1:-metal}" == vulkan
    test -z "${WIRED_BASELINE_RENDERER:-}"
    order=(current)
fi
for variant in "${order[@]}"; do
    leg=$((leg+1))
    profile="$root/$variant-$leg"
    cp -R "$home" "$profile"
    binary="$PWD/build/wired.arm64"
    if [[ "$variant" == before ]]; then binary="$baseline"; fi
    cwd="$PWD/build"
    flags=()
    if [[ "${WIRED_VK_TRACE:-0}" == 1 ]]; then
        # Same instrumented module and client on both legs. Native receipts
        # and GPU samples belong to this launch only.
        test "${1:-metal}" == vulkan
        test "$binary" == "$PWD/build/wired.arm64"
        cwd="$profile"
        name=wired_vulkan_arm64.dylib
        test -f "$PWD/build/vk283/$name"
        ln -sf "$PWD/build/vk283/$name" "$macos/$name"
        if [[ "$variant" == before ]]; then flags=(+set r_presentHz 0)
        else flags=(+set r_presentHz -1); fi
    elif [[ -n "${WIRED_BASELINE_RENDERER:-}" ]]; then
        name="wired_${1:-metal}_arm64.dylib"
        library="$PWD/build/$name"
        if [[ "$variant" == before ]]; then library="$WIRED_BASELINE_RENDERER"; fi
        test -f "$library"
        ln -sf "$library" "$macos/$name"
    fi
    SDL_MAC_BACKGROUND_APP=1 python3 tests/run-with-timeout.py --timeout 60 --kill-after 4 \
        --cwd "$cwd" --stdout "$root/stdout" -- "$binary" \
        +set fs_homepath "$profile" +set fs_installpath "$root/fixture.app" +set com_automated 1 \
        +set com_noHardReboot 1 +set com_maxfpsUnfocused 0 +set vm_game 1 +set vm_cgame 1 \
        +set sv_pure 0 +set g_autoBots 0 +set g_minPlayers 0 +set s_initsound 0 \
        +set cl_renderer "${1:-metal}" +set r_fullscreen 0 +set r_mode -1 \
        +set r_customwidth 1280 +set r_customheight 720 +set net_ip 127.0.0.1 +set net_port 0 \
        +set cl_startApp q3now +set com_maxfps 250 "${flags[@]}" +exec timing.cfg
    if [[ "${1:-metal}" == vulkan ]]; then
        grep -F 'r_vkSplitPresent ' "$profile/base/config.cfg" || true
    fi
    grep -F "Client Shutdown (Client quit)" "$root/stdout"
    mv "$root/stdout" "$profile/stdout"
    if [[ "${WIRED_VK_TRACE:-0}" == 1 ]]; then python3 tests/vulkan_frame_trace.py "$profile"; fi
    if [[ "$interleave" == 1 ]]; then
        awk -v dir="$root" '/probe-mode=0$/ {out=dir"/before"}
            /probe-mode=-1$/ {out=dir"/after"}
            out && /frame=.*limiter_ns=/ {print > out}' "$profile/stdout"
        test "$(wc -l < "$root/before")" -eq "$(wc -l < "$root/after")"
        continue
    fi
    sed -n '/frame=.*limiter_ns=/p' "$profile/stdout" >> "$root/$variant"
done
python3 - "$root" <<'END'
import math, re, statistics, sys
from pathlib import Path
def analyze(name):
    log = re.sub(r'\x1b\[[0-9;]*[mK]', '', (Path(sys.argv[1])/name).read_text())
    frames = [(int(a),int(b)) for a,b in re.findall(r'frame=(\d+) limiter_ns=\d+ .*?end_ns=(\d+)', log)]
    ms = [(b[1]-a[1])/1e6 for a,b in zip(frames, frames[1:]) if b[0]==a[0]+1]
    assert ms and (isinstance(name, Path) or len(ms) >= 1000)
    waits = [(int(slot),int(acquire)) for slot,acquire in re.findall(r'slot_ns=(\d+) acquire_ns=(\d+)',log)]
    # A renderer without frame-stage tracing leaves both fields zero.
    if any(slot or acquire for slot, acquire in waits):
        print(name, 'slot and acquire P99 ms', *[sorted(col)[math.ceil(.99*len(col))-1]/1e6 for col in zip(*waits)])
    # Attribute the same slow intervals, since independent percentiles
    # can describe different frames. Slot wait includes fence reset.
    stages = [tuple(map(int, row)) for row in re.findall(
        r'slot_ns=(\d+) acquire_ns=(\d+) slot_wait_ns=(\d+)', log)]
    if any(wait for _, _, wait in stages):
        assert len(stages) == len(frames)
        costs = []
        for a, b, (slot, acquire, wait) in zip(frames, frames[1:], stages[1:]):
            if b[0] != a[0]+1:
                continue
            assert wait <= slot
            costs.append((b[1]-a[1], wait, slot-wait, acquire))
        tail = sorted(costs, reverse=True)[:math.ceil(len(costs)/100)]
        print(name, 'slowest 1% mean ms (total, fence/reset, recycle, acquire)',
              *[round(statistics.mean(col)/1e6, 4) for col in zip(*tail)])
    values = statistics.mean(ms), sorted(ms)[math.ceil(.99*len(ms))-1]
    print(name, len(ms), 'mean and P99 ms', *values, 'FPS', round(1000/values[0],2))
    return values
# Pooled percentiles can hide changes in display cadence across launches.
for leg in sorted(Path(sys.argv[1]).glob('*-*/stdout'), key=lambda p: int(p.parent.name.split('-')[-1])):
    analyze(leg.relative_to(sys.argv[1]))
before,after = analyze('before'),analyze('after')
delta = [(b/a-1)*100 for a,b in zip(before,after)]
print('mean and P99 change (%)', *delta)
sys.exit(int(delta[0]>1 or delta[1]>3))
END
