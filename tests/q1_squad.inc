// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_squad(void) {
	gentity_t *player = wired_test_observer_player();
	wired_attack_target(player, 320);
	gentity_t *spotter = SPAWN("targetname", "spotter", "classname", "q1_monster_army",
	                          "origin", "260 554 24.125", "squad", "7");
	gentity_t *ally = SPAWN("targetname", "receiver", "classname", "q1_monster_army",
	                       "origin", "80 554 24.125", "squad", "7");
	gentity_t *other = SPAWN("targetname", "outsider", "classname", "q1_monster_army",
	                        "origin", "35 526 24.125", "squad", "8");
	CHECK(spotter && ally && other && G_SameSquad(spotter, ally) && !G_SameSquad(spotter, other));
	G_RunBehavior(spotter);
	CHECK(wired_observation_source(&spotter->behaviorState->observation) == WI_OBS_SIGHT);
	int sent = level.time;
	wired_attack_target(player, 340);
	wired_retreat_tick(ally);
	G_RunBehavior(other);
	behaviorState_t *bs = ally->behaviorState;
	CHECK(wired_observation_source(&bs->observation) == WI_OBS_PING && bs->state == BSTATE_QUERY);
	CHECK(bs->observation.observedAt == sent && bs->observation.origin[0] == 320 && !bs->bbInt[BB_LAST_ATTACK]);
	CHECK(!other->behaviorState->observation.stamp && other->behaviorState->enemy == ENTITYNUM_NONE);
	level.time = sent + WI_CUE_MEMORY_MS;
	G_RunBehavior(ally);
	CHECK(!bs->observation.stamp && !ally->navFollower);
	wired_team_ping(spotter, 0, player->r.currentOrigin);
	wired_retreat_tick(ally);
	CHECK(wired_observation_source(&bs->observation) == WI_OBS_PING);
	ally->squad = 8;
	wired_retreat_tick(ally);
	CHECK(!bs->observation.stamp && !ally->navFollower);
	ally->squad = 7;
	wired_team_ping(spotter, 0, player->r.currentOrigin);
	spotter->squad = 8;
	wired_retreat_tick(ally);
	CHECK(!bs->observation.stamp);
	G_FreeEntity(spotter);
	G_FreeEntity(ally);
	G_FreeEntity(other);

	wired_attack_target(player, 320);
	enum { COMPETE, CANCEL, CHANGE, EXPIRE, DEATH };
	for (int cause = COMPETE; cause <= DEATH; ++cause) {
		gentity_t *owner = SPAWN("targetname", "owner", "classname", "q1_monster_army",
		                        "origin", "80 554 24.125", "squad", "7");
		gentity_t *peer = SPAWN("targetname", "peer", "classname", "q1_monster_army",
		                       "origin", "40 600 24.125", "squad", "7");
		CHECK(owner && peer);
		wired_injure(owner, player);
		CHECK(owner->behaviorState->state == BSTATE_TAKECOVER && owner->navFollower);
		vec3_t seeds[2];
		VectorCopy(owner->navGoal, seeds[0]);
		VectorCopy(owner->navGoal, seeds[1]);
		seeds[1][0] += 2;
		wired_tactical_result_t out;
		wired_rank_points(peer, player->r.currentOrigin, WI_HIDE, seeds, 2, &out);
		CHECK(out.accepted == 0 && out.points[0].reason == WI_RESERVED && out.points[1].reason == WI_RESERVED);
		if (cause == COMPETE) {
			wired_injure(peer, player);
			CHECK(peer->behaviorState->state == BSTATE_TAKECOVER && peer->navFollower);
			CHECK(Distance(peer->navGoal, owner->navGoal) >= 32);
			G_FreeEntity(owner);
			G_FreeEntity(peer);
			continue;
		}
		if (cause == CANCEL) {
			player->squad = 7;
			G_RunBehavior(owner);
			CHECK(!owner->navFollower && owner->behaviorState->state == BSTATE_IDLE);
			player->squad = 0;
		}
		if (cause == CHANGE) {
			owner->squad = 8;
			wired_retreat_tick(owner);
		}
		if (cause == EXPIRE) {
			level.time += 1499;
			wired_rank_points(peer, player->r.currentOrigin, WI_HIDE, seeds, 1, &out);
			CHECK(out.points[0].reason == WI_RESERVED);
			level.time++;
		}
		if (cause == DEATH) G_Damage(owner, player, player, NULL, NULL, 10, DAMAGE_NO_KNOCKBACK, MOD_MACHINEGUN);
		CHECK(wired_rank_points(peer, player->r.currentOrigin, WI_HIDE, seeds, 1, &out) == 1);
		G_FreeEntity(owner);
		G_FreeEntity(peer);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS squad pings and reservations\n");
}
