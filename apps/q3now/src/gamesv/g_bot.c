// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//
// g_bot.c

#include "g_local.h"
#include "g_character.h"
LOG_DECLARE_CHANNEL( ch_game, "game" );


int				g_numArenas;
static char		*g_arenaInfos[MAX_ARENAS];


#define BOT_BEGIN_DELAY_BASE		2000
#define BOT_BEGIN_DELAY_INCREMENT	1500

#define BOT_SPAWN_QUEUE_DEPTH	16

typedef struct {
	int		clientNum;
	int		spawnTime;
} botSpawnQueue_t;

static botSpawnQueue_t	botSpawnQueue[BOT_SPAWN_QUEUE_DEPTH];

vmCvar_t g_minPlayers;
vmCvar_t g_autoBots;

float trap_Cvar_VariableValue( const char *var_name ) {
	char buf[128];

	trap_Cvar_VariableStringBuffer(var_name, buf, sizeof(buf));
	return atof(buf);
}



/*
===============
G_ParseInfos
===============
*/
int G_ParseInfos( const char *buf, int max, char *infos[] ) {
	const char	*token;
	int		count;
	char	key[MAX_TOKEN_CHARS];
	char	info[MAX_INFO_STRING];
	ComParser parser = { 0 };

	count = 0;

	while ( 1 ) {
		token = COM_Parse( &parser, &buf );
		if ( !token[0] ) {
			break;
		}
		if ( strcmp( token, "{" ) != 0 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_game), "Missing { in info file\n" );
			break;
		}

		if ( count == max ) {
			Com_Log( SEV_INFO, LOG_CH(ch_game), "Max infos exceeded\n" );
			break;
		}

		info[0] = '\0';
		while ( 1 ) {
			token = COM_ParseExt( &parser, &buf, qtrue );
			if ( !token[0] ) {
				Com_Log( SEV_INFO, LOG_CH(ch_game), "Unexpected end of info file\n" );
				break;
			}
			if ( !strcmp( token, "}" ) ) {
				break;
			}
			Q_strncpyz( key, token, sizeof( key ) );

			token = COM_ParseExt( &parser, &buf, qfalse );
			if ( !token[0] ) {
				token = "<NULL>";
			}
			Info_SetValueForKey( info, key, token );
		}
		//NOTE: extra space for arena number
		infos[count] = G_Alloc(strlen(info) + strlen("\\num\\") + strlen(va("%d", MAX_ARENAS)) + 1);
		if (infos[count]) {
			strcpy(infos[count], info);
			count++;
		}
	}
	return count;
}

/*
===============
G_LoadArenasFromFile
===============
*/
static void G_LoadArenasFromFile( char *filename ) {
	int				len;
	fileHandle_t	f;
	char			buf[MAX_ARENAS_TEXT];

	len = trap_FS_FOpenFile( filename, &f, FS_READ );
	if ( !f ) {
		trap_Print( va( S_COLOR_RED "file not found: %s\n", filename ) );
		return;
	}
	if ( len >= MAX_ARENAS_TEXT ) {
		trap_FS_FCloseFile( f );
		trap_Print( va( S_COLOR_RED "file too large: %s is %i, max allowed is %i\n", filename, len, MAX_ARENAS_TEXT ) );
		return;
	}

	trap_FS_Read( buf, len, f );
	buf[len] = 0;
	trap_FS_FCloseFile( f );

	g_numArenas += G_ParseInfos( buf, MAX_ARENAS - g_numArenas, &g_arenaInfos[g_numArenas] );
}

/*
===============
G_LoadArenas
===============
*/
static void G_LoadArenas( void ) {
	int			numdirs;
	char		filename[128];
	char		dirlist[1024];
	char*		dirptr;
	int			i, n;
	int			dirlen;

	g_numArenas = 0;

	G_LoadArenasFromFile("scripts/arenas.txt");

	// get all arenas from .arena files
	numdirs = trap_FS_GetFileList("scripts", ".arena", dirlist, 1024 );
	dirptr  = dirlist;
	for (i = 0; i < numdirs; i++, dirptr += dirlen+1) {
		dirlen = strlen(dirptr);
		strcpy(filename, "scripts/");
		strcat(filename, dirptr);
		G_LoadArenasFromFile(filename);
	}
	trap_Print( va( "%i arenas parsed\n", g_numArenas ) );

	for( n = 0; n < g_numArenas; n++ ) {
		Info_SetValueForKey( g_arenaInfos[n], "num", va( "%i", n ) );
	}
}


/*
===============
G_GetArenaInfoByNumber
===============
*/
const char *G_GetArenaInfoByMap( const char *map ) {
	int			n;

	for( n = 0; n < g_numArenas; n++ ) {
		if( Q_stricmp( Info_ValueForKey( g_arenaInfos[n], "map" ), map ) == 0 ) {
			return g_arenaInfos[n];
		}
	}

	return NULL;
}


/*
=================
PlayerIntroSound
=================
*/
static void PlayerIntroSound( const char *modelAndSkin ) {
	char	model[MAX_QPATH];
	char	*skin;

	Q_strncpyz( model, modelAndSkin, sizeof(model) );
	skin = strrchr( model, '/' );
	if ( skin ) {
		*skin++ = '\0';
	}
	else {
		skin = model;
	}

	if( Q_stricmp( skin, "default" ) == 0 ) {
		skin = model;
	}

	trap_SendConsoleCommand( EXEC_APPEND, va( "play sounds/announcer/%s.opus\n", skin ) );
}

/*
===============
G_CountBotPlayersByName

Check connected and connecting (delay join) bots.

Returns number of bots with name on specified team or whole server if team is -1.
===============
*/
int G_CountBotPlayersByName( const char *name, int team ) {
	int			i, num;
	gclient_t	*cl;

	num = 0;
	for ( i=0 ; i< g_maxclients.integer ; i++ ) {
		cl = level.clients + i;
		if ( cl->pers.connected == CON_DISCONNECTED ) {
			continue;
		}
		if ( !(g_entities[i].r.svFlags & SVF_BOT) ) {
			continue;
		}
		if ( team >= 0 && cl->sess.sessionTeam != team ) {
			continue;
		}
		if ( name && Q_stricmp( name, cl->pers.netname ) ) {
			continue;
		}
		num++;
	}
	return num;
}

/*
===============
G_SelectRandomCharacterIndex

Get random least used character on team or whole server if team is -1.
===============
*/
static int G_SelectRandomCharacterIndex( int team ) {
	int		selection[MAX_BOTS];
	int		n, num;
	int		count, bestCount;
	int		numCharacters;
	const g_characterInfo_t *characterInfo;

	numCharacters = G_Characters_Count();
	if ( numCharacters <= 0 ) {
		return -1;
	}
	if ( numCharacters > MAX_BOTS ) {
		numCharacters = MAX_BOTS;
	}

	// don't add duplicate bots to a team if alternatives are available server-wide
	if ( team != -1 && G_CountBotPlayersByName( NULL, -1 ) < numCharacters ) {
		team = -1;
	}

	num = 0;
	bestCount = MAX_CLIENTS;
	for ( n = 0; n < numCharacters; n++ ) {
		characterInfo = G_Character_GetByIndex( n );
		if ( !characterInfo ) {
			continue;
		}

		count = G_CountBotPlayersByName( characterInfo->name, team );

		if ( count < bestCount ) {
			bestCount = count;
			num = 0;
		}

		if ( count == bestCount ) {
			selection[num++] = n;
			if ( num == MAX_BOTS ) {
				break;
			}
		}
	}

	if ( num > 0 ) {
		return selection[(int)( wired_rng_float01( G_RNG_WORLD ) * num ) % num];
	}

	return -1;
}

/*
===============
G_AddRandomBot
===============
*/
void G_AddRandomBot( int team ) {
	char	*teamstr;
	float	skill;

	skill = trap_Cvar_VariableValue( "g_skill" );
	if ( skill < 1.0f ) {
		skill = 1.0f;
	} else if ( skill > 5.0f ) {
		skill = 5.0f;
	}
	if (team == TEAM_RED) teamstr = "red";
	else if (team == TEAM_BLUE) teamstr = "blue";
	else teamstr = "free";
	trap_SendConsoleCommand( EXEC_INSERT, va("addbot random %f %s %i\n", skill, teamstr, 0) );
}

/*
===============
G_RemoveRandomBot
===============
*/
int G_RemoveRandomBot( int team ) {
	gclient_t	*cl;

	for ( int i=0 ; i< g_maxclients.integer ; i++ ) {
		cl = level.clients + i;
		if ( cl->pers.connected != CON_CONNECTED ) {
			continue;
		}
		if ( !(g_entities[i].r.svFlags & SVF_BOT) ) {
			continue;
		}
		if ( team >= 0 && cl->sess.sessionTeam != team ) {
			continue;
		}
		trap_SendConsoleCommand( EXEC_INSERT, va("clientkick %d\n", i) );
		return qtrue;
	}
	return qfalse;
}

/*
===============
G_CountHumanPlayers
===============
*/
int G_CountHumanPlayers( int team ) {
	int i, num;
	gclient_t	*cl;

	num = 0;
	for ( i=0 ; i< g_maxclients.integer ; i++ ) {
		cl = level.clients + i;
		if ( cl->pers.connected != CON_CONNECTED ) {
			continue;
		}
		if ( g_entities[i].r.svFlags & SVF_BOT ) {
			continue;
		}
		if ( team >= 0 && cl->sess.sessionTeam != team ) {
			continue;
		}
		num++;
	}
	return num;
}

/*
===============
G_CountBotPlayers

Check connected and connecting (delay join) bots.
===============
*/
int G_CountBotPlayers( int team ) {
	int i, num;
	gclient_t	*cl;

	num = 0;
	for ( i=0 ; i< g_maxclients.integer ; i++ ) {
		cl = level.clients + i;
		if ( cl->pers.connected == CON_DISCONNECTED ) {
			continue;
		}
		if ( !(g_entities[i].r.svFlags & SVF_BOT) ) {
			continue;
		}
		if ( team >= 0 && cl->sess.sessionTeam != team ) {
			continue;
		}
		num++;
	}
	return num;
}

/*
===============
G_CheckMinimumPlayers
===============
*/
/*
===============
G_RemoveLowestScoringBot

Find the connected bot with the lowest score and kick it.
Used by g_autoBots to make room for human players.
===============
*/
void G_RemoveLowestScoringBot( void ) {
	int i, lowestScore, lowestClient;
	gentity_t *ent;

	lowestScore = 999999;
	lowestClient = -1;

	for ( i = 0; i < level.maxclients; i++ ) {
		ent = &g_entities[i];
		if ( !ent->inuse ) continue;
		if ( ent->client->pers.connected != CON_CONNECTED ) continue;
		if ( !( ent->r.svFlags & SVF_BOT ) ) continue;
		if ( ent->client->ps.persistant[PERS_SCORE] < lowestScore ) {
			lowestScore = ent->client->ps.persistant[PERS_SCORE];
			lowestClient = i;
		}
	}

	if ( lowestClient >= 0 ) {
		trap_SendConsoleCommand( EXEC_INSERT, va( "clientkick %d\n", lowestClient ) );
	}
}

/*
===============
G_CheckMinimumPlayers

Automatic bot management via g_minPlayers + g_autoBots.
Ensures total players (human+bot) >= g_minPlayers.
When a human joins and total > g_minPlayers, the lowest-scoring bot is kicked.
Replaces the old bot_minplayers system.
===============
*/
void G_CheckMinimumPlayers( void ) {
	int needed, humans, bots, total;

	if ( level.intermissiontime ) return;

#if FEAT_RECAST_NAVMESH
	// The navmesh may still be baking in the background (large map, cold cache):
	// bots need it to path, and BotAISetupClient rejects a bot while it's not
	// ready. Defer the periodic fill until the mesh lands — the next tick retries,
	// so no bot is dropped, it just arrives a few seconds later on a cold cache.
	if ( !trap_Nav_IsReady() ) return;
#endif

	trap_Cvar_Update( &g_autoBots );
	trap_Cvar_Update( &g_minPlayers );

	if ( !g_autoBots.integer ) return;

	needed = g_minPlayers.integer;
	if ( needed <= 0 ) return;

	// cap to leave at least 1 slot for humans
	if ( needed >= g_maxclients.integer ) {
		needed = g_maxclients.integer - 1;
	}

	// rate-limit additions to once per 3 seconds (removals are immediate via G_CheckAutoBots)
	if ( level.lastMinPlayersCheck > level.time - 3000 ) {
		return;
	}
	level.lastMinPlayersCheck = level.time;

	if ( g_gametype.integer >= GT_TDM ) {
		// team modes: balance per-team (each team gets needed/2)
		int perTeam = needed / 2;
		if ( perTeam < 1 ) perTeam = 1;

		humans = G_CountHumanPlayers( TEAM_RED );
		bots = G_CountBotPlayers( TEAM_RED );
		if ( humans + bots < perTeam ) {
			G_AddRandomBot( TEAM_RED );
		}

		humans = G_CountHumanPlayers( TEAM_BLUE );
		bots = G_CountBotPlayers( TEAM_BLUE );
		if ( humans + bots < perTeam ) {
			G_AddRandomBot( TEAM_BLUE );
		}
	} else {
		// FFA / Duel / KOTH / LMS modes
		humans = G_CountHumanPlayers( -1 );
		bots = G_CountBotPlayers( -1 );
		total = humans + bots;

		if ( total < needed ) {
			G_AddRandomBot( TEAM_FREE );
		}
	}
}

/*
===============
G_CheckAutoBots

Called from ClientBegin (human join) and ClientDisconnect (human leave).
Immediately adjusts bot count without waiting for the periodic check.
===============
*/
void G_CheckAutoBots( void ) {
	int needed, humans, bots, total;

	if ( level.intermissiontime ) return;
	if ( !g_autoBots.integer ) return;

	needed = g_minPlayers.integer;
	if ( needed <= 0 ) return;
	if ( needed >= g_maxclients.integer ) {
		needed = g_maxclients.integer - 1;
	}

	if ( g_gametype.integer >= GT_TDM ) {
		// team modes: check each team for excess bots
		int perTeam = needed / 2;
		if ( perTeam < 1 ) perTeam = 1;

		humans = G_CountHumanPlayers( TEAM_RED );
		bots = G_CountBotPlayers( TEAM_RED );
		while ( humans + bots > perTeam && bots > 0 ) {
			G_RemoveRandomBot( TEAM_RED );
			bots--;
		}

		humans = G_CountHumanPlayers( TEAM_BLUE );
		bots = G_CountBotPlayers( TEAM_BLUE );
		while ( humans + bots > perTeam && bots > 0 ) {
			G_RemoveRandomBot( TEAM_BLUE );
			bots--;
		}
	} else {
		// FFA / Duel / KOTH / LMS: remove excess bots globally
		humans = G_CountHumanPlayers( -1 );
		bots = G_CountBotPlayers( -1 );
		total = humans + bots;

		if ( total > needed && bots > 0 ) {
			G_RemoveLowestScoringBot();
		}
	}
}

/*
===============
G_CheckBotSpawn
===============
*/
void G_CheckBotSpawn( void ) {
	int		n;

	G_CheckMinimumPlayers();

	for( n = 0; n < BOT_SPAWN_QUEUE_DEPTH; n++ ) {
		if( !botSpawnQueue[n].spawnTime ) {
			continue;
		}
		if ( botSpawnQueue[n].spawnTime > level.time ) {
			continue;
		}
		ClientBegin( botSpawnQueue[n].clientNum );
		botSpawnQueue[n].spawnTime = 0;
	}
}


/*
===============
AddBotToSpawnQueue
===============
*/
static void AddBotToSpawnQueue( int clientNum, int delay ) {
	int		n;

	for( n = 0; n < BOT_SPAWN_QUEUE_DEPTH; n++ ) {
		if( !botSpawnQueue[n].spawnTime ) {
			botSpawnQueue[n].spawnTime = level.time + delay;
			botSpawnQueue[n].clientNum = clientNum;
			return;
		}
	}

	Com_Log( SEV_WARN, LOG_CH(ch_game), "Unable to delay spawn\n" );
	ClientBegin( clientNum );
}


/*
===============
G_RemoveQueuedBotBegin

Called on client disconnect to make sure the delayed spawn
doesn't happen on a freed index
===============
*/
void G_RemoveQueuedBotBegin( int clientNum ) {
	int		n;

#if FEAT_RECAST_NAVMESH
	if ( clientNum >= 0 && clientNum < MAX_CLIENTS ) {
		level.botAttachPending[clientNum] = qfalse;
	}
#endif
	for( n = 0; n < BOT_SPAWN_QUEUE_DEPTH; n++ ) {
		if( botSpawnQueue[n].clientNum == clientNum ) {
			botSpawnQueue[n].spawnTime = 0;
			return;
		}
	}
}


/*
===============
G_BotConnect
===============
*/
qboolean G_BotConnect( int clientNum, qboolean restart ) {
	bot_settings_t	settings;
	char			userinfo[MAX_INFO_STRING];

	trap_GetUserinfo( clientNum, userinfo, sizeof(userinfo) );

	Q_strncpyz( settings.characterfile, Info_ValueForKey( userinfo, "characterfile" ), sizeof(settings.characterfile) );
	settings.skill = atof( Info_ValueForKey( userinfo, "skill" ) );

#if FEAT_RECAST_NAVMESH
	/* A bot carried over a map change reconnects in the spawn's reconnect phase,
	   before the new level's navmesh is ready: a headless server is still baking
	   it, and an integrated game does not even start loading it until the local
	   client has registered the map (SV_ClientMapLoadComplete).  BotAISetupClient
	   refuses a brain without a mesh, which dropped every carried bot (measured:
	   e1m1 -> e1m2, "Nav not ready").  Keep the client and attach the brain once
	   the mesh lands; until then the body stands. */
	if ( restart && !trap_Nav_IsReady() ) {
		level.botAttachPending[clientNum] = qtrue;
		Com_Log( SEV_DEBUG, LOG_CH(ch_game), "bot %d: brain deferred until the navmesh is ready\n", clientNum );
		return qtrue;
	}
#endif

	if (!BotAISetupClient( clientNum, &settings, restart )) {
		trap_DropClient( clientNum, "BotAISetupClient failed" );
		return qfalse;
	}

	return qtrue;
}

#if FEAT_RECAST_NAVMESH
// EXEC_APPEND can be drained again in the same command flush. Keep the
// parsed arguments out of the command buffer until Nav_Frame can run.
typedef struct {
	char name[MAX_QPATH], team[16], altname[MAX_NAME_LENGTH];
	float skill;
	int delay;
} wired_bot_request_t;
static wired_bot_request_t wired_pending_bots[MAX_CLIENTS];
static int wired_pending_count;
static void wired_drain_bot_requests( qboolean ready );

/*
===============
G_BotAttachPending

Once per frame: process pending additions and attach bots whose reconnect was deferred
(G_BotConnect) as soon as the navmesh is ready.  A bake that was seen running
and ended without a mesh will never give one: drop those bots, as the reconnect
did before.
===============
*/
void G_BotAttachPending( void ) {
	qboolean ready = trap_Nav_IsReady();
	qboolean baking = trap_Nav_IsBaking();
	int      i;

	if ( baking ) {
		level.navSawBaking = qtrue;
	}
	if ( wired_pending_count && (ready || !baking) ) wired_drain_bot_requests( ready );
	for ( i = 0; i < MAX_CLIENTS; i++ ) {
		if ( !level.botAttachPending[i] ) {
			continue;
		}
		if ( ready ) {
			level.botAttachPending[i] = qfalse;
			Com_Log( SEV_DEBUG, LOG_CH(ch_game), "bot %d: navmesh ready, attaching its brain\n", i );
			G_BotConnect( i, qtrue );
		} else if ( !baking && level.navSawBaking ) {
			level.botAttachPending[i] = qfalse;
			trap_DropClient( i, "BotAISetupClient failed" );
		}
	}
}
#endif


/*
===============
G_SetAutopilot

Hands this client's entity to the bot brain (enable), or gives control back to
the human (disable). Returns qtrue if the state actually changed.

Enable attaches a real bot_state_t through the ordinary BotAISetupClient path,
so the autopiloted client is driven by exactly the same brain, nav follower and
usercmd production as any bot — there is no second AI. The two BotAIStartFrame
loops are already gated on (botstates[i] && inuse && pers.connected) rather than
on SVF_BOT, so they pick this client up with no change, and the resulting usercmd
reaches the entity through trap_BotUserCommand. SVF_BOT is deliberately NOT set:
it is read by scoring, arena and team logic and by the bot-clip tracemask, none
of which should change just because a human handed over the controls.

Disable is the interesting direction. Restoring the view is NOT cosmetic:
ps->delta_angles holds the offset between the player's PHYSICAL mouse orientation
and their in-game view (SetClientViewAngle: delta = ANGLE2SHORT(angle) -
pers.cmd.angles), and the bot has been driving absolute angles through that same
field. Without re-deriving it, the first real usercmd after release would snap the
view from wherever the bot was looking to wherever the mouse happens to be
pointing. SetClientViewAngle( ent, ps->viewangles ) re-anchors the delta to the
CURRENT view so control returns silently — the same call with the same argument
that Cmd_Team_f uses (g_cmds.c) after it changes a client's state.
===============
*/
qboolean G_SetAutopilot( gentity_t *ent, qboolean enable ) {
	if ( !ent || !ent->client ) {
		return qfalse;
	}
	if ( ent->client->pers.autopilot == enable ) {
		return qfalse;   /* already in the requested state */
	}

	if ( enable ) {
		bot_settings_t settings;
		char           userinfo[MAX_INFO_STRING];

		trap_GetUserinfo( ent->s.number, userinfo, sizeof( userinfo ) );
		Q_strncpyz( settings.characterfile,
					Info_ValueForKey( userinfo, "characterfile" ),
					sizeof( settings.characterfile ) );
		settings.skill = atof( Info_ValueForKey( userinfo, "skill" ) );
		if ( !settings.characterfile[0] ) {
			/* A human has no characterfile in its userinfo.  The brain is loaded
			   from a Lua character profile ("characters/<name>/main.lua", the
			   only form trap_BotLoadCharacter accepts; an empty name failed with
			   "Unsupported legacy bot character file" and "couldn't load skill"),
			   so take the profile of the character the player is playing, or the
			   default model's.  Top skill: the player asked for the brain. */
			const g_characterInfo_t *ci = G_Character_GetByName( Info_ValueForKey( userinfo, "char" ) );
			if ( !ci ) {
				ci = G_Character_GetByName( DEFAULT_MODEL );
			}
			if ( !ci ) {
				return qfalse;
			}
			Q_strncpyz( settings.characterfile, ci->profilePath, sizeof( settings.characterfile ) );
			settings.skill = 5.0f;
		}

		if ( !BotAISetupClient( ent->s.number, &settings, qfalse ) ) {
			return qfalse;   /* no brain -> do not claim the client */
		}
		ent->client->pers.autopilot = qtrue;
		return qtrue;
	}

	/* ── disable: give the controls back ─────────────────────────────── */
	ent->client->pers.autopilot = qfalse;

	/* Tear the brain down. BotAIShutdownClient memsets the whole bot_state_t,
	   which clears sequencedGoal too, so no half-finished ride or jump-touch
	   sequence can re-drive the client after the handoff. */
	BotAIShutdownClient( ent->s.number, qfalse );

	/* Re-anchor delta_angles to the view the player is actually looking at, so
	   the first human usercmd does not snap the camera (see the note above). */
	SetClientViewAngle( ent, ent->client->ps.viewangles );
	return qtrue;
}

/*
===============
G_AddBot
===============
*/
static void G_AddBot( const char *name, float skill, const char *team, int delay, char *altname) {
	int				clientNum;
	int				teamNum;
	int				characterIndex;
	const g_characterInfo_t *characterInfo;
	const char		*botname;
	char			userinfo[MAX_INFO_STRING];

	// have the server allocate a client slot
	clientNum = trap_BotAllocateClient();
	if ( clientNum == -1 ) {
		Com_Log( SEV_WARN, LOG_CH(ch_game), "Unable to add bot. All player slots are in use.\n" );
		Com_Log( SEV_WARN, LOG_CH(ch_game), "Start server with more 'open' slots (or check setting of sv_maxclients cvar).\n" );
		return;
	}

	// set default team
	if( !team || !*team ) {
		if( g_gametype.integer >= GT_TDM ) {
			if( PickTeam(clientNum) == TEAM_RED) {
				team = "red";
			}
			else {
				team = "blue";
			}
		}
		else {
			team = "free";
		}
	}

	characterInfo = NULL;

	// choose a character
	if ( Q_stricmp( name, "random" ) == 0 ) {
		if ( Q_stricmp( team, "red" ) == 0 || Q_stricmp( team, "r" ) == 0 ) {
			teamNum = TEAM_RED;
		}
		else if ( Q_stricmp( team, "blue" ) == 0 || Q_stricmp( team, "b" ) == 0 ) {
			teamNum = TEAM_BLUE;
		}
		else if ( !Q_stricmp( team, "spectator" ) || !Q_stricmp( team, "s" ) ) {
			teamNum = TEAM_SPECTATOR;
		}
		else {
			teamNum = TEAM_FREE;
		}

		characterIndex = G_SelectRandomCharacterIndex( teamNum );
		if ( characterIndex >= 0 ) {
			characterInfo = G_Character_GetByIndex( characterIndex );
		}
	}
	else {
		characterInfo = G_Character_GetByName( name );
	}

	if ( !characterInfo ) {
		Com_Log( SEV_ERROR, LOG_CH(ch_game), "Error: Character '%s' not defined\n", name );
		trap_BotFreeClient( clientNum );
		return;
	}

	userinfo[0] = '\0';

	botname = characterInfo->display_name;
	if (altname && altname[0]) {
		botname = altname;
	}
	Info_SetValueForKey( userinfo, "name", botname );
	Info_SetValueForKey( userinfo, "rate", "25000" );
	Info_SetValueForKey( userinfo, "snaps", "20" );
	Info_SetValueForKey( userinfo, "skill", va("%.2f", 1.0f + 4.0f * skill) );
	Info_SetValueForKey( userinfo, "teampref", team );
	Info_SetValueForKey( userinfo, "char", characterInfo->name );
	Info_SetValueForKey( userinfo, "skin", characterInfo->skinName );
	Info_SetValueForKey( userinfo, "color1", "4" );
	Info_SetValueForKey( userinfo, "color2", "5" );
	Info_SetValueForKey( userinfo, "characterfile", characterInfo->profilePath );

	// register the userinfo
	trap_SetUserinfo( clientNum, userinfo );

	// have it connect to the game as a normal client
	if ( ClientConnect( clientNum, qtrue, qtrue ) ) {
		return;
	}

	if( delay == 0 ) {
		ClientBegin( clientNum );
		return;
	}

	AddBotToSpawnQueue( clientNum, delay );
}


#if FEAT_RECAST_NAVMESH
static void wired_drain_bot_requests( qboolean ready ) {
	int count = wired_pending_count;
	wired_pending_count = 0;
	if ( !ready ) {
		Com_Log( SEV_WARN, LOG_CH(ch_game), "Navmesh bake failed, cancelling %d bot requests\n", count );
		return;
	}
	if ( !trap_Cvar_VariableIntegerValue( "bot_enable" ) ) return;
	Com_Log( SEV_INFO, LOG_CH(ch_game), "Navmesh ready, processing %d pending bot requests\n", count );
	for ( int i = 0; i < count; ++i ) {
		wired_bot_request_t *r = &wired_pending_bots[i];
		G_AddBot( r->name, r->skill, r->team, r->delay, r->altname );
	}
	if ( trap_Cvar_VariableIntegerValue( "cl_running" ) )
		trap_SendServerCommand( -1, "loaddeferred\n" );
}
#endif

/*
===============
Svcmd_AddBot_f
===============
*/
void Svcmd_AddBot_f( void ) {
	float			skill;
	int				delay;
	char			name[MAX_TOKEN_CHARS];
	char			altname[MAX_TOKEN_CHARS];
	char			string[MAX_TOKEN_CHARS];
	char			team[MAX_TOKEN_CHARS];

	// are bots enabled?
	if ( !trap_Cvar_VariableIntegerValue( "bot_enable" ) ) {
		return;
	}

	// name
	trap_Argv( 1, name, sizeof( name ) );
	if ( !name[0] ) {
		trap_Print( "Usage: Addbot <botname> [skill 1-5] [team] [msec delay] [altname]\n" );
		return;
	}

	// skill
	trap_Argv( 2, string, sizeof( string ) );
	if ( !string[0] ) {
		skill = 4;
	}
	else {
		skill = Com_Clamp( 1, 5, atof( string ) );
	}
	skill = ( skill - 1.0f ) / 4.0f;

	// team
	trap_Argv( 3, team, sizeof( team ) );

	// delay
	trap_Argv( 4, string, sizeof( string ) );
	if ( !string[0] ) {
		delay = 0;
	}
	else {
		delay = atoi( string );
	}

	// alternative name
	trap_Argv( 5, altname, sizeof( altname ) );

#if FEAT_RECAST_NAVMESH
	if ( !trap_Nav_IsReady() && trap_Nav_IsBaking() ) {
		if ( wired_pending_count == MAX_CLIENTS ) {
			trap_Print( "Pending bot queue full\n" );
			return;
		}
		wired_bot_request_t *r = &wired_pending_bots[wired_pending_count++];
		Q_strncpyz( r->name, name, sizeof(r->name) );
		Q_strncpyz( r->team, team, sizeof(r->team) );
		Q_strncpyz( r->altname, altname, sizeof(r->altname) );
		r->skill = skill;
		r->delay = delay;
		return;
	}
#endif
	G_AddBot( name, skill, team, delay, altname );

	// if this was issued during gameplay and we are playing locally,
	// go ahead and load the bot's media immediately
	if ( level.time - level.startTime > 1000 &&
		trap_Cvar_VariableIntegerValue( "cl_running" ) ) {
		trap_SendServerCommand( -1, "loaddeferred\n" );
	}
}

/*
===============
Svcmd_BotList_f
===============
*/
void Svcmd_BotList_f( void ) {
	char name[MAX_TOKEN_CHARS];
	const g_characterInfo_t *characterInfo;

	trap_Print("^1name             model            characterfile\n");

	for ( int i = 0; i < G_Characters_Count(); i++ ) {
		characterInfo = G_Character_GetByIndex( i );
		if ( !characterInfo ) {
			continue;
		}
		Q_strncpyz( name, characterInfo->name, sizeof( name ) );
		trap_Print(va("%-16s %-16s %-20s\n", name, characterInfo->skinName, characterInfo->profilePath));
	}
}


/*
===============
G_SpawnBots
===============
*/
static void G_SpawnBots( const char *botList, int baseDelay ) {
	char		*bot;
	char		*p;
	float		skill;
	int			delay;
	char		bots[MAX_INFO_VALUE];

	skill = trap_Cvar_VariableValue( "g_skill" );
	if( skill < 1 ) {
		trap_Cvar_Set( "g_skill", "1" );
		skill = 1;
	}
	else if ( skill > 5 ) {
		trap_Cvar_Set( "g_skill", "5" );
		skill = 5;
	}
	skill = ( skill - 1.0f ) / 4.0f;

	Q_strncpyz( bots, botList, sizeof(bots) );
	p = &bots[0];
	delay = baseDelay;
	while( *p ) {
		//skip spaces
		while( *p && *p == ' ' ) {
			p++;
		}
		if( !*p ) {
			break;
		}

		// mark start of bot name
		bot = p;

		// skip until space of null
		while( *p && *p != ' ' ) {
			p++;
		}
		if( *p ) {
			*p++ = 0;
		}

		// we must add the bot this way, calling G_AddBot directly at this stage
		// does "Bad Things"
		trap_SendConsoleCommand( EXEC_INSERT, va("addbot %s %f free %i\n", bot, 1.0f + 4.0f * skill, delay) );

		delay += BOT_BEGIN_DELAY_INCREMENT;
	}
}


/*
===============
G_LoadBots
===============
*/
static void G_LoadBots( void ) {
	if ( !trap_Cvar_VariableIntegerValue( "bot_enable" ) ) {
		return;
	}
	G_Characters_Init();
}

/*
===============
G_InitBots
===============
*/
void G_InitBots( qboolean restart ) {
	int			scoreLimit;
	int			timeLimit;
	const char	*arenainfo;
	const char	*strValue;
	int			basedelay;
	char		map[MAX_QPATH];
	char		serverinfo[MAX_INFO_STRING];

	/* A reused game VM keeps this file-scope queue across map_restart; entries from the
	 * previous level would ClientBegin a client slot the new level may have reassigned. */
	memset( botSpawnQueue, 0, sizeof( botSpawnQueue ) );
#if FEAT_RECAST_NAVMESH
	wired_pending_count = 0;
#endif

	G_LoadBots();
	G_LoadArenas();

	// expose map long name to qcommon for web observer (wn_http.c reads sv_maplongname)
	{
		char mapinfo[MAX_INFO_STRING];
		char mapname[MAX_QPATH];
		const char *arenainfo;
		const char *longname;
		trap_GetServerinfo( mapinfo, sizeof(mapinfo) );
		Q_strncpyz( mapname, Info_ValueForKey( mapinfo, "mapname" ), sizeof(mapname) );
		arenainfo = G_GetArenaInfoByMap( mapname );
		longname  = arenainfo ? Info_ValueForKey( arenainfo, "longname" ) : "";
		trap_Cvar_Set( "sv_maplongname", longname[0] ? longname : mapname );
	}

	trap_Cvar_Register( &g_autoBots, "g_autoBots", "0", CVAR_SERVERINFO | CVAR_ARCHIVE );

	if( g_gameflags.integer & GF_CAMPAIGN ) {
		trap_GetServerinfo( serverinfo, sizeof(serverinfo) );
		Q_strncpyz( map, Info_ValueForKey( serverinfo, "mapname" ), sizeof(map) );
		arenainfo = G_GetArenaInfoByMap( map );
		if ( !arenainfo ) {
			return;
		}

		strValue = Info_ValueForKey( arenainfo, "g_scorelimit" );
		scoreLimit = atoi( strValue );
		if ( scoreLimit ) {
			trap_Cvar_Set( "g_scorelimit", strValue );
		}
		else {
			trap_Cvar_Set( "g_scorelimit", "0" );
		}

		strValue = Info_ValueForKey( arenainfo, "g_timelimit" );
		timeLimit = atoi( strValue );
		if ( timeLimit ) {
			trap_Cvar_Set( "g_timelimit", strValue );
		}
		else {
			trap_Cvar_Set( "g_timelimit", "0" );
		}

		if ( !scoreLimit && !timeLimit ) {
			trap_Cvar_Set( "g_scorelimit", "10" );
			trap_Cvar_Set( "g_timelimit", "0" );
		}

		basedelay = BOT_BEGIN_DELAY_BASE;
		strValue = Info_ValueForKey( arenainfo, "special" );
		if( Q_stricmp( strValue, "training" ) == 0 ) {
			basedelay += 10000;
		}

		if( !restart ) {
			G_SpawnBots( Info_ValueForKey( arenainfo, "bots" ), basedelay );
		}
	}
}
