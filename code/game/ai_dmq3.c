// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//

/*****************************************************************************
 * name:		ai_dmq3.c
 *
 * desc:		Quake3 bot AI
 *
 * $Archive: /MissionPack/code/game/ai_dmq3.c $
 *
 *****************************************************************************/


#include "g_local.h"
#include "../botlib/botlib.h"
#include "../botlib/be_aas.h"
#include "../botlib/be_ea.h"
#include "../botlib/be_ai_char.h"
#include "../botlib/be_ai_chat.h"
#include "../botlib/be_ai_gen.h"
#include "../botlib/be_ai_goal.h"
#include "../botlib/be_ai_move.h"
#include "../botlib/be_ai_weap.h"
#include "ai_movement.h"
//
#include "ai_main.h"
#include "ai_dmq3.h"
#include "ai_chat.h"
#include "ai_cmd.h"
#include "ai_dmnet.h"
#include "ai_team.h"
#include "ai_dodge.h"
#include "ai_aware.h"
#include "ai_itemtime.h"
#include "ai_weapsel.h"
#include "wired/bots/g_bot_scripts.h"
//
#include "../qcommon/wired/bot_characteristics.h"				//characteristics
#include "../qcommon/q_feats.h"
#if FEAT_RECAST_NAVMESH
#include "g_bot_nav.h"
#endif
#include "inv.h"				//indexes into the inventory
#include "syn.h"				//synonyms
#include "match.h"				//string matching types and vars

// for the voice chats
#include "../qcommon/menudef.h"
LOG_DECLARE_CHANNEL( ch_botlib, "botlib" );
LOG_DECLARE_CHANNEL( ch_botai, "botlib.ai" );
LOG_DECLARE_CHANNEL( ch_botnav_sj, "botlib.nav.sj" );

// from aasfile.h
#define AREACONTENTS_MOVER				1024
#define AREACONTENTS_MODELNUMSHIFT		24
#define AREACONTENTS_MAXMODELNUM		0xFF
#define AREACONTENTS_MODELNUM			(AREACONTENTS_MAXMODELNUM << AREACONTENTS_MODELNUMSHIFT)

#define IDEAL_ATTACKDIST			140

#define MAX_WAYPOINTS		128
//
bot_waypoint_t botai_waypoints[MAX_WAYPOINTS];
bot_waypoint_t *botai_freewaypoints;

//NOTE: not using a cvars which can be updated because the game should be reloaded anyway
int gametype;		//game type

vmCvar_t bot_fastchat;
vmCvar_t bot_nochat;
vmCvar_t bot_testrchat;
vmCvar_t g_skill;
vmCvar_t sv_botDirectiveTTL;     /* minimum directive lifetime in ms; default 30000 */

extern vmCvar_t bot_developer;

vec3_t lastteleport_origin;		//last teleport event origin
float lastteleport_time;		//last teleport event time

//CTF flag goals
bot_goal_t ctf_redflag;
bot_goal_t ctf_blueflag;
bot_goal_t ctf_neutralflag;
bot_goal_t redobelisk;
bot_goal_t blueobelisk;
bot_goal_t neutralobelisk;

#define MAX_ALTROUTEGOALS		32

int altroutegoals_setup;
aas_altroutegoal_t red_altroutegoals[MAX_ALTROUTEGOALS];
int red_numaltroutegoals;
aas_altroutegoal_t blue_altroutegoals[MAX_ALTROUTEGOALS];
int blue_numaltroutegoals;


/*
==================
BotSetUserInfo
==================
*/
void BotSetUserInfo(bot_state_t *bs, const char *key, const char *value) {
	char userinfo[MAX_INFO_STRING];

	trap_GetUserinfo(bs->client, userinfo, sizeof(userinfo));
	Info_SetValueForKey(userinfo, key, value);
	trap_SetUserinfo(bs->client, userinfo);
	ClientUserinfoChanged( bs->client );
}

/*
==================
BotCTFCarryingFlag
==================
*/
int BotCTFCarryingFlag(bot_state_t *bs) {
	if (gametype != GT_CTF) return CTF_FLAG_NONE;

	if (bs->inventory[INVENTORY_REDFLAG] > 0) return CTF_FLAG_RED;
	if ( bs->inventory[INVENTORY_BLUEFLAG] > 0 )
		return CTF_FLAG_BLUE;
	return CTF_FLAG_NONE;
}

/*
==================
BotTeam
==================
*/
int BotTeam(bot_state_t *bs) {

	if (bs->client < 0 || bs->client >= MAX_CLIENTS) {
		return qfalse;
	}

    if (level.clients[bs->client].sess.sessionTeam == TEAM_RED) {
		return TEAM_RED;
	}
	if ( level.clients[bs->client].sess.sessionTeam == TEAM_BLUE ) {
		return TEAM_BLUE;
	}

	return TEAM_FREE;
}

/*
==================
BotOppositeTeam
==================
*/
int BotOppositeTeam(bot_state_t *bs) {
	switch(BotTeam(bs)) {
		case TEAM_RED: return TEAM_BLUE;
		case TEAM_BLUE: return TEAM_RED;
		default: return TEAM_FREE;
	}
}

/*
==================
BotEnemyFlag
==================
*/
bot_goal_t *BotEnemyFlag(bot_state_t *bs) {
	if (BotTeam(bs) == TEAM_RED) {
		return &ctf_blueflag;
	}
	return &ctf_redflag;
}

/*
==================
BotTeamFlag
==================
*/
bot_goal_t *BotTeamFlag(bot_state_t *bs) {
	if (BotTeam(bs) == TEAM_RED) {
		return &ctf_redflag;
	}
	return &ctf_blueflag;
}


/*
==================
EntityIsDead
==================
*/
qboolean EntityIsDead(aas_entityinfo_t *entinfo) {
	playerState_t ps;

	if (entinfo->number >= 0 && entinfo->number < MAX_CLIENTS) {
		//retrieve the current client state
		if (!BotAI_GetClientState(entinfo->number, &ps)) {
			return qfalse;
		}

		if (ps.pm_type != PM_NORMAL) return qtrue;
	}
	/* A behaviour monster is dead once Behavior_MonsterDie has run: it clears aiThink
	 * and takedamage but leaves the entity in use for 2 s while the death animation
	 * plays (g_behavior.c).  Only clients were tested here, so every node that asks
	 * "is my enemy dead?" kept fighting the corpse for those 2 s — and once it was
	 * freed, BotEntityInfo zeroed the info and the bot aimed/chased toward (0,0,0).
	 * The obelisk and other damageable non-monsters never set aiThink, so the
	 * health<=0 && !aiThink pairing cannot misread them as dead monsters. */
	else if (entinfo->number >= MAX_CLIENTS && entinfo->number < MAX_GENTITIES) {
		const gentity_t *e = &g_entities[entinfo->number];
		if (!e->inuse) return qtrue;
		if (!e->aiThink && !e->takedamage && e->health <= 0) return qtrue;
	}
	return qfalse;
}

/*
==================
EntityCarriesFlag
==================
*/
qboolean EntityCarriesFlag(aas_entityinfo_t *entinfo) {
	if ( entinfo->powerups & ( 1 << PW_REDFLAG ) )
		return qtrue;
	if ( entinfo->powerups & ( 1 << PW_BLUEFLAG ) )
		return qtrue;
	if ( entinfo->powerups & ( 1 << PW_NEUTRALFLAG ) )
		return qtrue;
	return qfalse;
}

/*
==================
EntityIsInvisible
==================
*/
qboolean EntityIsInvisible(aas_entityinfo_t *entinfo) {
	// the flag is always visible
	if (EntityCarriesFlag(entinfo)) {
		return qfalse;
	}
	if ( (entinfo->powerups & (1 << PW_INVIS)) || (entinfo->flags & EF_CLOAK) ) {
		return qtrue;
	}
	return qfalse;
}

/*
==================
EntityIsShooting
==================
*/
qboolean EntityIsShooting(aas_entityinfo_t *entinfo) {
	if (entinfo->flags & EF_FIRING_PRI || entinfo->flags & EF_FIRING_SEC) {
		return qtrue;
	}

	return qfalse;
}

/*
==================
EntityIsChatting
==================
*/
qboolean EntityIsChatting(aas_entityinfo_t *entinfo) {
	if (entinfo->flags & EF_TALK) {
		return qtrue;
	}
	return qfalse;
}

/*
==================
EntityHasQuad
==================
*/
qboolean EntityHasQuad(aas_entityinfo_t *entinfo) {
	if (entinfo->powerups & (1 << PW_QUAD)) {
		return qtrue;
	}
	return qfalse;
}

/*
==================
EntityHasBerserk
==================
*/
qboolean EntityHasBerserk(aas_entityinfo_t *entinfo) {
	if (entinfo->powerups & (1 << PW_BERSERK)) {
		return qtrue;
	}
	return qfalse;
}

/*
==================
EntityHasKamikze
==================
*/
qboolean EntityHasKamikaze(aas_entityinfo_t *entinfo) {
	if (entinfo->flags & EF_KAMIKAZE) {
		return qtrue;
	}
	return qfalse;
}

/*
==================
Bot1FCTFCarryingFlag
==================
*/
int Bot1FCTFCarryingFlag(bot_state_t *bs) {
	if (gametype != GT_1FCTF) return qfalse;

	if (bs->inventory[INVENTORY_NEUTRALFLAG] > 0) return qtrue;
	return qfalse;
}

#if FEAT_HARVESTER
/*
==================
EntityCarriesCubes
==================
*/
qboolean EntityCarriesCubes(aas_entityinfo_t *entinfo) {
	entityState_t state;

	if (gametype != GT_HARVESTER)
		return qfalse;
	//FIXME: get this info from the aas_entityinfo_t ?
	BotAI_GetEntityState(entinfo->number, &state);
	if (state.generic1 > 0)
		return qtrue;
	return qfalse;
}

/*
==================
BotHarvesterCarryingCubes
==================
*/
int BotHarvesterCarryingCubes(bot_state_t *bs) {
	if (gametype != GT_HARVESTER) return qfalse;

	if (bs->inventory[INVENTORY_REDCUBE] > 0) return qtrue;
	if (bs->inventory[INVENTORY_BLUECUBE] > 0) return qtrue;
	return qfalse;
}
#endif

/*
==================
BotRememberLastOrderedTask
==================
*/
void BotRememberLastOrderedTask(bot_state_t *bs) {
	if (!bs->ordered) {
		return;
	}
	bs->lastgoal_decisionmaker = bs->decisionmaker;
	bs->lastgoal_ltgtype = bs->ltgtype;
	memcpy(&bs->lastgoal_teamgoal, &bs->teamgoal, sizeof(bot_goal_t));
	bs->lastgoal_teammate = bs->teammate;
}

/*
==================
BotSetTeamStatus
==================
*/
void BotSetTeamStatus(bot_state_t *bs) {
	int teamtask;
	aas_entityinfo_t entinfo;

	teamtask = TEAMTASK_PATROL;

	switch(bs->ltgtype) {
		case LTG_TEAMHELP:
			break;
		case LTG_TEAMACCOMPANY:
			BotEntityInfo(bs->teammate, &entinfo);
			if ( ( (gametype == GT_CTF || gametype == GT_1FCTF) && EntityCarriesFlag(&entinfo))
#if FEAT_HARVESTER
				|| ( gametype == GT_HARVESTER && EntityCarriesCubes(&entinfo))
#endif
				) {
				teamtask = TEAMTASK_ESCORT;
			}
			else {
				teamtask = TEAMTASK_FOLLOW;
			}
			break;
		case LTG_DEFENDKEYAREA:
			teamtask = TEAMTASK_DEFENSE;
			break;
		case LTG_GETFLAG:
			teamtask = TEAMTASK_OFFENSE;
			break;
		case LTG_RUSHBASE:
			teamtask = TEAMTASK_DEFENSE;
			break;
		case LTG_RETURNFLAG:
			teamtask = TEAMTASK_RETRIEVE;
			break;
		case LTG_CAMP:
		case LTG_CAMPORDER:
			teamtask = TEAMTASK_CAMP;
			break;
		case LTG_PATROL:
			teamtask = TEAMTASK_PATROL;
			break;
		case LTG_GETITEM:
			teamtask = TEAMTASK_PATROL;
			break;
		case LTG_KILL:
			teamtask = TEAMTASK_PATROL;
			break;
		case LTG_HARVEST:
			teamtask = TEAMTASK_OFFENSE;
			break;
		case LTG_ATTACKENEMYBASE:
			teamtask = TEAMTASK_OFFENSE;
			break;
		default:
			teamtask = TEAMTASK_PATROL;
			break;
	}
	BotSetUserInfo(bs, "teamtask", va("%d", teamtask));
}

/*
==================
BotSetLastOrderedTask
==================
*/
int BotSetLastOrderedTask(bot_state_t *bs) {

	if (gametype == GT_CTF) {
		// don't go back to returning the flag if it's at the base
		if ( bs->lastgoal_ltgtype == LTG_RETURNFLAG ) {
			if ( BotTeam(bs) == TEAM_RED ) {
				if ( bs->redflagstatus == 0 ) {
					bs->lastgoal_ltgtype = 0;
				}
			}
			else {
				if ( bs->blueflagstatus == 0 ) {
					bs->lastgoal_ltgtype = 0;
				}
			}
		}
	}

	if ( bs->lastgoal_ltgtype ) {
		bs->decisionmaker = bs->lastgoal_decisionmaker;
		bs->ordered = qtrue;
		bs->ltgtype = bs->lastgoal_ltgtype;
		memcpy(&bs->teamgoal, &bs->lastgoal_teamgoal, sizeof(bot_goal_t));
		bs->teammate = bs->lastgoal_teammate;
		bs->teamgoal_time = FloatTime() + 300;
		BotSetTeamStatus(bs);
		//
		if ( gametype == GT_CTF ) {
			if ( bs->ltgtype == LTG_GETFLAG ) {
				bot_goal_t *tb, *eb;
				int tt, et;

				tb = BotTeamFlag(bs);
				eb = BotEnemyFlag(bs);
				tt = BotAASTravelTimeProxy(bs->origin, tb->origin);
				et = BotAASTravelTimeProxy(bs->origin, eb->origin);
				// if the travel time towards the enemy base is larger than towards our base
				if (et > tt) {
					//get an alternative route goal towards the enemy base
					BotGetAlternateRouteGoal(bs, BotOppositeTeam(bs));
				}
			}
		}
		return qtrue;
	}
	return qfalse;
}

/*
==================
BotRefuseOrder
==================
*/
void BotRefuseOrder(bot_state_t *bs) {
	if (!bs->ordered)
		return;
	// if the bot was ordered to do something
	if ( bs->order_time && bs->order_time > FloatTime() - 10 ) {
		trap_EA_Action(bs->client, ACTION_NEGATIVE);
		BotVoiceChat(bs, bs->decisionmaker, VOICECHAT_NO);
		bs->order_time = 0;
	}
}

/*
==================
BotCTFSeekGoals
==================
*/
void BotCTFSeekGoals(bot_state_t *bs) {
	float rnd, l1, l2;
	int flagstatus, c;
	vec3_t dir;
	aas_entityinfo_t entinfo;

	//when carrying a flag in ctf the bot should rush to the base
	if (BotCTFCarryingFlag(bs)) {
		//if not already rushing to the base
		if (bs->ltgtype != LTG_RUSHBASE) {
			BotRefuseOrder(bs);
			bs->ltgtype = LTG_RUSHBASE;
			bs->teamgoal_time = FloatTime() + CTF_RUSHBASE_TIME;
			bs->rushbaseaway_time = 0;
			bs->decisionmaker = bs->client;
			bs->ordered = qfalse;
			//
			switch(BotTeam(bs)) {
				case TEAM_RED: VectorSubtract(bs->origin, ctf_blueflag.origin, dir); break;
				case TEAM_BLUE: VectorSubtract(bs->origin, ctf_redflag.origin, dir); break;
				default: VectorSet(dir, 999, 999, 999); break;
			}
			// if the bot picked up the flag very close to the enemy base
			if ( VectorLength(dir) < 128 ) {
				// get an alternative route goal through the enemy base
				BotGetAlternateRouteGoal(bs, BotOppositeTeam(bs));
			} else {
				// don't use any alt route goal, just get the hell out of the base
				bs->altroutegoal.areanum = 0;
			}
			BotSetUserInfo(bs, "teamtask", va("%d", TEAMTASK_OFFENSE));
			BotVoiceChat(bs, -1, VOICECHAT_IHAVEFLAG);
		}
		else if (bs->rushbaseaway_time > FloatTime()) {
			if (BotTeam(bs) == TEAM_RED) flagstatus = bs->redflagstatus;
			else flagstatus = bs->blueflagstatus;
			//if the flag is back
			if (flagstatus == 0) {
				bs->rushbaseaway_time = 0;
			}
		}
		return;
	}
	// if the bot decided to follow someone
	if ( bs->ltgtype == LTG_TEAMACCOMPANY && !bs->ordered ) {
		// if the team mate being accompanied no longer carries the flag
		BotEntityInfo(bs->teammate, &entinfo);
		if (!EntityCarriesFlag(&entinfo)) {
			bs->ltgtype = 0;
		}
	}
	//
	if (BotTeam(bs) == TEAM_RED) flagstatus = bs->redflagstatus * 2 + bs->blueflagstatus;
	else flagstatus = bs->blueflagstatus * 2 + bs->redflagstatus;
	//if our team has the enemy flag and our flag is at the base
	if (flagstatus == 1) {
		//
		if (bs->owndecision_time < FloatTime()) {
			//if Not defending the base already
			if (!(bs->ltgtype == LTG_DEFENDKEYAREA &&
					(bs->teamgoal.number == ctf_redflag.number ||
					bs->teamgoal.number == ctf_blueflag.number))) {
				//if there is a visible team mate flag carrier
				c = BotTeamFlagCarrierVisible(bs);
				if (c >= 0 &&
						// and not already following the team mate flag carrier
						(bs->ltgtype != LTG_TEAMACCOMPANY || bs->teammate != c)) {
					//
					BotRefuseOrder(bs);
					//follow the flag carrier
					bs->decisionmaker = bs->client;
					bs->ordered = qfalse;
					//the team mate
					bs->teammate = c;
					//last time the team mate was visible
					bs->teammatevisible_time = FloatTime();
					//no message
					bs->teammessage_time = 0;
					//no arrive message
					bs->arrive_time = 1;
					//
					BotVoiceChat(bs, bs->teammate, VOICECHAT_ONFOLLOW);
					//get the team goal time
					bs->teamgoal_time = FloatTime() + TEAM_ACCOMPANY_TIME;
					bs->ltgtype = LTG_TEAMACCOMPANY;
					bs->formation_dist = 3.5 * 32;		//3.5 meter
					BotSetTeamStatus(bs);
					bs->owndecision_time = FloatTime() + 5;
				}
			}
		}
		return;
	}
	//if the enemy has our flag
	if ( flagstatus == 2 ) {
		//
		if ( bs->owndecision_time < FloatTime() ) {
			//if enemy flag carrier is visible
			c = BotEnemyFlagCarrierVisible( bs );
			if ( c >= 0 ) {
				//FIXME: fight enemy flag carrier
			}
			//if not already doing something important
			if ( bs->ltgtype != LTG_GETFLAG && bs->ltgtype != LTG_RETURNFLAG && bs->ltgtype != LTG_TEAMHELP &&
				 bs->ltgtype != LTG_TEAMACCOMPANY && bs->ltgtype != LTG_CAMPORDER && bs->ltgtype != LTG_PATROL &&
				 bs->ltgtype != LTG_GETITEM ) {
				BotRefuseOrder( bs );
				bs->decisionmaker = bs->client;
				bs->ordered		  = qfalse;
				//
				if ( wired_rng_float01( G_RNG_BOT( bs ) ) < 0.5 ) {
					//go for the enemy flag
					bs->ltgtype = LTG_GETFLAG;
				} else {
					bs->ltgtype = LTG_RETURNFLAG;
				}
				//no team message
				bs->teammessage_time = 0;
				//set the time the bot will stop getting the flag
				bs->teamgoal_time = FloatTime() + CTF_GETFLAG_TIME;
				//get an alternative route goal towards the enemy base
				BotGetAlternateRouteGoal( bs, BotOppositeTeam( bs ) );
				//
				BotSetTeamStatus( bs );
				bs->owndecision_time = FloatTime() + 5;
			}
		}
		return;
	}
	//if both flags Not at their bases
	if ( flagstatus == 3 ) {
		//
		if ( bs->owndecision_time < FloatTime() ) {
			// if not trying to return the flag and not following the team flag carrier
			if ( bs->ltgtype != LTG_RETURNFLAG && bs->ltgtype != LTG_TEAMACCOMPANY ) {
				//
				c = BotTeamFlagCarrierVisible( bs );
				// if there is a visible team mate flag carrier
				if ( c >= 0 ) {
					BotRefuseOrder( bs );
					//follow the flag carrier
					bs->decisionmaker = bs->client;
					bs->ordered		  = qfalse;
					//the team mate
					bs->teammate = c;
					//last time the team mate was visible
					bs->teammatevisible_time = FloatTime();
					//no message
					bs->teammessage_time = 0;
					//no arrive message
					bs->arrive_time = 1;
					//
					BotVoiceChat( bs, bs->teammate, VOICECHAT_ONFOLLOW );
					//get the team goal time
					bs->teamgoal_time  = FloatTime() + TEAM_ACCOMPANY_TIME;
					bs->ltgtype		   = LTG_TEAMACCOMPANY;
					bs->formation_dist = 3.5 * 32; //3.5 meter
					//
					BotSetTeamStatus( bs );
					bs->owndecision_time = FloatTime() + 5;
				} else {
					BotRefuseOrder( bs );
					bs->decisionmaker = bs->client;
					bs->ordered		  = qfalse;
					//get the enemy flag
					bs->teammessage_time = FloatTime() + 2 * wired_rng_float01( G_RNG_BOT( bs ) );
					//get the flag
					bs->ltgtype = LTG_RETURNFLAG;
					//set the time the bot will stop getting the flag
					bs->teamgoal_time = FloatTime() + CTF_RETURNFLAG_TIME;
					//get an alternative route goal towards the enemy base
					BotGetAlternateRouteGoal( bs, BotOppositeTeam( bs ) );
					//
					BotSetTeamStatus( bs );
					bs->owndecision_time = FloatTime() + 5;
				}
			}
		}
		return;
	}
	// don't just do something wait for the bot team leader to give orders
	if (BotTeamLeader(bs)) {
		return;
	}
	// if the bot is ordered to do something
	if ( bs->lastgoal_ltgtype ) {
		bs->teamgoal_time += 60;
	}
	// if the bot decided to do something on its own and has a last ordered goal
	if ( !bs->ordered && bs->lastgoal_ltgtype ) {
		bs->ltgtype = 0;
	}
	//if already a CTF or team goal
	if (bs->ltgtype == LTG_TEAMHELP ||
			bs->ltgtype == LTG_TEAMACCOMPANY ||
			bs->ltgtype == LTG_DEFENDKEYAREA ||
			bs->ltgtype == LTG_GETFLAG ||
			bs->ltgtype == LTG_RUSHBASE ||
			bs->ltgtype == LTG_RETURNFLAG ||
			bs->ltgtype == LTG_CAMPORDER ||
			bs->ltgtype == LTG_PATROL ||
			bs->ltgtype == LTG_GETITEM ||
			bs->ltgtype == LTG_MAKELOVE_UNDER ||
			bs->ltgtype == LTG_MAKELOVE_ONTOP) {
		return;
	}
	//
	if (BotSetLastOrderedTask(bs))
		return;
	//
	if (bs->owndecision_time > FloatTime())
		return;;
	//if the bot is roaming
	if (bs->ctfroam_time > FloatTime())
		return;
	//if the bot has enough aggression to decide what to do
	if (BotAggression(bs) < 50)
		return;
	//set the time to send a message to the team mates
	bs->teammessage_time = FloatTime() + 2 * wired_rng_float01( G_RNG_BOT( bs ) );
	//
	if (bs->directives.preference & (TEAMTP_ATTACKER|TEAMTP_DEFENDER)) {
		if (bs->directives.preference & TEAMTP_ATTACKER) {
			l1 = 0.7f;
		}
		else {
			l1 = 0.2f;
		}
		l2 = 0.9f;
	}
	else {
		l1 = 0.4f;
		l2 = 0.7f;
	}
	//get the flag or defend the base
	rnd = wired_rng_float01( G_RNG_BOT( bs ) );
	if (rnd < l1 && ctf_redflag.areanum && ctf_blueflag.areanum) {
		bs->decisionmaker = bs->client;
		bs->ordered = qfalse;
		bs->ltgtype = LTG_GETFLAG;
		//set the time the bot will stop getting the flag
		bs->teamgoal_time = FloatTime() + CTF_GETFLAG_TIME;
		//get an alternative route goal towards the enemy base
		BotGetAlternateRouteGoal(bs, BotOppositeTeam(bs));
		BotSetTeamStatus(bs);
	}
	else if (rnd < l2 && ctf_redflag.areanum && ctf_blueflag.areanum) {
		bs->decisionmaker = bs->client;
		bs->ordered = qfalse;
		//
		if (BotTeam(bs) == TEAM_RED) memcpy(&bs->teamgoal, &ctf_redflag, sizeof(bot_goal_t));
		else memcpy(&bs->teamgoal, &ctf_blueflag, sizeof(bot_goal_t));
		//set the ltg type
		bs->ltgtype = LTG_DEFENDKEYAREA;
		//set the time the bot stops defending the base
		bs->teamgoal_time = FloatTime() + TEAM_DEFENDKEYAREA_TIME;
		bs->defendaway_time = 0;
		BotSetTeamStatus(bs);
	}
	else {
		bs->ltgtype = 0;
		//set the time the bot will stop roaming
		bs->ctfroam_time = FloatTime() + CTF_ROAM_TIME;
		BotSetTeamStatus(bs);
	}
	bs->owndecision_time = FloatTime() + 5;
#ifdef DEBUG
	BotPrintTeamGoal(bs);
#endif //DEBUG
}

/*
==================
BotCTFRetreatGoals
==================
*/
void BotCTFRetreatGoals(bot_state_t *bs) {
	//when carrying a flag in ctf the bot should rush to the base
	if (BotCTFCarryingFlag(bs)) {
		//if not already rushing to the base
		if (bs->ltgtype != LTG_RUSHBASE) {
			BotRefuseOrder(bs);
			bs->ltgtype = LTG_RUSHBASE;
			bs->teamgoal_time = FloatTime() + CTF_RUSHBASE_TIME;
			bs->rushbaseaway_time = 0;
			bs->decisionmaker = bs->client;
			bs->ordered = qfalse;
			BotSetTeamStatus(bs);
		}
	}
}

/*
==================
Bot1FCTFSeekGoals
==================
*/
void Bot1FCTFSeekGoals(bot_state_t *bs) {
	aas_entityinfo_t entinfo;
	float rnd, l1, l2;
	int c;

	//when carrying a flag in ctf the bot should rush to the base
	if (Bot1FCTFCarryingFlag(bs)) {
		//if not already rushing to the base
		if (bs->ltgtype != LTG_RUSHBASE) {
			BotRefuseOrder(bs);
			bs->ltgtype = LTG_RUSHBASE;
			bs->teamgoal_time = FloatTime() + CTF_RUSHBASE_TIME;
			bs->rushbaseaway_time = 0;
			bs->decisionmaker = bs->client;
			bs->ordered = qfalse;
			//get an alternative route goal towards the enemy base
			BotGetAlternateRouteGoal(bs, BotOppositeTeam(bs));
			//
			BotSetTeamStatus(bs);
			BotVoiceChat(bs, -1, VOICECHAT_IHAVEFLAG);
		}
		return;
	}
	// if the bot decided to follow someone
	if ( bs->ltgtype == LTG_TEAMACCOMPANY && !bs->ordered ) {
		// if the team mate being accompanied no longer carries the flag
		BotEntityInfo(bs->teammate, &entinfo);
		if (!EntityCarriesFlag(&entinfo)) {
			bs->ltgtype = 0;
		}
	}
	//our team has the flag
	if (bs->neutralflagstatus == 1) {
		if (bs->owndecision_time < FloatTime()) {
			// if not already following someone
			if (bs->ltgtype != LTG_TEAMACCOMPANY) {
				//if there is a visible team mate flag carrier
				c = BotTeamFlagCarrierVisible(bs);
				if (c >= 0) {
					BotRefuseOrder(bs);
					//follow the flag carrier
					bs->decisionmaker = bs->client;
					bs->ordered = qfalse;
					//the team mate
					bs->teammate = c;
					//last time the team mate was visible
					bs->teammatevisible_time = FloatTime();
					//no message
					bs->teammessage_time = 0;
					//no arrive message
					bs->arrive_time = 1;
					//
					BotVoiceChat(bs, bs->teammate, VOICECHAT_ONFOLLOW);
					//get the team goal time
					bs->teamgoal_time = FloatTime() + TEAM_ACCOMPANY_TIME;
					bs->ltgtype = LTG_TEAMACCOMPANY;
					bs->formation_dist = 3.5 * 32;		//3.5 meter
					BotSetTeamStatus(bs);
					bs->owndecision_time = FloatTime() + 5;
					return;
				}
			}
			//if already a CTF or team goal
			if (bs->ltgtype == LTG_TEAMHELP ||
					bs->ltgtype == LTG_TEAMACCOMPANY ||
					bs->ltgtype == LTG_DEFENDKEYAREA ||
					bs->ltgtype == LTG_GETFLAG ||
					bs->ltgtype == LTG_RUSHBASE ||
					bs->ltgtype == LTG_CAMPORDER ||
					bs->ltgtype == LTG_PATROL ||
					bs->ltgtype == LTG_ATTACKENEMYBASE ||
					bs->ltgtype == LTG_GETITEM ||
					bs->ltgtype == LTG_MAKELOVE_UNDER ||
					bs->ltgtype == LTG_MAKELOVE_ONTOP) {
				return;
			}
			//if not already attacking the enemy base
			if (bs->ltgtype != LTG_ATTACKENEMYBASE) {
				BotRefuseOrder(bs);
				bs->decisionmaker = bs->client;
				bs->ordered = qfalse;
				//
				if (BotTeam(bs) == TEAM_RED) memcpy(&bs->teamgoal, &ctf_blueflag, sizeof(bot_goal_t));
				else memcpy(&bs->teamgoal, &ctf_redflag, sizeof(bot_goal_t));
				//set the ltg type
				bs->ltgtype = LTG_ATTACKENEMYBASE;
				//set the time the bot will stop getting the flag
				bs->teamgoal_time = FloatTime() + TEAM_ATTACKENEMYBASE_TIME;
				BotSetTeamStatus(bs);
				bs->owndecision_time = FloatTime() + 5;
			}
		}
		return;
	}
	//enemy team has the flag
	if ( bs->neutralflagstatus == 2 ) {
		if ( bs->owndecision_time < FloatTime() ) {
			c = BotEnemyFlagCarrierVisible( bs );
			if ( c >= 0 ) {
				//FIXME: attack enemy flag carrier
			}
			//if already a CTF or team goal
			if ( bs->ltgtype == LTG_TEAMHELP || bs->ltgtype == LTG_TEAMACCOMPANY || bs->ltgtype == LTG_CAMPORDER ||
				 bs->ltgtype == LTG_PATROL || bs->ltgtype == LTG_GETITEM ) {
				return;
			}
			// if not already defending the base
			if ( bs->ltgtype != LTG_DEFENDKEYAREA ) {
				BotRefuseOrder( bs );
				bs->decisionmaker = bs->client;
				bs->ordered		  = qfalse;
				//
				if ( BotTeam( bs ) == TEAM_RED )
					memcpy( &bs->teamgoal, &ctf_redflag, sizeof( bot_goal_t ) );
				else
					memcpy( &bs->teamgoal, &ctf_blueflag, sizeof( bot_goal_t ) );
				//set the ltg type
				bs->ltgtype = LTG_DEFENDKEYAREA;
				//set the time the bot stops defending the base
				bs->teamgoal_time	= FloatTime() + TEAM_DEFENDKEYAREA_TIME;
				bs->defendaway_time = 0;
				BotSetTeamStatus( bs );
				bs->owndecision_time = FloatTime() + 5;
			}
		}
		return;
	}
	// don't just do something wait for the bot team leader to give orders
	if (BotTeamLeader(bs)) {
		return;
	}
	// if the bot is ordered to do something
	if ( bs->lastgoal_ltgtype ) {
		bs->teamgoal_time += 60;
	}
	// if the bot decided to do something on its own and has a last ordered goal
	if ( !bs->ordered && bs->lastgoal_ltgtype ) {
		bs->ltgtype = 0;
	}
	//if already a CTF or team goal
	if (bs->ltgtype == LTG_TEAMHELP ||
			bs->ltgtype == LTG_TEAMACCOMPANY ||
			bs->ltgtype == LTG_DEFENDKEYAREA ||
			bs->ltgtype == LTG_GETFLAG ||
			bs->ltgtype == LTG_RUSHBASE ||
			bs->ltgtype == LTG_RETURNFLAG ||
			bs->ltgtype == LTG_CAMPORDER ||
			bs->ltgtype == LTG_PATROL ||
			bs->ltgtype == LTG_ATTACKENEMYBASE ||
			bs->ltgtype == LTG_GETITEM ||
			bs->ltgtype == LTG_MAKELOVE_UNDER ||
			bs->ltgtype == LTG_MAKELOVE_ONTOP) {
		return;
	}
	//
	if (BotSetLastOrderedTask(bs))
		return;
	//
	if (bs->owndecision_time > FloatTime())
		return;;
	//if the bot is roaming
	if (bs->ctfroam_time > FloatTime())
		return;
	//if the bot has enough aggression to decide what to do
	if (BotAggression(bs) < 50)
		return;
	//set the time to send a message to the team mates
	bs->teammessage_time = FloatTime() + 2 * wired_rng_float01( G_RNG_BOT( bs ) );
	//
	if (bs->directives.preference & (TEAMTP_ATTACKER|TEAMTP_DEFENDER)) {
		if (bs->directives.preference & TEAMTP_ATTACKER) {
			l1 = 0.7f;
		}
		else {
			l1 = 0.2f;
		}
		l2 = 0.9f;
	}
	else {
		l1 = 0.4f;
		l2 = 0.7f;
	}
	//get the flag or defend the base
	rnd = wired_rng_float01( G_RNG_BOT( bs ) );
	if (rnd < l1 && ctf_neutralflag.areanum) {
		bs->decisionmaker = bs->client;
		bs->ordered = qfalse;
		bs->ltgtype = LTG_GETFLAG;
		//set the time the bot will stop getting the flag
		bs->teamgoal_time = FloatTime() + CTF_GETFLAG_TIME;
		BotSetTeamStatus(bs);
	}
	else if (rnd < l2 && ctf_redflag.areanum && ctf_blueflag.areanum) {
		bs->decisionmaker = bs->client;
		bs->ordered = qfalse;
		//
		if (BotTeam(bs) == TEAM_RED) memcpy(&bs->teamgoal, &ctf_redflag, sizeof(bot_goal_t));
		else memcpy(&bs->teamgoal, &ctf_blueflag, sizeof(bot_goal_t));
		//set the ltg type
		bs->ltgtype = LTG_DEFENDKEYAREA;
		//set the time the bot stops defending the base
		bs->teamgoal_time = FloatTime() + TEAM_DEFENDKEYAREA_TIME;
		bs->defendaway_time = 0;
		BotSetTeamStatus(bs);
	}
	else {
		bs->ltgtype = 0;
		//set the time the bot will stop roaming
		bs->ctfroam_time = FloatTime() + CTF_ROAM_TIME;
		BotSetTeamStatus(bs);
	}
	bs->owndecision_time = FloatTime() + 5;
#ifdef DEBUG
	BotPrintTeamGoal(bs);
#endif //DEBUG
}

/*
==================
Bot1FCTFRetreatGoals
==================
*/
void Bot1FCTFRetreatGoals(bot_state_t *bs) {
	//when carrying a flag in ctf the bot should rush to the enemy base
	if (Bot1FCTFCarryingFlag(bs)) {
		//if not already rushing to the base
		if (bs->ltgtype != LTG_RUSHBASE) {
			BotRefuseOrder(bs);
			bs->ltgtype = LTG_RUSHBASE;
			bs->teamgoal_time = FloatTime() + CTF_RUSHBASE_TIME;
			bs->rushbaseaway_time = 0;
			bs->decisionmaker = bs->client;
			bs->ordered = qfalse;
			//get an alternative route goal towards the enemy base
			BotGetAlternateRouteGoal(bs, BotOppositeTeam(bs));
			BotSetTeamStatus(bs);
		}
	}
}

#if FEAT_OVERLOAD
/*
==================
BotObeliskSeekGoals
==================
*/
void BotObeliskSeekGoals(bot_state_t *bs) {
	float rnd, l1, l2;

	// don't just do something wait for the bot team leader to give orders
	if (BotTeamLeader(bs)) {
		return;
	}
	// if the bot is ordered to do something
	if ( bs->lastgoal_ltgtype ) {
		bs->teamgoal_time += 60;
	}
	//if already a team goal
	if (bs->ltgtype == LTG_TEAMHELP ||
			bs->ltgtype == LTG_TEAMACCOMPANY ||
			bs->ltgtype == LTG_DEFENDKEYAREA ||
			bs->ltgtype == LTG_GETFLAG ||
			bs->ltgtype == LTG_RUSHBASE ||
			bs->ltgtype == LTG_RETURNFLAG ||
			bs->ltgtype == LTG_CAMPORDER ||
			bs->ltgtype == LTG_PATROL ||
			bs->ltgtype == LTG_ATTACKENEMYBASE ||
			bs->ltgtype == LTG_GETITEM ||
			bs->ltgtype == LTG_MAKELOVE_UNDER ||
			bs->ltgtype == LTG_MAKELOVE_ONTOP) {
		return;
	}
	//
	if (BotSetLastOrderedTask(bs))
		return;
	//if the bot is roaming
	if (bs->ctfroam_time > FloatTime())
		return;
	//if the bot has enough aggression to decide what to do
	if (BotAggression(bs) < 50)
		return;
	//set the time to send a message to the team mates
	bs->teammessage_time = FloatTime() + 2 * wired_rng_float01( G_RNG_BOT( bs ) );
	//
	if (bs->directives.preference & (TEAMTP_ATTACKER|TEAMTP_DEFENDER)) {
		if (bs->directives.preference & TEAMTP_ATTACKER) {
			l1 = 0.7f;
		}
		else {
			l1 = 0.2f;
		}
		l2 = 0.9f;
	}
	else {
		l1 = 0.4f;
		l2 = 0.7f;
	}
	//get the flag or defend the base
	rnd = wired_rng_float01( G_RNG_BOT( bs ) );
	if (rnd < l1 && redobelisk.areanum && blueobelisk.areanum) {
		bs->decisionmaker = bs->client;
		bs->ordered = qfalse;
		//
		if (BotTeam(bs) == TEAM_RED) memcpy(&bs->teamgoal, &blueobelisk, sizeof(bot_goal_t));
		else memcpy(&bs->teamgoal, &redobelisk, sizeof(bot_goal_t));
		//set the ltg type
		bs->ltgtype = LTG_ATTACKENEMYBASE;
		//set the time the bot will stop attacking the enemy base
		bs->teamgoal_time = FloatTime() + TEAM_ATTACKENEMYBASE_TIME;
		//get an alternate route goal towards the enemy base
		BotGetAlternateRouteGoal(bs, BotOppositeTeam(bs));
		BotSetTeamStatus(bs);
	}
	else if (rnd < l2 && redobelisk.areanum && blueobelisk.areanum) {
		bs->decisionmaker = bs->client;
		bs->ordered = qfalse;
		//
		if (BotTeam(bs) == TEAM_RED) memcpy(&bs->teamgoal, &redobelisk, sizeof(bot_goal_t));
		else memcpy(&bs->teamgoal, &blueobelisk, sizeof(bot_goal_t));
		//set the ltg type
		bs->ltgtype = LTG_DEFENDKEYAREA;
		//set the time the bot stops defending the base
		bs->teamgoal_time = FloatTime() + TEAM_DEFENDKEYAREA_TIME;
		bs->defendaway_time = 0;
		BotSetTeamStatus(bs);
	}
	else {
		bs->ltgtype = 0;
		//set the time the bot will stop roaming
		bs->ctfroam_time = FloatTime() + CTF_ROAM_TIME;
		BotSetTeamStatus(bs);
	}
}

/*
==================
BotObeliskRetreatGoals
==================
*/
void BotObeliskRetreatGoals(bot_state_t *bs) {
	//nothing special
}
#endif

#if FEAT_HARVESTER
/*
==================
BotGoHarvest
==================
*/
void BotGoHarvest(bot_state_t *bs) {
	//
	if (BotTeam(bs) == TEAM_RED) memcpy(&bs->teamgoal, &blueobelisk, sizeof(bot_goal_t));
	else memcpy(&bs->teamgoal, &redobelisk, sizeof(bot_goal_t));
	//set the ltg type
	bs->ltgtype = LTG_HARVEST;
	//set the time the bot will stop harvesting
	bs->teamgoal_time = FloatTime() + TEAM_HARVEST_TIME;
	bs->harvestaway_time = 0;
	BotSetTeamStatus(bs);
}

/*
==================
BotHarvesterSeekGoals
==================
*/
void BotHarvesterSeekGoals(bot_state_t *bs) {
	aas_entityinfo_t entinfo;
	float rnd, l1, l2;
	int c;

	//when carrying cubes in harvester the bot should rush to the base
	if (BotHarvesterCarryingCubes(bs)) {
		//if not already rushing to the base
		if (bs->ltgtype != LTG_RUSHBASE) {
			BotRefuseOrder(bs);
			bs->ltgtype = LTG_RUSHBASE;
			bs->teamgoal_time = FloatTime() + CTF_RUSHBASE_TIME;
			bs->rushbaseaway_time = 0;
			bs->decisionmaker = bs->client;
			bs->ordered = qfalse;
			//get an alternative route goal towards the enemy base
			BotGetAlternateRouteGoal(bs, BotOppositeTeam(bs));
			//
			BotSetTeamStatus(bs);
		}
		return;
	}
	// don't just do something wait for the bot team leader to give orders
	if (BotTeamLeader(bs)) {
		return;
	}
	// if the bot decided to follow someone
	if ( bs->ltgtype == LTG_TEAMACCOMPANY && !bs->ordered ) {
		// if the team mate being accompanied no longer carries the flag
		BotEntityInfo(bs->teammate, &entinfo);
		if (!EntityCarriesCubes(&entinfo)) {
			bs->ltgtype = 0;
		}
	}
	// if the bot is ordered to do something
	if ( bs->lastgoal_ltgtype ) {
		bs->teamgoal_time += 60;
	}
	//if not yet doing something
	if (bs->ltgtype == LTG_TEAMHELP ||
			bs->ltgtype == LTG_TEAMACCOMPANY ||
			bs->ltgtype == LTG_DEFENDKEYAREA ||
			bs->ltgtype == LTG_GETFLAG ||
			bs->ltgtype == LTG_CAMPORDER ||
			bs->ltgtype == LTG_PATROL ||
			bs->ltgtype == LTG_ATTACKENEMYBASE ||
			bs->ltgtype == LTG_HARVEST ||
			bs->ltgtype == LTG_GETITEM ||
			bs->ltgtype == LTG_MAKELOVE_UNDER ||
			bs->ltgtype == LTG_MAKELOVE_ONTOP) {
		return;
	}
	//
	if (BotSetLastOrderedTask(bs))
		return;
	//if the bot is roaming
	if (bs->ctfroam_time > FloatTime())
		return;
	//if the bot has enough aggression to decide what to do
	if (BotAggression(bs) < 50)
		return;
	//set the time to send a message to the team mates
	bs->teammessage_time = FloatTime() + 2 * wired_rng_float01( G_RNG_BOT( bs ) );
	//
	c = BotEnemyCubeCarrierVisible(bs);
	if (c >= 0) {
		//FIXME: attack enemy cube carrier
	}
	if (bs->ltgtype != LTG_TEAMACCOMPANY) {
		//if there is a visible team mate carrying cubes
		c = BotTeamCubeCarrierVisible(bs);
		if (c >= 0) {
			//follow the team mate carrying cubes
			bs->decisionmaker = bs->client;
			bs->ordered = qfalse;
			//the team mate
			bs->teammate = c;
			//last time the team mate was visible
			bs->teammatevisible_time = FloatTime();
			//no message
			bs->teammessage_time = 0;
			//no arrive message
			bs->arrive_time = 1;
			//
			BotVoiceChat(bs, bs->teammate, VOICECHAT_ONFOLLOW);
			//get the team goal time
			bs->teamgoal_time = FloatTime() + TEAM_ACCOMPANY_TIME;
			bs->ltgtype = LTG_TEAMACCOMPANY;
			bs->formation_dist = 3.5 * 32;		//3.5 meter
			BotSetTeamStatus(bs);
			return;
		}
	}
	//
	if (bs->directives.preference & (TEAMTP_ATTACKER|TEAMTP_DEFENDER)) {
		if (bs->directives.preference & TEAMTP_ATTACKER) {
			l1 = 0.7f;
		}
		else {
			l1 = 0.2f;
		}
		l2 = 0.9f;
	}
	else {
		l1 = 0.4f;
		l2 = 0.7f;
	}
	//
	rnd = wired_rng_float01( G_RNG_BOT( bs ) );
	if (rnd < l1 && redobelisk.areanum && blueobelisk.areanum) {
		bs->decisionmaker = bs->client;
		bs->ordered = qfalse;
		BotGoHarvest(bs);
	}
	else if (rnd < l2 && redobelisk.areanum && blueobelisk.areanum) {
		bs->decisionmaker = bs->client;
		bs->ordered = qfalse;
		//
		if (BotTeam(bs) == TEAM_RED) memcpy(&bs->teamgoal, &redobelisk, sizeof(bot_goal_t));
		else memcpy(&bs->teamgoal, &blueobelisk, sizeof(bot_goal_t));
		//set the ltg type
		bs->ltgtype = LTG_DEFENDKEYAREA;
		//set the time the bot stops defending the base
		bs->teamgoal_time = FloatTime() + TEAM_DEFENDKEYAREA_TIME;
		bs->defendaway_time = 0;
		BotSetTeamStatus(bs);
	}
	else {
		bs->ltgtype = 0;
		//set the time the bot will stop roaming
		bs->ctfroam_time = FloatTime() + CTF_ROAM_TIME;
		BotSetTeamStatus(bs);
	}
}

/*
==================
BotHarvesterRetreatGoals
==================
*/
void BotHarvesterRetreatGoals(bot_state_t *bs) {
	//when carrying cubes in harvester the bot should rush to the base
	if (BotHarvesterCarryingCubes(bs)) {
		//if not already rushing to the base
		if (bs->ltgtype != LTG_RUSHBASE) {
			BotRefuseOrder(bs);
			bs->ltgtype = LTG_RUSHBASE;
			bs->teamgoal_time = FloatTime() + CTF_RUSHBASE_TIME;
			bs->rushbaseaway_time = 0;
			bs->decisionmaker = bs->client;
			bs->ordered = qfalse;
			BotSetTeamStatus(bs);
		}
		return;
	}
}
#endif

/*
==================
BotKingOfTheHillSeekGoals
==================
*/
void BotKingOfTheHillSeekGoals(bot_state_t *bs) {
}

/*
==================
BotTeamGoals
==================
*/
void BotTeamGoals(bot_state_t *bs, int retreat) {

	if ( retreat ) {
		if (gametype == GT_CTF) {
			BotCTFChatEvent( bs->client, "ctf_defend" );
			BotCTFRetreatGoals(bs);
		}
		else if (gametype == GT_1FCTF) {
			Bot1FCTFRetreatGoals(bs);
		}
#if FEAT_OVERLOAD
		else if (gametype == GT_OBELISK) {
			BotObeliskRetreatGoals(bs);
		}
#endif
#if FEAT_HARVESTER
		else if (gametype == GT_HARVESTER) {
			BotHarvesterRetreatGoals(bs);
		}
#endif
	}
	else {
		if (gametype == GT_CTF) {
			//decide what to do in CTF mode
			BotCTFChatEvent( bs->client, "ctf_attack" );
			BotCTFSeekGoals(bs);
		}
		else if (gametype == GT_1FCTF) {
			Bot1FCTFSeekGoals(bs);
		}
#if FEAT_OVERLOAD
		else if (gametype == GT_OBELISK) {
			BotObeliskSeekGoals(bs);
		}
#endif
#if FEAT_HARVESTER
		else if (gametype == GT_HARVESTER) {
			BotHarvesterSeekGoals(bs);
		}
#endif

        if (gametype == GT_KINGOFTHEHILL) {
            //decide what to do in CTF mode
            BotKingOfTheHillSeekGoals(bs);
        }
	}
	// reset the order time which is used to see if
	// we decided to refuse an order
	bs->order_time = 0;
}

/*
==================
BotPointAreaNum
==================
*/
int BotPointAreaNum(vec3_t origin) {
	// Recast point-to-poly: the nearest walkable poly ref stands in for the
	// old AAS area number (nonzero = valid navigable area, 0 = none). Generous
	// extents so an origin that floats above the floor or sits inside a brush
	// still snaps down to the walkable poly below.
	vec3_t extents = { 280.0f, 280.0f, 480.0f };
	return (int)trap_Nav_FindNearestPoly(origin, extents);
}

/*
==================
BotAASTravelTimeProxy

Straight-line distance scaled to AAS travel-time units (centiseconds). AAS
travel time was ~ (distance / movement-speed) * 100; using an approximate run
speed of 320 u/s gives distance * 100 / 320 = distance * 0.3125. Monotonic:
closer goal -> smaller value. Replaces the dead trap_AAS_AreaTravelTimeToGoalArea
for the generic (non-CTF) comparison sites; always >= 1 so a valid goal never
reads as unreachable (0).
==================
*/
int BotAASTravelTimeProxy(vec3_t from, vec3_t to) {
	vec3_t delta;
	float dist, cs;

	VectorSubtract(to, from, delta);
	dist = VectorLength(delta);
	cs = dist * (100.0f / 320.0f);
	if (cs < 1.0f) cs = 1.0f;
	return (int)cs;
}

/*
==================
ClientName
==================
*/
char *ClientName(int client, char *name, int size) {
	char buf[MAX_INFO_STRING];

	if (client < 0 || client >= MAX_CLIENTS) {
		BotAI_Print(PRT_ERROR, "ClientName: client out of range\n");
		return "[client out of range]";
	}
	trap_GetConfigstring(CS_PLAYERS+client, buf, sizeof(buf));
	Q_strncpyz(name, Info_ValueForKey(buf, "n"), size);
	Q_CleanStr( name );
	return name;
}

/*
==================
ClientSkin
==================
*/
char *ClientSkin(int client, char *skin, int size) {
	char buf[MAX_INFO_STRING];

	if (client < 0 || client >= MAX_CLIENTS) {
		BotAI_Print(PRT_ERROR, "ClientSkin: client out of range\n");
		return "[client out of range]";
	}
	trap_GetConfigstring(CS_PLAYERS+client, buf, sizeof(buf));
	Q_strncpyz(skin, Info_ValueForKey(buf, "char"), size);
	return skin;
}

/*
==================
ClientFromName
==================
*/
int ClientFromName(char *name) {
	char buf[MAX_INFO_STRING];

	for (int i = 0; i < level.maxclients; i++) {
		trap_GetConfigstring(CS_PLAYERS+i, buf, sizeof(buf));
		Q_CleanStr( buf );
		if (!Q_stricmp(Info_ValueForKey(buf, "n"), name)) return i;
	}
	return -1;
}

/*
==================
ClientOnSameTeamFromName
==================
*/
int ClientOnSameTeamFromName(bot_state_t *bs, char *name) {
	char buf[MAX_INFO_STRING];

	for (int i = 0; i < level.maxclients; i++) {
		if (!BotSameTeam(bs, i))
			continue;
		trap_GetConfigstring(CS_PLAYERS+i, buf, sizeof(buf));
		Q_CleanStr( buf );
		if (!Q_stricmp(Info_ValueForKey(buf, "n"), name)) return i;
	}
	return -1;
}

/*
==================
stristr
==================
*/
char *stristr(char *str, char *charset) {
	int i;

	while(*str) {
		for (i = 0; charset[i] && str[i]; i++) {
			if (toupper(charset[i]) != toupper(str[i])) break;
		}
		if (!charset[i]) return str;
		str++;
	}
	return NULL;
}

/*
==================
EasyClientName
==================
*/
char *EasyClientName(int client, char *buf, int size) {
	char *str1, *str2, *ptr, c;
	char name[128] = {0};

	ClientName(client, name, sizeof(name));

	for (int i = 0; name[i]; i++) name[i] &= 127;
	//remove all spaces
	for (ptr = strstr(name, " "); ptr; ptr = strstr(name, " ")) {
		memmove(ptr, ptr+1, strlen(ptr+1)+1);
	}
	//check for [x] and ]x[ clan names
	str1 = strstr(name, "[");
	str2 = strstr(name, "]");
	if (str1 && str2) {
		if (str2 > str1) memmove(str1, str2+1, strlen(str2+1)+1);
		else memmove(str2, str1+1, strlen(str1+1)+1);
	}
	//remove Mr prefix
	if ((name[0] == 'm' || name[0] == 'M') &&
			(name[1] == 'r' || name[1] == 'R')) {
		memmove(name, name+2, strlen(name+2)+1);
	}
	//only allow lower case alphabet characters
	ptr = name;
	while(*ptr) {
		c = *ptr;
		if ((c >= 'a' && c <= 'z') ||
				(c >= '0' && c <= '9') || c == '_') {
			ptr++;
		}
		else if (c >= 'A' && c <= 'Z') {
			*ptr += 'a' - 'A';
			ptr++;
		}
		else {
			memmove(ptr, ptr+1, strlen(ptr + 1)+1);
		}
	}
	Q_strncpyz(buf, name, size);
	return buf;
}

/*
==================
BotSynonymContext
==================
*/
int BotSynonymContext(bot_state_t *bs) {
	int context;

	context = CONTEXT_NORMAL|CONTEXT_NEARBYITEM|CONTEXT_NAMES;
	//
	if (gametype == GT_CTF || gametype == GT_1FCTF) {
		if (BotTeam(bs) == TEAM_RED) context |= CONTEXT_CTFREDTEAM;
		else context |= CONTEXT_CTFBLUETEAM;
	}
#if FEAT_OVERLOAD
	else if (gametype == GT_OBELISK) {
		if (BotTeam(bs) == TEAM_RED) context |= CONTEXT_OBELISKREDTEAM;
		else context |= CONTEXT_OBELISKBLUETEAM;
	}
#endif
#if FEAT_HARVESTER
	else if (gametype == GT_HARVESTER) {
		if (BotTeam(bs) == TEAM_RED) context |= CONTEXT_HARVESTERREDTEAM;
		else context |= CONTEXT_HARVESTERBLUETEAM;
	}
#endif
	return context;
}

/*
==================
BotChooseWeapon
==================
*/
void BotChooseWeapon(bot_state_t *bs) {
	int newweaponnum;
	// Save the final weapon chosen last frame BEFORE DPS analysis can clobber bs->weaponnum.
	// BotChooseWeaponDPS writes bs->weaponnum internally, so comparing bs->weaponnum after
	// DPS would always differ from the Lua pick, stamping weaponchange_time every frame.
	int prevweaponnum = bs->weaponnum;

	if (bs->cur_ps.weaponstate == WEAPON_RAISING ||
			bs->cur_ps.weaponstate == WEAPON_DROPPING) {
		trap_EA_SelectWeapon(bs->client, bs->weaponnum);
	}
	else {
		BotAccuracyUpdate(bs);
		BotChooseWeaponDPS(bs);
		newweaponnum = bs->weaponnum;
		if ( bs->wiredIntelActive ) {
			newweaponnum = WiredIntel_ChooseWeapon( bs, newweaponnum );
		}
		if (prevweaponnum != newweaponnum) bs->weaponchange_time = FloatTime();
		bs->weaponnum = newweaponnum;
		//BotAI_Print(PRT_MESSAGE, "bs->weaponnum = %d\n", bs->weaponnum);
		trap_EA_SelectWeapon(bs->client, bs->weaponnum);
	}
}

/*
==================
BotSetupForMovement
==================
*/
void BotSetupForMovement(bot_state_t *bs) {
	bot_initmove_t initmove;

	memset(&initmove, 0, sizeof(bot_initmove_t));
	VectorCopy(bs->cur_ps.origin, initmove.origin);
	VectorCopy(bs->cur_ps.velocity, initmove.velocity);
	VectorClear(initmove.viewoffset);
	initmove.viewoffset[2] += bs->cur_ps.viewheight;
	initmove.entitynum = bs->entitynum;
	initmove.client = bs->client;
	initmove.thinktime = bs->thinktime;
	//set the onground flag
	if (bs->cur_ps.groundEntityNum != ENTITYNUM_NONE) initmove.or_moveflags |= MFL_ONGROUND;
	//set the teleported flag
	if ((bs->cur_ps.pm_flags & PMF_TIME_KNOCKBACK) && (bs->cur_ps.pm_time > 0)) {
		initmove.or_moveflags |= MFL_TELEPORTED;
	}
	//set the waterjump flag
	if ((bs->cur_ps.pm_flags & PMF_TIME_WATERJUMP) && (bs->cur_ps.pm_time > 0)) {
		initmove.or_moveflags |= MFL_WATERJUMP;
	}
	//set presence type
	if (bs->cur_ps.pm_flags & PMF_DUCKED) initmove.presencetype = PRESENCE_CROUCH;
	else initmove.presencetype = PRESENCE_NORMAL;
	//
	if (bs->walker > 0.5) initmove.or_moveflags |= MFL_WALK;
	//
	VectorCopy(bs->viewangles, initmove.viewangles);
	//
	trap_BotInitMoveState(bs->ms, &initmove);
}

/*
==================
BotCheckItemPickup
==================
*/
void BotCheckItemPickup(bot_state_t *bs, int *oldinventory) {
	int offence, leader;

	if (gametype <= GT_TDM)
		return;

	offence = -1;
	// go into offence if picked up the kamikaze or deflector
	if (!oldinventory[INVENTORY_KAMIKAZE] && bs->inventory[INVENTORY_KAMIKAZE] >= 1) {
		offence = qtrue;
	}
	if (!oldinventory[INVENTORY_DEFLECTOR] && bs->inventory[INVENTORY_DEFLECTOR] >= 1) {
		offence = qtrue;
	}

	if (offence >= 0) {
		leader = ClientFromName(bs->directives.teamleader);
		if (offence) {
			if (!(bs->directives.preference & TEAMTP_ATTACKER)) {
				// if we have a bot team leader
				if (BotTeamLeader(bs)) {
					// tell the leader we want to be on offence
					BotVoiceChat(bs, leader, VOICECHAT_WANTONOFFENSE);
					//BotAI_BotInitialChat(bs, "wantoffence", NULL);
					//trap_BotEnterChat(bs->cs, leader, CHAT_TELL);
				}
				else if (g_skill.integer <= 3) {
					if ( bs->ltgtype != LTG_GETFLAG &&
						 bs->ltgtype != LTG_ATTACKENEMYBASE &&
						 bs->ltgtype != LTG_HARVEST ) {
						//
						if ((gametype != GT_CTF || (bs->redflagstatus == 0 && bs->blueflagstatus == 0)) &&
							(gametype != GT_1FCTF || bs->neutralflagstatus == 0) ) {
							// tell the leader we want to be on offence
							BotVoiceChat(bs, leader, VOICECHAT_WANTONOFFENSE);
							//BotAI_BotInitialChat(bs, "wantoffence", NULL);
							//trap_BotEnterChat(bs->cs, leader, CHAT_TELL);
						}
					}
				}
				bs->directives.preference |= TEAMTP_ATTACKER;
			}
			bs->directives.preference &= ~TEAMTP_DEFENDER;
		}
		else {
			if (!(bs->directives.preference & TEAMTP_DEFENDER)) {
				// if we have a bot team leader
				if (BotTeamLeader(bs)) {
					// tell the leader we want to be on defense
					BotVoiceChat(bs, -1, VOICECHAT_WANTONDEFENSE);
					//BotAI_BotInitialChat(bs, "wantdefence", NULL);
					//trap_BotEnterChat(bs->cs, leader, CHAT_TELL);
				}
				else if (g_skill.integer <= 3) {
					if ( bs->ltgtype != LTG_DEFENDKEYAREA ) {
						//
						if ((gametype != GT_CTF || (bs->redflagstatus == 0 && bs->blueflagstatus == 0)) &&
							(gametype != GT_1FCTF || bs->neutralflagstatus == 0) ) {
							// tell the leader we want to be on defense
							BotVoiceChat(bs, -1, VOICECHAT_WANTONDEFENSE);
							//BotAI_BotInitialChat(bs, "wantdefence", NULL);
							//trap_BotEnterChat(bs->cs, leader, CHAT_TELL);
						}
					}
				}
				bs->directives.preference |= TEAMTP_DEFENDER;
			}
			bs->directives.preference &= ~TEAMTP_ATTACKER;
		}
	}
}

/*
==================
BotUpdateInventory
==================
*/
void BotUpdateInventory(bot_state_t *bs) {
	int oldinventory[MAX_ITEMS];

	memcpy(oldinventory, bs->inventory, sizeof(oldinventory));
	//armor
	bs->inventory[INVENTORY_ARMOR] = bs->cur_ps.stats[STAT_ARMOR];
	//weapons
	bs->inventory[INVENTORY_GAUNTLET] = (bs->cur_ps.stats[STAT_WEAPONS] & (1 << WP_GAUNTLET)) != 0;
	bs->inventory[INVENTORY_SHOTGUN] = (bs->cur_ps.stats[STAT_WEAPONS] & (1 << WP_SHOTGUN)) != 0;
	bs->inventory[INVENTORY_MACHINEGUN] = (bs->cur_ps.stats[STAT_WEAPONS] & (1 << WP_MACHINEGUN)) != 0;
	bs->inventory[INVENTORY_GRENADE_LAUNCHER] = (bs->cur_ps.stats[STAT_WEAPONS] & (1 << WP_GRENADE_LAUNCHER)) != 0;
	bs->inventory[INVENTORY_ROCKET_LAUNCHER] = (bs->cur_ps.stats[STAT_WEAPONS] & (1 << WP_ROCKET_LAUNCHER)) != 0;
	bs->inventory[INVENTORY_LIGHTNING_GUN] = (bs->cur_ps.stats[STAT_WEAPONS] & (1 << WP_LIGHTNING_GUN)) != 0;
	bs->inventory[INVENTORY_RAILGUN] = (bs->cur_ps.stats[STAT_WEAPONS] & (1 << WP_RAILGUN)) != 0;
	bs->inventory[INVENTORY_PLASMA_RIFLE] = (bs->cur_ps.stats[STAT_WEAPONS] & (1 << WP_PLASMA_RIFLE)) != 0;
	//ammo
	bs->inventory[INVENTORY_SHELLS] = bs->cur_ps.ammo[WP_SHOTGUN];
	bs->inventory[INVENTORY_BULLETS] = bs->cur_ps.ammo[WP_MACHINEGUN];
	bs->inventory[INVENTORY_GRENADES] = bs->cur_ps.ammo[WP_GRENADE_LAUNCHER];
	bs->inventory[INVENTORY_CELLS] = bs->cur_ps.ammo[WP_PLASMA_RIFLE];
	bs->inventory[INVENTORY_LIGHTNING] = bs->cur_ps.ammo[WP_LIGHTNING_GUN];
	bs->inventory[INVENTORY_ROCKETS] = bs->cur_ps.ammo[WP_ROCKET_LAUNCHER];
	bs->inventory[INVENTORY_SLUGS] = bs->cur_ps.ammo[WP_RAILGUN];
	//powerups
	bs->inventory[INVENTORY_HEALTH] = bs->cur_ps.stats[STAT_HEALTH];
	bs->inventory[INVENTORY_TELEPORTER] = bs->cur_ps.stats[STAT_HOLDABLE_ITEM] == MODELINDEX_TELEPORTER;
	bs->inventory[INVENTORY_MEDKIT] = bs->cur_ps.stats[STAT_HOLDABLE_ITEM] == MODELINDEX_MEDKIT;
	bs->inventory[INVENTORY_KAMIKAZE] = bs->cur_ps.stats[STAT_HOLDABLE_ITEM] == MODELINDEX_KAMIKAZE;
	bs->inventory[INVENTORY_PORTAL] = bs->cur_ps.stats[STAT_HOLDABLE_ITEM] == MODELINDEX_PORTAL;
	bs->inventory[INVENTORY_DEFLECTOR] = bs->cur_ps.stats[STAT_HOLDABLE_ITEM] == MODELINDEX_DEFLECTOR;
	bs->inventory[INVENTORY_QUAD] = bs->cur_ps.powerups[PW_QUAD] != 0;
	bs->inventory[INVENTORY_BERSERK] = bs->cur_ps.powerups[PW_BERSERK] != 0;
	bs->inventory[INVENTORY_ENVIRONMENTSUIT] = bs->cur_ps.powerups[PW_BATTLESUIT] != 0;
	bs->inventory[INVENTORY_HASTE] = bs->cur_ps.powerups[PW_HASTE] != 0;
	bs->inventory[INVENTORY_INVISIBILITY] = bs->cur_ps.powerups[PW_INVIS] != 0;
	bs->inventory[INVENTORY_REGEN] = bs->cur_ps.powerups[PW_REGEN] != 0;
	bs->inventory[INVENTORY_FLIGHT] = bs->cur_ps.powerups[PW_FLIGHT] != 0;
	bs->inventory[INVENTORY_REDFLAG] = bs->cur_ps.powerups[PW_REDFLAG] != 0;
	bs->inventory[INVENTORY_BLUEFLAG] = bs->cur_ps.powerups[PW_BLUEFLAG] != 0;
	bs->inventory[INVENTORY_NEUTRALFLAG] = bs->cur_ps.powerups[PW_NEUTRALFLAG] != 0;
#if FEAT_HARVESTER
	if (BotTeam(bs) == TEAM_RED) {
		bs->inventory[INVENTORY_REDCUBE] = bs->cur_ps.generic1;
		bs->inventory[INVENTORY_BLUECUBE] = 0;
	}
	else {
		bs->inventory[INVENTORY_REDCUBE] = 0;
		bs->inventory[INVENTORY_BLUECUBE] = bs->cur_ps.generic1;
	}
#endif
	BotCheckItemPickup(bs, oldinventory);
}

/*
==================
BotUpdateBattleInventory
==================
*/
void BotUpdateBattleInventory(bot_state_t *bs, int enemy) {
	vec3_t dir;
	aas_entityinfo_t entinfo;

	BotEntityInfo(enemy, &entinfo);
	VectorSubtract(entinfo.origin, bs->origin, dir);
	bs->inventory[ENEMY_HEIGHT] = (int) dir[2];
	dir[2] = 0;
	bs->inventory[ENEMY_HORIZONTAL_DIST] = (int) VectorLength(dir);
	//FIXME: add num visible enemies and num visible team mates to the inventory
}

/*
==================
BotUseKamikaze
==================
*/
#define KAMIKAZE_DIST		1024

void BotUseKamikaze(bot_state_t *bs) {
	int c, teammates, enemies;
	aas_entityinfo_t entinfo;
	vec3_t dir, target;
	bot_goal_t *goal;
	bsp_trace_t trace;

	//if the bot has no kamikaze
	if (bs->inventory[INVENTORY_KAMIKAZE] <= 0)
		return;
	if (bs->kamikaze_time > FloatTime())
		return;
	bs->kamikaze_time = FloatTime() + 0.2;
	if (gametype == GT_CTF) {
		//never use kamikaze if the team flag carrier is visible
		if (BotCTFCarryingFlag(bs))
			return;
		c = BotTeamFlagCarrierVisible(bs);
		if (c >= 0) {
			BotEntityInfo(c, &entinfo);
			VectorSubtract(entinfo.origin, bs->origin, dir);
			if (VectorLengthSquared(dir) < Square(KAMIKAZE_DIST))
				return;
		}
		c = BotEnemyFlagCarrierVisible(bs);
		if (c >= 0) {
			BotEntityInfo(c, &entinfo);
			VectorSubtract(entinfo.origin, bs->origin, dir);
			if (VectorLengthSquared(dir) < Square(KAMIKAZE_DIST)) {
				trap_EA_Use(bs->client);
				return;
			}
		}
	}
	else if (gametype == GT_1FCTF) {
		//never use kamikaze if the team flag carrier is visible
		if (Bot1FCTFCarryingFlag(bs))
			return;
		c = BotTeamFlagCarrierVisible(bs);
		if (c >= 0) {
			BotEntityInfo(c, &entinfo);
			VectorSubtract(entinfo.origin, bs->origin, dir);
			if (VectorLengthSquared(dir) < Square(KAMIKAZE_DIST))
				return;
		}
		c = BotEnemyFlagCarrierVisible(bs);
		if (c >= 0) {
			BotEntityInfo(c, &entinfo);
			VectorSubtract(entinfo.origin, bs->origin, dir);
			if (VectorLengthSquared(dir) < Square(KAMIKAZE_DIST)) {
				trap_EA_Use(bs->client);
				return;
			}
		}
	}
#if FEAT_OVERLOAD
	else if (gametype == GT_OBELISK) {
		switch(BotTeam(bs)) {
			case TEAM_RED: goal = &blueobelisk; break;
			default: goal = &redobelisk; break;
		}
		//if the obelisk is visible
		VectorCopy(goal->origin, target);
		target[2] += 1;
		VectorSubtract(bs->origin, target, dir);
		if (VectorLengthSquared(dir) < Square(KAMIKAZE_DIST * 0.9)) {
			BotAI_Trace(&trace, bs->eye, NULL, NULL, target, bs->client, CONTENTS_SOLID);
			if (trace.fraction >= 1 || trace.ent == goal->entitynum) {
				trap_EA_Use(bs->client);
				return;
			}
		}
	}
#endif
#if FEAT_HARVESTER
	else if (gametype == GT_HARVESTER) {
		//
		if (BotHarvesterCarryingCubes(bs))
			return;
		//never use kamikaze if a team mate carrying cubes is visible
		c = BotTeamCubeCarrierVisible(bs);
		if (c >= 0) {
			BotEntityInfo(c, &entinfo);
			VectorSubtract(entinfo.origin, bs->origin, dir);
			if (VectorLengthSquared(dir) < Square(KAMIKAZE_DIST))
				return;
		}
		c = BotEnemyCubeCarrierVisible(bs);
		if (c >= 0) {
			BotEntityInfo(c, &entinfo);
			VectorSubtract(entinfo.origin, bs->origin, dir);
			if (VectorLengthSquared(dir) < Square(KAMIKAZE_DIST)) {
				trap_EA_Use(bs->client);
				return;
			}
		}
	}
#endif
	//
	BotVisibleTeamMatesAndEnemies(bs, &teammates, &enemies, KAMIKAZE_DIST);
	//
	if (enemies > 2 && enemies > teammates+1) {
		trap_EA_Use(bs->client);
		return;
	}
}

/*
==================
BotUseDeflector
==================
*/
void BotUseDeflector(bot_state_t *bs) {
	int c;
	vec3_t dir, target;
	bot_goal_t *goal;
	bsp_trace_t trace;

	//if the bot has no deflector
	if (bs->inventory[INVENTORY_DEFLECTOR] <= 0)
		return;
	if (bs->deflector_time > FloatTime())
		return;
	bs->deflector_time = FloatTime() + 0.2;
	if (gametype == GT_CTF) {
		//never use kamikaze if the team flag carrier is visible
		if (BotCTFCarryingFlag(bs))
			return;
		c = BotEnemyFlagCarrierVisible(bs);
		if (c >= 0)
			return;
		//if near enemy flag and the flag is visible
		switch(BotTeam(bs)) {
			case TEAM_RED: goal = &ctf_blueflag; break;
			default: goal = &ctf_redflag; break;
		}
		//if the obelisk is visible
		VectorCopy(goal->origin, target);
		target[2] += 1;
		VectorSubtract(bs->origin, target, dir);
		if (VectorLengthSquared(dir) < Square(200)) {
			BotAI_Trace(&trace, bs->eye, NULL, NULL, target, bs->client, CONTENTS_SOLID);
			if (trace.fraction >= 1 || trace.ent == goal->entitynum) {
				trap_EA_Use(bs->client);
				return;
			}
		}
	}
	else if (gametype == GT_1FCTF) {
		//never use kamikaze if the team flag carrier is visible
		if (Bot1FCTFCarryingFlag(bs))
			return;
		c = BotEnemyFlagCarrierVisible(bs);
		if (c >= 0)
			return;
		//if near enemy flag and the flag is visible
		switch(BotTeam(bs)) {
			case TEAM_RED: goal = &ctf_blueflag; break;
			default: goal = &ctf_redflag; break;
		}
		//if the obelisk is visible
		VectorCopy(goal->origin, target);
		target[2] += 1;
		VectorSubtract(bs->origin, target, dir);
		if (VectorLengthSquared(dir) < Square(200)) {
			BotAI_Trace(&trace, bs->eye, NULL, NULL, target, bs->client, CONTENTS_SOLID);
			if (trace.fraction >= 1 || trace.ent == goal->entitynum) {
				trap_EA_Use(bs->client);
				return;
			}
		}
	}
	else if (gametype == GT_OBELISK) {
		switch(BotTeam(bs)) {
			case TEAM_RED: goal = &blueobelisk; break;
			default: goal = &redobelisk; break;
		}
		//if the obelisk is visible
		VectorCopy(goal->origin, target);
		target[2] += 1;
		VectorSubtract(bs->origin, target, dir);
		if (VectorLengthSquared(dir) < Square(300)) {
			BotAI_Trace(&trace, bs->eye, NULL, NULL, target, bs->client, CONTENTS_SOLID);
			if (trace.fraction >= 1 || trace.ent == goal->entitynum) {
				trap_EA_Use(bs->client);
				return;
			}
		}
	}
#if FEAT_HARVESTER
	else if (gametype == GT_HARVESTER) {
		//
		if (BotHarvesterCarryingCubes(bs))
			return;
		c = BotEnemyCubeCarrierVisible(bs);
		if (c >= 0)
			return;
		//if near enemy base and enemy base is visible
		switch(BotTeam(bs)) {
			case TEAM_RED: goal = &blueobelisk; break;
			default: goal = &redobelisk; break;
		}
		//if the obelisk is visible
		VectorCopy(goal->origin, target);
		target[2] += 1;
		VectorSubtract(bs->origin, target, dir);
		if (VectorLengthSquared(dir) < Square(200)) {
			BotAI_Trace(&trace, bs->eye, NULL, NULL, target, bs->client, CONTENTS_SOLID);
			if (trace.fraction >= 1 || trace.ent == goal->entitynum) {
				trap_EA_Use(bs->client);
				return;
			}
		}
	}
#endif
}

/*
==================
BotBattleUseItems
==================
*/
void BotBattleUseItems(bot_state_t *bs) {
	if (bs->inventory[INVENTORY_HEALTH] < 40) {
		if (bs->inventory[INVENTORY_TELEPORTER] > 0) {
			if (!BotCTFCarryingFlag(bs) && !Bot1FCTFCarryingFlag(bs)
#if FEAT_HARVESTER
				&& !BotHarvesterCarryingCubes(bs)
#endif
				) {
				trap_EA_Use(bs->client);
			}
		}
	}
	if (bs->inventory[INVENTORY_HEALTH] < 60) {
		if (bs->inventory[INVENTORY_MEDKIT] > 0) {
			trap_EA_Use(bs->client);
		}
	}
	BotUseKamikaze(bs);
	BotUseDeflector(bs);
}

/*
==================
BotSetTeleportTime
==================
*/
void BotSetTeleportTime(bot_state_t *bs) {
	if ((bs->cur_ps.eFlags ^ bs->last_eFlags) & EF_TELEPORT_BIT) {
		bs->teleport_time = FloatTime();
	}
	bs->last_eFlags = bs->cur_ps.eFlags;
}

/*
==================
BotIsDead
==================
*/
qboolean BotIsDead(bot_state_t *bs) {
	return (bs->cur_ps.pm_type == PM_DEAD);
}

/*
==================
BotIsObserver
==================
*/
qboolean BotIsObserver(bot_state_t *bs) {
	char buf[MAX_INFO_STRING];
	if (bs->cur_ps.pm_type == PM_SPECTATOR) return qtrue;
	trap_GetConfigstring(CS_PLAYERS+bs->client, buf, sizeof(buf));
	if (atoi(Info_ValueForKey(buf, "t")) == TEAM_SPECTATOR) return qtrue;
	return qfalse;
}

/*
==================
BotIntermission
==================
*/
qboolean BotIntermission(bot_state_t *bs) {
	//NOTE: we shouldn't be looking at the game code...
	if (level.intermissiontime) return qtrue;
	if (bs->cur_ps.pm_type == PM_FREEZE || bs->cur_ps.pm_type == PM_INTERMISSION) return qtrue;
#if FEAT_GAME_MEETING
	if (bs->cur_ps.pm_type == PM_MEETING) return qtrue;
#endif
	return qfalse;
}

/*
==================
BotInLavaOrSlime
==================
*/
qboolean BotInLavaOrSlime(bot_state_t *bs) {
	vec3_t feet;

	VectorCopy(bs->origin, feet);
	feet[2] -= 23;
	return (trap_PointContents(feet, bs->entitynum) & (CONTENTS_LAVA|CONTENTS_SLIME));
}

/*
==================
BotCreateWayPoint
==================
*/
bot_waypoint_t *BotCreateWayPoint(char *name, vec3_t origin, int areanum) {
	bot_waypoint_t *wp;
	vec3_t waypointmins = {-8, -8, -8}, waypointmaxs = {8, 8, 8};

	wp = botai_freewaypoints;
	if ( !wp ) {
		BotAI_Print( PRT_WARNING, "BotCreateWayPoint: Out of waypoints\n" );
		return NULL;
	}
	botai_freewaypoints = botai_freewaypoints->next;

	Q_strncpyz( wp->name, name, sizeof(wp->name) );
	VectorCopy(origin, wp->goal.origin);
	VectorCopy(waypointmins, wp->goal.mins);
	VectorCopy(waypointmaxs, wp->goal.maxs);
	wp->goal.areanum = areanum;
	wp->next = NULL;
	wp->prev = NULL;
	return wp;
}

/*
==================
BotFindWayPoint
==================
*/
bot_waypoint_t *BotFindWayPoint(bot_waypoint_t *waypoints, char *name) {
	bot_waypoint_t *wp;

	for (wp = waypoints; wp; wp = wp->next) {
		if (!Q_stricmp(wp->name, name)) return wp;
	}
	return NULL;
}

/*
==================
BotFreeWaypoints
==================
*/
void BotFreeWaypoints(bot_waypoint_t *wp) {
	bot_waypoint_t *nextwp;

	for (; wp; wp = nextwp) {
		nextwp = wp->next;
		wp->next = botai_freewaypoints;
		botai_freewaypoints = wp;
	}
}

/*
==================
BotInitWaypoints
==================
*/
void BotInitWaypoints(void) {
	botai_freewaypoints = NULL;
	for (int i = 0; i < MAX_WAYPOINTS; i++) {
		botai_waypoints[i].next = botai_freewaypoints;
		botai_freewaypoints = &botai_waypoints[i];
	}
}

/*
==================
TeamPlayIsOn
==================
*/
int TeamPlayIsOn(void) {
	return g_gametypeIsTeamGame;
}

/*
==================
BotAggression
==================
*/
float BotAggression(bot_state_t *bs) {
	if ( bs->wiredIntelActive ) {
		return WiredIntel_Aggression( bs );
	}

	//if the bot has quad
	if (bs->inventory[INVENTORY_QUAD]) {
		//if the bot is not holding the gauntlet or the enemy is really nearby
		if (bs->weaponnum != WP_GAUNTLET ||
			bs->inventory[ENEMY_HORIZONTAL_DIST] < 80) {
			return 70;
		}
	}
	//if the enemy is located way higher than the bot
	if (bs->inventory[ENEMY_HEIGHT] > 200) return 0;
	//if the bot is very low on health
	if (bs->inventory[INVENTORY_HEALTH] < 60) return 0;
	//if the bot is low on health
	if (bs->inventory[INVENTORY_HEALTH] < 80) {
		//if the bot has insufficient armor
		if (bs->inventory[INVENTORY_ARMOR] < 40) return 0;
	}
	//if the bot can use the railgun
	if (bs->inventory[INVENTORY_RAILGUN] > 0 &&
			bs->inventory[INVENTORY_SLUGS] > 5) return 95;
	//if the bot can use the lightning gun
	if (bs->inventory[INVENTORY_LIGHTNING_GUN] > 0 &&
			bs->inventory[INVENTORY_LIGHTNING] > 50) return 90;
	//if the bot can use the rocketlauncher
	if (bs->inventory[INVENTORY_ROCKET_LAUNCHER] > 0 &&
			bs->inventory[INVENTORY_ROCKETS] > 5) return 90;
	//if the bot can use the plasmagun
	if (bs->inventory[INVENTORY_PLASMA_RIFLE] > 0 &&
			bs->inventory[INVENTORY_CELLS] > 40) return 85;
	//if the bot can use the grenade launcher
	if (bs->inventory[INVENTORY_GRENADE_LAUNCHER] > 0 &&
			bs->inventory[INVENTORY_GRENADES] > 10) return 80;
	//if the bot can use the shotgun
	if (bs->inventory[INVENTORY_SHOTGUN] > 0 &&
			bs->inventory[INVENTORY_SHELLS] > 10) return 50;
	//otherwise the bot is not feeling too good
	return 0;
}

/*
==================
BotFeelingBad
==================
*/
float BotFeelingBad(bot_state_t *bs) {
	if (bs->weaponnum == WP_GAUNTLET) {
		return 100;
	}
	if (bs->inventory[INVENTORY_HEALTH] < 40) {
		return 100;
	}
	if (bs->weaponnum == WP_MACHINEGUN) {
		return 90;
	}
	if (bs->inventory[INVENTORY_HEALTH] < 60) {
		return 80;
	}
	return 0;
}

/*
==================
BotWantsToRetreat
==================
*/
int BotWantsToRetreat(bot_state_t *bs) {
	aas_entityinfo_t entinfo;

	/* WiredIntel tactic: RETREAT forces the bot to always fall back */
	if ( bs->directives.tactic == TACTIC_RETREAT && bs->directives.tactic_active ) {
		return qtrue;
	}

	if ( bs->wiredIntelActive ) {
		return WiredIntel_WantsToRetreat( bs );
	}

	if (gametype == GT_CTF) {
		//always retreat when carrying a CTF flag
		if (BotCTFCarryingFlag(bs))
			return qtrue;
	}
	else if (gametype == GT_1FCTF) {
		//if carrying the flag then always retreat
		if (Bot1FCTFCarryingFlag(bs))
			return qtrue;
	}
#if FEAT_OVERLOAD
	else if (gametype == GT_OBELISK) {
		//the bots should be dedicated to attacking the enemy obelisk
		if (bs->ltgtype == LTG_ATTACKENEMYBASE) {
			if (bs->enemy != redobelisk.entitynum &&
						bs->enemy != blueobelisk.entitynum) {
				return qtrue;
			}
		}
		if (BotFeelingBad(bs) > 50) {
			return qtrue;
		}
		return qfalse;
	}
#endif
#if FEAT_HARVESTER
	else if (gametype == GT_HARVESTER) {
		//if carrying cubes then always retreat
		if (BotHarvesterCarryingCubes(bs)) return qtrue;
	}
#endif
	//
	if (bs->enemy >= 0) {
		BotEntityInfo(bs->enemy, &entinfo);
		// if the enemy is carrying a flag
		if (EntityCarriesFlag(&entinfo)) return qfalse;
#if FEAT_HARVESTER
		// if the enemy is carrying cubes
		if (EntityCarriesCubes(&entinfo)) return qfalse;
#endif
	}
	//if the bot is getting the flag
	if (bs->ltgtype == LTG_GETFLAG)
		return qtrue;
	//
	if (BotAggression(bs) < 50)
		return qtrue;
	return qfalse;
}

/*
==================
BotWantsToChase
==================
*/
int BotWantsToChase(bot_state_t *bs) {
	aas_entityinfo_t entinfo;

	if ( bs->wiredIntelActive ) {
		return WiredIntel_WantsToChase( bs );
	}

	if (gametype == GT_CTF) {
		//never chase when carrying a CTF flag
		if (BotCTFCarryingFlag(bs))
			return qfalse;
		//always chase if the enemy is carrying a flag
		BotEntityInfo(bs->enemy, &entinfo);
		if (EntityCarriesFlag(&entinfo))
			return qtrue;
	}
	else if (gametype == GT_1FCTF) {
		//never chase if carrying the flag
		if (Bot1FCTFCarryingFlag(bs))
			return qfalse;
		//always chase if the enemy is carrying a flag
		BotEntityInfo(bs->enemy, &entinfo);
		if (EntityCarriesFlag(&entinfo))
			return qtrue;
	}
#if FEAT_OVERLOAD
	else if (gametype == GT_OBELISK) {
		//the bots should be dedicated to attacking the enemy obelisk
		if (bs->ltgtype == LTG_ATTACKENEMYBASE) {
			if (bs->enemy != redobelisk.entitynum &&
						bs->enemy != blueobelisk.entitynum) {
				return qfalse;
			}
		}
	}
#endif
#if FEAT_HARVESTER
	else if (gametype == GT_HARVESTER) {
		//never chase if carrying cubes
		if (BotHarvesterCarryingCubes(bs)) return qfalse;

		BotEntityInfo(bs->enemy, &entinfo);
		// always chase if the enemy is carrying cubes
		if (EntityCarriesCubes(&entinfo)) return qtrue;
	}
#endif
	//if the bot is getting the flag
	if (bs->ltgtype == LTG_GETFLAG)
		return qfalse;
	//
	if (BotAggression(bs) > 50)
		return qtrue;
	return qfalse;
}

/*
==================
BotWantsToHelp
==================
*/
int BotWantsToHelp(bot_state_t *bs) {
	return qtrue;
}

/*
==================
BotCanAndWantsToRocketJump
==================
*/
int BotCanAndWantsToRocketJump(bot_state_t *bs) {
	float rocketjumper;

	{
		float rjSkill = Com_Clamp(0.0f, 1.0f, WiredIntel_ProfileFieldOr(bs, WI_PROFILE_WEAPON_JUMPING, 0.5f));
		if (rjSkill < 0.2f) return qfalse;
		if (wired_rng_float01( G_RNG_BOT( bs ) ) > (rjSkill - 0.2f) / 0.8f) return qfalse;
	}
	//if no rocket launcher
	if (bs->inventory[INVENTORY_ROCKET_LAUNCHER] <= 0) return qfalse;
	//if low on rockets
	if (bs->inventory[INVENTORY_ROCKETS] < 3) return qfalse;
	//never rocket jump with the Quad
	if (bs->inventory[INVENTORY_QUAD]) return qfalse;
	//if low on health
	if (bs->inventory[INVENTORY_HEALTH] < 60) return qfalse;
	//if not full health
	if (bs->inventory[INVENTORY_HEALTH] < 90) {
		//if the bot has insufficient armor
		if (bs->inventory[INVENTORY_ARMOR] < 40) return qfalse;
	}
	if ( bs->wiredIntelActive ) {
		rocketjumper = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_WEAPON_JUMPING, 0.0f ) > 0.5f ? 1.0f : 0.0f;
	} else {
		rocketjumper = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_WEAPONJUMPING, 0, 1);
	}
	if (rocketjumper < 0.5) return qfalse;
	return qtrue;
}

/*
==================
BotHasPersistantPowerupAndWeapon
==================
*/
int BotHasPersistantPowerupAndWeapon(bot_state_t *bs) {
	//if the bot is very low on health
	if (bs->inventory[INVENTORY_HEALTH] < 60) return qfalse;
	//if the bot is low on health
	if (bs->inventory[INVENTORY_HEALTH] < 80) {
		//if the bot has insufficient armor
		if (bs->inventory[INVENTORY_ARMOR] < 40) return qfalse;
	}
	//if the bot can use the railgun
	if (bs->inventory[INVENTORY_RAILGUN] > 0 &&
			bs->inventory[INVENTORY_SLUGS] > 5) return qtrue;
	//if the bot can use the lightning gun
	if (bs->inventory[INVENTORY_LIGHTNING_GUN] > 0 &&
			bs->inventory[INVENTORY_LIGHTNING] > 50) return qtrue;
	//if the bot can use the rocketlauncher
	if (bs->inventory[INVENTORY_ROCKET_LAUNCHER] > 0 &&
			bs->inventory[INVENTORY_ROCKETS] > 5) return qtrue;
	//if the bot can use the plasmagun
	if (bs->inventory[INVENTORY_PLASMA_RIFLE] > 0 &&
			bs->inventory[INVENTORY_CELLS] > 20) return qtrue;
	return qfalse;
}

/*
==================
BotGoCamp
==================
*/
void BotGoCamp(bot_state_t *bs, bot_goal_t *goal) {
	float camper;

	bs->decisionmaker = bs->client;
	//set message time to zero so bot will NOT show any message
	bs->teammessage_time = 0;
	//set the ltg type
	bs->ltgtype = LTG_CAMP;
	//set the team goal
	memcpy(&bs->teamgoal, goal, sizeof(bot_goal_t));
	//get the team goal time
	if ( bs->wiredIntelActive ) {
		camper = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_CAMP_TENDENCY, 0.5f );
	} else {
		camper = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_CAMPER, 0, 1);
	}
	if (camper > 0.99) bs->teamgoal_time = FloatTime() + 99999;
	else bs->teamgoal_time = FloatTime() + 120 + 180 * camper + wired_rng_float01( G_RNG_BOT( bs ) ) * 15;
	//set the last time the bot started camping
	bs->camp_time = FloatTime();
	//the teammate that requested the camping
	bs->teammate = 0;
	//do NOT type arrive message
	bs->arrive_time = 1;
}

/*
==================
BotWantsToCamp
==================
*/
int BotWantsToCamp(bot_state_t *bs) {
	float camper;
	int cs, traveltime, besttraveltime;
	bot_goal_t goal, bestgoal;

	if ( bs->wiredIntelActive ) {
		camper = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_CAMP_TENDENCY, 0.5f );
	} else {
		camper = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_CAMPER, 0, 1);
	}
	if (camper < 0.1) return qfalse;
	//if the bot has a team goal
	if (bs->ltgtype == LTG_TEAMHELP ||
			bs->ltgtype == LTG_TEAMACCOMPANY ||
			bs->ltgtype == LTG_DEFENDKEYAREA ||
			bs->ltgtype == LTG_GETFLAG ||
			bs->ltgtype == LTG_RUSHBASE ||
			bs->ltgtype == LTG_CAMP ||
			bs->ltgtype == LTG_CAMPORDER ||
			bs->ltgtype == LTG_PATROL) {
		return qfalse;
	}
	//if camped recently
	if (bs->camp_time > FloatTime() - 60 + 300 * (1-camper)) return qfalse;
	//
	if (wired_rng_float01( G_RNG_BOT( bs ) ) > camper) {
		bs->camp_time = FloatTime();
		return qfalse;
	}
	//if the bot isn't healthy enough
	if (BotAggression(bs) < 50) return qfalse;
	//the bot should have at least have the rocket launcher or the railgun with some ammo
	if ((bs->inventory[INVENTORY_ROCKET_LAUNCHER] <= 0 || bs->inventory[INVENTORY_ROCKETS] < 10) &&
		(bs->inventory[INVENTORY_RAILGUN] <= 0 || bs->inventory[INVENTORY_SLUGS] < 10)) {
		return qfalse;
	}
	//find the closest camp spot
	besttraveltime = 99999;
	for (cs = trap_BotGetNextCampSpotGoal(0, &goal); cs; cs = trap_BotGetNextCampSpotGoal(cs, &goal)) {
		traveltime = BotAASTravelTimeProxy(bs->origin, goal.origin);
		if (traveltime && traveltime < besttraveltime) {
			besttraveltime = traveltime;
			memcpy(&bestgoal, &goal, sizeof(bot_goal_t));
		}
	}
	if (besttraveltime > 150) return qfalse;
	//ok found a camp spot, go camp there
	BotGoCamp(bs, &bestgoal);
	bs->ordered = qfalse;
	//
	return qtrue;
}

/*
==================
BotDontAvoid
==================
*/
void BotDontAvoid(bot_state_t *bs, char *itemname) {
	bot_goal_t goal;
	int num;

	num = trap_BotGetLevelItemGoal(-1, itemname, &goal);
	while(num >= 0) {
		trap_BotRemoveFromAvoidGoals(bs->gs, goal.number);
		num = trap_BotGetLevelItemGoal(num, itemname, &goal);
	}
}

/*
==================
BotGoForPowerups
==================
*/
void BotGoForPowerups(bot_state_t *bs) {

	//don't avoid any of the powerups anymore
	BotDontAvoid(bs, "Quad Damage");
	BotDontAvoid(bs, "Regeneration");
	BotDontAvoid(bs, "Battle Suit");
	BotDontAvoid(bs, "Haste");
	BotDontAvoid(bs, "Invisibility");
	//BotDontAvoid(bs, "Flight");
	//reset the long term goal time so the bot will go for the powerup
	//NOTE: the long term goal type doesn't change
	bs->ltg_time = 0;
}

/*
==================
BotRoamGoal
==================
*/
void BotRoamGoal(bot_state_t *bs, vec3_t goal) {
	int pc, i;
	float len, rnd;
	vec3_t dir, bestorg, belowbestorg;
	bsp_trace_t trace;

	for (i = 0; i < 10; i++) {
		//start at the bot origin
		VectorCopy(bs->origin, bestorg);
		rnd = wired_rng_float01( G_RNG_BOT( bs ) );
		if (rnd > 0.25) {
			//add a random value to the x-coordinate
			if (wired_rng_float01( G_RNG_BOT( bs ) ) < 0.5) bestorg[0] -= 800 * wired_rng_float01( G_RNG_BOT( bs ) ) + 100;
			else bestorg[0] += 800 * wired_rng_float01( G_RNG_BOT( bs ) ) + 100;
		}
		if (rnd < 0.75) {
			//add a random value to the y-coordinate
			if (wired_rng_float01( G_RNG_BOT( bs ) ) < 0.5) bestorg[1] -= 800 * wired_rng_float01( G_RNG_BOT( bs ) ) + 100;
			else bestorg[1] += 800 * wired_rng_float01( G_RNG_BOT( bs ) ) + 100;
		}
		//add a random value to the z-coordinate (NOTE: 48 = maxjump?)
		bestorg[2] += 2 * 48 * wired_rng_crandom( G_RNG_BOT( bs ) );
		//trace a line from the origin to the roam target
		BotAI_Trace(&trace, bs->origin, NULL, NULL, bestorg, bs->entitynum, MASK_SOLID);
		//direction and length towards the roam target
		VectorSubtract(trace.endpos, bs->origin, dir);
		len = VectorNormalize(dir);
		//if the roam target is far away enough
		if (len > 200) {
			//the roam target is in the given direction before walls
			VectorScale(dir, len * trace.fraction - 40, dir);
			VectorAdd(bs->origin, dir, bestorg);
			//get the coordinates of the floor below the roam target
			belowbestorg[0] = bestorg[0];
			belowbestorg[1] = bestorg[1];
			belowbestorg[2] = bestorg[2] - 800;
			BotAI_Trace(&trace, bestorg, NULL, NULL, belowbestorg, bs->entitynum, MASK_SOLID);
			//
			if (!trace.startsolid) {
				trace.endpos[2]++;
				pc = trap_PointContents(trace.endpos, bs->entitynum);
				if (!(pc & (CONTENTS_LAVA | CONTENTS_SLIME))) {
					VectorCopy(bestorg, goal);
					return;
				}
			}
		}
	}
	VectorCopy(bestorg, goal);
}

/*
==================
BotAttackMove
==================
*/
bot_moveresult_t BotAttackMove(bot_state_t *bs, int tfl) {
	int movetype, i, attackentity;
	float attack_skill, jumper, croucher, dist, strafechange_time;
	float attack_dist, attack_range;
	vec3_t forward, backward, sideward, hordir, up = {0, 0, 1};
	aas_entityinfo_t entinfo;
	bot_moveresult_t moveresult;
	bot_goal_t goal;

	attackentity = bs->enemy;
	//
	if (bs->attackchase_time > FloatTime()) {
		//create the chase goal
		goal.entitynum = attackentity;
		goal.areanum = bs->lastenemyareanum;
		VectorCopy(bs->lastenemyorigin, goal.origin);
		VectorSet(goal.mins, -8, -8, -8);
		VectorSet(goal.maxs, 8, 8, 8);
		//initialize the movement state
		BotSetupForMovement(bs);
		//move towards the goal
		BotNav_MoveToGoal(bs, &goal, &moveresult);
		BotMovementThink(bs, &moveresult);
		return moveresult;
	}
	//
	memset(&moveresult, 0, sizeof(bot_moveresult_t));
	//
	if ( bs->wiredIntelActive ) {
		attack_skill = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_ATTACK_SKILL, 0.5f );
		jumper = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_JUMPER, 0.3f );
		croucher = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_DODGING, 0.2f );
	} else {
		attack_skill = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_ATTACK_SKILL, 0, 1);
		jumper = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_JUMPER, 0, 1);
		croucher = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_CROUCHER, 0, 1);
	}
	//if the bot is really stupid
	if (attack_skill < 0.2) return moveresult;
	//initialize the movement state
	BotSetupForMovement(bs);
	//get the enemy entity info
	BotEntityInfo(attackentity, &entinfo);
	//direction towards the enemy
	VectorSubtract(entinfo.origin, bs->origin, forward);
	//the distance towards the enemy
	dist = VectorNormalize(forward);
	VectorNegate(forward, backward);
	//walk, crouch or jump
	movetype = MOVE_WALK;
	//
	if (bs->attackcrouch_time < FloatTime() - 1) {
		if (wired_rng_float01( G_RNG_BOT( bs ) ) < jumper) {
			movetype = MOVE_JUMP;
		}
		//wait at least one second before crouching again
		else if (bs->attackcrouch_time < FloatTime() - 1 && wired_rng_float01( G_RNG_BOT( bs ) ) < croucher) {
			bs->attackcrouch_time = FloatTime() + croucher * 5;
		}
	}
	if (bs->attackcrouch_time > FloatTime()) movetype = MOVE_CROUCH;
	//if the bot should jump
	if (movetype == MOVE_JUMP) {
		//if jumped last frame
		if (bs->attackjump_time > FloatTime()) {
			movetype = MOVE_WALK;
		}
		else {
			bs->attackjump_time = FloatTime() + 1;
		}
	}
	if (bs->cur_ps.weapon == WP_GAUNTLET) {
		attack_dist = 0;
		attack_range = 0;
	}
	else {
		attack_dist = IDEAL_ATTACKDIST;
		attack_range = 40;
	}
	//if the bot is stupid
	if (attack_skill <= 0.4) {
		//just walk to or away from the enemy
		if (dist > attack_dist + attack_range) {
			if (trap_BotMoveInDirection(bs->ms, forward, 400, movetype)) return moveresult;
		}
		if (dist < attack_dist - attack_range) {
			if (trap_BotMoveInDirection(bs->ms, backward, 400, movetype)) return moveresult;
		}
		return moveresult;
	}
	//increase the strafe time
	bs->attackstrafe_time += bs->thinktime;
	//get the strafe change time
	strafechange_time = 0.4 + (1 - attack_skill) * 0.2;
	if (attack_skill > 0.7) strafechange_time += wired_rng_crandom( G_RNG_BOT( bs ) ) * 0.2;
	//if the strafe direction should be changed
	if (bs->attackstrafe_time > strafechange_time) {
		//some magic number :)
		if (wired_rng_float01( G_RNG_BOT( bs ) ) > 0.935) {
			//flip the strafe direction
			bs->flags ^= BFL_STRAFERIGHT;
			bs->attackstrafe_time = 0;
		}
	}
	//
	for (i = 0; i < 2; i++) {
		hordir[0] = forward[0];
		hordir[1] = forward[1];
		hordir[2] = 0;
		VectorNormalize(hordir);
		//get the sideward vector
		CrossProduct(hordir, up, sideward);
		//reverse the vector depending on the strafe direction
		if (bs->flags & BFL_STRAFERIGHT) VectorNegate(sideward, sideward);
		//randomly go back a little
		if (wired_rng_float01( G_RNG_BOT( bs ) ) > 0.9) {
			VectorAdd(sideward, backward, sideward);
		}
		else {
			//walk forward or backward to get at the ideal attack distance
			if (dist > attack_dist + attack_range) {
				VectorAdd(sideward, forward, sideward);
			}
			else if (dist < attack_dist - attack_range) {
				VectorAdd(sideward, backward, sideward);
			}
		}
		//perform the movement
		if (trap_BotMoveInDirection(bs->ms, sideward, 400, movetype))
			return moveresult;
		//movement failed, flip the strafe direction
		bs->flags ^= BFL_STRAFERIGHT;
		bs->attackstrafe_time = 0;
	}
	//bot couldn't do any useful movement
//	bs->attackchase_time = AAS_Time() + 6;
	return moveresult;
}

/*
==================
BotSameTeam
==================
*/
int BotSameTeam(bot_state_t *bs, int entnum) {

	if (bs->client < 0 || bs->client >= MAX_CLIENTS) {
		return qfalse;
	}

	if (entnum < 0 || entnum >= MAX_GENTITIES) {
		return qfalse;
	}

	// Allegiance first, for the whole entity range. A non-client candidate can
	// only be resolved here, since every test below reads level.clients[] and is
	// valid for client slots alone. With no squads assigned this returns qfalse
	// for entnum >= MAX_CLIENTS exactly as the old range gate did, and for client
	// slots it defers to the legacy team test that still runs below.
	if (entnum >= MAX_CLIENTS || g_entities[bs->client].squad || g_entities[entnum].squad) {
		return G_SameSquad( &g_entities[bs->client], &g_entities[entnum] );
	}

    if (gametype == GT_KINGOFTHEHILL) {
        playerState_t myPs;
        playerState_t ps;

        BotAI_GetClientState(bs->client, &myPs);
        BotAI_GetClientState(entnum, &ps);

        if (myPs.powerups[PW_KING]) {
            return qfalse;
        }
        if (ps.powerups[PW_KING]) {
            return qfalse;
        }

        return qtrue;
    }

    if (g_gametypeIsTeamGame) {
        if (level.clients[bs->client].sess.sessionTeam == level.clients[entnum].sess.sessionTeam) {
            return qtrue;
        }
	}

	return qfalse;
}

/*
==================
InFieldOfVision
==================
*/
qboolean InFieldOfVision(vec3_t viewangles, float fov, vec3_t angles)
{
	float diff, angle;

	for (int i = 0; i < 2; i++) {
		angle = AngleMod(viewangles[i]);
		angles[i] = AngleMod(angles[i]);
		diff = angles[i] - angle;
		if (angles[i] > angle) {
			if (diff > 180.0) diff -= 360.0;
		}
		else {
			if (diff < -180.0) diff += 360.0;
		}
		if (diff > 0) {
			if (diff > fov * 0.5) return qfalse;
		}
		else {
			if (diff < -fov * 0.5) return qfalse;
		}
	}
	return qtrue;
}

/*
==================
BotEntityVisible

returns visibility in the range [0, 1] taking fog and water surfaces into account
==================
*/
float BotEntityVisible(int viewer, vec3_t eye, vec3_t viewangles, float fov, int ent) {
	int i, contents_mask, passent, hitent, infog, inwater, otherinfog, pc;
	float squaredfogdist, waterfactor, vis, bestvis;
	bsp_trace_t trace;
	aas_entityinfo_t entinfo;
	vec3_t dir, entangles, start, end, middle;

	BotEntityInfo(ent, &entinfo);
	if (!entinfo.valid) {
		return 0;
	}

	//calculate middle of bounding box
	VectorAdd(entinfo.mins, entinfo.maxs, middle);
	VectorScale(middle, 0.5, middle);
	VectorAdd(entinfo.origin, middle, middle);
	//check if entity is within field of vision
	VectorSubtract(middle, eye, dir);
	vectoangles(dir, entangles);
	if (!InFieldOfVision(viewangles, fov, entangles)) return 0;
	//
	pc = trap_PointContents(eye, viewer);
	infog = (pc & CONTENTS_FOG);
	inwater = (pc & (CONTENTS_LAVA|CONTENTS_SLIME|CONTENTS_WATER));
	//
	bestvis = 0;
	for (i = 0; i < 3; i++) {
		//if the point is not in potential visible sight
		//if (!AAS_inPVS(eye, middle)) continue;
		//
		// Use MASK_OPAQUE (CONTENTS_SOLID|CONTENTS_SLIME|CONTENTS_LAVA) for LOS checks.
		// CONTENTS_PLAYERCLIP (MASK_DEADSOLID) blocks invisible movement-barrier brushes
		// that are placed by mappers to seal ledges/pits — these must NOT block visibility.
		contents_mask = MASK_OPAQUE;
		passent = viewer;
		hitent = ent;
		VectorCopy(eye, start);
		VectorCopy(middle, end);
		//if the entity is in water, lava or slime
		if (trap_PointContents(middle, viewer) & (CONTENTS_LAVA|CONTENTS_SLIME|CONTENTS_WATER)) {
			contents_mask |= CONTENTS_WATER;
		}
		//if eye is in water, lava or slime
		if (inwater) {
			if (!(contents_mask & (CONTENTS_LAVA|CONTENTS_SLIME|CONTENTS_WATER))) {
				passent = ent;
				hitent = viewer;
				VectorCopy(middle, start);
				VectorCopy(eye, end);
			}
			contents_mask ^= (CONTENTS_LAVA|CONTENTS_SLIME|CONTENTS_WATER);
		}
		//trace from start to end
		BotAI_Trace(&trace, start, NULL, NULL, end, passent, contents_mask);
		//if water was hit
		waterfactor = 1.0;
		//note: trace.contents is always 0, see BotAI_Trace
		if (trace.contents & (CONTENTS_LAVA|CONTENTS_SLIME|CONTENTS_WATER)) {
			//if the water surface is translucent
			if (1) {
				//trace through the water
				contents_mask &= ~(CONTENTS_LAVA|CONTENTS_SLIME|CONTENTS_WATER);
				BotAI_Trace(&trace, trace.endpos, NULL, NULL, end, passent, contents_mask);
				waterfactor = 0.5;
			}
		}
		//if a full trace or the hitent was hit
		if (trace.fraction >= 1 || trace.ent == hitent) {
			//check for fog, assuming there's only one fog brush where
			//either the viewer or the entity is in or both are in
			otherinfog = (trap_PointContents(middle, viewer) & CONTENTS_FOG);
			if (infog && otherinfog) {
				VectorSubtract(trace.endpos, eye, dir);
				squaredfogdist = VectorLengthSquared(dir);
			}
			else if (infog) {
				VectorCopy(trace.endpos, start);
				BotAI_Trace(&trace, start, NULL, NULL, eye, viewer, CONTENTS_FOG);
				VectorSubtract(eye, trace.endpos, dir);
				squaredfogdist = VectorLengthSquared(dir);
			}
			else if (otherinfog) {
				VectorCopy(trace.endpos, end);
				BotAI_Trace(&trace, eye, NULL, NULL, end, viewer, CONTENTS_FOG);
				VectorSubtract(end, trace.endpos, dir);
				squaredfogdist = VectorLengthSquared(dir);
			}
			else {
				//if the entity and the viewer are not in fog assume there's no fog in between
				squaredfogdist = 0;
			}
			//decrease visibility with the view distance through fog
			vis = 1 / ((squaredfogdist * 0.001) < 1 ? 1 : (squaredfogdist * 0.001));
			//if entering water visibility is reduced
			vis *= waterfactor;
			//
			if (vis > bestvis) bestvis = vis;
			//if pretty much no fog
			if (bestvis >= 0.95) return bestvis;
		}
		//check eye-level and top of bounding box as well
		// NOTE: iteration 0 ends at bbox center (origin+4).
		// Previously iteration 1 used mins[2] offset (-24) which went underground
		// (origin-20) and was always trace-blocked. Now we trace to approximate
		// eye level (origin+26) and top of head (origin+maxs[2]) instead.
		if (i == 0) middle[2] = entinfo.origin[2] + 26;         // approx eye height
		else if (i == 1) middle[2] = entinfo.origin[2] + entinfo.maxs[2]; // top of head
	}
	return bestvis;
}

/*
==================
BotFindEnemy
==================
*/
/* KILL -> NEXT KEEPS THE SIGHT CLOCK.  The enemy held when this think began has just
   been killed: the bot was already in the fight, and the next foe it picks is not a
   surprise.  The directive-locked path (WiredIntel_DefensiveCombat) drops the dead
   enemy and searches with curenemy = -1, so the "found an enemy" tail took it for a
   first sighting and stamped enemysight_time = now: BotCheckAttack's 1.0 s reaction
   gate shut again after every kill.  Measured on e1m1 (16 runs, every stamp tagged
   with its caller): 203 of 381 enemy changes on that path re-stamped now, most of
   them 50 ms after the held enemy died; the median enemy was held 0.30 s, and in the
   monster body-block stalls the bot held an enemy without firing for 14.35 of
   18.45 s.  Keeping the clock: 1.20 s, e1m1 exit mean 42.98 -> 41.36 s.  A first
   sighting (no enemy held) and losing sight of a live enemy keep the full gate. */
static qboolean BotThinkEntryEnemyKilled( bot_state_t *bs ) {
	const int held = bs->think_entry_enemy;
	if ( held < 0 || held >= level.num_entities || held == bs->entitynum ) return qfalse;
	if ( held >= MAX_CLIENTS ) {
		const gentity_t *m = &g_entities[held];
		return ( !m->inuse || !m->takedamage || m->health <= 0 );
	} else {
		/* a client slot counts only when it holds a dead player: bs->enemy starts
		   at 0 in a zeroed bot state, and an empty slot is not a kill */
		aas_entityinfo_t info;
		BotEntityInfo( held, &info );
		return ( info.valid && EntityIsDead( &info ) );
	}
}
int BotFindEnemy(bot_state_t *bs, int curenemy) {
	int i, healthdecrease;
	float f, alertness, easyfragger, vis;
	float squaredist, cursquaredist;
	aas_entityinfo_t entinfo, curenemyinfo;
	vec3_t dir, angles;

	if ( bs->wiredIntelActive ) {
		alertness = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_ALERTNESS, 0.5f );
		easyfragger = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_OPPORTUNISM, 0.5f );
	} else {
		alertness = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_ALERTNESS, 0, 1);
		easyfragger = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_EASY_FRAGGER, 0, 1);
	}

	if ( trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
		static float s_fovLog[MAX_CLIENTS];
		if ( FloatTime() - s_fovLog[bs->client] > 5.0f ) {
			s_fovLog[bs->client] = FloatTime();
			float viewfactor = bs->wiredIntelActive ?
				WiredIntel_ProfileFieldOr( bs, WI_PROFILE_FOV, 0.5f ) :
				trap_Characteristic_BFloat( bs->character, CHARACTERISTIC_VIEW_FACTOR, 0, 1 );
			float logAlertFov = bs->wiredIntelActive ?
				viewfactor * 180.0f :
				90.0f + alertness * 90.0f;
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d alertness=%.2f viewfactor=%.2f alertFov=%.0f (lua=%d)\n",
				bs->client, alertness, viewfactor, logAlertFov,
				bs->wiredIntelActive );
		}
	}
	//check if the health decreased
	healthdecrease = bs->lasthealth > bs->inventory[INVENTORY_HEALTH];
	//remember the current health value
	bs->lasthealth = bs->inventory[INVENTORY_HEALTH];
	//
	if (curenemy >= 0) {
		BotEntityInfo(curenemy, &curenemyinfo);
		if (EntityCarriesFlag(&curenemyinfo)) return qfalse;
		VectorSubtract(curenemyinfo.origin, bs->origin, dir);
		cursquaredist = VectorLengthSquared(dir);
	}
	else {
		cursquaredist = 0;
	}

	/* WiredIntel tactic: HUNT — if a specific target is visible, engage them
	   first regardless of distance, bypassing the normal candidate loop. */
	if ( bs->directives.tactic == TACTIC_HUNT && bs->directives.tactic_active ) {
		int hunt_target = bs->directives.tactic_target;
		/* Eligible hunt-target: a connected non-self, non-teammate client, or a
		   live hostile monster (same positive predicate as the candidate loop).
		   The client-connected check is a client concept, so it is only applied to
		   client indices; a monster index takes the aiThink/takedamage/health gate. */
		qboolean huntEligible = qfalse;
		if ( hunt_target >= 0 && hunt_target != bs->client ) {
			if ( hunt_target < MAX_CLIENTS ) {
				huntEligible = ( level.clients[hunt_target].pers.connected == CON_CONNECTED &&
				                 !BotSameTeam( bs, hunt_target ) );
			} else if ( hunt_target < level.num_entities ) {
				gentity_t *ht = &g_entities[hunt_target];
				huntEligible = ( ht->inuse && ht->aiThink && ht->takedamage && ht->health > 0 );
			}
		}
		if ( huntEligible ) {
			aas_entityinfo_t huntinfo;
			BotEntityInfo( hunt_target, &huntinfo );
			if ( huntinfo.valid && !EntityIsDead( &huntinfo ) ) {
				float vis = BotEntityVisible( bs->entitynum, bs->eye,
				                              bs->viewangles, 360, hunt_target );
				if ( vis > 0 ) {
					/* Already engaged: keep it, and do NOT restart the sight
					   clock. Re-stamping enemysight_time on every think kept
					   BotCheckAttack's reaction gate shut for as long as the
					   hunt target stayed visible — the bot aimed and never
					   fired. Same guard as the obelisk branch below. */
					if ( hunt_target == curenemy ) {
						return qfalse;
					}
					bs->enemy             = hunt_target;
					bs->enemysight_time   = FloatTime();
					bs->enemysuicide      = qfalse;
					bs->enemydeath_time   = 0;
					bs->enemyvisible_time = FloatTime();
					return qtrue;
				}
			}
		}
	}

#if FEAT_OVERLOAD
	if (gametype == GT_OBELISK) {
		vec3_t target;
		bot_goal_t *goal;
		bsp_trace_t trace;

		if (BotTeam(bs) == TEAM_RED)
			goal = &blueobelisk;
		else
			goal = &redobelisk;
		//if the obelisk is visible
		VectorCopy(goal->origin, target);
		target[2] += 1;
		BotAI_Trace(&trace, bs->eye, NULL, NULL, target, bs->client, CONTENTS_SOLID);
		if (trace.fraction >= 1 || trace.ent == goal->entitynum) {
			if (goal->entitynum == bs->enemy) {
				return qfalse;
			}
			bs->enemy = goal->entitynum;
			bs->enemysight_time = FloatTime();
			bs->enemysuicide = qfalse;
			bs->enemydeath_time = 0;
			bs->enemyvisible_time = FloatTime();
			return qtrue;
		}
	}
#endif
	//
	// The candidate scan runs past the client slots so the same enemy-scan that
	// finds hostile players also finds hostile non-client monsters (behavior-FSM
	// gentities). Everything below (perception, hostility, fire) is already
	// entity-agnostic (BotEntityInfo/BotSameTeam handle entnum >= MAX_CLIENTS), so
	// client candidates take the exact unchanged path.
	//
	// Three index ranges: [0, level.maxclients) are clients (the original scan);
	// [level.maxclients, MAX_CLIENTS) is the unallocated client gap — skipped, since
	// level.clients[] is only sized [maxclients] and reading it there is out of
	// range; [MAX_CLIENTS, level.num_entities) are non-client gentities, of which
	// only live hostile monsters are eligible.
	for (i = 0; i < level.num_entities; i++) {

		// Skip the unallocated client gap: not a live client, not yet a monster.
		if (i >= level.maxclients && i < MAX_CLIENTS) continue;

		if (i == bs->client) continue;
		// Non-client candidates are filtered in two stages: CAPABILITY, then
		// ALLEGIANCE. They answer different questions and neither subsumes the
		// other.
		//
		// Capability — is this a live behavior monster at all? Gate on the
		// behavior-monster identity (G_SpawnBehaviorMonster sets aiThink=qtrue,
		// takedamage=qtrue, health>=1; aiThink self-clears on death) so items,
		// movers and other ET_GENERAL world entities are never pulled into the
		// candidate set.
		//
		// Allegiance — given that it is a monster, is it an ENEMY? This is what
		// lets a squadded monster be friendly to its own side instead of hostile
		// to everything, and it is the generalisation of the gate that used to
		// short-circuit here. With no squads assigned G_SameSquad returns qfalse
		// for every such pair, so every live monster stays hostile and the
		// candidate set is exactly what it was. Client slots are unaffected.
		if (i >= MAX_CLIENTS) {
			gentity_t *cand = &g_entities[i];
			if (!cand->inuse || !cand->aiThink || !cand->takedamage || cand->health <= 0) {
				continue;
			}
			if (G_SameSquad( cand, &g_entities[bs->entitynum] )) {
				continue;
			}
		}
		//if it's the current enemy
		if (i == curenemy) continue;
		//if the enemy has targeting disabled
		if (g_entities[i].flags & FL_NOTARGET || g_entities[i].flags & FL_CLOAK) {
			continue;
		}
		//
		BotEntityInfo(i, &entinfo);
		//
		if (!entinfo.valid) {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d cand=%d SKIP:invalid\n", bs->client, i );
			continue;
		}
		//if the enemy isn't dead and the enemy isn't the bot self
		if (EntityIsDead(&entinfo) || entinfo.number == bs->entitynum) {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d cand=%d SKIP:dead_or_self pm_type=%d\n",
					bs->client, i, g_entities[i].client ? g_entities[i].client->ps.pm_type : -1 );
			continue;
		}
		//if the enemy is invisible and not shooting
		if (EntityIsInvisible(&entinfo) && !EntityIsShooting(&entinfo)) {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d cand=%d SKIP:invisible\n", bs->client, i );
			continue;
		}
		//if not an easy fragger don't shoot at chatting players
		if (easyfragger < 0.5 && EntityIsChatting(&entinfo)) continue;
		//
		if (lastteleport_time > FloatTime() - 3) {
			VectorSubtract(entinfo.origin, lastteleport_origin, dir);
			if (VectorLengthSquared(dir) < Square(70)) continue;
		}
		//calculate the distance towards the enemy
		VectorSubtract(entinfo.origin, bs->origin, dir);
		squaredist = VectorLengthSquared(dir);
		//if this entity is not carrying a flag
		if (!EntityCarriesFlag(&entinfo))
		{
			//if this enemy is further away than the current one
			if (curenemy >= 0 && squaredist > cursquaredist) continue;
		} //end if
		//if the bot has no
		if (squaredist > Square(900.0 + alertness * 4000.0)) {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d cand=%d SKIP:range dist=%.0f max=%.0f\n",
					bs->client, i, sqrtf( squaredist ), 900.0f + alertness * 4000.0f );
			continue;
		}
		//if on the same team (BotSameTeam self-guards: returns qfalse for i >= MAX_CLIENTS)
		if (BotSameTeam(bs, i)) continue;
		//stateless clients have no game presence — never a valid enemy.
		//Guarded to allocated client slots only: level.clients[] is sized [maxclients],
		//so level.clients[i] is out of range for a monster candidate (i >= MAX_CLIENTS);
		//the stateless flag is a client concept that does not apply to monsters.
		if ( i < level.maxclients && level.clients[i].sess.isStatelessClient ) {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d cand=%d SKIP:stateless\n", bs->client, i );
			continue;
		}
		/* WiredIntel tactic: AVOID — skip the designated target unless it is
		   actively hurting us (health decrease = we must engage to survive). */
		if ( bs->directives.tactic == TACTIC_AVOID && bs->directives.tactic_active &&
		     i == bs->directives.tactic_target && !healthdecrease ) {
			continue;
		}
		// WCE sound cue: did we hear this entity recently at meaningful volume?
		{
			qboolean soundCueForThisEntity = qfalse;
			int s;
			float distFov, alertFov;
			for ( s = 0; s < bs->heardSoundCount; s++ ) {
				if ( bs->heardSounds[s].sourceClientNum == i &&
				     bs->heardSounds[s].volume > 0.15f ) {
					soundCueForThisEntity = qtrue;
					if ( trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 ) {
						Com_Log( SEV_INFO, LOG_CH(ch_botlib), "BotAwareness: cl=%d sound cue for cand=%d vol=%.2f -> 360 FOV\n",
						    bs->client, i, bs->heardSounds[s].volume );
					}
					break;
				}
			}
			distFov  = 90.0f + ( squaredist > Square( 810.0f ) ? Square( 810.0f ) : squaredist ) / ( 810.0f * 9.0f );
			if ( bs->wiredIntelActive ) {
				float vf = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_FOV, 0.5f );
				alertFov = vf * 180.0f;  // view_factor [0,1] → [0°, 180°] (Q3 full hemisphere max)
			} else {
				alertFov = 90.0f + alertness * 90.0f;
			}
			if ( curenemy < 0 ) {
				f = 360.0f;
			} else if ( soundCueForThisEntity || healthdecrease ||
			            EntityIsShooting( &entinfo ) ||
			            squaredist < Square( 350.0f ) ) {
				f = 360.0f;
			} else {
				f = distFov > alertFov ? distFov : alertFov;
			}
		}
		//check if the enemy is visible
		// During proactive scanning (no current enemy), remove the view-direction gate so
		// any in-LOS enemy is detectable regardless of which way the bot faces.
		// The FOV gate only applies in combat (curenemy >= 0) to simulate tunnel-vision.
		vis = BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, curenemy < 0 ? 360.0f : f, i);
		if (vis <= 0) {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
				static float s_visLog[MAX_CLIENTS];
				if ( FloatTime() - s_visLog[bs->client] > 1.5f ) {
					s_visLog[bs->client] = FloatTime();
					vec3_t toEnemy, entAng;
					VectorSubtract( entinfo.origin, bs->eye, toEnemy );
					vectoangles( toEnemy, entAng );
					qboolean fovResult = InFieldOfVision( bs->viewangles, f, entAng );
					// Compute the 3 trace targets (same formula as BotEntityVisible)
					vec3_t eMid, eCenter, eEyeLevel, eTop;
					VectorAdd( entinfo.mins, entinfo.maxs, eMid );
					VectorScale( eMid, 0.5f, eMid );
					VectorAdd( entinfo.origin, eMid, eCenter );
					VectorCopy( eCenter, eEyeLevel ); eEyeLevel[2] = entinfo.origin[2] + 26;
					VectorCopy( eCenter, eTop ); eTop[2] = entinfo.origin[2] + entinfo.maxs[2];
					// Run the same 3 traces to get concrete fraction/ent results
					bsp_trace_t t0, t1, t2;
					int cmask = MASK_OPAQUE; // must match BotEntityVisible
					BotAI_Trace( &t0, bs->eye, NULL, NULL, eCenter,    bs->entitynum, cmask );
					BotAI_Trace( &t1, bs->eye, NULL, NULL, eEyeLevel,  bs->entitynum, cmask );
					BotAI_Trace( &t2, bs->eye, NULL, NULL, eTop,       bs->entitynum, cmask );
					Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d cand=%d VIS_FAIL f=%.0f dist=%.0f fov=%s\n"
						"  shooter  eye=(%.1f %.1f %.1f) "
						"ps.orig=(%.1f %.1f %.1f) r.cur=(%.1f %.1f %.1f) viewht=%d\n"
						"  enemy    entinfo.orig=(%.1f %.1f %.1f) "
						"enemy_dir=(%.0f %.0f)\n"
						"  t0 center  ->(%.1f %.1f %.1f) frac=%.3f ent=%d\n"
						"  t1 eyelevel->(%.1f %.1f %.1f) frac=%.3f ent=%d\n"
						"  t2 top     ->(%.1f %.1f %.1f) frac=%.3f ent=%d\n",
						bs->client, i, f, sqrtf( squaredist ),
						fovResult ? "pass" : "FAIL",
						bs->eye[0], bs->eye[1], bs->eye[2],
						bs->cur_ps.origin[0], bs->cur_ps.origin[1], bs->cur_ps.origin[2],
						g_entities[bs->client].r.currentOrigin[0],
						g_entities[bs->client].r.currentOrigin[1],
						g_entities[bs->client].r.currentOrigin[2],
						bs->cur_ps.viewheight,
						entinfo.origin[0], entinfo.origin[1], entinfo.origin[2],
						entAng[PITCH], entAng[YAW],
						eCenter[0],   eCenter[1],   eCenter[2],   t0.fraction, t0.ent,
						eEyeLevel[0], eEyeLevel[1], eEyeLevel[2], t1.fraction, t1.ent,
						eTop[0],      eTop[1],      eTop[2],      t2.fraction, t2.ent );
				}
			}
			continue;
		}
		//if the enemy is quite far away, not shooting and the bot is not damaged
		if (curenemy < 0 && squaredist > Square(100) && !healthdecrease && !EntityIsShooting(&entinfo))
		{
			//check if we can avoid this enemy
			VectorSubtract(bs->origin, entinfo.origin, dir);
			vectoangles(dir, angles);
			//if the bot isn't in the fov of the enemy
			if (!InFieldOfVision(entinfo.angles, 90, angles)) {
				//update some stuff for this enemy
				BotUpdateBattleInventory(bs, i);
				//if the bot doesn't really want to fight
				if (BotWantsToRetreat(bs)) {
					if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
						Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d cand=%d SKIP:retreat dist=%.0f\n",
							bs->client, i, sqrtf( squaredist ) );
					}
					continue;
				}
			}
		}
		//found an enemy
		{
		const qboolean afterKill = ( curenemy < 0 && BotThinkEntryEnemyKilled( bs ) );
		bs->enemy = entinfo.number;
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d FOUND enemy=%d dist=%.0f hpdec=%d f=%.0f\n",
				bs->client, i, sqrtf( squaredist ), healthdecrease, f );
		}
		if ( curenemy >= 0 || afterKill ) bs->enemysight_time = FloatTime() - 2;
		else bs->enemysight_time = FloatTime();
		if ( afterKill ) {
			Com_Log( SEV_DEBUG, LOG_CH(ch_botai), "cl=%d sight clock kept: enemy %d killed, next %d\n",
				bs->client, bs->think_entry_enemy, bs->enemy );
		}
		}
		bs->enemysuicide = qfalse;
		bs->enemydeath_time = 0;
		bs->enemyvisible_time = FloatTime();
		return qtrue;
	}
	return qfalse;
}

/*
==================
BotTeamFlagCarrierVisible
==================
*/
int BotTeamFlagCarrierVisible(bot_state_t *bs) {
	float vis;
	aas_entityinfo_t entinfo;

	for (int i = 0; i < level.maxclients; i++) {
		if (i == bs->client)
			continue;
		//
		BotEntityInfo(i, &entinfo);
		//if this player is active
		if (!entinfo.valid)
			continue;
		//if this player is carrying a flag
		if (!EntityCarriesFlag(&entinfo))
			continue;
		//if the flag carrier is not on the same team
		if (!BotSameTeam(bs, i))
			continue;
		//if the flag carrier is not visible
		vis = BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, i);
		if (vis <= 0)
			continue;
		//
		return i;
	}
	return -1;
}

/*
==================
BotTeamFlagCarrier
==================
*/
int BotTeamFlagCarrier(bot_state_t *bs) {
	aas_entityinfo_t entinfo;

	for (int i = 0; i < level.maxclients; i++) {
		if (i == bs->client)
			continue;
		//
		BotEntityInfo(i, &entinfo);
		//if this player is active
		if (!entinfo.valid)
			continue;
		//if this player is carrying a flag
		if (!EntityCarriesFlag(&entinfo))
			continue;
		//if the flag carrier is not on the same team
		if (!BotSameTeam(bs, i))
			continue;
		//
		return i;
	}
	return -1;
}

/*
==================
BotEnemyFlagCarrierVisible
==================
*/
int BotEnemyFlagCarrierVisible(bot_state_t *bs) {
	float vis;
	aas_entityinfo_t entinfo;

	for (int i = 0; i < level.maxclients; i++) {
		if (i == bs->client)
			continue;
		//
		BotEntityInfo(i, &entinfo);
		//if this player is active
		if (!entinfo.valid)
			continue;
		//if this player is carrying a flag
		if (!EntityCarriesFlag(&entinfo))
			continue;
		//if the flag carrier is on the same team
		if (BotSameTeam(bs, i))
			continue;
		//if the flag carrier is not visible
		vis = BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, i);
		if (vis <= 0)
			continue;
		//
		return i;
	}
	return -1;
}

/*
==================
BotVisibleTeamMatesAndEnemies
==================
*/
void BotVisibleTeamMatesAndEnemies(bot_state_t *bs, int *teammates, int *enemies, float range) {
	float vis;
	aas_entityinfo_t entinfo;
	vec3_t dir;

	if (teammates)
		*teammates = 0;
	if (enemies)
		*enemies = 0;
	for (int i = 0; i < level.maxclients; i++) {
		if (i == bs->client)
			continue;
		//
		BotEntityInfo(i, &entinfo);
		//if this player is active
		if (!entinfo.valid)
			continue;
		//if this player is carrying a flag
		if (!EntityCarriesFlag(&entinfo))
			continue;
		//if not within range
		VectorSubtract(entinfo.origin, bs->origin, dir);
		if (VectorLengthSquared(dir) > Square(range))
			continue;
		//if the flag carrier is not visible
		vis = BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, i);
		if (vis <= 0)
			continue;
		//if the flag carrier is on the same team
		if (BotSameTeam(bs, i)) {
			if (teammates)
				(*teammates)++;
		}
		else {
			if (enemies)
				(*enemies)++;
		}
	}
}

#if FEAT_HARVESTER
/*
==================
BotTeamCubeCarrierVisible
==================
*/
int BotTeamCubeCarrierVisible(bot_state_t *bs) {
	float vis;
	aas_entityinfo_t entinfo;

	for (int i = 0; i < level.maxclients; i++) {
		if (i == bs->client) continue;
		//
		BotEntityInfo(i, &entinfo);
		//if this player is active
		if (!entinfo.valid) continue;
		//if this player is carrying a flag
		if (!EntityCarriesCubes(&entinfo)) continue;
		//if the flag carrier is not on the same team
		if (!BotSameTeam(bs, i)) continue;
		//if the flag carrier is not visible
		vis = BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, i);
		if (vis <= 0) continue;
		//
		return i;
	}
	return -1;
}

/*
==================
BotEnemyCubeCarrierVisible
==================
*/
int BotEnemyCubeCarrierVisible(bot_state_t *bs) {
	float vis;
	aas_entityinfo_t entinfo;

	for (int i = 0; i < level.maxclients; i++) {
		if (i == bs->client)
			continue;
		//
		BotEntityInfo(i, &entinfo);
		//if this player is active
		if (!entinfo.valid)
			continue;
		//if this player is carrying a flag
		if (!EntityCarriesCubes(&entinfo)) continue;
		//if the flag carrier is on the same team
		if (BotSameTeam(bs, i))
			continue;
		//if the flag carrier is not visible
		vis = BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, i);
		if (vis <= 0)
			continue;
		//
		return i;
	}
	return -1;
}
#endif

/*
==================
BotAimAtEnemy
==================
*/
void BotAimAtEnemy(bot_state_t *bs) {
	int i, enemyvisible;
	float dist, f, aim_skill, aim_accuracy, aimHeight, speed, reactiontime;
	vec3_t dir, bestorigin, end, start, groundtarget, cmdmove, enemyvelocity;
	vec3_t mins = {-4,-4,-4}, maxs = {4, 4, 4};
	weaponinfo_t wi;
	aas_entityinfo_t entinfo;
	bot_goal_t goal;
	bsp_trace_t trace;
	vec3_t target;

	//if the bot has no enemy
	if (bs->enemy < 0) {
		return;
	}
	if ( trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
		float _vis = BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, bs->enemy);
		Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d enemy=%d wpn=%d vis=%d\n",
			bs->client, bs->enemy, bs->weaponnum, _vis > 0 );
	}
	//get the enemy entity information
	BotEntityInfo(bs->enemy, &entinfo);
	//if this is not a player (should be an obelisk)
	if (bs->enemy >= MAX_CLIENTS) {
		//if the obelisk is visible
		VectorCopy(entinfo.origin, target);
		/* A behaviour monster is a body with a box, not a point: aim at a part of the
		 * box the bot can actually hit.  The origin is the box's reference point and can
		 * be inside world geometry while most of the box is exposed — measured on e1m1:
		 * a monster riding its nav leg into a 19u lip sat with origin z 24 under a floor
		 * at z 32 (box top z 56), the fire gate's eye->origin trace hit the world on
		 * every frame and the bot never fired.  Same rule id's client branch applies
		 * ("if the enemy is NOT hit ... bestorigin[2] += 16"), done on the box: try the
		 * box centre, then the upper part, keep the first whose eye line is clear by the
		 * fire gate's own test (BotCheckAttack traces MASK_OPAQUE to bs->aimtarget).
		 * "The MASK_SHOT trace reports the monster" is not that test: from above, the
		 * line enters the box top first and accepts a centre that is under the floor.
		 * A clear MASK_OPAQUE line to a point inside the box means the shot enters the
		 * box on the way there. */
		if ( bs->enemy < MAX_GENTITIES && g_entities[bs->enemy].aiThink ) {
			bsp_trace_t mtrace;
			vec3_t      cand[2];
			int         k;
			VectorAdd( entinfo.mins, entinfo.maxs, cand[0] );
			VectorScale( cand[0], 0.5f, cand[0] );
			VectorAdd( entinfo.origin, cand[0], cand[0] );
			VectorCopy( entinfo.origin, cand[1] );
			cand[1][2] += entinfo.maxs[2] - 8.0f;
			VectorCopy( cand[0], target );
			for ( k = 0; k < 2; k++ ) {
				BotAI_Trace( &mtrace, bs->eye, NULL, NULL, cand[k], bs->client, MASK_OPAQUE );
				if ( mtrace.fraction >= 1.0f || mtrace.ent == bs->enemy ) {
					VectorCopy( cand[k], target );
					break;
				}
			}
		}
#if FEAT_OVERLOAD
		// if attacking an obelisk
		if ( bs->enemy == redobelisk.entitynum ||
			bs->enemy == blueobelisk.entitynum ) {
			target[2] += 32;
		}
#endif
		//aim at the obelisk
		VectorSubtract(target, bs->eye, dir);
		vectoangles(dir, bs->ideal_viewangles);
		//set the aim target before trying to attack
		VectorCopy(target, bs->aimtarget);
		return;
	}
	//
	//BotAI_Print(PRT_MESSAGE, "client %d: aiming at client %d\n", bs->entitynum, bs->enemy);
	//
	if ( bs->wiredIntelActive ) {
		aim_skill = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_LEAD_SKILL, 0.5f );
		aim_accuracy = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_ACCURACY, 0.5f );
		aimHeight = WiredIntel_GetCurrentAttackAimHeight( bs );
	} else {
		aim_skill = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_SKILL, 0, 1);
		aim_accuracy = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_ACCURACY, 0, 1);
		aimHeight = 28.0f;
	}
	//
	if (aim_skill > 0.95) {
		//don't aim too early
		if ( bs->wiredIntelActive ) {
			reactiontime = 0.5f * Com_Clamp( 0.0f, 1.0f, WiredIntel_ProfileFieldOr( bs, WI_PROFILE_REACTION_TIME, 0.5f ) );
		} else {
			reactiontime = 0.5f * trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_REACTIONTIME, 0, 1);
		}
		if (bs->enemysight_time > FloatTime() - reactiontime) return;
		if (bs->teleport_time > FloatTime() - reactiontime) return;
	}

	//get the weapon information
	trap_BotGetWeaponInfo(bs->ws, bs->weaponnum, &wi);
	//get the weapon specific aim accuracy and or aim skill
	if (wi.number == WP_MACHINEGUN) {
		if ( bs->wiredIntelActive ) {
			aim_accuracy = WiredIntel_AttackAccuracy( bs, bs->weaponnum, 0 );
		} else {
			aim_accuracy = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_ACCURACY_MACHINEGUN, 0, 1);
		}
	}
	else if (wi.number == WP_SHOTGUN) {
		if ( bs->wiredIntelActive ) {
			aim_accuracy = WiredIntel_AttackAccuracy( bs, bs->weaponnum, 0 );
		} else {
			aim_accuracy = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_ACCURACY_SHOTGUN, 0, 1);
		}
	}
	else if (wi.number == WP_GRENADE_LAUNCHER) {
		if ( bs->wiredIntelActive ) {
			aim_accuracy = WiredIntel_AttackAccuracy( bs, bs->weaponnum, 0 );
			aim_skill = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_LEAD_SKILL, 0.5f );
		} else {
			aim_accuracy = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_ACCURACY_GRENADELAUNCHER, 0, 1);
			aim_skill = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_SKILL_GRENADELAUNCHER, 0, 1);
		}
	}
	else if (wi.number == WP_ROCKET_LAUNCHER) {
		if ( bs->wiredIntelActive ) {
			aim_accuracy = WiredIntel_AttackAccuracy( bs, bs->weaponnum, 0 );
			aim_skill = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_LEAD_SKILL, 0.5f );
		} else {
			aim_accuracy = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_ACCURACY_ROCKETLAUNCHER, 0, 1);
			aim_skill = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_SKILL_ROCKETLAUNCHER, 0, 1);
		}
	}
	else if (wi.number == WP_LIGHTNING_GUN) {
		if ( bs->wiredIntelActive ) {
			aim_accuracy = WiredIntel_AttackAccuracy( bs, bs->weaponnum, 0 );
		} else {
			aim_accuracy = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_ACCURACY_LIGHTNING, 0, 1);
		}
	}
	else if (wi.number == WP_RAILGUN) {
		if ( bs->wiredIntelActive ) {
			aim_accuracy = WiredIntel_AttackAccuracy( bs, bs->weaponnum, 0 );
		} else {
			aim_accuracy = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_ACCURACY_RAILGUN, 0, 1);
		}
	}
	else if (wi.number == WP_PLASMA_RIFLE) {
		if ( bs->wiredIntelActive ) {
			aim_accuracy = WiredIntel_AttackAccuracy( bs, bs->weaponnum, 0 );
			aim_skill = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_LEAD_SKILL, 0.5f );
		} else {
			aim_accuracy = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_ACCURACY_PLASMAGUN, 0, 1);
			aim_skill = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_SKILL_PLASMAGUN, 0, 1);
		}
	}
	//
	if (aim_accuracy <= 0) aim_accuracy = 0.0001f;
	//get the enemy entity information
	BotEntityInfo(bs->enemy, &entinfo);
	//if the enemy is invisible then shoot crappy most of the time
	if (EntityIsInvisible(&entinfo)) {
		if (wired_rng_float01( G_RNG_BOT( bs ) ) > 0.1) aim_accuracy *= 0.4f;
	}
	//
	VectorSubtract(entinfo.origin, entinfo.lastvisorigin, enemyvelocity);
	VectorScale(enemyvelocity, 1 / entinfo.update_time, enemyvelocity);
	//enemy origin and velocity is remembered every 0.5 seconds
	if (bs->enemyposition_time < FloatTime()) {
		//
		bs->enemyposition_time = FloatTime() + 0.5;
		VectorCopy(enemyvelocity, bs->enemyvelocity);
		VectorCopy(entinfo.origin, bs->enemyorigin);
	}
	//if not extremely skilled
	if (aim_skill < 0.9) {
		VectorSubtract(entinfo.origin, bs->enemyorigin, dir);
		//if the enemy moved a bit
		if (VectorLengthSquared(dir) > Square(48)) {
			//if the enemy changed direction
			if (DotProduct(bs->enemyvelocity, enemyvelocity) < 0) {
				//aim accuracy should be worse now
				aim_accuracy *= 0.7f;
			}
		}
	}
	//check visibility of enemy
	enemyvisible = BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, bs->enemy);
	//if the enemy is visible
	if (enemyvisible) {
		//
		VectorCopy(entinfo.origin, bestorigin);
		bestorigin[2] += aimHeight; // per-attack aim height (0=feet/splash, 28=center mass, 36=upper body)
		// Compensate for 10Hz think-tick lag: enemy has moved since last think tick.
		VectorMA(bestorigin, 0.1f, entinfo.velocity, bestorigin);
		//get the start point shooting from
		//NOTE: the x and y projectile start offsets are ignored
		VectorCopy(bs->origin, start);
		start[2] += bs->cur_ps.viewheight;
		start[2] += wi.offset[2];
		//
		BotAI_Trace(&trace, start, mins, maxs, bestorigin, bs->entitynum, MASK_SHOT);
		//if the enemy is NOT hit (something obstructed the path)
		if (trace.fraction < 1 && trace.ent != entinfo.number) {
			bestorigin[2] += 16;
		}
		//if it is not an instant hit weapon the bot might want to predict the enemy
		if (wi.speed) {
			//
			VectorSubtract(bestorigin, bs->origin, dir);
			dist = VectorLength(dir);
			VectorSubtract(entinfo.origin, bs->enemyorigin, dir);
			//if the enemy is NOT pretty far away and strafing just small steps left and right
			if (!(dist > 100 && VectorLengthSquared(dir) < Square(32))) {
				// Detour-based prediction: forward-simulate enemy on navmesh surface.
				if (aim_skill > 0.8 && bs->cur_ps.weaponstate == WEAPON_READY) {
					float travelTime = dist / wi.speed;
					BotNav_PredictEnemyPosition(bs->enemy, bestorigin, travelTime);
					bestorigin[2] += aimHeight; // restore aim height after prediction overwrites Z
				}
				//if not that skilled do linear prediction
				else if (aim_skill > 0.4) {
					VectorSubtract(entinfo.origin, bs->origin, dir);
					//distance towards the enemy
					dist = VectorLength(dir);
					//direction the enemy is moving in, and its ground speed (units/s)
					/* From the live velocity, not origin - lastvisorigin over update_time:
					   BotEntityInfo (ai_main.c) fills lastvisorigin with the current origin
					   and leaves update_time 0, so that quotient was 0/0 = NaN and made the
					   aim point and ideal view NaN on every RL/PG frame that reached here. */
					VectorCopy(entinfo.velocity, dir);
					dir[2] = 0;
					//
					speed = VectorNormalize(dir);
					//botimport.Print(PRT_MESSAGE, "speed = %f, wi->speed = %f\n", speed, wi->speed);
					//best spot to aim at (apply per-attack aim height after prediction overwrites Z)
					VectorMA(entinfo.origin, (dist / wi.speed) * speed, dir, bestorigin);
					bestorigin[2] += aimHeight;
				}
			}
		}
		//if the projectile does radial damage
		if (aim_skill > 0.6 && wi.proj.damagetype & DAMAGETYPE_RADIAL) {
			//if the enemy isn't standing significantly higher than the bot
			if (entinfo.origin[2] < bs->origin[2] + 16) {
				//try to aim at the ground in front of the enemy
				VectorCopy(entinfo.origin, end);
				end[2] -= 64;
				BotAI_Trace(&trace, entinfo.origin, NULL, NULL, end, entinfo.number, MASK_SHOT);
				//
				VectorCopy(bestorigin, groundtarget);
				if (trace.startsolid) groundtarget[2] = entinfo.origin[2] - 16;
				else groundtarget[2] = trace.endpos[2] - 8;
				//trace a line from projectile start to ground target
				BotAI_Trace(&trace, start, NULL, NULL, groundtarget, bs->entitynum, MASK_SHOT);
				//if hitpoint is not vertically too far from the ground target
				if (fabs(trace.endpos[2] - groundtarget[2]) < 50) {
					VectorSubtract(trace.endpos, groundtarget, dir);
					//if the hitpoint is near enough the ground target
					if (VectorLengthSquared(dir) < Square(60)) {
						VectorSubtract(trace.endpos, start, dir);
						//if the hitpoint is far enough from the bot
						if (VectorLengthSquared(dir) > Square(100)) {
							//check if the bot is visible from the ground target
							trace.endpos[2] += 1;
							BotAI_Trace(&trace, trace.endpos, NULL, NULL, entinfo.origin, entinfo.number, MASK_SHOT);
							if (trace.fraction >= 1) {
								//botimport.Print(PRT_MESSAGE, "%1.1f aiming at ground\n", AAS_Time());
								VectorCopy(groundtarget, bestorigin);
							}
						}
					}
				}
			}
		}
		bestorigin[0] += 20 * wired_rng_crandom( G_RNG_BOT( bs ) ) * (1 - aim_accuracy);
		bestorigin[1] += 20 * wired_rng_crandom( G_RNG_BOT( bs ) ) * (1 - aim_accuracy);
		bestorigin[2] += 10 * wired_rng_crandom( G_RNG_BOT( bs ) ) * (1 - aim_accuracy);
	}
	else {
		//
		VectorCopy(bs->lastenemyorigin, bestorigin);
		bestorigin[2] += aimHeight; // per-attack aim height
		//if the bot is skilled enough
		if (aim_skill > 0.5) {
			//do prediction shots around corners
			if (wi.number == WP_ROCKET_LAUNCHER ||
				wi.number == WP_GRENADE_LAUNCHER) {
				//create the chase goal
				goal.entitynum = bs->client;
				goal.areanum = bs->areanum;
				VectorCopy(bs->eye, goal.origin);
				VectorSet(goal.mins, -8, -8, -8);
				VectorSet(goal.maxs, 8, 8, 8);
				//
				aim_accuracy = 1;
			}
		}
	}
	//
	if (enemyvisible) {
		BotAI_Trace(&trace, bs->eye, NULL, NULL, bestorigin, bs->entitynum, MASK_SHOT);
		VectorCopy(trace.endpos, bs->aimtarget);
	}
	else {
		VectorCopy(bestorigin, bs->aimtarget);
	}
	//get aim direction
	VectorSubtract(bestorigin, bs->eye, dir);
	//
	if (wi.number == WP_MACHINEGUN ||
		wi.number == WP_SHOTGUN ||
		wi.number == WP_LIGHTNING_GUN ||
		wi.number == WP_RAILGUN) {
		//distance towards the enemy
		dist = VectorLength(dir);
		if (dist > 150) dist = 150;
		f = 0.6 + dist / 150 * 0.4;
		aim_accuracy *= f;
	}
	//add some random stuff to the aim direction depending on the aim accuracy
	if (aim_accuracy < 0.8) {
		VectorNormalize(dir);
		for (i = 0; i < 3; i++) dir[i] += 0.3 * wired_rng_crandom( G_RNG_BOT( bs ) ) * (1 - aim_accuracy);
	}
	//set the ideal view angles
	vectoangles(dir, bs->ideal_viewangles);
	if ( trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 ) {
		static int s_aimLogTick[MAX_CLIENTS];
		if ( ++s_aimLogTick[bs->client] % 30 == 0 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "client=%d lua=%d aim_skill=%.3f aim_accuracy=%.3f "
				"visible=%d bestorigin=(%.1f %.1f %.1f) ideal=(%.1f %.1f)\n",
				bs->client, bs->wiredIntelActive,
				aim_skill, aim_accuracy,
				enemyvisible,
				bestorigin[0], bestorigin[1], bestorigin[2],
				bs->ideal_viewangles[PITCH], bs->ideal_viewangles[YAW] );
		}
	}
	if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
		static int s_aimExitTick[MAX_CLIENTS];
		if ( ++s_aimExitTick[bs->client] % 6 == 0 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d ideal=(%.1f %.1f)\n",
				bs->client,
				bs->ideal_viewangles[PITCH], bs->ideal_viewangles[YAW] );
		}
	}
	//take the weapon spread into account for lower skilled bots
	// Lua bots: skip vspread/hspread noise — g_syscalls.c sets these to game-world
	// units (e.g. 600 for shotgun) not botlib-style "degrees from middle", so the
	// formula would inject ±1700° of noise per frame. Direction-vector noise on the
	// lines above already handles inaccuracy for Lua bots.
	if ( !bs->wiredIntelActive ) {
		bs->ideal_viewangles[PITCH] += 6 * wi.vspread * wired_rng_crandom( G_RNG_BOT( bs ) ) * (1 - aim_accuracy);
		bs->ideal_viewangles[PITCH] = AngleMod(bs->ideal_viewangles[PITCH]);
		bs->ideal_viewangles[YAW] += 6 * wi.hspread * wired_rng_crandom( G_RNG_BOT( bs ) ) * (1 - aim_accuracy);
		bs->ideal_viewangles[YAW] = AngleMod(bs->ideal_viewangles[YAW]);
		if ( trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 )
			BotAI_Print( PRT_MESSAGE, "[AimSet/vspread] client %d pitch=%.1f yaw=%.1f\n",
			             bs->client, bs->ideal_viewangles[PITCH], bs->ideal_viewangles[YAW] );
	}
}

/*
==================
BotCheckAttack
==================
*/
void BotCheckAttack(bot_state_t *bs) {
	float points, reactiontime, fov, firethrottle;
	int attackentity;
	bsp_trace_t bsptrace;
	//float selfpreservation;
	vec3_t forward, right, start, end, dir, angles;
	weaponinfo_t wi;
	bsp_trace_t trace;
	aas_entityinfo_t entinfo;
	vec3_t mins = {-8, -8, -8}, maxs = {8, 8, 8};

	attackentity = bs->enemy;
	if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 ) {
		static int s_caLogTick[MAX_CLIENTS];
		if ( ++s_caLogTick[bs->client] % 30 == 0 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d enemy=%d wpn=%d ammo=%d "
				"sight_dt=%.2f tele_dt=%.2f wpnchg_dt=%.2f ftwait=%.2f ftshoot=%.2f\n",
				bs->client, attackentity, bs->weaponnum,
				(bs->weaponnum >= 0 && bs->weaponnum < MAX_WEAPONS)
					? bs->cur_ps.ammo[bs->weaponnum] : -1,
				FloatTime() - bs->enemysight_time,
				FloatTime() - bs->teleport_time,
				FloatTime() - bs->weaponchange_time,
				bs->firethrottlewait_time - FloatTime(),
				bs->firethrottleshoot_time - FloatTime() );
		}
	}
	//
	BotEntityInfo(attackentity, &entinfo);
	// if not attacking a player
	if (attackentity >= MAX_CLIENTS) {
#if FEAT_OVERLOAD
		// if attacking an obelisk
		if ( entinfo.number == redobelisk.entitynum ||
			entinfo.number == blueobelisk.entitynum ) {
			// if obelisk is respawning return
			if ( g_entities[entinfo.number].activator &&
				g_entities[entinfo.number].activator->s.frame == 2 ) {
				return;
			}
		}
#endif
	}
	//
	/* Bounded to [0, 1] s on both paths. The classic path reads the characteristic
	   with BFloat(0, 1); the profile value is the raw lerp of the Lua range
	   (visor {3.0, 1.0}: 1.5 s at skill 4, 2.0 s at skill 3), and this gate holds
	   fire for the whole of it after every (re)acquisition of the enemy. */
	if ( bs->wiredIntelActive ) {
		reactiontime = Com_Clamp( 0.0f, 1.0f, WiredIntel_ProfileFieldOr( bs, WI_PROFILE_REACTION_TIME, 0.5f ) );
	} else {
		reactiontime = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_REACTIONTIME, 0, 1);
	}
	if (bs->enemysight_time > FloatTime() - reactiontime) {
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
			static int s_rLog[MAX_CLIENTS];
			if ( ++s_rLog[bs->client] % 30 == 0 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BLOCKED:reaction rt=%.2f sdt=%.2f\n",
					bs->client, reactiontime, FloatTime() - bs->enemysight_time );
		}
		return;
	}
	if (bs->teleport_time > FloatTime() - reactiontime) {
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 ) {
			static int s_tpLog[MAX_CLIENTS];
			if ( ++s_tpLog[bs->client] % 30 == 0 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BLOCKED:teleport tdt=%.2f\n",
					bs->client, FloatTime() - bs->teleport_time );
		}
		return;
	}
	//if changing weapons
	if (bs->weaponchange_time > FloatTime() - 0.1) {
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 ) {
			static int s_wcLog[MAX_CLIENTS];
			if ( ++s_wcLog[bs->client] % 30 == 0 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BLOCKED:wpnchange wdt=%.2f\n",
					bs->client, FloatTime() - bs->weaponchange_time );
		}
		return;
	}
	//check fire throttle characteristic
	if (bs->firethrottlewait_time > FloatTime()) {
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
			static int s_ftLog[MAX_CLIENTS];
			if ( ++s_ftLog[bs->client] % 30 == 0 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BLOCKED:firethrottle wait=%.2f\n",
					bs->client, bs->firethrottlewait_time - FloatTime() );
		}
		return;
	}
	if ( bs->wiredIntelActive ) {
		firethrottle = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_FIRETHROTTLE, 0.5f );
	} else {
		firethrottle = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_FIRETHROTTLE, 0, 1);
	}
	if (bs->firethrottleshoot_time < FloatTime()) {
		if (wired_rng_float01( G_RNG_BOT( bs ) ) > firethrottle) {
			bs->firethrottlewait_time = FloatTime() + firethrottle;
			bs->firethrottleshoot_time = 0;
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
				static float s_ftFlipLog[MAX_CLIENTS];
				if ( FloatTime() - s_ftFlipLog[bs->client] > 2.0f ) {
					s_ftFlipLog[bs->client] = FloatTime();
					Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d COINFLIP_WAIT ft=%.2f wait=%.2fs\n",
						bs->client, firethrottle, firethrottle );
				}
			}
		}
		else {
			bs->firethrottleshoot_time = FloatTime() + 1 - firethrottle;
			bs->firethrottlewait_time = 0;
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d COINFLIP_SHOOT ft=%.2f window=%.2fs\n",
					bs->client, firethrottle, 1.0f - firethrottle );
		}
	}
	//
	//
	VectorSubtract(bs->aimtarget, bs->eye, dir);
	//
	if (bs->weaponnum == WP_GAUNTLET) {
		if (VectorLengthSquared(dir) > Square(60)) {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 ) {
				static int s_gLog[MAX_CLIENTS];
				if ( ++s_gLog[bs->client] % 30 == 0 )
					Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BLOCKED:gauntlet dist=%.0f\n",
						bs->client, VectorLength(dir) );
			}
			return;
		}
	}
	if (VectorLengthSquared(dir) < Square(100))
		fov = 120;
	else
		fov = 50;
	//
	vectoangles(dir, angles);
	if (!InFieldOfVision(bs->viewangles, fov, angles)) {
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
			static int s_fovMissLog[MAX_CLIENTS];
			if ( ++s_fovMissLog[bs->client] % 30 == 0 ) {
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d FOV_MISS fov=%.0f "
					"view=(%.1f %.1f) aim=(%.1f %.1f) err_p=%.1f err_y=%.1f\n",
					bs->client, fov,
					bs->viewangles[PITCH], bs->viewangles[YAW],
					angles[PITCH], angles[YAW],
					AngleDifference( bs->viewangles[PITCH], bs->ideal_viewangles[PITCH] ),
					AngleDifference( bs->viewangles[YAW],   bs->ideal_viewangles[YAW]   ) );
			}
		}
		return;
	}
	// MASK_OPAQUE: only solid/lava/slime surfaces block shots — playerclip (invisible)
	// movement barriers must not gate firing; they are not real walls.
	BotAI_Trace(&bsptrace, bs->eye, NULL, NULL, bs->aimtarget, bs->client, MASK_OPAQUE);
	if (bsptrace.fraction < 1 && bsptrace.ent != attackentity) {
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
			static int s_fgLog[MAX_CLIENTS];
			if ( ++s_fgLog[bs->client] % 30 == 0 ) {
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d FIREGATE_BLOCKED "
					"eye=(%.1f %.1f %.1f) aim=(%.1f %.1f %.1f) "
					"frac=%.3f ent=%d (enemy=%d)\n",
					bs->client,
					bs->eye[0], bs->eye[1], bs->eye[2],
					bs->aimtarget[0], bs->aimtarget[1], bs->aimtarget[2],
					bsptrace.fraction, bsptrace.ent, attackentity );
			}
		}
		return;
	}

	//get the weapon info
	trap_BotGetWeaponInfo(bs->ws, bs->weaponnum, &wi);
	//get the start point shooting from
	VectorCopy(bs->origin, start);
	start[2] += bs->cur_ps.viewheight;
	AngleVectors(bs->viewangles, forward, right, NULL);
	start[0] += forward[0] * wi.offset[0] + right[0] * wi.offset[1];
	start[1] += forward[1] * wi.offset[0] + right[1] * wi.offset[1];
	start[2] += forward[2] * wi.offset[0] + right[2] * wi.offset[1] + wi.offset[2];
	//end point aiming at
	VectorMA(start, 1000, forward, end);
	//a little back to make sure not inside a very close enemy
	VectorMA(start, -12, forward, start);
	BotAI_Trace(&trace, start, mins, maxs, end, bs->entitynum, MASK_SHOT);
	//if the entity is a client
	if (trace.ent >= 0 && trace.ent < MAX_CLIENTS) {
		if (trace.ent != attackentity) {
			//if a teammate is hit
			if (BotSameTeam(bs, trace.ent)) {
				if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 )
					Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BLOCKED:teammate ent=%d\n", bs->client, trace.ent );
				return;
			}
		}
	}
	//if won't hit the enemy or not attacking a player (obelisk)
	if (trace.ent != attackentity || attackentity >= MAX_CLIENTS) {
		//if the projectile does radial damage
		if (wi.proj.damagetype & DAMAGETYPE_RADIAL) {
			if (trace.fraction * 1000 < wi.proj.radius) {
				points = (wi.proj.damage - 0.5 * trace.fraction * 1000) * 0.5;
				if (points > 0) {
					if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
						static int s_splashLog[MAX_CLIENTS];
						if ( ++s_splashLog[bs->client] % 10 == 1 )
							Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BLOCKED:selfsplash wpn=%d impact=%.0f radius=%.0f hit=%d enemy=%d pitch=%.1f\n",
								bs->client, bs->weaponnum, trace.fraction * 1000, wi.proj.radius,
								trace.ent, attackentity, bs->viewangles[PITCH] );
					}
					return;
				}
			}
			//FIXME: check if a teammate gets radial damage
		}
	}
	//if fire has to be release to activate weapon
	if (wi.flags & WFL_FIRERELEASED) {
		if (bs->flags & BFL_ATTACKED) {
			trap_EA_Attack(bs->client);
		}
	}
	else {
		float distSq = VectorLengthSquared(dir);
		qboolean useAlt = qfalse;

		// shotgun double-blast: use alt-fire at close range
		if ( bs->cur_ps.weapon == WP_SHOTGUN && distSq < Square(128) ) {
			useAlt = qtrue;
		}
		// machinegun: always use primary — burst alt-fire requires the button to be held
		// continuously across pmove frames, which bots cannot reliably do; primary fire
		// gives a consistent 100ms-per-shot cadence that is more effective for bots.
		// rocket launcher mortar: use alt-fire at close range to launch targets
		else if ( bs->cur_ps.weapon == WP_ROCKET_LAUNCHER && distSq < Square(300) ) {
			useAlt = qtrue;
		}
		// lightning gun chain arc: use alt-fire when 2+ enemies are clustered
		// chain arc hits primary target + arcs to a nearby secondary within 192u
		else if ( bs->cur_ps.weapon == WP_LIGHTNING_GUN && distSq < Square(LIGHTNING_RANGE) ) {
			// check if any other visible enemy is within arc range of the primary target
			int k;
			aas_entityinfo_t enemyInfo;
			vec3_t enemyOrigin;

			BotEntityInfo(attackentity, &enemyInfo);
			VectorCopy(enemyInfo.origin, enemyOrigin);

			for ( k = 0; k < level.maxclients; k++ ) {
				aas_entityinfo_t candidateInfo;
				vec3_t diff;
				float candDistSq;
				bsp_trace_t losTrace;

				if ( k == bs->client ) continue;       // skip self
				if ( k == attackentity ) continue;      // skip primary target

				BotEntityInfo(k, &candidateInfo);
				if ( !candidateInfo.valid ) continue;
				if ( EntityIsDead(&candidateInfo) ) continue;
				if ( BotSameTeam(bs, k) ) continue;

				// candidate must be within arc range of primary target
				VectorSubtract(candidateInfo.origin, enemyOrigin, diff);
				candDistSq = VectorLengthSquared(diff);
				if ( candDistSq > Square(LG_CHAIN_ARC_RANGE) ) continue;

				// LOS check: primary target to candidate
				BotAI_Trace(&losTrace, enemyOrigin, NULL, NULL,
					candidateInfo.origin, attackentity, CONTENTS_SOLID);
				if ( losTrace.ent != k ) continue;

				// found a valid arc target — use chain arc alt-fire
				useAlt = qtrue;
				break;
			}
		}

		if ( useAlt ) {
			trap_EA_Action(bs->client, ACTION_ATTACK_SEC);
		} else {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d enemy=%d wpn=%d err_p=%.1f err_y=%.1f\n",
					bs->client, attackentity, bs->weaponnum,
					AngleDifference( bs->viewangles[PITCH], bs->ideal_viewangles[PITCH] ),
					AngleDifference( bs->viewangles[YAW],   bs->ideal_viewangles[YAW]   ) );
			trap_EA_Attack(bs->client);
		}
	}
	bs->flags ^= BFL_ATTACKED;
}

/*
==================
BotMapScripts
==================
*/
void BotMapScripts(bot_state_t *bs) {
	char info[1024];
	char mapname[128];
	int i, shootbutton;
	float aim_accuracy;
	aas_entityinfo_t entinfo;
	vec3_t dir;

	trap_GetServerinfo(info, sizeof(info));

	Q_strncpyz(mapname, Info_ValueForKey( info, "mapname" ), sizeof(mapname));

	if (!Q_stricmp(mapname, "q3tourney6") || !Q_stricmp(mapname, "q3tourney6_ctf") || !Q_stricmp(mapname, "mpq3tourney6")) {
		vec3_t mins = {694, 200, 480}, maxs = {968, 472, 680};
		vec3_t buttonorg = {304, 352, 920};
		//NOTE: NEVER use the func_bobbing in q3tourney6
		bs->tfl &= ~TFL_FUNCBOB;
		//crush area is higher in mpq3tourney6
		if (!Q_stricmp(mapname, "mpq3tourney6")) {
			mins[2] += 64;
			maxs[2] += 64;
		}
		//if the bot is in the bounding box of the crush area
		if (bs->origin[0] > mins[0] && bs->origin[0] < maxs[0]) {
			if (bs->origin[1] > mins[1] && bs->origin[1] < maxs[1]) {
				if (bs->origin[2] > mins[2] && bs->origin[2] < maxs[2]) {
					return;
				}
			}
		}
		shootbutton = qfalse;
		//if an enemy is in the bounding box then shoot the button
		for (i = 0; i < level.maxclients; i++) {

			if (i == bs->client) continue;
			//
			BotEntityInfo(i, &entinfo);
			//
			if (!entinfo.valid) continue;
			//if the enemy isn't dead and the enemy isn't the bot self
			if (EntityIsDead(&entinfo) || entinfo.number == bs->entitynum) continue;
			//
			if (entinfo.origin[0] > mins[0] && entinfo.origin[0] < maxs[0]) {
				if (entinfo.origin[1] > mins[1] && entinfo.origin[1] < maxs[1]) {
					if (entinfo.origin[2] > mins[2] && entinfo.origin[2] < maxs[2]) {
						//if there's a team mate below the crusher
						if (BotSameTeam(bs, i)) {
							shootbutton = qfalse;
							break;
						}
						if ( gametype < GT_CTF || bs->enemy == i ) {
							shootbutton = qtrue;
						}
					}
				}
			}
		}
		if (shootbutton) {
			bs->flags |= BFL_IDEALVIEWSET;
			VectorSubtract(buttonorg, bs->eye, dir);
			vectoangles(dir, bs->ideal_viewangles);
			if ( bs->wiredIntelActive ) {
				aim_accuracy = WiredIntel_AttackAccuracy( bs, bs->weaponnum, 0 );
			} else {
				aim_accuracy = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_AIM_ACCURACY, 0, 1);
			}
			bs->ideal_viewangles[PITCH] += 8 * wired_rng_crandom( G_RNG_BOT( bs ) ) * (1 - aim_accuracy);
			bs->ideal_viewangles[PITCH] = AngleMod(bs->ideal_viewangles[PITCH]);
			bs->ideal_viewangles[YAW] += 8 * wired_rng_crandom( G_RNG_BOT( bs ) ) * (1 - aim_accuracy);
			bs->ideal_viewangles[YAW] = AngleMod(bs->ideal_viewangles[YAW]);
			if ( trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 )
				BotAI_Print( PRT_MESSAGE, "[AimSet/splash] client %d pitch=%.1f yaw=%.1f\n",
				             bs->client, bs->ideal_viewangles[PITCH], bs->ideal_viewangles[YAW] );
			//
			if (InFieldOfVision(bs->viewangles, 20, bs->ideal_viewangles)) {
				trap_EA_Attack(bs->client);
			}
		}
	}
}

/*
==================
BotSetMovedir
==================
*/
static vec3_t VEC_UP		= {0, -1,  0};
static vec3_t MOVEDIR_UP	= {0,  0,  1};
static vec3_t VEC_DOWN		= {0, -2,  0};
static vec3_t MOVEDIR_DOWN	= {0,  0, -1};

void BotSetMovedir(vec3_t angles, vec3_t movedir) {
	if (VectorCompare(angles, VEC_UP)) {
		VectorCopy(MOVEDIR_UP, movedir);
	}
	else if (VectorCompare(angles, VEC_DOWN)) {
		VectorCopy(MOVEDIR_DOWN, movedir);
	}
	else {
		AngleVectors(angles, movedir, NULL, NULL);
	}
}

/*
==================
BotRandomMove
==================
*/
void BotRandomMove(bot_state_t *bs, bot_moveresult_t *moveresult) {
	vec3_t dir, angles;

	angles[0] = 0;
	angles[1] = wired_rng_float01( G_RNG_BOT( bs ) ) * 360;
	angles[2] = 0;
	AngleVectors(angles, dir, NULL, NULL);

	trap_BotMoveInDirection(bs->ms, dir, 400, MOVE_WALK);

	moveresult->failure = qfalse;
	VectorCopy(dir, moveresult->movedir);
}

/*
==================
BotAIBlocked

Very basic handling of bots being blocked by other entities.
Check what kind of entity is blocking the bot and try to activate
it. If that's not an option then try to walk around or over the entity.
Before the bot ends in this part of the AI it should predict which doors to
open, which buttons to activate etc.
==================
*/
void BotAIBlocked(bot_state_t *bs, bot_moveresult_t *moveresult, int activate) {
#ifdef OBSTACLEDEBUG
	char netname[MAX_NETNAME];
#endif
	int movetype;
	vec3_t hordir, sideward, angles, up = {0, 0, 1};
	//vec3_t start, end, mins, maxs;
	aas_entityinfo_t entinfo;

	// if the bot is not blocked by anything
	if (!moveresult->blocked) {
		bs->notblocked_time = FloatTime();
		return;
	}
	// if stuck in a solid area
	if ( moveresult->type == RESULTTYPE_INSOLIDAREA ) {
		// move in a random direction in the hope to get out
		BotRandomMove(bs, moveresult);
		//
		return;
	}
	// get info for the entity that is blocking the bot
	BotEntityInfo(moveresult->blockentity, &entinfo);
#ifdef OBSTACLEDEBUG
	ClientName(bs->client, netname, sizeof(netname));
	BotAI_Print(PRT_MESSAGE, "%s: I'm blocked by model %d\n", netname, entinfo.modelindex);
#endif // OBSTACLEDEBUG
	// just some basic dynamic obstacle avoidance code
	hordir[0] = moveresult->movedir[0];
	hordir[1] = moveresult->movedir[1];
	hordir[2] = 0;
	// if no direction just take a random direction
	if (VectorNormalize(hordir) < 0.1) {
		VectorSet(angles, 0, 360 * wired_rng_float01( G_RNG_BOT( bs ) ), 0);
		AngleVectors(angles, hordir, NULL, NULL);
	}
	//
	//if (moveresult->flags & MOVERESULT_ONTOPOFOBSTACLE) movetype = MOVE_JUMP;
	//else
	movetype = MOVE_WALK;
	// if there's an obstacle at the bot's feet and head then
	// the bot might be able to crouch through
	//VectorCopy(bs->origin, start);
	//start[2] += 18;
	//VectorMA(start, 5, hordir, end);
	//VectorSet(mins, -16, -16, -24);
	//VectorSet(maxs, 16, 16, 4);
	//
	//bsptrace = AAS_Trace(start, mins, maxs, end, bs->entitynum, MASK_PLAYERSOLID);
	//if (bsptrace.fraction >= 1) movetype = MOVE_CROUCH;
	// get the sideward vector
	CrossProduct(hordir, up, sideward);
	//
	if (bs->flags & BFL_AVOIDRIGHT) VectorNegate(sideward, sideward);
	// try to crouch straight forward?
	if (movetype != MOVE_CROUCH || !trap_BotMoveInDirection(bs->ms, hordir, 400, movetype)) {
		// perform the movement
		if (!trap_BotMoveInDirection(bs->ms, sideward, 400, movetype)) {
			// flip the avoid direction flag
			bs->flags ^= BFL_AVOIDRIGHT;
			// flip the direction
			// VectorNegate(sideward, sideward);
			VectorMA(sideward, -1, hordir, sideward);
			// move in the other direction
			trap_BotMoveInDirection(bs->ms, sideward, 400, movetype);
		}
	}
	//
	if (bs->notblocked_time < FloatTime() - 0.4) {
		// just reset goals and hope the bot will go into another direction?
		// is this still needed??
		if (bs->ainode == AINode_Seek_NBG) bs->nbg_time = 0;
		else if (bs->ainode == AINode_Seek_LTG) bs->ltg_time = 0;
	}
}

/*
==================
BotAIPredictObstacles

Predict the route towards the goal and check if the bot
will be blocked by certain obstacles. When the bot has obstacles
on its path the bot should figure out if they can be removed
by activating certain entities.
==================
*/
int BotAIPredictObstacles(bot_state_t *bs, bot_goal_t *goal) {
	float navSkill = Com_Clamp(0.0f, 1.0f, WiredIntel_ProfileFieldOr(bs, WI_PROFILE_NAVIGATION, 0.5f));
	if (navSkill < 0.3f)
		return qfalse;

	// always predict when the goal changes or at regular intervals
	// eser - (4J) more aggressive recomputation — 0.5s vs stock 6s
	if (bs->predictobstacles_goalareanum == goal->areanum &&
		bs->predictobstacles_time > FloatTime() - 0.5f) {
		return qfalse;
	}
	bs->predictobstacles_goalareanum = goal->areanum;
	bs->predictobstacles_time = FloatTime();

	{
		vec3_t vel, dir, endPos, hitPos;
		float speed, lookahead;

		VectorCopy(bs->cur_ps.velocity, vel);
		speed = VectorLength(vel);
		if (speed > 10.0f) {
			VectorScale(vel, 1.0f / speed, dir);
		} else {
			VectorSubtract(goal->origin, bs->origin, dir);
			VectorNormalize(dir);
		}
		lookahead = 128.0f + navSkill * 384.0f;
		VectorMA(bs->origin, lookahead, dir, endPos);
		if (trap_Nav_Raycast(bs->origin, endPos, hitPos)) {
			return qtrue;
		}
		return qfalse;
	}
}

/*
==================
BotCheckConsoleMessages
==================
*/
void BotCheckConsoleMessages(bot_state_t *bs) {
	char botname[MAX_NETNAME], message[MAX_MESSAGE_SIZE], netname[MAX_NETNAME], *ptr;
	float chat_reply;
	int context, handle;
	bot_consolemessage_vm_t m;
	bot_match_t match;

	if ( bs->wiredIntelActive ) {
		while((handle = trap_BotNextConsoleMessage(bs->cs, &m)) != 0) {
			ptr = m.message;
			if (m.type == CMS_CHAT) {
				if (trap_BotFindMatch(m.message, &match, MTCONTEXT_REPLYCHAT)) {
					ptr = m.message + match.variables[MESSAGE].offset;
				}
				trap_UnifyWhiteSpaces(ptr);
				context = BotSynonymContext(bs);
				trap_BotReplaceSynonyms(ptr, context);

				if (trap_BotFindMatch(m.message, &match, MTCONTEXT_REPLYCHAT)) {
					wbChatCtx_t chatCtx;
					int fromClient;

					memset( &chatCtx, 0, sizeof( chatCtx ) );
					trap_BotMatchVariable(&match, NETNAME, netname, sizeof(netname));
					trap_BotMatchVariable(&match, MESSAGE, message, sizeof(message));

					fromClient = ClientFromName( netname );
					if ( fromClient >= 0 && fromClient < MAX_CLIENTS ) {
						ClientName( fromClient, chatCtx.sender, sizeof( chatCtx.sender ) );
						chatCtx.team = (m.type == CMS_CHAT && (match.subtype & ST_TEAM)) ? 1 : 0;
					}
					Q_strncpyz( chatCtx.text, message, sizeof( chatCtx.text ) );
					Q_strncpyz( chatCtx.map, BotMapTitle(), sizeof( chatCtx.map ) );

					switch ( gametype ) {
						case GT_DEATHMATCH: Q_strncpyz( chatCtx.gametype, "ffa", sizeof( chatCtx.gametype ) ); break;
						case GT_DUEL: Q_strncpyz( chatCtx.gametype, "duel", sizeof( chatCtx.gametype ) ); break;
						case GT_TDM: Q_strncpyz( chatCtx.gametype, "tdm", sizeof( chatCtx.gametype ) ); break;
						case GT_CTF: Q_strncpyz( chatCtx.gametype, "ctf", sizeof( chatCtx.gametype ) ); break;
						case GT_1FCTF: Q_strncpyz( chatCtx.gametype, "1fctf", sizeof( chatCtx.gametype ) ); break;
						default: Q_strncpyz( chatCtx.gametype, "other", sizeof( chatCtx.gametype ) ); break;
					}

					WiredIntel_Chat( bs, "message", &chatCtx );
					WiredIntel_Chat( bs, "reply", &chatCtx );
				}
			}

			trap_BotRemoveConsoleMessage(bs->cs, handle);
		}
		return;
	}

	//the name of this bot
	ClientName(bs->client, botname, sizeof(botname));
	//
	while((handle = trap_BotNextConsoleMessage(bs->cs, &m)) != 0) {
		//if the chat state is flooded with messages the bot will read them quickly
		if (trap_BotNumConsoleMessages(bs->cs) < 10) {
			//if it is a chat message the bot needs some time to read it
			if (m.type == CMS_CHAT && m.time > FloatTime() - (1 + wired_rng_float01( G_RNG_TEXT ))) break;
		}
		//
		ptr = m.message;
		//if it is a chat message then don't unify white spaces and don't
		//replace synonyms in the netname
		if (m.type == CMS_CHAT) {
			//
			if (trap_BotFindMatch(m.message, &match, MTCONTEXT_REPLYCHAT)) {
				ptr = m.message + match.variables[MESSAGE].offset;
			}
		}
		//unify the white spaces in the message
		trap_UnifyWhiteSpaces(ptr);
		//replace synonyms in the right context
		context = BotSynonymContext(bs);
		trap_BotReplaceSynonyms(ptr, context);
		//if there's no match
		if (!BotMatchMessage(bs, m.message)) {
			if (m.type == CMS_CHAT) {
				int talker = -1;
				if (trap_BotFindMatch(m.message, &match, MTCONTEXT_REPLYCHAT)) {
					trap_BotMatchVariable(&match, NETNAME, netname, sizeof(netname));
					talker = ClientOnSameTeamFromName(bs, netname);
				}
				BotDirective_ParseChatOrder(bs, talker, m.message);
			}
			//if it is a chat message
			if (m.type == CMS_CHAT && !bot_nochat.integer) {
				//
				if (!trap_BotFindMatch(m.message, &match, MTCONTEXT_REPLYCHAT)) {
					trap_BotRemoveConsoleMessage(bs->cs, handle);
					continue;
				}
				//don't use eliza chats with team messages
				if (match.subtype & ST_TEAM) {
					trap_BotRemoveConsoleMessage(bs->cs, handle);
					continue;
				}
				//
				trap_BotMatchVariable(&match, NETNAME, netname, sizeof(netname));
				trap_BotMatchVariable(&match, MESSAGE, message, sizeof(message));
				//if this is a message from the bot self
				if (bs->client == ClientFromName(netname)) {
					trap_BotRemoveConsoleMessage(bs->cs, handle);
					continue;
				}
				//unify the message
				trap_UnifyWhiteSpaces(message);
				//
				trap_Cvar_Update(&bot_testrchat);
				if (bot_testrchat.integer) {
					//
					trap_BotLibVarSet("bot_testrchat", "1");
					//if bot replies with a chat message
					if (trap_BotReplyChat(bs->cs, message, context, CONTEXT_REPLY,
															NULL, NULL,
															NULL, NULL,
															NULL, NULL,
															botname, netname)) {
						BotAI_Print(PRT_MESSAGE, "------------------------\n");
					}
					else {
						BotAI_Print(PRT_MESSAGE, "**** no valid reply ****\n");
					}
				}
				//if at a valid chat position and not chatting already and not in teamplay
				else if (bs->ainode != AINode_Stand && BotValidChatPosition(bs) && !TeamPlayIsOn()) {
					chat_reply = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_CHAT_REPLY, 0, 1);
					if (wired_rng_float01( G_RNG_TEXT ) < 1.5 / (NumBots()+1) && wired_rng_float01( G_RNG_TEXT ) < chat_reply) {
						//if bot replies with a chat message
						if (trap_BotReplyChat(bs->cs, message, context, CONTEXT_REPLY,
																NULL, NULL,
																NULL, NULL,
																NULL, NULL,
																botname, netname)) {
							//remove the console message
							trap_BotRemoveConsoleMessage(bs->cs, handle);
							bs->stand_time = FloatTime() + BotChatTime(bs);
							AIEnter_Stand(bs, "BotCheckConsoleMessages: reply chat");
							//EA_Say(bs->client, bs->cs.chatmessage);
							break;
						}
					}
				}
			}
		}
		//remove the console message
		trap_BotRemoveConsoleMessage(bs->cs, handle);
	}
}

/*
==================
BotCheckEvents
==================
*/
void BotCheckForGrenades(bot_state_t *bs, entityState_t *state) {
	// if this is not a grenade
	if (state->eType != ET_MISSILE || state->weapon != WP_GRENADE_LAUNCHER)
		return;
	// try to avoid the grenade
}

/*
==================
BotCheckForKamikazeBody
==================
*/
void BotCheckForKamikazeBody(bot_state_t *bs, entityState_t *state) {
	// if this entity is not wearing the kamikaze
	if (!(state->eFlags & EF_KAMIKAZE))
		return;
	// if this entity isn't dead
	if (!(state->eFlags & EF_DEAD))
		return;
	//remember this kamikaze body
	bs->kamikazebody = state->number;
}

/*
==================
BotCheckEvents
==================
*/
void BotCheckEvents(bot_state_t *bs, entityState_t *state) {
	int event;
	char buf[128];
	aas_entityinfo_t entinfo;

	//NOTE: this sucks, we're accessing the gentity_t directly
	//but there's no other fast way to do it right now
	if (bs->entityeventTime[state->number] == g_entities[state->number].eventTime) {
		return;
	}
	bs->entityeventTime[state->number] = g_entities[state->number].eventTime;
	//if it's an event only entity
	if (state->eType > ET_EVENTS) {
		event = (state->eType - ET_EVENTS) & ~EV_EVENT_BITS;
	}
	else {
		event = state->event & ~EV_EVENT_BITS;
	}
	//
	switch(event) {
		//client obituary event
		case EV_OBITUARY:
		{
			int target, attacker, mod;

			target = state->otherEntityNum;
			attacker = state->otherEntityNum2;
			mod = state->eventParm;
			//
			if (target == bs->client) {
				bs->botdeathtype = mod;
				bs->lastkilledby = attacker;
				//
				if (target == attacker ||
					target == ENTITYNUM_NONE ||
					target == ENTITYNUM_WORLD) bs->botsuicide = qtrue;
				else bs->botsuicide = qfalse;
				//
				bs->num_deaths++;
				bs->current_streak = 0;
			}
			//else if this client was killed by the bot
			else if (attacker == bs->client) {
				bs->enemydeathtype = mod;
				bs->lastkilledplayer = target;
				bs->killedenemy_time = FloatTime();
				//
				bs->num_kills++;
				bs->current_streak++;
				bs->last_streak_ack = bs->last_kill_time;  // prev kill time
				bs->last_kill_time = FloatTime();
			}
			else if (attacker == bs->enemy && target == attacker) {
				bs->enemysuicide = qtrue;
			}
			//
			if (gametype == GT_1FCTF) {
				//
				BotEntityInfo(target, &entinfo);
				if ( entinfo.powerups & ( 1 << PW_NEUTRALFLAG ) ) {
					if (!BotSameTeam(bs, target)) {
						bs->neutralflagstatus = 3;	//enemy dropped the flag
						bs->flagstatuschanged = qtrue;
					}
				}
			}
			break;
		}
		case EV_GLOBAL_SOUND:
		{
			if (state->eventParm < 0 || state->eventParm >= MAX_SOUNDS) {
				BotAI_Print(PRT_ERROR, "EV_GLOBAL_SOUND: eventParm (%d) out of range\n", state->eventParm);
				break;
			}
			trap_GetConfigstring(CS_SOUNDS + state->eventParm, buf, sizeof(buf));
			/*
			if (!strcmp(buf, "sound/teamplay/flagret_red.opus")) {
				//red flag is returned
				bs->redflagstatus = 0;
				bs->flagstatuschanged = qtrue;
			}
			else if (!strcmp(buf, "sound/teamplay/flagret_blu.opus")) {
				//blue flag is returned
				bs->blueflagstatus = 0;
				bs->flagstatuschanged = qtrue;
			}
			else*/
			if (!strcmp(buf, "sound/items/kamikazerespawn.opus" )) {
				//the kamikaze respawned so don't avoid it
				BotDontAvoid(bs, "Kamikaze");
			}
			else if (!strcmp(buf, "sound/items/poweruprespawn.opus")) {
				//powerup respawned... go get it
				BotGoForPowerups(bs);
			}
			break;
		}
		case EV_GLOBAL_TEAM_SOUND:
		{
			if (gametype == GT_CTF) {
				switch(state->eventParm) {
					case GTS_RED_CAPTURE:
						bs->blueflagstatus = 0;
						bs->redflagstatus = 0;
						bs->flagstatuschanged = qtrue;
						break; //see BotMatch_CTF
					case GTS_BLUE_CAPTURE:
						bs->blueflagstatus = 0;
						bs->redflagstatus = 0;
						bs->flagstatuschanged = qtrue;
						break; //see BotMatch_CTF
					case GTS_RED_RETURN:
						//blue flag is returned
						bs->blueflagstatus = 0;
						bs->flagstatuschanged = qtrue;
						break;
					case GTS_BLUE_RETURN:
						//red flag is returned
						bs->redflagstatus = 0;
						bs->flagstatuschanged = qtrue;
						break;
					case GTS_RED_TAKEN:
						//blue flag is taken
						bs->blueflagstatus = 1;
						bs->flagstatuschanged = qtrue;
						break; //see BotMatch_CTF
					case GTS_BLUE_TAKEN:
						//red flag is taken
						bs->redflagstatus = 1;
						bs->flagstatuschanged = qtrue;
						break; //see BotMatch_CTF
				}
			}
			else if (gametype == GT_1FCTF) {
				switch(state->eventParm) {
					case GTS_RED_CAPTURE:
						bs->neutralflagstatus = 0;
						bs->flagstatuschanged = qtrue;
						break;
					case GTS_BLUE_CAPTURE:
						bs->neutralflagstatus = 0;
						bs->flagstatuschanged = qtrue;
						break;
					case GTS_RED_RETURN:
						//flag has returned
						bs->neutralflagstatus = 0;
						bs->flagstatuschanged = qtrue;
						break;
					case GTS_BLUE_RETURN:
						//flag has returned
						bs->neutralflagstatus = 0;
						bs->flagstatuschanged = qtrue;
						break;
					case GTS_RED_TAKEN:
						bs->neutralflagstatus = BotTeam(bs) == TEAM_RED ? 2 : 1; //FIXME: check Team_TakeFlagSound in g_team.c
						bs->flagstatuschanged = qtrue;
						break;
					case GTS_BLUE_TAKEN:
						bs->neutralflagstatus = BotTeam(bs) == TEAM_BLUE ? 2 : 1; //FIXME: check Team_TakeFlagSound in g_team.c
						bs->flagstatuschanged = qtrue;
						break;
				}
			}
			break;
		}
		case EV_PLAYER_TELEPORT_IN:
		{
			VectorCopy(state->origin, lastteleport_origin);
			lastteleport_time = FloatTime();
			break;
		}
		case EV_GENERAL_SOUND:
		{
			//if this sound is played on the bot
			if (state->number == bs->client) {
				if (state->eventParm < 0 || state->eventParm >= MAX_SOUNDS) {
					BotAI_Print(PRT_ERROR, "EV_GENERAL_SOUND: eventParm (%d) out of range\n", state->eventParm);
					break;
				}
				//check out the sound
				trap_GetConfigstring(CS_SOUNDS + state->eventParm, buf, sizeof(buf));
				//if falling into a death pit (convention path: no longer uses *-prefixed strings)
				if (strstr(buf, "/sounds/falling.opus")) {
					//if the bot has a teleporter
					if (bs->inventory[INVENTORY_TELEPORTER] > 0) {
						//use the holdable item
						trap_EA_Use(bs->client);
					}
				}
			}
			break;
		}
		case EV_FOOTSTEP:
		case EV_FOOTSTEP_METAL:
		case EV_FOOTSPLASH:
		case EV_FOOTWADE:
		case EV_SWIM:
		case EV_FALL_SHORT:
		case EV_FALL_MEDIUM:
		case EV_FALL_FAR:
		case EV_STEP_4:
		case EV_STEP_8:
		case EV_STEP_12:
		case EV_STEP_16:
		case EV_JUMP_PAD:
		case EV_JUMP:
		case EV_TAUNT:
		case EV_WATER_TOUCH:
		case EV_WATER_LEAVE:
		case EV_WATER_UNDER:
		case EV_WATER_CLEAR:
		case EV_ITEM_PICKUP:
		case EV_GLOBAL_ITEM_PICKUP:
		case EV_NOAMMO:
		case EV_CHANGE_WEAPON:
		case EV_FIRE_WEAPON_PRI:
		case EV_FIRE_WEAPON_SEC:
			//FIXME: either add to sound queue or mark player as someone making noise
			break;
		case EV_USE_ITEM0:
		case EV_USE_ITEM1:
		case EV_USE_ITEM2:
		case EV_USE_ITEM3:
		case EV_USE_ITEM4:
		case EV_USE_ITEM5:
		case EV_USE_ITEM6:
		case EV_USE_ITEM7:
		case EV_USE_ITEM8:
		case EV_USE_ITEM9:
		case EV_USE_ITEM10:
		case EV_USE_ITEM11:
		case EV_USE_ITEM12:
		case EV_USE_ITEM13:
		case EV_USE_ITEM14:
		case EV_USE_ITEM15:
			break;
	}
}

/*
==================
BotCheckSnapshot
==================
*/
void BotCheckSnapshot(bot_state_t *bs) {
	int ent;
	entityState_t state;

	//reset kamikaze body
	bs->kamikazebody = 0;
	//
	ent = 0;
	while( ( ent = BotAI_GetSnapshotEntity( bs->client, ent, &state ) ) != -1 ) {
		//check the entity state for events
		BotCheckEvents(bs, &state);
		//check for grenades the bot should avoid
		BotCheckForGrenades(bs, &state);
		//
		//check for dead bodies with the kamikaze effect which should be gibbed
		BotCheckForKamikazeBody(bs, &state);
	}
	//check the player state for events
	BotAI_GetEntityState(bs->client, &state);
	//copy the player state events to the entity state
	state.event = bs->cur_ps.externalEvent;
	state.eventParm = bs->cur_ps.externalEventParm;
	//
	BotCheckEvents(bs, &state);
}

/*
==================
BotCheckAir
==================
*/
void BotCheckAir(bot_state_t *bs) {
	if (bs->inventory[INVENTORY_ENVIRONMENTSUIT] <= 0) {
		if (trap_PointContents(bs->eye, bs->entitynum) & (CONTENTS_WATER|CONTENTS_SLIME|CONTENTS_LAVA)) {
			return;
		}
	}
	bs->lastair_time = FloatTime();
}

/*
==================
BotAlternateRoute
==================
*/
bot_goal_t *BotAlternateRoute(bot_state_t *bs, bot_goal_t *goal) {
	int t;

	// if the bot has an alternative route goal
	if (bs->altroutegoal.areanum) {
		//
		if (bs->reachedaltroutegoal_time)
			return goal;
		// travel time towards alternative route goal
		t = BotAASTravelTimeProxy(bs->origin, bs->altroutegoal.origin);
		if (t && t < 20) {
			//BotAI_Print(PRT_MESSAGE, "reached alternate route goal\n");
			bs->reachedaltroutegoal_time = FloatTime();
		}
		memcpy(goal, &bs->altroutegoal, sizeof(bot_goal_t));
		return &bs->altroutegoal;
	}
	return goal;
}

/*
==================
BotGetAlternateRouteGoal
==================
*/
int BotGetAlternateRouteGoal(bot_state_t *bs, int base) {
	aas_altroutegoal_t *altroutegoals;
	bot_goal_t *goal;
	int numaltroutegoals, rnd;

	if (base == TEAM_RED) {
		altroutegoals = red_altroutegoals;
		numaltroutegoals = red_numaltroutegoals;
	}
	else {
		altroutegoals = blue_altroutegoals;
		numaltroutegoals = blue_numaltroutegoals;
	}
	if (!numaltroutegoals)
		return qfalse;
	rnd = (float) wired_rng_float01( G_RNG_BOT( bs ) ) * numaltroutegoals;
	if (rnd >= numaltroutegoals)
		rnd = numaltroutegoals-1;
	goal = &bs->altroutegoal;
	goal->areanum = altroutegoals[rnd].areanum;
	VectorCopy(altroutegoals[rnd].origin, goal->origin);
	VectorSet(goal->mins, -8, -8, -8);
	VectorSet(goal->maxs, 8, 8, 8);
	goal->entitynum = 0;
	goal->iteminfo = 0;
	goal->number = 0;
	goal->flags = 0;
	//
	bs->reachedaltroutegoal_time = 0;
	return qtrue;
}

/*
==================
BotSetupAlternateRouteGoals
==================
*/
static qboolean BotResolveFlagGoal( const char *classname, const char *pickupName,
									bot_goal_t *goal );

void BotSetupAlternativeRouteGoals(void) {

	if (altroutegoals_setup)
		return;
	if (gametype == GT_CTF) {
		if (!BotResolveFlagGoal("team_CTF_neutralflag", "Neutral Flag", &ctf_neutralflag))
			BotAI_Print(PRT_WARNING, "No alt routes without Neutral Flag\n");
		if (ctf_neutralflag.areanum) {
			// TODO: Recast-native alternative routes. No alternatives for now;
			// the bot falls back to its normal single optimal route.
			red_numaltroutegoals = 0;
			blue_numaltroutegoals = 0;
		}
	}
	else if (gametype == GT_1FCTF) {
		if (!BotResolveFlagGoal("team_CTF_neutralflag", "Neutral Flag", &neutralobelisk))
			BotAI_Print(PRT_WARNING, "One Flag CTF without Neutral Flag\n");
		// TODO: Recast-native alternative routes. No alternatives for now;
		// the bot falls back to its normal single optimal route.
		red_numaltroutegoals = 0;
		blue_numaltroutegoals = 0;
	}
#if FEAT_OVERLOAD
	else if (gametype == GT_OBELISK) {
		if (trap_BotGetLevelItemGoal(-1, "Neutral Obelisk", &neutralobelisk) < 0)
			BotAI_Print(PRT_WARNING, "No alt routes without Neutral Obelisk\n");
		// TODO: Recast-native alternative routes. No alternatives for now;
		// the bot falls back to its normal single optimal route.
		red_numaltroutegoals = 0;
		blue_numaltroutegoals = 0;
	}
#endif
#if FEAT_HARVESTER
	else if (gametype == GT_HARVESTER) {
		if (trap_BotGetLevelItemGoal(-1, "Neutral Obelisk", &neutralobelisk) < 0)
			BotAI_Print(PRT_WARNING, "Harvester without Neutral Obelisk\n");
		// TODO: Recast-native alternative routes. No alternatives for now;
		// the bot falls back to its normal single optimal route.
		red_numaltroutegoals = 0;
		blue_numaltroutegoals = 0;
	}
#endif
	altroutegoals_setup = qtrue;
}

/*
==================
BotTeamCallout

Issue tactical voice commands based on awareness state.
Global team cooldown: max 3 callouts per team per 5 seconds.
==================
*/
static int teamCalloutCount[TEAM_NUM_TEAMS];
static float teamCalloutReset[TEAM_NUM_TEAMS];

static void BotTeamCallout( bot_state_t *bs )
{
	int team;

	// only in team games
	if ( !g_gametypeIsTeamGame ) return;

	team = bs->cur_ps.persistant[PERS_TEAM];
	if ( team < 0 || team >= TEAM_NUM_TEAMS ) return;

	// global team cooldown
	if ( floattime > teamCalloutReset[team] ) {
		teamCalloutCount[team] = 0;
		teamCalloutReset[team] = floattime + 5.0f;
	}
	if ( teamCalloutCount[team] >= 3 ) return;

	// "enemy spotted" — when aware of an enemy not visually confirmed
	if ( bs->num_aware > 0 && !bs->aware[0].visual ) {
		trap_EA_Command( bs->client, "vsay_team enemyspot" );
		teamCalloutCount[team]++;
		return;
	}

	// "need backup" — low health + enemy nearby + teammate nearby
	if ( bs->cur_ps.stats[STAT_HEALTH] < 50 && bs->enemy >= 0 ) {
		trap_EA_Command( bs->client, "vsay_team needbackup" );
		teamCalloutCount[team]++;
		return;
	}
}

/*
==================
BotStrafeJumpCheck

Decide whether the bot strafe-jumps this think. Requirements:
  - On ground with forward momentum
  - Route ahead is straight (no tight turns)
  - Skill >= 3
  - Not in combat (bs->enemy == -1)
  - Not dodging missiles

Keeps the strafejump_* state and returns the decision in *sj;
BotStrafeJumpPerform issues it. The Q3 air acceleration physics
handle the speed gain automatically.
==================
*/
/* Set while a motion planner runs BotStrafeJumpCheck on a copy of the bot
   state inside a rollout: the SJ-* log lines and their per-client throttles
   are skipped, so a simulated think leaves no trace in the real run, and the
   distance to the next off-mesh link is read from the rollout's own nav copy. */
static qboolean s_sjSimulated;

void BotStrafeJumpSimulated( qboolean on )
{
	s_sjSimulated = on;
}

/* Which launch check refused, for a planner that weighs the hop a check would
   have refused against not hopping.  s_sjBypass is read only while simulated:
   the real bot's checks always apply. */
static int s_sjVeto;
static int s_sjBypass;
static int s_sjRealVeto[MAX_CLIENTS];
static int s_sjRealVetoTime[MAX_CLIENTS];
#define SJ_BYPASS( bit ) ( s_sjSimulated && ( s_sjBypass & ( bit ) ) )

void BotStrafeJumpBypass( int mask )
{
	s_sjBypass = mask;
}

int BotStrafeJumpLastVeto( int client, int *timeOut )
{
	if ( client < 0 || client >= MAX_CLIENTS ) return 0;
	if ( timeOut ) *timeOut = s_sjRealVetoTime[client];
	return s_sjRealVeto[client];
}

/* A strafe-jump presses forward only: the cmd's movement then follows the
   bot's ACTUAL facing, not strafejump_angles.  The view is a rate-limited
   controller that lags its target, so pressing forward while it still points
   elsewhere drives the bot sideways or backward (measured on arena1: facing vs
   route median 143 deg, backward >100 u/s on 18-28% of frames).  Only engage
   when the real view (playerState, world angles) already points along the
   strafe heading; otherwise the nav's EA_Move, which BotInputToUserCommand maps
   relative to the real view, stays in charge.  0.85 is this function's own
   route-straightness threshold. */
static qboolean BotStrafeJumpViewAligned( const bot_state_t *bs, const vec3_t angles )
{
	vec3_t a, b, fa, fb;
	VectorSet( a, 0.0f, bs->cur_ps.viewangles[YAW], 0.0f );
	VectorSet( b, 0.0f, angles[YAW], 0.0f );
	AngleVectors( a, fa, NULL, NULL );
	AngleVectors( b, fb, NULL, NULL );
	return DotProduct( fa, fb ) >= 0.85f;
}

/* A strafe-jump is a ballistic flight: once launched, the ground track is the
   velocity heading for one hop (air control turns it only slowly), about
   speed * 2 * JUMP_VELOCITY / gravity, ~210u at 310 u/s.  The route-straightness
   test compares the steer with the velocity on this frame only, so it launches
   just before a bend.  Measured on e1m1: launched 33u before a 73 deg bend at
   308 u/s, landed 60u off the walkway and walked off its edge onto the floor
   below.  Launch (or hold jump for the next hop) only while that ground track
   stays over walkable floor: every 32u along it there must be a mesh poly within
   24u across and 64u up or down.  The mesh is eroded by the agent radius and the
   bot runs inside that margin along walls, so a mesh raycast from the origin
   refuses at distance 0 (measured: 24 launches -> 1 on the same run); a poly
   search with an across tolerance above the 15u erosion does not.  The landing
   60u off the walkway, or a track over the void, finds no poly within 64u.
   No mesh (nav not ready) -> no opinion. */
static qboolean BotStrafeJumpTrackOnMesh( const bot_state_t *bs, const vec3_t flatvel, float speed )
{
	vec3_t dir, pt;
	vec3_t ext  = { 24.0f, 24.0f, 64.0f };
	float  grav = bs->cur_ps.gravity > 0 ? (float)bs->cur_ps.gravity : 800.0f;
	float  hop  = speed * ( 2.0f * JUMP_VELOCITY / grav );
	float  d;
	if ( speed <= 0.0f || !trap_Nav_IsReady() )
		return qtrue;
	/* An off-mesh link owns the move from its source on: no hop while one is in
	   transit, and none that would carry the bot past the source of the next link
	   on its corridor, where the route drops, climbs or turns.  Measured on e1m1
	   (HEAD logs, 16 lane seeds + verify + pit): the FALL link down to
	   (364 564 27) took 0.2-0.3 s with no hop near it (15 transits), 0.3-1.1 s
	   after a hop launched within one hop of its source (8) and 1.3 s with a hop
	   launched inside it (5): that hop clears the 30u drop and lands on the ledge
	   beyond at z 72.  A hop launched 158u short of the FALL source at
	   (594 652 42) with hop 216 carried the bot past it onto the z 81 level and
	   cost ~2.4 s (GD2, seed 1348).  No hop near a link was faster than the
	   links' own walk. */
	{
		const float toLink = s_sjSimulated ? BotNav_RollDistToNextLink( bs->origin )
		                                   : BotNav_RouteDistToNextLink( bs->client, bs->origin );
		if ( toLink >= 0.0f && toLink < hop && !SJ_BYPASS( SJV_LINK ) ) {
			static int s_sjLinkLog[MAX_CLIENTS];
			s_sjVeto = SJV_LINK;
			if ( !s_sjSimulated && bs->client >= 0 && bs->client < MAX_CLIENTS &&
			     level.time - s_sjLinkLog[bs->client] >= 500 ) {
				s_sjLinkLog[bs->client] = level.time;
				Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sj),
					"cl=%d SJ-LINK refuse at (%.0f %.0f %.0f) v=%.0f hop=%.0f link source %.0f ahead%s\n",
					bs->client, bs->origin[0], bs->origin[1], bs->origin[2], speed, hop, toLink,
					BotNav_InOmcTransit( bs->client ) ? " (in transit)" : "" );
			}
			return qfalse;
		}
	}
	VectorScale( flatvel, 1.0f / speed, dir );
	dir[2] = 0.0f;
	for ( d = 32.0f; ; d += 32.0f ) {
		if ( d > hop ) d = hop;
		VectorMA( bs->origin, d, dir, pt );
		if ( trap_Nav_FindNearestPoly( pt, ext ) == 0 && !SJ_BYPASS( SJV_FLOOR ) ) {
			s_sjVeto = SJV_FLOOR;
			if ( nav_botdebug.integer && !s_sjSimulated ) {
				static int s_sjRefuseLog[MAX_CLIENTS];
				if ( bs->client >= 0 && bs->client < MAX_CLIENTS &&
				     level.time - s_sjRefuseLog[bs->client] >= 500 ) {
					s_sjRefuseLog[bs->client] = level.time;
					BotAI_Print( PRT_MESSAGE,
						"[BOTNAV] cl=%d SJ-REFUSE at (%.0f %.0f %.0f) v=%.0f hop=%.0f no floor at (%.0f %.0f) after %.0f\n",
						bs->client, bs->origin[0], bs->origin[1], bs->origin[2], speed, hop,
						pt[0], pt[1], d );
				}
			}
			return qfalse;
		}
		if ( d >= hop ) break;
	}
	/* The poly search above accepts a landing up to 24u off the mesh, so a hop
	   aimed past a walkway edge passes when the edge is within reach: measured on
	   e1m1 (tour-order tpW, 42.3 s) the bot launched at 320 u/s toward the slime
	   below the lower walkway and touched down in it 108u down.  When a player
	   hull at a step above the takeoff reaches the landing unobstructed, look
	   straight down from there: slime or lava at that floor refuses the hop.
	   A hull stopped short gives no opinion: the bot then lands on whatever it
	   met (stair risers, a ledge it hops onto, a button), not at the nominal
	   landing; measured, judging the floor in front of the obstruction refused a
	   hop onto a 43u ledge across the slime on e1m1 and cost 0.65 s.  A shadow
	   over 308 launches (20 e1m1 and arena runs) found 178 with the hull clear
	   to the landing, and the fatal hop the only one of them over liquid.
	   Ground branch only: in the air this function projects the next hop from
	   the current origin, which is that hop only near touchdown; past the apex
	   it judged a landing 100u short of the real one (the slime in front of the
	   ledge above) and refused a hop the bot then made.  Not covered: a held-jump
	   relaunch into liquid, and a hop longer than the reach to the far wall at
	   the fatal site (222u, ~329 u/s; the walkway there tops out at 320). */
	if ( bs->cur_ps.groundEntityNum != ENTITYNUM_NONE ) {
		vec3_t  mins = { -15.0f, -15.0f, MINS_Z }, maxs = { 15.0f, 15.0f, 32.0f };
		vec3_t  a, b, down;
		trace_t tr;
		VectorCopy( bs->origin, a );
		a[2] += 18.0f;	/* one stair step (STEPSIZE in bg_local.h) */
		VectorMA( a, hop, dir, b );
		trap_Trace( &tr, a, mins, maxs, b, bs->entitynum, MASK_PLAYERSOLID );
		if ( !tr.startsolid && tr.fraction >= 1.0f ) {
			VectorCopy( b, down );
			down[2] -= 512.0f;
			trap_Trace( &tr, b, NULL, NULL, down, bs->entitynum, MASK_PLAYERSOLID );
			if ( !tr.startsolid && tr.fraction < 1.0f ) {
				tr.endpos[2] += 1.0f;
				if ( ( trap_PointContents( tr.endpos, bs->entitynum ) & ( CONTENTS_SLIME | CONTENTS_LAVA ) ) &&
				     !SJ_BYPASS( SJV_HAZARD ) ) {
					s_sjVeto = SJV_HAZARD;
					if ( !s_sjSimulated ) Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sj),
						"cl=%d SJ-HAZARD %s at (%.0f %.0f %.0f) v=%.0f hop=%.0f liquid under the landing at (%.0f %.0f %.0f)\n",
						bs->client, bs->cur_ps.groundEntityNum == ENTITYNUM_NONE ? "air" : "ground",
						bs->origin[0], bs->origin[1], bs->origin[2], speed, hop,
						tr.endpos[0], tr.endpos[1], tr.endpos[2] );
					return qfalse;
				}
			}
		}
	}
	return qtrue;
}

/* Headroom at a ground launch: a hop whose rising body meets a wall face that a
   walking body passes under stops dead against it.  Measured on e1m1 at the
   doorway west of door 195 (lintel at x 1023): a launch at x 1079 struck the
   lintel face and cost 1.65 s.  Sweep the player hull over the hop at ground
   level (walk) and at one stair step up (step, as the hazard check above);
   when the step hull stops more than 64u (two hull widths) short of the walk
   hull, follow the jump arc in 8 legs and refuse unless its first contact is
   a ceiling.  A shadow over 278 lane launches found three with the gap over
   64u (160-196u) and the next largest at 30u, a hop that meets a wall near
   its landing after the floor drops away; that hop pays, and refusing it lost
   time.  Of the three, the launch at x 1053 met the lintel's underside: the
   body passed under it with a ceiling bump at full speed, and refusing it cost
   0.20-0.35 s further on.  Not covered: a launch at (-150, 2317) heading north
   into an opening about one hull high struck its face (1.55 s), but swept
   chords along the arc, 8 legs or 16 ms steps alike, meet that opening's
   underside first and read a ceiling; the real body reached the face only by
   sliding up along it.  A hull already inside the opening starts solid and
   gives no opinion.
   Riser: a hop whose rising half (arc legs 1-4, before the apex) first meets a
   wall face head-on stops against it too, and Q3 movement never steps up
   while the velocity points up, so the body hangs on the face with no
   horizontal speed and re-accelerates in the air.  The walking hull steps up
   the same risers at full speed.  Measured on e1m1 (2a and HEAD logs, 16 lane
   seeds + 6 pit seeds, one row per real takeoff, progress = path length over
   0.5 s against the launch speed): first contact a rising-half wall with
   dir.n < -0.7: 23 launches, mean 0.67, 13 below 0.8, 3.9 s lost (HEAD: 36,
   0.64, 20, 6.2 s); every other contact class 0-2 below 0.8 for <= 0.22 s.
   The exit stair (x 1360, y 1100-1240): a launch at (1361 1182) stopped dead
   on the riser and stayed airborne 0.55 s; on the verify seed a held jump
   relaunched from the step after the stop and the stair cost 1.0 s.  Grazing
   contacts (dir.n >= -0.7) slide along the face and pay. */
static qboolean BotStrafeJumpHeadroom( const bot_state_t *bs, const vec3_t flatvel, float speed )
{
	vec3_t  mins = { -15.0f, -15.0f, MINS_Z }, maxs = { 15.0f, 15.0f, 32.0f };
	vec3_t  dir, a, b, p0, p1;
	vec3_t  arcN = { 0.0f, 0.0f, 0.0f };
	trace_t tr;
	float   grav, hop, stepReach, walkReach, arcF = 1.0f, arcH = 0.0f;
	int     k, arcK = 0;
	qboolean stepSolid, refuse;
	if ( speed <= 0.0f ) return qtrue;
	grav = bs->cur_ps.gravity > 0 ? (float)bs->cur_ps.gravity : 800.0f;
	hop  = speed * ( 2.0f * JUMP_VELOCITY / grav );
	VectorScale( flatvel, 1.0f / speed, dir );
	dir[2] = 0.0f;
	VectorCopy( bs->origin, a ); a[2] += 18.0f;	/* STEPSIZE */
	VectorMA( a, hop, dir, b );
	trap_Trace( &tr, a, mins, maxs, b, bs->entitynum, MASK_PLAYERSOLID );
	stepReach = tr.fraction * hop;
	stepSolid = tr.startsolid ? qtrue : qfalse;
	VectorCopy( bs->origin, a ); a[2] += 1.0f;
	VectorMA( a, hop, dir, b );
	trap_Trace( &tr, a, mins, maxs, b, bs->entitynum, MASK_PLAYERSOLID );
	walkReach = tr.fraction * hop;
	/* the jump arc in 8 legs; first contact: leg, fraction, height, normal */
	VectorCopy( bs->origin, p0 ); p0[2] += 1.0f;
	for ( k = 1; k <= 8; k++ ) {
		float d = hop * (float)k / 8.0f, t = d / speed;
		float h = JUMP_VELOCITY * t - 0.5f * grav * t * t;
		VectorMA( bs->origin, d, dir, p1 );
		p1[2] += 1.0f + h;
		trap_Trace( &tr, p0, mins, maxs, p1, bs->entitynum, MASK_PLAYERSOLID );
		if ( tr.startsolid || tr.fraction < 1.0f ) {
			arcK = k; arcF = tr.fraction; arcH = tr.endpos[2] - bs->origin[2];
			VectorCopy( tr.plane.normal, arcN );
			break;
		}
		VectorCopy( p1, p0 );
	}
	refuse = ( !stepSolid && walkReach - stepReach > 64.0f &&
	           arcK > 0 && arcN[2] > -0.7f && !SJ_BYPASS( SJV_HEADROOM ) ) ? qtrue : qfalse;
	if ( refuse ) s_sjVeto = SJV_HEADROOM;
	if ( arcK >= 1 && arcK <= 4 && fabsf( arcN[2] ) < 0.7f &&
	     dir[0] * arcN[0] + dir[1] * arcN[1] < -0.7f && !SJ_BYPASS( SJV_RISER ) ) {
		if ( !refuse ) s_sjVeto = SJV_RISER;
		refuse = qtrue;	/* riser: rising-half wall met head-on */
	}
	if ( !s_sjSimulated ) Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sj),
		"cl=%d SJ-HEADROOM %s at (%.1f %.1f %.1f) v=%.0f hop=%.0f dir=(%.2f %.2f) step=%.1f%s walk=%.1f "
		"arc=%d/8 f=%.2f h=%.1f n=(%.2f %.2f %.2f)\n",
		bs->client, refuse ? "refuse" : "ok", bs->origin[0], bs->origin[1], bs->origin[2],
		speed, hop, dir[0], dir[1], stepReach, stepSolid ? "S" : "", walkReach,
		arcK, arcF, arcH, arcN[0], arcN[1], arcN[2] );
	return refuse ? qfalse : qtrue;
}

void BotStrafeJumpCheck( bot_state_t *bs, bot_moveresult_t *moveresult, bot_strafejump_t *sj )
{
	float skill, speed, angle;
	vec3_t flatvel, moveDir, forward;
	vec3_t sjAngles;

	sj->kind  = SJ_NONE;
	sj->speed = 0.0f;
	VectorClear( sj->angles );
	sj->veto  = 0;
	s_sjVeto  = 0;
	if ( !s_sjSimulated && bs->client >= 0 && bs->client < MAX_CLIENTS ) {
		s_sjRealVeto[bs->client]     = 0;
		s_sjRealVetoTime[bs->client] = level.time;
	}
	bs->strafejump_active = qfalse;

	// must have an enemy-free context and no active dodge
	if ( bs->enemy >= 0 ) return;
	if ( bs->dodge_active ) return;

	skill = WiredIntel_EffectiveSkill( bs );
	if ( skill < 3.0f ) return;

	// ── IN AIR ──────────────────────────────────────────────────────
	// With air control, view angle IS the steering input. Just press
	// forward with the strafejump angles — no direction vector needed.
	if ( bs->cur_ps.groundEntityNum == ENTITYNUM_NONE ) {
		/* The in-air branch must still be a strafe-jump: running speed, and a heading
		 * that agrees with the route.  The view-alignment test alone is circular here —
		 * this branch writes strafejump_angles into the ideal view itself.  Measured on
		 * arena1: a bot pinned against a wall bounced in place for 14 s (each landing
		 * re-launched by the held jump before a think saw the ground, so the ground
		 * branch's speed < 200 reset never ran) pressing forward at yaw 38 while the
		 * route pointed the opposite way. */
		if ( bs->strafejump_side != 0 ) {
			vec3_t hv, rd, sf, sa;
			float  hspeed;
			VectorSet( hv, bs->cur_ps.velocity[0], bs->cur_ps.velocity[1], 0.0f );
			hspeed = VectorLength( hv );
			VectorSet( sa, 0.0f, bs->strafejump_angles[YAW], 0.0f );
			AngleVectors( sa, sf, NULL, NULL );
			VectorSet( rd, moveresult->movedir[0], moveresult->movedir[1], 0.0f );
			/* The held jump relaunches at touchdown, before a think sees the ground,
			   so the next hop's track is checked here: near touchdown, one hop from
			   the current origin is that hop. */
			if ( hspeed < 200.0f ||
			     ( VectorNormalize( rd ) > 0.1f && DotProduct( rd, sf ) < 0.5f ) ||
			     !BotStrafeJumpTrackOnMesh( bs, hv, hspeed ) ) {
				bs->strafejump_side   = 0;
				bs->strafejump_active = qfalse;
				return;
			}
		}
		if ( bs->strafejump_side != 0 && BotStrafeJumpViewAligned( bs, bs->strafejump_angles ) ) {
			bs->strafejump_active = qtrue;
			bs->strafejump_landed = qfalse;
			sj->kind = SJ_AIR;
			VectorCopy( bs->strafejump_angles, sj->angles );
		}
		return;
	}

	// ── ON GROUND ───────────────────────────────────────────────────

	VectorCopy( bs->cur_ps.velocity, flatvel );
	flatvel[2] = 0;
	speed = VectorLength( flatvel );

	if ( speed < 200.0f || !BotStrafeJumpTrackOnMesh( bs, flatvel, speed ) ) {
		bs->strafejump_side = 0;
		sj->veto = s_sjVeto;
		if ( !s_sjSimulated && bs->client >= 0 && bs->client < MAX_CLIENTS ) s_sjRealVeto[bs->client] = s_sjVeto;
		return;
	}

	// if nav has no direction this frame (reachability transition),
	// bridge the gap: keep pressing forward with last strafejump angles
	if ( VectorLength( moveresult->movedir ) < 0.1f ) {
		if ( bs->strafejump_side != 0 && BotStrafeJumpViewAligned( bs, bs->strafejump_angles ) ) {
			bs->strafejump_active = qtrue;
			sj->kind = SJ_BRIDGE;
			VectorCopy( bs->strafejump_angles, sj->angles );
		}
		return;
	}

	// check route straightness
	VectorCopy( moveresult->movedir, moveDir );
	moveDir[2] = 0;
	VectorNormalize( moveDir );
	VectorNormalize2( flatvel, forward );

	if ( DotProduct( moveDir, forward ) < 0.85f ) {
		bs->strafejump_side = 0;
		return;
	}

	// compute optimal strafejump angle (speed-dependent)
	angle = atan2f( 320.0f * 0.033f, speed ) * (180.0f / M_PI);
	if ( angle < 3.0f ) angle = 3.0f;
	if ( angle > 30.0f ) angle = 30.0f;

	// alternate sides once per landing (not every grounded frame)
	if ( bs->strafejump_side == 0 ) {
		bs->strafejump_side = 1;
		bs->strafejump_landed = qtrue;
	} else if ( !bs->strafejump_landed ) {
		bs->strafejump_side = -bs->strafejump_side;
		bs->strafejump_landed = qtrue;
	}

	// compute strafejump view angles: yaw offset from movement direction
	vectoangles( moveDir, sjAngles );
	sjAngles[YAW] += angle * bs->strafejump_side;
	sjAngles[PITCH] = 0;

	VectorCopy( sjAngles, bs->strafejump_angles );
	if ( !BotStrafeJumpViewAligned( bs, sjAngles ) ) {
		/* not facing the heading yet: the nav view target turns the bot toward
		   the route (within a few degrees of sjAngles); its EA_Move stays. */
		return;
	}
	if ( !BotStrafeJumpHeadroom( bs, flatvel, speed ) ) {
		bs->strafejump_side = 0;
		sj->veto = s_sjVeto;
		if ( !s_sjSimulated && bs->client >= 0 && bs->client < MAX_CLIENTS ) s_sjRealVeto[bs->client] = s_sjVeto;
		return;
	}
	bs->strafejump_active = qtrue;
	sj->kind  = SJ_LAUNCH;
	sj->speed = speed;
	VectorCopy( sjAngles, sj->angles );
}

/*
==================
BotStrafeJumpPerform

Issues the input BotStrafeJumpCheck decided: the hop's view target, and
forward + jump (the view angle offset supplies the strafe component).
==================
*/
void BotStrafeJumpPerform( bot_state_t *bs, const bot_strafejump_t *sj )
{
	if ( sj->kind == SJ_NONE ) return;
	VectorCopy( sj->angles, bs->ideal_viewangles );
	trap_EA_MoveForward( bs->client );
	trap_EA_Jump( bs->client );
#if FEAT_WIREDNET_OBSERVER
	if ( sj->kind == SJ_LAUNCH )
		trap_WiredNet_EmitBotEvent( bs->entitynum, "strafejump", 1, (int)sj->speed, bs->origin );
#endif
}

/*
==================
BotDeathmatchAI
==================
*/
void BotDeathmatchAI(bot_state_t *bs, float thinktime) {
	char name[144];
	char userinfo[MAX_INFO_STRING];
	char buf[MAX_INFO_STRING];
	int i;

	//if the bot has just been setup
	if (bs->setupcount > 0) {
		bs->setupcount--;
		if (bs->setupcount > 0) return;
		//set the chat name
		ClientName(bs->client, name, sizeof(name));
		trap_BotSetChatName(bs->cs, name, bs->client);
		//
		bs->lastframe_health = bs->inventory[INVENTORY_HEALTH];
		bs->lasthitcount = bs->cur_ps.persistant[PERS_HITS];
		//
		bs->setupcount = 0;
		//
		BotSetupAlternativeRouteGoals();
	}
	//no ideal view set
	bs->flags &= ~BFL_IDEALVIEWSET;
	//
	if (!BotIntermission(bs)) {
		//set the teleport time
		BotSetTeleportTime(bs);
		//update some inventory values
		BotUpdateInventory(bs);
		//check out the snapshot
		BotCheckSnapshot(bs);
		//check for air
		BotCheckAir(bs);
		//scan for incoming missiles
		BotScanMissiles(bs);
		//update entity awareness (tracks enemies via missiles, teleports, sounds)
		BotAwareUpdate(bs);
		//evaluate dodge direction if missiles are incoming
		BotDodgeMovement(bs);
		//update item respawn timing
		BotItemTimeUpdate(bs);
		//tactical team voice callouts
		BotTeamCallout(bs);

		// Turn toward a recent loud sound when we have no current enemy
		if ( bs->enemy < 0 &&
		     bs->lastsoundvolume > 0.2f &&
		     FloatTime() - bs->lastsoundtime < 3.0f ) {
			vec3_t dir;
			VectorSubtract( bs->lastsoundpos, bs->origin, dir );
			vectoangles( dir, bs->ideal_viewangles );
			bs->ideal_viewangles[PITCH] = 0;
			if ( trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 )
				BotAI_Print( PRT_MESSAGE, "[AimSet/sound] client %d pitch=%.1f yaw=%.1f\n",
				             bs->client, bs->ideal_viewangles[PITCH], bs->ideal_viewangles[YAW] );
			bs->flags |= BFL_IDEALVIEWSET;

			// Check LOS to the sound source; if blocked, mark as investigation target
			{
				trace_t losTrace;
				trap_Trace( &losTrace, bs->eye, NULL, NULL,
				            bs->lastsoundpos, bs->entitynum, MASK_OPAQUE );
				if ( losTrace.fraction < 1.0f ) {
					VectorCopy( bs->lastsoundpos, bs->investigatepos );
					bs->investigatetime = FloatTime();
				}
			}
		}
	}
	//check the console messages
	BotCheckConsoleMessages(bs);
	//if not in the intermission and not in observer mode
	if (!BotIntermission(bs) && !BotIsObserver(bs)) {
		//do team AI
		BotTeamAI(bs);
	}
	//if the bot has no ai node
	if (!bs->ainode) {
		AIEnter_Seek_LTG(bs, "BotDeathmatchAI: no ai node");
	}
	//if the bot entered the game less than 8 seconds ago
	if (!bs->entergamechat && bs->entergame_time > FloatTime() - 8) {
		if (BotChat_EnterGame(bs)) {
			if ( !bs->wiredIntelActive ) {
				bs->stand_time = FloatTime() + BotChatTime(bs);
				AIEnter_Stand(bs, "BotDeathmatchAI: chat enter game");
			}
		}
		bs->entergamechat = qtrue;
	}
	//reset the node switches from the previous frame
	BotResetNodeSwitches();
	bs->think_entry_enemy = bs->enemy;	/* BotFindEnemy: was an enemy held when this think began */
	//execute AI nodes through the composite-tree root. This landing wires a
	//pass-through root that reproduces bs->ainode's current selection
	//byte-identically (AI_TickRoot(bs) == bs->ainode(bs)); the scattered
	//in-node transitions remain the live selection mechanism.
	for (i = 0; i < MAX_NODESWITCHES; i++) {
		if (AI_TickRoot(bs)) break;
	}
	//if the bot removed itself :)
	if (!bs->inuse) return;
	//if the bot executed too many AI nodes
	if (i >= MAX_NODESWITCHES) {
		trap_BotDumpGoalStack(bs->gs);
		trap_BotDumpAvoidGoals(bs->gs);
		BotDumpNodeSwitches(bs);
		ClientName(bs->client, name, sizeof(name));
		BotAI_Print(PRT_ERROR, "%s at %1.1f switched more than %d AI nodes\n", name, FloatTime(), MAX_NODESWITCHES);
	}
	//
	if ( trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 ) {
		static float s_moveLogTime[MAX_CLIENTS];
		if ( FloatTime() - s_moveLogTime[bs->client] > 5.0f ) {
			s_moveLogTime[bs->client] = FloatTime();
			float speed = VectorLength( bs->cur_ps.velocity );
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "client=%d origin=(%.0f %.0f %.0f) speed=%.1f enemy=%d wp=%d hp=%d\n",
				bs->client,
				bs->origin[0], bs->origin[1], bs->origin[2],
				speed,
				bs->enemy,
				bs->weaponnum,
				bs->inventory[INVENTORY_HEALTH] );
		}
	}
	//
	bs->lastframe_health = bs->inventory[INVENTORY_HEALTH];
	bs->lasthitcount = bs->cur_ps.persistant[PERS_HITS];
}

/*
==================
BotSetEntityNumForGoalWithModel
==================
*/
void BotSetEntityNumForGoalWithModel(bot_goal_t *goal, int eType, char *modelname) {
	gentity_t *ent;
	int i, modelindex;
	vec3_t dir;

	modelindex = G_ModelIndex( modelname );
	ent = &g_entities[0];
	for (i = 0; i < level.num_entities; i++, ent++) {
		if ( !ent->inuse ) {
			continue;
		}
		if ( eType && ent->s.eType != eType) {
			continue;
		}
		if (ent->s.modelindex != modelindex) {
			continue;
		}
		VectorSubtract(goal->origin, ent->s.origin, dir);
		if (VectorLengthSquared(dir) < Square(10)) {
			goal->entitynum = i;
			return;
		}
	}
}

/*
==================
BotSetEntityNumForGoal
==================
*/
void BotSetEntityNumForGoal(bot_goal_t *goal, char *classname) {
	gentity_t *ent;
	vec3_t dir;

	ent = &g_entities[0];
	for (int i = 0; i < level.num_entities; i++, ent++) {
		if ( !ent->inuse ) {
			continue;
		}
		if ( Q_stricmp(ent->classname, classname) != 0 ) {
			continue;
		}
		VectorSubtract(goal->origin, ent->s.origin, dir);
		if (VectorLengthSquared(dir) < Square(10)) {
			goal->entitynum = i;
			return;
		}
	}
}

/*
==================
BotSetEntityNumForGoalWithActivator
==================
*/
void BotSetEntityNumForGoalWithActivator(bot_goal_t *goal, char *classname) {
	gentity_t *ent;
	vec3_t dir;

	ent = &g_entities[0];
	for (int i = 0; i < level.num_entities; i++, ent++) {
		if ( !ent->inuse || !ent->activator ) {
			continue;
		}
		if ( Q_stricmp(ent->activator->classname, classname) != 0 ) {
			continue;
		}
		VectorSubtract(goal->origin, ent->s.origin, dir);
		if (VectorLengthSquared(dir) < Square(10)) {
			goal->entitynum = i;
			return;
		}
	}
}

/*
==================
BotResolveFlagGoal

Fill a flag bot_goal_t from the live flag ENTITY when the botlib level-item
database cannot answer.

Why this is needed at all: under Recast (FEAT_RECAST_NAVMESH) AAS is never
loaded, so BotInitLevelItems() early-returns and the level-item database is
permanently EMPTY — see be_interface.c Export_BotLibLoadMap and be_ai_goal.c.
trap_BotGetLevelItemGoal therefore returns -1 for every flag on every map, and
ctf_redflag/ctf_blueflag/ctf_neutralflag stay zeroed. Since all the CTF/1FCTF
team-AI branches gate on `.areanum` being nonzero, bots never pursue a flag at
all. This resolves the goal from the entity instead, which also happens to be
what makes a RUNTIME-spawned flag (the 1FCTF centre-of-map fallback) usable as
a bot goal: the fallback entity carries the authored classname and is found the
same way an authored one is.

Under Recast, areanum is a Detour poly ref from BotPointAreaNum, i.e. "there is
walkable navmesh near this point" — a validity gate, not a routing key, since
BotNav_MoveToGoal steers on goal.origin alone. A flag sitting exactly on the
floor can miss the poly, so probe upward the way the WiredIntel item-seek path
does before giving up.

Returns qtrue if the goal is now usable.
==================
*/
static qboolean BotResolveFlagGoal( const char *classname, const char *pickupName,
									bot_goal_t *goal ) {
	gentity_t	*ent = NULL;
	int			area;
	vec3_t		probe;

	if (trap_BotGetLevelItemGoal(-1, pickupName, goal) >= 0 && goal->areanum) {
		return qtrue;		// botlib answered (non-Recast build)
	}

	while ((ent = G_Find(ent, FOFS(classname), classname)) != NULL) {
		if (ent->s.eFlags & EF_DROPPED_ITEM)
			continue;		// a dropped flag is transient, not the base position
		break;
	}
	if (!ent) {
		return qfalse;
	}

	area = BotPointAreaNum(ent->r.currentOrigin);
	if (area <= 0) {
		VectorCopy(ent->r.currentOrigin, probe);
		probe[2] += 24.0f;
		area = BotPointAreaNum(probe);
		if (area <= 0) {
			probe[2] = ent->r.currentOrigin[2] + 48.0f;
			area = BotPointAreaNum(probe);
		}
	}
	if (area <= 0) {
		return qfalse;		// no walkable navmesh near the flag
	}

	memset(goal, 0, sizeof(*goal));
	VectorCopy(ent->r.currentOrigin, goal->origin);
	goal->areanum   = area;
	goal->entitynum = (int)(ent - g_entities);
	goal->flags     = GFL_ITEM;
	VectorSet(goal->mins, -16, -16, -16);
	VectorSet(goal->maxs,  16,  16,  16);
	if (ent->item) {
		goal->iteminfo = (int)(ent->item - bg_itemlist);
	}
	return qtrue;
}

/*
==================
BotRefreshFlagGoals

Re-resolve the flag goals against the entities that exist NOW.

BotSetupDeathmatchAI runs once, from G_InitGame. On a cold navmesh cache the
1FCTF centre-of-map fallback flag cannot be placed that early (the mesh is
still baking), so it appears several seconds into the round — after bot setup
has already concluded there was no flag and left ctf_neutralflag zeroed, which
disables every 1FCTF bot branch for the rest of the map. Calling this when the
fallback flag finally lands repairs that, and it is a no-op when the goals were
already resolved.
==================
*/
void BotRefreshFlagGoals(void) {
	if (gametype == GT_CTF) {
		BotResolveFlagGoal("team_CTF_redflag", "Red Flag", &ctf_redflag);
		BotResolveFlagGoal("team_CTF_blueflag", "Blue Flag", &ctf_blueflag);
	}
	else if (gametype == GT_1FCTF) {
		BotResolveFlagGoal("team_CTF_neutralflag", "Neutral Flag", &ctf_neutralflag);
		BotResolveFlagGoal("team_CTF_redflag", "Red Flag", &ctf_redflag);
		BotResolveFlagGoal("team_CTF_blueflag", "Blue Flag", &ctf_blueflag);
	}
}

/*
==================
BotSetupDeathmatchAI
==================
*/
void BotSetupDeathmatchAI(void) {
	// GAME_INIT can run again without loading a fresh module.
	lastteleport_time = 0;
	VectorClear( lastteleport_origin );
	altroutegoals_setup = qfalse;
	red_numaltroutegoals = blue_numaltroutegoals = 0;
	s_sjSimulated = qfalse;
	s_sjVeto = s_sjBypass = 0;
	memset( &ctf_redflag, 0, sizeof(ctf_redflag) );
	memset( &ctf_blueflag, 0, sizeof(ctf_blueflag) );
	memset( &ctf_neutralflag, 0, sizeof(ctf_neutralflag) );
	memset( &redobelisk, 0, sizeof(redobelisk) );
	memset( &blueobelisk, 0, sizeof(blueobelisk) );
	memset( &neutralobelisk, 0, sizeof(neutralobelisk) );
	memset( teamCalloutCount, 0, sizeof(teamCalloutCount) );
	memset( teamCalloutReset, 0, sizeof(teamCalloutReset) );
	memset( s_sjRealVeto, 0, sizeof(s_sjRealVeto) );
	memset( s_sjRealVetoTime, 0, sizeof(s_sjRealVetoTime) );

	gametype = trap_Cvar_VariableIntegerValue("g_gametype");

	trap_Cvar_Register(&bot_fastchat, "bot_fastchat", "0", 0);
	trap_Cvar_Register(&bot_nochat, "bot_nochat", "0", 0);
	trap_Cvar_Register(&bot_testrchat, "bot_testrchat", "0", 0);
	trap_Cvar_Register(&g_skill, "g_skill", "3", 0);
	trap_Cvar_Register(&sv_botDirectiveTTL, "sv_botDirectiveTTL", "30000", CVAR_ARCHIVE);
	//
	if (gametype == GT_CTF) {
		if (!BotResolveFlagGoal("team_CTF_redflag", "Red Flag", &ctf_redflag))
			BotAI_Print(PRT_WARNING, "CTF without Red Flag\n");
		if (!BotResolveFlagGoal("team_CTF_blueflag", "Blue Flag", &ctf_blueflag))
			BotAI_Print(PRT_WARNING, "CTF without Blue Flag\n");
	}
	else if (gametype == GT_1FCTF) {
		if (!BotResolveFlagGoal("team_CTF_neutralflag", "Neutral Flag", &ctf_neutralflag))
			BotAI_Print(PRT_WARNING, "One Flag CTF without Neutral Flag\n");
		if (!BotResolveFlagGoal("team_CTF_redflag", "Red Flag", &ctf_redflag))
			BotAI_Print(PRT_WARNING, "One Flag CTF without Red Flag\n");
		if (!BotResolveFlagGoal("team_CTF_blueflag", "Blue Flag", &ctf_blueflag))
			BotAI_Print(PRT_WARNING, "One Flag CTF without Blue Flag\n");
	}
#if FEAT_OVERLOAD
	else if (gametype == GT_OBELISK) {
		if (trap_BotGetLevelItemGoal(-1, "Red Obelisk", &redobelisk) < 0)
			BotAI_Print(PRT_WARNING, "Overload without Red Obelisk\n");
		BotSetEntityNumForGoalWithActivator(&redobelisk, "team_redobelisk");
		if (trap_BotGetLevelItemGoal(-1, "Blue Obelisk", &blueobelisk) < 0)
			BotAI_Print(PRT_WARNING, "Overload without Blue Obelisk\n");
		BotSetEntityNumForGoalWithActivator(&blueobelisk, "team_blueobelisk");
	}
#endif
#if FEAT_HARVESTER
	else if (gametype == GT_HARVESTER) {
		if (trap_BotGetLevelItemGoal(-1, "Red Obelisk", &redobelisk) < 0)
			BotAI_Print(PRT_WARNING, "Harvester without Red Obelisk\n");
		BotSetEntityNumForGoalWithActivator(&redobelisk, "team_redobelisk");
		if (trap_BotGetLevelItemGoal(-1, "Blue Obelisk", &blueobelisk) < 0)
			BotAI_Print(PRT_WARNING, "Harvester without Blue Obelisk\n");
		BotSetEntityNumForGoalWithActivator(&blueobelisk, "team_blueobelisk");
		if (trap_BotGetLevelItemGoal(-1, "Neutral Obelisk", &neutralobelisk) < 0)
			BotAI_Print(PRT_WARNING, "Harvester without Neutral Obelisk\n");
		BotSetEntityNumForGoalWithActivator(&neutralobelisk, "team_neutralobelisk");
	}
#endif

	//initialize the waypoint heap
	BotInitWaypoints();

	//prove the composite-tree vocabulary once (out of the shipped path:
	//runs only at bot_debug >= 3; normal play uses 0/1/2). No new cvar.
	AI_CompositeSelfTestOnce();

	//prove the sequenced-goal cursor substrate (cursor walk + yield + wait-until
	//+ advance: GoTo(A) -> WaitMs -> GoTo(B)) once on scratch state — same gating
	//(bot_debug >= 3, out of the shipped path). No new cvar, never a live bot.
	WiredIntel_SequencedGoalSelfTestOnce();

	//prove the elevator-ride producer — the first live consumer of the sequenced-
	//goal substrate: classify a ride mover (format-neutral), build the board ->
	//wait-for-mover-state -> step-off sequence, and walk it gated on MOVER_POS2 —
	//once on scratch state (bot_debug >= 3, out of the shipped path). No new cvar.
	WiredIntel_RideProducerSelfTestOnce();
}

/*
==================
BotShutdownDeathmatchAI
==================
*/
void BotShutdownDeathmatchAI(void) {
	altroutegoals_setup = qfalse;
}
