// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "g_tactics.h"

static void wired_test_tactics(void) {
	CHECK(trap_Nav_IsReady());
	gentity_t *m = SPAWN("targetname", "scout", "classname", "q1_monster_army",
	                     "origin", "80 554 24.125");
	CHECK(m);
	vec3_t threat = {320, 554, 24.125}, near = {185, 554, 24.125};
	vec3_t seeds[] = {
		{128, 578, 24.125}, {128, 530, 24.125}, {180, 554, 24.125},
		{320, 554, 24.125}, {-112, 554, 24.125}, {40, 530, 24.125}
	};
	wired_tactical_result_t result;
	int debug = g_debugMove.integer;
	g_debugMove.integer = 1;
	// The approach and both tied points share the door polygon. Only the
	// farther goal requires crossing the closed q1_func_door.
	CHECK(wired_rank_points(m, threat, WI_HIDE, seeds, ARRAY_LEN(seeds), &result) == 3);
	CHECK(result.points[0].score == result.points[1].score && result.points[0].origin[1] == 530);
	CHECK(result.points[0].cost < result.points[2].cost && result.points[0].exposure == 0);
	CHECK(result.points[3].reason == WI_NO_FLOOR && result.points[4].reason == WI_NO_MESH);
	CHECK(result.points[5].reason == WI_CLOSED);
	vec3_t reversed[] = {{128, 530, 24.125}, {128, 578, 24.125}};
	CHECK(wired_rank_points(m, threat, WI_HIDE, reversed, 2, &result) == 2);
	CHECK(result.points[0].origin[1] == 530);
	CHECK(!wired_rank_points(m, near, WI_HIDE, reversed, 2, &result));
	CHECK(result.points[0].reason == WI_EXPOSED && result.points[0].visible);
	CHECK(!wired_rank_points(m, threat, WI_AMBUSH, reversed, 2, &result));
	CHECK(result.points[0].reason == WI_NO_SHOT);
	CHECK(!wired_rank_points(m, near, WI_ESCAPE, reversed, 2, &result));
	CHECK(result.points[0].reason == WI_NO_GAIN);
	g_debugMove.integer = debug;

	// The hull can land on this thin shelf, but its corners have no support.
	gentity_t *lip = G_Spawn();
	vec3_t ledge = {140, 554, 30}, high[] = {{140, 554, 54.125}};
	VectorSet(lip->r.mins, -4, -4, -4);
	VectorSet(lip->r.maxs, 4, 4, 0);
	lip->r.contents = CONTENTS_SOLID;
	G_SetOrigin(lip, ledge);
	trap_LinkEntity(lip);
	CHECK(!wired_rank_points(m, threat, WI_HIDE, high, 1, &result));
	CHECK(result.points[0].reason == WI_NO_FLOOR && result.traces > 1 && !result.paths);
	G_FreeEntity(lip);

	// Even on the same player mesh, a wide body cannot straddle a door.
	m->r.maxs[0] = 48;
	m->r.mins[0] = -48;
	CHECK(!wired_rank_points(m, threat, WI_HIDE, seeds + 2, 1, &result));
	CHECK(result.points[0].reason == WI_NO_ROOM);
	G_FreeEntity(m);

	// Existing low-health FSM entry must hand the winner to the executor.
	gentity_t *enemy = G_Spawn();
	G_SetOrigin(enemy, threat);
	enemy->health = 100;
	enemy->flags |= FL_CLOAK;
	vec3_t start = {80, 554, 24.125};
	gentity_t *actor = G_SpawnBehaviorMonster(NULL, start, enemy->s.number, 20, "soldier");
	CHECK(actor && actor->behaviorState);
	behaviorState_t *bs = actor->behaviorState;
	bs->luaDecide = qfalse;
	bs->state = BSTATE_HUNT;
	bs->nextThink = level.time;
	wired_observe(&bs->observation, enemy->s.number, WI_OBS_SIGHT, threat, level.time);
	CHECK(wired_rank_points(actor, threat, WI_HIDE, NULL, 0, &result));
	G_RunBehavior(actor);
	CHECK(bs->state == BSTATE_TAKECOVER && bs->action.kind == WIRED_ACTION_MOVE);
	CHECK(VectorCompare(actor->navGoal, result.points[0].origin));
	G_FreeEntity(actor);
	G_FreeEntity(enemy);

	// A second room has an occluded center with a clear shoulder lane.
	gentity_t *other = NULL;
	vec3_t post = {8, 1520, -199.875}, approach = {-248, 1648, -199.875};
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *e = &g_entities[i];
		if (e->aiThink && Distance(e->r.currentOrigin, post) < 1) other = e;
	}
	CHECK(other);
	CHECK(wired_rank_points(other, approach, WI_AMBUSH, NULL, 0, &result));
	CHECK(!result.points[0].visible && result.points[0].angle > 0 && result.points[0].exposure > 0);
	CHECK(wired_rank_points(other, threat, WI_ESCAPE, NULL, 0, &result));
	CHECK(result.points[0].gain > 0);
	vec3_t many[WI_TACTICAL_POINTS + 1];
	for (int i = 0; i < ARRAY_LEN(many); ++i) VectorCopy(result.points[0].origin, many[i]);
	CHECK(wired_rank_points(other, threat, WI_ESCAPE, many, ARRAY_LEN(many), &result) == WI_TACTICAL_POINTS);
	CHECK(result.count == WI_TACTICAL_POINTS && result.paths == result.count && result.traces <= WI_TACTICAL_TRACES);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS tactical points candidates=%d paths=%d traces=%d\n",
	        result.count, result.paths, result.traces);
}
