// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#if FEAT_RECAST_NAVMESH
// A maneuver belongs to a squad fighting one confirmed target. Decisions
// run on the normal AI tick. No global leader pointer survives slot reuse.
enum { WI_RALLY_MS = 2500, WI_RETRY_MS = 2000 };

typedef struct {
	gentity_t *leader, *support, *wing;
	qboolean busy;
} wired_team_t;

static qboolean wired_participant( gentity_t *actor, gentity_t *member ) {
	if ( !member || !member->inuse || member->health <= 0 || !member->aiThink ||
	     !G_SameSquad( actor, member ) || !(member->flags & FL_Q1MONSTER) ||
	     (member->flags & FL_Q1_FIXED) || member->navMovement != NAVMOVE_GROUND ||
	     member->s.pos.trType == TR_GRAVITY ) return qfalse;
	behaviorState_t *bs = member->behaviorState;
	return !bs->scripted && !bs->reaction.mode && !bs->luaDecide && !wired_ambushing( bs->state ) &&
	       bs->state != BSTATE_TAKECOVER && bs->state != BSTATE_FLEE &&
	       2LL * member->health > Q1_Walker( member )->maxHealth &&
	       bs->enemy == actor->behaviorState->enemy &&
	       level.time - bs->observation.observedAt <= BEHAVIOR_SIGHT_GRACE &&
	       wired_observation_source( &bs->observation ) == WI_OBS_SIGHT &&
	       wired_confidence( &bs->observation, bs->enemy, level.time );
}

static qboolean wired_gunner( gentity_t *m ) {
	const q1Combat_t *c = Q1_Combat( m );
	return c->authored ? (c->attacks[Q1_SHOTGUN].count || c->attacks[Q1_VOLLEY].count || c->attacks[Q1_GRENADE].count ||
	                       c->attacks[Q1_LASER].count || c->attacks[Q1_HOMING].count || c->attacks[Q1_LIGHTNING].count || c->attacks[Q1_FLESH_A].count) : m->attackMode == ATTACK_RANGED;
}

// Fill the scarce ranged and mobile slots first. Pool order breaks ties.
// With two survivors the gunner also leads until a third member joins.
static wired_team_t wired_assign_roles( gentity_t *actor ) {
	wired_team_t team = {0};
	gentity_t *members[MAX_MONSTERS];
	int count = 0, best = -1;
	for ( int i = 0; i < MAX_MONSTERS; ++i ) {
		gentity_t *m = behaviorOwners[i];
		if ( !m || !G_SameSquad( actor, m ) || m->health <= 0 ) continue;
		behaviorState_t *bs = m->behaviorState;
		if ( m != actor && bs->enemy == actor->behaviorState->enemy &&
		     ((bs->action.kind && bs->action.kind != WIRED_ACTION_MOVE) ||
		      bs->bbInt[BB_LAST_ATTACK] == level.time) ) team.busy = qtrue;
		if ( !wired_participant( actor, m ) ) continue;
		members[count++] = m;
		if ( !wired_gunner( m ) ) continue;
		int score = wired_trait( bs, WI_AGGRESSION ) + wired_trait( bs, WI_DISCIPLINE );
		if ( score > best ) { team.support = m; best = score; }
	}
	if ( !team.support || count < 2 ) return team;
	best = -1;
	for ( int i = 0; i < count; ++i ) {
		gentity_t *m = members[i];
		if ( m == team.support || !Q1_Walker( m )->run.count ) continue;
		int score = wired_trait( m->behaviorState, WI_COURAGE ) + (wired_gunner( m ) ? 0 : 101);
		if ( score > best ) { team.wing = m; best = score; }
	}
	best = -1;
	for ( int i = 0; i < count; ++i ) {
		gentity_t *m = members[i];
		if ( m == team.support || m == team.wing ) continue;
		int score = wired_trait( m->behaviorState, WI_DISCIPLINE ) + wired_trait( m->behaviorState, WI_LOYALTY );
		if ( score > best ) { team.leader = m; best = score; }
	}
	if ( !team.leader ) team.leader = team.support;
	return team;
}

static void wired_hold_line( gentity_t *ent, gentity_t *enemy, qboolean visible ) {
	if ( ent->navFollower ) Behavior_StopNav( ent );
	Behavior_Transition( ent, ent->behaviorState, BSTATE_BATTLE, "hold formation" );
	if ( visible ) Behavior_FaceEnemy( ent, enemy );
}

static void wired_regroup( gentity_t *ent ) {
	for ( int i = 0; i < MAX_MONSTERS; ++i ) {
		gentity_t *m = behaviorOwners[i];
		if ( !wired_participant( ent, m ) ) continue;
		wired_squad_slot_t *s = &squadSlots[i];
		s->planSquad = ent->squad;
		s->opponent = ent->behaviorState->enemy;
		s->phase = WI_REGROUP;
		s->until = level.time + WI_RALLY_MS + WI_RETRY_MS;
		s->checkAt = 0;
		s->ownerSquad = 0;
		if ( m->behaviorState->action.kind == Q1_SHOTGUN || m->behaviorState->action.kind == Q1_LASER || m->behaviorState->action.kind == Q1_HOMING )
			wired_action_finish( &m->behaviorState->action, &q1AttackOps, m, ACTION_CANCELLED );
		if ( m->navFollower ) Behavior_StopNav( m );
	}
	Com_Log( SEV_DEBUG, LOG_CH(ch_tactics), "squad=%d regroup blocked=%d\n", ent->squad, ent->s.number );
}

// Entering formation is not enough if the actor would stop in the
// gunner's lane. Project the candidate onto the last confirmed shot.
static qboolean wired_outside_lane( gentity_t *ent, gentity_t *gunner, const vec3_t point ) {
	if ( ent == gunner ) return qtrue;
	vec3_t line, delta, closest;
	VectorSubtract( gunner->behaviorState->observation.origin, gunner->r.currentOrigin, line );
	VectorSubtract( point, gunner->r.currentOrigin, delta );
	float length = VectorNormalize( line );
	float along = DotProduct( line, delta );
	if ( along <= 0 || along >= length ) return qtrue;
	VectorMA( gunner->r.currentOrigin, along, line, closest );
	return Distance( closest, point ) > MAX( ent->r.maxs[0], ent->r.maxs[1] ) + 6;
}

static void wired_rally( gentity_t *ent, const wired_team_t *team ) {
	wired_squad_slot_t *s = wired_squad_slot( ent );
	const float *center = team->leader->r.currentOrigin;
	if ( ent == team->leader || (wired_in_formation( DistanceSquared( ent->r.currentOrigin, center ),
	     WIRED_FORMATION_DISTANCE ) && wired_outside_lane( ent, team->support, ent->r.currentOrigin )) ) {
		wired_hold_line( ent, NULL, qfalse );
		s->ownerSquad = 0;
		return;
	}
	if ( level.time < s->checkAt ) return;
	// Alternate the sampling radius on retries in tight rooms. Keep
	// each query within the same twelve-point tactical budget.
	int retry = (WI_RALLY_MS + WI_RETRY_MS - (s->until - level.time)) / 500;
	float radius = WIRED_FORMATION_DISTANCE - (retry & 1 ? 40 : 16);
	s->checkAt = level.time + 500;
	if ( ent->navFollower && wired_in_formation( DistanceSquared( ent->navGoal, center ), WIRED_FORMATION_DISTANCE ) &&
	     wired_outside_lane( ent, team->support, ent->navGoal ) && wired_claim_post( ent, ent->navGoal ) ) return;
	vec3_t seeds[WI_TACTICAL_POINTS];
	int count = 0;
	for ( int i = 0; i < WI_TACTICAL_POINTS; ++i ) {
		vec3_t angles = {0, 360.0f * i / WI_TACTICAL_POINTS + (retry & 1 ? 15 : 0), 0}, forward;
		AngleVectors( angles, forward, NULL, NULL );
		VectorMA( center, radius, forward, seeds[count] );
		if ( wired_outside_lane( ent, team->support, seeds[count] ) ) count++;
	}
	wired_tactical_result_t ranked;
	if ( ent->navFollower ) Behavior_StopNav( ent );
	if ( !wired_rank_points( ent, center, WI_RALLY, seeds, count, &ranked ) ) return;
	Behavior_Transition( ent, ent->behaviorState, BSTATE_HUNT, "regroup" );
	if ( wired_claim_post( ent, ranked.points[0].origin ) )
		Behavior_DriveToGoal( ent, ranked.points[0].origin );
}

static qboolean wired_flank( gentity_t *ent, wired_squad_slot_t *s, gentity_t *support ) {
	const float *target = ent->behaviorState->observation.origin;
	if ( s->phase == WI_FORMING ) {
		wired_tactical_result_t ranked;
		if ( !wired_rank_points( ent, target, WI_FLANK, NULL, 0, &ranked ) ) return qfalse;
		// A lateral move relative to the wing can still finish directly
		// behind the gunner. Require at least 30 degrees of separation.
		vec3_t line;
		VectorSubtract( support->r.currentOrigin, target, line );
		line[2] = 0;
		if ( !VectorNormalize( line ) ) return qfalse;
		int i;
		for ( i = 0; i < ranked.accepted; ++i ) {
			vec3_t side;
			VectorSubtract( ranked.points[i].origin, target, side );
			side[2] = 0;
			if ( VectorNormalize( side ) && fabsf( DotProduct( line, side ) ) <= 0.8660254f ) break;
		}
		if ( i == ranked.accepted ) return qfalse;
		VectorCopy( ranked.points[i].origin, s->destination );
		Behavior_StopNav( ent );
		Behavior_Transition( ent, ent->behaviorState, BSTATE_HUNT, "flank" );
		if ( !Behavior_DriveToGoal( ent, s->destination ) ) return qfalse;
		s->phase = WI_MOVING;
		s->until = level.time + 4000;
		s->checkAt = level.time + 300;
	}
	if ( !wired_claim_post( ent, s->destination ) || level.time >= s->until ) return qfalse;
	if ( Distance( ent->r.currentOrigin, s->destination ) <= 12 ) {
		Behavior_StopNav( ent );
		s->phase = WI_CROSSFIRE;
		return qtrue;
	}
	if ( !ent->navFollower || !VectorCompare( ent->navGoal, s->destination ) ) return qfalse;
	if ( level.time >= s->checkAt ) {
		s->checkAt = level.time + 300;
		wired_tactical_point_t point = {0};
		wired_tactical_result_t result = {0};
		VectorCopy( s->destination, point.origin );
		if ( wired_walk_cost( ent, ent->r.currentOrigin, &point, &result ) ) return qfalse;
	}
	return qtrue;
}

// Support owns the first attack. After the wing arrives it may use the
// gunner's recovery window. Existing frame events still own all damage.
static qboolean wired_coordinate( gentity_t *ent, gentity_t *enemy, qboolean visible, qboolean canStart ) {
	wired_squad_slot_t *s = wired_squad_slot( ent );
	behaviorState_t *bs = ent->behaviorState;
	wired_team_t team = {0};
	if ( ent->squad > 0 && wired_ground_nav( ent ) && wired_participant( ent, ent ) )
		team = wired_assign_roles( ent );
	if ( !team.wing || s->planSquad != ent->squad || s->opponent != bs->enemy ||
	     (s->phase == WI_REGROUP && level.time >= s->until) ||
	     (s->phase != WI_REGROUP && (s->wing != team.wing->s.number ||
	      s->leader != team.leader->s.number || s->support != team.support->s.number)) ) {
		if ( s->planSquad ) {
			if ( ent->navFollower && s->ownerSquad ) Behavior_StopNav( ent );
			s->ownerSquad = 0;
			s->planSquad = 0;
			s->phase = WI_FORMING;
		}
		if ( !team.wing ) return qfalse;
		s->planSquad = ent->squad;
		s->opponent = bs->enemy;
		s->leader = team.leader->s.number;
		s->support = team.support->s.number;
		s->wing = team.wing->s.number;
		if ( ent == team.leader )
			Com_Log( SEV_DEBUG, LOG_CH(ch_tactics), "squad=%d leader=%d support=%d wing=%d\n",
			         ent->squad, s->leader, s->support, s->wing );
	}
	if ( s->phase == WI_REGROUP ) {
		// A permanently blocked flank must not cancel every subsequent
		// wind-up. Allow support fire from formation before the next try.
		if ( ent != team.support || s->until - level.time > WI_RETRY_MS || ent->navFollower ) {
			wired_rally( ent, &team );
			return qtrue;
		}
	}
	if ( ent == team.wing && s->phase != WI_CROSSFIRE ) {
		if ( !wired_flank( ent, s, team.support ) ) wired_regroup( ent );
		return qtrue;
	}
	if ( ent == team.wing && !wired_gunner( ent ) ) {
		// Melee finishes the approach using its own attack ranges.
		s->ownerSquad = 0;
		if ( !team.busy ) return qfalse;
	}
	wired_hold_line( ent, enemy, visible );
	if ( ent == team.wing && wired_gunner( ent ) &&
	     (!visible || Distance( ent->r.currentOrigin, s->destination ) > 12 || !wired_claim_post( ent, s->destination )) ) {
		wired_regroup( ent );
		return qtrue;
	}
	if ( !visible || !canStart || team.busy || (ent != team.support && ent != team.wing) ) return qtrue;
	if ( !Q1_Combat( ent )->authored && level.time - bs->bbInt[BB_LAST_ATTACK] < Behavior_AttackInterval( bs ) )
		return qtrue;
	float chance;
	int kind = Q1_AttackOption( ent, enemy, &chance );
	if ( kind == Q1_SHOTGUN || kind == Q1_LASER || kind == Q1_HOMING || kind == Q1_VOLLEY || kind == Q1_GRENADE || kind == Q1_LIGHTNING || kind == Q1_FLESH_A || kind == Q1_NATIVE_MISSILE ) {
		Q1_CommitAttack( bs, kind, 1 );
		if ( kind > 0 ) Q1_AttackFrame( ent, enemy, kind );
		else Behavior_RangedAttack( ent, bs, enemy );
	}
	return qtrue;
}
#endif
