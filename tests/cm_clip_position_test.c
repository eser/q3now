// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/* A Q1 canonical clip brush (cm_q1.c Canon_EmitClipBrushExplicit) carries a padded AABB in `bounds` and its real axial faces in
 * sides 0..5, flagged by cbrush_t.boundsConservative. CM_TestBoxInBrush must then test sides 0..5 itself, as the sweep does; when it
 * skipped them (sides from 6, the Q3 rule) a zero-length trace reported startsolid up to the padded bounds, ~16u outside the face,
 * while a sweep to the same point was clear. That made a lift rider test solid at its own resting origin on e1m1.
 *
 * The test builds a one-brush world by hand (one node, two leaves both listing brush 0) and drives the real cm_trace.c / cm_test.c
 * through CM_BoxTrace: position tests in the gap between the real face and the padded bounds (box and capsule, all six faces), the
 * sweep reference, inside/stop controls, and the same brush as a Q3 brush (flag 0, exact bounds) as a guard. */

#include "cm_local.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <math.h>

/* ---- engine symbols cm_trace.c / cm_test.c reference; this test owns the clip map ---- */

cmWorld_t cm_serverWorld;
QDECL_TLS cmWorld_t *cm_boundWorld;
int c_pointcontents;
int c_traces, c_brush_traces, c_patch_traces;
QDECL_TLS int cm_statsOwner;
static cvar_t s_zeroCvar;           /* integer 0: curves and areas stay enabled, as in the engine default */
cvar_t *cm_noAreas = &s_zeroCvar;
cvar_t *cm_noCurves = &s_zeroCvar;

void NORETURN QDECL Com_Terminate( terminationReason_t level, const char *fmt, ... ) {
	va_list ap;
	fprintf( stderr, "Com_Terminate(%d): ", (int)level );
	va_start( ap, fmt );
	vfprintf( stderr, fmt, ap );
	va_end( ap );
	fputc( '\n', stderr );
	abort();
}

cmodel_t *CM_ClipHandleToModel( clipHandle_t handle ) {
	if ( handle < 0 || handle >= cm.numSubModels ) {
		Com_Terminate( TERM_CLIENT_DROP, "CM_ClipHandleToModel: unexpected handle %i", handle );
	}
	return &cm.cmodels[handle];
}

/* Reached only by box/capsule-model and patch paths, which this world never takes. */
void CM_ModelBounds( clipHandle_t model, vec3_t mins, vec3_t maxs ) {
	cmodel_t *m = CM_ClipHandleToModel(model);
	VectorCopy(m->mins, mins);
	VectorCopy(m->maxs, maxs);
}
clipHandle_t CM_TempBoxModel( const vec3_t mins, const vec3_t maxs, int capsule ) {
	(void)mins; (void)maxs;
	Com_Terminate( TERM_CLIENT_DROP, "CM_TempBoxModel(capsule=%i) not expected", capsule );
}
void CM_TraceThroughPatchCollide( traceWork_t *tw, const struct patchCollide_s *pc ) {
	(void)tw; (void)pc;
	Com_Terminate( TERM_CLIENT_DROP, "CM_TraceThroughPatchCollide not expected" );
}
qboolean CM_PositionTestInPatchCollide( traceWork_t *tw, const struct patchCollide_s *pc ) {
	(void)tw; (void)pc;
	Com_Terminate( TERM_CLIENT_DROP, "CM_PositionTestInPatchCollide not expected" );
}

/* ---- the world ---- */

#define FACE      32.0f   /* real faces: [-FACE, FACE]^3 */
#define PADDED    48.0f   /* conservative bounds of the flagged brush: [-PADDED, PADDED]^3 */
#define GAP        4.0f   /* how far outside the real face the gap probes sit */

static cplane_t     s_planes[7];   /* 0: node plane x = 0; 1..6: brush sides */
static cbrushside_t s_sides[6];
static cbrush_t     s_brush;
static cNode_t      s_node;
static cLeaf_t      s_leafs[2];
static int          s_leafbrushes[2];
static cmodel_t     s_worldModel;

static void SetPlane( cplane_t *p, float nx, float ny, float nz, float dist ) {
	VectorSet( p->normal, nx, ny, nz );
	p->dist = dist;
	p->type = PlaneTypeForNormal( p->normal );
	SetPlaneSignbits( p );
}

/* conservative != 0: Q1 clip brush (padded bounds, flag set). conservative == 0: Q3 brush (exact bounds, flag clear). */
static void BuildWorld( int conservative, unsigned int checksum ) {
	memset( &cm, 0, sizeof( cm ) );

	SetPlane( &s_planes[0], 1, 0, 0, 0 );
	/* canonical side order 0..5: -x, +x, -y, +y, -z, +z (Canon_EmitClipBrushExplicit and the Q3 loader agree) */
	for ( int axis = 0; axis < 3; axis++ ) {
		for ( int dir = 0; dir < 2; dir++ ) {
			vec3_t n = { 0, 0, 0 };
			n[axis] = dir ? 1.0f : -1.0f;
			SetPlane( &s_planes[1 + axis * 2 + dir], n[0], n[1], n[2], FACE );
			s_sides[axis * 2 + dir].plane = &s_planes[1 + axis * 2 + dir];
			s_sides[axis * 2 + dir].surfaceFlags = 0;
			s_sides[axis * 2 + dir].shaderNum = 0;
		}
	}

	memset( &s_brush, 0, sizeof( s_brush ) );
	s_brush.contents = CONTENTS_PLAYERCLIP | CONTENTS_MONSTERCLIP;
	s_brush.numsides = 6;
	s_brush.sides = s_sides;
	s_brush.boundsConservative = conservative;
	const float b = conservative ? PADDED : FACE;
	VectorSet( s_brush.bounds[0], -b, -b, -b );
	VectorSet( s_brush.bounds[1],  b,  b,  b );

	s_node.plane = &s_planes[0];
	s_node.children[0] = -1;   /* leaf 0 */
	s_node.children[1] = -2;   /* leaf 1 */
	s_leafbrushes[0] = 0;
	s_leafbrushes[1] = 0;
	memset( s_leafs, 0, sizeof( s_leafs ) );
	s_leafs[0].firstLeafBrush = 0; s_leafs[0].numLeafBrushes = 1;
	s_leafs[1].firstLeafBrush = 1; s_leafs[1].numLeafBrushes = 1;

	VectorSet( s_worldModel.mins, -b, -b, -b );
	VectorSet( s_worldModel.maxs,  b,  b,  b );
	s_worldModel.leaf = s_leafs[0];

	cm.numPlanes = 7;           cm.planes = s_planes;
	cm.numBrushSides = 6;       cm.brushsides = s_sides;
	cm.numBrushes = 1;          cm.brushes = &s_brush;
	cm.numNodes = 1;            cm.nodes = &s_node;
	cm.numLeafs = 2;            cm.leafs = s_leafs;
	cm.numLeafBrushes = 2;      cm.leafbrushes = s_leafbrushes;
	cm.numSubModels = 1;        cm.cmodels = &s_worldModel;
	cm.checksum = checksum;     /* re-sizes the thread trace context per world */

	cm.world.numNodes = 1;       cm.world.nodes = &s_node;
	cm.world.numLeafs = 2;       cm.world.leafs = s_leafs;
	cm.world.numLeafBrushes = 2; cm.world.leafbrushes = s_leafbrushes;
	cm.world.numBrushes = 1;     cm.world.brushes = &s_brush;
	cm.world.numBrushSides = 6;  cm.world.brushsides = s_sides;
	cm.world.numPlanes = 7;      cm.world.planes = s_planes;

	cm.tracer = &cmTracer_q3;   /* the Q1 canonical tracer forwards to the same CM_Trace */
}

/* ---- checks ---- */

static const vec3_t s_mins = { -15, -15, -24 };
static const vec3_t s_maxs = {  15,  15,  32 };
static int s_failures;
static int s_checks;

static void Check( int ok, const char *fmt, ... ) {
	va_list ap;
	s_checks++;
	if ( !ok ) s_failures++;
	fputs( ok ? "PASS " : "FAIL ", stdout );
	va_start( ap, fmt );
	vprintf( fmt, ap );
	va_end( ap );
	fputc( '\n', stdout );
}

static trace_t Trace( const vec3_t start, const vec3_t end, qboolean capsule ) {
	trace_t tr;
	CM_BoxTrace( &tr, start, end, s_mins, s_maxs, 0, CONTENTS_PLAYERCLIP, capsule );
	return tr;
}

/* Origin whose box sits `gap` units outside face (axis, dir): the box's near edge is at FACE + gap. */
static void GapOrigin( int axis, int dir, float gap, vec3_t out ) {
	VectorClear( out );
	out[axis] = dir ? ( FACE + gap - s_mins[axis] ) : -( FACE + gap + s_maxs[axis] );
}

static const char *FaceName( int axis, int dir ) {
	static const char *names[6] = { "-x", "+x", "-y", "+y", "-z", "+z" };
	return names[axis * 2 + dir];
}

static void RunWorld( const char *label, int conservative ) {
	BuildWorld( conservative, conservative ? 0x51u : 0x33u );

	for ( int axis = 0; axis < 3; axis++ ) {
		for ( int dir = 0; dir < 2; dir++ ) {
			vec3_t gap, outside, inside;
			GapOrigin( axis, dir, GAP, gap );
			GapOrigin( axis, dir, 200.0f, outside );
			GapOrigin( axis, dir, -8.0f, inside );   /* box overlaps the real face by 8u */

			if ( conservative ) {
				/* the probe really is inside the padded bounds, so the bounds cull cannot be what clears it */
				const float nearEdge = dir ? gap[axis] + s_mins[axis] : gap[axis] + s_maxs[axis];
				Check( fabsf( nearEdge ) < PADDED, "%s %s: gap probe edge %.1f lies inside the padded bounds +-%.0f",
				       label, FaceName( axis, dir ), nearEdge, PADDED );
			}

			/* 1/4: position test in the gap: clear, box and capsule */
			trace_t tr = Trace( gap, gap, qfalse );
			Check( !tr.startsolid && !tr.allsolid && tr.fraction == 1.0f,
			       "%s %s: box position test %.0fu outside the real face is clear (startsolid=%d)",
			       label, FaceName( axis, dir ), GAP, tr.startsolid );
			tr = Trace( gap, gap, qtrue );
			Check( !tr.startsolid && !tr.allsolid && tr.fraction == 1.0f,
			       "%s %s: capsule position test %.0fu outside the real face is clear (startsolid=%d)",
			       label, FaceName( axis, dir ), GAP, tr.startsolid );

			/* 2: the sweep to the same point is clear (the reference the position test must agree with) */
			tr = Trace( outside, gap, qfalse );
			Check( !tr.startsolid && tr.fraction == 1.0f, "%s %s: sweep from far outside to the gap probe is clear (fraction=%.3f)",
			       label, FaceName( axis, dir ), tr.fraction );

			/* 3: control: overlapping the real face is solid, box and capsule */
			tr = Trace( inside, inside, qfalse );
			Check( tr.startsolid && tr.allsolid && tr.contents == ( CONTENTS_PLAYERCLIP | CONTENTS_MONSTERCLIP ),
			       "%s %s: box position test overlapping the real face is solid", label, FaceName( axis, dir ) );
			tr = Trace( inside, inside, qtrue );
			Check( tr.startsolid && tr.allsolid, "%s %s: capsule position test overlapping the real face is solid",
			       label, FaceName( axis, dir ) );

			/* 3: control: a sweep into the brush stops at the real face, SURFACE_CLIP_EPSILON short */
			vec3_t centre = { 0, 0, 0 }, touch;
			tr = Trace( outside, centre, qfalse );
			GapOrigin( axis, dir, 0.0f, touch );
			const float stopGap = dir ? tr.endpos[axis] - touch[axis] : touch[axis] - tr.endpos[axis];
			Check( !tr.startsolid && tr.fraction < 1.0f && stopGap >= 0.0f && stopGap <= 0.25f,
			       "%s %s: sweep into the brush stops %.3fu outside the real face (want 0..0.25)",
			       label, FaceName( axis, dir ), stopGap );

			/* the resting point a sweep leaves the box at must itself test clear (the e1m1 lift-rider case) */
			const vec3_t rest = { tr.endpos[0], tr.endpos[1], tr.endpos[2] };
			tr = Trace( rest, rest, qfalse );
			Check( !tr.startsolid, "%s %s: box position test at the sweep's stop point is clear (startsolid=%d)",
			       label, FaceName( axis, dir ), tr.startsolid );
		}
	}
}

// Keep the box in inline model 1 and remove it from the stationary world.
// The two leaves now meet at the portal plane.
cmWorld_t *wired_test_door_world(void) {
	static cmWorld_t world;
	static cmodel_t models[2];
	cm_boundWorld = &world;
	BuildWorld(0, 12345);
	models[0] = models[1] = s_worldModel;
	cm.numSubModels = 2;
	cm.cmodels = models;
	s_leafs[0].numLeafBrushes = s_leafs[1].numLeafBrushes = 0;
	s_leafs[1].area = 1;
	s_brush.contents = CONTENTS_SOLID | CONTENTS_AREAPORTAL;
	cm_boundWorld = NULL;
	return &world;
}

cmWorld_t *CM_BindWorld(cmWorld_t *next) {
	cmWorld_t *previous = cm_boundWorld;
	cm_boundWorld = next;
	return previous;
}
int wired_test_inline_only;
int CM_NumBrushes(void) { return wired_test_inline_only ? 0 : cm.numBrushes; }
int CM_NumInlineModels(void) { return cm.numSubModels; }
clipHandle_t CM_InlineModel(int i) { return i; }
int CM_LeafArea(int i) { return cm.leafs[i].area; }
void CM_GetBrushData(int i, int *contents, int *shader, const char **name,
		float lo[3], float hi[3], int *sides) {
	const cbrush_t *b = &cm.brushes[i];
	*contents = b->contents;
	*shader = 0;
	*name = "door";
	*sides = b->numsides;
	VectorCopy(b->bounds[0],lo);
	VectorCopy(b->bounds[1],hi);
}

static void TestInlineShots( void ) {
	cmodel_t loaded[2], solid[2];
	vec3_t start = { -128, 0, 0 }, end = { 128, 0, 0 }, moved = { 0, 256, 0 };
	trace_t tr;
	const int shot = CONTENTS_SOLID | CONTENTS_BODY | CONTENTS_CORPSE;
	BuildWorld( 1, 3 );
	loaded[0] = loaded[1] = solid[1] = s_worldModel;
	cm.numSubModels = 2;
	cm.cmodels = loaded;
	s_leafs[0].numLeafBrushes = s_leafs[1].numLeafBrushes = 0;
	cbrush_t door = s_brush;
	door.contents = CONTENTS_SOLID;
	cm.world.brushes = &door;
	CM_CurrentWorld()->canonical.hull0Models = solid;

	CM_BoxTrace( &tr, start, end, NULL, NULL, 1, shot, qfalse );
	Check( tr.fraction < 1 && tr.contents == CONTENTS_SOLID, "shot hits closed inline door" );
	CM_BoxTrace( &tr, start, end, s_mins, s_maxs, 1, CONTENTS_SOLID | CONTENTS_PLAYERCLIP, qfalse );
	Check( tr.fraction < 1 && (tr.contents & CONTENTS_PLAYERCLIP), "movement still uses hull 1" );
	CM_TransformedBoxTrace( &tr, start, end, NULL, NULL, 1, shot, moved, vec3_origin, qfalse );
	Check( tr.fraction == 1, "shot clears moved door" );
	CM_BoxTrace( &tr, start, end, NULL, NULL, 0, shot, qfalse );
	Check( tr.fraction == 1, "door is absent from stationary world" );
	CM_CurrentWorld()->canonical.hull0Models = NULL;
	BuildWorld( 0, 4 );
}

extern int wired_test_acoustic_world(void);
int main( void ) {
	/* the Q1 clip brush: padded bounds, real faces in sides 0..5 */
	RunWorld( "q1-clip", 1 );
	/* 5: Q3 guard: the same brush with exact bounds and the flag clear answers identically */
	RunWorld( "q3", 0 );
	TestInlineShots();
	Check(wired_test_acoustic_world(), "moving acoustic door with a private CM world");

	fflush( stdout );
	if ( s_failures ) {
		fprintf( stderr, "cm_clip_position_test: %d of %d checks failed\n", s_failures, s_checks );
		return EXIT_FAILURE;
	}
	printf( "cm_clip_position_test: all %d checks passed\n", s_checks );
	return EXIT_SUCCESS;
}
