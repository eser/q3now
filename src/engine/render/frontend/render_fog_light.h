// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_FOG_LIGHT_H
#define WIRED_RENDER_FOG_LIGHT_H

#include "tr_public.h"
#include <math.h>
#include <string.h>

/* One budgeted light/medium pair per scene. Four vec4s fit the unused
 * transform span of Vulkan's world-only fog permutations. */
typedef struct {
	float score;
	int volume;
	float lo[3], hi[3];
	float data[4][4]; /* origin/radius, linear RGB, 8 x 24 visibility bits */
} wiredFogLight_t;

static inline void wired_fog_candidate( wiredFogLight_t *best, int volume,
		const float lo[3], const float hi[3], const float eye[3],
		const float origin[3], float radius, const float rgb[3] ) {
	if ( !(radius > 4) || !isfinite(radius) ) return;
	float dist = 0, eyeDist = 0;
	for ( int i = 0; i < 3; ++i ) {
		if ( !isfinite(origin[i]) || !isfinite(rgb[i]) || !(hi[i] > lo[i]) ) return;
		float gap = fmaxf(0, fmaxf(lo[i]-origin[i], origin[i]-hi[i]));
		float offset = eye[i]-origin[i];
		dist += gap*gap;
		eyeDist += offset*offset;
	}
	float r2 = radius*radius;
	if ( dist >= r2 ) return;
	float score = (0.213f*rgb[0]+0.715f*rgb[1]+0.072f*rgb[2]) * (r2-dist)/(r2+eyeDist);
	if ( !(score > best->score) ) return;
	best->volume = volume;
	best->score = score;
	for ( int i = 0; i < 3; ++i ) {
		best->lo[i] = fmaxf(lo[i], origin[i]-radius);
		best->hi[i] = fminf(hi[i], origin[i]+radius);
		best->data[0][i] = origin[i];
		best->data[1][i] = fmaxf(0, rgb[i]);
	}
	best->data[0][3] = radius;
}

/* Preserve the source hue while scattering through a coloured medium.
 * A neutral component keeps blue lights visible through amber fog. */
static inline void wired_fog_tint( float light[4], const float medium[3] ) {
	for ( int i = 0; i < 3; ++i )
		light[i] *= 0.14f + 1.2f * medium[i];
}

/* Trace on the client thread. Neither GPU readback nor a collision query
 * from the render thread is needed. Only static world solids participate. */
static inline void wired_fog_visibility( wiredFogLight_t *light,
		const refimport_t *imports, const wiredFogLight_t *previous ) {
	if ( !light->score ) return;
	if ( !imports || !imports->CM_BoxTrace ) {
		light->data[0][3] = 0;
		return;
	}
	if ( previous && previous->volume == light->volume &&
			!memcmp(previous->data[0], light->data[0], sizeof(light->data[0])) ) {
		memcpy( light->data+2, previous->data+2, 2*sizeof(light->data[0]) );
		return;
	}
	const float *source = light->data[0];
	const float zero[3] = {0};
	for ( int x = 0; x < 8; ++x ) {
		unsigned bits = 0;
		for ( int y = 0; y < 8; ++y ) for ( int z = 0; z < 3; ++z ) {
			float end[3], t[3] = {(x+0.5f)/8, (y+0.5f)/8, (z+0.5f)/3};
			float dist = 0;
			for ( int k = 0; k < 3; ++k ) {
				end[k] = light->lo[k] + t[k]*(light->hi[k]-light->lo[k]);
				float d = end[k]-source[k];
				dist += d*d;
			}
			if ( dist >= source[3]*source[3] ) continue;
			trace_t hit;
			imports->CM_BoxTrace( &hit, source, end, zero, zero, 0, CONTENTS_SOLID, qfalse );
			if ( !hit.startsolid && hit.fraction >= 1 ) bits |= 1u << (8*z+y);
		}
		light->data[2+x/4][x%4] = (float)bits;
	}
}
#endif
