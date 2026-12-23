// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "ral_hitch.h"
#include "ral_display_feedback.h"
#include "ral_presentation_policy.h"
#include "../src/engine/client/cl_motion_pacing.h"

#include <stdio.h>
#include <string.h>

#define CHECK(expr) do { if ( !(expr) ) { \
	fprintf( stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #expr ); \
	return 1; \
} } while ( 0 )

#if defined(_WIN32) || defined(__APPLE__) || (defined(__linux__) && !defined(__EMSCRIPTEN__))
#define TEST_PRESENT_WORKER 1
#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
typedef CRITICAL_SECTION probeLock_t;
static void probe_lock_init( probeLock_t *l ) { InitializeCriticalSection( l ); }
static void probe_lock( probeLock_t *l ) { EnterCriticalSection( l ); }
static void probe_unlock( probeLock_t *l ) { LeaveCriticalSection( l ); }
static void probe_lock_destroy( probeLock_t *l ) { DeleteCriticalSection( l ); }
#else
#include <pthread.h>
typedef pthread_mutex_t probeLock_t;
static void probe_lock_init( probeLock_t *l ) { pthread_mutex_init( l, NULL ); }
static void probe_lock( probeLock_t *l ) { pthread_mutex_lock( l ); }
static void probe_unlock( probeLock_t *l ) { pthread_mutex_unlock( l ); }
static void probe_lock_destroy( probeLock_t *l ) { pthread_mutex_destroy( l ); }
#endif

typedef struct {
	probeLock_t lock;
	uint32_t index;
} presentProbe_t;

static ralResult_t probe_present( ralBackend_t *backend, const ralPresentInfo_t *info ) {
	presentProbe_t *probe = (presentProbe_t *)backend;
	probe_lock( &probe->lock );
	probe->index = *info->imageIndices;
	probe_unlock( &probe->lock );
	return probe->index == 3 ? ralOutOfDate : ralSuccess;
}

static int test_present_worker( void ) {
	presentProbe_t probe;
	probe.index = 0;
	probe_lock_init( &probe.lock );
	wired_ral_present_worker_t *w = wired_ral_present_start( (ralBackend_t *)&probe, probe_present );
	ralSwapchain_t *chain = (ralSwapchain_t *)&probe;
	ralSemaphore_t *sem = (ralSemaphore_t *)&probe;
	uint32_t index = 1;
	ralPresentInfo_t info = { &chain, 1, &index, &sem, 1 };
	ralResult_t result;
	CHECK( w );
	probe_lock( &probe.lock );
	CHECK( wired_ral_present_send( w, &info ) );
	index = 2;
	CHECK( !wired_ral_present_poll( w, qfalse, &result ) );
	CHECK( !wired_ral_present_send( w, &info ) );
	probe_unlock( &probe.lock );
	CHECK( wired_ral_present_poll( w, qtrue, &result ) );
	CHECK( result == ralSuccess && probe.index == 1 );
	index = 3;
	CHECK( wired_ral_present_send( w, &info ) );
	wired_ral_present_drain( w );
	CHECK( !wired_ral_present_send( w, &info ) );
	CHECK( wired_ral_present_poll( w, qfalse, &result ) && result == ralOutOfDate );
	index = 4;
	CHECK( wired_ral_present_send( w, &info ) );
	wired_ral_present_stop( w );
	CHECK( probe.index == 4 );
	probe_lock_destroy( &probe.lock );
	return 0;
}
#endif

static int test_cadence( void ) {
	ralPresentCadence_t clock = {0};
	unsigned presented = 0;
	uint64_t stall = 0;
	const uint64_t now = 50000000, request = now - 4000000, shown = now - 8000000;
	CHECK( wired_ral_defer_drawable( now, request, shown, 4000, 400, &stall ) );
	CHECK( !wired_ral_defer_drawable( now, request, shown, 4000, 124, &stall ) );
	CHECK( wired_ral_defer_drawable( now, request, shown, 4000, 125, &stall ) );
	CHECK( !wired_ral_defer_drawable( now, request, shown, 0, 500, &stall ) );
	CHECK( !wired_ral_defer_drawable( now, request, 0, 4000, 500, &stall ) );
	CHECK( !wired_ral_defer_drawable( now, request, now+1, 4000, 500, &stall ) );
	CHECK( !wired_ral_defer_drawable( now, request, now-24000000, 4000, 500, &stall ) );
	CHECK( !wired_ral_defer_drawable( now, now-6000000, shown, 4000, 500, &stall ) );
	CHECK( !wired_ral_defer_drawable( now, now-9000000, shown, 4000, 8000, &stall ) );
	CHECK( wired_ral_defer_drawable( now+2000000, now, shown, 4000, 30, &stall ) );
	CHECK( !wired_ral_defer_drawable( now+3000000, 0, shown, 4000, 30, &stall ) );
	CHECK( !wired_ral_defer_drawable( now+18000000, now+16000000, now, 4000, 30, &stall ) );
	/* 250 renders in one second. Keep the fractional part between
	 * presentation deadlines instead of rounding to a frame divisor. */
	for ( unsigned i = 0; i < 250; ++i ) {
		if ( wired_ral_present_due( &clock, 1, 4000u*i, 105 ) )
			++presented;
	}
	CHECK( presented == 105 );
	CHECK( wired_ral_present_due( &clock, 1, 1000000, 105 ) );
	CHECK( !wired_ral_present_due( &clock, 1, 1000010, 105 ) );
	CHECK( wired_ral_present_due( &clock, 2, 1000020, 105 ) );
	CHECK( wired_ral_present_due( &clock, 2, 1000021, 120 ) );
	CHECK( wired_ral_present_due( &clock, 2, 3000000, 120 ) );
	CHECK( !wired_ral_present_due( &clock, 2, 3000010, 120 ) );
	CHECK( wired_ral_present_due( &clock, 2, 1, 120 ) );
	CHECK( wired_ral_present_due( &clock, 2, 2, 0 ) );
	CHECK( wired_ral_present_due( &clock, 2, 2, 0 ) );
	return 0;
}

static int test_frame_pressure( void ) {
	{
		wired_ral_frame_pressure_t burst = { 0 };
		wired_ral_frame_pressure_sample( &burst, 6000000, 3000000, 0 );
		CHECK( wired_ral_filtered_lead_us( 0, 4500, &burst ) == 0 );
		wired_ral_frame_pressure_sample( &burst, 6000000, 3000000, 0 );
		CHECK( wired_ral_filtered_lead_us( 0, 4500, &burst ) == 1125 );
		CHECK( wired_ral_filtered_lead_us( 1125, 0, &burst ) == 0 );
	}
	CHECK( !wired_ral_gpu_lead_offset_us( 2000000, 2000000 ) );
	CHECK( !wired_ral_gpu_lead_offset_us( 9000000, 100000 ) );
	CHECK( wired_ral_gpu_lead_offset_us( 8000000, 2000000 ) == 6000 );
	CHECK( wired_ral_gpu_lead_offset_us( 16000000, 2000000 ) == 8000 );
	CHECK( !wired_ral_gpu_lead_offset_us( 60000000, 40000000 ) );
	wired_ral_frame_pressure_t state = { 0 };
	wired_ral_frame_pressure_sample( &state, 4000000, 2500000, 0 );
	CHECK( !state.limited );
	wired_ral_frame_pressure_sample( &state, 4000000, 0, 0 );
	wired_ral_frame_pressure_sample( &state, 4000000, 0, 2000000 );
	CHECK( !state.limited );
	wired_ral_frame_pressure_sample( &state, 4000000, 2000000, 0 );
	CHECK( wired_ral_frame_pressure_limit( &state, 3u, qfalse ) );
	CHECK( !wired_ral_frame_pressure_limit( &state, 2u, qfalse ) );
	CHECK( !wired_ral_frame_pressure_limit( &state, 3u, qtrue ) );
	for ( int i = 0; i < 5; ++i )
		wired_ral_frame_pressure_sample( &state, 4000000, 100000, 0 );
	wired_ral_frame_pressure_sample( &state, 0, 0, 0 );
	CHECK( state.limited );
	wired_ral_frame_pressure_sample( &state, 4000000, 0, 0 );
	CHECK( !state.limited );
	wired_ral_frame_pressure_sample( &state, 4000000, 1400000, 0 );
	wired_ral_frame_pressure_sample( &state, 4000000, 1400000, 0 );
	CHECK( state.limited && state.waitUs == 4000 );
	wired_ral_frame_pressure_sample( &state, 8500000, 3000000, 0 );
	CHECK( state.waitUs == 4000 );
	return 0;
}

static int test_frame_timeline( void ) {
	wired_ral_frame_timeline_t timeline = { 0 };
	wired_ral_frame_t *first = wired_ral_open_frame( &timeline, 100, -1 );
	CHECK( first->id == 1 && first->limiterNs == 100 && first->backlog == -1 );
	first->submitNs = 120;
	for ( int i = 1; i < WIRED_FRAME_HISTORY; ++i )
		wired_ral_open_frame( &timeline, 1000 + i, 0 );
	CHECK( wired_ral_find_frame( &timeline, 1 ) == first );
	wired_ral_frame_t *next = wired_ral_open_frame( &timeline, 2000, 1 );
	CHECK( !wired_ral_find_frame( &timeline, 1 ) && !wired_ral_find_frame( &timeline, 0 ) );
	CHECK( !next->submitNs && !next->endNs && next->backlog == 1 );
	CHECK( wired_ral_frame_interval_us( 3000, 4000, -1 ) == 3000 );
	CHECK( wired_ral_frame_interval_us( 3000, 4000, 0 ) == 3000 );
	CHECK( wired_ral_frame_interval_us( 3000, 4000, 1 ) == 4000 );
	CHECK( wired_ral_frame_interval_us( 4100, 4000, 1 ) == 4100 );
	CHECK( wired_ral_frame_interval_us( 0, 0, 1 ) == 0 );

	wired_ral_frame_t prev = { 0 };
	prev.inputNs = 1000000;
	prev.presentNs = 2000000;
	prev.endNs = next->limiterNs = 4000000;
	wired_ral_deadline_t *d = &timeline.deadline;
	CHECK( wired_ral_plan_interval( d, &prev, next, 3000, 4000 ) == 4000 );
	CHECK( wired_ral_plan_interval( d, &prev, next, 3000, 4000 ) == 3875 );
	CHECK( next->predictedRequestNs == 6000000 && d->leadUs == 1000 );
	CHECK( wired_ral_plan_interval( d, &prev, next, 3990, 4000 ) == 3990 );
	CHECK( wired_ral_plan_interval( d, &prev, next, 4100, 4000 ) == 4100 );
	next->displayDelayUs = 4100;
	CHECK( wired_ral_plan_interval( d, &prev, next, 3000, 4000 ) == 3875 );
	CHECK( next->predictedDisplayNs == 10100000 );
	next->displayDelayUs = 5100;
	CHECK( wired_ral_plan_interval( d, &prev, next, 3000, 4000 ) == 4000 );
	CHECK( next->predictedDisplayNs == 10225000 );
	next->displayDelayUs = 0;
	for ( int i = 0; i < 4; ++i )
		CHECK( wired_ral_plan_interval( d, &prev, next, 3990, 4000 ) == 3990 );
	CHECK( !next->predictedDisplayNs && !d->displayUs );
	d->pressure = 0;
	next->displayDelayUs = 7800;
	for ( int i = 0; i < 3; ++i ) {
		wired_ral_plan_interval( d, &prev, next, 4000, 4000 );
		CHECK( wired_ral_admit_interval( d, next, 4000, 4800, 1 ) == ( i == 2 ? 4062 : 4000 ) );
	}
	for ( int i = 0; i < 128; ++i )
		CHECK( wired_ral_admit_interval( d, next, 4000, 7600, 1 ) <= 7000 );
	CHECK( d->extraUs == 3000 );
	CHECK( wired_ral_admit_interval( d, next, 7100, 7600, 1 ) == 7100 );
	next->backlog = 0;
	d->pressure = 0;
	CHECK( wired_ral_admit_interval( d, next, 4000, 0, 1 ) == 6938 );
	next->backlog = 1;
	CHECK( wired_ral_admit_interval( d, next, 4000, 7600, 0 ) == 4000 );
	CHECK( !d->extraUs && !d->cadenceUs && !next->admissionUs );
	next->displayDelayUs = 0;
	const uint64_t wrap = (1ull << 32) * 1000;
	const uint64_t shown = wired_ral_display_sample( wrap - 5000000, wrap - 1000000 );
	const uint64_t tagged = shown | (32767ull << 17);
	const uint64_t later = wired_ral_display_sample( wrap, wrap + 7000000 ) | (1ull << 17);
	CHECK( wired_ral_display_delay( tagged, wrap + 1000000 ) == 4000 );
	CHECK( wired_ral_display_cadence( tagged, later ) == 4000 );
	CHECK( wired_ral_display_behind( tagged, 1, wrap + 1000000 ) );
	CHECK( !wired_ral_window_pressure( tagged, 1, wrap + 1000000, 6000 ) );
	CHECK( wired_ral_window_pressure( later, 3, wrap + 8000000, 6000 ) );
	CHECK( !wired_ral_window_pressure( later, 2, wrap + 8000000, 6000 ) );
	CHECK( !wired_ral_window_pressure( later, 3, wrap + 58000000, 6000 ) );
	CHECK( !wired_ral_window_pressure( later, 3, wrap + 8000000, 0 ) );
	CHECK( !wired_ral_display_behind( tagged, 0, wrap + 1000000 ) );
	CHECK( !wired_ral_display_behind( tagged, 1, wrap + 50000000 ) );
	CHECK( !wired_ral_display_behind( later, 0, wrap + 8000000 ) );
	CHECK( !wired_ral_display_behind( 0, 2, wrap ) );
	CHECK( wired_ral_display_pending( tagged, 1, wrap + 1000000, 0 ) );
	CHECK( !wired_ral_display_pending( tagged, 1, wrap + 1000000, 1ull << 32 ) );
	CHECK( !wired_ral_display_pending( tagged, 1, wrap + 1000000, 1 ) );
	CHECK( wired_ral_display_pending( tagged, 1, wrap + 1000000, 0xffffffffu ) );
	CHECK( wired_ral_display_pending( tagged, 2, wrap + 1000000, 1 ) );
	CHECK( !wired_ral_display_cadence( later, tagged ) );
	CHECK( !wired_ral_display_cadence( later, later ) );
	CHECK( !wired_ral_display_cadence( 0, later ) );
	CHECK( !wired_ral_display_delay( shown, wrap + 50000000 ) );
	CHECK( !wired_ral_display_sample( 0, 2000 ) );
	CHECK( !wired_ral_display_sample( 4000, 2000 ) );
	CHECK( !wired_ral_display_sample( 1000, 200000000 ) );
	prev.presentNs = 3900000;
	CHECK( wired_ral_plan_interval( d, &prev, next, 3000, 4000 ) == 4000 );
	CHECK( d->leadUs == 1062 );
	prev.presentNs = 1200000;
	CHECK( wired_ral_plan_interval( d, &prev, next, 3000, 4000 ) == 3750 );
	next->limiterNs = 11000000;
	CHECK( wired_ral_plan_interval( d, &prev, next, 3000, 4000 ) == 4000 );
	CHECK( !d->leadUs && !next->predictedRequestNs );
	CHECK( wired_ral_plan_interval( d, NULL, next, 0, 0 ) == 0 );
	return 0;
}

static int test_frame_lead( void ) {
	wired_ral_frame_lead_t lead = { 0 };
	CHECK( !wired_ral_frame_lead_budget_us( &lead, 1, 4000, 3, 0, 0 ) );
	CHECK( !wired_ral_frame_lead_budget_us( &lead, 1, 4000, 3, 2000, 0 ) );
	CHECK( wired_ral_frame_lead_budget_us( &lead, 1, 4000, 3, 0, 2200 ) == 4000 );
	for ( int i = 0; i < 8; ++i ) {
		lead.earlyWaitUs = 1900;
		CHECK( wired_ral_frame_lead_budget_us( &lead, 1, 4000, 3, 200, 0 ) == 4000 );
		CHECK( !lead.earlyWaitUs );
	}
	CHECK( !wired_ral_frame_lead_budget_us( &lead, 1, 4000, 2, 3000, 0 ) );
	CHECK( !wired_ral_frame_lead_budget_us( &lead, 2, 4000, 3, 3000, 0 ) );
	CHECK( !lead.pressure.limited );
	CHECK( !wired_ral_frame_lead_budget_us( &lead, 2, 2000, 3, 0, 0 ) );
	CHECK( !wired_ral_frame_lead_budget_us( &lead, 2, 2000, 3, 1500, 0 ) );
	CHECK( wired_ral_frame_lead_budget_us( &lead, 2, 2000, 3, 1500, 0 ) == 2000 );
	CHECK( !wired_ral_frame_lead_budget_us( &lead, 2, 0, 3, 5000, 0 ) );
	CHECK( !lead.pressure.limited );
	return 0;
}

static int test_motion_pacing( void ) {
	CHECK( wired_input_wake_budget( 0, 0, 0, 0 ) == 0 );
	CHECK( wired_input_wake_budget( 4000, 1800, 0, 0 ) == 0 );
	CHECK( wired_input_wake_budget( 4000, 4000, 0, 0 ) == 2000 );
	CHECK( wired_input_wake_budget( 4000, 6000, 0, 0 ) == 3000 );
	CHECK( wired_input_wake_budget( 4000, 8000, 0, 0 ) == 0 );
	CHECK( wired_input_wake_budget( 4000, 4000, 0, 1 ) == 2400 );
	CHECK( wired_input_wake_budget( 4000, 4000, 1800, 1 ) == 1200 );
	CHECK( wired_input_wake_budget( 4000, 4000, 3000, 1 ) == 0 );
	CHECK( !wired_vulkan_press_fast( 4000, 0, 1 ) );
	CHECK( !wired_vulkan_press_fast( 4000, 1100, 0 ) );
	CHECK( !wired_vulkan_press_fast( 4000, 1401, 1 ) );
	CHECK( wired_vulkan_press_fast( 4000, 1400, 1 ) );
	CHECK( !wired_vulkan_press_fast( 2000, 1100, 1 ) );
	CHECK( wired_input_wake_budget( 4000, 4000, 1000,
		wired_vulkan_press_fast( 4000, 1100, 1 ) ) == 2000 );
	CHECK( !wired_motion_resume( 100, 0, 4000 ) );
	CHECK( !wired_motion_resume( 100, 75, 4000 ) );
	CHECK( wired_motion_resume( 101, 75, 4000 ) );
	CHECK( !wired_motion_resume( 99, 100, 4000 ) );
	CHECK( !wired_motion_resume( 100, 10, 0 ) );
	int carry = 0;
	int total = wired_input_repay( 4000, 6000, &carry, 0 );
	CHECK( total == 4400 && carry == 1600 );
	for ( int i = 0; i < 4; ++i ) total += wired_input_repay( 4000, 4000, &carry, 0 );
	CHECK( total == 22000 && !carry );
	/* A busy slot after a 1.6 ms button frame must not turn the next
	 * interval into a 6.4 ms stall or lose any of the 2.4 ms advance. */
	total = 1600;
	for ( int i = 0; i < 6; ++i ) {
		int paid = wired_input_repay( 4000, i ? 4000 : 6400, &carry, 0 );
		CHECK( wired_ral_frame_interval_us( paid, 4000, 1 ) == 4400 );
		total += paid;
	}
	CHECK( !carry && total == 28000 );
	/* Recover by the next predicted motion after a button woke at 1.6 ms.
	 * No advance is lost even when the prediction is just one frame away. */
	total = 1600;
	for ( int due = 3; due; --due ) {
		int paid = wired_input_repay( 4000, due == 3 ? 6400 : 4000, &carry, due );
		CHECK( paid == 4800 );
		total += paid;
	}
	CHECK( !carry && total == 16000 );
	CHECK( wired_input_repay( 4000, 6200, &carry, 1 ) == 4800 && carry == 1400 );
	CHECK( wired_input_repay( 4000, 4000, &carry, 0 ) == 4400 && carry == 1000 );
	CHECK( wired_input_repay( 4000, 4000, &carry, 2 ) == 4500 && carry == 500 );
	CHECK( wired_input_repay( 4000, 4000, &carry, 1 ) == 4500 && !carry );
	/* Distribute a small motion advance over three intervals. Rounding
	 * must conserve time even when the stream stops before the next event. */
	CHECK( wired_motion_repay( 4000, 4201, &carry, 0, 3, 0 ) == 4067 && carry == 134 );
	CHECK( wired_motion_repay( 4000, 4001, &carry, 3, 2, 0 ) == 4068 && carry == 67 );
	CHECK( wired_motion_repay( 4000, 4000, &carry, 2, 1, 0 ) == 4067 && !carry );
	CHECK( wired_motion_repay( 4000, 4200, &carry, 0, 0, 0 ) == 4200 && !carry );
	CHECK( wired_motion_repay( 4000, 6000, &carry, 0, 3, 0 ) == 4400 && carry == 1600 );
	CHECK( wired_motion_repay( 4000, 4000, &carry, 2, 2, 0 ) == 4800 && carry == 800 );
	CHECK( wired_motion_repay( 4000, 4000, &carry, 1, 1, 0 ) == 4800 && !carry );
	/* Include non-integral divisions and interruptions. The sum of the
	 * additional waits must equal the time borrowed, down to one us. */
	for ( int slots = 2; slots <= 12; ++slots ) {
		for ( int debt = 1; debt <= 400 * slots && debt <= 3000; ++debt ) {
			int extra = 0;
			for ( int n = slots; n; --n ) {
				int paid = wired_motion_repay( 4000, n == slots ? 4000 + debt : 4000,
					&carry, n + 1, n, 1 );
				CHECK( paid >= 4000 && paid <= 4000 + (debt + slots - 1) / slots );
				extra += paid - 4000;
			}
			CHECK( extra == debt && !carry );
		}
	}
	/* Preserve the default 400 us cutoff. The experiment instead
	 * divides the same advance over the available intervals. */
	CHECK( wired_motion_repay( 4000, 4900, &carry, 0, 3, 0 ) == 4400 && carry == 500 );
	CHECK( wired_motion_repay( 4000, 4000, &carry, 3, 2, 0 ) == 4400 && carry == 100 );
	CHECK( wired_motion_repay( 4000, 4000, &carry, 2, 1, 0 ) == 4100 && !carry );
	/* 900 us fits three payments, but not two. Do not defer a larger
	 * advance past the next report merely to satisfy the step limit. */
	CHECK( wired_motion_repay( 4000, 4900, &carry, 0, 3, 1 ) == 4300 && carry == 600 );
	CHECK( wired_motion_repay( 4000, 4000, &carry, 3, 2, 1 ) == 4300 && carry == 300 );
	CHECK( wired_motion_repay( 4000, 4000, &carry, 2, 1, 1 ) == 4300 && !carry );
	CHECK( wired_motion_repay( 4000, 4900, &carry, 2, 2, 1 ) == 4450 && carry == 450 );
	CHECK( wired_motion_repay( 4000, 4000, &carry, 1, 1, 1 ) == 4450 && !carry );
	CHECK( wired_motion_repay( 4000, 4300, &carry, 0, 3, 1 ) == 4100 );
	CHECK( wired_motion_repay( 4000, 4000, &carry, 0, 0, 1 ) == 4200 && !carry );
	/* A wider phase offset is spread over the available frames, with
	 * no extra time charged after the predicted report. */
	wired_motion_clock_t offset = { .previousNs = 10000000, .period = 4000,
		.spacing = 4, .locked = 1, .sampleOffsetUs = 500 };
	for ( int i = 0; i < 4; ++i )
		CHECK( wired_motion_interval( &offset, 4000, 4000, 1, i ? 0 : 26000000, 75 ) == 4075 );
	CHECK( offset.phase == 300 && offset.grace == 500 && !offset.due );
	CHECK( wired_motion_interval( &offset, 4000, 4000, 1, 0, -1 ) == 4000 );
	/* A confirmed four-frame cadence with 800 us of future repayment.
	 * The adjusted phase is +125 us. Distribute the net -800 us once. */
	wired_motion_clock_t paced = { .previousNs = 10000000, .period = 4000,
		.spacing = 4, .locked = 1, .sampleOffsetUs = 250, .pendingUs = 800 };
	CHECK( wired_motion_interval( &paced, 4000, 4000, 1, 26000000, 125 ) == 3800 );
	CHECK( paced.shift == -600 && paced.due == 3 );
	/* Only three more 400 us payments can precede the next report. */
	paced.pendingUs = 2400;
	CHECK( wired_motion_interval( &paced, 4000, 4000, 1, 42000000, 125 ) == 3700 );
	CHECK( paced.shift == -900 && paced.due == 3 );
	for ( int i = 0; i < 3; ++i ) {
		CHECK( wired_motion_interval( &paced, 4000, 4000, 1, 0, -1 ) == 3700 );
		CHECK( paced.grace == ( i == 2 ? 500 : 0 ) );
	}
	CHECK( wired_motion_interval( &paced, 4000, 4000, 1, 0, -1 ) == 4000 && !paced.grace );
	CHECK( wired_motion_interval( &paced, 4000, 4000, 0, 0, -1 ) == 4000 );
	CHECK( !paced.pendingUs && !paced.sampleOffsetUs );
	wired_motion_clock_t m = { 0 };
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 0, -1 ) == 4000 );
	/* Spread a 925 us correction evenly over five frames. */
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 10000000, 800 ) == 4000 );
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 30000000, 800 ) == 4000 );
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 50000000, 800 ) == 3815 );
	for ( int i = 0; i < 3; ++i )
		CHECK( wired_motion_interval( &m, 4000, 4000, 1, 0, -1 ) == 3815 && !m.grace );
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 0, -1 ) == 3815 && m.grace == 1333 );
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 0, -1 ) == 4000 && !m.grace );
	/* A single early report can keep the old cadence. Two adjacent
	 * intervals in a row must unlock it. */
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 66000000, 100 ) == 3955 );
	CHECK( m.spacing == 5 && !m.locked );
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 82000000, 100 ) == 4000 );
	CHECK( !m.due && !m.grace && m.spacing == 4 );
	for ( unsigned i = 0; i < 100; ++i ) {
		CHECK( wired_motion_interval( &m, 4000, 4000, 1, 86000000 + i * 4000000, 500 ) == 4000 );
		CHECK( !m.grace );
	}
	for ( unsigned i = 0; i < 2000; ++i ) {
		const uint64_t input = i % 5 ? 0 : 500000000ULL + i * 4000000ULL;
		const int interval = wired_motion_interval( &m, 4000, 4000, 1, input, 1100 );
		CHECK( interval >= 3600 && interval <= 4400 );
		CHECK( m.phase >= -4000 && m.phase <= 4000 );
	}
	CHECK( wired_motion_interval( &m, 4000, 4100, 0, 0, -1 ) == 4100 );
	CHECK( !m.previousNs && !m.phase && !m.due && !m.grace );
	/* Learn a recurring phase change without knowing the input rate.
	 * An absent step cancels the forecast. */
	for ( int i = 0; i < 21; ++i ) {
		const int forecast = wired_motion_forecast( &m, i == 0 || i == 7 ? 850 : 0 );
		CHECK( forecast == (i == 13 ? 850 : 0) );
	}
	/* A stale pair can start a tentative correction. Do not lock until
	 * the third event. Losing focus clears the pending adjustment. */
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 1000000000, 3100 ) == 4000 );
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 1024000000, 3100 ) == 4155 );
	CHECK( !m.locked && m.due == 4 );
	CHECK( wired_motion_interval( &m, 4000, 4000, 0, 0, -1 ) == 4000 );
	CHECK( !m.due && !m.early && !m.cycle && !m.phase && !m.previousNs );
	/* A pause can reuse a confirmed period for one report, never two
	 * guesses in a row. A long pause must discard the period. */
	m.period = 4000;
	m.previousNs = 1000000000;
	m.spacing = 4;
	m.locked = 1;
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 1350000000, 2750 ) > 4000 );
	CHECK( m.spacing == 4 && !m.locked && m.due == 2 );
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 1700000000, 2750 ) == 4000 );
	CHECK( !m.due && !m.spacing );
	m.spacing = 4;
	m.locked = 1;
	CHECK( wired_motion_interval( &m, 4000, 4000, 1, 2500000000ULL, 2750 ) == 4000 );
	CHECK( !m.due && !m.spacing );
	return 0;
}

int main( void ) {
	wired_ral_deadline_t recovery = { 0 };
	recovery.periodUs = 4000;
	recovery.displayUs = 3100;
	CHECK( wired_ral_recovery_budget_us( 4000, 1, 1, &recovery ) == 2000 );
	CHECK( !wired_ral_recovery_budget_us( 4000, 0, 1, &recovery ) );
	CHECK( !wired_ral_recovery_budget_us( 4000, 1, 0, &recovery ) );
	CHECK( wired_ral_recovery_budget_us( 2000, 1, 1, &recovery ) == 4000 );
	recovery.missing = 1;
	CHECK( wired_ral_recovery_budget_us( 4000, 1, 1, &recovery ) == 8000 );
	recovery.missing = 0;
	recovery.pressure = 3;
	CHECK( wired_ral_recovery_budget_us( 4000, 1, 1, &recovery ) == 8000 );
	CHECK( wired_ral_slot_budget_us( 4000, 1, 1 ) == 8000 );
	wired_ral_frame_t slow = { 0 };
	slow.limiterNs = 1000000;
	slow.backlog = 1;
	CHECK( wired_ral_triple_budget_us( 4000, 1, 1, &slow, 8999999 ) == 8000 );
	CHECK( wired_ral_triple_budget_us( 4000, 1, 1, &slow, 11000000 ) == 18000 );
	CHECK( wired_ral_triple_budget_us( 4000, 1, 1, &slow, 21000000 ) == 20000 );
	CHECK( wired_ral_triple_budget_us( 4000, 1, 1, &slow, 51000000 ) == 8000 );
	CHECK( wired_ral_triple_budget_us( 4000, 1, 1, &slow, 42 ) == 8000 );
	CHECK( !wired_ral_triple_budget_us( 4000, 0, 1, &slow, 11000000 ) );
	CHECK( !wired_ral_triple_budget_us( 4000, 1, 0, &slow, 11000000 ) );
	slow.backlog = 0;
	CHECK( wired_ral_triple_budget_us( 4000, 1, 1, &slow, 11000000 ) == 8000 );
	CHECK( wired_ral_slot_budget_us( 2000, 1, 1 ) == 4000 );
	CHECK( !wired_ral_slot_budget_us( 0, 1, 1 ) );
	CHECK( !wired_ral_slot_budget_us( 4000, 0, 1 ) );
	CHECK( !wired_ral_slot_budget_us( 4000, -1, 1 ) );
	CHECK( wired_ral_window_budget_us( 4000, 1, 1, 1, 1500, 1 ) == 3000 );
	CHECK( wired_ral_window_budget_us( 16000, 1, 1, 1, 1500, 1 ) == 8000 );
	CHECK( wired_ral_window_budget_us( 4000, 1, 1, 1, 4000, 0 ) == 2000 );
	CHECK( wired_ral_window_budget_us( 4000, 1, 1, 1, 3000, 0 ) == 1000 );
	CHECK( !wired_ral_window_budget_us( 4000, 1, 1, 1, 1500, 0 ) );
	CHECK( wired_ral_window_budget_us( 4000, 1, 1, 0, 4000, 0 ) == 500 );
	CHECK( wired_ral_window_budget_us( 16000, 1, 1, 1, 16000, 0 ) == 8000 );
	CHECK( !wired_ral_window_budget_us( 4000, 0, 1, 1, 4000, 0 ) );
	CHECK( !wired_ral_window_budget_us( 4000, 1, 0, 0, 4000, 0 ) );
	CHECK( !wired_ral_window_budget_us( 0, 1, 1, 1, 0, 0 ) );
	CHECK( !wired_ral_window_budget_us( 16667, 1, 1, 0, 16667, 0 ) );
	CHECK( !wired_ral_slot_budget_us( 4000, 1, 0 ) );
	static wired_hitch_trace_t trace;
	wired_hitch_row_t row = {0};
	for ( unsigned i = 1; i <= 9; ++i ) {
		row.index = i;
		row.frame.displayDelayUs = i == 4 ? 3500 : i == 7 ? 5500 : 0;
		row.previous = row.end;
		row.end += (i == 3 ? 8 : i == 4 ? 16 : i == 7 ? 32 : 4) * 1000000;
		wired_hitch_record( &trace, &row );
	}
	CHECK( trace.display.count == 2 && trace.display.maximum == 5500000 && trace.display.total == 9000000 );
	CHECK( trace.thresholds[0] == 3 && trace.thresholds[1] == 2 && trace.thresholds[2] == 1 );
	CHECK( trace.count == 9 && trace.peak.index == 7 && !trace.acquire.count );
	for ( unsigned i = 0; i < trace.count; ++i ) CHECK( trace.rows[i].index == i + 1 );
	while ( row.index < 300 ) {
		++row.index;
		row.previous = row.end;
		row.end += (row.index == 300 ? 68 : 9) * 1000000;
		row.frame.commandNs = row.previous + 100;
		row.frame.renderNs = row.frame.commandNs + (row.index == 290 ? 8000000 : 100);
		row.frame.commandCpuNs = 1;
		row.frame.preRenderCpuNs = 120;
		wired_hitch_record( &trace, &row );
	}
	CHECK( trace.preRender.maximum == 8000000 && trace.preRenderCpu.maximum == 120 );
	CHECK( trace.preRenderOffCpu.total == 8000000 - 120 );
	CHECK( trace.count == 256 && trace.peak.index == 300 && trace.lost > 0 );

	CHECK( test_motion_pacing() == 0 );
	CHECK( test_frame_timeline() == 0 );
	CHECK( test_frame_lead() == 0 );
	CHECK( test_frame_pressure() == 0 );
#ifdef TEST_PRESENT_WORKER
	CHECK( test_present_worker() == 0 );
#endif
	CHECK( test_cadence() == 0 );
	ralPresentationPolicyRequest_t request, requestBefore;
	ralPresentationPolicy_t policy, policyBefore;
	ralPresentationPolicyReceipt_t receipt, receiptBefore, exact;
	ralSwapchainInfo_t swapchain;

	memset( &request, 0x5a, sizeof( request ) ); requestBefore = request;
	CHECK( !Ral_PresentationPolicyRequestFromLegacySwapInterval( 0u, 0u, &request ) );
	CHECK( !memcmp( &request, &requestBefore, sizeof( request ) ) );
	CHECK( Ral_PresentationPolicyRequestFromLegacySwapInterval( 0, 2u, &request ) );
	CHECK( request.intent == RAL_PRESENTATION_INTENT_UNLOCKED
		&& request.allowTearingWhenLate == qtrue
		&& request.preferVrr == qfalse );
	CHECK( Ral_ResolvePresentationPolicy( &request, &policy ) );
	CHECK( Ral_PresentationPolicyValid( &policy ) && policy.preferenceCount == 5u );
	CHECK( policy.preferences[0].mode == RAL_PRESENT_IMMEDIATE
		&& policy.preferences[0].desiredImageCount == 3u );
	CHECK( policy.preferences[1].mode == RAL_PRESENT_MAILBOX
		&& policy.preferences[1].desiredImageCount == 3u );
	CHECK( policy.preferences[4].mode == RAL_PRESENT_FIFO
		&& policy.preferences[4].unboundedImageCount == 4u );

	CHECK( Ral_PresentationPolicyRequestFromLegacySwapInterval( 1, 2u, &request ) );
	CHECK( request.intent == RAL_PRESENTATION_INTENT_SYNCHRONIZED
		&& request.allowTearingWhenLate == qtrue && request.preferVrr == qtrue );
	CHECK( Ral_ResolvePresentationPolicy( &request, &policy ) );
	CHECK( policy.preferenceCount == 2u
		&& policy.preferences[0].mode == RAL_PRESENT_FIFO_RELAXED
		&& policy.preferences[1].mode == RAL_PRESENT_FIFO );

	CHECK( Ral_PresentationPolicyRequestFromLegacySwapInterval( 2, 2u, &request ) );
	CHECK( request.intent == RAL_PRESENTATION_INTENT_LOW_LATENCY_SYNCHRONIZED
		&& request.allowTearingWhenLate == qfalse && request.preferVrr == qtrue );
	CHECK( Ral_ResolvePresentationPolicy( &request, &policy ) );
	CHECK( policy.preferenceCount == 3u
		&& policy.preferences[0].mode == RAL_PRESENT_MAILBOX
		&& policy.preferences[1].mode == RAL_PRESENT_FIFO_LATEST_READY
		&& policy.preferences[2].mode == RAL_PRESENT_FIFO );

	/* WebGPU-shaped safe default: one mandatory FIFO preference, no invented
	 * tearing or mailbox capability. The backend can consume this unchanged. */
	request.intent = RAL_PRESENTATION_INTENT_SYNCHRONIZED;
	request.allowTearingWhenLate = qfalse;
	request.preferVrr = qfalse;
	CHECK( Ral_ResolvePresentationPolicy( &request, &policy ) );
	CHECK( policy.preferenceCount == 1u
		&& policy.preferences[0].mode == RAL_PRESENT_FIFO );

	policyBefore = policy;
	request.schemaVersion++;
	memset( &policy, 0x5a, sizeof( policy ) ); policyBefore = policy;
	CHECK( !Ral_ResolvePresentationPolicy( &request, &policy ) );
	CHECK( !memcmp( &policy, &policyBefore, sizeof( policy ) ) );
	request.schemaVersion = RAL_PRESENTATION_POLICY_SCHEMA_VERSION;
	request.maxFramesInFlight = 2u;
	request.intent = RAL_PRESENTATION_INTENT_LOW_LATENCY_SYNCHRONIZED;
	request.preferVrr = qtrue;
	CHECK( Ral_ResolvePresentationPolicy( &request, &policy ) );

	memset( &swapchain, 0, sizeof( swapchain ) );
	swapchain.generation = 19u;
	swapchain.presentMode = RAL_PRESENT_MAILBOX;
	swapchain.requestedImageCount = 3u;
	swapchain.imageCount = 4u;
	CHECK( Ral_FinalizePresentationPolicy( &policy, &swapchain, &receipt ) );
	CHECK( receipt.presentationGeneration == 19u
		&& receipt.selectedMode == RAL_PRESENT_MAILBOX
		&& receipt.maxFramesInFlight == 2u
		&& receipt.actualImageCount == 4u
		&& receipt.preferVrr == qtrue );
	exact = receipt;
	CHECK( Ral_PresentationPolicyReceiptExact( &receipt, &exact ) );
#define MUTATE(field) do { exact = receipt; exact.field++; \
	CHECK( !Ral_PresentationPolicyReceiptExact( &receipt, &exact ) ); } while ( 0 )
	MUTATE( presentationGeneration ); MUTATE( intent ); MUTATE( selectedMode );
	MUTATE( maxFramesInFlight ); MUTATE( requestedImageCount );
	MUTATE( actualImageCount ); MUTATE( allowTearingWhenLate ); MUTATE( preferVrr );
#undef MUTATE

	memset( &receipt, 0x5a, sizeof( receipt ) ); receiptBefore = receipt;
	swapchain.presentMode = RAL_PRESENT_IMMEDIATE;
	CHECK( !Ral_FinalizePresentationPolicy( &policy, &swapchain, &receipt ) );
	CHECK( !memcmp( &receipt, &receiptBefore, sizeof( receipt ) ) );
	swapchain.presentMode = RAL_PRESENT_FIFO;
	swapchain.imageCount = 1u;
	CHECK( Ral_FinalizePresentationPolicy( &policy, &swapchain, &receipt ) );
	CHECK( receipt.maxFramesInFlight == 1u );

	puts( "RAL presentation policy: PASS" );
	return 0;
}
