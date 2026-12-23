// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "g_behavior.h"

static int wired_voice_events(const char *path) {
	int count = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *sound = &g_entities[i];
		if (!sound->inuse || sound->s.eType != ET_EVENTS + EV_GENERAL_SOUND) continue;
		char registered[MAX_QPATH];
		trap_GetConfigstring(CS_SOUNDS + sound->s.eventParm, registered, sizeof(registered));
		if (!strcmp(registered, path)) count++;
	}
	return count;
}

// Decide returns false for an unbound entity, true even for the native default.
// Reading a profile field alone cannot tell a default from a missing binding.
static int wired_monster_bound(int number) {
	wbDecideCtx_t ctx = {0};
	char decision[64];
	return trap_MonsterLuaDecide(number, &ctx, decision, sizeof(decision));
}

static void wired_test_monster_census(void) {
	int count = 0, riders = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
		gentity_t *m = &g_entities[i];
		if (!m->inuse || !m->aiThink) continue;
		CHECK(m->flags & FL_Q1MONSTER);
		CHECK(wired_monster_bound(i));
		CHECK(m->behaviorState && m->behaviorState->enemy == ENTITYNUM_NONE);
		CHECK(m->behaviorState->difficultySkill == trap_Cvar_VariableIntegerValue("g_skill"));
		CHECK(m->health > 0);
		// A path_corner guard may already have left its spawn point.
		int moved = !VectorCompare(m->s.origin, m->r.currentOrigin);
		if (moved) {
			CHECK(m->target && m->behaviorState->patrolCorner);
			vec3_t expected;
			BG_EvaluateTrajectory(&m->s.pos, level.time, expected);
			CHECK(Distance(expected, m->r.currentOrigin) < 1.0f);
		} else {
			CHECK(VectorCompare(m->s.pos.trBase, m->r.currentOrigin));
		}
		trace_t tr;
		// DropToFloor uses hull 0. Once a patrol moves, match Q1_WalkStep
		// which includes PLAYERCLIP and uses hull 1 on Q1 buttons.
		int mask = moved ? MASK_PLAYERSOLID : (MASK_SOLID | CONTENTS_BODY);
		// Test occupancy separately, then approach the support from above.
		// Crucified zombies in start intentionally intersect their walls.
		if (!(m->flags & FL_Q1_FIXED)) {
			trap_Trace(&tr, m->r.currentOrigin, m->r.mins, m->r.maxs,
			           m->r.currentOrigin, i, mask);
			CHECK(!tr.startsolid && !tr.allsolid);
		}
		if (m->navMovement == NAVMOVE_GROUND && !(m->flags & FL_Q1_FIXED)) {
			vec3_t above, below;
			VectorCopy(m->r.currentOrigin, above);
			VectorCopy(m->r.currentOrigin, below);
			above[2] += 0.25f;
			below[2] -= 2;
			trap_Trace(&tr, above, m->r.mins, m->r.maxs, below, i, mask);
			CHECK(!tr.startsolid && !tr.allsolid);
			CHECK(tr.fraction < 1 && m->s.groundEntityNum == tr.entityNum);
			if (tr.entityNum != ENTITYNUM_WORLD) riders++;
		} else {
			CHECK(m->s.groundEntityNum == ENTITYNUM_NONE);
		}
		count++;
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster census %d riders %d\n", count, riders);
}

// Run in a separate world so synthetic entities cannot affect the door tests.
static void wired_test_monster_lifecycle(void) {

	gentity_t *m = SPAWN("targetname", "guard", "classname", "q1_monster_army", "spawnflags", "1",
	                     "target", "patrol", "health", "77", "origin", "248 2392 40");
	CHECK(m && m->health == 77 && m->spawnflags == 1 && !strcmp(m->target, "patrol"));
	int number = m->s.number;
	CHECK(wired_monster_bound(number));
	behaviorState_t snapshot;
	CHECK(Behavior_SaveSlot(m, &snapshot, sizeof(snapshot)));
	Behavior_ReleaseState(m);
	CHECK(!wired_monster_bound(number));
	CHECK(Behavior_LoadSlot(m, &snapshot, sizeof(snapshot)));
	CHECK(wired_monster_bound(number));
	G_FreeEntity(m);
	CHECK(!wired_monster_bound(number));

	// More than the server's entire 256-character table, with a live sibling.
	m = G_Find(NULL, FOFS(classname), "monster_behavior");
	CHECK(m);
	for (int i = 0; i < 300; ++i) {
		gentity_t *other = G_SpawnBehaviorMonster(NULL, m->r.currentOrigin, ENTITYNUM_NONE, 0, "soldier");
		CHECK(other && wired_monster_bound(other->s.number));
		number = other->s.number;
		G_FreeEntity(other);
		CHECK(!wired_monster_bound(number) && wired_monster_bound(m->s.number));
	}

	// An observer sees the alerted sentry, but cannot directly see the player.
	gentity_t *player = &g_entities[0];
	player->inuse = qtrue;
	player->client = &level.clients[0];
	player->client->sess.sessionTeam = TEAM_FREE;
	player->health = player->client->ps.stats[STAT_HEALTH] = 100;
	vec3_t far = {8192, 8192, 8192};
	G_SetOrigin(player, far);
	gentity_t *guard = SPAWN("targetname", "ambush", "classname", "q1_monster_army",
	                         "spawnflags", "1", "origin", "248 2392 40");
	gentity_t *peer = SPAWN("targetname", "peer", "classname", "q1_monster_army",
	                        "origin", "248 2392 40");
	CHECK(guard && peer);
	G_Damage(m, player, player, NULL, NULL, 1, 0, MOD_MACHINEGUN);
	CHECK(m->s.origin2[WIRED_HURT_AT] == level.time);
	CHECK(m->behaviorState->enemy == 0);
	G_RunBehavior(guard);
	CHECK(guard->behaviorState->enemy == ENTITYNUM_NONE && !guard->navFollower);
	G_RunBehavior(peer);
	CHECK(peer->behaviorState->enemy == 0 && peer->behaviorState->state == BSTATE_QUERY);
	CHECK(wired_observation_source(&peer->behaviorState->observation) == WI_OBS_ALERT);
	CHECK(VectorCompare(peer->behaviorState->observation.origin, m->r.currentOrigin));
	G_SetOrigin(player, guard->r.currentOrigin);
	trap_LinkEntity(player);
	guard->behaviorState->nextThink = level.time;
	int calls = wired_voice_events("sound/soldier/sight1.opus");
	G_RunBehavior(guard);
	CHECK(guard->behaviorState->enemy == 0 && guard->behaviorState->state == BSTATE_BATTLE);
	CHECK(wired_voice_events("sound/soldier/sight1.opus") == calls + 1);
	number = guard->s.number;
	guard->s.generic1 = WIRED_CROUCH | WIRED_LOOK;
	VectorSet(guard->s.origin2, 1, 2, 3);
	G_Damage(guard, player, player, NULL, NULL, 999, DAMAGE_NO_PROTECTION, MOD_TELEFRAG);
	CHECK(!guard->s.generic1 && !VectorLengthSquared(guard->s.origin2));
	CHECK(!guard->aiThink && !wired_monster_bound(number));
	G_FreeEntity(guard);
	CHECK(!wired_monster_bound(number));

	// E1M1 corridor. The player is behind an ambush guard, outside melee
	// range. Only a recent shot with a clear sight line should wake it.
	guard = SPAWN("targetname", "listener", "classname", "q1_monster_army",
	              "spawnflags", "1", "origin", "35 566 24.125", "angle", "165");
	CHECK(guard);
	vec3_t end = {185, 526, 24.125};
	player->client->ps.viewheight = 25;
	G_SetOrigin(player, end);
	VectorCopy(end, player->client->oldOrigin);
	VectorCopy(end, player->client->ps.origin);
	trap_LinkEntity(player);
	behaviorState_t *bs = guard->behaviorState;
	G_RunBehavior(guard);
	CHECK(bs->enemy == ENTITYNUM_NONE && bs->nextThink == level.time + 100);
	player->s.weapon = WP_MACHINEGUN;
	VectorSet(player->client->ps.viewangles, 0, 345, 0);
	FireWeapon(player, 0);
	CHECK(player->client->q1HostileUntil == level.time + 1000);
	player->client->q1HostileUntil = level.time - 1;
	bs->nextThink = level.time;
	G_RunBehavior(guard);
	CHECK(bs->enemy == ENTITYNUM_NONE);
	player->client->q1HostileUntil = level.time + 1000;
	vec3_t belowFloor = {185, 526, -96};
	G_SetOrigin(player, belowFloor);
	trap_LinkEntity(player);
	bs->nextThink = level.time;
	G_RunBehavior(guard);
	CHECK(bs->enemy == ENTITYNUM_NONE);
	G_SetOrigin(player, end);
	trap_LinkEntity(player);
	player->flags |= FL_CLOAK;
	bs->nextThink = level.time;
	G_RunBehavior(guard);
	CHECK(bs->enemy == ENTITYNUM_NONE);
	player->flags &= ~FL_CLOAK;
	guard->squad = player->squad = 1;
	bs->nextThink = level.time;
	G_RunBehavior(guard);
	CHECK(bs->enemy == ENTITYNUM_NONE);
	player->squad = 2;
	bs->nextThink = level.time;
	G_RunBehavior(guard);
	CHECK(bs->enemy == 0 && bs->state == BSTATE_BATTLE);
	CHECK(bs->bbInt[BB_Q1_ATTACK_READY] == level.time + 1000 && bs->bbInt[BB_LAST_ATTACK] == 0);
	CHECK(guard->r.currentAngles[YAW] == guard->s.angles[YAW]);
	vec3_t close = {79, 554, 24.125};
	G_SetOrigin(player, close);
	trap_LinkEntity(player);
	int start = level.time;
	level.time = start + 999;
	G_RunBehavior(guard);
	CHECK(bs->bbInt[BB_LAST_ATTACK] == 0 && bs->nextThink == start + 1000);
	level.time++;
	G_RunBehavior(guard);
	CHECK(bs->bbInt[BB_LAST_ATTACK] == 0 && bs->nextThink == level.time + 100);
	player->squad = 1;
	G_RunBehavior(guard);
	CHECK(bs->enemy == ENTITYNUM_NONE && !guard->navFollower);
	level.time = start;
	G_FreeEntity(guard);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster perception and allegiance\n");
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster lifecycle and ambush\n");
}
