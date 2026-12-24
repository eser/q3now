# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Private first-impact CPU timings. Buffer all rows until shutdown."""


# Boundaries are in encode order. Keep the first world cohort so a distant
# sky cannot overwrite the beginning of the interval with a later draw.
METAL_PHASES = (
    ("world_prepare", "if ( !PrepareWorldBuffers( present,"),
    ("entities", "if ( !BuildEntityVertices( present,"),
    ("uploads", "if ( frontend && !RenderSubmission_EffectPrimitiveSnapshots( frontend,"),
    ("scene_setup", "id<MTLCommandBuffer> command = [queue commandBuffer];"),
    ("world", "qboolean skyDepthRangeActive = qfalse;"),
    ("effects_post", "if ( skyDepthRangeActive ) [encoder setViewport:viewport];"),
    ("split_output", "split.scene = command;"),
    ("submit", "const bool traceSubmit = lateAcquire && lateAcquire->measure;"),
    ("end", "uiVertexUpload.wired_publish( command );"),
)


def instrument_stack(src, edit):
    """Optional Apple Silicon sampler for hidden diagnostic runs only."""
    marker = "static uint64_t wired_cost["
    src = edit(src, marker, '#include "mac_hitch_stack.h"\n' + marker)
    marker = 'p->hiddenTrial = getenv("WIRED_TEST_HIDDEN") != nullptr;'
    src = edit(src, marker, marker + " if (p->hiddenTrial) wired_start_stack();")
    marker = "wired_impact_mark(8);"
    src = edit(src, marker, marker + " heartbeat.store(clock_gettime_nsec_np(CLOCK_UPTIME_RAW));")
    return edit(src, "wired_dump_cost();", "wired_end_stack(); wired_dump_cost();")


def instrument_impact(name, src, edit):
    if name == "cl_wired_fx.c":
        marker = "static wiredFxDispatchResult_t CL_WiredFx_Dispatch("
        src = edit(src, marker, marker.replace("Dispatch(", "DispatchBody("))
        marker = "void CL_WiredFx_ServiceScene( refdef_t *refdef ) {"
        return edit(src, marker, r"""
#include <time.h>
uint64_t wired_fx_cost[6];
static wiredFxDispatchResult_t CL_WiredFx_Dispatch(const wiredFxProfile_t *profile,
    const wiredFxAction_t *action, const wiredFxEvent_t *event, uint32_t index,
    uint32_t cycle, float scheduled, void *data) {
    const uint64_t begin = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
    wiredFxDispatchResult_t result = CL_WiredFx_DispatchBody(profile,action,event,index,cycle,scheduled,data);
    int k;
    switch (action->type) {
    case WIRED_FX_ACTION_LIGHT: k = 0; break;
    case WIRED_FX_ACTION_PARTICLE: k = 2; break;
    case WIRED_FX_ACTION_DECAL: case WIRED_FX_ACTION_DECAL2: k = 4; break;
    default: return result;
    }
    wired_fx_cost[k]++;
    wired_fx_cost[k+1] += clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - begin;
    return result;
}
""" + marker)
    if name == "cl_main.c":
        return "#define WIRED_IMPACT_PROBE 1\n" + src
    if name != "ral_metal_present.mm":
        return src
    for slot, (_, key) in enumerate(METAL_PHASES):
        src = edit(src, key, f"wired_impact_mark({slot}); {key}")
    marker = 'extern "C" uint64_t wired_current(void);'
    src = edit(src, marker, marker + r"""
#include <time.h>
static uint64_t wired_cost[32768][8];
static uint64_t wired_phase[32768][WIRED_PHASE_COUNT][2];
static void wired_impact_mark(unsigned slot) {
    const uint64_t frame = wired_current();
    if (!frame || frame >= 32768 || wired_phase[frame][slot][0]) return;
    wired_phase[frame][slot][0] = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
    wired_phase[frame][slot][1] = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID);
}
static uint64_t *wired_cost_row(void) {
    const uint64_t id = wired_current();
    return wired_cost[id < 32768 ? id : 0];
}
static void wired_dump_cost(void) {
    FILE *out = fopen("impact-phases.bin","wb");
    if (out) { fwrite(wired_phase,sizeof wired_phase,1,out); fclose(out); }
    out = fopen("impact-metal.bin","wb");
    if (out) { fwrite(wired_cost,sizeof wired_cost,1,out); fclose(out); }
}
""")
    src = edit(src, "wired_dump_display();", "wired_dump_cost(); wired_dump_display();")
    src = src.replace("WIRED_PHASE_COUNT", str(len(METAL_PHASES)))
    now = "clock_gettime_nsec_np(CLOCK_UPTIME_RAW)"
    markers = [
        ("if ( !present->particleComputeLibrary )", "integrate = NewSpecializedFunction( present->particleComputeLibrary"),
        ("integrate = NewSpecializedFunction( present->particleComputeLibrary", "[present->particleIntegratePipeline release];"),
        ("[present->particleIntegratePipeline release];", "if ( !present->particleProfiles ) present->particleProfiles"),
        ("if ( !present->particleProfiles ) present->particleProfiles", "present->particlePixelFormat = colorFormat;"),
        ("if ( !BuildEntityVertices( present,", "memset( &effectSnapshot, 0, sizeof( effectSnapshot ) );"),
        ("if ( frontend && genericEffects\n", "receipt.effectPrimitiveDroppedCount += genericEffectDroppedCount;"),
    ]
    for k, (start, end) in enumerate(markers):
        a = src.index(start, src.index("static qboolean EnsureParticlePipeline("))
        b = src.index(end, a)
        src = (src[:a] + f"uint64_t wired_begin{k} = {now};\n" + src[a:b]
               + f"wired_cost_row()[{k}] += {now} - wired_begin{k};\n" + src[b:])
    # The pipeline function has forward jumps to its error exit.
    for k in range(4):
        src = src.replace(f"uint64_t wired_begin{k} =", f"wired_begin{k} =")
    marker = "id<MTLFunction> integrate = nil, spawn = nil, alphaVertex = nil;"
    src = edit(src, marker, "uint64_t wired_begin0, wired_begin1, wired_begin2, wired_begin3;\n" + marker)
    marker = "if ( genericEffectParticleCount ) {"
    return edit(src, marker, "wired_cost_row()[6] = genericEffectParticleCount;\n"
                "wired_cost_row()[7] = effectSnapshot.decalCount;\n" + marker)


def first_impact(path):
    """Separate replay press from the first subsequent decal dispatch."""
    import struct

    def rows(file, width):
        return list(struct.iter_unpack(f"<{width}Q", (path / file).read_bytes()))

    start = int((path / "events.txt").read_text().split()[0])
    frames = rows("frames.bin", 16)
    client = rows("impact-client.bin", 6)
    metal = rows("impact-metal.bin", 8)
    if not frames or frames[-1][0] >= min(len(client), len(metal)):
        raise ValueError("Expected a short replay within the impact probe capacity")
    result = {}
    for a, b in zip(frames, frames[1:]):
        i = a[0]
        if a[1] < start:
            continue
        if "press" not in result:
            if not a[13] & 1:
                continue
            event = "press"
        elif not client[i][4]:
            continue
        else:
            event = "impact"
        result[event] = {
            "id": i, "time_ms": (a[1] - start) / 1e6,
            "frame_ms": (b[10] - a[10]) / 1e6,
            "dispatch_ns": dict(zip(("light", "particle", "decal"), client[i][1::2])),
            "encode_ns": dict(zip(("library", "functions", "pipelines", "pools",
                                   "entities", "particles"), metal[i][:6])),
        }
        if event == "impact":
            return result
    raise ValueError("Missing attack or subsequent decal in replay")


if __name__ == "__main__":
    import json
    import sys
    from pathlib import Path

    for directory in sys.argv[1:]:
        print(json.dumps({"path": directory, **first_impact(Path(directory))}))
