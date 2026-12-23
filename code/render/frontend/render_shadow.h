// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_SHADOW_H
#define WIRED_RENDER_SHADOW_H
#include "../../../src/engine/qcommon/wired/core/vpage.h"
#include "../ral/core/ral_shadow_layout.h"
#include <stdlib.h>
#include <math.h>
#include <string.h>

#define WIRED_SHADOW_LIGHTS 4
#define WIRED_SHADOW_FACES 6
#define WIRED_SHADOW_BLOCKS 512
#define WIRED_SHADOW_CUBE (WIRED_SHADOW_FACES * WIRED_POINT_TEXELS)
#define WIRED_CSM_COUNT 3

static inline float wired_csm_radius(unsigned cascade) {
	return 192.0f * (1u << (2 * cascade));
}

/* Nested orthographic volumes. Snap the centre to the texel grid so that
 * static geometry can retain depth while the camera moves within a cell. */
static inline void wired_csm_matrix(float m[16], unsigned c, const float eye[3], const float *dir) {
	float sun[3] = {0.45f,0.3f,0.9f};
	if (dir && dir[2] > 0.01f && (dir[0] || dir[1])) memcpy(sun,dir,sizeof(sun));
	float len = sqrtf(sun[0]*sun[0]+sun[1]*sun[1]+sun[2]*sun[2]);
	for (unsigned j=0;j<3;j++) sun[j] /= len;
	float horizontal = sqrtf(sun[0]*sun[0]+sun[1]*sun[1]);
	float right[3] = {1,0,0};
	if (horizontal > 0.00001f) {
		right[0] = -sun[1]/horizontal;
		right[1] = sun[0]/horizontal;
	}
	float up[3] = {-sun[2]*right[1], sun[2]*right[0], horizontal};
	const float radius = wired_csm_radius(c);
	const float halfEdge = WIRED_CSM_EDGE*0.5f;
	memset(m,0,16*sizeof(float));
	for (unsigned j=0;j<3;j++) {
		m[4*j] = right[j]/radius;
		m[4*j+1] = up[j]/radius;
		m[4*j+2] = -sun[j]/8192.0f;
		for (unsigned k=0;k<3;k++) m[12+k] -= m[4*j+k]*eye[j];
	}
	m[12] = roundf(m[12]*halfEdge)/halfEdge;
	m[13] = roundf(m[13]*halfEdge)/halfEdge;
	m[14] = 0.5f+roundf(m[14]*32)/32;
	m[15] = 1;
}

/* Technique limits, independent of the API name. Depth strips are constrained
 * by texture width. Portable products keep six contiguous float32 tiles. */
typedef struct {
	unsigned lights, edge;
	uint64_t bytes;
} wiredShadowPlan_t;

static inline wiredShadowPlan_t wired_shadow_plan( unsigned requested, unsigned stripWidth,
		unsigned nativeEdge, uint64_t storageBytes ) {
	wiredShadowPlan_t plan = {0,0,0};
	plan.lights = requested > WIRED_SHADOW_LIGHTS ? WIRED_SHADOW_LIGHTS : requested;
	if ( !plan.lights ) return plan;
	if ( nativeEdge ) {
		plan.edge = stripWidth / (WIRED_SHADOW_FACES * plan.lights);
		if ( plan.edge > nativeEdge ) plan.edge = nativeEdge;
		if ( !plan.edge ) plan.lights = 0;
	} else {
		uint64_t limit = storageBytes / (WIRED_SHADOW_CUBE * sizeof(float));
		if ( limit < plan.lights ) plan.lights = (unsigned)limit;
		plan.edge = plan.lights ? WIRED_POINT_EDGE : 0;
	}
	plan.bytes = (uint64_t)plan.edge * plan.edge * plan.lights * WIRED_SHADOW_FACES * sizeof(float);
	return plan;
}

typedef struct {
	float origin[3], farPlane;
	wired_vpage_bank_t faces;
} wiredShadowSlot_t;

typedef struct {
	wiredShadowSlot_t slots[WIRED_SHADOW_LIGHTS];
} wiredShadowCache_t;

typedef struct {
	uint32_t faces, hits, draws, triangles, rejected;
} wiredShadowStats_t;

typedef struct {
	float lo[3], hi[3];
} wiredShadowBounds_t;

/* Atlas slots are physical. A change of rank must never sample another
 * light's depth. World/atlas owners reset the cache on replacement.
 * Light colour and camera do not enter the point projection. */
static inline unsigned wired_shadow_dirty( wiredShadowSlot_t *slot,
		const float origin[3], float farPlane ) {
	if ( farPlane != slot->farPlane ||
			memcmp( slot->origin, origin, sizeof(slot->origin) ) ) {
		memcpy( slot->origin, origin, sizeof(slot->origin) );
		slot->farPlane = farPlane;
		wired_vpage_update( &slot->faces, 0, UINT32_MAX );
	}
	return wired_vpage_missing( &slot->faces, 63u );
}

/* A moving caster can leave a face before the next view. Redraw that
 * face once without it before allowing reuse again. */
static inline void wired_shadow_commit( wiredShadowSlot_t *slot,
		unsigned rendered, unsigned moving ) {
	wired_vpage_update( &slot->faces, rendered, moving );
}

/* Cubemap order +X,-X,+Y,-Y,+Z,-Z. Reject only if the entire box
 * lies outside a plane. No camera visibility or receiver PVS test. */
static inline int wired_shadow_intersects( const wiredShadowBounds_t *box,
		const float origin[3], float farPlane, unsigned face ) {
	unsigned axis = face / 2u;
	float nearest = (face & 1u) ? origin[axis] - box->hi[axis] : box->lo[axis] - origin[axis];
	float farthest = (face & 1u) ? origin[axis] - box->lo[axis] : box->hi[axis] - origin[axis];
	const float margin = 0.01f + farPlane * 0.00001f;
	if ( nearest > farPlane + margin || farthest < 4.0f - margin ) return 0;
	/* The face cone ends at the far plane even for a straddling box. */
	if ( farthest > farPlane ) farthest = farPlane;
	for ( unsigned i = 0; i < 3; i++ ) {
		if ( i == axis ) continue;
		if ( box->lo[i] - origin[i] > farthest + margin ||
				origin[i] - box->hi[i] > farthest + margin ) return 0;
	}
	return 1;
}

static inline void wired_shadow_extend( wiredShadowBounds_t *box, const float p[3] ) {
	for ( unsigned i = 0; i < 3; i++ ) {
		if ( p[i] < box->lo[i] ) box->lo[i] = p[i];
		if ( p[i] > box->hi[i] ) box->hi[i] = p[i];
	}
}

/* Keep the existing immutable index buffer. Bound both traversal and
 * draw fragmentation even for a worst-case interleaved BSP. */
typedef struct {
	wiredShadowBounds_t bounds[WIRED_SHADOW_BLOCKS];
	uint32_t stride, count;
} wiredShadowBlocks_t;

static inline void wired_shadow_build_blocks( wiredShadowBlocks_t *blocks,
		const float (*vertices)[4], const uint32_t *idx, uint32_t count ) {
	uint32_t triangles = (count/3u + WIRED_SHADOW_BLOCKS - 1u) / WIRED_SHADOW_BLOCKS;
	blocks->stride = 3u * (triangles < 32u ? 32u : triangles);
	blocks->count = 0;
	for ( uint32_t i = 0; i < count; ++i ) {
		if ( i % blocks->stride == 0 ) {
			wiredShadowBounds_t *b = &blocks->bounds[blocks->count++];
			memcpy( b->lo, vertices[idx[i]], sizeof(b->lo) );
			memcpy( b->hi, b->lo, sizeof(b->hi) );
		} else wired_shadow_extend( &blocks->bounds[blocks->count-1], vertices[idx[i]] );
	}
}

/* Sort only the opaque shadow copy at world load. Morton order puts
 * nearby triangle centres in adjacent blocks, so a small draw budget
 * can skip large spans. Visibility still uses the full triangle bounds. */
typedef struct { uint32_t key, index[3]; } wiredShadowTriangle_t;

static inline int wired_shadow_compare(const void *a, const void *b) {
	const wiredShadowTriangle_t *x = (const wiredShadowTriangle_t *)a;
	const wiredShadowTriangle_t *y = (const wiredShadowTriangle_t *)b;
	return (x->key > y->key) - (x->key < y->key);
}

static inline void wired_shadow_build_world(wiredShadowBlocks_t *blocks,
		const float (*vertices)[4], uint32_t *idx, uint32_t count) {
	uint32_t n = count / 3u;
	wiredShadowTriangle_t *tri = n > 32
		? (wiredShadowTriangle_t *)calloc(n, sizeof(*tri)) : NULL;
	if (tri) {
		wiredShadowBounds_t bounds;
		memcpy(bounds.lo, vertices[idx[0]], sizeof(bounds.lo));
		memcpy(bounds.hi, bounds.lo, sizeof(bounds.hi));
		for (uint32_t i = 1; i < count; ++i)
			wired_shadow_extend(&bounds, vertices[idx[i]]);
		for (uint32_t i = 0; i < n; ++i) {
			const uint32_t *p = idx + 3*i;
			memcpy(tri[i].index, p, sizeof(tri[i].index));
			tri[i].key = 0;
			for (unsigned axis = 0; axis < 3; ++axis) {
				float span = bounds.hi[axis] - bounds.lo[axis];
				if (!(span > 0)) continue;
				float centre = (vertices[p[0]][axis] + vertices[p[1]][axis]
					+ vertices[p[2]][axis]) / 3.0f;
				float t = (centre - bounds.lo[axis]) / span;
				uint32_t cell = (uint32_t)(1023 * fminf(1, fmaxf(0, t)));
				for (unsigned bit = 0; bit < 10; ++bit)
					tri[i].key |= ((cell >> bit) & 1u) << (3*bit + axis);
			}
		}
		qsort(tri, n, sizeof(*tri), wired_shadow_compare);
		for (uint32_t i = 0; i < n; ++i)
			memcpy(idx + 3*i, tri[i].index, sizeof(tri[i].index));
		free(tri);
	}
	wired_shadow_build_blocks(blocks, vertices, idx, count);
}

static inline float wired_shadow_score( const float origin[3], const float color[3],
		float radius, const float camera[3] ) {
	float d2 = 0;
	for ( unsigned i = 0; i < 3; i++ ) {
		float d = origin[i] - camera[i];
		d2 += d*d;
	}
	return (color[0]+color[1]+color[2])*radius / (d2 < 1 ? 1 : d2);
}
/* Rank determines membership. Keep matching projections in their original
 * slots even when moving the camera reverses the brightness ranking. */
typedef struct {
	int id;
	float score, radius, origin[3];
} wiredShadowChoice_t;

/* World-space rounding can perturb equal light scores as the camera
 * translates. Preserve submission order inside a 10 ppm relative tie,
 * including at the budget cutoff, before assigning physical slots. */
static inline int wired_shadow_outranks( float candidate, float incumbent ) {
	return candidate - incumbent > incumbent * 1.0e-5f;
}

static inline void wired_shadow_select( wiredShadowChoice_t choices[WIRED_SHADOW_LIGHTS],
		unsigned *count, unsigned budget, int id, float score, const float origin[3], float radius ) {
	if ( !budget || budget > WIRED_SHADOW_LIGHTS || !(score > 0) || !isfinite(score) ||
			!isfinite(radius) || (*count == budget && !wired_shadow_outranks(score, choices[budget-1].score)) ) return;
	unsigned j = *count < budget ? (*count)++ : budget-1;
	while ( j && wired_shadow_outranks(score, choices[j-1].score) ) { choices[j]=choices[j-1]; --j; }
	choices[j].id = id;
	choices[j].score = score;
	choices[j].radius = radius;
	memcpy(choices[j].origin, origin, sizeof(choices[j].origin));
}

static inline void wired_shadow_stabilize( wiredShadowChoice_t *choices, unsigned count,
		const wiredShadowCache_t *cache ) {
	unsigned fixed = 0;
	for ( unsigned i = 0; i < count; ++i ) {
		const wiredShadowSlot_t *slot = cache->slots+i;
		if ( !slot->faces.resident ) continue;
		for ( unsigned j = 0; j < count; ++j ) {
			if ( (fixed & (1u<<j)) || choices[j].radius != slot->farPlane ||
					memcmp(slot->origin, choices[j].origin, sizeof(slot->origin)) ) continue;
			wiredShadowChoice_t swap = choices[i];
			choices[i] = choices[j];
			choices[j] = swap;
			fixed |= 1u<<i;
			break;
		}
	}
}

/* Preserve the largest gaps. Small gaps cost less to rasterize
 * than a fresh command per visible run on tile-based GPUs. */
typedef struct { uint32_t first, end; } wiredShadowRange_t;
static inline unsigned wired_shadow_append_range(wiredShadowRange_t *out, unsigned n,
		unsigned limit, uint32_t first, uint32_t end) {
	if ( n && out[n-1].end == first ) { out[n-1].end = end; return n; }
	if ( n == limit ) {
		unsigned merge = n-1;
		uint32_t gap = first - out[n-1].end;
		for ( unsigned j = 0; j+1 < n; ++j ) {
			uint32_t candidate = out[j+1].first - out[j].end;
			if ( candidate < gap ) { gap = candidate; merge = j; }
		}
		if ( merge == n-1 ) { out[n-1].end = end; return n; }
		out[merge].end = out[merge+1].end;
		for ( unsigned j = merge+1; j+1 < n; ++j ) out[j] = out[j+1];
		n--;
	}
	out[n].first = first;
	out[n++].end = end;
	return n;
}

static inline unsigned wired_shadow_ranges( const wiredShadowBlocks_t *blocks,
		uint32_t total, const float origin[3], float farPlane, unsigned face,
		unsigned limit, wiredShadowRange_t out[4] ) {
	unsigned n = 0;
	if ( limit < 1 || limit > 4 ) limit = 4;
	for ( unsigned i = 0; i < blocks->count; i++ ) {
		if ( !wired_shadow_intersects( &blocks->bounds[i], origin, farPlane, face ) ) continue;
		uint32_t first = i * blocks->stride, end = first + blocks->stride;
		if ( end > total ) end = total;
		n = wired_shadow_append_range(out, n, limit, first, end);
	}
	return n;
}

/* All backends submit the same bounded set of contiguous index ranges.
 * Clear unused slots for fixed-size GPU packets and browser replay. */
static inline unsigned wired_shadow_draw_ranges(const wiredShadowBlocks_t *blocks,
		uint32_t total, const float origin[3], float farPlane, unsigned face,
		unsigned lights, int cull, wiredShadowRange_t out[4]) {
	memset(out, 0, 4*sizeof(*out));
	if (cull) {
		unsigned n = wired_shadow_ranges(blocks, total, origin, farPlane, face,
			lights > 2 ? 2u : 4u, out);
		/* Only split a draw to skip meaningful work. Bound extra geometry
		 * per gap by both a fraction of this world and a fixed triangle cap. */
		uint32_t gap = total / 32u;
		if (gap > 512u * 3u) gap = 512u * 3u;
		unsigned used = 0;
		for (unsigned i = 0; i < n; ++i) {
			if (used && out[i].first - out[used-1].end <= gap)
				out[used-1].end = out[i].end;
			else
				out[used++] = out[i];
		}
		if (used < n) memset(out + used, 0, (n-used)*sizeof(*out));
		return used;
	}
	out[0].end = total;
	return total ? 1u : 0u;
}
#endif
