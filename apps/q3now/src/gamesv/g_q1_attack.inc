// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Q1 attack chains. Resolve the Lua snapshot once when binding the actor.
// The saved action binds the target and tracks frame progress across refire.
// Stable save IDs. The low cursor bits point at the next authored frame.
enum { Q1_NO_ATTACK = 0, Q1_SHOTGUN = 1, Q1_BITE = 2, Q1_LEAP = 3, Q1_ATTACK_COUNT };
#define Q1_REFIRE_PASS 0x8000
#define Q1_LEAP_LAUNCHED 0x4000
#define Q1_LEAP_SPENT 0x2000
#define Q1_FRAME_MASK 0x1fff
#define Q1_TARGET_BASE 2
#if MAX_CLIENTS + Q1_TARGET_BASE > 256 || Q1_CHAIN_MAX > Q1_FRAME_MASK
#error Q1 action cursor overflow
#endif
enum { Q1_EVENT_NONE, Q1_FIRE, Q1_CHECK_REFIRE, Q1_BITE_HIT, Q1_LAUNCH };

typedef struct {
	int first, count;
	byte event[Q1_CHAIN_MAX];
	byte face[Q1_CHAIN_MAX];
	float charge[Q1_CHAIN_MAX];
	int damage, pellets, rolls;
	float spread, range, minRange, forward, up, bonus, impactSpeed;
} q1AttackDef_t;

typedef struct {
	q1AttackDef_t attacks[Q1_ATTACK_COUNT - 1];
	int sound;
	qboolean authored;
} q1Combat_t;

static q1Combat_t q1Combat[MAX_MONSTERS];

static q1Combat_t *Q1_Combat( gentity_t *ent ) {
	return &q1Combat[ent->behaviorState - behaviorPool];
}

static float Q1_AttackNumber( const char *name, int index, const char *key ) {
	char value[32];
	return Q1_WalkField( name, va( "attacks.%d.%s", index, key ), value ) ? atof( value ) : 0;
}

static void Q1_LoadAttacks( gentity_t *ent, const char *name ) {
	q1Combat_t *combat = Q1_Combat( ent );
	char value[32], chain[MAX_QPATH], key[2*MAX_QPATH + 32];
	memset( combat, 0, sizeof(*combat) );
	if ( !Q1_WalkField( name, "attacks.count", value ) ) return;
	int count = atoi( value );
	for ( int i = 1; i <= count; ++i ) {
		if ( !Q1_WalkField( name, va( "attacks.%d.kind", i ), value ) ) continue;
		int kind = !strcmp( value, "shotgun" ) ? Q1_SHOTGUN :
		           !strcmp( value, "bite" ) ? Q1_BITE :
		           !strcmp( value, "leap" ) ? Q1_LEAP : Q1_NO_ATTACK;
		if ( !kind ) continue;
		Com_sprintf( key, sizeof(key), "char:%s:attacks.%d.chain", name, i );
		if ( !trap_GetValue( chain, sizeof(chain), key ) ) continue;
		if ( !Q1_WalkField( name, va( "chains.%s.count", chain ), value ) ) continue;
		int frames = atoi( value );
		if ( frames < 1 || frames > Q1_CHAIN_MAX ) continue;
		if ( !Q1_WalkField( name, va( "chains.%s.first", chain ), value ) ) continue;
		q1AttackDef_t *a = &combat->attacks[kind - 1];
		a->first = atoi( value );
		a->damage = Q1_AttackNumber( name, i, "damage" );
		a->pellets = Q1_AttackNumber( name, i, "pellets" );
		a->spread = Q1_AttackNumber( name, i, "spread" );
		a->rolls = Q1_AttackNumber( name, i, "rolls" );
		a->range = Q1_AttackNumber( name, i, "range" );
		a->minRange = Q1_AttackNumber( name, i, "min_range" );
		a->forward = Q1_AttackNumber( name, i, "forward" );
		a->up = Q1_AttackNumber( name, i, "up" );
		a->bonus = Q1_AttackNumber( name, i, "bonus" );
		a->impactSpeed = Q1_AttackNumber( name, i, "impact_speed" );
		if ( !a->damage || a->pellets > 64 || a->rolls > 32 ) continue;
		for ( int j = 0; j < frames; ++j ) {
			if ( Q1_WalkField( name, va( "chains.%s.%d.ai", chain, j+1 ), value ) ) {
				qboolean charge = !strcmp( value, "charge" );
				a->face[j] = charge || !strcmp( value, "face" );
				if ( charge && Q1_WalkField( name, va( "chains.%s.%d.distance", chain, j+1 ), value ) )
					a->charge[j] = atof( value );
			}
			if ( !Q1_WalkField( name, va( "chains.%s.%d.event", chain, j+1 ), value ) ) continue;
			if ( !strcmp( value, "fire" ) ) a->event[j] = Q1_FIRE;
			else if ( !strcmp( value, "check_refire" ) ) a->event[j] = Q1_CHECK_REFIRE;
			else if ( !strcmp( value, "bite" ) ) a->event[j] = Q1_BITE_HIT;
			else if ( !strcmp( value, "launch" ) ) a->event[j] = Q1_LAUNCH;
		}
		a->count = frames;
		combat->authored = qtrue;
	}
	char sound[MAX_QPATH];
	Com_sprintf( key, sizeof(key), "char:%s:sounds.attack", name );
	if ( combat->authored && trap_GetValue( sound, sizeof(sound), key ) && sound[0] )
		combat->sound = G_SoundIndex( sound );
}

// Ironwail 0.6 sv_gameplayfix_random: never return exactly zero.
static float Q1_Roll( void ) {
	return ( ( wired_rng_int( G_RNG_WORLD ) & 32767 ) + 1 ) / 32768.0f;
}

// One eye trace for the attack decision. Refire uses the same clear
// lane so a squadmate moving in front of the weapon cancels the repeat.
static qboolean Q1_ClearShot( gentity_t *ent, gentity_t *enemy ) {
	if ( (enemy->flags & FL_CLOAK) || enemy->client->ps.powerups[PW_INVIS] > level.time ) return qfalse;
	vec3_t eye, target;
	VectorCopy( ent->r.currentOrigin, eye );
	VectorCopy( enemy->r.currentOrigin, target );
	eye[2] += 25;
	target[2] += enemy->client->ps.viewheight;
	return Q1_LineOfSight( ent, eye, target, enemy );
}

// quakec_mg3/fight.qc:76-147,254-304 and monsters/dog.qc:281-343.
// Native attacks remain available for characters awaiting authored chains.
enum { Q1_NATIVE_MELEE = -1, Q1_NATIVE_MISSILE = -2 };

// Probing an alternative must not consume a combat roll or a cooldown.
static int Q1_AttackOption( gentity_t *ent, gentity_t *enemy, float *chance ) {
	*chance = 1;
	behaviorState_t *bs = ent->behaviorState;
	const q1Combat_t *combat = Q1_Combat( ent );
	// The attack tick precedes perception. An unconfirmed cue cannot
	// bypass the acquisition cone or start an attack on its own.
	if ( bs->observation.stamp && wired_observation_source( &bs->observation ) != WI_OBS_SIGHT )
		return Q1_NO_ATTACK;
	if ( level.time < bs->bbInt[BB_Q1_ATTACK_READY] ) return Q1_NO_ATTACK;
	vec3_t offset;
	VectorSubtract( enemy->r.currentOrigin, ent->r.currentOrigin, offset );
	offset[2] += enemy->client->ps.viewheight - 25;
	float d = VectorLength( offset );
	float scale = ( ent->spawnflags & Q1_SPAWNFLAG_NEARSIGHTED ) ? 0.8f : 1;
	if ( d >= 1000 * scale || !Q1_ClearShot( ent, enemy ) ) return Q1_NO_ATTACK;
	qboolean melee = d < 120 * scale;
	qboolean nearTarget = d < 500 * scale;
	if ( !combat->authored ) {
		if ( ent->attackMode == ATTACK_MELEE ) return melee ? Q1_NATIVE_MELEE : Q1_NO_ATTACK;
		*chance = melee ? 0.9f : nearTarget ? 0.4f : 0.1f;
		return Q1_NATIVE_MISSILE;
	}
	if ( melee && combat->attacks[Q1_BITE - 1].count ) return Q1_BITE;
	const q1AttackDef_t *leap = &combat->attacks[Q1_LEAP - 1];
	if ( leap->count && ent->s.groundEntityNum != ENTITYNUM_NONE ) {
		float bottom = enemy->r.currentOrigin[2] + enemy->r.mins[2];
		float height = enemy->r.maxs[2] - enemy->r.mins[2];
		offset[2] = 0;
		float horizontal = VectorLength( offset );
		if ( ent->r.currentOrigin[2] + ent->r.mins[2] <= bottom + height * 0.75f &&
		     ent->r.currentOrigin[2] + ent->r.maxs[2] >= bottom + height * 0.25f &&
		     horizontal >= leap->minRange && horizontal <= leap->range ) return Q1_LEAP;
	}
	if ( combat->attacks[Q1_SHOTGUN - 1].count ) {
		*chance = melee ? 0.9f : nearTarget ? 0.4f : 0.05f;
		return Q1_SHOTGUN;
	}
	return Q1_NO_ATTACK;
}

static int Q1_CommitAttack( behaviorState_t *bs, int kind, float chance ) {
	if ( kind == Q1_SHOTGUN || kind == Q1_NATIVE_MISSILE ) {
		if ( bs->reaction.mode != WI_RAGE && chance < 1 && Q1_Roll() >= chance ) return Q1_NO_ATTACK;
		int delay = kind == Q1_SHOTGUN ? 1000 + (int)(1000 * Q1_Roll()) : (int)(2000 * Q1_Roll());
		bs->bbInt[BB_Q1_ATTACK_READY] = level.time + delay;
	}
	return kind;
}

static int Q1_CheckAttack( gentity_t *ent, gentity_t *enemy ) {
	float chance;
	int kind = Q1_AttackOption( ent, enemy, &chance );
	return Q1_CommitAttack( ent->behaviorState, kind, chance );
}

// monsters/soldier.qc:199-216, weapons.qc:267-288. Aim behind moving
// players and trace each pellet against the world at the actual fire frame.
static void Q1_FireShotgun( gentity_t *ent, gentity_t *enemy, const q1AttackDef_t *a ) {
	vec3_t dir, right, up, src;
	const wired_observation_t *fact = &ent->behaviorState->observation;
	if ( !wired_confidence( fact, ent->behaviorState->enemy, level.time ) ) return;
	VectorCopy( fact->origin, dir );
	if ( fact->observedAt == level.time )
		VectorMA( dir, -0.2f, enemy->client->ps.velocity, dir );
	VectorSubtract( dir, ent->r.currentOrigin, dir );
	if ( !VectorNormalize( dir ) ) return;
	AngleVectors( ent->r.currentAngles, NULL, right, up );
	VectorMA( ent->r.currentOrigin, 10, dir, src );
	src[2] = ent->r.currentOrigin[2] + ent->r.mins[2] + 0.7f * (ent->r.maxs[2] - ent->r.mins[2]);
	for ( int i = 0; i < a->pellets; ++i ) {
		vec3_t shot, end;
		trace_t tr;
		float x = (2 * Q1_Roll() - 1) * a->spread;
		float y = (2 * Q1_Roll() - 1) * a->spread;
		VectorMA( dir, x, right, shot );
		VectorMA( shot, y, up, shot );
		VectorMA( src, 2048, shot, end );
		trap_Trace( &tr, src, NULL, NULL, end, ent->s.number, MASK_SHOT );
		if ( tr.fraction == 1 ) continue;
		gentity_t *hit = &g_entities[tr.entityNum];
		if ( hit->takedamage && !G_SameSquad( ent, hit ) )
			G_Damage( hit, ent, ent, shot, tr.endpos, a->damage, 0, MOD_SHOTGUN );
	}
	G_ResolveShotgunDeferredDeaths( ent );
}

// monsters/dog.qc:62-119,162-191.
static void Q1_Launch( gentity_t *ent, const q1AttackDef_t *a ) {
	trajectory_t *pos = &ent->s.pos;
	VectorCopy( ent->r.currentOrigin, pos->trBase );
	pos->trBase[2]++;
	if ( !Q1_ClearSweep( ent, ent->r.currentOrigin, pos->trBase ) ) {
		VectorCopy( ent->r.currentOrigin, pos->trBase );
		return;
	}
	AngleVectors( ent->r.currentAngles, pos->trDelta, NULL, NULL );
	VectorScale( pos->trDelta, a->forward, pos->trDelta );
	pos->trDelta[2] = a->up;
	pos->trTime = level.time;
	pos->trType = TR_GRAVITY;
	ent->s.groundEntityNum = ENTITYNUM_NONE;
	ent->behaviorState->action.cursor |= Q1_LEAP_LAUNCHED;
}

static const wired_action_ops_t q1AttackOps;

static void Q1_FlyLeap( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
	const q1AttackDef_t *a = &Q1_Combat( ent )->attacks[Q1_LEAP - 1];
	vec3_t next, velocity;
	trace_t tr;
	BG_EvaluateTrajectory( &ent->s.pos, level.time, next );
	trap_Trace( &tr, ent->r.currentOrigin, ent->r.mins, ent->r.maxs, next, ent->s.number, MASK_PLAYERSOLID );
	if ( !tr.startsolid ) VectorCopy( tr.endpos, ent->r.currentOrigin );
	trap_LinkEntity( ent );
	if ( tr.fraction == 1 ) return;
	BG_EvaluateTrajectoryDelta( &ent->s.pos, level.time, velocity );
	gentity_t *hit = &g_entities[tr.entityNum];
	if ( bs->action.kind == Q1_LEAP && !(bs->action.cursor & Q1_LEAP_SPENT) &&
	     hit->takedamage && !G_SameSquad( ent, hit ) &&
	     level.time > bs->bbInt[BB_Q1_ATTACK_READY] && VectorLength( velocity ) > a->impactSpeed ) {
		bs->action.cursor |= Q1_LEAP_SPENT;
		bs->bbInt[BB_Q1_ATTACK_READY] = level.time + 500;
		G_Damage( hit, ent, ent, velocity, tr.endpos, a->damage + (int)(a->bonus * Q1_Roll()), 0, MOD_GAUNTLET );
	}
	// Drop vertically after hitting a wall or actor. Only a supporting floor
	// ends the leap, so losing the target cannot suspend the dog in midair.
	VectorCopy( ent->r.currentOrigin, ent->s.pos.trBase );
	ent->s.pos.trTime = level.time;
	VectorClear( ent->s.pos.trDelta );
	if ( tr.plane.normal[2] >= 0.7f || tr.startsolid ) {
		ent->s.pos.trType = TR_STATIONARY;
		ent->s.groundEntityNum = tr.entityNum;
		// dog.qc:100-120. A lip can stop the hull without supporting
		// its feet. Only the still-owned leap may wind up another jump.
		if ( bs->action.kind == Q1_LEAP ) {
			bs->nextThink = level.time + Q1_AI_TICK_MS;
			if ( !tr.startsolid && !Q1_Supported( ent, ent->r.currentOrigin, NULL ) ) {
				bs->action.cursor = 0;
				ent->s.origin2[WIRED_LEAP_AT] = 0;
				return;
			}
		}
		wired_action_finish( &bs->action, &q1AttackOps, ent, ACTION_SUCCEEDED );
	}
}

static void Q1_RestoreAttack( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_action_t *action = &bs->action;
	if ( !action->kind ) return;
	int version = action->kind & ~WIRED_ACTION_ID_MASK;
	action->kind &= WIRED_ACTION_ID_MASK;
	if ( version == WIRED_ACTION_VERSION && action->kind == WIRED_ACTION_MOVE ) return;
	if ( !version ) {
		// Before target binding, byte two held the Nightmare refire latch.
		if ( action->target < Q1_TARGET_BASE ) {
			if ( action->target == 1 ) action->cursor |= Q1_REFIRE_PASS;
			action->target = bs->enemy + Q1_TARGET_BASE;
		}
		// Old leaps drop vertically after their first collision.
		if ( action->kind == Q1_LEAP && ent->s.pos.trType == TR_GRAVITY ) {
			action->cursor |= Q1_LEAP_LAUNCHED;
			if ( !ent->s.pos.trDelta[0] && !ent->s.pos.trDelta[1] )
				action->cursor |= Q1_LEAP_SPENT;
		}
	}
	// Discard unknown or mismatched actions without replaying their effects.
	// An airborne actor still has its saved trajectory to finish falling.
	const qboolean airborne = ent->s.pos.trType == TR_GRAVITY;
	const qboolean launched = (action->cursor & Q1_LEAP_LAUNCHED) != 0;
	if ( (version && version != WIRED_ACTION_VERSION) || !action->kind ||
	     action->kind >= Q1_ATTACK_COUNT || !monsterCharacters[ent->s.number] ||
	     (action->cursor & Q1_FRAME_MASK) > Q1_Combat( ent )->attacks[action->kind - 1].count ||
	     launched != airborne || (launched && action->kind != Q1_LEAP) ||
	     (!launched && (action->cursor & Q1_LEAP_SPENT)) ) {
		*action = (wired_action_t){0};
		ent->s.time2 = ent->s.constantLight = 0;
	}
}

static qboolean Q1_SupportsAttack( void *actor, byte kind ) {
	gentity_t *ent = actor;
	return kind > Q1_NO_ATTACK && kind < Q1_ATTACK_COUNT &&
	       Q1_Combat( ent )->attacks[kind - 1].count > 0;
}

static void Q1_BeginAttack( void *actor ) {
	gentity_t *ent = actor;
	Behavior_StopNav( ent );
	Behavior_Transition( ent, ent->behaviorState, BSTATE_BATTLE, "attack" );
	ent->s.origin2[WIRED_SHOT_AT] = 0;
	ent->s.legsAnim = ((ent->s.legsAnim & ANIM_TOGGLEBIT) ^ ANIM_TOGGLEBIT) | MANIM_ATTACK;
	ent->s.time2 = 0;
}

static void Q1_EndAttack( void *actor, wired_action_result_t result ) {
	gentity_t *ent = actor;
	ent->s.constantLight = 0;
	ent->s.time2 = 0;
	if ( result != ACTION_CANCELLED ) return;
	// Do not let scripted combat inherit the autonomous BATTLE and
	// immediately fire the generic fallback before the first script verb.
	if ( ent->behaviorState->scripted && ent->behaviorState->state == BSTATE_BATTLE )
		Behavior_Transition( ent, ent->behaviorState, BSTATE_IDLE, "script takeover" );
	if ( ent->s.pos.trType == TR_LINEAR_STOP )
		G_SetOrigin( ent, ent->r.currentOrigin );
}

static wired_action_result_t Q1_AdvanceAttack( void *actor ) {
	gentity_t *ent = actor;
	gentity_t *enemy = Behavior_EnemyEnt( ent->behaviorState );
	if ( !enemy ) return ACTION_CANCELLED;
	behaviorState_t *bs = ent->behaviorState;
	wired_action_t *action = &bs->action;
	const q1Combat_t *combat = Q1_Combat( ent );
	const q1AttackDef_t *a = &combat->attacks[action->kind - 1];
	int frame = action->cursor & Q1_FRAME_MASK;
	if ( frame >= a->count )
		return ent->s.pos.trType == TR_GRAVITY ? ACTION_RUNNING : ACTION_SUCCEEDED;
	// Consume before dispatch. Damage may synchronously run death scripts.
	action->cursor++;
	ent->s.time2 = (ent->s.time2 ? ent->s.frame : a->first) + 1;
	ent->s.frame = a->first + frame;
	ent->s.time = level.time;
	ent->s.constantLight = 0;
	if ( Behavior_CanSeeEnemy( ent, enemy ) ) {
		wired_record_sight( ent, enemy );
		if ( a->face[frame] ) Behavior_FaceEnemy( ent, enemy );
	}
	if ( a->charge[frame] > 0 ) {
		vec3_t dir;
		AngleVectors( ent->r.currentAngles, dir, NULL, NULL );
		ent->s.pos.trTime = level.time;
		ent->s.pos.trDuration = Q1_AI_TICK_MS;
		ent->navLegEnd = level.time + Q1_AI_TICK_MS;
		if ( Q1_WalkStep( ent, dir, a->charge[frame] ) ) trap_LinkEntity( ent );
	}
	switch ( a->event[frame] ) {
	case Q1_FIRE:
		if ( (ent->squad || bs->reaction.mode == WI_RAGE) && !Q1_ClearShot( ent, enemy ) ) return ACTION_CANCELLED;
		bs->bbInt[BB_LAST_ATTACK] = level.time;
		if ( combat->sound ) G_Sound( ent, CHAN_WEAPON, combat->sound );
		ent->s.origin2[WIRED_SHOT_AT] = level.time;
		ent->s.constantLight = 255 | (180 << 8) | (80 << 16) | (32 << 24);
		Q1_FireShotgun( ent, enemy, a );
		break;
	case Q1_CHECK_REFIRE:
		// subs.qc:435-454. Q1 Nightmare (3) maps to g_skill 5.
		if ( bs->difficultySkill == 5 && !(action->cursor & Q1_REFIRE_PASS) && Q1_ClearShot( ent, enemy ) ) {
			action->cursor = Q1_REFIRE_PASS;
		}
		break;
	case Q1_BITE_HIT:
		bs->bbInt[BB_LAST_ATTACK] = level.time;
		if ( combat->sound ) G_Sound( ent, CHAN_VOICE, combat->sound );
		if ( Distance( ent->r.currentOrigin, enemy->r.currentOrigin ) <= a->range &&
		     CanDamage( enemy, ent->r.currentOrigin ) ) {
			float damage = 0;
			for ( int i = 0; i < a->rolls; ++i ) damage += a->damage * Q1_Roll();
			G_Damage( enemy, ent, ent, NULL, NULL, MAX(1, (int)damage), 0, MOD_GAUNTLET );
		}
		break;
	case Q1_LAUNCH:
		if ( action->cursor & Q1_LEAP_LAUNCHED ) break;
		bs->bbInt[BB_LAST_ATTACK] = level.time;
		Q1_Launch( ent, a );
		if ( ent->s.pos.trType != TR_GRAVITY ) return ACTION_CANCELLED;
		break;
	}
	return ACTION_RUNNING;
}

static const wired_action_ops_t q1AttackOps = { Q1_SupportsAttack, Q1_BeginAttack, Q1_AdvanceAttack, Q1_EndAttack };

// Validate ownership every server frame, before the dispatcher or the 10 Hz
// action tick. A different, still hostile player must get a fresh windup.
static void Q1_ValidateAttack( gentity_t *ent, qboolean walker ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_action_t *action = &bs->action;
	if ( !action->kind ) return;
	if ( !walker || ent->health <= 0 || action->kind >= Q1_ATTACK_COUNT ||
	     !Q1_Combat( ent )->authored || !Behavior_Q1Player( ent, Behavior_EnemyEnt( bs ) ) ||
	     action->target != bs->enemy + Q1_TARGET_BASE )
		wired_action_finish( action, &q1AttackOps, ent, ACTION_CANCELLED );
}

// Never replay skipped events in a burst after a server stall.
static qboolean Q1_AttackFrame( gentity_t *ent, gentity_t *enemy, int kind ) {
	wired_action_t *action = &ent->behaviorState->action;
	if ( !Q1_Combat( ent )->authored || !enemy ) return qfalse;
	qboolean moving = action->kind == WIRED_ACTION_MOVE;
	if ( action->kind && !moving ) kind = action->kind;
	if ( kind <= 0 ) return qfalse;
	if ( moving ) Behavior_StopNav( ent );
	return wired_action_run( action, &q1AttackOps, ent, kind,
	                         ent->behaviorState->enemy + Q1_TARGET_BASE ) == ACTION_RUNNING;
}
