// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// cl_main.c  -- client main loop

#include "client.h"
#include "../qcommon/wired/core/scripting/user_vm.h"
#if defined(__APPLE__)
#include <time.h>
#include <mach/mach.h>
#include <malloc/malloc.h>
#endif
#include "cl_motion_pacing.h"
#include "../../../code/render/ral/core/ral_hitch.h"
#include "cl_console_close_policy.h"
#include "cl_demo_frame.h"
#include "cl_info_challenge.h"
#include "cl_ping_queue.h"
#include "cl_display_catalog.h"
#include "cl_wired_fx.h"
#include "wired/ui/cl_wired_ui.h"
#include "wired/ui/cl_wired_ui_hud_state.h"
#include "wired/ui/cl_wired_viewport.h"
#include "wired/ui/cl_wired_compositor.h"
#include "wired/ui/cl_wired_attract.h"
#include "wired/store/cl_wired_store.h"
#include "wired/hud/cl_wired_crosshair.h"
#include "wired/scene/cl_wired_scene_lua.h"
#include "wired/l10n/cl_wired_l10n.h"
#include "../qcommon/util/crypto.h"
#include "../qcommon/maps/meta.h"
#include "../qcommon/wired/net/wn_public.h"
#include <errno.h>
#include <limits.h>
LOG_DECLARE_CHANNEL( ch_client, "client" );
LOG_DECLARE_CHANNEL( ch_renderer, "renderer" );

cvar_t	*cl_noprint;
cvar_t	*cl_debugMove;
cvar_t	*cl_motd;

#ifdef USE_RENDERER_DLOPEN
static cvar_t *cl_renderer;
static int    s_cl_renderer_mod = -1;
#endif

cvar_t	*cl_timeout;
cvar_t	*cl_autoNudge;
cvar_t	*cl_timeNudge;
cvar_t	*cl_showTimeDelta;

cvar_t	*cl_shownet;
cvar_t	*cl_autoRecordDemo;
cvar_t	*cl_drawRecording;

cvar_t	*cl_aviFrameRate;
cvar_t	*cl_aviMotionJpeg;
cvar_t	*cl_forceavidemo;
cvar_t	*cl_aviPipeFormat;

cvar_t	*cl_activeAction;

/* Renderer modules may keep glConfig.vidWidth/vidHeight in their private 3D
 * render domain (for example r_renderWidth/r_renderHeight).  The client-side
 * glconfig is consumed by WiredUI, the console, HUD and cgame screen-space
 * projection, so it must instead expose the published native-output UI domain.
 * Keep the last receipt generation here so live DPI/output changes are applied
 * once at the client frame boundary as well as during vid_restart. */
static uint64_t s_clientPresentationGeneration;

cvar_t	*cl_motdString;

cvar_t	*cl_allowDownload;
cvar_t	*cl_conXOffset;
cvar_t	*cl_conYOffset;
cvar_t	*cl_conColor;
cvar_t	*cl_inGameVideo;

cvar_t	*cl_serverStatusResendTime;

cvar_t	*cl_lanForcePackets;

cvar_t	*cl_guidServerUniq;

cvar_t	*cl_dlURL;

/* cl_matchAlerts
 *   Bit 1 = trigger alert even when the window is merely unfocused
 *           (without the bit, alerts fire only while minimized)
 *   Bit 2 = flash the taskbar / dock / window manager
 *   Bit 4 = beep (platform attention sound)
 *   Bit 8 = temporarily override s_autoMute while the alert is active
 * Default is 7 (flash + beep + focus-sensitive, no unmute override).
 */
cvar_t	*cl_matchAlerts;

// common cvars for GLimp modules
cvar_t	*vid_xpos;			// X coordinate of window position
cvar_t	*vid_ypos;			// Y coordinate of window position
cvar_t	*r_noborder;

cvar_t *r_allowSoftwareGL;	// don't abort out if the pixelformat claims software
cvar_t *r_swapInterval;
cvar_t *r_glDriver;
cvar_t *r_displayRefresh;
cvar_t *r_fullscreen;
cvar_t *r_mode;
cvar_t *r_modeFullscreen;
cvar_t *r_customwidth;
cvar_t *r_customheight;
cvar_t *r_customPixelAspect;

cvar_t *r_colorbits;
// these also shared with renderers:
cvar_t *cl_stencilbits;
cvar_t *cl_depthbits;
cvar_t *cl_drawBuffer;

// Per-app-instance client-state container (server-client decoupling).
// The game adapter always has a disconnected cursor, even before publication.
clientApp_t			clientApps[MAX_LOCAL_CGAME_VMS];
clientApp_t			*clientActiveApp = clientApps;
static uint64_t		cl_connectionGenerationIssuer;

static uint64_t CL_NextConnectionGeneration( void ) {
	cl_connectionGenerationIssuer++;
	if ( cl_connectionGenerationIssuer == 0 ) cl_connectionGenerationIssuer++;
	return cl_connectionGenerationIssuer;
}

// The app currently being serviced this frame — the "faulting-app cursor". A
// recoverable error (TERM_CLIENT_DROP/LEAVE/KICK) inside an app's per-frame
// service must disconnect + longjmp THAT app, not the input-focused one. Default
// is the primary app (re-armed at the CL_Frame call boundary in common.c each
// frame); the secondary view loop points it at the iterated app per service,
// then restores it. The cursor follows game publication.
clientApp_t			*cl_frameApp = clientApps;

// Is the faulting-app cursor's per-frame recovery point (cl_frameApp->appAbortFrame)
// currently armed? The per-app jmp_buf is only valid between the Q_setjmp at the
// CL_Frame call boundary (common.c) and the end of that protected section; outside
// that window (e.g. during the startup cbuf '+map <bad>' / '+demo <corrupt>' that
// runs in Com_Frame BEFORE the per-app setjmp, or during Com_EventLoop / init) it
// is a zero-initialized buffer and longjmp'ing through it is undefined behaviour.
// Com_Terminate consults this so a recoverable drop raised outside the armed window
// falls back to the process-global abortframe (always armed during a frame / init)
// instead of crashing. The engine sets/clears it around
// the per-app setjmp section in common.c and in the non-focused per-app service loop.
static qboolean cl_frameAbortArmed = qfalse;

// Accessors so qcommon (Com_Terminate in log.c) can target the faulting app's
// disconnect + per-frame recovery point without seeing the clientApp_t layout.
clientApp_t *CL_FrameApp( void ) {
	return cl_frameApp;
}
// A mixed viewport can fault inside the outer client frame. Keep its
// recovery point separate so returning from the callback never leaves
// the outer frame pointing into a dead stack.
static jmp_buf *wired_view_abort;

qboolean wired_local_recovery( void ) {
	return wired_view_abort || (cl_frameAbortArmed && cl_frameApp != clientActiveApp);
}

jmp_buf *CL_FrameAppAbort( void ) {
	if ( wired_view_abort ) return wired_view_abort;
	return &cl_frameApp->appAbortFrame;
}
qboolean CL_FrameAbortArmed( void ) {
	return cl_frameAbortArmed;
}
void CL_SetFrameAbortArmed( qboolean armed ) {
	cl_frameAbortArmed = armed;
}

// Input focus is independent of the integrated host and transport owner.
static int inputSlot;
static cvar_t *soundSource;

clientApp_t *wired_sound_app( void ) {
	if ( soundSource && soundSource->string[0] >= '0' &&
			soundSource->string[0] <= '9' && !soundSource->string[1] ) {
		int slot = soundSource->string[0] - '0';
		if ( slot < MAX_LOCAL_CGAME_VMS && ( &clientApps[slot] == clientActiveApp ||
				( clientApps[slot].viewClient && clientApps[slot].lifecycle == WIRED_APP_RUNNING && clientApps[slot].state == CA_ACTIVE ) ) )
			return &clientApps[slot];
	}
	return wired_input_app();
}

static void wired_sync_listener( void ) {
	static clientApp_t *listener;
	clientApp_t *selected = wired_sound_app();
	if ( listener && listener != selected ) S_StopAllSounds();
	listener = selected;
}

clientApp_t *wired_input_app( void ) {
	clientApp_t *app = &clientApps[inputSlot];
	return app->viewClient && app->lifecycle == WIRED_APP_RUNNING && app->state == CA_ACTIVE ? app : clientActiveApp;
}

void wired_focus( int slot ) {
	if ( slot == inputSlot ) return;
	if ( slot < 0 || slot >= MAX_LOCAL_CGAME_VMS ) return;
	if ( &clientApps[slot] != clientActiveApp && ( clientApps[slot].lifecycle != WIRED_APP_RUNNING || !clientApps[slot].viewClient || clientApps[slot].state != CA_ACTIVE ) ) return;
	Key_ClearStates();
	wired_reset_game_input( &clientApps[inputSlot] );
	Key_SetCatcher( Key_GetCatcher() & ~KEYCATCH_CGAME );
	inputSlot = slot;
	wired_sync_listener();
	Com_Log( SEV_INFO, LOG_CH(ch_client), "Input focus slot=%d\n", slot );
}

static void wired_focus_f( void ) {
#if FEAT_WIRED_UI
	if ( wired_window_modal() ) return;
#endif
	if ( Cmd_Argc() == 2 && strlen( Cmd_Argv(1) ) == 1 ) wired_focus( Cmd_Argv(1)[0] - '0' );
}

static void wired_close_views( qboolean includeDemos );
static qboolean wired_ensure_game( void );

// Active-app accessor — pull-model source for the WUI activation predicates.
// A disconnected adapter cursor remains valid while no game is running.
clientApp_t *CL_ActiveApp( void ) {
	return clientActiveApp;
}

// The active app's cgame slot index (its clientApps[] index == its cgameInstance,
// per the slot↔app mapping in cl_cgame.c). Stable regardless of whether the cgame
// VM is currently loaded, so the engine's level-transition teardown can scope its
// VM clear to this app without reaching into clientApp_t internals.
int CL_ActiveCgameInstance( void ) {
	return (int)( clientActiveApp - clientApps );
}
clientStatic_t		cls;
clLoadProgress_t	cl_loadProgress;
// The cgame VM handle is no longer a bare global — it lives in the per-app
// container (clientApps[N].cgvm), reached via clientActiveApp->cgvm /
// CL_ActiveApp()->cgvm. Deglobalized (zero-init by the clientApps
// array's static storage).

static fsMountScopeId_t cl_nextContentScopeId = 0xC1000000u;


// Structure containing functions exported from refresh DLL
refexport_t	re;
#ifdef USE_RENDERER_DLOPEN
static void	*rendererLib;
// Physical path the renderer DLL was dlopen'd from, captured engine-side at load
// (the DLL can't know its own path — NOT routed via the r_buildId cvar). Read by
// the sysinfo "loaded-from" diagnostic via CL_RendererLoadPath(). Cleared on
// CL_ShutdownRef. Always a loose DLL in the install binary dir (never a pak).
static char	s_rendererLoadPath[ MAX_OSPATH ];
// Pointer to the renderer DLL's own static refexport_t (the one returned by
// GetRefAPI). Kept across the BeginRegistration call so the recoverable
// init-failure flag (initFailed) the renderer sets DURING BeginRegistration
// can be polled by re-reading the DLL-side struct. The engine-side `re` is
// a COPY made at CL_InitRef time; without this pointer we'd never observe
// the DLL's late mutation.
static refexport_t *s_re_dll;
// Ordered renderer fallback list — cl_renderer is advanced through this on
// recoverable init failure. Ordering matches CMakeLists.txt's RENDERER_DEFAULT
// comment: vulkan first (current default), opengl2 next, opengl as ultimate
// fallback. Adding a new renderer means appending here.
static const char *s_renderer_fallback_list[] = { "vulkan", "opengl2", "opengl" };
#endif

static ping_t cl_pinglist[MAX_PINGREQUESTS];

#define CL_INFO_CHALLENGE_BYTES 16
#define CL_INFO_CHALLENGE_CHARS ( CL_INFO_CHALLENGE_BYTES * 2 )
#define CL_LOCAL_DISCOVERY_TIMEOUT_MS 3000u
#define CL_MASTER_DISCOVERY_TIMEOUT_MS 3000u

typedef struct {
	char challenge[CL_INFO_CHALLENGE_CHARS + 1];
	unsigned int generation;
	unsigned int start;
	unsigned int timeout;
	qboolean active;
} localDiscovery_t;

typedef struct {
	netadr_t address;
	qboolean extended;
} masterDiscoverySource_t;

typedef struct {
	masterDiscoverySource_t sources[MAX_MASTER_SERVERS];
	unsigned int generation;
	unsigned int start;
	unsigned int timeout;
	int sourceCount;
	qboolean active;
} masterDiscovery_t;

static localDiscovery_t cl_localDiscovery;
static masterDiscovery_t cl_masterDiscovery;
static unsigned int cl_infoChallengeGeneration;
static unsigned int cl_masterDiscoveryGeneration;

static void hash_reset( void );

static void CL_BumpGlobalServerGeneration( void ) {
	cls.globalServerGeneration++;
	if ( cls.globalServerGeneration == 0 ) cls.globalServerGeneration++;
}

static void CL_ClearServerQueryTransactions( void ) {
	/* Discovery and directed-ping authority must not cross a client
	 * shutdown/re-init boundary.  Keep the process-wide generation counter so
	 * the next request still receives a distinct identity. */
	memset( &cl_localDiscovery, 0, sizeof( cl_localDiscovery ) );
	memset( &cl_masterDiscovery, 0, sizeof( cl_masterDiscovery ) );
	memset( cl_pinglist, 0, sizeof( cl_pinglist ) );
	hash_reset();
}

typedef struct serverStatus_s
{
	char string[BIG_INFO_STRING];
	char challenge[24];
	netadr_t address;
	int time, startTime;
	qboolean pending;
	qboolean print;
	qboolean retrieved;
} serverStatus_t;

static serverStatus_t cl_serverStatusList[MAX_SERVERSTATUSREQUESTS];
static unsigned cl_serverStatusChallengeSerial;

static void CL_CheckForResend( void );
static void CL_ShowIP_f( void );
static void CL_ServerStatus_f( void );
static void CL_ServerStatusResponse( const netadr_t *from, msg_t *msg );
static void CL_ServerInfoPacket( const netadr_t *from, msg_t *msg );

static void CL_LocalServers_f( void );
static void CL_GlobalServers_f( void );
static void CL_Ping_f( void );

static void CL_InitRef( void );
static cvar_t *cl_frameAdmission;
#ifdef _WIN32
#define WIRED_FRAME_ADMISSION_DEFAULT "1"
#else
#define WIRED_FRAME_ADMISSION_DEFAULT "0"
#endif
#ifdef __APPLE__
#define WIRED_QUEUE_ADMISSION_DEFAULT "1"
#else
#define WIRED_QUEUE_ADMISSION_DEFAULT WIRED_FRAME_ADMISSION_DEFAULT
#endif
static wired_ral_frame_timeline_t frameTimeline;
static wired_ral_frame_t *activeFrame;
#if defined(_WIN32) || defined(__APPLE__)
static cvar_t *cl_motionPacing;
static cvar_t *cl_inputWake, *cl_inputWakeSpread;
static int inputWakeUs, primaryWakeUs, inputCarryUs, inputPeriodUs;
static qboolean inputWoke, inputRecheckSlot;
static uint64_t lastMotionFrame;
static enum {
	WIRED_MOTION_DEFAULT,
	WIRED_MOTION_METAL,
	WIRED_MOTION_VULKAN,
	WIRED_MOTION_OPENGL
} wired_motion_renderer;
static wired_motion_clock_t motionClock;
static uint64_t motionEventNs;
static int motionAgeUs;
#ifdef _WIN32
typedef struct {
	uint64_t frame;
	int64_t sample, next, ageNs, clickNs;
} wired_input_row_t;
/* No formatting, file IO or allocation during a timed trial. One entry
 * per moving/clicking frame, enough for 10 minutes at 250 Hz. */
static wired_input_row_t wired_mouse_trace, wired_input_rows[152000];
static unsigned wired_input_count, wired_input_lost;

#endif
#ifdef __APPLE__
static int wired_slot_budget, wired_rate_period;
static uint32_t wired_pending_delay, wired_pending_cadence;
#endif

void wired_client_reset_pacing( void ) {
	memset( &motionClock, 0, sizeof motionClock );
	inputWakeUs = primaryWakeUs = inputCarryUs = 0;
	lastMotionFrame = motionEventNs = 0;
	inputWoke = inputRecheckSlot = qfalse;
	frameTimeline.deadline.periodUs = 0;
#ifdef __APPLE__
	wired_rate_period = wired_slot_budget = 0;
	wired_pending_delay = wired_pending_cadence = 0;
#endif
}

int wired_client_input_wake( int remainingUs ) {
	if ( !primaryWakeUs || remainingUs > primaryWakeUs || !gw_active || gw_minimized ||
			!clientActiveApp || !activeFrame || Key_GetCatcher() ) return 0;
	const int index = clientActiveApp->cl.mouseIndex;
	if ( !wired_primary_pending() && ( !inputWakeUs || remainingUs > inputWakeUs ||
			activeFrame->id - lastMotionFrame < 3 ||
			(!clientActiveApp->cl.mouseDx[index] && !clientActiveApp->cl.mouseDy[index]) ) ) return 0;
	/* A slot that was busy at limiter entry may have retired by the
	 * time input arrives. Check once, never wait or poll in a loop. */
	if ( inputRecheckSlot ) {
		uint32_t delay = 0, cadence = 0;
		inputRecheckSlot = qfalse;
		const int busy = cls.rendererStarted && re.FrameBacklog ? re.FrameBacklog( &delay, &cadence ) : -1;
#ifdef __APPLE__
		if ( delay ) {
			wired_pending_delay = delay;
			wired_pending_cadence = cadence;
		}
#endif
		if ( busy != 0 ) {
			inputWakeUs = primaryWakeUs = 0;
			return 0;
		}
	}
	if ( remainingUs > 0 ) inputWoke = qtrue;
	return 1;
}

int wired_client_motion_grace( void ) {
	if ( wired_client_input_wake( 0 ) ) return 0;
	if ( !motionClock.grace || !gw_active || gw_minimized || !clientActiveApp ||
			clientActiveApp->state != CA_ACTIVE || Key_GetCatcher() ) return 0;
	const int index = clientActiveApp->cl.mouseIndex;
	return clientActiveApp->cl.mouseDx[index] || clientActiveApp->cl.mouseDy[index] ? 0 : motionClock.grace;
}
#endif

static uint64_t wired_client_frame_stage( uint64_t id, wiredFrameStage_t stage ) {
	wired_ral_frame_t *f = id ? wired_ral_find_frame( &frameTimeline, id ) : activeFrame;
	if ( stage == WIRED_FRAME_KEEP ) return !f || !f->commandNs || !f->replaceable;
	if ( !f ) return 0;
	if ( stage == WIRED_FRAME_SLOT_BEGIN ) f->slotBeginNs = Sys_NanoTime();
	if ( stage == WIRED_FRAME_SLOT_READY ) f->slotReadyNs = Sys_NanoTime();
	if ( stage == WIRED_FRAME_SLOT_END ) f->slotEndNs = Sys_NanoTime();
	if ( stage == WIRED_FRAME_ACQUIRE_BEGIN ) f->acquireBeginNs = Sys_NanoTime();
	if ( stage == WIRED_FRAME_ACQUIRE_END ) f->acquireEndNs = Sys_NanoTime();
	if ( stage == WIRED_FRAME_SUBMITTED ) f->submitNs = Sys_NanoTime();
	if ( stage == WIRED_FRAME_PRESENT_REQUESTED ) f->presentNs = Sys_NanoTime();
	return f->id;
}

#if defined(__APPLE__)

int wired_client_rate_period( void ) {
	return wired_rate_period;
}

int wired_client_slot_budget( void ) {
	return wired_slot_budget;
}

qboolean wired_client_slot_busy( void ) {
	uint32_t delay = 0, cadence = 0;
	if ( gw_minimized || !cls.rendererStarted || !re.FrameBacklog ||
			!clientActiveApp || clientActiveApp->state != CA_ACTIVE || Key_GetCatcher() ) return qfalse;
	const int busy = re.FrameBacklog( &delay, &cadence );
	// Preserve feedback consumed by a poll until the next timeline update.
	if ( delay ) {
		wired_pending_delay = delay;
		wired_pending_cadence = cadence;
	}
	return busy > 0 ? qtrue : qfalse;
}
#endif

int wired_client_frame_start( int intervalUs, int periodUs ) {
	int backlog = -1;
	uint32_t displayDelayUs = 0, cadenceUs = 0;
	const uint64_t now = Sys_NanoTime();
	const int playing = cl_frameAdmission && cl_frameAdmission->integer && !gw_minimized &&
		clientActiveApp && clientActiveApp->state == CA_ACTIVE &&
		!clientActiveApp->clc.demoplaying && !Key_GetCatcher();
	const int interactive = playing && gw_active;
	// A visible game can own the presentation queue without owning input.
	// Do not enable input wakeups or the late SDL pump on focus loss.
#if defined(__APPLE__) && defined(USE_RENDERER_DLOPEN)
	const int pollSlots = playing && periodUs >= 1000 && periodUs <= 16000 &&
		s_cl_renderer_mod == cl_renderer->modificationCount &&
		( wired_motion_renderer == WIRED_MOTION_METAL || wired_motion_renderer == WIRED_MOTION_VULKAN );
#else
	const int pollSlots = 0;
#endif
	if ( cls.rendererStarted && re.FrameBacklog && (gw_active || pollSlots) && !gw_minimized )
		backlog = re.FrameBacklog( &displayDelayUs, &cadenceUs );
#if defined(__APPLE__)
	const int newerBusy = backlog == WIRED_FRAME_NEWER_BUSY;
	const int tripleBusy = backlog == WIRED_FRAME_TRIPLE_BUSY;
	if ( tripleBusy ) backlog = 1;
	if ( newerBusy ) backlog = 0;
	if ( !displayDelayUs && backlog >= 0 ) {
		displayDelayUs = wired_pending_delay;
		cadenceUs = wired_pending_cadence;
	}
	wired_pending_delay = wired_pending_cadence = 0;
#endif
	const wired_ral_frame_t *prev = wired_ral_find_frame( &frameTimeline, frameTimeline.serial );
	activeFrame = wired_ral_open_frame( &frameTimeline, now, backlog );
	activeFrame->displayDelayUs = displayDelayUs;
#if defined(_WIN32) || defined(__APPLE__)
	/* Repay an earlier release before the GPU admission decision. A busy
	 * slot prevents new borrowing but must not concentrate all outstanding
	 * time in one frame. Admission can still extend the resulting delay. */
	const int spread = cl_inputWakeSpread && cl_inputWakeSpread->integer;
	const int wakeEnabled = interactive && cl_inputWake && cl_inputWake->integer &&
		periodUs >= 2000 && periodUs <= 10000;
	if ( !wakeEnabled || inputPeriodUs != periodUs ) {
		inputCarryUs = 0;
	} else if ( inputWoke || inputCarryUs ) {
		const int locked = backlog == 0 && motionClock.locked &&
			cl_motionPacing && cl_motionPacing->integer;
		const int due = locked && !motionEventNs ? motionClock.due : 0;
		const int intervals = locked && ( spread || wired_motion_renderer == WIRED_MOTION_VULKAN )
			? (motionEventNs ? motionClock.spacing : due) - 1 : 0;
		intervalUs = wired_motion_repay( periodUs, intervalUs, &inputCarryUs, due, intervals, spread );
	}
	inputWoke = qfalse;
	inputPeriodUs = periodUs;
#endif
	int base = wired_ral_plan_interval( &frameTimeline.deadline, prev, activeFrame, intervalUs, periodUs );
	int usePrediction = interactive;
#if defined(__APPLE__)
	// The newest Vulkan command does not own the slot we are about to
	// reuse. Preserve catch-up credit while it runs. The normal fence
	// wait at slot reuse remains authoritative.
	// Metal can start encoding offscreen work while nextDrawable runs.
	// Bound recovery to a quarter period even after a long handoff.
	const int metal = wired_motion_renderer == WIRED_MOTION_METAL;
	const int lowLatency = pollSlots && metal && cl_frameAdmission->integer == 2;
	if ( pollSlots && !lowLatency && ( metal || backlog == 0 ) )
		base = MAX( intervalUs, periodUs - periodUs / 4 );
#ifdef WIRED_METAL_RECOVERY_PROBE
	wired_slot_budget = wired_ral_recovery_budget_us( periodUs, backlog, pollSlots, &frameTimeline.deadline );
#else
	// An older busy Vulkan slot already suppresses catch-up in the limiter.
	// Let the CPU prepare that frame while the GPU completes the old one.
	wired_slot_budget = wired_ral_window_budget_us( periodUs, metal ? backlog : newerBusy,
		pollSlots, metal, intervalUs, lowLatency );
#endif
	wired_rate_period = pollSlots && cl_frameAdmission->integer == 3 ? periodUs : 0;
	if ( wired_rate_period ) {
		// With three images the GPU can be two frames behind. Poll the
		// reuse slot before sampling input, while the event pump is live.
		// Two images still benefit from overlapping acquisition and encoding.
		base = intervalUs;
		if ( metal && backlog > 0 )
			wired_slot_budget = tripleBusy
				? wired_ral_triple_budget_us( periodUs, backlog, pollSlots, prev, now )
				: periodUs / 4;
		activeFrame->replaceable = 1;
	}
	if ( pollSlots ) usePrediction = 0;
#endif
	const int paced = wired_ral_admit_interval( &frameTimeline.deadline, activeFrame, base,
		cadenceUs, usePrediction );
	activeFrame->deferredUs = base - intervalUs;
#if defined(_WIN32) || defined(__APPLE__)
	const int unadjusted =
#ifdef USE_RENDERER_DLOPEN
		wired_motion_renderer &&
#endif
		interactive && paced == intervalUs;
	const int eligible = unadjusted && backlog == 0;
	/* Never shorten a delay added by GPU admission, even if the slot
	 * becomes available afterwards. Unknown backlog stays ineligible. */
	inputRecheckSlot = wakeEnabled && unadjusted && backlog > 0;
	const int wake = wakeEnabled && (eligible || inputRecheckSlot);
	/* Keep the sample just behind the established device phase. Sampling
	 * before it on intervening frames can leave a button queued throughout
	 * rendering, even when the following motion report is on time. */
	motionClock.sampleOffsetUs = 0;
	if ( wake && eligible ) {
		if ( spread || wired_motion_renderer == WIRED_MOTION_VULKAN )
			motionClock.sampleOffsetUs = 3 * periodUs / 32;
		else
			motionClock.sampleOffsetUs = wired_motion_renderer == WIRED_MOTION_OPENGL ? periodUs / 8 : periodUs / 16;
	}
	motionClock.pendingUs = inputCarryUs;
	const int adjusted = wired_motion_interval( &motionClock, periodUs, paced,
		eligible && cl_motionPacing && cl_motionPacing->integer, motionEventNs, motionAgeUs );
	/* Do not shorten an admission delay when the GPU is backed up. */
	inputWakeUs = primaryWakeUs = 0;
	if ( wake ) {
		const int vulkan = wired_motion_renderer == WIRED_MOTION_VULKAN;
		const int fastPress = !vulkan || wired_vulkan_press_fast( periodUs,
			frameTimeline.deadline.leadUs, eligible );
		primaryWakeUs = wired_input_wake_budget( periodUs, adjusted, inputCarryUs, fastPress );
		/* A Vulkan motion after a pause still observes the half-period floor. */
		inputWakeUs = !vulkan && wired_motion_resume( activeFrame->id, lastMotionFrame, periodUs )
			? primaryWakeUs : wired_input_wake_budget( periodUs, adjusted, inputCarryUs, 0 );
	}
	motionEventNs = 0;
	return adjusted;
#else
	return paced;
#endif
}

void wired_client_sample_input( qboolean primaryPressed ) {
#ifdef _WIN32
	const qboolean trace = wired_perf_tracing();
	if ( wired_mouse_trace.frame && trace && activeFrame && activeFrame->id == wired_mouse_trace.frame + 1 ) {
		int64_t hz;
		wired_trace_qpc( &wired_mouse_trace.next, &hz );
		if ( wired_input_count < ARRAY_LEN( wired_input_rows ) )
			wired_input_rows[wired_input_count++] = wired_mouse_trace;
		else ++wired_input_lost;
	}
	wired_mouse_trace.frame = 0;
#else
	(void)primaryPressed;
#endif
	if ( gw_active && !gw_minimized && clientActiveApp->state == CA_ACTIVE &&
			!clientActiveApp->clc.demoplaying && !Key_GetCatcher() ) {
#if defined(_WIN32) || defined(__APPLE__)
		/* The late pump may enqueue a button for the next command. Do not
		 * consume that timestamp until the normal event loop runs. */
		const qboolean hadClick = wired_primary_pending();
#endif
		wired_sample_late_motion();
#if defined(_WIN32) || defined(__APPLE__)
		const int64_t click = hadClick ? wired_take_primary_age_ns() : -1;
		const int index = clientActiveApp->cl.mouseIndex;
		const qboolean moving = clientActiveApp->cl.mouseDx[index] || clientActiveApp->cl.mouseDy[index];
		int64_t age = -1;
		if ( activeFrame && moving ) {
			lastMotionFrame = activeFrame->id;
			age = wired_take_motion_age_ns( &motionEventNs );
			motionAgeUs = age >= 0 && age < 100000000 ? (int)(age / 1000) : -1;
		}
#ifdef _WIN32
		if ( trace && activeFrame && (moving || (primaryPressed && click >= 0)) ) {
			int64_t hz;
			wired_mouse_trace.ageNs = age;
			wired_mouse_trace.clickNs = primaryPressed ? click : -1;
			wired_trace_qpc( &wired_mouse_trace.sample, &hz );
			wired_mouse_trace.frame = activeFrame->id;
		}
#else
		(void)click;
#endif
#endif
	}
	if ( activeFrame ) activeFrame->inputNs = Sys_NanoTime();
}

void wired_client_command_ready( void ) {
	if ( !activeFrame ) return;
	activeFrame->commandNs = Sys_NanoTime();
#ifdef __APPLE__
	if ( activeFrame->replaceable ) {
		// Snapshot the decision here. Renderers never follow the active
		// app cursor, inspect a command ring or compare server timestamps.
		clientApp_t *app = wired_input_app();
		if ( !app || app != clientActiveApp || app->cl.cmdNumber < 2 || Key_GetCatcher() ) {
			activeFrame->replaceable = 0;
		} else {
			const int n = app->cl.cmdNumber;
			const usercmd_t *a = &app->cl.cmds[n & CMD_MASK];
			const usercmd_t *b = &app->cl.cmds[(n - 1) & CMD_MASK];
			activeFrame->replaceable = a->buttons == b->buttons && a->weapon == b->weapon &&
				a->forwardmove == b->forwardmove && a->rightmove == b->rightmove &&
				a->upmove == b->upmove && !memcmp( a->angles, b->angles, sizeof(a->angles) ) &&
				a->aimMode == b->aimMode && ( !a->aimMode ||
					!memcmp( a->aimAngles, b->aimAngles, sizeof(a->aimAngles) ) );
		}
	}
	if ( wired_perf_tracing() )
		activeFrame->commandCpuNs = clock_gettime_nsec_np( CLOCK_THREAD_CPUTIME_ID );
#endif
}

void wired_client_render_start( void ) {
	if ( !activeFrame || activeFrame->renderNs ) return;
	activeFrame->renderNs = Sys_NanoTime();
#ifdef __APPLE__
	if ( activeFrame->commandCpuNs ) {
		const uint64_t cpu = clock_gettime_nsec_np( CLOCK_THREAD_CPUTIME_ID );
		if ( cpu >= activeFrame->commandCpuNs )
			activeFrame->preRenderCpuNs = cpu - activeFrame->commandCpuNs;
		else
			activeFrame->commandCpuNs = 0;
	}
#endif
}

void wired_client_render_end( void ) {
	if ( activeFrame ) activeFrame->endNs = Sys_NanoTime();
#ifdef _WIN32
	if ( !activeFrame || !activeFrame->commandNs || !activeFrame->presentNs )
		wired_mouse_trace.frame = 0;
#endif
	activeFrame = NULL;
}

static wired_hitch_trace_t wired_hitches;
static uint64_t wired_trace_previous;

void wired_client_trace_frame( uint64_t index, uint64_t released, uint64_t server,
		uint64_t events, uint64_t client, uint64_t end ) {
	if ( index ) {
		const wired_ral_frame_t *f = wired_ral_find_frame( &frameTimeline, frameTimeline.serial );
		wired_hitch_row_t row = { {0}, index, wired_trace_previous, released, server, events, client, end };
		if ( f && f->limiterNs >= wired_trace_previous ) row.frame = *f;
		wired_hitch_record( &wired_hitches, &row );
	}
	wired_trace_previous = end;
}

static void wired_trace_print_row( const wired_hitch_row_t *r ) {
	const wired_ral_frame_t *f = &r->frame;
#define OFFSET_US(t) ((t) >= r->previous && (t) <= r->end ? (long long)(((t) - r->previous) / 1000) : -1LL)
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"hitch v1: interval=%llu frame=%llu backlog=%d limiter=%lld release=%lld server=%lld events=%lld client=%lld input=%lld command=%lld render=%lld slot_begin=%lld slot_end=%lld acquire_begin=%lld acquire_end=%lld submit=%lld present=%lld return=%lld end=%lld send_end=%lld game_time_end=%lld screen=%lld pre_render_cpu=%lld\n",
		(unsigned long long)r->index, (unsigned long long)f->id, f->id ? f->backlog : -1,
		OFFSET_US(f->limiterNs), OFFSET_US(r->released), OFFSET_US(r->server), OFFSET_US(r->events),
		OFFSET_US(r->client), OFFSET_US(f->inputNs), OFFSET_US(f->commandNs), OFFSET_US(f->renderNs),
		OFFSET_US(f->slotBeginNs), OFFSET_US(f->slotEndNs), OFFSET_US(f->acquireBeginNs),
		OFFSET_US(f->acquireEndNs), OFFSET_US(f->submitNs), OFFSET_US(f->presentNs),
		OFFSET_US(f->endNs), OFFSET_US(r->end), OFFSET_US(f->sendEndNs),
		OFFSET_US(f->gameTimeEndNs), OFFSET_US(f->screenNs),
		f->commandCpuNs ? (long long)(f->preRenderCpuNs / 1000) : -1LL );
#undef OFFSET_US
}

void wired_client_trace_flush( void ) {
	wired_hitch_trace_t *t = &wired_hitches;
	Com_Log( SEV_INFO, LOG_CH(ch_client), "hitch counts v1: ge8=%u ge16=%u ge32=%u overflow=%u\n",
		t->thresholds[0], t->thresholds[1], t->thresholds[2], t->lost );
#define WIRED_REPORT_COST(field) Com_Log( SEV_INFO, LOG_CH(ch_client), \
	"stage cost v1: stage=" #field " n=%llu total_ns=%llu max_ns=%llu\n", \
	(unsigned long long)t->field.count, (unsigned long long)t->field.total, (unsigned long long)t->field.maximum )
	WIRED_REPORT_COST(limit);
	WIRED_REPORT_COST(server);
	WIRED_REPORT_COST(events);
	WIRED_REPORT_COST(command);
	WIRED_REPORT_COST(preRender);
	WIRED_REPORT_COST(preRenderCpu);
	WIRED_REPORT_COST(preRenderOffCpu);
	WIRED_REPORT_COST(render);
	WIRED_REPORT_COST(slot);
	WIRED_REPORT_COST(acquire);
	WIRED_REPORT_COST(present);
	WIRED_REPORT_COST(tailWork);
	WIRED_REPORT_COST(display);
#undef WIRED_REPORT_COST
	for ( unsigned i = 0; i < t->count; ++i ) wired_trace_print_row( &t->rows[i] );
	if ( t->lost && t->peak.index > t->rows[t->count-1].index ) wired_trace_print_row( &t->peak );
	memset( t, 0, sizeof(*t) );
#ifdef _WIN32
	for ( unsigned i = 0; i < wired_input_count; ++i ) {
		const wired_input_row_t *r = &wired_input_rows[i];
		if ( r->ageNs >= 0 )
			Com_Log( SEV_INFO, LOG_CH(ch_client),
				"mouse sample v2: frame=%llu qpc=%lld next=%lld motion_age_ns=%lld\n",
				(unsigned long long)r->frame, (long long)r->sample, (long long)r->next, (long long)r->ageNs );
		if ( r->clickNs >= 0 )
			Com_Log( SEV_INFO, LOG_CH(ch_client),
				"primary sample v1: frame=%llu qpc=%lld next=%lld click_age_ns=%lld\n",
				(unsigned long long)r->frame, (long long)r->sample, (long long)r->next, (long long)r->clickNs );
	}
	if ( wired_input_lost ) Com_Log( SEV_WARN, LOG_CH(ch_client), "input trace overflow=%u\n", wired_input_lost );
	wired_input_count = wired_input_lost = 0;
#endif
}

static void wired_frame_timeline_f( void ) {
	uint64_t first = frameTimeline.serial >= WIRED_FRAME_HISTORY
		? frameTimeline.serial - WIRED_FRAME_HISTORY + 1 : 1;
	for ( uint64_t i = first; i <= frameTimeline.serial; ++i ) {
		const wired_ral_frame_t *f = &frameTimeline.frames[i % WIRED_FRAME_HISTORY];
		if ( !f->endNs ) continue;
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"frame=%llu limiter_ns=%llu input_ns=%llu cmd_ns=%llu render_ns=%llu submit_ns=%llu present_request_ns=%llu end_ns=%llu backlog=%d deferred_us=%d admission_us=%d predicted_request_ns=%llu display_delay_us=%u predicted_display_ns=%llu slot_ns=%llu acquire_ns=%llu slot_wait_ns=%llu\n",
			(unsigned long long)f->id, (unsigned long long)f->limiterNs,
			(unsigned long long)f->inputNs, (unsigned long long)f->commandNs,
			(unsigned long long)f->renderNs, (unsigned long long)f->submitNs, (unsigned long long)f->presentNs,
			(unsigned long long)f->endNs, f->backlog, f->deferredUs, f->admissionUs,
			(unsigned long long)f->predictedRequestNs, f->displayDelayUs,
			(unsigned long long)f->predictedDisplayNs,
			(unsigned long long)(f->slotEndNs > f->slotBeginNs ? f->slotEndNs - f->slotBeginNs : 0),
			(unsigned long long)(f->acquireEndNs > f->acquireBeginNs ? f->acquireEndNs - f->acquireBeginNs : 0),
			(unsigned long long)(f->slotReadyNs > f->slotBeginNs ? f->slotReadyNs - f->slotBeginNs : 0) );
	}
}

static void CL_ShutdownRef( refShutdownCode_t code );

/* Registrations are shared by all resident worlds. Grow on demand instead
 * of reserving another full hunk, especially on WebAssembly. Each chunk
 * owns its list node so shutdown needs no external allocation. */
typedef struct registrationChunk_s {
	arena_t *arena;
	struct registrationChunk_s *previous;
} registrationChunk_t;
static registrationChunk_t *registrationHead;

static void *wired_registration_alloc( size_t size ) {
	const size_t chunkSize = 8u * 1024u * 1024u;
	arena_t *arena = registrationHead ? registrationHead->arena : NULL;
	if ( size > INT_MAX ) {
		Com_Terminate( TERM_CLIENT_DROP, "Renderer registration too large" );
	}
	if ( !size ) size = 1;
	if ( !arena || Arena_Size( arena ) - Arena_Used( arena ) < size + 63 ) {
		size_t needed = sizeof( registrationChunk_t ) + size + 128;
		arena = Arena_Create( "RendererRegistration", needed > chunkSize ? needed : chunkSize );
		registrationChunk_t *chunk = Arena_Alloc( arena, sizeof( *chunk ), _Alignof( registrationChunk_t ) );
		chunk->arena = arena;
		chunk->previous = registrationHead;
		registrationHead = chunk;
	}
	return memset( Arena_Alloc( arena, size, 64 ), 0, size );
}

static void wired_release_registrations( void ) {
	wired_fx_release_recipes();
	while ( registrationHead ) {
		arena_t *arena = registrationHead->arena;
		registrationHead = registrationHead->previous;
		Arena_Destroy( arena );
	}
}
static void CL_InitGLimp_Cvars( void );
static void CL_GpuMemReport( void );
static void CL_RconLogin_f( void );
static void CL_Rcon_f( void );

static void CL_NextDemo( void );
void CL_DownloadsComplete_Tick( void );

static cvar_t *cl_wiredRconPassword;

qboolean CL_DemoPlaying( void ) {
	return clientActiveApp->clc.demoplaying;
}


/*
=======================================================================

CLIENT RELIABLE COMMAND COMMUNICATION

=======================================================================
*/

/*
======================
CL_AddReliableCommand

The given command will be transmitted to the server, and is guaranteed to
not have future usercmd_t executed before it is executed
======================
*/
void CL_AddReliableCommand( clientApp_t *app, const char *cmd, qboolean isDisconnectCmd ) {
	int unacknowledged = app->clc.reliableSequence - app->clc.reliableAcknowledge;

	if ( app->clc.serverAddress.type == NA_BAD )
		return;

	// if we would be losing an old command that hasn't been acknowledged,
	// we must drop the connection
	// also leave one slot open for the disconnect command in this case.

	if ((isDisconnectCmd && unacknowledged > MAX_RELIABLE_COMMANDS) ||
		(!isDisconnectCmd && unacknowledged >= MAX_RELIABLE_COMMANDS))
	{
		if( com_errorEntered )
			return;
		Com_Terminate( TERM_CLIENT_DROP, "Client command overflow" );
	}

	app->clc.reliableSequence++;
	int index = app->clc.reliableSequence & ( MAX_RELIABLE_COMMANDS - 1 );
	Q_strncpyz( app->commands->reliableCommands[ index ], cmd, sizeof( app->commands->reliableCommands[ index ] ) );
}


/*
=======================================================================

CLIENT SIDE DEMO RECORDING

=======================================================================
*/

/*
====================
CL_WriteDemoMessage

Dumps the current net message, prefixed by the length
====================
*/
static void CL_WriteDemoMessage( msg_t *msg, int headerBytes ) {
	// write the packet sequence
	int len = clientActiveApp->clc.serverMessageSequence;
	int swlen = LittleLong( len );
	FS_Write( &swlen, 4, clientActiveApp->clc.recordfile );

	// skip the packet sequencing information
	len = msg->cursize - headerBytes;
	swlen = LittleLong(len);
	FS_Write( &swlen, 4, clientActiveApp->clc.recordfile );
	FS_Write( msg->data + headerBytes, len, clientActiveApp->clc.recordfile );
}

static void CL_WriteGamestate( qboolean initial );
static void CL_WriteSnapshot( void );

/*
====================
CL_RecordCommittedSnapshot

The WiredNet receive paths do not expose one legacy packet blob to copy into a
demo.  Once CL_ParseSnapshot has validated and committed a snapshot, re-encode
that authoritative state through the canonical demo writer.  Invalid deltas
and pre-commit packet-entity state never reach the recording.
====================
*/
void CL_RecordCommittedSnapshot( clientApp_t *app ) {
	if ( app != clientActiveApp || !app->clc.demorecording
	  || app->clc.demoplaying
	  || app->clc.recordfile == FS_INVALID_HANDLE ) {
		return;
	}
	app->clc.demowaiting = qfalse;
	CL_WriteSnapshot();
}


/*
====================
CL_StopRecording_f

stop recording a demo
====================
*/
void CL_StopRecord_f( void ) {

	if ( clientActiveApp->clc.recordfile != FS_INVALID_HANDLE ) {
		char tempName[MAX_OSPATH];
		char finalName[MAX_OSPATH];
		int protocol = PROTOCOL_VERSION;

		// finish up
		int len = -1;
		FS_Write( &len, 4, clientActiveApp->clc.recordfile );
		FS_Write( &len, 4, clientActiveApp->clc.recordfile );
		FS_FCloseFile( clientActiveApp->clc.recordfile );
		clientActiveApp->clc.recordfile = FS_INVALID_HANDLE;

		if ( com_protocol->integer != PROTOCOL_VERSION ) {
			protocol = com_protocol->integer;
		}

		Com_sprintf( tempName, sizeof( tempName ), "%s.tmp", clientActiveApp->clc.recordName );

		Com_sprintf( finalName, sizeof( finalName ), "%s.%s%d", clientActiveApp->clc.recordName, DEMOEXT, protocol );

		if ( clientActiveApp->clc.explicitRecordName ) {
			/* Demo file is written via FS_FOpenFileWrite (homepath/fs_gamedir/...);
			 * FS_HomeRemove rebuilds the same path. */
			FS_HomeRemove( finalName );
		} else {
			// add sequence suffix to avoid overwrite
			int sequence = 0;
			while ( FS_FileExists( finalName ) && ++sequence < 1000 ) {
				Com_sprintf( finalName, sizeof( finalName ), "%s-%02d.%s%d",
					clientActiveApp->clc.recordName, sequence, DEMOEXT, protocol );
			}
		}

		FS_Rename( tempName, finalName );
	}

	if ( !clientActiveApp->clc.demorecording ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Not recording a demo.\n" );
	} else {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Stopped demo recording.\n" );
	}

	clientActiveApp->clc.demorecording = qfalse;
	clientActiveApp->clc.spDemoRecording = qfalse;
}


/*
====================
CL_WriteServerCommands
====================
*/
static void CL_WriteServerCommands( msg_t *msg ) {
	if ( clientActiveApp->clc.serverCommandSequence - clientActiveApp->clc.demoCommandSequence > 0 ) {

		// do not write more than MAX_RELIABLE_COMMANDS
		if ( clientActiveApp->clc.serverCommandSequence - clientActiveApp->clc.demoCommandSequence > MAX_RELIABLE_COMMANDS ) {
			clientActiveApp->clc.demoCommandSequence = clientActiveApp->clc.serverCommandSequence - MAX_RELIABLE_COMMANDS;
		}

		for ( int i = clientActiveApp->clc.demoCommandSequence + 1 ; i <= clientActiveApp->clc.serverCommandSequence; i++ ) {
			MSG_WriteByte( msg, svc_serverCommand );
			MSG_WriteLong( msg, i );
			MSG_WriteString( msg, clientActiveApp->commands->serverCommands[ i & (MAX_RELIABLE_COMMANDS-1) ] );
		}
	}

	clientActiveApp->clc.demoCommandSequence = clientActiveApp->clc.serverCommandSequence;
}


/*
====================
CL_WriteGamestate
====================
*/
static void CL_WriteGamestate( qboolean initial )
{
	byte		bufData[ MAX_MSGLEN_BUF ];
	msg_t		msg;

	// write out the gamestate message
	MSG_Init( &msg, bufData, MAX_MSGLEN );
	MSG_Bitstream( &msg );

	// NOTE, MRE: all server->client messages now acknowledge
	MSG_WriteLong( &msg, clientActiveApp->clc.reliableSequence );

	if ( initial ) {
		clientActiveApp->clc.demoMessageSequence = 1;
		clientActiveApp->clc.demoCommandSequence = clientActiveApp->clc.serverCommandSequence;
	} else {
		CL_WriteServerCommands( &msg );
	}

	clientActiveApp->clc.demoDeltaNum = 0; // reset delta for next snapshot

	MSG_WriteByte( &msg, svc_gamestate );
	MSG_WriteLong( &msg, clientActiveApp->clc.serverCommandSequence );

	// configstrings
	for ( int i = 0 ; i < MAX_CONFIGSTRINGS ; i++ ) {
		if ( !clientActiveApp->cl.gameState.stringOffsets[i] ) {
			continue;
		}
		char *s = clientActiveApp->cl.gameState.stringData + clientActiveApp->cl.gameState.stringOffsets[i];
		MSG_WriteByte( &msg, svc_configstring );
		MSG_WriteShort( &msg, i );
		MSG_WriteBigString( &msg, s );
	}

	// baselines
	entityState_t nullstate;
	memset( &nullstate, 0, sizeof( nullstate ) );
	for ( int i = 0; i < MAX_GENTITIES ; i++ ) {
		if ( !clientActiveApp->cl.baselineUsed[ i ] )
			continue;
		entityState_t *ent = &clientActiveApp->cl.entityBaselines[ i ];
		MSG_WriteByte( &msg, svc_baseline );
		MSG_WriteDeltaEntity( &msg, &nullstate, ent, qtrue );
	}

	// finalize message
	MSG_WriteByte( &msg, svc_EOF );

	// finished writing the gamestate stuff

	// write the client num
	MSG_WriteLong( &msg, clientActiveApp->clc.clientNum );

	// write the checksum feed
	MSG_WriteLong( &msg, clientActiveApp->clc.checksumFeed );

	// finished writing the client packet
	MSG_WriteByte( &msg, svc_EOF );

	// write it to the demo file
	int len;
	if ( clientActiveApp->clc.demoplaying )
		len = LittleLong( clientActiveApp->clc.demoMessageSequence - 1 );
	else
		len = LittleLong( clientActiveApp->clc.serverMessageSequence - 1 );

	FS_Write( &len, 4, clientActiveApp->clc.recordfile );

	len = LittleLong( msg.cursize );
	FS_Write( &len, 4, clientActiveApp->clc.recordfile );
	FS_Write( msg.data, msg.cursize, clientActiveApp->clc.recordfile );
}


/*
=============
CL_EmitPacketEntities
=============
*/
static void CL_EmitPacketEntities( clSnapshot_t *from, clSnapshot_t *to, msg_t *msg, entityState_t *oldents ) {
	// generate the delta update
	int from_num_entities;
	if ( !from ) {
		from_num_entities = 0;
	} else {
		from_num_entities = from->numEntities;
	}

	entityState_t *newent = NULL;
	entityState_t *oldent = NULL;
	int newindex = 0;
	int oldindex = 0;
	while ( newindex < to->numEntities || oldindex < from_num_entities ) {
		int newnum;
		if ( newindex >= to->numEntities ) {
			newnum = MAX_GENTITIES+1;
		} else {
			newent = &clientActiveApp->cl.parseEntities[(to->parseEntitiesNum + newindex) % MAX_PARSE_ENTITIES];
			newnum = newent->number;
		}

		int oldnum;
		if ( oldindex >= from_num_entities ) {
			oldnum = MAX_GENTITIES+1;
		} else {
			//oldent = &cl.parseEntities[(from->parseEntitiesNum + oldindex) % MAX_PARSE_ENTITIES];
			oldent = &oldents[ oldindex ];
			oldnum = oldent->number;
		}

		if ( newnum == oldnum ) {
			// delta update from old position
			// because the force parm is qfalse, this will not result
			// in any bytes being emitted if the entity has not changed at all
			MSG_WriteDeltaEntity (msg, oldent, newent, qfalse );
			oldindex++;
			newindex++;
			continue;
		}

		if ( newnum < oldnum ) {
			// this is a new entity, send it from the baseline
			// NOLINTNEXTLINE(clang-analyzer-security.ArrayBound) — newnum < MAX_GENTITIES is enforced upstream by snapshot encoder
			MSG_WriteDeltaEntity (msg, &clientActiveApp->cl.entityBaselines[newnum], newent, qtrue );
			newindex++;
			continue;
		}

		if ( newnum > oldnum ) {
			// the old entity isn't present in the new message
			MSG_WriteDeltaEntity (msg, oldent, NULL, qtrue );
			oldindex++;
			continue;
		}
	}

	MSG_WriteBits( msg, (MAX_GENTITIES-1), GENTITYNUM_BITS );	// end of packetentities
}


/*
====================
CL_WriteSnapshot
====================
*/
static void CL_WriteSnapshot( void ) {

	static	clSnapshot_t saved_snap;
	static entityState_t saved_ents[ MAX_SNAPSHOT_ENTITIES ];

	byte	bufData[ MAX_MSGLEN_BUF ];
	msg_t	msg;

	clSnapshot_t *snap = &clientActiveApp->cl.snapshots[ clientActiveApp->cl.snap.messageNum & PACKET_MASK ]; // current snapshot
	//if ( !snap->valid ) // should never happen?
	//	return;

	clSnapshot_t *oldSnap;
	if ( clientActiveApp->clc.demoDeltaNum == 0 ) {
		oldSnap = NULL;
	} else {
		oldSnap = &saved_snap;
	}

	MSG_Init( &msg, bufData, MAX_MSGLEN );
	MSG_Bitstream( &msg );

	// NOTE, MRE: all server->client messages now acknowledge
	MSG_WriteLong( &msg, clientActiveApp->clc.reliableSequence );

	// Write all pending server commands
	CL_WriteServerCommands( &msg );

	MSG_WriteByte( &msg, svc_snapshot );
	MSG_WriteLong( &msg, snap->serverTime ); // sv.time
	MSG_WriteByte( &msg, clientActiveApp->clc.demoDeltaNum ); // 0 or 1
	MSG_WriteByte( &msg, snap->snapFlags );  // snapFlags
	MSG_WriteByte( &msg, snap->areabytes );  // areabytes
	MSG_WriteData( &msg, snap->areamask, snap->areabytes );
	if ( oldSnap )
		MSG_WriteDeltaPlayerstate( &msg, &oldSnap->ps, &snap->ps );
	else
		MSG_WriteDeltaPlayerstate( &msg, NULL, &snap->ps );

	CL_EmitPacketEntities( oldSnap, snap, &msg, saved_ents );

	// finished writing the client packet
	MSG_WriteByte( &msg, svc_EOF );

	// write it to the demo file
	int len;
	if ( clientActiveApp->clc.demoplaying )
		len = LittleLong( clientActiveApp->clc.demoMessageSequence );
	else
		len = LittleLong( clientActiveApp->clc.serverMessageSequence );
	FS_Write( &len, 4, clientActiveApp->clc.recordfile );

	len = LittleLong( msg.cursize );
	FS_Write( &len, 4, clientActiveApp->clc.recordfile );
	FS_Write( msg.data, msg.cursize, clientActiveApp->clc.recordfile );

	// save last sent state so if there any need - we can skip any further incoming messages
	for ( int i = 0; i < snap->numEntities; i++ )
		saved_ents[ i ] = clientActiveApp->cl.parseEntities[ (snap->parseEntitiesNum + i) % MAX_PARSE_ENTITIES ];

	saved_snap = *snap;
	saved_snap.parseEntitiesNum = 0;

	clientActiveApp->clc.demoMessageSequence++;
	clientActiveApp->clc.demoDeltaNum = 1;
}


/*
====================
CL_Record_f

record <demoname>

Begins recording a demo from the current position
====================
*/
static void CL_Record_f( void ) {
	if ( Cmd_Argc() > 2 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "record <demoname>\n" );
		return;
	}

	if ( clientActiveApp->clc.demorecording ) {
		if ( !clientActiveApp->clc.spDemoRecording ) {
			Com_Log( SEV_INFO, LOG_CH(ch_client), "Already recording.\n" );
		}
		return;
	}

	if ( clientActiveApp->state != CA_ACTIVE ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "You must be in a level to record.\n" );
		return;
	}

	// sync 0 doesn't prevent recording, so not forcing it off .. everyone does g_sync 1 ; record ; g_sync 0 ..
	if ( NET_IsLocalAddress( &clientActiveApp->clc.serverAddress ) && !Cvar_VariableIntegerValue( "g_synchronousClients" ) ) {
		COM_WARN( LOG_CH(ch_client), "WARNING: You should set 'g_synchronousClients 1' for smoother demo recording\n" );
	}

	char		demoName[MAX_OSPATH];
	char		name[MAX_OSPATH];
	char		demoExt[16];

	if ( Cmd_Argc() == 2 ) {
		// explicit demo name specified
		Q_strncpyz( demoName, Cmd_Argv( 1 ), sizeof( demoName ) );
		const char *ext = COM_GetExtension( demoName );
		if ( *ext ) {
			// strip demo extension
			sprintf( demoExt, "%s%d", DEMOEXT, PROTOCOL_VERSION );
			if ( Q_stricmp( ext, demoExt ) == 0 ) {
				*(strrchr( demoName, '.' )) = '\0';
			}
		}
		Com_sprintf( name, sizeof( name ), "demos/%s", demoName );

		clientActiveApp->clc.explicitRecordName = qtrue;
	} else {
		qtime_t t;
		Com_RealTime( &t );
		/* use YYYY_MM_DD-HH_MM_SS filename format so
		   timestamped demos sort lexicographically. */
		Com_sprintf( name, sizeof( name ), "demos/%04d_%02d_%02d-%02d_%02d_%02d",
			1900 + t.tm_year, 1 + t.tm_mon, t.tm_mday,
			t.tm_hour, t.tm_min, t.tm_sec );

		clientActiveApp->clc.explicitRecordName = qfalse;
	}

	// save desired filename without extension
	Q_strncpyz( clientActiveApp->clc.recordName, name, sizeof( clientActiveApp->clc.recordName ) );

	Com_Log( SEV_INFO, LOG_CH(ch_client), "recording to %s.\n", name );

	// start new record with temporary extension
	{ qstring_t _nm_qs = QS_WrapExisting( name, sizeof( name ) ); QS_Append( &_nm_qs, ".tmp" ); }

	// open the demo file
	clientActiveApp->clc.recordfile = FS_FOpenFileWrite( name );
	if ( clientActiveApp->clc.recordfile == FS_INVALID_HANDLE ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "ERROR: couldn't open.\n" );
		clientActiveApp->clc.recordName[0] = '\0';
		return;
	}

	clientActiveApp->clc.demorecording = qtrue;

	Com_TruncateLongString( clientActiveApp->clc.recordNameShort, clientActiveApp->clc.recordName );

	if ( Cvar_VariableIntegerValue( "ui_recordSPDemo" ) ) {
	  clientActiveApp->clc.spDemoRecording = qtrue;
	} else {
	  clientActiveApp->clc.spDemoRecording = qfalse;
	}

	// don't start saving messages until a non-delta compressed message is received
	clientActiveApp->clc.demowaiting = qtrue;

	// write out the gamestate message
	CL_WriteGamestate( qtrue );

	// the rest of the demo file will be copied from net messages
}


/*
====================
CL_CompleteRecordName
====================
*/
static void CL_CompleteRecordName(const char *args, int argNum )
{
	if ( argNum == 2 )
	{
		char demoExt[ 16 ];

		Com_sprintf( demoExt, sizeof( demoExt ), "." DEMOEXT "%d", com_protocol->integer );
		Field_CompleteFilename( "demos", demoExt, qtrue, FS_MATCH_EXTERN | FS_MATCH_STICK );
	}
}


/*
=======================================================================

CLIENT SIDE DEMO PLAYBACK

=======================================================================
*/

/*
=================
CL_DemoCompleted
=================
*/
static void CL_DemoCompleted( void ) {
	if ( com_timedemo->integer ) {
		int time = Sys_Milliseconds() - clientActiveApp->clc.timeDemoStart;
		if ( time > 0 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_client), "%i frames, %3.*f seconds: %3.1f fps\n", clientActiveApp->clc.timeDemoFrames,
			time > 10000 ? 1 : 2, time/1000.0, clientActiveApp->clc.timeDemoFrames*1000.0 / time );
		}
	}

	CL_Disconnect( clientActiveApp, qtrue );
	if ( WiredAttract_OnDemoCompleted() ) {
		return; /* attract scheduler handled the advance */
	}
	CL_NextDemo();
}

typedef struct {
	clientApp_t *app;
	fileHandle_t file;
} clDemoFileReadContext_t;

static void CL_ClearDemoReadFault( clientApp_t *app ) {
	app->demoReadFaultArmed = qfalse;
	app->demoReadFaultAfterBytes = 0;
	app->demoReadFaultRemaining = 0;
}

static int CL_DemoFileRead( void *context, void *buffer, size_t length ) {
	clDemoFileReadContext_t *readContext = context;
	clientApp_t *app = readContext->app;
	int count;

	if ( length > (size_t)INT_MAX ) return -1;
	if ( app->demoReadFaultArmed ) {
		if ( app->demoReadFaultRemaining == 0 ) {
			const int afterBytes = app->demoReadFaultAfterBytes;
			CL_ClearDemoReadFault( app );
			Com_Log( SEV_DEBUG, LOG_CH(ch_client),
				"Demo read fault injected after_bytes=%d requested=%zu\n",
				afterBytes, length );
			return -1;
		}
		if ( length > (size_t)app->demoReadFaultRemaining ) {
			length = (size_t)app->demoReadFaultRemaining;
		}
	}

	count = FS_Read( buffer, (int)length, readContext->file );
	if ( count > 0 && app->demoReadFaultArmed ) {
		if ( count > app->demoReadFaultRemaining ) {
			CL_ClearDemoReadFault( app );
			return -1;
		}
		app->demoReadFaultRemaining -= count;
	}
	return count;
}

static void CL_DemoReadFault_f( void ) {
	char *parseEnd = NULL;
	long afterBytes;

	if ( !com_automated || !com_automated->integer ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client),
			"Demo read fault refused automated=0\n" );
		return;
	}
	if ( Cmd_Argc() != 2 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"demo_read_fault <after-bytes>\n" );
		return;
	}

	errno = 0;
	afterBytes = strtol( Cmd_Argv( 1 ), &parseEnd, 10 );
	if ( errno == ERANGE || !parseEnd || parseEnd == Cmd_Argv( 1 ) || *parseEnd
	  || afterBytes < 0 || afterBytes > MAX_MSGLEN_BUF ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client),
			"Demo read fault rejected invalid_budget=1\n" );
		return;
	}

	clientActiveApp->demoReadFaultArmed = qtrue;
	clientActiveApp->demoReadFaultAfterBytes = (int)afterBytes;
	clientActiveApp->demoReadFaultRemaining = (int)afterBytes;
	Com_Log( SEV_DEBUG, LOG_CH(ch_client),
		"Demo read fault armed after_bytes=%ld\n", afterBytes );
}

static const char *CL_DemoFailureText( clDemoFrameStatus_t status ) {
	switch ( status ) {
	case CL_DEMO_FRAME_MISSING_TERMINATOR:
		return "The demo ended without its required terminator.";
	case CL_DEMO_FRAME_TRUNCATED_SEQUENCE:
		return "The demo has a truncated message sequence.";
	case CL_DEMO_FRAME_TRUNCATED_LENGTH:
		return "The demo has a truncated message length.";
	case CL_DEMO_FRAME_INVALID_TERMINATOR:
		return "The demo has an invalid end marker.";
	case CL_DEMO_FRAME_INVALID_LENGTH:
		return "The demo has an invalid message length.";
	case CL_DEMO_FRAME_EMPTY_PAYLOAD:
		return "The demo contains an empty message payload.";
	case CL_DEMO_FRAME_OVERSIZE:
		return "The demo contains a message larger than the protocol limit.";
	case CL_DEMO_FRAME_TRUNCATED_PAYLOAD:
		return "The demo has a truncated message payload.";
	case CL_DEMO_FRAME_IO_ERROR:
	default:
		return "The demo could not be read.";
	}
}

static void CL_DemoFailedWithText( const char *reason, const char *message ) {
	char nextDemo[MAX_CVAR_VALUE_STRING];
	qboolean attractOwned;
	qboolean scriptedContinuation;

	Cvar_VariableStringBuffer( "nextdemo", nextDemo, sizeof( nextDemo ) );
	attractOwned = WiredAttract_IsDemoOverlayActive();
	scriptedContinuation = nextDemo[0] != '\0';
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"Demo playback rejected reason=%s continuation=%d\n",
		reason, ( attractOwned || scriptedContinuation ) ? 1 : 0 );
	Com_SetLastError( "%s", message );
	CL_Disconnect( clientActiveApp, qfalse );

	if ( attractOwned ) {
		Com_ClearLastError();
		if ( WiredAttract_OnDemoFailed() ) return;
		Com_SetLastError( "%s", message );
	}
	if ( scriptedContinuation ) {
		Com_ClearLastError();
		CL_NextDemo();
		return;
	}

	if ( cls.uiStarted ) {
		WiredUI_SetActiveMenu( UIMENU_MAIN );
		WiredUI_PushMenu( "demos" );
		if ( com_automated && com_automated->integer ) {
			Com_ClearLastError();
			Com_Log( SEV_INFO, LOG_CH(ch_client),
				"Demo playback recovery reason=%s depth=%d popup=0 automated=1\n",
				reason, WiredUI_GetMenuStackDepth() );
		} else {
			CL_WiredUI_ShowError( "Demo Playback Failed", message, qfalse );
			Com_Log( SEV_INFO, LOG_CH(ch_client),
				"Demo playback recovery reason=%s depth=%d popup=1 automated=0\n",
				reason, WiredUI_GetMenuStackDepth() );
		}
	}
}

static void CL_DemoFailed( clDemoFrameStatus_t status ) {
	CL_DemoFailedWithText( CL_DemoFrameStatusName( status ),
		CL_DemoFailureText( status ) );
}


/*
=================
CL_ReadDemoMessage
=================
*/
void CL_ReadDemoMessage( clientApp_t *app ) {
	msg_t		buf;
	byte		bufData[ MAX_MSGLEN_BUF ];
	clDemoFrame_t frame;
	clDemoFrameStatus_t frameStatus;
	clDemoFileReadContext_t readContext;

	if ( app->clc.demofile == FS_INVALID_HANDLE ) {
		if ( app->viewClient ) CL_Disconnect( app, qfalse );
		else CL_DemoCompleted();
		return;
	}

	MSG_Init( &buf, bufData, MAX_MSGLEN );
	readContext.app = app;
	readContext.file = app->clc.demofile;
	frameStatus = CL_DemoFrameRead( CL_DemoFileRead,
		&readContext, buf.data, (size_t)buf.maxsize, &frame );
	if ( frameStatus == CL_DEMO_FRAME_END ) {
		if ( app->viewClient ) CL_Disconnect( app, qfalse );
		else CL_DemoCompleted();
		return;
	}
	if ( frameStatus != CL_DEMO_FRAME_MESSAGE ) {
		if ( app->viewClient ) Com_Terminate( TERM_CLIENT_DROP, "Invalid demo frame" );
		CL_DemoFailed( frameStatus );
		return;
	}
	app->clc.serverMessageSequence = frame.sequence;
	buf.cursize = (int)frame.payloadLength;

	app->clc.lastPacketTime = cls.realtime;
	buf.readcount = 0;

	app->clc.demoCommandSequence = app->clc.serverCommandSequence;

	// Demo playback parses into the active app. The frame envelope may be valid
	// while its payload contains a bounded typed semantic failure (currently an
	// illegal top-level svc or an oversized snapshot areamask declaration). Arm a
	// file-local recovery boundary only for this parse; live network messages stay
	// on the generic TERM_CLIENT_DROP path in CL_ParseServerMessage.
	app->demoMessageAbortArmed = qtrue;
	app->demoMessageAbortCommand = -1;
	app->demoMessageAbortKind = DEMO_MESSAGE_ABORT_NONE;
	app->demoMessageAbortDetail = -1;
	if ( Q_setjmp( app->demoMessageAbort ) ) {
		const int recoveredCommand = app->demoMessageAbortCommand;
		const demoMessageAbortKind_t recoveredKind = app->demoMessageAbortKind;
		const int recoveredDetail = app->demoMessageAbortDetail;
		app->demoMessageAbortArmed = qfalse;
		app->demoMessageAbortCommand = -1;
		app->demoMessageAbortKind = DEMO_MESSAGE_ABORT_NONE;
		app->demoMessageAbortDetail = -1;
		if ( recoveredKind == DEMO_MESSAGE_ABORT_SNAPSHOT_AREAMASK ) {
			Com_Log( SEV_DEBUG, LOG_CH(ch_client),
				"Demo semantic parse recovered command=%d detail=snapshot-areamask areabytes=%d generic_teardown=0\n",
				recoveredCommand, recoveredDetail );
		} else {
			Com_Log( SEV_DEBUG, LOG_CH(ch_client),
				"Demo semantic parse recovered command=%d generic_teardown=0\n",
				recoveredCommand );
		}
		if ( app->viewClient ) Com_Terminate( TERM_CLIENT_DROP, "Invalid demo message" );
		CL_DemoFailedWithText( "semantic-payload",
			"The demo contains an invalid server message." );
		return;
	}
	CL_ParseServerMessage( app, &buf );
	app->demoMessageAbortArmed = qfalse;
	app->demoMessageAbortCommand = -1;
	app->demoMessageAbortKind = DEMO_MESSAGE_ABORT_NONE;
	app->demoMessageAbortDetail = -1;

	if ( app->clc.demorecording ) {
		// track changes and write new message
		if ( app->clc.eventMask & EM_GAMESTATE ) {
			CL_WriteGamestate( qfalse );
			// nothing should came after gamestate in current message
		} else if ( app->clc.eventMask & (EM_SNAPSHOT|EM_COMMAND) ) {
			CL_WriteSnapshot();
		}
	}
}


/*
====================
CL_WalkDemoExt
====================
*/
static int CL_WalkDemoExt( const char *arg, char *name, int name_len, fileHandle_t *handle, fsMountScopeId_t scope )
{
	*handle = FS_INVALID_HANDLE;
	int i = 0;

	while ( demo_protocols[ i ] )
	{
		Com_sprintf( name, name_len, "demos/%s.%s%d", arg, DEMOEXT, demo_protocols[ i ] );
		FS_BypassPure();
		if ( scope ) wired_fs_manifest_open( scope, name, handle );
		else FS_FOpenFileRead( name, handle, qtrue );
		FS_RestorePure();
		if ( *handle != FS_INVALID_HANDLE )
		{
			Com_Log( SEV_INFO, LOG_CH(ch_client), "Demo file: %s\n", name );
			return demo_protocols[ i ];
		}
		Com_Log( SEV_INFO, LOG_CH( ch_client ), "Not found: %s\n", name );
		i++;
	}
	return -1;
}


/*
====================
CL_DemoExtCallback
====================
*/
static qboolean CL_DemoNameCallback_f( const char *filename, int length )
{
	const int ext_len = strlen( "." DEMOEXT );
	const int num_len = 2;

	if ( length <= ext_len + num_len || Q_stricmpn( filename + length - (ext_len + num_len), "." DEMOEXT, ext_len ) != 0 )
		return qfalse;

	int version = atoi( filename + length - num_len );
	if ( version == com_protocol->integer )
		return qtrue;

	if ( version > PROTOCOL_VERSION )
		return qfalse;

	return qtrue;
}


/*
====================
CL_CompleteDemoName
====================
*/
static void CL_CompleteDemoName(const char *args, int argNum )
{
	if ( argNum == 2 )
	{
		FS_SetFilenameCallback( CL_DemoNameCallback_f );
		Field_CompleteFilename( "demos", "." DEMOEXT "??", qfalse, FS_MATCH_ANY | FS_MATCH_STICK | FS_MATCH_SUBDIRS );
		FS_SetFilenameCallback( NULL );
	}
}


/*
====================
CL_ConsoleCloseForConnect

Close the console as part of entering a connection/demo, EXCEPT when an attract
reel is driving the transition. The fullscreen console is a separate top layer
(WUI_LAYER_CONSOLE) the user opens and closes deliberately; a user-initiated
`\demo` or `\connect` should drop it, but attract advancing its own reel must not
steal it (Eser 2026-07-03: "console is a different layer, never interrupted by
attract screen changes"). Attract keeps the console alive by collapsing it
visually while preserving KEYCATCH_CONSOLE — the same idiom the map-change path
(CL_MapLoading) already uses. Single decision point for all connect-time console
closes (CL_PlayDemo_f, CL_ParseGamestate, CL_WiredNetBootstrapResetState).
====================
*/
static qboolean CL_LocalMapLoadInFlight( void );

void CL_ConsoleCloseForConnect( void ) {
	clConsoleCloseInput_t in;
	in.sessionEntryEdge = 1;   // every caller here is already on a session-entry edge
	in.attractActive    = WiredAttract_IsActive() ? 1 : 0;
	in.localMapLoad     = CL_LocalMapLoadInFlight() ? 1 : 0;

	switch ( CL_ConsoleCloseDecision( &in ) ) {
	case CL_CONCLOSE_SOFT:
		Con_SoftClose();   // reel/map transition — layer survives, user still owns ~
		break;
	case CL_CONCLOSE_HARD:
		Con_Close();        // user-initiated connect/demo — drop the console
		break;
	case CL_CONCLOSE_NONE:
	default:
		break;
	}
}


/*
====================
CL_LocalMapLoadInFlight

True while a LOCAL server map spawn owns the current transition. CL_MapLoading
soft-closes the console on purpose (the "watch the log wall" idiom) and then
sets CA_CONNECTING/CA_CONNECTED itself; without this predicate the observer
would hard-close over that soft-close and silently kill the idiom. A REMOTE
server-pushed map change leaves the local spawn idle, so it still hard-closes.
====================
*/
static qboolean CL_LocalMapLoadInFlight( void ) {
	return ( !SV_IsSpawnIdle() ) ? qtrue : qfalse;
}


/*
====================
CL_OnClientStateChanged

The single reaction point for a client connection-state edge. Called by
CL_SetState only for the input-focused app (app == clientActiveApp). Cross-
cutting reactions to "the connection state just changed" belong HERE, not
inlined into the wire-parse / demo-pump functions that happen to cause the edge
(Eser 2026-07-03: those should be side-effect-free).

The session-entry edge = a transition INTO CA_CONNECTING, CA_CONNECTED, or
CA_LOADING. This covers every way a new session/map begins:
  - user \connect         → CA_CONNECTING
  - \demo <file>          → CA_CONNECTED
  - local \map (fresh)    → CA_CONNECTING; (localhost rotation) → CA_CONNECTED
  - download-queued join  → CA_CONNECTED
  - REMOTE server-pushed mid-session map change (no command typed, no download
    needed) → CA_ACTIVE → CA_LOADING, which never touches CA_CONNECTING/CONNECTED.
CA_LOADING is REQUIRED for that last case — without it the remote map rotation
would not hard-close the console (only CL_InitCGame's soft-close would collapse
it, wrongly preserving KEYCATCH_CONSOLE). CA_LOADING is entered ONLY inside the
map-load pipeline (protocol.h: "only during cgame initialization, never during
the main loop"), so keying on it produces no false close. Transitions into
PRIMED / ACTIVE / CINEMATIC / DISCONNECTED are NOT session-entry and must not
close. Because CL_SetState funnels ALL transitions, this fires on the server-
pushed edge exactly as on a typed command — which a command-dispatch owner could
not do (flow d has no command). The oldState!=newState guard in CL_SetState
collapses the double CA_LOADING set (CL_DownloadsComplete then CL_InitCGame) to a
single fire; redundant fires on connect/demo (already closed at CONNECTING/
CONNECTED) are harmless — Con_Close/Con_SoftClose are idempotent.

The attract distinction stays a property of the moment (WiredAttract_IsActive at
transition time): an attract reel advancing a demo soft-closes (console layer
survives), a user connect hard-closes.
====================
*/
static void CL_OnClientStateChanged( clientApp_t *app, connstate_t oldState, connstate_t newState ) {
	(void)app;
	(void)oldState;
	/* A server that has advanced us beyond admission no longer needs browser
	 * retry metadata.  The credential itself was already erased immediately
	 * after transport->connect copied CONNECT userinfo. */
	if ( newState >= CA_CONNECTED && app->clc.joinAttempt.browserOrigin ) {
		Q_SecureZeroMemory( &app->clc.joinAttempt, sizeof( app->clc.joinAttempt ) );
	}
	// Session-entry edge → close the console (attract-aware). Other edges: no-op.
	if ( newState == CA_CONNECTING || newState == CA_CONNECTED || newState == CA_LOADING ) {
		CL_ConsoleCloseForConnect();
	}
}


/*
====================
CL_SetState

The single funnel for client connection-state changes. Previously ~20 sites did
a bare `app->state = CA_XXX;`, so a state transition was invisible — there was no
seam to react to "a connection began." Routing every write through here makes the
edge observable (CL_OnClientStateChanged) without the low-level functions naming
the reaction. Only the input-focused app's transitions notify (a background
in-process client must not drive host-global UI).
====================
*/
void CL_SetState( clientApp_t *app, connstate_t newState ) {
	connstate_t oldState = app->state;
	app->state = newState;
	if ( app == clientActiveApp && oldState != newState ) {
		CL_OnClientStateChanged( app, oldState, newState );
	}
}


/*
====================
CL_DemoOpenFailed

Preserve the historical console/demo-reel behaviour, but give an authored
Demos-menu launch a local recovery when its loose file disappeared after the
feeder snapshot was built.  The UI branch deliberately does not echo the
qpath: it is an inventory race, not a path diagnostic.

====================
*/
static void CL_DemoOpenFailed( qboolean uiOwned, const char *stage,
	qboolean disconnected, const char *name ) {
	char nextDemo[MAX_CVAR_VALUE_STRING];

	CL_ClearDemoReadFault( clientActiveApp );
	Cvar_VariableStringBuffer( "nextdemo", nextDemo, sizeof( nextDemo ) );
	if ( uiOwned ) {
		const char *message = "The selected demo is no longer available.";

		/* A continuation left by a previous/demo-reel owner must not hijack an
		 * authored Demos-menu activation.  UI origin owns its own bounded
		 * recovery; the direct `demo` command retains historical nextdemo. */
		if ( nextDemo[0] ) {
			Cvar_Set( "nextdemo", "" );
		}
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"Demo playback open rejected origin=demo-ui stage=%s continuation=0 disconnect=%d\n",
			stage, disconnected ? 1 : 0 );
		Com_SetLastError( "%s", message );
		if ( cls.uiStarted ) {
			WiredUI_SetActiveMenu( UIMENU_MAIN );
			WiredUI_PushMenu( "demos" );
			CL_WiredUI_ShowError( "Demo Playback Failed", message, qfalse );
			Com_Log( SEV_INFO, LOG_CH(ch_client),
				"Demo playback open recovery origin=demo-ui stage=%s depth=%d popup=%d\n",
				stage, WiredUI_GetMenuStackDepth(),
				( com_automated && com_automated->integer ) ? 0 : 1 );
		}
		return;
	}

	// Direct `demo` and any authored `nextdemo` continuation retain their
	// established diagnostic and successor behaviour.
	COM_WARN( LOG_CH(ch_client), "couldn't open %s\n", name );
	CL_NextDemo();
}

/*
====================
CL_PlayDemoCommand

demo <demoname>

====================
*/
static void CL_PlayDemoCommand( qboolean uiOwned ) {
	char		name[MAX_OSPATH];
	qboolean	preserveReadFault;
	int		readFaultAfterBytes;

	if ( Cmd_Argc() != 2 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "demo <demoname>\n" );
		return;
	}

	if ( !wired_ensure_game() ) return;
	// open the demo file
	const char *arg = Cmd_Argv( 1 );

	// check for an extension .DEMOEXT_?? (?? is protocol)
	char *ext_test = strrchr(arg, '.');
	int protocol;
	fileHandle_t hFile = FS_INVALID_HANDLE;
	if ( ext_test && !Q_stricmpn(ext_test + 1, DEMOEXT, ARRAY_LEN(DEMOEXT) - 1) )
	{
		protocol = atoi(ext_test + ARRAY_LEN(DEMOEXT));

		int i;
		for ( i = 0; demo_protocols[ i ]; i++ )
		{
			if ( demo_protocols[ i ] == protocol )
				break;
		}

		if ( demo_protocols[ i ] || protocol == com_protocol->integer  )
		{
			Com_sprintf(name, sizeof(name), "demos/%s", arg);
			FS_BypassPure();
			FS_FOpenFileRead( name, &hFile, qtrue );
			FS_RestorePure();
		}
		else
		{
			char retry[MAX_OSPATH];
			size_t len;

			Com_Log( SEV_INFO, LOG_CH(ch_client), "Protocol %d not supported for demos\n", protocol );
			len = ext_test - arg;

			if ( len > ARRAY_LEN( retry ) - 1 ) {
				len = ARRAY_LEN( retry ) - 1;
			}

			Q_strncpyz( retry, arg, len + 1);
			retry[len] = '\0';
			protocol = CL_WalkDemoExt( retry, name, sizeof( name ), &hFile, FS_MOUNT_SCOPE_GLOBAL );
		}
	}
	else
		protocol = CL_WalkDemoExt( arg, name, sizeof( name ), &hFile, FS_MOUNT_SCOPE_GLOBAL );

	if ( hFile == FS_INVALID_HANDLE ) {
		CL_DemoOpenFailed( uiOwned, "probe", qfalse, name );
		return;
	}

	FS_FCloseFile( hFile );
	hFile = FS_INVALID_HANDLE;

	// make sure a local server is killed
	// 2 means don't force disconnect of local client
	Cvar_Set( "sv_killserver", "2" );

	preserveReadFault = clientActiveApp->demoReadFaultArmed;
	readFaultAfterBytes = clientActiveApp->demoReadFaultAfterBytes;
	CL_Disconnect( clientActiveApp, qtrue );
	/* Preserve the historical FS-generation boundary: disconnect may restore
	 * fs_game/pure state, so the playback handle is acquired only afterwards. */
	FS_BypassPure();
	FS_FOpenFileRead( name, &hFile, qtrue );
	FS_RestorePure();
	if ( hFile == FS_INVALID_HANDLE ) {
		CL_DemoOpenFailed( uiOwned, "playback", qtrue, name );
		return;
	}
	clientActiveApp->clc.demofile = hFile;
	hFile = FS_INVALID_HANDLE;
	if ( preserveReadFault ) {
		clientActiveApp->demoReadFaultArmed = qtrue;
		clientActiveApp->demoReadFaultAfterBytes = readFaultAfterBytes;
		clientActiveApp->demoReadFaultRemaining = readFaultAfterBytes;
	}

	const char *slash, *shortname;
	if ( (slash = strrchr( name, '/' )) != NULL )
		shortname = slash + 1;
	else
		shortname = name;

	Q_strncpyz( clientActiveApp->clc.demoName, shortname, sizeof( clientActiveApp->clc.demoName ) );

	// (Console close is delegated to the CA_CONNECTED transition below via
	//  CL_OnClientStateChanged — playing a demo is not itself a UI action.)

	CL_SetState( clientActiveApp, CA_CONNECTED );
	clientActiveApp->clc.demoplaying = qtrue;
	Q_strncpyz( clientActiveApp->servername, shortname, sizeof( clientActiveApp->servername ) );

	// Read demo messages until primed. The gamestate parsed out of the demo
	// drives the client through CA_CONNECTED -> CA_LOADING (CL_DownloadsComplete
	// kicks off the async load state machine and returns) and only reaches
	// CA_PRIMED once that machine's phases have run. Com_Frame normally pumps
	// CL_DownloadsComplete_Tick once per frame, but this loop runs synchronously
	// inside a single command and never returns to Com_Frame, so we must drive
	// the phase ticks here too — otherwise the load is deferred forever and
	// CA_PRIMED is never reached (demo / timedemo would hang at CA_LOADING).
	while ( clientActiveApp->state >= CA_CONNECTED && clientActiveApp->state < CA_PRIMED ) {
		CL_ReadDemoMessage( clientActiveApp );
		CL_DownloadsComplete_Tick();
	}

	// don't get the first snapshot this frame, to prevent the long
	// time from the gamestate load from messing causing a time skip
	clientActiveApp->clc.firstDemoFrameSkipped = qfalse;
}

static void CL_PlayDemo_f( void ) {
	CL_PlayDemoCommand( qfalse );
}

static void CL_PlayDemoUI_f( void ) {
	CL_PlayDemoCommand( qtrue );
}


/*
==================
CL_NextDemo

Called when a demo or cinematic finishes
If the "nextdemo" cvar is set, that command will be issued
==================
*/
static void CL_NextDemo( void ) {
	char v[ MAX_CVAR_VALUE_STRING ];

	Cvar_VariableStringBuffer( "nextdemo", v, sizeof( v ) );
	Com_Log( SEV_DEBUG, LOG_CH(ch_client), "CL_NextDemo: %s\n", v );
	if ( !v[0] ) {
		return;
	}

	Cvar_Set( "nextdemo", "" );
	// A demo can complete or fail synchronously while its `demo` command is
	// itself executing from a cfg. Appending puts the successor behind that
	// cfg's remaining commands (including a possible `quit`), so it may never
	// run. Insert makes the documented continuation the immediate next command;
	// the nested execute then stops naturally at any authored wait.
	Cbuf_InsertText( v );
	Cbuf_Execute();
}


//======================================================================

/*
=====================
CL_ShutdownVMs
=====================
*/
static void CL_ShutdownVMs( void )
{
	wired_close_views( qtrue );
	CL_ShutdownCGame( clientActiveApp );
	CL_ShutdownUI();
}


/*
=====================
CL_ShutdownLevel

Level-scoped client teardown.  Retires the active cgame instance and frees level-scoped
renderer resources (world surfaces, lightmaps, level models, level audio), but
does NOT touch the Wired UI VM, Vulkan device/context, font atlas, console
buffers, or any other persistent subsystem.

Called from SV_SpawnServer P1 (map transition).
Must NOT be called from process-exit paths — use CL_ShutdownAll for those.
=====================
*/
void CL_ShutdownLevel( void ) {
	wired_close_views( qfalse );
	int residentWorlds;
	qboolean rendererWasStarted;
	if ( !com_cl_running->integer ) {
		// no local client subsystem — nothing to tear down
		return;
	}
	rendererWasStarted = cls.rendererStarted;

	// mute level sounds; audio mixer and device stay alive
	S_DisableSounds();

	// Preserve the module and VM across map changes. A second flush during
	// downloads can reach this boundary again before the next CG_INIT.
	CL_ShutdownCGameLevel( clientActiveApp );
	residentWorlds = re.ResidentWorldCount ? re.ResidentWorldCount() : 0;

	// The cgame just went away, so drop the LEVEL-lifetime viewport providers
	// it registered (e.g. the world scene). Process-lifetime providers stay.
	// Slot teardown only marks the slot free + clears the struct — providers
	// own no heap here — so this is safe immediately after CG shutdown.
	if ( residentWorlds == 0 ) WiredUI_UnregisterLevelViewportProviders();

	/* The targeted UnloadWorld above has already retired this app's world-owned
	 * CPU/GPU resources. Global REF_LEVEL_ONLY teardown is legal only after the
	 * final resident world leaves; otherwise it would destroy sibling worlds'
	 * images, pipelines and descriptor state. */
	if ( rendererWasStarted && residentWorlds == 0 && re.Shutdown ) {
		re.Shutdown( REF_LEVEL_ONLY );
		wired_release_registrations();
	}
	/* Retire only this app's map-owned CPU allocations.  App-owned connection,
	 * VM/module and content-scope state remains valid. */
	Level_Reset( &clientActiveApp->memory );
	/* With siblings alive the shared renderer/UI remain initialized and the
	 * replacement world is appended through LoadWorld. The final-world path
	 * preserves the established BeginRegistration restart behavior. */
	if ( rendererWasStarted && residentWorlds == 0 ) {
		cls.rendererStarted = qfalse;
	}

	// sounds must be re-registered after each map load
	cls.soundRegistered = qfalse;

	// do NOT call SCR_Done() — screen state must stay alive for inter-phase frames
}


/*
=====================
Called by Com_GameRestart, CL_FlushMemory and engine quit / fatal error paths.

CL_ShutdownAll

Flush the level and Wired UI before restarting hunk users. Downloads also
take this path on map changes. The app retains its cgame VM until disconnect,
execution policy change or explicit VM shutdown.
=====================
*/
void CL_ShutdownAll( void ) {


	// level-scoped teardown first (mutes sounds, retires cgame level, frees level geo)
	CL_ShutdownLevel();

	// shutdown remaining persistent VMs — Wired UI VM
	CL_ShutdownUI();

	// CL_ShutdownLevel already called re.Shutdown(REF_LEVEL_ONLY) to release
	// map-scoped resources.  For a game-switch, also destroy the window and
	// GL/Vk context entirely.  For the non-switch path, the REF_LEVEL_ONLY
	// call from CL_ShutdownLevel is sufficient — don't call it again.
	if ( re.Shutdown && CL_GameSwitch( clientActiveApp ) ) {
		CL_ShutdownRef( REF_DESTROY_WINDOW );
	}

	cls.rendererStarted = qfalse;
	cls.wiredUIStarted  = qfalse;
	cls.soundRegistered = qfalse;

	SCR_Done();
}


/*
=================
CL_ClearMemory
=================
*/
void CL_ClearMemory( void ) {
	if ( !com_sv_running->integer ) {
		CM_ClearMap();
	}
}


/*
=================
CL_FlushMemory

Called by CL_Disconnect_f, CL_DownloadsComplete
Also called by Com_Error
=================
*/
void CL_FlushMemory( void ) {

	// shutdown all the client stuff
	qboolean independent = qfalse;
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		if ( clientApps[i].viewClient && (clientApps[i].clc.demoplaying ||
			 (clientApps[i].runtime == WIRED_RUNTIME_GAME && clientApps[i].cgvm)) ) independent = qtrue;
	}
	if ( independent && !CL_GameSwitch( clientActiveApp ) )
		CL_ShutdownLevel();
	else
		CL_ShutdownAll();

	CL_ClearMemory();

	Map_ClearMapCache();

	CL_StartHunkUsers();
}


/*
=====================
CL_MapLoading

A local server is starting to load a map, so update the
screen before the caller retires the previous client level.
=====================
*/
void CL_MapLoading( const char *mapname ) {
	// A non-headless build always brings up its client, so there is no
	// runtime "dedicated" branch here. If the client subsystem is not running
	// (nothing to attach to the local server), there is nothing to do.
	if ( !com_cl_running->integer ) {
		return;
	}

	if ( !wired_ensure_game() ) Com_Terminate( TERM_CLIENT_DROP, "No game application available" );

	// Soft-close: collapse console visually but preserve KEYCATCH_CONSOLE so
	// the user sees the log wall throughout the async spawn phases.
	Con_SoftClose();
	// Fully close the menu stack before loading. The catcher drop below clears
	// KEYCATCH_UI, but a still-populated menu stack (e.g. the main menu, which
	// is now a real depth-1 stack entry) would re-assert KEYCATCH_UI on the
	// next WiredUI frame and trip the cgame assert (KEYCATCH_UI must be 0 at
	// CA_LOADING). Draining the stack keeps that invariant.
	WiredUI_CloseAllMenus();
	// An intentional map start also voids any stale error text. Without this
	// the CL_Disconnect(qtrue) below sees the leftover com_errorMessage and
	// the Plan C hook re-surfaces error_popup over the connect screen
	// (sticky/empty-popup family, qconsole-9 #3/#5).
	Com_ClearLastError();
	// Preserve the console catcher; drop all others (UI, cgame, etc.).
	Key_SetCatcher( Key_GetCatcher() & KEYCATCH_CONSOLE );

	qboolean localReconnect = ( clientActiveApp->state >= CA_CONNECTED && !Q_stricmp( clientActiveApp->servername, "localhost" ) );

	// if we are already connected to the local host, stay connected
	if ( localReconnect ) {
		CL_SetState( clientActiveApp, CA_CONNECTED );		// so the connect screen is drawn
		memset( cls.updateInfoString, 0, sizeof( cls.updateInfoString ) );
		memset( clientActiveApp->clc.serverMessage, 0, sizeof( clientActiveApp->clc.serverMessage ) );
		memset( &clientActiveApp->cl.gameState, 0, sizeof( clientActiveApp->cl.gameState ) );
		clientActiveApp->clc.lastPacketSentTime = cls.realtime - RETRANSMIT_TIMEOUT; // send packet immediately
		/* In-process-queue B4: the in-mem host keeps its connection across this
		 * map→map reconnect (no CL_Disconnect/WN_ConnectApp re-run), so its
		 * client+server rings still hold the previous map's snapshot/usercmd/
		 * reliable datagrams. Drain them so the new map starts clean. Gated on
		 * WN_HasInmemClient → no-op for a QUIC host (byte-identical). */
		if ( WN_HasInmemClient() )
			WN_ResetInmemClientRings( 0 );   /* integrated transport lane */
	} else {
		// clear nextmap so the cinematic shutdown doesn't execute it
		Cvar_Set( "nextmap", "" );
		CL_Disconnect( clientActiveApp, qtrue );
		Q_strncpyz( clientActiveApp->servername, "localhost", sizeof(clientActiveApp->servername) );
		CL_SetState( clientActiveApp, CA_CONNECTING );		// so the connect screen is drawn
		WiredUI_SetLoadingMenu( "ui/connect.wui" );  // state→named-UI: show connect
		Key_SetCatcher( Key_GetCatcher() & KEYCATCH_CONSOLE );
	}

	memset( &cl_loadProgress, 0, sizeof( cl_loadProgress ) );
	CL_ResetLoadingScreenState();
	CL_ClearMapInfo();
	CL_ClearMapPreview();

	cl_loadProgress.startTime = cls.realtime ? cls.realtime : 1;
	cl_loadProgress.phase = "initializing";

	// Load map metadata and BSP wireframe preview for the loading screen.
	// mapname comes from SV_SpawnServer parameter (cvar not set yet at this point).
	if ( mapname && mapname[0] ) {
		CL_BuildMapPreview( mapname );
		CL_LoadMapInfo( mapname );
		CL_ApplyLoadingTheme( &cl_mapInfo );
	}

	cls.framecount++;
	SCR_UpdateScreen();

	if ( !localReconnect ) {
		clientActiveApp->clc.connectTime = cls.realtime - RECONNECT_TIMEOUT; // send packet immediately
		NET_StringToAdr( clientActiveApp->servername, &clientActiveApp->clc.serverAddress, NA_UNSPEC );
		// we don't need a challenge on the localhost
		CL_CheckForResend();
	}
}


static fsMountScopeId_t CL_AllocateContentScopeId( void );
static uint64_t wired_next_generation;

wired_app_token_t wired_app_token( const clientApp_t *app, qboolean connection ) {
	wired_app_token_t token = {0};
	if ( !app || app->lifecycle != WIRED_APP_RUNNING || app->disconnecting ) return token;
	// Staged candidates are not published slots. Never subtract unrelated pointers.
	for ( ; token.slot < MAX_LOCAL_CGAME_VMS; ++token.slot )
		if ( app == &clientApps[token.slot] ) break;
	if ( token.slot == MAX_LOCAL_CGAME_VMS ) return token;
	token.serviceGeneration = app->serviceGeneration;
	token.generation = app->generation;
	if ( connection ) {
		token.connectionScope = app->contentScopeId;
		token.connectionGeneration = app->connectionGeneration;
		if ( !token.connectionScope ) token.generation = 0;
	}
	return token;
}

wired_app_token_t wired_level_token( const clientApp_t *app ) {
	wired_app_token_t token = wired_app_token( app, qtrue );
	if ( token.generation ) {
		token.levelGeneration = AppMemory_LevelGeneration( &app->memory );
		if ( !token.levelGeneration ) token.generation = 0;
	}
	return token;
}

clientApp_t *wired_app_resolve( wired_app_token_t token ) {
	if ( !token.generation || (unsigned)token.slot >= MAX_LOCAL_CGAME_VMS ) return NULL;
	clientApp_t *app = &clientApps[token.slot];
	if ( app->generation != token.generation || app->disconnecting ||
			app->lifecycle != WIRED_APP_RUNNING || token.serviceGeneration != app->serviceGeneration )
		return NULL;
	if ( token.levelGeneration && ( !token.connectionScope ||
			token.levelGeneration != AppMemory_LevelGeneration( &app->memory ) ) ) return NULL;
	if ( token.connectionScope && (token.connectionScope != app->contentScopeId ||
			token.connectionGeneration != app->connectionGeneration) ) return NULL;
	return app;
}

#if FEAT_WIRED_UI
static void wired_canvas_stop( clientApp_t *app );
static qboolean wired_canvas_command( clientApp_t *app, const char *name, const char *args, char *result, size_t size );
#endif

qboolean wired_app_call( wired_app_token_t token, const char *name,
		const char *args, char *result, size_t size ) {
	clientApp_t *app = wired_app_resolve( token );
	if ( !result || !size ) return qfalse;
	result[0] = 0;
	if ( !app || !name || !*name ) return qfalse;
#if FEAT_WIRED_UI
	if ( app->runtime == WIRED_RUNTIME_CANVAS )
		return wired_canvas_command( app, name, args ? args : "", result, size );
#endif
	return wired_app_lua_run( &app->script, name, args ? args : "", result, size );
}

static void wired_init_identity( clientApp_t *app ) {
	if ( ++wired_next_generation == 0 ) ++wired_next_generation;
	app->generation = wired_next_generation;
	if ( !Sys_RandomBytes( (byte *)&app->fileProfile, sizeof(app->fileProfile) ) || !app->fileProfile )
		Com_Terminate( TERM_CLIENT_DROP, "Could not allocate private application profile" );
	app->preferenceScope = CL_AllocateContentScopeId();
}

// Main-thread application manager. Transport and VM teardown precede RETIRE.
// Suspension keeps the connection alive with neutral input and retains the VM.
typedef enum { WIRED_CREATE, WIRED_SUSPEND, WIRED_RESUME, WIRED_RETIRE } wired_app_event_t;

#if FEAT_WIRED_UI && !defined(__EMSCRIPTEN__)
static void wired_export_publish( clientApp_t *app, qboolean publish );
#endif

static qboolean wired_manage_app( int slot, wired_app_event_t event ) {
	if ( (unsigned)slot >= MAX_LOCAL_CGAME_VMS ) return qfalse;
	clientApp_t *app = &clientApps[slot];
	switch ( event ) {
	case WIRED_CREATE: {
		char name[32];
		if ( app->lifecycle != WIRED_APP_EMPTY ) return app->lifecycle == WIRED_APP_RUNNING;
		wired_init_identity( app );
#if FEAT_WIRED_UI
		app->ui.focusItem = -1;
		app->ui.cursorX = 320;
		app->ui.cursorY = 240;
#endif
		Com_sprintf( name, sizeof(name), "client%d", slot );
		AppMemory_Init( &app->memory, name, 16u * 1024u * 1024u, 128u * 1024u * 1024u );
		if ( app->runtime != WIRED_RUNTIME_CANVAS ) {
			app->commands = App_AllocType( &app->memory, clientCommandBuffers_t );
			memset( app->commands, 0, sizeof(*app->commands) );
		}
		app->serviceGeneration = 1;
		app->lifecycle = WIRED_APP_RUNNING;
		return qtrue;
	}
	case WIRED_SUSPEND:
	case WIRED_RESUME:
		if ( !app->viewClient || app->disconnecting || app->state != CA_ACTIVE ||
				app->lifecycle != (event == WIRED_SUSPEND ? WIRED_APP_RUNNING : WIRED_APP_SUSPENDED) )
			return qfalse;
		if ( slot == inputSlot ) wired_focus( CL_ActiveCgameInstance() );
#if FEAT_WIRED_UI
		// Release the modal capture before the peer stops drawing.
		if ( event == WIRED_SUSPEND ) wired_window_reset();
#endif
		if ( !++app->serviceGeneration ) ++app->serviceGeneration;
		app->lifecycle = event == WIRED_SUSPEND ? WIRED_APP_SUSPENDED : WIRED_APP_RUNNING;
		wired_sync_listener();
		return qtrue;
	case WIRED_RETIRE:
		if ( app->lifecycle == WIRED_APP_EMPTY || app->lifecycle == WIRED_APP_CLOSING ) return qfalse;
#if FEAT_WIRED_UI && !defined(__EMSCRIPTEN__)
		wired_export_publish( app, qfalse );
#endif
		app->lifecycle = WIRED_APP_CLOSING;
		app->generation = 0;
#if FEAT_WIRED_UI
		if ( app->runtime == WIRED_RUNTIME_CANVAS ) wired_canvas_stop( app );
#endif
		wired_app_lua_close( &app->script );
		Cvar_UnsetScope( app->preferenceScope );
		app->preferenceScope = CVAR_SCOPE_GLOBAL;
		app->commands = NULL;
		AppMemory_Destroy( &app->memory );
#if FEAT_WIRED_UI
		memset( &app->ui, 0, sizeof(app->ui) );
		wired_store_retire( slot );
		wired_hud_retire( slot );
#endif
		app->appId[0] = 0;
		app->runtime = WIRED_RUNTIME_SESSION;
		app->viewClient = qfalse;
		app->lifecycle = WIRED_APP_EMPTY;
		return qtrue;
	}
	return qfalse;
}

static void wired_view_lifecycle_f( void ) {
	const char *slot = Cmd_Argv(1);
	if ( Cmd_Argc() != 2 || !slot[0] || slot[1] || slot[0] < '0' || slot[0] > '9' ||
			!wired_manage_app( slot[0] - '0', !Q_stricmp( Cmd_Argv(0), "app_suspend" )
				? WIRED_SUSPEND : WIRED_RESUME ) )
		Com_Log( SEV_WARN, LOG_CH(ch_client), "%s requires an eligible secondary view slot\n", Cmd_Argv(0) );
}

static void CL_InitAppMemory( clientApp_t *app, int slot ) {
	if ( (unsigned)slot >= MAX_LOCAL_CGAME_VMS || app != &clientApps[slot] ||
			!wired_manage_app( slot, WIRED_CREATE ) )
		Com_Terminate( TERM_CLIENT_DROP, "Invalid app creation for slot %d", slot );
}

#if FEAT_WIRED_UI
#include "wired/cl_canvas.inc"
#ifndef __EMSCRIPTEN__
#include "wired/cl_app_exports.inc"
#endif
#include "wired/cl_app_manager.inc"
#else
static qboolean wired_ensure_game( void ) { return qtrue; }
#endif

// Resolve @id before reading the command. An unknown target must never
// fall through to another application's Lua state.
static void wired_app_script_f( void ) {
	clientApp_t *app = wired_input_app();
	int first = 1;
#if FEAT_WIRED_UI
	if ( Cmd_Argv(1)[0] == '@' ) {
		app = wired_instance_find( Cmd_Argv(1) + 1 );
		++first;
	} else if ( wired_canvas_active() || wired_shell_active() ) {
		app = wired_canvas_owner();
	}
#endif
	char result[MAX_STRING_CHARS] = {0};
	qboolean ok;
	if ( Cmd_Argc() <= first || !app || app->lifecycle != WIRED_APP_RUNNING ) return;
	if ( !Q_stricmp( Cmd_Argv(0), "app_eval" ) ) {
#if FEAT_WIRED_UI
		if ( app->runtime == WIRED_RUNTIME_CANVAS )
			ok = wired_canvas_command( app, NULL, Cmd_ArgsFrom(first), result, sizeof(result) );
		else
#endif
			ok = wired_app_lua_run( &app->script, NULL, Cmd_ArgsFrom(first), result, sizeof(result) );
	} else
		ok = wired_app_call( wired_app_token( app, qfalse ), Cmd_Argv(first),
				Cmd_ArgsFrom(first + 1), result, sizeof(result) );
	if ( !ok || result[0] )
		Com_Log( ok ? SEV_INFO : SEV_WARN, LOG_CH(ch_client), "app[%d] %s\n",
				(int)(app-clientApps), result[0] ? result : "unknown command" );
}

static void CL_ClearConnection( clientApp_t *app ) {
	memset( &app->clc, 0, sizeof( app->clc ) );
	if ( app->commands ) memset( app->commands, 0, sizeof( *app->commands ) );
}

/*
=====================
CL_ClearState

Called before parsing a gamestate
=====================
*/
void CL_ClearState( clientApp_t *app ) {

//	S_StopAllSounds();

	CL_Crowd_Free( app );   // the view is heap memory that the memset below would orphan

	memset( &app->cl, 0, sizeof( app->cl ) );
}

void CL_ClearContentManifestReceipt( clientApp_t *app ) {
	if ( !app ) return;
	if ( app->contentManifests ) Z_Free( app->contentManifests );
	app->contentManifests = NULL;
	app->contentManifestCount = 0;
	app->contentManifestReceived = qfalse;
}


/*
====================
CL_UpdateGUID

update cl_guid using cdkey and optional prefix
====================
*/
static void CL_UpdateGUID( const char *prefix, int prefix_len )
{
	Cvar_Set( "cl_guid", Com_MD5Buf( &cl_cdkey[0], sizeof(cl_cdkey), prefix, prefix_len));
}


static fsMountScopeId_t CL_AllocateContentScopeId( void ) {
	fsMountScopeId_t result = cl_nextContentScopeId++;
	if ( result == FS_MOUNT_SCOPE_GLOBAL ) result = cl_nextContentScopeId++;
	if ( cl_nextContentScopeId == FS_MOUNT_SCOPE_GLOBAL ) {
		cl_nextContentScopeId = 0xC1000000u;
	}
	return result;
}

static qboolean CL_UnmountContentLayers( clientApp_t *app ) {
	fsMountResult_t result;
	unsigned liveHandles = 0u;
	if ( !app->contentScopeMounted ) return qtrue;
	result = FS_UnmountScope( app->contentScopeId, &liveHandles );
	if ( result == FS_MOUNT_OK || result == FS_MOUNT_SCOPE_NOT_FOUND ) {
		app->contentScopeMounted = qfalse;
		return qtrue;
	}
	Com_Log( SEV_ERROR, LOG_CH(ch_client),
		"content-scope unmount refused scope=%u result=%d live_handles=%u\n",
		(unsigned)app->contentScopeId, (int)result, liveHandles );
	return qfalse;
}

static qboolean CL_MountContentLayers( clientApp_t *app, int slot ) {
	const char *installRoot;
	const char *homeRoot;
	fsMountResult_t result;
	if ( !app->contentGameDir[0] ) return qtrue;
	installRoot = FS_GetInstallResourcePath();
	homeRoot = FS_GetHomePath();
	result = app->localMod || app != clientActiveApp
		? wired_fs_mount_private( installRoot, app->contentGameDir, app->contentScopeId )
		: FS_MountLayer( installRoot, app->contentGameDir, app->contentScopeId, FS_MOUNT_ROLE_CLIENT );
	if ( result != FS_MOUNT_OK ) {
		Com_Log( SEV_ERROR, LOG_CH(ch_client),
			"content-scope install mount failed scope=%u game=%s result=%d\n",
			(unsigned)app->contentScopeId, app->contentGameDir, (int)result );
		return qfalse;
	}
	app->contentScopeMounted = qtrue;
	if ( Q_stricmp( installRoot, homeRoot ) ) {
		result = app->localMod || app != clientActiveApp
			? wired_fs_mount_private( homeRoot, app->contentGameDir, app->contentScopeId )
			: FS_MountLayer( homeRoot, app->contentGameDir, app->contentScopeId, FS_MOUNT_ROLE_CLIENT );
		if ( result != FS_MOUNT_OK ) {
			Com_Log( SEV_ERROR, LOG_CH(ch_client),
				"content-scope home mount failed scope=%u game=%s result=%d\n",
				(unsigned)app->contentScopeId, app->contentGameDir, (int)result );
			(void)CL_UnmountContentLayers( app );
			return qfalse;
		}
	}
	wired_app_fs_t fs = { app->contentScopeId, slot, app->fileProfile };
	if ( !wired_fs_app_bind( fs ) ) {
		(void)CL_UnmountContentLayers( app );
		return qfalse;
	}
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"content-scope mounted scope=%u game=%s roots=%u\n",
		(unsigned)app->contentScopeId, app->contentGameDir,
		Q_stricmp( installRoot, homeRoot ) ? 2u : 1u );
	return qtrue;
}

static qboolean CL_IsPackageArchivePath( const char *path ) {
	size_t length;
	if ( !path ) return qfalse;
	length = strlen( path );
	return ( length > 5 && !Q_stricmp( path + length - 5, ".sw3z" ) )
		|| ( length > 4 && !Q_stricmp( path + length - 4, ".pk3" ) );
}

static fsMountRole_t CL_PackageMountRole( wiredPackageRole_t role ) {
	switch ( role ) {
	case WIRED_PACKAGE_ROLE_RUNTIME: return FS_MOUNT_ROLE_RUNTIME;
	case WIRED_PACKAGE_ROLE_TOOLCHAIN: return FS_MOUNT_ROLE_TOOLCHAIN;
	case WIRED_PACKAGE_ROLE_SERVER: return FS_MOUNT_ROLE_SERVER;
	case WIRED_PACKAGE_ROLE_CLIENT: return FS_MOUNT_ROLE_CLIENT;
	case WIRED_PACKAGE_ROLE_SHARED: return FS_MOUNT_ROLE_SHARED;
	case WIRED_PACKAGE_ROLE_COSMETIC: return FS_MOUNT_ROLE_COSMETIC;
	default: return FS_MOUNT_ROLE_GLOBAL;
	}
}

qboolean CL_ApplyContentManifestReceipt( clientApp_t *app ) {
	fsMountPackageReceipt_t receipts[WIRED_PACKAGE_SET_MAX];
	int approvedChecksums[WIRED_PACKAGE_SET_MAX];
	fsMountPurePolicy_t policy;
	size_t receiptCount = 0;
	size_t approvedCount = 0;
	size_t archiveCount = 0;
	unsigned liveHandles = 0;
	char error[256];
	if ( !app || !app->contentManifestReceived ) return qtrue;
	if ( app->contentScopeId == FS_MOUNT_SCOPE_GLOBAL ) return qfalse;
	for ( size_t i = 0; i < app->contentManifestCount; ++i ) {
		const wiredPackageManifest_t *manifest = &app->contentManifests[i];
		fsMountRole_t role = CL_PackageMountRole( manifest->role );
		/* Every mounted managed archive is verified and role-tagged. Server and
		 * toolchain packages remain staged only while legacy sv_paks compatibility
		 * requires them; the client scope denies those roles and shadows their
		 * global duplicate without a read-path scan. */
		if ( role == FS_MOUNT_ROLE_GLOBAL ) continue;
		for ( size_t f = 0; f < manifest->fileCount; ++f ) {
			const wiredPackageFile_t *file = &manifest->files[f];
			if ( !CL_IsPackageArchivePath( file->path ) ) continue;
			if ( receiptCount == ARRAY_LEN( receipts ) ) {
				Com_Log( SEV_ERROR, LOG_CH(ch_client), "content receipt archive bound exceeded\n" );
				return qfalse;
			}
			receipts[receiptCount].archivePath = file->path;
			receipts[receiptCount].sha256 = file->sha256;
			receipts[receiptCount].size = file->size;
			receipts[receiptCount].role = role;
			receipts[receiptCount].clientApproved = role == FS_MOUNT_ROLE_RUNTIME
				|| role == FS_MOUNT_ROLE_CLIENT || role == FS_MOUNT_ROLE_SHARED
				|| role == FS_MOUNT_ROLE_COSMETIC;
			receiptCount++;
		}
	}
	if ( !FS_ApplyScopePackageReceipts( app->contentScopeId, receipts, receiptCount,
		approvedChecksums, ARRAY_LEN( approvedChecksums ), &approvedCount,
		&archiveCount, error, sizeof( error ) ) ) {
		Com_Log( SEV_ERROR, LOG_CH(ch_client), "content receipt rejected: %s\n", error );
		return qfalse;
	}
	if ( archiveCount != receiptCount ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"content receipt verified: %zu/%zu archive identity(s); legacy archives keep compatibility pure policy\n",
			receiptCount, archiveCount );
		return qtrue;
	}
	policy.approvedChecksums = approvedChecksums;
	policy.approvedChecksumCount = approvedCount;
	policy.denyLoose = qtrue;
	if ( FS_SetScopePurePolicy( app->contentScopeId, &policy, &liveHandles ) != FS_MOUNT_OK ) {
		Com_Log( SEV_ERROR, LOG_CH(ch_client),
			"content receipt pure policy failed scope=%u live_handles=%u\n",
			(unsigned)app->contentScopeId, liveHandles );
		return qfalse;
	}
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"content receipt enforced: %zu role-approved archive(s), loose denied\n", approvedCount );
	return qtrue;
}

qboolean CL_ConfigureContentScope( clientApp_t *app, const char *gameDir ) {
	const char *effectiveGameDir;
	if ( !app || !gameDir || FS_InvalidGameDir( gameDir ) ) return qfalse;
	effectiveGameDir = gameDir[0] ? gameDir : BASEGAME;
	if ( app->contentScopeId != FS_MOUNT_SCOPE_GLOBAL
			&& !Q_stricmp( app->contentGameDir, effectiveGameDir ) ) {
		return qtrue;
	}
	if ( app->contentScopeId != FS_MOUNT_SCOPE_GLOBAL ) {
		if ( !CL_UnmountContentLayers( app ) ) return qfalse;
		(void)Cvar_UnsetScope( (cvarScopeId_t)app->contentScopeId );
	}
	app->contentScopeId = CL_AllocateContentScopeId();
	Q_strncpyz( app->contentGameDir, effectiveGameDir, sizeof( app->contentGameDir ) );
	if ( !CL_MountContentLayers( app, (int)(app - clientApps) ) ) {
		app->contentGameDir[0] = '\0';
		(void)Cvar_UnsetScope( (cvarScopeId_t)app->contentScopeId );
		app->contentScopeId = FS_MOUNT_SCOPE_GLOBAL;
		return qfalse;
	}
	return qtrue;
}

qboolean CL_RefreshContentScope( clientApp_t *app ) {
	if ( !app || app->contentScopeId == FS_MOUNT_SCOPE_GLOBAL ) return qfalse;
	if ( !app->contentGameDir[0] ) return qtrue;
	if ( !CL_UnmountContentLayers( app ) ) return qfalse;
	return CL_MountContentLayers( app, (int)(app - clientApps) );
}

static void CL_QueueErrorPopup( clientApp_t *app, const char *title,
		const char *message, qboolean retryable ) {
	if ( !app || !message || !message[0] ) return;
	Q_strncpyz( app->pendingErrorTitle,
		title && title[0] ? title : "Error", sizeof( app->pendingErrorTitle ) );
	Q_strncpyz( app->pendingErrorMessage, message,
		sizeof( app->pendingErrorMessage ) );
	app->pendingErrorRetryable = retryable;
}

qboolean CL_DeferLoadingErrorPopup( clientApp_t *app, const char *message ) {
	/* Dialog state is host-screen state. Background apps must never overwrite
	 * the focused app's UI, and active-play drops retain their existing policy. */
	if ( !app || app != clientActiveApp
			|| app->state <= CA_DISCONNECTED || app->state >= CA_ACTIVE
			|| !message || !message[0] ) {
		return qfalse;
	}
	CL_QueueErrorPopup( app, "Loading Failed", message, qfalse );
	Com_Log( SEV_WARN, LOG_CH(ch_client),
		"Deferred loading error popup state=%d message=%s\n",
		(int)app->state, message );
	return qtrue;
}

static qboolean CL_ReleaseContentScope( clientApp_t *app ) {
	unsigned removed;
	if ( !app || app->contentScopeId == FS_MOUNT_SCOPE_GLOBAL ) return qtrue;
	if ( !CL_UnmountContentLayers( app ) ) {
		/* The receipt remains attached to app and is retryable. This is an
		 * owned live scope, not forgotten memory, and prevents a racing handle
		 * from becoming a use-after-free. */
		return qfalse;
	}
	removed = Cvar_UnsetScope( (cvarScopeId_t)app->contentScopeId );
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"content-scope released scope=%u cvars=%u\n",
		(unsigned)app->contentScopeId, removed );
	app->contentScopeId = FS_MOUNT_SCOPE_GLOBAL;
	app->localMod = qfalse;
	app->contentGameDir[0] = '\0';
	return qtrue;
}


/*
=====================
CL_Disconnect

Called when a connection, demo, or cinematic is being terminated.
Goes from a connected state to either a menu state or a console state
Sends a disconnect message to the server
This is also called on Com_Error and Com_Quit, so it shouldn't cause any errors
=====================
*/
qboolean CL_Disconnect( clientApp_t *app, qboolean showMainMenu ) {
	qboolean cl_restarted = qfalse;
	// Host-global singletons (the screen, audio, key, UI, FS-pure-pak, and
	// loading-screen state are single per process) belong to the input-focused
	// app; a non-focused app's disconnect tears down only its own connection.
	qboolean isFocused = ( app == clientActiveApp );

	// A recoverable CM error can unwind past a scoped prediction query.
	CM_BindWorld( NULL );

	// A generic parser failure can leave CL_ReadDemoMessage through the outer
	// per-app error boundary instead of its narrow semantic-payload boundary.
	// Invalidate that stack-owned jump target before every disconnect exit,
	// including uninitialised and re-entrant teardown paths.
	app->demoMessageAbortArmed = qfalse;
	app->demoMessageAbortCommand = -1;
	app->demoMessageAbortKind = DEMO_MESSAGE_ABORT_NONE;
	app->demoMessageAbortDetail = -1;
	CL_ClearDemoReadFault( app );

	if ( !com_cl_running || !com_cl_running->integer ) {
		return cl_restarted;
	}

	// Reentry guard is per-app (was a single process-wide static) so a 2nd
	// app's disconnect does not block the host's, or vice-versa.
	if ( app->disconnecting ) {
		return cl_restarted;
	}

	app->disconnecting = qtrue;

	// Cancel any in-flight chunked-load state machine. If
	// CL_InitCGame in CL_DownloadsComplete_Tick's P2/P3 phase longjmp'd
	// out via Com_Error (e.g. a CG_INIT asset failure), the jump skipped
	// the phase -> DLC_P4_FINALIZE advance, leaving app->dlcomplete.phase
	// stuck at P2/P3. Without this reset CL_DownloadsComplete_Tick would
	// re-fire that failed phase every Com_Frame forever — the empty-
	// mapname CL_InitCGame loop. Any disconnect (error recovery or user)
	// is an unconditional abort of the load.
	app->dlcomplete.phase = DLC_IDLE;

	// Stop demo recording
	if ( app->clc.demorecording ) {
		CL_StopRecord_f();
	}

	// Stop demo playback
	if ( app->clc.demofile != FS_INVALID_HANDLE ) {
		FS_FCloseFile( app->clc.demofile );
		app->clc.demofile = FS_INVALID_HANDLE;
	}

	// Finish downloads
	if ( app->clc.download != FS_INVALID_HANDLE ) {
		FS_FCloseFile( app->clc.download );
		app->clc.download = FS_INVALID_HANDLE;
	}
	*app->clc.downloadTempName = *app->clc.downloadName = '\0';
	if ( isFocused ) {
		Cvar_Set( "cl_downloadName", "" );
	}

	// Stop recording any video (host screen)
	if ( isFocused && CL_VideoRecording() ) {
		// Finish rendering current frame
		cls.framecount++;
		SCR_UpdateScreen();
		CL_CloseAVI( qfalse );
	}

	if ( app == clientActiveApp ) wired_close_views( qfalse );
	if ( app == &clientApps[inputSlot] ) wired_focus( CL_ActiveCgameInstance() );
	if ( app->residentCgame ) {
		// do that right after we rendered last video frame
		CL_ShutdownCGame( app );
	} else if ( app->collision ) {
		CL_ShutdownCGameLevel( app );
		Level_Reset( &app->memory );
	}

	if ( isFocused ) {
		SCR_StopCinematic();
		S_StopAllSounds();
		Key_ClearStates();

		if ( UI_VM_ACTIVE && showMainMenu ) {
			UI_CALL_SET_ACTIVE( UIMENU_NONE );
		}

		// Remove pure paks (host FS pure/referenced-pak state)
		FS_PureServerSetLoadedPaks( "", "" );
		FS_PureServerSetReferencedPaks( "", "" );

		FS_ClearPakReferences( FS_GENERAL_REF | FS_UI_REF | FS_CGAME_REF );
	}

	// send a disconnect message to the server
	// send it a few times in case one is dropped
	if ( app->state >= CA_CONNECTED && app->state != CA_CINEMATIC && !app->clc.demoplaying ) {
		CL_AddReliableCommand( app, "disconnect", qtrue );
		CL_WritePacket( app, 2 );
	}

	CL_ClearState( app );
	if ( isFocused ) {
		memset( &cl_loadProgress, 0, sizeof( cl_loadProgress ) );
		CL_ResetLoadingScreenState();
		CL_ClearMapInfo();
		CL_ClearMapPreview();
	}

	// wipe the client connection
	// Tear down client QUIC connection before wiping app->clc
	Com_Log( SEV_INFO, LOG_CH(ch_client), "*** CL_Disconnect: state=%d showMainMenu=%d initialized=%d ***\n",
		(int)app->state, (int)showMainMenu,
		(int)( transport && transport->is_connecting && transport->is_connecting() ) );
	// A secondary instance without a handle must never disconnect the integrated client.
	{
		conn_handle_t disc = app->clc.quic_conn != CONN_INVALID
			? app->clc.quic_conn : CONN_CLIENT_QUIC;
		if ( (app == clientActiveApp || app->clc.quic_conn != CONN_INVALID) &&
			 !app->clc.demoplaying && transport_for_handle( disc )->disconnect )
			transport_for_handle( disc )->disconnect( disc, "client disconnect" );
	}

	Q_SecureZeroMemory( &app->clc.joinAttempt, sizeof( app->clc.joinAttempt ) );
	CL_ClearConnection( app );
	app->clc.wiredRconChallenge[0] = '\0';

	CL_SetState( app, CA_DISCONNECTED );

	if ( isFocused ) {
		// not connected to a pure server anymore
		cl_connectedToPureServer = 0;

		CL_UpdateGUID( NULL, 0 );
	}

	// Remove only this app's cgame commands (owner = its cgame VM handle). By
	// this point the CL_ShutdownCGame above already swept + NULL'd app->cgvm, so
	// this matches nothing (a NULL owner matches no command) — an intentional,
	// safe no-op kept for symmetry. Self-scopes by owner; runs unconditionally.
	Cmd_RemoveCgameCommandsByOwner( app->cgvm );

	/* VM and file handles are closed above. Retire exactly this connection's
	 * cvars and mount layers; never restart the process-wide filesystem. */
	CL_ClearContentManifestReceipt( app );
	(void)CL_ReleaseContentScope( app );

	if ( app->viewClient && app->runtime != WIRED_RUNTIME_GAME ) {
#if FEAT_WIRED_UI
		wired_window_reset();
#endif
		app->viewClient = qfalse;
		wired_manage_app( (int)(app - clientApps), WIRED_RETIRE );
	}
	app->disconnecting = qfalse;

#ifndef HEADLESS
	// Plan C hook: surface any ERR_DROP error as a Wired UI dialog.
	// Four guards prevent reentry and false positives:
	//   showMainMenu  — only when we are going back to the menu, not during
	//                   silent disconnects (map change, demo end, etc.)
	//   cls.uiStarted — UI must be running (early-boot disconnects skip this)
	//   !com_errorEntered — ERR_DROP longjmp is still in progress when this
	//                       is set; calling into UI would crash mid-teardown
	//   com_errorMessage  — nothing to show if there's no error text
	// Host-screen dialog — focused app only.
	if ( isFocused ) {
		const char *errMsg = Cvar_VariableString( "com_errorMessage" );
		if ( showMainMenu
		  && cls.uiStarted
		  && !com_errorEntered
		  && errMsg && errMsg[0] ) {
			CL_WiredUI_ShowError( "Disconnected", errMsg, qtrue );
		}
	}
#endif

	return cl_restarted;
}


/*
===================
CL_ForwardCommandToServer

adds the current command line as a clientCommand
things like godmode, noclip, etc, are commands directed to the server,
so when they are typed in at the console, they will need to be forwarded.
===================
*/
// The selected game can receive console requests before its cgame VM exists.
static clientApp_t *wired_console_game( void ) {
#if FEAT_WIRED_UI
	clientApp_t *app = wired_app_resolve( wired_foreground );
	if ( app && app->runtime == WIRED_RUNTIME_GAME ) return app;
#endif
	return clientActiveApp;
}

void CL_ForwardCommandToServer( const char *string ) {
	clientApp_t *app = wired_console_game();
	const char *cmd = Cmd_Argv( 0 );

	// ignore key up commands
	if ( cmd[0] == '-' ) {
		return;
	}

	// no userinfo updates from command line
	if ( !strcmp( cmd, "userinfo" ) ) {
		return;
	}

	if ( app->clc.demoplaying || app->state < CA_CONNECTED || cmd[0] == '+' ) {
#if FEAT_WIRED_UI
		/* source-attribution: when a wmenu/whud parse is
		 * underway, the unknown command almost certainly came from a
		 * parser fallthrough (botlib PC consumes a keyword the parser
		 * doesn't recognise, then unmatched data lands here via
		 * Cbuf_ExecuteText). Annotate with file + line + menu so the
		 * cause is one log line away. */
		const char *parseFile = WiredUI_ParseContextFile();
		if ( parseFile ) {
			const char *parseMenu = WiredUI_ParseContextMenu();
			const char *parseItem = WiredUI_ParseContextItem();
			int         parseLine = WiredUI_ParseContextLine();
			Com_Log( SEV_INFO, LOG_CH(ch_client),
				"Unknown command \"%s" S_COLOR_WHITE "\" "
				"(leaked from parsing %s line %d, menu '%s'%s%s%s)\n",
				cmd,
				parseFile, parseLine,
				( parseMenu && parseMenu[0] ) ? parseMenu : "(pre-name)",
				parseItem ? ", item '" : "",
				parseItem ? parseItem : "",
				parseItem ? "'" : "" );
		} else
#endif
		{
			Com_Log( SEV_INFO, LOG_CH(ch_client), "Unknown command \"%s" S_COLOR_WHITE "\"\n", cmd );
		}
		return;
	}

	if ( Cmd_Argc() > 1 ) {
		CL_AddReliableCommand( app, string, qfalse );
	} else {
		CL_AddReliableCommand( app, cmd, qfalse );
	}
}


/*
======================================================================

CONSOLE COMMANDS

======================================================================
*/

/*
==================
CL_ForwardToServer_f
==================
*/
static void CL_ForwardToServer_f( void ) {
	clientApp_t *app = wired_console_game();
	if ( app->state != CA_ACTIVE || app->clc.demoplaying ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Not connected to a server.\n");
		return;
	}

	if ( Cmd_Argc() <= 1 || strcmp( Cmd_Argv( 1 ), "userinfo" ) == 0 )
		return;

	// don't forward the first argument
	CL_AddReliableCommand( app, Cmd_ArgsFrom( 1 ), qfalse );
}

static void CL_RconLogin_f( void ) {
	if ( Cmd_Argc() > 1 ) {
		Cvar_Set( "cl_wiredRconPassword", Cmd_Argv( 1 ) );
	}

	if ( !cl_wiredRconPassword ) {
		static const cvarDesc_t d = CVAR_STRING( "cl_wiredRconPassword", "", CVAR_TEMP,
			"Wired RCON password used for challenge-response authentication." );
		cl_wiredRconPassword = Cvar_Register( &d );
	}

	if ( !cl_wiredRconPassword->string[0] ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Usage: rcon_login <password>\n" );
		return;
	}

	if ( clientActiveApp->clc.serverAddress.type == NA_BAD ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Not connected to a server.\n" );
		return;
	}

	clientActiveApp->clc.wiredRconAuthed = qfalse;
	clientActiveApp->clc.wiredRconHasChallenge = qfalse;
	clientActiveApp->clc.wiredRconChallenge[0] = '\0';
	clientActiveApp->clc.wiredRconAddress = clientActiveApp->clc.serverAddress;

	NET_OutOfBandPrint( NS_CLIENT, &clientActiveApp->clc.serverAddress, "rcon_auth" );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "Wired RCON: requesting challenge...\n" );
}

static void CL_Rcon_f( void ) {
	char cmd[2048];

	if ( Cmd_Argc() < 2 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Usage: rcon <lua code>\n" );
		return;
	}

	if ( Cmd_Argc() >= 2 && !Q_stricmp( Cmd_Argv( 1 ), "login" ) ) {
		if ( Cmd_Argc() >= 3 ) {
			Cbuf_AddText( va( "rcon_login %s\n", Cmd_Argv( 2 ) ) );
		} else {
			Cbuf_AddText( "rcon_login\n" );
		}
		return;
	}

	if ( !clientActiveApp->clc.wiredRconAuthed ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Plaintext rcon disabled. Use rcon_login.\n" );
		return;
	}

	Com_sprintf( cmd, sizeof( cmd ), "rcon %s", Cmd_ArgsFrom( 1 ) );
	NET_OutOfBandPrint( NS_CLIENT, &clientActiveApp->clc.wiredRconAddress, "%s", cmd );
}


/*
==================
CL_Pause_f

`pause [0|1]`: the single-player pause the in-game menu sets, without the menu. Game time stops (the server runs no game
frames, the cgame time holds) while frames keep rendering, so a test can capture one frozen moment with different render
settings in the same process. Cheat-only: it exists for tests, and the server still refuses to pause with a second client.
==================
*/
static void CL_Pause_f( void ) {
	const char *value;
	if ( !com_sv_running->integer || clientActiveApp->state != CA_ACTIVE ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client), "pause: only in an active local game\n" );
		return;
	}
	if ( !Cvar_VariableIntegerValue( "sv_cheats" ) ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client), "pause: needs sv_cheats 1\n" );
		return;
	}
	if ( Cmd_Argc() > 1 ) {
		value = atoi( Cmd_Argv( 1 ) ) ? "1" : "0";
	} else {
		value = cl_paused->integer ? "0" : "1";
	}
	Cvar_Set( "cl_paused", value );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "pause: %s\n", value[0] == '1' ? "on" : "off" );
}


#ifndef __EMSCRIPTEN__
static void wired_connect_game( clientApp_t *app, const char *host, const netadr_t *addr );
#endif

/*
==================
CL_Disconnect_f
==================
*/
void CL_Disconnect_f( void ) {
	clientApp_t *app = wired_console_game();
	if ( app != clientActiveApp ) {
		if ( !app->cgvm || !app->cgvm->callLevel ) CL_Disconnect( app, qfalse );
		return;
	}
	SCR_StopCinematic();
	if ( clientActiveApp->state != CA_DISCONNECTED && clientActiveApp->state != CA_CINEMATIC ) {
		if ( clientActiveApp->cgvm && clientActiveApp->cgvm->callLevel ) {
			Com_Terminate( TERM_CLIENT_LEAVE, "Disconnected from server" );
		} else {
			// clear any previous "server full" type messages
			clientActiveApp->clc.serverMessage[0] = '\0';
			// Disconnect is CLIENT-ONLY. A running local server is left
			// up (sv_running stays 1) — use 'stopserver' to stop it.
			Com_Log( SEV_INFO, LOG_CH(ch_client), "Disconnected from %s\n", clientActiveApp->servername );
			Com_ClearLastError();
			if ( !CL_Disconnect( clientActiveApp, qfalse ) ) { // restart client if not done already
				CL_FlushMemory();
			}
			if ( UI_VM_ACTIVE ) {
				UI_CALL_SET_ACTIVE( UIMENU_MAIN );
			}
		}
	}
}


/*
================
CL_Reconnect_f
================
*/
static void CL_Reconnect_f( void ) {
	clientApp_t *app = wired_console_game();
	const char *target = app->servername;
	if ( target[0] == '\0' || Q_stricmp( target, "localhost" ) == 0 )
		return;
#ifndef __EMSCRIPTEN__
	// Resolve while the caller still owns focus. A queued connect could
	// otherwise run after app_focus or after this instance has been closed.
	char normalized[sizeof(app->servername)];
	netadr_t addr;
	if ( CL_NormalizeServerAddress( target, NA_UNSPEC, normalized, sizeof(normalized), &addr ) )
		wired_connect_game( app, normalized, &addr );
#else
	Cbuf_AddText( va( "connect %s\n", target ) );
#endif
}

const char *CL_ReconnectTarget( void ) {
	return clientActiveApp->servername;
}


/*
================
CL_SpawnHeadlessApp_f

Spawn a runtime-headless same-process client (an additional app slot) over the
in-memory backend — a real, game-visible, kickable bot/MCP client that skips the
render path and the cgame VM at runtime. (This is a runtime mode of a normal
client, not a -DHEADLESS compile, which cannot coexist with the host in one
process.)

With a local server running, WN_ConnectApp connects a free secondary slot.
CL_Frame acknowledges its traffic, primes it after the gamestate arrives and
sends READY. CL_DriveHeadlessApp advances it to CA_ACTIVE on the first usable
snapshot. The focused client keeps its own input and rendering path.
================
*/
static wired_app_token_t failedView;
static char failedViewMessage[128];

static void wired_peer_failed( clientApp_t *app, const char *message ) {
	cl_frameApp = clientActiveApp;
	VM_Forced_Unload_Start();
	CL_Disconnect( app, qfalse );
	VM_Forced_Unload_Done();
	if ( app != clientActiveApp && re.SelectWorld ) re.SelectWorld( (int)( clientActiveApp - clientApps ) );
#if FEAT_WIRED_UI
	if ( app == clientActiveApp ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client), "Application %s disconnected: %s\n", app->appId, message );
		if ( wired_app_resolve( wired_foreground ) == app ) wired_select_ui( wired_first_canvas( NULL ) );
	} else wired_window_error( message );
#endif
	Com_ClearLastError();
}

// Time advancement can also enter the VM, before a renderer frame exists.
#if FEAT_WIRED_UI
static void wired_advance_game( clientApp_t *app ) {
	jmp_buf recovery;
	if ( Q_setjmp( recovery ) ) {
		wired_view_abort = NULL;
		wired_peer_failed( app, com_errorMessage );
		return;
	}
	wired_view_abort = &recovery;
	CL_SetCGameTime( app );
	wired_view_abort = NULL;
}
#endif

void wired_finish_view_frame( void ) {
	if ( failedView.generation ) {
		clientApp_t *app = wired_app_resolve( failedView );
		failedView.generation = 0;
		if ( app ) wired_peer_failed( app, failedViewMessage );
	}
}

// A compositor callback occurs after the per-client service loop returned.
// Arm a fresh recovery point for this synchronous VM entry.
void wired_render_peer( clientApp_t *app, int key, int x, int y, int w, int h ) {
	if ( failedView.generation || app->lifecycle != WIRED_APP_RUNNING ) return;
	wired_app_token_t owner = wired_level_token( app );
	jmp_buf recovery;
	cl_frameApp = app;
	if ( Q_setjmp( recovery ) ) {
		wired_view_abort = NULL;
		wired_clear_view_clip();
		cl_frameApp = clientActiveApp;
		failedView = owner;
		Q_strncpyz( failedViewMessage, com_errorMessage, sizeof( failedViewMessage ) );
		return;
	}
	wired_view_abort = &recovery;
	CL_RenderCGameViewport( app->cgvm, key, x, y, w, h );
	wired_view_abort = NULL;
	cl_frameApp = clientActiveApp;
}

// Local network viewers follow the listen server. Recordings own their timeline.
static void wired_close_views( qboolean includeDemos ) {
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *app = &clientApps[i];
		if ( app->viewClient && app->runtime != WIRED_RUNTIME_GAME && ( includeDemos || !app->clc.demoplaying ) )
			CL_Disconnect( app, qfalse );
	}
}

static void wired_close_view_f( void ) {
	if ( Cmd_Argc() == 1 ) {
		wired_close_views( qtrue );
		return;
	}
	const char *arg = Cmd_Argv(1);
	if ( Cmd_Argc() != 2 || !arg[0] || arg[1] || arg[0] < '0' ||
			arg[0] - '0' >= MAX_LOCAL_CGAME_VMS ) return;
	clientApp_t *app = &clientApps[arg[0] - '0'];
	if ( app->viewClient && app->runtime != WIRED_RUNTIME_GAME ) CL_Disconnect( app, qfalse );
}

static void CL_SpawnHeadlessApp_f( void ) {
	qboolean demo = !Q_stricmp( Cmd_Argv( 0 ), "view_demo" );
	qboolean view = demo || !Q_stricmp( Cmd_Argv( 0 ), "spawn_view_client" );
	if ( view && ( !Cvar_VariableIntegerValue( "vm_cgame" ) ||
			( clientActiveApp->cgvm && clientActiveApp->cgvm->dllHandle ) ||
			( !demo && clientActiveApp->state != CA_ACTIVE ) ) ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client), "Views require WASM and live viewers require an active host.\n" );
		return;
	}
	int          slot;
	clientApp_t *app;
	char         info[MAX_INFO_STRING];
	conn_handle_t handle;

	if ( !demo && ( !com_sv_running || !com_sv_running->integer ) ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"spawn_headless_client: requires a running local server.\n" );
		return;
	}

	for ( slot = 0; slot < MAX_LOCAL_CGAME_VMS; slot++ ) {
		if ( &clientApps[slot] != clientActiveApp && clientApps[slot].state <= CA_DISCONNECTED &&
				clientApps[slot].runtime == WIRED_RUNTIME_SESSION )
			break;
	}
	if ( slot >= MAX_LOCAL_CGAME_VMS ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"spawn_headless_client: no free client slot.\n" );
		return;
	}
	app = &clientApps[slot];
	if ( demo ) {
		char path[MAX_QPATH];
		fileHandle_t file;
		const char *name = Cmd_Argv( 1 );
		if ( Cmd_Argc() != 2 || !*name || strlen( name ) + 16 >= sizeof(path)
				|| strpbrk( name, "/\\:" ) || strstr( name, ".." ) ) {
			Com_Log( SEV_WARN, LOG_CH(ch_client), "view_demo requires a local recording name without extension.\n" );
			return;
		}
		CL_InitAppMemory( app, slot );
		CL_ClearConnection( app );
		CL_ClearState( app );
		app->viewClient = qtrue;
		if ( !CL_ConfigureContentScope( app, clientActiveApp->contentGameDir ) ||
				CL_WalkDemoExt( name, path, sizeof( path ), &file, app->contentScopeId ) < 0 ) {
			CL_Disconnect( app, qfalse );
			return;
		}
		app->clc.demofile = file;
		app->clc.demoplaying = qtrue;
		app->connectionGeneration = CL_NextConnectionGeneration();
		Q_strncpyz( app->clc.demoName, name, sizeof( app->clc.demoName ) );
		CL_SetState( app, CA_CONNECTED );
		return;
	}

	CL_InitAppMemory( app, slot );
	/* Minimal userinfo for the local client. */
	info[0] = '\0';
	Info_SetValueForKey_s( info, MAX_INFO_STRING, "name", view ? "viewer" : "headless" );
	Info_SetValueForKey_s( info, MAX_INFO_STRING, "rate", "25000" );
	Info_SetValueForKey_s( info, MAX_INFO_STRING, "snaps", "20" );

	/* Connect over the in-memory backend (no picoquic, no UDP). Returns the
	 * client-end handle; the server admits this as a normal kickable client in a
	 * slot>0 (it is not the un-kickable host). */
	handle = WN_ConnectApp( wired_transport_slot( slot ), info );
	if ( handle == CONN_INVALID ) {
		wired_manage_app( slot, WIRED_RETIRE );
		Com_Log( SEV_WARN, LOG_CH(ch_client),
			"spawn_headless_client: WN_ConnectApp(%d) failed.\n", slot );
		return;
	}

	CL_ClearConnection( app );
	memset( &app->cl, 0, sizeof( app->cl ) );
	app->clc.quic_conn = handle;
	app->connectionGeneration = CL_NextConnectionGeneration();
	app->cgvm = NULL;
	app->viewClient = view;
	Q_strncpyz( app->servername, "localhost", sizeof( app->servername ) );
	CL_SetState( app, CA_CONNECTING );

	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"spawn_headless_client: client slot %d connecting (handle %llu); gamestate "
		"ingest + prime + ready run from the per-frame drive.\n",
		slot, (unsigned long long)handle );
}


/*
================
CL_NormalizeServerAddress

Validates one console-safe server-address token, resolves it once, and returns
the canonical numeric address consumed by every UI/console connect path.  The
lexical gate runs before NET_StringToAdr so command separators, quoting,
whitespace, control bytes, and malformed ports never reach either DNS or the
command buffer.
================
*/
qboolean CL_NormalizeServerAddress( const char *input, netadrtype_t family,
	char *normalized, int normalizedSize, netadr_t *address ) {
	char token[sizeof( clientActiveApp->servername )];
	const char *start;
	const char *end;
	const char *port = NULL;
	int colonCount = 0;
	int length;
	netadr_t resolved;

	if ( !input || !normalized || normalizedSize < 1 ) return qfalse;
	normalized[0] = '\0';

	start = input;
	while ( *start == ' ' || *start == '\t' ) start++;
	end = start + strlen( start );
	while ( end > start && ( end[-1] == ' ' || end[-1] == '\t' ) ) end--;
	length = (int)( end - start );
	if ( length <= 0 || length >= (int)sizeof( token ) ) return qfalse;

	for ( int i = 0; i < length; i++ ) {
		const unsigned char ch = (unsigned char)start[i];
		if ( ch >= 'A' && ch <= 'Z' ) continue;
		if ( ch >= 'a' && ch <= 'z' ) continue;
		if ( ch >= '0' && ch <= '9' ) continue;
		if ( ch == '.' || ch == '_' || ch == '-' || ch == ':' ||
		     ch == '[' || ch == ']' || ch == '%' ) continue;
		return qfalse;
	}

	memcpy( token, start, (size_t)length );
	token[length] = '\0';
	for ( int i = 0; i < length; i++ ) {
		if ( token[i] == ':' ) colonCount++;
	}

	if ( token[0] == '[' ) {
		char *close = strchr( token + 1, ']' );
		if ( !close || close == token + 1 || strchr( close + 1, ']' ) ||
		     strchr( token + 1, '[' ) ) return qfalse;
		if ( close[1] ) {
			if ( close[1] != ':' || !close[2] ) return qfalse;
			port = close + 2;
		}
	} else {
		if ( strchr( token, '[' ) || strchr( token, ']' ) ) return qfalse;
		if ( colonCount == 1 ) {
			char *separator = strchr( token, ':' );
			if ( separator == token || !separator[1] ) return qfalse;
			port = separator + 1;
		}
	}

	if ( port ) {
		char *parseEnd = NULL;
		long value;
		for ( const char *p = port; *p; p++ ) {
			if ( *p < '0' || *p > '9' ) return qfalse;
		}
		value = strtol( port, &parseEnd, 10 );
		if ( !parseEnd || *parseEnd || value < 1 || value > 65535 ) return qfalse;
	}

	if ( !NET_StringToAdr( token, &resolved, family ) || resolved.type == NA_BAD ) {
		return qfalse;
	}
	if ( resolved.port == 0 ) resolved.port = BigShort( PORT_SERVER );

	if ( resolved.type == NA_LOOPBACK ) {
		Q_strncpyz( normalized, "localhost", normalizedSize );
	} else {
		Q_strncpyz( normalized, NET_AdrToStringwPort( &resolved ), normalizedSize );
	}
	if ( !normalized[0] ) return qfalse;
	if ( address ) *address = resolved;
	return qtrue;
}


/* Begin a connection from already-normalized, already-resolved authority.
 * Browser callers enter through CL_ConnectBrowserServer; console callers are
 * normalized by CL_Connect_f below. */
static qboolean CL_BeginResolvedConnect( const char *server, const netadr_t *resolved,
	qboolean browserOrigin, const char *joinPassword, int selectionGeneration ) {
	netadr_t addr;
	if ( !server || !server[0] || !resolved || resolved->type == NA_BAD ) {
		return qfalse;
	}
	if ( !wired_ensure_game() ) return qfalse;
	addr = *resolved;

	// if running a local server, kill it
	if ( com_sv_running->integer && addr.type == NA_LOOPBACK ) {
		SV_Shutdown( "Server quit" );
	}

	// make sure a local server is killed
	Cvar_Set( "sv_killserver", "1" );
	SV_Frame( 0 );

	CL_Disconnect( clientActiveApp, qtrue );
	// (Console close is delegated to the CA_CONNECTING transition below via
	//  CL_OnClientStateChanged — \connect is a connection, not a UI action. This
	//  also fixes the old asymmetry where this bare Con_Close ignored attract.)

	Q_strncpyz( clientActiveApp->servername, server, sizeof( clientActiveApp->servername ) );
	clientActiveApp->clc.serverMessage[0] = '\0';
	if ( browserOrigin ) {
		clientActiveApp->clc.joinAttempt.browserOrigin = qtrue;
		clientActiveApp->clc.joinAttempt.selectionGeneration = selectionGeneration;
		Q_strncpyz( clientActiveApp->clc.joinAttempt.target, server,
			sizeof( clientActiveApp->clc.joinAttempt.target ) );
		if ( joinPassword && joinPassword[0] ) {
			Q_strncpyz( clientActiveApp->clc.joinAttempt.joinPassword, joinPassword,
				sizeof( clientActiveApp->clc.joinAttempt.joinPassword ) );
			clientActiveApp->clc.joinAttempt.credentialPending = qtrue;
		}
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Browser connect attempt armed target=%s selection_generation=%d credential_present=%d\n",
			server, selectionGeneration,
			clientActiveApp->clc.joinAttempt.credentialPending ? 1 : 0 );
	}

	// copy resolved address
	clientActiveApp->clc.serverAddress = addr;

	if (clientActiveApp->clc.serverAddress.port == 0) {
		clientActiveApp->clc.serverAddress.port = BigShort( PORT_SERVER );
	}

	const char *serverString = NET_AdrToStringwPort( &clientActiveApp->clc.serverAddress );

	Com_Log( SEV_INFO, LOG_CH(ch_client), "%s resolved to %s\n", clientActiveApp->servername, serverString );

	if ( cl_guidServerUniq->integer )
		CL_UpdateGUID( serverString, strlen( serverString ) );
	else
		CL_UpdateGUID( NULL, 0 );

	// QUIC handles auth via TLS; LAN no longer needs the UDP challenge round-trip.
	CL_SetState( clientActiveApp, CA_CONNECTING );
	WiredUI_SetLoadingMenu( "ui/connect.wui" );  // state→named-UI: show connect
	Com_RandomBytes( (byte*)&clientActiveApp->clc.challenge, sizeof( clientActiveApp->clc.challenge ) );

	Key_SetCatcher( 0 );
	clientActiveApp->clc.connectTime = cls.realtime - RECONNECT_TIMEOUT; // CL_CheckForResend() will fire immediately
	clientActiveApp->clc.connectPacketCount = 0;

	// server connection string
	Cvar_Set( "cl_currentServerAddress", server );
	return qtrue;
}

qboolean CL_ConnectBrowserServer( const char *target, const netadr_t *address,
	const char *joinPassword, int selectionGeneration ) {
	char secret[33];
	char normalized[sizeof( clientActiveApp->servername )];
	netadr_t resolved;
	qboolean result;

	memset( secret, 0, sizeof( secret ) );
	if ( joinPassword && joinPassword[0] ) {
		if ( strlen( joinPassword ) > 32 || !Info_ValidateKeyValue( joinPassword ) ) {
			Q_SecureZeroMemory( secret, sizeof( secret ) );
			return qfalse;
		}
		Q_strncpyz( secret, joinPassword, sizeof( secret ) );
	}
	/* Treat the typed address as corroborating evidence, not authority. Resolve
	 * the canonical target again at the CL boundary and require an exact
	 * address+port match before copying anything into connection state. */
	if ( !address || !CL_NormalizeServerAddress( target, NA_UNSPEC, normalized,
		sizeof( normalized ), &resolved ) || !NET_CompareAdr( &resolved, address ) ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client),
			"Browser connect refused stage=target-revalidation address_match=0\n" );
		Q_SecureZeroMemory( secret, sizeof( secret ) );
		return qfalse;
	}
	result = CL_BeginResolvedConnect( normalized, &resolved, qtrue, secret,
		selectionGeneration );
	Q_SecureZeroMemory( secret, sizeof( secret ) );
	return result;
}

/*
================
CL_Connect_f
================
*/
static void CL_Connect_f( void ) {
	int argc = Cmd_Argc();
	netadrtype_t family = NA_UNSPEC;
	const char *server;
	char buffer[ sizeof( clientActiveApp->servername ) ];
	char normalized[sizeof( clientActiveApp->servername )];
	netadr_t addr;
	int len;

	if ( argc != 2 && argc != 3 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "usage: connect [-4|-6] <server>\n");
		return;
	}
	if ( argc == 2 ) {
		server = Cmd_Argv(1);
	} else {
		if ( !strcmp( Cmd_Argv(1), "-4" ) ) {
			family = NA_IP;
#if FEAT_IPV6
		} else if ( !strcmp( Cmd_Argv(1), "-6" ) ) {
			family = NA_IP6;
#endif
		} else {
			COM_WARN( LOG_CH(ch_client), "warning: only -4 or -6 as address type understood.\n" );
			return;
		}
		server = Cmd_Argv(2);
	}

	Q_strncpyz( buffer, server, sizeof( buffer ) );
	len = (int)strlen( buffer );
	if ( len <= 0 ) return;
	if ( buffer[len - 1] == '/' ) buffer[len - 1] = '\0';
	server = buffer;
	if ( !Q_stricmpn( server, "q3a:/", 5 ) ) server += 5;
	while ( *server == '/' ) server++;
	if ( !server[0] ) return;
	if ( !CL_NormalizeServerAddress( server, family, normalized,
		sizeof( normalized ), &addr ) ) {
		COM_WARN( LOG_CH(ch_client), "Bad server address\n" );
		return;
	}
#ifndef __EMSCRIPTEN__
	wired_connect_game( wired_console_game(), normalized, &addr );
#else
	CL_BeginResolvedConnect( normalized, &addr, qfalse, NULL, 0 );
#endif
}


/*
=================
CL_SendPureChecksums
=================
*/
static void CL_SendPureChecksums( void ) {
	char cMsg[ MAX_STRING_CHARS-1 ];

	if ( !cl_connectedToPureServer || clientActiveApp->clc.demoplaying )
		return;

	// if we are pure we need to send back a command with our referenced pk3 checksums
	int len = sprintf( cMsg, "cp %d ", clientActiveApp->cl.serverId );
	strcpy( cMsg + len, FS_ReferencedPakPureChecksums( sizeof( cMsg ) - len - 1 ) );

	CL_AddReliableCommand( clientActiveApp, cMsg, qfalse );
}


/*
=================
CL_ResetPureClientAtServer
=================
*/
static void CL_ResetPureClientAtServer( void ) {
	CL_AddReliableCommand( clientActiveApp, "vdr", qfalse );
}


/*
=================
CL_Vid_Restart

Restart the video subsystem

we also have to reload the UI and CGame because the renderer
doesn't know what graphics to reload
=================
*/
static void CL_Vid_Restart( refShutdownCode_t shutdownCode ) {

	// Settings may have changed so stop recording now
	if ( CL_VideoRecording() )
		CL_CloseAVI( qfalse );

	if ( clientActiveApp->clc.demorecording )
		CL_StopRecord_f();

	// clear and mute all sounds until next registration
	S_DisableSounds();

	// Teardown window: from here through CL_ShutdownRef the renderer + cgame are
	// mid-tear-down (VMs shut down, the WiredUI compositor deregistered, the
	// renderer about to release GPU resources). Do NOT pump a render frame in this
	// window — SCR_UpdateScreen would reference half-freed render state.
	// shutdown VMs
	CL_ShutdownVMs();

#if FEAT_WIRED_UI
	WiredUI_CompositorUnregisterDevCommands();
	WiredUI_Shutdown();
#endif

	// shutdown the renderer and clear the renderer interface
	CL_ShutdownRef( shutdownCode ); // REF_LEVEL_ONLY, REF_KEEP_WINDOW, REF_DESTROY_WINDOW

	// client is no longer pure until new checksums are sent
	CL_ResetPureClientAtServer();

	// clear pak references
	FS_ClearPakReferences( FS_UI_REF | FS_CGAME_REF );

	// reinitialize the filesystem if the game directory or checksum has changed
	if ( !clientActiveApp->clc.demoplaying ) // -EC-
		FS_ConditionalRestart( clientActiveApp->clc.checksumFeed, qfalse );

	cls.soundRegistered = qfalse;

	// unpause so the cgame definitely gets a snapshot and renders a frame
	Cvar_Set( "cl_paused", "0" );

	CL_ClearMemory();

	// startup all the client stuff
	CL_StartHunkUsers();

	// start the cgame if connected
	if ( ( clientActiveApp->state > CA_CONNECTED && clientActiveApp->state != CA_CINEMATIC ) || clientActiveApp->startCgame ) {
		clientActiveApp->cgameStarted = qtrue;
		CL_InitCGame( clientActiveApp );
		// send pure checksums
		CL_SendPureChecksums();
	}

	clientActiveApp->startCgame = qfalse;
}


/*
=================
CL_Vid_Restart_f

Wrapper for CL_Vid_Restart
=================
*/
static void CL_Vid_Restart_f( void ) {

	if ( Q_stricmp( Cmd_Argv( 1 ), "keep_window" ) == 0 || Q_stricmp( Cmd_Argv( 1 ), "fast" ) == 0 ) {
		// fast path: keep window
		CL_Vid_Restart( REF_KEEP_WINDOW );
	} else {
		if ( cls.lastVidRestart ) {
			if ( abs( cls.lastVidRestart - Sys_Milliseconds() ) < 500 ) {
				// hack: do not allow vid restart right after cgame init
				return;
			}
		}
		CL_Vid_Restart( REF_DESTROY_WINDOW );
	}
}


/*
=================
CL_Snd_Restart_f

Restart the sound subsystem
The cgame and game must also be forced to restart because
handles will be invalid
=================
*/
static void CL_Snd_Restart_f( void )
{
	S_Shutdown();

	// Sound will be reinitialized by vid_restart.  REF_KEEP_WINDOW
	// destroys the device + recreates it on the !vk.active fallback;
	// the renderer doesn't need full map-scoped preservation for a
	// snd_restart (sound is independent of renderer context).
	CL_Vid_Restart( REF_KEEP_WINDOW );
}


/*
==================
CL_PakList_f
==================
*/
void CL_OpenedPakList_f( void ) {
	Com_Log( SEV_INFO, LOG_CH(ch_client), "Opened Pak Names: %s\n", FS_LoadedPakNames());
}


/*
==================
CL_PureList_f
==================
*/
static void CL_ReferencedPakList_f( void ) {
	Com_Log( SEV_INFO, LOG_CH(ch_client), "Referenced Pak Names: %s\n", FS_ReferencedPakNames() );
}


/*
==================
CL_Configstrings_f
==================
*/
static void CL_Configstrings_f( void ) {
	if ( clientActiveApp->state != CA_ACTIVE ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Not connected to a server.\n");
		return;
	}

	for ( int i = 0 ; i < MAX_CONFIGSTRINGS ; i++ ) {
		int ofs = clientActiveApp->cl.gameState.stringOffsets[ i ];
		if ( !ofs ) {
			continue;
		}
		Com_Log( SEV_INFO, LOG_CH(ch_client), "%4i: %s\n", i, clientActiveApp->cl.gameState.stringData + ofs );
	}
}


/*
==============
CL_Clientinfo_f
==============
*/
static void CL_Clientinfo_f( void ) {
	Com_Log( SEV_INFO, LOG_CH(ch_client), "--------- Client Information ---------\n" );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "state: %i\n", clientActiveApp->state );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "Server: %s\n", clientActiveApp->servername );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "User info settings:\n");
	Info_Print( Cvar_InfoString( CVAR_USERINFO, NULL ) );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "--------------------------------------\n" );
}


/*
==============
CL_Serverinfo_f
==============
*/
static void CL_Serverinfo_f( void ) {
	int ofs = clientActiveApp->cl.gameState.stringOffsets[ CS_SERVERINFO ];
	if ( !ofs )
		return;

	Com_Log( SEV_INFO, LOG_CH(ch_client), "Server info settings:\n" );
	Info_Print( clientActiveApp->cl.gameState.stringData + ofs );
}


/*
===========
CL_Systeminfo_f
===========
*/
static void CL_Systeminfo_f( void ) {
	int ofs = clientActiveApp->cl.gameState.stringOffsets[ CS_SYSTEMINFO ];
	if ( !ofs )
		return;

	Com_Log( SEV_INFO, LOG_CH(ch_client), "System info settings:\n" );
	Info_Print( clientActiveApp->cl.gameState.stringData + ofs );
}


static void CL_CompleteCallvote(const char *args, int argNum )
{
	if( argNum >= 2 )
	{
		// Skip "callvote "
		const char *p = Com_SkipTokens( args, 1, " " );

		if ( p > args )
			Field_CompleteCommand( p, qtrue, qtrue );
	}
}


//====================================================================

/*
=================
CL_DownloadsComplete

Called when all downloading has been completed.

chunking: the synchronous downloadRestart early-return paths
remain here (they exit without starting the load).  The actual load —
CL_FlushMemory + CL_InitCGame + finalize — runs one phase per Com_Frame
tick out of CL_DownloadsComplete_Tick below, mirroring SV_SpawnServer_Tick
(sv_init.c).  This keeps the console + loading screen responsive between
phases.  The cgame-VM-internal CG_INIT asset loop is still a single
synchronous hitch inside its own phase — the VM cooperative-yield
contract is the architectural follow-up.
=================
*/
static void CL_DownloadsComplete( void ) {


	// if we downloaded files we need to restart the file system
	if ( clientActiveApp->clc.downloadRestart ) {
		clientActiveApp->clc.downloadRestart = qfalse;

		/* Rescan only this connection's content roots. No process-global
		 * FS/Cvar restart is required after a downloaded package closes. */
		if ( !CL_RefreshContentScope( clientActiveApp ) ) {
			Com_Terminate( TERM_CLIENT_DROP,
				"Could not refresh downloaded content scope" );
			return;
		}

		// inform the server so we get new gamestate info
		CL_AddReliableCommand( clientActiveApp, "donedl", qfalse );

		// by sending the donedl command we request a new gamestate
		// so we don't want to load stuff yet
		return;
	}

	// let the client game init and load data
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"cls.state: -> CA_LOADING (CL_DownloadsComplete: server=%s)\n",
		clientActiveApp->servername[0] ? clientActiveApp->servername : "(local)" );
	CL_SetState( clientActiveApp, CA_LOADING );
	WiredUI_SetLoadingMenu( "ui/loading_screen.wui" );  // state→named-UI: map-load backdrop

	/* Kick off the async load state machine.  Actual work happens
	 * one phase per Com_Frame tick in CL_DownloadsComplete_Tick. */
	clientActiveApp->dlcomplete.phase = DLC_P1_EVENTLOOP;
}


/*
=================
CL_DownloadsComplete_Tick

Drive one phase of the async CL_DownloadsComplete state machine.  Called
from Com_Frame once per tick, before CL_Frame, so the loading screen and
console drawing happen between phases.  Mirrors SV_SpawnServer_Tick.

Phase order:
  P1  Event-loop pump        (Com_EventLoop; abort if state changed)
  P2  Flush client memory    (CL_FlushMemory: CL_ShutdownAll + ClearMemory + StartHunkUsers)
  P3  CGame init             (CL_InitCGame — single bounded VM hitch)
  P4  Finalize               (callvote command, pure checksums, ready, packet)
=================
*/
void CL_DownloadsComplete_Tick( void ) {
	switch ( clientActiveApp->dlcomplete.phase ) {

	case DLC_IDLE:
		return;

	/* ---- Phase 1: Pump the event loop ------------------------------------ */
	case DLC_P1_EVENTLOOP:
		// Pump the loop, this may change gamestate!
		Com_EventLoop();

		// if the gamestate was changed by calling Com_EventLoop
		// then we loaded everything already and we don't want to do it again.
		if ( clientActiveApp->state != CA_LOADING ) {
			clientActiveApp->dlcomplete.phase = DLC_IDLE;
			return;
		}

		clientActiveApp->dlcomplete.phase = DLC_P2_FLUSH_MEMORY;
		return;

	/* ---- Phase 2: Flush memory + CGame init (atomic pair) ---------------- */
	//
	// CL_FlushMemory retires the client level and restarts
	// hunk users into a partially-initialised state — the renderer is alive
	// again but cgame is inactive.  If we yield to Com_Frame in that
	// window, CL_Frame may try to render a loading screen whose dependencies
	// are mid-rebuild.  Pair them as one atomic phase so CL_InitCGame
	// restores a consistent state before Com_Frame loops back.  (A
	// Com_sprintf buffer overflow once seen in this window was a separate
	// log-sink bug, fixed by sizing the JSON header to
	// LOG_JSON_HEADER_SIZE — the atomic-pair rationale here is architectural
	// and independent of it.)  The VM-internal CG_INIT asset loop is still
	// the architectural hitch — the VM cooperative-yield contract is the
	// follow-up.
	case DLC_P2_FLUSH_MEMORY:
	case DLC_P3_INIT_CGAME:
		CL_FlushMemory();
		/* CL_FlushMemory restarts hunk users.  While the app remains in
		 * CA_LOADING, CL_StartHunkUsers owns cgame startup and may therefore
		 * have completed CL_InitCGame already.  Do not run CG_INIT a second
		 * time: renderer world ownership is single-load per level and correctly
		 * rejects that duplicate.  The explicit path remains necessary for
		 * callers whose hunk restart did not start a cgame. */
		if ( !clientActiveApp->cgameStarted ) {
			clientActiveApp->cgameStarted = qtrue;
			CL_InitCGame( clientActiveApp );
		}

		clientActiveApp->dlcomplete.phase = DLC_P4_FINALIZE;
		return;

	/* ---- Phase 4: Finalize ----------------------------------------------- */
	case DLC_P4_FINALIZE:
		if ( clientActiveApp->clc.demofile == FS_INVALID_HANDLE ) {
			Cmd_AddCommand( "callvote", NULL );
			Cmd_SetCommandCompletionFunc( "callvote", CL_CompleteCallvote );
		}

		// set pure checksums
		CL_SendPureChecksums();
		WN_ClientSendReady( wired_transport_slot( CL_ActiveCgameInstance() ) );

		CL_WritePacket( clientActiveApp, 2 );

		clientActiveApp->dlcomplete.phase = DLC_IDLE;
		return;

	default:
		clientActiveApp->dlcomplete.phase = DLC_IDLE;
		return;
	}
}


/*
=================
CL_BeginDownload

Requests a file to download from the server.  Stores it in the current
game directory.
=================
*/
static void CL_BeginDownload( const char *localName, const char *remoteName ) {

	Com_Log( SEV_DEBUG, LOG_CH(ch_client), "***** CL_BeginDownload *****\n"
				"Localname: %s\n"
				"Remotename: %s\n"
				"****************************\n", localName, remoteName);

	Q_strncpyz ( clientActiveApp->clc.downloadName, localName, sizeof(clientActiveApp->clc.downloadName) );
	Com_sprintf( clientActiveApp->clc.downloadTempName, sizeof(clientActiveApp->clc.downloadTempName), "%s.tmp", localName );

	// Set so UI gets access to it
	Cvar_Set( "cl_downloadName", remoteName );
	Cvar_Set( "cl_downloadSize", "0" );
	Cvar_Set( "cl_downloadCount", "0" );
	Cvar_SetIntegerValue( "cl_downloadTime", cls.realtime );

	clientActiveApp->clc.downloadBlock = 0; // Starting new file
	clientActiveApp->clc.downloadCount = 0;

	CL_AddReliableCommand( clientActiveApp, va("download %s", remoteName), qfalse );
}


/*
=================
CL_NextDownload

A download completed or failed
=================
*/
void CL_NextDownload( void )
{
	// A download has finished, check whether this matches a referenced checksum
	if(*clientActiveApp->clc.downloadName)
	{
		const char *zippath = FS_BuildOSPath(Cvar_VariableString("fs_homepath"), clientActiveApp->clc.downloadName, NULL );

		if(!FS_CompareZipChecksum(zippath))
			Com_Terminate( TERM_CLIENT_DROP, "Incorrect checksum for file: %s", clientActiveApp->clc.downloadName);
	}

	*clientActiveApp->clc.downloadTempName = *clientActiveApp->clc.downloadName = '\0';
	Cvar_Set("cl_downloadName", "");

	// We are looking to start a download here
	if (*clientActiveApp->clc.downloadList) {
		char *s = clientActiveApp->clc.downloadList;
		char *remoteName, *localName;
		qboolean useCURL = qfalse;

		// format is:
		//  @remotename@localname@remotename@localname, etc.

		if (*s == '@')
			s++;
		remoteName = s;

		if ( (s = strchr(s, '@')) == NULL ) {
			CL_DownloadsComplete();
			return;
		}

		*s++ = '\0';
		localName = s;
		if ( (s = strchr(s, '@')) != NULL )
			*s++ = '\0';
		else
			s = localName + strlen(localName); // point at the null byte


		if( !useCURL ) {
			if( (cl_allowDownload->integer & DLF_NO_UDP) ) {
				Com_Terminate( TERM_CLIENT_DROP, "UDP Downloads are "
					"disabled on your client. "
					"(cl_allowDownload is %d)",
					cl_allowDownload->integer);
				return;
			}
			CL_BeginDownload( localName, remoteName );
		}
		clientActiveApp->clc.downloadRestart = qtrue;

		// move over the rest
		memmove( clientActiveApp->clc.downloadList, s, strlen(s) + 1 );

		return;
	}

	CL_DownloadsComplete();
}


/*
=================
CL_SetupQuicNetchan

The QUIC migration removed the UDP netchan handshake, but the client still uses the
trimmed netchan state for packet pacing, packet-history bookkeeping, and to
select the QUIC send path in CL_WritePacket. Seed the same fields that the old
Netchan_Setup path used to initialize.

Note: address type is left as-is (NA_IP, NA_IP6, NA_LOOPBACK).  NA_QUIC /
NA_QUIC6 are transport-internal types; use (clientActiveApp->clc.quic_conn != CONN_INVALID) to
test whether we are on a QUIC connection.
=================
*/
static void CL_SetupQuicNetchan( clientApp_t *app )
{
	app->clc.netchan.remoteAddress = app->clc.serverAddress;
	app->clc.netchan.incomingSequence = 0;
	app->clc.netchan.outgoingSequence = 1;
	app->clc.netchan.isLANAddress = Sys_IsLANAddress( &app->clc.netchan.remoteAddress );
}

static qboolean wired_connect_info( clientApp_t *app, char *info, int qport, qboolean *truncated ) {
	qboolean infoValid;
	Q_strncpyz( info, Cvar_InfoString( CVAR_USERINFO, truncated ), MAX_INFO_STRING * 2 );
	infoValid = !*truncated && strlen( info ) < MAX_USERINFO_LENGTH;

	/* Browser authentication is target-scoped.  Never inherit the
	 * process-global legacy password into a browser attempt; inject the
	 * one-shot credential under its distinct wire key instead. */
	if ( app->clc.joinAttempt.browserOrigin ) {
		Info_RemoveKey( info, "password" );
		Info_RemoveKey( info, "join_password" );
		Info_RemoveKey( info, "join_auth" );
		if ( infoValid && app->clc.joinAttempt.credentialPending ) {
			infoValid = Info_SetValueForKey_s( info, MAX_USERINFO_LENGTH,
				"join_password", app->clc.joinAttempt.joinPassword );
		}
	}

	// Embed client challenge so server echoes it back in connectResponse.
	if ( infoValid )
		infoValid = Info_SetValueForKey_s( info, MAX_USERINFO_LENGTH,
			"challenge", va( "%i", app->clc.challenge ) );
	if ( infoValid )
		infoValid = Info_SetValueForKey_s( info, MAX_USERINFO_LENGTH,
			"protocol", com_protocol->string );
	if ( infoValid )
		infoValid = Info_SetValueForKey_s( info, MAX_USERINFO_LENGTH,
			"qport", va( "%i", qport ) );
	return infoValid;
}

#ifndef __EMSCRIPTEN__
static void wired_connect_game( clientApp_t *app, const char *host, const netadr_t *addr ) {
	int slot = wired_transport_slot( (int)(app - clientApps) );
	if ( app == clientActiveApp ) {
		CL_BeginResolvedConnect( host, addr, qfalse, NULL, 0 );
		return;
	}
	CL_Disconnect( app, qfalse );
	Q_strncpyz( app->servername, host, sizeof(app->servername) );
	app->clc.serverAddress = *addr;
	if ( !app->clc.serverAddress.port ) app->clc.serverAddress.port = BigShort( PORT_SERVER );
	Com_RandomBytes( (byte *)&app->clc.challenge, sizeof(app->clc.challenge) );
	CL_SetupQuicNetchan( app );
	char info[MAX_INFO_STRING * 2];
	qboolean truncated = qfalse;
	int qport = (Cvar_VariableIntegerValue( "net_qport" ) + slot) & 65535;
	if ( wired_connect_info( app, info, qport, &truncated ) )
		app->clc.quic_conn = wired_quic_connect( slot, &app->clc.serverAddress, info, qport );
	Q_SecureZeroMemory( info, sizeof(info) );
	if ( app->clc.quic_conn == CONN_INVALID ) {
		COM_WARN( LOG_CH(ch_client), "Instance %llu could not connect to %s\n", (unsigned long long)app->generation, host );
		return;
	}
	app->connectionGeneration = CL_NextConnectionGeneration();
	app->clc.connectTime = app->clc.lastPacketTime = cls.realtime;
	CL_SetState( app, CA_CONNECTING );
}
#endif



/*
=================
CL_InitDownloads

After receiving a valid game state, we valid the cgame and local zip files here
and determine if we need to download them
=================
*/
void CL_InitDownloads( clientApp_t *app ) {

	/* An additional in-process client shares this process's filesystem with the
	 * integrated host — every pak the server references is already loaded. It
	 * downloads nothing and does not run the cgame-loading flow (CL_DownloadsComplete
	 * → CL_InitCGame → a cgame VM, which a runtime-headless client has no use for).
	 * It just advances to CA_CONNECTED; the headless prime path takes it from
	 * there to CA_PRIMED without a VM. */
	if ( app != clientActiveApp ) {
		CL_SetState( app, CA_CONNECTED );
		return;
	}

	if ( !(cl_allowDownload->integer & DLF_ENABLE) )
	{
		char missingfiles[ MAXPRINTMSG ];

		// autodownload is disabled on the client
		// but it's possible that some referenced files on the server are missing
		if ( FS_ComparePaks( missingfiles, sizeof( missingfiles ), qfalse ) )
		{
			// NOTE TTimo I would rather have that printed as a modal message box
			// but at this point while joining the game we don't know whether we will successfully join or not
			Com_Log( SEV_INFO, LOG_CH(ch_client), "\nWARNING: You are missing some files referenced by the server:\n%s"
				"You might not be able to join the game\n"
				"Go to the setting menu to turn on autodownload, or get the file elsewhere\n\n", missingfiles );
		}
	}
	else if ( FS_ComparePaks( app->clc.downloadList, sizeof( app->clc.downloadList ) , qtrue ) ) {

		Com_Log( SEV_INFO, LOG_CH(ch_client), "Need paks: %s\n", app->clc.downloadList );

		if ( *app->clc.downloadList ) {
			// if autodownloading is not enabled on the server
			CL_SetState( app, CA_CONNECTED );

			*app->clc.downloadTempName = *app->clc.downloadName = '\0';
			Cvar_Set( "cl_downloadName", "" );

			CL_NextDownload();
			return;
		}

	}


	CL_DownloadsComplete();
}


/*
=================
CL_CheckForResend

Resend a connect message if the last one has timed out
=================
*/
static void CL_CheckForResend( void ) {

	// don't send anything if playing back a demo
	if ( clientActiveApp->clc.demoplaying ) {
		return;
	}

	// resend if we haven't gotten a reply yet
	if ( clientActiveApp->state != CA_CONNECTING ) {
		return;
	}

	if ( cls.realtime - clientActiveApp->clc.connectTime < RECONNECT_TIMEOUT ) {
		return;
	}

	clientActiveApp->clc.connectTime = cls.realtime;	// for retransmit requests
	clientActiveApp->clc.connectPacketCount++;

	switch ( clientActiveApp->state ) {
	case CA_CONNECTING:
		// QUIC path: skip the UDP challenge round-trip.
		// Build userinfo with challenge included (so server echoes it back in connectResponse),
		// then initiate QUIC handshake via transport->connect() if not already started.
		// "loopback" address string is handled inside wn_connect → WN_ClientConnect,
		// which maps it to 127.0.0.1 so picoquic can send real UDP datagrams.
		if ( !( transport && transport->is_connecting && transport->is_connecting() ) ) {
			char   info[MAX_INFO_STRING * 2];
			qboolean truncated = qfalse;
			qboolean infoValid;
			qboolean handedOff = qfalse;
			int qport = Cvar_VariableIntegerValue( "net_qport" );
			infoValid = wired_connect_info( clientActiveApp, info, qport, &truncated );
			if ( !infoValid ) {
				static const char productError[] =
					"Unable to connect because the client settings are too large.";
				Com_Log( SEV_WARN, LOG_CH(ch_client),
					"Connect userinfo rejected stage=build truncated=%d browser_origin=%d\n",
					truncated ? 1 : 0,
					clientActiveApp->clc.joinAttempt.browserOrigin ? 1 : 0 );
				Q_SecureZeroMemory( info, sizeof( info ) );
				Q_SecureZeroMemory( clientActiveApp->clc.joinAttempt.joinPassword,
					sizeof( clientActiveApp->clc.joinAttempt.joinPassword ) );
				clientActiveApp->clc.joinAttempt.credentialPending = qfalse;
				Com_SetLastError( "%s", productError );
				CL_Disconnect( clientActiveApp, qfalse );
				if ( cls.uiStarted ) {
					UI_CALL_SET_ACTIVE( UIMENU_MAIN );
					CL_WiredUI_ShowError( "Connection Failed", productError, qtrue );
				} else {
					CL_QueueErrorPopup( CL_ActiveApp(), "Connection Failed",
						productError, qtrue );
					CL_FlushMemory();
				}
				return;
			}

			CL_SetupQuicNetchan( clientActiveApp );
			/* In-process-queue (B2+B3): the integrated host (this client + the
			 * same-process listen server, servername "localhost") connects over
			 * the in-memory backend — a buffer-pass over per-app rings, no
			 * loopback-QUIC. A remote connect stays on QUIC. The returned handle
			 * encodes the backend: 100+ → in-mem (transport_for_handle), else
			 * QUIC. The client-side recv pump (global `transport`) reads
			 * wtcl_array[0] either way, so no recv-side branch is needed. */
			{
				/* The integrated host (listen server) is the ONLY connection that
				 * may use the in-memory backend. The deciding factor is whether an
				 * in-process server is actually being hosted in THIS process — NOT
				 * the servername string. Routing on servername=="localhost" alone is
				 * wrong: a `connect localhost` to a SEPARATE process (a standalone
				 * wired-headless on the same box) also carries servername "localhost"
				 * but has no in-process server to answer the in-mem rings, so it would
				 * hang forever at CA_CONNECTING. That external connect must take the
				 * network (loopback QUIC) path instead.
				 *
				 * com_sv_running alone is NOT sufficient: the integrated host enters
				 * CA_CONNECTING and issues this connect during CL_MapLoading, which
				 * runs inside SV_SpawnServer_Tick's SPAWN_P1 phase BEFORE SV_Startup
				 * sets sv_running=1 (verified: sv_running=0 at this point). So also
				 * accept an in-flight spawn (!SV_IsSpawnIdle()). For an external
				 * `connect localhost` CL_Connect_f has already killed any local server
				 * (sv_killserver), leaving sv_running=0 AND the spawn idle, so neither
				 * condition holds and the connect correctly routes over the network.
				 * The in-mem server end is admitted later by WN_DrainPendingConnects
				 * once the spawn reaches SPAWN_IDLE, so the early in-mem connect is
				 * simply queued — order-independent. */
				qboolean inProcessServer = ( com_sv_running && com_sv_running->integer ) || !SV_IsSpawnIdle();
				qboolean useInmem = inProcessServer && !Q_stricmp( clientActiveApp->servername, "localhost" );
				transport_t *connTransport = useInmem ? &inmem_transport : transport;
				if ( connTransport ) {
					clientActiveApp->clc.quic_conn = connTransport->connect(
						NET_AdrToString( &clientActiveApp->clc.serverAddress ),
						(int)BigShort( clientActiveApp->clc.serverAddress.port ),
						info );
					if ( clientActiveApp->clc.quic_conn != CONN_INVALID ) {
						clientActiveApp->connectionGeneration = CL_NextConnectionGeneration();
					}
					handedOff = qtrue;
				}
			}
			if ( handedOff && clientActiveApp->clc.joinAttempt.browserOrigin ) {
				Com_Log( SEV_DEBUG, LOG_CH(ch_client),
					"Browser connect credential disposed target=%s stage=client-handoff\n",
					clientActiveApp->clc.joinAttempt.target );
				Q_SecureZeroMemory( clientActiveApp->clc.joinAttempt.joinPassword,
					sizeof( clientActiveApp->clc.joinAttempt.joinPassword ) );
				clientActiveApp->clc.joinAttempt.credentialPending = qfalse;
			}
			Q_SecureZeroMemory( info, sizeof( info ) );
		} else {
			// Already connecting — just pump timers (WN_ClientFrame is
			// also called from NET_Event, but belt-and-suspenders here).
			WN_ClientFrame();
		}
		break;

	default:
		break;
	}
}


/*
===================
CL_InitServerInfo
===================
*/
static void CL_InitServerInfo( serverInfo_t *server, const netadr_t *address ) {
	server->adr = *address;
	server->clients = 0;
	server->hostName[0] = '\0';
	server->mapName[0] = '\0';
	server->maxClients = 0;
	server->maxPing = 0;
	server->minPing = 0;
	server->ping = -1;
	server->game[0] = '\0';
	server->gameType = 0;
	server->netType = 0;
	server->punkbuster = 0;
	server->g_humanplayers = 0;
	server->g_needpass = 0;
}

#define MAX_SERVERSPERPACKET	256

typedef struct hash_chain_s {
	netadr_t             addr;
	struct hash_chain_s *next;
} hash_chain_t;

static hash_chain_t *hash_table[1024];
static hash_chain_t hash_list[MAX_GLOBAL_SERVERS];
static unsigned int hash_count = 0;

static unsigned int hash_func( const netadr_t *addr ) {

	const byte		*ip = NULL;
	unsigned int	size;
	unsigned int	hash = 0;

	switch ( addr->type ) {
		case NA_IP:  ip = addr->ipv._4; size = 4;  break;
#if FEAT_IPV6
		case NA_IP6: ip = addr->ipv._6; size = 16; break;
#endif
		default: size = 0; break;
	}

	for ( unsigned int i = 0; i < size; i++ )
		hash = hash * 101 + (int)( *ip++ );

	hash = hash ^ ( hash >> 16 );

	return (hash & 1023);
}

static void hash_insert( const netadr_t *addr )
{
	hash_chain_t **tab, *cur;
	unsigned int hash;
	if ( hash_count >= MAX_GLOBAL_SERVERS )
		return;
	hash = hash_func( addr );
	tab = &hash_table[ hash ];
	cur = &hash_list[ hash_count++ ];
	cur->addr = *addr;
	if ( cur != *tab )
		cur->next = *tab;
	else
		cur->next = NULL;
	*tab = cur;
}

static void hash_reset( void )
{
	hash_count = 0;
	memset( hash_list, 0, sizeof( hash_list ) );
	memset( hash_table, 0, sizeof( hash_table ) );
}

static hash_chain_t *hash_find( const netadr_t *addr )
{
	hash_chain_t *cur;
	cur = hash_table[ hash_func( addr ) ];
	while ( cur != NULL ) {
		if ( NET_CompareAdr( addr, &cur->addr ) )
			return cur;
		cur = cur->next;
	}
	return NULL;
}

static qboolean CL_MasterResponseCommandMatches( const msg_t *msg, qboolean extended ) {
	const char *command = extended ? "getserversExtResponse" : "getserversResponse";
	const size_t commandLength = strlen( command );
	const byte *cursor;
	const byte *end;

	if ( !msg || msg->cursize < 4 || (size_t)( msg->cursize - 4 ) <= commandLength ) {
		return qfalse;
	}
	cursor = msg->data + 4;
	end = msg->data + msg->cursize;
	if ( memcmp( cursor, command, commandLength ) != 0 ) return qfalse;
	cursor += commandLength;
	if ( cursor >= end ) return qfalse;
	return *cursor == '\\' || ( extended && *cursor == '/' );
}

static int CL_MasterResponseSource( const netadr_t *from, qboolean extended ) {
	for ( int i = 0; i < cl_masterDiscovery.sourceCount; i++ ) {
		if ( cl_masterDiscovery.sources[i].extended == extended
		  && NET_CompareAdr( from, &cl_masterDiscovery.sources[i].address ) ) {
			return i;
		}
	}
	return -1;
}

static qboolean CL_ParseMasterResponseAddresses( const netadr_t *from,
	const msg_t *msg, qboolean extended, netadr_t *addresses, int *addressCount ) {
	const char *command = extended ? "getserversExtResponse" : "getserversResponse";
	const byte *cursor = msg->data + 4 + strlen( command );
	const byte *end = msg->data + msg->cursize;
	int count = 0;

	memset( addresses, 0, sizeof( *addresses ) * MAX_SERVERSPERPACKET );
	while ( cursor < end ) {
		byte separator = *cursor;
		int addressBytes;

		if ( end - cursor >= 4 && ( separator == '\\' || ( extended && separator == '/' ) )
		  && cursor[1] == 'E' && cursor[2] == 'O' && cursor[3] == 'T' ) {
			cursor += 4;
			while ( cursor < end && ( *cursor == '\0' || *cursor == '\r' || *cursor == '\n' ) ) cursor++;
			if ( cursor != end ) return qfalse;
			*addressCount = count;
			return qtrue;
		}
		if ( count >= MAX_SERVERSPERPACKET ) return qfalse;
		if ( separator == '\\' ) {
			addresses[count].type = NA_IP;
			addressBytes = (int)sizeof( addresses[count].ipv._4 );
		} else if ( extended && separator == '/' ) {
#if FEAT_IPV6
			addresses[count].type = NA_IP6;
			addresses[count].scope_id = from->scope_id;
			addressBytes = (int)sizeof( addresses[count].ipv._6 );
#else
			return qfalse;
#endif
		} else {
			return qfalse;
		}
		cursor++;
		if ( end - cursor < addressBytes + 2 ) return qfalse;
		if ( addresses[count].type == NA_IP ) {
			memcpy( addresses[count].ipv._4, cursor, addressBytes );
		} else {
#if FEAT_IPV6
			memcpy( addresses[count].ipv._6, cursor, addressBytes );
#endif
		}
		cursor += addressBytes;
		{
			unsigned int port = ( (unsigned int)cursor[0] << 8 ) | cursor[1];
			if ( port == 0 ) return qfalse;
			addresses[count].port = BigShort( (short)port );
			cursor += 2;
		}
		count++;
	}
	return qfalse;
}

static qboolean CL_GlobalAddressKnown( const netadr_t *address ) {
	if ( hash_find( address ) ) return qtrue;
	for ( int i = 0; i < cls.numGlobalServerAddresses; i++ ) {
		if ( NET_CompareAdr( address, &cls.globalServerAddresses[i] ) ) return qtrue;
	}
	return qfalse;
}


/*
===================
CL_ServersResponsePacket
===================
*/
static void CL_ServersResponsePacket( const netadr_t* from, msg_t *msg, qboolean extended ) {
	netadr_t addresses[MAX_SERVERSPERPACKET];
	unsigned int elapsed;
	int sourceIndex;
	int numservers = 0;
	int added = 0;

	if ( !cl_masterDiscovery.active ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Ignored master response reason=inactive source=%s kind=%s\n",
			NET_AdrToStringwPort( from ), extended ? "extended" : "classic" );
		return;
	}
	elapsed = (unsigned int)Sys_Milliseconds() - cl_masterDiscovery.start;
	if ( elapsed >= cl_masterDiscovery.timeout ) {
		cl_masterDiscovery.active = qfalse;
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Ignored master response reason=expired generation=%u source=%s kind=%s elapsed=%ums\n",
			cl_masterDiscovery.generation, NET_AdrToStringwPort( from ),
			extended ? "extended" : "classic", elapsed );
		return;
	}
	sourceIndex = CL_MasterResponseSource( from, extended );
	if ( sourceIndex < 0 ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Ignored unauthorized %s from %s\n",
			extended ? "getserversExtResponse" : "getserversResponse",
			NET_AdrToStringwPort( from ) );
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Ignored master response reason=source-or-kind generation=%u source=%s kind=%s\n",
			cl_masterDiscovery.generation, NET_AdrToStringwPort( from ),
			extended ? "extended" : "classic" );
		return;
	}
	if ( !CL_MasterResponseCommandMatches( msg, extended )
	  || !CL_ParseMasterResponseAddresses( from, msg, extended, addresses, &numservers ) ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Ignored master response reason=malformed generation=%u source=%s kind=%s\n",
			cl_masterDiscovery.generation, NET_AdrToStringwPort( from ),
			extended ? "extended" : "classic" );
		return;
	}

	for ( int i = 0; i < numservers; i++ ) {
		if ( CL_GlobalAddressKnown( &addresses[i] ) ) continue;
		if ( cls.numglobalservers < MAX_GLOBAL_SERVERS ) {
			hash_insert( &addresses[i] );
			CL_InitServerInfo( &cls.globalServers[cls.numglobalservers], &addresses[i] );
			cls.numglobalservers++;
			added++;
		} else if ( cls.numGlobalServerAddresses < MAX_GLOBAL_SERVERS ) {
			cls.globalServerAddresses[cls.numGlobalServerAddresses++] = addresses[i];
			added++;
		}
	}
	if ( added ) CL_BumpGlobalServerGeneration();
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"Accepted %s generation=%u address=%s parsed=%d total=%d\n",
		extended ? "getserversExtResponse" : "getserversResponse",
		cl_masterDiscovery.generation, NET_AdrToStringwPort( from ), numservers,
		cls.numglobalservers + cls.numGlobalServerAddresses );
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"Accepted master response generation=%u source_index=%d source=%s kind=%s parsed=%d added=%d total=%d elapsed=%ums\n",
		cl_masterDiscovery.generation, sourceIndex, NET_AdrToStringwPort( from ),
		extended ? "extended" : "classic", numservers, added,
		cls.numglobalservers + cls.numGlobalServerAddresses, elapsed );
}


/*
=================
CL_ConnectionlessPacket

Responses to broadcasts, etc

return true only for commands indicating that our server is alive
or connection sequence is going into the right way
=================
*/
static qboolean CL_ConnectionlessPacket( const netadr_t *from, msg_t *msg ) {
	int challenge = 0;

	MSG_BeginReadingOOB( msg );
	MSG_ReadLong( msg );	// skip the -1

	const char *s = MSG_ReadStringLine( msg );

	Cmd_TokenizeString( s );

	const char *c = Cmd_Argv(0);

	Com_Log( SEV_DEBUG, LOG_CH(ch_client), "CL packet %s: %s\n", NET_AdrToStringwPort( from ), s );

	// challenge from the server we are connecting to
	if ( !Q_stricmp(c, "challengeResponse" ) ) {

		if ( clientActiveApp->state != CA_CONNECTING ) {
			Com_Log( SEV_DEBUG, LOG_CH(ch_client), "Unwanted challenge response received. Ignored.\n" );
			return qfalse;
		}

		c = Cmd_Argv( 2 );
		if ( *c != '\0' )
			challenge = atoi( c );

		s = Cmd_Argv( 3 ); // analyze server protocol version
		if ( *s != '\0' ) {
			int sv_proto = atoi( s );
		}

		if ( *c == '\0' || challenge != clientActiveApp->clc.challenge )
		{
			Com_Log( SEV_INFO, LOG_CH(ch_client), "Bad challenge for challengeResponse. Ignored.\n" );
			return qfalse;
		}

		// start sending connect instead of challenge request packets
		clientActiveApp->clc.challenge = atoi(Cmd_Argv(1));
		CL_SetState( clientActiveApp, CA_CHALLENGING );
		clientActiveApp->clc.connectPacketCount = 0;
		clientActiveApp->clc.connectTime = cls.realtime - RECONNECT_TIMEOUT;

		// take this address as the new server address.  This allows
		// a server proxy to hand off connections to multiple servers
		clientActiveApp->clc.serverAddress = *from;
		Com_Log( SEV_DEBUG, LOG_CH(ch_client), "challengeResponse: %d\n", clientActiveApp->clc.challenge );
		return qtrue;
	}

	if ( !Q_stricmp( c, "rconChallenge" ) ) {
		const char *challengeStr = Cmd_Argv( 1 );
		char hmacHex[ COM_SHA256_HEX_LEN + 1 ];

		if ( !cl_wiredRconPassword ) {
			static const cvarDesc_t d = CVAR_STRING( "cl_wiredRconPassword", "", CVAR_TEMP,
				"Wired RCON password used for challenge-response authentication." );
			cl_wiredRconPassword = Cvar_Register( &d );
		}

		if ( !challengeStr || strlen( challengeStr ) != 64 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_client), "Wired RCON: invalid challenge received.\n" );
			return qfalse;
		}

		Q_strncpyz( clientActiveApp->clc.wiredRconChallenge, challengeStr, sizeof( clientActiveApp->clc.wiredRconChallenge ) );
		clientActiveApp->clc.wiredRconHasChallenge = qtrue;
		clientActiveApp->clc.wiredRconAddress = *from;

		Com_HMAC_SHA256_Hex( cl_wiredRconPassword ? cl_wiredRconPassword->string : "", clientActiveApp->clc.wiredRconChallenge, hmacHex );
		NET_OutOfBandPrint( NS_CLIENT, &clientActiveApp->clc.wiredRconAddress, "rcon_verify %s", hmacHex );
		return qfalse;
	}

	if ( !Q_stricmp( c, "rconAuthResult" ) ) {
		const char *result = Cmd_Argv( 1 );
		if ( !Q_stricmp( result, "ok" ) ) {
			clientActiveApp->clc.wiredRconAuthed = qtrue;
			Com_Log( SEV_INFO, LOG_CH(ch_client), "Wired RCON: authenticated.\n" );
		} else {
			clientActiveApp->clc.wiredRconAuthed = qfalse;
			Com_Log( SEV_INFO, LOG_CH(ch_client), "Wired RCON: authentication failed.\n" );
		}
		return qfalse;
	}

	/* "connectResponse" OOB handler removed — QUIC uses TLV ACCEPT on stream 0.
	   CA_CONNECTED is set by CL_InitDownloads when bootstrap state arrives on
	   the reliable bootstrap channel. */

	// server responding to an info broadcast
	if ( !Q_stricmp(c, "infoResponse") ) {
		CL_ServerInfoPacket( from, msg );
		return qfalse;
	}

	// server responding to a get playerlist
	if ( !Q_stricmp(c, "statusResponse") ) {
		CL_ServerStatusResponse( from, msg );
		return qfalse;
	}

	// echo request from server
	if ( !Q_stricmp(c, "echo") ) {
		// NOTE: we may have to add exceptions for auth and update servers
		if ( NET_CompareAdr( from, &clientActiveApp->clc.serverAddress ) ) {
			NET_OutOfBandPrint( NS_CLIENT, from, "%s", Cmd_Argv(1) );
			return qtrue;
		}
		return qfalse;
	}

	// legacy "keyAuthorize" packet handler removed — Wired never
	// talks to the id authorize server, so any such packet is unsolicited.

	// print string from server
	if ( !Q_stricmp(c, "print") ) {
		// NOTE: we may have to add exceptions for auth and update servers
		if ( NET_CompareAdr( from, &clientActiveApp->clc.serverAddress ) ) {
			s = MSG_ReadString( msg );
			Q_strncpyz( clientActiveApp->clc.serverMessage, s, sizeof( clientActiveApp->clc.serverMessage ) );
			Com_Log( SEV_INFO, LOG_CH(ch_client), "%s", s );
			return qtrue;
		}
		return qfalse;
	}

	// list of servers sent back by a master server (classic)
	if ( !strncmp( c, "getserversResponse", 18 )
	  && CL_MasterResponseCommandMatches( msg, qfalse ) ) {
		CL_ServersResponsePacket( from, msg, qfalse );
		return qfalse;
	}

	// list of servers sent back by a master server (extended)
	if ( !strncmp( c, "getserversExtResponse", 21 )
	  && CL_MasterResponseCommandMatches( msg, qtrue ) ) {
		CL_ServersResponsePacket( from, msg, qtrue );
		return qfalse;
	}

	Com_Log( SEV_DEBUG, LOG_CH(ch_client), "Unknown connectionless packet command.\n" );
	return qfalse;
}


/*
=================
CL_PacketEvent

A packet has arrived from the main event loop
=================
*/
void CL_PacketEvent( const netadr_t *from, msg_t *msg ) {
	if ( msg->cursize < 4 )
		return;

	/* Only OOB packets (server browser infoResponse/statusResponse) are handled here.
	   All game traffic flows through QUIC streams and datagrams. */
	if ( *(int *)msg->data == -1 ) {
		if ( CL_ConnectionlessPacket( from, msg ) )
			clientActiveApp->clc.lastPacketTime = cls.realtime;
	}
}


/*
==================
CL_CheckTimeout
==================
*/
static void CL_CheckTimeout( void ) {
	// On the transition from fully-paused (both cl_paused and sv_paused set) back
	// to running, refresh lastPacketTime.  Without this, the ~50 ms gap between
	// menu close and first QUIC snapshot looks like server silence and increments
	// cl.timeoutcount, causing a false disconnect after pauses longer than
	// cl_timeout seconds.  Stock Q3's in-memory loopback has zero transport
	// latency so it never sees this window; QUIC loopback does.
	qboolean isBothPaused = ( CL_CheckPaused() && sv_paused->integer );
	if ( clientActiveApp->timeoutWasBothPaused && !isBothPaused ) {
		clientActiveApp->clc.lastPacketTime = cls.realtime;

		/* Pause→unpause time re-baseline — SYMMETRIC (momentum-safe, 2026-07-09).
		 *
		 * cls.realtime advances during pause while cl.snap.serverTime is frozen,
		 * so on unpause the stale-forward delta makes serverTime leap ~pause-
		 * duration ahead of the snapshot → a late <RESET> lurch. The earlier
		 * "Fix B" re-baselined ONLY serverTimeDelta and left cl.oldServerTime at
		 * its pre-pause value T0; because T0 > snap.serverTime, the backwards-flow
		 * clamp (cl_cgame.c:2630) then PINNED serverTime at T0, every usercmd got
		 * stamped T0, the cgame skipped them all (cg_predict.c:510) → zero forward
		 * Pmove → the "drop straight down" momentum regression.
		 *
		 * The correct re-baseline is SYMMETRIC — set BOTH serverTimeDelta AND
		 * oldServerTime to the snapshot, exactly like the two legitimate re-
		 * baseline sites (CL_FirstSnapshot cl_cgame.c:2456-2457, <RESET>
		 * cl_cgame.c:2384-2386). With oldServerTime moved down to snap.serverTime,
		 * the backwards-flow clamp does NOT fire (serverTime == oldServerTime, not
		 * < it), so there is no pin: serverTime sits exactly on the snapshot and
		 * then advances forward normally, usercmds carry advancing time, Pmove
		 * integrates forward — momentum preserved AND no <RESET> lurch.
		 *
		 * Local single-player only by construction — sv_paused is set only by
		 * SV_CheckPaused for the lone-human integrated host, so a real networked
		 * client (sv_paused never set for it) never takes this edge and keeps its
		 * RTT-based time-sync untouched. Skipped in demo playback (delta fixed). */
		if ( clientActiveApp->cl.snap.valid && !clientActiveApp->clc.demoplaying ) {
			clientActiveApp->cl.serverTimeDelta =
				clientActiveApp->cl.snap.serverTime - cls.realtime;
			clientActiveApp->cl.oldServerTime = clientActiveApp->cl.snap.serverTime;
		}
	}
	clientActiveApp->timeoutWasBothPaused = isBothPaused;

	//
	// check timeout
	//
	if ( ( !CL_CheckPaused() || !sv_paused->integer )
		&& clientActiveApp->state >= CA_CONNECTED && clientActiveApp->state != CA_CINEMATIC
		&& cls.realtime - clientActiveApp->clc.lastPacketTime > cl_timeout->integer * 1000 ) {
		if ( ++clientActiveApp->cl.timeoutcount > 5 ) { // timeoutcount saves debugger
			Com_Log( SEV_INFO, LOG_CH(ch_client), "\nServer connection timed out.\n" );
			Com_SetLastError( "Server connection timed out." );
			if ( !CL_Disconnect( clientActiveApp, qfalse ) ) { // restart client if not done already
				CL_FlushMemory();
			}
			if ( UI_VM_ACTIVE ) {
				UI_CALL_SET_ACTIVE( UIMENU_MAIN );
			}
			return;
		}
	} else {
		clientActiveApp->cl.timeoutcount = 0;
	}
}


/*
==================
CL_CheckPaused
Check whether client has been paused.
==================
*/
qboolean CL_CheckPaused( void )
{
	if(cl_paused->integer)
		return qtrue;

	return qfalse;
}


/*
==================
CL_NoDelay
==================
*/
qboolean CL_NoDelay( void )
{
	if ( CL_VideoRecording() || ( com_timedemo->integer && clientActiveApp->clc.demofile != FS_INVALID_HANDLE ) )
		return qtrue;

	return qfalse;
}


/*
==================
CL_CheckUserinfo
==================
*/
static void CL_CheckUserinfo( void ) {

	// don't add reliable commands when not yet connected
	if ( clientActiveApp->state < CA_CONNECTED )
		return;

	// don't overflow the reliable command buffer when paused
	if ( CL_CheckPaused() )
		return;

	// send a reliable userinfo update if needed
	if ( cvar_modifiedFlags & CVAR_USERINFO )
	{
		qboolean infoTruncated = qfalse;
		const char *info;

		cvar_modifiedFlags &= ~CVAR_USERINFO;

		info = Cvar_InfoString( CVAR_USERINFO, &infoTruncated );
		if ( strlen( info ) > MAX_USERINFO_LENGTH || infoTruncated ) {
			COM_WARN( LOG_CH(ch_client), "WARNING: oversize userinfo, you might be not able to play on remote server!\n" );
		}

		CL_AddReliableCommand( clientActiveApp, va( "userinfo \"%s\"", info ), qfalse );
	}
}


/*
==================
CL_CheckMatchAlerts

raise OS-level attention (taskbar flash, beep, audio unmute) when a match
is about to start while the window is unfocused or minimized.

We detect the transition by polling the CS_WARMUP configstring:
  - warmup > 0   : countdown running
  - warmup == 0  : waiting for warmup
  - warmup < 0   : match has started (server wrote -|restarttime|)

The engine has no direct "match started" event, so we store the
previous CS_WARMUP value and fire the alert on any warmup -> match or
warmup -> new-warmup-value transition.
==================
*/
// cl_lastWarmupValue / cl_matchAlertExpire relocated to clientApp_t
// (lastWarmupValue / matchAlertExpire) — per-app, in-process-queue L6.

static void CL_CheckMatchAlerts( void )
{
	clientApp_t *app = CL_ActiveApp();
	qboolean fire = qfalse;

	/* clear the s_autoMute override once the alert window closes */
	if ( app->matchAlertExpire > 0 && Sys_Milliseconds() >= app->matchAlertExpire ) {
		app->matchAlertExpire = 0;
		S_SetMuteOverride( qfalse );
	}

	if ( clientActiveApp->state != CA_ACTIVE ) {
		app->lastWarmupValue = 0;
		return;
	}

	if ( cl_matchAlerts == NULL || cl_matchAlerts->integer == 0 )
		return;

	/* read CS_WARMUP from the current gamestate */
	if ( CS_WARMUP < 0 || CS_WARMUP >= MAX_CONFIGSTRINGS )
		return;

	int ofs = clientActiveApp->cl.gameState.stringOffsets[ CS_WARMUP ];
	if ( ofs == 0 )
		return;

	const char *s = clientActiveApp->cl.gameState.stringData + ofs;
	int warmup = atoi( s );

	/* trigger whenever the warmup value transitions — either warmup
	   begins (0 -> positive), a new restart time is scheduled
	   (positive -> new positive), or warmup ends (positive -> 0 or
	   anything -> negative for "match live") */
	if ( warmup != app->lastWarmupValue ) {
		/* only treat transitions that actually represent a match start
		   event — avoid firing on the initial gamestate parse where
		   app->lastWarmupValue is still 0 and warmup is 0 */
		if ( app->lastWarmupValue != 0 || warmup != 0 ) {
			fire = qtrue;
		}
		app->lastWarmupValue = warmup;
	}

	if ( !fire )
		return;

	int bits = cl_matchAlerts->integer;

	/* bit 1: require window to be either minimized, or (with bit 1 set)
	   unfocused but not minimized either way we only alert when the
	   user is not actively looking. */
	if ( gw_active && !gw_minimized ) {
		/* user is actively looking at the window — no alert needed */
		return;
	}
	if ( !gw_minimized && !(bits & 1) ) {
		/* unfocused but not minimized, and bit 1 not set → skip */
		return;
	}

	if ( bits & 2 ) {
		Sys_FlashWindow();
	}
	if ( bits & 4 ) {
		Sys_BeepAttention();
	}
	if ( bits & 8 ) {
		S_SetMuteOverride( qtrue );
		app->matchAlertExpire = Sys_Milliseconds() + 5000;
	}
}


/*
===================
CL_WuiTestError_f
===================
Dev command: `wui_testerror [message]`
Directly exercises the error_popup.wmenu dialog without requiring a real
network failure.  Only compiled in debug builds.
*/
#ifndef NDEBUG
static void CL_WuiTestError_f( void )
{
	const char *msg;
	if ( Cmd_Argc() > 1 )
		msg = Cmd_ArgsFrom( 1 );
	else
		msg = "Synthetic test error — Copy, Retry, Back to menu all work";
	Com_SetLastError( "%s", msg );
	CL_WiredUI_ShowError( "Test Error", msg, qtrue );
}
#endif

/*
=====================
CL_CheckConnectError
=====================
Polls QUIC client for a deferred connect-phase failure and surfaces it as
an error_popup.wmenu modal.  Called every frame just before CL_CheckTimeout,
which only fires at CA_CONNECTED+ and would otherwise never see these.

Two cases after CL_Disconnect(qfalse):

  cls.uiStarted == qtrue  — remote connect, no local server was started.
      The renderer and UI survived.  Call CL_WiredUI_ShowError directly.

  cls.uiStarted == qfalse — SV_SpawnServer called CL_ShutdownAll, which
      shut down the renderer and WiredUI.  The screen is black; nobody will
      call CL_StartHunkUsers unless we do it explicitly.  Store the error
      in cl_pendingConnectError and call CL_FlushMemory() to restart the
      renderer and UI — the deferred check inside CL_StartHunkUsers fires
      and shows the dialog as soon as WiredUI is back up.
*/
// Deferred popup state is app-owned (in-process-queue L6), so one app's
// recovery cannot overwrite another app's error.

static void CL_CheckConnectError( void )
{
	char msg[512];
	char retryTarget[MAX_OSPATH];
	netConnectErrorKind_t errorKind = NET_CONNECT_ERROR_NONE;
	int retryGeneration = 0;
	qboolean retryAuthentication = qfalse;

	// EB7: guard covers CA_CONNECTING + CA_CHALLENGING and any state
	// between disconnected and fully active.
	if ( clientActiveApp->state <= CA_DISCONNECTED || clientActiveApp->state >= CA_ACTIVE )
		return;
	if ( !( transport && transport->get_error
	     && transport->get_error( msg, sizeof(msg), &errorKind ) ) )
		return;

	retryTarget[0] = '\0';
	if ( errorKind == NET_CONNECT_ERROR_AUTH_REFUSED
	     && clientActiveApp->clc.joinAttempt.browserOrigin ) {
		retryAuthentication = qtrue;
		retryGeneration = clientActiveApp->clc.joinAttempt.selectionGeneration;
		Q_strncpyz( retryTarget, clientActiveApp->clc.joinAttempt.target,
			sizeof( retryTarget ) );
	}

	// Consume before CL_Disconnect so the error slot is clean on retry.
	if ( transport && transport->clear_error )
		transport->clear_error();

	Com_Log( SEV_WARN, LOG_CH(ch_client),
		"Connect failed kind=%d browser_retry=%d\n", (int)errorKind,
		retryAuthentication ? 1 : 0 );
	if ( !retryAuthentication ) {
		Com_SetLastError( "%s", msg );
	}
	CL_Disconnect( clientActiveApp, qfalse );

	if ( retryAuthentication
	     && CL_WiredUI_ShowJoinPasswordRetry( retryTarget, retryGeneration ) ) {
		return;
	}

	if ( cls.uiStarted ) {
		// UI is still up — show the error dialog directly.
		UI_CALL_SET_ACTIVE( UIMENU_MAIN );
		CL_WiredUI_ShowError( "Connection Failed", msg, qtrue );
	} else {
		// Renderer is down (SV_SpawnServer wiped it).  Restart everything
		// and let the deferred check in CL_StartHunkUsers show the dialog.
		CL_QueueErrorPopup( CL_ActiveApp(), "Connection Failed", msg, qtrue );
		CL_FlushMemory();
	}
}

/*
============================
CL_SyncPresentationResolution

The renderer-facing glConfig can legitimately use the internal 3D render
extent. Client presentation code cannot: it must remain in the receipt's
native-output UI domain so render scaling never enlarges HUD/menu/console
geometry. The vertical physical/logical ratio is also the console's DPI
factor; WiredUI derives the same ratio in its compositor.
============================
*/
static void CL_SyncPresentationResolution( qboolean force ) {
	const wiredDisplayResolutionReceipt_t *receipt =
		WiredDisplay_GetActiveResolutionReceipt();
	const wiredDisplayExtentDomains_t *extents;
	float consoleFactor;
	qboolean changed;

	if ( !receipt || receipt->surfaceGeneration == 0u ) return;
	if ( !force && receipt->surfaceGeneration == s_clientPresentationGeneration ) return;
	extents = &receipt->extents;
	if ( extents->uiWidth == 0u || extents->uiHeight == 0u
			|| extents->logicalWidth == 0u || extents->logicalHeight == 0u ) return;

	changed = cls.glconfig.vidWidth != (int)extents->uiWidth
		|| cls.glconfig.vidHeight != (int)extents->uiHeight
		|| cls.glconfig.vidWidthLogical != (int)extents->logicalWidth
		|| cls.glconfig.vidHeightLogical != (int)extents->logicalHeight;
	cls.glconfig.vidWidth = (int)extents->uiWidth;
	cls.glconfig.vidHeight = (int)extents->uiHeight;
	cls.glconfig.vidWidthLogical = (int)extents->logicalWidth;
	cls.glconfig.vidHeightLogical = (int)extents->logicalHeight;
	cls.glconfig.windowAspect = (float)extents->uiWidth / (float)extents->uiHeight;
	consoleFactor = (float)extents->uiHeight / (float)extents->logicalHeight;
	cls.con_factor = consoleFactor > 0.0f ? consoleFactor : 1.0f;
	s_clientPresentationGeneration = receipt->surfaceGeneration;

	if ( changed || force ) {
		cls.glconfigGeneration++;
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"client-ui-resolution generation=%llu logical=%ux%u ui=%ux%u dpi=%.3f\n",
			(unsigned long long)receipt->surfaceGeneration,
			extents->logicalWidth, extents->logicalHeight,
			extents->uiWidth, extents->uiHeight, consoleFactor );
	}
}

qboolean wired_has_client_peers( void ) {
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i )
		if ( &clientApps[i] != clientActiveApp && clientApps[i].generation ) return qtrue;
	return qfalse;
}

// Local view mods share the server protocol and current world. Never change
// process fs_game, the listen server, or the connection during publication.
static wired_app_token_t wired_switch_target;
static char wired_switch_dir[MAX_QPATH];

static void wired_app_game_f( void ) {
	const char *index = Cmd_Argv(1), *dir = Cmd_Argv(2);
	if ( Cmd_Argc() != 3 || !index[0] || index[1] || index[0] < '0' ||
			index[0] - '0' >= MAX_LOCAL_CGAME_VMS || !dir[0] || strlen(dir) >= MAX_QPATH ||
			FS_InvalidGameDir(dir) ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "usage: app_game <local app slot> <mod directory>\n" );
		return;
	}
	if ( wired_switch_target.generation ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "app_game: switch pending\n" );
		return;
	}
	wired_switch_target = wired_level_token( &clientApps[index[0] - '0'] );
	Q_strncpyz( wired_switch_dir, dir, sizeof(wired_switch_dir) );
	if ( !wired_switch_target.generation ) Com_Log( SEV_INFO, LOG_CH(ch_client), "app_game: inactive view\n" );
}

static void wired_switch_mod( void ) {
	clientApp_t *app = wired_app_resolve( wired_switch_target );
	wired_switch_target.generation = 0;
	if ( !app || ( app != clientActiveApp && !app->viewClient ) || app->state != CA_ACTIVE || !app->cgvm || app->cgvm->dllHandle ||
			app->clc.demoplaying || cl_connectedToPureServer || !com_sv_running->integer ||
			Cvar_VariableIntegerValue("sv_pure") || wired_fs_live_handles(app->contentScopeId) ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "app_game: requires an active, non-pure local WASM app without open files\n" );
		return;
	}
	int slot = (int)(app - clientApps);
	clientApp_t *stage = calloc( 1, sizeof(*stage) );
	if ( !stage ) return;
	stage->viewClient = qtrue;
	stage->localMod = qtrue;
	// A collision syscall can drop before restoring its caller's binding.
	cmWorld_t *previous = CM_BindWorld( NULL );
	cl_frameApp = stage;
	volatile qboolean publish = qfalse;
	if ( Q_setjmp( stage->appAbortFrame ) ) {
		Com_ClearLastError();
	} else {
		wired_init_identity( stage );
		stage->contentScopeId = CL_AllocateContentScopeId();
		Q_strncpyz( stage->contentGameDir, wired_switch_dir, sizeof(stage->contentGameDir) );
		publish = CL_MountContentLayers( stage, slot ) && wired_prepare_mod( app, stage );
	}
	cl_frameApp = clientActiveApp;
	CM_BindWorld( previous );
	wired_finish_mod( app, stage, publish );
	if ( publish ) {
#if FEAT_WIRED_UI && !defined(__EMSCRIPTEN__)
		wired_export_publish( app, qfalse );
#endif
		wired_app_lua_close( &app->script );
		Cvar_UnsetScope( app->preferenceScope );
		CL_ReleaseContentScope( app );
		app->localMod = qtrue;
		app->generation = stage->generation;
		app->preferenceScope = stage->preferenceScope;
		app->fileProfile = stage->fileProfile;
		app->contentScopeId = stage->contentScopeId;
		app->contentScopeMounted = stage->contentScopeMounted;
		Q_strncpyz( app->contentGameDir, stage->contentGameDir, sizeof(app->contentGameDir) );
	} else {
		CL_ReleaseContentScope( stage );
		Cvar_UnsetScope( stage->preferenceScope );
	}
	free( stage );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "app_game %d %s %s\n", slot, wired_switch_dir, publish ? "published" : "rejected" );
}

/*
==================
CL_Frame
==================
*/
void CL_Frame( int msec, int realMsec ) {
	if ( !com_cl_running->integer ) {
		return;
	}

	if ( wired_switch_target.generation ) wired_switch_mod();
	wired_frame_rate_sample( &cls.frameRate, com_frameTimeUsec );
	CL_SyncPresentationResolution( qfalse );

#if FEAT_WIRED_UI
#ifndef __EMSCRIPTEN__
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		wired_connect_request_t *pending = &wired_pending_connect[i];
		if ( !pending->token.generation ) continue;
		clientApp_t *target = wired_app_resolve( pending->token );
		pending->token.generation = 0;
		if ( !target || SDL_GetTicksNS() >= pending->expires ) continue;
		char normalized[sizeof(target->servername)];
		netadr_t addr;
		if ( CL_NormalizeServerAddress( pending->host, NA_UNSPEC, normalized, sizeof(normalized), &addr ) )
			wired_connect_game( target, normalized, &addr );
		else COM_WARN( LOG_CH(ch_client), "Bad server address\n" );
	}
#endif
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *canvas = wired_canvas_at( i );
		if ( canvas ) wired_canvas_service( canvas );
	}
	CL_PROF(store, WiredStore_BeginFrame());
	/* Keep Clay layout state coherent.
	 * Does NOT yet drive rendering — SCR_DrawScreenField still dispatches
	 * panels below. Later passes take over rendering and retire the legacy
	 * dispatcher (docs/wiredui-compositor-spec.md §13). */
	WiredUI_CompositorFrame( cls.realtime );
#endif

	// save the msec before checking pause
	cls.realFrametime = realMsec;


	/* Boot auto-push retired: at CA_DISCONNECTED the bg_attract layer is
	 * the sole visible surface (policy/bg_attract.c gates only on
	 * clientActiveApp->state). The first non-ESC keypress / mouse click promotes the
	 * user into the main menu (cl_keys.c CL_KeyDownEvent first-input
	 * branch). Error-recovery transitions (timeout, connect-failed,
	 * deferred connect error) still call UI_CALL_SET_ACTIVE(UIMENU_MAIN)
	 * explicitly elsewhere to surface the error dialog over main. */

	// if recording an avi, lock to a fixed fps
	if ( CL_VideoRecording() && msec ) {
		// save the current screen
		if ( clientActiveApp->state == CA_ACTIVE || cl_forceavidemo->integer ) {
			float fps, frameDuration;

			if ( com_timescale->value > 0.0001f )
				fps = MIN( cl_aviFrameRate->value / com_timescale->value, 1000.0f );
			else
				fps = 1000.0f;

			frameDuration = MAX( 1000.0f / fps, 1.0f ) + clientActiveApp->clc.aviVideoFrameRemainder;

			CL_TakeVideoFrame();

			msec = (int)frameDuration;
			clientActiveApp->clc.aviVideoFrameRemainder = frameDuration - msec;

			realMsec = msec; // sync sound duration
		}
	}

	if ( cl_autoRecordDemo->integer && !clientActiveApp->clc.demoplaying ) {
		if ( clientActiveApp->state == CA_ACTIVE && !clientActiveApp->clc.demorecording ) {
			// If not recording a demo, and we should be, start one
			qtime_t	now;
			char		mapName[ MAX_QPATH ];
			char		serverName[ MAX_OSPATH ];

			Com_RealTime( &now );
			const char *nowString = va( "%04d%02d%02d%02d%02d%02d",
					1900 + now.tm_year,
					1 + now.tm_mon,
					now.tm_mday,
					now.tm_hour,
					now.tm_min,
					now.tm_sec );

			Q_strncpyz( serverName, clientActiveApp->servername, MAX_OSPATH );
			// Replace the ":" in the address as it is not a valid
			// file name character
			char *p = strchr( serverName, ':' );
			if ( p ) {
				*p = '.';
			}

			Q_strncpyz( mapName, COM_SkipPath( clientActiveApp->cl.mapname ), sizeof( clientActiveApp->cl.mapname ) );
			COM_StripExtension(mapName, mapName, sizeof(mapName));

			Cbuf_ExecuteText( EXEC_NOW,
					va( "record %s-%s-%s", nowString, serverName, mapName ) );
		}
		else if ( clientActiveApp->state != CA_ACTIVE && clientActiveApp->clc.demorecording ) {
			// Recording, but not CA_ACTIVE, so stop recording
			CL_StopRecord_f();
		}
	}

	// decide the simulation time
	cls.frametime = msec;
	cls.realtime += msec;

	if ( cl_timegraph->integer ) {
		SCR_DebugGraph( msec * 0.25f );
	}

	CL_PROF(userinfo, CL_CheckUserinfo());
	if ( !clientActiveApp->clc.demoplaying ) { CL_PROF(misc, CL_CheckConnectError()); }
	if ( !clientActiveApp->clc.demoplaying ) { CL_PROF(misc, CL_CheckTimeout()); }
	CL_PROF(send,    CL_SendCmd());
	if ( activeFrame && wired_perf_tracing() ) activeFrame->sendEndNs = Sys_NanoTime();
	/* Per-app outbound ACK (in-process-queue L5): the integrated host sent its
	 * acks via CL_SendCmd above (with real usercmds); every OTHER live app must
	 * still ack-send each frame so the server's delta baseline for its connection
	 * does not starve. At N=1 there is no non-focused live app -> zero iterations
	 * -> byte-identical (clientActiveApp is the only connected app). */
	for ( int ai = 0; ai < MAX_LOCAL_CGAME_VMS; ai++ ) {
		clientApp_t *other = &clientApps[ai];
		if ( other == clientActiveApp )
			continue;
		if ( other->lifecycle == WIRED_APP_SUSPENDED ) continue;
		if ( other->runtime == WIRED_RUNTIME_GAME && other->state >= CA_CONNECTING &&
			 (!wired_quic_live( wired_transport_slot( ai ) ) ||
			  (other->state == CA_CONNECTING && cls.realtime - other->clc.connectTime > cl_timeout->integer * 1000)) ) {
			COM_WARN( LOG_CH(ch_client), "Connection lost to %s\n", other->servername );
			CL_Disconnect( other, qfalse );
			continue;
		}
		if ( other->state >= CA_CONNECTED ) {
			/* Point the faulting-app cursor at the app being serviced so a
			 * recoverable error here drops THIS app (not the focused one), and
			 * arm THIS app's per-frame recovery point so the TERM_CLIENT_DROP
			 * longjmp (Com_Terminate → cl_frameApp->appAbortFrame) lands in an
			 * armed buffer. A drop during this app's service (e.g. CL_SetCGameTime
			 * → Com_Terminate) tears the app down in Com_Terminate, longjmps here,
			 * and we continue to the next app — the focused app + other apps
			 * survive. N=1: this loop has zero iterations, so EDIT 5 never runs. */
			cl_frameApp = other;
			if ( Q_setjmp( other->appAbortFrame ) ) {
				CL_AbortFrame();
				wired_peer_failed( other, com_errorMessage );
				continue;                        // survive: skip to the next app
			}
			if ( other->viewClient && other->clc.demoplaying ) {
				if ( other->state == CA_CONNECTED && !other->cgvm ) {
					CL_ReadDemoMessage( other );
					if ( other->state != CA_CONNECTED ) continue;
				}
			} else if ( !other->viewClient || other->state != CA_ACTIVE ) {
				CL_SendAckOnly( other );
			}
			/* A non-focused client without a cgame VM (a runtime-headless
			 * bot/MCP client) advances its own state machine here — the
			 * input-focused client runs the full CL_SetCGameTime path below.
			 * Graphical peers initialize and advance their own VM below. */
			if ( !other->cgvm ) {
				/* Once its gamestate has been ingested (CA_CONNECTED), prime the
				 * headless client to CA_PRIMED without a cgame VM and tell the
				 * server it is ready; from CA_PRIMED, CL_DriveHeadlessApp enters
				 * the world on the first snapshot. */
				if ( other->state == CA_CONNECTED && other->cl.gameState.dataCount > 1 ) {
					if ( other->viewClient ) {
						other->cgameStarted = qtrue;
						CL_InitCGame( other );
						if ( re.SelectWorld ) re.SelectWorld( (int)( clientActiveApp - clientApps ) );
					} else {
						CL_PrimeHeadlessApp( other );
					}
					if ( !other->clc.demoplaying ) WN_ClientSendReady( wired_transport_slot( (int)(other - clientApps) ) );
				}
				if ( !other->cgvm ) CL_DriveHeadlessApp( other );
			} else {
				/* A non-focused client that has its own cgame VM advances its own
				 * snapshot interpolation + world time each frame so its viewport
				 * renders a live scene, without it holding input focus. The render
				 * is pulled by the compositor through this client's registered
				 * viewport provider; here we only advance time/state. */
				CL_SetCGameTime( other );
#if FEAT_WIRED_UI
				if ( other->runtime == WIRED_RUNTIME_GAME && wired_app_resolve( wired_foreground ) == other )
					wired_focus( ai );
#endif
			}
		}
	}
	/* Restore the cursor to the focused app for the remainder of the frame
	 * (focused CL_SetCGameTime + the render path); the boundary in common.c
	 * also re-arms it to clientActiveApp next frame. */
	cl_frameApp = clientActiveApp;
	CL_PROF(resend,  CL_CheckForResend());
#if FEAT_WIRED_UI
	if ( clientActiveApp->state == CA_ACTIVE && wired_first_canvas( NULL ) ) {
		CL_PROF(cgtime, wired_advance_game( clientActiveApp ));
	} else
#endif
	{
		CL_PROF(cgtime, CL_SetCGameTime( clientActiveApp ));
	}
	wired_sync_listener();
	if ( activeFrame && wired_perf_tracing() ) activeFrame->gameTimeEndNs = Sys_NanoTime();
	CL_PROF(misc,    CL_CheckMatchAlerts());
	cls.framecount++;
#if FEAT_WIRED_UI
	/* C-14 follow-up A: per-frame state publishers — fire BEFORE
	 * SCR_UpdateScreen so the compositor emit walk (inside
	 * SCR_DrawScreenField) reads current-frame values, eliminating the
	 * one-frame lag from the previous render-time publisher sites at
	 * CL_DrawLoadingScreen top + WiredUI_DrawConnectScreen top.
	 * Each publisher self-gates on clientActiveApp->state range to match the legacy
	 * SCR invocation conditions (CA_CONNECTING through CA_PRIMED). */
	CL_PublishLoadingState();
	CL_PublishConnectState();
#endif
	if ( activeFrame && wired_perf_tracing() ) activeFrame->screenNs = Sys_NanoTime();
	SCR_UpdateScreen();
	CL_PROF(sound,   S_Update( realMsec ));
	CL_PROF(misc,    SCR_RunCinematic());
	CL_PROF(misc,    Con_RunConsole( ( Key_GetCatcher() & KEYCATCH_CONSOLE ) != 0, cls.realFrametime ));
}


//============================================================================

/*
============
CL_ShutdownRef
============
*/
static void CL_ShutdownRef( refShutdownCode_t code ) {
#if defined(__APPLE__) && FEAT_WIRED_UI
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *canvas = wired_canvas_at( i );
		if ( canvas ) wired_canvas_detach( canvas->ui.canvas.worker );
	}
#endif
	frameTimeline.deadline.periodUs = 0;
	activeFrame = NULL;

	// Drop the /meminfo GPU hook before the renderer tears down — re.GetMemoryBudget
	// would dangle once the DLL unloads. Re-registered by the next CL_InitRenderer.
	Com_RegisterGpuMemReport( NULL );

#ifdef USE_RENDERER_DLOPEN
	if ( s_cl_renderer_mod != -1 && cl_renderer->modificationCount != s_cl_renderer_mod ) {
		code = REF_UNLOAD_DLL;
	}
#endif

	// clear and mute all sounds until next registration
	// S_DisableSounds();

	if ( code >= REF_DESTROY_WINDOW ) { // +REF_UNLOAD_DLL
		// shutdown sound system before renderer
		// because it may depend from window handle
		S_Shutdown();
	}

	// SCR_Done() drops screen state, then re.Shutdown releases the renderer's GPU
	// resources. Do NOT pump a render frame from here on — the render state is
	// mid-tear-down until the renderer re-initializes; a frame here would touch
	// freed resources.
	SCR_Done();

	CL_ProfileTelemetry_RendererStopping();
	if ( re.Shutdown ) {
		re.Shutdown( code );
	}
	wired_release_registrations();

#ifdef USE_RENDERER_DLOPEN
	if ( rendererLib ) {
		Sys_UnloadLibrary( rendererLib );
		rendererLib = NULL;
	}
	s_rendererLoadPath[0] = '\0';
#endif

	memset( &re, 0, sizeof( re ) );

	cls.rendererStarted = qfalse;
	cls.wiredUIStarted  = qfalse;
}


#ifdef USE_RENDERER_DLOPEN
/*
============
CL_TryNextRenderer

Advances `cl_renderer` to the next entry in s_renderer_fallback_list and
queues a vid_restart. Called from CL_InitRenderer when the just-loaded
renderer flagged a recoverable init failure (re.initFailed). The cursor
ONLY advances — a renderer that just failed is never retried within the
same fallback chain, so the walk is loop-safe by construction. If the
current value is not in the list, treat as before-head (start the walk
from list[0]). End-of-list ⇒ Com_Terminate(TERM_UNRECOVERABLE).
============
*/
static void CL_TryNextRenderer( const char *failed ) {
	int idx = -1;
	int next;
	for ( int i = 0; i < (int)ARRAY_LEN( s_renderer_fallback_list ); i++ ) {
		if ( failed && Q_stricmp( failed, s_renderer_fallback_list[i] ) == 0 ) {
			idx = i;
			break;
		}
	}
	// idx == -1 (current not in list) ⇒ start the walk from the head; otherwise
	// advance one. next == ARRAY_LEN means the last entry just failed.
	next = ( idx < 0 ) ? 0 : ( idx + 1 );
	if ( next >= (int)ARRAY_LEN( s_renderer_fallback_list ) ) {
		Com_Terminate( TERM_UNRECOVERABLE,
			"renderer fallback exhausted: '%s' (last in list) failed to initialize; no renderer could initialize",
			failed ? failed : "(null)" );
		return;
	}
	Com_Log( SEV_WARN, LOG_CH(ch_client),
		"renderer '%s' failed to initialize; advancing cl_renderer to '%s' and restarting video\n",
		failed ? failed : "(null)", s_renderer_fallback_list[next] );
	Cvar_Set( "cl_renderer", s_renderer_fallback_list[next] );
	// Run the restart inline (not via Cbuf_AddText) so we re-enter
	// CL_InitRenderer with the new cl_renderer BEFORE the outer
	// CL_StartHunkUsers continues — otherwise it would invoke re.RegisterShader
	// / CL_Characters_* on the half-initialised declined renderer (vk dispatch
	// tables intact but vk state never came up). REF_DESTROY_WINDOW; the
	// cl_renderer modificationCount bump inside CL_ShutdownRef escalates it
	// to REF_UNLOAD_DLL so the previous DLL is unloaded.
	CL_Vid_Restart( REF_DESTROY_WINDOW );
}
#endif


/*
============
CL_InitRenderer
============
*/
static void CL_InitRenderer( void ) {

	// fixup renderer -EC-
	if ( !re.BeginRegistration ) {
		CL_InitRef();
	}

	// this sets up the renderer and calls R_Init
	re.BeginRegistration( &cls.glconfig );

#ifdef USE_RENDERER_DLOPEN
	// Recoverable init-failure poll. The renderer mutates s_re_dll->initFailed
	// from inside BeginRegistration when a runtime check (e.g. GPU caps)
	// makes it non-viable. The engine-side `re` is a stale COPY made at
	// CL_InitRef time, so the flag must be re-read via s_re_dll. On a
	// recoverable failure, advance cl_renderer + vid_restart and bail before
	// touching re.RegisterShader / SCR_Init / etc.
	if ( s_re_dll != NULL && s_re_dll->initFailed ) {
		re.initFailed = qtrue;
		CL_TryNextRenderer( cl_renderer ? cl_renderer->string : NULL );
		return;
	}
#endif

	/* BeginRegistration returns the renderer's private render-domain glConfig.
	 * Rebind the client copy to the presentation receipt before any UI/font/HUD
	 * resource or layout initialization consumes it. */
	CL_SyncPresentationResolution( qtrue );

	// Surface the renderer's GPU memory budget in /meminfo (qcommon owns the
	// command but can't reach the renderer; this client hook bridges it).
	Com_RegisterGpuMemReport( CL_GpuMemReport );

	// load character sets
	cls.whiteShader = re.RegisterShader( "*white" );
	cls.consoleShader = wired_system_only() ? cls.whiteShader : re.RegisterShader( "console" );
	// Phase 7.15.4-a class-B pin: the console background is a persistent, client-
	// cached handle bound every console frame without re-resolving residency, so
	// the texture-LRU must never evict it. (*white is already class-A pinned by
	// its '*' name.) Dark in 7.15.4-a — the pin has no reader yet.
	if ( re.PinShaderImages ) re.PinShaderImages( cls.consoleShader );

	Con_CheckResize();

	// Defensive guard: smallchar_width (the DPI-scaled runtime console cell
	// width, set in wired/ui/elements/console.c) can still be 0 on the map-load
	// path when this recompute runs before the console UI element has
	// initialised — a bare divide there is a div-by-zero crash that kills the
	// loading render. Fall back to the base SMALLCHAR_WIDTH so the field width
	// stays sane. The real init-ordering (why it's 0 here) is the rel-migration's
	// to settle; this is only the minimal crash guard.
	{
		int consoleCharW = ( smallchar_width > 0 ) ? smallchar_width : SMALLCHAR_WIDTH;
		g_console_field_width = ( cls.glconfig.vidWidth / consoleCharW ) - 2;
	}
	g_consoleField.widthInChars = g_console_field_width;

	SCR_Init();
}


/*
============================
CL_StartHunkUsers

Restart client subsystems as needed after level teardown.
This is the only place that any of these functions are called from
============================
*/
void CL_StartHunkUsers( void ) {

	if ( !com_cl_running || !com_cl_running->integer ) {
		return;
	}

	if ( clientActiveApp->state >= CA_LOADING ) {
		// try to apply map-depending configuration from cvar cl_mapConfig_<mapname> cvars
		const char *info = clientActiveApp->cl.gameState.stringData + clientActiveApp->cl.gameState.stringOffsets[ CS_SERVERINFO ];
		const char *mapname = Info_ValueForKey( info, "mapname" );
		if ( mapname && *mapname != '\0' ) {
			const char *fmt = "cl_mapConfig_%s";
			const char *cmd = Cvar_VariableString( va( fmt, mapname ) );
			if ( cmd && *cmd != '\0' ) {
				Cbuf_AddText( cmd );
				Cbuf_AddText( "\n" );
			} else {
				// apply mapname "default" if present
				cmd = Cvar_VariableString( va( fmt, "default" ) );
				if ( cmd && *cmd != '\0' ) {
					Cbuf_AddText( cmd );
					Cbuf_AddText( "\n" );
				}
			}
		}
	}

	if ( !cls.rendererStarted ) {
		cls.rendererStarted = qtrue;
		CL_InitRenderer();
		CL_Characters_RegisterIcons();
	}

	if ( !cls.soundStarted ) {
		cls.soundStarted = qtrue;
		S_Init();
	}

	if ( !cls.soundRegistered ) {
		cls.soundRegistered = qtrue;
		S_BeginRegistration();
	}

#if FEAT_WIRED_UI
	if ( !cls.wiredUIStarted ) {
		cls.wiredUIStarted = qtrue;
		if ( !WiredUI_Init( clientActiveApp->state >= CA_AUTHORIZING && clientActiveApp->state < CA_ACTIVE ) ) {
			/* V-25/V-26 (2026-05-25): graceful failure policy.
			 * wui_required=1 → fatal (UI unrecoverable from here).
			 * wui_required=0 → SEV_WARN + headless fallback; the engine
			 * continues but WiredUI_RenderFrame's !wui_clay_initialized
			 * gate keeps per-frame work a no-op. */
			if ( Cvar_VariableIntegerValue( "wui_required" ) != 0 ) {
				Com_Terminate( TERM_CLIENT_DROP,
					"WiredUI init failed and wui_required=1" );
			} else {
				Com_Log( SEV_WARN, LOG_CH(ch_client),
					"WiredUI init failed (wui_required=0); continuing "
					"headless without UI mode\n" );
			}
		}
	}
#endif

	if ( !cls.uiStarted ) {
		cls.uiStarted = qtrue;

		// Show any connect error that was deferred across the UI restart
		// triggered by CL_Disconnect() inside CL_CheckConnectError.
		if ( CL_ActiveApp()->pendingErrorMessage[0] ) {
			char pendingTitle[64];
			char pendingMsg[512];
			qboolean pendingRetryable = CL_ActiveApp()->pendingErrorRetryable;
			Q_strncpyz( pendingTitle, CL_ActiveApp()->pendingErrorTitle,
				sizeof( pendingTitle ) );
			Q_strncpyz( pendingMsg, CL_ActiveApp()->pendingErrorMessage,
				sizeof( pendingMsg ) );
			CL_ActiveApp()->pendingErrorTitle[0] = '\0';
			CL_ActiveApp()->pendingErrorMessage[0] = '\0';
			CL_ActiveApp()->pendingErrorRetryable = qfalse;
			UI_CALL_SET_ACTIVE( UIMENU_MAIN );
			// Publish the message into com_errorMessage — the error_popup.wui
			// dialog binds its text field to that cvar. It was set earlier by
			// Com_SetLastError when the connect failed, but the failure was
			// deferred across a UI restart and intervening errors may have
			// overwritten it, so set it explicitly to the message we are about
			// to show. Without this the dialog appears with empty text.
			Com_SetLastError( "%s", pendingMsg );
			CL_WiredUI_ShowError( pendingTitle[0] ? pendingTitle : "Error",
				pendingMsg, pendingRetryable );
		}
	}
}


/*
============
CL_RefMalloc
============
*/
static void *CL_RefMalloc( size_t size ) {
	return Z_TagMalloc( size, TAG_RENDERER );
}

// Legacy renderer imports have no world argument. Synchronous calls
// inherit the executing cgame slot, or the primary view outside a VM.
static qboolean CL_BindRenderCollision( cmWorld_t **previous ) {
	vm_t *vm = VM_ActiveNativeVM();
	clientApp_t *app = vm && vm->index == VM_CGAME
		? &clientApps[VM_CgameInstance( vm )] : clientActiveApp;
	if ( !app || !app->collision ) return qfalse;
	*previous = CM_BindWorld( app->collision );
	return qtrue;
}

static byte *CL_ClusterPVS( int cluster ) {
	cmWorld_t *previous;
	if ( !CL_BindRenderCollision( &previous ) ) return NULL;
	byte *result = CM_ClusterPVS( cluster );
	CM_BindWorld( previous );
	return result;
}

static int CL_PointContents( const vec3_t point, clipHandle_t model ) {
	cmWorld_t *previous;
	if ( !CL_BindRenderCollision( &previous ) ) return 0;
	int result = CM_PointContents( point, model );
	CM_BindWorld( previous );
	return result;
}

static int CL_NumBrushes( void ) {
	cmWorld_t *previous;
	if ( !CL_BindRenderCollision( &previous ) ) return 0;
	int result = CM_NumBrushes();
	CM_BindWorld( previous );
	return result;
}

static void CL_GetBrushData( int idx, int *contents, int *shaderNum, const char **name,
		float mins[3], float maxs[3], int *sides ) {
	cmWorld_t *previous;
	if ( !CL_BindRenderCollision( &previous ) ) return;
	CM_GetBrushData( idx, contents, shaderNum, name, mins, maxs, sides );
	CM_BindWorld( previous );
}

static void CL_GetBrushSideData( int brush, int side, int *plane, float normal[3],
		float *dist, int *shaderNum, const char **name ) {
	cmWorld_t *previous;
	if ( !CL_BindRenderCollision( &previous ) ) return;
	CM_GetBrushSideData( brush, side, plane, normal, dist, shaderNum, name );
	CM_BindWorld( previous );
}

static void CL_DrawDebugSurface( void (*draw)(int, int, float *) ) {
	cmWorld_t *previous;
	if ( !CL_BindRenderCollision( &previous ) ) return;
	CM_DrawDebugSurface( draw );
	CM_BindWorld( previous );
}

static void CL_BoxTrace( trace_t *out, const vec3_t start, const vec3_t end,
		const vec3_t mins, const vec3_t maxs, clipHandle_t model, int mask, qboolean capsule ) {
	cmWorld_t *previous;
	if ( !CL_BindRenderCollision( &previous ) ) {
		memset( out, 0, sizeof( *out ) );
		out->fraction = 1;
		VectorCopy( end, out->endpos );
		return;
	}
	CM_BoxTrace( out, start, end, mins, maxs, model, mask, capsule );
	CM_BindWorld( previous );
}

static void *CL_RefWorldLevelAlloc( int worldIndex, size_t size,
	size_t alignment ) {
	int appIndex = worldIndex;
	if ( worldIndex >= RENDER_DISTANT_WORLD_BASE )
		appIndex -= RENDER_DISTANT_WORLD_BASE;
	if ( worldIndex < 0 || worldIndex >= MAX_RENDER_WORLDS
			|| appIndex < 0 || appIndex >= MAX_LOCAL_CGAME_VMS ) {
		Com_Terminate( TERM_UNRECOVERABLE,
			"CL_RefWorldLevelAlloc: invalid world owner %d", worldIndex );
	}
	if ( !AppMemory_IsInitialized( &clientApps[appIndex].memory ) ) {
		Com_Terminate( TERM_UNRECOVERABLE,
			"CL_RefWorldLevelAlloc: world owner %d is not initialized", worldIndex );
	}
	return Level_Alloc( &clientApps[appIndex].memory, size, alignment );
}

static size_t CL_RefWorldLevelUsed( int worldIndex ) {
	int appIndex = worldIndex;
	if ( worldIndex >= RENDER_DISTANT_WORLD_BASE )
		appIndex -= RENDER_DISTANT_WORLD_BASE;
	if ( worldIndex < 0 || worldIndex >= MAX_RENDER_WORLDS
			|| appIndex < 0 || appIndex >= MAX_LOCAL_CGAME_VMS ||
		!AppMemory_IsInitialized( &clientApps[appIndex].memory ) ) {
		return 0;
	}
	return Arena_Used( clientApps[appIndex].memory.levelArena );
}


/*
============
CL_RefFreeAll
============
*/
static void CL_RefFreeAll( void ) {
	Z_FreeTags( TAG_RENDERER );
}


/*
============
CL_ScaledMilliseconds
============
*/
int CL_ScaledMilliseconds( void ) {
	return Sys_Milliseconds()*com_timescale->value;
}


/*
============
CL_IsMinimized
============
*/
static qboolean CL_IsMininized( void ) {
	return gw_minimized;
}


/*
============
CL_SetScaling

Sets console chars height
============
*/
static void CL_SetScaling( float factor, int captureWidth, int captureHeight ) {

	cls.con_factor = factor;

	// set custom capture resolution
	clientActiveApp->captureWidth = captureWidth;
	clientActiveApp->captureHeight = captureHeight;
}


/*
============
CL_InitRef
============
*/
static void QDECL RI_Log( log_severity_t severity, const char *fmt, ... ) {
	va_list args;
	va_start( args, fmt );
	Com_Logv( severity, LOG_CH(ch_renderer), fmt, args );
	va_end( args );
}

/*
============
RI_LogCh — channel-aware sink for the rilog-channel-mechanism (Turn A).
The renderer DLL caches the channel id from ri.GetLogChannel (engine-side
Log_GetChannel) per TU; here we just dispatch to Com_Logv with that id.
The legacy RI_Log above stays for the unmigrated ri.Log call sites — they
all route to the `renderer` root channel.
============
*/
static void QDECL RI_LogCh( int channel, log_severity_t severity, const char *fmt, ... ) {
	va_list args;
	va_start( args, fmt );
	Com_Logv( severity, channel, fmt, args );
	va_end( args );
}

/*
=================
CL_RendererLoadPath

Physical path the renderer DLL was dlopen'd from, for the sysinfo "loaded-from"
diagnostic. "" before load / after shutdown. With a statically-linked renderer
(no dlopen) there is no separate file → reports "(static renderer)".
=================
*/
const char *CL_RendererLoadPath( void ) {
#ifdef USE_RENDERER_DLOPEN
	return s_rendererLoadPath;
#else
	return "(static renderer)";
#endif
}

static qboolean CL_RefResolveResource( const char *name, char *canonicalPath,
		size_t canonicalPathSize, uint64_t *sourceId, uint64_t *byteSize,
		unsigned *fsGeneration ) {
	fsResolvedResource_t resolved;

	if ( !canonicalPath || canonicalPathSize == 0
			|| !FS_ResolveResource( name, &resolved )
			|| strlen( resolved.canonicalPath ) >= canonicalPathSize ) {
		return qfalse;
	}
	Q_strncpyz( canonicalPath, resolved.canonicalPath, canonicalPathSize );
	if ( sourceId ) *sourceId = resolved.sourceId;
	if ( byteSize ) *byteSize = resolved.size;
	if ( fsGeneration ) *fsGeneration = resolved.fsGeneration;
	return qtrue;
}

static void CL_InitRef( void ) {
	refimport_t	rimp;
	refexport_t	*ret;
#ifdef USE_RENDERER_DLOPEN
	GetRefAPI_t		GetRefAPI;
	char			dllName[ MAX_OSPATH ], *ospath;
#endif

	CL_InitGLimp_Cvars();

	Com_Log( SEV_INFO, LOG_CH(ch_client), "----- Initializing Renderer ----\n" );

#ifdef USE_RENDERER_DLOPEN

#if defined (__linux__) && defined(__i386__)
#define REND_ARCH_STRING "x86"
#else
#define REND_ARCH_STRING ARCH_STRING
#endif

	Com_sprintf( dllName, sizeof( dllName ), RENDERER_PREFIX "_%s_" REND_ARCH_STRING DLL_EXT, cl_renderer->string );
	// FS_GetInstallBinaryPath returns Contents/MacOS on macOS, fs_installpath
	// elsewhere — covers both the .app bundle and the flat-dir layouts.
	ospath = FS_BuildOSPath( FS_GetInstallBinaryPath(), dllName, NULL );
	rendererLib = Sys_LoadLibrary( ospath );
	if ( rendererLib )
	{
		// Copy NOW: FS_BuildOSPath returns a rotating static buffer.
		Q_strncpyz( s_rendererLoadPath, ospath, sizeof( s_rendererLoadPath ) );
	}
	if ( !rendererLib )
	{
		Cvar_ForceReset( "cl_renderer" );
		Com_sprintf( dllName, sizeof( dllName ), RENDERER_PREFIX "_%s_" REND_ARCH_STRING DLL_EXT, cl_renderer->string );
		ospath = FS_BuildOSPath( FS_GetInstallBinaryPath(), dllName, NULL );
		rendererLib = Sys_LoadLibrary( ospath );
		if ( rendererLib )
		{
			Q_strncpyz( s_rendererLoadPath, ospath, sizeof( s_rendererLoadPath ) );
		}
		if ( !rendererLib )
		{
			Com_Terminate( TERM_UNRECOVERABLE, "Failed to load renderer %s", dllName );
		}
	}

	GetRefAPI = Sys_LoadFunction( rendererLib, "GetRefAPI" );
	if( !GetRefAPI )
	{
		Com_Terminate( TERM_UNRECOVERABLE, "Can't load symbol GetRefAPI" );
		return;
	}

	s_cl_renderer_mod = cl_renderer->modificationCount;
#if defined(_WIN32) || defined(__APPLE__)
	wired_motion_renderer = !Q_stricmp( cl_renderer->string, "vulkan" ) ? WIRED_MOTION_VULKAN :
		!Q_stricmp( cl_renderer->string, "opengl" ) ? WIRED_MOTION_OPENGL :
#ifdef __APPLE__
		!Q_stricmp( cl_renderer->string, "metal" ) ? WIRED_MOTION_METAL :
#endif
		WIRED_MOTION_DEFAULT;
	wired_client_reset_pacing();
#endif
#endif

	memset( &rimp, 0, sizeof( rimp ) );

	rimp.Cmd_AddCommand = Cmd_AddCommand;
	rimp.Cmd_RemoveCommand = Cmd_RemoveCommand;
	rimp.Cmd_Argc = Cmd_Argc;
	rimp.Cmd_Argv = Cmd_Argv;
	rimp.Cmd_ExecuteText = Cbuf_ExecuteText;
	rimp.Log = RI_Log;
	// rilog-channel-mechanism Turn A — channel-aware refimport entries.
	// rimp.GetLogChannel lets the renderer DLL resolve named channels
	// (e.g. "renderer.init") and cache the integer id per-TU; rimp.LogCh
	// dispatches to that channel. R_LOG macros in the renderer wrap both.
	rimp.GetLogChannel = Log_GetChannel;
	rimp.LogCh         = RI_LogCh;
	// Floor the `renderer` root channel to WARN by default so the migrated
	// R_LOG(renderer.X, INFO, …) calls (and the still-unmigrated ri.Log
	// INFO sites, which route through the same root via RI_Log above)
	// stay silent in default builds. Inheritance via the dot-hierarchy
	// means every sub-channel that lacks its own override picks up WARN
	// from "renderer". User opts in per channel with `log renderer.init
	// info` (or `log renderer info` for the whole tree).
	{
		int rch = Log_GetChannel( "renderer" );
		if ( rch >= 0 && rch < log_channelCount ) {
			log_channels[ rch ].overrideSev = (int)SEV_WARN;
		}
		// renderer.screenshot overrides the root's WARN floor back to INFO:
		// the `screenshot` command's "Screenshot saved as ..." confirmation
		// is a deliberate, rare, user-facing event that must stay visible.
		// Only screenshot events route to this channel, so INFO floods
		// nothing.
		{
			int rchss = Log_GetChannel( "renderer.screenshot" );
			if ( rchss >= 0 && rchss < log_channelCount ) {
				log_channels[ rchss ].overrideSev = (int)SEV_INFO;
			}
		}
		// Renderer conformance receipts are sparse, machine-readable proof of
		// successful registration/content submission. Keep them visible even
		// while the noisy renderer hierarchy retains its WARN default.
		{
			int rchReceipt = Log_GetChannel( "renderer.receipt" );
			if ( rchReceipt >= 0 && rchReceipt < log_channelCount ) {
				log_channels[ rchReceipt ].overrideSev = (int)SEV_INFO;
			}
		}
		Log_ResolveAllChannels();
		// Pre-register the renderer sub-channels so they appear in
		// `log channels` output even before any R_LOG call hits them.
		// Lazy resolve would still work, but discoverability matters
		// for the workstream's UX. Each call is idempotent — if a TU's
		// R_LOG_DECLARE_CHANNEL has the same name, both share the id.
		(void)Log_GetChannel( "renderer.init"    );
		(void)Log_GetChannel( "renderer.shaders" );
		(void)Log_GetChannel( "renderer.assets"  );
		(void)Log_GetChannel( "renderer.vk"      );
		(void)Log_GetChannel( "renderer.gl"      );  /* Turn C — GL1/GL2 backend-internal logging */
		(void)Log_GetChannel( "renderer.ral"     );
		(void)Log_GetChannel( "renderer.hdr"     );
		(void)Log_GetChannel( "renderer.fbo"     );
		(void)Log_GetChannel( "renderer.timing"  );
		(void)Log_GetChannel( "renderer.cmd"     );
		(void)Log_GetChannel( "renderer.temporal" );
		(void)Log_GetChannel( "renderer.screenshot" );
		(void)Log_GetChannel( "renderer.receipt" );
	}
	rimp.Terminate = Com_Terminate;
	rimp.Milliseconds = CL_ScaledMilliseconds;
	rimp.FrameStage = wired_client_frame_stage;
	rimp.Microseconds = Sys_Microseconds;
	rimp.Malloc = CL_RefMalloc;
	rimp.FreeAll = CL_RefFreeAll;
	rimp.Free = Z_Free;

	/* Bridge the engine's qcommon/arena.c API into the
	 * renderer DLL so renderer-side persistent allocations register with
	 * the engine's process-global arena list (visible in /meminfo). */
	rimp.Arena_Create  = Arena_Create;
	rimp.Arena_Destroy = Arena_Destroy;
	rimp.Arena_Alloc   = Arena_Alloc;
	rimp.WorldLevelAlloc = CL_RefWorldLevelAlloc;
	rimp.WorldLevelUsed = CL_RefWorldLevelUsed;
	rimp.RegistrationAlloc = wired_registration_alloc;
	rimp.Hunk_AllocateTempMemory = Hunk_AllocateTempMemory;
	rimp.Hunk_FreeTempMemory = Hunk_FreeTempMemory;

	rimp.CM_ClusterPVS = CL_ClusterPVS;
	rimp.CM_PointContents = CL_PointContents;
	rimp.CM_NumBrushes = CL_NumBrushes;
	rimp.CM_GetBrushData = CL_GetBrushData;
	rimp.CM_GetBrushSideData = CL_GetBrushSideData;
	rimp.CM_DrawDebugSurface = CL_DrawDebugSurface;
	rimp.CM_BoxTrace = CL_BoxTrace;	/* sun-mask ray-cast bridge; cm.tracer dispatches q1/q3 */

	rimp.FS_ReadFile = FS_ReadFile;
	rimp.FS_FreeFile = FS_FreeFile;
	rimp.FS_WriteFile = FS_WriteFile;
	rimp.FS_FreeFileList = FS_FreeFileList;
	rimp.FS_ListFiles = FS_ListFiles;
	//rimp.FS_FileIsInPAK = FS_FileIsInPAK;
	rimp.FS_FileExists = FS_FileExists;
	rimp.FS_ResolveResource = CL_RefResolveResource;

	rimp.Map_Load = Map_Load;
	rimp.Map_Free = Map_Free;

	rimp.Cvar_Get = Cvar_Get;
	rimp.Cvar_Set = Cvar_Set;
	rimp.Cvar_SetValue = Cvar_SetValue;
	rimp.Cvar_CheckRange = Cvar_CheckRange;
	rimp.Cvar_SetDescription = Cvar_SetDescription;
	rimp.Cvar_VariableStringBuffer = Cvar_VariableStringBuffer;
	rimp.Cvar_VariableString = Cvar_VariableString;
	rimp.Cvar_VariableIntegerValue = Cvar_VariableIntegerValue;

	rimp.Cvar_SetGroup = Cvar_SetGroup;
	rimp.Cvar_CheckGroup = Cvar_CheckGroup;
	rimp.Cvar_ResetGroup = Cvar_ResetGroup;

	// cinematic stuff

	rimp.CIN_UploadCinematic = CIN_UploadCinematic;
	rimp.CIN_PlayCinematic = CIN_PlayCinematic;
	rimp.CIN_RunCinematic = CIN_RunCinematic;

	rimp.CL_WriteAVIVideoFrame = CL_WriteAVIVideoFrame;
	rimp.CL_SaveJPGToBuffer = CL_SaveJPGToBuffer;
	rimp.CL_SaveJPG = CL_SaveJPG;
	rimp.CL_LoadJPG = CL_LoadJPG;

	rimp.CL_IsMinimized = CL_IsMininized;
	rimp.CL_SetScaling = CL_SetScaling;

	rimp.Sys_SetClipboardBitmap = Sys_SetClipboardBitmap;
	rimp.Sys_SetClipboardImagePNG = Sys_SetClipboardImagePNG;
	rimp.Sys_LowPhysicalMemory = Sys_LowPhysicalMemory;
	rimp.Com_RealTime = Com_RealTime;

	rimp.GetCharacterSkin = CL_GetCharacterSkin;
	rimp.AssetLog_Event = AssetLog_Event;
	rimp.MetaRemap_Lookup = MetaRemap_LookupAdapter;

	rimp.GLimp_InitGamma = GLimp_InitGamma;
	rimp.GLimp_SetGamma = GLimp_SetGamma;

	// OpenGL API
#ifdef USE_OPENGL_API
	rimp.GLimp_Init = GLimp_Init;
	rimp.GLimp_InitOpenGL46 = GLimp_InitOpenGL46;
	rimp.GLimp_Shutdown = GLimp_Shutdown;
	rimp.GL_GetProcAddress = GL_GetProcAddress;
	rimp.GLimp_EndFrame = GLimp_EndFrame;
#endif

	// Vulkan API
#ifdef USE_VULKAN_API
	rimp.VKimp_Init = VKimp_Init;
	rimp.VKimp_Shutdown = VKimp_Shutdown;
	rimp.VK_GetInstanceProcAddr = VK_GetInstanceProcAddr;
	rimp.VK_GetInstanceExtensions = VK_GetInstanceExtensions;
	rimp.VK_CreateSurface = VK_CreateSurface;
#endif

	rimp.PresentationHost.schemaVersion = RAL_PRESENTATION_HOST_SCHEMA_VERSION;
	rimp.PresentationHost.context = NULL;
	rimp.PresentationHost.open = RALimp_PresentationOpen;
	rimp.PresentationHost.refresh = RALimp_PresentationRefresh;
	rimp.PresentationHost.borrow = RALimp_PresentationBorrow;
	rimp.PresentationHost.close = RALimp_PresentationClose;

	ret = GetRefAPI( REF_API_VERSION, &rimp );

	Com_Log( SEV_INFO, LOG_CH(ch_client), "-------------------------------\n");

	if ( !ret ) {
		Com_Terminate( TERM_UNRECOVERABLE, "Couldn't initialize refresh" );
	}

	re = *ret;
	CL_ProfileTelemetry_RendererStarted();
#ifdef USE_RENDERER_DLOPEN
	// Keep a pointer to the DLL's static refexport_t so the post-
	// BeginRegistration poll can observe the renderer's recoverable
	// init-failure mutation of initFailed.
	s_re_dll = ret;
#endif

	// unpause so the cgame definitely gets a snapshot and renders a frame
	Cvar_Set( "cl_paused", "0" );
}


//===========================================================================================


static void CL_SetChar_f( void ) {
	const char *arg;
	char name[ MAX_CVAR_VALUE_STRING ];
	char *slash;

	arg = Cmd_Argv( 1 );
	if ( arg[0] ) {
		// Support "char visor/gorre" shorthand — split on '/' to set skin too.
		char charBuf[ MAX_CVAR_VALUE_STRING ];
		if ( strlen( arg ) >= sizeof( charBuf ) ) {
			Com_Log( SEV_WARN, LOG_CH(ch_client), "char: selection too long\n" );
			return;
		}
		Q_strncpyz( charBuf, arg, sizeof( charBuf ) );
		slash = strchr( charBuf, '/' );
		if ( slash ) *slash = '\0';
		// The registry already parsed the character files. Validate before
		// changing either userinfo field, including the shorthand skin.
		if ( !CL_Characters_Get( charBuf ) ) {
			Com_Log( SEV_WARN, LOG_CH(ch_client), "char: no loaded character definition for '%s'\n", charBuf );
			return;
		}
		if ( slash ) Cvar_Set( "skin", slash + 1 );
		Cvar_Set( "char", charBuf );
	} else {
		Cvar_VariableStringBuffer( "char", name, sizeof( name ) );
		Com_Log( SEV_INFO, LOG_CH(ch_client), "char is set to %s\n", name );
	}
}

static void CL_SetSkin_f( void ) {
	const char *arg;
	char name[ MAX_CVAR_VALUE_STRING ];

	arg = Cmd_Argv( 1 );
	if ( arg[0] ) {
		Cvar_Set( "skin", arg );
	} else {
		Cvar_VariableStringBuffer( "skin", name, sizeof( name ) );
		Com_Log( SEV_INFO, LOG_CH(ch_client), "skin is set to %s\n", name );
	}
}


//===========================================================================================


/*
===============
CL_Video_f

video
video [filename]
===============
*/
static void CL_Video_f( void )
{
	char filename[ MAX_OSPATH ];
	const char *ext;
	qboolean pipe;

	if( !clientActiveApp->clc.demoplaying )
	{
		Com_Log( SEV_INFO, LOG_CH(ch_client), "The %s command can only be used when playing back demos\n", Cmd_Argv( 0 ) );
		return;
	}

	pipe = ( Q_stricmp( Cmd_Argv( 0 ), "video-pipe" ) == 0 );

	if ( pipe )
		ext = "mp4";
	else
		ext = "avi";

	if ( Cmd_Argc() == 2 )
	{
		// explicit filename
		Com_sprintf( filename, sizeof( filename ), "videos/%s", Cmd_Argv( 1 ) );

		// override video file extension
		if ( pipe )
		{
			char *sep = strrchr( filename, '/' ); // last path separator
			char *e = strrchr( filename, '.' );

			if ( e && e > sep && *(e+1) != '\0' ) {
				ext = e + 1;
				*e = '\0';
			}
		}
	}
	else
	{
		 // scan for a free filename
		int i;
		for ( i = 0; i <= 9999; i++ )
		{
			Com_sprintf( filename, sizeof( filename ), "videos/video%04d.%s", i, ext );
			if ( !FS_FileExists( filename ) )
				break; // file doesn't exist
		}

		if ( i > 9999 )
		{
			COM_ERROR( LOG_CH(ch_client), "ERROR: no free file names to create video\n" );
			return;
		}

		// without extension
		Com_sprintf( filename, sizeof( filename ), "videos/video%04d", i );
	}


	clientActiveApp->clc.aviSoundFrameRemainder = 0.0f;
	clientActiveApp->clc.aviVideoFrameRemainder = 0.0f;

	Q_strncpyz( clientActiveApp->clc.videoName, filename, sizeof( clientActiveApp->clc.videoName ) );
	clientActiveApp->clc.videoIndex = 0;

	CL_OpenAVIForWriting( va( "%s.%s", clientActiveApp->clc.videoName, ext ), pipe, qfalse );
}


/*
===============
CL_StopVideo_f
===============
*/
static void CL_StopVideo_f( void )
{
	CL_CloseAVI( qfalse );
}


/*
====================
CL_CompleteRecordName
====================
*/
static void CL_CompleteVideoName(const char *args, int argNum )
{
	if ( argNum == 2 )
	{
		Field_CompleteFilename( "videos", ".avi", qtrue, FS_MATCH_EXTERN | FS_MATCH_STICK );
	}
}

/*
** CL_GetModeInfo
*/
qboolean CL_GetModeInfo( int *width, int *height, float *windowAspect, int mode, const char *modeFS, int dw, int dh, qboolean fullscreen )
{
	uint32_t resolvedWidth;
	uint32_t resolvedHeight;
	float pixelAspect;

	// set dedicated fullscreen mode
	if ( fullscreen && *modeFS )
		mode = atoi( modeFS );

	if ( !WiredDisplay_ResolveLegacyMode( mode, (uint32_t)MAX( dw, 0 ),
		(uint32_t)MAX( dh, 0 ), (uint32_t)MAX( r_customwidth->integer, 0 ),
		(uint32_t)MAX( r_customheight->integer, 0 ), r_customPixelAspect->value,
		&resolvedWidth, &resolvedHeight, &pixelAspect ) )
		return qfalse;

	*width = (int)resolvedWidth;
	*height = (int)resolvedHeight;

	*windowAspect = (float)*width / ( *height * pixelAspect );

	return qtrue;
}


/*
** CL_ModeList_f
*/
static void CL_ModeList_f( void )
{
	size_t i;
	Com_Log( SEV_INFO, LOG_CH(ch_client), "\n" );
	for ( i = 0u; i < WiredDisplay_LegacyModeCount(); ++i )
		Com_Log( SEV_INFO, LOG_CH(ch_client), "%s\n",
			WiredDisplay_LegacyModeAt( i )->description );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "\n" );
}


#ifdef USE_RENDERER_DLOPEN
static qboolean isValidRenderer( const char *s ) {
	while ( *s ) {
		if ( !((*s >= 'a' && *s <= 'z') || (*s >= 'A' && *s <= 'Z') || (*s >= '1' && *s <= '9')) )
			return qfalse;
		++s;
	}
	return qtrue;
}
#endif


static const cvarDesc_t glimpDescs[] = {
	/* 0  */ CVAR_BOOL(   "r_allowSoftwareGL",  "0",               CVAR_LATCH,                   "Toggle the use of the default software OpenGL driver supplied by the Operating System." ),
	/* 1  */ CVAR_INT(    "r_swapInterval",      "0",               CVAR_ARCHIVE | CVAR_NODEFAULT,               "V-blanks to wait before swapping buffers.\n 0: No V-Sync\n 1: Synced to the monitor's refresh rate.", 0, 0 ),
	/* 2  */ CVAR_STRING( "r_glDriver",          OPENGL_DRIVER_NAME, CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH, "Specifies the OpenGL driver to use, will revert back to default if driver name set is invalid." ),
	/* 3  */ CVAR_INT(    "r_displayRefresh",    "0",               CVAR_LATCH,                   "Override monitor refresh rate in fullscreen mode:\n   0 - use current monitor refresh rate\n > 0 - use custom refresh rate", 0, 500 ),
	/* 4  */ CVAR_INT(    "vid_xpos",            "3",               CVAR_ARCHIVE,                  "Saves/sets window X-coordinate when windowed, requires \\vid_restart.", 0, 0 ),
	/* 5  */ CVAR_INT(    "vid_ypos",            "22",              CVAR_ARCHIVE,                  "Saves/sets window Y-coordinate when windowed, requires \\vid_restart.", 0, 0 ),
	/* 6  */ CVAR_BOOL(   "r_noborder",          "0",               CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH,  "Setting to 1 will remove window borders and title bar in windowed mode, hold ALT to drag & drop it with opened console." ),
	/* 7  */ CVAR_BOOL(   "r_customPixelAspect", "1",               CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH,  "Enables custom aspect of the screen, with \\r_mode -1." ),
	/* 8  */ CVAR_INT(    "r_customWidth",       "1600",            CVAR_ARCHIVE | CVAR_LATCH,     "Custom width to use with \\r_mode -1.", 0, 0 ),
	/* 9  */ CVAR_INT(    "r_customHeight",      "900",             CVAR_ARCHIVE | CVAR_LATCH,     "Custom height to use with \\r_mode -1.", 0, 0 ),
	/* 10 */ CVAR_INT(    "r_colorbits",         "0",               CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH,  "Sets color bit depth, set to 0 to use desktop settings.", 0, 32 ),
	/* 11 */ CVAR_INT(    "r_stencilBits",       "8",               CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH,  "Stencil buffer size, required to be 8 for stencil shadows.", 0, 8 ),
	/* 12 */ CVAR_INT(    "r_depthBits",         "0",               CVAR_ARCHIVE | CVAR_NODEFAULT | CVAR_LATCH,  "Sets precision of Z-buffer.", 0, 32 ),
	/* 13 */ CVAR_STRING( "r_drawBuffer",        "GL_BACK",         CVAR_CHEAT,                    "Specifies buffer to draw from: GL_FRONT or GL_BACK." ),
};

enum {
	GLIMP_ALLOW_SW_GL, GLIMP_SWAP_INTERVAL, GLIMP_GL_DRIVER, GLIMP_DISPLAY_REFRESH,
	GLIMP_VID_XPOS, GLIMP_VID_YPOS, GLIMP_NOBORDER, GLIMP_CUSTOM_PIXEL_ASPECT,
	GLIMP_CUSTOM_WIDTH, GLIMP_CUSTOM_HEIGHT, GLIMP_COLORBITS, GLIMP_STENCILBITS,
	GLIMP_DEPTHBITS, GLIMP_DRAWBUFFER,
	GLIMP_CVAR_COUNT
};

_Static_assert( ARRAY_LEN( glimpDescs ) == GLIMP_CVAR_COUNT, "glimpDescs/enum mismatch" );
static cvar_t *glimpHandles[GLIMP_CVAR_COUNT];


static void CL_InitGLimp_Cvars( void )
{
	Cvar_RegisterTable( glimpDescs, ARRAY_LEN( glimpDescs ), glimpHandles );
	r_allowSoftwareGL   = glimpHandles[GLIMP_ALLOW_SW_GL];
	r_swapInterval      = glimpHandles[GLIMP_SWAP_INTERVAL];
	r_glDriver          = glimpHandles[GLIMP_GL_DRIVER];
	r_displayRefresh    = glimpHandles[GLIMP_DISPLAY_REFRESH];
	vid_xpos            = glimpHandles[GLIMP_VID_XPOS];
	vid_ypos            = glimpHandles[GLIMP_VID_YPOS];
	r_noborder          = glimpHandles[GLIMP_NOBORDER];
	r_customPixelAspect = glimpHandles[GLIMP_CUSTOM_PIXEL_ASPECT];
	r_customwidth       = glimpHandles[GLIMP_CUSTOM_WIDTH];
	r_customheight      = glimpHandles[GLIMP_CUSTOM_HEIGHT];
	r_colorbits         = glimpHandles[GLIMP_COLORBITS];
	cl_stencilbits      = glimpHandles[GLIMP_STENCILBITS];
	cl_depthbits        = glimpHandles[GLIMP_DEPTHBITS];
	cl_drawBuffer       = glimpHandles[GLIMP_DRAWBUFFER];

	// r_mode: stable compatibility aliases backed by the internal fallback catalog.
	r_mode = Cvar_Get( "r_mode", "-2", CVAR_ARCHIVE | CVAR_LATCH );
	Cvar_CheckRange( r_mode, "-2", va( "%i",
		(int)WiredDisplay_LegacyModeCount() - 1 ), CV_INTEGER );
	Cvar_SetDescription( r_mode, "Set video mode:\n -2 - use current desktop resolution\n -1 - use \\r_customWidth and \\r_customHeight\n  0..N - enter \\modelist for details" );
	{
		cvar_t *output = Cvar_Get( "r_output", "", CVAR_ARCHIVE | CVAR_LATCH );
		cvar_t *outputMode = Cvar_Get( "r_outputMode", "", CVAR_ARCHIVE | CVAR_LATCH );
		cvar_t *outputRefresh = Cvar_Get( "r_outputRefresh", "auto", CVAR_ARCHIVE | CVAR_LATCH );
		cvar_t *windowPolicy = Cvar_Get( "r_windowPolicy", "", CVAR_ARCHIVE | CVAR_LATCH );
		Cvar_SetDescription( output,
			"Persistent display selector. Empty follows the window/current display; provider session IDs and list indices are never serialized." );
		Cvar_SetDescription( outputMode,
			"Semantic output resolution (WIDTHxHEIGHT). Legacy WIDTHxHEIGHT@NUM/DEN values remain accepted. Empty delegates to r_mode; desktop and custom are supported." );
		Cvar_SetDescription( outputRefresh,
			"Semantic output refresh as NUM/DEN, or auto. Stored separately from display and resolution." );
		Cvar_SetDescription( windowPolicy,
			"Window policy: windowed, borderless or exclusive. Empty delegates to r_fullscreen/r_noborder compatibility cvars." );
	}

	{
#ifdef _DEBUG
		static const cvarDesc_t d = CVAR_STRING( "r_modeFullscreen", "", CVAR_ARCHIVE | CVAR_LATCH,
			"Dedicated fullscreen mode, set to \"\" to use \\r_mode in all cases." );
#else
		static const cvarDesc_t d = CVAR_STRING( "r_modeFullscreen", "-2", CVAR_ARCHIVE | CVAR_LATCH,
			"Dedicated fullscreen mode, set to \"\" to use \\r_mode in all cases." );
#endif
		r_modeFullscreen = Cvar_Register( &d );
	}

	{
#ifdef __APPLE__
		// SDL3 fullscreen mode detection is broken on macOS/MoltenVK —
		// default to windowed so first launch succeeds without config.cfg.
		static const cvarDesc_t d = CVAR_BOOL( "r_fullscreen", "0", CVAR_ARCHIVE | CVAR_LATCH,
			"Fullscreen mode. Set to 0 for windowed mode." );
#else
		static const cvarDesc_t d = CVAR_BOOL( "r_fullscreen", "1", CVAR_ARCHIVE | CVAR_LATCH,
			"Fullscreen mode. Set to 0 for windowed mode." );
#endif
		r_fullscreen = Cvar_Register( &d );
	}

#ifdef USE_RENDERER_DLOPEN
	{
#ifdef RENDERER_DEFAULT
		static const cvarDesc_t d = CVAR_STRING( "cl_renderer", XSTRING( RENDERER_DEFAULT ), CVAR_ARCHIVE | CVAR_LATCH,
			"Sets your desired renderer, requires \\vid_restart." );
#else
		static const cvarDesc_t d = CVAR_STRING( "cl_renderer", "opengl", CVAR_ARCHIVE | CVAR_LATCH,
			"Sets your desired renderer, requires \\vid_restart." );
#endif
		cl_renderer = Cvar_Register( &d );
	}

	if ( !isValidRenderer( cl_renderer->string ) ) {
		Cvar_ForceReset( "cl_renderer" );
	}
#endif
}


static const cvarDesc_t clInitDescs[] = {
	/* 0  */ CVAR_BOOL(   "cl_noprint",               "0",   0,                             "Disable printing of information in the console." ),
	/* 1  */ CVAR_BOOL(   "cl_motd",                  "1",   0,                             "Toggle the display of the 'Message of the day'. When Quake 3 Arena starts a map up, it sends the GL_RENDERER string to the Message Of The Day server at id. This responds back with a message of the day to the client." ),
	/* 2  */ CVAR_INT(    "cl_timeout",               "200", 0,                             "Duration of receiving nothing from server for client to decide it must be disconnected (in seconds).", 0, 0 ),
	/* 3  */ CVAR_FLOAT(  "cl_autoNudge",             "1",   CVAR_TEMP,                     "Automatic time nudge that uses your average ping as the time nudge, values:\n  0 - use fixed \\cl_timeNudge\n (0..1] - factor of median average ping to use as timenudge\n", 0, 1 ),
	/* 4  */ CVAR_INT(    "cl_timeNudge",             "0",   CVAR_TEMP,                     "Allows more or less latency to be added in the interest of better smoothness or better responsiveness.", -30, 30 ),
	/* 5  */ CVAR_INT(    "cl_shownet",               "0",   CVAR_TEMP,                     "Toggle the display of current network status.", 0, 0 ),
	/* 6  */ CVAR_BOOL(   "cl_showTimeDelta",         "0",   CVAR_TEMP,                     "Prints the time delta of each packet to the console (the time delta between server updates)." ),
	/* 7  */ CVAR_STRING( "activeAction",             "",    CVAR_TEMP,                     "Contents of this variable will be executed upon first frame of play.\nNote: It is cleared every time it is executed." ),
	/* 8  */ CVAR_BOOL(   "cl_autoRecordDemo",        "0",   CVAR_ARCHIVE,                  "Auto-record demos when starting or joining a game." ),
	/* 9  */ CVAR_BOOL(   "cl_drawRecording",         "1",   CVAR_ARCHIVE,                  "Hide (0) or shorten (1) \"RECORDING\" HUD message when recording demo." ),
	/* 10 */ CVAR_INT(    "cl_aviFrameRate",          "25",  CVAR_ARCHIVE,                  "The framerate used for capturing video.", 1, 1000 ),
	/* 11 */ CVAR_BOOL(   "cl_aviMotionJpeg",         "1",   CVAR_ARCHIVE,                  "Enable/disable the MJPEG codec for avi output." ),
	/* 12 */ CVAR_BOOL(   "cl_forceavidemo",          "0",   0,                             "Forces all demo recording into a sequence of screenshots in TGA format." ),
	/* 13 */ CVAR_STRING( "cl_aviPipeFormat",
		"-preset medium -crf 23 -c:v libx264 -flags +cgop -pix_fmt yuvj420p "
		"-bf 2 -c:a aac -strict -2 -b:a 160k -movflags faststart",
		CVAR_ARCHIVE,                  "Encoder parameters used for \\video-pipe." ),
	/* 14 */ CVAR_INT(    "cl_allowDownload",         "1",   CVAR_ARCHIVE | CVAR_NODEFAULT,               "Enables downloading of content needed in server. Valid bitmask flags:\n 1: Downloading enabled\n 2: Do not use HTTP/FTP downloads\n 4: Do not use UDP downloads", 0, 0 ),
	/* 15 */ CVAR_INT(    "cl_conXOffset",            "0",   0,                             "Console notifications X-offset.", 0, 0 ),
	/* 16 */ CVAR_INT(    "cl_conYOffset",            "0",   0,                             "Console notifications Y-offset.", 0, 0 ),
	/* 17 */ CVAR_STRING( "cl_conColor",              "",    0,                             "Console background color, set as R G B A values from 0-255, use with \\seta to save in config." ),
	/* 18 */ CVAR_INT(    "cl_matchAlerts",           "7",   CVAR_ARCHIVE,
		"Match-start alert bitmask:\n"
		"  1 = alert when the window is unfocused (not just minimized)\n"
		"  2 = flash the taskbar / dock\n"
		"  4 = beep (attention sound)\n"
		"  8 = unmute audio (overrides s_autoMute)", 0, 15 ),
	/* 19 */ CVAR_INT(    "cl_serverStatusResendTime","750", 0,                             "Time between re-sending server status requests if no response is received (in milliseconds).", 0, 0 ),
	/* 20 */ CVAR_STRING( "cl_motdString",            "",    CVAR_ROM,                      "Message of the day string from id's master server, it is a read only variable." ),
	/* 21 */ CVAR_BOOL(   "cl_lanForcePackets",       "1",   CVAR_ARCHIVE | CVAR_NODEFAULT,               "Bypass \\cl_maxpackets for LAN games, send packets every frame." ),
	/* 22 */ CVAR_BOOL(   "cl_guidServerUniq",        "1",   CVAR_ARCHIVE | CVAR_NODEFAULT,               "Makes cl_guid unique for each server." ),
	/* 23 */ CVAR_STRING( "cl_dlURL",                 "http://ws.q3df.org/maps/download/%1", CVAR_ARCHIVE | CVAR_NODEFAULT, "Cvar must point to download location." ),
	/* 25 */ CVAR_STRING( "cl_wiredRconPassword",     "",    CVAR_TEMP,                     "Wired RCON password used for challenge-response authentication." ),
#ifdef __APPLE__
	/* 26 */ CVAR_INT( "cl_frameAdmission", WIRED_QUEUE_ADMISSION_DEFAULT, CVAR_TEMP,
		"GPU queue pacing: 0 off, 1 balanced, 2 lower Metal latency, 3 prioritize client rate and input changes.", 0, 3 ),
#else
	/* 26 */ CVAR_BOOL( "cl_frameAdmission", WIRED_QUEUE_ADMISSION_DEFAULT, CVAR_TEMP,
		"Regulate GPU queue depth using display feedback and allow sparse mouse pacing on Windows." ),
#endif
};

enum {
	CLI_NOPRINT, CLI_MOTD, CLI_TIMEOUT, CLI_AUTONUDGE, CLI_TIMENUDGE,
	CLI_SHOWNET, CLI_SHOWTIMEDELTA, CLI_ACTIVEACTION,
	CLI_AUTORECORDDEMO, CLI_DRAWRECORDING,
	CLI_AVIFRAMERATE, CLI_AVIMOTIONJPEG, CLI_FORCEAVIDEMO, CLI_AVIPIPEFORMAT,
	CLI_ALLOWDOWNLOAD,
	CLI_CONXOFFSET, CLI_CONYOFFSET, CLI_CONCOLOR,
	CLI_MATCHALERTS, CLI_SERVERSTATUSRESENDTIME,
	CLI_MOTDSTRING, CLI_LANFORCEPACKETS, CLI_GUIDSERVERUNIQ,
	CLI_DLURL, CLI_WIREDRCONPASSWORD, CLI_FRAMEADMISSION,
	CLI_CVAR_COUNT
};

_Static_assert( ARRAY_LEN( clInitDescs ) == CLI_CVAR_COUNT, "clInitDescs/enum mismatch" );
static cvar_t *clInitHandles[CLI_CVAR_COUNT];


/*
====================
CL_RalDump_f

"\ral_dump": dump the renderer's GPU Renderer Abstraction Layer
state (backend probe, capabilities, memory budget). The RAL lives inside the
renderer DLL; resolve and call its exported Ral_Dump(). Developer diagnostic;
prints a note and does nothing if the loaded renderer has no RAL backend
(e.g. the OpenGL renderers, which export no Ral_Dump).
====================
*/
// Report the owner of each renderer world separately from device-wide memory.
// A content identity is a residency observation, not a physical byte count.
static void wired_report_app_memory( void ) {
	refGpuMemory_t gpu = { 0 };
	qboolean available = re.GpuMemoryByOwner && re.GpuMemoryByOwner( &gpu );
	if ( available ) {
		uint64_t total = 0;
		for ( int i = 0; i < MAX_RENDER_WORLDS; ++i ) total += gpu.worldGeometryBytes[i];
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"GPU cache basis=%s sharedTextureBytes=%llu unknownResources=%u totalGeometryBytes=%llu\n",
			gpu.payloadOnly ? "payload" : "allocation",
			(unsigned long long)gpu.sharedTextureBytes, gpu.unknownResources, (unsigned long long)total );
	} else {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "GPU cache accounting unavailable\n" );
	}
	int slot;
	for ( slot = 0; slot < MAX_LOCAL_CGAME_VMS; ++slot ) {
		const clientApp_t *app = &clientApps[slot];
		const appMemory_t *memory = &app->memory;
		uint64_t primary = 0, distant = 0;
		if ( !AppMemory_IsInitialized( memory ) ) continue;
		if ( available ) {
			Com_Log( SEV_INFO, LOG_CH(ch_client),
				"GPU owner=%d geometryBytes=%llu distantBytes=%llu\n", slot,
				(unsigned long long)gpu.worldGeometryBytes[slot],
				(unsigned long long)gpu.worldGeometryBytes[RENDER_DISTANT_WORLD_BASE + slot] );
		}
		if ( re.WorldContentIdentity ) {
			if ( !re.WorldContentIdentity( slot, &primary ) ) primary = 0;
			if ( !re.WorldContentIdentity( RENDER_DISTANT_WORLD_BASE + slot, &distant ) ) distant = 0;
		}
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"runtime owner=%d generation=%llu levelGeneration=%llu appBytes=%u/%u levelBytes=%u/%u "
			"worldIDs=%s%llu,%llu\n", slot, (unsigned long long)app->generation,
			(unsigned long long)AppMemory_LevelGeneration( memory ),
			(unsigned)Arena_Used( memory->appArena ), (unsigned)Arena_Size( memory->appArena ),
			(unsigned)Arena_Used( memory->levelArena ), (unsigned)Arena_Size( memory->levelArena ),
			re.WorldContentIdentity ? "" : "unsupported:", (unsigned long long)primary,
			(unsigned long long)distant );
	}
}

static void CL_GpuMemReport( void ) {
	uint64_t dlUsed = 0, dlBudget = 0, hvUsed = 0, hvBudget = 0;
	int      level = 0;
	qboolean real;
	const char *lvlName;

	wired_report_app_memory();
	if ( !re.GetMemoryBudget ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Device-wide GPU budget unavailable\n" );
		return;
	}

	real    = re.GetMemoryBudget( &dlUsed, &dlBudget, &hvUsed, &hvBudget, &level );
	lvlName = ( level >= 2 ) ? "CRITICAL" : ( level == 1 ) ? "warning" : "normal";

	Com_Log( SEV_INFO, LOG_CH(ch_client), "\nGPU MEMORY (%s, device-wide):\n", real ? "reported" : "estimated" );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "  device-local  %6u / %6u MiB   (%u%%)\n",
		(unsigned)( dlUsed >> 20 ), (unsigned)( dlBudget >> 20 ),
		dlBudget ? (unsigned)( ( dlUsed * 100ull ) / dlBudget ) : 0u );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "  host-visible  %6u / %6u MiB   (%u%%)\n",
		(unsigned)( hvUsed >> 20 ), (unsigned)( hvBudget >> 20 ),
		hvBudget ? (unsigned)( ( hvUsed * 100ull ) / hvBudget ) : 0u );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "  pressure      %s\n", lvlName );
}

static void CL_RalDump_f( void ) {
#ifdef USE_RENDERER_DLOPEN
	void ( *ralDump )( void );
	const char *sub;

	if ( !rendererLib ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "ral_dump: no renderer module loaded\n" );
		return;
	}

	// "\ral_dump live" inspects the renderer's OWN backend
	// (the imported-mode one shared with vk.device) rather than creating a
	// throwaway. Falls through to the standard Ral_Dump when no subcmd or
	// when the renderer's that old.
	sub = Cmd_Argv( 1 );
	if ( sub && Q_stricmp( sub, "live" ) == 0 ) {
		ralDump = Sys_LoadFunction( rendererLib, "Ral_DumpLive" );
		if ( !ralDump ) {
			Com_Log( SEV_INFO, LOG_CH(ch_client), "ral_dump live: the loaded renderer module exports no Ral_DumpLive (pre-7.4c-pre build?)\n" );
			return;
		}
		ralDump();
		return;
	}

	ralDump = Sys_LoadFunction( rendererLib, "Ral_Dump" );
	if ( !ralDump ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "ral_dump: the loaded renderer module exports no RAL backend (try \"cl_renderer vulkan\")\n" );
		return;
	}
	ralDump();
#else
	Com_Log( SEV_INFO, LOG_CH(ch_client), "ral_dump: not available -- renderer is statically linked (rebuild with USE_RENDERER_DLOPEN)\n" );
#endif
}


/*
====================
CL_RalPipelineTest_f

"\ral_pipeline_test": run the renderer's exact offscreen RAL pipeline
exercise (layout sharing, draw/readback, compute dispatch and cache roundtrip).
Resolves Ral_PipelineTest in the renderer DLL; if the loaded renderer doesn't
export it (e.g. OpenGL), prints a note and returns.
====================
*/
/*
====================
CL_WaitForMap_Ready

Predicate registered with Cbuf_RegisterWaitForMapCheck. Returns qtrue when
the local map is fully loaded — i.e. the client has reached CA_ACTIVE and,
if a local server is running, its async spawn machine is back to
SPAWN_IDLE. Used by the /waitForMap command to gate the smoke-test cbuf
on real map-load completion (vs. a fixed +wait N frames, which races the
spawn machine's per-phase Cbuf_Wait calls).
====================
*/
static qboolean CL_WaitForMap_Ready( void ) {
	if ( clientActiveApp->state != CA_ACTIVE ) {
		return qfalse;
	}
	if ( com_sv_running && com_sv_running->integer && !SV_IsSpawnIdle() ) {
		return qfalse;
	}
	return qtrue;
}


/*
====================
CL_WaitForMap_f

Console command — yields Cbuf until CL_WaitForMap_Ready() returns qtrue or
the safety timeout (WAITFORMAP_MAX_FRAMES) expires.
====================
*/
#define WAITFORMAP_MAX_FRAMES 2000
static void CL_WaitForMap_f( void ) {
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"waitForMap: arming Cbuf gate (timeout %d frames)\n",
		WAITFORMAP_MAX_FRAMES );
	Cbuf_RequestWaitForMap( WAITFORMAP_MAX_FRAMES );
}


static void CL_RalPipelineTest_f( void ) {
#ifdef USE_RENDERER_DLOPEN
	void ( *ralPipelineTest )( void );

	if ( !rendererLib ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "ral_pipeline_test: no renderer module loaded\n" );
		return;
	}
	ralPipelineTest = Sys_LoadFunction( rendererLib, "Ral_PipelineTest" );
	if ( !ralPipelineTest ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "ral_pipeline_test: the loaded renderer module exports no Ral_PipelineTest (try \"cl_renderer vulkan\")\n" );
		return;
	}
	ralPipelineTest();
#else
	Com_Log( SEV_INFO, LOG_CH(ch_client), "ral_pipeline_test: not available -- renderer is statically linked (rebuild with USE_RENDERER_DLOPEN)\n" );
#endif
}

static void CL_ProjectCookLighting_f( void ) {
	char derivedRoot[MAX_OSPATH];
	const char *path;
	if ( !re.CookLightingProject ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"projectCookLighting: loaded renderer has no project-cook adapter\n" );
		return;
	}
	path = FS_BuildOSPath( Cvar_VariableString( "fs_homepath" ),
		FS_GetCurrentGameDir(), "maps" );
	Q_strncpyz( derivedRoot, path, sizeof( derivedRoot ) );
	if ( !Sys_Mkdir( derivedRoot ) ) {
		Com_Log( SEV_ERROR, LOG_CH(ch_client),
			"projectCookLighting: cannot create derived root %s\n", derivedRoot );
		return;
	}
	if ( !re.CookLightingProject( derivedRoot ) ) {
		Com_Log( SEV_ERROR, LOG_CH(ch_client),
			"projectCookLighting: cook rejected; load an authored map with wired_probe_volume metadata\n" );
		return;
	}
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"projectCookLighting: published atomic .wlight/.wprobe sidecars under %s\n",
		derivedRoot );
}

static void CL_ProjectCookMaterials_f( void ) {
	char materialRoot[MAX_OSPATH];
	const char *path;
	if ( !re.CookMaterialProject ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"projectCookMaterials: loaded renderer has no project-cook adapter\n" );
		return;
	}
	path = FS_BuildOSPath( Cvar_VariableString( "fs_homepath" ),
		FS_GetCurrentGameDir(), "materials" );
	Q_strncpyz( materialRoot, path, sizeof( materialRoot ) );
	if ( !Sys_Mkdir( materialRoot ) ) {
		Com_Log( SEV_ERROR, LOG_CH(ch_client),
			"projectCookMaterials: cannot create derived root %s\n", materialRoot );
		return;
	}
	path = FS_BuildOSPath( Cvar_VariableString( "fs_homepath" ),
		FS_GetCurrentGameDir(), "materials/cooked" );
	Q_strncpyz( materialRoot, path, sizeof( materialRoot ) );
	if ( !Sys_Mkdir( materialRoot ) || !re.CookMaterialProject( materialRoot ) ) {
		Com_Log( SEV_ERROR, LOG_CH(ch_client),
			"projectCookMaterials: cook rejected; load a map with a valid material corpus\n" );
		return;
	}
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"projectCookMaterials: published content-addressed .wrmat/.wrmatpkg products under %s\n",
		materialRoot );
}


/*
====================
CL_Init
====================
*/
void CL_Init( void ) {
	Com_Log( SEV_INFO, LOG_CH(ch_client), "----- Client Initialization -----\n" );
	CL_Crowd_Init();
	CL_ClearServerQueryTransactions();
#if !FEAT_WIRED_UI
	CL_InitAppMemory( clientActiveApp, CL_ActiveCgameInstance() );
#endif

	Con_Init();
	Con_InitProjection();   /* UI presentation half (colors, fields, commands, close hook) */

	CL_ClearState( clientActiveApp );
	CL_SetState( clientActiveApp, CA_DISCONNECTED );	// no longer CA_UNINITIALIZED

	cls.realtime = 0;

	CL_InitInput();
	CL_ProfileTelemetry_Init();

#if FEAT_WIRED_UI
	/* Compositor lifecycle lives at
	 * process scope (CL_Init / CL_Shutdown), NOT WiredUI_Init / Shutdown.
	 * WiredUI_Init runs again every map load via CL_FlushMemory →
	 * CL_ShutdownAll → CL_StartHunkUsers; keeping the compositor here
	 * means the arena, Clay context, font indirection table and measure
	 * callback survive map loads + vid_restart. Per memory-architecture-
	 * handoff §"CL_ShutdownAll Split", CL_Init runs exactly once per
	 * engine session — CL_FlushMemory does not call it. */
	WiredUI_CompositorInit();

	WiredStore_Init();
	WiredStoreLua_Init();
	/* Single entry point: registers all WiredUI Lua globals (load_menu,
	   attract.*) before WiredScript_PostInit runs them against the VM. */
	WiredUI_LuaInit();

	/* Register the `anim` namespace in System + User VMs.
	 * Must run before WiredScript_PostInit (same window as the other Lua
	 * binding registrars above). */
	WiredAnimLua_Init();

	/* Dev utilities — wui_popup_test / wui_anim_test. Gated by
	 * `developer 1` inside the handlers, so cost is zero for end users. */
	WiredUI_CompositorRegisterDevCommands();

	/* Wired Crosshair: procedural per-weapon reticle. Registers
	 * the q3.* Lua table + queues the crosshair script load; both run at
	 * WiredScript_PostInit alongside the store/anim/menu registrars above. */
	if ( !wired_system_only() ) WiredCrosshair_Init();

	/* Cinematic scene: registers the scene.play/stop/skip Lua table (System VM,
	 * same PostInit registrar window). The triggers bridge to the cgame
	 * playback state via the sceneplay/scenestop/sceneskip console commands. */
	WiredScene_LuaInit();

	/* Localization table: registers cl_language + l10n_reload and queues the
	 * scripts/l10n/<lang>.lua key->text load at PostInit (same registrar window).
	 * The caption consumer (cgame) bridges its keys through WiredL10n_Get. */
	if ( !wired_system_only() ) WiredL10n_Init();
#endif

	//
	// register client variables
	//
	Cvar_RegisterTable( clInitDescs, ARRAY_LEN( clInitDescs ), clInitHandles );
	cl_noprint                = clInitHandles[CLI_NOPRINT];
	cl_motd                   = clInitHandles[CLI_MOTD];
	cl_timeout                = clInitHandles[CLI_TIMEOUT];
	cl_autoNudge              = clInitHandles[CLI_AUTONUDGE];
	cl_timeNudge              = clInitHandles[CLI_TIMENUDGE];
	cl_shownet                = clInitHandles[CLI_SHOWNET];
	cl_showTimeDelta          = clInitHandles[CLI_SHOWTIMEDELTA];
	cl_activeAction           = clInitHandles[CLI_ACTIVEACTION];
	cl_autoRecordDemo         = clInitHandles[CLI_AUTORECORDDEMO];
	cl_drawRecording          = clInitHandles[CLI_DRAWRECORDING];
	cl_aviFrameRate           = clInitHandles[CLI_AVIFRAMERATE];
	cl_aviMotionJpeg          = clInitHandles[CLI_AVIMOTIONJPEG];
	cl_forceavidemo           = clInitHandles[CLI_FORCEAVIDEMO];
	cl_aviPipeFormat          = clInitHandles[CLI_AVIPIPEFORMAT];
	cl_allowDownload          = clInitHandles[CLI_ALLOWDOWNLOAD];
	cl_conXOffset             = clInitHandles[CLI_CONXOFFSET];
	cl_conYOffset             = clInitHandles[CLI_CONYOFFSET];
	cl_conColor               = clInitHandles[CLI_CONCOLOR];
	cl_matchAlerts            = clInitHandles[CLI_MATCHALERTS];
	cl_serverStatusResendTime = clInitHandles[CLI_SERVERSTATUSRESENDTIME];
	cl_motdString             = clInitHandles[CLI_MOTDSTRING];
	cl_lanForcePackets        = clInitHandles[CLI_LANFORCEPACKETS];
	cl_guidServerUniq         = clInitHandles[CLI_GUIDSERVERUNIQ];
	cl_dlURL                  = clInitHandles[CLI_DLURL];
	cl_wiredRconPassword      = clInitHandles[CLI_WIREDRCONPASSWORD];
	cl_frameAdmission         = clInitHandles[CLI_FRAMEADMISSION];
#if defined(_WIN32) || defined(__APPLE__)
	{
		static const cvarDesc_t desc = CVAR_BOOL( "cl_motionPacing", WIRED_FRAME_ADMISSION_DEFAULT, CVAR_TEMP,
			"With cl_frameAdmission, align the frame limiter to regular sparse mouse input." );
		cl_motionPacing = Cvar_Register( &desc );
	}
	{
		static const cvarDesc_t desc = CVAR_BOOL( "cl_inputWake", WIRED_FRAME_ADMISSION_DEFAULT, CVAR_TEMP,
			"Allow primary presses and sparse motion to end the frame limiter wait early without GPU backlog." );
		cl_inputWake = Cvar_Register( &desc );
	}
	{
		static const cvarDesc_t desc = CVAR_BOOL( "cl_inputWakeSpread", WIRED_FRAME_ADMISSION_DEFAULT, CVAR_TEMP,
			"With cl_inputWake and cl_motionPacing, spread recovery across frames between regular motion reports." );
		cl_inputWakeSpread = Cvar_Register( &desc );
	}
#endif

	// Cold-menu master queries run before cgame has published its per-game
	// identity.  PRODUCT_NAME is the packaged product authority at that point;
	// cgame may still replace this ROM cvar from GAMENAME_FOR_MASTER at init.
	soundSource = Cvar_Get( "cl_soundSource", "focus", CVAR_ARCHIVE );
	Cvar_Get( "cl_gamename", PRODUCT_NAME, CVAR_ROM );


	{
#ifdef MACOS_X
		// In game video is REALLY slow in Mac OS X right now due to driver slowness
		static const cvarDesc_t d = CVAR_BOOL( "r_inGameVideo", "0", CVAR_ARCHIVE | CVAR_NODEFAULT,
			"Controls whether in-game video should be drawn." );
#else
		static const cvarDesc_t d = CVAR_BOOL( "r_inGameVideo", "1", CVAR_ARCHIVE | CVAR_NODEFAULT,
			"Controls whether in-game video should be drawn." );
#endif
		cl_inGameVideo = Cvar_Register( &d );
	}

	// init cg_autoswitch so the ui will have it correctly even
	// if the cgame hasn't been started
	Cvar_Get ("cg_autoswitch", "0", CVAR_ARCHIVE);

	{
		static const cvarDesc_t d = CVAR_INT( "cl_maxPing", "800", CVAR_ARCHIVE | CVAR_NODEFAULT,
			"Specify the maximum allowed ping to a server.", 100, 999 );
		Cvar_Register( &d );
	}

	// userinfo
	Cvar_Get ("name", "UnnamedPlayer", CVAR_USERINFO | CVAR_ARCHIVE | CVAR_NODEFAULT );
	Cvar_Get ("rate", "25000", CVAR_USERINFO | CVAR_ARCHIVE );
	Cvar_Get ("snaps", "40", CVAR_USERINFO | CVAR_ARCHIVE );
	Cvar_Get ("char", DEFAULT_MODEL, CVAR_USERINFO | CVAR_ARCHIVE | CVAR_NODEFAULT );
	Cvar_Get ("skin", "default", CVAR_USERINFO | CVAR_ARCHIVE | CVAR_NODEFAULT );
	Cvar_Get ("color1", "4", CVAR_USERINFO | CVAR_ARCHIVE );
	Cvar_Get ("color2", "5", CVAR_USERINFO | CVAR_ARCHIVE );
//	Cvar_Get ("teamtask", "0", CVAR_USERINFO );
	Cvar_Get ("cl_anonymous", "0", CVAR_USERINFO | CVAR_ARCHIVE | CVAR_NODEFAULT );

	Cvar_Get ("password", "", CVAR_USERINFO | CVAR_NORESTART);
	Cvar_Get ("cg_predictItems", "1", CVAR_USERINFO | CVAR_ARCHIVE );


	// Make sure cg_stereoSeparation is zero as that variable is deprecated and should not be used anymore.
	Cvar_Get ("cg_stereoSeparation", "0", CVAR_ROM);

	//
	// register client commands
	//
	Cmd_AddCommand ("cmd", CL_ForwardToServer_f);
	Cmd_AddCommand ("configstrings", CL_Configstrings_f);
	Cmd_AddCommand ("clientinfo", CL_Clientinfo_f);
	Cmd_AddCommand ("snd_restart", CL_Snd_Restart_f);
	Cmd_AddCommand ("vid_restart", CL_Vid_Restart_f);
	Cmd_AddCommand ("disconnect", CL_Disconnect_f);
	Cmd_AddCommand( "pause", CL_Pause_f );
	Cmd_AddCommand ("record", CL_Record_f);
	Cmd_SetCommandCompletionFunc( "record", CL_CompleteRecordName );
	Cmd_AddCommand ("demo", CL_PlayDemo_f);
	Cmd_SetCommandCompletionFunc( "demo", CL_CompleteDemoName );
	Cmd_AddCommand ("demo_ui", CL_PlayDemoUI_f);
	Cmd_AddCommand( "demo_read_fault", CL_DemoReadFault_f );
	Cmd_AddCommand ("cinematic", CL_PlayCinematic_f);
	Cmd_AddCommand ("stoprecord", CL_StopRecord_f);
	Cmd_AddCommand ("connect", CL_Connect_f);
	Cmd_AddCommand ("reconnect", CL_Reconnect_f);
	/* Spawn a runtime-headless same-process client over the in-memory backend.
	 * The handler is currently an inert stub (spawns nothing); the transport
	 * scaffold to drive an additional in-process client already exists. */
	Cmd_AddCommand ("spawn_headless_client", CL_SpawnHeadlessApp_f);
#if FEAT_WIRED_UI
	Cmd_AddCommand( "app_open", wired_app_open_f );
	Cmd_AddCommand( "app_close", wired_instance_close_f );
	Cmd_AddCommand( "wui_test_surface", wired_test_surface_f );
	Cmd_AddCommand( "app_timing", wired_timing_f );
#ifdef __APPLE__
	if ( com_automated->integer ) Cmd_AddCommand( "app_input_probe", wired_input_probe_f );
#endif
	Cmd_AddCommand( "app_ui", wired_instance_ui_f );
	Cmd_AddCommand( "app_focus", wired_instance_focus_f );
	Cmd_SetCommandCompletionFunc( "app_open", wired_complete_app_target );
	Cmd_SetCommandCompletionFunc( "app_focus", wired_complete_app_target );
	Cmd_SetCommandCompletionFunc( "app_close", wired_complete_app_target );
	Cmd_AddCommand( "app_list", wired_app_list_f );
#endif
	Cmd_AddCommand ("app_eval", wired_app_script_f);
	Cmd_AddCommand ("app_call", wired_app_script_f);
	Cmd_AddCommand ("view_demo", CL_SpawnHeadlessApp_f);
	Cmd_AddCommand ("app_game", wired_app_game_f);
	Cmd_AddCommand ("spawn_view_client", CL_SpawnHeadlessApp_f);
	Cmd_AddCommand ("close_view_client", wired_close_view_f);
	Cmd_AddCommand ("focus_view_client", wired_focus_f);
	Cmd_AddCommand ("app_suspend", wired_view_lifecycle_f);
	Cmd_AddCommand ("app_resume", wired_view_lifecycle_f);
#if FEAT_WIRED_UI
	Cmd_AddCommand ("view_window", wired_window_command);
#endif
	Cmd_AddCommand ("rcon_login", CL_RconLogin_f);
	Cmd_AddCommand ("rcon", CL_Rcon_f);
	Cmd_AddCommand ("localservers", CL_LocalServers_f);
	Cmd_AddCommand ("globalservers", CL_GlobalServers_f);
	Cmd_AddCommand ("ping", CL_Ping_f );
	Cmd_AddCommand ("serverstatus", CL_ServerStatus_f );
	Cmd_AddCommand ("showip", CL_ShowIP_f );
	Cmd_AddCommand ("fs_openedList", CL_OpenedPakList_f );
	Cmd_AddCommand ("fs_referencedList", CL_ReferencedPakList_f );
	Cmd_AddCommand ("char", CL_SetChar_f );
	Cmd_AddCommand ("skin", CL_SetSkin_f );
	Cmd_AddCommand ("video", CL_Video_f );
	Cmd_AddCommand ("video-pipe", CL_Video_f );
	Cmd_SetCommandCompletionFunc( "video", CL_CompleteVideoName );
	Cmd_AddCommand ("stopvideo", CL_StopVideo_f );
	Cmd_AddCommand ("serverinfo", CL_Serverinfo_f );
	Cmd_AddCommand ("systeminfo", CL_Systeminfo_f );

	Cmd_AddCommand( "modelist", CL_ModeList_f );
	Cmd_AddCommand( "ral_dump", CL_RalDump_f );          // dump renderer RAL backend probe / caps / memory budget
	Cmd_AddCommand( "ral_pipeline_test", CL_RalPipelineTest_f ); // exact offscreen RAL pipeline exercise
	Cmd_AddCommand( "projectCookLighting", CL_ProjectCookLighting_f ); // explicit editor/project lighting cook
	Cmd_AddCommand( "projectCookMaterials", CL_ProjectCookMaterials_f ); // explicit map material corpus cook
	Cmd_AddCommand( "waitForMap", CL_WaitForMap_f );     // yield Cbuf until map fully loaded
	Cmd_AddCommand( "frameTimeline", wired_frame_timeline_f );
	Cmd_AddCommand( "wiredFxStats", CL_WiredFx_Stats_f );
	Cbuf_RegisterWaitForMapCheck( CL_WaitForMap_Ready );

#ifndef NDEBUG
	Cmd_AddCommand( "wui_testerror", CL_WuiTestError_f );
	Cvar_Get( "net_forceSendError", "0", CVAR_TEMP );
#endif

#ifdef _DEBUG
	/* Dev/test loading-backdrop capture gate. Integer = frames to hold the
	 * client at CA_PRIMED (deferring CL_FirstSnapshot in CL_SetCGameTime) so
	 * a +screenshot lands on a held loading frame. 0 = inert. Read by name in
	 * cl_cgame.c. Test-only verify tool, removed in release. */
	Cvar_Get( "debug_hold_loading", "0", CVAR_CHEAT | CVAR_TEMP );
#endif

	Cvar_Set( "cl_running", "1" );
	Cvar_Get( "cl_guid", "", CVAR_USERINFO | CVAR_ROM | CVAR_PROTECTED );
	CL_UpdateGUID( NULL, 0 );

#if FEAT_WIRED_UI
	wired_instances_boot();
#endif
	Com_Log( SEV_INFO, LOG_CH(ch_client), "----- Client Initialization Complete -----\n" );
}


/*
===============
CL_Shutdown

Called on fatal error, quit and dedicated mode switch
===============
*/
void CL_Shutdown( const char *finalmsg, qboolean quit ) {
	static qboolean recursive = qfalse;

	// check whether the client is running at all.
	if ( !( com_cl_running && com_cl_running->integer ) )
		return;

	Com_Log( SEV_INFO, LOG_CH(ch_client), "----- Client Shutdown (%s) -----\n", finalmsg );

	if ( recursive ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "WARNING: Recursive CL_Shutdown()\n" );
		return;
	}
	recursive = qtrue;
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i )
		if ( clientApps[i].viewClient && clientApps[i].runtime == WIRED_RUNTIME_GAME )
			CL_Disconnect( &clientApps[i], qfalse );
	wired_close_views( qtrue );

	CL_Disconnect( clientActiveApp, qfalse );

	// clear and mute all sounds until next registration
	S_DisableSounds();

	CL_ShutdownVMs();
	CL_ProfileTelemetry_Shutdown();

	CL_ShutdownRef( quit ? REF_UNLOAD_DLL : REF_DESTROY_WINDOW );

	Con_ShutdownProjection();
	Con_Shutdown();

	Cmd_RemoveCommand ("cmd");
	Cmd_RemoveCommand ("configstrings");
	Cmd_RemoveCommand ("userinfo");
	Cmd_RemoveCommand ("clientinfo");
	Cmd_RemoveCommand ("snd_restart");
	Cmd_RemoveCommand ("vid_restart");
	Cmd_RemoveCommand ("disconnect");
#if FEAT_WIRED_UI
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *canvas = wired_canvas_at( i );
		if ( canvas ) wired_instance_close( canvas );
	}
	Cmd_RemoveCommand( "wui_test_surface" );
	Cmd_RemoveCommand( "app_timing" );
#ifdef __APPLE__
	Cmd_RemoveCommand( "app_input_probe" );
#endif
	Cmd_RemoveCommand( "app_ui" );
	Cmd_RemoveCommand( "app_focus" );
	Cmd_RemoveCommand( "app_list" );
	Cmd_RemoveCommand( "app_open" );
	Cmd_RemoveCommand( "app_close" );
#endif
	Cmd_RemoveCommand( "app_eval" );
	Cmd_RemoveCommand( "app_call" );
	Cmd_RemoveCommand( "app_suspend" );
	Cmd_RemoveCommand( "app_resume" );
	Cmd_RemoveCommand( "pause" );
	Cmd_RemoveCommand ("record");
	Cmd_RemoveCommand ("demo");
	Cmd_RemoveCommand ("demo_ui");
	Cmd_RemoveCommand( "demo_read_fault" );
	Cmd_RemoveCommand ("cinematic");
	Cmd_RemoveCommand ("stoprecord");
	Cmd_RemoveCommand ("connect");
	Cmd_RemoveCommand ("reconnect");
	Cmd_RemoveCommand ("rcon_login");
	Cmd_RemoveCommand ("rcon");
	Cmd_RemoveCommand ("localservers");
	Cmd_RemoveCommand ("globalservers");
	Cmd_RemoveCommand ("ping");
	Cmd_RemoveCommand ("serverstatus");
	Cmd_RemoveCommand ("showip");
	Cmd_RemoveCommand ("fs_openedList");
	Cmd_RemoveCommand ("fs_referencedList");
	Cmd_RemoveCommand ("char");
	Cmd_RemoveCommand ("skin");
	Cmd_RemoveCommand ("video");
	Cmd_RemoveCommand ("stopvideo");
	Cmd_RemoveCommand ("serverinfo");
	Cmd_RemoveCommand ("systeminfo");
	Cmd_RemoveCommand ("modelist");
	Cmd_RemoveCommand( "projectCookLighting" );
	Cmd_RemoveCommand( "projectCookMaterials" );
	Cmd_RemoveCommand( "frameTimeline" );
	Cmd_RemoveCommand( "wiredFxStats" );

#ifndef NDEBUG
	Cmd_RemoveCommand( "wui_testerror" );
#endif


	CL_ClearInput();

#if FEAT_WIRED_UI
	WiredStore_Shutdown();
	WiredL10n_Shutdown();   /* free the plain-C localization table */

	/* Tear down the process-scope
	 * compositor arena + Clay context. CL_Shutdown is the only path that
	 * reaches this — map-load reset (CL_FlushMemory → CL_ShutdownAll) does
	 * not, by design. */
	WiredUI_CompositorShutdown();
#endif

	Cvar_Set( "cl_running", "0" );

	recursive = qfalse;

	CL_ClearServerQueryTransactions();
	memset( &cls, 0, sizeof( cls ) );
	// The per-connection tail (state, servername, cgameBsp, …) moved out of cls
	// into the game adapter; the cls memset above no longer reaches it.
	// Zero exactly those fields here to preserve the former wholesale-wipe
	// semantics (clientActiveApp->cl/clientActiveApp->clc are intentionally left untouched, as before).
	CL_SetState( clientActiveApp, CA_UNINITIALIZED );
	clientActiveApp->servername[0] = '\0';
	clientActiveApp->cgameStarted = qfalse;
	clientActiveApp->startCgame = qfalse;
	clientActiveApp->cgameBsp = NULL;
	clientActiveApp->captureWidth = 0;
	clientActiveApp->captureHeight = 0;
	memset( &clientActiveApp->dlcomplete, 0, sizeof( clientActiveApp->dlcomplete ) );
	Key_SetCatcher( 0 );
	CL_Characters_Shutdown();
	for ( int appIndex = 0; appIndex < MAX_LOCAL_CGAME_VMS; appIndex++ ) {
		if ( AppMemory_IsInitialized( &clientApps[appIndex].memory ) ) {
			if ( clientApps[appIndex].residentCgame ) CL_ShutdownCGame( &clientApps[appIndex] );
			else if ( clientApps[appIndex].collision ) CL_ShutdownCGameLevel( &clientApps[appIndex] );
			wired_manage_app( appIndex, WIRED_RETIRE );
		}
	}
	Com_Log( SEV_INFO, LOG_CH(ch_client), "-----------------------\n" );
}


static qboolean CL_SetServerInfo( serverInfo_t *server, const char *info, int ping ) {
	serverInfo_t parsed;
	netadr_t address;
	qboolean visible;

	if ( !server ) return qfalse;
	if ( !info ) {
		server->ping = ping;
		return qtrue;
	}
	if ( !CL_ParseServerInfoResponse( info, com_protocol->integer, &parsed ) ) {
		return qfalse;
	}
	address = server->adr;
	visible = server->visible;
	*server = parsed;
	server->adr = address;
	server->visible = visible;
	server->ping = ping;
	return qtrue;
}


static qboolean CL_SetServerInfoByAddressForOwner( const netadr_t *from,
	const char *info, int ping, clPingOwner_t owner ) {
	qboolean globalChanged = qfalse;
	qboolean changed = qfalse;
	int source;

	if ( !from || !CL_PingOwnerBrowserSource( owner, &source ) ) return qfalse;
	if ( source == AS_LOCAL ) {
		for ( int i = 0; i < cls.numlocalservers; i++ ) {
			if ( NET_CompareAdr( from, &cls.localServers[i].adr ) ) {
				changed |= CL_SetServerInfo( &cls.localServers[i], info, ping );
			}
		}
		return changed;
	}

	if ( source == AS_GLOBAL ) {
		for ( int i = 0; i < cls.numglobalservers; i++ ) {
			if ( NET_CompareAdr( from, &cls.globalServers[i].adr ) ) {
				if ( CL_SetServerInfo( &cls.globalServers[i], info, ping ) ) {
					globalChanged = qtrue;
				}
			}
		}
		if ( globalChanged ) CL_BumpGlobalServerGeneration();
		return globalChanged;
	}

	for ( int i = 0; i < cls.numfavoriteservers; i++ ) {
		if ( NET_CompareAdr( from, &cls.favoriteServers[i].adr ) ) {
			changed |= CL_SetServerInfo( &cls.favoriteServers[i], info, ping );
		}
	}
	return changed;
}

static int CL_RetirePingOwner( clPingOwner_t owner, const char *reason ) {
	int retired = 0;
	int retainedDirect = 0;
	unsigned int now = (unsigned int)Sys_Milliseconds();

	for ( int i = 0; i < ARRAY_LEN( cl_pinglist ); i++ ) {
		ping_t *ping = &cl_pinglist[i];
		if ( !ping->adr.port || ping->owner != owner ) continue;
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Ping transaction retired slot=%d owner=%s generation=%u reason=%s state=%s age=%ums address=%s\n",
			i, CL_PingOwnerName( ping->owner ), ping->generation, reason,
			ping->time > 0 ? "completed" : "pending", now - ping->start,
			NET_AdrToStringwPort( &ping->adr ) );
		memset( ping, 0, sizeof( *ping ) );
		retired++;
	}
	for ( int i = 0; i < ARRAY_LEN( cl_pinglist ); i++ ) {
		if ( cl_pinglist[i].adr.port
		  && cl_pinglist[i].owner == CL_PING_OWNER_MANUAL ) retainedDirect++;
	}
	Com_Log( SEV_DEBUG, LOG_CH(ch_client),
		"Ping owner refresh owner=%s reason=%s retired=%d retained_direct=%d\n",
		CL_PingOwnerName( owner ), reason, retired, retainedDirect );
	return retired;
}

static int CL_ServerInfoNetType( const netadr_t *from ) {
	if ( !from ) return 0;
	switch ( from->type ) {
		case NA_BROADCAST:
		case NA_IP:
			return 1;
#if FEAT_IPV6
		case NA_IP6:
			return 2;
#endif
		default:
			return 0;
	}
}

static unsigned int CL_ElapsedMilliseconds( unsigned int start ) {
	return (unsigned int)Sys_Milliseconds() - start;
}

_Static_assert( AS_LOCAL == CL_PING_BROWSER_SOURCE_LOCAL,
	"local browser source ABI drift" );
_Static_assert( AS_GLOBAL == CL_PING_BROWSER_SOURCE_GLOBAL,
	"global browser source ABI drift" );
_Static_assert( AS_FAVORITES == CL_PING_BROWSER_SOURCE_FAVORITES,
	"favorites browser source ABI drift" );

static void CL_NewInfoChallenge( char challenge[CL_INFO_CHALLENGE_CHARS + 1],
	unsigned int *generation ) {
	byte random[CL_INFO_CHALLENGE_BYTES];
	unsigned int allocatedGeneration;

	cl_infoChallengeGeneration++;
	if ( cl_infoChallengeGeneration == 0 ) cl_infoChallengeGeneration++;
	allocatedGeneration = cl_infoChallengeGeneration;
	Com_RandomBytes( random, sizeof( random ) );
	/* Some platform RNG fallbacks can repeat within one weak, same-second seed.
	 * Mix the monotonic generation into all bytes without reducing entropy. */
	CL_InfoChallengeDerive( random, allocatedGeneration, challenge );
	if ( generation ) *generation = allocatedGeneration;
}


/*
===================
CL_ServerInfoPacket
===================
*/
static void CL_ServerInfoPacket( const netadr_t *from, msg_t *msg ) {
	char	info[MAX_INFO_STRING];
	serverInfo_t parsed;
	ping_t *pingRequest = NULL;
	ping_t *pingFallback = NULL;
	const char *expectedChallenge;
	unsigned int requestGeneration;
	unsigned int elapsed;
	qboolean localChallengeMatch;

	/* Read the complete packet payload before applying the MAX_INFO_STRING
	 * contract; MSG_ReadString would silently return a valid-looking 1023-byte
	 * prefix for an overlong response. */
	const char *infoString = MSG_ReadBigString( msg );
	if ( strlen( infoString ) >= sizeof( info ) ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client), "Rejected overlong infoResponse from %s\n",
			NET_AdrToStringwPort( from ) );
		return;
	}
	Q_strncpyz( info, infoString, sizeof( info ) );

	/* Resolve response ownership by its untrusted-but-correlated token before
	 * falling back to address.  A manual ping and local broadcast can target the
	 * same endpoint concurrently; address-first routing would let either one
	 * shadow the other's response. */
	localChallengeMatch = cl_localDiscovery.active && cl_localDiscovery.challenge[0]
		&& CL_ServerInfoChallengeMatches( info, cl_localDiscovery.challenge );
	for ( int i = 0; i < MAX_PINGREQUESTS; i++ ) {
		if ( cl_pinglist[i].adr.port && !cl_pinglist[i].time
		  && NET_CompareAdr( from, &cl_pinglist[i].adr ) ) {
			if ( !pingFallback ) pingFallback = &cl_pinglist[i];
			if ( CL_ServerInfoChallengeMatches( info, cl_pinglist[i].challenge ) ) {
				pingRequest = &cl_pinglist[i];
				break;
			}
		}
	}
	if ( !pingRequest && !localChallengeMatch ) pingRequest = pingFallback;
	if ( pingRequest ) {
		elapsed = CL_ElapsedMilliseconds( pingRequest->start );
		if ( elapsed >= pingRequest->timeout ) {
			Com_Log( SEV_DEBUG, LOG_CH(ch_client),
				"Ignored expired ping infoResponse generation=%u from %s\n",
				pingRequest->generation, NET_AdrToStringwPort( from ) );
			return;
		}
		expectedChallenge = pingRequest->challenge;
		requestGeneration = pingRequest->generation;
	} else {
		if ( !Sys_IsLANAddress( from ) ) {
			Com_Log( SEV_DEBUG, LOG_CH(ch_client),
				"Ignored non-LAN local discovery infoResponse from %s\n",
				NET_AdrToStringwPort( from ) );
			return;
		}
		elapsed = CL_ElapsedMilliseconds( cl_localDiscovery.start );
		if ( !cl_localDiscovery.active ) {
			Com_Log( SEV_DEBUG, LOG_CH(ch_client),
				"Ignored unsolicited infoResponse from %s\n", NET_AdrToStringwPort( from ) );
			return;
		}
		if ( elapsed >= cl_localDiscovery.timeout ) {
			cl_localDiscovery.active = qfalse;
			Com_Log( SEV_DEBUG, LOG_CH(ch_client),
				"Ignored expired local discovery infoResponse generation=%u elapsed=%ums from %s\n",
				cl_localDiscovery.generation, elapsed, NET_AdrToStringwPort( from ) );
			return;
		}
		expectedChallenge = cl_localDiscovery.challenge;
		requestGeneration = cl_localDiscovery.generation;
	}
	if ( !CL_ServerInfoChallengeMatches( info, expectedChallenge ) ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Ignored infoResponse challenge mismatch generation=%u from %s\n",
			requestGeneration, NET_AdrToStringwPort( from ) );
		return;
	}
	if ( !Info_SetValueForKey( info, "nettype", va( "%d", CL_ServerInfoNetType( from ) ) ) ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client), "Rejected full infoResponse from %s\n",
			NET_AdrToStringwPort( from ) );
		return;
	}

	// Reject the complete untrusted row before it can enter any browser cache.
	if ( !CL_ParseServerInfoResponse( info, com_protocol->integer, &parsed ) ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client), "Rejected invalid infoResponse from %s\n",
			NET_AdrToStringwPort( from ) );
		return;
	}

	// iterate servers waiting for ping response
	if ( pingRequest ) {
			// calc ping time
			pingRequest->time = (int)elapsed;
			if ( pingRequest->time < 1 )
			{
				pingRequest->time = 1;
			}
			Com_Log( SEV_DEBUG, LOG_CH(ch_client),
				"Accepted ping infoResponse generation=%u time=%dms address=%s\n",
				pingRequest->generation, pingRequest->time, NET_AdrToStringwPort( from ) );

			// save of info
			Q_strncpyz( pingRequest->info, info, sizeof( pingRequest->info ) );

			return;
	}

	int i;
	for ( i = 0 ; i < MAX_OTHER_SERVERS ; i++ ) {
		// empty slot
		if ( cls.localServers[i].adr.port == 0 ) {
			break;
		}

		// avoid duplicate
		if ( NET_CompareAdr( from, &cls.localServers[i].adr ) ) {
			return;
		}
	}

	if ( i == MAX_OTHER_SERVERS ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client), "MAX_OTHER_SERVERS hit, dropping infoResponse\n" );
		return;
	}

	// add this to the list
	CL_InitServerInfo( &cls.localServers[i], from );
	if ( elapsed < 1 ) elapsed = 1;
	if ( !CL_SetServerInfo( &cls.localServers[i], info, (int)elapsed ) ) {
		memset( &cls.localServers[i], 0, sizeof( cls.localServers[i] ) );
		return;
	}
	cls.numlocalservers = i+1;
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"Accepted local discovery infoResponse generation=%u address=%s rtt=%ums name=%s map=%s clients=%d/%d gametype=%d\n",
		cl_localDiscovery.generation,
		NET_AdrToStringwPort( from ), elapsed, cls.localServers[i].hostName,
		cls.localServers[i].mapName, cls.localServers[i].clients,
		cls.localServers[i].maxClients, cls.localServers[i].gameType );
}


/*
===================
CL_GetServerStatus
===================
*/
static serverStatus_t *CL_GetServerStatus( const netadr_t *from ) {
	for (int i = 0; i < MAX_SERVERSTATUSREQUESTS; i++) {
		if ( NET_CompareAdr( from, &cl_serverStatusList[i].address ) ) {
			return &cl_serverStatusList[i];
		}
	}
	for (int i = 0; i < MAX_SERVERSTATUSREQUESTS; i++) {
		if ( cl_serverStatusList[i].retrieved ) {
			return &cl_serverStatusList[i];
		}
	}
	int oldest = -1;
	int oldestTime = 0;
	for (int i = 0; i < MAX_SERVERSTATUSREQUESTS; i++) {
		if (oldest == -1 || cl_serverStatusList[i].startTime < oldestTime) {
			oldest = i;
			oldestTime = cl_serverStatusList[i].startTime;
		}
	}
	return &cl_serverStatusList[oldest];
}

static void CL_BeginServerStatusRequest( serverStatus_t *serverStatus,
	const netadr_t *to, qboolean print ) {
	serverStatus->address = *to;
	serverStatus->print = print;
	serverStatus->pending = qtrue;
	serverStatus->retrieved = qfalse;
	serverStatus->startTime = Sys_Milliseconds();
	serverStatus->time = 0;
	Com_sprintf( serverStatus->challenge, sizeof( serverStatus->challenge ),
		"%08x%08x", (unsigned)serverStatus->startTime,
		++cl_serverStatusChallengeSerial );
	NET_OutOfBandPrint( NS_CLIENT, to, "getstatus %s", serverStatus->challenge );
}


/*
===================
CL_ServerStatus
===================
*/
int CL_ServerStatus( const char *serverAddress, char *serverStatusString, int maxLen ) {
	netadr_t	to;

	// if no server address then reset all server status requests
	if ( !serverAddress ) {
		for (int i = 0; i < MAX_SERVERSTATUSREQUESTS; i++) {
			memset( &cl_serverStatusList[i], 0, sizeof( cl_serverStatusList[i] ) );
			cl_serverStatusList[i].retrieved = qtrue;
		}
		return qfalse;
	}
	// get the address
	if ( !NET_StringToAdr( serverAddress, &to, NA_UNSPEC ) ) {
		return qfalse;
	}
	serverStatus_t *serverStatus = CL_GetServerStatus( &to );
	// if no server status string then reset the server status request for this address
	if ( !serverStatusString ) {
		memset( serverStatus, 0, sizeof( *serverStatus ) );
		serverStatus->retrieved = qtrue;
		return qfalse;
	}

	// if this server status request has the same address
	if ( NET_CompareAdr( &to, &serverStatus->address) ) {
		// if we received a response for this server status request
		if (!serverStatus->pending) {
			Q_strncpyz(serverStatusString, serverStatus->string, maxLen);
			serverStatus->retrieved = qtrue;
			serverStatus->startTime = 0;
			return qtrue;
		}
		// resend the request regularly
		if ( Sys_Milliseconds() - serverStatus->startTime > cl_serverStatusResendTime->integer ) {
			serverStatus->print		= qfalse;
			serverStatus->pending	= qtrue;
			serverStatus->retrieved = qfalse;
			serverStatus->time		= 0;
			serverStatus->startTime = Sys_Milliseconds();
			NET_OutOfBandPrint( NS_CLIENT, &to, "getstatus %s", serverStatus->challenge );
			return qfalse;
		}
	}
	// if retrieved
	else if ( serverStatus->retrieved ) {
		CL_BeginServerStatusRequest( serverStatus, &to, qfalse );
		return qfalse;
	}
	return qfalse;
}


/*
===================
CL_ServerStatusResponse
===================
*/
static void CL_ServerStatusResponse( const netadr_t *from, msg_t *msg ) {
	char	info[MAX_INFO_STRING];

	serverStatus_t *serverStatus = NULL;
	for (int i = 0; i < MAX_SERVERSTATUSREQUESTS; i++) {
		if ( NET_CompareAdr( from, &cl_serverStatusList[i].address ) ) {
			serverStatus = &cl_serverStatusList[i];
			break;
		}
	}
	// if we didn't request this server status
	if (!serverStatus) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"CL_ServerStatusResponse: ignored unrequested response from %s\n",
			NET_AdrToStringwPort( from ) );
		return;
	}

	const char *s = MSG_ReadStringLine( msg );
	if ( !serverStatus->pending || !serverStatus->challenge[0]
	     || Q_stricmp( Info_ValueForKey( s, "challenge" ), serverStatus->challenge ) ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"CL_ServerStatusResponse: ignored stale challenge from %s\n",
			NET_AdrToStringwPort( from ) );
		return;
	}

	int len = 0;
	Com_sprintf(&serverStatus->string[len], sizeof(serverStatus->string)-len, "%s", s);

	if (serverStatus->print) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "Server settings:\n");
		// print cvars
		while (*s) {
			for (int i = 0; i < 2 && *s; i++) {
				if (*s == '\\')
					s++;
				int l = 0;
				while (*s) {
					info[l++] = *s;
					if (l >= MAX_INFO_STRING-1)
						break;
					s++;
					if (*s == '\\') {
						break;
					}
				}
				info[l] = '\0';
				if (i) {
					Com_Log( SEV_INFO, LOG_CH(ch_client), "%s\n", info);
				}
				else {
					Com_Log( SEV_INFO, LOG_CH(ch_client), "%-24s", info);
				}
			}
		}
	}

	len = strlen(serverStatus->string);
	Com_sprintf(&serverStatus->string[len], sizeof(serverStatus->string)-len, "\\");

	if (serverStatus->print) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "\nPlayers:\n");
		Com_Log( SEV_INFO, LOG_CH(ch_client), "num: score: ping: name:\n");
	}
	s = MSG_ReadStringLine( msg );
	for (int i = 0; *s; s = MSG_ReadStringLine( msg ), i++) {

		len = strlen(serverStatus->string);
		Com_sprintf(&serverStatus->string[len], sizeof(serverStatus->string)-len, "\\%s", s);

		if (serverStatus->print) {
			//score = ping = 0;
			//sscanf(s, "%d %d", &score, &ping);
			char buf[64]; char *v[2];
			Q_strncpyz( buf, s, sizeof (buf) );
			Com_Split( buf, v, 2, ' ' );
			int score = atoi( v[0] );
			int ping = atoi( v[1] );
			s = strchr(s, ' ');
			if (s)
				s = strchr(s+1, ' ');
			if (s)
				s++;
			else
				s = "unknown";
			Com_Log( SEV_INFO, LOG_CH(ch_client), "%-2d   %-3d    %-3d   %s\n", i, score, ping, s );
		}
	}
	len = strlen(serverStatus->string);
	Com_sprintf(&serverStatus->string[len], sizeof(serverStatus->string)-len, "\\");

	serverStatus->time = Sys_Milliseconds();
	serverStatus->address = *from;
	serverStatus->pending = qfalse;
	Com_Log( SEV_DEBUG, LOG_CH(ch_client),
		"CL_ServerStatusResponse: stored response from %s bytes=%d\n",
		NET_AdrToStringwPort( from ), (int)strlen( serverStatus->string ) );
	if (serverStatus->print) {
		serverStatus->retrieved = qtrue;
	}
}


/*
==================
CL_LocalServers_f
==================
*/
static void CL_LocalServers_f( void ) {
	Com_Log( SEV_INFO, LOG_CH(ch_client), "[skipnotify]Scanning for servers on the local network...\n");

	// A new local generation owns only local-browser transactions. Manual,
	// global and favorite requests share capacity but are independent lifecycles.
	CL_RetirePingOwner( CL_PING_OWNER_BROWSER_LOCAL, "local-refresh" );
	// reset the list, waiting for response
	cls.numlocalservers = 0;
	cls.pingUpdateSource = AS_LOCAL;
	CL_NewInfoChallenge( cl_localDiscovery.challenge, &cl_localDiscovery.generation );
	cl_localDiscovery.start = (unsigned int)Sys_Milliseconds();
	cl_localDiscovery.timeout = CL_LOCAL_DISCOVERY_TIMEOUT_MS;
	cl_localDiscovery.active = qtrue;
	Com_Log( SEV_DEBUG, LOG_CH(ch_client),
		"Local discovery request generation=%u challenge=%s timeout=%ums\n",
		cl_localDiscovery.generation, cl_localDiscovery.challenge,
		cl_localDiscovery.timeout );

	for (int i = 0; i < MAX_OTHER_SERVERS; i++) {
		qboolean b = cls.localServers[i].visible;
		memset(&cls.localServers[i], 0, sizeof(cls.localServers[i]));
		cls.localServers[i].visible = b;
	}

	netadr_t to;
	memset( &to, 0, sizeof( to ) );

	// send each message twice in case one is dropped
	for ( int i = 0 ; i < 2 ; i++ ) {
		// send a broadcast packet on each server port
		// we support multiple server ports so a single machine
		// can nicely run multiple servers
		for ( int j = 0 ; j < NUM_SERVER_PORTS ; j++ ) {
			to.port = BigShort( (short)(PORT_SERVER + j) );

			to.type = NA_BROADCAST;
			NET_OutOfBandPrint( NS_CLIENT, &to, "getinfo %s", cl_localDiscovery.challenge );
#if FEAT_IPV6
			to.type = NA_MULTICAST6;
			NET_OutOfBandPrint( NS_CLIENT, &to, "getinfo %s", cl_localDiscovery.challenge );
#endif
		}
	}
}


/*
==================
CL_GlobalServers_f

Originally master 0 was Internet and master 1 was MPlayer.
ioquake3 2008; added support for requesting five separate master servers using 0-4.
ioquake3 2017; made master 0 fetch all master servers and 1-5 request a single master server.
==================
*/
static qboolean CL_MasterDecimalArg( const char *text, int maximum, int *value ) {
	int parsed = 0;
	if ( !text || !text[0] || !value || maximum < 0 ) return qfalse;
	for ( const unsigned char *p = (const unsigned char *)text; *p; p++ ) {
		int digit = *p - '0';
		if ( digit < 0 || digit > 9 || parsed > ( maximum - digit ) / 10 ) return qfalse;
		parsed = parsed * 10 + digit;
	}
	*value = parsed;
	return qtrue;
}

static qboolean CL_MasterTokenSafe( const char *text ) {
	if ( !text || !text[0] ) return qfalse;
	for ( const unsigned char *p = (const unsigned char *)text; *p; p++ ) {
		if ( !( ( *p >= 'a' && *p <= 'z' ) || ( *p >= 'A' && *p <= 'Z' )
		     || ( *p >= '0' && *p <= '9' ) || *p == '_' || *p == '-' || *p == '.' ) ) {
			return qfalse;
		}
	}
	return qtrue;
}

static void CL_GlobalServers_f( void ) {
	masterDiscoverySource_t resolved[MAX_MASTER_SERVERS];
	const char *gamename;
	size_t commandLength;
	int count = Cmd_Argc();
	int masterNum;
	int protocol;
	int resolvedCount = 0;

	if ( count < 3
	  || !CL_MasterDecimalArg( Cmd_Argv( 1 ), MAX_MASTER_SERVERS, &masterNum )
	  || !CL_MasterDecimalArg( Cmd_Argv( 2 ), INT_MAX, &protocol ) || protocol <= 0 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "usage: globalservers <master# 0-%d> <protocol> [keywords]\n", MAX_MASTER_SERVERS );
		return;
	}
	gamename = Cvar_VariableString( "cl_gamename" );
	if ( !CL_MasterTokenSafe( gamename ) ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client),
			"CL_GlobalServers_f: invalid or empty cl_gamename; cannot query master.\n" );
		return;
	}
	for ( int i = 3; i < count; i++ ) {
		if ( !CL_MasterTokenSafe( Cmd_Argv( i ) ) ) {
			Com_Log( SEV_WARN, LOG_CH(ch_client),
				"CL_GlobalServers_f: rejected invalid master keyword.\n" );
			return;
		}
	}
	commandLength = strlen( gamename ) + 32;
	for ( int i = 3; i < count; i++ ) commandLength += strlen( Cmd_Argv( i ) ) + 1;
	if ( commandLength >= 1024 ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client),
			"CL_GlobalServers_f: master query command too long; cache preserved.\n" );
		return;
	}
	{
		size_t commandLength = strlen( "getserversExt " ) + strlen( gamename ) + 1
			+ strlen( Cmd_Argv( 2 ) ) + strlen( " ipv6" );
		for ( int i = 3; i < count; i++ ) commandLength += 1 + strlen( Cmd_Argv( i ) );
		if ( commandLength >= 1024 ) {
			Com_Log( SEV_WARN, LOG_CH(ch_client),
				"CL_GlobalServers_f: rejected overlong master query.\n" );
			return;
		}
	}

	memset( resolved, 0, sizeof( resolved ) );
	for ( int number = masterNum ? masterNum : 1;
	      number <= ( masterNum ? masterNum : MAX_MASTER_SERVERS ); number++ ) {
		char cvarName[32];
		const char *masterAddress;
		netadr_t address;
		int result;
		qboolean duplicate = qfalse;

		Com_sprintf( cvarName, sizeof( cvarName ), "sv_master%d", number );
		masterAddress = Cvar_VariableString( cvarName );
		if ( !masterAddress[0] ) continue;
		memset( &address, 0, sizeof( address ) );
		result = NET_StringToAdr( masterAddress, &address, NA_UNSPEC );
		if ( result == 0 ) {
			Com_Log( SEV_WARN, LOG_CH(ch_client),
				"Master discovery resolve failed slot=%d address=%s\n", number, masterAddress );
			continue;
		}
		if ( result == 2 ) address.port = BigShort( PORT_MASTER );
		if ( address.type != NA_IP
#if FEAT_IPV6
		  && address.type != NA_IP6
#endif
		) {
			Com_Log( SEV_WARN, LOG_CH(ch_client),
				"Master discovery resolve rejected slot=%d address=%s\n", number, masterAddress );
			continue;
		}
		for ( int i = 0; i < resolvedCount; i++ ) {
			if ( NET_CompareAdr( &address, &resolved[i].address ) ) {
				duplicate = qtrue;
				break;
			}
		}
		if ( duplicate ) continue;
		resolved[resolvedCount].address = address;
#if FEAT_IPV6
		resolved[resolvedCount].extended = address.type == NA_IP6;
#else
		resolved[resolvedCount].extended = qfalse;
#endif
		resolvedCount++;
	}
	if ( resolvedCount == 0 ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client),
			"CL_GlobalServers_f: no configured master endpoint resolved; cache preserved.\n" );
		return;
	}

	memset( &cl_masterDiscovery, 0, sizeof( cl_masterDiscovery ) );
	memcpy( cl_masterDiscovery.sources, resolved,
		(size_t)resolvedCount * sizeof( resolved[0] ) );
	cl_masterDiscovery.sourceCount = resolvedCount;
	cl_masterDiscoveryGeneration++;
	if ( cl_masterDiscoveryGeneration == 0 ) cl_masterDiscoveryGeneration++;
	cl_masterDiscovery.generation = cl_masterDiscoveryGeneration;
	cl_masterDiscovery.start = (unsigned int)Sys_Milliseconds();
	cl_masterDiscovery.timeout = CL_MASTER_DISCOVERY_TIMEOUT_MS;
	cl_masterDiscovery.active = qtrue;

	memset( cls.globalServers, 0, sizeof( cls.globalServers ) );
	memset( cls.globalServerAddresses, 0, sizeof( cls.globalServerAddresses ) );
	CL_RetirePingOwner( CL_PING_OWNER_BROWSER_GLOBAL, "global-refresh" );
	cls.numglobalservers = 0;
	cls.numGlobalServerAddresses = 0;
	cls.pingUpdateSource = AS_GLOBAL;
	hash_reset();
	CL_BumpGlobalServerGeneration();
	Com_Log( SEV_INFO, LOG_CH(ch_client),
		"Master discovery query generation=%u sources=%d protocol=%d gamename=%s timeout=%ums\n",
		cl_masterDiscovery.generation, resolvedCount, protocol, gamename,
		cl_masterDiscovery.timeout );

	for ( int source = 0; source < resolvedCount; source++ ) {
		char command[1024];
		qstring_t commandString;
		if ( resolved[source].extended ) {
			Com_sprintf( command, sizeof( command ), "getserversExt %s %d", gamename, protocol );
		} else {
			Com_sprintf( command, sizeof( command ), "getservers %s %d", gamename, protocol );
		}
		commandString = QS_WrapExisting( command, sizeof( command ) );
#if FEAT_IPV6
		if ( resolved[source].extended
		  && !( Cvar_VariableIntegerValue( "net_enabled" ) & NET_ENABLEV4 ) ) {
			QS_Append( &commandString, " ipv6" );
		}
#endif
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"Master query generation=%u address=%s extended=%d timeout=%ums\n",
			cl_masterDiscovery.generation,
			NET_AdrToStringwPort( &resolved[source].address ),
			resolved[source].extended ? 1 : 0, cl_masterDiscovery.timeout );
		for ( int i = 3; i < count; i++ ) {
			QS_AppendChar( &commandString, ' ' );
			QS_Append( &commandString, Cmd_Argv( i ) );
		}
		Com_Log( SEV_INFO, LOG_CH(ch_client),
			"Master discovery send generation=%u source_index=%d endpoint=%s kind=%s command=%s\n",
			cl_masterDiscovery.generation, source,
			NET_AdrToStringwPort( &resolved[source].address ),
			resolved[source].extended ? "extended" : "classic", command );
		/* This is a client browser transaction.  Using NS_SERVER routes the
		 * master's reply back to the server socket, where a GUI-only client never
		 * feeds it through CL_ConnectionlessPacket. */
		NET_OutOfBandPrint( NS_CLIENT, &resolved[source].address, "%s", command );
	}
}


/*
==================
CL_GetPing
==================
*/
static void CL_GetPingForConsumer( int n, char *buf, int buflen, int *pingtime,
	const char *consumer )
{
	const char *outcome = NULL;
	const char *cacheAction = "none";
	qboolean cacheMatched = qfalse;
	clPingCacheAction_t requestedCacheAction;
	ping_t *ping;
	unsigned int elapsed;

	if (n < 0 || n >= MAX_PINGREQUESTS || !cl_pinglist[n].adr.port)
	{
		// empty or invalid slot
		buf[0]    = '\0';
		*pingtime = 0;
		return;
	}
	ping = &cl_pinglist[n];

	const char *str = NET_AdrToStringwPort( &ping->adr );
	Q_strncpyz( buf, str, buflen );

	int time = ping->time;
	if ( time == 0 )
	{
		// check for timeout
		elapsed = CL_ElapsedMilliseconds( ping->start );
		if ( elapsed < ping->timeout )
		{
			// not timed out yet
			time = 0;
		} else {
			time = (int)elapsed;
			outcome = "expired";
			requestedCacheAction = CL_PingOwnerTerminalCacheAction(
				ping->owner, false );
			if ( requestedCacheAction == CL_PING_CACHE_CLEAR ) {
				cacheMatched = CL_SetServerInfoByAddressForOwner(
					&ping->adr, NULL, 0, ping->owner );
				cacheAction = "clear";
			}
		}
	} else {
		outcome = "completed";
		requestedCacheAction = CL_PingOwnerTerminalCacheAction( ping->owner, true );
		if ( requestedCacheAction == CL_PING_CACHE_PUBLISH ) {
			cacheMatched = CL_SetServerInfoByAddressForOwner( &ping->adr,
				ping->info, ping->time, ping->owner );
			cacheAction = "publish";
		}
	}

	*pingtime = time;
	if ( outcome ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Ping result consumed slot=%d owner=%s generation=%u outcome=%s time=%dms cache_action=%s matched=%d consumer=%s address=%s\n",
			n, CL_PingOwnerName( ping->owner ), ping->generation, outcome,
			time, cacheAction, cacheMatched ? 1 : 0, consumer,
			NET_AdrToStringwPort( &ping->adr ) );
	}
}

void CL_GetPing( int n, char *buf, int buflen, int *pingtime ) {
	CL_GetPingForConsumer( n, buf, buflen, pingtime, "public" );
}


/*
==================
CL_GetPingInfo
==================
*/
void CL_GetPingInfo( int n, char *buf, int buflen )
{
	if (n < 0 || n >= MAX_PINGREQUESTS || !cl_pinglist[n].adr.port)
	{
		// empty or invalid slot
		if (buflen)
			buf[0] = '\0';
		return;
	}

	Q_strncpyz( buf, cl_pinglist[n].info, buflen );
}


/*
==================
CL_ClearPing
==================
*/
static qboolean CL_ClearPingIdentity( int n, clPingOwner_t expectedOwner,
	unsigned int expectedGeneration )
{
	ping_t *ping;
	unsigned int age;
	const char *state;

	if (n < 0 || n >= MAX_PINGREQUESTS)
		return qfalse;
	ping = &cl_pinglist[n];
	if ( !ping->adr.port || !CL_PingIdentityMatches( ping->owner, ping->generation,
		expectedOwner, expectedGeneration ) ) return qfalse;
	age = CL_ElapsedMilliseconds( ping->start );
	state = ping->time > 0 ? "completed"
		: age >= ping->timeout ? "expired" : "pending";
	Com_Log( SEV_DEBUG, LOG_CH(ch_client),
		"Ping transaction cleared slot=%d owner=%s generation=%u state=%s age=%ums address=%s\n",
		n, CL_PingOwnerName( ping->owner ), ping->generation, state, age,
		NET_AdrToStringwPort( &ping->adr ) );

	memset( ping, 0, sizeof( *ping ) );
	return qtrue;
}

/*
==================
CL_GetPingQueueCount
==================
*/
int CL_GetPingQueueCount( void )
{
	int count = 0;
	ping_t *pingptr = cl_pinglist;

	for (int i = 0; i < MAX_PINGREQUESTS; i++, pingptr++ ) {
		if (pingptr->adr.port) {
			count++;
		}
	}

	return (count);
}


/*
==================
CL_GetFreePing
==================
*/
static ping_t* CL_GetFreePing( void )
{
	unsigned int msec = (unsigned int)Sys_Milliseconds();
	clPingQueueEntry_t entries[ARRAY_LEN( cl_pinglist )];
	clPingQueueSelection_t selection;
	ping_t *pingptr;
	const char *reason;
	const char *state;
	char address[MAX_STRING_CHARS];

	for ( int i = 0; i < ARRAY_LEN( cl_pinglist ); i++ ) {
		if ( !CL_PingQueueDescribe( cl_pinglist[i].adr.port != 0,
			cl_pinglist[i].start, cl_pinglist[i].timeout, cl_pinglist[i].time,
			&entries[i] ) ) {
			Com_Log( SEV_WARN, LOG_CH(ch_client),
				"Ping queue allocation failed reason=invalid-result-time slot=%d\n", i );
			return NULL;
		}
	}
	if ( !CL_PingQueueSelect( entries, ARRAY_LEN( entries ), msec, &selection ) ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client),
			"Ping queue allocation failed reason=invalid-state\n" );
		return NULL;
	}

	pingptr = &cl_pinglist[selection.index];
	Q_strncpyz( address, pingptr->adr.port
		? NET_AdrToStringwPort( &pingptr->adr ) : "none", sizeof( address ) );
	switch ( selection.reason ) {
	case CL_PING_QUEUE_REUSE_FREE:
		reason = "free";
		state = "empty";
		break;
	case CL_PING_QUEUE_REUSE_EXPIRED:
		reason = "expired";
		state = "pending";
		break;
	case CL_PING_QUEUE_REUSE_COMPLETED:
		reason = "completed";
		state = "completed";
		break;
	case CL_PING_QUEUE_REUSE_OLDEST_PENDING:
	default:
		reason = "oldest-pending";
		state = "pending";
		break;
	}
	Com_Log( SEV_DEBUG, LOG_CH(ch_client),
		"Ping queue allocation slot=%u reason=%s previous_generation=%u previous_state=%s age=%ums address=%s\n",
		(unsigned int)selection.index, reason, pingptr->generation, state,
		selection.age, address );
	if ( selection.reason == CL_PING_QUEUE_REUSE_EXPIRED
	  || selection.reason == CL_PING_QUEUE_REUSE_OLDEST_PENDING ) {
		CL_SetServerInfoByAddressForOwner( &pingptr->adr, NULL, 0, pingptr->owner );
	} else if ( selection.reason == CL_PING_QUEUE_REUSE_COMPLETED
	       && CL_PingOwnerTerminalCacheAction( pingptr->owner, true )
	          == CL_PING_CACHE_PUBLISH ) {
		qboolean matched = CL_SetServerInfoByAddressForOwner( &pingptr->adr,
			pingptr->info, pingptr->time, pingptr->owner );
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Ping result consumed slot=%u owner=%s generation=%u outcome=completed time=%dms cache_action=publish matched=%d consumer=capacity address=%s\n",
			(unsigned int)selection.index, CL_PingOwnerName( pingptr->owner ),
			pingptr->generation, pingptr->time, matched ? 1 : 0, address );
	}
	if ( pingptr->adr.port ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client),
			"Ping transaction retired slot=%u owner=%s generation=%u reason=capacity-%s state=%s age=%ums address=%s\n",
			(unsigned int)selection.index, CL_PingOwnerName( pingptr->owner ),
			pingptr->generation, reason, state, selection.age, address );
	}
	memset( pingptr, 0, sizeof( *pingptr ) );
	return pingptr;
}

static void CL_BeginPingRequest( ping_t *ping, const netadr_t *address,
	clPingOwner_t owner ) {
	if ( !ping || !address
	  || ( owner != CL_PING_OWNER_MANUAL && !CL_PingOwnerIsBrowser( owner ) ) ) return;
	memset( ping, 0, sizeof( *ping ) );
	ping->adr = *address;
	ping->owner = owner;
	ping->start = (unsigned int)Sys_Milliseconds();
	ping->timeout = (unsigned int)Cvar_VariableIntegerValue( "cl_maxPing" );
	CL_NewInfoChallenge( ping->challenge, &ping->generation );
	NET_OutOfBandPrint( NS_CLIENT, &ping->adr, "getinfo %s", ping->challenge );
	Com_Log( SEV_DEBUG, LOG_CH(ch_client),
		"Ping transaction started owner=%s generation=%u address=%s\n",
		CL_PingOwnerName( ping->owner ), ping->generation,
		NET_AdrToStringwPort( &ping->adr ) );
	Com_Log( SEV_DEBUG, LOG_CH(ch_client),
		"Ping request generation=%u challenge=%s timeout=%ums address=%s\n",
		ping->generation, ping->challenge, ping->timeout,
		NET_AdrToStringwPort( &ping->adr ) );
}

static qboolean CL_ReapTerminalBrowserPings( clPingOwner_t activeOwner ) {
	qboolean activeReaped = qfalse;

	for ( int i = 0; i < MAX_PINGREQUESTS; i++ ) {
		clPingOwner_t expectedOwner;
		unsigned int expectedGeneration;
		char buff[MAX_STRING_CHARS];
		int pingTime;
		ping_t *ping = &cl_pinglist[i];
		if ( !ping->adr.port || !CL_PingOwnerIsBrowser( ping->owner ) ) continue;
		if ( ping->time == 0
		  && CL_ElapsedMilliseconds( ping->start ) < ping->timeout ) continue;
		expectedOwner = ping->owner;
		expectedGeneration = ping->generation;
		CL_GetPingForConsumer( i, buff, sizeof( buff ), &pingTime,
			ping->owner == activeOwner ? "current" : "offscreen" );
		if ( pingTime != 0
		  && CL_ClearPingIdentity( i, expectedOwner, expectedGeneration ) ) {
			if ( expectedOwner == activeOwner ) activeReaped = qtrue;
		}
	}
	return activeReaped;
}


/*
==================
CL_Ping_f
==================
*/
static void CL_Ping_f( void ) {
	int argc = Cmd_Argc();
	netadrtype_t	family = NA_UNSPEC;

	if ( argc != 2 && argc != 3 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "usage: ping [-4|-6] <server>\n");
		return;
	}

	const char *server;
	if ( argc == 2 )
		server = Cmd_Argv(1);
	else
	{
		if( !strcmp( Cmd_Argv(1), "-4" ) )
			family = NA_IP;
#if FEAT_IPV6
		else if( !strcmp( Cmd_Argv(1), "-6" ) )
			family = NA_IP6;
		else
			Com_Log( SEV_INFO, LOG_CH(ch_client), "warning: only -4 or -6 as address type understood.\n" );
#else
		else
			Com_Log( SEV_INFO, LOG_CH(ch_client), "warning: only -4 as address type understood.\n" );
#endif

		server = Cmd_Argv(2);
	}

	netadr_t to;
	memset( &to, 0, sizeof( to ) );

	if ( !NET_StringToAdr( server, &to, family ) ) {
		return;
	}

	ping_t* pingptr = CL_GetFreePing();
	if ( pingptr ) CL_BeginPingRequest( pingptr, &to, CL_PING_OWNER_MANUAL );
}


/*
==================
CL_UpdateVisiblePings_f
==================
*/
qboolean CL_UpdateVisiblePings_f(int source) {
	qboolean status = qfalse;
	qboolean currentOwnerWork = qfalse;
	clPingOwner_t owner;

	if ( !CL_PingOwnerFromBrowserSource( source, &owner ) ) {
		return qfalse;
	}

	cls.pingUpdateSource = source;

	/* Every browser terminal result has a source-specific cache destination, so
	 * it may be reaped before scheduling the active source without cross-tab
	 * mutation. Direct requests and live browser transactions remain shared
	 * pressure and are never consumed here. */
	status |= CL_ReapTerminalBrowserPings( owner );

	int slots = CL_GetPingQueueCount();
	if (slots < MAX_PINGREQUESTS) {
		serverInfo_t *server = NULL;
		int max;

		switch (source) {
			case AS_LOCAL :
				server = &cls.localServers[0];
				max = cls.numlocalservers;
			break;
			case AS_GLOBAL :
				server = &cls.globalServers[0];
				max = cls.numglobalservers;
			break;
			case AS_FAVORITES :
				server = &cls.favoriteServers[0];
				max = cls.numfavoriteservers;
			break;
			default:
				return qfalse;
		}
		for (int i = 0; i < max; i++) {
			if (server[i].visible) {
				if (server[i].ping == -1) {
					int j;

					if (slots >= MAX_PINGREQUESTS) {
						Com_Log( SEV_DEBUG, LOG_CH(ch_client),
							"Ping browser scheduling deferred owner=%s reason=capacity-full slots=%d address=%s\n",
							CL_PingOwnerName( owner ), slots,
							NET_AdrToStringwPort( &server[i].adr ) );
						break;
					}
					for (j = 0; j < MAX_PINGREQUESTS; j++) {
						if (!cl_pinglist[j].adr.port) {
							continue;
						}
						if ( cl_pinglist[j].owner == owner
						  && NET_CompareAdr( &cl_pinglist[j].adr, &server[i].adr ) ) {
							// already on the list
							currentOwnerWork = qtrue;
							break;
						}
					}
					if (j >= MAX_PINGREQUESTS) {
						status = qtrue;
						for (j = 0; j < MAX_PINGREQUESTS; j++) {
							if (!cl_pinglist[j].adr.port) {
								CL_BeginPingRequest( &cl_pinglist[j], &server[i].adr, owner );
								slots++;
								currentOwnerWork = qtrue;
								break;
							}
						}
					}
				}
				// if the server has a ping higher than cl_maxPing or
				// the ping packet got lost
				else if (server[i].ping == 0) {
					// if we are updating global servers
					if (source == AS_GLOBAL) {
						//
						if ( cls.numGlobalServerAddresses > 0 ) {
							// overwrite this server with one from the additional global servers
							cls.numGlobalServerAddresses--;
							CL_InitServerInfo(&server[i], &cls.globalServerAddresses[cls.numGlobalServerAddresses]);
							// NOTE: the server[i].visible flag stays untouched
						}
					}
				}
			}
		}
	}

	if ( currentOwnerWork ) status = qtrue;

	return status;
}


/*
==================
CL_ServerStatus_f
==================
*/
static void CL_ServerStatus_f( void ) {
	int argc = Cmd_Argc();
	netadrtype_t	family = NA_UNSPEC;
	netadr_t	*toptr = NULL;

	if ( argc != 2 && argc != 3 )
	{
		if (clientActiveApp->state != CA_ACTIVE || clientActiveApp->clc.demoplaying)
		{
			Com_Log( SEV_INFO, LOG_CH(ch_client), "Not connected to a server.\n" );
#if FEAT_IPV6
			Com_Log( SEV_INFO, LOG_CH(ch_client), "usage: serverstatus [-4|-6] <server>\n" );
#else
			Com_Log( SEV_INFO, LOG_CH(ch_client), "usage: serverstatus <server>\n");
#endif
			return;
		}

		toptr = &clientActiveApp->clc.serverAddress;
	}

	netadr_t to;
	if ( !toptr )
	{
		memset( &to, 0, sizeof( to ) );

		const char *server;
		if ( argc == 2 )
			server = Cmd_Argv(1);
		else
		{
			if ( !strcmp( Cmd_Argv(1), "-4" ) )
				family = NA_IP;
#if FEAT_IPV6
			else if ( !strcmp( Cmd_Argv(1), "-6" ) )
				family = NA_IP6;
			else
				Com_Log( SEV_INFO, LOG_CH(ch_client), "warning: only -4 or -6 as address type understood.\n" );
#else
			else
				Com_Log( SEV_INFO, LOG_CH(ch_client), "warning: only -4 as address type understood.\n" );
#endif

			server = Cmd_Argv(2);
		}

		toptr = &to;
		if ( !NET_StringToAdr( server, toptr, family ) )
			return;
	}

	serverStatus_t *serverStatus = CL_GetServerStatus( toptr );
	CL_BeginServerStatusRequest( serverStatus, toptr, qtrue );
}


/*
==================
CL_ShowIP_f
==================
*/
static void CL_ShowIP_f( void ) {
	Sys_ShowIP();
}
