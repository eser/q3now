// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_injure(gentity_t *actor, gentity_t *player) {
	behaviorState_t *bs = actor->behaviorState;
	bs->enemy = 0;
	bs->nextThink = level.time;
	wired_observe(&bs->observation, 0, WI_OBS_SIGHT, player->r.currentOrigin, level.time);
	G_Damage(actor, player, player, NULL, NULL, actor->health - 7, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
	G_RunBehavior(actor);
}

static void wired_retreat_tick(gentity_t *actor) {
	level.time += 100;
	G_RunBehavior(actor);
}

static void wired_test_retreat(void) {
	CHECK(trap_Nav_IsReady());
	gentity_t *player = wired_test_observer_player();
	wired_attack_target(player, 320);
	gentity_t *m = SPAWN("targetname", "retreat", "classname", "q1_monster_army",
	                     "origin", "80 554 24.125");
	CHECK(m);
	wired_injure(m, player);
	for (int room = 0; room < 2; room++) {
		behaviorState_t *bs = m->behaviorState;
		CHECK(bs->state == BSTATE_TAKECOVER && m->navFollower);
		if (room) CHECK(bs->observation.observedAt == level.time && bs->bbInt[BB_LAST_ATTACK] == 0);
		vec3_t goal;
		VectorCopy(m->navGoal, goal);
		for (int i = 0; i < 40 && m->navFollower; ++i) {
			wired_retreat_tick(m);
			CHECK(m->health == 7 && !bs->bbInt[BB_LAST_ATTACK]);
		}
		CHECK(!m->navFollower && Distance(m->r.currentOrigin, goal) <= 12);
		vec3_t eye, end;
		trace_t tr;
		VectorCopy(m->r.currentOrigin, eye);
		VectorCopy(player->r.currentOrigin, end);
		eye[2] += 25;
		end[2] += 25;
		trap_Trace(&tr, eye, NULL, NULL, end, m->s.number, MASK_SOLID);
		CHECK(!tr.startsolid && tr.fraction < 1);
		if (room) {
			// A hit while holding cover restarts the recovery delay.
			for (int i = 0; i < 8; ++i) wired_retreat_tick(m);
			G_Damage(m, player, player, NULL, NULL, 1, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
			for (int i = 0; i < 10; ++i) wired_retreat_tick(m);
			CHECK(m->health == 6 && bs->state == BSTATE_TAKECOVER);
			wired_retreat_tick(m);
			wired_retreat_tick(m);
			CHECK(m->health == 12);
		} else {
			for (int i = 0; i < 10; ++i) wired_retreat_tick(m);
			CHECK(m->health == 10);
		}
		CHECK(bs->state == BSTATE_HUNT);
		G_FreeEntity(m);
		if (room) break;
		// Clear the original occupant of the second room in this isolated map.
		vec3_t post = {8, 1520, -199.875}, threat = {-184, 1520, -199.875};
		for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
			gentity_t *e = &g_entities[i];
			if (e->aiThink && Distance(e->r.currentOrigin, post) < 1) G_FreeEntity(e);
		}
		G_SetOrigin(player, threat);
		trap_LinkEntity(player);
		m = SPAWN("targetname", "retreat2", "classname", "q1_monster_army",
		          "origin", "8 1520 -199.875");
		CHECK(m);
		vec3_t origin = {8, 1520, -174.875}, target = {-184, 1520, -174.875};
		trap_Trace(&tr, origin, NULL, NULL, target, m->s.number, MASK_SOLID);
		CHECK(!tr.startsolid && tr.fraction == 1);
		wired_injure(m, player);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS cover in two rooms\n");

	vec3_t open = {200, 1520, -199.875};
	G_SetOrigin(player, open);
	trap_LinkEntity(player);
	for (int close = 0; close < 2; ++close) {
		m = SPAWN("targetname", close ? "door" : "escape", "classname", "q1_monster_army",
		          "origin", "8 1520 -199.875");
		CHECK(m);
		behaviorState_t *bs = m->behaviorState;
		float start = Distance(m->r.currentOrigin, open);
		wired_injure(m, player);
		CHECK(bs->state == BSTATE_FLEE && m->navFollower);
		vec3_t original;
		VectorCopy(m->navGoal, original);
		gentity_t *door = NULL;
		if (close) {
			// Move a copy of the E1M1 door brush across the committed path.
			door = G_Spawn();
			trap_SetBrushModel(door, "*2");
			vec3_t at = {-322, 977, -224};
			G_SetOrigin(door, at);
			trap_LinkEntity(door);
			trace_t hit;
			trap_Trace(&hit, m->r.currentOrigin, m->r.mins, m->r.maxs, original, m->s.number, MASK_PLAYERSOLID);
			CHECK(hit.entityNum == door->s.number && !hit.startsolid);
			for (int i = 0; i < 4; ++i) wired_retreat_tick(m);
			CHECK(m->navFollower && !VectorCompare(m->navGoal, original));
			CHECK(bs->state == BSTATE_TAKECOVER || bs->state == BSTATE_FLEE);
		}
		for (int i = 0; i < 40 && m->navFollower; ++i) wired_retreat_tick(m);
		CHECK(!m->navFollower && m->health == 7 && !bs->bbInt[BB_LAST_ATTACK]);
		CHECK(Distance(m->r.currentOrigin, open) > start + 60);
		CHECK(Distance(m->r.currentOrigin, m->navGoal) <= 12);
		if (door) G_FreeEntity(door);
		G_FreeEntity(m);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS escape and door replan\n");

	wired_attack_target(player, 80);
	m = SPAWN("targetname", "trapped", "classname", "q1_monster_army",
	          "origin", "128 554 24.125");
	CHECK(m);
	wired_injure(m, player);
	for (int i = 0; i < 100; ++i) {
		CHECK(m->behaviorState->state == BSTATE_BATTLE && !m->navFollower);
		wired_retreat_tick(m);
	}
	CHECK(m->health == 7 && m->behaviorState->bbInt[BB_LAST_ATTACK]);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS dead end recovery\n");
}
