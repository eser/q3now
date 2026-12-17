// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_FRAME_LIMITER_H
#define WIRED_FRAME_LIMITER_H

/* SV_SendQueuedPackets returns INT_MAX when no packet is scheduled.
 * Compare in milliseconds before multiplying to keep that sentinel safe. */
static inline int wired_frame_packet_wait_us( int remaining, int packetMs ) {
	if ( packetMs <= 0 ) return 0;
	return packetMs <= remaining / 1000 ? packetMs * 1000 : remaining;
}

#define WIRED_FRAME_SPIN_US 300

/* Reserve the precision tail once, then bound the interval between input polls. */
static inline int wired_frame_sleep_us( int remaining, int maxSleep, int reserve ) {
	if ( remaining <= reserve ) return 0;
	remaining -= reserve;
	return remaining < maxSleep ? remaining : maxSleep;
}

/* Follow scheduler overshoot quickly, decay by one microsecond per
 * completed sleep. An early packet wakeup is not a timer sample. */
static inline int wired_frame_reserve_us( int reserve, int overshoot ) {
	if ( overshoot < 0 ) return reserve;
	if ( overshoot >= WIRED_FRAME_SPIN_US - 40 ) return WIRED_FRAME_SPIN_US;
	if ( overshoot + 40 >= reserve ) return overshoot + 40;
	return reserve > 90 ? reserve - 1 : 90;
}

#endif
