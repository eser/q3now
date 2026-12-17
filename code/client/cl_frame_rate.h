// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_CLIENT_FRAME_RATE_H
#define WIRED_CLIENT_FRAME_RATE_H

#include <stdint.h>

#define WIRED_FPS_INTERVALS 4

typedef struct {
	int64_t starts[WIRED_FPS_INTERVALS];
	int64_t previous;
	unsigned next, count;
	int fps;
} wiredFrameRate_t;

/* Sample once per client frame, including frames without a HUD. A real stall
 * stays in the four-interval window. Never sample individual draw calls. */
static inline void wired_frame_rate_sample( wiredFrameRate_t *rate, int64_t nowUsec ) {
	if ( rate->count && nowUsec < rate->previous ) {
		rate->count = rate->next = 0;
		rate->fps = 0;
	}
	if ( rate->count ) {
		const unsigned oldest = rate->count == WIRED_FPS_INTERVALS ? rate->next : 0;
		const int64_t elapsed = nowUsec - rate->starts[oldest];
		if ( elapsed > 0 )
			rate->fps = (int)((1000000LL * rate->count + elapsed / 2) / elapsed);
	}
	rate->previous = rate->starts[rate->next] = nowUsec;
	rate->next = (rate->next + 1) % WIRED_FPS_INTERVALS;
	if ( rate->count < WIRED_FPS_INTERVALS ) rate->count++;
}

#endif
