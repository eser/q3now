// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_oldone_enter(gentity_t *player, gentity_t *trigger) {
	vec3_t center;
	VectorAdd(trigger->r.absmin, trigger->r.absmax, center);
	VectorScale(center, 0.5f, center);
	G_SetOrigin(player, center);
	VectorCopy(center, player->client->ps.origin);
	trap_LinkEntity(player);
	G_TouchTriggers(player);
}

static void wired_test_oldone(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->pers.connected = CON_CONNECTED;
	player->client->pers.localClient = qtrue;
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	gentity_t *boss = G_Find(NULL, FOFS(classname), "q1_monster_oldone");
	gentity_t *train = G_Find(NULL, FOFS(targetname), "t33");
	gentity_t *portal = G_Find(NULL, FOFS(target), "t33");
	gentity_t *start = G_Find(portal, FOFS(target), "t33");
	CHECK(boss && boss->health == 40000 && boss->r.mins[0] == -160 && boss->r.maxs[2] == 256);
	CHECK(train && train->use && start && portal);
	if (!G_ClassnameIs(portal, "trigger_teleport")) {
		gentity_t *swap = portal;
		portal = start;
		start = swap;
	}
	CHECK(start->touch && portal->touch);
	G_Damage(boss, player, player, NULL, NULL, 100, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
	CHECK(boss->health == 39900 && !level.q1Finale);
	int first = boss->count % 46;
	for (int i = 0; i < 47; ++i) {
		level.time += 100;
		G_RunBehavior(boss);
		CHECK(boss->s.frame == (first + i) % 46);
	}
	wired_oldone_enter(player, start);
	CHECK(train->s.pos.trType == TR_LINEAR_STOP);
	for (int i = 0; i < 8; ++i) wired_step_mover(train);
	wired_oldone_enter(player, portal);
	CHECK(!level.q1Finale && Distance(player->client->ps.origin, train->r.currentOrigin) < 2);
	g_cheats.integer = 1;
	int saved = level.time;
	vec3_t position;
	VectorCopy(train->r.currentOrigin, position);
	CHECK(G_Save_Command("savecampaign"));
	wired_step_mover(train);
	trap_Cvar_Set("g_resumeCampaign", "end");
	CHECK(wired_resume_campaign(0) == saved && boss->health == 39900);
	CHECK(VectorCompare(position, train->r.currentOrigin) && train->nextTrain);
	int kills = level.numMonstersKilled;
	for (int i = 0; i < 1600; ++i) {
		wired_step_mover(train);
		G_RunBehavior(boss);
		if (Distance(train->r.currentOrigin, boss->r.currentOrigin) < 115) break;
	}
	CHECK(Distance(train->r.currentOrigin, boss->r.currentOrigin) < 115);
	wired_oldone_enter(player, portal);
	CHECK(level.q1Finale && !train->inuse && !boss->takedamage);
	CHECK(player->client->ps.pm_type == PM_INTERMISSION && !player->takedamage);
	CHECK(player->client->ps.viewangles[YAW] == 90 && player->client->ps.viewangles[PITCH] == -30);
	CHECK(level.numMonstersKilled == kills + 1);
	for (int i = 1; i <= 79; ++i) {
		level.time += 100;
		G_RunBehavior(boss);
		if (i < 30) CHECK(boss->s.frame < 46);
		else if (i < 79) {
			char light[32];
			trap_GetConfigstring(CS_LIGHTSTYLES, light, sizeof(light));
			CHECK(boss->s.frame == 46 + (i < 75 ? (i - 30) % 15 : i - 60));
			CHECK(light[0] == (i < 75 ? "mkkigecacegikmm"[(i-30)%15] : "gcba"[i-75]));
		}
	}
	CHECK(!boss->inuse && level.numMonstersKilled == kills + 1);
	int bursts = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *fx = &g_entities[i];
		if (fx->inuse && fx->s.eType == ET_EVENTS + EV_GIB_PLAYER && fx->s.generic1 == WIRED_Q1_SHUB)
			bursts++;
	}
	CHECK(bursts == 1);
	char value[32];
	trap_GetConfigstring(CS_LIGHTSTYLES, value, sizeof(value));
	CHECK(!strcmp(value, "m"));
	trap_GetConfigstring(CS_INTERMISSION, value, sizeof(value));
	CHECK(!strcmp(value, "3"));
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Old One telefrag and finale\n");
}
