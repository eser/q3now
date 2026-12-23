// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

void G_RunFrame(int levelTime);

// Independent E1M1 run. Force all 23 actors to pursue the same stationary
// target. Count intersections outside the timed server frame.
static void wired_test_monster_stress(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = qtrue;
	player->health = player->client->ps.stats[STAT_HEALTH] = 100;
	player->client->sess.sessionTeam = TEAM_FREE;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	player->r.contents = CONTENTS_BODY;
	vec3_t target = {185, 526, 24.125};
	G_SetOrigin(player, target);
	VectorCopy(target, player->client->ps.origin);
	trap_LinkEntity(player);
	static vec3_t before[MAX_GENTITIES];
	int agents = 0, overlaps = 0, elapsed = 0, moves = 0, checks = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
		gentity_t *m = &g_entities[i];
		if (!m->inuse || !m->aiThink) continue;
		VectorCopy(m->r.currentOrigin, before[i]);
		m->behaviorState->enemy = 0;
		m->behaviorState->state = BSTATE_HUNT;
		m->behaviorState->stateEntered = level.time;
		Nav_StartFollower(m, target, 0);
		agents++;
	}
	for (int frame = 0; frame < 1200; frame++) {
		// This is a forced pursuit benchmark. Broadcast the stationary
		// waypoint explicitly rather than granting sight through walls.
		if (frame % 40 == 0) {
			for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
				gentity_t *m = &g_entities[i];
				if (m->inuse && m->aiThink)
					wired_observe(&m->behaviorState->observation, 0, WI_OBS_ALERT, target, level.time);
			}
		}
		int t = trap_Milliseconds();
		G_RunFrame(level.time + 25);
		elapsed += trap_Milliseconds() - t;
		for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
			gentity_t *m = &g_entities[i];
			if (!m->inuse || !m->aiThink) continue;
			trace_t tr;
			trap_Trace(&tr, m->r.currentOrigin, m->r.mins, m->r.maxs, m->r.currentOrigin, i, MASK_PLAYERSOLID);
			if (tr.startsolid || tr.allsolid) overlaps++;
			if (m->s.pos.trType == TR_LINEAR_STOP && VectorLengthSquared(m->s.pos.trDelta) > 0) moves++;
			checks++;
		}
	}
	int displaced = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
		gentity_t *m = &g_entities[i];
		if (m->inuse && m->aiThink && Distance(before[i], m->r.currentOrigin) > 32) displaced++;
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "MEASURE agents %d checks %d moving %d overlaps %d ms %d nav %d\n",
	        agents, checks, moves, overlaps, elapsed, trap_Nav_IsReady());
	CHECK(agents == 23 && displaced == agents && checks == 1200 * agents);
	CHECK(moves > 0 && !overlaps);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster stress\n");
}

static void wired_test_monster_routes(void) {
	CHECK(trap_Nav_IsReady());
	int special = 0, routes = 0;
	vec3_t destination = {185, 526, 24.125};
	for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
		gentity_t *m = &g_entities[i];
		if (!m->inuse || !m->aiThink) continue;
		navPath_t path, repeat;
		int normal = trap_Nav_FindPathRaw(m->r.currentOrigin, destination, NAV_AGENT_PLAYER, &path);
		for (int k = 0; k < path.count; k++)
			if (path.traversalMode[k] == NAV_TM_CLIMB || path.traversalMode[k] == NAV_TM_RIDE) special++;
		trap_Nav_FindPathRaw(m->r.currentOrigin, destination, NAV_AGENT_PLAYER | NAV_QUERY_WALK_ONLY, &repeat);
		for (int k = 0; k < repeat.count; k++)
			CHECK(repeat.traversalMode[k] == NAV_TM_NONE || repeat.traversalMode[k] == NAV_TM_WALK);
		if (repeat.count > 1) routes++;
		CHECK(normal == trap_Nav_FindPathRaw(m->r.currentOrigin, destination, NAV_AGENT_PLAYER, &repeat));
		CHECK(!memcmp(path.polyrefs, repeat.polyrefs, path.count * sizeof(path.polyrefs[0])));
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "TEST walker routes %d special links on player routes %d\n", routes, special);
	CHECK(special && routes);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS walker routes\n");
}

static void wired_test_monster_steps(void) {
	vec3_t goal = {185, 526, 24.125};
	int start = level.time;
	for (int dog = 0; dog < 2; dog++) {
		gentity_t *m = SPAWN("targetname", "walker", "classname", dog ? "q1_monster_dog" : "q1_monster_army",
		                     "origin", "80 554 24.125");
		CHECK(m && Nav_StartFollower(m, goal, NAV_AGENT_PLAYER));
		m->behaviorState->state = BSTATE_BATTLE;
		m->behaviorState->nextThink = start + 5000;
		int first = dog ? 48 : 73;
		int stride = dog ? 16 : 11;
		vec3_t origin;
		VectorCopy(m->r.currentOrigin, origin);
		G_RunBehavior(m);
		CHECK(m->s.frame == first && m->s.time2 == first + (dog ? 12 : 8));
		CHECK(m->s.pos.trType == TR_LINEAR_STOP && m->s.pos.trDuration == 100);
		CHECK(fabs(VectorLength(m->s.pos.trDelta) - stride * 10) < 0.01);
		level.time += 50;
		G_RunBehavior(m);
		CHECK(fabs(Distance(m->r.currentOrigin, origin) - 0.5f * stride) < 0.01);
		level.time += 50;
		G_RunBehavior(m);
		CHECK(m->s.frame == first + 1 && m->s.time2 == first + 1);
		CHECK(fabs(Distance(m->r.currentOrigin, origin) - stride) < 0.01);
		CHECK(fabs(VectorLength(m->s.pos.trDelta) - (dog ? 320 : 150)) < 0.01);

		// A body enters after the next frame was planned. Do not tunnel
		// through it or snap back to an earlier leg on cancellation.
		gentity_t *block = G_Spawn();
		vec3_t ahead;
		VectorCopy(m->r.currentOrigin, origin);
		VectorCopy(origin, ahead);
		ahead[0] += m->r.maxs[0] + 5;
		VectorSet(block->r.mins, -1, -24, -20);
		VectorSet(block->r.maxs, 1, 24, 40);
		block->r.contents = CONTENTS_BODY;
		G_SetOrigin(block, ahead);
		trap_LinkEntity(block);
		level.time += 50;
		G_RunBehavior(m);
		vec3_t snapshot;
		BG_EvaluateTrajectory(&m->s.pos, level.time + 100, snapshot);
		CHECK(VectorCompare(snapshot, m->r.currentOrigin));
		CHECK(m->s.pos.trType == TR_STATIONARY && m->r.currentOrigin[0] == origin[0] &&
		      m->r.currentOrigin[1] == origin[1] && fabs(m->r.currentOrigin[2] - origin[2]) < 0.25f);
		G_FreeEntity(block);
		G_FreeEntity(m);
		level.time = start;
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster steps\n");
}

// Synthetic solid mover on the E1M1 floor. A 12-unit step is legal in both
// directions. The same footprint at 32 units must stop ascent and descent.
static void wired_test_monster_stairs(void) {
	int start = level.time;
	for (int high = 0; high <= 1; high++) {
		for (int descending = 0; descending <= 1; descending++) {
			gentity_t *step = G_Spawn();
			int height = high ? 32 : 12;
			vec3_t base = {100, 554, 0};
			VectorSet(step->r.mins, 0, -40, -1);
			VectorSet(step->r.maxs, 80, 40, height);
			step->r.contents = CONTENTS_SOLID;
			step->s.eType = ET_MOVER;
			G_SetOrigin(step, base);
			trap_LinkEntity(step);
			gentity_t *m = SPAWN("targetname", "stairs", "classname", "q1_monster_army",
			                     "origin", "80 554 24.125");
			CHECK(m);
			vec3_t goal = {160, 554, 24.125};
			if (descending) {
				vec3_t top = {120, 554, 24.125f + height};
				G_SetOrigin(m, top);
				trap_LinkEntity(m);
				goal[0] = 60;
			}
			CHECK(Nav_StartFollower(m, goal, NAV_AGENT_PLAYER));
			m->behaviorState->state = BSTATE_BATTLE;
			m->behaviorState->nextThink = start + 5000;
			vec3_t before, mins, maxs;
			VectorCopy(m->r.currentOrigin, before);
			VectorCopy(m->r.mins, mins);
			VectorCopy(m->r.maxs, maxs);
			G_RunBehavior(m);
			if (high) {
				CHECK(m->s.pos.trType == TR_STATIONARY);
				CHECK(VectorCompare(before, m->r.currentOrigin));
			} else {
				CHECK(m->s.pos.trType == TR_LINEAR_STOP);
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.groundEntityNum == step->s.number);
				if (descending) {
					for (int i = 0; i < 3; i++) {
						level.time += 100;
						G_RunBehavior(m);
					}
					CHECK(m->s.groundEntityNum == ENTITYNUM_WORLD);
				}
			}
			CHECK(VectorCompare(mins, m->r.mins) && VectorCompare(maxs, m->r.maxs));
			G_FreeEntity(m);
			G_FreeEntity(step);
			level.time = start;
		}
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster stairs\n");
}
