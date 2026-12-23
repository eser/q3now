// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

enum { WI_TEST_VOLLEY, WI_TEST_FRIEND, WI_TEST_LEADER, WI_TEST_DOG, WI_TEST_TIGHT, WI_TEST_BLOCK };

static void wired_test_maneuver(gentity_t *player, int scenario, int *passed) {
	wired_attack_target(player, 144);
	if (scenario == WI_TEST_DOG) {
		// Isolate the wider room so its original sentries cannot block the shot.
		vec3_t post = {8, 1520, -199.875}, target = {200, 1520, -199.875};
		for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
			gentity_t *e = &g_entities[i];
			if (e->aiThink && Distance(e->r.currentOrigin, post) < 256) G_FreeEntity(e);
		}
		G_SetOrigin(player, target);
		VectorCopy(target, player->client->ps.origin);
		trap_LinkEntity(player);
	}
	gentity_t *support = SPAWN("targetname", "fire", "classname", "q1_monster_army",
	                          "origin", scenario == WI_TEST_DOG ? "-3 1520 -199.875" : "40 554 24.125", "squad", "7");
	gentity_t *leader = SPAWN("targetname", "lead", "classname", "q1_monster_army",
	                         "origin", scenario == WI_TEST_DOG ? "-48 1460 -199.875" :
	                         scenario == WI_TEST_TIGHT ? "32 472 24.125" : "35 514 24.125", "squad", "7");
	gentity_t *wing = SPAWN("targetname", "wing", "classname",
	                       scenario == WI_TEST_DOG ? "q1_monster_dog" : "q1_monster_army",
	                       "origin", scenario == WI_TEST_DOG ? "0 1600 -199.875" : "80 608 24.125", "squad", "7");
	CHECK(support && leader && wing);
	gentity_t *actors[] = {support, leader, wing};
	for (int i = 0; i < 3; ++i) {
		behaviorState_t *bs = actors[i]->behaviorState;
		bs->enemy = 0;
		bs->nextThink = level.time;
		bs->personality.base[WI_AGGRESSION] = i == 0 ? 100 : 10;
		bs->personality.base[WI_DISCIPLINE] = i == 2 ? 10 : 100;
		bs->personality.base[WI_COURAGE] = i == 2 ? 100 : 10;
		if (scenario == WI_TEST_DOG && i == 2) {
			bs->personality.base[WI_AGGRESSION] = 100;
			bs->personality.base[WI_DISCIPLINE] = 100;
			bs->personality.base[WI_COURAGE] = 0;
		}
		wired_observe(&bs->observation, 0, WI_OBS_SIGHT, player->r.currentOrigin, level.time);
	}
	for (int i = 0; i < 3; ++i) G_RunBehavior(actors[i]);
	behaviorState_t *fire = support->behaviorState;
	CHECK(fire->action.kind && fire->action.kind != WIRED_ACTION_MOVE);
	CHECK(wing->navFollower && wing->behaviorState->action.kind == WIRED_ACTION_MOVE);
	CHECK(!leader->behaviorState->action.kind);
	vec3_t goal;
	VectorCopy(wing->navGoal, goal);
	if (scenario == WI_TEST_DOG) {
		CHECK(Distance(wing->r.currentOrigin, goal) > 48);
		for (int i = 0; i < 3; ++i) G_FreeEntity(actors[i]);
		++*passed;
		return;
	}
	CHECK(goal[0] > 144 && goal[1] > 580);
	int initial = player->health;
	gentity_t *wall = NULL;
	if (scenario == WI_TEST_FRIEND) {
		// Move a real squadmate into the lane AFTER the wind-up starts.
		vec3_t between = {92, 554, 24.125};
		G_SetOrigin(leader, between);
		trap_LinkEntity(leader);
	} else if (scenario == WI_TEST_LEADER) {
		G_Damage(leader, player, player, NULL, NULL, leader->health + 1, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
		CHECK(leader->health <= 0);
	} else if (scenario >= WI_TEST_TIGHT) {
		wall = G_Spawn();
		VectorSet(wall->r.mins, -4, -20, -24);
		VectorSet(wall->r.maxs, 4, 20, 40);
		wall->r.contents = CONTENTS_SOLID;
		G_SetOrigin(wall, goal);
		trap_LinkEntity(wall);
	}
	int ticks = scenario == WI_TEST_FRIEND ? 7 : 20;
	int movingShot = 0, rallied = 0;
	for (int i = 0; i < ticks; ++i) {
		level.time += 100;
		int attacks = 0;
		for (int j = 0; j < 3; ++j) {
			if (actors[j]->health <= 0) continue;
			G_RunBehavior(actors[j]);
			int kind = actors[j]->behaviorState->action.kind;
			attacks += kind && kind != WIRED_ACTION_MOVE;
		}
		CHECK(attacks <= 1);
		if (fire->bbInt[BB_LAST_ATTACK] == level.time && wing->navFollower) movingShot = level.time;
		if (scenario >= WI_TEST_TIGHT && wing->navFollower && !VectorCompare(wing->navGoal, goal)) {
			CHECK(Distance(wing->navGoal, leader->r.currentOrigin) <= WIRED_FORMATION_DISTANCE);
			rallied = 1;
		}
	}
	if (scenario == WI_TEST_FRIEND) {
		CHECK(!fire->bbInt[BB_LAST_ATTACK] && player->health == initial);
	} else if (scenario >= WI_TEST_TIGHT) {
		CHECK(rallied && !wing->navFollower && !fire->bbInt[BB_LAST_ATTACK]);
		CHECK(Distance(wing->r.currentOrigin, leader->r.currentOrigin) <= WIRED_FORMATION_DISTANCE);
		// An obstruction that persists past regroup must not starve fire.
		for (int i = 0; i < 20; ++i) {
			level.time += 100;
			for (int j = 0; j < 3; ++j) G_RunBehavior(actors[j]);
		}
		CHECK(fire->bbInt[BB_LAST_ATTACK]);
		G_FreeEntity(wall);
	} else {
		CHECK(movingShot && wing->behaviorState->bbInt[BB_LAST_ATTACK] > movingShot);
		CHECK(!wing->navFollower && Distance(wing->r.currentOrigin, goal) <= 12);
	}
	for (int i = 0; i < 3; ++i) if (actors[i]->inuse) G_FreeEntity(actors[i]);
	++*passed;
}

static void wired_test_coordination(void) {
	gentity_t *player = wired_test_observer_player();
	int passed = 0;
	for (int i = WI_TEST_VOLLEY; i <= WI_TEST_BLOCK; ++i) {
		wired_test_maneuver(player, i, &passed);
		CHECK(passed == i + 1);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS coordinated attack\n");
}
