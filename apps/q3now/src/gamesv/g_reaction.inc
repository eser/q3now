// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// A reaction borrows the existing movement/attack executor. Keep the
// script cursor parked on hold and never replay the marker verb.
static void wired_end_reaction( gentity_t *ent, qboolean newGoal ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_reaction_t old = bs->reaction;
	if ( bs->action.kind && bs->action.kind != WIRED_ACTION_MOVE )
		wired_action_finish( &bs->action, &q1AttackOps, ent, ACTION_CANCELLED );
	if ( newGoal ) ent->navFollower = qfalse;
	Behavior_StopNav( ent );
	bs->reaction = (wired_reaction_t){ .latched = 1 };
	qboolean resume = !newGoal && !old.replaced && old.resume && bs->scripted && ent->health > 0 &&
	                  wired_resume_marker( ent, old.goal );
	Com_Log( SEV_DEBUG, LOG_CH(ch_emotions), "actor=%d reaction=end order=%s\n", ent->s.number,
	         newGoal || old.replaced ? "replaced" : resume ? "resume" : old.resume ? "invalid" : "autonomous" );
	Behavior_Transition( ent, bs, BSTATE_IDLE, "reaction ended" );
	if ( newGoal ) {
		ent->navFollower = qtrue;
		G_SetOrigin( ent, ent->r.currentOrigin );
		Behavior_Transition( ent, bs, BSTATE_HUNT, "replacement order" );
	} else if ( resume ) {
		ent->navSpeed = old.speed;
		if ( Nav_StartFollower( ent, old.goal, 0 ) )
			Behavior_Transition( ent, bs, BSTATE_HUNT, "resume marker" );
	}
}

// Validate ownership and hostility every frame, including attack windup.
// Only enter at decision boundaries. High emotion after the hard deadline
// cannot restart a reaction until both impulses fall below the exit band.
static void wired_update_reaction( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_reaction_t *r = &bs->reaction;
	qboolean critical = bs->commitment.criticalHit && ent->s.pos.trType != TR_GRAVITY &&
	                    4LL * ent->health <= Q1_Walker( ent )->maxHealth;
	bs->commitment.criticalHit = 0;
	if ( critical && bs->painChain ) {
		if ( bs->painFrame && ent->s.pos.trType == TR_LINEAR_STOP )
			G_SetOrigin( ent, ent->r.currentOrigin );
		bs->painChain = bs->painFrame = 0;
	}
	if ( !critical && !r->mode && !r->latched && (level.time < bs->nextThink ||
	     (!bs->emotions.fear && !bs->emotions.anger)) ) return;
	int discipline = wired_trait( bs, WI_DISCIPLINE );
	int stability = wired_trait( bs, WI_STABILITY );
	int fear = bs->emotions.fear + bs->emotions.stress / 5 - bs->emotions.morale / 5;
	int anger = bs->emotions.anger + bs->emotions.stress / 5;
	int panic = 40 + wired_trait( bs, WI_COURAGE ) / 3 + discipline / 4;
	int rage = 40 + (100 - wired_trait( bs, WI_AGGRESSION )) / 3 + discipline / 4;
	int band = 12 + stability / 10;
	if ( r->latched && !critical ) {
		if ( fear < panic - band && anger < rage - band ) r->latched = 0;
		return;
	}
	gentity_t *enemy = Behavior_EnemyEnt( bs );
	qboolean threat = Behavior_Q1Player( ent, enemy ) &&
	                  wired_confidence( &bs->observation, bs->enemy, level.time );
	if ( r->mode ) {
		qboolean replaced = ent->navFollower && !VectorCompare( ent->navGoal, r->route );
		qboolean calm = r->mode == WI_EVADE ? !ent->navFollower :
		                r->mode == WI_PANIC ? fear < panic - band : anger < rage - band;
		if ( !threat && bs->enemy == r->target ) {
			bs->enemy = ENTITYNUM_NONE;
			bs->observation = (wired_observation_t){0};
		}
		if ( replaced || r->replaced || bs->scripted != r->resume || !threat || ent->health <= 0 ||
		     bs->enemy != r->target || calm || level.time >= r->deadline )
			wired_end_reaction( ent, replaced );
		return;
	}
	if ( !threat || ent->s.pos.trType == TR_GRAVITY ) return;
	if ( critical && !bs->scripted ) {
		// Autonomous actors use the normal validated cover/escape candidates.
		// A launched leap remains under the physics controller until landing.
		if ( bs->action.kind && bs->action.kind != WIRED_ACTION_MOVE )
			wired_action_finish( &bs->action, &q1AttackOps, ent, ACTION_CANCELLED );
		bs->nextThink = level.time;
		return;
	}
	if ( !critical && fear < panic && anger < rage ) return;
	int mode = critical ? WI_EVADE : fear - panic >= anger - rage ? WI_PANIC : WI_RAGE;
	if ( bs->scripted ) {
		// Only a marker walk can lend control to a temporary response.
		int urgency = critical ? 100 - (int)(100LL * ent->health / Q1_Walker( ent )->maxHealth)
		                       : WI_BALANCED + MAX( fear - panic, anger - rage ) + 1;
		if ( !wired_marker_order( ent ) || (!critical && discipline >= 75) ||
		     !wired_can_divert( bs->commitment.determination, urgency ) ) return;
	}
	if ( mode == WI_RAGE ) {
		// A sound can frighten an actor, but cannot authorize a shot.
		if ( !Behavior_Q1Visible( ent, enemy ) || !Behavior_CanSeeEnemy( ent, enemy ) ) return;
		wired_record_sight( ent, enemy );
	}
	bs->commitment.goal = WI_GOAL_COUNT;
	r->latched = 0;
	if ( critical ) bs->nextThink = level.time;
	r->mode = mode;
	r->target = bs->enemy;
	r->deadline = MIN( level.time, 0x7fffffff - 4000 ) + 4000 - 20 * stability;
	r->resume = bs->scripted;
	if ( r->resume ) {
		VectorCopy( ent->navGoal, r->goal );
		r->speed = ent->navSpeed;
		ent->navSpeed = 0;
	}
	if ( bs->action.kind && bs->action.kind != WIRED_ACTION_MOVE )
		wired_action_finish( &bs->action, &q1AttackOps, ent, ACTION_CANCELLED );
	Behavior_StopNav( ent );
#if FEAT_RECAST_NAVMESH
	if ( wired_ambushing( bs->state ) ) wired_drop_ambush( ent, BSTATE_IDLE, "reaction" );
	wired_retreat_for( ent )->deadline = wired_retreat_for( ent )->spentHealth = 0;
#endif
	const char *reason = critical ? "critical-health" : mode == WI_PANIC ? "panic" : "rage";
	Behavior_Transition( ent, bs, mode == WI_RAGE ? BSTATE_BATTLE : BSTATE_FLEE, reason );
	Com_Log( SEV_DEBUG, LOG_CH(ch_emotions), "actor=%d reaction=%s target=%d until=%d resume=%d\n",
	         ent->s.number, reason, r->target, r->deadline, r->resume );
}

static void wired_panic_move( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
#if FEAT_RECAST_NAVMESH
	if ( wired_ground_nav( ent ) )
		wired_run_retreat( ent, BSTATE_FLEE, NULL );
	else
#endif
	if ( !ent->navFollower ) wired_retreat_goal( ent, bs->observation.origin, BSTATE_FLEE );
	// No safe path or already escaped: wait without firing.
	Behavior_Transition( ent, bs, BSTATE_FLEE, bs->reaction.mode == WI_EVADE ? "critical-health" : "panic" );
}
