# SPDX-License-Identifier: GPL-3.0-or-later
# SPDX-FileCopyrightText: 2024-present Wired Engine contributors
"""Run from a macOS Ninja build after building the three release targets."""

import os
import shlex
import shutil
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent
OUT = Path(os.getenv("WIRED_TEST_OUT", "task280")).resolve()


def edit(source, before, after):
    if source.count(before) != 1:
        raise ValueError(before)
    return source.replace(before, after)


def instrument(name, src):
    if os.getenv("WIRED_TEST_IMPACT") == "1":
        from mac_impact_probe import instrument_impact
        src = instrument_impact(name, src if name == "cl_wired_fx.c" else instrument_base(name, src), edit)
        if name == "ral_metal_present.mm" and os.getenv("WIRED_TEST_HITCH_STACK") == "1":
            from mac_impact_probe import instrument_stack
            src = instrument_stack(src, edit)
        return src
    return instrument_base(name, src)


def instrument_base(name, src):
    serial = os.getenv("WIRED_TEST_METAL_SERIAL") == "1"
    bloom_abba = os.getenv("WIRED_TEST_BLOOM_ABBA") == "1"
    if bloom_abba and not serial:
        raise ValueError("Bloom comparison requires WIRED_TEST_METAL_SERIAL=1")
    if serial and os.getenv("WIRED_TEST_METAL_QUEUE") != "1":
        raise ValueError("Metal serialization requires WIRED_TEST_METAL_QUEUE=1")
    # Private A/B candidate. Report a pending drawable separately when
    # the reuse slot is free. Keep polling before sampling, reserving the
    # previous sample-to-submit duration for CPU work inside the budget.
    if os.getenv("WIRED_TEST_METAL_LATE_INPUT") == "1":
        if name == 'ral_metal_present.mm':
            src = edit(src, '''if ( present->paceDrawable && present->drawablePending &&
			dispatch_group_wait( present->drawableGroup, DISPATCH_TIME_NOW ) != 0 ) return 1;
	id<MTLCommandBuffer> prior = present->frameCommands[present->nextFrameCommand];''','''id<MTLCommandBuffer> prior = present->frameCommands[present->nextFrameCommand];
	if ( present->paceDrawable && present->drawablePending &&
			dispatch_group_wait( present->drawableGroup, DISPATCH_TIME_NOW ) != 0 ) {
		if ( present->keepDrawable && (prior ? prior.status == MTLCommandBufferStatusCompleted :
				present->frameCompleted[present->nextFrameCommand]) ) return WIRED_FRAME_NEWER_BUSY;
		return 1;
	}''')
        if name == 'cl_main.c':
            src = edit(src, 'if ( newerBusy ) backlog = 0;', '''if ( newerBusy && wired_motion_renderer == WIRED_MOTION_METAL &&
			(!interactive || cl_frameAdmission->integer != 1) ) backlog = 1;
	else if ( newerBusy ) backlog = 0;''')
            src = edit(src, 'if ( pollSlots ) usePrediction = 0;', '''if ( pollSlots && metal && newerBusy && !backlog ) {
		wired_slot_budget = wired_ral_slot_budget_us( periodUs, 1, 1 );
		if ( prev && prev->inputNs && prev->submitNs > prev->inputNs && prev->submitNs <= now &&
				now - prev->inputNs <= (uint64_t)periodUs * 2000 ) {
			const int cpuUs = (int)((prev->submitNs - prev->inputNs) / 1000);
			wired_slot_budget = MAX( periodUs / 2, wired_slot_budget - cpuUs );
		}
	}
	if ( pollSlots ) usePrediction = 0;''')
    if name == "nav_impl.cpp":
        # Force a real in-flight worker at map teardown even on fast machines.
        src = edit(src, "void *cached = Nav_Cache_Load( mapname, checksum );",
                   "void *cached = NULL;")
        marker = "cmWorld_t *previous = CM_BindWorld( owner );"
        src = edit(src, marker, marker + r"""
    if (!owner || owner != wired_cm_server_world()) abort();
    for (int i = 0; i < 10000 && !wired_bake_cancelled(); ++i) Sys_Sleep(1);
    if (!wired_bake_cancelled()) abort();""")
        src = edit(src, "CM_BindWorld( previous );",
                   "if (CM_BindWorld(previous) != owner) abort();")
        marker = 'Com_Log( SEV_DEBUG, LOG_CH(ch_nav), "nav: in-flight bake joined'
        return edit(src, marker, r"""Com_Log(SEV_INFO, LOG_CH(ch_nav), "probe nav cancelled and joined\n");
    """ + marker)
    if name == "sv_init.c" and os.getenv("WIRED_TEST_NAV_RETIRE") == "1":
        marker = "Level_Reset( &svs.memory );"
        return edit(src, marker, r"""Com_Log(SEV_INFO, LOG_CH(ch_server), "probe server reset\n");
        """ + marker)
    if name == "vm_wasm.c":
        marker = "len = FS_FOpenFileRead( path, &h, qfalse );"
        return edit(src, marker, """if (getenv("WIRED_TEST_TRAP") && !strcmp(path, "vm/gamecl.wasm"))
        path = "vm/view_trap.wasm";
    """ + marker)
    if name == "common.c" and os.getenv("WIRED_TEST_LIMITER") == "1":
        marker = "void Com_Frame( qboolean noDelay ) {"
        src = edit(src, marker, """#include <time.h>
uint64_t wired_wait_trace[7];
""" + marker)
        marker = "// Frame limiter strategy, controlled by com_busyWait:"
        src = edit(src, marker, """memset(wired_wait_trace, 0, sizeof(wired_wait_trace));
        wired_wait_trace[0] = Sys_NanoTime();
        wired_wait_trace[1] = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID);
        wired_wait_trace[2] = (com_frameTimeUsec + minUsec) * 1000;
        """ + marker)
        marker = "const int64_t late = wired_frame_clock_us() - start - wait;"
        src = edit(src, marker, marker + """
                    wired_wait_trace[3] += wait * 1000ULL;
                    if (late > 0) wired_wait_trace[4] += late * 1000ULL;""")
        marker = "// Wait before the last event pump, never after sampling the command."
        src = edit(src, marker, """wired_wait_trace[5] = Sys_NanoTime();
        """ + marker)
        marker = "const uint64_t releasedNs = wired_perf_tracing() ? Sys_NanoTime() : 0;"
        src = edit(src, marker, """wired_wait_trace[6] = Sys_NanoTime();
        wired_wait_trace[1] = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - wired_wait_trace[1];
        """ + marker)
        if os.getenv("WIRED_TEST_LEVEL_RETIREMENT") != "1" and os.getenv("WIRED_TEST_NO_LEVEL_CLEAR") != "1":
            return src
    if name == "common.c":
        # Observe the actual retirement boundary without changing allocator behavior.
        decl = "static void Com_Meminfo_f( void ) {"
        src = edit(src, decl, r"""size_t wired_probe_cm_bytes;
void wired_probe_level_retired( void ) {
    Com_Log( SEV_INFO, LOG_CH(ch_system), "probe level retired lowTemp=%d highTemp=%d\n",
        hunk_low.temp, hunk_high.temp );
}
""" + decl)
        marker = 'Com_Log( SEV_INFO, LOG_CH(ch_system), "%8i total hunk in use'
        return edit(src, marker, r"""Com_Log( SEV_INFO, LOG_CH(ch_system), "probe server CM bytes=%u\n", (unsigned)wired_probe_cm_bytes );
    """ + marker)
    if name == "sv_init.c":
        marker = "Level_Reset( &svs.memory );"
        return edit(src, marker, marker + """
        extern void wired_probe_level_retired( void );
        wired_probe_level_retired();""")
    if name == "cm_load.c":
        marker = "void *ptr = world->alloc( world->owner, size );"
        return edit(src, marker, marker + """
    if ( world == &cm_serverWorld ) {
        extern size_t wired_probe_cm_bytes;
        wired_probe_cm_bytes += PAD( size, 64 );
    }""")
    if name == "cl_cgame.c":
        marker = "case CG_CM_TRANSFORMEDBOXTRACE: {"
        before, after = src.split(marker)
        call = next(line for line in after.splitlines() if "CM_TransformedBoxTrace(" in line)
        return before + marker + edit(after, call, call + '\n#include "client_live_trace_probe.h"')
    if name == "cl_main.c":
        if os.getenv("WIRED_TEST_LIMITER") == "1":
            src = "#define WIRED_LIMITER_PROBE 1\n" + src
        # Use the shared RAL estimator in the private benchmark client only.
        # "shared" spends part of the pre-input slot wait instead of extending it.
        feedback = os.getenv("WIRED_TEST_METAL_FEEDBACK", "off")
        if feedback not in ("off", "additive", "shared"):
            raise ValueError("WIRED_TEST_METAL_FEEDBACK must be off, additive or shared")
        if feedback != "off":
            src = edit(src, "if ( pollSlots ) usePrediction = 0;",
                       "if ( pollSlots ) usePrediction = metal && cl_frameAdmission->integer == 1;")
        if feedback == "shared":
            src = edit(src, "const int paced = wired_ral_admit_interval(",
                       "int paced = wired_ral_admit_interval(")
            marker = "activeFrame->deferredUs = base - intervalUs;"
            src = edit(src, marker, """if ( pollSlots && usePrediction ) {
        activeFrame->admissionUs = MIN( activeFrame->admissionUs, MIN( wired_slot_budget, periodUs / 8 ) );
        wired_slot_budget -= activeFrame->admissionUs;
        paced = base + activeFrame->admissionUs;
    }
    """ + marker)
        if serial:
            src = edit(src, "wired_ral_triple_budget_us( periodUs, backlog, pollSlots, prev, now )",
                       "20000")
        if os.getenv("WIRED_TEST_VIEWS") == "1":
            marker = "static void wired_view_lifecycle_f( void ) {"
            src = edit(src, marker, '#include "client_instance_probe.h"\n' + marker)
            marker = 'Cmd_AddCommand ("app_eval", wired_app_script_f);'
            src = edit(src, marker, marker + '\n    Cmd_AddCommand("test_instance", wired_instance_probe);')
            timing = "CL_PROF(cgtime, CL_SetCGameTime( clientActiveApp ));"
            src = edit(src, timing, timing + """
    {
        static int64_t last;
        static int prior = -1, frames;
        const int pair = clientApps[1].viewClient && clientApps[1].state == CA_ACTIVE;
        const int64_t now = Sys_Microseconds();
        static int exercised;
        if (pair && !exercised && !clientApps[1].clc.demoplaying && wired_input_app() == &clientApps[1]) {
            clientActive_t *a = &clientApps[0].cl, *b = &clientApps[1].cl;
            if (b->cmds[b->cmdNumber & CMD_MASK].forwardmove > 0) {
                float priorX = a->mouseDx[a->mouseIndex], priorB = b->mouseDx[b->mouseIndex];
                int priorAxis = a->joystickAxis[0];
                CL_MouseEvent(3, 0);
                CL_JoystickEvent(0, 7, 0);
                if (!a->cmds[a->cmdNumber & CMD_MASK].forwardmove &&
                    a->mouseDx[a->mouseIndex] == priorX && b->mouseDx[b->mouseIndex] == priorB+3 &&
                    a->joystickAxis[0] == priorAxis && b->joystickAxis[0] == 7 && wired_sound_app() == &clientApps[1])
                    Com_Log(SEV_INFO, LOG_CH(ch_client), "VIEW routed controls and listener to peer\\n");
                CL_JoystickEvent(0, 0, 0);
                exercised = 1;
            }
        }
        int click = Cvar_VariableIntegerValue("test_pointer");
        if (pair && click) {
            Cvar_Set("test_pointer", "0");
            wired_window_pointer(-10000,-10000,-1);
            wired_window_pointer(60,10,-1);
            wired_window_pointer(0,0,1);
            wired_window_pointer(40,32,-1);
            wired_window_pointer(0,0,0);
            Com_Log(SEV_INFO, LOG_CH(ch_client), "VIEW click=%d slot=%d\\n", click, (int)(wired_input_app()-clientApps));
        }
        if (pair != prior || clientActiveApp->state != CA_ACTIVE) frames = 0;
        if (++frames > 10 && frames <= 70)
            Com_Log(SEV_INFO, LOG_CH(ch_client), "VIEW count=%d us=%lld\\n", 1+pair, (long long)(now-last));
        prior = pair;
        last = now;
    }
""")
            marker = "CL_RenderCGameViewport( app->cgvm, key, x, y, w, h );"
            src = edit(src, marker, """
    const char *fault = Cvar_VariableString("test_view_fault");
    if (!strcmp(fault, "-trap")) key = -281;
    if (!strcmp(fault, "-drop")) Com_Terminate(TERM_CLIENT_DROP, "View test drop");
    if (!strcmp(fault, "-leave")) Com_Terminate(TERM_CLIENT_LEAVE, "View test leave");
    """ + marker)
        if os.getenv("WIRED_TEST_COLLISION") == "1":
            marker = "static qboolean CL_WaitForMap_Ready( void ) {"
            src = edit(src, marker, '#include "client_collision_probe.h"\n' + marker)
            ready = src.split(marker, 1)[1].split("return qtrue;", 1)[0]
            src = edit(src, marker + ready + "return qtrue;",
                       marker + ready + "wired_probe_collision();\n\treturn qtrue;")
        src = edit(
            src,
            "activeFrame->commandNs = Sys_NanoTime();",
            "activeFrame->commandNs = Sys_NanoTime(); cpu_start = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID); cpu_cost = 0;",
        )
        src = edit(
            src,
            "f->submitNs = Sys_NanoTime();",
            "{ f->submitNs = Sys_NanoTime(); cpu_cost = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - cpu_start; }",
        )
        src = edit(
            src,
            "static wired_ral_frame_t *activeFrame;",
            '#include "mac_replay.h"\nstatic wired_ral_frame_t *activeFrame;',
        )
        # In a visible non-focusable window the production late pump stays
        # disabled. Read the normal SDL queue stamps at command sampling
        # without enabling foreground pacing or injecting another event.
        marker = "if ( activeFrame ) activeFrame->inputNs = Sys_NanoTime();"
        src = edit(src, marker, """if (!gw_active && activeFrame && getenv("WIRED_TEST_WINDOWED")) {
            const int index = clientActiveApp->cl.mouseIndex;
            uint64_t stamp = 0;
            if (clientActiveApp->cl.mouseDx[index] || clientActiveApp->cl.mouseDy[index])
                if (wired_take_motion_age_ns(&stamp) >= 0) activeFrame->motionStampNs = stamp;
            if (wired_take_primary_age_ns(&stamp) >= 0 && primaryPressed)
                activeFrame->primaryStampNs = stamp;
        }
        """ + marker)
        return edit(
            src,
            "if ( activeFrame ) activeFrame->endNs = Sys_NanoTime();",
            """if (activeFrame) {
            activeFrame->endNs = Sys_NanoTime();
            wired_trial(activeFrame, gw_active, !gw_minimized && !Key_GetCatcher());
        }""",
        )
    if name == "sdl_glimp.c":
        # Require NSApplicationActivationPolicyProhibited before window creation.
        src = edit(src, "if ( !sdlInitOk )", """if (sdlInitOk && (getenv("WIRED_TEST_HIDDEN") || getenv("WIRED_TEST_WINDOWED"))) {
            id app = GLimp_MacSend((id)objc_getClass("NSApplication"), "sharedApplication");
            if (!app) abort();
            ((BOOL (*)(id, SEL, long))objc_msgSend)(app, sel_registerName("setActivationPolicy:"), 2L);
            long policy = ((long (*)(id, SEL))objc_msgSend)(app, sel_registerName("activationPolicy"));
            if (policy != 2L) abort();
            fprintf(stderr, "TASK280 activation=prohibited\\n");
        }
        if ( !sdlInitOk )""")
        # Hidden probes never receive WINDOW_SHOWN to clear the initial minimize.
        src = edit(src, "gw_minimized = qtrue;", 'gw_minimized = getenv("WIRED_TEST_HIDDEN") ? qfalse : qtrue;')
        src = edit(
            src, "SDL_CreateWindow( cl_title, config->vidWidth, config->vidHeight, flags )",
            """SDL_CreateWindow( cl_title, config->vidWidth, config->vidHeight,
                flags | (getenv("WIRED_TEST_HIDDEN") ? SDL_WINDOW_HIDDEN | SDL_WINDOW_NOT_FOCUSABLE :
                         getenv("WIRED_TEST_WINDOWED") ? SDL_WINDOW_NOT_FOCUSABLE : 0) )""",
        )
        return src.replace("if ( info->requestVisible &&", 'if ( !getenv("WIRED_TEST_HIDDEN") && info->requestVisible &&')
    if name == "sdl_input.c":
        src = edit(src, "case SDL_EVENT_WINDOW_HIDDEN:", """case SDL_EVENT_WINDOW_HIDDEN:
                if (getenv("WIRED_TEST_HIDDEN")) break;
                /* fall through */""")
        src = edit(src, "if( mouseActive )", """if( mouseActive || wired_synthetic(e.motion.which) )""")
        src = edit(src, "== SDL_BUTTON_LEFT && mouseActive )",
                   "== SDL_BUTTON_LEFT && (mouseActive || wired_synthetic(e.button.which)) )")
        src = edit(
            src,
            "static Uint64 wired_motion_timestamp, wired_primary_timestamp;",
            """static Uint64 wired_motion_timestamp, wired_primary_timestamp;
        extern void wired_received(unsigned, Uint64);
        extern int wired_synthetic(unsigned);""",
        )
        src = edit(
            src,
            "wired_motion_timestamp = e.motion.timestamp;",
            "wired_received(e.motion.which,e.motion.timestamp); wired_motion_timestamp = e.motion.timestamp;",
        )
        return edit(
            src,
            "if ( e.type == SDL_EVENT_MOUSE_BUTTON_DOWN && e.button.button",
            "wired_received(e.button.which,e.button.timestamp); if ( e.type == SDL_EVENT_MOUSE_BUTTON_DOWN && e.button.button",
        )
    two_images = os.getenv("WIRED_TEST_METAL_TWO_IMAGES") == "1"
    if name == "ral_metal_module.mm":
        if os.getenv("WIRED_TEST_METAL_FULLSCREEN_PAIR") == "1":
            src = "#include <stdlib.h>\n" + edit(src, "swapInterval == 0 && !adaptive && wired_metal_windowed()",
                       'swapInterval == 0 && !adaptive && (wired_metal_windowed() || getenv("WIRED_TEST_FULLSCREEN"))')
        elif two_images:
            src = edit(src, "swapInterval == 0 && !adaptive && wired_metal_windowed()",
                       "!adaptive && wired_metal_windowed()")
        src = edit(
            src,
            "timing && ri.FrameStage ? wired_metal_trace_acquire",
            "ri.FrameStage ? wired_metal_trace_acquire",
        )
        return edit(
            src,
            "refimport_t ri;",
            """refimport_t ri;
        uint64_t wired_current(void) { return ri.FrameStage(0,WIRED_FRAME_CURRENT); }""",
        )
    if name == "ral_metal_taa.mm":
        return src
    if name == "ral_metal_bloom.mm":
        if os.getenv("WIRED_TEST_PASSES") == "native":
            return src
        return '#include "ral_metal_pass_probe.h"\n' + edit(
            src,
            "id<MTLRenderCommandEncoder> e = [command renderCommandEncoderWithDescriptor:pd];",
            """static thread_local unsigned sequence;
    if (++sequence % 17 == 0) wired_metal_sample_fragment(command,pd,"bloom",target.width);
    id<MTLRenderCommandEncoder> e = [command renderCommandEncoderWithDescriptor:pd];""",
        )
    if name == "ral_metal_present.mm":
        if os.getenv("WIRED_TEST_METAL_LINK") == "1":
            src = edit(src, '#import <QuartzCore/CAMetalLayer.h>',
                       '#import <QuartzCore/CAMetalLayer.h>\n#include "mac_metal_link.h"')
            src = edit(src, "id<CAMetalDrawable> readyDrawable;",
                       "id<CAMetalDrawable> readyDrawable; id probeLink;")
            src = edit(src, "const wired_metal_drawable_mode_t mode = wired_metal_drawable_mode();",
                       """if (@available(macOS 14.0, *)) {
            if (!p->receipt.displaySyncEnabled && !getenv("WIRED_TEST_HIDDEN"))
                p->probeLink = [[WiredProbeLink alloc] initWithSurface:p->layer];
        }
        const wired_metal_drawable_mode_t mode = wired_metal_drawable_mode();""")
            join = "[wired_metal_take_drawable( present ) release];"
            if src.count(join) != 2:
                raise ValueError("Unexpected Metal teardown")
            src = src.replace(join, join + """
        [present->probeLink shutdown];
        [present->probeLink release];
        present->probeLink = nil;""")
            for owner, layer in (("p", "layer"), ("present", "present->layer")):
                take = f"[[{layer} nextDrawable] retain]"
                src = edit(src, take, f"{owner}->probeLink ? [{owner}->probeLink take] : {take}")
        # Record FIFO results in the probe only. Leave pacing feedback disabled for FIFO.
        src = edit(src, "if ( lateAcquire && !layerReceipt->displaySyncEnabled ) {",
                   "if ( lateAcquire ) {")
        src = edit(src, "const uint32_t serial = ++present->displaySerial;",
                   "const bool synced = layerReceipt->displaySyncEnabled; const uint32_t serial = ++present->displaySerial;")
        if os.getenv("WIRED_TEST_PASSES") == "1":
            src = edit(
                src,
                "id<MTLRenderCommandEncoder> outputEncoder =",
                """static thread_local unsigned outputSequence;
            const bool separateUi = ++outputSequence % 34 == 0 && uiPrimitiveCount;
            if (outputSequence % 17 == 0)
                wired_metal_sample_fragment(command,outputPass,separateUi ? "tonemap" : "output",0);
            id<MTLRenderCommandEncoder> outputEncoder =""",
            )
            src = edit(
                src,
                "if ( uiPrimitiveCount )\n\t\t\t\tDrawUiPrimitiveRange( outputEncoder,",
                """if (separateUi) {
                [outputEncoder endEncoding];
                auto hud = [MTLRenderPassDescriptor renderPassDescriptor];
                hud.colorAttachments[0].texture = present->drawable.texture;
                hud.colorAttachments[0].loadAction = MTLLoadActionLoad;
                hud.colorAttachments[0].storeAction = MTLStoreActionStore;
                wired_metal_sample_fragment(command,hud,"hud",0);
                outputEncoder = [command renderCommandEncoderWithDescriptor:hud];
                if (!outputEncoder) abort();
            }
            if ( uiPrimitiveCount )
                DrawUiPrimitiveRange( outputEncoder,""",
            )
        src = edit(
            src,
            "void RalMetal_PresentDestroy( ralMetalPresent_t *present ) {",
            "void RalMetal_PresentDestroy( ralMetalPresent_t *present ) { wired_dump_display();",
        )
        src = (
            '#include "mac_display.h"\nextern "C" uint64_t wired_current(void);\n' + src
        )
        src = edit(
            src,
            "const uint32_t serial = ++present->displaySerial;",
            'const uint32_t serial = ++present->displaySerial; if(serial==200) fprintf(stderr,"TASK280 drawable=%lux%lu buffers=%lu sync=%d\\n",(unsigned long)present->drawable.texture.width,(unsigned long)present->drawable.texture.height,(unsigned long)present->layer.maximumDrawableCount,(int)present->layer.displaySyncEnabled);',
        )
        src = edit(
            src,
            "[present->drawable addPresentedHandler:",
            """const uint64_t frame = wired_current();
            [command addCompletedHandler:^(id<MTLCommandBuffer> done) {
                if (frame < 500000 && done.status == MTLCommandBufferStatusCompleted)
                    __atomic_store_n(&wired_gpu_end[frame], (uint64_t)(done.GPUEndTime*1e9), __ATOMIC_RELEASE);
            }];
            [present->drawable addPresentedHandler:""",
        )
        if os.getenv("WIRED_TEST_METAL_QUEUE") == "1":
            if serial:
                # Diagnostic only. Even with the extended poll, verify isolation
                # from GPU end times because the deadline can expire.
                marker = "if ( !prior ) return present->frameCompleted"
                src = edit(src, marker, """
                auto latest = present->frameCommands[present->nextFrameCommand ^ 1u];
                if (latest && latest.status < MTLCommandBufferStatusCompleted) return 1;
                """ + marker)
            if bloom_abba:
                marker = "const bool fuseBloom = "
                src = edit(src, marker, marker + "((wired_current() + 1u) & 2u) && ")
                marker = "if ( present->bloomSettings.enabled ) {"
                src = edit(src, marker, """
                if (present->bloomSettings.enabled && present->bloomToneMapPipeline &&
                    !present->exposureSettings.enabled && !present->smaaQuality)
                    fprintf(stderr, "BLOOM_ABBA %llu %d\\n",
                        (unsigned long long)wired_current(), int(fuseBloom));
                """ + marker)
            src = "#define WIRED_METAL_QUEUE_PROBE 1\n" + src
            for part, marker in enumerate((
                ("[command commit];\n\t\t\t\tif ( lateAcquire->measure )"
                 if "[command commit];\n\t\t\t\tif ( lateAcquire->measure )" in src
                 else "[command commit];\n\t\t\t\twired_publish_simulation();\n\t\t\t\tcommand = output;"),
                "[command commit];\n\t\tif ( traceSubmit ) lateAcquire->commitEnd",
            )):
                src = edit(src, marker, f"""
                const uint64_t commandFrame{part} = wired_current();
                const uint64_t commitNs{part} = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
                [command addCompletedHandler:^(id<MTLCommandBuffer> done) {{
                    if (done.status == MTLCommandBufferStatusCompleted)
                        wired_command_times(commandFrame{part}, {part}, commitNs{part},
                            (uint64_t)(done.GPUStartTime*1e9), (uint64_t)(done.GPUEndTime*1e9));
                }}];
                """ + marker)
        if os.getenv("WIRED_TEST_METAL_SINGLE") == "1":
            # With both hidden targets resident, there is no layer wait to
            # overlap. The normal unsplit path still encodes the lens pass.
            marker = "if ( lateAcquire ) {\n" + "\t" * 4 + "/* Allocate the tail"
            src = edit(src, marker, marker.replace("lateAcquire )", "lateAcquire && !present->hiddenTrial )"))
            src = edit(src, "const uint32_t serial = ++present->displaySerial;",
                       'const uint32_t serial = ++present->displaySerial; if (serial == 200 && present->hiddenTrial) fprintf(stderr,"TASK280 commands=single\\n");')
        # A hidden layer can still throttle nextDrawable to the display rate.
        # Retain its two real render targets for this fixed-size trial, without
        # submitting either to Core Animation or manufacturing display events.
        src = edit(src, "unsigned nextFrameCommand;", """
            unsigned nextFrameCommand;
            id<CAMetalDrawable> hiddenTargets[2];
            bool hiddenTrial;""")
        configure = "static void wired_metal_configure_drawable_queue( ralMetalPresent_t *p ) {"
        src = edit(src, configure, configure + '\n    p->hiddenTrial = getenv("WIRED_TEST_HIDDEN") != nullptr;')
        # Keep the early guard as the control. In the overlap trial the
        # same two-frame limit applies before either part can be committed.
        marker = "maxRgb = layerReceipt->extendedDynamicRange == qtrue ? 16.0f : 1.0f;"
        if os.getenv("WIRED_TEST_METAL_LATE_SLOT") == "1":
            src = edit(src, marker, """
    auto wired_hidden_slot_ready = [present]() -> bool {
        if ( !present->hiddenTrial ) return true;
        id<MTLCommandBuffer> oldest = present->frameCommands[present->nextFrameCommand];
        if ( !oldest ) return true;
        if ( oldest.status < MTLCommandBufferStatusCompleted )
            [oldest waitUntilCompleted];
        return oldest.status == MTLCommandBufferStatusCompleted;
    };
    """ + marker)
            for prefix in ("", "!split.scene && "):
                marker = "if ( " + prefix + "!encodeLens( command ) ) {"
                src = edit(src, marker, "if ( " + prefix +
                           "(!wired_hidden_slot_ready() || !encodeLens( command )) ) {")
        else:
            src = edit(src, marker, """
    if ( present->hiddenTrial ) {
        id<MTLCommandBuffer> oldest = present->frameCommands[present->nextFrameCommand];
        if ( oldest && oldest.status < MTLCommandBufferStatusCompleted )
            [oldest waitUntilCompleted];
        if ( oldest && oldest.status == MTLCommandBufferStatusError )
            return PresentFailure( "hidden-frame-completion" );
    }
    """ + marker)
        src = edit(src, "if ( !p->drawableGroup || p->drawablePending",
                   'if ( p->hiddenTrial || !p->drawableGroup || p->drawablePending')
        src = edit(src, "if ( present->drawablePending ) {\n\t\tdrawable =", """
    if ( present->hiddenTrial ) {
        const unsigned slot = acquireGeneration & 1u;
        id<CAMetalDrawable> &target = present->hiddenTargets[slot];
        if ( !target ) {
            @autoreleasepool { target = [[present->layer nextDrawable] retain]; }
            if ( target && !slot ) fprintf(stderr, "TASK280 output=unpresented\\n");
        }
        drawable = [target retain];
    } else if ( present->drawablePending ) {
        drawable =""")
        src = edit(src, "[present->drawable release];\n", """[present->drawable release];
    for ( auto target : present->hiddenTargets ) [target release];
""")
        src = edit(src, "[present->drawable addPresentedHandler:",
                   "if ( !present->hiddenTrial ) [present->drawable addPresentedHandler:")
        src = edit(src, "[command presentDrawable:present->drawable];",
                   "if ( !present->hiddenTrial ) [command presentDrawable:present->drawable];")
        return edit(
            src,
            "if ( drawable.presentedTime > 0 )",
            """wired_shown(frame,serial,requestNs,(uint64_t)(drawable.presentedTime*1e9));
                    if ( !synced && drawable.presentedTime > 0 )""",
        )
    if name == "vk.c":
        src = edit(
            src,
            "if ( !vk.cmd->split_active && vk.cmd->present_fence_pending ) {",
            r"""static unsigned wired_submit_count;
        if (++wired_submit_count == 200)
            fprintf(stderr,"TASK280 images=%u requested=%d split=%d\n",
                vk.swapchain_image_count, r_vkSplitPresent->integer, vk.cmd->split_active);
        if ( !vk.cmd->split_active && vk.cmd->present_fence_pending ) {""",
        )
        src = edit(
            src,
            "static void vk_gpu_ts_frame_begin( void )\n{",
            """static uint64_t wired_query_frame[NUM_COMMAND_BUFFERS];
extern uint64_t wired_gpu_span[500000];
extern uint64_t wired_gpu_end[500000];
static void vk_gpu_ts_frame_begin( void )
{""",
        )
        marker = "uint32_t previous = 0;\n\t\t\tsampleLanes = 0;"
        src = edit(src, marker, marker + """
            uint64_t origin = wired_query_frame[slot];
            uint32_t last = vk_gpu_ts_inflight[slot].count - 1;
            if (origin && origin < 500000 && results[last] > results[0]) {
                __atomic_store_n(&wired_gpu_end[origin], (uint64_t)(results[last] * (double)vk.timestampPeriodNs), __ATOMIC_RELEASE);
                wired_gpu_span[origin] = (uint64_t)((results[last]-results[0]) * (double)vk.timestampPeriodNs);
            }
            wired_query_frame[slot] = 0;""")
        if os.getenv("WIRED_TEST_VULKAN_ONLY") == "1":
            marker = "static uint64_t wired_query_frame[NUM_COMMAND_BUFFERS];"
            src = edit(src, marker, marker + '\n#include "vulkan_slot_probe.h"')
            marker = "submitResult = Ral_Submit( vk_ral_get_backend(), RAL_QUEUE_GRAPHICS, &ralSubmit );"
            src = edit(src, marker, """
        uint64_t submitting = ri.FrameStage(0, WIRED_FRAME_CURRENT);
        if (submitting < ARRAY_LEN(wired_trace))
            wired_trace[submitting].submit = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
        """ + marker)
            marker = "if ( traceStages ) ri.FrameStage( 0, WIRED_FRAME_SLOT_BEGIN );"
            src = edit(src, marker, marker + """
            uint64_t waitStart = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);""")
            marker = "if ( traceStages ) ri.FrameStage( 0, WIRED_FRAME_SLOT_READY );"
            src = edit(src, marker, marker + r"""
                uint64_t owner = wired_query_frame[vk.cmd_index];
                if (owner < ARRAY_LEN(wired_trace)) {
                    wired_trace[owner].ready = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
                    wired_trace[owner].reuse = ri.FrameStage(0, WIRED_FRAME_CURRENT);
                    wired_trace[owner].begin = waitStart;
                }""")
            marker = "uint32_t last = vk_gpu_ts_inflight[slot].count - 1;"
            src = edit(src, marker, marker + r"""
                if (origin < ARRAY_LEN(wired_trace)) {
                    wired_trace[origin].first = results[0];
                    wired_trace[origin].last = results[last];
                    wired_trace[origin].scale = vk.timestampPeriodNs;
                }""")
        src = edit(
            src,
            "if ( ri.FrameStage ) ri.FrameStage( 0, WIRED_FRAME_SUBMITTED );",
            "if (ri.FrameStage) wired_query_frame[vk.cmd_index] = ri.FrameStage(0, WIRED_FRAME_SUBMITTED);",
        )
        return edit(
            src,
            "if ( ri.FrameStage ) ri.FrameStage( 0, WIRED_FRAME_PRESENT_REQUESTED );",
            """extern uint64_t wired_images[64];
        if (vk.cmd->swapchain_image_index >= 64) abort();
        wired_images[vk.cmd->swapchain_image_index] = ri.FrameStage(0, WIRED_FRAME_PRESENT_REQUESTED);""",
        )
    if name == "ral_vulkan_swapchain.c":
        src = edit(
            src,
            "void Ral_DestroySwapchain( ralSwapchain_t *sc ) {",
            "void Ral_DestroySwapchain( ralSwapchain_t *sc ) { wired_dump_display();",
        )
        if os.getenv("WIRED_TEST_VULKAN_ONLY") == "1":
            src = edit(src, "wired_dump_display();",
                       "extern void wired_dump_slots(void); wired_dump_slots(); wired_dump_display();")
        src = (
            '#include "mac_display.h"\nuint64_t wired_images[64];\nstatic uint64_t ids[32];\n'
            + src
        )
        src = edit(
            src,
            "wired_vk_record_display( info->swapchains[0], &request );",
            """wired_vk_record_display( info->swapchains[0], &request );
        if(request.presentID==200) fprintf(stderr,"TASK280 buffers=%u mode=%d\\n",info->swapchains[0]->imageCount,info->swapchains[0]->vkPresentMode);
        ids[request.presentID % 32] = wired_images[info->imageIndices[0]];""",
        )
        return edit(
            src,
            "wired_ral_publish_display( &sc->displaySample,",
            """wired_shown(ids[slot],id,sc->requests[slot].ns,history[i].actualPresentTime);
            wired_ral_publish_display( &sc->displaySample,""",
        )
    raise ValueError(name)


def build():
    # Native counters keep tone mapping and UI in their normal encoder.
    pass_flag = {
        "1": "-DWIRED_METAL_PASS_PROBE=1",
        "native": "-DWIRED_GPU_PASS_PROBE=1",
    }.get(os.getenv("WIRED_TEST_PASSES"))
    OUT.mkdir(parents=True, exist_ok=True)
    for target, files in [
        ("wired.arm64", ["cl_main.c", "sdl_input.c", "sdl_glimp.c"]),
        ("wired_metal_arm64.dylib", ["ral_metal_module.mm", "ral_metal_present.mm"]),
        ("wired_vulkan_arm64.dylib", ["vk.c", "ral_vulkan_swapchain.c"]),
    ]:
        if os.getenv("WIRED_TEST_VULKAN_ONLY") == "1" and target != "wired_vulkan_arm64.dylib":
            continue
        if os.getenv("WIRED_TEST_CLIENT_ONLY") == "1" and target != "wired.arm64":
            continue
        if target == "wired_metal_arm64.dylib" and pass_flag:
            files += ["ral_metal_taa.mm", "ral_metal_bloom.mm"]
        lines = subprocess.check_output(
            ["ninja", "-t", "commands", target], text=True
        ).splitlines()
        link = shlex.split(
            next(c for c in lines if " -o " + target + " " in c).split(" && ")[1]
        )
        includes = []
        if target == "wired.arm64":
            if os.getenv("WIRED_TEST_NAV_RETIRE") == "1":
                files.extend(["nav_impl.cpp", "sv_init.c"])
            if os.getenv("WIRED_TEST_VIEWS") == "1":
                files.append("vm_wasm.c")
            if os.getenv("WIRED_TEST_COLLISION") == "1":
                files.append("cl_cgame.c")
            if (os.getenv("WIRED_TEST_LEVEL_RETIREMENT") == "1" or
                    os.getenv("WIRED_TEST_NO_LEVEL_CLEAR") == "1"):
                files.extend(["common.c", "cm_load.c", "sv_init.c"])
            if os.getenv("WIRED_TEST_IMPACT") == "1":
                files.append("cl_wired_fx.c")
            if os.getenv("WIRED_TEST_LIMITER") == "1" and "common.c" not in files:
                files.append("common.c")
            sdl = shlex.split(next(c for c in lines if c.endswith("/sdl_input.c")))
            includes = [arg for arg in sdl if arg.startswith("-I")]
        for name in files:
            args = shlex.split(next(c for c in lines if c.endswith("/" + name)))
            src = Path(args[-1])
            obj = str(OUT / (name + ".o"))
            (OUT / name).write_text(instrument(name, src.read_text()))
            subprocess.run(
                args[: args.index("-MD")]
                + includes
                + ([pass_flag] if pass_flag and name.endswith(".mm") else [])
                + [
                    "-iquote",
                    str(src.parent),
                    "-iquote",
                    str(ROOT),
                    "-c",
                    str(OUT / name),
                    "-o",
                    obj,
                ],
                check=True,
            )
            if name == "cl_main.c" and os.getenv("WIRED_TEST_COLLISION") == "1":
                movement = str(OUT / "client_pmove_probe.o")
                subprocess.run(args[:args.index("-MD")] + includes +
                               ["-I", str(ROOT.parent / "src/engine"), "-c", str(ROOT / "client_pmove_probe.c"), "-o", movement],
                               check=True)
                link.insert(1, movement)
            old = args[args.index("-o") + 1]
            if old in link:
                link[link.index(old)] = obj
            elif name == "ral_vulkan_swapchain.c":
                archive = "libral_vulkan.a"
                private = OUT / archive
                shutil.copyfile(archive, private)
                subprocess.run(["ar", "r", private, obj], check=True)
                link = [
                    arg.replace(str(Path(archive).resolve()), str(private))
                    if arg != archive
                    else str(private)
                    for arg in link
                ]
            else:
                link.insert(1, obj)
        link[link.index("-o") + 1] = str(OUT / ("wired-probe.arm64" if target == "wired.arm64" else target))
        subprocess.run(link, check=True)


if __name__ == "__main__":
    build()
