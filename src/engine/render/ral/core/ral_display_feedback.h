// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RAL_DISPLAY_FEEDBACK_H
#define WIRED_RAL_DISPLAY_FEEDBACK_H

#include <stdint.h>

/* Native Apple presentation clocks use uptime, unlike the engine clock.
 * Pass durations only. One packed word keeps asynchronous handlers from
 * publishing a time and a duration from different frames. */
static inline uint64_t wired_ral_display_sample( uint64_t requestNs, uint64_t shownNs ) {
	if ( !requestNs || shownNs <= requestNs || shownNs - requestNs > 100000000 )
		return 0;
	return ((shownNs / 1000) << 32) | ((shownNs - requestNs) / 1000);
}

static inline uint32_t wired_ral_display_delay( uint64_t sample, uint64_t nowNs ) {
	/* Unsigned subtraction spans the low-word wrap. Consume each value once. */
	const uint32_t age = (uint32_t)(nowNs / 1000) - (uint32_t)(sample >> 32);
	return age <= 50000 ? (uint32_t)sample & 0x1ffffu : 0;
}

/* Layout: low 32 bits of display time in us, 15-bit request sequence,
 * 17-bit delay. Divide out coalesced callbacks. Reject old receipts,
 * duplicate timestamps and discontinuities instead of counting a stall
 * as a slow GPU. Only the consumer touches previous. */
static inline uint32_t wired_ral_display_cadence( uint64_t previous, uint64_t sample ) {
	if ( !previous || !sample ) return 0;
	const uint32_t count = (uint32_t)((sample >> 17) - (previous >> 17)) & 0x7fffu;
	const uint32_t delta = (uint32_t)(sample >> 32) - (uint32_t)(previous >> 32);
	if ( !count || count > 8 || !delta || delta > 50000 ) return 0;
	return delta / count;
}

/* Advisory only. Ignore out-of-order callbacks and long gaps. The
 * caller still needs an independent GPU progress signal and a deadline. */
static inline int wired_ral_display_behind( uint64_t sample, uint32_t serial, uint64_t nowNs ) {
	const uint32_t outstanding = (serial - (uint32_t)(sample >> 17)) & 0x7fffu;
	return outstanding >= 2 && outstanding <= 8 && wired_ral_display_delay( sample, nowNs ) != 0;
}

/* Limit admission only when recent request-to-display delay already
 * consumes the latency target. A late callback alone cannot block a frame. */
static inline int wired_ral_window_pressure( uint64_t sample, uint32_t serial,
		uint64_t nowNs, uint32_t targetUs ) {
	return targetUs && wired_ral_display_delay( sample, nowNs ) >= targetUs &&
		wired_ral_display_behind( sample, serial, nowNs );
}

/* A zero-time callback retires a request without a display timestamp.
 * Subtract only the observed retirement, never infer that older frames
 * have also retired. Keep it out of the visible cadence estimate. */
static inline int wired_ral_display_pending( uint64_t sample, uint32_t serial, uint64_t nowNs,
        uint64_t retired ) {
    if ( !wired_ral_display_behind( sample, serial, nowNs ) ) return 0;
    const uint32_t outstanding = (serial - (uint32_t)(sample >> 17)) & 0x7fffu;
    return outstanding > 2 || !retired || serial - (uint32_t)retired >= outstanding;
}

/* A burst of nearly simultaneous display receipts means the window
 * compositor has combined requests. Under slot pressure, allow the next
 * render to replace an offscreen picture before borrowing another image.
 * Keep the decision local to the swapchain and require fresh evidence. */
static inline int wired_ral_defer_drawable( uint64_t now, uint64_t lastRequest,
        uint64_t coalesced, uint32_t periodUs, uint64_t waitUs, uint64_t *lastStall ) {
    if ( !periodUs || !lastRequest ) return 0;
    const uint64_t period = (uint64_t)periodUs * 1000;
    /* A long wait already left a gap. Present that frame immediately
     * and absorb the catch-up burst over the next two slot rotations. */
    if ( waitUs >= periodUs ) *lastStall = now;
    if ( !coalesced ) return 0;
    /* At 250 renders/s against 240 requests/s the deficit grows by
     * ~167 us per frame. React before it compounds across slot reuse.
     * Exclude recycling and ignore short fence polling overhead. */
    return now - coalesced < 6 * period && now - lastRequest < period * 3 / 2
        && ((waitUs >= 100 && waitUs >= periodUs / 32)
            || (*lastStall && now - *lastStall < 4 * period));
}

#ifdef __APPLE__
#include <time.h>
static inline void wired_ral_publish_display( uint64_t *slot, uint32_t id, uint64_t requestNs, uint64_t shownNs ) {
	const uint64_t sample = wired_ral_display_sample( requestNs, shownNs );
	if ( sample ) __atomic_store_n( slot, sample | ((uint64_t)(id & 0x7fffu) << 17), __ATOMIC_RELAXED );
}

static inline uint32_t wired_ral_take_display( uint64_t *slot, uint64_t *previous, uint32_t *cadenceUs ) {
	const uint64_t sample = __atomic_exchange_n( slot, 0, __ATOMIC_RELAXED );
	const uint32_t delay = sample ? wired_ral_display_delay( sample, clock_gettime_nsec_np( CLOCK_UPTIME_RAW ) ) : 0;
	*cadenceUs = delay ? wired_ral_display_cadence( *previous, sample ) : 0;
	if ( sample ) *previous = delay ? sample : 0;
	return delay;
}
#endif
#endif
