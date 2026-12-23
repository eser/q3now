// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_patrol(void) {
	gentity_t *first = SPAWN("targetname", "post1", "classname", "q1_path_corner",
	                        "target", "post2", "wait", "0.3", "origin", "80 554 24");
	gentity_t *last = SPAWN("targetname", "post2", "classname", "q1_path_corner", "origin", "154 554 24");
	gentity_t *m = SPAWN("targetname", "patroller", "classname", "q1_monster_army",
	                    "target", "post1", "squad", "7", "origin", "80 554 24.125");
	CHECK(first && last && m);
	behaviorState_t *bs = m->behaviorState;
	bs->nextThink = level.time;
	G_RunBehavior(m);
	CHECK(bs->patrolCorner == last->s.number && !m->navFollower && m->s.time2);
	int stand = m->s.frame;
	level.time += 100;
	G_RunBehavior(m);
	CHECK(!m->navFollower && m->s.frame == stand + 1);
	level.time += 200;
	G_RunBehavior(m);
	CHECK(m->navFollower && m->s.frame == 90 && (m->s.legsAnim & ~ANIM_TOGGLEBIT) == MANIM_WALK);
	for (int i = 0; i < 60 && m->navFollower; ++i) {
		level.time += 100;
		G_RunBehavior(m);
	}
	CHECK(bs->patrolCorner == -1 && !m->navFollower && m->r.currentOrigin[0] >= 129);
	CHECK((m->s.legsAnim & ~ANIM_TOGGLEBIT) == MANIM_STAND);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS timed monster patrol\n");

	m->attackMode = ATTACK_RANGED; // Exercise a nonzero legacy fallback independently of the attack chain.
	int pain1 = wired_voice_events("sound/soldier/pain1.opus");
	int pain2 = wired_voice_events("sound/soldier/pain2.opus");
	Behavior_Q1Pain(m, 10);
	CHECK(bs->painChain && !bs->painFrame);
	CHECK(wired_voice_events("sound/soldier/pain1.opus") == pain1 + (bs->painChain == 1));
	CHECK(wired_voice_events("sound/soldier/pain2.opus") == pain2 + (bs->painChain != 1));
	// Force both recoil directions independent of the seed.
	bs->painChain = 1;
	float start = m->r.currentOrigin[0];
	for (int i = 0; i < 7; ++i) {
		level.time += 100;
		G_RunBehavior(m);
	}
	CHECK(fabs(m->r.currentOrigin[0] - start + 1) < 0.01 && !bs->painChain);
	CHECK(fabs(m->r.currentAngles[YAW]) < 0.01);
	bs->painChain = 2;
	G_RunBehavior(m);
	level.time += 100;
	G_RunBehavior(m);
	CHECK(m->s.frame == 47 && m->s.time2 == 47 && m->s.pos.trDelta[0] == 130);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster pain and forward\n");
}

static void wired_test_patrol_resume(void) {
	gentity_t *m = G_Find(NULL, FOFS(targetname), "patroller");
	CHECK(m && m->behaviorState && wired_monster_bound(m->s.number));
	behaviorState_t *bs = m->behaviorState;
	CHECK(m->r.linked && m->r.contents == CONTENTS_BODY && m->r.mins[0] < 0);
	CHECK(m->squad == 7 && m->attackMode == ATTACK_RANGED);
	CHECK(bs->patrolCorner == -1 && bs->painChain == 2 && bs->painFrame == 2);
	float start = m->r.currentOrigin[0];
	level.time = m->navLegEnd;
	G_RunBehavior(m);
	CHECK(fabs(m->r.currentOrigin[0] - start - 13) < 0.01 && m->s.frame == 48);
	CHECK(m->s.pos.trDelta[0] == 90);
	// BHV5 ends after commitment. Loading the shorter record into a
	// reused slot must not inherit a previous guard's stagger or patrol.
	behaviorState_t saved;
	CHECK(Behavior_SaveSlot(m, &saved, sizeof(saved)));
	Behavior_ReleaseState(m);
	CHECK(Behavior_LoadSlot(m, &saved, WIRED_COMMITMENT_BEHAVIOR_BYTES));
	bs = m->behaviorState;
	CHECK(!bs->patrolCorner && !bs->patrolResume && !bs->painChain && !bs->painFrame);
	CHECK(!memcmp(&bs->commitment, &saved.commitment, sizeof(bs->commitment)));
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS monster world resume\n");
}
