// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_SHADOW_DEPTH_H
#define WIRED_RENDER_SHADOW_DEPTH_H
#include "render_shadow.h"

/* Static point faces 0..23, posed 24..47, static cascades 48..50,
 * opaque cascades 51..53, transmitting shells 54..56. Buffer backends store params first. */
#define WIRED_CSM_MODEL_BASE (WIRED_CSM_BASE + WIRED_CSM_COUNT)
#define WIRED_SHADOW_SHELL_BASE (WIRED_CSM_MODEL_BASE + WIRED_CSM_COUNT)
#define WIRED_SHADOW_TILES (WIRED_SHADOW_SHELL_BASE + WIRED_CSM_COUNT)
/* config.y/w encode opaque/shell presence and face coverage. Zero means
 * absent, otherwise 1 + a 24-bit mask, exactly representable in binary32.
 * Each posed point tile packs two 128² maps vertically. Range 3 is reserved
 * for the shell. World faces and cascades keep their original layout. */
static inline unsigned wired_shadow_face_mask(float encoded) {
	return encoded > 0 ? (unsigned)encoded - 1u : 0;
}
static inline int wired_shadow_point_model(unsigned i) {
	return i >= WIRED_POINT_FACES && i < WIRED_CSM_BASE;
}
typedef struct { float config[4], cascade[3][16]; } wiredShadowParams_t;
#define WIRED_SHADOW_BYTES (sizeof(wiredShadowParams_t) + (WIRED_CSM_OFFSET + 3u * WIRED_CSM_PLANE) * sizeof(float))

static inline unsigned wired_shadow_offset(unsigned i) {
	if (i < WIRED_POINT_FACES) return i * WIRED_POINT_TEXELS;
	if (i < WIRED_CSM_BASE) return WIRED_POSED_OFFSET + (i - WIRED_POINT_FACES) * 2u * WIRED_POINT_TEXELS;
	return WIRED_CSM_OFFSET + (i - WIRED_CSM_BASE) * WIRED_CSM_TEXELS;
}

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
	return wired_shadow_point_model(i) || i >= WIRED_CSM_MODEL_BASE;
}

static inline int wired_shadow_active(const wiredPointShadows_t *s, unsigned i) {
	if (wired_shadow_point_model(i)) {
		unsigned mask = wired_shadow_face_mask(s->params.config[1]) | wired_shadow_face_mask(s->params.config[3]);
		return i-WIRED_POINT_FACES < s->count*WIRED_SHADOW_FACES && (mask & (1u << (i-WIRED_POINT_FACES)));
	}
	if (i >= WIRED_SHADOW_SHELL_BASE && !s->params.config[3]) return 0;
	if (wired_shadow_model_layer(i) && !s->params.config[1]) return 0;
	return i >= WIRED_CSM_BASE ? s->params.config[2] != 0 : i%WIRED_POINT_FACES < s->count*WIRED_SHADOW_FACES;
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
