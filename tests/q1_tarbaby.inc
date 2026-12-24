// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_tarbaby(void) {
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
	// Nearby E1M1 guards are within splash radius. Isolate the kill count.
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i)
		if (g_entities[i].flags & FL_Q1MONSTER) g_entities[i].takedamage = qfalse;
	wired_attack_target(player, 180);
	for (int trial = 0; trial < 4; ++trial) {
		gentity_t *m = SPAWN("targetname", "blob", "classname", "q1_monster_tarbaby", "origin", "80 554 24.125");
		if (trap_FS_FOpenFile("characters/tarbaby/models/body.mdl", NULL, FS_READ) <= 0) {
			CHECK(!m);
			Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Tarbaby absent\n");
			return;
		}
		CHECK(m && m->health == 80 && m->r.maxs[2] == 40);
		m->behaviorState->enemy = 0;
		m->s.groundEntityNum = ENTITYNUM_WORLD;
		wired_rng_seed_libc(1);
		int hp = player->health;
		if (trial != 2) {
			Behavior_Q1Pain(m, 10);
			CHECK(!m->behaviorState->painChain);
			for (int i = 0; i < 10; ++i) {
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == 25 + i && m->r.currentOrigin[0] == 80);
			}
			for (int i = 0; i < 5; ++i) {
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == 50 + i && (m->s.generic1 & WIRED_NEXT_POSE));
				CHECK((m->s.pos.trType == TR_GRAVITY) == (i == 4));
			}
			CHECK(m->s.pos.trDelta[0] == 600 && m->s.pos.trBase[2] == 25.125f);
			CHECK(m->s.pos.trDelta[2] >= 200 && m->s.pos.trDelta[2] <= 350);
			if (trial == 3) {
				// Pin the trajectory in free space for four complete flight
				// cycles. The final fly4 immediately executes jump5.
				for (int i = 1; i <= 17; ++i) {
					level.time += 100;
					m->s.pos.trTime = level.time;
					VectorSet(m->s.pos.trBase, 80, 554, 40);
					G_RunBehavior(m);
					if (i == 1) CHECK(m->s.frame == 55);
					else if (i < 17) CHECK(m->s.frame == 56 + (i - 2) % 4);
					else CHECK(m->s.frame == 54 && m->s.pos.trBase[2] == 41 && m->s.pos.trDelta[0] == 600);
				}
				G_FreeEntity(m);
				continue;
			}
			if (!trial) {
				int saved = level.time;
				CHECK(G_Save_Command("savecampaign"));
				G_FreeEntity(m);
				level.time += 100;
				trap_Cvar_Set("g_resumeCampaign", "e1m1");
				CHECK(wired_resume_campaign(0) == saved && m->s.pos.trType == TR_GRAVITY);
			}
			gentity_t *peer = NULL;
			if (trial) {
				wired_attack_target(player, 205);
				peer = SPAWN("targetname", "peer", "classname", "q1_monster_tarbaby", "origin", "180 554 24.125");
				CHECK(peer);
			}
			int hit = wired_voice_events("sound/blob/hit1.opus");
			int land = wired_voice_events("sound/blob/land1.opus");
			for (int i = 1; i <= 12; ++i) {
				level.time += 10;
				G_RunBehavior(m);
			}
			CHECK(m->s.frame == 55 && m->s.pos.trDelta[0] == -300);
			if (peer) {
				CHECK(peer->health == 80 && player->health == hp);
				CHECK(wired_voice_events("sound/blob/land1.opus") == land + 1);
				G_FreeEntity(peer);
				wired_attack_target(player, 180);
			} else {
				CHECK(hp - player->health >= 10 && hp - player->health <= 20);
				CHECK(wired_voice_events("sound/blob/hit1.opus") == hit + 1);
				int launch = level.time - 120, restarted = 0;
				for (int i = 0; i < 180; ++i) {
					level.time += 10;
					G_RunBehavior(m);
					if (!restarted && m->s.frame == 50) restarted = level.time;
					if (restarted && m->s.frame == 54) break;
				}
				CHECK(restarted > launch && level.time == restarted + 400 && m->s.pos.trType == TR_GRAVITY);
				G_FreeEntity(m);
				continue;
			}
		}
		int kills = level.numMonstersKilled, voices = wired_voice_events("sound/blob/death1.opus");
		G_Damage(m, NULL, NULL, NULL, NULL, 500, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
		CHECK(!m->takedamage && m->s.frame == 60 && level.numMonstersKilled == kills + 1);
		CHECK(m->nextthink == level.time + 100 && wired_voice_events("sound/blob/death1.opus") == voices);
		if (trial == 2) {
			int saved = level.time;
			CHECK(G_Save_Command("savecampaign"));
			G_FreeEntity(m);
			level.time += 100;
			trap_Cvar_Set("g_resumeCampaign", "e1m1");
			CHECK(wired_resume_campaign(0) == saved && m->inuse);
		}
		level.time += 99;
		G_RunThink(m);
		CHECK(m->inuse && player->health == hp);
		level.time++;
		if (trial == 1) G_RunItem(m);
		else G_RunThink(m);
		CHECK(!m->inuse && wired_voice_events("sound/blob/death1.opus") == voices + 1);
		CHECK(level.numMonstersKilled == kills + 1);
		CHECK(player->health < hp);
		if (trial == 2) CHECK(hp - player->health == 69);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Tarbaby combat\n");
}
