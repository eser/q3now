// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Q1 attack chains. Resolve the Lua snapshot once when binding the actor.
// The saved action binds the target and tracks frame progress across refire.
// Stable save IDs. The low cursor bits point at the next authored frame.
enum { Q1_NO_ATTACK = 0, Q1_SHOTGUN = 1, Q1_BITE = 2, Q1_LEAP = 3,
       Q1_SWING = 6, Q1_FLYBY = 7, Q1_SLICE, Q1_SMASH, Q1_COMBO, Q1_RUSH, Q1_VOLLEY,
       Q1_SAW, Q1_CHOP, Q1_GRENADE, Q1_POUND, Q1_CLAW_R, Q1_CLAW_L, Q1_LIGHTNING,
       Q1_FLESH_A, Q1_FLESH_B, Q1_FLESH_C, Q1_FAST, Q1_LASER, Q1_HOMING, Q1_ATTACK_COUNT };
_Static_assert( Q1_ATTACK_COUNT - 1 < WIRED_ACTION_EXTENDED, "Q1 save ID overflow" );
#define Q1_REFIRE_PASS 0x8000
#define Q1_LEAP_LAUNCHED 0x4000
#define Q1_LEAP_SPENT 0x2000
#define Q1_FRAME_MASK 0x1fff
#define Q1_TARGET_BASE 2
#if MAX_CLIENTS + Q1_TARGET_BASE > 256 || Q1_CHAIN_MAX > Q1_FRAME_MASK
#error Q1 action cursor overflow
#endif
enum { Q1_EVENT_NONE, Q1_FIRE, Q1_CHECK_REFIRE, Q1_BITE_HIT, Q1_LAUNCH, Q1_SWING_SOUND, Q1_RANDOM_SWING, Q1_STRIKE, Q1_SPIKE,
       Q1_SAW_HIT, Q1_SAW_PAUSE, Q1_HOLD, Q1_THROW, Q1_WINDUP, Q1_CHARGE, Q1_GLOW, Q1_DISCHARGE, Q1_BOLT, Q1_FLESH, Q1_FLESH_REPEAT, Q1_FAST_START, Q1_RECOVER, Q1_LASER_SHOT, Q1_HOME_SHOT };

typedef struct {
	int first, count, offset;
	int damage, pellets, rolls;
	float spread, range, minRange, forward, up, bonus, impactSpeed, side;
} q1AttackDef_t;

typedef struct {
	// Share the existing frame budget across this character's authored chains.
	// Adding a new action ID should not allocate 512 frames for every actor.
	q1AttackDef_t attacks[Q1_ATTACK_COUNT];
	byte event[3 * Q1_CHAIN_MAX], face[3 * Q1_CHAIN_MAX];
	float charge[3 * Q1_CHAIN_MAX];
	int sound, alternateSound, gibHead;
	int missileSound, impactSound, missileModel, firstSpike;
	struct { float back, left, height; int model, lifetime; } flesh[3];
	int missSound, sprayModel, firstSlash;
	struct { int landPose, retryMs, launch, hitSound, landSound; float farChance, bounce, jitter; } leap;
	struct { byte pose[255]; int leftMs, rightMs, lifetime; float height, reach, meleeChance; } burst;
	struct { int speed, delayPerUnit, minDelay, interval, spin, zombieDamage; } homing;
	int thunderSound, chargePause;
	int rushCooldown, volleyCooldown;
	int missileCooldown, missileJitter, grenadeFuse, sawPause;
	float sawYaw;
	float maxRise, nearChance, midChance, yawStep, minOffset;
	qboolean authored;
} q1Combat_t;

enum { Q1_FACE_TARGET = 1, Q1_CHARGE_SIDE = 2 };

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
	Com_sprintf( key, sizeof(key), "char:%s:gib_head", name );
	if ( trap_GetValue( chain, sizeof(chain), key ) && chain[0] && trap_FS_FOpenFile( chain, NULL, FS_READ ) > 0 )
		combat->gibHead = G_ModelIndex( chain );
	if ( !Q1_WalkField( name, "attacks.count", value ) ) return;
	int count = atoi( value ), used = 0;
	for ( int i = 1; i <= count; ++i ) {
		if ( !Q1_WalkField( name, va( "attacks.%d.kind", i ), value ) ) continue;
		int kind = !strcmp( value, "shotgun" ) ? Q1_SHOTGUN :
		           !strcmp( value, "bite" ) ? Q1_BITE :
		           !strcmp( value, "leap" ) ? Q1_LEAP :
		           !strcmp( value, "swing" ) ? Q1_SWING :
		           !strcmp( value, "flyby" ) ? Q1_FLYBY :
		           !strcmp( value, "slice" ) ? Q1_SLICE :
		           !strcmp( value, "smash" ) ? Q1_SMASH :
		           !strcmp( value, "combo" ) ? Q1_COMBO :
		           !strcmp( value, "rush" ) ? Q1_RUSH :
		           !strcmp( value, "volley" ) ? Q1_VOLLEY :
		           !strcmp( value, "saw" ) ? Q1_SAW :
		           !strcmp( value, "chop" ) ? Q1_CHOP :
		           !strcmp( value, "pound" ) ? Q1_POUND :
		           !strcmp( value, "claw_r" ) ? Q1_CLAW_R :
		           !strcmp( value, "claw_l" ) ? Q1_CLAW_L :
		           !strcmp( value, "fast" ) ? Q1_FAST :
		           !strcmp( value, "laser" ) ? Q1_LASER :
		           !strcmp( value, "homing" ) ? Q1_HOMING :
		           !strcmp( value, "flesh_a" ) ? Q1_FLESH_A :
		           !strcmp( value, "flesh_b" ) ? Q1_FLESH_B :
		           !strcmp( value, "flesh_c" ) ? Q1_FLESH_C :
		           !strcmp( value, "lightning" ) ? Q1_LIGHTNING :
		           !strcmp( value, "grenade" ) ? Q1_GRENADE : Q1_NO_ATTACK;
		if ( !kind ) continue;
		Com_sprintf( key, sizeof(key), "char:%s:attacks.%d.chain", name, i );
		if ( !trap_GetValue( chain, sizeof(chain), key ) ) continue;
		if ( !Q1_WalkField( name, va( "chains.%s.count", chain ), value ) ) continue;
		int frames = atoi( value );
		if ( frames < 1 || frames > Q1_CHAIN_MAX ) continue;
		if ( !Q1_WalkField( name, va( "chains.%s.first", chain ), value ) ) continue;
		q1AttackDef_t *a = &combat->attacks[kind];
		if ( used + frames > ARRAY_LEN(combat->event) ) {
			Com_Terminate( TERM_CLIENT_DROP, "Character %s exceeds attack frame budget", name );
			return;
		}
		a->offset = used;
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
		a->side = Q1_AttackNumber( name, i, "side" );
		a->impactSpeed = Q1_AttackNumber( name, i, "impact_speed" );
		if ( !a->damage || a->pellets > 64 || a->rolls > 32 ) continue;
		if ( kind == Q1_LEAP ) {
			combat->leap.bounce = Q1_AttackNumber( name, i, "bounce" );
			if ( combat->leap.bounce ) {
				if ( frames > ARRAY_LEN(combat->burst.pose) ) continue;
				char path[MAX_QPATH];
				combat->leap.jitter = Q1_AttackNumber( name, i, "up_jitter" );
				combat->nearChance = Q1_AttackNumber( name, i, "near_chance" ) * 0.01f;
				combat->midChance = Q1_AttackNumber( name, i, "mid_chance" ) * 0.01f;
				combat->volleyCooldown = Q1_AttackNumber( name, i, "cooldown_ms" );
				if ( trap_GetValue( path, sizeof(path), va("char:%s:sounds.impact", name) ) )
					combat->leap.hitSound = G_SoundIndex( path );
				if ( trap_GetValue( path, sizeof(path), va("char:%s:sounds.fall", name) ) )
					combat->leap.landSound = G_SoundIndex( path );
			}
			combat->leap.landPose = Q1_AttackNumber( name, i, "land_pose" );
			combat->leap.retryMs = Q1_AttackNumber( name, i, "retry_ms" );
			combat->leap.farChance = Q1_AttackNumber( name, i, "far_chance" ) * 0.01f;
		}
		if ( kind == Q1_RUSH ) {
			combat->maxRise = Q1_AttackNumber( name, i, "height" );
			combat->rushCooldown = Q1_AttackNumber( name, i, "cooldown_ms" );
		}
		if ( kind == Q1_SWING && a->bonus ) {
			char path[MAX_QPATH];
			Com_sprintf( key, sizeof(key), "char:%s:attacks.%d.projectile", name, i );
			if ( trap_GetValue( path, sizeof(path), key ) && path[0] && trap_FS_FOpenFile( path, NULL, FS_READ ) > 0 )
				combat->sprayModel = G_ModelIndex( path );
			combat->firstSlash = -1;
		}
		if ( kind == Q1_SAW ) combat->sawYaw = Q1_AttackNumber( name, i, "yaw_step" );
		if ( kind == Q1_CHOP ) combat->sawPause = Q1_AttackNumber( name, i, "pause_ms" );
		if ( kind == Q1_GRENADE ) combat->grenadeFuse = Q1_AttackNumber( name, i, "fuse_ms" );
		if ( kind == Q1_GRENADE || kind == Q1_LIGHTNING ) {
			combat->missileCooldown = Q1_AttackNumber( name, i, "cooldown_ms" );
			combat->missileJitter = Q1_AttackNumber( name, i, "jitter_ms" );
		}
		if ( kind >= Q1_FLESH_A && kind <= Q1_FLESH_C ) {
			char path[MAX_QPATH];
			int n = kind - Q1_FLESH_A;
			combat->flesh[n].back = Q1_AttackNumber( name, i, "back" );
			combat->flesh[n].left = Q1_AttackNumber( name, i, "left" );
			combat->flesh[n].height = Q1_AttackNumber( name, i, "height" );
			combat->flesh[n].lifetime = Q1_AttackNumber( name, i, "fuse_ms" );
			Com_sprintf( key, sizeof(key), "char:%s:attacks.%d.projectile", name, i );
			if ( trap_GetValue( path, sizeof(path), key ) && trap_FS_FOpenFile( path, NULL, FS_READ ) > 0 )
				combat->flesh[n].model = G_ModelIndex( path );
			Com_sprintf( key, sizeof(key), "char:%s:sounds.miss", name );
			if ( trap_GetValue( path, sizeof(path), key ) && path[0] ) combat->missSound = G_SoundIndex( path );
		}
		if ( kind == Q1_HOMING ) {
			combat->homing.speed = Q1_AttackNumber( name, i, "homing_speed" );
			combat->homing.delayPerUnit = Q1_AttackNumber( name, i, "delay_per_unit" );
			combat->homing.minDelay = Q1_AttackNumber( name, i, "min_delay_ms" );
			combat->homing.interval = Q1_AttackNumber( name, i, "turn_ms" );
			combat->homing.spin = Q1_AttackNumber( name, i, "spin" );
			combat->homing.zombieDamage = Q1_AttackNumber( name, i, "zombie_damage" );
		}
		qboolean ranged = kind == Q1_FAST || kind == Q1_LASER || kind == Q1_HOMING;
		if ( ranged ) {
			if ( frames > ARRAY_LEN(combat->burst.pose) ) continue;
			combat->burst.height = Q1_AttackNumber( name, i, "height" );
			combat->burst.reach = Q1_AttackNumber( name, i, "reach" );
			combat->burst.lifetime = Q1_AttackNumber( name, i, "fuse_ms" );
			combat->burst.leftMs = Q1_AttackNumber( name, i, "left_ms" );
			combat->burst.rightMs = Q1_AttackNumber( name, i, "right_ms" );
			combat->burst.meleeChance = Q1_AttackNumber( name, i, "melee_chance" ) * 0.01f;
		}
		if ( ranged || kind == Q1_VOLLEY || kind == Q1_LIGHTNING ) {
			char path[MAX_QPATH];
			Com_sprintf( key, sizeof(key), "char:%s:attacks.%d.projectile", name, i );
			if ( !trap_GetValue( path, sizeof(path), key ) || !path[0] ) continue;
			if ( kind == Q1_VOLLEY || trap_FS_FOpenFile( path, NULL, FS_READ ) > 0 )
				combat->missileModel = G_ModelIndex( path );
		}
		if ( kind == Q1_LIGHTNING ) {
			char path[MAX_QPATH];
			combat->chargePause = Q1_AttackNumber( name, i, "pause_ms" );
			Com_sprintf( key, sizeof(key), "char:%s:sounds.thunder", name );
			if ( trap_GetValue( path, sizeof(path), key ) && path[0] ) combat->thunderSound = G_SoundIndex( path );
		}
		if ( ranged || kind == Q1_VOLLEY || kind == Q1_GRENADE || kind == Q1_LIGHTNING || kind == Q1_FLESH_A || kind == Q1_SWING ) {
			char path[MAX_QPATH];
			Com_sprintf( key, sizeof(key), "char:%s:sounds.missile", name );
			if ( trap_GetValue( path, sizeof(path), key ) && path[0] ) combat->missileSound = G_SoundIndex( path );
			Com_sprintf( key, sizeof(key), "char:%s:sounds.impact", name );
			if ( trap_GetValue( path, sizeof(path), key ) && path[0] ) combat->impactSound = G_SoundIndex( path );
		}
		if ( ranged || kind == Q1_VOLLEY ) {
			combat->nearChance = Q1_AttackNumber( name, i, "near_chance" ) * 0.01f;
			combat->midChance = Q1_AttackNumber( name, i, "mid_chance" ) * 0.01f;
			combat->volleyCooldown = Q1_AttackNumber( name, i, "cooldown_ms" );
			combat->minOffset = Q1_AttackNumber( name, i, "min_offset" );
			combat->yawStep = Q1_AttackNumber( name, i, "yaw_step" );
			combat->firstSpike = -1;
		}
		for ( int j = 0; j < frames; ++j ) {
			if ( (kind == Q1_FAST || kind == Q1_LASER || (kind == Q1_LEAP && combat->leap.bounce)) && Q1_WalkField( name, va( "chains.%s.%d.pose", chain, j+1 ), value ) )
				combat->burst.pose[j] = atoi( value ) - 1;
			if ( Q1_WalkField( name, va( "chains.%s.%d.ai", chain, j+1 ), value ) ) {
				qboolean side = !strcmp( value, "charge_side" );
				qboolean charge = side || !strcmp( value, "charge" );
				combat->face[used + j] = side ? Q1_CHARGE_SIDE : (charge || !strcmp( value, "face" )) ? Q1_FACE_TARGET : 0;
				if ( charge && Q1_WalkField( name, va( "chains.%s.%d.distance", chain, j+1 ), value ) )
					combat->charge[used + j] = atof( value );
			}
			if ( !Q1_WalkField( name, va( "chains.%s.%d.event", chain, j+1 ), value ) ) continue;
			if ( !strcmp( value, "fire" ) ) combat->event[used + j] = Q1_FIRE;
			else if ( !strcmp( value, "check_refire" ) ) combat->event[used + j] = Q1_CHECK_REFIRE;
			else if ( !strcmp( value, "bite" ) ) combat->event[used + j] = Q1_BITE_HIT;
			else if ( !strcmp( value, "swing" ) ) combat->event[used + j] = Q1_SWING_SOUND;
			else if ( !strcmp( value, "swing_random" ) ) combat->event[used + j] = Q1_RANDOM_SWING;
			else if ( !strcmp( value, "saw" ) ) combat->event[used + j] = Q1_SAW_HIT;
			else if ( !strcmp( value, "saw_pause" ) ) combat->event[used + j] = Q1_SAW_PAUSE;
			else if ( !strcmp( value, "hold" ) ) combat->event[used + j] = Q1_HOLD;
			else if ( !strcmp( value, "homing" ) ) combat->event[used + j] = Q1_HOME_SHOT;
			else if ( !strcmp( value, "laser" ) ) combat->event[used + j] = Q1_LASER_SHOT;
			else if ( !strcmp( value, "fast" ) ) combat->event[used + j] = Q1_FAST_START;
			else if ( !strcmp( value, "recover" ) ) combat->event[used + j] = Q1_RECOVER;
			else if ( !strcmp( value, "flesh" ) ) combat->event[used + j] = Q1_FLESH;
			else if ( !strcmp( value, "flesh_repeat" ) ) combat->event[used + j] = Q1_FLESH_REPEAT;
			else if ( !strcmp( value, "windup" ) ) combat->event[used + j] = Q1_WINDUP;
			else if ( !strcmp( value, "charge" ) ) combat->event[used + j] = Q1_CHARGE;
			else if ( !strcmp( value, "glow" ) ) combat->event[used + j] = Q1_GLOW;
			else if ( !strcmp( value, "discharge" ) ) combat->event[used + j] = Q1_DISCHARGE;
			else if ( !strcmp( value, "bolt" ) ) combat->event[used + j] = Q1_BOLT;
			else if ( !strcmp( value, "grenade" ) ) combat->event[used + j] = Q1_THROW;
			else if ( !strcmp( value, "strike" ) ) {
				combat->event[used + j] = Q1_STRIKE;
				if ( kind == Q1_SWING && combat->firstSlash < 0 ) combat->firstSlash = j;
			}
			else if ( !strcmp( value, "spike" ) ) {
				combat->event[used + j] = Q1_SPIKE;
				if ( combat->firstSpike < 0 ) combat->firstSpike = j;
			}
			else if ( !strcmp( value, "launch" ) ) {
				combat->event[used + j] = Q1_LAUNCH;
				combat->leap.launch = j;
			}
		}
		used += frames;
		a->count = frames;
		combat->authored = qtrue;
	}
	char sound[MAX_QPATH];
	Com_sprintf( key, sizeof(key), "char:%s:sounds.attack", name );
	if ( combat->authored && trap_GetValue( sound, sizeof(sound), key ) && sound[0] )
		combat->sound = G_SoundIndex( sound );
	Com_sprintf( key, sizeof(key), "char:%s:sounds.attack.2", name );
	if ( combat->authored && trap_GetValue( sound, sizeof(sound), key ) && sound[0] )
		combat->alternateSound = G_SoundIndex( sound );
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
	eye[2] += Q1_EyeHeight( ent );
	target[2] += enemy->client->ps.viewheight;
	return Q1_LineOfSight( ent, eye, target, enemy );
}

// quakec_mg3/fight.qc:76-147,254-304 and monsters/dog.qc:281-343.
// Native attacks remain available for characters awaiting authored chains.
enum { Q1_NATIVE_MELEE = -1, Q1_NATIVE_MISSILE = -2 };

// hknight_type in QuakeC belongs to the map. Keep it on an unlinked
// entity so ordinary world saves retain the cycle even after an actor dies.
static gentity_t *Q1_MeleeCycle( qboolean create ) {
	gentity_t *cycle = G_Find( NULL, FOFS(classname), "q1_hknight_cycle" );
	if ( !cycle && create ) {
		cycle = G_Spawn();
		cycle->classname = "q1_hknight_cycle";
		cycle->r.svFlags = SVF_NOCLIENT;
	}
	return cycle;
}

// Probing an alternative must not consume a combat roll or a cooldown.
static int Q1_AttackOption( gentity_t *ent, gentity_t *enemy, float *chance ) {
	*chance = 1;
	behaviorState_t *bs = ent->behaviorState;
	const q1Combat_t *combat = Q1_Combat( ent );
	// The attack tick precedes perception. An unconfirmed cue cannot
	// bypass the acquisition cone or start an attack on its own.
	if ( bs->observation.stamp && wired_observation_source( &bs->observation ) != WI_OBS_SIGHT )
		return Q1_NO_ATTACK;
	qboolean cooling = level.time < bs->bbInt[BB_Q1_ATTACK_READY];
	if ( cooling && !combat->leap.bounce && !combat->attacks[Q1_SLICE].count && !combat->attacks[Q1_SAW].count &&
	     !combat->attacks[Q1_POUND].count ) return Q1_NO_ATTACK;
	vec3_t offset;
	VectorSubtract( enemy->r.currentOrigin, ent->r.currentOrigin, offset );
	offset[2] += enemy->client->ps.viewheight - Q1_EyeHeight( ent );
	float d = VectorLength( offset );
	float scale = ( ent->spawnflags & Q1_SPAWNFLAG_NEARSIGHTED ) ? 0.8f : 1;
	qboolean melee = d < 120 * scale;
	// OgreCheckAttack tests reach before missile cooldown. The source
	// computes a near/mid chance but never rolls it for a clear throw.
	if ( melee && combat->attacks[Q1_SAW].count && CanDamage( enemy, ent->r.currentOrigin ) )
		return Q1_SAW;
	if ( melee && combat->attacks[Q1_POUND].count && CanDamage( enemy, ent->r.currentOrigin ) )
		return Q1_POUND;
	if ( (d >= 1000 * scale && !combat->leap.farChance) || !Q1_ClearShot( ent, enemy ) ) return Q1_NO_ATTACK;
	if ( combat->attacks[Q1_GRENADE].count && !cooling && !melee ) return Q1_GRENADE;
	qboolean nearTarget = d < 500 * scale;
	// Tarbaby uses the same jump for both th_melee and th_missile.
	if ( combat->leap.bounce ) {
		if ( melee ) return Q1_LEAP;
		if ( cooling ) return Q1_NO_ATTACK;
		*chance = nearTarget ? combat->nearChance : combat->midChance;
		return Q1_LEAP;
	}
	// fight.qc checks melee before the projectile cooldown.
	if ( melee && combat->attacks[Q1_SLICE].count ) {
		gentity_t *cycle = Q1_MeleeCycle( qfalse );
		return Q1_SLICE + (cycle ? (unsigned)cycle->count % 3 : 0);
	}
	if ( cooling ) return Q1_NO_ATTACK;
	if ( combat->attacks[Q1_LIGHTNING].count )
		return d <= combat->attacks[Q1_LIGHTNING].range ? Q1_LIGHTNING : Q1_NO_ATTACK;
	if ( combat->attacks[Q1_FAST].count || combat->attacks[Q1_LASER].count || combat->attacks[Q1_HOMING].count ) {
		*chance = melee ? combat->burst.meleeChance : nearTarget ? combat->nearChance : combat->midChance;
		if ( combat->attacks[Q1_HOMING].count ) return Q1_HOMING;
		return combat->attacks[Q1_LASER].count ? Q1_LASER : Q1_FAST;
	}
	if ( combat->attacks[Q1_VOLLEY].count ) {
		*chance = nearTarget ? combat->nearChance : combat->midChance;
		return Q1_VOLLEY;
	}
	if ( combat->attacks[Q1_FLESH_A].count || !combat->authored ) {
		if ( !combat->authored && ent->attackMode == ATTACK_MELEE ) return melee ? Q1_NATIVE_MELEE : Q1_NO_ATTACK;
		*chance = melee ? 0.9f : nearTarget ? 0.4f : 0.1f;
		return combat->authored ? Q1_FLESH_A : Q1_NATIVE_MISSILE;
	}
	if ( melee ) {
		const q1AttackDef_t *flyby = &combat->attacks[Q1_FLYBY];
		if ( flyby->count && d >= flyby->minRange ) return Q1_FLYBY;
		if ( combat->attacks[Q1_SWING].count ) return Q1_SWING;
	}
	if ( melee && combat->attacks[Q1_BITE].count ) return Q1_BITE;
	const q1AttackDef_t *leap = &combat->attacks[Q1_LEAP];
	if ( leap->count && ent->s.groundEntityNum != ENTITYNUM_NONE ) {
		float bottom = enemy->r.currentOrigin[2] + enemy->r.mins[2];
		float height = enemy->r.maxs[2] - enemy->r.mins[2];
		offset[2] = 0;
		float horizontal = VectorLength( offset );
		if ( ent->r.currentOrigin[2] + ent->r.mins[2] <= bottom + height * 0.75f &&
		     ent->r.currentOrigin[2] + ent->r.maxs[2] >= bottom + height * 0.25f &&
		     horizontal >= leap->minRange ) {
			if ( horizontal > leap->range ) {
				if ( !combat->leap.farChance ) return Q1_NO_ATTACK;
				*chance = combat->leap.farChance;
			}
			return Q1_LEAP;
		}
	}
	if ( combat->attacks[Q1_SHOTGUN].count ) {
		*chance = melee ? 0.9f : nearTarget ? 0.4f : 0.05f;
		return Q1_SHOTGUN;
	}
	return Q1_NO_ATTACK;
}

static int Q1_CommitAttack( behaviorState_t *bs, int kind, float chance ) {
	if ( kind == Q1_FAST || (kind == Q1_LEAP && chance < 1) ) {
		if ( Q1_Roll() >= chance ) return Q1_NO_ATTACK;
		const q1Combat_t *c = &q1Combat[bs - behaviorPool];
		if ( kind == Q1_LEAP && c->leap.bounce )
			bs->bbInt[BB_Q1_ATTACK_READY] = level.time + (int)(c->volleyCooldown * Q1_Roll());
		return kind;
	}
	if ( kind == Q1_SAW ) return Q1_Roll() > 0.5f ? Q1_CHOP : Q1_SAW;
	if ( kind == Q1_GRENADE || kind == Q1_LIGHTNING ) {
		const q1Combat_t *c = &q1Combat[bs - behaviorPool];
		bs->bbInt[BB_Q1_ATTACK_READY] = level.time + c->missileCooldown + (int)(c->missileJitter * Q1_Roll());
	}
	if ( kind == Q1_SHOTGUN || kind == Q1_NATIVE_MISSILE || kind == Q1_FLESH_A || kind == Q1_VOLLEY || kind == Q1_LASER || kind == Q1_HOMING ) {
		if ( bs->reaction.mode != WI_RAGE && chance < 1 && Q1_Roll() >= chance ) return Q1_NO_ATTACK;
		int limit = (kind == Q1_VOLLEY || kind == Q1_LASER || kind == Q1_HOMING) ? q1Combat[bs - behaviorPool].volleyCooldown : 2000;
		int delay = kind == Q1_SHOTGUN ? 1000 + (int)(1000 * Q1_Roll()) : (int)(limit * Q1_Roll());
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
	wired_pellet_hits_t hits = {0};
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
		if ( hit->takedamage && !G_SameSquad( ent, hit ) && !wired_collect_pellet( &hits, hit, a->damage ) )
			G_Damage( hit, ent, ent, shot, tr.endpos, a->damage, 0, MOD_SHOTGUN );
	}
	wired_apply_pellets( &hits, ent, MOD_SHOTGUN );
	G_ResolveShotgunDeferredDeaths( ent );
}

// Shared ballistic launch for dog.qc, fiend.qc and spawn.qc.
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
	if ( Q1_Combat( ent )->leap.jitter )
		pos->trDelta[2] += Q1_Roll() * Q1_Combat( ent )->leap.jitter;
	pos->trTime = level.time;
	pos->trType = TR_GRAVITY;
	ent->s.groundEntityNum = ENTITYNUM_NONE;
	ent->behaviorState->action.cursor |= Q1_LEAP_LAUNCHED;
}

static const wired_action_ops_t q1AttackOps;

// Tar_JumpTouch runs before the velocity is clipped. Walls and actors
// can be struck again. A supported landing disarms touch during windup.
static void wired_q1_bounce( gentity_t *ent, trace_t *tr, const vec3_t velocity ) {
	behaviorState_t *bs = ent->behaviorState;
	const q1Combat_t *c = Q1_Combat( ent );
	const q1AttackDef_t *a = &c->attacks[Q1_LEAP];
	gentity_t *hit = &g_entities[tr->entityNum];
	qboolean armed = !(bs->action.cursor & Q1_LEAP_SPENT);
	if ( armed && hit->takedamage && (!hit->classname || Q_stricmp( hit->classname, ent->classname )) ) {
		if ( VectorLength( velocity ) > a->impactSpeed ) {
			int damage = a->damage + (int)(a->bonus * Q1_Roll());
			if ( c->leap.hitSound ) G_Sound( ent, CHAN_WEAPON, c->leap.hitSound );
			vec3_t push;
			VectorCopy( velocity, push ); // G_Damage normalizes its direction argument.
			G_Damage( hit, ent, ent, push, tr->endpos, damage, 0, MOD_GAUNTLET );
			if ( !ent->inuse || ent->health <= 0 || bs->action.kind != Q1_LEAP ) return;
		}
	} else if ( armed && c->leap.landSound ) {
		G_Sound( ent, CHAN_WEAPON, c->leap.landSound );
	}

	trajectory_t *pos = &ent->s.pos;
	VectorCopy( ent->r.currentOrigin, pos->trBase );
	pos->trTime = level.time;
	float backoff = (1 + c->leap.bounce) * DotProduct( velocity, tr->plane.normal );
	VectorMA( velocity, -backoff, tr->plane.normal, pos->trDelta );
	qboolean floor = tr->plane.normal[2] > 0.7f;
	qboolean stopped = tr->startsolid || (floor && pos->trDelta[2] < 60);
	if ( stopped ) {
		VectorClear( pos->trDelta );
		pos->trType = TR_STATIONARY;
		ent->s.groundEntityNum = tr->entityNum;
		bs->action.cursor &= Q1_FRAME_MASK;
	}
	if ( !armed ) return;
	if ( floor && Q1_Supported( ent, ent->r.currentOrigin, NULL ) ) {
		bs->action.cursor = stopped ? 0 : Q1_LEAP_LAUNCHED | Q1_LEAP_SPENT;
		bs->nextThink = level.time + Q1_AI_TICK_MS;
		ent->s.torsoAnim = 0;
	} else if ( stopped ) {
		wired_action_finish( &bs->action, &q1AttackOps, ent, ACTION_SUCCEEDED );
		bs->nextThink = level.time + Q1_AI_TICK_MS;
	}
}

static void Q1_FlyLeap( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
	const q1AttackDef_t *a = &Q1_Combat( ent )->attacks[Q1_LEAP];
	vec3_t next, velocity;
	trace_t tr;
	BG_EvaluateTrajectory( &ent->s.pos, level.time, next );
	trap_Trace( &tr, ent->r.currentOrigin, ent->r.mins, ent->r.maxs, next, ent->s.number, MASK_PLAYERSOLID );
	if ( !tr.startsolid ) VectorCopy( tr.endpos, ent->r.currentOrigin );
	trap_LinkEntity( ent );
	if ( tr.fraction == 1 ) return;
	BG_EvaluateTrajectoryDelta( &ent->s.pos, level.time, velocity );
	// A pad can keep pushing into the same wall every frame. Sweep the
	// remaining vertical motion so horizontal contact cannot pin the actor.
	if ( bs->action.kind != Q1_LEAP && !tr.startsolid && fabsf( tr.plane.normal[2] ) < 0.01f ) {
		next[0] = ent->r.currentOrigin[0];
		next[1] = ent->r.currentOrigin[1];
		trap_Trace( &tr, ent->r.currentOrigin, ent->r.mins, ent->r.maxs, next, ent->s.number, MASK_PLAYERSOLID );
		if ( !tr.startsolid ) VectorCopy( tr.endpos, ent->r.currentOrigin );
		trap_LinkEntity( ent );
		if ( tr.fraction == 1 ) {
			VectorCopy( ent->r.currentOrigin, ent->s.pos.trBase );
			ent->s.pos.trTime = level.time;
			VectorSet( ent->s.pos.trDelta, 0, 0, velocity[2] );
			return;
		}
	}
	if ( bs->action.kind == Q1_LEAP && Q1_Combat( ent )->leap.bounce ) {
		wired_q1_bounce( ent, &tr, velocity );
		return;
	}
	gentity_t *hit = &g_entities[tr.entityNum];
	if ( bs->action.kind == Q1_LEAP && !(bs->action.cursor & Q1_LEAP_SPENT) &&
	     hit->takedamage && !G_SameSquad( ent, hit ) &&
	     level.time > bs->bbInt[BB_Q1_ATTACK_READY] && VectorLength( velocity ) > a->impactSpeed ) {
		bs->action.cursor |= Q1_LEAP_SPENT;
		if ( !Q1_Combat( ent )->leap.landPose ) bs->bbInt[BB_Q1_ATTACK_READY] = level.time + 500;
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
		// dog.qc and fiend.qc. A lip can stop the hull without supporting
		// its feet. Only the still-owned leap may wind up another jump.
		if ( bs->action.kind == Q1_LEAP ) {
			bs->nextThink = level.time + Q1_AI_TICK_MS;
			if ( !tr.startsolid && !Q1_Supported( ent, ent->r.currentOrigin, NULL ) ) {
				bs->action.cursor = 0;
				ent->s.origin2[WIRED_LEAP_AT] = 0;
				return;
			}
			// Fiends resume at leap11 one tick after contact. Clear both
			// flight flags so this grounded recovery can also be saved.
			if ( Q1_Combat( ent )->leap.landPose ) {
				bs->action.cursor = Q1_Combat( ent )->leap.landPose - 1;
				return;
			}
			wired_action_finish( &bs->action, &q1AttackOps, ent, ACTION_SUCCEEDED );
		}
	}
}

static qboolean Q1_IsAttack( int kind ) {
	return (kind >= Q1_SHOTGUN && kind <= Q1_LEAP) || (kind >= Q1_SWING && kind < Q1_ATTACK_COUNT);
}

static void Q1_RestoreAttack( gentity_t *ent ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_action_t *action = &bs->action;
	if ( !action->kind ) return;
	int version = action->kind & ~WIRED_ACTION_ID_MASK;
	if ( action->kind & WIRED_ACTION_EXTENDED ) {
		action->kind &= ~WIRED_ACTION_EXTENDED;
		version = action->kind > WIRED_ACTION_ID_MASK ? WIRED_ACTION_VERSION : -1;
	} else {
		action->kind &= WIRED_ACTION_ID_MASK;
	}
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
	     !Q1_IsAttack( action->kind ) || !monsterCharacters[ent->s.number] ||
	     !Q1_Combat( ent )->attacks[action->kind].count ||
	     (action->cursor & Q1_FRAME_MASK) > Q1_Combat( ent )->attacks[action->kind].count ||
	     launched != airborne || (launched && action->kind != Q1_LEAP) ||
	     (!launched && (action->cursor & Q1_LEAP_SPENT)) ) {
		*action = (wired_action_t){0};
		ent->s.time2 = ent->s.constantLight = ent->s.otherEntityNum2 = 0;
	}
}

static qboolean Q1_SupportsAttack( void *actor, byte kind ) {
	gentity_t *ent = actor;
	return Q1_IsAttack( kind ) &&
	       Q1_Combat( ent )->attacks[kind].count > 0;
}

static void Q1_BeginAttack( void *actor ) {
	gentity_t *ent = actor;
	int kind = ent->behaviorState->action.kind;
	if ( kind == Q1_LEAP && Q1_Combat( ent )->leap.landPose && Q1_Combat( ent )->sound )
		G_Sound( ent, CHAN_VOICE, Q1_Combat( ent )->sound );
	if ( kind >= Q1_SLICE && kind <= Q1_COMBO ) Q1_MeleeCycle( qtrue )->count = (kind - Q1_SLICE + 1) % 3;
	if ( kind == Q1_RUSH )
		ent->behaviorState->bbInt[BB_Q1_ATTACK_READY] = level.time + Q1_Combat( ent )->rushCooldown;
	Behavior_StopNav( ent );
	Behavior_Transition( ent, ent->behaviorState, BSTATE_BATTLE, "attack" );
	ent->s.origin2[WIRED_SHOT_AT] = 0;
	ent->s.legsAnim = ((ent->s.legsAnim & ANIM_TOGGLEBIT) ^ ANIM_TOGGLEBIT) | MANIM_ATTACK;
	ent->s.time2 = 0;
}

static void Q1_EndAttack( void *actor, wired_action_result_t result ) {
	gentity_t *ent = actor;
	ent->s.otherEntityNum2 = 0;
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

// hknight.qc magicc fires a fresh aimed spike on each of the last six ticks.
static void Q1_FireSpike( gentity_t *ent, gentity_t *enemy, int frame ) {
	const q1Combat_t *c = Q1_Combat( ent );
	const q1AttackDef_t *a = &c->attacks[Q1_VOLLEY];
	vec3_t dir, angles, start;
	VectorSubtract( enemy->r.currentOrigin, ent->r.currentOrigin, dir );
	vectoangles( dir, angles );
	angles[YAW] += (c->minOffset + frame - c->firstSpike) * c->yawStep;
	AngleVectors( angles, dir, NULL, NULL );
	VectorMA( ent->r.currentOrigin, 20, dir, start );
	start[2] += (ent->r.mins[2] + ent->r.maxs[2]) * 0.5f;
	dir[2] += (Q1_Roll() - 0.5f) * a->spread;
	gentity_t *bolt = fire_q1_spike( ent, start, dir, a->damage, a->forward );
	bolt->s.modelindex = c->missileModel;
	bolt->noise_index = c->impactSound;
	bolt->s.constantLight = 255 | (128 << 8) | (32 << 16) | (16 << 24);
	if ( c->missileSound ) G_Sound( ent, CHAN_WEAPON, c->missileSound );
	ent->behaviorState->bbInt[BB_LAST_ATTACK] = level.time;
}

// scrag.qc Wiz_StartFast creates two independent timers. The launch
// points stay fixed through a flinch, but each shot samples its own aim.
void wired_q1_fast_fire( gentity_t *timer ) {
	gentity_t *ent = timer->parent, *enemy = timer->enemy;
	if ( ent && ent->inuse && ent->health > 0 && ent->behaviorState &&
	     Q1_Combat( ent )->attacks[Q1_FAST].count && Behavior_Q1Player( ent, enemy ) ) {
		const q1Combat_t *c = Q1_Combat( ent );
		const q1AttackDef_t *a = &c->attacks[Q1_FAST];
		vec3_t dir;
		VectorMA( enemy->r.currentOrigin, -a->spread, timer->movedir, dir );
		VectorSubtract( dir, timer->r.currentOrigin, dir );
		gentity_t *bolt = fire_q1_spike( ent, timer->r.currentOrigin, dir, a->damage, a->forward );
		bolt->classname = "q1_wizard_spike";
		bolt->s.modelindex = c->missileModel;
		bolt->s.pos.trTime = level.time;
		VectorScale( dir, a->forward, bolt->s.pos.trDelta );
		bolt->noise_index = c->impactSound;
		if ( c->missileSound ) G_Sound( timer, CHAN_WEAPON, c->missileSound );
		ent->behaviorState->bbInt[BB_LAST_ATTACK] = level.time;
		ent->s.constantLight = 100 | (255 << 8) | (120 << 16) | (32 << 24);
	}
	G_FreeEntity( timer );
}

static void Q1_StartFast( gentity_t *ent, gentity_t *enemy, const q1Combat_t *c ) {
	vec3_t forward, right, base;
	AngleVectors( ent->r.currentAngles, forward, right, NULL );
	VectorMA( ent->r.currentOrigin, c->burst.reach, forward, base );
	base[2] += c->burst.height;
	if ( c->missileSound ) G_Sound( ent, CHAN_WEAPON, c->missileSound );
	for ( int side = -1; side <= 1; side += 2 ) {
		gentity_t *timer = G_Spawn();
		vec3_t point;
		timer->classname = "q1_wizard_cast";
		timer->r.svFlags = SVF_NOCLIENT;
		timer->parent = ent;
		timer->enemy = enemy;
		VectorScale( right, side, timer->movedir );
		VectorMA( base, c->attacks[Q1_FAST].side, timer->movedir, point );
		G_SetOrigin( timer, point );
		timer->think = wired_q1_fast_fire;
		timer->nextthink = level.time + (side < 0 ? c->burst.leftMs : c->burst.rightMs);
	}
}

// CastLightning aims anew for every pulse. The world clips the visible beam,
// while three parallel traces can hit distinct actors across its width.
static void wired_q1_fire_homing( gentity_t *ent, gentity_t *enemy, const q1Combat_t *combat,
                                  const q1AttackDef_t *a ) {
	// ShalMissile measures distance between origins before raising the aim and muzzle.
	vec3_t dir, muzzle;
	VectorSubtract( enemy->r.currentOrigin, ent->r.currentOrigin, dir );
	int delay = (int)(VectorLength( dir ) * combat->homing.delayPerUnit);
	dir[2] += combat->burst.height;
	VectorCopy( ent->r.currentOrigin, muzzle );
	muzzle[2] += combat->burst.height;
	gentity_t *bolt = wired_launch_q1_missile( ent, muzzle, dir, a->forward );
	bolt->classname = "vore_ball";
	bolt->s.pType = PROJ_VORE;
	bolt->s.modelindex = combat->missileModel;
	bolt->s.apos.trType = TR_LINEAR;
	bolt->s.apos.trTime = level.time;
	VectorSet( bolt->s.apos.trDelta, combat->homing.spin, combat->homing.spin, combat->homing.spin );
	bolt->enemy = enemy;
	bolt->speed = combat->homing.speed;
	bolt->wait = combat->homing.interval;
	bolt->movedir[2] = combat->burst.height;
	bolt->think = wired_q1_home;
	bolt->nextthink = level.time + MAX( delay, combat->homing.minDelay );
	bolt->damage = combat->homing.zombieDamage;
	bolt->splashDamage = a->damage;
	bolt->splashRadius = 2 * a->damage;
	bolt->splashMethodOfDeath = MOD_ROCKET_SPLASH;
	bolt->noise_index = combat->impactSound;
	if ( combat->missileSound ) G_Sound( ent, CHAN_WEAPON, combat->missileSound );
}

static void Q1_CastLightning( gentity_t *ent, gentity_t *enemy, const q1AttackDef_t *a ) {
	vec3_t start, dir, end, side, from, to;
	trace_t tr;
	VectorCopy( ent->r.currentOrigin, start );
	start[2] += a->up;
	VectorSubtract( enemy->r.currentOrigin, start, dir );
	dir[2] += 16;
	VectorNormalize( dir );
	VectorMA( ent->r.currentOrigin, a->range, dir, end );
	trap_Trace( &tr, start, NULL, NULL, end, ent->s.number, MASK_SOLID );
	VectorCopy( tr.endpos, end );
	gentity_t *beam = G_TempEntity( end, EV_LIGHTNINGBOLT );
	VectorCopy( start, beam->s.origin2 );
	beam->s.otherEntityNum = ent->s.number;
	ent->behaviorState->bbInt[BB_LAST_ATTACK] = level.time;
	VectorSet( side, -dir[1], dir[0], 0 );
	VectorNormalize( side );
	int hits[3];
	for ( int i = 0; i < 3; ++i ) {
		float offset = i == 0 ? 0 : i == 1 ? a->side : -a->side;
		VectorMA( start, offset, side, from );
		VectorMA( end, offset, side, to );
		trap_Trace( &tr, from, NULL, NULL, to, ent->s.number, MASK_SHOT );
		hits[i] = tr.entityNum;
		if ( tr.startsolid || tr.entityNum >= ENTITYNUM_WORLD ||
		     (i && hits[i] == hits[0]) || (i == 2 && hits[i] == hits[1]) ) continue;
		gentity_t *victim = &g_entities[tr.entityNum];
		if ( victim->takedamage && (!ent->squad || victim->squad != ent->squad) )
			G_Damage( victim, ent, ent, NULL, tr.endpos, a->damage, 0, MOD_LIGHTNING );
	}
}

static wired_action_result_t Q1_AdvanceAttack( void *actor ) {
	gentity_t *ent = actor;
	gentity_t *enemy = Behavior_EnemyEnt( ent->behaviorState );
	if ( !enemy ) return ACTION_CANCELLED;
	behaviorState_t *bs = ent->behaviorState;
	wired_action_t *action = &bs->action;
	const q1Combat_t *combat = Q1_Combat( ent );
	const q1AttackDef_t *a = &combat->attacks[action->kind];
	int frame = action->cursor & Q1_FRAME_MASK;
	qboolean bouncing = action->kind == Q1_LEAP && combat->leap.bounce;
	if ( bouncing && frame == a->count ) {
		frame = combat->leap.launch;
		action->cursor = frame;
	}
	qboolean fiendLeap = action->kind == Q1_LEAP && combat->leap.landPose;
	if ( fiendLeap && frame == combat->leap.landPose - 1 && ent->s.pos.trType == TR_GRAVITY ) {
		// The leap10 timeout expired without floor contact. Wind up again
		// while preserving the flight flags until the new launch.
		action->cursor &= ~Q1_FRAME_MASK;
		frame = 0;
	}
	if ( frame >= a->count )
		return ent->s.pos.trType == TR_GRAVITY ? ACTION_RUNNING : ACTION_SUCCEEDED;
	int step = a->offset + frame;
	// Consume before dispatch. Damage may synchronously run death scripts.
	action->cursor++;
	ent->s.time2 = (ent->s.time2 ? ent->s.frame : a->first) + 1;
	ent->s.frame = a->first + frame;
	if ( fiendLeap && frame == combat->leap.landPose - 2 ) {
		bs->nextThink = level.time + combat->leap.retryMs;
		// Hold leap10 instead of blending to a landing before contact.
		ent->s.torsoAnim = frame;
	}
	if ( bouncing ) {
		ent->s.frame = a->first + combat->burst.pose[frame];
		ent->s.torsoAnim = combat->burst.pose[frame + 1 < a->count ? frame + 1 : combat->leap.launch];
	} else if ( action->kind == Q1_FAST || action->kind == Q1_LASER ) {
		ent->s.frame = a->first + combat->burst.pose[frame];
		ent->s.torsoAnim = combat->burst.pose[MIN(frame + 1, a->count - 1)];
	}
	ent->s.time = level.time;
	ent->s.otherEntityNum2 = 0;
	ent->s.constantLight = 0;
	if ( Behavior_CanSeeEnemy( ent, enemy ) ) {
		wired_record_sight( ent, enemy );
		if ( combat->face[step] ) Behavior_FaceEnemy( ent, enemy );
	}
	int event = combat->event[step];
	// attb13 occupies two ticks. Keep interpolation away from unused attb14.
	if ( event == Q1_FLESH_REPEAT ) --ent->s.frame;
	if ( event == Q1_FLESH_REPEAT || (frame + 1 < a->count && combat->event[step + 1] == Q1_FLESH_REPEAT) )
		ent->s.time += Q1_AI_TICK_MS;
	qboolean sawing = event == Q1_SAW_HIT || event == Q1_SAW_PAUSE;
	qboolean canSaw = sawing && CanDamage( enemy, ent->r.currentOrigin );
	qboolean claw = action->kind == Q1_CLAW_R || action->kind == Q1_CLAW_L;
	qboolean slash = action->kind == Q1_SWING && a->bonus > 0;
	qboolean lunge = canSaw || ((claw || slash) && event == Q1_STRIKE);
	float distance = combat->charge[step] + (lunge ? a->forward : 0);
	if ( distance > 0 ) {
		vec3_t dir, right;
		float yaw = ent->r.currentAngles[YAW];
		AngleVectors( ent->r.currentAngles, dir, right, NULL );
		if ( combat->face[step] == Q1_CHARGE_SIDE ) {
			// fight.qc ai_charge_side aims left of the opponent, keeping the blade facing them.
			VectorSubtract( enemy->r.currentOrigin, ent->r.currentOrigin, dir );
			VectorMA( dir, -a->side, right, dir );
			dir[2] = 0;
			VectorNormalize( dir );
		}
		ent->s.pos.trTime = level.time;
		ent->s.pos.trDuration = Q1_AI_TICK_MS;
		ent->navLegEnd = level.time + Q1_AI_TICK_MS;
		if ( Q1_WalkStep( ent, dir, distance ) ||
		     (lunge && combat->charge[step] > 0 && Q1_WalkStep( ent, dir, combat->charge[step] )) ) {
			if ( combat->face[step] == Q1_CHARGE_SIDE )
				ent->s.angles[YAW] = ent->r.currentAngles[YAW] = ent->s.apos.trBase[YAW] = yaw;
			trap_LinkEntity( ent );
		}
	}
	switch ( event ) {
	case Q1_FAST_START:
		Q1_StartFast( ent, enemy, combat );
		break;
	case Q1_RECOVER:
		bs->bbInt[BB_Q1_ATTACK_READY] = level.time + combat->volleyCooldown;
		break;
	case Q1_FLESH_REPEAT:
	case Q1_FLESH: {
		if ( ent->squad && !Q1_ClearShot( ent, enemy ) ) return ACTION_CANCELLED;
		int n = action->kind - Q1_FLESH_A;
		if ( n < 0 || n >= ARRAY_LEN(combat->flesh) ) return ACTION_CANCELLED;
		vec3_t forward, right, start, dir;
		AngleVectors( ent->r.currentAngles, forward, right, NULL );
		VectorMA( ent->r.currentOrigin, -combat->flesh[n].back, forward, start );
		VectorMA( start, -combat->flesh[n].left, right, start );
		start[2] += combat->flesh[n].height;
		VectorSubtract( enemy->r.currentOrigin, start, dir );
		gentity_t *bolt = fire_q1_spike( ent, start, dir, a->damage, a->forward );
		bolt->classname = "q1_zombie_grenade";
		bolt->s.pType = PROJ_NONE;
		bolt->methodOfDeath = MOD_UNKNOWN; // Direct flesh hit, no explosive resistance.
		bolt->s.modelindex = combat->flesh[n].model;
		bolt->s.pos.trType = TR_GRAVITY;
		bolt->s.pos.trTime = bolt->s.apos.trTime = level.time;
		VectorScale( dir, a->forward, bolt->s.pos.trDelta );
		bolt->s.pos.trDelta[2] = a->up;
		bolt->s.apos.trType = TR_LINEAR;
		VectorSet( bolt->s.apos.trDelta, 3000, 1000, 2000 );
		bolt->nextthink = level.time + combat->flesh[n].lifetime;
		bolt->noise_index = combat->impactSound;
		bolt->soundPos1 = combat->missSound;
		if ( combat->missileSound ) G_Sound( ent, CHAN_WEAPON, combat->missileSound );
		bs->bbInt[BB_LAST_ATTACK] = level.time;
		break;
	}
	case Q1_WINDUP:
		if ( action->kind == Q1_HOMING ) {
			if ( combat->sound ) G_Sound( ent, CHAN_VOICE, combat->sound );
		} else if ( combat->missileSound ) G_Sound( ent, CHAN_WEAPON, combat->missileSound );
		break;
	case Q1_CHARGE:
		ent->s.torsoAnim = 0;
		ent->s.time += combat->chargePause;
		bs->nextThink += combat->chargePause;
		// fall through
	case Q1_GLOW:
		// Creature attachment follows the body transform without a child
		// entity that could outlive an interrupt or a campaign reload.
		ent->s.otherEntityNum2 = combat->missileModel;
		if ( event == Q1_GLOW ) ++ent->s.torsoAnim;
		ent->s.constantLight = 160 | (200 << 8) | (255 << 16) | (48 << 24);
		break;
	case Q1_DISCHARGE:
	case Q1_BOLT:
		if ( ent->squad && !Q1_ClearShot( ent, enemy ) ) return ACTION_CANCELLED;
		if ( event == Q1_DISCHARGE ) {
			// Advance to the next authored pulse, skipping unused MDL poses.
			while ( action->cursor < a->count && !combat->event[a->offset + action->cursor] )
				++action->cursor;
			if ( action->cursor > frame + 1 ) ent->s.time += Q1_AI_TICK_MS;
			if ( combat->thunderSound ) G_Sound( ent, CHAN_WEAPON, combat->thunderSound );
		}
		ent->s.constantLight = 200 | (220 << 8) | (255 << 16) | (64 << 24);
		Q1_CastLightning( ent, enemy, a );
		break;
	case Q1_HOLD:
		// Keep the same pose until interpolation resumes on the next tick.
		ent->s.time += Q1_AI_TICK_MS;
		bs->nextThink += Q1_AI_TICK_MS;
		break;
	case Q1_THROW: {
		if ( ent->squad && !Q1_ClearShot( ent, enemy ) ) return ACTION_CANCELLED;
		vec3_t dir;
		VectorSubtract( enemy->r.currentOrigin, ent->r.currentOrigin, dir );
		gentity_t *bolt = fire_grenade( ent, ent->r.currentOrigin, dir, combat->grenadeFuse, qtrue );
		bolt->classname = "q1_ogre_grenade";
		bolt->damage = 0; // GrenadeTouch applies radius damage exactly once.
		bolt->splashDamage = a->damage;
		bolt->splashRadius = 2 * a->damage;
		bolt->noise_index = combat->impactSound;
		bolt->s.pos.trTime = level.time;
		VectorScale( dir, a->forward, bolt->s.pos.trDelta );
		bolt->s.pos.trDelta[2] = a->up;
		VectorSet( bolt->s.apos.trDelta, 300, 300, 300 );
		bs->bbInt[BB_LAST_ATTACK] = level.time;
		ent->s.origin2[WIRED_SHOT_AT] = level.time;
		ent->s.constantLight = 255 | (180 << 8) | (80 << 16) | (32 << 24);
		if ( combat->missileSound ) G_Sound( ent, CHAN_WEAPON, combat->missileSound );
		break;
	}
	case Q1_HOME_SHOT:
	case Q1_LASER_SHOT:
	case Q1_FIRE:
		if ( (ent->squad || bs->reaction.mode == WI_RAGE) && !Q1_ClearShot( ent, enemy ) ) return ACTION_CANCELLED;
		bs->bbInt[BB_LAST_ATTACK] = level.time;
		ent->s.origin2[WIRED_SHOT_AT] = level.time;
		ent->s.constantLight = 255 | (180 << 8) | (80 << 16) | (32 << 24);
		if ( event == Q1_HOME_SHOT ) {
			wired_q1_fire_homing( ent, enemy, combat, a );
		} else if ( event == Q1_LASER_SHOT ) {
			// enforcer_fire offsets the muzzle, but aims from the body.
			vec3_t forward, right, muzzle, dir;
			AngleVectors( ent->r.currentAngles, forward, right, NULL );
			VectorMA( ent->r.currentOrigin, combat->burst.reach, forward, muzzle );
			VectorMA( muzzle, a->side, right, muzzle );
			muzzle[2] += combat->burst.height;
			VectorSubtract( enemy->r.currentOrigin, ent->r.currentOrigin, dir );
			gentity_t *bolt = wired_launch_q1_laser( ent, muzzle, dir, a->forward, a->damage,
			                                         combat->burst.lifetime );
			bolt->s.modelindex = combat->missileModel;
			bolt->s.constantLight = 255 | (220 << 8) | (150 << 16) | (50 << 24);
			bolt->noise_index = combat->impactSound;
			if ( combat->missileSound ) G_Sound( ent, CHAN_WEAPON, combat->missileSound );
		} else {
			if ( combat->sound ) G_Sound( ent, CHAN_WEAPON, combat->sound );
			Q1_FireShotgun( ent, enemy, a );
		}
		break;
	case Q1_CHECK_REFIRE:
		// subs.qc:435-454. Q1 Nightmare (3) maps to g_skill 5.
		if ( bs->difficultySkill == 5 && !(action->cursor & Q1_REFIRE_PASS) && Q1_ClearShot( ent, enemy ) ) {
			action->cursor = Q1_REFIRE_PASS;
		}
		break;
	case Q1_SPIKE:
		if ( ent->squad && !Q1_ClearShot( ent, enemy ) ) return ACTION_CANCELLED;
		Q1_FireSpike( ent, enemy, frame );
		break;
	case Q1_SWING_SOUND:
	case Q1_RANDOM_SWING: {
		int sound = action->kind == Q1_CLAW_L ? combat->alternateSound : combat->sound;
		if ( combat->event[step] == Q1_RANDOM_SWING && combat->alternateSound && Q1_Roll() > 0.5f )
			sound = combat->alternateSound;
		if ( sound ) G_Sound( ent, (claw || action->kind == Q1_POUND) ? CHAN_VOICE : CHAN_WEAPON, sound );
		break;
	}
	case Q1_SAW_HIT:
	case Q1_SAW_PAUSE:
		if ( action->kind == Q1_SAW ) {
			float yaw = ent->r.currentAngles[YAW] + Q1_Roll() * combat->sawYaw;
			ent->s.angles[YAW] = ent->r.currentAngles[YAW] = ent->s.apos.trBase[YAW] = yaw;
		}
		if ( event == Q1_SAW_PAUSE ) bs->nextThink += (int)(Q1_Roll() * combat->sawPause);
		if ( !canSaw ) break;
		// fall through
	case Q1_STRIKE:
	case Q1_BITE_HIT:
		bs->bbInt[BB_LAST_ATTACK] = level.time;
		if ( event == Q1_BITE_HIT && ent->navMovement != NAVMOVE_SWIM && combat->sound ) G_Sound( ent, CHAN_VOICE, combat->sound );
		// Quake measures reach after the chainsaw or claw lunge. Our hull sweep
		// commits its endpoint now and interpolates there over the tick.
		vec3_t contact;
		VectorCopy( ent->r.currentOrigin, contact );
		if ( lunge && ent->s.pos.trType == TR_LINEAR_STOP )
			BG_EvaluateTrajectory( &ent->s.pos, ent->navLegEnd, contact );
		if ( Distance( contact, enemy->r.currentOrigin ) <= a->range &&
		     (canSaw || CanDamage( enemy, contact )) ) {
			if ( event == Q1_BITE_HIT && ent->navMovement == NAVMOVE_SWIM && combat->sound )
				G_Sound( ent, CHAN_VOICE, combat->sound );
			float damage = slash ? a->damage + a->bonus * Q1_Roll() : 0;
			if ( slash ) {
				if ( combat->impactSound ) G_Sound( ent, CHAN_WEAPON, combat->impactSound );
				// fiend.qc sends the two hits in opposite directions.
				vec3_t forward, right, origin;
				AngleVectors( ent->r.currentAngles, forward, right, NULL );
				VectorMA( contact, 16, forward, origin );
				gentity_t *spray = G_TempEntity( origin, EV_Q1_MEAT_SPRAY );
				spray->s.modelindex = combat->sprayModel;
				VectorScale( right, frame == combat->firstSlash ? a->side : -a->side, spray->s.origin2 );
			}
			for ( int i = 0; i < a->rolls; ++i ) damage += a->damage * Q1_Roll();
			if ( (claw || action->kind == Q1_POUND) && combat->impactSound )
				G_Sound( ent, CHAN_VOICE, combat->impactSound );
			G_Damage( enemy, ent, ent, NULL, NULL, MAX(1, (int)damage), 0, MOD_GAUNTLET );
		}
		break;
	case Q1_LAUNCH:
		if ( action->cursor & Q1_LEAP_LAUNCHED ) {
			if ( !fiendLeap && !bouncing ) break;
			action->cursor &= Q1_FRAME_MASK;
		}
		bs->bbInt[BB_LAST_ATTACK] = level.time;
		Q1_Launch( ent, a );
		if ( ent->s.pos.trType != TR_GRAVITY ) return ACTION_CANCELLED;
		break;
	}
	if ( claw && action->cursor == a->count && Q1_Roll() < 0.5f ) {
		action->kind = action->kind == Q1_CLAW_R ? Q1_CLAW_L : Q1_CLAW_R;
		action->cursor = 0;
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
	if ( !walker || ent->health <= 0 || !Q1_IsAttack( action->kind ) ||
	     !Q1_Combat( ent )->attacks[action->kind].count || !Behavior_Q1Player( ent, Behavior_EnemyEnt( bs ) ) ||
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
	if ( kind == Q1_FLESH_A && (!action->kind || moving) ) {
		float roll = Q1_Roll();
		kind = roll < 0.3f ? Q1_FLESH_A : roll < 0.6f ? Q1_FLESH_B : Q1_FLESH_C;
	}
	if ( kind == Q1_POUND && (!action->kind || moving) && ent->health != Q1_Walker( ent )->maxHealth ) {
		float roll = Q1_Roll();
		kind = roll > 0.6f ? Q1_POUND : roll > 0.3f ? Q1_CLAW_R : Q1_CLAW_L;
	}
	if ( moving ) Behavior_StopNav( ent );
	return wired_action_run( action, &q1AttackOps, ent, kind,
	                         ent->behaviorState->enemy + Q1_TARGET_BASE ) == ACTION_RUNNING;
}

// CheckForCharge is called by run1, after ordinary attack selection.
static qboolean Q1_TryRush( gentity_t *ent, gentity_t *enemy ) {
	const q1Combat_t *c = Q1_Combat( ent );
	const q1AttackDef_t *rush = &c->attacks[Q1_RUSH];
	behaviorState_t *bs = ent->behaviorState;
	if ( !rush->count || !enemy || bs->scripted || bs->reaction.mode ||
	     (bs->state != BSTATE_HUNT && bs->state != BSTATE_BATTLE) ||
	     (ent->s.legsAnim & ~ANIM_TOGGLEBIT) != MANIM_RUN ||
	     level.time < bs->bbInt[BB_Q1_ATTACK_READY] ) return qfalse;
	const q1Gait_t *run = &Q1_Walker( ent )->run;
	if ( ent->s.time2 && ent->s.frame != run->first + run->count - 1 ) return qfalse;
	if ( fabsf( ent->r.currentOrigin[2] - enemy->r.currentOrigin[2] ) > c->maxRise ||
	     Distance( ent->r.currentOrigin, enemy->r.currentOrigin ) < rush->minRange ||
	     !Q1_ClearShot( ent, enemy ) ) return qfalse;
	return Q1_AttackFrame( ent, enemy, Q1_RUSH );
}
