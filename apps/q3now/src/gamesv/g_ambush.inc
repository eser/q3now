// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#if FEAT_RECAST_NAVMESH
static void wired_drop_ambush( gentity_t *ent, int state, const char *reason ) {
	behaviorState_t *bs = ent->behaviorState;
	Behavior_StopNav( ent );
	wired_squad_slot( ent )->ownerSquad = 0;
	wired_ambush_for( ent )->deadline = 0;
	Behavior_Transition( ent, bs, state, reason );
}

// Spend at most eight of the twelve local queries on hiding places.
// Reserve four for short walkable exits with a real firing lane.
static qboolean wired_ambush_pair( gentity_t *ent, wired_ambush_t *a ) {
	static const vec3_t offsets[] = {
		{48,0,0}, {-48,0,0}, {0,48,0}, {0,-48,0},
		{40,40,0}, {-40,40,0}, {40,-40,0}, {-40,-40,0}
	};
	vec3_t seeds[ARRAY_LEN(offsets)], target;
	VectorCopy( a->watch, target );
	target[2] += 25;
	for ( int i = 0; i < ARRAY_LEN(offsets); ++i )
		VectorAdd( ent->r.currentOrigin, offsets[i], seeds[i] );
	int exits = 0;
	wired_tactical_result_t ranked;
	wired_rank_points( ent, a->watch, WI_AMBUSH, seeds, ARRAY_LEN(seeds), &ranked );
	for ( int i = 0; i < ranked.accepted; ++i ) {
		const float *hide = ranked.points[i].origin;
		if ( ranked.traces + 5 > WI_TACTICAL_TRACES ) break;
		ranked.traces++;
		if ( !Q1_ClearSweep( ent, ent->r.currentOrigin, hide ) ) continue;
		vec3_t dir, eye, side;
		VectorSubtract( hide, ent->r.currentOrigin, dir );
		int step;
		for ( step = 0; step < 4; ++step ) {
			VectorMA( ent->r.currentOrigin, step * 0.25f, dir, eye );
			eye[2] += 25;
			if ( wired_open_ray( ent, eye, target, &ranked ) ) break;
		}
		if ( step != 4 ) continue;
		VectorSubtract( hide, a->watch, dir );
		VectorSet( side, -dir[1], dir[0], 0 );
		if ( !VectorNormalize( side ) ) continue;
		for ( int sign = -1; sign <= 1; sign += 2 ) {
			if ( ++exits > WI_TACTICAL_POINTS - ARRAY_LEN(offsets) ||
			     ranked.traces + WI_POINT_TRACES > WI_TACTICAL_TRACES )
				return qfalse;
			wired_tactical_point_t exit = {0};
			float reach = MAX( MAX( ent->r.maxs[0], ent->r.maxs[1] ) + 8, 24 );
			VectorMA( hide, sign * reach, side, exit.origin );
			if ( wired_walk_cost( ent, hide, &exit, &ranked ) ) continue;
			ranked.traces++;
			if ( !Q1_ClearSweep( ent, hide, exit.origin ) ) continue;
			VectorCopy( exit.origin, eye );
			eye[2] += 25;
			if ( !wired_open_ray( ent, eye, target, &ranked ) ) continue;
			VectorCopy( hide, a->hide );
			VectorCopy( exit.origin, a->exit );
			return qtrue;
		}
	}
	return qfalse;
}

static qboolean wired_prepare_ambush( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
	const wired_observation_t *fact = &bs->observation;
	// Classic map sentries (including the alternate zombie flag) keep
	// their authored wake and pursuit behavior.
	if ( !(ent->flags & FL_Q1MONSTER) || (ent->spawnflags & 3) ||
	     !Q1_Walker( ent )->walk.count || wired_observation_source( fact ) != WI_OBS_SIGHT ||
	     level.time - fact->observedAt > BEHAVIOR_SIGHT_GRACE || !wired_ground_nav( ent ) ) return qfalse;
	wired_ambush_t *a = wired_ambush_for( ent );
	if ( a->sample == fact->observedAt && a->stamp == fact->stamp ) return qfalse;
	a->stamp = fact->stamp;
	a->sample = fact->observedAt;
	VectorAdd( fact->origin, a->motion, a->watch );
	if ( trap_PointContents( a->watch, ENTITYNUM_NONE ) & CONTENTS_SOLID )
		VectorCopy( fact->origin, a->watch );
	return wired_ambush_pair( ent, a );
}

static qboolean wired_begin_ambush( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_ambush_t *a = wired_ambush_for( ent );
	Behavior_StopNav( ent );
	if ( !Behavior_DriveToGoal( ent, a->hide ) ) return qfalse;
	if ( !wired_claim_post( ent, a->hide ) ) {
		Behavior_StopNav( ent );
		return qfalse;
	}
	a->enemy = bs->enemy;
	a->deadline = level.time + 6000;
	Behavior_Transition( ent, bs, BSTATE_STALK, "concealed route" );
	Com_Log( SEV_DEBUG, LOG_CH(ch_tactics),
	         "ambush actor=%d watch=%.1f,%.1f hide=%.1f,%.1f exit=%.1f,%.1f\n",
	         ent->s.number, a->watch[0], a->watch[1], a->hide[0], a->hide[1], a->exit[0], a->exit[1] );
	return qtrue;
}

// A script may already have submitted its own goal before the next
// behavior tick. Cancel the old action without erasing the new order.
static void wired_check_ambush_order( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_ambush_t *a = wired_ambush_for( ent );
	const float *goal = bs->state == BSTATE_EMERGE ? a->exit : a->hide;
	qboolean replaced = ent->navFollower && (bs->state == BSTATE_AMBUSH || !VectorCompare( ent->navGoal, goal ));
	if ( !replaced && !bs->scripted && bs->enemy == a->enemy ) return;
	if ( replaced ) ent->navFollower = qfalse;
	wired_drop_ambush( ent, replaced ? BSTATE_HUNT : BSTATE_IDLE, "order changed" );
	if ( replaced ) {
		G_SetOrigin( ent, ent->r.currentOrigin );
		ent->navFollower = qtrue;
	}
}

static void wired_run_ambush( gentity_t *ent, gentity_t *enemy ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_ambush_t *a = wired_ambush_for( ent );
	if ( level.time >= a->deadline || !wired_ground_nav( ent ) || wired_needs_retreat( ent ) ||
	     !wired_claim_post( ent, bs->state == BSTATE_EMERGE ? a->exit : a->hide ) ) {
		wired_drop_ambush( ent, BSTATE_HUNT, "ambush interrupted" );
		return;
	}
	// A sight test is the only use of the live target. An occluded
	// player cannot steer the plan or trigger the exit by proximity.
	vec3_t eye, target, forward, dir;
	VectorCopy( ent->r.currentOrigin, eye );
	eye[2] += 25;
	VectorCopy( enemy->r.currentOrigin, target );
	target[2] += enemy->client->ps.viewheight;
	VectorSubtract( eye, target, dir );
	float range = VectorNormalize( dir );
	AngleVectors( enemy->client->ps.viewangles, forward, NULL, NULL );
	qboolean clear = Q1_LineOfSight( ent, eye, target, NULL );
	qboolean spotted = clear && (range < 120 || DotProduct( dir, forward ) >= 0.7071f);
	qboolean seen = clear && !(enemy->flags & FL_CLOAK) && enemy->client->ps.powerups[PW_INVIS] <= level.time &&
	                (bs->state == BSTATE_EMERGE ? range < 1000 : Behavior_Q1Visible( ent, enemy ));
	if ( spotted || (clear && bs->state == BSTATE_STALK) ) {
		if ( seen ) wired_record_sight( ent, enemy );
		wired_learn( ent, WI_AGGRESSION, -1 );
		wired_drop_ambush( ent, seen ? BSTATE_BATTLE : BSTATE_HUNT, "ambush exposed" );
		return;
	}
	if ( bs->state == BSTATE_AMBUSH ) {
		if ( !seen ) return;
		wired_record_sight( ent, enemy );
		if ( !Q1_ClearSweep( ent, ent->r.currentOrigin, a->exit ) || !Behavior_DriveToGoal( ent, a->exit ) ) {
			wired_drop_ambush( ent, BSTATE_BATTLE, "exit blocked" );
			return;
		}
		if ( !wired_claim_post( ent, a->exit ) ) {
			wired_drop_ambush( ent, BSTATE_HUNT, "exit reserved" );
			return;
		}
		Behavior_Transition( ent, bs, BSTATE_EMERGE, "target crossed" );
		return;
	}
	const float *goal = bs->state == BSTATE_STALK ? a->hide : a->exit;
	if ( Distance( ent->r.currentOrigin, goal ) > 2 ) {
		if ( !ent->navFollower || !Q1_ClearSweep( ent, ent->r.currentOrigin, goal ) )
			wired_drop_ambush( ent, BSTATE_HUNT, "ambush route blocked" );
		return;
	}
	if ( bs->state == BSTATE_EMERGE ) {
		if ( seen ) wired_record_sight( ent, enemy );
		wired_drop_ambush( ent, seen ? BSTATE_BATTLE : BSTATE_HUNT, "left cover" );
		return;
	}
	Behavior_StopNav( ent );
	VectorSubtract( a->watch, ent->r.currentOrigin, dir );
	ent->s.angles[YAW] = ent->r.currentAngles[YAW] = vectoyaw( dir );
	VectorCopy( ent->s.angles, ent->s.apos.trBase );
	Behavior_Transition( ent, bs, BSTATE_AMBUSH, "in position" );
}
#endif
