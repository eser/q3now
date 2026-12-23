// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "../src/engine/qcommon/q_shared.h"
#include "../src/engine/qcommon/qcommon.h"
#include "../src/engine/qcommon/wired/protocol.h"
#include "../src/engine/server/sv_ping.h"

#define CHECK(x) do { if (!(x)) { fprintf(stderr, "Failed: %s\n", #x); return 1; } } while (0)

int main( void ) {
	wiredPingWindow_t w = { 0 };
	wired_ping_ack( &w, 0, 3 );
	CHECK( wired_ping_average( &w ) == WIRED_PING_UNKNOWN );
	wired_ping_sent( &w, 0, 0 );
	wired_ping_ack( &w, 0, 0 );
	wired_ping_ack( &w, 0, 12 );
	CHECK( wired_ping_average( &w ) == 0 && w.count == 1 );

	wired_ping_sent( &w, 1, 50 );
	wired_ping_sent( &w, 2, 55 );
	wired_ping_ack( &w, 2, 65 );
	wired_ping_ack( &w, 1, 70 );
	CHECK( wired_ping_average( &w ) == 10 );
	CHECK( wired_ping_resolve( &w, -1 ) == 10 );
	CHECK( wired_ping_resolve( &w, 0 ) == 0 );
	CHECK( wired_ping_resolve( &w, 23 ) == 23 );
	for ( int i = 0; i < PACKET_BACKUP; ++i )
		wired_ping_sent( &w, PACKET_BACKUP + i, 100 );
	wired_ping_ack( &w, 1, 101 );
	wired_ping_ack( &w, PACKET_BACKUP * 2, 102 );
	CHECK( wired_ping_average( &w ) == WIRED_PING_UNKNOWN );
	wired_ping_sent( &w, UINT32_MAX, UINT32_MAX - 2 );
	wired_ping_ack( &w, UINT32_MAX, 4 );
	CHECK( wired_ping_average( &w ) == 7 );
	puts( "PASS snapshot ping: missing, zero, duplicate, reordered, expired, wrap" );
	return 0;
}
