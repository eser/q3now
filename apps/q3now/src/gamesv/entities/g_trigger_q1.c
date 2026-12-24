// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//
// g_trigger_q1.c -- Q1 trigger entity spawn functions

#include "g_local.h"
LOG_DECLARE_CHANNEL( ch_game, "game" );
LOG_DECLARE_CHANNEL( ch_botai, "botlib.ai" );   /* shared bot-nav telemetry stream */

void Q3_InitTrigger( gentity_t *self );

/* trigger_multiple spawnflags */
#define Q1_TMUL_NOTOUCH   1   /* fire on use instead of touch */
/* bit 2: unallocated (no QC reference; player-only is always implicit) */
#define Q1_TMUL_SILENT    4   /* suppress sounds */

/* trigger_counter spawnflags */
#define COUNTER_NOMESSAGE  1   /* suppress hint messages */
#define COUNTER_LOOPS      2   /* reset counter after firing instead of removing self */

/* trigger_push spawnflags (rerelease additions) */
#define Q1_PUSH_ONCE      1   /* fire once then remove */
#define Q1_PUSH_ADDITIVE  2   /* accumulate velocity instead of replace */
#define Q1_PUSH_START_OFF 4   /* disabled until fired */

/* trigger_hurt spawnflags (rerelease bit layout) */
#define Q1_HURT_START_OFF    1   /* disabled until fired */
#define Q1_HURT_SILENT       4   /* no sound */
#define Q1_HURT_MONSTER_ONLY 8   /* only damages entities with FL_Q1MONSTER flag */
#define Q1_HURT_SLOW         16  /* 1-second rate instead of per-frame */

/* trigger_teleport spawnflags (rerelease) */
#define Q1_TELE_PLAYER_ONLY   1   /* only teleport players, not monsters */
#define Q1_TELE_SILENT        2   /* suppress teleport sound */
#define Q1_TELE_IGNORE_TNAME  4   /* find any info_teleport_destination */

/*
===================
SP_q1_info_teleport_destination

Positional marker for Q1 trigger_teleport targets.
No geometry — just provides an origin for teleportation.
===================
*/
void SP_q1_info_teleport_destination( gentity_t *ent ) {
	VectorCopy( ent->s.angles, ent->movedir );
	VectorClear( ent->s.angles );
	ent->s.origin[2] += 27.0f;
	VectorCopy( ent->s.origin, ent->r.currentOrigin );
	trap_LinkEntity( ent );
}


// QuakeC uses the same volume for once, multiple and secret. Only the
// activation policy differs from Q3 (NOTOUCH is not a red-team flag).
static void q1_trigger_multiple_use( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	if ( self->nextthink ) return;
	if ( !Q_stricmp( self->classname, "q1_trigger_secret" ) ) {
		if ( !activator || !activator->client ) return;
		level.q1_found_secrets++;
		Com_Log( SEV_INFO, LOG_CH(ch_game), "Secret [%d/%d]\n",
		         level.q1_found_secrets, level.q1_total_secrets );
	}
	if ( self->noise_index && !( self->spawnflags & Q1_TMUL_SILENT ) )
		G_Sound( self, CHAN_VOICE, self->noise_index );
	self->takedamage = qfalse;
	if ( self->wait <= 0 ) self->use = NULL;
	wired_multi_fire( self, activator, qfalse );
}

static void q1_trigger_multiple_touch( gentity_t *self, gentity_t *other, trace_t *trace ) {
	if ( !other->client ) return;
	if ( !VectorCompare( self->movedir, vec3_origin ) ) {
		vec3_t forward;
		AngleVectors( other->client->ps.viewangles, forward, NULL, NULL );
		if ( DotProduct( forward, self->movedir ) < 0 ) return;
	}
	q1_trigger_multiple_use( self, other, other );
}

// Old saves stored a pain callback and sentinel health, with no original
// threshold. Preserve their one-hit behavior until the next map spawn.
static void q1_trigger_multiple_pain( gentity_t *self, gentity_t *attacker, int damage ) {
	self->health = 10000;
	q1_trigger_multiple_use( self, attacker, attacker );
}

static void q1_trigger_multiple_die( gentity_t *self, gentity_t *inflictor, gentity_t *attacker,
                                     int damage, int mod ) {
	q1_trigger_multiple_use( self, inflictor, attacker );
}

static void wired_q1_volume( gentity_t *ent, int defaultSound ) {
	int sounds;
	G_SpawnInt( "sounds", "0", &sounds );
	switch ( sounds ? sounds : defaultSound ) {
	case 1: ent->noise_index = G_SoundIndex( "sound/misc/secret.opus" ); break;
	case 2: ent->noise_index = G_SoundIndex( "sound/misc/talk.opus" ); break;
	case 3: ent->noise_index = G_SoundIndex( "sound/misc/trigger1.opus" ); break;
	}
	Q3_InitTrigger( ent );
	ent->use = q1_trigger_multiple_use;
	if ( ent->health > 0 ) {
		ent->triggerHealth = ent->health;
		ent->die = q1_trigger_multiple_die;
		ent->takedamage = qtrue;
		// A Q1 shootable volume uses its bounds. The authored trigger
		// brushes themselves are excluded by MASK_SHOT.
		ent->r.bmodel = qfalse;
		ent->r.contents = CONTENTS_CORPSE;
	} else if ( !( ent->spawnflags & Q1_TMUL_NOTOUCH ) ) {
		ent->touch = q1_trigger_multiple_touch;
	}
	trap_LinkEntity( ent );
}

void SP_q1_trigger_once( gentity_t *ent ) {
	ent->wait = -1;
	wired_q1_volume( ent, 0 );
}

void SP_q1_trigger_multiple( gentity_t *ent ) {
	if ( !ent->wait ) ent->wait = 0.2f;
	wired_q1_volume( ent, 0 );
}

void SP_q1_trigger_secret( gentity_t *ent ) {
	level.q1_total_secrets++;
	ent->wait = -1;
	if ( !ent->message || !*ent->message ) ent->message = "You found a secret area!";
	wired_q1_volume( ent, 1 );
}

// Counters receive uses from other entities, never direct player touches.
static void q1_trigger_counter_use( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	if ( self->count <= 0 ) return;
	--self->count;
	if ( activator && activator->client && !( self->spawnflags & COUNTER_NOMESSAGE ) ) {
		const char *text = self->count >= 4 ? "There are more to go..." :
		                   self->count ? va( "%d more to go...", self->count ) : "Sequence complete!";
		trap_SendServerCommand( activator->s.number, va( "cp \"%s\"", text ) );
	}
	if ( self->count ) return;
	if ( self->spawnflags & COUNTER_LOOPS ) {
		self->count = self->health;
		G_UseTargets( self, activator );
	} else {
		self->use = NULL;
		wired_multi_fire( self, activator, qfalse );
	}
}

void SP_q1_trigger_counter( gentity_t *ent ) {
	if ( !ent->count ) ent->count = 2;
	ent->health = ent->count;
	ent->wait = -1;
	ent->use = q1_trigger_counter_use;
}


/*
===================
SP_q1_trigger_changelevel

Changes the map when touched.
"map" key specifies the destination map name.
===================
*/
static void q1_trigger_changelevel_touch( gentity_t *self, gentity_t *other, trace_t *trace ) {
	if ( !other->client ) {
		return;
	}

	self->touch    = NULL;
	self->nextthink = level.time + FRAMETIME;
	self->think    = G_FreeEntity;

	// Level-completion telemetry on the shared bot-nav stream, attributed to the
	// toucher (guaranteed a client by the early-return above) — unambiguous vs.
	// scraping the shared "map" console command. Emitted before the map change.
	Com_Log( SEV_INFO, LOG_CH(ch_botai),
		"exit reached: bot=%d -> map=%s\n",
		(int)( other - g_entities ), self->target ? self->target : "?" );

	trap_SendConsoleCommand( EXEC_APPEND, va( "map %s\n", self->target ) );
}

void SP_q1_trigger_changelevel( gentity_t *ent ) {
	char *mapName;

	G_SpawnString( "map", "", &mapName );
	ent->target = G_NewString( mapName );

	ent->touch = q1_trigger_changelevel_touch;

	Q3_InitTrigger( ent );
	trap_LinkEntity( ent );
}


/*
===================
SP_q1_trigger_relay

Simple relay — fires targets when used. No touch.
Common in Q1 maps for chained activation sequences.
===================
*/
static void q1_trigger_relay_use( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	G_UseTargets( self, activator );
}

void SP_q1_trigger_relay( gentity_t *ent ) {
	ent->use = q1_trigger_relay_use;
}


/*
===================
SP_q1_trigger_push  (rerelease additions)

Adds ADDITIVE_PUSH (2) and START_OFF (4) spawnflags.
ADDITIVE_PUSH: per-tick velocity accumulation instead of replace (uses BG_TouchJumpPad via Q3 path;
for additive, we track in a direct velocity add via a custom touch).
START_OFF: disabled until fired via trigger_push_use.
===================
*/
static void q1_trigger_push_use( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	if ( self->r.linked ) {
		trap_UnlinkEntity( self );
	} else {
		trap_LinkEntity( self );
	}
}

static void q1_trigger_push_touch( gentity_t *self, gentity_t *other, trace_t *trace ) {
	vec3_t push;
	float  speed;

	if ( !other->client ) return;

	if ( self->spawnflags & Q1_PUSH_ADDITIVE ) {
		/* Additive push: accumulate velocity per tick */
		speed = self->speed ? self->speed : 300.0f;
		VectorScale( self->movedir, speed, push );
		VectorAdd( other->client->ps.velocity, push, other->client->ps.velocity );
	} else {
		/* Standard push: use Q3 jump pad mechanism */
		BG_TouchJumpPad( &other->client->ps, &self->s );
	}

	if ( self->spawnflags & Q1_PUSH_ONCE ) {
		self->touch    = NULL;
		self->nextthink = level.time + FRAMETIME;
		self->think    = G_FreeEntity;
	}
}

void SP_q1_trigger_push( gentity_t *ent ) {
	void Q3_AimAtTarget( gentity_t *self );

	Q3_InitTrigger( ent );

	ent->r.svFlags &= ~SVF_NOCLIENT;
	G_SoundIndex( "sound/world/jumppad.opus" );

	if ( ent->spawnflags & Q1_PUSH_ADDITIVE ) {
		/* Additive push: custom touch with direct velocity add */
		ent->s.eType = ET_GENERAL;
		ent->touch   = q1_trigger_push_touch;
		ent->use     = q1_trigger_push_use;
		if ( ent->spawnflags & Q1_PUSH_START_OFF )
			trap_UnlinkEntity( ent );
		else
			trap_LinkEntity( ent );
	} else {
		/* Standard Q3 jump pad path for non-additive push */
		ent->s.eType = ET_PUSH_TRIGGER;
		ent->touch   = q1_trigger_push_touch;
		ent->use     = q1_trigger_push_use;
		if ( ent->target && ent->target[0] ) {
			/* Target entity present: use Q3's ballistic trajectory calculator */
			ent->think     = Q3_AimAtTarget;
			ent->nextthink = level.time + FRAMETIME;
		} else {
			/* No target (vanilla Q1): pre-compute push velocity from movedir * speed
			   so BG_TouchJumpPad reads a valid origin2 and the trigger persists. */
			float speed = ent->speed > 0 ? ent->speed : 300.0f;
			VectorScale( ent->movedir, speed, ent->s.origin2 );
		}
		if ( ent->spawnflags & Q1_PUSH_START_OFF )
			trap_UnlinkEntity( ent );
		else
			trap_LinkEntity( ent );
	}
}


/*
===================
SP_q1_trigger_hurt  (rerelease addition: MONSTER_ONLY)

Spawnflags (rerelease layout): START_OFF=1, SILENT=4, MONSTER_ONLY=8, SLOW=16.
MONSTER_ONLY (8): only damage entities with FL_Q1MONSTER flag.
===================
*/
static void q1_hurt_touch( gentity_t *self, gentity_t *other, trace_t *trace ) {
	if ( !other->takedamage ) return;

	/* MONSTER_ONLY: skip non-monsters */
	if ( ( self->spawnflags & Q1_HURT_MONSTER_ONLY ) && !( other->flags & FL_Q1MONSTER ) )
		return;

	if ( self->timestamp > level.time ) return;

	{
		int interval;
		if ( self->spawnflags & Q1_HURT_SLOW ) {
			interval = 1000;   /* SLOW forces 1 s regardless of wait */
		} else {
			interval = (int)( self->wait * 1000.0f );
			if ( interval < FRAMETIME )
				interval = FRAMETIME;   /* floor at one tick */
		}
		self->timestamp = level.time + interval;
	}

	if ( !( self->spawnflags & Q1_HURT_SILENT ) )
		G_Sound( other, CHAN_AUTO, self->noise_index );

	G_Damage( other, self, self, NULL, NULL, self->damage, 0, MOD_TRIGGER_HURT );
}

static void q1_hurt_use( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	if ( self->r.linked )
		trap_UnlinkEntity( self );
	else
		trap_LinkEntity( self );
}

void SP_q1_trigger_hurt( gentity_t *ent ) {
	Q3_InitTrigger( ent );

	ent->noise_index = G_SoundIndex( "sound/world/electro.opus" );
	ent->touch = q1_hurt_touch;

	if ( !ent->damage ) ent->damage = 5;
	G_SpawnFloat( "wait", "1", &ent->wait );   /* damage rate; rerelease triggers.qc:747-748 */

	ent->use = q1_hurt_use;

	if ( ent->spawnflags & Q1_HURT_START_OFF )
		trap_UnlinkEntity( ent );
	else
		trap_LinkEntity( ent );
}


/*
===================
SP_q1_trigger_counter_timed

Counts activations within a `wait`-second window.
Fires targets when count is reached within window; resets if window expires.
===================
*/
static void q1_trigger_counter_timed_use( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	/* Check if window has expired */
	if ( self->timestamp > 0 && level.time > self->timestamp ) {
		/* Window expired: reset */
		self->count    = self->health;
		self->timestamp = 0;
	}

	if ( self->timestamp == 0 ) {
		/* First activation: open window */
		self->timestamp = level.time + (int)( self->wait * 1000.0f );
	}

	self->count--;

	if ( self->count > 0 ) return;

	/* Count reached within window: fire */
	G_UseTargets( self, activator );
	self->count    = self->health;
	self->timestamp = 0;
}

void SP_q1_trigger_counter_timed( gentity_t *ent ) {
	G_SpawnInt(   "count", "2", &ent->count );
	G_SpawnFloat( "wait",  "2", &ent->wait  );

	ent->health    = ent->count;
	ent->timestamp = 0;
	ent->use       = q1_trigger_counter_timed_use;
}


/*
===================
SP_q1_trigger_teleport

Touch-activated teleport.  Finds `info_teleport_destination` by targetname match.
Spawnflags: PLAYER_ONLY=1, SILENT=2, IGNORE_TARGETNAME=4 (find any destination).
Named volumes accept touches only during the 200 ms after a use.
===================
*/
static void q1_trigger_teleport_touch( gentity_t *self, gentity_t *other, trace_t *trace ) {
	gentity_t *dest;

	if ( self->targetname && *self->targetname ) {
		if ( self->timestamp <= level.time ) return;
	} else if ( self->timestamp > level.time ) return;
	if ( other->client ) {
		if ( other->client->ps.pm_type == PM_DEAD ) return;
	} else {
		if ( ( self->spawnflags & Q1_TELE_PLAYER_ONLY ) || other->health <= 0 ||
		     !G_ClassnameIs( other, "monster_behavior" ) ) return;
	}
	if ( !self->target && !( self->spawnflags & Q1_TELE_IGNORE_TNAME ) ) return;

	if ( self->spawnflags & Q1_TELE_IGNORE_TNAME ) {
		dest = G_Find( NULL, FOFS(classname), "q1_info_teleport_destination" );
	} else {
		dest = G_Find( NULL, FOFS(targetname), self->target );
	}
	if ( !dest ) {
		Com_Log( SEV_INFO, LOG_CH(ch_game),
		         "q1_trigger_teleport: no destination for target '%s'\n",
		         self->target ? self->target : "<null>" );
		return;
	}

	if ( !( self->spawnflags & Q1_TELE_SILENT ) ) {
		G_Sound( other, CHAN_AUTO, G_SoundIndex( "sound/misc/tele1.opus" ) );
	}

	if ( other->client ) {
		vec3_t arrival;
		if ( G_ClassnameIs( dest, "misc_teleporttrain" ) )
			BG_EvaluateTrajectory( &dest->s.pos, level.time, arrival );
		else
			VectorCopy( dest->s.origin, arrival );
		TeleportPlayer( other, arrival, dest->movedir, (int)self->speed );
	} else {
		// TeleportPlayer owns client prediction and hooks. Non-client actors
		// only need a discontinuous origin change and a fresh navigation leg.
		trap_UnlinkEntity( other );
#if FEAT_RECAST_NAVMESH
		Nav_ReleaseState( other );
		other->navLegEnd = 0;
#endif
		G_SetOrigin( other, dest->s.origin );
		VectorCopy( dest->movedir, other->s.angles );
		VectorCopy( dest->movedir, other->r.currentAngles );
		other->s.groundEntityNum = ENTITYNUM_NONE;
		other->s.eFlags ^= EF_TELEPORT_BIT;
		G_KillBox( other );
		if ( other->inuse ) trap_LinkEntity( other );
	}
	if ( !self->targetname || !*self->targetname ) self->timestamp = level.time + 200;
	G_UseTargets( self, other );
}

static void q1_trigger_teleport_use( gentity_t *self, gentity_t *source, gentity_t *activator ) {
	int ids[MAX_GENTITIES];
	if ( !self->targetname || !*self->targetname ) return;
	self->timestamp = level.time + 200;
	// QuakeC force_retouch includes stationary actors waiting inside the
	// trigger when the relay fires. Moving players also use G_TouchTriggers.
	int n = trap_EntitiesInBox( self->r.absmin, self->r.absmax, ids, MAX_GENTITIES );
	for ( int i = 0; i < n && self->inuse; ++i ) {
		gentity_t *actor = &g_entities[ids[i]];
		if ( !actor->inuse || !( actor->r.contents & CONTENTS_BODY ) ) continue;
		if ( trap_EntityContact( actor->r.absmin, actor->r.absmax, self ) )
			q1_trigger_teleport_touch( self, actor, NULL );
	}
}

void SP_q1_trigger_teleport( gentity_t *ent ) {
	G_SpawnFloat( "speed", "300", &ent->speed );
	if ( ent->speed <= 0 ) ent->speed = 300.0f;

	ent->touch = q1_trigger_teleport_touch;
	ent->use = q1_trigger_teleport_use;

	Q3_InitTrigger( ent );
	trap_LinkEntity( ent );
}


/*
===================
SP_q1_trigger_setskill

Sets the game skill when touched (start-map difficulty selector).  `message`
holds the Q1 skill ("0".."3"); g_skill is on the 1-5 scale (G_SetQ1Skill).
One-shot; removes self after first touch.
===================
*/
static void q1_trigger_setskill_touch( gentity_t *self, gentity_t *other, trace_t *trace ) {
	if ( !other->client ) return;
	if ( self->message ) {
		G_SetQ1Skill( atoi( self->message ) );
	}
	self->touch     = NULL;
	self->nextthink = level.time + FRAMETIME;
	self->think     = G_FreeEntity;
}

void SP_q1_trigger_setskill( gentity_t *ent ) {
	ent->touch = q1_trigger_setskill_touch;

	Q3_InitTrigger( ent );
	trap_LinkEntity( ent );
}


// triggers.qc redirects horizontal velocity even in mid-flight to clear lips.
// pos1 stores the launch velocity, including the independently authored Z.
static void q1_monsterjump_touch( gentity_t *pad, gentity_t *other, trace_t *trace ) {
#if FEAT_MONSTER_AI
	if ( other->client || other->health <= 0 || !(other->flags & FL_Q1MONSTER) ||
	     (other->flags & FL_Q1_FIXED) || other->navMovement != NAVMOVE_GROUND ) return;
	trajectory_t *pos = &other->s.pos;
	vec3_t velocity;
	VectorCopy( pad->pos1, velocity );
	if ( other->s.groundEntityNum == ENTITYNUM_NONE ) {
		vec3_t current;
		BG_EvaluateTrajectoryDelta( pos, level.time, current );
		if ( pos->trType == TR_GRAVITY && current[0] == velocity[0] && current[1] == velocity[1] ) return;
		velocity[2] = current[2];
	}
	Nav_ReleaseState( other );
	other->navLegEnd = 0;
	other->s.groundEntityNum = ENTITYNUM_NONE;
	VectorCopy( other->r.currentOrigin, pos->trBase );
	VectorCopy( velocity, pos->trDelta );
	pos->trType = TR_GRAVITY;
	pos->trTime = level.time;
#endif
}

void SP_q1_trigger_monsterjump( gentity_t *ent ) {
	if ( VectorCompare( ent->s.angles, vec3_origin ) ) VectorSet( ent->movedir, 1, 0, 0 );
	Q3_InitTrigger( ent );
	if ( !ent->speed ) ent->speed = 200;
	VectorScale( ent->movedir, ent->speed, ent->pos1 );
	G_SpawnFloat( "height", "200", &ent->pos1[2] );
	if ( !ent->pos1[2] ) ent->pos1[2] = 200;
	ent->touch = q1_monsterjump_touch;
	trap_LinkEntity( ent );
}

#if FEAT_MONSTER_AI
// Non-client actors do not run the player trigger dispatcher.
void wired_q1_touch_jumps( gentity_t *ent ) {
	vec3_t mins, maxs;
	int hits[MAX_GENTITIES];
	VectorAdd( ent->r.currentOrigin, ent->r.mins, mins );
	VectorAdd( ent->r.currentOrigin, ent->r.maxs, maxs );
	int count = trap_EntitiesInBox( mins, maxs, hits, MAX_GENTITIES );
	for ( int i = 0; i < count; ++i ) {
		gentity_t *pad = &g_entities[hits[i]];
		if ( pad->touch == q1_monsterjump_touch && trap_EntityContact( mins, maxs, pad ) )
			pad->touch( pad, ent, NULL );
	}
}
#endif


/*
===================
q1_trigger_onlyregistered_touch / SP_q1_trigger_onlyregistered

Detect the retail episode set in the mounted profile. Shareware only
has the hub and episode one. Preserve the registered override for mods.

Q1 ref: rerelease triggers.qc:546–580; FTEQW triggers.qc:491–523.
===================
*/
static void q1_trigger_onlyregistered_touch( gentity_t *self, gentity_t *other, trace_t *trace ) {
	if ( !other->client ) return;

	if ( self->pain_debounce_time > level.time ) return;
	self->pain_debounce_time = level.time + 2000;

	if ( trap_Cvar_VariableIntegerValue( "registered" ) ||
	     (G_FileExists( "maps/e2m1.bsp" ) && G_FileExists( "maps/e3m1.bsp" ) &&
	      G_FileExists( "maps/e4m1.bsp" ) && G_FileExists( "maps/end.bsp" )) ) {
		/* Registered: clear message, fire targets, remove self */
		self->message = NULL;
		G_UseTargets( self, other );
		if ( self->inuse ) G_FreeEntity( self );
	} else {
		/* Non-registered: show centerprint + talk sound (Q1 "shareware nag") */
		if ( self->message && self->message[0] ) {
			trap_SendServerCommand( other - g_entities,
			                        va( "cp \"%s\"", self->message ) );
		}
		G_Sound( other, CHAN_AUTO, G_SoundIndex( "sound/misc/talk.opus" ) );
	}
}

void SP_q1_trigger_onlyregistered( gentity_t *ent ) {
	G_SoundIndex( "sound/misc/talk.opus" );   /* precache */
	ent->touch = q1_trigger_onlyregistered_touch;
	Q3_InitTrigger( ent );
	trap_LinkEntity( ent );
}

// ── savegame callback registry — TIER 2 file-local sub-list ──────────────────
// The file-static callbacks defined above, published to the resolver through
// SG_Register_g_trigger_q1(). The name list is single-sourced in g_save_localcbs.h
// (SG_LOCAL_CB_g_trigger_q1); this expands it into the sub-table + hook here,
// where the statics are visible. See g_save_funcs.h.
#include "g_save_funcs.h"
#include "g_save_localcbs.h"

SG_DEFINE_LOCAL_REGISTRY( SG_LOCAL_CB_g_trigger_q1, SG_Register_g_trigger_q1 )
