// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_blackboard(void) {
	CHECK(level.maxclients == 1 && sizeof(wired_observation_t) == 20);
	g_cheats.integer = 1;
	gentity_t *player = &g_entities[0];
	player->inuse = player->takedamage = qtrue;
	player->client = &level.clients[0];
	player->client->pers.localClient = qtrue;
	player->client->pers.connected = CON_CONNECTED;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	wired_attack_target(player, 210);
	gentity_t *m = SPAWN("targetname", "observer", "classname", "q1_monster_army",
	                     "origin", "80 554 24.125");
	CHECK(m);
	behaviorState_t *bs = m->behaviorState;
	bs->enemy = 0;
	bs->bbInt[BB_Q1_ATTACK_READY] = level.time + 10000;
	G_RunBehavior(m);
	int seen = level.time;
	CHECK(wired_observation_source(&bs->observation) == WI_OBS_SIGHT);
	CHECK(wired_confidence(&bs->observation, 0, seen) == 1);
	CHECK(bs->observation.origin[0] == 210);
	gentity_t *wall = G_Spawn();
	VectorSet(wall->r.mins, -4, -80, -64);
	VectorSet(wall->r.maxs, 4, 80, 120);
	wall->r.contents = CONTENTS_SOLID;
	vec3_t between = {150, 554, 24};
	G_SetOrigin(wall, between);
	trap_LinkEntity(wall);
	wired_attack_target(player, 240);
	level.time += 100;
	G_RunBehavior(m);
	CHECK(bs->state == BSTATE_HUNT && bs->observation.observedAt == seen && m->navGoal[0] == 210);
	int saved = level.time;
	CHECK(G_Save_Command("savecampaign"));
	for (int run = 0; run < 2; ++run) {
		if (run) {
			trap_Cvar_Set("g_resumeCampaign", "e1m1");
			CHECK(wired_resume_campaign(0) == saved);
			bs = m->behaviorState;
		}
		wired_attack_target(player, 250);
		level.time = seen + WI_SIGHT_MEMORY_MS / 2;
		G_RunBehavior(m);
		CHECK(wired_confidence(&bs->observation, 0, level.time) == 0.5f);
		CHECK(bs->state == BSTATE_HUNT && m->navGoal[0] == 210);
		level.time = seen + WI_SIGHT_MEMORY_MS;
		G_RunBehavior(m);
		CHECK(!bs->observation.stamp && bs->enemy == ENTITYNUM_NONE && !m->navFollower);
	}

	// A stale snapshot cannot authorize pursuit of another occupant.
	trap_Cvar_Set("g_resumeCampaign", "e1m1");
	CHECK(wired_resume_campaign(0) == saved);
	bs = m->behaviorState;
	CHECK(wired_confidence(&bs->observation, 0, level.time) > 0);
	G_InitGentity(player);
	level.time++;
	G_RunBehavior(m);
	CHECK(bs->enemy == ENTITYNUM_NONE && !bs->observation.stamp && !m->navFollower);

	static bot_state_t bot;
	bot.enemy = 0;
	Belief_RecordThreat(&bot, 0, vec3_origin, 1);
	CHECK(Belief_LastThreat(&bot));
	CHECK(VectorCompare(Belief_LastThreat(&bot)->observation.origin, vec3_origin));
	level.time += WI_SIGHT_MEMORY_MS;
	CHECK(!Belief_LastThreat(&bot));
	Belief_RecordThreat(&bot, 0, vec3_origin, 1);
	G_InitGentity(player);
	CHECK(!Belief_LastThreat(&bot));
	wired_observation_t cue = {0};
	wired_observe(&cue, 0, WI_OBS_SOUND, vec3_origin, 0);
	CHECK(wired_confidence(&cue, 0, 0) == 0.5f && !wired_confidence(&cue, 0, -1));
	CHECK(!wired_confidence(&cue, 0, WI_CUE_MEMORY_MS));
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS blackboard memory\n");
}
