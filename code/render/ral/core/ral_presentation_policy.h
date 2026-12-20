// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RAL_PRESENTATION_POLICY_H
#define WIRED_RAL_PRESENTATION_POLICY_H

#include "ral_swapchain.h"

#ifdef __cplusplus
extern "C" {
#endif

/* Single producer, one immutable in-flight present. Poll before borrowing
 * an image. While busy, keep rendering into the offscreen target, replacing
 * its contents. When ready, use only the latest render, never replay a FIFO.
 * The backend must provide an independently synchronized present queue. */
typedef struct wired_ral_present_worker_s wired_ral_present_worker_t;
typedef ralResult_t (*wired_ral_present_fn)( ralBackend_t *, const ralPresentInfo_t * );
wired_ral_present_worker_t *wired_ral_present_start( ralBackend_t *, wired_ral_present_fn );
qboolean wired_ral_present_send( wired_ral_present_worker_t *, const ralPresentInfo_t * );
qboolean wired_ral_present_poll( wired_ral_present_worker_t *, qboolean wait, ralResult_t *result );
void wired_ral_present_drain( wired_ral_present_worker_t * );
void wired_ral_present_stop( wired_ral_present_worker_t * );

/* Use completed samples only. Request pacing after two consecutive stalls
 * relative to GPU work or the target frame interval. Six quiet samples avoid toggling at the threshold.
 * Acquisition and queue delay can overlap, so use the larger interval. */
typedef struct {
	unsigned congested;
	unsigned quiet;
	uint32_t waitUs;
	qboolean limited;
} wired_ral_frame_pressure_t;

static inline void wired_ral_frame_pressure_sample( wired_ral_frame_pressure_t *state,
		uint64_t referenceNs, uint64_t queueNs, uint64_t acquireNs ) {
	if ( !referenceNs ) return;
	const uint64_t delay = queueNs > acquireNs ? queueNs : acquireNs;
	/* Bound the wait on the predecessor to one interval, at most 4 ms.
	 * A queued third of an interval already consumes much of the input
	 * budget. Keep separate entry and exit thresholds to avoid flapping. */
	state->waitUs = referenceNs >= 4000000 ? 4000u : (uint32_t)( referenceNs / 1000 );
	if ( delay >= 1000000 && delay >= referenceNs / 3 ) {
		state->quiet = 0;
		if ( state->congested < 2 ) ++state->congested;
		if ( state->congested == 2 ) state->limited = qtrue;
	} else {
		state->congested = 0;
		if ( delay < 500000 || delay < referenceNs / 6 ) {
			if ( state->quiet < 6 ) ++state->quiet;
			if ( state->quiet == 6 ) state->limited = qfalse;
		} else state->quiet = 0;
	}
}

/* Under sustained GPU load, leave CPU preparation and overlapping tile work
 * ahead of completion. This is an offset from submission, not an extra sleep.
 * The client still bounds admission and samples input after it returns. */
static inline uint32_t wired_ral_gpu_lead_offset_us( uint64_t executionNs, uint64_t queueNs ) {
	if ( executionNs < 4000000 || executionNs > 30000000 || queueNs < 1000000 ) return 0;
	const uint64_t offset = executionNs * 3 / 4000;
	return offset > 8000 ? 8000u : (uint32_t)offset;
}

/* A single stall must not move the next input deadline. Follow sustained
 * pressure, then release the lead immediately when queueing subsides. */
static inline uint32_t wired_ral_filtered_lead_us( uint32_t previousUs,
		uint32_t offsetUs, const wired_ral_frame_pressure_t *pressure ) {
	if ( !offsetUs || !pressure->limited ) return 0;
	return ( 3u * previousUs + offsetUs ) / 4u;
}

/* Double buffering already bounds the producer. A second wait there
 * increased tail latency in the windowed presentation benchmark. */
static inline qboolean wired_ral_frame_pressure_limit( const wired_ral_frame_pressure_t *state,
		uint32_t imageCount, qboolean synchronizedDisplay ) {
	return state->limited && imageCount > 2 && !synchronizedDisplay ? qtrue : qfalse;
}

/* Fence-based fallback for backends without continuous GPU timestamps.
 * Use the target interval so turning profiling on cannot change pacing.
 * Count both portions of a slot wait, even if we moved most of it before
 * input sampling. Otherwise the controller switches itself off under load. */
typedef struct {
	wired_ral_frame_pressure_t pressure;
	uint64_t generation;
	uint32_t periodUs;
	uint64_t earlyWaitUs;
} wired_ral_frame_lead_t;

static inline uint32_t wired_ral_frame_lead_budget_us( wired_ral_frame_lead_t *lead,
		uint64_t generation, uint32_t periodUs, uint32_t imageCount,
		uint64_t slotUs, uint64_t acquireUs ) {
	if ( generation != lead->generation || periodUs != lead->periodUs || !periodUs ) {
		lead->pressure.congested = lead->pressure.quiet = lead->pressure.waitUs = 0;
		lead->pressure.limited = qfalse;
		lead->earlyWaitUs = 0;
		lead->generation = generation;
		lead->periodUs = periodUs;
		return 0;
	}
	wired_ral_frame_pressure_sample( &lead->pressure, (uint64_t)periodUs * 1000,
		( slotUs + lead->earlyWaitUs ) * 1000, acquireUs * 1000 );
	lead->earlyWaitUs = 0;
	if ( !wired_ral_frame_pressure_limit( &lead->pressure, imageCount, qfalse ) )
		return 0;
	/* Never wait on the current submission. A timeout leaves slot reuse
	 * responsible for the remaining wait and for resetting the fence. */
	return lead->pressure.waitUs;
}

/* A zero rate presents every render. Otherwise select the current frame
 * before borrowing a drawable. Superseded offscreen frames are never queued. */
typedef struct {
	uint64_t generation;
	uint64_t lastUs;
	uint32_t hz;
	uint32_t phase;
} ralPresentCadence_t;

qboolean wired_ral_present_due( ralPresentCadence_t *clock, uint64_t generation,
	uint64_t nowUs, uint32_t hz );

#define RAL_PRESENTATION_POLICY_SCHEMA_VERSION 1u
#define RAL_PRESENTATION_POLICY_MAX_PREFERENCES 5u

typedef enum {
	RAL_PRESENTATION_INTENT_UNLOCKED = 0,
	RAL_PRESENTATION_INTENT_SYNCHRONIZED,
	RAL_PRESENTATION_INTENT_LOW_LATENCY_SYNCHRONIZED
} ralPresentationIntent_t;

typedef struct {
	uint32_t schemaVersion;
	ralPresentationIntent_t intent;
	uint32_t maxFramesInFlight;
	qboolean allowTearingWhenLate;
	qboolean preferVrr;
} ralPresentationPolicyRequest_t;

typedef struct {
	uint32_t schemaVersion;
	ralPresentationIntent_t intent;
	uint32_t maxFramesInFlight;
	qboolean allowTearingWhenLate;
	qboolean preferVrr;
	uint32_t preferenceCount;
	ralPresentPreference_t preferences[RAL_PRESENTATION_POLICY_MAX_PREFERENCES];
} ralPresentationPolicy_t;

typedef struct {
	uint32_t schemaVersion;
	uint64_t presentationGeneration;
	ralPresentationIntent_t intent;
	ralPresentMode_t selectedMode;
	uint32_t maxFramesInFlight;
	uint32_t requestedImageCount;
	uint32_t actualImageCount;
	qboolean allowTearingWhenLate;
	qboolean preferVrr;
} ralPresentationPolicyReceipt_t;

qboolean Ral_PresentationPolicyRequestFromLegacySwapInterval(
	int swapInterval, uint32_t maxFramesInFlight,
	ralPresentationPolicyRequest_t *outRequest );
qboolean Ral_ResolvePresentationPolicy(
	const ralPresentationPolicyRequest_t *request,
	ralPresentationPolicy_t *outPolicy );
qboolean Ral_PresentationPolicyValid( const ralPresentationPolicy_t *policy );
qboolean Ral_FinalizePresentationPolicy(
	const ralPresentationPolicy_t *policy,
	const ralSwapchainInfo_t *swapchain,
	ralPresentationPolicyReceipt_t *outReceipt );
qboolean Ral_PresentationPolicyReceiptValid(
	const ralPresentationPolicyReceipt_t *receipt );
qboolean Ral_PresentationPolicyReceiptExact(
	const ralPresentationPolicyReceipt_t *a,
	const ralPresentationPolicyReceipt_t *b );

#ifdef __cplusplus
}
#endif

#endif
