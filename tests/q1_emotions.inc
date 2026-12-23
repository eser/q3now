// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_fire_sound(gentity_t *player) {
	trap_WCE_EmitEvent(WCE_PLAYER_ATTACK_PRIMARY, 0, 0, player->r.currentOrigin, WP_MACHINEGUN, 0, 0, NULL);
}

static void wired_test_advance(gentity_t *m, int until, int fps) {
	int start = level.time;
	for (int i = 1; level.time < until; ++i) {
		level.time = MIN(until, start + i * 1000 / fps);
		G_RunBehavior(m);
	}
}

static void wired_test_emotions(void) {
	gentity_t *player = wired_test_observer_player();
	wired_attack_target(player, 144);
	gentity_t *m = SPAWN("targetname", "listener", "classname", "q1_monster_army", "origin", "80 554 24.125");
	gentity_t *ally = SPAWN("targetname", "support", "classname", "q1_monster_army", "origin", "35 526 24.125");
	CHECK(m && ally);
	behaviorState_t *bs = m->behaviorState;
	wired_emotions_t *e = &bs->emotions;
	CHECK(e->morale == 50 && !e->fear && !e->anger && !e->stress);
	behaviorState_t old;
	CHECK(Behavior_SaveSlot(m, &old, sizeof(old)));
	old.personality.learned[WI_COURAGE] = 3;
	Behavior_ReleaseState(m);
	CHECK(Behavior_LoadSlot(m, &old, WIRED_PERSONALITY_BEHAVIOR_BYTES));
	bs = m->behaviorState;
	e = &bs->emotions;
	CHECK(bs->personality.learned[WI_COURAGE] == 3 && e->morale == 50 && !e->stress);
	bs->personality.learned[WI_COURAGE] = 0;
	memset(bs->personality.base, 50, WI_TRAITS);
	bs->enemy = 0;
	wired_observe(&bs->observation, 0, WI_OBS_SIGHT, player->r.currentOrigin, level.time);
	// Two pellets and the matching report count as one shot for this listener.
	wired_shot_begin(player);
	G_Damage(m, player, player, NULL, NULL, 2, DAMAGE_NO_KNOCKBACK, MOD_SHOTGUN);
	wired_emotions_t hit = *e;
	CHECK(hit.fear && hit.anger && hit.stress && hit.morale < 50);
	G_Damage(m, player, player, NULL, NULL, 2, DAMAGE_NO_KNOCKBACK, MOD_SHOTGUN);
	wired_test_fire_sound(player);
	wired_shot_end();
	CHECK(m->health == 26 && !memcmp(&hit, e, sizeof(hit)));
	// A second shot at the same simulation time is independent.
	wired_test_fire_sound(player);
	CHECK(e->stress > hit.stress && wired_observation_source(&bs->observation) == WI_OBS_SIGHT);
	// First sight of the common enemy helps the observer exactly once.
	int morale = e->morale;
	ally->behaviorState->enemy = 0;
	ally->behaviorState->bbInt[BB_Q1_ATTACK_READY] = level.time + 10000;
	G_RunBehavior(ally);
	CHECK(e->morale > morale);
	wired_emotions_t supported = *e;
	wired_retreat_tick(ally);
	CHECK(!memcmp(e, &supported, sizeof(supported)));
	G_Damage(ally, player, player, NULL, NULL, 40, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
	CHECK(e->morale < supported.morale && e->fear > supported.fear && e->anger > supported.anger);
	wired_emotions_t loss = *e;
	G_Damage(ally, player, player, NULL, NULL, 40, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
	CHECK(!memcmp(e, &loss, sizeof(loss)));

	// A visible enemy squad casualty and a loss behind a closed door
	// must not reach this observer.
	gentity_t *rival = SPAWN("targetname", "rival", "classname", "q1_monster_army", "origin", "35 526 24.125");
	CHECK(rival);
	rival->squad = 42;
	G_Damage(rival, player, player, NULL, NULL, 40, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
	CHECK(!memcmp(e, &loss, sizeof(loss)));
	gentity_t *remote = SPAWN("targetname", "remote", "classname", "q1_monster_army", "origin", "240 554 24.125");
	CHECK(remote);
	G_Damage(remote, player, player, NULL, NULL, 40, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
	CHECK(!memcmp(e, &loss, sizeof(loss)));

	// Replay from the exact campaign snapshot, including the outstanding calm delay.
	int saved = level.time;
	bs->nextThink = bs->bbInt[BB_Q1_ATTACK_READY] = saved + 60000;
	CHECK(G_Save_Command("savecampaign"));
	const int rates[] = {30, 60, 250};
	wired_emotions_t expected = {0};
	for (int i = 0; i < ARRAY_LEN(rates); ++i) {
		trap_Cvar_Set("g_resumeCampaign", "e1m1");
		CHECK(wired_resume_campaign(0) == saved);
		bs = m->behaviorState;
		e = &bs->emotions;
		CHECK(!memcmp(e, &loss, sizeof(loss)));
		wired_test_advance(m, saved + WIRED_CALM_DELAY_MS, rates[i]);
		CHECK(!memcmp(e, &loss, sizeof(loss)));
		wired_test_advance(m, saved + 2317, rates[i]);
		CHECK(e->stress < loss.stress && e->fear < loss.fear && e->morale > loss.morale);
		wired_test_fire_sound(player);
		wired_test_advance(m, saved + 4451, rates[i]);
		if (!i) expected = *e;
		CHECK(!memcmp(e, &expected, sizeof(expected)) && e->stress > 0);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "TEST %d Hz fear=%d anger=%d stress=%d morale=%d\n",
		        rates[i], e->fear, e->anger, e->stress, e->morale);
		wired_test_advance(m, saved + 32000, rates[i]);
		CHECK(!e->fear && !e->anger && !e->stress && e->morale == 50);
	}
	// The same pressure elicits different responses without changing the cue.
	memset(bs->personality.base, 0, WI_TRAITS);
	wired_test_fire_sound(player);
	wired_emotions_t timid = *e;
	*e = (wired_emotions_t){.morale = 50};
	memset(bs->personality.base, 100, WI_TRAITS);
	wired_test_fire_sound(player);
	CHECK(e->fear < timid.fear && e->anger > timid.anger && e->stress < timid.stress);
	for (int i = 0; i < 120; ++i) wired_test_fire_sound(player);
	CHECK(e->stress == 100 && e->fear == 100 && e->anger == 100);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster emotions\n");
}
