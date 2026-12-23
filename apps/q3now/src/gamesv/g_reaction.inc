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
	Behavior_Transition( ent, bs, BSTATE_IDLE, "reaction ended" );
	if ( newGoal ) {
		ent->navFollower = qtrue;
		G_SetOrigin( ent, ent->r.currentOrigin );
		Behavior_Transition( ent, bs, BSTATE_HUNT, "replacement order" );
	} else if ( old.resume && bs->scripted && !old.replaced && ent->health > 0 ) {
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
	if ( !r->mode && !r->latched && (level.time < bs->nextThink ||
	     (!bs->emotions.fear && !bs->emotions.anger)) ) return;
	int discipline = wired_trait( bs, WI_DISCIPLINE );
	int stability = wired_trait( bs, WI_STABILITY );
	int fear = bs->emotions.fear + bs->emotions.stress / 5 - bs->emotions.morale / 5;
	int anger = bs->emotions.anger + bs->emotions.stress / 5;
	int panic = 40 + wired_trait( bs, WI_COURAGE ) / 3 + discipline / 4;
	int rage = 40 + (100 - wired_trait( bs, WI_AGGRESSION )) / 3 + discipline / 4;
	int band = 12 + stability / 10;
	if ( r->latched ) {
		if ( fear < panic - band && anger < rage - band ) r->latched = 0;
		return;
	}
	gentity_t *enemy = Behavior_EnemyEnt( bs );
	qboolean threat = Behavior_Q1Player( ent, enemy ) &&
	                  wired_confidence( &bs->observation, bs->enemy, level.time );
	if ( r->mode ) {
		qboolean replaced = ent->navFollower && !VectorCompare( ent->navGoal, r->route );
		qboolean calm = r->mode == WI_PANIC ? fear < panic - band : anger < rage - band;
		if ( !threat && bs->enemy == r->target ) {
			bs->enemy = ENTITYNUM_NONE;
			bs->observation = (wired_observation_t){0};
		}
		if ( replaced || r->replaced || bs->scripted != r->resume || !threat || ent->health <= 0 ||
		     bs->enemy != r->target || calm || level.time >= r->deadline )
			wired_end_reaction( ent, replaced );
		return;
	}
	if ( !threat || ent->s.pos.trType == TR_GRAVITY || (fear < panic && anger < rage) ) return;
	// Never interrupt a set-piece verb other than movement.
	if ( bs->scripted && (!wired_marker_order( ent ) || discipline >= 75) ) return;
	int mode = fear - panic >= anger - rage ? WI_PANIC : WI_RAGE;
	if ( mode == WI_RAGE ) {
		// A sound can frighten an actor, but cannot authorize a shot.
		if ( !Behavior_Q1Visible( ent, enemy ) || !Behavior_CanSeeEnemy( ent, enemy ) ) return;
		wired_record_sight( ent, enemy );
	}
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
	Behavior_Transition( ent, bs, mode == WI_PANIC ? BSTATE_FLEE : BSTATE_BATTLE,
	                     mode == WI_PANIC ? "panic" : "rage" );
	Com_Log( SEV_DEBUG, LOG_CH(ch_emotions), "actor=%d reaction=%s target=%d until=%d resume=%d\n",
	         ent->s.number, mode == WI_PANIC ? "panic" : "rage", r->target, r->deadline, r->resume );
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
	Behavior_Transition( ent, bs, BSTATE_FLEE, "panic" );
}
