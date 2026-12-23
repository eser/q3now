// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "g_autonomous_brain.h"

static void wired_test_goals(void) {
	CHECK(trap_Nav_IsReady());
	wired_brain_input_t in = {0};
	CHECK(wired_choose_goal(&in).selected == WI_GOAL_COUNT);
	in.available[WI_GOAL_ENGAGE] = in.available[WI_GOAL_AMBUSH] = 1;
	in.morale = 50;
	in.aggression = 100;
	for (int i = 0; i < 32; ++i) {
		wired_decision_t d = wired_choose_goal(&in);
		CHECK(d.scores[WI_GOAL_AMBUSH] == d.scores[WI_GOAL_ENGAGE]);
		CHECK(d.selected == WI_GOAL_AMBUSH && d.scores[WI_GOAL_ATTACK] == -1);
	}
	in.morale = 25;
	CHECK(wired_choose_goal(&in).selected == WI_GOAL_ENGAGE);
	in.discipline = 75;
	CHECK(wired_choose_goal(&in).selected == WI_GOAL_AMBUSH);

	gentity_t *player = wired_test_observer_player();
	vec3_t post = {8, 1520, -199.875}, threat = {-184, 1520, -199.875};
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *e = &g_entities[i];
		if (e->aiThink && Distance(e->r.currentOrigin, post) < 1) G_FreeEntity(e);
	}
	G_SetOrigin(player, threat);
	trap_LinkEntity(player);
	enum { COVER, ESCAPE, SHOT, DOG, COUNT };
	for (int scenario = 0; scenario < COUNT; ++scenario) {
		gentity_t *m = SPAWN("targetname", "choose", "classname", scenario == DOG ? "q1_monster_dog" : "q1_monster_army",
		                     "origin", "8 1520 -199.875");
		CHECK(m);
		behaviorState_t *bs = m->behaviorState;
		memset(bs->personality.base, 50, WI_TRAITS);
		bs->enemy = 0;
		wired_observe(&bs->observation, 0, WI_OBS_SIGHT, threat, level.time);
		if (scenario == COVER || scenario == ESCAPE) m->health = 8;
		bs->emotions.lastUpdate = level.time;
		if (scenario == ESCAPE) bs->emotions.morale = 15;
		G_RunBehavior(m);
		if (scenario == SHOT) {
			for (int i = 0; i < 32 && !bs->bbInt[BB_LAST_ATTACK]; ++i) wired_retreat_tick(m);
			CHECK(bs->bbInt[BB_LAST_ATTACK]);
		} else {
			CHECK(!bs->bbInt[BB_Q1_ATTACK_READY] && !bs->bbInt[BB_LAST_ATTACK]);
			CHECK(m->navFollower);
			if (scenario == DOG) CHECK(bs->state == BSTATE_BATTLE);
			else CHECK(bs->state == (scenario == COVER ? BSTATE_TAKECOVER : BSTATE_FLEE));
		}
		G_FreeEntity(m);
	}
	// Behind a closed door, only the aging memory can steer the search.
	wired_attack_target(player, 320);
	gentity_t *scout = SPAWN("targetname", "scout", "classname", "q1_monster_army",
	                         "origin", "80 554 24.125");
	CHECK(scout);
	behaviorState_t *bs = scout->behaviorState;
	bs->enemy = 0;
	vec3_t remembered = {240, 554, 24.125};
	wired_observe(&bs->observation, 0, WI_OBS_SIGHT, remembered, level.time);
	level.time += WI_SIGHT_MEMORY_MS / 2 + 100;
	bs->personality.base[WI_CURIOSITY] = 0;
	G_RunBehavior(scout);
	CHECK(bs->state == BSTATE_HUNT);
	bs->personality.base[WI_CURIOSITY] = 100;
	for (int i = 0; i < 2; ++i) {
		wired_retreat_tick(scout);
		CHECK(bs->state == BSTATE_HUNT);
	}
	wired_retreat_tick(scout);
	CHECK(bs->state == BSTATE_QUERY && VectorCompare(scout->navGoal, remembered));
	// Alternate around the 64-point chase score for two seconds.
	for (int i = 0; i < 20; ++i) {
		bs->personality.base[WI_CURIOSITY] = (i & 1) ? 75 : 69;
		wired_retreat_tick(scout);
		CHECK(bs->state == BSTATE_QUERY);
	}
	bs->personality.base[WI_CURIOSITY] = 51; // 57 vs 64, exactly the margin
	wired_retreat_tick(scout);
	CHECK(bs->state == BSTATE_HUNT);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS utility goals\n");
}
