// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#pragma once

#include "../../qcommon/q_shared.h"
#include "../../qcommon/qfiles.h"
#include <math.h>
#include <stdio.h>
#include <stddef.h>

/* ---- MDL on-disk constants ---- */
/* "IDPO" as little-endian 32-bit int */
#define MDL_IDENT   (('O'<<24)+('P'<<16)+('D'<<8)+'I')
#define MDL_VERSION 6

/* Onseam flag in dstvert_t.onseam */
#define MDL_ONSEAM  0x0020

/* Skin type values */
#define ALIAS_SKIN_SINGLE  0
#define ALIAS_SKIN_GROUP   1

/* Frame type values */
#define ALIAS_FRAME_SINGLE 0
#define ALIAS_FRAME_GROUP  1

/* ---- MDL on-disk structs ---- */

typedef struct {
    int32_t  ident;
    int32_t  version;
    float    scale[3];
    float    scale_origin[3];
    float    boundingradius;
    float    eyeposition[3];
    int32_t  numskins;
    int32_t  skinwidth;
    int32_t  skinheight;
    int32_t  numverts;
    int32_t  numtris;
    int32_t  numframes;
    int32_t  synctype;
    int32_t  flags;
    float    size;
} dmdl_t;

typedef struct {
    int32_t  onseam;
    int32_t  s;
    int32_t  t;
} mdl_stvert_t;

typedef struct {
    int32_t  facesfront;
    int32_t  vertindex[3];
} mdl_triangle_t;

typedef struct {
    byte  v[3];
    byte  lightnormalindex;
} mdl_trivertx_t;

typedef struct {
    mdl_trivertx_t  bboxmin;
    mdl_trivertx_t  bboxmax;
    char            name[16];
} mdl_aliasframe_t;

typedef struct {
    int32_t         numframes;
    mdl_trivertx_t  bboxmin;
    mdl_trivertx_t  bboxmax;
} mdl_aliasgroup_t;

// Private marker on a generated MD3, never written to disk.
#define WIRED_MDL_HALF_SCALE 0x574d4432

// Borrow skin and frame bytes until the caller finishes building its model.
// The seam map splits only vertices shared by both halves of the skin.
typedef struct {
	int width, height, skins, triangles, vertices, frames;
	int packingScale; // Common to all frames of a synthetic MD3.
	float scale[3], origin[3];
	const byte *skin[MD3_MAX_SHADERS];
	char skinName[MD3_MAX_SHADERS][MAX_QPATH];
	char name[MD3_MAX_FRAMES][16];
	const mdl_trivertx_t *pose[MD3_MAX_FRAMES];
	int source[MD3_MAX_VERTS * 2];
	float uv[MD3_MAX_VERTS * 2][2];
	uint32_t indices[MD3_MAX_TRIANGLES * 3];
} wired_mdl_t;

static inline int wired_mdl_int( const byte *p ) {
	int32_t v;
	memcpy( &v, p, sizeof(v) );
	return LittleLong( v );
}

static inline float wired_mdl_position( const wired_mdl_t *m, int frame, int vertex, int axis ) {
	return m->origin[axis] + m->scale[axis] * m->pose[frame][m->source[vertex]].v[axis];
}

static inline qboolean wired_mdl_parse( wired_mdl_t *m, const byte *p, size_t size, const char *path ) {
	const byte *end = p + size;
	dmdl_t h;
	if ( size < sizeof(h) ) return qfalse;
	memcpy( &h, p, sizeof(h) );
	p += sizeof(h);
	if ( LittleLong(h.ident) != MDL_IDENT || LittleLong(h.version) != MDL_VERSION ) return qfalse;
	int verts = LittleLong(h.numverts), frames = LittleLong(h.numframes);
	m->width = LittleLong(h.skinwidth);
	m->height = LittleLong(h.skinheight);
	m->skins = LittleLong(h.numskins);
	m->triangles = LittleLong(h.numtris);
	if ( m->width < 1 || m->width > 4096 || m->height < 1 || m->height > 4096 ||
	     m->skins < 1 || m->skins > MD3_MAX_SHADERS || verts < 1 || verts > MD3_MAX_VERTS ||
	     m->triangles < 1 || m->triangles > MD3_MAX_TRIANGLES || frames < 1 || frames > MD3_MAX_FRAMES )
		return qfalse;
	for ( int a = 0; a < 3; a++ ) {
		m->scale[a] = LittleFloat(h.scale[a]);
		m->origin[a] = LittleFloat(h.scale_origin[a]);
		if ( !isfinite(m->origin[a]) || !isfinite(m->scale[a]) ) return qfalse;
	}

	// Many characters use "body.mdl". Give each full path its own skin keys.
	uint64_t hash = UINT64_C(14695981039346656037);
	for ( ; *path; path++ ) hash = (hash ^ (byte)*path) * UINT64_C(1099511628211);
	size_t pixels = (size_t)m->width * m->height;
	for ( int i = 0; i < m->skins; i++ ) {
		if ( end - p < 4 ) return qfalse;
		int type = wired_mdl_int(p), count = 1;
		p += 4;
		if ( type == ALIAS_SKIN_GROUP ) {
			if ( end - p < 4 ) return qfalse;
			count = wired_mdl_int(p);
			p += 4;
			if ( count < 1 || count > (end - p) / 4 ) return qfalse;
			p += count * 4u;
		} else if ( type != ALIAS_SKIN_SINGLE ) return qfalse;
		if ( (size_t)count > (size_t)(end - p) / pixels ) return qfalse;
		m->skin[i] = p; // Use the first image of a timed skin group.
		snprintf( m->skinName[i], MAX_QPATH, "*mdl_%016llx_skin%d", (unsigned long long)hash, i );
		p += pixels * count;
	}

	const byte *st = p;
	if ( (size_t)(end - p) < verts * sizeof(mdl_stvert_t) ) return qfalse;
	p += verts * sizeof(mdl_stvert_t);
	if ( (size_t)(end - p) < m->triangles * sizeof(mdl_triangle_t) ) return qfalse;
	int remap[MD3_MAX_VERTS][2];
	memset( remap, 0, sizeof(remap) );
	m->vertices = 0;
	for ( int i = 0; i < m->triangles; i++, p += sizeof(mdl_triangle_t) ) {
		for ( int j = 0; j < 3; j++ ) {
			int v = wired_mdl_int(p + 4 + 4*j);
			if ( v < 0 || v >= verts ) return qfalse;
			const byte *uv = st + v * sizeof(mdl_stvert_t);
			int back = !wired_mdl_int(p) && (wired_mdl_int(uv) & MDL_ONSEAM);
			if ( !remap[v][back] ) {
				int n = m->vertices++;
				remap[v][back] = n + 1;
				m->source[n] = v;
				m->uv[n][0] = (wired_mdl_int(uv+4) + 0.5f) / m->width + back * 0.5f;
				m->uv[n][1] = (wired_mdl_int(uv+8) + 0.5f) / m->height;
			}
			m->indices[3*i+j] = remap[v][back] - 1;
		}
	}

	m->packingScale = 1;
	m->frames = 0;
	for ( int i = 0; i < frames; i++ ) {
		if ( end - p < 4 ) return qfalse;
		int type = wired_mdl_int(p), count = 1;
		p += 4;
		if ( type == ALIAS_FRAME_GROUP ) {
			if ( (size_t)(end - p) < sizeof(mdl_aliasgroup_t) ) return qfalse;
			count = wired_mdl_int(p);
			p += sizeof(mdl_aliasgroup_t);
			if ( count < 1 || count > (end - p) / 4 ) return qfalse;
			p += count * 4u;
		} else if ( type != ALIAS_FRAME_SINGLE ) return qfalse;
		if ( count > MD3_MAX_FRAMES - m->frames ) return qfalse;
		while ( count-- ) {
			if ( (size_t)(end - p) < sizeof(mdl_aliasframe_t) + verts * sizeof(mdl_trivertx_t) ) return qfalse;
			int f = m->frames++;
			memcpy( m->name[f], p + offsetof(mdl_aliasframe_t, name), 15 );
			m->name[f][15] = 0;
			p += sizeof(mdl_aliasframe_t);
			m->pose[f] = (const mdl_trivertx_t *)p;
			p += verts * sizeof(mdl_trivertx_t);
			for ( int v = 0; v < m->vertices; v++ ) {
				if ( m->pose[f][m->source[v]].lightnormalindex >= NUMVERTEXNORMALS ) return qfalse;
				for ( int a = 0; a < 3; a++ ) {
					float x = wired_mdl_position(m, f, v, a) / MD3_XYZ_SCALE;
					// MDL positions are floats. A tall model can exceed the
					// signed 1/64-unit range of an MD3 vertex (e.g. Old One).
					if ( !(x >= -65536 && x < 65536) ) return qfalse;
					if ( x < -32768 || x >= 32768 ) m->packingScale = 2;
				}
			}
		}
	}
	return qtrue;
}
