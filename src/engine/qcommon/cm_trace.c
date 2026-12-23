// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include "cm_local.h"
#include <limits.h>
#include "q_platform.h"   /* QDECL_TLS — thread-local trace context */

// ===========================================================================
//  Per-thread trace context (thread-safety mechanism)
//
//  The visit-marker dedup ("did I already test this brush in another leaf?") used
//  to write cm.checkcount++ and a matching ->checkcount onto every shared
//  cbrush_t/cPatch_t — illegal from a non-main thread (two threads race on the
//  shared marker). It is replaced by a THREAD-LOCAL context: a per-thread epoch
//  (bumped once per trace) plus per-thread marker arrays indexed by brush/patch
//  number. The hot per-brush loop reads/writes ctx->brushMarks[n] vs ctx->epoch —
//  the same two memory accesses as before, but thread-local, so no shared write
//  and no lock. Reset is an epoch bump, never an array clear. Arrays are allocated
//  once per thread and grown on demand. Epochs separate interleaved worlds.
// ===========================================================================
static QDECL_TLS cmTraceCtx_t tls_traceCtx;

// Return this thread's trace context, marker arrays sized to the current map and
// the epoch bumped for a fresh trace. Zero allocations on the steady-state path
// (arrays persist across traces; only a map change or first use allocates).
static cmTraceCtx_t *CM_ThreadTraceCtx( void ) {
	cmTraceCtx_t *ctx = &tls_traceCtx;
	// Size to the LARGER of the loaded (submodel) and world (canonical on Q1) brush
	// counts: a world trace indexes by canonical brush number (up to
	// cm.world.numBrushes, which on Q1 exceeds cm.numBrushes); a hull-1 trace by
	// loaded brush number. One marker array serves both views.
	int maxBrush  = ( cm.world.numBrushes > cm.numBrushes ) ? cm.world.numBrushes : cm.numBrushes;
	int needBrush = maxBrush + 1;          // +1: brush index range is [0..count)
	int needPatch = cm.numSurfaces + 1;
	if ( ctx->numBrushMarks < needBrush || ctx->numPatchMarks < needPatch ) {
		/* These arrays belong to the calling thread and are sized the first time that
		 * thread traces, which can be a worker (the navmesh bake, the WiredTasks pool).
		 * The zone allocator has no locking, so they come from the C heap: calloc
		 * is thread-safe and gives the zeroed marks the epoch scheme needs. */
		if ( needBrush < ctx->numBrushMarks ) needBrush = ctx->numBrushMarks;
		if ( needPatch < ctx->numPatchMarks ) needPatch = ctx->numPatchMarks;
		free( ctx->brushMarks ); ctx->brushMarks = NULL;
		free( ctx->patchMarks ); ctx->patchMarks = NULL;
		ctx->brushMarks = (int *)calloc( (size_t)needBrush, sizeof(int) );
		ctx->patchMarks = (int *)calloc( (size_t)needPatch, sizeof(int) );
		if ( !ctx->brushMarks || !ctx->patchMarks ) {
			/* Out of memory on a trace thread is not recoverable here; Z_Malloc would
			 * have raised ERR_FATAL, which must not be raised from a worker. */
			abort();
		}
		ctx->numBrushMarks = needBrush;
		ctx->numPatchMarks = needPatch;
		ctx->epoch         = 0;
	}
	if ( ctx->epoch == INT_MAX ) {
		memset( ctx->brushMarks, 0, ctx->numBrushMarks * sizeof(int) );
		memset( ctx->patchMarks, 0, ctx->numPatchMarks * sizeof(int) );
		ctx->epoch = 0;
	}
	ctx->epoch++;   // fresh visit epoch for this trace (bump, not clear)
	return ctx;
}

// Point a traceWork_t's geometry source at the WORLD arrays (cm.world — canonical
// on Q1, the loaded arrays on Q3). Used for model 0 and Q1 inline hull 0.
static void CM_TraceViewWorld( traceWork_t *tw ) {
	tw->nodes        = cm.world.nodes;
	tw->leafs        = cm.world.leafs;
	tw->leafbrushes  = cm.world.leafbrushes;
	tw->brushes      = cm.world.brushes;
	tw->surfaces     = cm.surfaces;        // patches: Q1 world has none; Q3 world uses cm.surfaces
	tw->leafsurfaces = cm.leafsurfaces;
}

// Point a traceWork_t's geometry source at the LOADED cm.* arrays. Used for
// Q3 submodels and Q1 hull 1, whose leaf offsets and side/plane pointers were
// baked against these arrays at load and must not be repointed.
static void CM_TraceViewLoaded( traceWork_t *tw ) {
	tw->nodes        = cm.nodes;
	tw->leafs        = cm.leafs;
	tw->leafbrushes  = cm.leafbrushes;
	tw->brushes      = cm.brushes;
	tw->surfaces     = cm.surfaces;
	tw->leafsurfaces = cm.leafsurfaces;
}

// always use bbox vs. bbox collision and never capsule vs. bbox or vice versa
//#define ALWAYS_BBOX_VS_BBOX
// always use capsule vs. capsule collision and never capsule vs. bbox or vice versa
//#define ALWAYS_CAPSULE_VS_CAPSULE

//#define CAPSULE_DEBUG

/*
===============================================================================

BASIC MATH

===============================================================================
*/

/*
================
RotatePoint
================
*/
static void RotatePoint( vec3_t point, /*const*/ vec3_t matrix[3] ) {
	vec3_t tvec;

	VectorCopy(point, tvec);
	point[0] = DotProduct(matrix[0], tvec);
	point[1] = DotProduct(matrix[1], tvec);
	point[2] = DotProduct(matrix[2], tvec);
}


/*
================
TransposeMatrix
================
*/
static void TransposeMatrix( /*const*/ vec3_t matrix[3], vec3_t transpose[3] ) {
	for (int i = 0; i < 3; i++) {
		for (int j = 0; j < 3; j++) {
			transpose[i][j] = matrix[j][i];
		}
	}
}


/*
================
CreateRotationMatrix
================
*/
static void CreateRotationMatrix( const vec3_t angles, vec3_t matrix[3] ) {
	AngleVectors(angles, matrix[0], matrix[1], matrix[2]);
	VectorInverse(matrix[1]);
}


/*
================
CM_ProjectPointOntoVector
================
*/
static void CM_ProjectPointOntoVector( const vec3_t point, const vec3_t vStart, const vec3_t vDir, vec3_t vProj )
{
	vec3_t pVec;

	VectorSubtract( point, vStart, pVec );
	// project onto the directional vector for this segment
	VectorMA( vStart, DotProduct( pVec, vDir ), vDir, vProj );
}


/*
================
CM_DistanceFromLineSquared
================
*/
static float CM_DistanceFromLineSquared( const vec3_t p, const vec3_t lp1, const vec3_t lp2, const vec3_t dir ) {
	vec3_t proj, t;
	int j;

	CM_ProjectPointOntoVector(p, lp1, dir, proj);
	for (j = 0; j < 3; j++)
		if ((proj[j] > lp1[j] && proj[j] > lp2[j]) ||
			(proj[j] < lp1[j] && proj[j] < lp2[j]))
			break;
	if (j < 3) {
		if (fabs(proj[j] - lp1[j]) < fabs(proj[j] - lp2[j]))
			VectorSubtract(p, lp1, t);
		else
			VectorSubtract(p, lp2, t);
		return VectorLengthSquared(t);
	}
	VectorSubtract(p, proj, t);
	return VectorLengthSquared(t);
}


/*
================
SquareRootFloat
================
*/
static float SquareRootFloat(float number) {
	floatint_t t;
	const float f = 1.5F;

	float x = number * 0.5F;
	t.f  = number;
	t.i  = 0x5f3759df - ( t.i >> 1 );
	float y = t.f;
	y  = y * ( f - ( x * y * y ) );
	y  = y * ( f - ( x * y * y ) );
	return number * y;
}


/*
===============================================================================

POSITION TESTING

===============================================================================
*/

/*
================
CM_TestBoxInBrush
================
*/
static void CM_TestBoxInBrush( traceWork_t *tw, const cbrush_t *brush ) {
	if (!brush->numsides) {
		return;
	}

	// special test for axial
	if ( tw->bounds[0][0] > brush->bounds[1][0]
		|| tw->bounds[0][1] > brush->bounds[1][1]
		|| tw->bounds[0][2] > brush->bounds[1][2]
		|| tw->bounds[1][0] < brush->bounds[0][0]
		|| tw->bounds[1][1] < brush->bounds[0][1]
		|| tw->bounds[1][2] < brush->bounds[0][2]
		) {
		return;
	}

	cplane_t	*plane;
	double		dist;
	double		d1;
	cbrushside_t	*side;
	double		t;
	vec3_t		startp;

   if ( tw->type == TT_BISPHERE ) {
		// For a bi-sphere position test there is no meaningful "end"
		// sweep, so test the start point against all planes using the
		// start radius. If any plane places the sphere entirely
		// outside, the brush does not contain the sphere.
		for ( int i = 0; i < brush->numsides; i++ ) {
			side = brush->sides + i;
			plane = side->plane;

			dist = (double)plane->dist + tw->biSphere.startRadius;
			d1 = DotProductDP( tw->start, plane->normal ) - dist;
			if ( d1 > 0 ) {
				return;
			}
		}
	} else if ( tw->type == TT_CAPSULE ) {
		// the first six planes are the axial planes, so we only
		// need to test the remainder - unless the bounds over-include
		// the brush (Q1 hull-1 clip): then the axial test above is only
		// a cull and sides 0..5 must be tested like the sweep does
		for ( int i = brush->boundsConservative ? 0 : 6 ; i < brush->numsides ; i++ ) {
			side = brush->sides + i;
			plane = side->plane;

			// adjust the plane distance appropriately for radius
			dist = plane->dist + tw->sphere.radius;
			// find the closest point on the capsule to the plane
			t = DotProductDP( plane->normal, tw->sphere.offset );
			if ( t > 0 )
			{
				VectorSubtractDP( tw->start, tw->sphere.offset, startp );
			}
			else
			{
				VectorAddDP( tw->start, tw->sphere.offset, startp );
			}
			d1 = DotProductDP( startp, plane->normal ) - dist;
			// if completely in front of face, no intersection
			if ( d1 > 0 ) {
				return;
			}
		}
	} else {
		// the first six planes are the axial planes, so we only
		// need to test the remainder - unless the bounds over-include
		// the brush (Q1 hull-1 clip): then the axial test above is only
		// a cull and sides 0..5 must be tested like the sweep does
		for ( int i = brush->boundsConservative ? 0 : 6 ; i < brush->numsides ; i++ ) {
			side = brush->sides + i;
			plane = side->plane;

			// adjust the plane distance appropriately for mins/maxs
			dist = plane->dist - DotProduct( tw->offsets[ plane->signbits ], plane->normal );

			d1 = DotProductDP( tw->start, plane->normal ) - dist;

			// if completely in front of face, no intersection
			if ( d1 > 0 ) {
				return;
			}
		}
	}

	// inside this brush
	tw->trace.startsolid = tw->trace.allsolid = qtrue;
	tw->trace.fraction = 0;
	tw->trace.contents = brush->contents;
}


/*
================
CM_TestInLeaf
================
*/
static void CM_TestInLeaf( traceWork_t *tw, const cLeaf_t *leaf ) {
	// test box position against all brushes in the leaf
	for (int k=0 ; k<leaf->numLeafBrushes ; k++) {
		int brushnum = tw->leafbrushes[leaf->firstLeafBrush+k];
		cbrush_t *b = &tw->brushes[brushnum];
		if (tw->ctx->brushMarks[brushnum] == tw->ctx->epoch) {
			continue;	// already checked this brush in another leaf
		}
		tw->ctx->brushMarks[brushnum] = tw->ctx->epoch;

		if ( !(b->contents & tw->contents)) {
			continue;
		}

		CM_TestBoxInBrush( tw, b );
		if ( tw->trace.allsolid ) {
			return;
		}
	}

	// test against all patches
#ifdef BSPC
	if (1) {
#else
	if ( !cm_noCurves->integer ) {
#endif //BSPC
		for ( int k = 0 ; k < leaf->numLeafSurfaces ; k++ ) {
			int patchnum = tw->leafsurfaces[ leaf->firstLeafSurface + k ];
			cPatch_t *patch = tw->surfaces[ patchnum ];
			if ( !patch ) {
				continue;
			}
			if ( tw->ctx->patchMarks[patchnum] == tw->ctx->epoch ) {
				continue;	// already checked this patch in another leaf
			}
			tw->ctx->patchMarks[patchnum] = tw->ctx->epoch;

			if ( !(patch->contents & tw->contents)) {
				continue;
			}

			if ( CM_PositionTestInPatchCollide( tw, patch->pc ) ) {
				tw->trace.startsolid = tw->trace.allsolid = qtrue;
				tw->trace.fraction = 0;
				tw->trace.contents = patch->contents;
				return;
			}
		}
	}
}


/*
==================
CM_TestCapsuleInCapsule

capsule inside capsule check
==================
*/
static void CM_TestCapsuleInCapsule( traceWork_t *tw, clipHandle_t model ) {
	vec3_t mins, maxs;
	vec3_t top, bottom;
	vec3_t p1, p2, tmp;
	vec3_t offset, symetricSize[2];
	float radius, halfwidth, halfheight, offs, r;

	CM_ModelBounds(model, mins, maxs);

	VectorAdd(tw->start, tw->sphere.offset, top);
	VectorSubtract(tw->start, tw->sphere.offset, bottom);
	for ( int i = 0 ; i < 3 ; i++ ) {
		offset[i] = ( mins[i] + maxs[i] ) * 0.5;
		symetricSize[0][i] = mins[i] - offset[i];
		symetricSize[1][i] = maxs[i] - offset[i];
	}
	halfwidth = symetricSize[ 1 ][ 0 ];
	halfheight = symetricSize[ 1 ][ 2 ];
	radius = ( halfwidth > halfheight ) ? halfheight : halfwidth;
	offs = halfheight - radius;

	r = Square(tw->sphere.radius + radius);
	// check if any of the spheres overlap
	VectorCopy(offset, p1);
	p1[2] += offs;
	VectorSubtract(p1, top, tmp);
	if ( VectorLengthSquared(tmp) < r ) {
		tw->trace.startsolid = tw->trace.allsolid = qtrue;
		tw->trace.fraction = 0;
	}
	VectorSubtract(p1, bottom, tmp);
	if ( VectorLengthSquared(tmp) < r ) {
		tw->trace.startsolid = tw->trace.allsolid = qtrue;
		tw->trace.fraction = 0;
	}
	VectorCopy(offset, p2);
	p2[2] -= offs;
	VectorSubtract(p2, top, tmp);
	if ( VectorLengthSquared(tmp) < r ) {
		tw->trace.startsolid = tw->trace.allsolid = qtrue;
		tw->trace.fraction = 0;
	}
	VectorSubtract(p2, bottom, tmp);
	if ( VectorLengthSquared(tmp) < r ) {
		tw->trace.startsolid = tw->trace.allsolid = qtrue;
		tw->trace.fraction = 0;
	}
	// if between cylinder up and lower bounds
	if ( (top[2] >= p1[2] && top[2] <= p2[2]) ||
		(bottom[2] >= p1[2] && bottom[2] <= p2[2]) ) {
		// 2d coordinates
		top[2] = p1[2] = 0;
		// if the cylinders overlap
		VectorSubtract(top, p1, tmp);
		if ( VectorLengthSquared(tmp) < r ) {
			tw->trace.startsolid = tw->trace.allsolid = qtrue;
			tw->trace.fraction = 0;
		}
	}
}


/*
==================
CM_TestBoundingBoxInCapsule

bounding box inside capsule check
==================
*/
static void CM_TestBoundingBoxInCapsule( traceWork_t *tw, clipHandle_t model ) {
	vec3_t mins, maxs, offset, size[2];

	// mins maxs of the capsule
	CM_ModelBounds(model, mins, maxs);

	// offset for capsule center
	for ( int i = 0 ; i < 3 ; i++ ) {
		offset[i] = ( mins[i] + maxs[i] ) * 0.5;
		size[0][i] = mins[i] - offset[i];
		size[1][i] = maxs[i] - offset[i];
		tw->start[i] -= offset[i];
		tw->end[i] -= offset[i];
	}

	// replace the bounding box with the capsule
	tw->type = TT_CAPSULE;
	tw->sphere.use = qtrue;
	tw->sphere.radius = ( size[1][0] > size[1][2] ) ? size[1][2]: size[1][0];
	tw->sphere.halfheight = size[1][2];
	VectorSet( tw->sphere.offset, 0, 0, size[1][2] - tw->sphere.radius );

	// replace the capsule with the bounding box
	clipHandle_t h = CM_TempBoxModel(tw->size[0], tw->size[1], qfalse);
	// calculate collision
	cmodel_t *cmod = CM_ClipHandleToModel( h );
	CM_TestInLeaf( tw, &cmod->leaf );
}


/*
==================
CM_PositionTest
==================
*/
#define	MAX_POSITION_LEAFS	1024
static void CM_PositionTest( traceWork_t *tw ) {
	int		leafs[MAX_POSITION_LEAFS];
	leafList_t	ll;

	// identify the leafs we are touching
	VectorAdd( tw->start, tw->size[0], ll.bounds[0] );
	VectorAdd( tw->start, tw->size[1], ll.bounds[1] );

	for (int i=0 ; i<3 ; i++) {
		ll.bounds[0][i] -= 1;
		ll.bounds[1][i] += 1;
	}

	ll.count = 0;
	ll.maxcount = MAX_POSITION_LEAFS;
	ll.list = leafs;
	ll.storeLeafs = CM_StoreLeafs;
	ll.lastLeaf = 0;
	ll.overflowed = qfalse;

	// CM_StoreLeafs stores leaf numbers only (no per-brush visit marker), so the
	// leaf enumeration needs no epoch; CM_TestInLeaf below uses tw->ctx's epoch,
	// already bumped once at trace entry, to dedup brushes across the touched leaves.
	CM_BoxLeafnums_r( &ll, 0 );

	// test the contents of the leafs (world model — cm.world leaves)
	for (int i=0 ; i < ll.count ; i++) {
		CM_TestInLeaf( tw, &cm.world.leafs[leafs[i]] );
		if ( tw->trace.allsolid ) {
			break;
		}
	}
}

/*
===============================================================================

TRACING

===============================================================================
*/


/*
================
CM_TraceThroughPatch
================
*/
static void CM_TraceThroughPatch( traceWork_t *tw, const cPatch_t *patch ) {
	if ( cm_statsOwner ) c_patch_traces++;

	float oldFrac = tw->trace.fraction;

	CM_TraceThroughPatchCollide( tw, patch->pc );

	if ( tw->trace.fraction < oldFrac ) {
		tw->trace.surfaceFlags = patch->surfaceFlags;
		tw->trace.contents = patch->contents;
	}
}


/*
================
CM_TraceThroughBrush
================
*/
static void CM_TraceThroughBrush( traceWork_t *tw, const cbrush_t *brush ) {
	if ( !brush->numsides ) {
		return;
	}

	cplane_t	*plane, *clipplane;
	double		dist;
	float		enterFrac = -1.0;
	float		leaveFrac = 1.0;
	double		d1, d2;
	qboolean	getout, startout;
	float		f;
	cbrushside_t	*side, *leadside;
	double		t;
	vec3_t		startp;
	vec3_t		endp;

	clipplane = NULL;

	if ( cm_statsOwner ) c_brush_traces++;

	getout = qfalse;
	startout = qfalse;

	leadside = NULL;

	if ( tw->type == TT_BISPHERE ) {
		//
		// compare the trace against all planes of the brush
		// expanding the plane distance by the start / end radius of the
		// bi-sphere at each endpoint (the effective radius interpolates
		// linearly along the trace)
		//
		for ( int i = 0; i < brush->numsides; i++ ) {
			side = brush->sides + i;
			plane = side->plane;

			d1 = DotProductDP( tw->start, plane->normal ) -
				( (double)plane->dist + tw->biSphere.startRadius );
			d2 = DotProductDP( tw->end, plane->normal ) -
				( (double)plane->dist + tw->biSphere.endRadius );

			if ( d2 > 0 ) {
				getout = qtrue;	// endpoint is not in solid
			}
			if ( d1 > 0 ) {
				startout = qtrue;
			}

			// if completely in front of face, no intersection with the entire brush
			if ( d1 > 0 && ( d2 >= SURFACE_CLIP_EPSILON || d2 >= d1 ) ) {
				return;
			}

			// if it doesn't cross the plane, the plane isn't relevant
			if ( d1 <= 0 && d2 <= 0 ) {
				continue;
			}

			// crosses face
			if ( d1 > d2 ) {	// enter
				f = ( d1 - SURFACE_CLIP_EPSILON ) / ( d1 - d2 );
				if ( f < 0 ) {
					f = 0;
				}
				if ( f > enterFrac ) {
					enterFrac = f;
					clipplane = plane;
					leadside = side;
				}
			} else {	// leave
				f = ( d1 + SURFACE_CLIP_EPSILON ) / ( d1 - d2 );
				if ( f > 1 ) {
					f = 1;
				}
				if ( f < leaveFrac ) {
					leaveFrac = f;
				}
			}
		}
	} else if ( tw->type == TT_CAPSULE ) {
		//
		// compare the trace against all planes of the brush
		// find the latest time the trace crosses a plane towards the interior
		// and the earliest time the trace crosses a plane towards the exterior
		//
		for (int i = 0; i < brush->numsides; i++) {
			side = brush->sides + i;
			plane = side->plane;

			// adjust the plane distance appropriately for radius
			dist = plane->dist + tw->sphere.radius;

			// find the closest point on the capsule to the plane
			t = DotProductDP( plane->normal, tw->sphere.offset );
			if ( t > 0 )
			{
				VectorSubtractDP( tw->start, tw->sphere.offset, startp );
				VectorSubtractDP( tw->end, tw->sphere.offset, endp );
			}
			else
			{
				VectorAddDP( tw->start, tw->sphere.offset, startp );
				VectorAddDP( tw->end, tw->sphere.offset, endp );
			}

			d1 = DotProductDP( startp, plane->normal ) - dist;
			d2 = DotProductDP( endp, plane->normal ) - dist;

			if (d2 > 0) {
				getout = qtrue;	// endpoint is not in solid
			}
			if (d1 > 0) {
				startout = qtrue;
			}

			// if completely in front of face, no intersection with the entire brush
			if (d1 > 0 && ( d2 >= SURFACE_CLIP_EPSILON || d2 >= d1 )  ) {
				return;
			}

			// if it doesn't cross the plane, the plane isn't relevant
			if (d1 <= 0 && d2 <= 0 ) {
				continue;
			}

			// crosses face
			if (d1 > d2) {	// enter
				f = (d1-SURFACE_CLIP_EPSILON) / (d1-d2);
				if ( f < 0 ) {
					f = 0;
				}
				if (f > enterFrac) {
					enterFrac = f;
					clipplane = plane;
					leadside = side;
				}
			} else {	// leave
				f = (d1+SURFACE_CLIP_EPSILON) / (d1-d2);
				if ( f > 1 ) {
					f = 1;
				}
				if (f < leaveFrac) {
					leaveFrac = f;
				}
			}
		}
	} else {
		//
		// compare the trace against all planes of the brush
		// find the latest time the trace crosses a plane towards the interior
		// and the earliest time the trace crosses a plane towards the exterior
		//
		for (int i = 0; i < brush->numsides; i++) {
			side = brush->sides + i;
			plane = side->plane;

			// adjust the plane distance appropriately for mins/maxs
			dist = plane->dist - DotProductDP( tw->offsets[ plane->signbits ], plane->normal );

			d1 = DotProductDP( tw->start, plane->normal ) - dist;
			d2 = DotProductDP( tw->end, plane->normal ) - dist;

			if (d2 > 0) {
				getout = qtrue;	// endpoint is not in solid
			}
			if (d1 > 0) {
				startout = qtrue;
			}

			// if completely in front of face, no intersection with the entire brush
			if (d1 > 0 && ( d2 >= SURFACE_CLIP_EPSILON || d2 >= d1 )  ) {
				return;
			}

			// if it doesn't cross the plane, the plane isn't relevant
			if (d1 <= 0 && d2 <= 0 ) {
				continue;
			}

			// crosses face
			if (d1 > d2) {	// enter
				f = (d1-SURFACE_CLIP_EPSILON) / (d1-d2);
				if ( f < 0 ) {
					f = 0;
				}
				if (f > enterFrac) {
					enterFrac = f;
					clipplane = plane;
					leadside = side;
				}
			} else {	// leave
				f = (d1+SURFACE_CLIP_EPSILON) / (d1-d2);
				if ( f > 1 ) {
					f = 1;
				}
				if (f < leaveFrac) {
					leaveFrac = f;
				}
			}
		}
	}

	//
	// all planes have been checked, and the trace was not
	// completely outside the brush
	//
	if (!startout) {	// original point was inside brush
		tw->trace.startsolid = qtrue;
		if (!getout) {
			tw->trace.allsolid = qtrue;
			tw->trace.fraction = 0;
			tw->trace.contents = brush->contents;
		}
		return;
	}

	if (enterFrac < leaveFrac) {
		if (enterFrac > -1 && enterFrac < tw->trace.fraction) {
			if (enterFrac < 0) {
				enterFrac = 0;
			}
			tw->trace.fraction = enterFrac;
			if ( clipplane != NULL ) {
				tw->trace.plane = *clipplane;
			}
			if ( leadside != NULL ) {
				tw->trace.surfaceFlags = leadside->surfaceFlags;
			}
			tw->trace.contents = brush->contents;
		}
	}
}


/*
================
CM_TraceThroughLeaf
================
*/
static void CM_TraceThroughLeaf( traceWork_t *tw, const cLeaf_t *leaf ) {
	// trace line against all brushes in the leaf
	for ( int k = 0 ; k < leaf->numLeafBrushes ; k++ ) {
		int brushnum = tw->leafbrushes[leaf->firstLeafBrush+k];

		cbrush_t *b = &tw->brushes[brushnum];
		if ( tw->ctx->brushMarks[brushnum] == tw->ctx->epoch ) {
			continue;	// already checked this brush in another leaf
		}
		tw->ctx->brushMarks[brushnum] = tw->ctx->epoch;

		if ( !(b->contents & tw->contents) ) {
			continue;
		}

		if ( !CM_BoundsIntersect( tw->bounds[0], tw->bounds[1],
					b->bounds[0], b->bounds[1] ) ) {
			continue;
		}

		CM_TraceThroughBrush( tw, b );

		if ( !tw->trace.fraction ) {
			return;
		}
	}

	// trace line against all patches in the leaf
	// TT_BISPHERE does not support patch collision (CM_TraceThroughPatchCollide
	// reads tw->offsets which are only populated for AABB/capsule sweeps). The
	// bi-sphere code path is currently only used for point-like queries where
	// brush collision is sufficient.
#ifdef BSPC
	if ( 1 ) {
#else
	if ( !cm_noCurves->integer && tw->type != TT_BISPHERE ) {
#endif
		for ( int k = 0 ; k < leaf->numLeafSurfaces ; k++ ) {
			int patchnum = tw->leafsurfaces[ leaf->firstLeafSurface + k ];
			cPatch_t *patch = tw->surfaces[ patchnum ];
			if ( !patch ) {
				continue;
			}
			if ( tw->ctx->patchMarks[patchnum] == tw->ctx->epoch ) {
				continue;	// already checked this patch in another leaf
			}
			tw->ctx->patchMarks[patchnum] = tw->ctx->epoch;

			if ( !(patch->contents & tw->contents) ) {
				continue;
			}

			CM_TraceThroughPatch( tw, patch );
			if ( !tw->trace.fraction ) {
				return;
			}
		}
	}
}

#define RADIUS_EPSILON		1.0f

/*
================
CM_TraceThroughSphere

get the first intersection of the ray with the sphere
================
*/
static void CM_TraceThroughSphere( traceWork_t *tw, const vec3_t origin, float radius, const vec3_t start, const vec3_t end ) {
	//float a;
	vec3_t v1, dir, intersection;

	// if inside the sphere
	VectorSubtract(start, origin, dir);
	float l1 = VectorLengthSquared(dir);
	if (l1 < Square(radius)) {
		tw->trace.fraction = 0;
		tw->trace.startsolid = qtrue;
		// test for allsolid
		VectorSubtract(end, origin, dir);
		l1 = VectorLengthSquared(dir);
		if (l1 < Square(radius)) {
			tw->trace.allsolid = qtrue;
		}
		return;
	}
	//
	VectorSubtract(end, start, dir);
	float length = VectorNormalize(dir);
	//
	l1 = CM_DistanceFromLineSquared(origin, start, end, dir);
	VectorSubtract(end, origin, v1);
	float l2 = VectorLengthSquared(v1);
	// if no intersection with the sphere and the end point is at least an epsilon away
	if (l1 >= Square(radius) && l2 > Square(radius+SURFACE_CLIP_EPSILON)) {
		return;
	}
	//
	//	| origin - (start + t * dir) | = radius
	//	a = dir[0]^2 + dir[1]^2 + dir[2]^2;
	//	b = 2 * (dir[0] * (start[0] - origin[0]) + dir[1] * (start[1] - origin[1]) + dir[2] * (start[2] - origin[2]));
	//	c = (start[0] - origin[0])^2 + (start[1] - origin[1])^2 + (start[2] - origin[2])^2 - radius^2;
	//
	VectorSubtract(start, origin, v1);
	// dir is normalized so a = 1
	//a = 1.0f;//dir[0] * dir[0] + dir[1] * dir[1] + dir[2] * dir[2];
	float b = 2.0f * (dir[0] * v1[0] + dir[1] * v1[1] + dir[2] * v1[2]);
	float c = v1[0] * v1[0] + v1[1] * v1[1] + v1[2] * v1[2] - (radius+RADIUS_EPSILON) * (radius+RADIUS_EPSILON);

	float d = b * b - 4.0f * c;// * a;
	if (d > 0) {
		float sqrtd = SquareRootFloat(d);
		// = (- b + sqrtd) * 0.5f; // / (2.0f * a);
		float fraction = (- b - sqrtd) * 0.5f; // / (2.0f * a);
		//
		if (fraction < 0) {
			fraction = 0;
		}
		else {
			fraction /= length;
		}
		if ( fraction < tw->trace.fraction ) {
			tw->trace.fraction = fraction;
			VectorSubtract(end, start, dir);
			VectorMA(start, fraction, dir, intersection);
			VectorSubtract(intersection, origin, dir);
			#ifdef CAPSULE_DEBUG
				l2 = VectorLength(dir);
				if (l2 < radius) {
					int bah = 1;
				}
			#endif
			float scale = 1 / (radius+RADIUS_EPSILON);
			VectorScale(dir, scale, dir);
			VectorCopy(dir, tw->trace.plane.normal);
			VectorAdd( tw->modelOrigin, intersection, intersection);
			tw->trace.plane.dist = DotProduct(tw->trace.plane.normal, intersection);
			tw->trace.contents = CONTENTS_BODY;
		}
	}
	else if (d == 0) {
		//t1 = (- b ) / 2;
		// slide along the sphere
	}
	// no intersection at all
}


/*
================
CM_TraceThroughVerticalCylinder

get the first intersection of the ray with the cylinder
the cylinder extends halfheight above and below the origin
================
*/
static void CM_TraceThroughVerticalCylinder( traceWork_t *tw, const vec3_t origin, float radius, float halfheight, const vec3_t start, const vec3_t end ) {
	//float a;
	vec3_t v1, dir, start2d, end2d, org2d, intersection;

	// 2d coordinates
	VectorSet(start2d, start[0], start[1], 0);
	VectorSet(end2d, end[0], end[1], 0);
	VectorSet(org2d, origin[0], origin[1], 0);
	// if start is between lower and upper cylinder bounds
	float l1;
	if (start[2] <= origin[2] + halfheight &&
				start[2] >= origin[2] - halfheight) {
		// if inside the cylinder
		VectorSubtract(start2d, org2d, dir);
		l1 = VectorLengthSquared(dir);
		if (l1 < Square(radius)) {
			tw->trace.fraction = 0;
			tw->trace.startsolid = qtrue;
			VectorSubtract(end2d, org2d, dir);
			l1 = VectorLengthSquared(dir);
			if (l1 < Square(radius)) {
				tw->trace.allsolid = qtrue;
			}
			return;
		}
	}
	//
	VectorSubtract(end2d, start2d, dir);
	float length = VectorNormalize(dir);
	//
	l1 = CM_DistanceFromLineSquared(org2d, start2d, end2d, dir);
	VectorSubtract(end2d, org2d, v1);
	float l2 = VectorLengthSquared(v1);
	// if no intersection with the cylinder and the end point is at least an epsilon away
	if (l1 >= Square(radius) && l2 > Square(radius+SURFACE_CLIP_EPSILON)) {
		return;
	}
	//
	//
	// (start[0] - origin[0] - t * dir[0]) ^ 2 + (start[1] - origin[1] - t * dir[1]) ^ 2 = radius ^ 2
	// (v1[0] + t * dir[0]) ^ 2 + (v1[1] + t * dir[1]) ^ 2 = radius ^ 2;
	// v1[0] ^ 2 + 2 * v1[0] * t * dir[0] + (t * dir[0]) ^ 2 +
	//						v1[1] ^ 2 + 2 * v1[1] * t * dir[1] + (t * dir[1]) ^ 2 = radius ^ 2
	// t ^ 2 * (dir[0] ^ 2 + dir[1] ^ 2) + t * (2 * v1[0] * dir[0] + 2 * v1[1] * dir[1]) +
	//						v1[0] ^ 2 + v1[1] ^ 2 - radius ^ 2 = 0
	//
	VectorSubtract(start, origin, v1);
	// dir is normalized so we can use a = 1
	//a = 1.0f;// * (dir[0] * dir[0] + dir[1] * dir[1]);
	float b = 2.0f * (v1[0] * dir[0] + v1[1] * dir[1]);
	float c = v1[0] * v1[0] + v1[1] * v1[1] - (radius+RADIUS_EPSILON) * (radius+RADIUS_EPSILON);

	float d = b * b - 4.0f * c;// * a;
	if (d > 0) {
		float sqrtd = SquareRootFloat(d);
		// = (- b + sqrtd) * 0.5f;// / (2.0f * a);
		float fraction = (- b - sqrtd) * 0.5f;// / (2.0f * a);
		//
		if (fraction < 0) {
			fraction = 0;
		}
		else {
			fraction /= length;
		}
		if ( fraction < tw->trace.fraction ) {
			VectorSubtract(end, start, dir);
			VectorMA(start, fraction, dir, intersection);
			// if the intersection is between the cylinder lower and upper bound
			if (intersection[2] <= origin[2] + halfheight &&
						intersection[2] >= origin[2] - halfheight) {
				//
				tw->trace.fraction = fraction;
				VectorSubtract(intersection, origin, dir);
				dir[2] = 0;
				#ifdef CAPSULE_DEBUG
					l2 = VectorLength(dir);
					if (l2 <= radius) {
						int bah = 1;
					}
				#endif
				float scale = 1 / (radius+RADIUS_EPSILON);
				VectorScale(dir, scale, dir);
				VectorCopy(dir, tw->trace.plane.normal);
				VectorAdd( tw->modelOrigin, intersection, intersection);
				tw->trace.plane.dist = DotProduct(tw->trace.plane.normal, intersection);
				tw->trace.contents = CONTENTS_BODY;
			}
		}
	}
	else if (d == 0) {
		//t[0] = (- b ) / 2 * a;
		// slide along the cylinder
	}
	// no intersection at all
}


/*
================
CM_TraceCapsuleThroughCapsule

capsule vs. capsule collision (not rotated)
================
*/
static void CM_TraceCapsuleThroughCapsule( traceWork_t *tw, clipHandle_t model ) {
	vec3_t mins, maxs;
	vec3_t top, bottom, starttop, startbottom, endtop, endbottom;
	vec3_t offset, symetricSize[2];

	CM_ModelBounds(model, mins, maxs);
	// test trace bounds vs. capsule bounds
	if ( tw->bounds[0][0] > maxs[0] + RADIUS_EPSILON
		|| tw->bounds[0][1] > maxs[1] + RADIUS_EPSILON
		|| tw->bounds[0][2] > maxs[2] + RADIUS_EPSILON
		|| tw->bounds[1][0] < mins[0] - RADIUS_EPSILON
		|| tw->bounds[1][1] < mins[1] - RADIUS_EPSILON
		|| tw->bounds[1][2] < mins[2] - RADIUS_EPSILON
		) {
		return;
	}
	// top origin and bottom origin of each sphere at start and end of trace
	VectorAdd(tw->start, tw->sphere.offset, starttop);
	VectorSubtract(tw->start, tw->sphere.offset, startbottom);
	VectorAdd(tw->end, tw->sphere.offset, endtop);
	VectorSubtract(tw->end, tw->sphere.offset, endbottom);

	// calculate top and bottom of the capsule spheres to collide with
	for ( int i = 0 ; i < 3 ; i++ ) {
		offset[i] = ( mins[i] + maxs[i] ) * 0.5;
		symetricSize[0][i] = mins[i] - offset[i];
		symetricSize[1][i] = maxs[i] - offset[i];
	}
	float halfwidth = symetricSize[ 1 ][ 0 ];
	float halfheight = symetricSize[ 1 ][ 2 ];
	float radius = ( halfwidth > halfheight ) ? halfheight : halfwidth;
	float offs = halfheight - radius;
	VectorCopy(offset, top);
	top[2] += offs;
	VectorCopy(offset, bottom);
	bottom[2] -= offs;
	// expand radius of spheres
	radius += tw->sphere.radius;
	// if there is horizontal movement
	if ( tw->start[0] != tw->end[0] || tw->start[1] != tw->end[1] ) {
		// height of the expanded cylinder is the height of both cylinders minus the radius of both spheres
		float h = halfheight + tw->sphere.halfheight - radius;
		// if the cylinder has a height
		if ( h > 0 ) {
			// test for collisions between the cylinders
			CM_TraceThroughVerticalCylinder(tw, offset, radius, h, tw->start, tw->end);
		}
	}
	// test for collision between the spheres
	CM_TraceThroughSphere(tw, top, radius, startbottom, endbottom);
	CM_TraceThroughSphere(tw, bottom, radius, starttop, endtop);
}


/*
================
CM_TraceBoundingBoxThroughCapsule

bounding box vs. capsule collision
================
*/
static void CM_TraceBoundingBoxThroughCapsule( traceWork_t *tw, clipHandle_t model ) {
	vec3_t mins, maxs, offset, size[2];

	// mins maxs of the capsule
	CM_ModelBounds(model, mins, maxs);

	// offset for capsule center
	for ( int i = 0 ; i < 3 ; i++ ) {
		offset[i] = ( mins[i] + maxs[i] ) * 0.5;
		size[0][i] = mins[i] - offset[i];
		size[1][i] = maxs[i] - offset[i];
		tw->start[i] -= offset[i];
		tw->end[i] -= offset[i];
	}

	// replace the bounding box with the capsule
	tw->type = TT_CAPSULE;
	tw->sphere.use = qtrue;
	tw->sphere.radius = ( size[1][0] > size[1][2] ) ? size[1][2]: size[1][0];
	tw->sphere.halfheight = size[1][2];
	VectorSet( tw->sphere.offset, 0, 0, size[1][2] - tw->sphere.radius );

	// replace the capsule with the bounding box
	clipHandle_t h = CM_TempBoxModel(tw->size[0], tw->size[1], qfalse);
	// calculate collision
	cmodel_t *cmod = CM_ClipHandleToModel( h );
	CM_TraceThroughLeaf( tw, &cmod->leaf );
}

//=========================================================================================

/*
==================
CM_TraceThroughTree

Traverse all the contacted leafs from the start to the end position.
If the trace is a point, they will be exactly in order, but for larger
trace volumes it is possible to hit something in a later leaf with
a smaller intercept fraction.
==================
*/
static void CM_TraceThroughTree( traceWork_t *tw, int num, float p1f, float p2f, const vec3_t p1, const vec3_t p2 ) {
	if (tw->trace.fraction <= p1f) {
		return;		// already hit something nearer
	}

	// if < 0, we are in a leaf node
	if (num < 0) {
		CM_TraceThroughLeaf( tw, &tw->leafs[-1-num] );
		return;
	}

	//
	// find the point distances to the separating plane
	// and the offset for the size of the box
	//
	cNode_t *node = tw->nodes + num;
	cplane_t *plane = node->plane;
	double		t1, t2, offset;
	float		frac, frac2;
	float		idist;
	vec3_t		mid;
	int			side;
	float		midf;

	// adjust the plane distance appropriately for mins/maxs
	if ( plane->type < 3 ) {
		t1 = p1[plane->type] - plane->dist;
		t2 = p2[plane->type] - plane->dist;
		offset = tw->extents[plane->type];
	} else {
		t1 = DotProductDP( plane->normal, p1 ) - plane->dist;
		t2 = DotProductDP( plane->normal, p2 ) - plane->dist;
		if ( tw->isPoint ) {
			offset = 0;
		} else {
			// this is silly
			offset = 2048;
		}
	}

	// see which sides we need to consider
	if ( t1 >= offset + 1 && t2 >= offset + 1 ) {
		CM_TraceThroughTree( tw, node->children[0], p1f, p2f, p1, p2 );
		return;
	}
	if ( t1 < -offset - 1 && t2 < -offset - 1 ) {
		CM_TraceThroughTree( tw, node->children[1], p1f, p2f, p1, p2 );
		return;
	}

	// put the crosspoint SURFACE_CLIP_EPSILON pixels on the near side
	if ( t1 < t2 ) {
		idist = 1.0/(t1-t2);
		side = 1;
		frac2 = (t1 + offset + SURFACE_CLIP_EPSILON)*idist;
		frac = (t1 - offset + SURFACE_CLIP_EPSILON)*idist;
	} else if (t1 > t2) {
		idist = 1.0/(t1-t2);
		side = 0;
		frac2 = (t1 - offset - SURFACE_CLIP_EPSILON)*idist;
		frac = (t1 + offset + SURFACE_CLIP_EPSILON)*idist;
	} else {
		side = 0;
		frac = 1;
		frac2 = 0;
	}

	// move up to the node
	if ( frac < 0 ) {
		frac = 0;
	} else if ( frac > 1 ) {
		frac = 1;
	}

	midf = p1f + (p2f - p1f)*frac;

	mid[0] = p1[0] + frac*(p2[0] - p1[0]);
	mid[1] = p1[1] + frac*(p2[1] - p1[1]);
	mid[2] = p1[2] + frac*(p2[2] - p1[2]);

	CM_TraceThroughTree( tw, node->children[side], p1f, midf, p1, mid );

	// go past the node
	if ( frac2 < 0 ) {
		frac2 = 0;
	} else if ( frac2 > 1 ) {
		frac2 = 1;
	}

	midf = p1f + (p2f - p1f)*frac2;

	mid[0] = p1[0] + frac2*(p2[0] - p1[0]);
	mid[1] = p1[1] + frac2*(p2[1] - p1[1]);
	mid[2] = p1[2] + frac2*(p2[2] - p1[2]);

	CM_TraceThroughTree( tw, node->children[side^1], midf, p2f, mid, p2 );
}


//======================================================================


/*
==================
CM_Trace
==================
*/
void CM_Trace( trace_t *results, const vec3_t start, const vec3_t end, const vec3_t mins, const vec3_t maxs,
						clipHandle_t model, const vec3_t origin, int brushmask, qboolean capsule, const sphere_t *sphere ) {
	traceWork_t	tw;
	cmodel_t	*cmod;

	cmod = CM_ClipHandleToModel( model );

	if ( cm_statsOwner ) c_traces++;				// for statistics, may be zeroed

	// fill in a default trace
	memset( &tw, 0, sizeof(tw) );
	tw.trace.fraction = 1;	// assume it goes the entire distance until shown otherwise
	VectorCopy(origin, tw.modelOrigin);

	// Thread-local visit-marker context (replaces cm.checkcount++ / ->checkcount).
	tw.ctx = CM_ThreadTraceCtx();
	// Inline Q1 hull 1 contains only PLAYERCLIP. For solid traces that
	// exclude it (notably shots), use the model-local hull 0 leaf and the
	// canonical pool its indices address. Keep movement and box handles intact.
	if ( model == 0 ) {
		CM_TraceViewWorld( &tw );
	} else if ( model > 0 && model < cm.numSubModels &&
	            ( brushmask & CONTENTS_SOLID ) && !( brushmask & CONTENTS_PLAYERCLIP ) &&
	            CM_CurrentWorld()->canonical.hull0Models ) {
		cmod = &CM_CurrentWorld()->canonical.hull0Models[model];
		CM_TraceViewWorld( &tw );
	} else {
		CM_TraceViewLoaded( &tw );
	}

	if (!cm.numNodes) {
		*results = tw.trace;

		return;	// map not loaded, shouldn't happen
	}

	// allow NULL to be passed in for 0,0,0
	if ( !mins ) {
		mins = vec3_origin;
	}
	if ( !maxs ) {
		maxs = vec3_origin;
	}

	// set basic parms
	tw.contents = brushmask;

	// adjust so that mins and maxs are always symmetric, which
	// avoids some complications with plane expanding of rotated
	// bmodels
	vec3_t		offset;
	for ( int i = 0 ; i < 3 ; i++ ) {
		offset[i] = ( mins[i] + maxs[i] ) * 0.5;
		tw.size[0][i] = mins[i] - offset[i];
		tw.size[1][i] = maxs[i] - offset[i];
		tw.start[i] = start[i] + offset[i];
		tw.end[i] = end[i] + offset[i];
	}

	// if a sphere is already specified
	if ( sphere ) {
		tw.sphere = *sphere;
	}
	else {
		tw.sphere.use = capsule;
		tw.sphere.radius = ( tw.size[1][0] > tw.size[1][2] ) ? tw.size[1][2]: tw.size[1][0];
		tw.sphere.halfheight = tw.size[1][2];
		VectorSet( tw.sphere.offset, 0, 0, tw.size[1][2] - tw.sphere.radius );
	}
	tw.type = capsule ? TT_CAPSULE : TT_AABB;

	tw.maxOffset = tw.size[1][0] + tw.size[1][1] + tw.size[1][2];

	// tw.offsets[signbits] = vector to appropriate corner from origin
	tw.offsets[0][0] = tw.size[0][0];
	tw.offsets[0][1] = tw.size[0][1];
	tw.offsets[0][2] = tw.size[0][2];

	tw.offsets[1][0] = tw.size[1][0];
	tw.offsets[1][1] = tw.size[0][1];
	tw.offsets[1][2] = tw.size[0][2];

	tw.offsets[2][0] = tw.size[0][0];
	tw.offsets[2][1] = tw.size[1][1];
	tw.offsets[2][2] = tw.size[0][2];

	tw.offsets[3][0] = tw.size[1][0];
	tw.offsets[3][1] = tw.size[1][1];
	tw.offsets[3][2] = tw.size[0][2];

	tw.offsets[4][0] = tw.size[0][0];
	tw.offsets[4][1] = tw.size[0][1];
	tw.offsets[4][2] = tw.size[1][2];

	tw.offsets[5][0] = tw.size[1][0];
	tw.offsets[5][1] = tw.size[0][1];
	tw.offsets[5][2] = tw.size[1][2];

	tw.offsets[6][0] = tw.size[0][0];
	tw.offsets[6][1] = tw.size[1][1];
	tw.offsets[6][2] = tw.size[1][2];

	tw.offsets[7][0] = tw.size[1][0];
	tw.offsets[7][1] = tw.size[1][1];
	tw.offsets[7][2] = tw.size[1][2];

	//
	// calculate bounds
	//
	if ( tw.type == TT_CAPSULE ) {
		for ( int i = 0 ; i < 3 ; i++ ) {
			if ( tw.start[i] < tw.end[i] ) {
				tw.bounds[0][i] = tw.start[i] - fabs(tw.sphere.offset[i]) - tw.sphere.radius;
				tw.bounds[1][i] = tw.end[i] + fabs(tw.sphere.offset[i]) + tw.sphere.radius;
			} else {
				tw.bounds[0][i] = tw.end[i] - fabs(tw.sphere.offset[i]) - tw.sphere.radius;
				tw.bounds[1][i] = tw.start[i] + fabs(tw.sphere.offset[i]) + tw.sphere.radius;
			}
		}
	}
	else {
		for ( int i = 0 ; i < 3 ; i++ ) {
			if ( tw.start[i] < tw.end[i] ) {
				tw.bounds[0][i] = tw.start[i] + tw.size[0][i];
				tw.bounds[1][i] = tw.end[i] + tw.size[1][i];
			} else {
				tw.bounds[0][i] = tw.end[i] + tw.size[0][i];
				tw.bounds[1][i] = tw.start[i] + tw.size[1][i];
			}
		}
	}

	//
	// triangle-soup collision path: dynamic meshes (IQM models, etc.)
	// registered via CM_RegisterTriangleSoup don't live in the world
	// BSP, so trace them directly against the stored patchCollide_t.
	//
	if ( model >= TRI_SOUP_HANDLE_BASE && model < TRI_SOUP_HANDLE_END ) {
		int idx = model - TRI_SOUP_HANDLE_BASE;
		const cTriSoup_t *ts;

		if ( idx < 0 || idx >= MAX_TRI_SOUPS || !cm.triSoups[idx].inUse ) {
			*results = tw.trace;
			return;
		}
		ts = &cm.triSoups[idx];

		// Set up isPoint / extents the same way the normal sweep path
		// would so CM_TraceThroughPatchCollide sees a valid tw.
		if ( tw.size[0][0] == 0 && tw.size[0][1] == 0 && tw.size[0][2] == 0 ) {
			tw.isPoint = qtrue;
			VectorClear( tw.extents );
		} else {
			tw.isPoint = qfalse;
			tw.extents[0] = tw.size[1][0];
			tw.extents[1] = tw.size[1][1];
			tw.extents[2] = tw.size[1][2];
		}

		if ( start[0] == end[0] && start[1] == end[1] && start[2] == end[2] ) {
			if ( CM_PositionTestInPatchCollide( &tw, ts->pc ) ) {
				tw.trace.startsolid = tw.trace.allsolid = qtrue;
				tw.trace.fraction = 0;
				tw.trace.contents = CONTENTS_SOLID;
			}
		} else {
			CM_TraceThroughPatchCollide( &tw, ts->pc );
			if ( tw.trace.fraction < 1.0f ) {
				tw.trace.contents = CONTENTS_SOLID;
			}
		}

		// generate endpos from the original, unmodified start/end
		if ( tw.trace.fraction == 1 ) {
			VectorCopy( end, tw.trace.endpos );
		} else {
			for ( int i = 0; i < 3; i++ ) {
				tw.trace.endpos[i] = start[i] + tw.trace.fraction * ( end[i] - start[i] );
			}
		}
		*results = tw.trace;
		return;
	}

	//
	// check for position test special case
	//
	if (start[0] == end[0] && start[1] == end[1] && start[2] == end[2]) {
		if ( model ) {
#ifdef ALWAYS_BBOX_VS_BBOX // FIXME - compile time flag?
			if ( model == BOX_MODEL_HANDLE || model == CAPSULE_MODEL_HANDLE) {
				tw.type = TT_AABB;
				tw.sphere.use = qfalse;
				CM_TestInLeaf( &tw, &cmod->leaf );
			}
			else
#elif defined(ALWAYS_CAPSULE_VS_CAPSULE)
			if ( model == BOX_MODEL_HANDLE || model == CAPSULE_MODEL_HANDLE) {
				CM_TestCapsuleInCapsule( &tw, model );
			}
			else
#endif
			if ( model == CAPSULE_MODEL_HANDLE ) {
				if ( tw.type == TT_CAPSULE ) {
					CM_TestCapsuleInCapsule( &tw, model );
				}
				else {
					CM_TestBoundingBoxInCapsule( &tw, model );
				}
			}
			else {
				CM_TestInLeaf( &tw, &cmod->leaf );
			}
		} else {
			CM_PositionTest( &tw );
		}
	} else {
		//
		// check for point special case
		//
		if ( tw.size[0][0] == 0 && tw.size[0][1] == 0 && tw.size[0][2] == 0 ) {
			tw.isPoint = qtrue;
			VectorClear( tw.extents );
		} else {
			tw.isPoint = qfalse;
			tw.extents[0] = tw.size[1][0];
			tw.extents[1] = tw.size[1][1];
			tw.extents[2] = tw.size[1][2];
		}

		//
		// general sweeping through world
		//
		if ( model ) {
#ifdef ALWAYS_BBOX_VS_BBOX
			if ( model == BOX_MODEL_HANDLE || model == CAPSULE_MODEL_HANDLE) {
				tw.type = TT_AABB;
				tw.sphere.use = qfalse;
				CM_TraceThroughLeaf( &tw, &cmod->leaf );
			}
			else
#elif defined(ALWAYS_CAPSULE_VS_CAPSULE)
			if ( model == BOX_MODEL_HANDLE || model == CAPSULE_MODEL_HANDLE) {
				CM_TraceCapsuleThroughCapsule( &tw, model );
			}
			else
#endif
			if ( model == CAPSULE_MODEL_HANDLE ) {
				if ( tw.type == TT_CAPSULE ) {
					CM_TraceCapsuleThroughCapsule( &tw, model );
				}
				else {
					CM_TraceBoundingBoxThroughCapsule( &tw, model );
				}
			}
			else {
				CM_TraceThroughLeaf( &tw, &cmod->leaf );
			}
		} else {
			CM_TraceThroughTree( &tw, 0, 0, 1, tw.start, tw.end );
		}
	}

	// generate endpos from the original, unmodified start/end
	if ( tw.trace.fraction == 1 ) {
		VectorCopy (end, tw.trace.endpos);
	} else {
		for ( int i=0 ; i<3 ; i++ ) {
			tw.trace.endpos[i] = start[i] + tw.trace.fraction * (end[i] - start[i]);
		}
	}

        // If allsolid is set (was entirely inside something solid), the plane is not valid.
        // If fraction == 1.0, we never hit anything, and thus the plane is not valid.
        // Otherwise, the normal on the plane should have unit length
        assert(tw.trace.allsolid ||
               tw.trace.fraction == 1.0 ||
               VectorLengthSquared(tw.trace.plane.normal) > 0.9999);
	*results = tw.trace;
}


/*
==================
CM_BoxTrace
==================
*/
void CM_BoxTrace( trace_t *results, const vec3_t start, const vec3_t end,
						const vec3_t mins, const vec3_t maxs,
						clipHandle_t model, int brushmask, qboolean capsule ) {
	cm.tracer->Trace( results, start, end, mins, maxs, model, vec3_origin, brushmask, capsule, NULL );
}


/*
==================
CM_TransformedBoxTrace

Handles offsetting and rotation of the end points for moving and
rotating entities
==================
*/
void CM_TransformedBoxTrace( trace_t *results, const vec3_t start, const vec3_t end,
						const vec3_t mins, const vec3_t maxs,
						clipHandle_t model, int brushmask,
						const vec3_t origin, const vec3_t angles, qboolean capsule ) {
	trace_t		trace;
	vec3_t		start_l, end_l;
	vec3_t		offset;
	vec3_t		symetricSize[2];
	vec3_t		matrix[3], transpose[3];
	sphere_t	sphere;

	if ( !mins ) {
		mins = vec3_origin;
	}
	if ( !maxs ) {
		maxs = vec3_origin;
	}

	// adjust so that mins and maxs are always symmetric, which
	// avoids some complications with plane expanding of rotated
	// bmodels
	for ( int i = 0 ; i < 3 ; i++ ) {
		offset[i] = ( mins[i] + maxs[i] ) * 0.5;
		symetricSize[0][i] = mins[i] - offset[i];
		symetricSize[1][i] = maxs[i] - offset[i];
		start_l[i] = start[i] + offset[i];
		end_l[i] = end[i] + offset[i];
	}

	// subtract origin offset
	VectorSubtract( start_l, origin, start_l );
	VectorSubtract( end_l, origin, end_l );

	// rotate start and end into the models frame of reference
	qboolean rotated = ( model != BOX_MODEL_HANDLE &&
		(angles[0] || angles[1] || angles[2]) ) ? qtrue : qfalse;

	float halfwidth = symetricSize[ 1 ][ 0 ];
	float halfheight = symetricSize[ 1 ][ 2 ];

	sphere.use = capsule;
	sphere.radius = ( halfwidth > halfheight ) ? halfheight : halfwidth;
	sphere.halfheight = halfheight;
	float t = halfheight - sphere.radius;

	if (rotated) {
		// rotation on trace line (start-end) instead of rotating the bmodel
		// NOTE: This is still incorrect for bounding boxes because the actual bounding
		//		 box that is swept through the model is not rotated. We cannot rotate
		//		 the bounding box or the bmodel because that would make all the brush
		//		 bevels invalid.
		//		 However this is correct for capsules since a capsule itself is rotated too.
		CreateRotationMatrix(angles, matrix);
		RotatePoint(start_l, matrix);
		RotatePoint(end_l, matrix);
		// rotated sphere offset for capsule
		sphere.offset[0] = matrix[0][ 2 ] * t;
		sphere.offset[1] = -matrix[1][ 2 ] * t;
		sphere.offset[2] = matrix[2][ 2 ] * t;
	}
	else {
		VectorSet( sphere.offset, 0, 0, t );
	}

	// sweep the box through the model
	cm.tracer->Trace( &trace, start_l, end_l, symetricSize[0], symetricSize[1], model, origin, brushmask, capsule, &sphere );

	// if the bmodel was rotated and there was a collision
	if ( rotated && trace.fraction != 1.0 ) {
		// rotation of bmodel collision plane
		TransposeMatrix(matrix, transpose);
		RotatePoint(trace.plane.normal, transpose);
	}

	// re-calculate the end position of the trace because the trace.endpos
	// calculated by CM_Trace could be rotated and have an offset
	trace.endpos[0] = start[0] + trace.fraction * (end[0] - start[0]);
	trace.endpos[1] = start[1] + trace.fraction * (end[1] - start[1]);
	trace.endpos[2] = start[2] + trace.fraction * (end[2] - start[2]);

	*results = trace;
}


/*
==================
CM_BiSphereTrace

Sweeps a bi-sphere (sphere whose radius interpolates linearly from
startRadius to endRadius along the trace) through the world or a brush
model. Dispatches into CM_TraceThroughTree / CM_TraceThroughLeaf, which
recognize TT_BISPHERE via CM_TraceThroughBrush.
==================
*/
void CMQ3_BiSphereTrace( trace_t *results, const vec3_t start, const vec3_t end,
	float startRadius, float endRadius, clipHandle_t model, int brushmask ) {
	traceWork_t	tw;
	float		largestRadius = startRadius > endRadius ? startRadius : endRadius;
	cmodel_t	*cmod;

	cmod = CM_ClipHandleToModel( model );

	if ( cm_statsOwner ) c_traces++;				// for statistics, may be zeroed

	memset( &tw, 0, sizeof( tw ) );
	tw.trace.fraction = 1.0f;
	VectorCopy( vec3_origin, tw.modelOrigin );
	tw.type = TT_BISPHERE;

	// Thread-local visit-marker context + geometry source (see CM_Trace).
	tw.ctx = CM_ThreadTraceCtx();
	if ( model == 0 ) CM_TraceViewWorld( &tw );
	else              CM_TraceViewLoaded( &tw );

	if ( !cm.numNodes ) {
		*results = tw.trace;
		return;	// map not loaded, shouldn't happen
	}

	tw.contents = brushmask;

	VectorCopy( start, tw.start );
	VectorCopy( end, tw.end );

	tw.biSphere.startRadius = startRadius;
	tw.biSphere.endRadius = endRadius;

	// calculate bounds: expand start/end by the larger of the two radii
	// at the appropriate end so the leaf cull is conservative.
	for ( int i = 0; i < 3; i++ ) {
		if ( tw.start[i] < tw.end[i] ) {
			tw.bounds[0][i] = tw.start[i] - tw.biSphere.startRadius;
			tw.bounds[1][i] = tw.end[i] + tw.biSphere.endRadius;
		} else {
			tw.bounds[0][i] = tw.end[i] - tw.biSphere.endRadius;
			tw.bounds[1][i] = tw.start[i] + tw.biSphere.startRadius;
		}
	}

	tw.isPoint = qfalse;
	tw.extents[0] = largestRadius;
	tw.extents[1] = largestRadius;
	tw.extents[2] = largestRadius;

	// general sweeping through world
	if ( model ) {
		CM_TraceThroughLeaf( &tw, &cmod->leaf );
	} else {
		CM_TraceThroughTree( &tw, 0, 0.0f, 1.0f, tw.start, tw.end );
	}

	// generate endpos from the original, unmodified start/end
	if ( tw.trace.fraction == 1.0f ) {
		VectorCopy( end, tw.trace.endpos );
	} else {
		for ( int i = 0; i < 3; i++ ) {
			tw.trace.endpos[i] = start[i] + tw.trace.fraction * ( end[i] - start[i] );
		}
	}

	assert( tw.trace.allsolid
		|| tw.trace.fraction == 1.0
		|| VectorLengthSquared( tw.trace.plane.normal ) > 0.9999 );

	*results = tw.trace;
}


/*
==================
CM_TransformedBiSphereTrace

Handles offsetting of the start/end positions for moving brush models.
Rotation is not supported for bi-sphere traces (a bi-sphere has
rotational symmetry about its sweep axis, so brush-model yaw/pitch/roll
would only affect the bounds of attached brushes, not the sphere sweep).
==================
*/
void CM_BiSphereTrace( trace_t *results, const vec3_t start, const vec3_t end,
	float startRadius, float endRadius, clipHandle_t model, int brushmask ) {
	cm.tracer->BiSphereTrace( results, start, end, startRadius, endRadius, model, brushmask );
}


void CM_TransformedBiSphereTrace( trace_t *results, const vec3_t start, const vec3_t end,
	float startRadius, float endRadius, clipHandle_t model, int brushmask,
	const vec3_t origin ) {
	trace_t	trace;
	vec3_t	start_l, end_l;

	// subtract origin offset
	VectorSubtract( start, origin, start_l );
	VectorSubtract( end, origin, end_l );

	cm.tracer->BiSphereTrace( &trace, start_l, end_l, startRadius, endRadius, model, brushmask );

	// re-calculate endpos in the original (unoffset) frame.
	trace.endpos[0] = start[0] + trace.fraction * ( end[0] - start[0] );
	trace.endpos[1] = start[1] + trace.fraction * ( end[1] - start[1] );
	trace.endpos[2] = start[2] + trace.fraction * ( end[2] - start[2] );

	*results = trace;
}


cmTracer_t cmTracer_q3 = {
	"q3",
	CM_Trace,
	CMQ3_PointContents,
	CMQ3_BiSphereTrace,
};
