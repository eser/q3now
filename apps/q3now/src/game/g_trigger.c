// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//
#include "g_local.h"
LOG_DECLARE_CHANNEL( ch_game, "game" );


void Q3_InitTrigger( gentity_t *self ) {
	if (!VectorCompare (self->s.angles, vec3_origin))
		G_SetMovedir (self->s.angles, self->movedir);

	trap_SetBrushModel( self, self->model );
	self->r.contents = CONTENTS_TRIGGER;		// replaces the -1 from trap_SetBrushModel
	self->r.svFlags = SVF_NOCLIENT;
}


// the wait time has passed, so set back up for another activation
void Q3_multi_wait( gentity_t *ent ) {
	ent->nextthink = 0;
	if ( ent->pain ) ent->takedamage = qtrue; // legacy shootable volume saves
	if ( ent->die && ent->triggerHealth > 0 ) {
		ent->health = ent->triggerHealth;
		ent->takedamage = qtrue;
	}
}


// the trigger was just activated
// ent->activator should be set to the activator so it can be held through a delay
// so wait for the delay time before firing
void Q3_multi_trigger( gentity_t *ent, gentity_t *activator ) {
	ent->activator = activator;
	if ( ent->nextthink ) {
		return;		// can't retrigger until the wait is over
	}

	if ( activator && activator->client ) {
		if ( ( ent->spawnflags & 1 ) &&
			activator->client->sess.sessionTeam != TEAM_RED ) {
			return;
		}
		if ( ( ent->spawnflags & 2 ) &&
			activator->client->sess.sessionTeam != TEAM_BLUE ) {
			return;
		}
	}

	wired_multi_fire( ent, activator, qtrue );
}

// Share dispatch and lifetime without applying Q3 team flags or wait jitter
// to the fixed intervals in QuakeC.
void wired_multi_fire( gentity_t *ent, gentity_t *activator, qboolean jitter ) {
	ent->activator = activator;
	G_UseTargets( ent, activator );
	if ( !ent->inuse ) return;
	if ( ent->wait > 0 ) {
		float wait = ent->wait;
		if ( jitter ) wait += ent->random * wired_rng_crandom( G_RNG_WORLD );
		ent->think = Q3_multi_wait;
		ent->nextthink = level.time + wait * 1000;
	} else {
		// we can't just remove (self) here, because this is a touch function
		// called while looping through area links...
		ent->touch = 0;
		ent->nextthink = level.time + FRAMETIME;
		ent->think = G_FreeEntity;
	}
}

void Q3_Use_Multi( gentity_t *ent, gentity_t *other, gentity_t *activator ) {
	Q3_multi_trigger( ent, activator );
}

void Q3_Touch_Multi( gentity_t *self, gentity_t *other, trace_t *trace ) {
	if( !other->client ) {
		return;
	}
	Q3_multi_trigger( self, other );
}

/*QUAKED trigger_multiple (.5 .5 .5) ? RED_ONLY BLUE_ONLY
"wait" : Seconds between triggerings, 0.5 default, -1 = one time only.
"random"	wait variance, default is 0
Variable sized repeatable trigger.  Must be targeted at one or more entities.
so, the basic time between firing is a random time between
(wait - random) and (wait + random)
*/
void SP_q3_trigger_multiple( gentity_t *ent ) {
	G_SpawnFloat( "wait", "0.5", &ent->wait );
	G_SpawnFloat( "random", "0", &ent->random );

	if ( ent->random >= ent->wait && ent->wait >= 0 ) {
		ent->random = ent->wait - FRAMETIME;
		Com_Log( SEV_INFO, LOG_CH(ch_game), "trigger_multiple has random >= wait\n" );
	}

	ent->touch = Q3_Touch_Multi;
	ent->use = Q3_Use_Multi;

	Q3_InitTrigger( ent );
	trap_LinkEntity (ent);
}



/*
==============================================================================

trigger_lock

Standalone keyed gate. Checks the activator's holdable keys (SILVER / GOLD per
spawnflags) and only fires its targets when every required key is held. Adapted
from EntityPlus (QIIIA/id-derived) trigger_lock — see THIRD_PARTY_LICENSES.

Spawnflag -> key map (q3now SILVER/GOLD key set only; EntityPlus's
RED/GREEN/BLUE/YELLOW/MASTER/IRON colors do NOT exist in q3now's holdable_t and
are deliberately omitted — no dead bits):
    1   RED_ONLY    (team gate, same as trigger_multiple)
    2   BLUE_ONLY   (team gate, same as trigger_multiple)
    4   KEY_SILVER  (requires HI_KEY_SILVER)
    8   KEY_GOLD    (requires HI_KEY_GOLD)
   16   KEEP_KEYS   (do not consume the key(s) on unlock)

With no KEY_* bit set it behaves like an ordinary trigger_multiple.

Zero new ABI: HI_KEY_SILVER/GOLD and STAT_HOLDABLE_BITS already exist
(protocol.h); trigger_multiple semantics (Q3_multi_trigger) are reused; this is a
new server-side entity built entirely on existing fields.
==============================================================================
*/

#define TLOCK_KEY_SILVER	4
#define TLOCK_KEY_GOLD		8
#define TLOCK_KEEP_KEYS		16

void Q3_Touch_Lock( gentity_t *self, gentity_t *other, trace_t *trace ) {
	int			holdables;
	qboolean	hasKeys;

	if ( !other->client ) {
		return;
	}

	// debounce: while locked we throttle the feedback so a player standing in the
	// volume doesn't spam the message/sound every frame.
	if ( self->pain_debounce_time > level.time ) {
		return;
	}

	holdables = other->client->ps.stats[STAT_HOLDABLE_BITS];
	hasKeys = qtrue;

	if ( ( self->spawnflags & TLOCK_KEY_SILVER ) &&
		!( holdables & BG_HOLDABLE_BIT( HI_KEY_SILVER ) ) ) {
		hasKeys = qfalse;
	}
	if ( ( self->spawnflags & TLOCK_KEY_GOLD ) &&
		!( holdables & BG_HOLDABLE_BIT( HI_KEY_GOLD ) ) ) {
		hasKeys = qfalse;
	}

	if ( !hasKeys ) {
		// locked: optional centerprint + locked sound, then throttle.
		self->pain_debounce_time = level.time + 2000;
		if ( self->message ) {
			trap_SendServerCommand( other - g_entities, va( "cp \"%s\"", self->message ) );
		}
		if ( self->soundPos1 ) {
			G_Sound( self, CHAN_VOICE, self->soundPos1 );
		}
		return;
	}

	// unlocked: play the unlock sound and consume the key(s) unless KEEP_KEYS.
	if ( self->soundPos2 ) {
		G_Sound( self, CHAN_VOICE, self->soundPos2 );
	}
	if ( !( self->spawnflags & TLOCK_KEEP_KEYS ) ) {
		if ( self->spawnflags & TLOCK_KEY_SILVER ) {
			other->client->ps.stats[STAT_HOLDABLE_BITS] &= ~BG_HOLDABLE_BIT( HI_KEY_SILVER );
		}
		if ( self->spawnflags & TLOCK_KEY_GOLD ) {
			other->client->ps.stats[STAT_HOLDABLE_BITS] &= ~BG_HOLDABLE_BIT( HI_KEY_GOLD );
		}
	}

	// everything else is the same as a trigger_multiple (team gate + target fire
	// + wait/retrigger handling all live in Q3_multi_trigger).
	Q3_multi_trigger( self, other );
}

/*QUAKED trigger_lock (.5 .5 .5) ? RED_ONLY BLUE_ONLY KEY_SILVER KEY_GOLD KEEP_KEYS
"wait"          seconds between triggerings (0.5 default, -1 = one time only)
"random"        wait variance (default 0)
"message"       centerprint shown while locked (e.g. "You need the gold key")
"lockedsound"   sound played on a failed (locked) touch
"unlockedsound" sound played when the lock opens
Keyed gate: requires the SILVER/GOLD holdable key(s) selected by spawnflags.
*/
void SP_q3_trigger_lock( gentity_t *self ) {
	char *lockedsound;
	char *unlockedsound;

	G_SpawnFloat( "wait", "0.5", &self->wait );
	G_SpawnFloat( "random", "0", &self->random );
	G_SpawnString( "lockedsound", "", &lockedsound );
	G_SpawnString( "unlockedsound", "", &unlockedsound );

	self->soundPos1 = G_SoundIndex( lockedsound );
	self->soundPos2 = G_SoundIndex( unlockedsound );

	if ( self->random >= self->wait && self->wait >= 0 ) {
		self->random = self->wait - FRAMETIME;
		Com_Log( SEV_INFO, LOG_CH(ch_game), "trigger_lock has random >= wait\n" );
	}

	self->touch = Q3_Touch_Lock;

	Q3_InitTrigger( self );
	trap_LinkEntity( self );
}


/*
==============================================================================

trigger_always

==============================================================================
*/

void Q3_trigger_always_think( gentity_t *ent ) {
	G_UseTargets(ent, ent);
	G_FreeEntity( ent );
}

/*QUAKED trigger_always (.5 .5 .5) (-8 -8 -8) (8 8 8)
This trigger will always fire.  It is activated by the world.
*/
void SP_q3_trigger_always (gentity_t *ent) {
	// we must have some delay to make sure our use targets are present
	ent->nextthink = level.time + 300;
	ent->think = Q3_trigger_always_think;
}


/*
==============================================================================

trigger_push

==============================================================================
*/

void Q3_trigger_push_touch (gentity_t *self, gentity_t *other, trace_t *trace ) {

	if ( !other->client ) {
		return;
	}

    if (other->client && other->client->hook) {
        return;
    }

	BG_TouchJumpPad( &other->client->ps, &self->s );
}


/*
=================
Q3_AimAtTarget

Calculate origin2 so the target apogee will be hit
=================
*/
void Q3_AimAtTarget( gentity_t *self ) {
	gentity_t	*ent;
	vec3_t		origin;
	float		height, gravity, time, forward;
	float		dist;

	VectorAdd( self->r.absmin, self->r.absmax, origin );
	VectorScale ( origin, 0.5, origin );

	ent = G_PickTarget( self->target );
	if ( !ent ) {
		G_FreeEntity( self );
		return;
	}

	height = ent->s.origin[2] - origin[2];
	gravity = g_envGravity.value;
	// A target at or below the pad makes height <= 0, so height/(.5*gravity) is
	// negative and sqrt() yields NaN — which slips past `!time` (NaN != 0) and
	// fills origin2 with NaN. Reject it up front.
	if ( height <= 0 || gravity <= 0 ) {
		G_FreeEntity( self );
		return;
	}
	time = sqrt( height / ( .5 * gravity ) );
	if ( !time ) {
		G_FreeEntity( self );
		return;
	}

	// set s.origin2 to the push velocity
	VectorSubtract ( ent->s.origin, origin, self->s.origin2 );
	self->s.origin2[2] = 0;
	dist = VectorNormalize( self->s.origin2);

	forward = dist / time;
	VectorScale( self->s.origin2, forward, self->s.origin2 );

	self->s.origin2[2] = time * gravity;
}


/*QUAKED trigger_push (.5 .5 .5) ?
Must point at a target_position, which will be the apex of the leap.
This will be client side predicted, unlike target_push
*/
void SP_q3_trigger_push( gentity_t *self ) {
	Q3_InitTrigger (self);

	// unlike other triggers, we need to send this one to the client
	self->r.svFlags &= ~SVF_NOCLIENT;

	// make sure the client precaches this sound
	G_SoundIndex("sound/world/jumppad.opus");

	self->s.eType = ET_PUSH_TRIGGER;
	self->touch = Q3_trigger_push_touch;
	self->think = Q3_AimAtTarget;
	self->nextthink = level.time + FRAMETIME;
	trap_LinkEntity (self);
}


void Q3_Use_target_push( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	if ( !activator->client ) {
		return;
	}

	if ( activator->client->ps.pm_type != PM_NORMAL ) {
		return;
	}
	if ( activator->client->ps.powerups[PW_FLIGHT] ) {
		return;
	}

	VectorCopy (self->s.origin2, activator->client->ps.velocity);

	// play fly sound every 1.5 seconds
	if ( activator->fly_sound_debounce_time < level.time ) {
		activator->fly_sound_debounce_time = level.time + 1500;
		G_Sound( activator, CHAN_AUTO, self->noise_index );
	}
}

/*QUAKED target_push (.5 .5 .5) (-8 -8 -8) (8 8 8) bouncepad
Pushes the activator in the direction.of angle, or towards a target apex.
"speed"		defaults to 1000
if "bouncepad", play bounce noise instead of windfly
*/
void SP_q3_target_push( gentity_t *self ) {
	if (!self->speed) {
		self->speed = 1000;
	}
	G_SetMovedir (self->s.angles, self->s.origin2);
	VectorScale (self->s.origin2, self->speed, self->s.origin2);

	if ( self->spawnflags & 1 ) {
		self->noise_index = G_SoundIndex("sound/world/jumppad.opus");
	} else {
		self->noise_index = G_SoundIndex("sound/misc/windfly.opus");
	}
	if ( self->target ) {
		VectorCopy( self->s.origin, self->r.absmin );
		VectorCopy( self->s.origin, self->r.absmax );
		self->think = Q3_AimAtTarget;
		self->nextthink = level.time + FRAMETIME;
	}
	self->use = Q3_Use_target_push;
}

/*
==============================================================================

trigger_teleport

==============================================================================
*/

void Q3_trigger_teleporter_touch (gentity_t *self, gentity_t *other, trace_t *trace ) {
	gentity_t	*dest;

	if ( !other->client ) {
		return;
	}
	if ( other->client->ps.pm_type == PM_DEAD ) {
		return;
	}
	// Spectators only?
	if ( ( self->spawnflags & 1 ) &&
		other->client->sess.sessionTeam != TEAM_SPECTATOR ) {
		return;
	}


	dest = 	G_PickTarget( self->target );
	if (!dest) {
		Com_Log( SEV_INFO, LOG_CH(ch_game), "Couldn't find teleporter destination\n");
		return;
	}

	TeleportPlayer( other, dest->s.origin, dest->s.angles, (int)self->speed );
}

void G_SetTeleporterDestinations(void) {
	gentity_t *ent;
	for (int i=0 ; i < level.num_entities ; ++i ) {
		gentity_t	*target = NULL;
		qboolean	unique = qtrue;
		gentity_t	*unique_target = NULL;
		ent = &g_entities[i];

		if (!ent->inuse) {
			continue;
		}

		if (ent->s.eType != ET_TELEPORT_TRIGGER) {
			continue;
		}
		if ( ( ent->spawnflags & 1 ) ) {
			continue;
		}

		while(1)
		{
			target = G_Find (target, FOFS(targetname), ent->target);
			if (!target)
				break;
			if (unique_target) {
				unique = qfalse;
				break;
			}
			unique_target = target;
		}

		if (unique_target && unique) {
			// let the client know about the teleporter destination
			// to allow it to predict the entire teleportation
			VectorCopy(unique_target->s.origin, ent->s.origin2);
			VectorCopy(unique_target->s.angles, ent->s.angles2);
			ent->s.generic1 = 1;
		} else {
			ent->s.generic1 = 0;
		}

	}
}


/*QUAKED trigger_teleport (.5 .5 .5) ? SPECTATOR
Allows client side prediction of teleportation events.
Must point at a target_position, which will be the teleport destination.

If spectator is set, only spectators can use this teleport
Spectator teleporters are not normally placed in the editor, but are created
automatically near doors to allow spectators to move through them
*/
void SP_q3_trigger_teleport( gentity_t *self ) {
	G_SpawnFloat( "speed", "400", &self->speed );
	if ( self->speed <= 0 ) self->speed = 400.0f;

	Q3_InitTrigger (self);

	// unlike other triggers, we need to send this one to the client
	// unless is a spectator trigger
	if ( self->spawnflags & 1 ) {
		self->r.svFlags |= SVF_NOCLIENT;
	} else {
		self->r.svFlags &= ~SVF_NOCLIENT;
	}

	// make sure the client precaches this sound
	G_SoundIndex("sound/world/jumppad.opus");

	self->s.eType = ET_TELEPORT_TRIGGER;
	self->touch = Q3_trigger_teleporter_touch;

	trap_LinkEntity (self);
}


/*
==============================================================================

trigger_hurt

==============================================================================
*/

/*QUAKED trigger_hurt (.5 .5 .5) ? START_OFF - SILENT NO_PROTECTION SLOW
Any entity that touches this will be hurt.
It does dmg points of damage each server frame
Targeting the trigger will toggle its on / off state.

SILENT			suppresses playing the sound
SLOW			changes the damage rate to once per second
NO_PROTECTION	*nothing* stops the damage

"dmg"			default 5 (whole numbers only)

*/
void Q3_hurt_use( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	if ( self->r.linked ) {
		trap_UnlinkEntity( self );
	} else {
		trap_LinkEntity( self );
	}
}

void Q3_hurt_touch( gentity_t *self, gentity_t *other, trace_t *trace ) {
	int		dflags;

	if ( !other->takedamage ) {
		return;
	}

	if ( self->timestamp > level.time ) {
		return;
	}

	if ( self->spawnflags & 16 ) {
		self->timestamp = level.time + 1000;
	} else {
		self->timestamp = level.time + FRAMETIME;
	}

	// play sound
	if ( !(self->spawnflags & 4) ) {
		G_Sound( other, CHAN_AUTO, self->noise_index );
	}

	if (self->spawnflags & 8)
		dflags = DAMAGE_NO_PROTECTION;
	else
		dflags = 0;

	G_Damage (other, self, self, NULL, NULL, self->damage, dflags, MOD_TRIGGER_HURT);
}

void SP_q3_trigger_hurt( gentity_t *self ) {
	Q3_InitTrigger (self);

	self->noise_index = G_SoundIndex( "sound/world/electro.opus" );
	self->touch = Q3_hurt_touch;

	if ( !self->damage ) {
		self->damage = 5;
	}

	self->use = Q3_hurt_use;

	// link in to the world if starting active
	if ( self->spawnflags & 1 ) {
		trap_UnlinkEntity (self);
	}
	else {
		trap_LinkEntity (self);
	}
}


/*
==============================================================================

timer

==============================================================================
*/


/*QUAKED func_timer (0.3 0.1 0.6) (-8 -8 -8) (8 8 8) START_ON
This should be renamed trigger_timer...
Repeatedly fires its targets.
Can be turned on or off by using.

"wait"			base time between triggering all targets, default is 1
"random"		wait variance, default is 0
so, the basic time between firing is a random time between
(wait - random) and (wait + random)

*/
void Q3_func_timer_think( gentity_t *self ) {
	G_UseTargets (self, self->activator);
	// set time before next firing
	self->nextthink = level.time + 1000 * ( self->wait + wired_rng_crandom( G_RNG_WORLD ) * self->random );
}

void Q3_func_timer_use( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	self->activator = activator;

	// if on, turn it off
	if ( self->nextthink ) {
		self->nextthink = 0;
		return;
	}

	// turn it on
	Q3_func_timer_think (self);
}

void SP_q3_func_timer( gentity_t *self ) {
	G_SpawnFloat( "random", "1", &self->random);
	G_SpawnFloat( "wait", "1", &self->wait );

	self->use = Q3_func_timer_use;
	self->think = Q3_func_timer_think;

	if ( self->random >= self->wait ) {
		self->random = self->wait - FRAMETIME;
		Com_Log( SEV_INFO, LOG_CH(ch_game), "func_timer at %s has random >= wait\n", vtos( self->s.origin ) );
	}

	if ( self->spawnflags & 1 ) {
		self->nextthink = level.time + FRAMETIME;
		self->activator = self;
	}

	self->r.svFlags = SVF_NOCLIENT;
}


/*
==============================================================================

trigger_death / trigger_frag — game-event-driven triggers

These have no brush volume and are never touched physically; they are fired
from player_die (g_combat.c) via Q3_FireFragDeathTriggers when a player dies or
scores a frag. The running tally lives in self->damage (game-private), the
threshold in self->count, and the bot/human gate in FL_NO_BOTS / FL_NO_HUMANS.

==============================================================================
*/

/*QUAKED trigger_death (.5 .5 .5) (-8 -8 -8) (8 8 8) RED_ONLY BLUE_ONLY TRIGGER_ONCE
Fires when a player dies (any death). activator is the player that died.
"count" fire only after N deaths (default 1). "nobots"/"nohumans" gate by the
dying player's type. TRIGGER_ONCE frees the entity after it fires.
*/
void Q3_trigger_death_use( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	if ( !activator || !activator->client ) {
		return;
	}
	if ( ( self->spawnflags & 1 ) && activator->client->sess.sessionTeam != TEAM_RED ) {
		return;
	}
	if ( ( self->spawnflags & 2 ) && activator->client->sess.sessionTeam != TEAM_BLUE ) {
		return;
	}
	if ( ( self->flags & FL_NO_BOTS ) && ( activator->r.svFlags & SVF_BOT ) ) {
		return;
	}
	if ( ( self->flags & FL_NO_HUMANS ) && !( activator->r.svFlags & SVF_BOT ) ) {
		return;
	}

	// damage holds the running death tally; count is the threshold
	self->damage++;
	if ( self->damage < self->count ) {
		return;
	}
	self->damage = 0;

	G_UseTargets( self, activator );

	if ( self->spawnflags & 4 ) {
		G_FreeEntity( self );
	}
}

void SP_q3_trigger_death( gentity_t *self ) {
	int		i;

	self->use = Q3_trigger_death_use;

	G_SpawnInt( "nobots", "0", &i );
	if ( i ) {
		self->flags |= FL_NO_BOTS;
	}
	G_SpawnInt( "nohumans", "0", &i );
	if ( i ) {
		self->flags |= FL_NO_HUMANS;
	}

	G_SpawnInt( "count", "1", &self->count );
	self->damage = 0;

	self->r.svFlags = SVF_NOCLIENT;
}


/*QUAKED trigger_frag (.5 .5 .5) (-8 -8 -8) (8 8 8) RED_ONLY BLUE_ONLY TRIGGER_ONCE NO_SUICIDE
Fires when a player scores a frag. activator is the killer, other is the victim.
"count" fire only after N frags (default 1). "nobots"/"nohumans" gate by the
killer's type. NO_SUICIDE skips self-kills. TRIGGER_ONCE frees the entity after.
*/
void Q3_trigger_frag_use( gentity_t *self, gentity_t *other, gentity_t *activator ) {
	if ( !activator || !activator->client ) {
		return;
	}
	// NO_SUICIDE: do not fire when the killer is the victim
	if ( ( self->spawnflags & 8 ) && activator == other ) {
		return;
	}
	if ( ( self->spawnflags & 1 ) && activator->client->sess.sessionTeam != TEAM_RED ) {
		return;
	}
	if ( ( self->spawnflags & 2 ) && activator->client->sess.sessionTeam != TEAM_BLUE ) {
		return;
	}
	if ( ( self->flags & FL_NO_BOTS ) && ( activator->r.svFlags & SVF_BOT ) ) {
		return;
	}
	if ( ( self->flags & FL_NO_HUMANS ) && !( activator->r.svFlags & SVF_BOT ) ) {
		return;
	}

	// damage holds the running frag tally; count is the threshold
	self->damage++;
	if ( self->damage < self->count ) {
		return;
	}
	self->damage = 0;

	G_UseTargets( self, activator );

	if ( self->spawnflags & 4 ) {
		G_FreeEntity( self );
	}
}

void SP_q3_trigger_frag( gentity_t *self ) {
	int		i;

	self->use = Q3_trigger_frag_use;

	G_SpawnInt( "nobots", "0", &i );
	if ( i ) {
		self->flags |= FL_NO_BOTS;
	}
	G_SpawnInt( "nohumans", "0", &i );
	if ( i ) {
		self->flags |= FL_NO_HUMANS;
	}

	G_SpawnInt( "count", "1", &self->count );
	self->damage = 0;

	self->r.svFlags = SVF_NOCLIENT;
}


/*
==============================================================================
Q3_FireFragDeathTriggers

Leaf call from player_die (g_combat.c): scans for trigger_frag / trigger_death
entities and fires the ones whose gates pass. trigger_frag fires only when a
player got the kill credit (attacker is a client); trigger_death fires for every
player death. Each use-handler applies its own team / bot / count / once gating.
==============================================================================
*/
void Q3_FireFragDeathTriggers( gentity_t *died, gentity_t *attacker ) {
	gentity_t	*t;

	// trigger_frag: only when a player scored the kill (activator = killer)
	if ( attacker && attacker->client ) {
		t = NULL;
		while ( ( t = G_Find( t, FOFS( classname ), "trigger_frag" ) ) != NULL ) {
			if ( t->use ) {
				t->use( t, died, attacker );
			}
		}
	}

	// trigger_death: every player death (activator = the dying player)
	t = NULL;
	while ( ( t = G_Find( t, FOFS( classname ), "trigger_death" ) ) != NULL ) {
		if ( t->use ) {
			t->use( t, attacker, died );
		}
	}
}
