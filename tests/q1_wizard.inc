// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_wizard(void) {
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->client->ps.viewheight = 25;
	player->health = player->client->ps.stats[STAT_HEALTH] = 1000;
	player->r.contents = CONTENTS_BODY;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	// Reload the entire campaign between the two timed spikes.
	CHECK(level.maxclients == 1);
	g_cheats.integer = 1;
	player->client->pers.localClient = qtrue;
	player->client->pers.connected = CON_CONNECTED;
	wired_attack_target(player, 180);
	gentity_t *m = SPAWN("targetname", "mage", "classname", "q1_monster_wizard", "origin", "80 554 56.125");
	CHECK(m && m->behaviorState && m->health == 80 && m->r.maxs[2] == 40);
	m->behaviorState->enemy = 0;
	wired_rng_seed_libc(1);
	int start = level.time + 100;
	const int poses[] = {29,30,31,32,33,34,33,32,31,30};
	for (int i = 0; i < 10; ++i) {
		level.time += 100;
		G_RunBehavior(m);
		CHECK(m->s.frame == poses[i] && (m->s.generic1 & WIRED_NEXT_POSE));
		gentity_t *timer = G_Find(NULL, FOFS(classname), "q1_wizard_cast");
		if (i == 9) { CHECK(!timer); break; }
		CHECK(timer && timer->parent == m && timer->enemy == player);
		CHECK(timer->nextthink == start + (i <= 3 ? 300 : 800));
		G_RunThink(timer);
		if (i != 3 && i != 8) continue;
		gentity_t *bolt = G_Find(NULL, FOFS(classname), "q1_wizard_spike");
		CHECK(bolt && bolt->damage == 9 && bolt->parent == m);
		CHECK(fabs(VectorLength(bolt->s.pos.trDelta) - 600) < 2);
		CHECK(bolt->s.pos.trBase[0] == 94 && bolt->s.pos.trBase[1] == (i == 3 ? 568 : 540));
		CHECK(i == 3 ? bolt->s.pos.trDelta[1] < 0 : bolt->s.pos.trDelta[1] > 0);
		G_FreeEntity(bolt);
		if (i == 3) {
			int savedTime = level.time;
			CHECK(G_Save_Command("savecampaign"));
			G_FreeEntity(G_Find(NULL, FOFS(classname), "q1_wizard_cast"));
			level.time += 100;
			trap_Cvar_Set("g_resumeCampaign", "e1m1");
			CHECK(wired_resume_campaign(0) == savedTime);
		}
	}
	CHECK(m->behaviorState->bbInt[BB_Q1_ATTACK_READY] == start + 2900);
	level.time += 100;
	G_RunBehavior(m);
	CHECK(fabs(m->s.pos.trDelta[1]) == 80);
	level.time += 50;
	G_RunBehavior(m);
	CHECK(fabs(m->r.currentOrigin[1]-554) == 4);
	// Block the next slide just beyond the first eight-unit step.
	gentity_t *wall = G_Spawn();
	VectorSet(wall->r.mins, -24, -1, -24);
	VectorSet(wall->r.maxs, 24, 1, 40);
	wall->r.contents = CONTENTS_SOLID;
	float sign = m->s.pos.trDelta[1] > 0 ? 1 : -1;
	vec3_t edge = {80, 554 + 27*sign, 56.125};
	G_SetOrigin(wall, edge);
	trap_LinkEntity(wall);
	level.time += 50;
	G_RunBehavior(m);
	CHECK(m->r.currentOrigin[1] == 554 + 8*sign && sign*m->s.pos.trDelta[1] < 0);
	G_FreeEntity(wall);
	G_Damage(m, NULL, NULL, NULL, NULL, 120, 0, MOD_SHOTGUN);
	CHECK(m->s.frame == 46 && m->s.pos.trType == TR_GRAVITY);
	for (int i = 1; i < 8; ++i) {
		level.time += 100;
		G_RunItem(m);
		CHECK(m->s.frame == 46+i && !!m->r.contents == (i < 2));
	}
	G_FreeEntity(m);
	m = SPAWN("targetname", "mage", "classname", "q1_monster_wizard", "origin", "80 554 56.125");
	// A flinch cancels the pose chain but the independent caster survives.
	m->behaviorState->enemy = 0;
	wired_rng_seed_libc(1);
	level.time += 100;
	G_RunBehavior(m);
	CHECK(m->s.frame == 29);
	G_Damage(m, NULL, NULL, NULL, NULL, 70, 0, MOD_SHOTGUN);
	for (int i = 0; i < 4; ++i) {
		level.time += 100;
		G_RunBehavior(m);
		CHECK(m->s.frame == 42+i && !(m->s.generic1 & WIRED_NEXT_POSE));
		if (i == 2) {
			gentity_t *timer = G_Find(NULL, FOFS(classname), "q1_wizard_cast");
			CHECK(timer && timer->nextthink == level.time);
			G_RunThink(timer);
			CHECK(m->s.constantLight);
		}
	}
	CHECK(!m->s.constantLight);
	gentity_t *bolt = G_Find(NULL, FOFS(classname), "q1_wizard_spike");
	CHECK(bolt && bolt->s.eType == ET_MISSILE);
	int hp = player->health;
	G_RunMissile(bolt);
	level.time += 100;
	G_RunMissile(bolt);
	CHECK(player->health == hp-9);
	G_FreeEntity(bolt);
	G_Damage(m, NULL, NULL, NULL, NULL, 51, 0, MOD_SHOTGUN);
	CHECK(m->s.generic1 == WIRED_Q1_GIB2);
	gentity_t *timer = G_Find(NULL, FOFS(classname), "q1_wizard_cast");
	CHECK(timer);
	level.time = timer->nextthink;
	G_RunThink(timer);
	CHECK(!G_Find(NULL, FOFS(classname), "q1_wizard_spike"));
	// Above the preferred height, descend while closing a long gap.
	m = SPAWN("targetname", "cruise", "classname", "q1_monster_wizard", "origin", "80 554 72.125");
	m->behaviorState->enemy = 0;
	m->behaviorState->bbInt[BB_Q1_ATTACK_READY] = level.time + 2000;
	wired_attack_target(player, 610);
	// The E1M1 door hides the target. Pursue its last observed position.
	wired_observe(&m->behaviorState->observation, 0, WI_OBS_SIGHT, player->r.currentOrigin, level.time);
	level.time += 100;
	G_RunBehavior(m);
	CHECK(m->s.frame == 15 && m->s.pos.trDelta[0] == 160 && m->s.pos.trDelta[2] == -80);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Wizard combat\n");
}
