// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "../src/engine/client/wired/ui/cl_wired_motion.h"
#include <limits.h>
#include <stdio.h>

#define CHECK(expr) do { if ( !(expr) ) { fprintf( stderr, "Failed: %s\n", #expr ); return 1; } } while (0)

int main( void ) {
	wiredFocusMotion_t focus = {0};
	float x = 0, y = 20, w = 200, h = 44;
	wired_focus_bounds( &focus, 0, WIRED_FOCUS_MS, &x, &y, &w, &h );
	x = 100; y = 60; w = 100; h = 36;
	wired_focus_bounds( &focus, 10, WIRED_FOCUS_MS, &x, &y, &w, &h );
	CHECK( x == 0 && y == 20 && w == 200 && h == 44 );
	x = 0; y = 60; w = 100; h = 36;
	wired_focus_bounds( &focus, 70, WIRED_FOCUS_MS, &x, &y, &w, &h );
	CHECK( x == 75 && y == 50 && w == 125 && h == 38 );
	x = 0; y = 60; w = 100; h = 36;
	wired_focus_bounds( &focus, 130, WIRED_FOCUS_MS, &x, &y, &w, &h );
	CHECK( x == 18.75f && y == 60 && w == 100 && h == 36 );
	x = 100;
	wired_focus_bounds( &focus, 131, 0, &x, &y, &w, &h );
	CHECK( x == 100 );
	CHECK( wired_title_reveal( 35, 0 ) == 0 );
	CHECK( wired_title_reveal( 120, 0 ) > wired_title_reveal( 120, 1 ) );
	CHECK( wired_title_reveal( 120, 2 ) == 0 );
	CHECK( wired_title_reveal( WIRED_TITLE_SETTLE_MS, 4 ) == 1 );
	CHECK( wired_title_sweep( 3199 ) < 0 && wired_title_sweep( 3200 ) == 0 );
	CHECK( wired_title_sweep( 3200 + WIRED_TITLE_SWEEP_MS / 2 ) == 0.5f );
	CHECK( wired_title_sweep( 3200 + WIRED_TITLE_SWEEP_MS ) < 0 );
	CHECK( wired_title_sweep( 16900 ) == 0 );
	wiredTween_t sparse = {0}, dense = {0};
	CHECK( wired_tween( &sparse, 10, 0, 120 ) == 10 );
	CHECK( wired_tween( &sparse, 30, 10, 120 ) == 10 );
	dense = sparse;
	for ( unsigned ms = 11; ms < 70; ++ms ) wired_tween( &dense, 30, ms, 120 );
	CHECK( wired_tween( &sparse, 30, 70, 120 ) == 25 );
	CHECK( wired_tween( &dense, 30, 70, 120 ) == 25 );
	CHECK( wired_tween( &dense, 10, 70, 120 ) == 25 );
	CHECK( wired_tween( &dense, 10, 190, 120 ) == 10 );
	CHECK( wired_tween( &sparse, 50, 71, 0 ) == 50 );
	CHECK( wired_tween( &sparse, 50, 72, 120 ) == 50 );
	wired_tween( &sparse, 70, UINT_MAX - 59, 120 );
	CHECK( wired_tween( &sparse, 70, 0, 120 ) == 65 );
	CHECK( wired_progress( 0, 0 ) == 1 && wired_page_progress( 0, 0 ) == 1 );
	for ( unsigned i = 0; i <= WIRED_FORWARD_MS; ++i ) {
		unsigned back = wired_reverse_elapsed( i, WIRED_FORWARD_MS, WIRED_BACK_MS );
		float sum = wired_page_progress( i, WIRED_FORWARD_MS ) + wired_page_progress( back, WIRED_BACK_MS );
		CHECK( sum > 0.995f && sum < 1.005f );
	}
	puts( "PASS WiredUI timing, retargeting, reversal, clock wrap and reduced motion" );
	return 0;
}
