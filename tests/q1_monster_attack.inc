// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_attack_target(gentity_t *player, float x) {
	vec3_t at = {x, 554, 24.125};
	G_SetOrigin(player, at);
	VectorCopy(at, player->client->ps.origin);
	VectorClear(player->client->ps.velocity);
	trap_LinkEntity(player);
}

static void wired_test_monster_attacks(void) {
	gentity_t *player = &g_entities[0];
	player->inuse = player->takedamage = qtrue;
	player->client = &level.clients[0];
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;

	for (int scenario = 0; scenario < 4; scenario++) {
		wired_attack_target(player, 144);
		gentity_t *m = SPAWN("targetname", "gunner", "classname", "q1_monster_army",
		                     "origin", "80 554 24.125");
		CHECK(m);
		behaviorState_t *bs = m->behaviorState;
		bs->difficultySkill = scenario ? 5 : 3;
		bs->enemy = 0;
		int initial = player->health;
		gentity_t *wall = G_Spawn();
		VectorSet(wall->r.mins, -2, -30, -24);
		VectorSet(wall->r.maxs, 2, 30, 40);
		wall->r.contents = CONTENTS_SOLID;
		vec3_t between = {112, 554, 24.125};
		G_SetOrigin(wall, between);
		trap_LinkEntity(wall);
		G_RunBehavior(m);
		CHECK(!bs->q1Attack);
		trap_UnlinkEntity(wall);

		// A clear lane alone must not bypass the attack deadline.
		bs->bbInt[BB_Q1_ATTACK_READY] = level.time + 300;
		for (int i = 0; i < 2; i++) {
			level.time += 100;
			G_RunBehavior(m);
			CHECK(!bs->q1Attack && !bs->bbInt[BB_LAST_ATTACK]);
		}

		// Selection is probabilistic. Only the sequence after selection is fixed.
		for (int attempt = 0; attempt < 32 && !bs->q1Attack; attempt++) {
			level.time += 100;
			G_RunBehavior(m);
		}
		CHECK(bs->q1Attack && m->s.frame == 81 && !m->navFollower);
		int first = level.time;
		CHECK(bs->bbInt[BB_Q1_ATTACK_READY] >= first + 1000 && bs->bbInt[BB_Q1_ATTACK_READY] <= first + 2000);
		for (int i = 1; i <= 6; i++) {
			level.time = first + i * 100;
			if (scenario == 2 && i == 4) trap_LinkEntity(wall);
			if (scenario == 3 && i == 4) m->squad = player->squad = 7;
			G_RunBehavior(m);
			if (scenario == 3 && i == 4) {
				CHECK(!bs->q1Attack && player->health == initial);
				break;
			}
			CHECK(m->s.frame == 81 + i && m->s.time2 == 81 + i);
			if (i < 4) CHECK(player->health == initial && !bs->bbInt[BB_LAST_ATTACK]);
			if (i == 4) {
				CHECK(bs->bbInt[BB_LAST_ATTACK] == level.time && m->s.constantLight);
				CHECK(player->health == initial - (scenario == 2 ? 0 : 16));
				int hp = player->health;
				behaviorState_t saved;
				CHECK(Behavior_SaveSlot(m, &saved, sizeof(saved)));
				Behavior_ReleaseState(m);
				CHECK(Behavior_LoadSlot(m, &saved, sizeof(saved)));
				bs = m->behaviorState;
				G_RunBehavior(m);
				CHECK(bs->q1NextFrame == 5 && player->health == hp);
			}
		}
		if (scenario == 1) {
			CHECK(bs->q1Refired && !bs->q1NextFrame);
			VectorClear(player->client->ps.velocity);
			for (int i = 0; i < 9; i++) {
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == 81 + i);
			}
			CHECK(bs->q1NextFrame == 9 && player->health == initial - 32);
			CHECK(bs->bbInt[BB_LAST_ATTACK] == first + 1100);
		} else CHECK(!bs->q1Refired);
		player->squad = 0;
		G_FreeEntity(wall);
		G_FreeEntity(m);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster shotgun and refire\n");

	for (int leap = 0; leap <= 1; leap++) {
		wired_attack_target(player, leap ? 210 : 160);
		gentity_t *m = SPAWN("targetname", "hound", "classname", "q1_monster_dog",
		                     "origin", "80 554 24.125");
		CHECK(m);
		m->s.groundEntityNum = ENTITYNUM_WORLD;
		behaviorState_t *bs = m->behaviorState;
		bs->enemy = 0;
		int initial = player->health;
		G_RunBehavior(m);
		CHECK(bs->q1Attack && m->s.frame == (leap ? 60 : 0));
		if (!leap) {
			for (int i = 1; i <= 7; i++) {
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == i);
				if (i < 3) CHECK(player->health == initial);
				if (i == 3) CHECK(player->health < initial && bs->bbInt[BB_LAST_ATTACK] == level.time);
			}
			CHECK(bs->bbInt[BB_LAST_ATTACK] == level.time - 400);
		} else {
			CHECK(m->s.pos.trType == TR_STATIONARY);
			level.time += 100;
			G_RunBehavior(m);
			CHECK(m->s.frame == 61 && m->s.pos.trType == TR_GRAVITY && player->health == initial);
			CHECK(m->s.pos.trDelta[0] == 300 && m->s.pos.trDelta[2] == 200);
			for (int i = 0; i < 40 && m->s.pos.trType == TR_GRAVITY; i++) {
				level.time += 25;
				G_RunBehavior(m);
			}
			CHECK(m->s.groundEntityNum == ENTITYNUM_WORLD && !bs->q1Attack);
			CHECK(initial - player->health >= 10 && initial - player->health <= 20);
		}
		G_FreeEntity(m);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster bite and leap\n");
}
