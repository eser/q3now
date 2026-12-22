// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "qfiles.h"


typedef struct cmWorld_s cmWorld_t;
typedef void *(*cmAlloc_t)( void *owner, size_t bytes );
void wired_cm_set_server_allocator( void *owner, cmAlloc_t alloc );
void CM_PublishMapProfile( int bspVersion );
cmWorld_t *CM_CreateWorld( void *owner, cmAlloc_t alloc );
// Borrowed by server workers only until the server joins them before Level reset.
cmWorld_t *wired_cm_server_world( void );
// Bind only around synchronous CM calls. NULL selects the server world.
cmWorld_t *CM_BindWorld( cmWorld_t *world );
void		CM_LoadMap( const char *name, qboolean clientload, int *checksum);
void		CM_ClearMap( void );
void		CM_ValidateMap( const char *context );
void CM_BindStatsOwner( void );   // the calling thread owns the trace statistics counters
clipHandle_t CM_InlineModel( int index );		// 0 = world, 1 + are bmodels
clipHandle_t CM_TempBoxModel( const vec3_t mins, const vec3_t maxs, int capsule );

void		CM_ModelBounds( clipHandle_t model, vec3_t mins, vec3_t maxs );

int			CM_NumClusters (void);
int			CM_NumInlineModels( void );
/* Whole-map "is there any water/slime/lava?", answered from loaded brush/leaf
   contents. Lets a caller skip a liquid-only sweep on a dry map. Conservative:
   true means somewhere, not here — per-point tests still need CM_PointContents. */
qboolean	CM_HasLiquid( void );
char		*CM_EntityString (void);

// returns an ORed contents mask
int			CM_PointContents( const vec3_t p, clipHandle_t model );
int			CM_TransformedPointContents( const vec3_t p, clipHandle_t model, const vec3_t origin, const vec3_t angles );

void		CM_BoxTrace( trace_t *results, const vec3_t start, const vec3_t end,
						const vec3_t mins, const vec3_t maxs,
						clipHandle_t model, int brushmask, qboolean capsule );
void		CM_TransformedBoxTrace( trace_t *results, const vec3_t start, const vec3_t end,
						const vec3_t mins, const vec3_t maxs,
						clipHandle_t model, int brushmask,
						const vec3_t origin, const vec3_t angles, qboolean capsule );

void		CM_BiSphereTrace( trace_t *results, const vec3_t start, const vec3_t end,
						float startRadius, float endRadius, clipHandle_t model, int brushmask );
void		CM_TransformedBiSphereTrace( trace_t *results, const vec3_t start, const vec3_t end,
						float startRadius, float endRadius, clipHandle_t model, int brushmask,
						const vec3_t origin );

// Runtime triangle-soup collision registration.
// Used by IQM models (or any other caller with raw triangle geometry)
// to register a clipHandle_t that can be used with CM_BoxTrace /
// CM_TransformedBoxTrace. Returns 0 on failure. Handles persist until
// CM_ClearMap is called.
clipHandle_t	CM_RegisterTriangleSoup( const char *name, const vec3_t *vertexes,
	int numVertexes, const int *indexes, int numIndexes );
clipHandle_t	CM_LoadIQMGeometry( const char *name );

byte		*CM_ClusterPVS (int cluster);

int			CM_PointLeafnum( const vec3_t p );

// only returns non-solid leafs
// overflow if return listsize and if *lastLeaf != list[listsize-1]
int			CM_BoxLeafnums( const vec3_t mins, const vec3_t maxs, int *list,
		 					int listsize, int *lastLeaf );

int			CM_LeafCluster (int leafnum);
int			CM_LeafArea (int leafnum);

void		CM_AdjustAreaPortalState( int area1, int area2, qboolean open );
qboolean	CM_AreasConnected( int area1, int area2 );

int			CM_WriteAreaBits( byte *buffer, int area );

// cm_patch.c
void CM_DrawDebugSurface( void (*drawPoly)(int color, int numPoints, float *points) );

int			CM_NumBrushes( void );
void		CM_GetBrushData( int idx, int *contents, int *shaderNum, const char **shaderName,
							float mins[3], float maxs[3], int *numsides );
void		CM_GetBrushSideData( int brushIdx, int sideIdx, int *planeNum, float normal[3],
								 float *dist, int *shaderNum, const char **shaderName );

// Q1 clipnode data — called by bsp_q1.c during map load.
void CMQ1_StoreClipnodes( const q1_dclipnode_t *cn, int numCn,
                          const int *hull1Roots, const int *hull0Roots, int numSubmodels );
void CMQ1_StoreLeafContents( const int *contents, int numLeafs );

// Origin-space nav geometry: the canonical-brush face soup for the current map
// (same brushes the runtime tracer uses), Z-translated to standing-origin height;
// XY player-radius is handled by the bake's walkableRadius erosion. Verts are
// Quake-space; areas are navAreaId_t (GROUND/WATER/LAVA). Returns qfalse if no
// geometry. Free with CM_FreeNavGeometry.
qboolean CM_BuildNavGeometry( float **outVerts, int *outNumVerts,
                              int **outTris, unsigned char **outAreas, int *outNumTris );
void CM_FreeNavGeometry( float *verts, int *tris, unsigned char *areas );

// Is p inside TRUE solid (hull-0 on Q1, native SOLID contents on Q3)? Clip and
// liquid contents are NOT solid here. This is the same test the nav soup's
// internal-face cull uses; the bake's ceiling-less-column guard shares it so both
// stages agree on what "solid" means.
qboolean CM_NavPointSolidPublic( const vec3_t p );

// Collision tracer vtable instances, opaquely exposed so a map format can DECLARE
// which collision method it uses (mapFormat_t.tracer = &cmTracer_q*) without the
// maps layer seeing cmTracer_t's layout (struct cmTracer_s stays forward-declared
// here; its definition lives in cm_local.h). A format just takes the address; only
// cm_load (which includes cm_local.h) dereferences it. The pointer is shareable:
// any future format can point at one of these instances with no new code.
struct cmTracer_s;
extern struct cmTracer_s cmTracer_q3;        // Q3 brush-tree collision
extern struct cmTracer_s cmTracer_q1canon;   // Q1 canonical(+clip) brush collision
