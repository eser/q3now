// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Shared geometry projection for the loading screen and arena card.

#include "client.h"
#include "../qcommon/qfiles.h"
#include "../qcommon/surfaceflags.h"
LOG_DECLARE_CHANNEL( ch_client, "client" );

mapPreview_t cl_mapPreview;

/*
================
CL_ClearMapPreview
================
*/
void CL_ClearMapPreview( void ) {
	memset( &cl_mapPreview, 0, sizeof( cl_mapPreview ) );
}

// All formats supply surface-local indices. A sorted undirected pair occurs
// once on the boundary and twice on a triangulation seam.
typedef struct { int a, b; } wiredPlanPair_t;
typedef struct {
	mapPreview_t *plan;
	int side;
	float scale;
	byte *pixels;
} wiredPlanRaster_t;

static int wired_plan_compare( const void *left, const void *right ) {
	const wiredPlanPair_t *a = left, *b = right;
	return a->a == b->a ? a->b - b->b : a->a - b->a;
}

static void wired_plan_line( wiredPlanRaster_t *r, const vec3_t a, const vec3_t b ) {
	mapPreview_t *p = r->plan;
	if ( a[0] == b[0] && a[1] == b[1] ) return;
	p->numEdges++;
	if ( !r->pixels ) return;
	float x = (r->side-1)*0.5f + (a[0] - (p->minX+p->maxX)*0.5f) * r->scale;
	float y = (r->side-1)*0.5f + (a[1] - (p->minY+p->maxY)*0.5f) * r->scale;
	float u = (b[0]-a[0]) * r->scale, v = (b[1]-a[1]) * r->scale;
	float extent = fmaxf( fabsf( u ), fabsf( v ) );
	if ( !(extent <= r->side) ) return;
	int steps = MAX( 1, (int)ceilf( extent ) );
	float z = (a[2]*0.5f + b[2]*0.5f - p->minZ) / MAX( 1.0f, p->maxZ-p->minZ );
	// Preserve dim lower floors under bright upper edges, independently of
	// face ordering. Bilinear coverage keeps thin diagonals continuous.
	float opacity = 0.48f + 0.52f * z;
	for ( int j = 0; j <= steps; ++j ) {
		float px = x + u * j / steps, py = y + v * j / steps;
		if ( !(px >= 0 && px < r->side-1 && py >= 0 && py < r->side-1) ) continue;
		int ix = (int)px, iy = (int)py;
		float fx = px-ix, fy = py-iy;
		for ( int k = 0; k < 4; ++k ) {
			float coverage = (k & 1 ? fx : 1-fx) * (k & 2 ? fy : 1-fy);
			byte *alpha = r->pixels + 4 * ((iy+(k>>1))*r->side + ix+(k&1)) + 3;
			int value = (int)(opacity * coverage * 355);
			*alpha = MAX( *alpha, MIN( value, 255 ) );
		}
	}
}

// Trace quadratic Bezier boundaries without drawing the control cage.
static void wired_plan_curve( wiredPlanRaster_t *r, const drawVert_t *v, int stride, int count ) {
	for ( int i = 0; i + 2 < count; i += 2 ) {
		const drawVert_t *a = v + i * stride;
		vec3_t prev, pt;
		VectorCopy( a->xyz, prev );
		for ( int j = 1; j <= 8; ++j ) {
			float t = j * 0.125f, s = 1-t;
			for ( int k = 0; k < 3; ++k )
				pt[k] = s*s*a->xyz[k] + 2*s*t*a[stride].xyz[k] + t*t*a[2*stride].xyz[k];
			wired_plan_line( r, prev, pt );
			VectorCopy( pt, prev );
		}
	}
}

static qboolean wired_plan_surface( const mapFile_t *map, const dsurface_t *s ) {
	if ( s->surfaceType != MST_PLANAR && s->surfaceType != MST_TRIANGLE_SOUP &&
	     s->surfaceType != MST_PATCH ) return qfalse;
	if ( s->shaderNum >= 0 && s->shaderNum < map->numShaders &&
	     (map->shaders[s->shaderNum].surfaceFlags & (SURF_SKY | SURF_NODRAW)) ) return qfalse;
	if ( s->firstVert < 0 || s->numVerts < 3 || s->numVerts > map->numDrawVerts ||
	     s->firstVert > map->numDrawVerts - s->numVerts ) return qfalse;
	if ( s->surfaceType == MST_PATCH ) {
		int w = s->patchWidth, h = s->patchHeight;
		return w >= 3 && h >= 3 && (w & 1) && (h & 1) && w <= s->numVerts / h;
	}
	return map->drawIndexes && s->firstIndex >= 0 && s->numIndexes >= 3 &&
	       s->numIndexes <= MAX_MAP_DRAW_INDEXES && s->numIndexes <= map->numDrawIndexes &&
	       s->firstIndex <= map->numDrawIndexes - s->numIndexes;
}

static void wired_plan_geometry( const mapFile_t *map, mapPreview_t *plan, int side ) {
	int largest = 0;
	qboolean *use = Z_Malloc( map->numSurfaces * sizeof( *use ) );
	for ( int i = 0; i < map->numSurfaces; ++i ) {
		const dsurface_t *s = &map->surfaces[i];
		use[i] = wired_plan_surface( map, s );
		if ( !use[i] ) continue;
		const drawVert_t *verts = map->drawVerts + s->firstVert;
		for ( int j = 0; j < s->numVerts; ++j ) {
			const float *v = verts[j].xyz;
			if ( !isfinite( v[0] ) || !isfinite( v[1] ) || !isfinite( v[2] ) ) {
				use[i] = qfalse;
				break;
			}
		}
		if ( !use[i] ) continue;
		if ( s->surfaceType != MST_PATCH ) largest = MAX( largest, s->numIndexes );
		for ( int j = 0; j < s->numVerts; ++j ) {
			const float *v = verts[j].xyz;
			if ( !plan->numSurfaces && !j ) {
				plan->minX = plan->maxX = v[0];
				plan->minY = plan->maxY = v[1];
				plan->minZ = plan->maxZ = v[2];
			}
			plan->minX = MIN( plan->minX, v[0] ); plan->maxX = MAX( plan->maxX, v[0] );
			plan->minY = MIN( plan->minY, v[1] ); plan->maxY = MAX( plan->maxY, v[1] );
			plan->minZ = MIN( plan->minZ, v[2] ); plan->maxZ = MAX( plan->maxZ, v[2] );
		}
		plan->numSurfaces++;
	}
	float span = MAX( plan->maxX-plan->minX, plan->maxY-plan->minY );
	if ( !(span > 0 && isfinite( span ) && isfinite( plan->maxZ-plan->minZ )) ) {
		Z_Free( use );
		return;
	}
	// TGA uses a bottom-left origin, as does projected world XY.
	char path[MAX_QPATH];
	Com_sprintf( path, sizeof( path ), "cache/plan_v2_%08x_%d.tga", (unsigned)map->checksum, side );
	const int bytes = 18 + 4 * side * side;
	byte *tga = NULL;
	if ( !map->checksum || FS_ReadFile( path, NULL ) != bytes ) {
		tga = Z_Malloc( bytes );
		memset( tga, 0, 18 );
		tga[2] = 2;
		tga[12] = tga[14] = side & 255;
		tga[13] = tga[15] = side >> 8;
		tga[16] = 32;
		tga[17] = 8;
		for ( int i = 18; i < bytes; i += 4 ) {
			tga[i] = tga[i+1] = tga[i+2] = 255;
			tga[i+3] = 0;
		}
	}
	wiredPlanRaster_t raster = { plan, side, (side - WIRED_PLAN_MARGIN) / span, tga ? tga+18 : NULL };
	wiredPlanPair_t *pairs = largest ? Z_Malloc( largest * sizeof( *pairs ) ) : NULL;
	for ( int i = 0; i < map->numSurfaces; ++i ) {
		if ( !use[i] ) continue;
		const dsurface_t *s = &map->surfaces[i];
		const drawVert_t *v = map->drawVerts + s->firstVert;
		if ( s->surfaceType == MST_PATCH ) {
			int w = s->patchWidth, h = s->patchHeight;
			wired_plan_curve( &raster, v, 1, w );
			wired_plan_curve( &raster, v + (h-1)*w, 1, w );
			wired_plan_curve( &raster, v, w, h );
			wired_plan_curve( &raster, v + w-1, w, h );
			continue;
		}
		int count = 0;
		for ( int j = 0; j + 2 < s->numIndexes; j += 3 ) {
			const int *tri = map->drawIndexes + s->firstIndex + j;
			if ( (unsigned)tri[0] >= (unsigned)s->numVerts || (unsigned)tri[1] >= (unsigned)s->numVerts ||
			     (unsigned)tri[2] >= (unsigned)s->numVerts ) continue;
			if ( tri[0] == tri[1] || tri[1] == tri[2] || tri[0] == tri[2] ) continue;
			for ( int k = 0; k < 3; ++k ) {
				int a = tri[k], b = tri[(k+1)%3];
				pairs[count++] = (wiredPlanPair_t){ MIN( a,b ), MAX( a,b ) };
			}
		}
		qsort( pairs, count, sizeof( *pairs ), wired_plan_compare );
		for ( int j = 0; j < count; ) {
			int first = j++;
			while ( j < count && !wired_plan_compare( pairs+first, pairs+j ) ) ++j;
			if ( j == first+1 )
				wired_plan_line( &raster, v[pairs[first].a].xyz, v[pairs[first].b].xyz );
		}
	}
	if ( pairs ) Z_Free( pairs );
	Z_Free( use );
	if ( tga ) {
		if ( plan->numEdges ) FS_WriteFile( path, tga, bytes );
		Z_Free( tga );
	}
	if ( plan->numEdges ) {
		Q_strncpyz( plan->texturePath, path, sizeof( plan->texturePath ) );
		plan->textureGeneration = cls.glconfigGeneration;
		plan->texture = re.RegisterShaderNoMip( path );
	}
}

/*
================
CL_MapPreview_AddMarker
================
*/
static void CL_MapPreview_AddMarker( mapPreview_t *preview, float x, float y, int type ) {
	mapPreviewMarker_t *marker;

	if ( preview->numMarkers >= MAP_PREVIEW_MAX_MARKERS ) {
		return;
	}

	marker = &preview->markers[preview->numMarkers];
	marker->x = x;
	marker->y = y;
	marker->type = type;
	preview->numMarkers++;
}

/*
================
CL_MapPreview_ParseEntities

Parse the entity text lump for spawn points, items, and flags.
Entity format: { "key" "value" ... }
================
*/
static void CL_MapPreview_ParseEntities( mapPreview_t *preview, const char *entityString, int entityLen ) {
	const char *p;
	char key[MAX_VALUE];
	char value[MAX_VALUE];
	char classname[MAX_VALUE];
	float origin[3];
	qboolean hasOrigin;
	int markerType;

	if ( !entityString || entityLen <= 0 ) {
		return;
	}

	qboolean world = qtrue;
	p = entityString;

	while ( p && *p ) {
		// Skip whitespace
		while ( *p && ( *p == ' ' || *p == '\t' || *p == '\n' || *p == '\r' ) ) {
			p++;
		}
		if ( !*p ) break;

		// Expect opening brace
		if ( *p != '{' ) {
			break;
		}
		p++;

		classname[0] = '\0';
		origin[0] = origin[1] = origin[2] = 0.0f;
		hasOrigin = qfalse;

		// Parse key-value pairs
		while ( 1 ) {
			// Skip whitespace
			while ( *p && ( *p == ' ' || *p == '\t' || *p == '\n' || *p == '\r' ) ) {
				p++;
			}
			if ( !*p ) break;

			// Check for closing brace
			if ( *p == '}' ) {
				p++;
				break;
			}

			// Parse key (quoted string)
			if ( *p != '"' ) {
				p++;
				continue;
			}
			p++; // skip opening quote
			{
				int i = 0;
				while ( *p && *p != '"' && i < (int)(sizeof(key) - 1) ) {
					key[i++] = *p++;
				}
				key[i] = '\0';
			}
			if ( *p == '"' ) p++; // skip closing quote

			// Skip whitespace between key and value
			while ( *p && ( *p == ' ' || *p == '\t' ) ) {
				p++;
			}

			// Parse value (quoted string)
			if ( *p != '"' ) {
				continue;
			}
			p++; // skip opening quote
			{
				int i = 0;
				while ( *p && *p != '"' && i < (int)(sizeof(value) - 1) ) {
					value[i++] = *p++;
				}
				value[i] = '\0';
			}
			if ( *p == '"' ) p++; // skip closing quote

			if ( world && !Q_stricmp( key, "message" ) )
				Q_strncpyz( preview->title, value, sizeof( preview->title ) );
			// Process key-value pair
			if ( !Q_stricmp( key, "classname" ) ) {
				// The shared loader namespaces Quake 1 entities.
				const char *name = !Q_stricmpn( value, "q1_", 3 ) ? value + 3 : value;
				Q_strncpyz( classname, name, sizeof( classname ) );
			} else if ( !Q_stricmp( key, "origin" ) ) {
				if ( sscanf( value, "%f %f %f", &origin[0], &origin[1], &origin[2] ) == 3 ) {
					hasOrigin = qtrue;
				}
			}
		}

		world = qfalse;
		// Determine marker type from classname
		if ( classname[0] && hasOrigin ) {
			markerType = -1;

			if ( !Q_stricmp( classname, "info_player_deathmatch" ) ||
			     !Q_stricmp( classname, "info_player_start" ) ) {
				markerType = 0; // spawn
			} else if ( !Q_stricmpn( classname, "item_", 5 ) ||
			            !Q_stricmpn( classname, "weapon_", 7 ) ||
			            !Q_stricmpn( classname, "ammo_", 5 ) ||
			            !Q_stricmpn( classname, "holdable_", 9 ) ) {
				markerType = 1; // item
			} else if ( !Q_stricmpn( classname, "team_CTF_", 9 ) ) {
				markerType = 2; // flag
			}

			if ( markerType >= 0 ) {
				CL_MapPreview_AddMarker( preview, origin[0], origin[1], markerType );
			}
		}
	}
}

/*
================
CL_BuildMapPreview

Project the shared map loader's render geometry for the loading screen.
================
*/
void CL_BuildMapPreview( const char *mapname ) {
	wired_build_map_preview( mapname, &cl_mapPreview, qfalse );
}

void wired_build_map_preview( const char *mapname, mapPreview_t *preview, qboolean thumbnail ) {
	memset( preview, 0, sizeof( *preview ) );

	if ( !mapname || !mapname[0] ) {
		return;
	}

	// Build BSP path
	char bspPath[MAX_QPATH];
	Com_sprintf( bspPath, sizeof( bspPath ), "maps/%s.bsp", mapname );

	mapFile_t *bsp;
	if ( !Map_Load( bspPath, &bsp, MAP_LOAD_FLAG_RENDER_ONLY ) ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_client), "CL_BuildMapPreview: could not open %s\n", bspPath );
		return;
	}

	if ( bsp->drawVerts && bsp->surfaces && bsp->numSurfaces > 0 && bsp->numSurfaces <= MAX_MAP_DRAW_SURFS )
		wired_plan_geometry( bsp, preview, thumbnail ? 128 : WIRED_PLAN_SIZE );
	if ( bsp->entityString && bsp->entityStringLength > 0 ) {
		// Bound the parser even for a lump without a trailing terminator.
		int len = bsp->entityStringLength;
		char *entities = Z_Malloc( len + 1 );
		memcpy( entities, bsp->entityString, len );
		entities[len] = 0;
		CL_MapPreview_ParseEntities( preview, entities, len );
		Z_Free( entities );
	}
	Map_Free( bsp );

	if ( preview->numEdges > 0 || preview->numMarkers > 0 ) {
		preview->valid = qtrue;
		Com_Log( SEV_DEBUG, LOG_CH(ch_client), "CL_BuildMapPreview: %s -> %d edges, %d markers\n",
			bspPath, preview->numEdges, preview->numMarkers );
	}
}
