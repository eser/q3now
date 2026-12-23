// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_SHADOW_FIXTURE_H
#define WIRED_RENDER_SHADOW_FIXTURE_H

#include "tr_public.h"
#include <math.h>
#include <string.h>

/* Only for r_dlightShadowTest. Leave a margin around the four-unit
 * cubemap near plane when the eye starts in free space. */
static inline void wired_shadow_fixture_origin( const refimport_t *imports,
		const vec3_t eye, int index, int count, float radius, float height, vec3_t out ) {
	const float angle = (float)index / count * 6.28318530718f;
	const float d = count == 1 ? 0 : radius * 0.5f;
	out[0] = eye[0] + cosf(angle) * d;
	out[1] = eye[1] + sinf(angle) * d;
	out[2] = eye[2] + height;
	if ( imports->CM_BoxTrace ) {
		const vec3_t mins = {-5,-5,-5}, maxs = {5,5,5};
		trace_t trace;
		imports->CM_BoxTrace( &trace, eye, out, mins, maxs, 0, CONTENTS_SOLID, qfalse );
		if ( !trace.startsolid && trace.fraction >= 0 && trace.fraction < 1 )
			memcpy( out, trace.endpos, sizeof(vec3_t) );
	}
}
#endif
