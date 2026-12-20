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

	/* A stall remains part of the measured time for the full window. */
	now += 100000;
	wired_frame_rate_sample( &rate, now );
	CHECK( rate.fps < 120 );
	for ( int i = 0; i < 124; i++ ) {
		now += 8333;
		wired_frame_rate_sample( &rate, now );
	}
	CHECK( rate.fps == 120 );

	wired_frame_rate_sample( &rate, 0 );
	CHECK( rate.fps == 0 );
	now = 0;
	/* Repeated early releases and repayment average exactly 250 FPS.
	 * Four adjacent intervals alone can give very different readings. */
	for ( int i = 0; i < 1000; i++ ) {
		now += i % 6 == 0 ? 2000 : 4400;
		wired_frame_rate_sample( &rate, now );
		if ( i >= 300 ) CHECK( rate.fps == 250 );
	}
	/* An isolated 249 reading between 250 readings must not flicker. */
	wired_frame_rate_sample( &rate, 0 );
	now = 0;
	for ( int i = 0; i < 63; ++i ) {
		now += 4000;
		wired_frame_rate_sample( &rate, now );
	}
	for ( int i = 0; i < 63; ++i ) {
		now += 4020;
		wired_frame_rate_sample( &rate, now );
	}
	CHECK( rate.pending == 249 && rate.fps == 250 );
	for ( int i = 0; i < 63; ++i ) {
		now += 3980;
		wired_frame_rate_sample( &rate, now );
	}
	CHECK( rate.pending == 250 && rate.fps == 250 );

	/* A sustained one-FPS drop must eventually be reported. */
	for ( int i = 0; i < 400; i++ ) {
		now += 4016;
		wired_frame_rate_sample( &rate, now );
	}
	CHECK( rate.fps == 249 );
	for ( int i = 0; i < 700; i++ ) {
		now += 2000;
		wired_frame_rate_sample( &rate, now );
	}
	CHECK( rate.fps == 500 );
	return 0;
}
