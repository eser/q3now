// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "g_behavior.h"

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
		CHECK(VectorCompare(m->s.origin, m->r.currentOrigin));
		CHECK(VectorCompare(m->s.pos.trBase, m->r.currentOrigin));
		trace_t tr;
		vec3_t below;
		VectorCopy(m->r.currentOrigin, below);
		below[2] -= 2;
		trap_Trace(&tr, m->r.currentOrigin, m->r.mins, m->r.maxs, below, i, MASK_SOLID | CONTENTS_BODY);
		// The crucified zombies in start intentionally intersect their walls.
		if (!(m->flags & FL_Q1_FIXED)) CHECK(!tr.startsolid && !tr.allsolid);
		if (m->navMovement == NAVMOVE_GROUND && !(m->flags & FL_Q1_FIXED)) {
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
	CHECK(m->behaviorState->enemy == 0);
	G_RunBehavior(guard);
	CHECK(guard->behaviorState->enemy == ENTITYNUM_NONE && !guard->navFollower);
	G_RunBehavior(peer);
	CHECK(peer->behaviorState->enemy == 0);
	G_SetOrigin(player, guard->r.currentOrigin);
	trap_LinkEntity(player);
	guard->behaviorState->nextThink = level.time;
	G_RunBehavior(guard);
	CHECK(guard->behaviorState->enemy == 0 && guard->behaviorState->state == BSTATE_BATTLE);
	number = guard->s.number;
	G_Damage(guard, player, player, NULL, NULL, 999, DAMAGE_NO_PROTECTION, MOD_TELEFRAG);
	CHECK(!guard->aiThink && !wired_monster_bound(number));
	G_FreeEntity(guard);
	CHECK(!wired_monster_bound(number));
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster lifecycle and ambush\n");
}
