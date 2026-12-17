// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_SHADOW_DEPTH_H
#define WIRED_RENDER_SHADOW_DEPTH_H
#include "render_shadow.h"

/* Static point faces 0..23, posed 24..47, static cascades 48..50,
 * posed cascades 51..53. Buffer backends store params first. */
#define WIRED_SHADOW_TILES 54u
typedef struct { float config[4], cascade[3][16]; } wiredShadowParams_t;
#define WIRED_SHADOW_BYTES (sizeof(wiredShadowParams_t) + WIRED_SHADOW_TILES * WIRED_SHADOW_TILE * sizeof(float))

/* Shared GPU draw packet. The browser bridge copies this layout verbatim.
 * Unused ranges have zero length. A new backend can replay every resident
 * face even when it missed a frontend frame. */
typedef struct {
	float matrix[16];
	wiredShadowRange_t ranges[4];
	uint32_t revision;
} wiredShadowFace_t;

typedef struct {
	wiredShadowCache_t cache;
	wiredShadowStats_t stats;
	wiredShadowBlocks_t blocks;
	wiredShadowFace_t faces[WIRED_SHADOW_TILES];
	uint64_t world, storageBytes;
	float (*vertices)[4];
	uint32_t *indices, vertexCount, indexCount, revision;
	unsigned count, edge;
	wiredShadowParams_t params;
	float (*posed)[4];
	uint32_t *elements, modelVertices, modelIndices, vertexCapacity, indexCapacity;
	cvar_t *models, *csm, *height;
	cvar_t *enabled, *master, *budget, *cull, *profile, *test, *testCount;
	const refimport_t *imports;
} wiredPointShadows_t;

static inline uint32_t wired_shadow_revision(wiredPointShadows_t *s) {
	if (!++s->revision) ++s->revision;
	return s->revision;
}

static inline int wired_shadow_model_layer(unsigned i) {
	return (i >= 24 && i < 48) || i >= 51;
}

static inline int wired_shadow_active(const wiredPointShadows_t *s, unsigned i) {
	if (wired_shadow_model_layer(i) && !s->params.config[1]) return 0;
	return i >= 48 ? s->params.config[2] != 0 : i%24 < s->count*6;
}

/* Column major. Clip W is major-axis distance. Depth 1 - 4/W uses the
 * same near plane as Vulkan. Row zero corresponds to negative face V.
 * GL converts Y and clip Z in its vertex shader. */
static inline void wired_shadow_matrix(float m[16], const float origin[3], unsigned face) {
	unsigned z = face/2, x = (z+1)%3, y = (z+2)%3;
	float sign = (face & 1) ? -1.0f : 1.0f;
	memset(m, 0, 16*sizeof(float));
	m[4*x] = 1;
	m[4*y+1] = -1;
	m[4*z+2] = m[4*z+3] = sign;
	m[12] = -origin[x];
	m[13] = origin[y];
	m[15] = -sign*origin[z];
	m[14] = m[15]-4;
}
#endif
