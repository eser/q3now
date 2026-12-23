// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_personality(void) {
	CHECK(trap_Nav_IsReady() && level.maxclients == 1);
	gentity_t *player = wired_test_observer_player();
	wired_attack_target(player, 320);
	gentity_t *cover = NULL, *pursue = NULL;
	// Same sight, health, position and tick. Only one solid actor at a time.
	for (int i = 0; i < 16 && (!cover || !pursue); ++i) {
		gentity_t *m = SPAWN("targetname", "individual", "classname", "q1_monster_army",
		                     "origin", "80 554 24.125");
		CHECK(m && m->behaviorState);
		m->targetname = NULL;
		behaviorState_t *bs = m->behaviorState;
		wired_personality_t initial = bs->personality;
		CHECK(initial.base[WI_COURAGE] >= 25 && initial.base[WI_COURAGE] <= 75);
		behaviorState_t legacy;
		CHECK(Behavior_SaveSlot(m, &legacy, sizeof(legacy)));
		Behavior_ReleaseState(m);
		CHECK(Behavior_LoadSlot(m, &legacy, WIRED_LEGACY_BEHAVIOR_BYTES));
		bs = m->behaviorState;
		CHECK(!memcmp(&initial, &bs->personality, sizeof(initial)));
		m->health = 9;
		bs->enemy = 0;
		bs->nextThink = level.time;
		bs->bbInt[BB_Q1_ATTACK_READY] = level.time + 10000;
		wired_observe(&bs->observation, 0, WI_OBS_SIGHT, player->r.currentOrigin, level.time);
		G_RunBehavior(m);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "TEST soldier %d courage=%d aggression=%d state=%d\n",
		        m->s.number, initial.base[WI_COURAGE], initial.base[WI_AGGRESSION], bs->state);
		trap_UnlinkEntity(m);
		if (!cover && bs->state == BSTATE_TAKECOVER) cover = m;
		else if (!pursue && bs->state == BSTATE_HUNT) pursue = m;
		else G_FreeEntity(m);
	}
	CHECK(cover && pursue);
	wired_personality_t before = cover->behaviorState->personality;
	CHECK(memcmp(&before, &pursue->behaviorState->personality, sizeof(before)));
	G_FreeEntity(pursue);
	trap_LinkEntity(cover);
	for (int i = 0; i < 60 && cover->behaviorState->state == BSTATE_TAKECOVER; ++i)
		wired_retreat_tick(cover);
	wired_personality_t after = cover->behaviorState->personality;
	CHECK(!memcmp(before.base, after.base, sizeof(after.base)));
	CHECK(after.learned[WI_COURAGE] > 0 && after.learned[WI_COURAGE] <= WIRED_LEARNING_LIMIT);
	int saved = level.time;
	CHECK(G_Save_Command("savecampaign"));
	cover->behaviorState->personality = before;
	trap_Cvar_Set("g_resumeCampaign", "e1m1");
	CHECK(wired_resume_campaign(0) == saved);
	CHECK(cover->behaviorState && !memcmp(&after, &cover->behaviorState->personality, sizeof(after)));
	// Replay one sound against the same fresh ally cue, varying curiosity alone.
	behaviorState_t *listener = cover->behaviorState;
	listener->enemy = 0;
	listener->personality.base[WI_LOYALTY] = 50;
	listener->personality.base[WI_CURIOSITY] = 49;
	wired_observe(&listener->observation, 0, WI_OBS_ALERT, player->r.currentOrigin, level.time);
	vec3_t step;
	VectorCopy(cover->r.currentOrigin, step);
	step[0] += 24;
	trap_WCE_EmitEvent(WCE_PLAYER_FOOTSTEP, 0, 0, step, 0, 0, 0, NULL);
	CHECK(wired_observation_source(&listener->observation) == WI_OBS_ALERT);
	listener->personality.base[WI_CURIOSITY] = 51;
	trap_WCE_EmitEvent(WCE_PLAYER_FOOTSTEP, 0, 0, step, 0, 0, 0, NULL);
	CHECK(wired_observation_source(&listener->observation) == WI_OBS_SOUND);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster personality\n");
}
