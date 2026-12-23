// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#if FEAT_RECAST_NAVMESH
static qboolean wired_ground_nav( gentity_t *ent ) {
	return ent->navMovement == NAVMOVE_GROUND && !(ent->flags & FL_Q1_FIXED) && trap_Nav_IsReady();
}

static int wired_retreat_health( gentity_t *ent ) {
	// Generic console spawns keep their absolute threshold. Q1 Soldier
	// and Dog would otherwise retreat even at full health.
	return (ent->flags & FL_Q1MONSTER) ? Q1_Walker( ent )->maxHealth : BEHAVIOR_HEALTH_FULL;
}

static int wired_retreat_threshold( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
	return (ent->flags & FL_Q1MONSTER)
		? wired_low_health( wired_trait( bs, WI_COURAGE ), wired_trait( bs, WI_AGGRESSION ) )
		: BEHAVIOR_LOWHEALTH;
}

static qboolean wired_needs_retreat( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_retreat_t *r = wired_retreat_for( ent );
	if ( bs->state == BSTATE_TAKECOVER || bs->state == BSTATE_FLEE ) return wired_ground_nav( ent );
	if ( ent->health > wired_retreat_health( ent ) * wired_retreat_threshold( ent ) / 100 ||
	     (r->spentHealth && ent->health >= r->spentHealth) ) return qfalse;
	return wired_observation_source( &bs->observation ) == WI_OBS_SIGHT && wired_ground_nav( ent );
}

static void wired_end_retreat( gentity_t *ent, const char *reason ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_retreat_t *r = wired_retreat_for( ent );
	// One bounded attempt per injury. A trapped actor can fight back
	// instead of issuing the same failed path request every AI tick.
	r->spentHealth = ent->health;
	Com_Log( SEV_DEBUG, LOG_CH(ch_tactics), "retreat actor=%d end=%s plans=%d\n",
	         ent->s.number, reason, r->plans );
	r->deadline = 0;
	wired_squad_slot( ent )->ownerSquad = 0;
	Behavior_StopNav( ent );
	Behavior_Transition( ent, bs, bs->observation.observedAt == level.time ? BSTATE_BATTLE : BSTATE_HUNT, reason );
}

static qboolean wired_in_cover( gentity_t *ent, const vec3_t threat ) {
	vec3_t eye, target;
	VectorCopy( ent->r.currentOrigin, eye );
	eye[2] += MIN( 25, ent->r.maxs[2] - 1 );
	VectorCopy( threat, target );
	target[2] += 25;
	trace_t hit;
	trap_Trace( &hit, eye, NULL, NULL, target, ent->s.number, MASK_SOLID );
	if ( hit.startsolid || hit.fraction == 1 ) return qfalse;
	trap_Trace( &hit, ent->r.currentOrigin, NULL, NULL, target, ent->s.number, MASK_SOLID );
	return !hit.startsolid && hit.fraction < 1;
}

static void wired_run_retreat( gentity_t *ent, int request, const wired_tactical_point_t *goal ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_retreat_t *r = wired_retreat_for( ent );
	const float *threat = bs->observation.origin;
	wired_tactical_result_t ranked;
	if ( !r->deadline ) {
		if ( r->spentHealth && ent->health >= r->spentHealth ) return;
		r->deadline = level.time + BEHAVIOR_COVER_HOLD;
		r->plans = r->holdUntil = 0;
	} else if ( level.time >= r->deadline ) {
		wired_end_retreat( ent, "retreat deadline" );
		return;
	} else if ( r->plans ) {
		if ( bs->state == BSTATE_TAKECOVER && !wired_claim_post( ent, ent->navGoal ) ) {
			wired_end_retreat( ent, "cover reassigned" );
			return;
		}
		float remaining = Distance( ent->r.currentOrigin, ent->navGoal );
		if ( remaining <= 12 ) {
			if ( ent->navFollower ) Behavior_StopNav( ent );
			if ( bs->state == BSTATE_FLEE ) {
				wired_end_retreat( ent, "escaped" );
				return;
			}
			if ( wired_in_cover( ent, threat ) ) {
				if ( !r->holdUntil ) r->holdUntil = level.time + 1000;
				if ( level.time >= r->holdUntil ) {
					int base = wired_retreat_health( ent );
					int cap = base * BEHAVIOR_COVER_CAP / 100;
					if ( ent->health < cap )
						ent->health = MIN( cap, ent->health + MAX( 1, base * BEHAVIOR_COVER_REGEN / 100 ) );
					if ( ent->health > base * BEHAVIOR_LOWHEALTH / 100 ) {
						wired_learn( ent, WI_COURAGE, 1 );
						wired_end_retreat( ent, "recovered behind cover" );
					}
				}
				return;
			}
		} else if ( ent->navFollower ) {
			if ( remaining < r->remaining - 2 ) {
				r->lastProgress = level.time;
				r->remaining = remaining;
			}
			if ( level.time - r->lastProgress < 900 ) {
				if ( level.time < r->nextCheck ) return;
				r->nextCheck = level.time + 300;
				// Recheck just the committed destination, including dynamic
				// doors and the latest confirmed threat. Do not reroll it.
				wired_tactic_t mode = bs->state == BSTATE_FLEE ? WI_ESCAPE : WI_HIDE;
				if ( wired_rank_points( ent, threat, mode, &ent->navGoal, 1, &ranked ) ) return;
				wired_squad_slot( ent )->ownerSquad = 0;
				// Reserve the full query budget for the next tick.
				Behavior_StopNav( ent );
				return;
			}
		}
	}
	Behavior_StopNav( ent );
	wired_tactic_t tactic = request == BSTATE_FLEE ? WI_ESCAPE : WI_RETREAT;
	if ( r->plans >= 3 || (!goal && !wired_rank_points( ent, threat, tactic, NULL, 0, &ranked )) ) {
		wired_end_retreat( ent, "no safe route" );
		return;
	}
	if ( !goal ) goal = &ranked.points[0];
	if ( !goal->escape && !wired_claim_post( ent, goal->origin ) ) {
		wired_end_retreat( ent, "cover reserved" );
		return;
	}
	if ( !Behavior_DriveToGoal( ent, goal->origin ) ) {
		wired_end_retreat( ent, "movement unavailable" );
		return;
	}
	Behavior_Transition( ent, bs, goal->escape ? BSTATE_FLEE : BSTATE_TAKECOVER,
	                     r->plans ? "retreat replanned" : "retreat" );
	r->plans++;
	r->holdUntil = 0;
	r->remaining = Distance( ent->r.currentOrigin, goal->origin );
	r->lastProgress = level.time;
	r->nextCheck = level.time + 300;
	Com_Log( SEV_DEBUG, LOG_CH(ch_tactics), "retreat actor=%d plan=%d state=%s goal=%.1f,%.1f,%.1f\n",
	         ent->s.number, r->plans, Behavior_StateName( bs->state ), goal->origin[0], goal->origin[1], goal->origin[2] );
}
#endif
