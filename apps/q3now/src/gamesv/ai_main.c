// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//

/*****************************************************************************
 * name:		ai_main.c
 *
 * desc:		Quake3 bot AI
 *
 * $Archive: /MissionPack/code/game/ai_main.c $
 *
 *****************************************************************************/


#include "g_local.h"
#include "qcommon/q_shared.h"
#include "botlib/botlib.h"		//bot lib interface
#include "botlib/be_aas.h"
#include "botlib/be_ea.h"
#include "botlib/be_ai_char.h"
#include "botlib/be_ai_chat.h"
#include "botlib/be_ai_gen.h"
#include "botlib/be_ai_goal.h"
#include "botlib/be_ai_move.h"
#include "botlib/be_ai_weap.h"
//
#include "ai_main.h"
#include "ai_dmq3.h"
#include "ai_chat.h"
#include "ai_cmd.h"
#include "ai_dmnet.h"
#include "ai_vcmd.h"
#include "wired/bots/g_bot_scripts.h"
#include "wired/bots/g_bot_motionsim.h"

#include "qcommon/q_feats.h"
#if FEAT_RECAST_NAVMESH
#include "g_bot_nav.h"
#endif

//
#include "qcommon/wired/bot_characteristics.h"
#include "inv.h"
#include "syn.h"
LOG_DECLARE_CHANNEL( ch_botlib, "botlib" );
LOG_DECLARE_CHANNEL( ch_botai, "botlib.ai" );


//bot states
bot_state_t	*botstates[MAX_CLIENTS];
//number of bots
int numbots;
//floating point time
float floattime;
//time to do a regular update
float regularupdate_time;
//
int bot_interbreed;
int bot_interbreedmatchcount;
//
vmCvar_t bot_thinktime;
vmCvar_t bot_memorydump;
vmCvar_t bot_saveroutingcache;
vmCvar_t bot_pause;
vmCvar_t bot_report;
vmCvar_t bot_testsolid;
vmCvar_t bot_testclusters;
vmCvar_t bot_developer;
vmCvar_t bot_interbreedchar;
vmCvar_t bot_interbreedbots;
vmCvar_t bot_interbreedcycle;
vmCvar_t bot_interbreedwrite;

#if FEAT_RECAST_NAVMESH
vmCvar_t nav_botdebug;
vmCvar_t nav_waypoint_tolerance;
#endif


void ExitLevel( void );


/*
==================
BotAI_Print
==================
*/
void QDECL BotAI_Print(int type, char *fmt, ...) {
	char str[2048];
	const char *body;
	va_list ap;

	va_start(ap, fmt);
	vsnprintf(str, sizeof(str), fmt, ap);
	va_end(ap);

	// Strip a leading "[tag] " category bracket — Path PE invariant. Bot-AI
	// traces tag themselves (e.g. "[AimSet/nav-wp] ..."); the botlib.ai
	// channel now carries that identity.
	body = str;
	if ( body[0] == '[' ) {
		const char *rb = strchr( body, ']' );
		if ( rb ) {
			body = rb + 1;
			while ( *body == ' ' ) {
				body++;
			}
		}
	}

	switch(type) {
		case PRT_MESSAGE: {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "%s", body);
			break;
		}
		case PRT_WARNING: {
			Com_Log( SEV_WARN, LOG_CH(ch_botai), "Warning: %s", body );
			break;
		}
		case PRT_ERROR: {
			Com_Log( SEV_ERROR, LOG_CH(ch_botai), "Error: %s", body );
			break;
		}
		case PRT_FATAL: {
			// botlib's PRT_FATAL guards are recoverable (out-of-range
			// entnum/handle traces that return early); the engine log core
			// treats SEV_FATAL as terminating (s_errorEntered "walking dead"),
			// so map to SEV_ERROR to log loudly without aborting the server.
			Com_Log( SEV_ERROR, LOG_CH(ch_botai), "Fatal: %s", body );
			break;
		}
		case PRT_EXIT: {
			Com_Terminate( TERM_CLIENT_DROP, S_COLOR_RED "Exit: %s", str );
			break;
		}
		default: {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "unknown print type\n" );
			break;
		}
	}
}


/*
==================
BotAI_Trace
==================
*/
void BotAI_Trace(bsp_trace_t *bsptrace, vec3_t start, vec3_t mins, vec3_t maxs, vec3_t end, int passent, int contentmask) {
	trace_t trace;

	trap_Trace(&trace, start, mins, maxs, end, passent, contentmask);
	//copy the trace information
	bsptrace->allsolid = trace.allsolid;
	bsptrace->startsolid = trace.startsolid;
	bsptrace->fraction = trace.fraction;
	VectorCopy(trace.endpos, bsptrace->endpos);
	bsptrace->plane.dist = trace.plane.dist;
	VectorCopy(trace.plane.normal, bsptrace->plane.normal);
	bsptrace->plane.signbits = trace.plane.signbits;
	bsptrace->plane.type = trace.plane.type;
	bsptrace->surface.value = 0;
	bsptrace->surface.flags = trace.surfaceFlags;
	bsptrace->ent = trace.entityNum;
	bsptrace->exp_dist = 0;
	bsptrace->sidenum = 0;
	bsptrace->contents = 0;
}

/*
==================
BotAI_GetClientState
==================
*/
int BotAI_GetClientState( int clientNum, playerState_t *state ) {
	gentity_t	*ent;

	ent = &g_entities[clientNum];
	if ( !ent->inuse ) {
		return qfalse;
	}
	if ( !ent->client ) {
		return qfalse;
	}

	memcpy( state, &ent->client->ps, sizeof(playerState_t) );
	return qtrue;
}

/*
==================
BotAI_GetEntityState
==================
*/
int BotAI_GetEntityState( int entityNum, entityState_t *state ) {
	gentity_t	*ent;

	ent = &g_entities[entityNum];
	memset( state, 0, sizeof(entityState_t) );
	if (!ent->inuse) return qfalse;
	if (!ent->r.linked) return qfalse;
	if (ent->r.svFlags & SVF_NOCLIENT) return qfalse;
	memcpy( state, &ent->s, sizeof(entityState_t) );
	return qtrue;
}

/*
==================
BotAI_GetSnapshotEntity
==================
*/
int BotAI_GetSnapshotEntity( int clientNum, int sequence, entityState_t *state ) {
	int		entNum;

	entNum = trap_BotGetSnapshotEntity( clientNum, sequence );
	if ( entNum == -1 ) {
		memset(state, 0, sizeof(entityState_t));
		return -1;
	}

	BotAI_GetEntityState( entNum, state );

	return sequence + 1;
}

/*
==================
BotAI_BotInitialChat
==================
*/
void QDECL BotAI_BotInitialChat( bot_state_t *bs, char *type, ... ) {
	int		i, mcontext;
	va_list	ap;
	char	*p;
	char	*vars[MAX_MATCHVARIABLES];

	// Lua bots use event-driven Lua chat functions; skip legacy template pipeline entirely
	if ( bs->wiredIntelActive ) {
		return;
	}

	memset(vars, 0, sizeof(vars));
	va_start(ap, type);
	p = va_arg(ap, char *);
	for (i = 0; i < MAX_MATCHVARIABLES; i++) {
		if( !p ) {
			break;
		}
		vars[i] = p;
		p = va_arg(ap, char *);
	}
	va_end(ap);

	mcontext = BotSynonymContext(bs);

	trap_BotInitialChat( bs->cs, type, mcontext, vars[0], vars[1], vars[2], vars[3], vars[4], vars[5], vars[6], vars[7] );
}


/*
==================
BotTestAAS
==================
*/
void BotTestAAS(vec3_t origin) {
	int areanum;
	aas_areainfo_t info;

	trap_Cvar_Update(&bot_testsolid);
	trap_Cvar_Update(&bot_testclusters);
	if (bot_testsolid.integer) {
	}
	else if (bot_testclusters.integer) {
	}
}

/*
==================
BotReportStatus
==================
*/
void BotReportStatus(bot_state_t *bs) {
	char goalname[MAX_MESSAGE_SIZE];
	char netname[MAX_MESSAGE_SIZE];
	char *leader, flagstatus[32];
	//
	ClientName(bs->client, netname, sizeof(netname));
	if (Q_stricmp(netname, bs->directives.teamleader) == 0) leader = "L";
	else leader = " ";

	strcpy(flagstatus, "  ");
	if (gametype == GT_CTF) {
		if (BotCTFCarryingFlag(bs)) {
			if (BotTeam(bs) == TEAM_RED) strcpy(flagstatus, S_COLOR_RED"F ");
			else strcpy(flagstatus, S_COLOR_BLUE"F ");
		}
	}
	else if (gametype == GT_1FCTF) {
		if (Bot1FCTFCarryingFlag(bs)) {
			if (BotTeam(bs) == TEAM_RED) strcpy(flagstatus, S_COLOR_RED"F ");
			else strcpy(flagstatus, S_COLOR_BLUE"F ");
		}
	}
#if FEAT_HARVESTER
	else if (gametype == GT_HARVESTER) {
		if (BotHarvesterCarryingCubes(bs)) {
			if (BotTeam(bs) == TEAM_RED) Com_sprintf(flagstatus, sizeof(flagstatus), S_COLOR_RED"%2d", bs->inventory[INVENTORY_REDCUBE]);
			else Com_sprintf(flagstatus, sizeof(flagstatus), S_COLOR_BLUE"%2d", bs->inventory[INVENTORY_BLUECUBE]);
		}
	}
#endif

	switch(bs->ltgtype) {
		case LTG_TEAMHELP:
		{
			EasyClientName(bs->teammate, goalname, sizeof(goalname));
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: helping %s\n", netname, leader, flagstatus, goalname);
			break;
		}
		case LTG_TEAMACCOMPANY:
		{
			EasyClientName(bs->teammate, goalname, sizeof(goalname));
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: accompanying %s\n", netname, leader, flagstatus, goalname);
			break;
		}
		case LTG_DEFENDKEYAREA:
		{
			WiredIntel_GoalName(bs->teamgoal.number, goalname, sizeof(goalname));
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: defending %s\n", netname, leader, flagstatus, goalname);
			break;
		}
		case LTG_GETITEM:
		{
			WiredIntel_GoalName(bs->teamgoal.number, goalname, sizeof(goalname));
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: getting item %s\n", netname, leader, flagstatus, goalname);
			break;
		}
		case LTG_KILL:
		{
			ClientName(bs->teamgoal.entitynum, goalname, sizeof(goalname));
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: killing %s\n", netname, leader, flagstatus, goalname);
			break;
		}
		case LTG_CAMP:
		case LTG_CAMPORDER:
		{
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: camping\n", netname, leader, flagstatus);
			break;
		}
		case LTG_PATROL:
		{
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: patrolling\n", netname, leader, flagstatus);
			break;
		}
		case LTG_GETFLAG:
		{
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: capturing flag\n", netname, leader, flagstatus);
			break;
		}
		case LTG_RUSHBASE:
		{
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: rushing base\n", netname, leader, flagstatus);
			break;
		}
		case LTG_RETURNFLAG:
		{
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: returning flag\n", netname, leader, flagstatus);
			break;
		}
		case LTG_ATTACKENEMYBASE:
		{
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: attacking the enemy base\n", netname, leader, flagstatus);
			break;
		}
		case LTG_HARVEST:
		{
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: harvesting\n", netname, leader, flagstatus);
			break;
		}
		default:
		{
			BotAI_Print(PRT_MESSAGE, "%-20s%s%s: roaming\n", netname, leader, flagstatus);
			break;
		}
	}
}

/*
==================
BotTeamplayReport
==================
*/
void BotTeamplayReport(void) {
	int i;
	char buf[MAX_INFO_STRING];

	BotAI_Print(PRT_MESSAGE, S_COLOR_RED"RED\n");
	for (i = 0; i < level.maxclients; i++) {
		//
		if ( !botstates[i] || !botstates[i]->inuse ) continue;
		//
		trap_GetConfigstring(CS_PLAYERS+i, buf, sizeof(buf));
		//if no config string or no name
		if (!strlen(buf) || !strlen(Info_ValueForKey(buf, "n"))) continue;
		//skip spectators
		if (atoi(Info_ValueForKey(buf, "t")) == TEAM_RED) {
			BotReportStatus(botstates[i]);
		}
	}
	BotAI_Print(PRT_MESSAGE, S_COLOR_BLUE"BLUE\n");
	for (i = 0; i < level.maxclients; i++) {
		//
		if ( !botstates[i] || !botstates[i]->inuse ) continue;
		//
		trap_GetConfigstring(CS_PLAYERS+i, buf, sizeof(buf));
		//if no config string or no name
		if (!strlen(buf) || !strlen(Info_ValueForKey(buf, "n"))) continue;
		//skip spectators
		if (atoi(Info_ValueForKey(buf, "t")) == TEAM_BLUE) {
			BotReportStatus(botstates[i]);
		}
	}
}

/*
==================
BotSetInfoConfigString
==================
*/
void BotSetInfoConfigString(bot_state_t *bs) {
	char goalname[MAX_MESSAGE_SIZE];
	char netname[MAX_MESSAGE_SIZE];
	char action[MAX_MESSAGE_SIZE];
	char *leader, carrying[32];
	const char *cs;
	bot_goal_t goal;
	//
	ClientName(bs->client, netname, sizeof(netname));
	if (Q_stricmp(netname, bs->directives.teamleader) == 0) leader = "L";
	else leader = " ";

	strcpy(carrying, "  ");
	if (gametype == GT_CTF) {
		if (BotCTFCarryingFlag(bs)) {
			strcpy(carrying, "F ");
		}
	}
	else if (gametype == GT_1FCTF) {
		if (Bot1FCTFCarryingFlag(bs)) {
			strcpy(carrying, "F ");
		}
	}
#if FEAT_HARVESTER
	else if (gametype == GT_HARVESTER) {
		if (BotHarvesterCarryingCubes(bs)) {
			if (BotTeam(bs) == TEAM_RED) Com_sprintf(carrying, sizeof(carrying), "%2d", bs->inventory[INVENTORY_REDCUBE]);
			else Com_sprintf(carrying, sizeof(carrying), "%2d", bs->inventory[INVENTORY_BLUECUBE]);
		}
	}
#endif

	switch(bs->ltgtype) {
		case LTG_TEAMHELP:
		{
			EasyClientName(bs->teammate, goalname, sizeof(goalname));
			Com_sprintf(action, sizeof(action), "helping %s", goalname);
			break;
		}
		case LTG_TEAMACCOMPANY:
		{
			EasyClientName(bs->teammate, goalname, sizeof(goalname));
			Com_sprintf(action, sizeof(action), "accompanying %s", goalname);
			break;
		}
		case LTG_DEFENDKEYAREA:
		{
			WiredIntel_GoalName(bs->teamgoal.number, goalname, sizeof(goalname));
			Com_sprintf(action, sizeof(action), "defending %s", goalname);
			break;
		}
		case LTG_GETITEM:
		{
			WiredIntel_GoalName(bs->teamgoal.number, goalname, sizeof(goalname));
			Com_sprintf(action, sizeof(action), "getting item %s", goalname);
			break;
		}
		case LTG_KILL:
		{
			ClientName(bs->teamgoal.entitynum, goalname, sizeof(goalname));
			Com_sprintf(action, sizeof(action), "killing %s", goalname);
			break;
		}
		case LTG_CAMP:
		case LTG_CAMPORDER:
		{
			Com_sprintf(action, sizeof(action), "camping");
			break;
		}
		case LTG_PATROL:
		{
			Com_sprintf(action, sizeof(action), "patrolling");
			break;
		}
		case LTG_GETFLAG:
		{
			Com_sprintf(action, sizeof(action), "capturing flag");
			break;
		}
		case LTG_RUSHBASE:
		{
			Com_sprintf(action, sizeof(action), "rushing base");
			break;
		}
		case LTG_RETURNFLAG:
		{
			Com_sprintf(action, sizeof(action), "returning flag");
			break;
		}
		case LTG_ATTACKENEMYBASE:
		{
			Com_sprintf(action, sizeof(action), "attacking the enemy base");
			break;
		}
		case LTG_HARVEST:
		{
			Com_sprintf(action, sizeof(action), "harvesting");
			break;
		}
		default:
		{
			trap_BotGetTopGoal(bs->gs, &goal);
			WiredIntel_GoalName(goal.number, goalname, sizeof(goalname));
			Com_sprintf(action, sizeof(action), "roaming %s", goalname);
			break;
		}
	}
  	cs = va("l\\%s\\c\\%s\\a\\%s",
				leader,
				carrying,
				action);
  	trap_SetConfigstring (CS_BOTINFO + bs->client, cs);
}

/*
==============
BotUpdateInfoConfigStrings
==============
*/
void BotUpdateInfoConfigStrings(void) {
	char buf[MAX_INFO_STRING];

	for (int i = 0; i < level.maxclients; i++) {
		//
		if ( !botstates[i] || !botstates[i]->inuse )
			continue;
		//
		trap_GetConfigstring(CS_PLAYERS+i, buf, sizeof(buf));
		//if no config string or no name
		if (!strlen(buf) || !strlen(Info_ValueForKey(buf, "n")))
			continue;
		BotSetInfoConfigString(botstates[i]);
	}
}

/*
==============
BotInterbreedBots
==============
*/
void BotInterbreedBots(void) {
	float ranks[MAX_CLIENTS];
	int parent1, parent2, child;
	int i;

	// get rankings for all the bots
	for (i = 0; i < MAX_CLIENTS; i++) {
		if ( botstates[i] && botstates[i]->inuse ) {
			ranks[i] = botstates[i]->num_kills * 2 - botstates[i]->num_deaths;
		}
		else {
			ranks[i] = -1;
		}
	}

	if (trap_GeneticParentsAndChildSelection(MAX_CLIENTS, ranks, &parent1, &parent2, &child)) {
		trap_BotInterbreedGoalFuzzyLogic(botstates[parent1]->gs, botstates[parent2]->gs, botstates[child]->gs);
		trap_BotMutateGoalFuzzyLogic(botstates[child]->gs, 1);
	}
	// reset the kills and deaths
	for (i = 0; i < MAX_CLIENTS; i++) {
		if (botstates[i] && botstates[i]->inuse) {
			botstates[i]->num_kills = 0;
			botstates[i]->num_deaths = 0;
		}
	}
}

/*
==============
BotWriteInterbreeded
==============
*/
void BotWriteInterbreeded(char *filename) {
	float rank, bestrank;
	int i, bestbot;

	bestrank = 0;
	bestbot = -1;
	// get the best bot
	for (i = 0; i < MAX_CLIENTS; i++) {
		if ( botstates[i] && botstates[i]->inuse ) {
			rank = botstates[i]->num_kills * 2 - botstates[i]->num_deaths;
		}
		else {
			rank = -1;
		}
		if (rank > bestrank) {
			bestrank = rank;
			bestbot = i;
		}
	}
	if (bestbot >= 0) {
		//write out the new goal fuzzy logic
		trap_BotSaveGoalFuzzyLogic(botstates[bestbot]->gs, filename);
	}
}

/*
==============
BotInterbreedEndMatch

add link back into ExitLevel?
==============
*/
void BotInterbreedEndMatch(void) {

	if (!bot_interbreed) return;
	bot_interbreedmatchcount++;
	if (bot_interbreedmatchcount >= bot_interbreedcycle.integer) {
		bot_interbreedmatchcount = 0;
		//
		trap_Cvar_Update(&bot_interbreedwrite);
		if (strlen(bot_interbreedwrite.string)) {
			BotWriteInterbreeded(bot_interbreedwrite.string);
			trap_Cvar_Set("bot_interbreedwrite", "");
		}
		BotInterbreedBots();
	}
}

/*
==============
BotInterbreeding
==============
*/
void BotInterbreeding(void) {
	int i;

	trap_Cvar_Update(&bot_interbreedchar);
	if (!strlen(bot_interbreedchar.string)) return;
	//make sure we are in duel mode
	if (gametype != GT_DUEL) {
		trap_Cvar_Set("g_gametype", va("%d", GT_DUEL));
		ExitLevel();
		return;
	}
	//shutdown all the bots
	for (i = 0; i < MAX_CLIENTS; i++) {
		if (botstates[i] && botstates[i]->inuse) {
			BotAIShutdownClient(botstates[i]->client, qfalse);
		}
	}
	//make sure all item weight configs are reloaded and Not shared
	trap_BotLibVarSet("bot_reloadcharacters", "1");
	//add a number of bots using the desired bot character
	for (i = 0; i < bot_interbreedbots.integer; i++) {
		trap_SendConsoleCommand( EXEC_INSERT, va("addbot %s 4 free %i %s%d\n",
						bot_interbreedchar.string, i * 50, bot_interbreedchar.string, i) );
	}
	//
	trap_Cvar_Set("bot_interbreedchar", "");
	bot_interbreed = qtrue;
}

/*
==============
BotEntityInfo
==============
*/
void BotEntityInfo(int entnum, aas_entityinfo_t *info) {
	/* Under Recast, AAS entity tracking is not initialized (aasworld.loaded==false),
	   so trap_AAS_EntityInfo returns zeroed data with valid=false, making BotFindEnemy
	   skip every client.  Read live state directly from g_entities[] and level.clients[]. */
	gentity_t *gent;
	memset(info, 0, sizeof(aas_entityinfo_t));
	if (entnum < 0 || entnum >= MAX_GENTITIES) return;
	/* number identifies the slot even when it is not valid: EntityIsDead and other
	   per-entity tests branch on it, and a freed slot left at 0 was read as client 0
	   (a freed monster corpse "alive" whenever client 0 was). valid stays qfalse. */
	info->number = entnum;
	gent = &g_entities[entnum];
	if (!gent->inuse) return;

	info->valid      = qtrue;
	info->number     = entnum;
	info->type       = gent->s.eType;
	info->flags      = gent->s.eFlags;
	info->weapon     = gent->s.weapon;
	info->modelindex = gent->s.modelindex;
	VectorCopy(gent->r.currentOrigin, info->origin);
	VectorCopy(gent->r.currentOrigin, info->lastvisorigin);
	VectorCopy(gent->r.currentOrigin, info->old_origin);
	VectorCopy(gent->r.mins,          info->mins);
	VectorCopy(gent->r.maxs,          info->maxs);
	VectorCopy(gent->r.currentAngles, info->angles);
	VectorCopy(gent->s.pos.trDelta,   info->velocity);

	if (entnum < MAX_CLIENTS) {
		gclient_t *cl = &level.clients[entnum];
		if (cl->pers.connected == CON_CONNECTED) {
			int pw;
			/* Prefer playerState origin — more accurate than r.currentOrigin for clients. */
			VectorCopy(cl->ps.origin,     info->origin);
			VectorCopy(cl->ps.origin,     info->lastvisorigin);
			VectorCopy(cl->ps.origin,     info->old_origin);
			VectorCopy(cl->ps.velocity,   info->velocity);
			/* Use view angles for the InFieldOfVision check ("is bot in enemy's FOV"). */
			VectorCopy(cl->ps.viewangles, info->angles);
			/* Build powerup bitmask for EntityIs* helpers (powerups[] stores expiry times). */
			for (pw = 0; pw < PW_NUM_POWERUPS; pw++) {
				if (cl->ps.powerups[pw] > level.time) {
					info->powerups |= (1 << pw);
				}
			}
		}
	}
}

/*
==============
NumBots
==============
*/
int NumBots(void) {
	return numbots;
}

/*
==============
BotTeamLeader
==============
*/
int BotTeamLeader(bot_state_t *bs) {
	int leader;

	leader = ClientFromName(bs->directives.teamleader);
	if (leader < 0) return qfalse;
	if (!botstates[leader] || !botstates[leader]->inuse) return qfalse;
	return qtrue;
}

/*
==============
AngleDifference
==============
*/
float AngleDifference(float ang1, float ang2) {
	float diff;

	diff = ang1 - ang2;
	if (ang1 > ang2) {
		if (diff > 180.0) diff -= 360.0;
	}
	else {
		if (diff < -180.0) diff += 360.0;
	}
	return diff;
}

/*
==============
BotChangeViewAngle
==============
*/
float BotChangeViewAngle(float angle, float ideal_angle, float speed) {
	float move;

	angle = AngleMod(angle);
	ideal_angle = AngleMod(ideal_angle);
	if (angle == ideal_angle) return angle;
	move = ideal_angle - angle;
	if (ideal_angle > angle) {
		if (move > 180.0) move -= 360.0;
	}
	else {
		if (move < -180.0) move += 360.0;
	}
	if (move > 0) {
		if (move > speed) move = speed;
	}
	else {
		if (move < -speed) move = -speed;
	}
	return AngleMod(angle + move);
}

/*
==============
BotChangeViewAngles
==============
*/
/*
==============
BotViewIntegrate

The bot's view model: moves bs->viewangles toward bs->ideal_viewangles over
thinktime seconds of game time ending at timeMs.  Writes only the view fields
of bs (viewangles, viewanglespeed, the pitch fold of ideal_viewangles), so a
motion planner can run it on a copy of the bot state to predict the view of a
later frame.  BotChangeViewAngles is this plus its logs and the EA view.
==============
*/
void BotViewIntegrate(bot_state_t *bs, float thinktime, int timeMs) {
	float diff;

	if (bs->ideal_viewangles[PITCH] > 180) bs->ideal_viewangles[PITCH] -= 360;
	//
	// Lua bots roaming (no current enemy): sweep the view ±45° around the movement
	// direction so the bot visually scans while detecting out-of-path targets.
	// Triangle-wave period ~4 s, phase-shifted per client to avoid synchronised panning.
	//
	// The offset is a TARGET for this frame's integration, never written back into
	// ideal_viewangles. Adding it in place made it accumulate on every call — and
	// this runs on every SV_BotFrame, including the zero-elapsed ones (3 per tick
	// headless, display-rate/20 in a client) — so the yaw target drifted by several
	// times 45° between thinks. It is also off while strafe-jumping: there the view
	// IS the steering input, and a scan turns the forward press sideways.
	float yawScan = 0.0f;
	if ( bs->wiredIntelActive && bs->enemy < 0 && !bs->strafejump_active ) {
		/* Game time, not FloatTime(): the wall clock made the view (and through
		   it the strafe-jump take-off) depend on how busy the machine was.  The
		   same build gave the arena1 nav trace 172 lines on a quiet machine and
		   200 under load, and an unrelated change that only added CPU work moved
		   the first turn by 0.1 deg and dropped the run's hops. */
		float sc = ( (float)timeMs * 0.001f + bs->client * 1.3f ) * 0.25f;
		sc -= (int)sc;  // fractional part [0, 1)
		float scanOfs = ( sc < 0.5f ) ? ( sc * 4.0f - 1.0f ) : ( 3.0f - sc * 4.0f );
		yawScan = scanOfs * 45.0f;
	}

	/* Unified aim model: skill-parameterized critically-damped approach.
	 * aim_skill drives both convergence rate (accel) and max angular velocity (maxvel).
	 * No oscillation: viewanglespeed converges asymptotically to desired_speed. */
	float aim_skill, maxvel;
	if (bs->enemy >= 0) {
		aim_skill = Com_Clamp( 0.0f, 1.0f, WiredIntel_ProfileFieldOr( bs, WI_PROFILE_TRACKING, 0.5f ) );
		maxvel = 180.0f + aim_skill * 1620.0f;  // 180..1800 deg/s
	} else {
		aim_skill = 0.05f;
		maxvel = 261.0f;  // low-skill roam speed
	}
	if ( bs->wiredIntelActive ) {
		float capDegPerSec = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_VIEW_MAXCHANGE, 1800.0f );  // view_maxchange deg/s; Q3 ceiling default
		if ( maxvel > capDegPerSec ) maxvel = capDegPerSec;
	}
	float accel = 2.0f + aim_skill * 18.0f;  // 2..20 — reaction time feel

	/* SELF-HEALING VIEW STATE.  viewanglespeed/viewangles are integrator state carried
	 * across frames, so ONE non-finite value is permanent: NaN propagates through every
	 * arithmetic step, and it cannot be clamped out because `>` and `<` are BOTH false
	 * against NaN — the comparisons at the bottom of the loop silently pass it through,
	 * AngleMod preserves it, and the bot's aim is dead for the rest of its life.
	 * Measured on the e1m1 specimen: 3,540 of 3,540 samples reported spd=(nan nan),
	 * NaN from the very first sample, with the bot unable to turn at all.
	 *
	 * The recovery is therefore a POSITIVE test, NOT another clamp: `x == x` is the one
	 * predicate NaN answers distinctly (false only for NaN), whereas a fix built on more
	 * `>`/`<` comparisons would repeat the exact trap that made this permanent.
	 * Re-seeding the SPEED to zero is the neutral state — a stationary integrator — and
	 * re-seeding a non-finite ANGLE from the ideal, which is recomputed every frame from
	 * live aim, restores a usable heading without inventing one.  On healthy frames both
	 * tests pass and nothing is written, so the aim curve is bit-for-bit unchanged.
	 * (Infinities are not tested separately: an infinite speed becomes NaN on the very
	 * next `delta` subtraction and is healed then, and no arithmetic here can produce an
	 * infinity once thinktime is non-zero.) */
	for (int i = 0; i < 2; i++) {
		if ( !( bs->viewanglespeed[i] == bs->viewanglespeed[i] ) ) {
			bs->viewanglespeed[i] = 0.0f;
		}
		if ( !( bs->viewangles[i] == bs->viewangles[i] ) ) {
			bs->viewangles[i] = ( bs->ideal_viewangles[i] == bs->ideal_viewangles[i] )
			                  ? bs->ideal_viewangles[i] : 0.0f;
		}
	}

	/* A zero-length frame is a NO-OP, not an error case: no time has passed, so the
	 * view cannot have changed, and there is nothing to integrate.  Computing it anyway
	 * divides by zero — desired_speed becomes +/-inf, then inf*0 makes viewanglespeed
	 * NaN, which the block above now heals but which should never be produced in the
	 * first place.  Measured: elapsed_time is 0 on 9,334 of 14,000 samples (66.7%) at
	 * this call site, so this is the COMMON path, not an edge case.  Returning here
	 * leaves viewangles exactly as they were and still publishes them, so the frame's
	 * usercmd carries the same view the previous frame ended with. */
	if ( thinktime <= 0.0f ) {
		if (bs->viewangles[PITCH] > 180) bs->viewangles[PITCH] -= 360;
		return;
	}

	/* FRAME-TIME INDEPENDENCE.  The gains were tuned at the 50 ms server frame
	 * (sv_fps 20), where one step closes aim_skill of the error and, at
	 * aim_skill 1, accel*step is exactly 1.  Stepping once per frame with the
	 * frame's own length made the per-second behaviour a function of the
	 * frame: the gain diff*aim_skill/thinktime doubles the turn rate per
	 * second at 25 ms and halves it at 100 ms, and at >= 75 ms a tracking
	 * skill of >= 0.75 overshoots into a limit cycle that only maxvel bounds
	 * (measured: view pitch past 60 deg, staring 2.2-2.4 s after a fight at
	 * 100 ms frames).  So the gain is fixed to the 50 ms reference and the
	 * frame is integrated in sub-steps no longer than it: at 50 ms this is one
	 * step with the old arithmetic, longer frames take several reference-sized
	 * steps, shorter frames one shorter step with the same per-second gain. */
	{
		const float refStep = 0.05f;
		int nsub = (int)( thinktime / refStep );   /* ceil, without libm in the VM */
		if ( nsub * refStep < thinktime - 1e-4f ) nsub++;
		if ( nsub < 1 ) nsub = 1;
		const float h = thinktime / nsub;
		for (int i = 0; i < 2; i++) {
			bs->viewangles[i]       = AngleMod(bs->viewangles[i]);
			bs->ideal_viewangles[i] = AngleMod(bs->ideal_viewangles[i]);
			const float target = ( i == YAW ) ? AngleMod( bs->ideal_viewangles[i] + yawScan )
			                                  : bs->ideal_viewangles[i];
			for (int s = 0; s < nsub; s++) {
				diff = AngleDifference(target, bs->viewangles[i]);
				float desired_speed = diff * aim_skill / refStep;
				float delta = desired_speed - bs->viewanglespeed[i];
				bs->viewanglespeed[i] += delta * accel * h;
				if (bs->viewanglespeed[i] >  maxvel) bs->viewanglespeed[i] =  maxvel;
				if (bs->viewanglespeed[i] < -maxvel) bs->viewanglespeed[i] = -maxvel;
				bs->viewangles[i] += bs->viewanglespeed[i] * h;
				bs->viewangles[i] = AngleMod(bs->viewangles[i]);
			}
		}
	}

	//bs->viewangles[PITCH] = 0;
	if (bs->viewangles[PITCH] > 180) bs->viewangles[PITCH] -= 360;
}

/*
==============
BotChangeViewAngles
==============
*/
void BotChangeViewAngles(bot_state_t *bs, float thinktime) {
	if (bs->ideal_viewangles[PITCH] > 180) bs->ideal_viewangles[PITCH] -= 360;
	if ( bs->wiredIntelActive && bs->enemy >= 0 && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 ) {
		static int s_viewLogTick[MAX_CLIENTS];
		if ( ++s_viewLogTick[bs->client] % 6 == 0 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "c=%d view=(%.1f %.1f) ideal=(%.1f %.1f) spd=(%.1f %.1f)\n",
				bs->client,
				bs->viewangles[PITCH], bs->viewangles[YAW],
				bs->ideal_viewangles[PITCH], bs->ideal_viewangles[YAW],
				bs->viewanglespeed[PITCH], bs->viewanglespeed[YAW] );
		}
	}

	if ( bs->wiredIntelActive && bs->enemy >= 0 && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
		static int s_viewChangeTick[MAX_CLIENTS];
		if ( ++s_viewChangeTick[bs->client] % 6 == 0 ) {
			float dbg_skill = Com_Clamp( 0.0f, 1.0f, WiredIntel_ProfileFieldOr( bs, WI_PROFILE_TRACKING, 0.5f ) );
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d actual=(%.1f %.1f) ideal=(%.1f %.1f) skill=%.3f\n",
				bs->client,
				bs->viewangles[PITCH], bs->viewangles[YAW],
				bs->ideal_viewangles[PITCH], bs->ideal_viewangles[YAW],
				dbg_skill );
		}
	}
	BotViewIntegrate(bs, thinktime, level.time);
	//elementary action: view
	trap_EA_View(bs->client, bs->viewangles);
}

/*
==============
BotInputToUserCommand
==============
*/
void BotInputToUserCommand(bot_input_t *bi, usercmd_t *ucmd, int delta_angles[3], int time) {
	vec3_t angles, forward, right;
	short temp;
	int j;
	float f, r, u, m;

	//clear the whole structure
	memset(ucmd, 0, sizeof(usercmd_t));
	//the duration for the user command in milli seconds
	ucmd->serverTime = time;
	//
	if (bi->actionflags & ACTION_DELAYEDJUMP) {
		bi->actionflags |= ACTION_JUMP;
		bi->actionflags &= ~ACTION_DELAYEDJUMP;
	}
	//set the buttons
	if (bi->actionflags & ACTION_RESPAWN) ucmd->buttons = BUTTON_ATTACK_PRI;
	if (bi->actionflags & ACTION_ATTACK_PRI) ucmd->buttons |= BUTTON_ATTACK_PRI;
	if (bi->actionflags & ACTION_ATTACK_SEC) ucmd->buttons |= BUTTON_ATTACK_SEC;
	if (bi->actionflags & ACTION_TALK) ucmd->buttons |= BUTTON_TALK;
	if (bi->actionflags & ACTION_GESTURE) ucmd->buttons |= BUTTON_GESTURE;
	if (bi->actionflags & ACTION_USE) ucmd->buttons |= BUTTON_USE_HOLDABLE;
	if (bi->actionflags & ACTION_WALK) ucmd->buttons |= BUTTON_WALKING;
	//
	ucmd->weapon = bi->weapon;
	//set the view angles
	//NOTE: the ucmd->angles are the angles WITHOUT the delta angles
	ucmd->angles[PITCH] = ANGLE2SHORT(bi->viewangles[PITCH]);
	ucmd->angles[YAW] = ANGLE2SHORT(bi->viewangles[YAW]);
	ucmd->angles[ROLL] = ANGLE2SHORT(bi->viewangles[ROLL]);
	//subtract the delta angles
	for (j = 0; j < 3; j++) {
		temp = ucmd->angles[j] - delta_angles[j];
		/*NOTE: disabled because temp should be mod first
		if ( j == PITCH ) {
			// don't let the player look up or down more than 90 degrees
			if ( temp > 16000 ) temp = 16000;
			else if ( temp < -16000 ) temp = -16000;
		}
		*/
		ucmd->angles[j] = temp;
	}
	//NOTE: movement is relative to the REAL view angles
	//get the horizontal forward and right vector
	//get the pitch in the range [-180, 180]
	if (bi->dir[2]) angles[PITCH] = bi->viewangles[PITCH];
	else angles[PITCH] = 0;
	angles[YAW] = bi->viewangles[YAW];
	angles[ROLL] = 0;
	AngleVectors(angles, forward, right, NULL);
	//bot input speed is in the range [0, 400]
	bi->speed = bi->speed * 127 / 400;
	//set the view independent movement
	f = DotProduct(forward, bi->dir);
	r = DotProduct(right, bi->dir);
	u = fabs(forward[2]) * bi->dir[2];
	m = fabs(f);

	if (fabs(r) > m) {
		m = fabs(r);
	}

	if (fabs(u) > m) {
		m = fabs(u);
	}

	if (m > 0) {
		f *= bi->speed / m;
		r *= bi->speed / m;
		u *= bi->speed / m;
	}

	ucmd->forwardmove = f;
	ucmd->rightmove = r;
	ucmd->upmove = u;

	if (bi->actionflags & ACTION_MOVEFORWARD) ucmd->forwardmove = 127;
	if (bi->actionflags & ACTION_MOVEBACK) ucmd->forwardmove = -127;
	if (bi->actionflags & ACTION_MOVELEFT) ucmd->rightmove = -127;
	if (bi->actionflags & ACTION_MOVERIGHT) ucmd->rightmove = 127;
	//moveup/movedown (swim up/down, climb ladders): EA_MoveUp/EA_MoveDown set these,
	//but nothing turned them into upmove, so the actions were dead
	if (bi->actionflags & ACTION_MOVEUP) ucmd->upmove = 127;
	if (bi->actionflags & ACTION_MOVEDOWN) ucmd->upmove = -127;
	//jump/moveup
	if (bi->actionflags & ACTION_JUMP) ucmd->upmove = 127;
	//crouch/movedown
	if (bi->actionflags & ACTION_CROUCH) ucmd->upmove = -127;
}

/*
==============
BotUpdateInput
==============
*/
/*
==============
BotInputAudit

Report only (wi_inputaudit 1, default 0): what this frame's usercmd asks physics to
do, beside what the brain wanted. One line per bot frame with time:
  idealIn   the ideal view the think left; ideal = after this frame's view model
  view      the view the cmd carries, in world angles (cmd angles + delta angles)
  enemyAng  eye -> enemy origin, the aim a perfect shot would use
  dir/spd   the brain's movement intent; cmdDir the world direction rebuilt from
            forwardmove/rightmove on the cmd's yaw, as Pmove reads it
  disp      the origin change since the previous audited frame (what physics did)
  ground / solid  ground entity, and whether the player box starts in solid
The autopilot player runs the same path, so its line is the same line. Nothing
here writes bot state.
==============
*/
static void BotInputAudit( bot_state_t *bs, const bot_input_t *bi, const vec3_t idealIn, int elapsed_time ) {
	static vec3_t s_lastOrigin[MAX_CLIENTS];
	static int s_haveLast[MAX_CLIENTS];
	static int s_lastEnemy[MAX_CLIENTS];
	gentity_t *ent = &g_entities[bs->client];
	gclient_t *cl = ent->client;
	const usercmd_t *uc = &bs->lastucmd;
	vec3_t org, disp = { 0, 0, 0 }, view, flat, fwd, right, cmdDir, enemyAng = { 0, 0, 0 };
	trace_t tr;
	int j, enemyOk = 0;

	if ( !cl || bs->client < 0 || bs->client >= MAX_CLIENTS ) {
		return;
	}
	VectorCopy( cl->ps.origin, org );
	if ( s_haveLast[bs->client] ) {
		VectorSubtract( org, s_lastOrigin[bs->client], disp );
	}
	VectorCopy( org, s_lastOrigin[bs->client] );
	s_haveLast[bs->client] = 1;

	for ( j = 0; j < 3; j++ ) {
		view[j] = SHORT2ANGLE( (short)( uc->angles[j] + bs->cur_ps.delta_angles[j] ) );
	}
	VectorSet( flat, 0.0f, view[YAW], 0.0f );
	AngleVectors( flat, fwd, right, NULL );
	VectorScale( fwd, uc->forwardmove, cmdDir );
	VectorMA( cmdDir, uc->rightmove, right, cmdDir );

	if ( bs->enemy >= 0 && bs->enemy < MAX_GENTITIES && g_entities[bs->enemy].inuse ) {
		const gentity_t *en = &g_entities[bs->enemy];
		vec3_t target, dir;
		VectorCopy( bs->enemy < MAX_CLIENTS && en->client ? en->client->ps.origin : en->r.currentOrigin, target );
		VectorSubtract( target, bs->eye, dir );
		vectoangles( dir, enemyAng );
		enemyOk = 1;
		if ( bs->enemy != s_lastEnemy[bs->client] ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai),
				"[INAUDIT-ENEMY] cl=%d enemy=%d cls=%s org=(%.0f %.0f %.0f) mins=(%.0f %.0f %.0f) maxs=(%.0f %.0f %.0f)\n",
				bs->client, bs->enemy, en->classname ? en->classname : "?", target[0], target[1], target[2],
				en->r.mins[0], en->r.mins[1], en->r.mins[2], en->r.maxs[0], en->r.maxs[1], en->r.maxs[2] );
		}
	}
	s_lastEnemy[bs->client] = bs->enemy;

	trap_Trace( &tr, org, ent->r.mins, ent->r.maxs, org, bs->client, MASK_PLAYERSOLID );

	/* What stops a bot that commands a move and does not move: one player-box trace
	 * 16u along the commanded world direction, logged when the blocker changes or at
	 * most every 2 s.  Names the entity (world, func_door, a monster, ...) so a stall
	 * at a "walkable" path segment can be attributed without the map source. */
	{
		static int   s_blkEnt[MAX_CLIENTS];
		static int   s_blkTime[MAX_CLIENTS];
		vec3_t       cmdFlat, end;
		float        horiz = sqrtf( disp[0] * disp[0] + disp[1] * disp[1] );
		VectorCopy( cmdDir, cmdFlat );
		cmdFlat[2] = 0.0f;
		if ( s_haveLast[bs->client] && horiz < 1.0f && VectorNormalize( cmdFlat ) > 0.0f &&
		     cl->ps.stats[STAT_HEALTH] > 0 ) {
			trace_t btr;
			VectorMA( org, 16.0f, cmdFlat, end );
			trap_Trace( &btr, org, ent->r.mins, ent->r.maxs, end, bs->client, MASK_PLAYERSOLID );
			if ( btr.fraction < 1.0f &&
			     ( btr.entityNum != s_blkEnt[bs->client] || level.time - s_blkTime[bs->client] >= 2000 ) ) {
				const gentity_t *be = ( btr.entityNum >= 0 && btr.entityNum < MAX_GENTITIES ) ? &g_entities[btr.entityNum] : NULL;
				s_blkEnt[bs->client]  = btr.entityNum;
				s_blkTime[bs->client] = level.time;
				Com_Log( SEV_INFO, LOG_CH(ch_botai),
					"[INAUDIT-BLOCK] cl=%d t=%d org=(%.0f %.0f %.0f) dir=(%.2f %.2f) frac=%.2f ent=%d cls=%s tname=%s normal=(%.2f %.2f %.2f) startsolid=%d spawnflags=%d takedamage=%d"
					" moverState=%d entOrg=(%.0f %.0f %.0f)\n",
					bs->client, level.time, org[0], org[1], org[2], cmdFlat[0], cmdFlat[1], btr.fraction,
					btr.entityNum, ( be && be->classname ) ? be->classname : "?",
					( be && be->targetname ) ? be->targetname : "-",
					btr.plane.normal[0], btr.plane.normal[1], btr.plane.normal[2], btr.startsolid ? 1 : 0,
					be ? be->spawnflags : -1, be ? (int)be->takedamage : -1,
					( be && be->s.eType == ET_MOVER ) ? (int)be->moverState : -1,
					be ? be->r.currentOrigin[0] : 0.0f, be ? be->r.currentOrigin[1] : 0.0f,
					be ? be->r.currentOrigin[2] : 0.0f );
				/* Who can open it: every entity whose target names this blocker. */
				if ( be && be->targetname && be->targetname[0] && btr.entityNum != ENTITYNUM_WORLD ) {
					int k;
					for ( k = MAX_CLIENTS; k < level.num_entities; k++ ) {
						const gentity_t *src = &g_entities[k];
						if ( src->inuse && src->target && !Q_stricmp( src->target, be->targetname ) ) {
							Com_Log( SEV_INFO, LOG_CH(ch_botai),
								"[INAUDIT-BLOCK]   opener ent=%d cls=%s tname=%s at (%.0f %.0f %.0f) absmin=(%.0f %.0f %.0f) absmax=(%.0f %.0f %.0f)\n",
								k, src->classname ? src->classname : "?", src->targetname ? src->targetname : "-",
								src->r.currentOrigin[0], src->r.currentOrigin[1], src->r.currentOrigin[2],
								src->r.absmin[0], src->r.absmin[1], src->r.absmin[2],
								src->r.absmax[0], src->r.absmax[1], src->r.absmax[2] );
						}
					}
				}
			}
		}
	}

	/* The enemy's own box: does it start in solid (embedded), and in what. */
	{
		trace_t etr;
		vec3_t aimDir, aimAng;
		memset( &etr, 0, sizeof( etr ) );
		etr.entityNum = ENTITYNUM_NONE;
		if ( enemyOk ) {
			const gentity_t *en = &g_entities[bs->enemy];
			trap_Trace( &etr, en->r.currentOrigin, en->r.mins, en->r.maxs, en->r.currentOrigin, bs->enemy, MASK_PLAYERSOLID );
		}
		VectorSubtract( bs->aimtarget, bs->eye, aimDir );
		vectoangles( aimDir, aimAng );
		Com_Log( SEV_INFO, LOG_CH(ch_botai),
			"[INAUDIT] cl=%d t=%d el=%d sj=%d en=%d idealIn=(%.1f %.1f) ideal=(%.1f %.1f) view=(%.1f %.1f)"
			" enemyAng=%s(%.1f %.1f) dir=(%.2f %.2f %.2f) spd=%.0f cmd=(%d %d %d) atk=%d cmdDir=(%.0f %.0f)"
			" org=(%.1f %.1f %.1f) disp=(%.1f %.1f %.1f) ground=%d solid=%d%d solidEnt=%d hp=%d"
			" aimAng=(%.1f %.1f) enSolid=%d%d enSolidEnt=%d\n",
			bs->client, level.time, elapsed_time, bs->strafejump_active ? 1 : 0, bs->enemy,
			idealIn[PITCH], idealIn[YAW], bs->ideal_viewangles[PITCH], bs->ideal_viewangles[YAW],
			view[PITCH], view[YAW], enemyOk ? "" : "-", enemyAng[PITCH], enemyAng[YAW],
			bi->dir[0], bi->dir[1], bi->dir[2], bi->speed, uc->forwardmove, uc->rightmove, uc->upmove,
			( uc->buttons & BUTTON_ATTACK_PRI ) ? 1 : 0, cmdDir[0], cmdDir[1],
			org[0], org[1], org[2], disp[0], disp[1], disp[2], cl->ps.groundEntityNum,
			tr.startsolid ? 1 : 0, tr.allsolid ? 1 : 0, tr.startsolid ? tr.entityNum : -1,
			cl->ps.stats[STAT_HEALTH], aimAng[PITCH], aimAng[YAW],
			etr.startsolid ? 1 : 0, etr.allsolid ? 1 : 0, etr.startsolid ? etr.entityNum : -1 );
	}
}

void BotUpdateInput(bot_state_t *bs, int time, int elapsed_time) {
	bot_input_t bi, biRaw;
	vec3_t idealIn;
	int j;

	//add the delta angles to the bot's current view angles
	for (j = 0; j < 3; j++) {
		bs->viewangles[j] = AngleMod(bs->viewangles[j] + SHORT2ANGLE(bs->cur_ps.delta_angles[j]));
	}
	//the ideal view as the think left it, before this frame's view model touches it
	VectorCopy(bs->ideal_viewangles, idealIn);
	//change the bot view angles
	BotChangeViewAngles(bs, (float) elapsed_time / 1000);
	/* An actuation issued by a planning layer must survive to this frame's
	   usercmd. A sequenced step runs BEFORE BotAI, whose first statement is
	   trap_EA_ResetInput — so a step's EA_* was deleted one call after it was
	   issued and physics never saw it. Re-assert the step's recorded actuation
	   HERE: this is after BotAI's reset AND after BotAI's own movement logic
	   (re-asserting at the top of BotAI does not survive that), and it is the
	   last point before trap_EA_GetInput reads the input into the usercmd.
	   Inert unless a step recorded an intent for the current frame — a bot with
	   no active sequence is untouched. */
	WiredIntel_ApplySequencedActuation(bs);
	//retrieve the bot input
	trap_EA_GetInput(bs->client, (float) time / 1000, &bi);
	//respawn hack
	if (bi.actionflags & ACTION_RESPAWN) {
		// `lastucmd.buttons` holds BUTTON_* flags; ACTION_USE (0x2) was a typo here for
		// BUTTON_USE_HOLDABLE (0x4) — it aliased BUTTON_ATTACK_SEC (also 0x2) and silently
		// swallowed the use button as an attack press.
		if (bs->lastucmd.buttons & (BUTTON_ATTACK_PRI | BUTTON_ATTACK_SEC | BUTTON_USE_HOLDABLE))
			bi.actionflags &= ~(ACTION_RESPAWN|ACTION_ATTACK_PRI|ACTION_ATTACK_SEC|ACTION_USE);
	}
	//convert the bot input to a usercmd
	biRaw = bi;
	BotInputToUserCommand(&bi, &bs->lastucmd, bs->cur_ps.delta_angles, time);
	if ( elapsed_time > 0 && trap_Cvar_VariableIntegerValue( "wi_inputaudit" ) ) {
		BotInputAudit( bs, &bi, idealIn, elapsed_time );
	}
	G_BotMotionSim_Input( bs, &biRaw, time, elapsed_time );
	G_BotMotionSim_Drive( bs, &biRaw, &bs->lastucmd, time, elapsed_time );

	//subtract the delta angles
	for (j = 0; j < 3; j++) {
		bs->viewangles[j] = AngleMod(bs->viewangles[j] - SHORT2ANGLE(bs->cur_ps.delta_angles[j]));
	}
}

/*
==============
BotAIRegularUpdate
==============
*/
void BotAIRegularUpdate(void) {
	if (regularupdate_time < FloatTime()) {
		regularupdate_time = FloatTime() + 0.3;
	}
}

/*
==============
RemoveColorEscapeSequences
==============
*/
void RemoveColorEscapeSequences( char *text ) {
	int i, l;

	l = 0;
	for ( i = 0; text[i]; i++ ) {
		if (Q_IsColorString(&text[i])) {
			i++;
			continue;
		}
		if (text[i] > 0x7E)
			continue;
		text[l++] = text[i];
	}
	text[l] = '\0';
}

/*
==============
BotAI
==============
*/
int BotAI(int client, float thinktime) {
	bot_state_t *bs;
	char buf[1024], *args;
	int j;

	trap_EA_ResetInput(client);
	//
	bs = botstates[client];
	if (!bs || !bs->inuse) {
		BotAI_Print(PRT_FATAL, "BotAI: client %d is not setup\n", client);
		return qfalse;
	}

	//retrieve the current client state
	if (!BotAI_GetClientState(client, &bs->cur_ps)) {
		BotAI_Print(PRT_FATAL, "BotAI: failed to get player state for player %d\n", client);
		return qfalse;
	}
	//retrieve any waiting server commands
	while( trap_BotGetServerCommand(client, buf, sizeof(buf)) ) {
		//have buf point to the command and args to the command arguments
		args = strchr( buf, ' ');
		if (!args) continue;
		*args++ = '\0';

		//remove color espace sequences from the arguments
		RemoveColorEscapeSequences( args );

		if (!Q_stricmp(buf, "cp "))
			{ /*CenterPrintf*/ }
		else if (!Q_stricmp(buf, "cs"))
			{ /*ConfigStringModified*/ }
		else if (!Q_stricmp(buf, "print")) {
			//remove first and last quote from the chat message
			memmove(args, args+1, strlen(args));
			args[strlen(args)-1] = '\0';
			trap_BotQueueConsoleMessage(bs->cs, CMS_NORMAL, args);
		}
		else if (!Q_stricmp(buf, "chat")) {
			//remove first and last quote from the chat message
			memmove(args, args+1, strlen(args));
			args[strlen(args)-1] = '\0';
			trap_BotQueueConsoleMessage(bs->cs, CMS_CHAT, args);
		}
		else if (!Q_stricmp(buf, "tchat")) {
			//remove first and last quote from the chat message
			memmove(args, args+1, strlen(args));
			args[strlen(args)-1] = '\0';
			trap_BotQueueConsoleMessage(bs->cs, CMS_CHAT, args);
		}
#if FEAT_TA_VOICECHAT
		else if (!Q_stricmp(buf, "vchat")) {
			BotVoiceChatCommand(bs, SAY_ALL, args);
		}
		else if (!Q_stricmp(buf, "vtchat")) {
			BotVoiceChatCommand(bs, SAY_TEAM, args);
		}
		else if (!Q_stricmp(buf, "vtell")) {
			BotVoiceChatCommand(bs, SAY_TELL, args);
		}
#endif
		else if (!Q_stricmp(buf, "scores"))
			{ /*FIXME: parse scores?*/ }
		else if (!Q_stricmp(buf, "clientLevelShot"))
			{ /*ignore*/ }
	}
	//add the delta angles to the bot's current view angles
	for (j = 0; j < 3; j++) {
		bs->viewangles[j] = AngleMod(bs->viewangles[j] + SHORT2ANGLE(bs->cur_ps.delta_angles[j]));
	}
	//increase the local time of the bot
	bs->ltime += thinktime;
	//
	bs->thinktime = thinktime;
	//origin of the bot
	VectorCopy(bs->cur_ps.origin, bs->origin);
	//eye coordinates of the bot
	VectorCopy(bs->cur_ps.origin, bs->eye);
	bs->eye[2] += bs->cur_ps.viewheight;
	//get the area the bot is in
	bs->areanum = BotPointAreaNum(bs->origin);
	//record the area into the belief store's visited-set (explored-areas
	//producer). Bounded ring, transition-gated inside; INERT w.r.t. current
	//decisions — nothing consumes it yet (first reader is a later landing).
	Belief_RecordVisitedArea(bs, bs->areanum);
	//translate active WiredIntel directive into ltgtype / teamgoal before AI runs
	BotDirective_FrameUpdate(bs);

	// Fetch processed sound events from server-side bot awareness ring
	bs->heardSoundCount = trap_WCE_GetSoundEvents(
	    bs->client, bs->heardSounds, MAX_BOT_SOUND_EVENTS );
	if ( bs->heardSoundCount > 0 && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 ) {
		Com_Log( SEV_INFO, LOG_CH(ch_botlib), "BotAwareness: cl=%d fetched %d sound events\n",
		    bs->client, bs->heardSoundCount );
	}

	// Update lastsound* from the highest-volume entry this tick
	if ( bs->heardSoundCount > 0 ) {
		int    s;
		float  bestVol = -1.0f;
		for ( s = 0; s < bs->heardSoundCount; s++ ) {
			if ( bs->heardSounds[s].volume > bestVol ) {
				bestVol = bs->heardSounds[s].volume;
				VectorCopy( bs->heardSounds[s].origin, bs->lastsoundpos );
				bs->lastsoundtime   = FloatTime();
				bs->lastsoundentity = bs->heardSounds[s].sourceClientNum;
				bs->lastsoundtype   = bs->heardSounds[s].type;
				bs->lastsoundvolume = bs->heardSounds[s].volume;
			}
		}
	}

	//the real AI
	BotDeathmatchAI(bs, thinktime);
	//set the weapon selection every AI frame
	trap_EA_SelectWeapon(bs->client, bs->weaponnum);
	//subtract the delta angles
	for (j = 0; j < 3; j++) {
		bs->viewangles[j] = AngleMod(bs->viewangles[j] - SHORT2ANGLE(bs->cur_ps.delta_angles[j]));
	}
	//everything was ok
	return qtrue;
}

/*
==================
BotScheduleBotThink
==================
*/
void BotScheduleBotThink(void) {
	int i, botnum;

	botnum = 0;

	for( i = 0; i < MAX_CLIENTS; i++ ) {
		if( !botstates[i] || !botstates[i]->inuse ) {
			continue;
		}
		//initialize the bot think residual time
		botstates[i]->botthink_residual = bot_thinktime.integer * botnum / numbots;
		botnum++;
	}
}

/*
==============
BotWriteSessionData
==============
*/
void BotWriteSessionData(bot_state_t *bs) {
	const char	*s;
	const char	*var;

	s = va(
			"%i %i %i %i %i %i %i %i"
			" %f %f %f"
			" %f %f %f"
			" %f %f %f"
			" %f",
		bs->lastgoal_decisionmaker,
		bs->lastgoal_ltgtype,
		bs->lastgoal_teammate,
		bs->lastgoal_teamgoal.areanum,
		bs->lastgoal_teamgoal.entitynum,
		bs->lastgoal_teamgoal.flags,
		bs->lastgoal_teamgoal.iteminfo,
		bs->lastgoal_teamgoal.number,
		bs->lastgoal_teamgoal.origin[0],
		bs->lastgoal_teamgoal.origin[1],
		bs->lastgoal_teamgoal.origin[2],
		bs->lastgoal_teamgoal.mins[0],
		bs->lastgoal_teamgoal.mins[1],
		bs->lastgoal_teamgoal.mins[2],
		bs->lastgoal_teamgoal.maxs[0],
		bs->lastgoal_teamgoal.maxs[1],
		bs->lastgoal_teamgoal.maxs[2],
		bs->formation_dist
		);

	var = va( "botsession%i", bs->client );

	trap_Cvar_Set( var, s );
}

/*
==============
BotReadSessionData
==============
*/
void BotReadSessionData(bot_state_t *bs) {
	char	s[MAX_STRING_CHARS];
	const char	*var;

	var = va( "botsession%i", bs->client );
	trap_Cvar_VariableStringBuffer( var, s, sizeof(s) );

	sscanf(s,
			"%i %i %i %i %i %i %i %i"
			" %f %f %f"
			" %f %f %f"
			" %f %f %f"
			" %f",
		&bs->lastgoal_decisionmaker,
		&bs->lastgoal_ltgtype,
		&bs->lastgoal_teammate,
		&bs->lastgoal_teamgoal.areanum,
		&bs->lastgoal_teamgoal.entitynum,
		&bs->lastgoal_teamgoal.flags,
		&bs->lastgoal_teamgoal.iteminfo,
		&bs->lastgoal_teamgoal.number,
		&bs->lastgoal_teamgoal.origin[0],
		&bs->lastgoal_teamgoal.origin[1],
		&bs->lastgoal_teamgoal.origin[2],
		&bs->lastgoal_teamgoal.mins[0],
		&bs->lastgoal_teamgoal.mins[1],
		&bs->lastgoal_teamgoal.mins[2],
		&bs->lastgoal_teamgoal.maxs[0],
		&bs->lastgoal_teamgoal.maxs[1],
		&bs->lastgoal_teamgoal.maxs[2],
		&bs->formation_dist
		);
}

/*
==============
BotDetermineGender

Read the model's animation.cfg to determine gender.
Returns CHAT_GENDERMALE, CHAT_GENDERFEMALE, or CHAT_GENDERLESS.
==============
*/
static int BotDetermineGender( int client ) {
	char userinfo[MAX_INFO_STRING];
	char model[MAX_QPATH];
	char filename[MAX_QPATH];
	char buf[2048];
	fileHandle_t f;
	int len;
	const char *p;
	const char *modelName;

	trap_GetUserinfo( client, userinfo, sizeof( userinfo ) );
	Q_strncpyz( model, Info_ValueForKey( userinfo, "char" ), sizeof( model ) );

	// model is now the character directory slug (no skin suffix)
	modelName = model;

	Com_sprintf( filename, sizeof( filename ), "models/players/%s/animation.cfg", modelName );
	len = trap_FS_FOpenFile( filename, &f, FS_READ );
	if ( !f ) {
		return CHAT_GENDERLESS;
	}
	if ( len >= (int)sizeof( buf ) - 1 ) {
		len = sizeof( buf ) - 1;
	}
	trap_FS_Read( buf, len, f );
	buf[ len ] = '\0';
	trap_FS_FCloseFile( f );

	// look for "sex" line
	p = strstr( buf, "\nsex " );
	if ( !p ) {
		// check if it starts at beginning of file
		if ( strncmp( buf, "sex ", 4 ) == 0 ) {
			p = buf - 1; // will be incremented below
		} else {
			return CHAT_GENDERLESS;
		}
	}
	p += 5; // skip "\nsex "

	// skip whitespace
	while ( *p == ' ' || *p == '\t' ) {
		p++;
	}

	if ( *p == 'f' || *p == 'F' ) {
		return CHAT_GENDERFEMALE;
	}
	if ( *p == 'm' || *p == 'M' ) {
		return CHAT_GENDERMALE;
	}

	return CHAT_GENDERLESS;
}

/*
==============
BotAISetupClient
==============
*/
int BotAISetupClient(int client, struct bot_settings_s *settings, qboolean restart) {
	bot_state_t *bs;

	if (!botstates[client]) botstates[client] = G_Alloc(sizeof(bot_state_t));
	bs = botstates[client];

	if (!bs) {
		return qfalse;
	}

	if (bs && bs->inuse) {
		BotAI_Print(PRT_FATAL, "BotAISetupClient: client %d already setup\n", client);
		return qfalse;
	}

	if (!trap_Nav_IsReady()) {
		BotAI_Print(PRT_FATAL, "Nav not ready\n");
		return qfalse;
	}

	//load the bot character
	bs->character = trap_BotLoadCharacter(settings->characterfile, settings->skill);
	if (!bs->character) {
		BotAI_Print(PRT_FATAL, "couldn't load skill %f from %s\n", settings->skill, settings->characterfile);
		return qfalse;
	}
	bs->wiredIntelActive = (bs->character < 0) ? qtrue : qfalse;
	if ( !bs->wiredIntelActive ) {
		BotAI_Print(PRT_FATAL, "legacy bot character backend is disabled: %s\n", settings->characterfile);
		trap_BotFreeCharacter( bs->character );
		return qfalse;
	}
	bs->luaSkillNormalized = settings->skill;
	if ( bs->luaSkillNormalized < 0.0f || bs->luaSkillNormalized > 1.0f ) {
		bs->luaSkillNormalized = ( Com_Clamp( 1.0f, 5.0f, settings->skill ) - 1.0f ) / 4.0f;
	}
	if ( !trap_BotLuaBindBot( client, -bs->character ) ) {
		trap_BotFreeCharacter( bs->character );
		return qfalse;
	}
	//copy the settings
	memcpy(&bs->settings, settings, sizeof(bot_settings_t));
	//allocate a goal state
	bs->gs = trap_BotAllocGoalState(client);
	if (!bs->gs) {
		trap_BotFreeCharacter( bs->character );
		return qfalse;
	}
	//allocate a weapon state
	bs->ws = trap_BotAllocWeaponState();
	if (!bs->ws) {
		trap_BotFreeGoalState(bs->gs);
		trap_BotFreeCharacter( bs->character );
		return qfalse;
	}
	//allocate a chat state
	bs->cs = trap_BotAllocChatState();
	if (!bs->cs) {
		trap_BotFreeGoalState(bs->gs);
		trap_BotFreeWeaponState(bs->ws);
		trap_BotFreeCharacter( bs->character );
		return qfalse;
	}
	//set the gender for reply chat gender-specific keys
	trap_BotSetChatGender(bs->cs, BotDetermineGender(client));

	bs->inuse = qtrue;
	bs->client = client;
	bs->entitynum = client;
	bs->setupcount = 4;
	bs->prev_rank = -1;
	bs->current_streak = 0;
	bs->last_kill_time = 0.0f;
	bs->last_streak_ack = 0.0f;
	BotDirective_Init(&bs->directives);
	Belief_Init(&bs->beliefStore);
	WiredIntel_SequencedGoalReset(&bs->sequencedGoal);
	bs->entergame_time = FloatTime();
	bs->ms = trap_BotAllocMoveState();
	bs->walker = 0.0f;
	numbots++;

	if (trap_Cvar_VariableIntegerValue("bot_testichat")) {
		trap_BotLibVarSet("bot_testichat", "1");
		BotChatTest(bs);
	}
	//NOTE: reschedule the bot thinking
	BotScheduleBotThink();
	//if interbreeding start with a mutation
	if (bot_interbreed) {
		trap_BotMutateGoalFuzzyLogic(bs->gs, 1);
	}
	// if we kept the bot client
	if (restart) {
		BotReadSessionData(bs);
	}
	//bot has been setup successfully
#if FEAT_RECAST_NAVMESH
	BotNav_Init( client );
#endif
	return qtrue;
}

/*
==============
BotAIShutdownClient
==============
*/
int BotAIShutdownClient(int client, qboolean restart) {
	bot_state_t *bs;

	bs = botstates[client];
	if (!bs || !bs->inuse) {
		//BotAI_Print(PRT_ERROR, "BotAIShutdownClient: client %d already shutdown\n", client);
		return qfalse;
	}

	if (restart) {
		BotWriteSessionData(bs);
	}

	if (!bs->wiredIntelActive && BotChat_ExitGame(bs)) {
		trap_BotEnterChat(bs->cs, bs->client, CHAT_ALL);
	}

	trap_BotFreeMoveState(bs->ms);
	//free the goal state
	trap_BotFreeGoalState(bs->gs);
	//free the chat file
	trap_BotFreeChatState(bs->cs);
	//free the weapon weights
	trap_BotFreeWeaponState(bs->ws);
	//free the bot character
	trap_BotFreeCharacter(bs->character);
	//
	BotFreeWaypoints(bs->checkpoints);
	BotFreeWaypoints(bs->patrolpoints);
	//clear the bot state
	memset(bs, 0, sizeof(bot_state_t));
	//set the inuse flag to qfalse
	bs->inuse = qfalse;
#if FEAT_RECAST_NAVMESH
	BotNav_Shutdown( client );
#endif
	//there's one bot less
	numbots--;
	//everything went ok
	return qtrue;
}

/*
==============
BotResetState

called when a bot enters the intermission or observer mode and
when the level is changed
==============
*/
void BotResetState(bot_state_t *bs) {
	int client, entitynum, inuse;
	int movestate, goalstate, chatstate, weaponstate;
	bot_settings_t settings;
	int character;
	playerState_t ps;							//current player state
	float entergame_time;

	//save some things that should not be reset here
	memcpy(&settings, &bs->settings, sizeof(bot_settings_t));
	memcpy(&ps, &bs->cur_ps, sizeof(playerState_t));
	inuse = bs->inuse;
	client = bs->client;
	entitynum = bs->entitynum;
	character = bs->character;
	movestate = bs->ms;
	goalstate = bs->gs;
	chatstate = bs->cs;
	weaponstate = bs->ws;
	entergame_time = bs->entergame_time;
	//free checkpoints and patrol points
	BotFreeWaypoints(bs->checkpoints);
	BotFreeWaypoints(bs->patrolpoints);
	//reset the whole state
	memset(bs, 0, sizeof(bot_state_t));
	//copy back some state stuff that should not be reset
	bs->ms = movestate;
	bs->gs = goalstate;
	bs->cs = chatstate;
	bs->ws = weaponstate;
	memcpy(&bs->cur_ps, &ps, sizeof(playerState_t));
	memcpy(&bs->settings, &settings, sizeof(bot_settings_t));
	bs->inuse = inuse;
	bs->client = client;
	bs->entitynum = entitynum;
	bs->character = character;
	bs->entergame_time = entergame_time;
	//reset several states
	if (bs->ms) trap_BotResetMoveState(bs->ms);
	if (bs->gs) trap_BotResetGoalState(bs->gs);
	if (bs->ws) trap_BotResetWeaponState(bs->ws);
	if (bs->gs) trap_BotResetAvoidGoals(bs->gs);
	if (bs->ms) trap_BotResetAvoidReach(bs->ms);
}

/*
==============
BotAILoadMap
==============
*/
int BotAILoadMap( int restart ) {
	int			i;
	vmCvar_t	mapname;

	if (!restart) {
		trap_Cvar_Register( &mapname, "mapname", "", CVAR_SERVERINFO | CVAR_ROM );
	}

	for (i = 0; i < MAX_CLIENTS; i++) {
		if (botstates[i] && botstates[i]->inuse) {
			BotResetState( botstates[i] );
			botstates[i]->setupcount = 4;
		}
	}

	BotSetupDeathmatchAI();

	return qtrue;
}

/*
==================
BotSubmitUserCommand

A bot's usercmd goes through the engine (trap_BotUserCommand -> SV_ClientThink),
which stores it as the client's last command for ClientThink to read.  An
autopiloted human cannot take that route: its own network packets write the
same slot, so the read would mix the two.  Its command goes straight into
pers.cmd, and G_RunClient runs the move once per server frame (g_active.c).
==================
*/
static void BotSubmitUserCommand( int client, usercmd_t *ucmd ) {
	gclient_t *cl = g_entities[client].client;

	if ( cl && cl->pers.autopilot ) {
		cl->pers.cmd = *ucmd;
		return;
	}
	trap_BotUserCommand( client, ucmd );
}

/*
==================
BotAIStartFrame
==================
*/
int BotAIStartFrame(int time) {
	int i;
	gentity_t	*ent;
	bot_entitystate_t state;
	int elapsed_time, thinktime;

	trap_BotLibStartFrame( time * 0.001f );
	G_CheckBotSpawn();

	trap_Cvar_Update(&bot_fastchat);
	trap_Cvar_Update(&bot_nochat);
	trap_Cvar_Update(&bot_testrchat);
	trap_Cvar_Update(&bot_thinktime);
	trap_Cvar_Update(&bot_memorydump);
	trap_Cvar_Update(&bot_saveroutingcache);
	trap_Cvar_Update(&bot_pause);
	trap_Cvar_Update(&bot_report);
#if FEAT_RECAST_NAVMESH
	trap_Cvar_Update(&nav_botdebug);
	trap_Cvar_Update(&nav_waypoint_tolerance);
#endif

	if (bot_report.integer) {
//		BotTeamplayReport();
//		trap_Cvar_Set("bot_report", "0");
		BotUpdateInfoConfigStrings();
	}

	if (bot_pause.integer) {
		// execute bot user commands every frame
		for( i = 0; i < MAX_CLIENTS; i++ ) {
			if( !botstates[i] || !botstates[i]->inuse ) {
				continue;
			}
			if( g_entities[i].client->pers.connected != CON_CONNECTED ) {
				continue;
			}
			botstates[i]->lastucmd.forwardmove = 0;
			botstates[i]->lastucmd.rightmove = 0;
			botstates[i]->lastucmd.upmove = 0;
			botstates[i]->lastucmd.buttons = 0;
			botstates[i]->lastucmd.serverTime = time;
			BotSubmitUserCommand(botstates[i]->client, &botstates[i]->lastucmd);
		}
		return qtrue;
	}

	if (bot_memorydump.integer) {
		trap_BotLibVarSet("memorydump", "1");
		trap_Cvar_Set("bot_memorydump", "0");
	}
	if (bot_saveroutingcache.integer) {
		trap_BotLibVarSet("saveroutingcache", "1");
		trap_Cvar_Set("bot_saveroutingcache", "0");
	}
	//check if bot interbreeding is activated
	BotInterbreeding();
	//cap the bot think time
	if (bot_thinktime.integer > 200) {
		trap_Cvar_Set("bot_thinktime", "200");
	}
	//if the bot think time changed we should reschedule the bots
	if (bot_thinktime.integer != level.botThinkInterval) {
		level.botThinkInterval = bot_thinktime.integer;
		BotScheduleBotThink();
	}

	elapsed_time = time - level.botFrameTime;
	level.botFrameTime = time;

	if (elapsed_time > bot_thinktime.integer) thinktime = elapsed_time;
	else thinktime = bot_thinktime.integer;

	// The bot clock is the server's game time (sv.time, the frame time passed in),
	// as in Q3, where floattime came from trap_AAS_Time() and so from this same
	// argument.  The Recast integration (4e042e185) replaced it with the wall clock
	// (trap_Milliseconds), so every bot timer -- reaction, goal re-evaluation,
	// nearby-goal checks, fire throttle -- ran on real seconds: a run's decisions
	// depended on how busy the machine was (two quiet single-bot runs of one build
	// diverged 15 s in; the nav trace changed its probe count run to run), and at
	// any game/wall ratio other than 1 the timers ran fast or slow against the
	// game. The reused module resets its clocks at level initialization.
	floattime = (float)time * 0.001f;

	// execute scheduled bot AI
	for( i = 0; i < MAX_CLIENTS; i++ ) {
		if( !botstates[i] || !botstates[i]->inuse ) {
			continue;
		}
		//
		botstates[i]->botthink_residual += elapsed_time;
		//
		if ( botstates[i]->botthink_residual >= thinktime ) {
			botstates[i]->botthink_residual -= thinktime;

			if ( botstates[i]->wiredIntelActive ) {
				trap_BotLuaBotThink( botstates[i]->client, (float)thinktime / 1000.0f );
				/* Walk the per-brain sequenced-goal cursor before BotAI runs, so a
				   multi-step goal projects its current step into ltgtype/teamgoal
				   (directive-locked) for the unmodified AINode_Seek_LTG engine to
				   drive. Inert (cheap early-return) when the brain has no active
				   sequence — zero behavior change for a normal bot. */
				WiredIntel_StepSequencedGoal( botstates[i] );
			}

			if (g_entities[i].client->pers.connected == CON_CONNECTED) {
				BotAI(i, (float) thinktime / 1000);
			}
		}
	}


	// execute bot user commands every frame
	for( i = 0; i < MAX_CLIENTS; i++ ) {
		if( !botstates[i] || !botstates[i]->inuse ) {
			continue;
		}
		if( g_entities[i].client->pers.connected != CON_CONNECTED ) {
			continue;
		}

		BotUpdateInput(botstates[i], time, elapsed_time);
		BotSubmitUserCommand(botstates[i]->client, &botstates[i]->lastucmd);
	}

	return qtrue;
}

/*
==============
BotInitLibrary
==============
*/
int BotInitLibrary(void) {
	char buf[16];
#if FEAT_AAS
	// The actual module's feature flags determine model indices. Do not
	// derive these from a host build or ship a second ordered item list.
	for ( int i = 1; i < bg_numItems; ++i ) {
		const gitem_t *item = &bg_itemlist[i];
		char row[MAX_INFO_STRING] = {0};
		Info_SetValueForKey( row, "class", item->classname );
		Info_SetValueForKey( row, "name", item->pickup_name );
		Info_SetValueForKey( row, "respawn", va( "%d", G_ItemRespawnSeconds( item ) ) );
		Com_sprintf( buf, sizeof(buf), "item_%d", i );
		trap_BotLibVarSet( buf, row );
	}
	Com_sprintf( buf, sizeof(buf), "%d", bg_numItems - 1 );
	trap_BotLibVarSet( "item_count", buf );
	Com_sprintf( buf, sizeof(buf), "%d", ITEM_RADIUS );
	trap_BotLibVarSet( "item_radius", buf );
#endif
	Com_sprintf(buf, sizeof(buf), "%d", level.maxclients);
	trap_BotLibVarSet("maxclients", buf);
	return trap_BotLibSetup();
}

/*
==============
BotAISetup
==============
*/
int BotAISetup( int restart ) {
	int			errnum;

	trap_Cvar_Register(&bot_thinktime, "bot_thinktime", "100", CVAR_CHEAT);
	trap_Cvar_Register(&bot_memorydump, "bot_memorydump", "0", CVAR_CHEAT);
	trap_Cvar_Register(&bot_saveroutingcache, "bot_saveroutingcache", "0", CVAR_CHEAT);
	trap_Cvar_Register(&bot_pause, "bot_pause", "0", CVAR_CHEAT);
	trap_Cvar_Register(&bot_report, "bot_report", "0", CVAR_CHEAT);
	trap_Cvar_Register(&bot_testsolid, "bot_testsolid", "0", CVAR_CHEAT);
	trap_Cvar_Register(&bot_testclusters, "bot_testclusters", "0", CVAR_CHEAT);
	trap_Cvar_Register(&bot_developer, "bot_developer", "0", CVAR_CHEAT);
	trap_Cvar_Register(&bot_interbreedchar, "bot_interbreedchar", "", 0);
	trap_Cvar_Register(&bot_interbreedbots, "bot_interbreedbots", "10", 0);
	trap_Cvar_Register(&bot_interbreedcycle, "bot_interbreedcycle", "20", 0);
	trap_Cvar_Register(&bot_interbreedwrite, "bot_interbreedwrite", "", 0);
#if FEAT_RECAST_NAVMESH
	trap_Cvar_Register(&nav_botdebug, "nav_botdebug", "0", CVAR_CHEAT);
	trap_Cvar_Register(&nav_waypoint_tolerance, "nav_waypoint_tolerance", "32", CVAR_CHEAT);
#endif

	/* Forget every bot-state pointer on EVERY level start, restart included. The bot_state_t
	 * blocks come from the G_Alloc pool, and G_InitGame resets that pool before this runs;
	 * keeping the pointers across a restart (the old early return skipped this) left each one
	 * aimed into memory the new level then hands to other allocations, so the next
	 * BotAISetupClient for a surviving bot overwrote 16 KB of live game data. Orig. Q3 never saw
	 * it because its restart recreated the whole VM; here the VM is reused, so the reset must be
	 * explicit. BotAIShutdown(restart) has already torn every bot down by this point. */
	memset( botstates, 0, sizeof(botstates) );
	numbots = 0;
	floattime = level.time * 0.001f;
	regularupdate_time = 0;
	G_BotMotionSim_ResetLevel();

	//if the game is restarted for a tournament
	if (restart) {
		return qtrue;
	}

	errnum = BotInitLibrary();
	if (errnum != BLERR_NOERROR) return qfalse;
	return qtrue;
}

/*
==============
BotAIShutdown
==============
*/
int BotAIShutdown( int restart ) {

	//if the game is restarted for a tournament
	if ( restart ) {
		//shutdown all the bots in the botlib
		for (int i = 0; i < MAX_CLIENTS; i++) {
			if (botstates[i] && botstates[i]->inuse) {
				BotAIShutdownClient(botstates[i]->client, restart);
			}
		}
		//don't shutdown the bot library
	}
	else {
		trap_BotLibShutdown();
	}
	return qtrue;
}
