// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "ral_presentation_policy.h"

#include <limits.h>
#include <string.h>

qboolean wired_ral_present_due( ralPresentCadence_t *clock, uint64_t generation,
	uint64_t nowUs, uint32_t hz )
{
	const uint64_t elapsed = nowUs - clock->lastUs;
	const qboolean restart = !hz || hz != clock->hz || generation != clock->generation
		|| elapsed >= 1000000u;
	clock->lastUs = nowUs;
	clock->generation = generation;
	clock->hz = hz;
	if ( restart ) {
		clock->phase = 0;
		return qtrue;
	}
	/* Carry fractional periods, discarding missed ticks after a stall. */
	const uint64_t phase = clock->phase + elapsed * hz;
	clock->phase = (uint32_t)( phase % 1000000u );
	return phase >= 1000000u ? qtrue : qfalse;
}

static qboolean BoolValid( qboolean value ) {
	return value == qfalse || value == qtrue ? qtrue : qfalse;
}

static qboolean IntentValid( ralPresentationIntent_t intent ) {
	return intent >= RAL_PRESENTATION_INTENT_UNLOCKED
		&& intent <= RAL_PRESENTATION_INTENT_LOW_LATENCY_SYNCHRONIZED
		? qtrue : qfalse;
}

static qboolean ModeValid( ralPresentMode_t mode ) {
	return mode >= RAL_PRESENT_FIFO
		&& mode <= RAL_PRESENT_FIFO_LATEST_READY ? qtrue : qfalse;
}

static void AddPreference( ralPresentationPolicy_t *policy,
		ralPresentMode_t mode, uint32_t desiredImages,
		uint32_t unboundedImages ) {
	ralPresentPreference_t *preference =
		&policy->preferences[policy->preferenceCount++];
	preference->mode = mode;
	preference->desiredImageCount = desiredImages;
	preference->unboundedImageCount = unboundedImages;
}

qboolean Ral_PresentationPolicyRequestFromLegacySwapInterval(
		int swapInterval, uint32_t maxFramesInFlight,
		ralPresentationPolicyRequest_t *outRequest ) {
	ralPresentationPolicyRequest_t request;
	if ( !outRequest || maxFramesInFlight == 0u || maxFramesInFlight > 4u )
		return qfalse;
	memset( &request, 0, sizeof( request ) );
	request.schemaVersion = RAL_PRESENTATION_POLICY_SCHEMA_VERSION;
	request.maxFramesInFlight = maxFramesInFlight;
	if ( swapInterval == 0 ) {
		request.intent = RAL_PRESENTATION_INTENT_UNLOCKED;
		request.allowTearingWhenLate = qtrue;
		request.preferVrr = qfalse;
	} else if ( swapInterval == 2 ) {
		request.intent = RAL_PRESENTATION_INTENT_LOW_LATENCY_SYNCHRONIZED;
		request.allowTearingWhenLate = qfalse;
		request.preferVrr = qtrue;
	} else {
		request.intent = RAL_PRESENTATION_INTENT_SYNCHRONIZED;
		/* Preserve Wired's established FIFO_RELAXED -> FIFO policy. */
		request.allowTearingWhenLate = qtrue;
		request.preferVrr = qtrue;
	}
	*outRequest = request;
	return qtrue;
}

qboolean Ral_ResolvePresentationPolicy(
		const ralPresentationPolicyRequest_t *request,
		ralPresentationPolicy_t *outPolicy ) {
	ralPresentationPolicy_t policy;
	uint32_t queuedImages;
	if ( !request || !outPolicy
			|| request->schemaVersion != RAL_PRESENTATION_POLICY_SCHEMA_VERSION
			|| !IntentValid( request->intent )
			|| request->maxFramesInFlight == 0u
			|| request->maxFramesInFlight > 4u
			|| !BoolValid( request->allowTearingWhenLate )
			|| !BoolValid( request->preferVrr ) ) return qfalse;

	/* Every mode requests maxFramesInFlight + 1 images. IMMEDIATE used to ask
	 * for maxFramesInFlight ("direct") images on the assumption that an
	 * unsynchronized present returns its image immediately; on macOS neither
	 * native Metal nor MoltenVK behaves that way: displaySyncEnabled=NO still
	 * hands drawables back at the compositor's cadence, so with two images the
	 * acquire blocks for the previous present and throughput collapses to the
	 * display refresh (measured 119.9 FPS with acquire ~6 ms of an 8.33 ms
	 * period at 120 Hz). The pre-policy renderer requested three images for
	 * IMMEDIATE (MIN_SWAPCHAIN_IMAGES_IMM 3, build #117 baseline); keep that. */
	queuedImages = request->maxFramesInFlight + 1u;
	memset( &policy, 0, sizeof( policy ) );
	policy.schemaVersion = RAL_PRESENTATION_POLICY_SCHEMA_VERSION;
	policy.intent = request->intent;
	policy.maxFramesInFlight = request->maxFramesInFlight;
	policy.allowTearingWhenLate = request->allowTearingWhenLate;
	policy.preferVrr = request->preferVrr;

	switch ( request->intent ) {
	case RAL_PRESENTATION_INTENT_UNLOCKED:
		if ( request->allowTearingWhenLate )
			AddPreference( &policy, RAL_PRESENT_IMMEDIATE, queuedImages, 0u );
		AddPreference( &policy, RAL_PRESENT_MAILBOX, queuedImages, 0u );
		AddPreference( &policy, RAL_PRESENT_FIFO_LATEST_READY, queuedImages, 0u );
		if ( request->allowTearingWhenLate )
			AddPreference( &policy, RAL_PRESENT_FIFO_RELAXED, queuedImages, 0u );
		AddPreference( &policy, RAL_PRESENT_FIFO, queuedImages,
			queuedImages + 1u );
		break;
	case RAL_PRESENTATION_INTENT_LOW_LATENCY_SYNCHRONIZED:
		AddPreference( &policy, RAL_PRESENT_MAILBOX, queuedImages, 0u );
		AddPreference( &policy, RAL_PRESENT_FIFO_LATEST_READY, queuedImages, 0u );
		if ( request->allowTearingWhenLate )
			AddPreference( &policy, RAL_PRESENT_FIFO_RELAXED, queuedImages, 0u );
		AddPreference( &policy, RAL_PRESENT_FIFO, queuedImages, 0u );
		break;
	case RAL_PRESENTATION_INTENT_SYNCHRONIZED:
		if ( request->allowTearingWhenLate )
			AddPreference( &policy, RAL_PRESENT_FIFO_RELAXED, queuedImages, 0u );
		AddPreference( &policy, RAL_PRESENT_FIFO, queuedImages, 0u );
		break;
	default:
		return qfalse;
	}
	if ( !Ral_PresentationPolicyValid( &policy ) ) return qfalse;
	*outPolicy = policy;
	return qtrue;
}

qboolean Ral_PresentationPolicyValid( const ralPresentationPolicy_t *policy ) {
	uint32_t i, j;
	if ( !policy
			|| policy->schemaVersion != RAL_PRESENTATION_POLICY_SCHEMA_VERSION
			|| !IntentValid( policy->intent )
			|| policy->maxFramesInFlight == 0u
			|| policy->maxFramesInFlight > 4u
			|| !BoolValid( policy->allowTearingWhenLate )
			|| !BoolValid( policy->preferVrr )
			|| policy->preferenceCount == 0u
			|| policy->preferenceCount > RAL_PRESENTATION_POLICY_MAX_PREFERENCES
			|| policy->preferences[policy->preferenceCount - 1u].mode
				!= RAL_PRESENT_FIFO ) return qfalse;
	for ( i = 0u; i < policy->preferenceCount; ++i ) {
		const ralPresentPreference_t *preference = &policy->preferences[i];
		if ( !ModeValid( preference->mode )
				|| preference->desiredImageCount == 0u
				|| preference->desiredImageCount > RAL_SWAPCHAIN_MAX_REQUESTED_IMAGES
				|| preference->unboundedImageCount > RAL_SWAPCHAIN_MAX_REQUESTED_IMAGES )
			return qfalse;
		for ( j = 0u; j < i; ++j )
			if ( policy->preferences[j].mode == preference->mode ) return qfalse;
	}
	return qtrue;
}

qboolean Ral_FinalizePresentationPolicy(
		const ralPresentationPolicy_t *policy,
		const ralSwapchainInfo_t *swapchain,
		ralPresentationPolicyReceipt_t *outReceipt ) {
	ralPresentationPolicyReceipt_t receipt;
	uint32_t i;
	qboolean selected = qfalse;
	if ( !Ral_PresentationPolicyValid( policy ) || !swapchain || !outReceipt
			|| swapchain->generation == 0u
			|| swapchain->generation == UINT64_MAX
			|| !ModeValid( swapchain->presentMode )
			|| swapchain->requestedImageCount == 0u
			|| swapchain->imageCount == 0u ) return qfalse;
	for ( i = 0u; i < policy->preferenceCount; ++i )
		if ( policy->preferences[i].mode == swapchain->presentMode ) {
			selected = qtrue; break;
		}
	if ( !selected ) return qfalse;
	memset( &receipt, 0, sizeof( receipt ) );
	receipt.schemaVersion = RAL_PRESENTATION_POLICY_SCHEMA_VERSION;
	receipt.presentationGeneration = swapchain->generation;
	receipt.intent = policy->intent;
	receipt.selectedMode = swapchain->presentMode;
	receipt.maxFramesInFlight = policy->maxFramesInFlight < swapchain->imageCount
		? policy->maxFramesInFlight : swapchain->imageCount;
	receipt.requestedImageCount = swapchain->requestedImageCount;
	receipt.actualImageCount = swapchain->imageCount;
	receipt.allowTearingWhenLate = policy->allowTearingWhenLate;
	receipt.preferVrr = policy->preferVrr;
	if ( !Ral_PresentationPolicyReceiptValid( &receipt ) ) return qfalse;
	*outReceipt = receipt;
	return qtrue;
}

qboolean Ral_PresentationPolicyReceiptValid(
		const ralPresentationPolicyReceipt_t *receipt ) {
	return receipt
		&& receipt->schemaVersion == RAL_PRESENTATION_POLICY_SCHEMA_VERSION
		&& receipt->presentationGeneration != 0u
		&& receipt->presentationGeneration != UINT64_MAX
		&& IntentValid( receipt->intent )
		&& ModeValid( receipt->selectedMode )
		&& receipt->maxFramesInFlight != 0u
		&& receipt->maxFramesInFlight <= 4u
		&& receipt->requestedImageCount != 0u
		&& receipt->actualImageCount != 0u
		&& receipt->maxFramesInFlight <= receipt->actualImageCount
		&& BoolValid( receipt->allowTearingWhenLate )
		&& BoolValid( receipt->preferVrr ) ? qtrue : qfalse;
}

qboolean Ral_PresentationPolicyReceiptExact(
		const ralPresentationPolicyReceipt_t *a,
		const ralPresentationPolicyReceipt_t *b ) {
	return Ral_PresentationPolicyReceiptValid( a )
		&& Ral_PresentationPolicyReceiptValid( b )
		&& a->schemaVersion == b->schemaVersion
		&& a->presentationGeneration == b->presentationGeneration
		&& a->intent == b->intent
		&& a->selectedMode == b->selectedMode
		&& a->maxFramesInFlight == b->maxFramesInFlight
		&& a->requestedImageCount == b->requestedImageCount
		&& a->actualImageCount == b->actualImageCount
		&& a->allowTearingWhenLate == b->allowTearingWhenLate
		&& a->preferVrr == b->preferVrr ? qtrue : qfalse;
}

#if defined(_WIN32) || defined(__APPLE__) || (defined(__linux__) && !defined(__EMSCRIPTEN__))
#include <stdlib.h>
#ifdef _WIN32
/* Native primitives, like the rest of the Windows RAL code: no winpthread
 * runtime dependency. The thread keeps the process priority class the
 * client runs in (win_main raises it to HIGH) at normal relative priority,
 * the same as the producing main thread. */
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
typedef HANDLE wired_ral_present_thread_t;
typedef CRITICAL_SECTION wired_ral_present_lock_t;
typedef CONDITION_VARIABLE wired_ral_present_cond_t;
static void wired_ral_present_lock( wired_ral_present_lock_t *l ) { EnterCriticalSection( l ); }
static void wired_ral_present_unlock( wired_ral_present_lock_t *l ) { LeaveCriticalSection( l ); }
static void wired_ral_present_wait( wired_ral_present_cond_t *c, wired_ral_present_lock_t *l ) {
	SleepConditionVariableCS( c, l, INFINITE );
}
static void wired_ral_present_signal( wired_ral_present_cond_t *c ) { WakeConditionVariable( c ); }
static void wired_ral_present_broadcast( wired_ral_present_cond_t *c ) { WakeAllConditionVariable( c ); }
#else
#include <pthread.h>
#ifdef __APPLE__
#include <pthread/qos.h>
#endif
typedef pthread_t wired_ral_present_thread_t;
typedef pthread_mutex_t wired_ral_present_lock_t;
typedef pthread_cond_t wired_ral_present_cond_t;
static void wired_ral_present_lock( wired_ral_present_lock_t *l ) { pthread_mutex_lock( l ); }
static void wired_ral_present_unlock( wired_ral_present_lock_t *l ) { pthread_mutex_unlock( l ); }
static void wired_ral_present_wait( wired_ral_present_cond_t *c, wired_ral_present_lock_t *l ) {
	pthread_cond_wait( c, l );
}
static void wired_ral_present_signal( wired_ral_present_cond_t *c ) { pthread_cond_signal( c ); }
static void wired_ral_present_broadcast( wired_ral_present_cond_t *c ) { pthread_cond_broadcast( c ); }
#endif

struct wired_ral_present_worker_s {
	wired_ral_present_thread_t thread;
	wired_ral_present_lock_t lock;
	wired_ral_present_cond_t changed;
	ralBackend_t *backend;
	wired_ral_present_fn present;
	ralSwapchain_t *chain;
	ralSemaphore_t *ready;
	uint32_t index;
	ralResult_t result;
	qboolean busy, stop;
};

static void wired_ral_present_loop( wired_ral_present_worker_t *w ) {
#ifdef __APPLE__
	/* The producer polls instead of blocking, so priority does not
	 * propagate through a waiting caller. Match the interactive client
	 * on this worker only. Keep the inherited policy on failure. */
	(void)pthread_set_qos_class_self_np( QOS_CLASS_USER_INTERACTIVE, 0 );
#endif
	wired_ral_present_lock( &w->lock );
	for (;;) {
		while ( !w->busy && !w->stop )
			wired_ral_present_wait( &w->changed, &w->lock );
		if ( w->stop ) break;
		ralPresentInfo_t info = {0};
		info.numSwapchains = info.numWaitSemaphores = 1;
		info.swapchains = &w->chain;
		info.imageIndices = &w->index;
		info.waitSemaphores = &w->ready;
		wired_ral_present_unlock( &w->lock );
		ralResult_t result = w->present( w->backend, &info );
		wired_ral_present_lock( &w->lock );
		w->result = result;
		w->busy = qfalse;
		wired_ral_present_broadcast( &w->changed );
	}
	wired_ral_present_unlock( &w->lock );
}

#ifdef _WIN32
static DWORD WINAPI wired_ral_present_thread( LPVOID arg ) {
	wired_ral_present_loop( (wired_ral_present_worker_t *)arg );
	return 0;
}

static qboolean wired_ral_present_sync_init( wired_ral_present_worker_t *w ) {
	InitializeCriticalSection( &w->lock );
	InitializeConditionVariable( &w->changed );
	return qtrue;
}

static void wired_ral_present_sync_destroy( wired_ral_present_worker_t *w ) {
	DeleteCriticalSection( &w->lock );
}

static qboolean wired_ral_present_thread_start( wired_ral_present_worker_t *w ) {
	w->thread = CreateThread( NULL, 0, wired_ral_present_thread, w, 0, NULL );
	return w->thread != NULL ? qtrue : qfalse;
}

static void wired_ral_present_thread_join( wired_ral_present_worker_t *w ) {
	WaitForSingleObject( w->thread, INFINITE );
	CloseHandle( w->thread );
}
#else
static void *wired_ral_present_thread( void *arg ) {
	wired_ral_present_loop( (wired_ral_present_worker_t *)arg );
	return NULL;
}

static qboolean wired_ral_present_sync_init( wired_ral_present_worker_t *w ) {
	if ( pthread_mutex_init( &w->lock, NULL ) ) return qfalse;
	if ( pthread_cond_init( &w->changed, NULL ) ) {
		pthread_mutex_destroy( &w->lock );
		return qfalse;
	}
	return qtrue;
}

static void wired_ral_present_sync_destroy( wired_ral_present_worker_t *w ) {
	pthread_cond_destroy( &w->changed );
	pthread_mutex_destroy( &w->lock );
}

static qboolean wired_ral_present_thread_start( wired_ral_present_worker_t *w ) {
	return pthread_create( &w->thread, NULL, wired_ral_present_thread, w ) == 0
		? qtrue : qfalse;
}

static void wired_ral_present_thread_join( wired_ral_present_worker_t *w ) {
	pthread_join( w->thread, NULL );
}
#endif

wired_ral_present_worker_t *wired_ral_present_start( ralBackend_t *backend, wired_ral_present_fn fn ) {
	if ( !backend || !fn ) return NULL;
	wired_ral_present_worker_t *w = calloc( 1, sizeof(*w) );
	if ( !w ) return NULL;
	w->backend = backend;
	w->present = fn;
	w->result = ralSuccess;
	if ( !wired_ral_present_sync_init( w ) ) {
		free( w );
		return NULL;
	}
	if ( wired_ral_present_thread_start( w ) ) return w;
	wired_ral_present_sync_destroy( w );
	free( w );
	return NULL;
}

qboolean wired_ral_present_send( wired_ral_present_worker_t *w, const ralPresentInfo_t *info ) {
	if ( !w || !info || info->numSwapchains != 1 || info->numWaitSemaphores != 1
		|| !info->swapchains || !info->imageIndices || !info->waitSemaphores
		|| !info->swapchains[0] || !info->waitSemaphores[0] ) return qfalse;
	wired_ral_present_lock( &w->lock );
	qboolean accept = !w->busy && !w->stop && w->result == ralSuccess;
	if ( accept ) {
		w->chain = info->swapchains[0];
		w->ready = info->waitSemaphores[0];
		w->index = info->imageIndices[0];
		w->busy = qtrue;
		wired_ral_present_signal( &w->changed );
	}
	wired_ral_present_unlock( &w->lock );
	return accept;
}

qboolean wired_ral_present_poll( wired_ral_present_worker_t *w, qboolean wait, ralResult_t *result ) {
	if ( !w ) {
		if ( result ) *result = ralSuccess;
		return qtrue;
	}
	wired_ral_present_lock( &w->lock );
	while ( wait && w->busy ) wired_ral_present_wait( &w->changed, &w->lock );
	qboolean ready = !w->busy;
	if ( ready && result ) {
		*result = w->result;
		w->result = ralSuccess;
	}
	wired_ral_present_unlock( &w->lock );
	return ready;
}

void wired_ral_present_drain( wired_ral_present_worker_t *w ) {
	wired_ral_present_poll( w, qtrue, NULL );
}

void wired_ral_present_stop( wired_ral_present_worker_t *w ) {
	if ( !w ) return;
	wired_ral_present_drain( w );
	wired_ral_present_lock( &w->lock );
	w->stop = qtrue;
	wired_ral_present_signal( &w->changed );
	wired_ral_present_unlock( &w->lock );
	wired_ral_present_thread_join( w );
	wired_ral_present_sync_destroy( w );
	free( w );
}
#else
wired_ral_present_worker_t *wired_ral_present_start( ralBackend_t *b, wired_ral_present_fn f ) { (void)b; (void)f; return NULL; }
qboolean wired_ral_present_send( wired_ral_present_worker_t *w, const ralPresentInfo_t *i ) { (void)w; (void)i; return qfalse; }
qboolean wired_ral_present_poll( wired_ral_present_worker_t *w, qboolean wait, ralResult_t *r ) {
	(void)w; (void)wait;
	if ( r ) *r = ralSuccess;
	return qtrue;
}
void wired_ral_present_drain( wired_ral_present_worker_t *w ) { (void)w; }
void wired_ral_present_stop( wired_ral_present_worker_t *w ) { (void)w; }
#endif
