// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_shambler(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	// Reload the entire campaign between the first and second pulses.
	CHECK(level.maxclients == 1);
	g_cheats.integer = 1;
	player->client->pers.localClient = qtrue;
	player->client->pers.connected = CON_CONNECTED;
	wired_attack_target(player, 180);
	gentity_t *m = SPAWN("targetname", "mage", "classname", "q1_monster_shambler", "origin", "40 554 24.125");
	CHECK(m && m->behaviorState && m->health == 600);
	m->behaviorState->enemy = 0;
	const int frames[] = {65,66,67,67,67,68,69,70,73,74,75,76};
	for (int i = 0; i < ARRAY_LEN(frames); ++i) {
		level.time += 100;
		int hp = player->health;
		if (i == 9) {
			// Move outside all three traces of the previous pulse.
			vec3_t at = {180, 590, 24.125};
			G_SetOrigin(player, at);
			VectorCopy(at, player->client->ps.origin);
			trap_LinkEntity(player);
		}
		int calls = wired_voice_events("sound/shambler/sboom.opus");
		G_RunBehavior(m);
		CHECK(wired_voice_events("sound/shambler/sboom.opus") == calls + (i == 7));
		CHECK(m->s.frame == frames[i]);
		CHECK(!!m->s.constantLight == (i >= 2 && i <= 9));
		CHECK(hp - player->health == (i >= 7 && i <= 9 ? 10 : 0));
		if (!i) {
			int delay = m->behaviorState->bbInt[BB_Q1_ATTACK_READY] - level.time;
			CHECK(delay >= 2000 && delay <= 4000);
		}
		if (i == 7) {
			int savedTime = level.time;
			wired_action_t action = m->behaviorState->action;
			CHECK(action.kind > 15 && G_Save_Command("savecampaign"));
			m->health = 0;
			level.time += 100;
			trap_Cvar_Set("g_resumeCampaign", "e1m1");
			CHECK(wired_resume_campaign(0) == savedTime);
			CHECK(m->behaviorState && !memcmp(&action, &m->behaviorState->action, sizeof(action)));
		}
	}
	G_FreeEntity(m);
	// A solid entering during windup must stop the beam. A stagger
	// during the extended hold must cancel the effect immediately.
	for (int blocked = 0; blocked <= 1; ++blocked) {
		wired_attack_target(player, 180);
		m = SPAWN("targetname", "charge", "classname", "q1_monster_shambler", "origin", "40 554 24.125");
		CHECK(m && m->behaviorState);
		m->behaviorState->enemy = 0;
		int hp = player->health;
		for (int i = 0; i < 3; ++i) {
			level.time += 100;
			G_RunBehavior(m);
		}
		CHECK(m->s.frame == 67 && m->s.constantLight);
		if (blocked) {
			gentity_t *wall = G_Spawn();
			vec3_t at = {110, 554, 48};
			VectorSet(wall->r.mins, -2, -48, -48);
			VectorSet(wall->r.maxs, 2, 48, 48);
			wall->r.contents = CONTENTS_SOLID;
			G_SetOrigin(wall, at);
			trap_LinkEntity(wall);
			for (int i = 3; i <= 9; ++i) {
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == frames[i] && player->health == hp);
			}
			G_FreeEntity(wall);
		} else {
			Behavior_Q1Pain(m, 400);
			G_RunBehavior(m);
			CHECK(!m->behaviorState->action.kind && m->s.frame == 77);
			CHECK(!m->s.constantLight && !m->s.otherEntityNum2);
		}
		G_Damage(m, NULL, NULL, NULL, NULL, 661, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
		CHECK(m->s.eType == ET_INVISIBLE && !m->r.contents && !m->s.constantLight);
		G_FreeEntity(m);
	}
	int seen = 0, chained = 0;
	for (int trial = 0; trial < 64 && (seen != 7 || chained != 3); ++trial) {
		wired_attack_target(player, 144);
		player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
		m = SPAWN("targetname", "claw", "classname", "q1_monster_shambler", "origin", "80 554 24.125");
		CHECK(m && m->behaviorState);
		m->behaviorState->enemy = 0;
		m->behaviorState->bbInt[BB_Q1_ATTACK_READY] = level.time + 3000;
		if (trial) m->health--;
		wired_rng_seed_libc(trial+1);
		int first = 0;
		for (int i = 0; i < 10; ++i) {
			int hp = player->health;
			int calls = wired_voice_events("sound/shambler/smack.opus");
			level.time += 100;
			G_RunBehavior(m);
			if (!i) {
				first = m->s.frame;
				CHECK(first == 35 || (trial && (first == 47 || first == 56)));
				seen |= first == 35 ? 1 : first == 47 ? 2 : 4;
			}
			if (i == 9 && first != 35) {
				if (m->s.frame == (first == 47 ? 56 : 47)) chained |= first == 47 ? 1 : 2;
			} else CHECK(m->s.frame == first+i);
			int delta = hp - player->health;
			CHECK(wired_voice_events("sound/shambler/smack.opus") == calls + (delta != 0));
			if (i == (first == 35 ? 9 : 6)) CHECK(delta > 0 && delta <= (first == 35 ? 120 : 60));
			else CHECK(!delta);
		}
		G_FreeEntity(m);
	}
	CHECK(seen == 7 && chained == 3);
	// Leaving reach after the windup must also suppress the contact sound.
	wired_attack_target(player, 144);
	m = SPAWN("targetname", "miss", "classname", "q1_monster_shambler", "origin", "80 554 24.125");
	CHECK(m && m->behaviorState);
	m->behaviorState->enemy = 0;
	int hp = player->health, calls = wired_voice_events("sound/shambler/smack.opus");
	for (int i = 0; i <= 9; ++i) {
		if (i == 1) wired_attack_target(player, 280);
		level.time += 100;
		G_RunBehavior(m);
		CHECK(m->s.frame == 35 + i && player->health == hp);
	}
	CHECK(wired_voice_events("sound/shambler/smack.opus") == calls);
	G_FreeEntity(m);
	m = SPAWN("targetname", "hurt", "classname", "q1_monster_shambler", "origin", "40 554 24.125");
	CHECK(m && m->behaviorState);
	G_Damage(m, NULL, NULL, NULL, NULL, 100, DAMAGE_RADIUS, MOD_GRENADE_SPLASH);
	CHECK(m->health == 550);
	G_Damage(m, NULL, NULL, NULL, NULL, 100, 0, MOD_ROCKET);
	CHECK(m->health == 500);
	level.time += 2100;
	Behavior_Q1Pain(m, 400);
	CHECK(m->pain_debounce_time == level.time + 2000);
	G_RunBehavior(m);
	CHECK(m->s.frame == 77);
	G_Damage(m, NULL, NULL, NULL, NULL, 560, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
	CHECK(m->s.frame == 83 && m->r.contents);
	for (int i = 0; i < 2; i++) {
		level.time += 100;
		G_RunThink(m);
	}
	CHECK(!m->r.contents);
	G_FreeEntity(m);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Shambler combat\n");
}
