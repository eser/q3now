// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_monsterjump(void) {
	gentity_t *pad = G_Find(NULL, FOFS(classname), "q1_trigger_monsterjump");
	CHECK(pad);
	CHECK(trap_Nav_IsReady() && pad->touch);
	CHECK(pad->pos1[0] == 200 && pad->pos1[1] == 0 && pad->pos1[2] == 200);
	gentity_t *m = SPAWN("targetname", "walker", "classname", "q1_monster_army",
	                     "origin", "-350 1430 24.125");
	CHECK(m && m->behaviorState);
	// Reuse the E1M6 brush on the flat floor below it for a known 108-unit arc.
	gentity_t *jump = SPAWN("targetname", "testjump", "classname", "q1_trigger_monsterjump",
	                        "model", "*83", "angle", "270", "speed", "240", "height", "180");
	CHECK(jump && fabsf(jump->pos1[1]+240) < .01f && jump->pos1[2] == 180);
	vec3_t shift = {0,-76,-64};
	G_SetOrigin(jump, shift);
	trap_LinkEntity(jump);
	vec3_t start = {-350,1430,24.125}, goal = {-350,1260,24.125};
	G_SetOrigin(m, start);
	trap_LinkEntity(m);
	m->s.groundEntityNum = ENTITYNUM_WORLD;
	m->behaviorState->nextThink = level.time + 3000;
	navPath_t approach;
	VectorCopy(goal, m->navGoal);
	// Flying, swimming, fixed and player actors cannot use the link.
	for (int mode = 0; mode < 4; ++mode) {
		if (mode == 0) m->navMovement = NAVMOVE_FLY;
		if (mode == 1) m->navMovement = NAVMOVE_SWIM;
		if (mode == 2) m->flags |= FL_Q1_FIXED;
		if (mode == 3) m->client = level.clients;
		jump->touch(jump, m, NULL);
		CHECK(m->s.pos.trType == TR_STATIONARY);
		CHECK(!wired_q1_jump_route(m, NAV_AGENT_PLAYER, qfalse, &approach));
		m->navMovement = NAVMOVE_GROUND;
		m->flags &= ~FL_Q1_FIXED;
		m->client = NULL;
	}
	// Obstruct the middle of the arc. A failed detour must keep the original path.
	gentity_t *wall = G_Spawn();
	wall->r.contents = CONTENTS_SOLID;
	VectorSet(wall->r.mins, -40, -4, -48);
	VectorSet(wall->r.maxs, 40, 4, 48);
	vec3_t middle = {-350, 1360, 48};
	G_SetOrigin(wall, middle);
	trap_LinkEntity(wall);
	approach.count = 7;
	CHECK(!wired_q1_jump_route(m, NAV_AGENT_PLAYER, qfalse, &approach) && approach.count == 7);
	G_FreeEntity(wall);
	CHECK(G_Nav_FindPathBlocked(start, goal, NAV_QUERY_WALK_ONLY, &approach) > 0);
	CHECK(!wired_q1_jump_route(m, NAV_AGENT_PLAYER, qtrue, &approach));
	CHECK(wired_q1_jump_route(m, NAV_AGENT_PLAYER, qfalse, &approach));
	CHECK(approach.count >= 2);
	CHECK(approach.flags[approach.count-1] & WIRED_Q1_JUMP_CORNER);
	CHECK(fabsf(approach.positions[approach.count-1][1] - 1417) < 1);
	CHECK(Nav_StartFollower(m, goal, NAV_AGENT_PLAYER));
	m->behaviorState->action.kind = WIRED_ACTION_MOVE;
	m->behaviorState->state = BSTATE_HUNT;
	m->s.legsAnim = MANIM_RUN;
	m->r.currentAngles[YAW] = 270;
	for (int i = 0; i < 30 && m->s.pos.trType != TR_GRAVITY; ++i) {
		level.time += 25;
		G_RunBehavior(m);
	}
	CHECK(m->s.pos.trType == TR_GRAVITY);
	CHECK(!m->navState && m->navFollower && m->s.groundEntityNum == ENTITYNUM_NONE);
	CHECK(m->s.pos.trDelta[2] == 180);
	float takeoff = m->r.currentOrigin[1];
	for (int i = 0; i < 36 && m->s.pos.trType == TR_GRAVITY; ++i) {
		level.time += 25;
		G_RunBehavior(m);
	}
	CHECK(m->s.pos.trType == TR_STATIONARY && m->s.groundEntityNum == ENTITYNUM_WORLD);
	CHECK(fabsf(m->r.currentOrigin[1] - takeoff + 108) < 7);
	CHECK(m->navFollower && VectorCompare(m->navGoal, goal));
	vec3_t turn;
	CHECK(Nav_WalkCorner(m, turn) && turn[1] < m->r.currentOrigin[1]);
	// An airborne touch redirects XY only, even if the pad has a different height.
	pad->touch(pad, m, NULL);
	level.time += 100;
	vec3_t velocity;
	BG_EvaluateTrajectoryDelta(&m->s.pos, level.time, velocity);
	jump->touch(jump, m, NULL);
	CHECK(m->s.pos.trDelta[2] == velocity[2] && m->s.pos.trDelta[1] == -240);
	// Expiring the target cancels movement but gravity still owns the body.
	m->behaviorState->observation.stamp = 1;
	m->behaviorState->enemy = ENTITYNUM_NONE;
	level.time += 25;
	G_RunBehavior(m);
	CHECK(!m->navFollower && m->s.pos.trType == TR_GRAVITY);
	for (int i = 0; i < 40 && m->s.pos.trType == TR_GRAVITY; ++i) {
		level.time += 25;
		G_RunBehavior(m);
	}
	CHECK(m->s.pos.trType == TR_STATIONARY && m->s.groundEntityNum != ENTITYNUM_NONE);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monsterjump\n");
}

// Stock E3M4, above the lower gallery. A direct walk is partial or
// winds around the upper floor depending on the state of the movers.
static void wired_test_jump_route(void) {
	CHECK(trap_Nav_IsReady());
	gentity_t *m = SPAWN("targetname", "jump_route", "classname", "q1_monster_army",
	                     "origin", "1900 -1440 24.125");
	CHECK(m && m->behaviorState);
	vec3_t goal = {2190, -1440, -167.875}, corner;
	m->s.groundEntityNum = ENTITYNUM_WORLD;
	CHECK(Nav_StartFollower(m, goal, NAV_AGENT_PLAYER));
	CHECK(Nav_WalkCorner(m, corner));
	CHECK(fabsf(corner[0] - 1955) < 2 && fabsf(corner[1] + 1440) < 2);
	m->behaviorState->state = BSTATE_HUNT;
	m->behaviorState->nextThink = level.time + 4000;
	m->behaviorState->action.kind = WIRED_ACTION_MOVE;
	qboolean flew = qfalse;
	for (int i = 0; i < 140; ++i) {
		level.time += 25;
		G_RunBehavior(m);
		if (m->s.pos.trType == TR_GRAVITY) flew = qtrue;
		else if (flew) break;
	}
	CHECK(flew && m->s.groundEntityNum == ENTITYNUM_WORLD && m->navFollower);
	CHECK(Distance(m->r.currentOrigin, goal) < 64);
	CHECK(Nav_WalkCorner(m, corner) && corner[0] > m->r.currentOrigin[0]);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS E3M4 monsterjump route\n");
}
