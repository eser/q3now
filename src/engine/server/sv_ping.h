// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_SV_PING_H
#define WIRED_SV_PING_H

#include <stdint.h>

// One sample per sent snapshot, shared by in-process and network clients.
// A zeroed slot is unused, -1 is pending, positive values are RTT + 1.
typedef struct {
	uint32_t sequence, sent;
	int encoded;
} wiredPingSlot_t;

typedef struct {
	wiredPingSlot_t slots[PACKET_BACKUP];
	int total, count;
} wiredPingWindow_t;

static inline void wired_ping_sent( wiredPingWindow_t *window, uint32_t sequence, uint32_t now ) {
	wiredPingSlot_t *slot = &window->slots[sequence % PACKET_BACKUP];
	if ( slot->encoded > 0 ) {
		window->total -= slot->encoded - 1;
		window->count--;
	}
	*slot = (wiredPingSlot_t){ sequence, now, -1 };
}

static inline void wired_ping_ack( wiredPingWindow_t *window, uint32_t sequence, uint32_t now ) {
	wiredPingSlot_t *slot = &window->slots[sequence % PACKET_BACKUP];
	if ( slot->encoded != -1 || slot->sequence != sequence ) return;
	uint32_t elapsed = now - slot->sent;
	if ( elapsed > 32766 ) return; // RTT + 1 must fit a signed snapshot stat
	slot->encoded = (int)elapsed + 1;
	window->total += (int)elapsed;
	window->count++;
}

static inline int wired_ping_average( const wiredPingWindow_t *window ) {
	return window->count ? (window->total + window->count / 2) / window->count : WIRED_PING_UNKNOWN;
}

// A transport RTT excludes the delay between server simulation ticks.
// In-process queues have no network clock, so use their actual ACK timings.
static inline int wired_ping_resolve( const wiredPingWindow_t *window, int transportMs ) {
	return transportMs >= 0 && transportMs <= 32766 ? transportMs : wired_ping_average( window );
}
#endif
