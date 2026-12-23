// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_Q1_BRUSH_H
#define WIRED_RENDER_Q1_BRUSH_H

#include "render_submission.h"
#include "render_q1_miptex.h"
#include "maps/map_format_registry.h"
#include <stdio.h>
#include <stdlib.h>
#include <strings.h>

static inline int wired_q1_is_prop( const char *name ) {
	size_t n = strlen( name );
	return n > 4 && !strcasecmp( name + n - 4, ".bsp" );
}

/* The portable entity path has one UV stream. Resolve the face's baked
 * page at registration, keeping the original diffuse texel density and
 * exempting palette emission from modulation. No per-frame texture writes. */
static inline float wired_q1_light( const byte *page, int side, float x, float y, int channel ) {
	x = fminf( side - 1.0f, fmaxf( 0, x ) );
	y = fminf( side - 1.0f, fmaxf( 0, y ) );
	int u = (int)x, v = (int)y;
	int dx = u + 1 < side ? 3 : 0, dy = v + 1 < side ? side * 3 : 0;
	const byte *p = page + ( v * side + u ) * 3 + channel;
	float a = p[0] + ( x - u ) * ( p[dx] - p[0] );
	float b = p[dy] + ( x - u ) * ( p[dx+dy] - p[dy] );
	return ( a + ( y - v ) * ( b - a ) ) / 255.0f;
}

static inline void wired_q1_prepare_brush( renderSubmissionState_t *state, const mapFile_t *map,
		int index, renderWorldVertex_t *vertices, renderModelBatch_t *batch ) {
	const qhandle_t lightmap = batch->brushLightmap;
	batch->brushLightmap = 0;
	const dsurface_t *face = &map->surfaces[index];
	const char *texture = map->shaders[face->shaderNum].shader;
	const byte *pixels;
	uint32_t w, h;
	if ( !wired_q1_pixels( map, texture, &pixels, &w, &h ) || !face->numVerts ) return;
	int side = map->lightmapPageSize > 0 ? (int)sqrt( map->lightmapPageSize / 3.0 ) : 0;
	const byte *page = NULL;
	if ( face->lightmapNum >= 0 && face->lightmapNum < map->numLightmapPages && map->lightmapData
			&& side && side * side * 3 == map->lightmapPageSize )
		page = map->lightmapData + (size_t)face->lightmapNum * map->lightmapPageSize;
	// Opaque faces can carry the fullbright mask in alpha. Cutouts need coverage.
	const int separate = page && lightmap && texture[0] != '{';
	const int animated = texture[0] == '+' && texture[1] == '0';
	if ( !page && !animated && batch->material ) return;
	int start[2], size[2];
	float origin[2];
	for ( int axis = 0; axis < 2; ++axis ) {
		const float scale = (float)( axis ? h : w );
		float lo = 1e7f, hi = -1e7f;
		for ( int i = 0; i < face->numVerts; ++i ) {
			float st = vertices[i].texCoord[axis] * scale;
			if ( !isfinite( st ) || fabsf( st ) > 1e7f ) return;
			lo = fminf( lo, st ); hi = fmaxf( hi, st );
		}
		start[axis] = (int)floorf( lo );
		size[axis] = (int)ceilf( hi ) - start[axis];
		if ( size[axis] <= 0 || size[axis] > 1024 ) return;
		// BSP29 packs one light sample per 16 texture units, centered in its texel.
		origin[axis] = vertices[0].lightmapCoord[axis] * side - 0.5f
			+ ( start[axis] + 0.5f - vertices[0].texCoord[axis] * scale ) / 16.0f;
	}
	byte *rgba = (byte *)malloc( (size_t)size[0] * size[1] * 4 );
	if ( !rgba ) return;
	char member[MAX_QPATH];
	snprintf( member, sizeof( member ), "%s", texture );
	for ( int frame = 0; frame <= ( animated ? 10 : 0 ); ++frame ) {
		if ( frame ) {
			uint32_t fw, fh;
			member[1] = (char)( frame == 10 ? 'A' : '0' + frame );
			if ( !wired_q1_pixels( map, member, &pixels, &fw, &fh ) || fw != w || fh != h ) {
				if ( frame < 10 ) frame = 9;
				continue;
			}
		}
		for ( int y = 0; y < size[1]; ++y ) for ( int x = 0; x < size[0]; ++x ) {
			int u = ( start[0] + x ) % (int)w, v = ( start[1] + y ) % (int)h;
			if ( u < 0 ) u += (int)w;
			if ( v < 0 ) v += (int)h;
			byte color = pixels[v*w+u];
			byte *out = rgba + ( y * size[0] + x ) * 4;
			for ( int c = 0; c < 3; ++c ) {
				float light = separate || !page || color >= 224 ? 1.0f :
					wired_q1_light( page, side, origin[0] + x / 16.0f, origin[1] + y / 16.0f, c );
				out[c] = (byte)( render_q1_palette[color*3+c] * light + 0.5f );
			}
			out[3] = separate ? ( color >= 224 ? 0 : 255 ) : ( texture[0] == '{' && color == 255 ? 0 : 255 );
		}
		char key[MAX_QPATH];
		snprintf( key, sizeof( key ), "*q1/%08x/%d/%d", (unsigned)map->checksum, index, frame );
		qhandle_t handle = RenderSubmission_RegisterMaterialImage( state, RENDER_ASSET_MATERIAL,
			key, qtrue, rgba, size[0], size[1] );
		if ( !handle ) break;
		if ( frame == 10 ) batch->brushAlternate = handle;
		else batch->brushFrames[batch->brushFrameCount++] = handle;
	}
	free( rgba );
	if ( !batch->brushFrameCount ) return;
	batch->material = batch->brushFrames[0];
	if ( separate ) batch->brushLightmap = lightmap;
	for ( int i = 0; i < face->numVerts; ++i ) {
		vertices[i].texCoord[0] = ( vertices[i].texCoord[0] * w - start[0] ) / size[0];
		vertices[i].texCoord[1] = ( vertices[i].texCoord[1] * h - start[1] ) / size[1];
	}
}

static inline qhandle_t wired_q1_register_prop( renderSubmissionState_t *state,
		const refimport_t *imports, const char *name ) {
	mapFile_t *map = NULL;
	if ( !imports->Map_Load || !imports->Map_Free || state->activeWorldIndex < 0 ||
	     !imports->Map_Load( name, &map, MAP_LOAD_FLAG_RENDER_ONLY ) || !map ) return 0;
	qhandle_t handle = 0;
	if ( map->embeddedTextures && map->subModels && map->numSubModels > 0 ) {
		const dmodel_t *model = map->subModels;
		state->prepareBrush = wired_q1_prepare_brush;
		handle = wired_register_brush_geometry( state, name, map, model->firstSurface, model->numSurfaces );
	}
	imports->Map_Free( map );
	return handle;
}
#endif
