// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "botlib/botlib.h"
#include "botlib/be_aas.h"
#include "botlib/be_ea.h"
#include "botlib/be_ai_char.h"
#include "botlib/be_ai_chat.h"
#include "botlib/be_ai_gen.h"
#include "botlib/be_ai_goal.h"
#include "botlib/be_ai_move.h"
#include "botlib/be_ai_weap.h"
#include "ai_main.h"

int BotGetLongTermGoal(bot_state_t *bs, int tfl, int retreat, bot_goal_t *goal);

static void wired_test_agent_orders(void) {
	CHECK(trap_Nav_IsReady() && level.maxclients >= 3);
	const vec3_t goal = {420, 554, 24};
	enum { BOT, COMPANION, AUTOPILOT };
	for (int role = BOT; role <= AUTOPILOT; role++) {
		gentity_t *e = &g_entities[role];
		e->client = &level.clients[role];
		e->s.number = role;
		e->inuse = qtrue;
		e->client->pers.connected = CON_CONNECTED;
		e->client->sess.sessionTeam = TEAM_FREE;
		e->health = e->client->ps.stats[STAT_HEALTH] = 100;
		if (role == AUTOPILOT) {
			CHECK(G_SetAutopilot(e, qtrue));
		} else {
			e->r.svFlags |= SVF_BOT;
			bot_settings_t settings = {0};
			Q_strncpyz(settings.characterfile, "characters/visor/main.lua", sizeof(settings.characterfile));
			settings.skill = 3;
			CHECK(BotAISetupClient(role, &settings, qfalse));
		}
		bot_state_t *bs = botstates[role];
		CHECK(bs && bs->wiredIntelActive);
		VectorSet(bs->origin, 80, 554, 24);
		floattime = 10;
		if (role == COMPANION) {
			e->squad = g_entities[BOT].squad = 7;
			BotDirective_IssueToDirect(bs, BOT, DIR_FOLLOW, BOT, NULL);
			BotDirective_FrameUpdate(bs);
			CHECK(bs->directives.action.kind == WIRED_ACTION_MOVE && bs->teammate == BOT);
			CHECK(bs->ltgtype == LTG_TEAMACCOMPANY && bs->ordered);
			level.clients[BOT].pers.connected = CON_DISCONNECTED;
			BotDirective_FrameUpdate(bs);
			CHECK(!bs->directives.action.kind && !bs->ltgtype && !bs->directives.directiveLocked);
			level.clients[BOT].pers.connected = CON_CONNECTED;
		}
		BotDirective_IssueToDirect(bs, role == COMPANION ? BOT : -1, DIR_DEFEND_AREA, -1, goal);
		BotDirective_FrameUpdate(bs);
		CHECK(bs->directives.tactical.determination == WI_LOCKED);
		CHECK(bs->directives.action.kind == WIRED_ACTION_MOVE && bs->ordered);
		bot_goal_t selected;
		CHECK(BotGetLongTermGoal(bs, 0, qfalse, &selected));
		CHECK(VectorCompare(selected.origin, goal));
		BotReceiveDirective(bs, -1, "unknown-order");
		BotDirective_IssueToDirect(bs, -1, DIR_MAX, -1, NULL);
		CHECK(bs->directives.tactical.type == DIR_DEFEND_AREA && bs->directives.action.kind);

		// The same ordering as BotAIStartFrame, including the late override.
		botSequencedGoal_t *sg = &bs->sequencedGoal;
		sg->active = qtrue;
		sg->changeTime = level.time;
		sg->sequenceId = 123;
		sg->stepCount = 1;
		sg->steps[0].type = SEQ_STEP_GOTO;
		VectorSet(sg->steps[0].point, 240, 554, 24);
		sg->steps[0].range = 16;
		WiredIntel_StepSequencedGoal(bs);
		BotDirective_FrameUpdate(bs);
		CHECK(!bs->directives.action.kind && bs->directives.directiveLocked);
		CHECK(BotGetLongTermGoal(bs, 0, qfalse, &selected));
		BotDirective_OverrideGoal(bs, &selected);
		CHECK(VectorCompare(selected.origin, sg->steps[0].point));
		CHECK(VectorCompare(bs->teamgoal.origin, sg->steps[0].point));
		VectorCopy(sg->steps[0].point, bs->origin);
		WiredIntel_StepSequencedGoal(bs);
		CHECK(!sg->active);
		BotDirective_FrameUpdate(bs);
		CHECK(bs->directives.action.kind == WIRED_ACTION_MOVE && VectorCompare(bs->teamgoal.origin, goal));
		// A replacement received during a sequence must not overwrite the
		// scripted goal. Its TTL still runs while the script is driving.
		WiredIntel_SequencedGoalReset(sg);
		sg->active = qtrue;
		sg->changeTime = level.time;
		sg->sequenceId = 124;
		sg->stepCount = 1;
		sg->steps[0].type = SEQ_STEP_GOTO;
		VectorSet(sg->steps[0].point, 80, 554, 24);
		sg->steps[0].range = 16;
		WiredIntel_StepSequencedGoal(bs);
		BotDirective_FrameUpdate(bs);
		BotDirective_IssueToDirect(bs, -1, DIR_CAMP_SPOT, -1, goal);
		floattime = bs->directives.tactical.expire_time + 1;
		BotDirective_FrameUpdate(bs);
		CHECK(!bs->directives.action.kind && bs->directives.directiveLocked);
		CHECK(VectorCompare(bs->teamgoal.origin, sg->steps[0].point));
		VectorCopy(sg->steps[0].point, bs->origin);
		WiredIntel_StepSequencedGoal(bs);
		BotDirective_FrameUpdate(bs);
		CHECK(!sg->active && !bs->ordered && !bs->ltgtype && !bs->directives.directiveLocked);
		BotDirective_IssueToDirect(bs, -1, DIR_DEFEND_AREA, -1, goal);
		BotDirective_FrameUpdate(bs);
		BotDirective_OnDeath(bs);
		bs->cur_ps.pm_type = PM_DEAD;
		BotDirective_FrameUpdate(bs);
		CHECK(!bs->directives.action.kind && !bs->ordered);
		bs->cur_ps.pm_type = PM_NORMAL;
		BotDirective_FrameUpdate(bs);
		CHECK(bs->directives.action.kind == WIRED_ACTION_MOVE);
		floattime = bs->directives.tactical.expire_time + 1;
		BotDirective_FrameUpdate(bs);
		CHECK(!bs->directives.action.kind && !bs->ltgtype && !bs->directives.directiveLocked);
		BotDirective_IssueToDirect(bs, -1, DIR_CAMP_SPOT, -1, goal);
		BotDirective_FrameUpdate(bs);
		CHECK(bs->directives.action.kind == WIRED_ACTION_MOVE);
		BotReceiveDirective(bs, -1, "roam");
		BotDirective_FrameUpdate(bs);
		CHECK(!bs->directives.directiveLocked && !bs->ltgtype && !bs->ordered);
		BotDirective_ClearAll(bs);
		CHECK(!bs->directives.action.kind && !bs->ltgtype && !bs->ordered);
		if (role == AUTOPILOT) CHECK(G_SetAutopilot(e, qfalse));
		else BotAIShutdownClient(role, qfalse);
	}
	// Same move/cancel cycle on the non-client provider. A script
	// interrupts pursuit; when released, the FSM evaluates the live target.
	gentity_t *dog = SPAWN("targetname", "pursuer", "classname", "q1_monster_dog",
	                       "origin", "80 554 24.125");
	CHECK(dog);
	gentity_t *target = &g_entities[AUTOPILOT];
	wired_attack_target(target, 220);
	behaviorState_t *state = dog->behaviorState;
	state->enemy = AUTOPILOT;
	state->bbInt[BB_Q1_ATTACK_READY] = level.time + 1000;
	state->state = BSTATE_BATTLE;
	level.time += 100;
	G_RunBehavior(dog);
	CHECK(state->action.kind == WIRED_ACTION_MOVE && dog->navFollower);
	state->scripted = qtrue;
	level.time += 25;
	G_RunBehavior(dog);
	CHECK(!state->action.kind && !dog->navFollower);
	wired_attack_target(target, 200);
	state->scripted = qfalse;
	level.time += 100;
	G_RunBehavior(dog);
	CHECK(state->action.kind == WIRED_ACTION_MOVE && dog->navFollower);
	CHECK(dog->navGoal[0] == 200);
	dog->squad = target->squad = 12;
	level.time += 25;
	G_RunBehavior(dog);
	CHECK(!dog->navFollower && !state->action.kind);
	G_FreeEntity(dog);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS agent orders\n");
}
