// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_ambush(void) {
	CHECK(trap_Nav_IsReady());
	gentity_t *player = wired_test_observer_player();
	vec3_t post = {8, 1520, -199.875};
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *e = &g_entities[i];
		if (e->aiThink && Distance(e->r.currentOrigin, post) < 1) G_FreeEntity(e);
	}
	gentity_t *door = G_Spawn();
	trap_SetBrushModel(door, "*2");
	vec3_t closed = {-160, 910, -224};
	enum { CROSS, SEEN, SCRIPT, ORDER, RETARGET, TIMEOUT, HIT, CLASSIC, DOG, COUNT };
	for (int scenario = 0; scenario < COUNT; ++scenario) {
		trap_UnlinkEntity(door);
		gentity_t *m = SPAWN("targetname", "spy", "classname", scenario == DOG ? "q1_monster_dog" : "q1_monster_army",
		                     "origin", "-3 1520 -199.875", "spawnflags", scenario == CLASSIC ? "1" : "0");
		CHECK(m);
		behaviorState_t *bs = m->behaviorState;
		VectorClear(player->client->ps.viewangles);
		// Two observations, 100 ms apart. The half-second prediction is
		// y=1520. Closing the door hides the player's subsequent movement.
		vec3_t at = {200, 1508, -199.875};
		bs->enemy = 0;
		wired_observe(&bs->observation, 0, WI_OBS_SIGHT, at, level.time - 100);
		at[1] = 1510;
		G_SetOrigin(player, at);
		trap_LinkEntity(player);
		bs->bbInt[BB_Q1_ATTACK_READY] = level.time + 100;
		G_RunBehavior(m);
		CHECK(bs->state == BSTATE_BATTLE && bs->observation.origin[1] == 1510);
		G_SetOrigin(door, closed);
		trap_LinkEntity(door);
		at[1] = 1500;
		G_SetOrigin(player, at);
		trap_LinkEntity(player);
		wired_retreat_tick(m);
		if (scenario == CLASSIC) {
			CHECK(bs->state == BSTATE_HUNT);
			G_FreeEntity(m);
			continue;
		}
		CHECK(bs->state == BSTATE_STALK && m->navFollower);
		CHECK(m->s.generic1 & WIRED_CROUCH);
		CHECK((m->s.legsAnim & ~ANIM_TOGGLEBIT) == MANIM_WALK);
		CHECK(bs->observation.origin[1] == 1510);
		int started = level.time;
		if (scenario == ORDER) {
			vec3_t marker = {-40, 1520, -199.875};
			bs->scripted = qtrue;
			CHECK(Nav_StartFollower(m, marker, NAV_AGENT_PLAYER));
			level.time++;
			G_RunBehavior(m);
			CHECK(bs->state == BSTATE_HUNT && m->navFollower && VectorCompare(m->navGoal, marker));
			CHECK(!bs->action.kind);
			G_FreeEntity(m);
			continue;
		}
		if (scenario == SCRIPT) {
			bs->scripted = qtrue;
			level.time++;
			G_RunBehavior(m);
			CHECK(bs->state == BSTATE_IDLE && !m->navFollower && !bs->action.kind);
			G_FreeEntity(m);
			continue;
		}
		for (int i = 0; i < 40 && bs->state == BSTATE_STALK; ++i) {
			wired_retreat_tick(m);
			CHECK(!bs->bbInt[BB_LAST_ATTACK]);
		}
		CHECK(bs->state == BSTATE_AMBUSH && !m->navFollower);
		CHECK((m->s.legsAnim & ~ANIM_TOGGLEBIT) == MANIM_STAND);
		if (scenario == DOG) {
			CHECK(level.time - started < 1000);
			G_FreeEntity(m);
			continue;
		}
		if (scenario == TIMEOUT) {
			while (level.time - started < 6000) wired_retreat_tick(m);
			CHECK(bs->state == BSTATE_HUNT && !bs->bbInt[BB_LAST_ATTACK]);
		} else if (scenario == HIT) {
			G_Damage(m, player, player, NULL, NULL, 1, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
			CHECK(bs->state == BSTATE_QUERY && !m->navFollower);
		} else if (scenario == RETARGET) {
			bs->enemy = ENTITYNUM_NONE;
			level.time++;
			G_RunBehavior(m);
			CHECK(bs->state == BSTATE_IDLE && !bs->action.kind && !bs->observation.stamp);
		} else {
			at[1] = 1600;
			G_SetOrigin(player, at);
			trap_LinkEntity(player);
			if (scenario == SEEN) {
				player->client->ps.viewangles[YAW] = 180;
				bs->personality.base[WI_STABILITY] = 0;
				bs->personality.learned[WI_AGGRESSION] = 1 - WIRED_LEARNING_LIMIT;
			}
			wired_retreat_tick(m);
			if (scenario == CROSS) {
				CHECK(bs->state == BSTATE_EMERGE && m->navFollower);
				for (int i = 0; i < 6 && bs->state == BSTATE_EMERGE; ++i) {
					wired_retreat_tick(m);
					CHECK(!bs->bbInt[BB_LAST_ATTACK]);
				}
			}
			CHECK(bs->personality.learned[WI_AGGRESSION] == (scenario == SEEN ? -WIRED_LEARNING_LIMIT : 0));
			CHECK(bs->state == BSTATE_BATTLE && !m->navFollower);
			CHECK(!bs->bbInt[BB_LAST_ATTACK]);
			for (int i = 0; i < 50 && !bs->bbInt[BB_LAST_ATTACK]; ++i) wired_retreat_tick(m);
			CHECK(bs->bbInt[BB_LAST_ATTACK]);
		}
		G_FreeEntity(m);
	}
	G_FreeEntity(door);
	// The other room has cover but no usable firing lane through the
	// closed door. Fall back to ordinary pursuit of the last sighting.
	gentity_t *scout = SPAWN("targetname", "corner", "classname", "q1_monster_army",
	                         "origin", "128 554 24.125");
	CHECK(scout);
	wired_attack_target(player, 320);
	scout->behaviorState->enemy = 0;
	wired_observe(&scout->behaviorState->observation, 0, WI_OBS_SIGHT, player->r.currentOrigin, level.time);
	wired_retreat_tick(scout);
	CHECK(scout->behaviorState->state == BSTATE_HUNT && scout->navFollower);
	CHECK(VectorCompare(scout->navGoal, player->r.currentOrigin));
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS concealed ambush\n");
}
