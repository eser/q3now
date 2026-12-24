// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_shalrath(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	// Reload with the homing callback pending.
	CHECK(level.maxclients == 1);
	g_cheats.integer = 1;
	player->client->pers.localClient = qtrue;
	player->client->pers.connected = CON_CONNECTED;
	wired_attack_target(player, 180);
	for (int trial = 0; trial < 3; ++trial) {
		gentity_t *m = SPAWN("targetname", "guard", "classname", "q1_monster_shalrath", "origin", "80 554 24.125");
		if (trap_FS_FOpenFile("characters/shalrath/models/body.mdl", NULL, FS_READ) <= 0) {
			CHECK(!m);
			Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Shalrath absent\n");
			return;
		}
		CHECK(m && m->health == 400 && m->r.maxs[0] == 32 && m->r.maxs[2] == 48);
		m->behaviorState->enemy = 0;
		m->behaviorState->difficultySkill = trial == 1 ? 5 : 3;
		wired_rng_seed_libc(1);
		int windup = wired_voice_events("sound/shalrath/attack.opus");
		int shots = wired_voice_events("sound/shalrath/attack2.opus");
		gentity_t *bolt = NULL;
		for (int i = 0; i < 11; ++i) {
			level.time += 100;
			G_RunBehavior(m);
			CHECK(m->s.frame == i && !!m->s.constantLight == (i == 8));
			CHECK(wired_voice_events("sound/shalrath/attack.opus") == windup + 1);
			CHECK(wired_voice_events("sound/shalrath/attack2.opus") == shots + (i >= 8));
			if (i < 8) CHECK(!G_Find(NULL, FOFS(classname), "vore_ball"));
			if (i == 8) {
				bolt = G_Find(NULL, FOFS(classname), "vore_ball");
				CHECK(bolt && bolt->parent == m && bolt->enemy == player && bolt->s.modelindex);
				CHECK(bolt->splashDamage == 40 && bolt->splashRadius == 80);
				CHECK(bolt->s.pType == PROJ_VORE && bolt->nextthink == level.time + 200);
				CHECK(bolt->s.pos.trBase[2] == 34.125f && bolt->s.apos.trDelta[0] == 300);
				CHECK(fabsf(VectorLength(bolt->s.pos.trDelta) - 400) < 0.01f);
				CHECK(fabsf(bolt->s.pos.trDelta[2] - 39.80f) < 0.01f);
				if (!trial) {
					int saved = level.time;
					CHECK(G_Save_Command("savecampaign"));
					G_FreeEntity(bolt);
					level.time += 100;
					trap_Cvar_Set("g_resumeCampaign", "e1m1");
					CHECK(wired_resume_campaign(0) == saved);
					CHECK(bolt->inuse && bolt->enemy == player && bolt->parent == m);
					CHECK(bolt->think == wired_q1_home && bolt->nextthink == saved + 200);
				}
			} else if (bolt) {
				if (trial == 1 && i == 10) {
					player->r.currentOrigin[1] += 32;
					trap_LinkEntity(player);
				}
				G_RunMissile(bolt);
				CHECK(bolt->inuse && !bolt->freeAfterEvent);
			}
		}
		CHECK(bolt->s.pos.trTime == level.time && bolt->nextthink == level.time + 200);
		CHECK(fabsf(VectorLength(bolt->s.pos.trDelta) - 250) < 0.01f && bolt->s.pos.trDelta[2] < 0);
		int hp = player->health;
		if (!trial) {
			int hits = wired_voice_events("sound/weapons/r_exp3.opus");
			level.time += 100;
			G_RunMissile(bolt);
			CHECK(bolt->freeAfterEvent && !bolt->think && !bolt->s.modelindex);
			CHECK(wired_voice_events("sound/weapons/r_exp3.opus") == hits + 1);
			CHECK(hp - player->health >= 28 && hp - player->health <= 33);
			G_FreeEntity(bolt);
		} else if (trial == 1) {
			// Sidestep after the first turn. The missile follows after the shooter dies.
			G_Damage(m, NULL, NULL, NULL, NULL, 490, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
			CHECK(!m->r.contents && m->s.frame == 16);
			float vy = bolt->s.pos.trDelta[1];
			CHECK(vy > 0);
			wired_attack_target(player, 80);
			for (int i = 1; i <= 6; ++i) {
				level.time += 100;
				G_RunThink(m);
				CHECK(m->s.frame == 16 + i);
				if (i == 3) player->health = 0;
				if (i <= 4) G_RunMissile(bolt);
				if (i == 1) CHECK(bolt->s.pos.trDelta[1] == vy);
				if (i == 2) CHECK(bolt->s.pos.trDelta[1] < 0 && bolt->s.pos.trDelta[0] < 0);
				if (i == 4) CHECK(!bolt->inuse);
			}
			player->health = hp;
			wired_attack_target(player, 180);
		} else {
			// A Zombie intercepting a shot takes 110 damage before the blast.
			wired_attack_target(player, 80);
			gentity_t *z = SPAWN("targetname", "shield", "classname", "q1_monster_zombie", "origin", "180 554 24.125");
			CHECK(z && bolt->damage == 110);
			level.time += 100;
			G_RunMissile(bolt);
			CHECK(bolt->freeAfterEvent && z->s.eType == ET_INVISIBLE && !z->r.contents);
			G_FreeEntity(z);
			G_FreeEntity(bolt);
			wired_attack_target(player, 180);
			Behavior_Q1Pain(m, 1);
			CHECK(m->pain_debounce_time == level.time + 3000);
			for (int i = 0; i < 5; ++i) {
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == 11 + i);
			}
			G_Damage(m, NULL, NULL, NULL, NULL, 491, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
			CHECK(m->s.eType == ET_INVISIBLE && !m->r.contents && m->s.generic1 == WIRED_Q1_GIB);
		}
		G_FreeEntity(m);
	}
	trap_UnlinkEntity(player);
	player->client->pers.connected = CON_DISCONNECTED;
	player->inuse = qfalse;
	player->health = 0;
	gentity_t *corner = SPAWN("targetname", "vore_patrol", "classname", "q1_path_corner", "origin", "180 554 24");
	gentity_t *walker = SPAWN("targetname", "patroller", "classname", "q1_monster_shalrath",
	                          "target", "vore_patrol", "origin", "80 554 24.125");
	CHECK(corner && walker);
	walker->behaviorState->nextThink = level.time;
	const int steps[] = {6, 4, 0, 0, 0, 0, 5, 6, 5, 0, 4, 5};
	float x = walker->r.currentOrigin[0];
	for (int i = 0; i <= 12; ++i) {
		G_RunBehavior(walker);
		CHECK((walker->s.legsAnim & ~ANIM_TOGGLEBIT) == MANIM_WALK);
		CHECK(walker->s.frame == 23 + (i + 1) % 12);
		// The swept move is interpolated over the next 100 ms.
		CHECK(fabsf(walker->r.currentOrigin[0] - x) < 0.01f);
		x += steps[i % 12];
		level.time += 100;
	}
	G_FreeEntity(walker);
	G_FreeEntity(corner);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Shalrath combat\n");
}
