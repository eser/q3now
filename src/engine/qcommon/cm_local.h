// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "q_shared.h"
#include "qcommon.h"
#include "q_platform.h"   /* QDECL_TLS */
#include "cm_polylib.h"

#define	MAX_SUBMODELS			256
#define	BOX_MODEL_HANDLE		(cm.numSubModels)
#define CAPSULE_MODEL_HANDLE	(cm.numSubModels + 1)

// Triangle-soup collision handles live above the inline model range so
// that an IQM (or any other dynamic triangle mesh) can be registered at
// runtime and used with CM_BoxTrace / CM_TransformedBoxTrace like any
// brush model.
#define MAX_TRI_SOUPS			64
#define TRI_SOUP_HANDLE_BASE	(MAX_SUBMODELS + 2)
#define TRI_SOUP_HANDLE_END		(TRI_SOUP_HANDLE_BASE + MAX_TRI_SOUPS)


// forced double-precison functions
#define DotProductDP(x,y)		((double)(x)[0]*(y)[0]+(double)(x)[1]*(y)[1]+(double)(x)[2]*(y)[2])
#define VectorSubtractDP(a,b,c)	((c)[0]=(double)((a)[0]-(b)[0]),(c)[1]=(double)((a)[1]-(b)[1]),(c)[2]=(double)((a)[2]-(b)[2]))
#define VectorAddDP(a,b,c)		((c)[0]=(double)((a)[0]+(b)[0]),(c)[1]=(double)((a)[1]+(b)[1]),(c)[2]=(double)((a)[2]+(b)[2]))


static ID_INLINE double DotProductDPf( const float *v1, const float *v2 ) {
	double x[3], y[3];
	VectorCopy( v1, x );
	VectorCopy( v2, y );
	return x[0]*y[0]+x[1]*y[1]+x[2]*y[2];
}


static ID_INLINE void CrossProductDP( const vec3_t v1, const vec3_t v2, vec3_t cross ) {
	double d1[3], d2[3];
	VectorCopy( v1, d1 );
	VectorCopy( v2, d2 );
	cross[0] = d1[1]*d2[2] - d1[2]*d2[1];
	cross[1] = d1[2]*d2[0] - d1[0]*d2[2];
	cross[2] = d1[0]*d2[1] - d1[1]*d2[0];
}


static ID_INLINE vec_t VectorNormalizeDP( vec3_t v ) {
	double	length, ilength, d[3];

	VectorCopy( v, d );
	length = d[0]*d[0] + d[1]*d[1] + d[2]*d[2];

	if ( length ) {
		/* writing it this way allows gcc to recognize that rsqrt can be used */
		ilength = 1.0/(double)sqrt( length );
		/* sqrt(length) = length * (1 / sqrt(length)) */
		length *= ilength;
		v[0] = d[0] * ilength;
		v[1] = d[1] * ilength;
		v[2] = d[2] * ilength;
	}

	return length;
}


typedef struct {
	cplane_t	*plane;
	int			children[2];		// negative numbers are leafs
} cNode_t;

typedef struct {
	int			cluster;
	int			area;

	int			firstLeafBrush;
	int			numLeafBrushes;

	int			firstLeafSurface;
	int			numLeafSurfaces;
} cLeaf_t;

typedef struct cmodel_s {
	vec3_t		mins, maxs;
	cLeaf_t		leaf;			// submodels don't reference the main tree
} cmodel_t;

// Forward declaration so cmTracer_t can reference const sphere_t * before the full def.
typedef struct sphere_s sphere_t;

#define MAX_Q1_HULLS  4

typedef struct {
	// Format identity carried from the loader: qtrue once the Q1 BSP loader has
	// stored this map's clipnodes (see CMQ1_StoreClipnodes). This is the explicit
	// "the loaded map is Q1" fact — the canonical build keys on it instead of
	// inferring the format from a tracer function-pointer's address. Cleared by the
	// per-load memset of cm and by CMQ1_FreeData.
	qboolean           isQ1Format;
	int                numClipnodes;
	q1_dclipnode_t    *clipnodes;
	int                numSubmodelRoots;
	int               *submodelRoots;   // hull-1 clipnode roots, one per submodel
	int               *hull0Roots;      // hull-0 BSP node roots, one per submodel
	int                numLeafs;
	int               *leafContents;   // Q3 CONTENTS_* per BSP leaf
} cmQ1Data_t;

// Named tag (cmTracer_s) so the maps layer can forward-declare it opaquely in
// cm_public.h and a map format can declare its collision tracer without seeing
// this layout. Stateless vtable (name + fn-pointers, no per-instance state), so
// one instance is safely shareable by many formats (N:1 reuse).
typedef struct cmTracer_s {
	const char *name;
	void (*Trace)( trace_t *results, const vec3_t start, const vec3_t end,
	               const vec3_t mins, const vec3_t maxs, clipHandle_t model,
	               const vec3_t origin, int brushmask, qboolean capsule,
	               const sphere_t *sphere );
	int  (*PointContents)( const vec3_t p, clipHandle_t model );
	void (*BiSphereTrace)( trace_t *results, const vec3_t start, const vec3_t end,
	                       float startRad, float endRad, clipHandle_t model,
	                       int brushmask );
} cmTracer_t;

// Registered triangle-soup collision entry. The cmodel_t is used for
// CM_ModelBounds responses; the patchCollide_t holds the actual facet
// geometry and is consumed by CM_TraceThroughPatchCollide.
typedef struct cTriSoup_s {
	qboolean			inUse;
	char				name[MAX_QPATH];
	cmodel_t			cmod;		// bounds only, leaf is unused
	struct patchCollide_s	*pc;
} cTriSoup_t;

typedef struct {
	cplane_t	*plane;
	int			surfaceFlags;
	int			shaderNum;
} cbrushside_t;

typedef struct {
	int			shaderNum;		// the shader that determined the contents
	int			contents;
	vec3_t		bounds[2];
	int			numsides;
	cbrushside_t	*sides;
	int			checkcount;		// to avoid repeated testings
	int			boundsConservative;	// bounds over-include the brush (Q1 hull-1 clip): sides 0..5 are the real axial faces
} cbrush_t;


typedef struct {
	int			checkcount;				// to avoid repeated testings
	int			surfaceFlags;
	int			contents;
	struct patchCollide_s	*pc;
} cPatch_t;


typedef struct {
	int			floodnum;
	int			floodvalid;
} cArea_t;

typedef struct {
	char		name[MAX_QPATH];

	int			numShaders;
	dshader_t	*shaders;

	int			numBrushSides;
	cbrushside_t *brushsides;

	int			numPlanes;
	cplane_t	*planes;

	int			numNodes;
	cNode_t		*nodes;

	int			numLeafs;
	cLeaf_t		*leafs;

	int			numLeafBrushes;
	int			*leafbrushes;

	int			numLeafSurfaces;
	int			*leafsurfaces;

	int			numSubModels;
	cmodel_t	*cmodels;

	int			numBrushes;
	cbrush_t	*brushes;

	int			numClusters;
	int			clusterBytes;
	byte		*visibility;
	byte		*novis;		// clusterBytes of 0xff

	int			numEntityChars;
	char		*entityString;

	int			numAreas;
	cArea_t		*areas;
	int			*areaPortals;	// [ numAreas*numAreas ] reference counts

	int			numSurfaces;
	cPatch_t	**surfaces;			// non-patches will be NULL

	// Runtime-registered triangle soups (IQM and other dynamic
	// triangle meshes). Indexed by (handle - TRI_SOUP_HANDLE_BASE).
	cTriSoup_t	triSoups[MAX_TRI_SOUPS];
	int			numTriSoups;

	int			floodvalid;
	int			checkcount;					// incremented on each trace

	unsigned int checksum;

	cmQ1Data_t          q1;
	const cmTracer_t   *tracer;

	// World-trace geometry source (model 0). On a Q3 map this aliases the loaded
	// cm.* arrays. On a Q1 map, adopt-at-load installs the canonical(+clip) arrays
	// here once at load — the world trace reads THESE, never the loaded cm.* hull-1
	// arrays (which stay as the inline movement source: doors/plats keep their original
	// base-relative leafbrush offsets and raw side/plane pointers). Set once at
	// load; never mutated per-trace (the old per-trace Canon_SwapIn/Out is retired).
	struct {
		int           numNodes;       cNode_t      *nodes;
		int           numLeafs;       cLeaf_t      *leafs;
		int           numLeafBrushes; int          *leafbrushes;
		int           numBrushes;     cbrush_t     *brushes;
		int           numBrushSides;  cbrushside_t *brushsides;
		int           numPlanes;      cplane_t     *planes;
	} world;
} clipMap_t;

// Per-trace geometry view + thread-local visit-marker context. The world trace
// (model 0) and Q1 inline hull 0 use cm.world. Other models use loaded cm.*
// arrays. Visit-markers live in a thread-local epoch + per-thread
// marker arrays (NOT on the shared cbrush_t/cPatch_t), so concurrent traces from
// different threads never write shared state — the trace path is thread-legal with
// zero locks in the per-brush loop and an epoch-bump (not an array clear) reset.
typedef struct cmTraceCtx_s {
	// visit-marker epoch (thread-local, bumped once per trace)
	int          epoch;
	// per-thread marker arrays, indexed by brush / patch number; sized to the
	// map's brush/patch counts at first use, versioned so a map change re-sizes.
	int         *brushMarks;
	int         *patchMarks;
	int          numBrushMarks;
	int          numPatchMarks;
} cmTraceCtx_t;


// keep 1/8 unit away to keep the position valid before network snapping
// and to avoid various numeric issues
#define	SURFACE_CLIP_EPSILON	(0.125)

// Canonical collision model — the live Q1 world representation. Built at load and
// installed in cm.world for world and inline hull-0 queries.
// All arrays Z_Malloc'd and released by CMQ1_FreeCanonicalModel
// (called from CMQ1_FreeData).
typedef struct {
	qboolean   valid;

	int        numPlanes;
	cplane_t  *planes;

	int        numBrushSides;
	cbrushside_t *brushsides;

	int        numBrushes;
	cbrush_t  *brushes;

	int        numNodes;
	cNode_t   *nodes;

	int        numLeafs;
	cLeaf_t   *leafs;

	int        numLeafBrushes;
	int       *leafbrushes;

	// The world owns the prefix. Each inline hull-0 model addresses only
	// its own contiguous range in the remaining canonical brush pool.
	int        numWorldBrushes;
	cmodel_t  *hull0Models;

	// stats (per map, reported by the build)
	int        statSolidBrushes;
	int        statWaterBrushes;
	int        statSlimeBrushes;
	int        statLavaBrushes;
	int        statBoxBevels;
	int        statEdgeBevels;
	int        statLeavesRegistered;
	int        statDegenerate;
	// hull-1 clip-extraction stats
	int        statClipRegions;       // hull-1 SOLID leaf regions walked
	int        statClipDeflateDegen;  // regions dropped: thinner than the deflation
	int        statClipRedundant;     // regions dropped: contained in hull-0 solid
	int        statClipBrushes;       // clip brushes emitted (survivors)
	int        buildMsec;
} cmCanon_t;


struct cmWorld_s {
	clipMap_t map;
	cmCanon_t canonical;
	struct mapFile_s *loading;
	cmodel_t boxModel;
	cplane_t *boxPlanes;
	cbrush_t *boxBrush;
	const struct patchCollide_s *debugPatch;
	const void *debugFace;
	void *owner;
	cmAlloc_t alloc;
};

extern cmWorld_t cm_serverWorld;
extern QDECL_TLS cmWorld_t *cm_boundWorld;
static inline cmWorld_t *CM_CurrentWorld( void ) {
	return cm_boundWorld ? cm_boundWorld : &cm_serverWorld;
}
#define cm (CM_CurrentWorld()->map)
void *CM_WorldAlloc( size_t size );
extern	int			c_pointcontents;
extern	int			c_traces, c_brush_traces, c_patch_traces;
extern QDECL_TLS int	cm_statsOwner;   // only the thread bound by CM_BindStatsOwner counts the statistics
extern	cvar_t		*cm_noAreas;
extern	cvar_t		*cm_noCurves;
extern	cvar_t		*cm_playerCurveClip;

extern cmTracer_t cmTracer_q3;
extern cmTracer_t cmTracer_q1canon;   // live canonical(+clip) collision dispatch (Q1 maps)

// cm_q1.c — Q1 hull data management called from bsp_q1.c during load
void CMQ1_StoreClipnodes( const q1_dclipnode_t *cn, int numCn,
                          const int *hull1Roots, const int *hull0Roots, int numSubmodels );
void CMQ1_StoreLeafContents( const int *contents, int numLeafs );
void CMQ1_FreeData( void );

// cm_q1.c — canonical collision model (Q1 hull-0 clipnode-to-brush conversion).
// The single live Q1 collision representation, built at load. A no-op on non-Q1
// maps and idempotent; on a Q1 map that cannot build it hard-fails the load.
void CMQ1_BuildCanonicalModel( void );
void CMQ1_FreeCanonicalModel( void );

// cm_trace.c — internal Q3 trace (used by cmTracer_q3 vtable entry and Q1 fallback)
void CM_Trace( trace_t *results, const vec3_t start, const vec3_t end,
               const vec3_t mins, const vec3_t maxs, clipHandle_t model,
               const vec3_t origin, int brushmask, qboolean capsule,
               const sphere_t *sphere );

// cm_test.c — Q3 brush-walk point-contents impl (vtable entry for cmTracer_q3)
int CMQ3_PointContents( const vec3_t p, clipHandle_t model );

// cm_trace.c — Q3 bisphere impl (vtable entry for cmTracer_q3)
void CMQ3_BiSphereTrace( trace_t *results, const vec3_t start, const vec3_t end,
                         float startRad, float endRad, clipHandle_t model, int brushmask );

// cm_test.c

// Used for oriented capsule collision detection
typedef struct sphere_s
{
	qboolean	use;
	float		radius;
	float		halfheight;
	vec3_t		offset;
} sphere_t;

typedef struct {
	float	startRadius;
	float	endRadius;
} biSphere_t;

typedef struct {
	vec3_t		start;
	vec3_t		end;
	vec3_t		size[2];	// size of the box being swept through the model
	vec3_t		offsets[8];	// [signbits][x] = either size[0][x] or size[1][x]
	float		maxOffset;	// longest corner length from origin
	vec3_t		extents;	// greatest of abs(size[0]) and abs(size[1])
	vec3_t		bounds[2];	// enclosing box of start and end surrounding by size
	vec3_t		modelOrigin;// origin of the model tracing through
	int			contents;	// ored contents of the model tracing through
	qboolean	isPoint;	// optimized case
	trace_t		trace;		// returned from trace call
	sphere_t	sphere;		// sphere for oriendted capsule collision
	traceType_t	type;		// replaces sphere.use boolean
	biSphere_t	biSphere;	// for TT_BISPHERE
	qboolean	testLateralCollision;

	// Geometry source for THIS trace (resolved once at entry): world traces read
	// cm.world (canonical on Q1); inline hull 0 also uses cm.world. The
	// hot loops read tw->leafbrushes/tw->brushes/... — same cost as the old global
	// read, thread-safe because it never mutates a global.
	cLeaf_t      *leafs;
	cNode_t      *nodes;
	int          *leafbrushes;
	cbrush_t     *brushes;
	cPatch_t    **surfaces;
	int          *leafsurfaces;
	// Thread-local visit-marker context (epoch + per-thread marker arrays).
	struct cmTraceCtx_s *ctx;
} traceWork_t;

typedef struct leafList_s {
	int		count;
	int		maxcount;
	qboolean	overflowed;
	int		*list;
	vec3_t	bounds[2];
	int		lastLeaf;		// for overflows where each leaf can't be stored individually
	void	(*storeLeafs)( struct leafList_s *ll, int nodenum );
} leafList_t;


int CM_BoxBrushes( const vec3_t mins, const vec3_t maxs, cbrush_t **list, int listsize );

void CM_StoreLeafs( leafList_t *ll, int nodenum );
void CM_StoreBrushes( leafList_t *ll, int nodenum );

void CM_BoxLeafnums_r( leafList_t *ll, int nodenum );

cmodel_t	*CM_ClipHandleToModel( clipHandle_t handle );
qboolean CM_BoundsIntersect( const vec3_t mins, const vec3_t maxs, const vec3_t mins2, const vec3_t maxs2 );
qboolean CM_BoundsIntersectPoint( const vec3_t mins, const vec3_t maxs, const vec3_t point );

// cm_patch.c

struct patchCollide_s	*CM_GeneratePatchCollide( int width, int height, vec3_t *points );
struct patchCollide_s	*CM_GenerateTriangleSoupCollide( int numVertexes, vec3_t *vertexes,
	int numIndexes, int *indexes );
void CM_TraceThroughPatchCollide( traceWork_t *tw, const struct patchCollide_s *pc );
qboolean CM_PositionTestInPatchCollide( traceWork_t *tw, const struct patchCollide_s *pc );
void CM_ClearLevelPatches( void );
void CM_TriangleSoupCollideSelfTest( void );

// cm_load.c — runtime triangle soup / IQM registration
clipHandle_t	CM_RegisterTriangleSoup( const char *name, const vec3_t *vertexes,
	int numVertexes, const int *indexes, int numIndexes );
clipHandle_t	CM_LoadIQMGeometry( const char *name );
void			CM_ClearTriangleSoups( void );
