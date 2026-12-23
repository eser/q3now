// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_attack_target(gentity_t *player, float x) {
	vec3_t at = {x, 554, 24.125};
	G_SetOrigin(player, at);
	VectorCopy(at, player->client->ps.origin);
	VectorClear(player->client->ps.velocity);
	trap_LinkEntity(player);
}

static void wired_test_knight(gentity_t *player) {
	const char *sword1 = "sound/knight/sword1.opus", *sword2 = "sound/knight/sword2.opus";
	for (int scenario = 0; scenario < 3; ++scenario) {
		int side = scenario == 1;
		wired_attack_target(player, side ? 160 : 135);
		gentity_t *m = SPAWN("targetname", "blade", "classname", "q1_monster_knight", "origin", "80 554 24.125");
		CHECK(m && m->health == 75 && m->behaviorState);
		m->s.groundEntityNum = ENTITYNUM_WORLD;
		behaviorState_t *bs = m->behaviorState;
		bs->enemy = 0;
		int sounds = wired_voice_events(sword1) + wired_voice_events(sword2);
		int hits = 0;
		for (int frame = 1; frame <= (side ? 11 : 10); ++frame) {
			if (scenario == 2 && frame == 5) wired_attack_target(player, 280);
			int hp = player->health;
			level.time += 100;
			G_RunBehavior(m);
			Com_Log(SEV_INFO, LOG_CH(ch_game), "Knight side=%d frame=%d mdl=%d pos=%s damage=%d\n",
			        side, frame, m->s.frame, vtos(m->r.currentOrigin), hp - player->health);
			CHECK(bs->action.kind && m->s.frame == (side ? 17 : 42) + frame - 1);
			CHECK(wired_voice_events(sword1) + wired_voice_events(sword2) == sounds + 1);
			if (side && frame == 3) CHECK(m->r.currentOrigin[1] > 554);
			int strike = side ? frame >= 5 && frame <= 9 : frame >= 6 && frame <= 8;
			CHECK((bs->bbInt[BB_LAST_ATTACK] == level.time) == strike);
			if (!strike || scenario == 2) CHECK(hp == player->health);
			if (hp != player->health) {
				CHECK(hp - player->health >= 1 && hp - player->health <= 9);
				hits++;
			}
			if (strike && hits == 1) {
				behaviorState_t saved;
				int after = player->health;
				CHECK(Behavior_SaveSlot(m, &saved, sizeof(saved)));
				Behavior_ReleaseState(m);
				CHECK(Behavior_LoadSlot(m, &saved, sizeof(saved)));
				bs = m->behaviorState;
				G_RunBehavior(m);
				CHECK(bs->action.cursor == frame && player->health == after);
			}
		}
		CHECK(hits == (scenario == 2 ? 0 : side ? 5 : 3));
		G_FreeEntity(m);
	}
	trap_UnlinkEntity(player);
	int deaths = 0;
	for (int trial = 0; trial < 32 && deaths != 3; ++trial) {
		int gib = trial == 0;
		gentity_t *m = SPAWN("targetname", "wounded", "classname", "q1_monster_knight", "origin", "80 554 24.125");
		CHECK(m);
		int voices = wired_voice_events("sound/knight/khurt.opus");
		Behavior_Q1Pain(m, 5);
		CHECK(m->behaviorState->painChain && m->pain_debounce_time == level.time + 1000);
		Behavior_Q1Pain(m, 5);
		CHECK(wired_voice_events("sound/knight/khurt.opus") == voices + 1);
		int calls = wired_voice_events("sound/knight/kdeath.opus");
		G_Damage(m, NULL, NULL, NULL, NULL, m->health + 40 + gib, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
		CHECK(wired_voice_events("sound/knight/kdeath.opus") == calls + !gib);
		if (gib) {
			CHECK(m->s.eType == ET_INVISIBLE && !m->r.contents);
		} else {
			CHECK(m->s.frame == 76 || m->s.frame == 86);
			deaths |= m->s.frame == 76 ? 1 : 2;
			for (int tick = 1; tick <= 2; ++tick) {
				level.time += 100;
				G_RunThink(m);
				CHECK(m->r.contents == (tick == 1 ? CONTENTS_BODY : 0));
			}
		}
		G_FreeEntity(m);
	}
	CHECK(deaths == 3);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Knight swings, flyby, pain and death\n");
}

static void wired_test_monster_attacks(void) {
	gentity_t *player = &g_entities[0];
	player->inuse = player->takedamage = qtrue;
	player->client = &level.clients[0];
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;

	enum { NORMAL, NIGHTMARE, BLOCKED, ALLY, RETARGET, SCRIPT, DEATH, SCENARIOS };
	for (int scenario = NORMAL; scenario < SCENARIOS; scenario++) {
		wired_attack_target(player, 144);
		gentity_t *m = SPAWN("targetname", "gunner", "classname", "q1_monster_army",
		                     "origin", "80 554 24.125");
		CHECK(m);
		behaviorState_t *bs = m->behaviorState;
		bs->difficultySkill = scenario == NORMAL ? 3 : 5;
		bs->enemy = 0;
		int initial = player->health;
		gentity_t *wall = G_Spawn();
		VectorSet(wall->r.mins, -2, -30, -24);
		VectorSet(wall->r.maxs, 2, 30, 40);
		wall->r.contents = CONTENTS_SOLID;
		vec3_t between = {112, 554, 24.125};
		G_SetOrigin(wall, between);
		trap_LinkEntity(wall);
		G_RunBehavior(m);
		CHECK(!bs->action.kind);
		trap_UnlinkEntity(wall);

		// A clear lane alone must not bypass the attack deadline.
		bs->bbInt[BB_Q1_ATTACK_READY] = level.time + 300;
		for (int i = 0; i < 2; i++) {
			level.time += 100;
			G_RunBehavior(m);
			CHECK(!bs->action.kind && !bs->bbInt[BB_LAST_ATTACK]);
		}

		// Selection is probabilistic. Only the sequence after selection is fixed.
		for (int attempt = 0; attempt < 32 && !bs->action.kind; attempt++) {
			level.time += 100;
			G_RunBehavior(m);
		}
		CHECK(bs->action.kind && m->s.frame == 81 && !m->navFollower);
		int first = level.time;
		CHECK(bs->bbInt[BB_Q1_ATTACK_READY] >= first + 1000 && bs->bbInt[BB_Q1_ATTACK_READY] <= first + 2000);
		for (int i = 1; i <= 6; i++) {
			level.time = first + i * 100;
			if (scenario >= RETARGET && i == 4) {
				// Interrupt between decision ticks, 25 ms before the fire event.
				level.time -= 25;
				if (scenario == RETARGET) {
					gentity_t *other = &g_entities[1];
					CHECK(level.maxclients > 1 && !other->inuse);
					other->client = &level.clients[1];
					other->client->sess.sessionTeam = TEAM_FREE;
					other->health = 100;
					other->inuse = qtrue;
					bs->enemy = 1;
					G_RunBehavior(m);
					CHECK(bs->enemy == 1 && !bs->action.kind);
					other->inuse = qfalse;
					other->health = 0;
					bs->enemy = 0;
				} else if (scenario == SCRIPT) {
					bs->scripted = qtrue;
					G_RunBehavior(m);
					CHECK(bs->state == BSTATE_IDLE && !bs->action.kind);
					bs->scripted = qfalse;
				} else {
					m->health = 0;
					m->die(m, player, player, 100, MOD_SHOTGUN);
					CHECK(!m->aiThink && !bs->action.kind);
				}
				level.time += 25;
				G_RunBehavior(m);
				CHECK(!bs->action.kind && !m->s.constantLight);
				if (scenario == DEATH) {
					CHECK((m->s.legsAnim & ~ANIM_TOGGLEBIT) == MANIM_DEATH && m->s.time2 == m->s.frame + 1);
					CHECK(m->r.contents == CONTENTS_BODY);
				} else CHECK(!m->s.time2 || ((m->s.legsAnim & ~ANIM_TOGGLEBIT) == MANIM_STAND &&
				                      m->s.frame < 8 && m->s.time2 <= 8));
				CHECK(player->health == initial && !bs->bbInt[BB_LAST_ATTACK]);
				break;
			}
			if (scenario == BLOCKED && i == 4) trap_LinkEntity(wall);
			if (scenario == ALLY && i == 4) m->squad = player->squad = 7;
			G_RunBehavior(m);
			if (scenario == ALLY && i == 4) {
				CHECK(!bs->action.kind && player->health == initial);
				break;
			}
			CHECK(m->s.frame == 81 + i && m->s.time2 == 81 + i);
			if (i < 4) CHECK(player->health == initial && !bs->bbInt[BB_LAST_ATTACK]);
			if (i == 4) {
				CHECK(bs->bbInt[BB_LAST_ATTACK] == level.time && m->s.constantLight);
				CHECK(player->health == initial - (scenario == BLOCKED ? 0 : 16));
				int hp = player->health;
				behaviorState_t saved;
				CHECK(Behavior_SaveSlot(m, &saved, sizeof(saved)));
				Behavior_ReleaseState(m);
				CHECK(Behavior_LoadSlot(m, &saved, sizeof(saved)));
				bs = m->behaviorState;
				G_RunBehavior(m);
				CHECK(bs->action.cursor == 5 && player->health == hp);
			}
		}
		if (scenario == NIGHTMARE) {
			CHECK(bs->action.kind && bs->action.cursor);
			// Legacy saves used the second byte as a refire latch.
			behaviorState_t old;
			CHECK(Behavior_SaveSlot(m, &old, sizeof(old)));
			CHECK(sizeof(old.action) == 4);
			old.action.kind = bs->action.kind;
			old.action.target = 1;
			old.action.cursor = 0;
			wired_action_t before = bs->action;
			Behavior_ReleaseState(m);
			CHECK(Behavior_LoadSlot(m, &old, sizeof(old)));
			bs = m->behaviorState;
			CHECK(!memcmp(&before, &bs->action, sizeof(before)));
			VectorClear(player->client->ps.velocity);
			for (int i = 0; i < 9; i++) {
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == 81 + i);
			}
			CHECK(player->health == initial - 32);
			CHECK(bs->bbInt[BB_LAST_ATTACK] == first + 1100);
		}
		if (scenario < ALLY) {
			for (int tick = 0; tick < (scenario == NIGHTMARE ? 1 : 3); tick++) {
				level.time += 100;
				G_RunBehavior(m);
			}
			CHECK(!bs->action.kind && !bs->action.cursor && !m->s.constantLight);
			CHECK((m->s.legsAnim & ~ANIM_TOGGLEBIT) == MANIM_STAND && m->s.frame < 8 &&
			      m->s.time2 > 0 && m->s.time2 <= 8);
			CHECK(player->health == initial - (scenario == BLOCKED ? 0 : scenario == NIGHTMARE ? 32 : 16));
		}
		player->squad = 0;
		G_FreeEntity(wall);
		G_FreeEntity(m);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster shotgun and refire\n");

	for (int leap = 0; leap <= 2; leap++) {
		wired_attack_target(player, leap ? 210 : 160);
		gentity_t *m = SPAWN("targetname", "hound", "classname", "q1_monster_dog",
		                     "origin", "80 554 24.125");
		CHECK(m);
		m->s.groundEntityNum = ENTITYNUM_WORLD;
		behaviorState_t *bs = m->behaviorState;
		bs->enemy = 0;
		int initial = player->health;
		G_RunBehavior(m);
		CHECK(bs->action.kind && m->s.frame == (leap ? 60 : 0));
		if (!leap) {
			for (int i = 1; i <= 7; i++) {
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == i);
				if (i < 3) CHECK(player->health == initial);
				if (i == 3) CHECK(player->health < initial && bs->bbInt[BB_LAST_ATTACK] == level.time);
			}
			CHECK(bs->bbInt[BB_LAST_ATTACK] == level.time - 400);
		} else {
			CHECK(m->s.pos.trType == TR_STATIONARY);
			CHECK(m->s.origin2[WIRED_LEAP_AT] == level.time);
			level.time += 100;
			G_RunBehavior(m);
			CHECK(m->s.frame == 61 && m->s.pos.trType == TR_GRAVITY && player->health == initial);
			CHECK(m->s.pos.trDelta[0] == 300 && m->s.pos.trDelta[2] == 200);
			if (leap == 2) {
				// The hull lands on a narrow lip, but all four feet hang
				// over its edges. Retry the jump after one decision tick.
				gentity_t *lip = G_Spawn();
				vec3_t base = {80, 554, 0};
				VectorSet(lip->r.mins, -8, -8, -1);
				VectorSet(lip->r.maxs, 8, 8, 32);
				lip->r.contents = CONTENTS_SOLID;
				G_SetOrigin(lip, base);
				trap_LinkEntity(lip);
				VectorSet(m->r.currentOrigin, 80, 554, 57);
				VectorCopy(m->r.currentOrigin, m->s.pos.trBase);
				VectorSet(m->s.pos.trDelta, 0, 0, -100);
				trap_LinkEntity(m);
				level.time += 25;
				G_RunBehavior(m);
				CHECK(m->s.groundEntityNum == lip->s.number && bs->action.kind && !bs->action.cursor);
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == 60 && m->s.pos.trType == TR_STATIONARY);
				level.time += 100;
				G_RunBehavior(m);
				CHECK(m->s.frame == 61 && m->s.pos.trType == TR_GRAVITY && player->health == initial);
				G_FreeEntity(lip);
				G_FreeEntity(m);
				continue;
			}
			for (int i = 0; i < 40 && m->s.pos.trType == TR_GRAVITY; i++) {
				level.time += 25;
				G_RunBehavior(m);
			}
			CHECK(m->s.groundEntityNum == ENTITYNUM_WORLD && !bs->action.kind);
			CHECK(!m->s.origin2[WIRED_LEAP_AT]);
			CHECK(bs->nextThink == level.time + 100);
			level.time += 99;
			G_RunBehavior(m);
			CHECK(!bs->action.kind);
			CHECK(initial - player->health >= 10 && initial - player->health <= 20);
		}
		G_FreeEntity(m);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster bite and leap\n");
	wired_test_knight(player);
}

static int wired_count_packs(gentity_t **pack) {
	int found = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *item = &g_entities[i];
		if (item->inuse && item->s.eType == ET_ITEM && (item->s.eFlags & EF_BACKPACK)) {
			*pack = item;
			++found;
		}
	}
	return found;
}

static void wired_test_monster_deaths(void) {
	gentity_t *pack = NULL;
	for (int dog = 0; dog < 2; ++dog) {
		int variants = 0;
		for (int trial = 0; trial < 32 && variants != 3; ++trial) {
			gentity_t *m = SPAWN("targetname", "victim", "classname", dog ? "q1_monster_dog" : "q1_monster_army",
			                     "origin", "120 554 24.125");
			CHECK(m && m->r.contents == CONTENTS_BODY);
			int start = level.time;
			float x = m->r.currentOrigin[0];
			const char *death = dog ? "sound/dog/ddeath.opus" : "sound/soldier/death1.opus";
			int calls = wired_voice_events(death);
			G_Damage(m, NULL, NULL, NULL, NULL, m->health + (trial ? 35 : 36), DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
			CHECK(!m->aiThink && !m->takedamage);
			CHECK(wired_voice_events(death) == calls + (trial != 0));
			if (!trial) {
				CHECK(m->s.eType == ET_INVISIBLE && !m->r.contents && !wired_count_packs(&pack));
				G_FreeEntity(m);
				continue;
			}
			int first = m->s.frame;
			CHECK(first == 8 || first == (dog ? 17 : 18));
			variants |= first == 8 ? 1 : 2;
			int count = dog ? 9 : first == 8 ? 10 : 11;
			for (int tick = 0; tick <= 44; ++tick) {
				level.time = start + tick * 25;
				G_RunThink(m);
				CHECK(m->s.frame == first + MIN(tick / 4, count - 1));
				CHECK(m->r.contents == ((!dog && tick < 8) ? CONTENTS_BODY : 0));
				CHECK(wired_count_packs(&pack) == (!dog && tick >= 8));
			}
			CHECK(fabs(m->r.currentOrigin[0] - x + (first == 18 ? 25 : 0)) < 0.01f);
			CHECK(m->think == G_FreeEntity && m->nextthink == start + 2000);
			if (!dog) {
				gentity_t *player = &g_entities[0];
				playerState_t *ps = &player->client->ps;
				ps->ammo[WP_SHOTGUN] = 10;
				ps->stats[STAT_WEAPONS] &= ~(1 << WP_SHOTGUN);
				CHECK(pack && pack->touch && pack->count == 5);
				pack->touch(pack, player, NULL);
				CHECK(ps->ammo[WP_SHOTGUN] == 15 && !(ps->stats[STAT_WEAPONS] & (1 << WP_SHOTGUN)));
				if (pack->inuse) G_FreeEntity(pack);
			}
			G_FreeEntity(m);
		}
		CHECK(variants == 3);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster death chains\n");
}

static void wired_test_death_save(void) {
	gentity_t *m = SPAWN("targetname", "fallen", "classname", "q1_monster_army",
	                     "origin", "120 554 24.125");
	CHECK(m);
	G_Damage(m, NULL, NULL, NULL, NULL, m->health, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
	level.time += 100;
	G_RunThink(m);
	CHECK(m->r.contents == CONTENTS_BODY && (m->s.frame == 9 || m->s.frame == 19));
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS saved death windup\n");
}

static void wired_test_death_resume(void) {
	gentity_t *m = G_Find(NULL, FOFS(targetname), "fallen"), *pack = NULL;
	CHECK(m && m->think && m->r.contents == CONTENTS_BODY && !wired_count_packs(&pack));
	level.time = m->s.time + 100;
	G_RunThink(m);
	CHECK(!m->r.contents && wired_count_packs(&pack) == 1 && pack->count == 5);
	level.time += 900;
	G_RunThink(m);
	CHECK(wired_count_packs(&pack) == 1 && m->think == G_FreeEntity);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS restored death drop\n");
}
