/*
===========================================================================
Copyright (C) 2024-2026 Wired engine contributors. GPLv2.
===========================================================================
*/

#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "q_shared.h"
#include "qcommon.h"
#include "qfiles.h"
#include "maps/map_format_registry.h"
#include "shader_index.h"
#include "render_q1_miptex.h"
#include "map_inventory.h"

static qboolean InventoryGrow(map_inventory_t *inv) {
	const int newcap = ( inv->capacity == 0 ) ? 64 : inv->capacity * 2;
	needed_asset_t *next = (needed_asset_t *)realloc(
		inv->entries, (size_t)newcap * sizeof( needed_asset_t ) );
	if ( !next ) return qfalse;
	inv->entries  = next;
	inv->capacity = newcap;
	return qtrue;
}

// A shader or stage can be shared by drawn and unreferenced table entries.
static void InventoryAdd( map_inventory_t *inv, asset_kind_t kind, const char *path,
		qboolean embedded, qboolean hasSurface ) {
	if ( !path || !*path ) return;
	for ( int i = 0; i < inv->count; i++ ) {
		needed_asset_t *entry = &inv->entries[i];
		if ( entry->kind == kind && !Q_stricmp( entry->path, path ) ) {
			if ( hasSurface ) entry->hasSurface = qtrue;
			return;
		}
	}
	if ( inv->count >= inv->capacity && !InventoryGrow( inv ) ) return;
	needed_asset_t *entry = &inv->entries[inv->count++];
	entry->kind = kind;
	entry->embedded = embedded;
	entry->hasSurface = hasSurface;
	Q_strncpyz( entry->path, path, sizeof( entry->path ) );
}

// Walk the entity lump, collecting noise/music keys and worldspawn
// message. The lump is a sequence of `{ key value key value ... }`
// blocks separated by whitespace; classname determines which keys
// are interesting. Defensively treats any structural surprise as
// "skip the rest of this entity block".
static void ScanEntities(map_inventory_t *inv,
                         const char *src, int src_len)
{
	(void)src_len;
	if ( !src || !*src ) return;

	ComParser  parser;
	const char *p = src;
	COM_BeginParseSession( &parser, "<bsp entities>" );

	while ( 1 ) {
		const char *tok = COM_Parse( &parser, &p );
		if ( !tok || !tok[0] ) break;
		if ( tok[0] != '{' ) continue;   /* skip stray tokens */

		// Inside an entity. Collect classname + interesting keys until '}'.
		char classname[ MAX_QPATH ];
		classname[0] = '\0';

		// Buffer interesting key/value pairs in a small fixed-size list;
		// classname might appear after them, so resolve at end-of-block.
		struct { char key[32]; char val[ 2 * MAX_QPATH ]; } pending[ 32 ];
		int                                              npending = 0;

		while ( 1 ) {
			const char *key = COM_Parse( &parser, &p );
			if ( !key || !key[0] ) goto entity_done;
			if ( key[0] == '}' ) break;

			char keybuf[ 32 ];
			Q_strncpyz( keybuf, key, sizeof( keybuf ) );

			const char *val = COM_Parse( &parser, &p );
			if ( !val || !val[0] ) goto entity_done;
			if ( val[0] == '}' ) break;

			if ( !Q_stricmp( keybuf, "classname" ) ) {
				Q_strncpyz( classname, val, sizeof( classname ) );
				continue;
			}
			if ( npending < 32 ) {
				Q_strncpyz( pending[ npending ].key, keybuf,
				            sizeof( pending[ npending ].key ) );
				Q_strncpyz( pending[ npending ].val, val,
				            sizeof( pending[ npending ].val ) );
				npending++;
			}
		}

		// Resolve pending keys against the classname.
		for ( int i = 0; i < npending; i++ ) {
			const char *k = pending[i].key;
			const char *v = pending[i].val;

			// noise / noise1..noise9
			if ( !Q_stricmp( k, "noise" )
			  || ( !Q_stricmpn( k, "noise", 5 ) && k[5] >= '1' && k[5] <= '9' && k[6] == '\0' ) ) {
				// Q3 convention: a leading '*' means the sound is
				// on the model (e.g. "*falling1"); not a real file
				// path. Engine resolves these via the player-model
				// sound table; tool ignores them.
				if ( v[0] == '*' ) continue;
				InventoryAdd( inv, ASSET_KIND_SOUND, v, qfalse, qfalse );
				continue;
			}
			// music — worldspawn only
			if ( !Q_stricmp( k, "music" ) && !Q_stricmp( classname, "worldspawn" ) ) {
				// CG_StartMusic parses separate intro and loop qpaths. Preserve
				// explicit extensions so only declared aliases can redirect them.
				ComParser music = { 0 };
				for ( int track = 0; track < 2; ++track ) {
					const char *name = COM_Parse( &music, &v );
					if ( !name || !*name ) break;
					InventoryAdd( inv, ASSET_KIND_MUSIC, name, qfalse, qfalse );
				}
				continue;
			}
			// worldspawn message → meta longname
			if ( !Q_stricmp( k, "message" ) && !Q_stricmp( classname, "worldspawn" ) ) {
				Q_strncpyz( inv->worldspawn_message, v,
				            sizeof( inv->worldspawn_message ) );
				continue;
			}
		}

entity_done: ;
	}
}

qboolean MapInventory_Build(const char *mapname,
                            const struct shader_index_s *idx,
                            map_inventory_t *out)
{
	if ( !mapname || !*mapname || !out ) return qfalse;
	memset( out, 0, sizeof( *out ) );

	char path[ MAX_QPATH ];
	Com_sprintf( path, sizeof( path ), "maps/%s.bsp", mapname );

	mapFile_t *bsp = NULL;
	if ( !Map_Load( path, &bsp, MAP_LOAD_FLAG_RENDER_ONLY ) || !bsp ) {
		return qfalse;
	}

	extern const mapFormat_t bspFormatQ1;
	byte *used = bsp->numShaders > 0 ? calloc( (size_t)bsp->numShaders, 1 ) : NULL;
	if ( bsp->numShaders > 0 && !used ) {
		Map_Free( bsp );
		return qfalse;
	}
	for ( int i = 0; i < bsp->numSurfaces; i++ ) {
		int index = bsp->surfaces[i].shaderNum;
		if ( index >= 0 && index < bsp->numShaders ) used[index] = 1;
	}

	// 1. Walk shader table. Each dshader_t.shader becomes:
	//    - the shader entry itself,
	//    - all of its stage_maps (if the shader is in our index), or
	//    - a same-named texture (bare-shader fallback).
	for ( int i = 0; i < bsp->numShaders; i++ ) {
		const char *sname = bsp->shaders[i].shader;
		if ( !sname || !*sname ) continue;
		// q3map sentinel for unassigned/null surfaces — not a real
		// asset reference. Engine substitutes the default shader at
		// load time, so neither the shader entry nor a bare-shader
		// texture fallback should land in the inventory.
		if ( !Q_stricmp( sname, "noshader" ) ) continue;
		if ( bsp->format == &bspFormatQ1 && ( bsp->shaders[i].surfaceFlags & SURF_NODRAW )
				&& ( !Q_stricmp( sname, "*q1_hull1_clip" ) || !Q_stricmp( sname, "*q1_water" )
				|| !Q_stricmp( sname, "*q1_slime" ) || !Q_stricmp( sname, "*q1_lava" ) ) ) {
			continue; // Collision and liquid markers synthesized by the Q1 adapter.
		}
		char image[MAX_QPATH];
		qboolean embedded = RenderQ1Miptex_MaterialImage( bsp, sname, image )
			&& RenderQ1Miptex_HasPixels( bsp, sname );
		InventoryAdd( out, ASSET_KIND_SHADER, sname, embedded, used[i] );
		if ( embedded ) continue;

		// Stage-map paths from a known shader become TEXTURE entries.
		// The bare-shader → same-named-image fallback is NOT mirrored
		// as a second TEXTURE row — that was producing duplicate
		// "shader X / texture X" rows in the unresolved listing.
		// Asset_IsAvailable for ASSET_KIND_SHADER now probes both
		// the shader index AND R_ImageResolves, so a single SHADER
		// entry covers both engine-side resolution paths.
		const shader_def_t *def = ShaderIndex_Find( idx, sname );
		if ( def && def->stage_map_count > 0 ) {
			for ( int s = 0; s < def->stage_map_count; s++ ) {
				if ( !def->stage_maps[s] ) continue;
				// Preserve the authored spelling. Explicit image extensions
				// are exact under the VFS contract and may resolve only through
				// a declared fs-alias; stripping here hid broken imported shader
				// references from the offline audit.
				InventoryAdd( out, ASSET_KIND_TEXTURE, def->stage_maps[s], qfalse, used[i] );
			}
		}
	}

	free( used );

	// 2. Copy entity string out before Map_Free reclaims it.
	if ( bsp->entityStringLength > 0 && bsp->entityString ) {
		out->entity_string = (char *)malloc( (size_t)bsp->entityStringLength + 1 );
		if ( out->entity_string ) {
			memcpy( out->entity_string, bsp->entityString, (size_t)bsp->entityStringLength );
			out->entity_string[ bsp->entityStringLength ] = '\0';
			out->entity_string_length = bsp->entityStringLength;
		}
	}

	// 3. Scan the (now tool-owned) entity string for sound/music refs.
	if ( out->entity_string ) {
		ScanEntities( out, out->entity_string, out->entity_string_length );
	}

	Map_Free( bsp );
	return qtrue;
}

void MapInventory_Free(map_inventory_t *inv) {
	if ( !inv ) return;
	free( inv->entries );
	free( inv->entity_string );
	memset( inv, 0, sizeof( *inv ) );
}
