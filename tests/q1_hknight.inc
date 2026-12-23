// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_hell_knight(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	wired_attack_target(player, 130);
	gentity_t *m = SPAWN("targetname", "hell", "classname", "q1_monster_hell_knight", "origin", "80 554 24.125");
	if (trap_FS_FOpenFile("characters/hknight/models/body.mdl", NULL, FS_READ) <= 0) {
		CHECK(!m);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Hell Knight absent\n");
		return;
	}
	CHECK(m && m->health == 250 && m->behaviorState);
	m->behaviorState->enemy = 0;
	const int first[] = {112,122,133,112};
	const int length[] = {10,11,22,10};
	for (int attack = 0; attack < 4; ++attack) {
		if (attack == 1) {
			// The next actor inherits the map-wide swing rotation.
			G_FreeEntity(m);
			m = SPAWN("targetname", "hell", "classname", "q1_monster_hell_knight", "origin", "80 554 24.125");
			CHECK(m);
			m->behaviorState->enemy = 0;
		}
		int calls = wired_voice_events("sound/hknight/slash1.opus");
		for (int frame = 1; frame <= length[attack]; ++frame) {
			int hp = player->health;
			level.time += 100;
			G_RunBehavior(m);
			Com_Log(SEV_INFO, LOG_CH(ch_game), "HK attack=%d frame=%d mdl=%d damage=%d\n", attack, frame, m->s.frame, hp-player->health);
			CHECK(m->s.frame == first[attack] + frame - 1);
			int hit = attack == 2 ? ((frame >= 4 && frame <= 6) || (frame >= 10 && frame <= 12) ||
			                         (frame >= 17 && frame <= 19)) : frame >= 5 && frame <= 9;
			CHECK((hp > player->health) == hit && hp-player->health <= 9);
			CHECK(wired_voice_events("sound/hknight/slash1.opus") == calls + 1);
		}
		level.time += 100;
		G_RunBehavior(m);
	}
	G_FreeEntity(m);
	int seen = 0;
	for (int trial = 1; trial <= 32 && seen != 3; ++trial) {
		wired_attack_target(player, 220);
		m = SPAWN("targetname", "hell", "classname", "q1_monster_hell_knight", "origin", "80 554 24.125");
		CHECK(m);
		m->behaviorState->enemy = 0;
		wired_rng_seed_libc(trial);
		level.time += 100;
		G_RunBehavior(m);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "HK trial=%d mdl=%d state=%d nav=%d\n", trial,m->s.frame,m->behaviorState->state,m->navFollower);
		if (m->s.frame == 63 && !(seen & 1)) {
			seen |= 1;
			CHECK(m->behaviorState->bbInt[BB_Q1_ATTACK_READY] == level.time + 2000);
			for (int frame = 2; frame <= 16; ++frame) {
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == 62 + frame);
				CHECK((m->behaviorState->bbInt[BB_LAST_ATTACK] == level.time) == (frame >= 6 && frame <= 11));
			}
		} else if (m->s.frame == 155 && !(seen & 2)) {
			seen |= 2;
			int calls = wired_voice_events("sound/hknight/attack1.opus");
			for (int frame = 2; frame <= 11; ++frame) {
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == 154 + frame);
				CHECK(wired_voice_events("sound/hknight/attack1.opus") == calls + MAX(0, frame - 5));
				if (frame == 8) {
					behaviorState_t saved;
					CHECK(Behavior_SaveSlot(m, &saved, sizeof(saved)));
					Behavior_ReleaseState(m);
					CHECK(Behavior_LoadSlot(m, &saved, sizeof(saved)));
					G_RunBehavior(m);
					CHECK(m->behaviorState->action.cursor == 8);
				}
			}
			int shots = 0;
			gentity_t *center = NULL;
			for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
				gentity_t *bolt = &g_entities[i];
				if (!bolt->inuse || bolt->parent != m || bolt->s.eType != ET_MISSILE) continue;
				CHECK(bolt->s.pType == PROJ_SPIKE && bolt->damage == 9 && bolt->s.modelindex);
				float yaw = AngleNormalize180(vectoyaw(bolt->s.pos.trDelta));
				Com_Log(SEV_INFO, LOG_CH(ch_game), "HK shot %d time=%d yaw=%.2f speed=%.2f\n",
				        i,bolt->s.pos.trTime,yaw,VectorLength(bolt->s.pos.trDelta));
				int index = 5 - (level.time + 6000 - bolt->nextthink) / 100;
				CHECK(fabsf(yaw - (index - 2)*6) < 0.5f && fabsf(VectorLength(bolt->s.pos.trDelta) - 300) < 2);
				CHECK(index >= 0 && index < 6 && !(shots & (1 << index)));
				shots |= 1 << index;
				if (index == 2) center = bolt;
				else G_FreeEntity(bolt);
			}
			CHECK(shots == 63 && center);
			int hp = player->health;
			level.time += 80;
			G_RunMissile(center);
			CHECK(hp - player->health == 9 && !center->s.constantLight && !center->s.modelindex);
		}
		G_FreeEntity(m);
	}
	CHECK(seen == 3);
	for (int gib = 0; gib < 2; ++gib) {
		m = SPAWN("targetname", "hell", "classname", "q1_monster_hell_knight", "origin", "80 554 24.125");
		CHECK(m);
		int voices = wired_voice_events("sound/hknight/pain1.opus");
		Behavior_Q1Pain(m, 30);
		CHECK(m->behaviorState->painChain && m->pain_debounce_time == level.time + 1000);
		Behavior_Q1Pain(m, 30);
		CHECK(wired_voice_events("sound/hknight/pain1.opus") == voices + 1);
		G_Damage(m, NULL, NULL, NULL, NULL, m->health + 40 + gib, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
		if (gib) {
			CHECK(m->s.eType == ET_INVISIBLE && !m->r.contents);
			CHECK(m->s.modelindex == G_ModelIndex("progs/h_hellkn.mdl"));
		} else {
			CHECK(m->s.frame == 42 || m->s.frame == 54);
			for (int tick = 1; tick <= 2; ++tick) {
				level.time += 100;
				G_RunThink(m);
				CHECK(m->r.contents == (tick == 1 ? CONTENTS_BODY : 0));
			}
		}
		G_FreeEntity(m);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Hell Knight combat\n");
}
