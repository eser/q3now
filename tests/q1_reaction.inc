// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_reaction(void) {
	CHECK(trap_Nav_IsReady());
	gentity_t *player = wired_test_observer_player();
	wired_attack_target(player, 144);
	vec3_t marker = {35, 526, 24.125}, other = {128, 580, 24.125};
	enum { PANIC, RAGE, DISCIPLINE, ALLY, REPLACE, TIMEOUT, RESTORE, COUNT };
	for (int scenario = 0; scenario < COUNT; ++scenario) {
		gentity_t *m = SPAWN("targetname", "react", "classname", "q1_monster_army",
		                     "origin", "80 554 24.125");
		CHECK(m);
		behaviorState_t *bs = m->behaviorState;
		bs->scripted = qtrue;
		bs->scriptCursor = 3;
		bs->state = BSTATE_HUNT;
		bs->enemy = 0;
		CHECK(Nav_StartFollower(m, marker, 0));
		m->navSpeed = 100;
		qboolean angry = scenario == RAGE || scenario == ALLY;
		bs->personality.base[WI_COURAGE] = angry ? 100 : 0;
		bs->personality.base[WI_AGGRESSION] = angry ? 100 : 0;
		bs->personality.base[WI_DISCIPLINE] = scenario == DISCIPLINE ? 100 : 10;
		bs->personality.base[WI_STABILITY] = scenario == TIMEOUT ? 100 : 50;
		for (int i = 0; i < 14; ++i) wired_test_fire_sound(player);
		int health = player->health;
		G_RunBehavior(m);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "TEST scenario=%d reaction=%d state=%d nav=%d fear=%d anger=%d\n",
		        scenario, bs->reaction.mode, bs->state, m->navFollower, bs->emotions.fear, bs->emotions.anger);
		if (scenario == DISCIPLINE) {
			CHECK(!bs->reaction.mode && m->navFollower && VectorCompare(marker, m->navGoal));
			G_FreeEntity(m);
			continue;
		}
		CHECK(bs->reaction.resume && bs->scriptCursor == 3);
		if (angry) {
			CHECK(bs->reaction.mode == WI_RAGE && bs->action.kind && bs->state == BSTATE_BATTLE);
			if (scenario == ALLY) {
				player->squad = m->squad = 9;
				level.time++;
				G_RunBehavior(m);
				CHECK(!bs->action.kind && bs->enemy == ENTITYNUM_NONE && health == player->health);
				player->squad = 0;
			} else {
				for (int i = 0; i < 8 && !bs->bbInt[BB_LAST_ATTACK]; ++i) wired_retreat_tick(m);
				CHECK(bs->bbInt[BB_LAST_ATTACK] && player->health < health);
			}
		} else {
			CHECK(bs->reaction.mode == WI_PANIC && bs->state == BSTATE_FLEE && m->navFollower);
			CHECK(Distance(m->navGoal, player->r.currentOrigin) > Distance(m->r.currentOrigin, player->r.currentOrigin));
			if (scenario == RESTORE) {
				bs->commitment.determination = 60;
				int saved = level.time;
				CHECK(G_Save_Command("savecampaign"));
				trap_Cvar_Set("g_resumeCampaign", "e1m1");
				CHECK(wired_resume_campaign(0) == saved);
				bs = m->behaviorState;
				CHECK(bs->commitment.determination == 60);
				CHECK(bs->reaction.mode == WI_PANIC && VectorCompare(marker, bs->reaction.goal));
			}
			if (scenario == REPLACE) {
				CHECK(Nav_StartFollower(m, other, 0));
				level.time++;
				G_RunBehavior(m);
				CHECK(!bs->reaction.mode && m->navFollower && VectorCompare(other, m->navGoal));
				G_FreeEntity(m);
				continue;
			}
			if (scenario == TIMEOUT) {
				CHECK(bs->reaction.deadline == level.time + 2000);
				level.time = bs->reaction.deadline;
				wired_test_fire_sound(player);
				G_RunBehavior(m);
				wired_retreat_tick(m);
				CHECK(bs->reaction.latched && !bs->reaction.mode);
			} else {
				bs->emotions.fear = 40;
				bs->emotions.stress = 0;
				bs->emotions.morale = 50;
				wired_retreat_tick(m);
				CHECK(bs->reaction.mode == WI_PANIC);
			}
			CHECK(player->health == health && !bs->bbInt[BB_LAST_ATTACK]);
		}
		bs->emotions = (wired_emotions_t){.morale = 50};
		wired_retreat_tick(m);
		CHECK(!bs->reaction.mode && bs->scripted && bs->scriptCursor == 3);
		CHECK(bs->state == BSTATE_HUNT && m->navFollower && VectorCompare(marker, m->navGoal) && m->navSpeed == 100);
		G_FreeEntity(m);
	}
	// An autonomous guard cannot enter rage on a sound through a door.
	// On sight the same guard can attack, but cannot fire through a
	// squadmate crossing the lane between windup and the fire event.
	wired_attack_target(player, 320);
	gentity_t *guard = SPAWN("targetname", "guard", "classname", "q1_monster_army",
	                         "origin", "80 554 24.125");
	CHECK(guard);
	behaviorState_t *guardState = guard->behaviorState;
	guardState->personality.base[WI_AGGRESSION] = 100;
	guardState->personality.base[WI_COURAGE] = 100;
	guardState->personality.base[WI_DISCIPLINE] = 10;
	for (int i = 0; i < 14; ++i) wired_test_fire_sound(player);
	G_RunBehavior(guard);
	CHECK(!guardState->reaction.mode && !guardState->bbInt[BB_LAST_ATTACK]);
	wired_attack_target(player, 144);
	wired_retreat_tick(guard);
	CHECK(guardState->reaction.mode == WI_RAGE && guardState->action.kind);
	gentity_t *blocker = G_Spawn();
	guard->squad = blocker->squad = 17;
	blocker->health = 50;
	blocker->takedamage = qtrue;
	blocker->r.contents = CONTENTS_BODY;
	VectorSet(blocker->r.mins, -5, -25, -24);
	VectorSet(blocker->r.maxs, 5, 25, 50);
	vec3_t lane = {112, 554, 24};
	G_SetOrigin(blocker, lane);
	trap_LinkEntity(blocker);
	int before = player->health;
	for (int i = 0; i < 8; ++i) wired_retreat_tick(guard);
	CHECK(!guardState->bbInt[BB_LAST_ATTACK] && blocker->health == 50 && player->health == before);
	G_FreeEntity(blocker);
	G_FreeEntity(guard);

	// Drive a real marker verb through the script dispatcher, not just the
	// map actors above. A fresh pain block must supersede the parked hold.
	gentity_t *point = G_Spawn();
	point->targetname = "script_marker_a";
	G_SetOrigin(point, marker);
	vec3_t start = {80, 554, 24.125};
	gentity_t *cast = Script_SpawnDriven("scripts/setpieces/boss_events.script", start, 0, "soldier");
	CHECK(cast);
	behaviorState_t *castState = cast->behaviorState;
	wired_attack_target(player, 320);
	G_RunScriptDispatcher(cast);
	wired_attack_target(player, 144);
	CHECK(cast->navFollower && castState->state == BSTATE_HUNT);
	castState->personality.base[WI_DISCIPLINE] = 10;
	castState->personality.base[WI_COURAGE] = 0;
	for (int i = 0; i < 14; ++i) wired_test_fire_sound(player);
	G_RunBehavior(cast);
	CHECK(castState->reaction.mode == WI_PANIC);
	Script_FireEvent(cast, "pain", NULL);
	wired_retreat_tick(cast);
	CHECK(!castState->reaction.mode && !cast->navFollower && castState->scriptAccum[0] == 1);
	G_FreeEntity(cast);
	G_FreeEntity(point);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS panic and rage\n");
}
