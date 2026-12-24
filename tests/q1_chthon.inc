// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static void wired_test_chthon(void) {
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
	g_cheats.integer = 1;
	gentity_t *boss = G_Find(NULL, FOFS(classname), "q1_monster_boss");
	gentity_t *rune = G_Find(NULL, FOFS(classname), "q1_item_sigil");
	gentity_t *event = G_Find(NULL, FOFS(targetname), "t14");
	gentity_t *a = G_Find(NULL, FOFS(targetname), "t12");
	gentity_t *b = G_Find(NULL, FOFS(targetname), "t13");
	gentity_t *exit = G_Find(NULL, FOFS(targetname), "t9");
	CHECK(boss && boss->use && !boss->takedamage && !boss->r.contents && (boss->r.svFlags & SVF_NOCLIENT));
	CHECK(rune && rune->touch && event && event->use && a && b && exit);
	int hp = G_Q1Skill() ? 3 : 1;
	G_SetOrigin(player, rune->r.currentOrigin);
	VectorCopy(player->r.currentOrigin, player->client->ps.origin);
	trap_LinkEntity(player);
	G_TouchTriggers(player);
	CHECK(!rune->inuse && !boss->use && boss->health == hp && boss->r.contents == CONTENTS_BODY);
	CHECK(boss->s.frame == 0 && !(boss->r.svFlags & SVF_NOCLIENT));
	G_Damage(boss, player, player, NULL, NULL, 1000, DAMAGE_NO_PROTECTION, MOD_LIGHTNING);
	CHECK(boss->health == hp);
	event->use(event, NULL, player);
	CHECK(event->nextthink && boss->health == hp);
	VectorSet(player->client->ps.velocity, 0, 80, 240);
	for (int i = 1; i <= 39; ++i) {
		level.time += 100;
		G_RunThink(event);
		G_RunBehavior(boss);
		CHECK(boss->s.frame == (i < 17 ? i : 57 + i - 17));
		gentity_t *bolt = G_Find(NULL, FOFS(classname), "chthon_lavaball");
		if (i != 25 && i != 36) {
			CHECK(!bolt);
			continue;
		}
		CHECK(bolt && bolt->parent == boss && bolt->nextthink == level.time + 6000);
		CHECK(bolt->s.pType == PROJ_CHTHON && bolt->splashDamage == 120 && bolt->noise_index);
		CHECK(fabsf(VectorLength(bolt->s.pos.trDelta) - 300) < 0.01f);
		CHECK(fabsf(bolt->s.pos.trBase[1] - (i == 25 ? 164 : -36)) < 0.01f);
		vec3_t aim, dest;
		VectorSubtract(player->r.currentOrigin, bolt->s.pos.trBase, aim);
		// Only lateral movement contributes to the hard-mode prediction.
		VectorCopy(player->r.currentOrigin, dest);
		dest[1] += VectorLength(aim) / 300 * 80;
		if (G_Q1Skill() > 1) VectorSubtract(dest, bolt->s.pos.trBase, aim);
		VectorNormalize(aim);
		CHECK(DotProduct(aim, bolt->s.pos.trDelta) > 299.99f);
		int before = player->health;
		VectorCopy(player->r.currentOrigin, bolt->s.pos.trBase);
		bolt->s.pos.trBase[0] += 30;
		VectorCopy(bolt->s.pos.trBase, bolt->r.currentOrigin);
		VectorSet(bolt->s.pos.trDelta, -300, 0, 0);
		bolt->s.pos.trTime = level.time - 100;
		G_RunMissile(bolt);
		CHECK(bolt->freeAfterEvent && before - player->health >= 100 && before - player->health <= 120);
		G_FreeEntity(bolt);
		VectorSet(player->client->ps.velocity, 0, 80, 240);
	}
	int kills = level.numMonstersKilled;
	for (int strike = 1; strike <= hp; ++strike) {
		CHECK(a->moverState == MOVER_POS1 && b->moverState == MOVER_POS1);
		a->use(a, NULL, player);
		event->use(event, NULL, player);
		CHECK(!event->nextthink && boss->health == hp - strike + 1);
		for (int i = 0; i < 120 && a->moverState != MOVER_POS2; ++i) wired_step_mover(a);
		CHECK(a->moverState == MOVER_POS2);
		event->use(event, NULL, player);
		CHECK(!event->nextthink);
		b->use(b, NULL, player);
		for (int i = 0; i < 120 && b->moverState != MOVER_POS2; ++i) wired_step_mover(b);
		CHECK(b->moverState == MOVER_POS2);
		event->use(event, NULL, player);
		event->use(event, NULL, player);
		CHECK(boss->health == hp - strike && !a->nextthink && !b->nextthink);
		int first = boss->health == 2 ? 80 : boss->health ? 90 : 96;
		for (int i = 0; i < 10; ++i) {
			CHECK(boss->s.frame == first + (first == 90 ? i % 6 : i));
			if (strike == hp && i == 4) {
				int saved = level.time;
				CHECK(G_Save_Command("savecampaign"));
				level.time += 100;
				trap_Cvar_Set("g_resumeCampaign", "e1m7");
				CHECK(wired_resume_campaign(0) == saved && boss->health == 0);
			}
			level.time += 100;
			G_RunThink(event);
			G_RunBehavior(boss);
		}
		CHECK(a->moverState == MOVER_2TO1 && b->moverState == MOVER_2TO1);
		if (strike == hp) break;
		CHECK(boss->s.frame == 57);
		for (int i = 0; i < 120 && (a->moverState || b->moverState); ++i) {
			wired_step_mover(a);
			G_RunMover(b);
		}
	}
	for (int i = 0; i < 9; ++i) {
		CHECK(boss->s.frame == 48 + i && level.numMonstersKilled == kills);
		level.time += 100;
		G_RunBehavior(boss);
	}
	CHECK(!boss->inuse && level.numMonstersKilled == kills + 1);
	CHECK(exit->moverState == MOVER_1TO2);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Chthon strikes %d\n", hp);
}
