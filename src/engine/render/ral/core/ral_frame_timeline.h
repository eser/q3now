// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RAL_FRAME_TIMELINE_H
#define WIRED_RAL_FRAME_TIMELINE_H

#include <stdint.h>
#include <string.h>

/* Main-thread timestamps in one monotonic clock domain. Zero means that
 * stage was skipped. EndFrame can return before asynchronous presentation. */
typedef struct {
	uint64_t id, limiterNs, inputNs, commandNs, renderNs, submitNs, presentNs, endNs;
	int backlog; /* -1 unavailable, 0 free, 1 older GPU work outstanding */
	int deferredUs, admissionUs;
	int replaceable; /* only an unchanged gameplay command may yield its image */
	uint64_t predictedRequestNs, predictedDisplayNs;
	uint32_t displayDelayUs; /* completed older request, zero if absent */
	uint64_t slotBeginNs, slotReadyNs, slotEndNs, acquireBeginNs, acquireEndNs;
	/* Optional hitch diagnostics. Thread CPU is a duration, not a wall timestamp. */
	uint64_t sendEndNs, gameTimeEndNs, screenNs, commandCpuNs, preRenderCpuNs;
} wired_ral_frame_t;

typedef struct {
	int periodUs, leadUs, displayUs, missing, pressure, cadenceUs, extraUs;
} wired_ral_deadline_t;

#define WIRED_FRAME_HISTORY 128
typedef struct {
	uint64_t serial;
	wired_ral_deadline_t deadline;
	wired_ral_frame_t frames[WIRED_FRAME_HISTORY];
} wired_ral_frame_timeline_t;

static inline wired_ral_frame_t *wired_ral_open_frame( wired_ral_frame_timeline_t *t,
		uint64_t now, int backlog ) {
	uint64_t id = ++t->serial;
	wired_ral_frame_t *f = &t->frames[id % WIRED_FRAME_HISTORY];
	memset( f, 0, sizeof(*f) );
	f->id = id;
	f->limiterNs = now;
	f->backlog = backlog;
	return f;
}

static inline wired_ral_frame_t *wired_ral_find_frame( wired_ral_frame_timeline_t *t,
		uint64_t id ) {
	wired_ral_frame_t *f = &t->frames[id % WIRED_FRAME_HISTORY];
	return id && f->id == id ? f : 0;
}

/* Do not repay a missed deadline by submitting a burst into a full queue.
 * Never raise a normal frame's target or introduce a GPU wait. */
static inline int wired_ral_frame_interval_us( int requested, int period, int backlog ) {
	return backlog > 0 && requested < period ? period : requested;
}

/* Bound the extra time before input by the requested period. The actual
 * delay follows slot readiness, so a faster GPU never has to spend the
 * budget. Stop polling on a missing signal or an uncapped frame. */
static inline int wired_ral_slot_budget_us( int period, int backlog, int interactive ) {
	if ( !interactive || backlog <= 0 || period < 1000 || period > 16000 ) return 0;
	return period < 4000 ? 2 * period : 8000;
}

/* A three-image surface can accept another scene even when both tracked
 * submissions are still running. If the previous busy frame lasted at least
 * the normal poll budget, allow up to one more measured interval before input.
 * Slot readiness still ends the poll immediately. */
static inline int wired_ral_triple_budget_us( int period, int busy, int enabled,
		const wired_ral_frame_t *previous, uint64_t nowNs ) {
	const int normal = wired_ral_slot_budget_us( period, busy, enabled );
	if ( !normal || !previous || previous->backlog <= 0 || nowNs <= previous->limiterNs )
		return normal;
	const uint64_t elapsed = ( nowNs - previous->limiterNs ) / 1000;
	if ( elapsed < (uint64_t)normal || elapsed >= 50000 ) return normal;
	return elapsed >= (uint64_t)(20000 - normal) ? 20000 : normal + (int)elapsed;
}

/* A borrowed Metal drawable can cover most of a period. Vulkan only
 * needs a short lead on the previous submission. Both deadlines include
 * time already spent rendering and never exceed the existing poll cap. */
static inline int wired_ral_window_budget_us( int period, int busy, int enabled,
		int metal, int requested, int lowLatency ) {
	const int cap = wired_ral_slot_budget_us( period, busy, enabled );
	if ( !cap ) return 0;
	/* The limiter carries overshoot into the next request. Spend it
	 * against the Metal poll before extending another frame. */
	const int debt = requested < period ? period - requested : 0;
	int lead = period / 8;
	if ( metal ) lead = lowLatency ? 3 * period / 4 : period / 2 - debt;
	if ( lead <= 0 ) return 0;
	return lead < cap ? lead : cap;
}

/* A transient late slot should not consume another full period before
 * input. Keep the deeper wait for sustained GPU pressure or stale timing.
 * This only limits polling. Submission still owns resource safety. */
static inline int wired_ral_recovery_budget_us( int period, int backlog, int interactive,
		const wired_ral_deadline_t *d ) {
	const int budget = wired_ral_slot_budget_us( period, backlog, interactive );
	if ( !budget || !d || d->periodUs != period || !d->displayUs || d->missing ||
			d->pressure >= 3 || d->displayUs > 2 * period ) return budget;
	return period / 2;
}

/* Predict the CPU handoff, not scanout. The previous request establishes
 * cadence. Low-pass input-to-request work, slew-limiting any change to
 * 1/64 period. Only spend existing catch-up credit, never borrow from a
 * future frame or introduce an extra wait when the GPU is saturated. */
static inline int wired_ral_plan_interval( wired_ral_deadline_t *d,
		const wired_ral_frame_t *prev, wired_ral_frame_t *frame, int requested, int period ) {
	const uint64_t ns = period > 0 ? (uint64_t)period * 1000 : 0;
	frame->predictedRequestNs = frame->predictedDisplayNs = 0;
	if ( !ns || frame->backlog < 0 || d->periodUs != period || !prev ||
			!prev->inputNs || prev->presentNs <= prev->inputNs ||
			prev->presentNs > prev->endNs || prev->endNs > frame->limiterNs ||
			frame->limiterNs - prev->inputNs > 2 * ns ) {
		d->periodUs = period;
		d->leadUs = d->displayUs = d->missing = d->pressure = d->cadenceUs = d->extraUs = 0;
		return wired_ral_frame_interval_us( requested, period, frame->backlog );
	}
	const int cost = (int)((prev->presentNs - prev->inputNs) / 1000);
	if ( !d->leadUs ) d->leadUs = cost;
	const int delta = (cost - d->leadUs) / 8;
	const int step = period / 64;
	d->leadUs += delta < -step ? -step : delta > step ? step : delta;
	frame->predictedRequestNs = prev->presentNs + ns;
	/* Estimate the presentation tail in durations only. Never mix the OS
	 * display clock with the client clock. Missing receipts expire so a
	 * stalled or replaced swapchain cannot keep affecting admission. */
	int displaySlip = 0;
	if ( frame->displayDelayUs && frame->displayDelayUs <= 100000 ) {
		const int delay = (int)frame->displayDelayUs;
		if ( !d->displayUs ) d->displayUs = delay;
		displaySlip = delay - d->displayUs;
		d->displayUs += displaySlip / 8;
		d->missing = 0;
	} else if ( d->displayUs && ++d->missing >= 4 ) {
		d->displayUs = 0;
	}
	if ( d->displayUs )
		frame->predictedDisplayNs = frame->predictedRequestNs + (uint64_t)d->displayUs * 1000;
	/* A long compositor tail alone must not throttle an idle GPU. */
	if ( frame->backlog && d->displayUs > period ) {
		if ( d->pressure < 8 ) ++d->pressure;
	} else if ( d->pressure ) --d->pressure;
	if ( !frame->backlog || requested >= period ) return requested;

	/* A late handoff leaves less room for recovery. Keep the tolerance
	 * between zero and 1/16 period even after a very fast frame. */
	/* After a stall the predicted lead can exceed a full period. */
	if ( d->leadUs >= period ) return period;
	const uint64_t admission = frame->predictedRequestNs - (uint64_t)d->leadUs * 1000;
	const int slip = (int)((admission - prev->inputNs) / 1000) - period;
	/* Suppress bursts when presentation falls behind. Don't turn a fast
	 * callback into extra credit beyond the existing recovery budget. */
	int credit = period / 32 - slip;
	if ( displaySlip > 0 ) credit -= displaySlip / 4;
	if ( credit < 0 ) credit = 0;
	if ( credit > period / 16 ) credit = period / 16;
	return requested < period - credit ? period - credit : requested;
}

/* Feed measured display cadence into the existing packet-aware limiter.
 * No second wait after event processing. While both slots stay occupied,
 * let the GPU drain a small fraction of a frame. Retire that allowance as
 * the queue clears, even if the display callbacks stop arriving. */
static inline int wired_ral_admit_interval( wired_ral_deadline_t *d,
		wired_ral_frame_t *frame, int paced, uint32_t cadenceUs, int interactive ) {
	const int period = d->periodUs;
	frame->admissionUs = 0;
	if ( !interactive || period < 1000 || period > 16000 || !d->displayUs ||
			!frame->predictedDisplayNs || frame->backlog < 0 ) {
		d->cadenceUs = d->extraUs = 0;
		return paced;
	}
	if ( cadenceUs >= (uint32_t)period / 2 && cadenceUs <= (uint32_t)period * 2 ) {
		if ( !d->cadenceUs ) d->cadenceUs = period;
		d->cadenceUs += ((int)cadenceUs - d->cadenceUs) / 16;
	}
	const int step = period / 64;
	int desired = 0;
	if ( d->cadenceUs && d->pressure >= 3 && d->displayUs > period ) {
		desired = d->cadenceUs - period + (frame->backlog ? 2 * step : -2 * step);
		// Stay below the two-period discontinuity threshold even when
		// the GPU slows down under sustained thermal pressure.
		const int ceiling = 3 * period / 4;
		if ( desired > ceiling ) desired = ceiling;
		if ( desired < 0 ) desired = 0;
	}
	int delta = desired - d->extraUs;
	d->extraUs += delta < -step ? -step : delta > step ? step : delta;
	if ( d->extraUs && paced < period + d->extraUs )
		frame->admissionUs = period + d->extraUs - paced;
	return paced + frame->admissionUs;
}

#endif
