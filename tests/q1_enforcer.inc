// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_enforcer(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	// Reload the entire campaign while the first laser is in flight.
	CHECK(level.maxclients == 1);
	g_cheats.integer = 1;
	player->client->pers.localClient = qtrue;
	player->client->pers.connected = CON_CONNECTED;
	wired_attack_target(player, 180);
	const int poses[] = {31,32,33,34,35,36,37,38,35,36,37,38,39,40};
	for (int nightmare = 0; nightmare <= 2; ++nightmare) {
		gentity_t *m = SPAWN("targetname", "guard", "classname", "q1_monster_enforcer", "origin", "80 554 24.125");
		if (trap_FS_FOpenFile("characters/enforcer/models/body.mdl", NULL, FS_READ) <= 0) {
			CHECK(!m);
			Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Enforcer absent\n");
			return;
		}
		CHECK(m && m->behaviorState && m->health == 80 && m->r.maxs[2] == 40);
		m->behaviorState->enemy = 0;
		m->behaviorState->difficultySkill = nightmare ? 5 : 3;
		wired_rng_seed_libc(1);
		gentity_t *bolt = NULL, *wall = NULL;
		for (int i = 0; i < (nightmare == 1 ? 28 : 14); ++i) {
			int frame = i % 14;
			if (nightmare == 2 && i == 10) {
				// Block the second bolt and the final CheckRefire line of sight.
				wall = G_Spawn();
				VectorSet(wall->r.mins, -2, -30, -24);
				VectorSet(wall->r.maxs, 2, 30, 40);
				wall->r.contents = CONTENTS_SOLID;
				vec3_t between = {140, 554, 24.125};
				G_SetOrigin(wall, between);
				trap_LinkEntity(wall);
			}
			level.time += 100;
			G_RunBehavior(m);
			CHECK(m->s.frame == poses[frame] && (m->s.generic1 & WIRED_NEXT_POSE));
			CHECK(m->s.torsoAnim == poses[MIN(frame+1,13)]-31);
			CHECK(!!m->s.constantLight == (frame == 5 || frame == 9));
			if (frame == 5 || frame == 9) {
				bolt = G_Find(NULL, FOFS(classname), "q1_laser");
				CHECK(bolt && bolt->parent == m && bolt->s.modelindex && bolt->s.constantLight);
				CHECK(bolt->damage == 15 && bolt->s.pType == PROJ_LASER && !bolt->splashDamage);
				CHECK(bolt->nextthink == level.time+5000 && bolt->s.pos.trTime == level.time);
				CHECK(bolt->s.pos.trDelta[0] == 600 && bolt->s.pos.trDelta[2] == 0);
				CHECK(bolt->s.pos.trBase[0] == 110 && bolt->s.pos.trBase[1] == 545.5f);
				CHECK(bolt->s.pos.trBase[2] == 40.125f);
				if (!nightmare && i == 5) {
					int savedTime = level.time;
					CHECK(G_Save_Command("savecampaign"));
					G_FreeEntity(bolt);
					level.time += 100;
					trap_Cvar_Set("g_resumeCampaign", "e1m1");
					CHECK(wired_resume_campaign(0) == savedTime);
					CHECK(bolt->inuse && bolt->parent == m);
				}
			} else if (bolt) {
				int hp = player->health;
				int calls = wired_voice_events("sound/enforcer/enfstop.opus");
				G_RunMissile(bolt);
				CHECK(player->health == hp - (wall ? 0 : 15) && bolt->freeAfterEvent);
				// The trace stops just short of x=138 and snaps toward the muzzle.
				if (wall) CHECK(bolt->r.currentOrigin[0] == 129 || bolt->r.currentOrigin[0] == 130);
				CHECK(!bolt->s.constantLight && !bolt->s.modelindex);
				CHECK(wired_voice_events("sound/enforcer/enfstop.opus") == calls+1);
				G_FreeEntity(bolt);
				bolt = NULL;
			} else CHECK(!G_Find(NULL, FOFS(classname), "q1_laser"));
		}
		level.time += 100;
		G_RunBehavior(m);
		CHECK(!(m->s.generic1 & WIRED_NEXT_POSE));
		if (wall) G_FreeEntity(wall);
		G_FreeEntity(m);
	}
	int pains = 0, deaths = 0;
	for (int trial = 1; trial <= 128 && pains != 15; ++trial) {
		gentity_t *m = SPAWN("targetname", "guard", "classname", "q1_monster_enforcer", "origin", "80 554 24.125");
		const int first[] = {66, 70, 75, 83}, count[] = {4, 5, 8, 19};
		wired_rng_seed_libc(trial);
		Behavior_Q1Pain(m, 1);
		int variant = m->behaviorState->painChain - 1;
		CHECK(variant >= 0 && variant < 4);
		pains |= 1 << variant;
		CHECK(m->pain_debounce_time == level.time + (variant == 3 ? 2000 : 1000));
		for (int i = 0; i < count[variant]; ++i) {
			level.time += 100;
			G_RunBehavior(m);
			CHECK(m->s.frame == first[variant] + i);
		}
		G_FreeEntity(m);
	}
	CHECK(pains == 15);
	for (int trial = 0; trial <= 32 && deaths != 3; ++trial) {
		gentity_t *m = SPAWN("targetname", "guard", "classname", "q1_monster_enforcer", "origin", "80 554 24.125");
		gentity_t *pack = NULL;
		wired_rng_seed_libc(trial);
		G_Damage(m, NULL, NULL, NULL, NULL, trial ? 115 : 116, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
		if (!trial) {
			CHECK(m->s.eType == ET_INVISIBLE && !m->r.contents && !wired_count_packs(&pack));
			G_FreeEntity(m);
			continue;
		}
		int first = m->s.frame;
		CHECK(first == 41 || first == 55);
		deaths |= first == 41 ? 1 : 2;
		for (int i = 0; i < 14; ++i) {
			G_RunThink(m);
			CHECK(m->s.frame == first + MIN(i, first == 41 ? 13 : 10));
			CHECK(m->r.contents == (i < 2 ? CONTENTS_BODY : 0));
			CHECK(wired_count_packs(&pack) == (i >= 2));
			level.time += 100;
		}
		playerState_t *ps = &player->client->ps;
		ps->ammo[WP_LIGHTNING_GUN] = 10;
		ps->stats[STAT_WEAPONS] &= ~(1 << WP_LIGHTNING_GUN);
		CHECK(pack && pack->count == 5 && pack->touch);
		pack->touch(pack, player, NULL);
		CHECK(ps->ammo[WP_LIGHTNING_GUN] == 15 && !(ps->stats[STAT_WEAPONS] & (1 << WP_LIGHTNING_GUN)));
		if (pack->inuse) G_FreeEntity(pack);
		G_FreeEntity(m);
	}
	CHECK(deaths == 3);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Enforcer combat\n");
}
