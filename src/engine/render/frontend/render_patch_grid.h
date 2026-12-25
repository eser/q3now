// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RENDER_PATCH_GRID_H
#define WIRED_RENDER_PATCH_GRID_H

#include "maps/map_format_registry.h"

typedef struct { unsigned x, y; } wiredPatchGrid_t;

#define WIRED_PATCH_LINEAR_ERROR 0.1f

// Squared distance from the quadratic midpoint to the chord. Distance
// along the chord is deliberately excluded, as in the native grid LOD.
static inline float wired_patch_error_squared( const float *a, const float *b, const float *c ) {
	float chord[3], mid[3], length = 0, projection = 0, error = 0;
	for ( int i = 0; i < 3; ++i ) {
		chord[i] = c[i] - a[i];
		mid[i] = ( 2 * ( b[i] - a[i] ) + chord[i] ) * 0.25f;
		length += chord[i] * chord[i];
		projection += mid[i] * chord[i];
	}
	const float t = length > 0 ? projection / length : 0;
	for ( int i = 0; i < 3; ++i ) {
		float delta = mid[i] - chord[i] * t;
		error += delta * delta;
	}
	return error;
}

// A ruled quadratic can spend its samples along the bend. Keep the
// existing grid for flat, compound and doubly curved surfaces.
static inline void wired_patch_strip_grid( const drawVert_t *v, wiredPatchGrid_t *grid ) {
	float x = 0, y = 0;
	for ( int i = 0; i < 3; ++i ) {
		const drawVert_t *r = v + i * 3;
		float dx = wired_patch_error_squared( r[0].xyz, r[1].xyz, r[2].xyz );
		float dy = wired_patch_error_squared( v[i].xyz, v[i+3].xyz, v[i+6].xyz );
		if ( dx > x ) x = dx;
		if ( dy > y ) y = dy;
	}
	const float linear = WIRED_PATCH_LINEAR_ERROR * WIRED_PATCH_LINEAR_ERROR;
	if ( ( x < linear ) == ( y < linear ) ) return;
	// Collinear control triples alone do not imply a straight interior.
	// Only collapse parallel, monotonic rulings. A twisted or folded strip
	// still needs interior vertices even if all its boundary lines are flat.
	int stride = x > y ? 3 : 1;
	int across = x > y ? 1 : 3;
	int axis = 0;
	while ( axis < 3 && v[0].xyz[axis] == v[2 * stride].xyz[axis] ) ++axis;
	if ( axis == 3 ) return;
	for ( int i = 0; i < 3; ++i ) {
		const drawVert_t *r = v + i * across;
		for ( int j = 0; j < 3; ++j ) {
			if ( j == axis ) continue;
			if ( r[0].xyz[j] != r[stride].xyz[j] || r[0].xyz[j] != r[2 * stride].xyz[j] ) return;
		}
		float a = r[0].xyz[axis], b = r[stride].xyz[axis], c = r[2 * stride].xyz[axis];
		if ( v[0].xyz[axis] < v[2 * stride].xyz[axis] ? !( a <= b && b <= c ) : !( a >= b && b >= c ) )
			return;
	}
	float error = x > y ? x : y;
	if ( error <= 1 ) return;
	// Halving a quadratic interval quarters the midpoint error. Retain
	// the midpoint of each accepted segment, bounded at map load.
	unsigned steps = 2;
	while ( error > 1 && steps < 32 ) {
		error *= 0.0625f;
		steps *= 2;
	}
	grid->x = x > y ? steps : 1;
	grid->y = y > x ? steps : 1;
}
#endif
