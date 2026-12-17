// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "cl_frame_rate.h"
#include <stdio.h>

#define CHECK(x) do { if ( !(x) ) { fprintf( stderr, "FAIL line %d: %s\n", __LINE__, #x ); return 1; } } while ( 0 )

int main( void ) {
	wiredFrameRate_t rate = { 0 };
	int64_t now = 0;
	wired_frame_rate_sample( &rate, now );
	CHECK( rate.fps == 0 );
	for ( int i = 0; i < 180; i++ ) {
		now += 8333;
		wired_frame_rate_sample( &rate, now );
	}
	CHECK( rate.fps == 120 );

	/* A 100 ms stall must appear until the last affected interval retires. */
	now += 100000;
	wired_frame_rate_sample( &rate, now );
	CHECK( rate.fps == 32 );
	for ( int i = 0; i < 3; i++ ) {
		now += 8333;
		wired_frame_rate_sample( &rate, now );
		CHECK( rate.fps == 32 );
	}
	wired_frame_rate_sample( &rate, now + 8333 );
	CHECK( rate.fps == 120 );

	wired_frame_rate_sample( &rate, 0 );
	CHECK( rate.fps == 0 );
	wired_frame_rate_sample( &rate, 0 );
	CHECK( rate.fps == 0 );
	wired_frame_rate_sample( &rate, 10000 );
	CHECK( rate.fps == 200 );
	return 0;
}
