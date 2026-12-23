// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static int wired_test_sound_count(void) {
	int count = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i)
		if (g_entities[i].inuse && g_entities[i].s.eType == ET_EVENTS + EV_GENERAL_SOUND) ++count;
	return count;
}

static void wired_test_clip_events(void) {
	const int rates[] = {30, 60, 144, 250};
	gentity_t *player = wired_test_observer_player();
	wired_attack_target(player, 144);
	for (int r = 0; r < ARRAY_LEN(rates); ++r) {
		gentity_t *m = SPAWN("targetname", "clock", "classname", "q1_monster_army",
		                     "origin", "80 554 24.125");
		CHECK(m);
		behaviorState_t *bs = m->behaviorState;
		bs->enemy = 0;
		bs->difficultySkill = 3;
		for (int i = 0; i < 32 && !bs->action.kind; ++i) {
			level.time += 100;
			G_RunBehavior(m);
		}
		CHECK(bs->action.kind && m->s.frame == 81);
		int start = level.time, hp = player->health, sounds = wired_test_sound_count();
		int flashes = 0, lit = 0, hits = 0, at = 0;
		for (int i = 1; i * 1000 < 900 * rates[r]; ++i) {
			level.time = start + i * 1000 / rates[r];
			int before = player->health;
			G_RunBehavior(m);
			G_RunBehavior(m); // Re-entering a tick cannot retrigger an event.
			if (player->health != before) {
				at = level.time - start;
				++hits;
				CHECK(m->s.origin2[WIRED_SHOT_AT] == level.time);
				CHECK(m->s.generic1 & WIRED_LOOK);
				CHECK(m->s.frame == 85 && bs->bbInt[BB_LAST_ATTACK] == level.time);
			}
			if (m->s.constantLight && !lit) ++flashes;
			lit = m->s.constantLight != 0;
		}
		CHECK(hits == 1 && hp - player->health == 16 && flashes == 1);
		CHECK(wired_test_sound_count() - sounds == 1);
		CHECK(at >= 400 && at < 400 + (999 + rates[r]) / rates[r]);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "MEASURE Soldier %d Hz fire=%d ms hits=%d flashes=%d\n",
		        rates[r], at, hits, flashes);
		G_FreeEntity(m);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster clip events\n");
}
