// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_FOG_OPTICS_H
#define WIRED_FOG_OPTICS_H

#include <math.h>
struct mapFile_s;
void wired_fog_probes( const struct mapFile_s *map, const float lo[3], const float hi[3], float packed[2] );

/* Beer-Lambert extinction in stops per authored fog depth. 1.32 stops
 * transmits 40% at the old cutoff. Two more depths still obscure distance. */
#define WIRED_FOG_STOPS 1.321928095f

// Q3 stores fog colour as display bytes. Quantize before linearization
// so the portable map loader and Vulkan start from the same RGB triplet.
static inline unsigned char wired_fog_color_byte( float c ) {
	return (unsigned char)( fminf( 1.0f, fmaxf( 0.0f, c ) ) * 255.0f );
}

static inline float wired_fog_opacity( float depths ) {
	return 1.0f - exp2f( -WIRED_FOG_STOPS * depths );
}

#endif
