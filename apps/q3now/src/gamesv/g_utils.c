// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//
// g_utils.c -- misc utility functions for game module

#include "g_local.h"
#include "g_blackboard.inc"
LOG_DECLARE_CHANNEL( ch_game, "game" );

typedef struct {
  char oldShader[MAX_QPATH];
  char newShader[MAX_QPATH];
  float timeOffset;
} shaderRemap_t;

#define MAX_SHADER_REMAPS 128

int remapCount = 0;
shaderRemap_t remappedShaders[MAX_SHADER_REMAPS];

void AddRemap(const char *oldShader, const char *newShader, float timeOffset) {
	for (int i = 0; i < remapCount; i++) {
		if (Q_stricmp(oldShader, remappedShaders[i].oldShader) == 0) {
			// found it, just update this one
			strcpy(remappedShaders[i].newShader,newShader);
			remappedShaders[i].timeOffset = timeOffset;
			return;
		}
	}
	if (remapCount < MAX_SHADER_REMAPS) {
		strcpy(remappedShaders[remapCount].newShader,newShader);
		strcpy(remappedShaders[remapCount].oldShader,oldShader);
		remappedShaders[remapCount].timeOffset = timeOffset;
		remapCount++;
	}
}

const char *BuildShaderStateConfig(void) {
	static char	buff[MAX_STRING_CHARS*4];

	qstring_t buff_qs = QS_Wrap(buff, sizeof(buff));
	for (int i = 0; i < remapCount; i++) {
		QS_Appendf(&buff_qs, "%s=%s:%5.2f@", remappedShaders[i].oldShader, remappedShaders[i].newShader, remappedShaders[i].timeOffset);
	}
	return buff;
}

/*
=========================================================================

model / sound configstring indexes

=========================================================================
*/

/*
================
G_FindConfigstringIndex

================
*/
int G_FindConfigstringIndex( char *name, int start, int max, qboolean create ) {
	int		i;
	char	s[MAX_STRING_CHARS];

	if ( !name || !name[0] ) {
		return 0;
	}

	for ( i=1 ; i<max ; i++ ) {
		trap_GetConfigstring( start + i, s, sizeof( s ) );
		if ( !s[0] ) {
			break;
		}
		if ( !strcmp( s, name ) ) {
			return i;
		}
	}

	if ( !create ) {
		return 0;
	}

	if ( i == max ) {
		Com_Terminate( TERM_CLIENT_DROP, "G_FindConfigstringIndex: overflow" );
	}

	trap_SetConfigstring( start + i, name );

	return i;
}


/*
================
G_Q1Skill / G_SetQ1Skill

g_skill is the one skill cvar, on the Q3 1-5 scale; Quake 1 content speaks 0-3.
The default g_skill 3 ("Hurt Me Plenty") is Q1 normal.
================
*/
int G_Q1Skill( void ) {
	int s = trap_Cvar_VariableIntegerValue( "g_skill" ) - 2;
	return s < 0 ? 0 : ( s > 3 ? 3 : s );
}

void G_SetQ1Skill( int q1Skill ) {
	if ( q1Skill < 0 ) q1Skill = 0;
	if ( q1Skill > 3 ) q1Skill = 3;
	trap_Cvar_Set( "g_skill", va( "%d", q1Skill + 2 ) );
}

int G_ModelIndex( char *name ) {
	return G_FindConfigstringIndex (name, CS_MODELS, MAX_MODELS, qtrue);
}

int G_SoundIndex( char *name ) {
	return G_FindConfigstringIndex (name, CS_SOUNDS, MAX_SOUNDS, qtrue);
}

/*
================
G_FileExists

Returns qtrue if the named file is present on the server. Uses a NULL-handle
FS probe: the engine returns the file size without opening a handle slot, so
there is nothing to close and no handle leaks.
================
*/
qboolean G_FileExists( const char *path ) {
	if ( !path || !path[0] ) {
		return qfalse;
	}
	// NULL handle -> engine returns size (>0 = present) without opening a slot.
	return ( trap_FS_FOpenFile( path, NULL, FS_READ ) > 0 );
}

//=====================================================================


/*
================
G_TeamCommand

Broadcasts a command to only a specific team
================
*/
void G_TeamCommand( team_t team, const char *cmd ) {
	int		i;

	for ( i = 0 ; i < level.maxclients ; i++ ) {
		if ( level.clients[i].pers.connected == CON_CONNECTED ) {
			if ( level.clients[i].sess.sessionTeam == team ) {
				trap_SendServerCommand( i, va("%s", cmd ));
			}
		}
	}
}


/*
=============
G_ClassnameIs

Format-agnostic classname match. The engine loads both Q3 (IBSP) and Q1 BSP
maps; a Q1 map's entities carry a "q1_" classname prefix at runtime (added by the
BSP loader's BSP_Q1_PrefixClassnames), while a Q3 map's spawn under the bare name.
A door is a door in either format, so gameplay code that must recognize a class
regardless of source map matches against the bare name after stripping an optional
"q1_" prefix — "func_door" and "q1_func_door" are equivalent (same for buttons).
The format knowledge lives here, in one place, not smeared across call sites.
=============
*/
qboolean G_ClassnameIs( const gentity_t *ent, const char *bareName )
{
	const char *cn;
	if ( !ent || !bareName ) return qfalse;
	cn = ent->classname;
	if ( !cn ) return qfalse;
	if ( Q_stricmpn( cn, "q1_", 3 ) == 0 ) {
		cn += 3;   // strip the Q1 format prefix; compare the bare classname
	}
	return ( Q_stricmp( cn, bareName ) == 0 ) ? qtrue : qfalse;
}

/*
=============
G_Find

Searches all active entities for the next one that holds
the matching string at fieldofs (use the FOFS() macro) in the structure.

Searches beginning at the entity after from, or the beginning if NULL
NULL will be returned if the end of the list is reached.

=============
*/
gentity_t *G_Find (gentity_t *from, int fieldofs, const char *match)
{
	char	*s;

	if (!from)
		from = g_entities;
	else
		from++;

	for ( ; from < &g_entities[level.num_entities] ; from++)
	{
		if (!from->inuse)
			continue;
		s = *(char **) ((byte *)from + fieldofs);
		if (!s)
			continue;
		if (!Q_stricmp (s, match))
			return from;
	}

	return NULL;
}


/*
=============
G_PickTarget

Selects a random entity from among the targets
=============
*/
#define MAXCHOICES	32

gentity_t *G_PickTarget (char *targetname)
{
	gentity_t	*ent = NULL;
	int		num_choices = 0;
	gentity_t	*choice[MAXCHOICES];

	if (!targetname)
	{
		Com_Log( SEV_INFO, LOG_CH(ch_game), "G_PickTarget called with NULL targetname\n");
		return NULL;
	}

	while(1)
	{
		ent = G_Find (ent, FOFS(targetname), targetname);
		if (!ent)
			break;
		choice[num_choices++] = ent;
		if (num_choices == MAXCHOICES)
			break;
	}

	if (!num_choices)
	{
		Com_Log( SEV_INFO, LOG_CH(ch_game), "G_PickTarget: target %s not found\n", targetname);
		return NULL;
	}

	return choice[wired_rng_int( G_RNG_WORLD ) % num_choices];
}


/*
==============================
G_UseTargets

"activator" should be set to the entity that initiated the firing.

Search for (string)targetname in all entities that
match (string)self.target and call their .use function

==============================
*/
static void wired_dispatch_targets( gentity_t *ent, gentity_t *activator, qboolean quake1 ) {
	gentity_t *t;

	if ( quake1 ) {
		if ( ent->q1Delay > 0 ) {
			wired_queue_targets( ent, activator, ent->q1Delay );
			return;
		}
		if ( ent->message && *ent->message && activator && activator->client ) {
			trap_SendServerCommand( activator->s.number, va( "cp \"%s\"", ent->message ) );
			if ( !ent->noise_index )
				G_Sound( activator, CHAN_VOICE, G_SoundIndex( "sound/misc/talk.opus" ) );
		}
		// killtarget precedes target even when both names are identical.
		const char *kill = ent->q1Killtarget;
		t = NULL;
		while ( kill && *kill && ( t = G_Find( t, FOFS(targetname), kill ) ) != NULL )
			G_FreeEntity( t );
		if ( !ent->inuse ) return;
	}

	if (ent->targetShaderName && ent->targetShaderNewName) {
		float f = level.time * 0.001;
		AddRemap(ent->targetShaderName, ent->targetShaderNewName, f);
		trap_SetConfigstring(CS_SHADERSTATE, BuildShaderStateConfig());
	}

	if ( !ent->target ) {
		return;
	}

	t = NULL;
	while ( (t = G_Find (t, FOFS(targetname), ent->target)) != NULL ) {
		if ( t == ent ) {
			Com_Log( SEV_INFO, LOG_CH(ch_game), "WARNING: Entity used itself.\n");
		} else {
			if ( t->use ) {
				t->use (t, ent, activator);
			}
		}
		if ( !ent->inuse ) {
			Com_Log( SEV_INFO, LOG_CH(ch_game), "entity was removed while using targets\n");
			return;
		}
	}
}

void G_UseTargets( gentity_t *ent, gentity_t *activator ) {
	// Track only the current path. Separate inputs can still reach the same
	// counter, while an immediate relay cycle cannot exhaust the VM stack.
	static gentity_t *path[64];
	static int depth;
	if ( !ent ) return;
	if ( !ent->classname || Q_stricmpn( ent->classname, "q1_", 3 ) ) {
		wired_dispatch_targets( ent, activator, qfalse );
		return;
	}
	for ( int i = 0; i < depth; ++i ) {
		if ( path[i] == ent ) return;
	}
	if ( depth == ARRAY_LEN( path ) ) {
		Com_Log( SEV_WARN, LOG_CH(ch_game), "Target chain too deep at %s\n", ent->classname );
		return;
	}
	path[depth++] = ent;
	wired_dispatch_targets( ent, activator, qtrue );
	--depth;
}

/*
=============
TempVector

This is just a convenience function
for making temporary vectors for function calls
=============
*/
float	*tv( float x, float y, float z ) {
	static	int		index;
	static	vec3_t	vecs[8];
	float	*v;

	// use an array so that multiple tempvectors won't collide
	// for a while
	v = vecs[index];
	index = (index + 1)&7;

	v[0] = x;
	v[1] = y;
	v[2] = z;

	return v;
}


/*
=============
VectorToString

This is just a convenience function
for printing vectors
=============
*/
char	*vtos( const vec3_t v ) {
	static	int		index;
	static	char	str[8][32];
	char	*s;

	// use an array so that multiple vtos won't collide
	s = str[index];
	index = (index + 1)&7;

	Com_sprintf (s, 32, "(%i %i %i)", (int)v[0], (int)v[1], (int)v[2]);

	return s;
}


/*
===============
G_SetMovedir

The editor only specifies a single value for angles (yaw),
but we have special constants to generate an up or down direction.
Angles will be cleared, because it is being used to represent a direction
instead of an orientation.
===============
*/
void G_SetMovedir( vec3_t angles, vec3_t movedir ) {
	static vec3_t VEC_UP		= {0, -1, 0};
	static vec3_t MOVEDIR_UP	= {0, 0, 1};
	static vec3_t VEC_DOWN		= {0, -2, 0};
	static vec3_t MOVEDIR_DOWN	= {0, 0, -1};

	if ( VectorCompare (angles, VEC_UP) ) {
		VectorCopy (MOVEDIR_UP, movedir);
	} else if ( VectorCompare (angles, VEC_DOWN) ) {
		VectorCopy (MOVEDIR_DOWN, movedir);
	} else {
		AngleVectors (angles, movedir, NULL, NULL);
	}
	VectorClear( angles );
}


float vectoyaw( const vec3_t vec ) {
	float	yaw;

	if (vec[YAW] == 0 && vec[PITCH] == 0) {
		yaw = 0;
	} else {
		if (vec[PITCH]) {
			yaw = ( atan2( vec[YAW], vec[PITCH]) * 180 / M_PI );
		} else if (vec[YAW] > 0) {
			yaw = 90;
		} else {
			yaw = 270;
		}
		if (yaw < 0) {
			yaw += 360;
		}
	}

	return yaw;
}


void G_InitGentity( gentity_t *e ) {
	wired_renew_identity( e - g_entities );
	e->inuse = qtrue;
	e->classname = "noclass";
	e->s.number = e - g_entities;
	e->r.ownerNum = ENTITYNUM_NONE;
}

/*
=================
G_Spawn

Either finds a free entity, or allocates a new one.

  The slots from 0 to MAX_CLIENTS-1 are always reserved for clients, and will
never be used by anything else.

Try to avoid reusing an entity that was recently freed, because it
can cause the client to think the entity morphed into something else
instead of being removed and recreated, which can cause interpolated
angles and bad trails.
=================
*/
gentity_t *G_Spawn( void ) {
	int			i, force;
	gentity_t	*e;

	e = NULL;	// shut up warning
	for ( force = 0 ; force < 2 ; force++ ) {
		// if we go through all entities and can't find one to free,
		// override the normal minimum times before use
		e = &g_entities[MAX_CLIENTS];
		for ( i = MAX_CLIENTS ; i<level.num_entities ; i++, e++) {
			if ( e->inuse ) {
				continue;
			}

			// the first couple seconds of server time can involve a lot of
			// freeing and allocating, so relax the replacement policy
			if ( !force && e->freetime > level.startTime + 2000 && level.time - e->freetime < 1000 ) {
				continue;
			}

			// reuse this slot
			G_InitGentity( e );
			return e;
		}
		if ( level.num_entities < ENTITYNUM_MAX_NORMAL ) {
			break;
		}
	}
	if ( level.num_entities == ENTITYNUM_MAX_NORMAL ) {
		for (i = 0; i < MAX_GENTITIES; i++) {
			Com_Log( SEV_INFO, LOG_CH(ch_game), "%4i: %s\n", i, g_entities[i].classname);
		}
		Com_Terminate( TERM_CLIENT_DROP, "G_Spawn: no free entities" );
	}

	// open up a new slot
	level.num_entities++;

	// let the server system know that there are more entities
	trap_LocateGameData( level.gentities, level.num_entities, sizeof( gentity_t ),
		&level.clients[0].ps, sizeof( level.clients[0] ) );

	G_InitGentity( e );
	return e;
}

/*
=================
G_EntitiesFree
=================
*/
qboolean G_EntitiesFree( void ) {
	int			i;
	gentity_t	*e;

	if ( level.num_entities < ENTITYNUM_MAX_NORMAL ) {
		// can open a new slot if needed
		return qtrue;
	}

	e = &g_entities[MAX_CLIENTS];
	for ( i = MAX_CLIENTS; i < level.num_entities; i++, e++) {
		if ( e->inuse ) {
			continue;
		}
		// slot available
		return qtrue;
	}
	return qfalse;
}


/*
=================
G_FreeEntity

Marks the entity as free
=================
*/
void G_FreeEntity( gentity_t *ed ) {
	trap_UnlinkEntity (ed);		// unlink from world

	if ( ed->neverFree ) {
		return;
	}

	// Remove this entity's bot item-goal node, if it had one, before the wipe.
	// Runs only past the neverFree early-return: a neverFree entity is not truly
	// freed, so its node must persist. Pickup does NOT reach here (it never frees
	// the entity), so a picked-up item's node correctly stays; only its
	// query-time availability flips. No-op for the many freed non-item entities.
	WiredIntel_MapGoalOnFree( ed );

#if FEAT_RECAST_NAVMESH
	// Return any acquired nav-state slot to the pool before the entity is wiped,
	// so a freed nav-follower never leaves a dangling in-use pool slot.
	Nav_ReleaseState( ed );
#endif

#if FEAT_MONSTER_AI
	// Likewise return any acquired behavior-state slot before the wipe, so a
	// freed monster never strands a behavior-pool slot.
	Behavior_ReleaseState( ed );
	// And release any scripted-drive slot the entity held.
	Script_ReleaseForEntity( ed );
#endif

	memset (ed, 0, sizeof(*ed));
	ed->classname = "freed";
	ed->freetime = level.time;
	ed->inuse = qfalse;
}

/*
=================
G_TempEntity

Spawns an event entity that will be auto-removed
The origin will be snapped to save net bandwidth, so care
must be taken if the origin is right on a surface (snap towards start vector first)
=================
*/
gentity_t *G_TempEntity( vec3_t origin, int event ) {
	gentity_t		*e;
	vec3_t		snapped;

	e = G_Spawn();
	e->s.eType = ET_EVENTS + event;

	e->classname = "tempEntity";
	e->eventTime = level.time;
	e->freeAfterEvent = qtrue;

	VectorCopy( origin, snapped );
	SnapVector( snapped );		// save network bandwidth
	G_SetOrigin( e, snapped );

	// find cluster for PVS
	trap_LinkEntity( e );

	return e;
}



/*
==============================================================================

Kill box

==============================================================================
*/

/*
=================
G_KillBox

Kills all entities that would touch the proposed new positioning
of ent.  Ent should be unlinked before calling this!
=================
*/
void G_KillBox (gentity_t *ent) {
	int			i, num;
	int			touch[MAX_GENTITIES];
	gentity_t	*hit;
	vec3_t		mins, maxs;

	const float *origin = ent->client ? ent->client->ps.origin : ent->r.currentOrigin;
	VectorAdd( origin, ent->r.mins, mins );
	VectorAdd( origin, ent->r.maxs, maxs );
	num = trap_EntitiesInBox( mins, maxs, touch, MAX_GENTITIES );

	for (i=0 ; i<num ; i++) {
		hit = &g_entities[touch[i]];
		if ( !ent->client ) {
			// Q1 tdeath_touch: an arriving monster loses to a player, but
			// displaces a previous monster at the same destination.
			if ( hit == ent || hit->health <= 0 ) continue;
			if ( hit->client ) {
				G_Damage( ent, NULL, NULL, NULL, NULL, 100000, DAMAGE_NO_PROTECTION, MOD_TELEFRAG );
				return;
			}
			if ( !G_ClassnameIs( hit, "monster_behavior" ) ) continue;
		} else if ( !hit->client ) {
			// Q1 tdeath_touch. Its 50,000 damage defeats the 40,000 HP boss.
			if ( G_ClassnameIs( hit, "monster_oldone" ) )
				G_Damage( hit, ent, ent, NULL, NULL, 50000, DAMAGE_NO_PROTECTION, MOD_TELEFRAG );
			continue;
		}

		// nail it
		G_Damage ( hit, ent, ent, NULL, NULL,
			100000, DAMAGE_NO_PROTECTION, MOD_TELEFRAG);
	}

}

//==============================================================================

/*
===============
G_AddPredictableEvent

Use for non-pmove events that would also be predicted on the
client side: jumppads and item pickups
Adds an event+parm and twiddles the event counter
===============
*/
void G_AddPredictableEvent( gentity_t *ent, int event, int eventParm ) {
	if ( !ent->client ) {
		return;
	}
	BG_AddPredictableEventToPlayerstate( event, eventParm, &ent->client->ps );
}


/*
===============
G_AddEvent

Adds an event+parm and twiddles the event counter
===============
*/
void G_AddEvent( gentity_t *ent, int event, int eventParm ) {
	int		bits;

	if ( !event ) {
		Com_Log( SEV_INFO, LOG_CH(ch_game), "G_AddEvent: zero event added for entity %i\n", ent->s.number );
		return;
	}

	// clients need to add the event in playerState_t instead of entityState_t
	if ( ent->client ) {
		bits = ent->client->ps.externalEvent & EV_EVENT_BITS;
		bits = ( bits + EV_EVENT_BIT1 ) & EV_EVENT_BITS;
		ent->client->ps.externalEvent = event | bits;
		ent->client->ps.externalEventParm = eventParm;
		ent->client->ps.externalEventTime = level.time;
	} else {
		bits = ent->s.event & EV_EVENT_BITS;
		bits = ( bits + EV_EVENT_BIT1 ) & EV_EVENT_BITS;
		ent->s.event = event | bits;
		ent->s.eventParm = eventParm;
	}
	ent->eventTime = level.time;
}


/*
=============
G_Sound
=============
*/
void G_Sound( gentity_t *ent, int channel, int soundIndex ) {
	gentity_t	*te;

	te = G_TempEntity( ent->r.currentOrigin, EV_GENERAL_SOUND );
	te->s.eventParm = soundIndex;
	trap_WCE_EmitEvent( WCE_WORLD_SOUND,
	                    -1, ent->s.number,
	                    ent->r.currentOrigin,
	                    0, 0, 0.0f, NULL );
}


//==============================================================================


/*
================
G_SetOrigin

Sets the pos trajectory for a fixed position
================
*/
void G_SetOrigin( gentity_t *ent, vec3_t origin ) {
	VectorCopy( origin, ent->s.pos.trBase );
	ent->s.pos.trType = TR_STATIONARY;
	ent->s.pos.trTime = 0;
	ent->s.pos.trDuration = 0;
	VectorClear( ent->s.pos.trDelta );

	VectorCopy( origin, ent->r.currentOrigin );
}

/*
================
DebugLine

  debug polygons only work when running a local game
  with r_debugSurface set to 2
================
*/
int DebugLine(vec3_t start, vec3_t end, int color) {
	vec3_t points[4], dir, cross, up = {0, 0, 1};
	float dot;

	VectorCopy(start, points[0]);
	VectorCopy(start, points[1]);
	//points[1][2] -= 2;
	VectorCopy(end, points[2]);
	//points[2][2] -= 2;
	VectorCopy(end, points[3]);


	VectorSubtract(end, start, dir);
	VectorNormalize(dir);
	dot = DotProduct(dir, up);
	if (dot > 0.99 || dot < -0.99) VectorSet(cross, 1, 0, 0);
	else CrossProduct(dir, up, cross);

	VectorNormalize(cross);

	VectorMA(points[0], 2, cross, points[0]);
	VectorMA(points[1], -2, cross, points[1]);
	VectorMA(points[2], -2, cross, points[2]);
	VectorMA(points[3], 2, cross, points[3]);

	return trap_DebugPolygonCreate(color, 4, points);
}
