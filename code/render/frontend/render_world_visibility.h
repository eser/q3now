// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#pragma once

#include "render_submission_world.h"
#include <math.h>

// The box corner furthest along the inward plane normal is sufficient
// to reject the whole box. Subtract the eye first for large maps.
static inline qboolean wired_world_box_outside( const float *lo, const float *hi,
		const float *normal, const float *eye, float distance ) {
	float support = 0.0f;
	for ( unsigned i = 0; i < 3; ++i )
		support += normal[i] * ( ( normal[i] < 0.0f ? lo[i] : hi[i] ) - eye[i] );
	return support < distance ? qtrue : qfalse;
}

typedef struct {
	float normal[3], length;
} wiredWorldPlane_t;

// Four side planes in world space. GL passes its already jittered axes.
// For clip-space jitter expand both sides by the maximum displacement.
static inline void wired_world_clip_planes( wiredWorldPlane_t planes[4],
		const float *forward, const float *left, const float *up,
		const float *projection, const float *jitterNdc ) {
	for ( unsigned i = 0; i < 4; ++i ) {
		const float *axis = i < 2 ? left : up;
		const float scale = projection[i / 2] * ( i & 1 ? -1.0f : 1.0f );
		const float margin = jitterNdc ? fabsf( jitterNdc[i / 2] ) : 0.0f;
		for ( unsigned j = 0; j < 3; ++j )
			planes[i].normal[j] = forward[j] * ( 1.0f + margin ) + scale * axis[j];
		planes[i].length = sqrtf( DotProduct( planes[i].normal, planes[i].normal ) );
	}
}

// Main view only. Shadow casters and cube captures use independent views.
static inline qboolean wired_world_batch_visible( const wiredWorldPlane_t planes[4],
		const float origin[3], const renderWorldBatch_t *batch ) {
	float delta[3];
	if ( batch->noDraw || !batch->visible ) return qfalse;
	if ( batch->boundsRadius <= 0.0f ) return qtrue;
	VectorSubtract( batch->boundsCenter, origin, delta );
	for ( unsigned i = 0; i < 4; ++i )
		if ( DotProduct( planes[i].normal, delta ) < -(batch->boundsRadius + 0.125f) * planes[i].length )
			return qfalse;
	return qtrue;
}
