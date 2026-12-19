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
} wired_motion_clock_t;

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
		const int frames = gap <= 100000 ? ((int)gap + period / 2) / period : 0;
		const int error = frames ? (int)gap - frames * period : 0;
		m->due = m->shift = m->early = 0;
		/* A single motion or a stream sampled every frame must not change pacing. */
		/* One report may move into the adjacent frame. Keep the established
		 * cadence for that report, but unlock if the change persists. */
		const int adjacent = m->locked && (frames == m->spacing - 1 || frames == m->spacing + 1);
		const int acquire = !m->spacing && ageUs > period / 2;
		if ( m->previousNs && frames >= 3 && ( frames == m->spacing || adjacent || acquire ) &&
				error >= -period * 2 / 5 && error <= period * 2 / 5 && ageUs >= 0 && ageUs <= period * 2 ) {
			/* Open the polling window just before the expected arrival.
			 * The limiter already corrects previous overshoot in requested. */
			const int advance = wired_motion_forecast( m, error );
			int correction = period - requested - ageUs - period / 32 + advance;
			m->due = acquire ? frames : m->spacing;
			m->locked = !adjacent && !acquire;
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
	if ( !m->shift && ( !m->due || (m->early && m->due == 1) ) )
		m->grace = m->early ? period / 6 : period < 4500 ? period / 3 : 1500;
	return requested + step;
}
#endif
