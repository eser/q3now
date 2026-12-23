// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "g_save_file.h"
static void wired_test_leap_save(void) {
	CHECK(level.maxclients == 1);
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
	gentity_t *dog = SPAWN("targetname", "jumper", "classname", "q1_monster_dog",
	                       "origin", "80 554 24.125");
	CHECK(dog);
	dog->s.groundEntityNum = ENTITYNUM_WORLD;
	dog->behaviorState->enemy = 0;
	level.time += 100;
	G_RunBehavior(dog);
	CHECK(dog->s.frame == 60 && dog->behaviorState->action.kind);
	// The test arena leaves 83 units to contact. At 300 u/s the last clear
	// sample is 275 ms after launch and the first hit is at 300 ms.
	int hp = 1000;
	for (int tick = 0; tick <= 14; ++tick) {
		if (tick > 0 && tick < 14) {
			level.time += tick == 1 ? 100 : 25;
			G_RunBehavior(dog);
			CHECK(dog->s.pos.trType == TR_GRAVITY);
			if (tick < 13) CHECK(player->health == 1000);
			if (tick == 13) {
				hp = player->health;
				CHECK(hp >= 980 && hp <= 990);
			}
		}
		if (tick > 1 && tick < 12) continue;
		// Simulate a prior pursuit. A world restore must release the old
		// route even when the next load happens before the actor can land.
		struct botNavState_s *route = Nav_AcquireState(dog);
		CHECK(route);
		// Patrols can occupy earlier pool slots before the first save.
		// After a reset the first allocation must reuse the lowest slot.
		for (int i = MAX_CLIENTS; i < level.num_entities; ++i)
			if (g_entities[i].navState && g_entities[i].navState < route)
				route = g_entities[i].navState;
		int saved = level.time;
		trajectory_t flight = dog->s.pos;
		wired_action_t action = dog->behaviorState->action;
		CHECK(action.kind && G_Save_Command("savecampaign"));
		if (tick == 14) {
			// Recreate an unversioned post-impact slot inside the real file.
			const char *path = "save/campaign_e1m1.svg";
			static byte payload[2 * 1024 * 1024];
			size_t size = SG_ReadFile(path, payload, sizeof(payload));
			CHECK(size <= sizeof(payload));
			behaviorState_t slot;
			CHECK(Behavior_SaveSlot(dog, &slot, sizeof(slot)));
			int matches = 0;
			for (size_t i = 0; i + sizeof(slot) <= size; ++i) {
				if (memcmp(payload + i, &slot, sizeof(slot))) continue;
				behaviorState_t old = slot;
				old.action.kind = 3;
				old.action.cursor = 5;
				memcpy(payload + i, &old, sizeof(old));
				++matches;
			}
			CHECK(matches == 1 && SG_WriteFile(path, payload, size, 1));
		}
		dog->health = 0;
		dog->s.pos.trType = TR_STATIONARY;
		player->health = 1;
		level.time += 100;
		trap_Cvar_Set("g_resumeCampaign", "e1m1");
		CHECK(wired_resume_campaign(0) == saved);
		CHECK(dog->health > 0 && dog->behaviorState && player->health == hp);
		CHECK(!dog->navState && Nav_AcquireState(dog) == route);
		Nav_ReleaseState(dog);
		CHECK(!memcmp(&dog->s.pos, &flight, sizeof(flight)));
		CHECK(!memcmp(&dog->behaviorState->action, &action, sizeof(action)));
	}
	// Force another fast contact after the damage cooldown is cleared.
	// The persisted impact, not the timer, must prevent a second hit.
	dog->behaviorState->bbInt[BB_Q1_ATTACK_READY] = 0;
	dog->s.pos.trDelta[0] = 400;
	level.time += 25;
	G_RunBehavior(dog);
	CHECK(player->health == hp && dog->s.pos.trDelta[0] == 0);
	wired_attack_target(player, 420);
	for (int i = 0; i < 40 && dog->s.pos.trType == TR_GRAVITY; ++i) {
		level.time += 25;
		G_RunBehavior(dog);
	}
	CHECK(dog->s.groundEntityNum == ENTITYNUM_WORLD && !dog->behaviorState->action.kind);
	for (int i = 0; i < 5 && !dog->navFollower; ++i) {
		level.time += 100;
		G_RunBehavior(dog);
	}
	CHECK(dog->navFollower && dog->navState && player->health == hp);
	G_FreeEntity(dog);

	enum { BEFORE_LAUNCH, SCRIPT_AIRBORNE, LOST_TARGET, INTERRUPTS };
	for (int scenario = 0; scenario < INTERRUPTS; ++scenario) {
		wired_attack_target(player, 210);
		dog = SPAWN("targetname", "jumper", "classname", "q1_monster_dog",
		            "origin", "80 554 24.125");
		CHECK(dog);
		dog->s.groundEntityNum = ENTITYNUM_WORLD;
		behaviorState_t *bs = dog->behaviorState;
		bs->enemy = 0;
		level.time += 100;
		G_RunBehavior(dog);
		CHECK(dog->s.frame == 60 && bs->action.kind);
		if (scenario != BEFORE_LAUNCH) {
			level.time += 100;
			G_RunBehavior(dog);
			CHECK(dog->s.pos.trType == TR_GRAVITY);
		}
		if (scenario == LOST_TARGET) bs->enemy = ENTITYNUM_NONE;
		else bs->scripted = qtrue;
		for (int i = 0; i < 40; ++i) {
			level.time += 25;
			G_RunBehavior(dog);
			CHECK(!bs->action.kind && player->health == hp);
			if (scenario == BEFORE_LAUNCH) {
				CHECK(dog->s.pos.trType != TR_GRAVITY);
				if (i >= 4) break;
			} else if (dog->s.pos.trType != TR_GRAVITY) break;
		}
		CHECK(dog->s.groundEntityNum == ENTITYNUM_WORLD && dog->s.pos.trType == TR_STATIONARY);
		G_FreeEntity(dog);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster leap save\n");
}
