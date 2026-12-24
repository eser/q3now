// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_zombie(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	// Reload the entire campaign during the non-solid hold.
	CHECK(level.maxclients == 1);
	g_cheats.integer = 1;
	player->client->pers.localClient = qtrue;
	player->client->pers.connected = CON_CONNECTED;
	wired_attack_target(player, 180);
	gentity_t *m = SPAWN("targetname", "fallen", "classname", "q1_monster_zombie", "origin", "80 554 24.125");
	CHECK(m && Behavior_Q1Revives(m) && m->health == 60 && m->r.maxs[2] == 40);
	int kills = level.numMonstersKilled;
	for (int i = 0; i < 10; ++i) {
		G_Damage(m, NULL, NULL, NULL, NULL, 8, 0, MOD_MACHINEGUN);
		CHECK(m->health == 60 && !m->behaviorState->painChain);
	}
	G_Damage(m, NULL, NULL, NULL, NULL, 25, 0, MOD_SHOTGUN);
	CHECK(m->health == 60 && m->behaviorState->painChain == 5);
	for (int i = 0; i <= 10; ++i) {
		level.time += 100;
		G_RunBehavior(m);
		CHECK(m->s.frame == 162+i);
		CHECK(m->r.contents == (i < 9 ? CONTENTS_BODY : 0));
	}
	int savedTime = level.time;
	CHECK(G_Save_Command("savecampaign"));
	m->health = 0;
	level.time += 100;
	trap_Cvar_Set("g_resumeCampaign", "e1m1");
	CHECK(wired_resume_campaign(0) == savedTime);
	CHECK(m->behaviorState && m->behaviorState->painChain == 5 && !m->r.contents && m->health == 60);
	level.time += 5000;
	G_RunBehavior(m);
	CHECK(m->s.frame == 172 && !m->r.contents);
	wired_attack_target(player, m->r.currentOrigin[0]);
	level.time += 100;
	G_RunBehavior(m);
	CHECK(!m->r.contents && m->s.frame == 173);
	wired_attack_target(player, 180);
	level.time += 100;
	G_RunBehavior(m);
	CHECK(!m->r.contents && m->s.frame == 172);
	level.time += 5100;
	G_RunBehavior(m);
	CHECK(m->r.contents == CONTENTS_BODY && m->s.frame == 173);
	for (int i = 12; i <= 30; ++i) {
		level.time += 100;
		G_RunBehavior(m);
		if (i < 30) CHECK(m->s.frame == 162+i);
	}
	CHECK(!m->behaviorState->painChain && level.numMonstersKilled == kills);
	G_Damage(m, NULL, NULL, NULL, NULL, 9, 0, MOD_SHOTGUN);
	int flinch = m->behaviorState->painChain;
	CHECK(flinch >= 1 && flinch <= 4);
	G_Damage(m, NULL, NULL, NULL, NULL, 24, 0, MOD_SHOTGUN);
	CHECK(m->behaviorState->painChain == flinch && m->pain_debounce_time == level.time + 3000);
	for (int i = 0; i < 29 && m->behaviorState->painChain; ++i) {
		G_RunBehavior(m);
		level.time += 100;
	}
	CHECK(!m->behaviorState->painChain);
	G_Damage(m, NULL, NULL, NULL, NULL, 9, 0, MOD_SHOTGUN);
	CHECK(m->behaviorState->painChain == 5);
	G_Damage(m, NULL, NULL, NULL, NULL, 59, 0, MOD_SHOTGUN);
	CHECK(m->health == 60 && m->behaviorState->painChain == 5);
	int gibs = wired_voice_events("sound/zombie/z_gib.opus");
	G_Damage(m, NULL, NULL, NULL, NULL, 60, 0, MOD_SHOTGUN);
	CHECK(m->s.eType == ET_INVISIBLE && !m->r.contents && !m->takedamage);
	CHECK(m->s.generic1 == WIRED_Q1_GIB && m->s.eventParm == 0);
	CHECK(level.numMonstersKilled == kills+1 && wired_voice_events("sound/zombie/z_gib.opus") == gibs+1);
	G_FreeEntity(m);

	int seen = 0;
	for (int trial = 1; trial <= 64 && seen != 7; ++trial) {
		m = SPAWN("targetname", "throw", "classname", "q1_monster_zombie", "origin", "80 554 24.125");
		CHECK(m && m->behaviorState);
		m->behaviorState->enemy = 0;
		wired_rng_seed_libc(trial);
		level.time += 100;
		G_RunBehavior(m);
		if (!m->behaviorState->action.kind || m->behaviorState->action.kind == WIRED_ACTION_MOVE) { G_FreeEntity(m); continue; }
		int first = m->s.frame;
		CHECK(first == 52 || first == 65 || first == 79);
		int count = first == 52 ? 13 : first == 65 ? 14 : 12;
		for (int i = 1; i < count; ++i) {
			CHECK(!G_Find(NULL, FOFS(classname), "q1_zombie_grenade"));
			level.time += 100;
			G_RunBehavior(m);
			CHECK(m->s.frame == first+i-(first == 65 && i == 13));
		}
		gentity_t *chunk = G_Find(NULL, FOFS(classname), "q1_zombie_grenade");
		CHECK(chunk && chunk->parent == m && chunk->damage == 10 && !chunk->splashDamage);
		CHECK(chunk->nextthink == level.time+2500 && chunk->s.pos.trDelta[2] == 200);
		if (!seen) {
			// The thrown chunk remains a live, single-hit missile on reload.
			int release = level.time;
			CHECK(G_Save_Command("savecampaign"));
			G_FreeEntity(chunk);
			level.time += 100;
			trap_Cvar_Set("g_resumeCampaign", "e1m1");
			CHECK(wired_resume_campaign(0) == release);
			CHECK(chunk->inuse && chunk->parent == m && chunk->nextthink == release+2500);
		}
		CHECK(chunk->s.pos.trBase[0] == (first == 79 ? 68 : 70));
		CHECK(chunk->s.pos.trBase[1] == (first == 52 ? 576 : first == 65 ? 578 : 573));
		int hp = player->health;
		for (int i = 0; i < 30 && chunk->inuse; ++i) {
			level.time += 10;
			G_RunMissile(chunk);
		}
		CHECK(!chunk->inuse && player->health == hp-10);
		seen |= first == 52 ? 1 : first == 65 ? 2 : 4;
		G_FreeEntity(m);
	}
	CHECK(seen == 7);
	// A miss drops vertically. It cannot deal damage on a second contact.
	m = SPAWN("targetname", "miss", "classname", "q1_monster_zombie", "origin", "80 554 24.125");
	CHECK(m && m->behaviorState);
	m->behaviorState->enemy = 0;
	wired_rng_seed_libc(1);
	gentity_t *miss = NULL;
	for (int i = 0; i < 40 && !miss; ++i) {
		level.time += 100;
		G_RunBehavior(m);
		miss = G_Find(NULL, FOFS(classname), "q1_zombie_grenade");
	}
	CHECK(miss);
	gentity_t *wall = G_Spawn();
	vec3_t between = {120,554,48};
	VectorSet(wall->r.mins, -2,-48,-48);
	VectorSet(wall->r.maxs, 2,48,48);
	wall->r.contents = CONTENTS_SOLID;
	G_SetOrigin(wall, between);
	trap_LinkEntity(wall);
	int hp = player->health;
	level.time += 100;
	G_RunMissile(miss);
	CHECK(miss->inuse && !miss->damage && !VectorLength(miss->s.pos.trDelta));
	for (int i = 0; i < 10 && miss->inuse; ++i) {
		level.time += 100;
		G_RunMissile(miss);
	}
	CHECK(!miss->inuse && player->health == hp);
	G_FreeEntity(wall);
	G_FreeEntity(m);

	// Non-solid bodies still receive radius damage and can be gibbed.
	m = SPAWN("targetname", "blast", "classname", "q1_monster_zombie", "origin", "80 554 24.125");
	CHECK(m && m->behaviorState);
	wired_pellet_hits_t blast = {0};
	for (int i = 0; i < 5; ++i) CHECK(wired_collect_pellet(&blast, m, 5));
	wired_apply_pellets(&blast, player, MOD_SHOTGUN);
	CHECK(m->behaviorState->painChain == 5);
	for (int i = 0; i <= 10; ++i) {
		level.time += 100;
		G_RunBehavior(m);
	}
	CHECK(!m->r.contents && m->health == 60 && m->takedamage);
	vec3_t at;
	VectorCopy(m->r.currentOrigin, at);
	G_RadiusDamage(at, player, 100, 8, player, MOD_ROCKET_SPLASH, qfalse);
	CHECK(m->s.eType == ET_INVISIBLE && level.numMonstersKilled == kills+2);
	CHECK(m->s.generic1 == WIRED_Q1_GIB && m->s.eventParm == 40);
	G_FreeEntity(m);

	// Two distinct blasts in one tick cannot combine into one lethal hit.
	m = SPAWN("targetname", "pellets", "classname", "q1_monster_zombie", "origin", "80 554 24.125");
	CHECK(m && m->behaviorState);
	for (int i = 0; i < 3; ++i) {
		wired_pellet_hits_t shot = {0};
		for (int j = 0; j < (i == 2 ? 8 : 4); ++j) CHECK(wired_collect_pellet(&shot, m, 8));
		wired_apply_pellets(&shot, player, MOD_SHOTGUN);
		if (i < 2) CHECK(m->health == 60 && m->takedamage);
	}
	CHECK(!m->takedamage && m->s.eventParm == 4 && level.numMonstersKilled == kills+3);
	G_FreeEntity(m);

	m = SPAWN("targetname", "fixed", "classname", "q1_monster_zombie", "spawnflags", "1", "origin", "80 554 24.125");
	CHECK(m && (m->flags & FL_Q1_FIXED) && !m->takedamage);
	for (int i = 0; i < 7; ++i) {
		level.time += 200;
		G_RunBehavior(m);
		CHECK(m->s.frame == 192 + i%6 && !m->behaviorState->action.kind);
	}
	G_FreeEntity(m);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Zombie combat\n");
}
