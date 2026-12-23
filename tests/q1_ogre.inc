// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_ogre(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	// Exercise the highest serialized action ID and the live projectile
	// across a full campaign reload, not just a behavior slot copy.
	CHECK(level.maxclients == 1);
	g_cheats.integer = 1;
	player->client->pers.localClient = qtrue;
	player->client->pers.connected = CON_CONNECTED;
	wired_attack_target(player, 180);
	gentity_t *thrower = SPAWN("targetname", "saved", "classname", "q1_monster_ogre", "origin", "40 554 24.125");
	CHECK(thrower && thrower->behaviorState);
	thrower->behaviorState->enemy = 0;
	for (int i = 0; i < 4; ++i) {
		level.time += 100;
		G_RunBehavior(thrower);
	}
	gentity_t *live = G_Find(NULL, FOFS(classname), "q1_ogre_grenade");
	CHECK(live && live->parent == thrower && thrower->s.frame == 63);
	int savedTime = level.time;
	wired_action_t action = thrower->behaviorState->action;
	CHECK(action.kind && G_Save_Command("savecampaign"));
	G_FreeEntity(live);
	thrower->health = 0;
	level.time += 100;
	trap_Cvar_Set("g_resumeCampaign", "e1m1");
	CHECK(wired_resume_campaign(0) == savedTime);
	CHECK(thrower->behaviorState && !memcmp(&action, &thrower->behaviorState->action, sizeof(action)));
	CHECK(live->inuse && live->parent == thrower && live->nextthink == savedTime + 2500 && live->think);
	level.time += 100;
	G_RunBehavior(thrower);
	CHECK(thrower->s.frame == 64 && !G_Find(live, FOFS(classname), "q1_ogre_grenade"));
	G_FreeEntity(live);
	G_FreeEntity(thrower);
	int seen = 0;
	for (int trial = 1; trial <= 32 && seen != 3; trial++) {
		wired_attack_target(player, 144);
		gentity_t *m = SPAWN("targetname", "saw", "classname", "q1_monster_ogre", "origin", "80 554 24.125");
		CHECK(m && m->health == 200 && m->behaviorState);
		m->behaviorState->enemy = 0;
		m->behaviorState->bbInt[BB_Q1_ATTACK_READY] = level.time + 3000;
		wired_rng_seed_libc(trial);
		int calls = wired_voice_events("sound/ogre/ogsawatk.opus");
		int first = 0;
		for (int step = 1; step <= 14; step++) {
			int hp = player->health;
			level.time = MAX(level.time + 100, m->behaviorState->nextThink);
			G_RunBehavior(m);
			if (step == 1) first = m->s.frame;
			Com_Log(SEV_INFO, LOG_CH(ch_game), "OG seed=%d step=%d pose=%d dmg=%d\n", trial, step, m->s.frame, hp-player->health);
			CHECK(first == 33 || first == 47);
			CHECK(m->s.frame == first + step - 1);
			CHECK(wired_voice_events("sound/ogre/ogsawatk.opus") == calls + 1);
			int contact = step >= (first == 33 ? 5 : 6) && step <= 11;
			CHECK((hp > player->health) == contact && hp-player->health <= 12);
			if (step == 11 && first == 47) {
				int wait = m->behaviorState->nextThink - level.time;
				CHECK(wait >= 100 && wait <= 300);
			}
		}
		seen |= first == 33 ? 1 : 2;
		G_FreeEntity(m);
	}
	CHECK(seen == 3);
	for (int impact = 0; impact <= 1; impact++) {
		wired_attack_target(player, 180);
		gentity_t *m = SPAWN("targetname", "grenadier", "classname", "q1_monster_ogre_marksman", "origin", "40 554 24.125");
		CHECK(m && m->behaviorState);
		m->behaviorState->enemy = 0;
		int start = level.time + 100, calls = wired_voice_events("sound/weapons/grenade.opus");
		int poses[] = {61,62,62,63,64,65,66};
		for (int i = 0; i < (impact ? 6 : ARRAY_LEN(poses)); ++i) {
			level.time += 100;
			G_RunBehavior(m);
			Com_Log(SEV_INFO, LOG_CH(ch_game), "OG tick=%d pose=%d light=%d\n", i, m->s.frame, m->s.constantLight);
			CHECK(m->s.frame == poses[i] && !!m->s.constantLight == (i == 3));
			CHECK(wired_voice_events("sound/weapons/grenade.opus") == calls + (i >= 3));
			if (i == 3) {
				behaviorState_t saved;
				CHECK(Behavior_SaveSlot(m, &saved, sizeof(saved)));
				Behavior_ReleaseState(m);
				CHECK(Behavior_LoadSlot(m, &saved, sizeof(saved)));
			}
		}
		int cooldown = m->behaviorState->bbInt[BB_Q1_ATTACK_READY] - start;
		CHECK(cooldown >= 1000 && cooldown <= 3000);
		gentity_t *bolt = G_Find(NULL, FOFS(classname), "q1_ogre_grenade");
		CHECK(bolt && bolt->parent == m && bolt->s.pType == PROJ_GRENADE);
		CHECK(bolt->s.pos.trTime == start + 300 && bolt->nextthink == start + 2800);
		CHECK(bolt->s.pos.trDelta[0] == 600 && bolt->s.pos.trDelta[2] == 200);
		CHECK(bolt->s.pos.trType == TR_GRAVITY && bolt->s.eFlags & EF_GRENADE_BOUNCE);
		int hp = player->health;
		if (impact) {
			// Sweep the last 20 ms of the arc into the player's hull.
			level.time = start + 520;
			level.previousTime = level.time - 20;
			BG_EvaluateTrajectory(&bolt->s.pos, level.previousTime, bolt->r.currentOrigin);
			G_RunMissile(bolt);
		} else {
			// Sweep the falling arc into the floor before checking the fuse.
			vec3_t above = {140, 554, 12};
			VectorCopy(above, bolt->r.currentOrigin);
			VectorCopy(above, bolt->s.pos.trBase);
			VectorSet(bolt->s.pos.trDelta, 100, 0, -300);
			bolt->s.pos.trTime = level.previousTime = level.time;
			level.time += 50;
			int bounce = wired_voice_events("sound/weapons/bounce.opus");
			G_RunMissile(bolt);
			CHECK(bolt->s.pos.trDelta[2] > 0 && bolt->s.pos.trDelta[0] == 100 && !bolt->freeAfterEvent);
			CHECK(wired_voice_events("sound/weapons/bounce.opus") == bounce + 1);
			vec3_t rest = {141,554,28};
			G_SetOrigin(bolt, rest);
			level.time = bolt->nextthink;
			G_RunThink(bolt);
		}
		Com_Log(SEV_INFO, LOG_CH(ch_game), "OG impact=%d damage=%d\n", impact, hp-player->health);
		CHECK(bolt->freeAfterEvent && hp-player->health == (impact ? 27 : 20));
		G_FreeEntity(bolt);
		G_FreeEntity(m);
	}
	// Moving beyond reach cancels contacts, not the committed animation.
	wired_attack_target(player, 144);
	gentity_t *saw = SPAWN("targetname", "far", "classname", "q1_monster_ogre", "origin", "80 554 24.125");
	CHECK(saw && saw->behaviorState);
	saw->behaviorState->enemy = 0;
	level.time += 100;
	G_RunBehavior(saw);
	CHECK(saw->s.frame == 33 || saw->s.frame == 47);
	wired_attack_target(player, 480);
	int hp = player->health;
	for (int i = 1; i <= 10; ++i) {
		level.time += 100;
		G_RunBehavior(saw);
		CHECK(player->health == hp);
	}
	G_Damage(saw, NULL, NULL, NULL, NULL, saw->health + 81, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
	CHECK(saw->s.eType == ET_INVISIBLE && !saw->r.contents);
	G_FreeEntity(saw);
	wired_attack_target(player, 180);
	int pains = 0, deaths = 0;
	for (int trial = 1; trial <= 64 && (pains != 31 || deaths != 3); trial++) {
		gentity_t *m = SPAWN("targetname", "hurt", "classname", "q1_monster_ogre", "origin", "80 554 24.125");
		CHECK(m && m->behaviorState);
		wired_rng_seed_libc(trial);
		Behavior_Q1Pain(m, 1);
		int chain = m->behaviorState->painChain;
		CHECK(chain >= 1 && chain <= 5);
		pains |= 1 << (chain - 1);
		CHECK(m->pain_debounce_time == level.time + (chain <= 3 ? 1000 : 2000));
		G_RunBehavior(m);
		const int first[] = {67,72,75,81,97};
		CHECK(m->s.frame == first[chain-1]);
		if (chain >= 4) {
			behaviorState_t saved;
			CHECK(Behavior_SaveSlot(m, &saved, sizeof(saved)));
			Behavior_ReleaseState(m);
			CHECK(Behavior_LoadSlot(m, &saved, sizeof(saved)));
			level.time += 100;
			G_RunBehavior(m);
			CHECK(m->s.frame == first[chain-1] + 1 && m->s.pos.trDelta[0] < 0);
		}
		G_Damage(m, NULL, NULL, NULL, NULL, m->health + 80, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
		CHECK(m->s.frame == 112 || m->s.frame == 126);
		deaths |= m->s.frame == 112 ? 1 : 2;
		gentity_t *pack = NULL;
		for (int i = 0; i < 2; i++) {
			CHECK(wired_count_packs(&pack) == 0 && m->r.contents == CONTENTS_BODY);
			level.time += 100;
			G_RunThink(m);
		}
		CHECK(!m->r.contents && wired_count_packs(&pack) == 1);
		CHECK(pack->count == 2 && pack->item == BG_FindItem("Rockets") && pack->touch);
		playerState_t *ps = &player->client->ps;
		ps->ammo[WP_ROCKET_LAUNCHER] = 5;
		ps->stats[STAT_WEAPONS] &= ~(1 << WP_ROCKET_LAUNCHER);
		pack->touch(pack, player, NULL);
		CHECK(ps->ammo[WP_ROCKET_LAUNCHER] == 7 && !(ps->stats[STAT_WEAPONS] & (1 << WP_ROCKET_LAUNCHER)));
		if (pack->inuse) G_FreeEntity(pack);
		G_FreeEntity(m);
	}
	CHECK(pains == 31 && deaths == 3);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Ogre combat\n");
}
