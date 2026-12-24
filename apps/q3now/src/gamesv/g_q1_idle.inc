// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// quakec_mg3 @634eefa monsters.qc:212-228, ai.qc:98-165,706-747.
// Resolve after all map entities exist. Never consume ent->target: it can
// also name a door or a counter to fire on death.
static int Q1_PatrolCorner( const char *name ) {
	if ( !name || !*name ) return -1;
	gentity_t *corner = NULL;
	while ( (corner = G_Find( corner, FOFS(targetname), name )) != NULL )
		if ( G_ClassnameIs( corner, "path_corner" ) ) return corner->s.number;
	return -1;
}

static void Q1_Patrol( gentity_t *ent, behaviorState_t *bs ) {
	if ( !bs->patrolCorner )
		bs->patrolCorner = Q1_PatrolCorner( ent->target );
	if ( bs->patrolCorner > 0 && bs->patrolCorner < level.num_entities &&
	     !(ent->flags & FL_Q1_FIXED) && (ent->navMovement == NAVMOVE_GROUND || Q1_FliesOrSwims( ent )) ) {
		gentity_t *corner = &g_entities[bs->patrolCorner];
		if ( !corner->inuse || !G_ClassnameIs( corner, "path_corner" ) ) {
			bs->patrolCorner = -1;
		} else if ( level.time >= bs->patrolResume ) {
			// Corners are unlinked. Test the source's +/-8 touch box against
			// the walker hull. Advance at most once per tick, even on cycles.
			vec3_t delta;
			VectorSubtract( corner->s.origin, ent->r.currentOrigin, delta );
			int axis = 0;
			while ( axis < 3 && delta[axis] >= ent->r.mins[axis] - 8 &&
			        delta[axis] <= ent->r.maxs[axis] + 8 ) ++axis;
			if ( axis == 3 ) {
				if ( Q1_Walker( ent )->walk.dragFrame ) Q1_Voice( ent, "drag" );
				Behavior_StopNav( ent );
				bs->patrolCorner = Q1_PatrolCorner( corner->target );
				if ( corner->wait > 0 )
					bs->patrolResume = level.time + (int)(1000 * Com_Clamp( 0, 86400, corner->wait ));
			}
			if ( bs->patrolCorner > 0 && level.time >= bs->patrolResume ) {
				corner = &g_entities[bs->patrolCorner];
				if ( bs->state != BSTATE_RELAXED && ent->navFollower ) Behavior_StopNav( ent );
				if ( ent->navFollower || Behavior_DriveToGoal( ent, corner->s.origin ) ) {
					Behavior_Transition( ent, bs, BSTATE_RELAXED, "patrol" );
					return;
				}
			}
		}
	}
	if ( ent->navFollower ) Behavior_StopNav( ent );
	Behavior_Transition( ent, bs, BSTATE_IDLE, "waiting" );
}

static void Q1_StandFrame( gentity_t *ent ) {
	const q1Walk_t *w = Q1_Walker( ent );
	if ( !w->standCount ) return;
	int elapsed = ent->s.time2 ? level.time - ent->s.time : 0;
	if ( ent->s.time2 && elapsed < Q1_AI_TICK_MS ) return;
	int index = ent->s.time2 ? (ent->s.frame - w->standFirst + elapsed / Q1_AI_TICK_MS) % w->standCount : 0;
	if ( index < 0 ) index = 0;
	ent->s.time2 = w->standFirst + (index ? index : w->standCount);
	ent->s.frame = w->standFirst + index;
	if ( w->standIdleFrame == index + 1 && Q1_Roll() < 0.2f ) Q1_Voice( ent, "idle" );
	ent->s.time = level.time - elapsed % Q1_AI_TICK_MS;
}

// Keep just the current variant in the server's fixed WASM memory.
// Reload on a variant change or after character rebind, never per frame.
static const q1Gait_t *Q1_PainGait( q1Walk_t *w, int chain ) {
	if ( w->cachedPain != chain ) {
		w->pain.count = 0;
		Q1_LoadGait( &w->pain, w->character, q1PainNames[chain - 1] );
		w->cachedPain = chain;
	}
	return &w->pain;
}

qboolean Behavior_Q1Revives( gentity_t *ent ) {
	return (ent->flags & FL_Q1MONSTER) && ent->behaviorState && Q1_Walker( ent )->knockdownDamage;
}

// zombie.qc uses a follow-up window, not a pain cooldown. A medium
// hit during a flinch arms the next hit after the animation finishes.
static void Q1_RevivingPain( gentity_t *ent, int damage ) {
	const q1Walk_t *w = Q1_Walker( ent );
	behaviorState_t *bs = ent->behaviorState;
	ent->health = w->maxHealth;
	if ( damage < w->staggerDamage || bs->painChain == 5 || (ent->flags & FL_Q1_FIXED) ) return;
	if ( damage >= w->knockdownDamage ) {
		bs->painChain = 5;
	} else if ( bs->painChain ) {
		ent->pain_debounce_time = level.time + w->painReset;
		return;
	} else if ( ent->pain_debounce_time > level.time ) {
		bs->painChain = 5;
	} else {
		bs->painChain = 1 + MIN(3, (int)(Q1_Roll() * 4));
	}
	bs->painFrame = 0;
	Q1_Voice( ent, bs->painChain == 2 || bs->painChain == 3 ? "pain.2" : "pain" );
}

// soldier.qc:164-199, dog.qc: pain selection. Only queue here. Damage
// callbacks can run inside another action and must not unwind it recursively.
void Behavior_Q1Pain( gentity_t *ent, int damage ) {
	if ( ent->health > 0 && Behavior_Q1Revives( ent ) ) {
		Q1_RevivingPain( ent, damage );
		return;
	}
	behaviorState_t *bs = ent->behaviorState;
	if ( !bs || !(ent->flags & FL_Q1MONSTER) || (ent->flags & FL_Q1_FIXED) ||
	     (ent->navMovement != NAVMOVE_GROUND && !Q1_FliesOrSwims( ent )) || bs->scripted || bs->reaction.mode ||
	     ent->health <= 0 || ent->s.pos.trType == TR_GRAVITY ) return;
	// An urgent retreat must preempt even a stagger already in progress.
	if ( !Q1_FliesOrSwims( ent ) && (bs->commitment.criticalHit || bs->state == BSTATE_TAKECOVER || bs->state == BSTATE_FLEE) ) {
		return;
	}
	q1Walk_t *w = Q1_Walker( ent );
	if ( ent->pain_debounce_time > level.time ) {
		if ( !w->painOnAttempt && w->painDamage && !w->painReset ) Q1_Voice( ent, "pain" );
		return;
	}
	if ( !w->pain.count || (w->soldier && bs->difficultySkill == 5 && Q1_Roll()*100 > damage) ) return;
	if ( w->painOnAttempt ) ent->pain_debounce_time = level.time + w->painCooldown;
	if ( w->painDamage && (!w->painReset || level.time - ent->pain_debounce_time <= w->painReset) &&
	     Q1_Roll() * w->painDamage > damage ) {
		Q1_Voice( ent, "pain" );
		return;
	}
	float roll = Q1_Roll();
	int variant = w->soldier ? (roll < 0.2f ? 0 : roll < 0.6f ? 1 : 2) : (roll > 0.5f ? 0 : 1);
	if ( w->painChance >= 0 ) variant = roll * 100 < w->painChance ? 0 : 1;
	if ( w->painWeight[0] ) {
		int threshold = 0;
		for ( int i = 0; i < ARRAY_LEN(q1PainNames); i++ ) {
			threshold += w->painWeight[i];
			if ( roll * 100 < threshold || threshold == 100 ) { variant = i; break; }
		}
	}
	int cooldown = w->cooldown[variant] ? w->cooldown[variant] : w->painCooldown;
	if ( cooldown ) ent->pain_debounce_time = level.time + cooldown;
	if ( !Q1_PainGait( w, variant + 1 )->count ) {
		variant = 0;
		Q1_PainGait( w, 1 );
	}
	if ( w->soldier ) ent->pain_debounce_time = level.time + (variant ? 1100 : 600);
	// Enforcer shares one roll between the pain chain and the voice.
	char voices[32];
	qboolean second = w->soldier && variant;
	if ( w->painWeight[0] && Q1_WalkField( w->character, "sounds.pain.count", voices ) && atoi( voices ) == 2 )
		second = roll >= 0.5f;
	Q1_Voice( ent, second ? "pain.2" : "pain" );
	bs->painChain = variant + 1;
	bs->painFrame = 0;
}

// ai.qc:666-702. Reuse the walk sweep, but recoil never turns the actor.
static qboolean Q1_PainFrame( gentity_t *ent, behaviorState_t *bs ) {
	if ( !bs->painChain ) return qfalse;
	qboolean revives = Behavior_Q1Revives( ent );
	if ( bs->painChain < 1 || bs->painChain > ARRAY_LEN(q1PainNames) ||
	     (!revives && (bs->scripted || bs->reaction.mode || bs->state == BSTATE_TAKECOVER ||
	                   bs->state == BSTATE_FLEE || ent->s.pos.trType == TR_GRAVITY)) ) {
		if ( bs->painFrame && ent->s.pos.trType == TR_LINEAR_STOP && !ent->navFollower )
			G_SetOrigin( ent, ent->r.currentOrigin );
		bs->painChain = bs->painFrame = 0;
		return qfalse;
	}
	const q1Gait_t *pain = Q1_PainGait( Q1_Walker( ent ), bs->painChain );
	if ( bs->painFrame && level.time < ent->navLegEnd ) return qtrue;
	// Ordinary flinches drop missed displacement after a server stall.
	int late = bs->painFrame ? level.time - ent->navLegEnd : 0;
	// Never skip a solidity change, a stand-up test or the prone delay.
	if ( revives && late >= Q1_AI_TICK_MS ) late = 0;
	bs->painFrame += late / Q1_AI_TICK_MS;
	if ( bs->painFrame < 0 || bs->painFrame >= pain->count ) {
		bs->painChain = bs->painFrame = 0;
		bs->nextThink = level.time;
		return qfalse;
	}
	if ( !bs->painFrame ) {
		if ( bs->action.kind && bs->action.kind != WIRED_ACTION_MOVE )
			wired_action_finish( &bs->action, &q1AttackOps, ent, ACTION_CANCELLED );
		Behavior_StopNav( ent );
		ent->s.legsAnim = ((ent->s.legsAnim & ANIM_TOGGLEBIT) ^ ANIM_TOGGLEBIT) | MANIM_PAIN;
	}
	int i = bs->painFrame++;
	ent->s.frame = pain->first + i;
	ent->s.time2 = ent->s.frame + (i == 0);
	ent->s.time = ent->s.pos.trTime = level.time - late % Q1_AI_TICK_MS;
	ent->s.pos.trDuration = Q1_AI_TICK_MS;
	ent->navLegEnd = ent->s.time + Q1_AI_TICK_MS;
	if ( bs->painFrame == pain->fallFrame || bs->painFrame == pain->downFrame )
		Q1_Voice( ent, "fall" );
	if ( bs->painFrame == pain->downFrame ) {
		ent->r.contents = 0;
		trap_LinkEntity( ent );
	} else if ( bs->painFrame == pain->proneFrame ) {
		ent->navLegEnd += Q1_Walker( ent )->proneMs;
	} else if ( bs->painFrame == pain->riseFrame ) {
		trace_t tr;
		Q1_Voice( ent, "idle" );
		trap_Trace( &tr, ent->r.currentOrigin, ent->r.mins, ent->r.maxs,
		            ent->r.currentOrigin, ent->s.number, MASK_PLAYERSOLID );
		if ( tr.startsolid || tr.allsolid || !Q1_Supported( ent, ent->r.currentOrigin, NULL ) ) {
			// Return to the hold pose on the next tick and retry after its delay.
			bs->painFrame = pain->proneFrame - 1;
		} else {
			ent->r.contents = CONTENTS_BODY;
			trap_LinkEntity( ent );
		}
	}
	Q1_Recoil( ent, pain->distance[i] );
	return qtrue;
}
