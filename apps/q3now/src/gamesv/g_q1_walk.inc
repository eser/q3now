// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Autonomous Q1 walkers. Character binding rebuilds this derived gait
// data on load, so it stays outside the serialized behavior slot.
#define Q1_STEP_HEIGHT WIRED_MONSTER_STEP_HEIGHT
#define Q1_CHAIN_MAX 512 // characters/_archetypes/_base/schema.lua

typedef struct {
	int first, count, stride, startIndex, turnFrames, swimIdleFrame, idleFrame, dragFrame, runFrame;
	int fallFrame, downFrame, proneFrame, riseFrame, flyIdleFrame;
	float distance[Q1_CHAIN_MAX];
} q1Gait_t;

static const char *const q1PainNames[] = { "pain", "painb", "painc", "paind", "paine" };

typedef struct {
	int painWeight[ARRAY_LEN(q1PainNames)], cooldown[ARRAY_LEN(q1PainNames)];
	int standIdleFrame, fixedFirst, fixedCount;
	int staggerDamage, knockdownDamage, proneMs;
	q1Gait_t walk, run, pain;
	char character[MAX_QPATH];
	int standFirst, standCount, cachedPain;
	qboolean soldier;
	qboolean pathfind;
	float directRange;
	qboolean painOnAttempt;
	int maxHealth, painChance, painCooldown, gibBelow, painDamage, painReset, explosionPercent;
} q1Walk_t;

static q1Walk_t q1Walkers[MAX_MONSTERS];

static q1Walk_t *Q1_Walker( gentity_t *ent ) {
	return &q1Walkers[ent->behaviorState - behaviorPool];
}

static qboolean Q1_WalkField( const char *name, const char *field, char value[32] ) {
	char key[MAX_QPATH + 64];
	Com_sprintf( key, sizeof(key), "char:%s:%s", name, field );
	return trap_GetValue( value, 32, key ) && value[0];
}

static float Q1_Roll( void );

static void Q1_Voice( gentity_t *ent, const char *slot ) {
	if ( !ent->behaviorState || !(ent->flags & FL_Q1MONSTER) ) return;
	const char *name = Q1_Walker( ent )->character;
	char key[2 * MAX_QPATH], sound[MAX_QPATH];
	Com_sprintf( key, sizeof(key), "char:%s:sounds.%s", name, slot );
	if ( *name && trap_GetValue( sound, sizeof(sound), key ) && *sound )
		G_Sound( ent, CHAN_VOICE, G_SoundIndex( sound ) );
}

static void Q1_LoadGait( q1Gait_t *gait, const char *name, const char *chain ) {
	char field[64], value[32];
	Com_sprintf( field, sizeof(field), "chains.%s.count", chain );
	if ( !Q1_WalkField( name, field, value ) ) return;
	int count = atoi( value );
	if ( count <= 0 || count > Q1_CHAIN_MAX ) return;
	Com_sprintf( field, sizeof(field), "chains.%s.first", chain );
	if ( !Q1_WalkField( name, field, value ) ) return;
	gait->first = atoi( value );
	gait->fallFrame = gait->downFrame = gait->proneFrame = gait->riseFrame = 0;
	for ( int i = 0; i < count; ++i ) {
		Com_sprintf( field, sizeof(field), "chains.%s.%d.distance", chain, i + 1 );
		if ( !Q1_WalkField( name, field, value ) ) return;
		gait->distance[i] = atof( value );
		if ( !strncmp( chain, "pain", 4 ) ) {
			Com_sprintf( field, sizeof(field), "chains.%s.%d.event", chain, i + 1 );
			if ( Q1_WalkField( name, field, value ) ) {
				if ( !strcmp( value, "fall" ) ) gait->fallFrame = i + 1;
				if ( !strcmp( value, "down" ) ) gait->downFrame = i + 1;
				if ( !strcmp( value, "prone" ) ) gait->proneFrame = i + 1;
				if ( !strcmp( value, "rise" ) ) gait->riseFrame = i + 1;
			}
			if ( !gait->distance[i] ) continue;
			Com_sprintf( field, sizeof(field), "chains.%s.%d.ai", chain, i + 1 );
			if ( !Q1_WalkField( name, field, value ) ) return;
			if ( !strcmp( value, "pain" ) ) gait->distance[i] *= -1;
			else if ( strcmp( value, "painforward" ) ) gait->distance[i] = 0;
		}
	}
	gait->count = count;
	gait->stride = 1;
	Com_sprintf( field, sizeof(field), "chains.%s.turn_frames", chain );
	if ( Q1_WalkField( name, field, value ) ) gait->turnFrames = atoi( value );
	Com_sprintf( field, sizeof(field), "chains.%s.start_pose", chain );
	if ( Q1_WalkField( name, field, value ) && atoi( value ) > 0 && atoi( value ) <= count )
		gait->startIndex = atoi( value ) - 1;
	if ( !strcmp( chain, "walk" ) || !strcmp( chain, "run" ) ) {
		Com_sprintf( field, sizeof(field), "chains.%s.stride", chain );
		if ( Q1_WalkField( name, field, value ) && atoi( value ) > 0 && atoi( value ) <= count )
			gait->stride = atoi( value );
		for ( int i = 1; i <= count; i++ ) {
			Com_sprintf( field, sizeof(field), "chains.%s.%d.event", chain, i );
			if ( !Q1_WalkField( name, field, value ) ) continue;
			if ( !strcmp( value, "swim_idle" ) ) gait->swimIdleFrame = i;
			if ( !strcmp( value, "fly_idle" ) ) gait->flyIdleFrame = i;
			if ( !strcmp( value, "idle_run_chance" ) ) gait->runFrame = gait->idleFrame = i;
			if ( !strcmp( value, "idle_chance" ) ) gait->idleFrame = i;
			if ( !strcmp( value, "drag_chance" ) ) gait->dragFrame = i;
			if ( !strcmp( value, "run_chance" ) ) gait->runFrame = i;
		}
	}
}

static void Q1_LoadWalk( gentity_t *ent, const char *name ) {
	q1Walk_t *w = Q1_Walker( ent );
	char value[32];
	memset( w, 0, sizeof(*w) );
	if ( Q1_WalkField( name, "chains.stand.first", value ) ) {
		w->standFirst = atoi( value );
		if ( Q1_WalkField( name, "chains.stand.count", value ) ) w->standCount = atoi( value );
	}
	Q_strncpyz( w->character, name, sizeof(w->character) );
	Q1_LoadGait( &w->pain, name, "pain" );
	w->cachedPain = 1;
	for ( int i = 1; i <= MIN(w->standCount, Q1_CHAIN_MAX); i++ )
		if ( Q1_WalkField( name, va("chains.stand.%d.event", i), value ) && !strcmp( value, "idle_chance" ) )
			w->standIdleFrame = i;
	for ( int i = 0; i < ARRAY_LEN(q1PainNames); i++ ) {
		if ( Q1_WalkField( name, va("chains.%s.weight", q1PainNames[i]), value ) ) w->painWeight[i] = atoi(value);
		if ( Q1_WalkField( name, va("chains.%s.cooldown_ms", q1PainNames[i]), value ) ) w->cooldown[i] = atoi(value);
	}
	w->painChance = Q1_WalkField( name, "pain_chance", value ) ? atoi( value ) : -1;
	w->painOnAttempt = Q1_WalkField( name, "pain_on_attempt", value ) && atoi( value );
	w->painCooldown = Q1_WalkField( name, "pain_cooldown_ms", value ) ? atoi( value ) : 0;
	w->explosionPercent = Q1_WalkField( name, "explosion_percent", value ) ? atoi( value ) : 100;
	w->painDamage = Q1_WalkField( name, "pain_damage", value ) ? atoi( value ) : 0;
	w->painReset = Q1_WalkField( name, "pain_reset_ms", value ) ? atoi( value ) : 0;
	w->gibBelow = Q1_WalkField( name, "gib_below", value ) ? atoi( value ) : -35;
	if ( Q1_WalkField( name, "chains.cruc.first", value ) ) w->fixedFirst = atoi( value );
	if ( Q1_WalkField( name, "chains.cruc.count", value ) ) w->fixedCount = atoi( value );
	if ( Q1_WalkField( name, "stagger_damage", value ) ) w->staggerDamage = atoi( value );
	if ( Q1_WalkField( name, "knockdown_damage", value ) ) w->knockdownDamage = atoi( value );
	if ( Q1_WalkField( name, "prone_ms", value ) ) w->proneMs = atoi( value );
	w->soldier = !strcmp( name, "soldier" );
	Q1_LoadGait( &w->walk, name, "walk" );
	Q1_LoadGait( &w->run, name, "run" );
	w->maxHealth = Q1_WalkField( name, "stats.health", value ) ? atoi( value ) : 0;
	w->pathfind = !Q1_WalkField( name, "allow_pathfind", value ) || atoi( value );
	w->directRange = 500;
	if ( Q1_WalkField( name, "combat_style", value ) ) {
		if ( !strcmp( value, "mixed" ) ) w->directRange = 1000;
		if ( !strcmp( value, "ranged" ) ) w->directRange = 0; // direct at any visible range
	}
}

static qboolean Q1_FliesOrSwims( gentity_t *ent ) {
	return (ent->navMovement == NAVMOVE_FLY || ent->navMovement == NAVMOVE_SWIM) && (ent->flags & FL_Q1MONSTER) &&
	       ent->behaviorState && Q1_Walker( ent )->run.count;
}

// quakec_mg3/ai.qc:919-951. Ask Detour for the next turn only when
// navigation is needed. A monsterjump approach ends at the trigger.
static void Q1_WalkGoal( gentity_t *ent, const q1Walk_t *w, vec3_t goal ) {
	VectorCopy( ent->navGoal, goal );
	if ( !w->pathfind || ent->behaviorState->state == BSTATE_STALK ||
	     ent->behaviorState->state == BSTATE_EMERGE ) return;
	if ( ent->behaviorState->state == BSTATE_BATTLE &&
	     ( !w->directRange || Distance( ent->r.currentOrigin, goal ) < w->directRange ) ) return;
	Nav_WalkCorner( ent, goal );
}

// A temporary box trace reports CONTENTS_BODY even for a solid mover.
// Check the linked entity to distinguish a floor from another actor.
static qboolean Q1_Floor( const trace_t *tr ) {
	return !tr->startsolid && tr->fraction < 1 && tr->plane.normal[2] >= 0.7f &&
	       ( tr->entityNum == ENTITYNUM_WORLD || !( g_entities[tr->entityNum].r.contents & CONTENTS_BODY ) );
}

// Q1 checkbottom: require support under the center and each corner,
// independent of the hull sweep (which can rest on a single lip).
static qboolean Q1_Supported( gentity_t *ent, const vec3_t pos, int *traces ) {
	vec3_t start, end;
	for ( int i = 0; i < 5; ++i ) {
		VectorCopy( pos, start );
		if ( i < 4 ) {
			start[0] += i & 1 ? ent->r.maxs[0] - 1 : ent->r.mins[0] + 1;
			start[1] += i & 2 ? ent->r.maxs[1] - 1 : ent->r.mins[1] + 1;
		}
		start[2] += ent->r.mins[2] + 1;
		VectorCopy( start, end );
		end[2] -= Q1_STEP_HEIGHT + 2;
		trace_t tr;
		if ( traces ) (*traces)++;
		trap_Trace( &tr, start, NULL, NULL, end, ent->s.number, MASK_PLAYERSOLID );
		if ( !Q1_Floor( &tr ) ) return qfalse;
	}
	return qtrue;
}

#include "g_q1_jump.inc"

// Check the origin, like SV_movestep. The body may break the surface.
static qboolean Q1_InWater( const vec3_t point ) {
	return (trap_PointContents( point, ENTITYNUM_NONE ) & CONTENTS_WATER) != 0;
}

static qboolean Q1_ClearSweep( gentity_t *ent, const vec3_t from, const vec3_t to ) {
	if ( ent->navMovement == NAVMOVE_SWIM ) {
		vec3_t mid;
		VectorAdd( from, to, mid );
		VectorScale( mid, 0.5f, mid );
		if ( !Q1_InWater( mid ) || !Q1_InWater( to ) ) return qfalse;
	}
	trace_t tr;
	trap_Trace( &tr, from, ent->r.mins, ent->r.maxs, to, ent->s.number, MASK_PLAYERSOLID );
	return !tr.startsolid && !tr.allsolid && tr.fraction == 1;
}

// Pursuit, bite charges and recoil all use the same submerged hull sweep.
static qboolean Q1_FreeStep( gentity_t *ent, const vec3_t move, float lift ) {
	vec3_t delta, end;
	VectorCopy( move, delta );
	for ( int retry = 0; retry <= (lift != 0); ++retry ) {
		delta[2] = retry ? 0 : lift;
		VectorAdd( ent->r.currentOrigin, delta, end );
		if ( !Q1_ClearSweep( ent, ent->r.currentOrigin, end ) ) continue;
		ent->s.groundEntityNum = ENTITYNUM_NONE;
		ent->s.pos.trType = TR_LINEAR_STOP;
		VectorCopy( ent->r.currentOrigin, ent->s.pos.trBase );
		VectorScale( delta, 1000.0f / Q1_AI_TICK_MS, ent->s.pos.trDelta );
		trap_LinkEntity( ent );
		return qtrue;
	}
	return qfalse;
}

static float Q1_AdjustHeight( float dz ) {
	return dz < -40 ? -8 : dz > -30 ? 8 : 0;
}

static qboolean Q1_WalkStep( gentity_t *ent, const vec3_t dir, float distance ) {
	if ( ent->navMovement == NAVMOVE_SWIM ) {
		vec3_t delta;
		const wired_observation_t *obs = &ent->behaviorState->observation;
		VectorScale( dir, distance, delta );
		return Q1_FreeStep( ent, delta, obs->stamp ? Q1_AdjustHeight( obs->origin[2] - ent->r.currentOrigin[2] ) : 0 );
	}
	vec3_t from, across, down;
	trace_t floor;
	VectorCopy( ent->r.currentOrigin, from );
	VectorMA( from, distance, dir, across );
	if ( !Q1_ClearSweep( ent, from, across ) ) {
		from[2] += Q1_STEP_HEIGHT;
		across[2] += Q1_STEP_HEIGHT;
		if ( !Q1_ClearSweep( ent, ent->r.currentOrigin, from ) ||
		     !Q1_ClearSweep( ent, from, across ) ) return qfalse;
	}
	VectorCopy( across, down );
	down[2] = ent->r.currentOrigin[2] - Q1_STEP_HEIGHT - 0.25f;
	trap_Trace( &floor, across, ent->r.mins, ent->r.maxs, down, ent->s.number, MASK_PLAYERSOLID );
	if ( !Q1_Floor( &floor ) || !Q1_Supported( ent, floor.endpos, NULL ) ) return qfalse;

	// Lift before crossing a riser. A diagonal through the stair edge
	// would put the hull in solid halfway through an otherwise legal step.
	from[2] = MAX( ent->r.currentOrigin[2], floor.endpos[2] );
	if ( across[2] != from[2] ) {
		VectorMA( from, distance, dir, across );
		if ( !Q1_ClearSweep( ent, from, across ) ) return qfalse;
	}
	for ( float d = 16; d < distance; d += 16 ) {
		vec3_t p;
		VectorMA( from, d, dir, p );
		if ( !Q1_Supported( ent, p, NULL ) ) return qfalse;
	}
	VectorCopy( from, ent->r.currentOrigin );
	VectorCopy( from, ent->s.pos.trBase );
	VectorScale( dir, distance * 10, ent->s.pos.trDelta );
	ent->s.pos.trType = TR_LINEAR_STOP;
	ent->s.angles[YAW] = ent->r.currentAngles[YAW] = vectoyaw( dir );
	VectorCopy( ent->s.angles, ent->s.apos.trBase );
	ent->s.apos.trType = TR_STATIONARY;
	return qtrue;
}

// Signed pain and death steps share the normal sweep but keep facing.
static void Q1_Recoil( gentity_t *ent, float distance ) {
	if ( distance ) {
		vec3_t dir;
		float yaw = ent->r.currentAngles[YAW];
		VectorSet( dir, cosf(DEG2RAD(yaw)), sinf(DEG2RAD(yaw)), 0 );
		if ( distance < 0 ) VectorNegate( dir, dir );
		if ( Q1_WalkStep( ent, dir, fabsf(distance) ) ) {
			ent->s.angles[YAW] = ent->r.currentAngles[YAW] = ent->s.apos.trBase[YAW] = yaw;
			trap_LinkEntity( ent );
		}
	}
}

// Recheck dynamic occupancy during playback. A client or pusher may
// have entered an already validated step since the decision tick.
static void Q1_PlayStep( gentity_t *ent ) {
	if ( ent->s.pos.trType != TR_LINEAR_STOP ) return;
	vec3_t next;
	BG_EvaluateTrajectory( &ent->s.pos, level.time, next );
	if ( Q1_ClearSweep( ent, ent->r.currentOrigin, next ) ) {
		VectorCopy( next, ent->r.currentOrigin );
		if ( level.time < ent->navLegEnd ) {
			trap_LinkEntity( ent );
			return;
		}
	}
	if ( Q1_FliesOrSwims( ent ) ) {
		G_SetOrigin( ent, ent->r.currentOrigin );
		trap_LinkEntity( ent );
		return;
	}
	vec3_t down;
	trace_t floor;
	VectorCopy( ent->r.currentOrigin, down );
	down[2] -= Q1_STEP_HEIGHT + 0.25f;
	trap_Trace( &floor, ent->r.currentOrigin, ent->r.mins, ent->r.maxs, down, ent->s.number, MASK_PLAYERSOLID );
	if ( Q1_Floor( &floor ) ) {
		VectorCopy( floor.endpos, ent->r.currentOrigin );
		ent->s.groundEntityNum = floor.entityNum;
	}
	VectorCopy( ent->r.currentOrigin, ent->s.pos.trBase );
	VectorClear( ent->s.pos.trDelta );
	ent->s.pos.trType = TR_STATIONARY;
	trap_LinkEntity( ent );
}

// Quake SV_movestep tries a vertical adjustment first, then the same
// horizontal move at the current height. ai_run_slide reverses on a wall.
static void Q1_FlyOrSwimStep( gentity_t *ent, const vec3_t goal, const vec3_t dir,
                               float remaining, float distance ) {
	qboolean slide = ent->behaviorState->state == BSTATE_BATTLE;
	float dz = goal[2] - ent->r.currentOrigin[2];
	float lift = ent->behaviorState->state == BSTATE_RELAXED ? Com_Clamp( -8, 8, dz ) :
	             Q1_AdjustHeight( dz );
	if ( remaining > 0 ) {
		float yaw = ent->r.currentAngles[YAW];
		yaw += Com_Clamp( -10, 10, AngleSubtract( vectoyaw( dir ), yaw ) );
		ent->s.angles[YAW] = ent->r.currentAngles[YAW] = ent->s.apos.trBase[YAW] = yaw;
	}
	if ( !slide ) distance = MIN( remaining, distance );
	if ( slide && ent->count != 1 ) ent->count = -1;
	for ( int pass = 0; pass < (slide ? 2 : 3); ++pass ) {
		vec3_t delta;
		if ( slide || pass ) {
			float sign = slide ? ent->count : pass == 1 ? 1 : -1;
			VectorSet( delta, -sign * dir[1], sign * dir[0], 0 );
		} else VectorCopy( dir, delta );
		VectorScale( delta, distance, delta );
		if ( Q1_FreeStep( ent, delta, lift ) ) return;
		if ( slide ) ent->count = -ent->count;
	}
}

static void Q1_StartStep( gentity_t *ent ) {
	q1Walk_t *w = Q1_Walker( ent );
	vec3_t goal, dir;
	Q1_WalkGoal( ent, w, goal );
	VectorSubtract( goal, ent->r.currentOrigin, dir );
	dir[2] = 0;
	float remaining = VectorNormalize( dir );
	int code = ent->s.legsAnim & ~ANIM_TOGGLEBIT;
	const q1Gait_t *gait = code == MANIM_WALK ? &w->walk : &w->run;
	float distance = 20; // legacy 200 u/s for characters without authored chains
	// Keep 100 ms cadence when the server frame does not divide 100 ms.
	int late = level.time - ent->navLegEnd;
	ent->s.pos.trTime = late < Q1_AI_TICK_MS ? ent->navLegEnd : level.time;
	ent->s.pos.trDuration = Q1_AI_TICK_MS;
	ent->navLegEnd = ent->s.pos.trTime + Q1_AI_TICK_MS;
	if ( gait->count ) {
		int index = ent->s.time2 ? ent->s.frame - gait->first + gait->stride : gait->startIndex;
		if ( index < 0 || index >= gait->count ) index = 0;
		ent->s.time2 = gait->first + (index ? index : gait->count) - gait->stride + 1;
		ent->s.frame = gait->first + index;
		distance = gait->distance[index];
		if ( index < gait->turnFrames && remaining > 0 ) {
			float yaw = ent->r.currentAngles[YAW];
			yaw += Com_Clamp( -20, 20, AngleSubtract( vectoyaw( dir ), yaw ) );
			ent->s.angles[YAW] = ent->r.currentAngles[YAW] = ent->s.apos.trBase[YAW] = yaw;
			ent->s.apos.trType = TR_STATIONARY;
		}
		if ( gait->swimIdleFrame == index + 1 && Q1_Roll() < 0.5f ) Q1_Voice( ent, "idle" );
		if ( gait->flyIdleFrame == index + 1 && ent->fly_sound_debounce_time < level.time ) {
			ent->fly_sound_debounce_time = level.time + 2000;
			float roll = Q1_Roll();
			if ( roll > 0.9f ) Q1_Voice( ent, "idle" );
			else if ( roll < 0.3f ) Q1_Voice( ent, "idle.2" );
		}
		if ( gait->dragFrame == index + 1 && Q1_Roll() < 0.1f ) Q1_Voice( ent, "drag" );
		if ( gait->runFrame == index + 1 && Q1_Roll() < 0.2f ) Q1_Voice( ent, "run" );
		if ( gait->idleFrame == index + 1 && Q1_Roll() < 0.2f ) Q1_Voice( ent, "idle" );
	}
	if ( Q1_FliesOrSwims( ent ) ) {
		Q1_FlyOrSwimStep( ent, goal, dir, remaining, distance );
		return;
	}
	if ( remaining <= 1 ) {
		ent->navFollower = qfalse;
		return;
	}
	if ( distance == 0 ) return;
	if ( distance < 0 ) {
		VectorNegate( dir, dir );
		distance = -distance;
	}
	if ( distance > remaining ) distance = remaining;
	if ( !Q1_WalkStep( ent, dir, distance ) ) {
		// Try adjacent headings rather than walking through a blocker.
		vec3_t side;
		for ( int sign = -1; sign <= 1; sign += 2 ) {
			VectorSet( side, (dir[0] - sign * dir[1]) * 0.70710678f,
			                 (dir[1] + sign * dir[0]) * 0.70710678f, 0 );
			if ( Q1_WalkStep( ent, side, distance ) ) break;
		}
	}
	trap_LinkEntity( ent );
}
