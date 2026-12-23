// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

LOG_DECLARE_CHANNEL( ch_goals, "game.behavior.goals" );

static void wired_investigate( gentity_t *ent, float dist ) {
	behaviorState_t *bs = ent->behaviorState;
	Behavior_Transition( ent, bs, BSTATE_QUERY, "investigate cue" );
	if ( dist <= BEHAVIOR_QUERY_ARRIVE ) {
		if ( ent->navFollower ) Behavior_StopNav( ent );
	} else if ( !ent->navFollower || !VectorCompare( ent->navGoal, bs->observation.origin ) ) {
		if ( ent->navFollower ) Behavior_StopNav( ent );
		Behavior_DriveToGoal( ent, bs->observation.origin );
	}
}

// Map observations and capabilities to the shared scorer. Keep all traces,
// navigation and gameplay side effects outside the scoring function.
static qboolean wired_monster_goal( gentity_t *ent, gentity_t *enemy, qboolean visible, qboolean canStart, float distance ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_brain_input_t in = {0};
	in.courage = wired_trait( bs, WI_COURAGE );
	in.aggression = wired_trait( bs, WI_AGGRESSION );
	in.discipline = wired_trait( bs, WI_DISCIPLINE );
	in.curiosity = wired_trait( bs, WI_CURIOSITY );
	int maximum = Q1_Walker( ent )->maxHealth;
	in.health = maximum > 0 ? (int)(100LL * MIN(ent->health, maximum) / maximum) : 100;
	in.morale = bs->emotions.morale;
	in.fear = bs->emotions.fear;
	in.stress = bs->emotions.stress;
	qboolean sight = wired_observation_source( &bs->observation ) == WI_OBS_SIGHT;
	// As the trail fades, a curious actor can slow to investigate
	// the last confirmed position instead of continuing the chase.
	in.available[WI_GOAL_SEARCH] = !sight ||
		(!visible && level.time - bs->observation.observedAt > WI_SIGHT_MEMORY_MS / 2);
	in.available[WI_GOAL_ENGAGE] = sight;
	int attack = Q1_NO_ATTACK;
	float chance = 1;
	if ( canStart && visible && sight && (Q1_Combat( ent )->authored ||
	     level.time - bs->bbInt[BB_LAST_ATTACK] >= Behavior_AttackInterval( bs )) ) {
		attack = Q1_AttackOption( ent, enemy, &chance );
		if ( attack == Q1_NATIVE_MELEE && distance > BEHAVIOR_MELEE_REACH ) attack = Q1_NO_ATTACK;
		in.available[WI_GOAL_ATTACK] = attack != Q1_NO_ATTACK;
	}
#if FEAT_RECAST_NAVMESH
	wired_retreat_t *r = wired_retreat_for( ent );
	// One bounded tactical query per decision. Reuse the winning point
	// directly instead of tracing the room again on commitment.
	wired_tactical_result_t ranked;
	const wired_tactical_point_t *cover = NULL, *escape = NULL;
	// Only wounded actors consider retreat. Low morale widens that window.
	// Avoid polling Recast for healthy combatants.
	if ( sight && in.health <= 50 && (in.health <= 40 || in.morale < 30) &&
	     (!r->spentHealth || ent->health < r->spentHealth) && wired_ground_nav( ent ) ) {
		wired_rank_points( ent, bs->observation.origin, WI_RETREAT, NULL, 0, &ranked );
		for ( int i = 0; i < ranked.accepted; ++i ) {
			const wired_tactical_point_t *point = &ranked.points[i];
			if ( point->escape && !escape ) escape = point;
			if ( !point->escape && !cover ) cover = point;
		}
		in.available[WI_GOAL_COVER] = cover != NULL;
		in.available[WI_GOAL_ESCAPE] = escape != NULL;
		if ( !ranked.accepted ) r->spentHealth = ent->health;
	} else if ( !visible && sight ) {
		in.available[WI_GOAL_AMBUSH] = wired_prepare_ambush( ent );
	}
#endif
	wired_decision_t decision = wired_choose_goal( &in );
	qboolean urgent = in.health <= 25 && (decision.selected == WI_GOAL_COVER || decision.selected == WI_GOAL_ESCAPE);
	const char *reason = wired_arbitrate( &decision, &bs->commitment, level.time, bs->enemy, visible, urgent );
	static const char *const names[] = {
		"survive.cover", "survive.escape", "combat.attack", "combat.ambush",
		"combat.engage", "investigate.search", "none"
	};
	const int *s = decision.scores;
	Com_Log( SEV_DEBUG, LOG_CH(ch_goals),
	         "actor=%d goal=%s health=%d morale=%d cover=%d escape=%d attack=%d ambush=%d engage=%d search=%d determination=%d reason=%s\n",
	         ent->s.number, names[decision.selected], in.health, in.morale, s[WI_GOAL_COVER],
	         s[WI_GOAL_ESCAPE], s[WI_GOAL_ATTACK], s[WI_GOAL_AMBUSH], s[WI_GOAL_ENGAGE], s[WI_GOAL_SEARCH],
	         bs->commitment.determination, reason );
	switch ( decision.selected ) {
#if FEAT_RECAST_NAVMESH
	case WI_GOAL_COVER:
	case WI_GOAL_ESCAPE:
		wired_run_retreat( ent, BSTATE_TAKECOVER, decision.selected == WI_GOAL_COVER ? cover : escape );
		return qtrue;
	case WI_GOAL_AMBUSH:
		if ( wired_begin_ambush( ent ) ) return qtrue;
		break;
#endif
	case WI_GOAL_ATTACK:
		attack = Q1_CommitAttack( bs, attack, chance );
		if ( attack > 0 && Q1_AttackFrame( ent, enemy, attack ) ) return qtrue;
		if ( attack < 0 ) {
			Behavior_StopNav( ent );
			Behavior_Transition( ent, bs, BSTATE_BATTLE, "attack" );
			Behavior_FaceEnemy( ent, enemy );
			if ( attack == Q1_NATIVE_MELEE ) Behavior_MeleeAttack( ent, bs, enemy );
			else Behavior_RangedAttack( ent, bs, enemy );
			return qtrue;
		}
		break;
	case WI_GOAL_SEARCH:
		wired_investigate( ent, distance );
		return qtrue;
	// Engage and declined attacks use the shared chase/hold steering.
	default: break;
	}
	return qfalse;
}
