// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#if FEAT_RECAST_NAVMESH
#include "g_tactics.h"

LOG_DECLARE_CHANNEL( ch_tactics, "game.behavior.tactics" );

// Local walking queries only. A long detour is not a nearby refuge.
// Per seed: floor, five supports, four sweeps, four sight rays and two
// shoulder clearances. Reserve the whole cost before starting a seed.
#define WI_ROUTE_LEGS 4
#define WI_POINT_TRACES (1 + 5 + WI_ROUTE_LEGS + 4 + 2)

static qboolean wired_open_ray( const gentity_t *actor, const vec3_t from, const vec3_t to,
                                wired_tactical_result_t *result ) {
	trace_t hit;
	result->traces++;
	trap_Trace( &hit, from, NULL, NULL, to, actor->s.number, MASK_SOLID );
	return !hit.startsolid && hit.fraction == 1;
}

static wired_rejection_t wired_walk_cost( gentity_t *actor, const vec3_t start, wired_tactical_point_t *p,
                                          wired_tactical_result_t *result ) {
	// Player is the live bake. Validate actual bounds, including large
	// monsters, against the world instead of assuming the baked radius.
	vec3_t up, down;
	VectorCopy( p->origin, up );
	VectorCopy( p->origin, down );
	up[2] += Q1_STEP_HEIGHT;
	down[2] -= Q1_STEP_HEIGHT;
	trace_t hit;
	result->traces++;
	trap_Trace( &hit, up, actor->r.mins, actor->r.maxs, down, actor->s.number, MASK_PLAYERSOLID );
	if ( hit.startsolid || hit.allsolid ) return WI_NO_ROOM;
	if ( !Q1_Floor( &hit ) ) return WI_NO_FLOOR;
	VectorCopy( hit.endpos, p->origin );
	p->origin[2] += 0.125f;
	if ( !Q1_Supported( actor, p->origin, &result->traces ) ) return WI_NO_FLOOR;

	// The player mesh uses standing origins, 24 units above the floor.
	vec3_t meshGoal, meshStart;
	VectorCopy( p->origin, meshGoal );
	VectorCopy( start, meshStart );
	meshGoal[2] += 24 + actor->r.mins[2];
	meshStart[2] += 24 + actor->r.mins[2];
	vec3_t extent = {8, 8, Q1_STEP_HEIGHT};
	navPolyRef_t ref = trap_Nav_FindNearestPoly( meshGoal, extent );
	if ( !ref ) return WI_NO_MESH;
	p->flags = trap_Nav_GetPolyAreaFlags( ref );
	// OPENABLE_CLOSED can tag the entire approach polygon. The live
	// hull sweep below decides whether the route actually crosses the door.
	const int forbidden = NAVPOLY_BLOCKED | NAVPOLY_LAVA | NAVPOLY_SPECIAL_LINK;
	if ( p->flags & forbidden ) return WI_CLOSED;

	navPath_t path;
	result->paths++;
	int found = G_Nav_FindPathBlocked( meshStart, meshGoal,
	                                  NAV_AGENT_PLAYER | NAV_QUERY_WALK_ONLY, &path );
	if ( found <= 0 || (found & NAV_FINDPATH_PARTIAL) || path.count < 2 ) return WI_NO_ROUTE;
	if ( path.count > WI_ROUTE_LEGS + 1 ) return WI_TOO_LONG;
	// Detour can snap a goal to a different ledge or across a thin wall.
	vec3_t offset;
	VectorSubtract( path.positions[path.count - 1], meshGoal, offset );
	if ( fabsf( offset[2] ) > Q1_STEP_HEIGHT || offset[0]*offset[0] + offset[1]*offset[1] > 8*8 )
		return WI_WRONG_FLOOR;

	vec3_t from, to;
	VectorCopy( start, from );
	for ( int i = 1; i < path.count; ++i ) {
		if ( path.traversalMode[i] != NAV_TM_NONE && path.traversalMode[i] != NAV_TM_WALK )
			return WI_NO_ROUTE;
		if ( path.polyrefs[i] && (trap_Nav_GetPolyAreaFlags( path.polyrefs[i] ) & forbidden) )
			return WI_CLOSED;
		if ( i == path.count - 1 ) {
			VectorCopy( p->origin, to );
		} else {
			VectorCopy( path.positions[i], to );
			to[2] -= 24 + actor->r.mins[2];
		}
		result->traces++;
		if ( !Q1_ClearSweep( actor, from, to ) ) return WI_CLOSED;
		p->cost += Distance( from, to );
		VectorCopy( to, from );
	}
	return WI_REACHABLE;
}

static wired_rejection_t wired_evaluate_point( gentity_t *actor, const vec3_t threat, wired_tactic_t tactic,
                                               wired_tactical_point_t *p, wired_tactical_result_t *result ) {
	wired_rejection_t reject = wired_walk_cost( actor, actor->r.currentOrigin, p, result );
	if ( reject ) return reject;
	if ( wired_post_taken( actor, p->origin ) ) return WI_RESERVED;
	if ( tactic == WI_RALLY ) {
		p->score = -(int)p->cost;
		return WI_REACHABLE;
	}
	vec3_t eye, target, lateral, approach, flank;
	VectorCopy( p->origin, eye );
	eye[2] += MIN( 25, actor->r.maxs[2] - 1 );
	VectorCopy( threat, target );
	target[2] += 25;
	VectorSubtract( actor->r.currentOrigin, threat, approach );
	VectorSubtract( p->origin, threat, flank );
	approach[2] = flank[2] = 0;
	float before = VectorNormalize( approach );
	float after = VectorNormalize( flank );
	p->gain = after - before;
	float dot = DotProduct( approach, flank );
	if ( before && after ) p->angle = RAD2DEG( acos( MAX( -1, MIN( 1, dot ) ) ) );
	p->visible = wired_open_ray( actor, eye, target, result );
	if ( tactic == WI_FLANK ) {
		if ( !p->visible || p->angle < 20 || p->angle > 100 ) return WI_NO_SHOT;
		p->score = (int)(4 * p->angle - p->cost);
		return WI_REACHABLE;
	}
	int exposed = p->visible + wired_open_ray( actor, p->origin, target, result );
	VectorSet( lateral, -flank[1], flank[0], 0 );
	float radius = MAX( actor->r.maxs[0], actor->r.maxs[1] );
	int lanes = 0;
	for ( int side = -1; side <= 1; side += 2 ) {
		vec3_t shoulder;
		VectorMA( eye, side * radius, lateral, shoulder );
		if ( wired_open_ray( actor, eye, shoulder, result ) &&
		     wired_open_ray( actor, shoulder, target, result ) ) lanes++;
	}
	p->exposure = (exposed + lanes) * 0.25f;
	// Keep fallback routes in the same bounded pass. A covered point
	// always sorts ahead of an exposed escape, regardless of path cost.
	if ( tactic == WI_RETREAT ) tactic = exposed ? WI_ESCAPE : WI_HIDE;
	p->escape = tactic == WI_ESCAPE;
	if ( tactic != WI_ESCAPE && exposed ) return WI_EXPOSED;
	if ( tactic == WI_ESCAPE && p->gain <= 0 ) return WI_NO_GAIN;
	if ( tactic == WI_AMBUSH && !lanes ) return WI_NO_SHOT;

	// Cover metadata is a preference, never proof of occlusion.
	int discipline = actor->behaviorState ? wired_trait( actor->behaviorState, WI_DISCIPLINE ) : 50;
	float score = -p->cost - (156 + 2 * discipline) * p->exposure;
	if ( p->flags & NAVPOLY_COVER ) score += 32;
	if ( tactic == WI_ESCAPE ) score += 2 * p->gain;
	if ( tactic == WI_AMBUSH ) score += 2 * p->angle + 80 * lanes;
	p->score = (int)score;
	return WI_REACHABLE;
}

static qboolean wired_precedes( const wired_tactical_point_t *a, const wired_tactical_point_t *b ) {
	if ( a->reason != b->reason ) return a->reason < b->reason;
	if ( a->escape != b->escape ) return !a->escape;
	if ( a->score != b->score ) return a->score > b->score;
	for ( int i = 0; i < 3; ++i )
		if ( a->origin[i] != b->origin[i] ) return a->origin[i] < b->origin[i];
	return qfalse;
}

int wired_rank_points( gentity_t *actor, const vec3_t threat, wired_tactic_t tactic,
                       const vec3_t *seeds, int count, wired_tactical_result_t *result ) {
	static const char *const reasons[] = {
		"ok", "unsupported", "clearance", "off-mesh", "unreachable", "bad-snap",
		"blocked", "detour", "exposed", "no-gain", "no-shot", "reserved"
	};
	memset( result, 0, sizeof(*result) );
	if ( actor->navMovement != NAVMOVE_GROUND || !trap_Nav_IsReady() ) return 0;
	if ( !seeds ) count = WI_TACTICAL_POINTS;
	for ( int i = 0; i < count && i < WI_TACTICAL_POINTS; ++i ) {
		if ( result->traces + WI_POINT_TRACES > WI_TACTICAL_TRACES ) break;
		wired_tactical_point_t point = {0};
		if ( seeds ) {
			VectorCopy( seeds[i], point.origin );
		} else {
			static const vec3_t directions[] = {
				{1,0,0}, {0.5f,0.8660254f,0}, {-0.5f,0.8660254f,0},
				{-1,0,0}, {-0.5f,-0.8660254f,0}, {0.5f,-0.8660254f,0}
			};
			VectorMA( actor->r.currentOrigin, i < 6 ? 96 : 192, directions[i % 6], point.origin );
		}
		point.reason = wired_evaluate_point( actor, threat, tactic, &point, result );
		if ( !point.reason ) result->accepted++;
		int slot = result->count++;
		while ( slot && wired_precedes( &point, &result->points[slot - 1] ) ) {
			result->points[slot] = result->points[slot - 1];
			slot--;
		}
		result->points[slot] = point;
	}
	for ( int i = 0; i < result->count; ++i ) {
		const wired_tactical_point_t *p = &result->points[i];
		Com_Log( SEV_DEBUG, LOG_CH(ch_tactics),
		         "tactics actor=%d rank=%d at=%.1f,%.1f,%.1f flags=%d result=%s score=%d cost=%.1f exposure=%.2f angle=%.1f\n",
		         actor->s.number, i, p->origin[0], p->origin[1], p->origin[2], p->flags, reasons[p->reason],
		         p->score, p->cost, p->exposure, p->angle );
	}
	return result->accepted;
}
#endif
