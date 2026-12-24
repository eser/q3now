// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_demon(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	// Reload the entire campaign during a leap.
	CHECK(level.maxclients == 1);
	g_cheats.integer = 1;
	player->client->pers.localClient = qtrue;
	player->client->pers.connected = CON_CONNECTED;
	for (int trial = 0; trial < 3; ++trial) {
		wired_attack_target(player, trial == 2 ? 210 : 170);
		gentity_t *m = SPAWN("targetname", "fiend", "classname", "q1_monster_demon1", "origin", "80 554 24.125");
		CHECK(m && m->behaviorState && m->health == 300 && m->r.maxs[0] == 32);
		m->s.groundEntityNum = ENTITYNUM_WORLD;
		m->behaviorState->enemy = 0;
		if (trial < 2) {
			for (int i = 0; i < 15; ++i) {
				if (trial && i == 5) wired_attack_target(player, 260);
				int hp = player->health;
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == 54+i);
				int damage = hp-player->health;
				int sprays = 0;
				for (int j = MAX_CLIENTS; j < level.num_entities; ++j) {
					gentity_t *fx = &g_entities[j];
					if (!fx->inuse || fx->s.eType != ET_EVENTS + EV_Q1_MEAT_SPRAY || fx->eventTime != level.time) continue;
					CHECK(fx->s.origin2[1] == (i == 4 ? -200 : 200));
					++sprays;
				}
				if (i == 4 || (i == 10 && !trial)) {
					CHECK(damage >= 10 && damage <= 15 && sprays == 1);
				} else CHECK(!damage && !sprays);
			}
			G_FreeEntity(m);
			continue;
		}
		int hp = player->health;
		for (int i = 0; i < 4; ++i) {
			level.time += 100;
			G_RunBehavior(m);
			CHECK(m->s.frame == 27+i);
			CHECK((m->s.pos.trType == TR_GRAVITY) == (i == 3));
		}
		CHECK(m->s.pos.trDelta[0] == 600 && m->s.pos.trDelta[2] == 250);
		G_Damage(m, NULL, NULL, NULL, NULL, 200, 0, MOD_SHOTGUN);
		CHECK(!m->behaviorState->painChain);
		int savedTime = level.time;
		CHECK(G_Save_Command("savecampaign"));
		level.time += 100;
		trap_Cvar_Set("g_resumeCampaign", "e1m1");
		CHECK(wired_resume_campaign(0) == savedTime);
		CHECK(m->s.pos.trType == TR_GRAVITY && m->behaviorState->action.kind);
		int impact = 0;
		for (int i = 0; i < 100 && m->s.pos.trType == TR_GRAVITY; ++i) {
			level.time += 10;
			G_RunBehavior(m);
			if (player->health < hp && !impact) {
				impact = hp-player->health;
				savedTime = level.time;
				CHECK(G_Save_Command("savecampaign"));
				level.time += 100;
				trap_Cvar_Set("g_resumeCampaign", "e1m1");
				CHECK(wired_resume_campaign(0) == savedTime);
			}
		}
		int damage = hp-player->health;
		CHECK(damage == impact && damage >= 40 && damage <= 50);
		CHECK(m->s.pos.trType == TR_STATIONARY);
		for (int i = 0; i < 2; ++i) {
			level.time += 100;
			G_RunBehavior(m);
			CHECK(m->s.frame == 37+i && hp-player->health == damage);
		}
		G_Damage(m, NULL, NULL, NULL, NULL, 180, 0, MOD_SHOTGUN);
		CHECK(m->s.frame == 45);
		for (int i = 1; i < 9; ++i) {
			level.time += 100;
			G_RunThink(m);
			CHECK(m->s.frame == 45+i && !!m->r.contents == (i < 5));
		}
		G_FreeEntity(m);
	}
	gentity_t *m = SPAWN("targetname", "pain", "classname", "q1_monster_demon1", "origin", "80 554 24.125");
	Behavior_Q1Pain(m, 200);
	CHECK(m->pain_debounce_time == level.time+1000);
	for (int i = 0; i < 6; ++i) {
		level.time += 100;
		G_RunBehavior(m);
		CHECK(m->s.frame == 39+i);
	}
	G_Damage(m, NULL, NULL, NULL, NULL, 381, 0, MOD_SHOTGUN);
	CHECK(m->s.generic1 == WIRED_Q1_GIB1);
	// Simulate a stalled flight by pinning its trajectory clock. No
	// landing poses may run before support, even after a long delay.
	wired_attack_target(player, 210);
	m = SPAWN("targetname", "stuck", "classname", "q1_monster_demon1", "origin", "80 554 24.125");
	m->s.groundEntityNum = ENTITYNUM_WORLD;
	m->behaviorState->enemy = 0;
	for (int i = 0; i < 10; ++i) {
		level.time += 100;
		if (i > 3) m->s.pos.trTime = level.time;
		G_RunBehavior(m);
		CHECK(m->s.frame == 27+i);
	}
	CHECK(m->behaviorState->nextThink == level.time + 3000);
	CHECK((m->s.generic1 & WIRED_NEXT_POSE) && m->s.torsoAnim == 9);
	level.time += 2999;
	m->s.pos.trTime = level.time;
	G_RunBehavior(m);
	CHECK(m->s.frame == 36);
	level.time++;
	for (int i = 0; i < 4; ++i) {
		if (i) level.time += 100;
		m->s.pos.trTime = level.time;
		G_RunBehavior(m);
		CHECK(m->s.frame == 27+i);
	}
	CHECK(m->s.pos.trDelta[0] == 600 && m->s.pos.trDelta[2] == 250);
	G_Damage(m, NULL, NULL, NULL, NULL, 300, 0, MOD_SHOTGUN);
	CHECK(m->physicsObject && m->s.pos.trType == TR_GRAVITY && m->s.frame == 45);
	level.time += 50;
	G_RunItem(m);
	CHECK(m->r.currentOrigin[0] > 80);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Demon combat\n");
}
