// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_commitment(void) {
	wired_commitment_t order = wired_new_order(WI_BALANCED);
	wired_brain_input_t in = {0};
	in.available[WI_GOAL_ENGAGE] = 1;
	wired_decision_t d = wired_choose_goal(&in);
	wired_arbitrate(&d, &order, 0, 0, 1, 0);
	in.available[WI_GOAL_COVER] = 1;
	d = wired_choose_goal(&in);
	CHECK(!strcmp(wired_arbitrate(&d, &order, 1, 0, 1, 1), "critical-health"));
	CHECK(d.selected == WI_GOAL_COVER);
	d.selected = WI_GOAL_ESCAPE;
	d.scores[WI_GOAL_ESCAPE] = d.scores[WI_GOAL_COVER] + 1;
	wired_arbitrate(&d, &order, 2, 0, 1, 1);
	CHECK(d.selected == WI_GOAL_COVER);
	in.available[WI_GOAL_COVER] = 0;
	d = wired_choose_goal(&in);
	CHECK(!strcmp(wired_arbitrate(&d, &order, 2, 0, 1, 0), "invalidated"));
	CHECK(d.selected == WI_GOAL_ENGAGE);
	CHECK(!wired_can_divert(80, 79) && wired_can_divert(80, 81));
	CHECK(!wired_can_divert(WI_LOCKED, 120));

	gentity_t *player = wired_test_observer_player();
	wired_attack_target(player, 144);
	vec3_t start = {80, 554, 24.125}, marker = {80, 624, 24.125}, hit = {-1, 0, 0};
	gentity_t *point = G_Spawn();
	point->targetname = "commitment_post";
	G_SetOrigin(point, marker);
	for (int scenario = 0; scenario < 3; ++scenario) {
		int locked = scenario == 1;
		const char *path = locked ? "scripts/order100.script" : "scripts/order50.script";
		gentity_t *m = Script_SpawnDriven(path, start, 0, "soldier");
		CHECK(m);
		behaviorState_t *bs = m->behaviorState;
		G_RunScriptDispatcher(m);
		CHECK(bs->commitment.determination == (locked ? WI_LOCKED : WI_BALANCED));
		CHECK(m->navFollower && bs->scriptCursor == 1 && VectorCompare(m->navGoal, marker));
		bs->nextThink = level.time + 500;
		G_Damage(m, player, player, hit, NULL, m->health - 7, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
		G_RunBehavior(m);
		if (!locked) {
			CHECK(bs->reaction.mode == WI_EVADE && m->navFollower && !VectorCompare(m->navGoal, marker));
			CHECK(bs->scriptCursor == 1 && bs->scriptAccum[0] == 0);
			if (scenario == 2) G_FreeEntity(point);
			for (int tick = 0; tick < 45 && bs->reaction.mode; ++tick) wired_retreat_tick(m);
		}
		if (scenario == 2) {
			CHECK(!bs->reaction.mode && !m->navFollower && !bs->scriptAccum[0]);
			G_FreeEntity(m);
			continue;
		}
		CHECK(!bs->reaction.mode && m->navFollower && VectorCompare(m->navGoal, marker));
		CHECK(m->navSpeed == 100 && bs->scriptCursor == 1 && !bs->scriptAccum[0]);
		for (int tick = 0; tick < 60 && !bs->scriptAccum[0]; ++tick) wired_retreat_tick(m);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "TEST locked=%d pos=%.1f %.1f %.1f nav=%d cursor=%d accum=%d\n",
		        locked, m->r.currentOrigin[0], m->r.currentOrigin[1], m->r.currentOrigin[2],
		        m->navFollower, bs->scriptCursor, bs->scriptAccum[0]);
		CHECK(bs->scriptAccum[0] == 1);
		G_FreeEntity(m);
	}
	// Critical damage must cancel the wind-up before the fire frame.
	wired_attack_target(player, 144);
	gentity_t *gunner = SPAWN("targetname", "emergency", "classname", "q1_monster_army",
	                          "origin", "80 554 24.125");
	CHECK(gunner);
	behaviorState_t *gun = gunner->behaviorState;
	gun->enemy = 0;
	for (int i = 0; i < 32 && !gun->action.kind; ++i) wired_retreat_tick(gunner);
	CHECK(gun->action.kind && gun->action.kind != WIRED_ACTION_MOVE);
	int before = player->health;
	G_Damage(gunner, player, player, hit, NULL, gunner->health - 7, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
	level.time++;
	G_RunBehavior(gunner);
	CHECK(gun->action.kind == WIRED_ACTION_MOVE && (gun->state == BSTATE_TAKECOVER || gun->state == BSTATE_FLEE));
	CHECK(!gun->bbInt[BB_LAST_ATTACK] && before == player->health);
	G_FreeEntity(gunner);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS directive commitment\n");
}
