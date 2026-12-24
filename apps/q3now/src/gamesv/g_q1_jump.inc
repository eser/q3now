// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// A directed, actor-sized transition between two walk-only corridors.
// Never publish these as general jump links to bots or tactical queries.
static qboolean Q1_JumpArc( gentity_t *ent, gentity_t *pad, vec3_t launch, vec3_t land ) {
	trajectory_t arc = { .trType = TR_GRAVITY };
	VectorCopy( pad->pos1, arc.trDelta );
	int axis = fabsf( arc.trDelta[1] ) > fabsf( arc.trDelta[0] );
	int side = 1 - axis;
	if ( !arc.trDelta[axis] ) return qfalse;
	// Aim just inside the first hull contact, not at the center of a
	// brush which may extend beyond the walkable edge.
	vec3_t top, bottom, mins, maxs;
	top[side] = Com_Clamp( pad->r.absmin[side]+2, pad->r.absmax[side]-2, ent->r.currentOrigin[side] );
	top[axis] = arc.trDelta[axis] > 0 ? pad->r.absmin[axis] - ent->r.maxs[axis] + 4
	                                 : pad->r.absmax[axis] - ent->r.mins[axis] - 4;
	top[2] = pad->r.absmin[2] - ent->r.mins[2] + Q1_STEP_HEIGHT;
	VectorCopy( top, bottom );
	bottom[2] = pad->r.absmin[2] - ent->r.maxs[2];
	trace_t tr;
	trap_Trace( &tr, top, ent->r.mins, ent->r.maxs, bottom, ent->s.number, MASK_PLAYERSOLID );
	if ( !Q1_Floor( &tr ) || !Q1_Supported( ent, tr.endpos, NULL ) ) return qfalse;
	VectorCopy( tr.endpos, launch );
	VectorAdd( launch, ent->r.mins, mins );
	VectorAdd( launch, ent->r.maxs, maxs );
	if ( !trap_EntityContact( mins, maxs, pad ) ) return qfalse;
	VectorCopy( launch, arc.trBase );
	vec3_t from, to;
	VectorCopy( launch, from );
	for ( int ms = 50; ms <= 2000; ms += 50 ) {
		BG_EvaluateTrajectory( &arc, ms, to );
		trap_Trace( &tr, from, ent->r.mins, ent->r.maxs, to, ent->s.number, MASK_PLAYERSOLID );
		if ( tr.startsolid || tr.fraction < 1 ) {
			if ( !Q1_Floor( &tr ) || !Q1_Supported( ent, tr.endpos, NULL ) ) return qfalse;
			VectorCopy( tr.endpos, land );
			VectorAdd( land, ent->r.mins, mins );
			VectorAdd( land, ent->r.maxs, maxs );
			if ( trap_EntityContact( mins, maxs, pad ) ) return qfalse;
			VectorCopy( land, from );
			from[2] += ent->r.mins[2] + 1;
			return !(trap_PointContents( from, ent->s.number ) & (CONTENTS_LAVA | CONTENTS_SLIME));
		}
		VectorCopy( to, from );
	}
	return qfalse;
}

static qboolean Q1_JumpLeg( vec3_t start, vec3_t end, int agent, navPath_t *path ) {
	int result = G_Nav_FindPathBlocked( start, end, agent | NAV_QUERY_WALK_ONLY, path );
	if ( result <= 0 || (result & NAV_FINDPATH_PARTIAL) || !path->count ) return qfalse;
	// Reject a nearest-poly snap across a gap or to a different storey.
	return Distance( start, path->positions[0] ) <= Q1_STEP_HEIGHT &&
	       Distance( end, path->positions[path->count-1] ) <= Q1_STEP_HEIGHT;
}

static float Q1_WalkLength( const navPath_t *path ) {
	float length = 0;
	for ( int i = 1; i < path->count; i++ )
		length += Distance( path->positions[i-1], path->positions[i] );
	return length;
}

qboolean wired_q1_jump_route( gentity_t *ent, int agent, qboolean complete, navPath_t *approach ) {
	if ( ent->client || !(ent->flags & FL_Q1MONSTER) || (ent->flags & FL_Q1_FIXED) ||
	     ent->navMovement != NAVMOVE_GROUND ) return qfalse;
	// Ignore small detours and prefer walking on ties. Charge a stride
	// for the transition so minor changes cannot flip the decision.
	const float penalty = 32;
	float best = complete ? Q1_WalkLength( approach ) : 1e9f;
	if ( best <= Distance( ent->r.currentOrigin, ent->navGoal ) + penalty ) return qfalse;
	qboolean found = qfalse;
	gentity_t *pad = NULL;
	navPath_t leg;
	while ( (pad = G_Find( pad, FOFS(classname), "q1_trigger_monsterjump" )) ) {
		vec3_t launch, land;
		if ( !pad->r.linked || !pad->touch || !Q1_JumpArc( ent, pad, launch, land ) ) continue;
		float cost = Distance( launch, land ) + penalty;
		if ( cost + Distance( ent->r.currentOrigin, launch ) + Distance( land, ent->navGoal ) >= best ||
		     !Q1_JumpLeg( ent->r.currentOrigin, launch, agent, &leg ) ) continue;
		cost += Q1_WalkLength( &leg );
		if ( cost + Distance( land, ent->navGoal ) >= best ) continue;
		navPath_t exit;
		if ( !Q1_JumpLeg( land, ent->navGoal, agent, &exit ) ) continue;
		cost += Q1_WalkLength( &exit );
		if ( cost >= best ) continue;
		best = cost;
		found = qtrue;
		// Keep the supported launch point even when Detour snaps it
		// back from the ledge. Only a physical touch can launch the actor.
		if ( leg.count == 1 ) {
			leg.polyrefs[1] = leg.polyrefs[0];
			leg.count++;
		}
		leg.flags[leg.count-1] = NAV_PATHFLAG_END | WIRED_Q1_JUMP_CORNER;
		VectorCopy( launch, leg.positions[leg.count-1] );
		*approach = leg;
	}
	return found;
}
