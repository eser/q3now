// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_CLIENT_FRAME_RATE_H
#define WIRED_CLIENT_FRAME_RATE_H

#include <stdint.h>

#define WIRED_FPS_BUCKETS 4
#define WIRED_FPS_BUCKET_US 250000

typedef struct {
	int64_t previous, elapsed[WIRED_FPS_BUCKETS];
	unsigned frames[WIRED_FPS_BUCKETS], next;
	int initialized, fps, pending;
} wiredFrameRate_t;

/* Measure elapsed time over four quarter-second buckets. Count complete
 * intervals, including stalls and overshoot at each bucket boundary.
 * Only the HUD/console display is filtered, never the limiter or traces. */
static inline void wired_frame_rate_sample( wiredFrameRate_t *rate, int64_t nowUsec ) {
	if ( !rate->initialized || nowUsec < rate->previous ) {
		const wiredFrameRate_t reset = { 0 };
		*rate = reset;
		rate->previous = nowUsec;
		rate->initialized = 1;
		return;
	}
	const unsigned slot = rate->next;
	rate->elapsed[slot] += nowUsec - rate->previous;
	rate->previous = nowUsec;
	++rate->frames[slot];
	if ( rate->elapsed[slot] < WIRED_FPS_BUCKET_US ) return;

	int64_t elapsed = 0, frames = 0;
	for ( unsigned i = 0; i < WIRED_FPS_BUCKETS; ++i ) {
		elapsed += rate->elapsed[i];
		frames += rate->frames[i];
	}
	const int measured = (int)((1000000LL * frames + elapsed / 2) / elapsed);
	/* Confirm a one-FPS rounding change at the next update. Larger
	 * changes are visible immediately, regardless of the configured cap. */
	const int delta = measured - rate->fps;
	if ( !rate->fps || delta < -1 || delta > 1 || rate->pending == measured )
		rate->fps = measured;
	rate->pending = measured;
	rate->next = (slot + 1) % WIRED_FPS_BUCKETS;
	rate->elapsed[rate->next] = 0;
	rate->frames[rate->next] = 0;
}

#endif
