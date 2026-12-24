// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1996-2022 id Software LLC
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Base quakec/monsters/chthon.qc. The entity owns its phase, cursor and
// callbacks so saving during a shock does not restart either clock.
void Q3_ReturnToPos1( gentity_t *ent );

enum { CHTHON_ASLEEP, CHTHON_RISE, CHTHON_IDLE, CHTHON_ATTACK,
       CHTHON_SHOCK_A, CHTHON_SHOCK_B, CHTHON_SHOCK_C, CHTHON_DEATH };
static const char *const wired_chthon_chains[] = {
	"", "rise", "idle", "attack", "shocka", "shockb", "shockc", "death"
};

static int wired_chthon_number( const char *field ) {
	char key[128], value[32];
	Com_sprintf( key, sizeof(key), "char:boss:%s", field );
	return trap_GetValue( value, sizeof(value), key ) ? atoi( value ) : 0;
}

static void wired_chthon_sound( gentity_t *boss, int channel, const char *slot ) {
	char sound[MAX_QPATH];
	if ( trap_GetValue( sound, sizeof(sound), va("char:boss:sounds.%s", slot) ) && sound[0] )
		G_Sound( boss, channel, G_SoundIndex( sound ) );
}

static qboolean wired_chthon_target( gentity_t *ent ) {
	return ent && ent->inuse && ent->client && ent->health > 0 &&
	       ent->client->sess.sessionTeam != TEAM_SPECTATOR;
}

static void wired_chthon_face( gentity_t *boss ) {
	if ( !wired_chthon_target( boss->enemy ) || wired_rng_float01( G_RNG_WORLD ) < 0.02f ) {
		int start = boss->enemy ? boss->enemy->s.number + 1 : 0;
		for ( int i = 0; i < level.maxclients; ++i ) {
			gentity_t *candidate = &g_entities[(start + i) % level.maxclients];
			if ( wired_chthon_target( candidate ) ) {
				boss->enemy = candidate;
				break;
			}
		}
	}
	if ( !wired_chthon_target( boss->enemy ) ) return;
	vec3_t dir;
	VectorSubtract( boss->enemy->r.currentOrigin, boss->r.currentOrigin, dir );
	float yaw = boss->r.currentAngles[YAW];
	yaw += Com_Clamp( -20, 20, AngleSubtract( vectoyaw( dir ), yaw ) );
	boss->s.angles[YAW] = boss->r.currentAngles[YAW] = boss->s.apos.trBase[YAW] = yaw;
}

static void wired_chthon_throw( gentity_t *boss, int hand ) {
	gentity_t *enemy = boss->enemy;
	if ( !enemy || !enemy->inuse || !enemy->client ) return;
	vec3_t dir, angles, forward, right, start;
	VectorSubtract( enemy->r.currentOrigin, boss->r.currentOrigin, dir );
	vectoangles( dir, angles );
	// QuakeC vectoangles returns positive elevation, opposite to Q3 pitch.
	angles[PITCH] = -angles[PITCH];
	AngleVectors( angles, forward, right, NULL );
	VectorMA( boss->r.currentOrigin, wired_chthon_number("attacks.1.reach"), forward, start );
	VectorMA( start, hand * wired_chthon_number("attacks.1.side"), right, start );
	start[2] += wired_chthon_number("attacks.1.height");
	int speed = wired_chthon_number("attacks.1.forward");
	if ( !speed ) return;
	VectorSubtract( enemy->r.currentOrigin, start, dir );
	if ( G_Q1Skill() > 1 ) {
		float time = VectorLength( dir ) / speed;
		for ( int i = 0; i < 2; ++i ) dir[i] += time * enemy->client->ps.velocity[i];
	}
	gentity_t *bolt = wired_launch_q1_missile( boss, start, dir, speed );
	bolt->classname = "chthon_lavaball";
	bolt->s.pType = PROJ_CHTHON;
	bolt->s.modelindex = boss->model2 ? G_ModelIndex( boss->model2 ) : 0;
	char impact[MAX_QPATH];
	if ( trap_GetValue( impact, sizeof(impact), "char:boss:sounds.impact" ) && impact[0] )
		bolt->noise_index = G_SoundIndex( impact );
	bolt->s.apos.trType = TR_LINEAR;
	bolt->s.apos.trTime = level.time;
	vectoangles( dir, bolt->s.apos.trBase );
	VectorSet( bolt->s.apos.trDelta, 200, 100, 300 );
	bolt->damage = wired_chthon_number("attacks.1.damage");
	bolt->count = wired_chthon_number("attacks.1.bonus");
	bolt->splashDamage = wired_chthon_number("attacks.1.splash");
	bolt->splashRadius = 2 * bolt->splashDamage;
	bolt->think = G_FreeEntity;
	bolt->nextthink = level.time + wired_chthon_number("attacks.1.fuse_ms");
	wired_chthon_sound( boss, CHAN_WEAPON, "missile" );
}

static void wired_chthon_splash( gentity_t *boss ) {
	gentity_t *fx = G_TempEntity( boss->r.currentOrigin, EV_MISSILE_MISS );
	fx->s.pType = PROJ_LAVA_SPLASH;
}

static void wired_chthon_tick( gentity_t *boss ) {
	if ( boss->count <= CHTHON_ASLEEP || boss->count >= ARRAY_LEN(wired_chthon_chains) ) return;
	const char *chain = wired_chthon_chains[boss->count];
	char value[32];
	if ( boss->timestamp >= wired_chthon_number( va("chains.%s.count", chain) ) ) {
		if ( !trap_GetValue( value, sizeof(value), va("char:boss:chains.%s.next", chain) ) ) return;
		for ( int i = 1; i < ARRAY_LEN(wired_chthon_chains); ++i )
			if ( !strcmp( value, wired_chthon_chains[i] ) ) boss->count = i;
		boss->timestamp = 0;
	}
	if ( boss->count == CHTHON_IDLE && !boss->timestamp && wired_chthon_target( boss->enemy ) )
		boss->count = CHTHON_ATTACK;
	chain = wired_chthon_chains[boss->count];
	int step = ++boss->timestamp;
	int pose = wired_chthon_number( va("chains.%s.%d.pose", chain, step) );
	int frame = wired_chthon_number( va("chains.%s.first", chain) ) + (pose ? pose : step) - 1;
	boss->s.time2 = (step == 1 ? frame : boss->s.frame) + 1;
	boss->s.frame = frame;
	boss->s.time = level.time;
	boss->s.legsAnim = boss->count == CHTHON_DEATH ? MANIM_DEATH :
	                   boss->count >= CHTHON_SHOCK_A ? MANIM_PAIN :
	                   boss->count == CHTHON_ATTACK ? MANIM_ATTACK : MANIM_STAND;
	boss->think = wired_chthon_tick;
	boss->nextthink = level.time + 100;
	if ( trap_GetValue( value, sizeof(value), va("char:boss:chains.%s.%d.ai", chain, step) ) &&
	     !strcmp( value, "face" ) ) wired_chthon_face( boss );
	if ( !trap_GetValue( value, sizeof(value), va("char:boss:chains.%s.%d.event", chain, step) ) ) return;
	if ( !strcmp( value, "right" ) || !strcmp( value, "left" ) ) {
		wired_chthon_throw( boss, value[0] == 'r' ? 1 : -1 );
		if ( !wired_chthon_target( boss->enemy ) ) {
			boss->count = CHTHON_IDLE;
			boss->timestamp = 0;
			wired_chthon_tick( boss );
		}
	} else if ( !strcmp( value, "finish" ) ) {
		level.numMonstersKilled++;
		G_UseTargets( boss, boss->activator );
		if ( boss->inuse ) G_FreeEntity( boss );
	} else if ( !strcmp( value, "sink" ) ) {
		wired_chthon_sound( boss, CHAN_BODY, "rise" );
		wired_chthon_splash( boss );
	} else {
		wired_chthon_sound( boss, step == 1 && boss->count == CHTHON_RISE ? CHAN_WEAPON : CHAN_VOICE, value );
	}
}

static void wired_chthon_awake( gentity_t *boss, gentity_t *other, gentity_t *activator ) {
	char model[MAX_QPATH];
	boss->use = NULL;
	boss->r.svFlags &= ~SVF_NOCLIENT;
	boss->r.contents = CONTENTS_BODY;
	boss->health = G_Q1Skill() == 0 ? 1 : wired_chthon_number("stats.health");
	boss->enemy = boss->activator = activator;
	boss->count = CHTHON_RISE;
	boss->timestamp = 0;
	VectorCopy( boss->r.currentAngles, boss->s.apos.trBase );
	if ( trap_GetValue( model, sizeof(model), "char:boss:attacks.1.projectile" ) &&
	     trap_FS_FOpenFile( model, NULL, FS_READ ) > 0 ) boss->model2 = G_NewString( model );
	trap_LinkEntity( boss );
	wired_chthon_splash( boss );
	wired_chthon_tick( boss );
}

// The Q1 doors use START_OPEN. POS1 is raised and POS2 is lowered.
// Use their normal binary mover return path after the one-second pulse.
static void wired_electrode_fire( gentity_t *event ) {
	gentity_t *doors[2] = { event->enemy, event->target_ent };
	vec3_t ends[2], dir;
	if ( level.time >= event->timestamp ) {
		for ( int i = 0; i < 2; ++i )
			if ( doors[i] && doors[i]->inuse && doors[i]->moverState == MOVER_POS2 )
				Q3_ReturnToPos1( doors[i] );
		event->think = NULL;
		return;
	}
	for ( int i = 0; i < 2; ++i ) {
		gentity_t *door = doors[i];
		if ( !door || !door->inuse ) return;
		VectorAdd( door->r.absmin, door->r.absmax, ends[i] );
		VectorScale( ends[i], 0.5f, ends[i] );
		ends[i][2] = door->r.absmin[2] - 16;
	}
	VectorSubtract( ends[1], ends[0], dir );
	VectorNormalize( dir );
	VectorMA( ends[1], -100, dir, ends[1] );
	gentity_t *beam = G_TempEntity( ends[1], EV_LIGHTNINGBOLT );
	VectorCopy( ends[0], beam->s.origin2 );
	event->think = wired_electrode_fire;
	event->nextthink = MIN( level.time + 100, event->timestamp );
}

static void wired_electrode_use( gentity_t *event, gentity_t *other, gentity_t *activator ) {
	if ( event->think || event->timestamp > level.time ) return;
	gentity_t *doors[2], *door = NULL;
	for ( int i = 0; i < 2; ++i ) {
		do {
			door = G_Find( door, FOFS(target), "lightning" );
			if ( !door ) return;
		} while ( !G_ClassnameIs( door, "func_door" ) );
		doors[i] = door;
	}
	if ( doors[0]->moverState != doors[1]->moverState ||
	     (door->moverState != MOVER_POS1 && door->moverState != MOVER_POS2) ) return;
	doors[0]->nextthink = doors[1]->nextthink = 0;
	event->enemy = doors[0];
	event->target_ent = doors[1];
	event->timestamp = level.time + 1000;
	G_Sound( event, CHAN_VOICE, event->noise_index );
	wired_electrode_fire( event );

	gentity_t *boss = G_Find( NULL, FOFS(classname), "q1_monster_boss" );
	if ( !boss || !boss->count || boss->health <= 0 ) return;
	boss->enemy = activator;
	if ( door->moverState != MOVER_POS2 ) return;
	boss->activator = activator;
	wired_chthon_sound( boss, CHAN_VOICE, "pain" );
	--boss->health;
	boss->count = boss->health >= 2 ? CHTHON_SHOCK_A : boss->health ? CHTHON_SHOCK_B : CHTHON_SHOCK_C;
	boss->timestamp = 0;
	wired_chthon_tick( boss );
}

void SP_q1_event_lightning( gentity_t *ent ) {
	G_SetOrigin( ent, ent->s.origin );
	ent->noise_index = G_SoundIndex( "sound/misc/power.opus" );
	ent->use = wired_electrode_use;
}

static void wired_sigil_touch( gentity_t *self, gentity_t *other, trace_t *trace ) {
	if ( !other->client || other->health <= 0 || other->client->sess.sessionTeam == TEAM_SPECTATOR ) return;
	self->touch = NULL;
	self->r.contents = 0;
	int flags = g_q1ServerFlags.integer | (self->spawnflags & WIRED_Q1_SIGILS);
	trap_Cvar_Set( "g_q1ServerFlags", va( "%d", flags ) );
	trap_Cvar_Update( &g_q1ServerFlags );
	G_Sound( other, CHAN_ITEM, self->noise_index );
	trap_SendServerCommand( other->s.number, "cp \"You got the rune!\"" );
	G_UseTargets( self, other );
	if ( self->inuse ) G_FreeEntity( self );
}

// Keep the pickup on revisits. Its targets may wake Chthon or unlock the exit.
void SP_q1_item_sigil( gentity_t *ent ) {
	if ( !(g_gameflags.integer & GF_CAMPAIGN) || !(ent->spawnflags & WIRED_Q1_SIGILS) ) {
		G_FreeEntity( ent );
		return;
	}
	G_SetOrigin( ent, ent->s.origin );
	VectorSet( ent->r.mins, -16, -16, -24 );
	VectorSet( ent->r.maxs, 16, 16, 32 );
	ent->s.eType = ET_GENERAL;
	ent->r.contents = CONTENTS_TRIGGER;
	ent->touch = wired_sigil_touch;
	ent->noise_index = G_SoundIndex( "sound/misc/runekey.opus" );
	for ( int i = 3; i >= 0; --i ) {
		if ( !(ent->spawnflags & (1 << i)) ) continue;
		// Only the first rune ships with the free campaign. Keep the
		// q3now designs independent of optional archive ordering.
		char *model = i ? va( "models/runes/rune%d.iqm", i + 1 ) : "progs/end1.mdl";
		if ( G_FileExists( model ) ) ent->s.modelindex = G_ModelIndex( model );
		break;
	}
	trap_LinkEntity( ent );
}
