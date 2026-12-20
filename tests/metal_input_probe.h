// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Test-only client injection. Never write to stderr in the measured input path.
#ifndef WIRED_METAL_INPUT_PROBE_H
#define WIRED_METAL_INPUT_PROBE_H

#include <stdint.h>
#include <stdio.h>

static struct {
	uint64_t ns;
	int yaw;
} wired_probe_inputs[4000];
static unsigned wired_probe_count;

static void wired_probe_input( uint64_t ns, int yaw, int tracing ) {
	if ( tracing ) {
		if ( wired_probe_count < 4000 ) {
			wired_probe_inputs[wired_probe_count].ns = ns;
			wired_probe_inputs[wired_probe_count].yaw = yaw;
		}
		++wired_probe_count;
	} else if ( wired_probe_count ) {
		if ( wired_probe_count == 4000 ) {
			fputs( "PROBE_INPUT_BEGIN\n", stderr );
			for ( unsigned i = 0; i < wired_probe_count; ++i )
				fprintf( stderr, "PROBEI %llu %d\n", (unsigned long long)wired_probe_inputs[i].ns,
					wired_probe_inputs[i].yaw );
			fputs( "PROBE_INPUT_END\n", stderr );
		} else {
			fprintf( stderr, "PROBEI_COUNT_ERROR %u\n", wired_probe_count );
		}
		wired_probe_count = 0;
	}
}
#endif
