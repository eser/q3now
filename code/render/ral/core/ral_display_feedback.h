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
