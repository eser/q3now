// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_fish(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	// Reload the entire campaign during a bite sequence.
	CHECK(level.maxclients == 1);
	g_cheats.integer = 1;
	player->client->pers.localClient = qtrue;
	player->client->pers.connected = CON_CONNECTED;
	vec3_t at = {618,978,-342};
	G_SetOrigin(player, at);
	VectorCopy(at, player->client->ps.origin);
	trap_LinkEntity(player);
	int total = level.numMonstersSpawned, killed = level.numMonstersKilled;
	gentity_t *m = SPAWN("targetname", "rotfish", "classname", "q1_monster_fish", "origin", "552 978 -342");
	if (trap_FS_FOpenFile("characters/fish/models/body.mdl", NULL, FS_READ) <= 0) {
		CHECK(!m && level.numMonstersSpawned == total);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Fish absent\n");
		return;
	}
	CHECK(m && m->health == 25 && m->behaviorState && m->navMovement == NAVMOVE_SWIM);
	CHECK(level.numMonstersSpawned == total+1 && m->r.maxs[2] == 24);
	m->behaviorState->enemy = 0;
	for (int i = 0; i < 18; ++i) {
		int hp = player->health;
		int sounds = wired_voice_events("sound/fish/bite.opus");
		level.time += 100;
		G_RunBehavior(m);
		CHECK(m->s.time2 && m->s.frame == i);
		CHECK(trap_PointContents(m->r.currentOrigin, m->s.number) & CONTENTS_WATER);
		int damage = hp-player->health;
		if (i == 2 || i == 8 || i == 14) {
			CHECK(damage >= 1 && damage <= 6 && wired_voice_events("sound/fish/bite.opus") == sounds+1);
		} else CHECK(!damage);
		if (i == 2) {
			int savedTime = level.time;
			CHECK(G_Save_Command("savecampaign"));
			level.time += 100;
			trap_Cvar_Set("g_resumeCampaign", "e1m1");
			CHECK(wired_resume_campaign(0) == savedTime);
		}
	}
	float x = m->r.currentOrigin[0];
	G_Damage(m, NULL, NULL, NULL, NULL, 1, 0, MOD_SHOTGUN);
	for (int i = 0; i < 9; ++i) {
		level.time += 100;
		G_RunBehavior(m);
		CHECK(m->s.frame == 57+i);
	}
	CHECK(m->r.currentOrigin[0] < x && m->r.currentOrigin[2] < -296);
	G_Damage(m, NULL, NULL, NULL, NULL, 200, 0, MOD_SHOTGUN);
	CHECK(m->s.frame == 18 && m->r.contents && !m->takedamage);
	for (int i = 1; i < 21; ++i) {
		level.time += 100;
		G_RunThink(m);
		CHECK(m->s.frame == 18+i && !m->r.contents);
	}
	CHECK(m->nextthink >= level.time+100);
	CHECK(level.numMonstersSpawned == total+1 && level.numMonstersKilled == killed+1);
	G_FreeEntity(m);
	// The E1M1 pool ends at z=-296. An eight-unit rise from -302
	// would leave the water, but the horizontal move is clear.
	VectorSet(at, 644, 978, -302);
	G_SetOrigin(player, at);
	VectorCopy(at, player->client->ps.origin);
	trap_LinkEntity(player);
	m = SPAWN("targetname", "surface", "classname", "q1_monster_fish", "origin", "536 978 -302");
	CHECK(m && m->behaviorState);
	m->behaviorState->enemy = 0;
	m->behaviorState->bbInt[BB_Q1_ATTACK_READY] = level.time+2000;
	vec3_t air = {548,978,-294};
	CHECK(!(trap_PointContents(air, ENTITYNUM_NONE) & CONTENTS_WATER));
	for (int i = 0; i < 10; ++i) {
		level.time += 100;
		G_RunBehavior(m);
		CHECK(m->s.frame == 39+2*(i%9));
		CHECK(m->r.currentOrigin[2] == -302);
		if (i < 6) CHECK(m->r.currentOrigin[0] == 536+12*i);
	}
	G_FreeEntity(m);
	// Eye height is 10 here. A player whose eyes are above the surface
	// must not be acquired from below, even in the melee range band.
	m = SPAWN("targetname", "deep", "classname", "q1_monster_fish", "origin", "576 978 -310");
	level.time += 100;
	G_RunBehavior(m);
	CHECK(!m->behaviorState->action.kind && !m->behaviorState->observation.stamp);
	G_FreeEntity(m);
	// The first charge covers only 20 of the 108 units. A missed bite
	// should emit neither the hit sound nor damage.
	m = SPAWN("targetname", "short", "classname", "q1_monster_fish", "origin", "536 978 -302");
	m->behaviorState->enemy = 0;
	int hp = player->health, sounds = wired_voice_events("sound/fish/bite.opus");
	for (int i = 0; i < 3; ++i) {
		level.time += 100;
		G_RunBehavior(m);
	}
	CHECK(m->s.frame == 2 && player->health == hp && wired_voice_events("sound/fish/bite.opus") == sounds);
	G_FreeEntity(m);
	player->flags |= FL_NOTARGET;
	gentity_t *corner = SPAWN("targetname", "shoal", "classname", "q1_path_corner", "origin", "644 978 -342");
	m = SPAWN("targetname", "patrol", "classname", "q1_monster_fish", "origin", "536 978 -342", "target", "shoal");
	CHECK(m && corner);
	for (int i = 0; i < 6; ++i) {
		level.time += 100;
		G_RunBehavior(m);
		CHECK(m->s.frame == 39+i && m->r.currentOrigin[0] == 536+8*i);
		CHECK(m->s.groundEntityNum == ENTITYNUM_NONE && m->r.currentOrigin[2] == -342);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Fish combat\n");
}
