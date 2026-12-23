// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_CL_MOTION_PACING_H
#define WIRED_CL_MOTION_PACING_H

#include <stdint.h>

/* Regular low-rate pointer reports can repeatedly miss the same frame.
 * Slew the existing limiter toward the report, without synthesizing a
 * delta or changing the timestamp used for latency measurement. */
typedef struct {
	uint64_t previousNs;
	int period, spacing, due, shift, phase, grace, locked;
	int drift, sinceStep, cycle, advance, early;
	int sampleOffsetUs, pendingUs;
} wired_motion_clock_t;

/* The faster release point is for latency-sensitive edges where the
 * renderer can tolerate a shorter interval. Both share one carry cap. */
static inline int wired_input_wake_budget( int period, int interval, int carry, int fastRelease ) {
	if ( period < 2000 || period > 10000 || interval > period * 7 / 4 ) return 0;
	const int minimum = fastRelease ? period * 2 / 5 : period / 2;
	const int available = period * 3 / 4 - carry;
	if ( interval <= minimum || available <= 0 ) return 0;
	return interval - minimum < available ? interval - minimum : available;
}

/* Allow a press to use the 40% floor only when the filtered CPU
 * handoff fits inside it with 5% of a period to spare. Admission
 * resets the estimate to zero on stale or missing frame history. */
static inline int wired_vulkan_press_fast( int period, int leadUs, int ready ) {
	return ready && period >= 2000 && period <= 10000 &&
		leadUs > 0 && leadUs <= period * 7 / 20;
}

/* The first movement after a pause has no forecast to align to. Give
 * it the button budget once, retaining the normal floor during a stream. */
static inline int wired_motion_resume( uint64_t frame, uint64_t last, int period ) {
	return period > 0 && last && frame > last && frame - last > (uint64_t)(100000 / period);
}

/* Repay an early release in small steps. The regular limiter already
 * included the entire advance in requested. Carry only the unused part. */
static inline int wired_input_repay( int period, int requested, int *carry, int due ) {
	const int total = requested + *carry;
	/* A button between two predictable reports can advance a frame far
	 * enough to sample just before the next report. Divide the advance
	 * over the remaining intervals so that report need not wake a second
	 * short frame. Never add more than a fifth of a period in one step. */
	int step = period / 10;
	if ( due > 0 && total > period ) {
		const int share = ( total - period ) / due;
		if ( share > step ) step = share < period / 5 ? share : period / 5;
	}
	const int limit = period + step;
	const int excess = total > limit ? total - limit : 0;
	*carry = excess < period * 3 / 4 ? excess : period * 3 / 4;
	return total - *carry;
}

/* A small advance on a regular report otherwise lengthens just the
 * next frame. Spread it over the intervening frames and leave the
 * predicted sample itself free of repayment. Larger advances retain
 * the bounded recovery path, as do unlocked and interrupted streams. */
static inline int wired_motion_repay( int period, int requested, int *carry, int due,
		int intervals, int spread ) {
	const int debt = requested - period + *carry;
	const int limit = spread ? period * 3 / 4 : period / 10;
	if ( intervals >= 2 && debt > 0 && debt <= limit ) {
		const int payment = ( debt + intervals - 1 ) / intervals;
		/* Apply the step limit to each payment. A longer gap can absorb
		 * a larger advance without increasing the maximum interval. */
		if ( payment <= period / 10 ) {
			*carry = debt - payment;
			return period + payment;
		}
	}
	return wired_input_repay( period, requested, carry, due );
}

/* Track recurring changes of report phase modulo the frame period.
 * Ignore small timestamp noise. A recurring late step can also land
 * one frame earlier, so poll at both candidate deadlines. */
static inline int wired_motion_forecast( wired_motion_clock_t *m, int error ) {
	const int period = m->period;
	const int deviation = m->drift + error;
	if ( m->sinceStep < 256 ) ++m->sinceStep;
	if ( deviation > period / 7 && deviation < period / 2 ) {
		m->cycle = m->advance && m->sinceStep >= 4 && m->sinceStep < 256 ? m->sinceStep : 0;
		m->advance = deviation;
		m->sinceStep = m->drift = 0;
	} else if ( deviation < -period / 7 || deviation >= period / 2 ||
			(m->cycle && m->sinceStep >= m->cycle) ) {
		m->cycle = m->advance = m->sinceStep = m->drift = 0;
	} else {
		m->drift = deviation * 3 / 4;
	}
	return m->cycle == m->sinceStep + 1 ? m->advance : 0;
}

static inline int wired_motion_interval( wired_motion_clock_t *m, int period,
		int requested, int enabled, uint64_t eventNs, int ageUs ) {
	m->grace = 0;
	if ( !enabled || period < 2000 || period > 10000 ||
			requested < period / 2 || requested > period * 3 / 2 || m->period != period ) {
		const wired_motion_clock_t reset = { 0 };
		*m = reset;
		m->period = period;
		return requested;
	}
	if ( eventNs ) {
		const uint64_t gap = eventNs > m->previousNs ? (eventNs - m->previousNs) / 1000 : 0;
		/* After a brief pause, try the last stable spacing once. The idle
		 * interval is not a report interval or a phase-drift observation. */
		const int resume = gap > 100000 && gap <= 500000 && m->locked && m->spacing >= 3;
		const int frames = resume ? m->spacing :
			gap <= 100000 ? ((int)gap + period / 2) / period : 0;
		const int error = frames && !resume ? (int)gap - frames * period : 0;
		if ( resume ) m->cycle = m->advance = m->sinceStep = m->drift = 0;
		m->due = m->shift = m->early = 0;
		/* A single motion or a stream sampled every frame must not change pacing. */
		/* One report may move into the adjacent frame. Keep the established
		 * cadence for that report, but unlock if the change persists. */
		const int adjacent = m->locked && (frames == m->spacing - 1 || frames == m->spacing + 1);
		const int acquire = !m->spacing && ageUs > period / 2;
		if ( m->previousNs && frames >= 3 && ( frames == m->spacing || adjacent || acquire ) &&
				error >= -period * 2 / 5 && error <= period * 2 / 5 && ageUs >= 0 && ageUs <= period * 2 ) {
			/* The default polling window opens just before arrival.
			 * Input wake can instead target a small positive offset. */
			const int advance = wired_motion_forecast( m, error );
			/* The queued repayment also moves the next sample. Account
			 * for the part due before that report, not future periods. */
			const int horizon = (frames - 1) * (period / 10);
			const int pending = m->pendingUs < horizon ? m->pendingUs : horizon;
			int correction = period - requested - ageUs - period / 32 + advance +
				m->sampleOffsetUs - pending;
			m->due = acquire ? frames : m->spacing;
			m->locked = !adjacent && !acquire && !resume;
			m->early = advance && m->due > 3;
			if ( correction < -period / 2 ) {
				correction += period;
				--m->due;
			}
			/* Bound total phase movement. Do not accumulate FPS credit. */
			if ( m->phase + correction < -period ) {
				correction += period;
				--m->due;
			} else if ( m->phase + correction > period ) {
				correction -= period;
				++m->due;
			}
			m->shift = correction;
		} else {
			m->locked = m->cycle = m->advance = m->sinceStep = m->drift = 0;
		}
		m->previousNs = eventNs;
		if ( !adjacent ) m->spacing = frames;
	}
	if ( !m->due ) return requested;
	const int limit = period / 10;
	/* Spread the correction over the available frames. Leave the last
	 * frame at its nominal duration when polling two possible slots. */
	const int slots = m->due - (m->early && m->due > 1);
	const int share = m->shift / slots;
	const int step = share < -limit ? -limit : share > limit ? limit : share;
	m->phase += step;
	m->shift -= step;
	--m->due;
	if ( !m->shift && ( !m->due || (m->early && m->due == 1) ) ) {
		/* Wake mode already samples after the expected arrival. Limit the
		 * extra wait on a missed prediction, especially when motion stops. */
		m->grace = m->early ? period / 6 : m->sampleOffsetUs ? period / 8 :
			period < 4500 ? period / 3 : 1500;
	}
	return requested + step;
}
#endif
