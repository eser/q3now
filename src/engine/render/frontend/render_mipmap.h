// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RENDER_MIPMAP_H
#define WIRED_RENDER_MIPMAP_H

#include <math.h>

// Render-thread CPU fallback for RGBA8 mip chains. Input may alias output.
//
// sRGB <-> linear lookup tables for gamma-correct
// mipmap generation. Mipmap bytes are sRGB-encoded; naive byte-
// space averaging compresses dark tones disproportionately,
// producing chromatic shift in distant LODs. Decode -> linear-
// average -> re-encode preserves authored mid-tone luminance.
//
// Approximate sRGB transfer (pow 2.2) chosen over the piecewise
// sRGB OETF for the same reasons as gamma.frag Fix B: dark-end
// error is small, and the LUT speedup vs. piecewise branching
// matters when applied to every byte of every mip level of every
// loaded texture.
//
// The decode LUT has 256 entries (one per byte value). The encode
// LUT has 1024 entries (oversampled vs. the 256-byte output range)
// so that closely-spaced linear averages don't collapse into the
// same output bucket after the encode round-trip.
//
static float    s_srgb_to_linear_lut[256];     // sRGB byte -> linear [0,1]
static byte     s_linear_to_srgb_lut[1024];    // quantised linear -> sRGB byte
static qboolean s_mipmap_luts_initialized = qfalse;

static void wired_init_mipmap_luts( void ) {
	int i;
	if ( s_mipmap_luts_initialized ) {
		return;
	}
	for ( i = 0; i < 256; i++ ) {
		s_srgb_to_linear_lut[i] = (float)pow( (double)i / 255.0, 2.2 );
	}
	for ( i = 0; i < 1024; i++ ) {
		double linear = (double)i / 1023.0;
		s_linear_to_srgb_lut[i] = (byte)( pow( linear, 1.0 / 2.2 ) * 255.0 + 0.5 );
	}
	s_mipmap_luts_initialized = qtrue;
}


static inline void wired_mipmap_box( byte *out, const byte *in, int width, int height, qboolean isSRGB ) {
	int		i, j;
	int		row;
	int		rowAdvance;

	if ( in == NULL )
		return;

	if ( width == 1 && height == 1 ) {
		return;
	}

	if ( isSRGB ) {
		wired_init_mipmap_luts();
	}

	row = width * 4;
	rowAdvance = row + ( width & 1 ) * 4;
	width >>= 1;
	height >>= 1;

	// per-channel sRGB-aware averaging when isSRGB.
	// RGB channels round-trip through the decode/encode LUTs; alpha
	// stays in byte space. The encode LUT is 1024-entry so the
	// (sum / 4) bucket index uses `* (1023.0f / 4.0f)` directly.
	if ( width == 0 || height == 0 ) {
		width += height;	// get largest
		if ( isSRGB ) {
			for ( i = 0 ; i < width ; i++, out += 4, in += 8 ) {
				int kk;
				for ( kk = 0 ; kk < 3 ; kk++ ) {
					float ftotal = s_srgb_to_linear_lut[in[kk]] + s_srgb_to_linear_lut[in[kk+4]];
					int idx = (int)( ftotal * ( 1023.0f / 2.0f ) + 0.5f );
					if ( idx < 0 )    idx = 0;
					if ( idx > 1023 ) idx = 1023;
					out[kk] = s_linear_to_srgb_lut[idx];
				}
				out[3] = ( in[3] + in[7] ) >> 1;
			}
		} else {
			for ( i = 0 ; i < width ; i++, out += 4, in += 8 ) {
				out[0] = ( in[0] + in[4] ) >> 1;
				out[1] = ( in[1] + in[5] ) >> 1;
				out[2] = ( in[2] + in[6] ) >> 1;
				out[3] = ( in[3] + in[7] ) >> 1;
			}
		}
		return;
	}

	if ( isSRGB ) {
		for ( i = 0 ; i < height ; i++, in += rowAdvance ) {
			for ( j = 0 ; j < width ; j++, out += 4, in += 8 ) {
				int kk;
				for ( kk = 0 ; kk < 3 ; kk++ ) {
					float ftotal = s_srgb_to_linear_lut[in[kk]]
					             + s_srgb_to_linear_lut[in[kk + 4]]
					             + s_srgb_to_linear_lut[in[row + kk]]
					             + s_srgb_to_linear_lut[in[row + kk + 4]];
					int idx = (int)( ftotal * ( 1023.0f / 4.0f ) + 0.5f );
					if ( idx < 0 )    idx = 0;
					if ( idx > 1023 ) idx = 1023;
					out[kk] = s_linear_to_srgb_lut[idx];
				}
				out[3] = ( in[3] + in[7] + in[row+3] + in[row+7] ) >> 2;
			}
		}
	} else {
		for ( i = 0 ; i < height ; i++, in += rowAdvance ) {
			for ( j = 0 ; j < width ; j++, out += 4, in += 8 ) {
				out[0] = ( in[0] + in[4] + in[row+0] + in[row+4] ) >> 2;
				out[1] = ( in[1] + in[5] + in[row+1] + in[row+5] ) >> 2;
				out[2] = ( in[2] + in[6] + in[row+2] + in[row+6] ) >> 2;
				out[3] = ( in[3] + in[7] + in[row+3] + in[row+7] ) >> 2;
			}
		}
	}
}

#endif
