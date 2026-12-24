// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RENDER_DIFFUSE_MEAN_H
#define WIRED_RENDER_DIFFUSE_MEAN_H

#include <math.h>
#include <stddef.h>
#include <stdint.h>

// Bound the work per opaque image. Decode before averaging, ignoring alpha.
static inline void wired_diffuse_mean( const uint8_t *rgba, unsigned width,
		unsigned height, int srgb, float mean[3] )
{
	unsigned nx = width < 32 ? width : 32, ny = height < 32 ? height : 32;
	// Jitter within each cell so repeating patterns do not always hit
	// the same texel. A fixed seed keeps the result stable across loads.
	uint32_t seed = 1;
	unsigned counts[256][3] = {{0}};
	for ( unsigned y = 0; y < ny; ++y ) {
		for ( unsigned x = 0; x < nx; ++x ) {
			seed = 1664525u*seed + 1013904223u;
			unsigned col = ((256*x + (seed >> 24))*width)/(256*nx);
			unsigned row = ((256*y + ((seed >> 16)&255))*height)/(256*ny);
			const uint8_t *pixel = rgba + 4*((size_t)row*width + col);
			for ( int j = 0; j < 3; ++j ) ++counts[pixel[j]][j];
		}
	}
	float sum[3] = {0};
	for ( int i = 1; i < 256; ++i ) {
		if ( !(counts[i][0] | counts[i][1] | counts[i][2]) ) continue;
		float c = i/255.f;
		if ( srgb ) c = c <= .04045f ? c/12.92f : powf((c+.055f)/1.055f, 2.4f);
		for ( int j = 0; j < 3; ++j ) sum[j] += counts[i][j]*c;
	}
	for ( int j = 0; j < 3; ++j ) mean[j] = sum[j]/(nx*ny);
}

#endif
