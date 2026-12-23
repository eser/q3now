// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static gentity_t *wired_test_observer_player(void) {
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
	return player;
}

void ClientEvents(gentity_t *ent, int oldEventSequence);

static void wired_test_investigation(void) {
	gentity_t *player = wired_test_observer_player();
	gentity_t *m = SPAWN("targetname", "listener", "classname", "q1_monster_army",
	                     "origin", "80 554 24.125");
	gentity_t *guard = SPAWN("targetname", "sentry", "classname", "q1_monster_army",
	                         "origin", "35 526 24.125", "spawnflags", "1");
	CHECK(m && guard);
	behaviorState_t *a = m->behaviorState, *b = guard->behaviorState;
	// Verify that E1M1 itself blocks the eye trace at the sound source.
	wired_attack_target(player, 240);
	trace_t trace;
	vec3_t eye = {80, 554, 49}, target = {240, 554, 49};
	trap_Trace(&trace, eye, NULL, NULL, target, m->s.number, MASK_SOLID);
	CHECK(trace.fraction < 1 && !trace.startsolid);
	CHECK(!Q_stricmp(g_entities[trace.entityNum].classname, "q1_func_door"));
	G_RunBehavior(m);
	G_RunBehavior(guard);
	CHECK(!a->observation.stamp && !b->observation.stamp);

	vec3_t distant = {4096, 554, 24};
	trap_WCE_EmitEvent(WCE_PLAYER_FOOTSTEP, 0, 0, distant, 0, 0, 0, NULL);
	CHECK(!a->observation.stamp && !b->observation.stamp);

	// Emit a real movement event. Neither listener sees the player move.
	playerState_t *ps = &player->client->ps;
	int seq = ps->eventSequence++;
	ps->events[seq & (MAX_PS_EVENTS - 1)] = EV_FOOTSTEP;
	ClientEvents(player, seq);
	int heard = level.time;
	wired_attack_target(player, 250);
	level.time += 100;
	G_RunBehavior(m);
	G_RunBehavior(guard);
	CHECK(a->state == BSTATE_QUERY && m->navFollower && m->navGoal[0] == 240);
	CHECK(wired_observation_source(&a->observation) == WI_OBS_SOUND && a->observation.observedAt == heard);
	CHECK(b->enemy == ENTITYNUM_NONE && !b->observation.stamp);

	// Damage bypasses the decision timer but conveys only a bearing.
	level.time += 10;
	vec3_t hit = {-1, 0, 0};
	G_Damage(guard, player, player, hit, NULL, 1, 0, MOD_MACHINEGUN);
	CHECK(b->state == BSTATE_QUERY && b->nextThink == level.time);
	CHECK(wired_observation_source(&b->observation) == WI_OBS_DAMAGE);
	CHECK(b->observation.origin[0] > 35 && b->observation.origin[0] <= 163);
	G_RunBehavior(guard);
	CHECK(b->state == BSTATE_QUERY && !b->bbInt[BB_LAST_ATTACK]);
	level.time = heard + WI_CUE_MEMORY_MS;
	G_RunBehavior(m);
	CHECK(!a->observation.stamp && !m->navFollower && a->enemy == ENTITYNUM_NONE);
	CHECK(wired_confidence(&b->observation, 0, level.time) > 0);
	level.time += 110;
	G_RunBehavior(guard);
	CHECK(!b->observation.stamp && !guard->navFollower && b->enemy == ENTITYNUM_NONE);

	trap_WCE_EmitEvent(WCE_PLAYER_ATTACK_PRIMARY, 0, 0, ps->origin, WP_MACHINEGUN, 0, 0, NULL);
	G_RunBehavior(m);
	CHECK(a->state == BSTATE_QUERY && m->navGoal[0] == 250);

	wired_attack_target(player, 185);
	level.time += 100;
	G_RunBehavior(m);
	G_RunBehavior(guard);
	CHECK(a->state == BSTATE_BATTLE && b->state == BSTATE_BATTLE);
	CHECK(wired_observation_source(&a->observation) == WI_OBS_SIGHT);
	CHECK(wired_observation_source(&b->observation) == WI_OBS_SIGHT);

	wired_attack_target(player, 250);
	level.time += 100;
	G_RunBehavior(m);
	G_RunBehavior(guard);
	CHECK(a->state == BSTATE_HUNT && b->state == BSTATE_HUNT);
	CHECK(m->navGoal[0] == 185 && guard->navGoal[0] == 185);
	G_Damage(guard, player, player, hit, NULL, 1, 0, MOD_MACHINEGUN);
	CHECK(a->state == BSTATE_HUNT && b->state == BSTATE_QUERY);
	CHECK(wired_observation_source(&b->observation) == WI_OBS_DAMAGE);
	level.time += WI_SIGHT_MEMORY_MS;
	G_RunBehavior(m);
	G_RunBehavior(guard);
	CHECK(!a->observation.stamp && !b->observation.stamp && !m->navFollower && !guard->navFollower);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS independent investigations\n");
}

static void wired_test_blackboard(void) {
	CHECK(level.maxclients == 1 && sizeof(wired_observation_t) == 20);
	gentity_t *player = wired_test_observer_player();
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
