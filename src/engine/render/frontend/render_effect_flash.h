// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef WIRED_RENDER_EFFECT_FLASH_H
#define WIRED_RENDER_EFFECT_FLASH_H

#include "render_effect_profile.h"
#include "tr_types.h"
#include <math.h>

// Independent of the scene's particle, explosion and map-light limits.
#define WIRED_FX_FLASH_BUDGET 4u

typedef struct {
	float origin[3], end[3], color[3];
	float radius, priority;
	const wiredFxLightAction_t *profile;
	float coneCode;
	int local, shadows;
} wiredFlashLight_t;

typedef struct {
	wiredFlashLight_t lights[WIRED_FX_FLASH_BUDGET];
	unsigned count;
} wiredFlashList_t;

static inline float wired_flash_smooth( float t ) {
	return t * t * ( 3.0f - 2.0f * t );
}

// Radius follows the whole lifetime. Radiance holds until the authored fade.
// RAL decodes light colors from sRGB before HDR composition, so soften peaks
// above white without clipping individual channels or forcing bloom on.
static inline void wired_flash_sample( wiredFlashLight_t *out, const float origin[3],
		const float forward[3], const float color[3], float radius, float radiusEnd,
		float reach, float fraction, float fade ) {
	float peak = fmaxf( color[0], fmaxf( color[1], color[2] ) );
	float gain = wired_flash_smooth( fade );
	if ( peak > 1.0f ) {
		float excess = peak - 1.0f;
		gain *= ( 1.0f + excess / ( 1.0f + 2.0f * excess ) ) / peak;
	}
	out->profile = NULL;
	out->coneCode = 0;
	out->local = out->shadows = 0;
	out->priority = 0;
	out->radius = radius + ( radiusEnd - radius ) * wired_flash_smooth( fraction );
	for ( int i = 0; i < 3; ++i ) {
		out->origin[i] = origin[i];
		out->end[i] = origin[i] + forward[i] * reach;
		out->color[i] = color[i] * gain;
	}
}

// Exact 24-bit integer in an FP32 lane. See ral_hybrid_light.glsl.
// Half angles are degrees, stored as cosines with a nonempty transition.
static inline float wired_flash_code( const wiredFxLightAction_t *p ) {
	const float radians = 0.01745329252f;
	unsigned inner = (unsigned)( cosf( p->coneInner * radians ) * 63 + .5f );
	unsigned outer = (unsigned)( cosf( p->coneOuter * radians ) * 63 + .5f );
	if ( !inner ) inner = 1;
	if ( outer >= inner ) outer = inner - 1;
	unsigned bits = inner | (outer << 6) | ((unsigned)(p->fill * 15 + .5f) << 12)
		| (p->attenuation << 16) | (p->cookie << 18)
		| ((unsigned)(p->bounce * 20 + .5f) << 20) | ((unsigned)(p->volume * 2 + .5f) << 22);
	return -(float)( bits + 1u );
}

// Only the highest-ranked visible local flash needs a post-process mask.
// UV origin is top-left. Radius is a fraction of viewport height.
static inline wiredHybridLight_t wired_flash_build( const wiredFlashLight_t *light,
		const refdef_t *view, int shadowAvailable ) {
	const wiredFxLightAction_t *p = light->profile;
	wiredHybridLight_t h = {0};
	VectorCopy( light->origin, h.origin );
	VectorCopy( light->end, h.direction );
	VectorCopy( light->color, h.color );
	h.radius = light->radius;
	h.coneCode = light->coneCode;
	h.shadowPriority = light->shadows && shadowAvailable;
	if ( !light->local || !p->bloomRadius || view->width <= 0 || view->height <= 0 ||
		 !(view->fov_x > 0 && view->fov_x < 180 && view->fov_y > 0 && view->fov_y < 180) ) return h;

	vec3_t delta;
	VectorSubtract( light->origin, view->vieworg, delta );
	float z = DotProduct( delta, view->viewaxis[0] );
	if ( z <= .01f ) return h;
	float *uv = h.bloom.centerScale;
	uv[0] = .5f - .5f * DotProduct( delta, view->viewaxis[1] ) / (z * tanf(DEG2RAD(view->fov_x * .5f)));
	uv[1] = .5f - .5f * DotProduct( delta, view->viewaxis[2] ) / (z * tanf(DEG2RAD(view->fov_y * .5f)));
	if ( uv[0] < 0 || uv[0] > 1 || uv[1] < 0 || uv[1] > 1 ) return h;
	uv[3] = 1 / p->bloomRadius;
	uv[2] = uv[3] * view->width / view->height;
	float weight = fminf(1, fmaxf(h.color[0], fmaxf(h.color[1], h.color[2])));
	for ( int j = 0; j < 3; ++j )
		h.bloom.tintPower[j] = 1 + weight * (p->bloomTint[j] * p->bloomGain - 1);
	h.bloom.tintPower[3] = p->bloomPower;
	return h;
}

// A segment includes the spherical source at its start. Keep a bounded,
// stable top-K by luminous contribution and approximate projected area.
// A light behind the eye can still illuminate a visible wall.
static inline void wired_flash_offer( wiredFlashList_t *list, wiredFlashLight_t light,
		const float eye[3], const float viewForward[3], float reach, int local ) {
	float distance2 = 0, depth = 0;
	float extent = light.radius + reach;
	float luminance = 0.2126f * light.color[0] + 0.7152f * light.color[1] + 0.0722f * light.color[2];
	if ( !( light.radius > 0 && luminance > 0.001f ) ) return;
	for ( int i = 0; i < 3; ++i ) {
		float d = light.origin[i] - eye[i];
		distance2 += d * d;
		depth += d * viewForward[i];
	}
	if ( depth < -extent ) return;
	light.priority = luminance * extent * extent / ( distance2 + extent * extent );
	// Prefer on-axis contributions without discarding off-screen spill.
	if ( depth > 0 ) light.priority *= 1.0f + depth * depth / ( distance2 + extent * extent );
	if ( local ) light.priority += 4.0f;

	unsigned slot = list->count;
	if ( slot == WIRED_FX_FLASH_BUDGET ) {
		if ( light.priority <= list->lights[slot - 1].priority ) return;
		--slot;
	} else {
		++list->count;
	}
	while ( slot && light.priority > list->lights[slot - 1].priority ) {
		list->lights[slot] = list->lights[slot - 1];
		--slot;
	}
	list->lights[slot] = light;
}

#endif
