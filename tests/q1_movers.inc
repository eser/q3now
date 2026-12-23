// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

static int blocks;
static void (*original_blocked)(gentity_t *, gentity_t *);
static void wired_test_blocked(gentity_t *lift, gentity_t *other) {
	blocks++;
	original_blocked(lift, other);
}

static gentity_t *wired_shaft(gentity_t *lift) {
	gentity_t *trigger = NULL;
	while ((trigger = G_Find(trigger, FOFS(classname), "plat_trigger")))
		if (trigger->parent == lift) return trigger;
	return NULL;
}

static void wired_step_mover(gentity_t *mover) {
	level.previousTime = level.time;
	level.time += 25;
	G_RunMover(mover);
}

static gentity_t *wired_ceiling(gentity_t *rider) {
	gentity_t *ceiling = G_Spawn();
	ceiling->r.contents = CONTENTS_SOLID;
	VectorSet(ceiling->r.mins, -20, -20, 0);
	VectorSet(ceiling->r.maxs, 20, 20, 8);
	vec3_t pos;
	VectorCopy(rider->r.currentOrigin, pos);
	pos[2] += rider->r.maxs[2] + 3;
	G_SetOrigin(ceiling, pos);
	trap_LinkEntity(ceiling);
	return ceiling;
}

static void wired_test_movers(void) {
	gentity_t *lift = G_Find(NULL, FOFS(model), "*7");
	CHECK(lift && G_ClassnameIs(lift, "func_plat") && lift->blocked);
	blocks = 0;
	original_blocked = lift->blocked;
	lift->blocked = wired_test_blocked;
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->inuse = player->takedamage = qtrue;
	player->s.eType = ET_PLAYER;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->health = player->client->ps.stats[STAT_HEALTH] = 100;
	player->r.contents = CONTENTS_BODY;
	player->clipmask = MASK_PLAYERSOLID;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "RIDE bounds %s %s origin %s travel %s %s\n",
	        vtos(lift->r.mins), vtos(lift->r.maxs), vtos(lift->r.currentOrigin), vtos(lift->pos1), vtos(lift->pos2));
	vec3_t top = {-544, 2645.4f, 100}, bottom = {-544, 2645.4f, -150};
	trace_t floor;
	trap_Trace(&floor, top, player->r.mins, player->r.maxs, bottom, 0, MASK_PLAYERSOLID);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "RIDE floor %d start %d end %s lift %d\n", floor.entityNum, floor.startsolid, vtos(floor.endpos), lift->s.number);
	CHECK(!floor.startsolid && floor.entityNum == lift->s.number);
	vec3_t at;
	VectorCopy(floor.endpos, at);
	gentity_t *shaft = wired_shaft(lift);
	CHECK(shaft && shaft->touch);
	CHECK(shaft->r.mins[0] == -567 && shaft->r.maxs[0] == -521);
	CHECK(shaft->r.mins[2] == -120 && shaft->r.maxs[2] == 40);
	player->health = 0;
	shaft->touch(shaft, player, NULL);
	CHECK(lift->moverState == MOVER_POS1);
	player->health = 100;
	G_SetOrigin(player, at);
	VectorCopy(at, player->client->ps.origin);
	player->client->ps.groundEntityNum = player->s.groundEntityNum = lift->s.number;
	trap_LinkEntity(player);
	for (int mode = 0; mode < 3; ++mode) {
		gentity_t *rider = player;
		if (mode) {
			trap_UnlinkEntity(player);
			rider = SPAWN("targetname", "passenger", "classname", "q1_monster_army", "origin", "-544 2645.4 -80");
			CHECK(rider);
			Q1_SettleMonsters();
			CHECK(rider->s.groundEntityNum == lift->s.number);
			// Monster drop uses hull 0, player movement uses hull 1.
			VectorCopy(rider->r.currentOrigin, at);
			Com_Log(SEV_INFO, LOG_CH(ch_game), "RIDE settled %.3f %.3f %.3f\n", at[0], at[1], at[2]);
		}
		if (mode) shaft->touch(shaft, rider, NULL);
		CHECK(lift->moverState == MOVER_POS1);
		shaft->touch(shaft, player, NULL);
		int health = rider->health;
		qboolean reached = qfalse;
		float drift = 0;
		for (int tick = 0; tick < 240; ++tick) {
			// Start halfway through a Soldier step while the lift is moving.
			if (mode == 2 && tick == 5) {
				rider->physicsObject = rider->navFollower = qtrue;
				rider->s.pos.trBase[0] -= 4;
				rider->s.pos.trType = TR_LINEAR_STOP;
				rider->s.pos.trTime = level.time - 50;
				rider->s.pos.trDuration = 100;
				rider->s.pos.trDelta[0] = 80;
				rider->navLegEnd = level.time + 50;
				rider->behaviorState->nextThink = level.time + 100;
			}
			wired_step_mover(lift);
			if (mode == 2 && tick == 5) {
				CHECK(fabsf(rider->r.currentOrigin[0] - at[0]) < 0.02f);
				CHECK(fabsf(rider->s.pos.trBase[0] - at[0] + 4) < 0.02f);
				G_RunBehavior(rider);
				CHECK(fabsf(rider->r.currentOrigin[0] - at[0] - 2) < 0.02f);
			}
			if (!reached && lift->moverState == MOVER_POS2) {
				reached = qtrue;
				int due = lift->nextthink;
				lift->touch(lift, rider, NULL);
				if (mode) shaft->touch(shaft, rider, NULL);
				CHECK(lift->nextthink == due);
				if (!mode) {
					shaft->touch(shaft, player, NULL);
					CHECK(lift->nextthink == level.time + 1000);
				}
			}
			float error = fabsf((rider->r.currentOrigin[2] - at[2]) - (lift->r.currentOrigin[2] - lift->pos1[2]));
			drift = MAX(drift, error);
			if (!(tick % 40) || blocks)
				Com_Log(SEV_INFO, LOG_CH(ch_game), "RIDE mode=%d tick=%d state=%d lift=%.2f rider=%.2f blocked=%d damage=%d\n",
				        mode, tick, lift->moverState, lift->r.currentOrigin[2], rider->r.currentOrigin[2], blocks, health - rider->health);
			if (blocks) break;
		}
		vec3_t expected;
		VectorCopy(at, expected);
		if (mode == 2) expected[0] += 2;
		Com_Log(SEV_INFO, LOG_CH(ch_game), "RIDE mode=%d drift=%.2f shift=%.2f\n", mode, drift, rider->r.currentOrigin[0] - expected[0]);
		CHECK(reached && lift->moverState == MOVER_POS1 && !blocks && rider->health == health);
		CHECK(drift < 0.02f && Distance(rider->r.currentOrigin, expected) < 0.02f);
		CHECK(rider->s.groundEntityNum == lift->s.number);
		if (mode) G_FreeEntity(rider);
	}
	// Force a real push failure against a solid ceiling.
	gentity_t *actor = SPAWN("targetname", "trapped", "classname", "q1_monster_army", "origin", "80 554 24");
	CHECK(actor);
	G_SetOrigin(actor, at);
	actor->s.groundEntityNum = lift->s.number;
	trap_LinkEntity(actor);
	int hp = actor->health;
	gentity_t *ceiling = wired_ceiling(actor);
	shaft->touch(shaft, player, NULL);
	vec3_t last;
	for (int i = 0; i < 10 && !blocks; ++i) {
		VectorCopy(actor->r.currentOrigin, last);
		wired_step_mover(lift);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "RIDE ceiling state=%d blocked=%d damage=%d\n",
	        lift->moverState, blocks, hp - actor->health);
	CHECK(blocks == 1 && lift->moverState == MOVER_2TO1);
	CHECK(actor->inuse && actor->r.linked && actor->health == hp - 1);
	CHECK(VectorCompare(actor->r.currentOrigin, last) && VectorCompare(actor->s.pos.trBase, last));
	CHECK(actor->s.groundEntityNum == lift->s.number);
	lift->blocked = original_blocked;
	G_FreeEntity(ceiling);
	trap_UnlinkEntity(lift);

	// Reuse the inline brush as an eight-unit floor button.
	gentity_t *button = SPAWN("targetname", "plate", "classname", "q1_func_button", "model", "*7",
	                          "angle", "-2", "lip", "152", "wait", "0.2");
	CHECK(button && button->touch && !button->blocked);
	at[2] += lift->pos2[2] - lift->pos1[2];
	G_SetOrigin(actor, at);
	actor->s.groundEntityNum = button->s.number;
	trap_LinkEntity(actor);
	button->touch(button, actor, NULL);
	CHECK(button->moverState == MOVER_POS1);
	button->touch(button, player, NULL);
	for (int i = 0; i < 20 && button->moverState != MOVER_POS2; ++i) wired_step_mover(button);
	CHECK(button->moverState == MOVER_POS2 && button->s.frame == 1);
	CHECK(fabsf(actor->r.currentOrigin[2] - at[2] + 8) < 0.02f);
	ceiling = wired_ceiling(actor);
	for (int i = 0; i < 24; ++i) wired_step_mover(button);
	CHECK(button->moverState == MOVER_2TO1 && actor->inuse && actor->health == hp - 1);
	CHECK(!button->s.frame);
	button->touch(button, actor, NULL);
	CHECK(button->moverState == MOVER_2TO1);
	button->touch(button, player, NULL);
	CHECK(button->moverState == MOVER_1TO2);
	G_FreeEntity(ceiling);
	for (int i = 0; i < 40; ++i) wired_step_mover(button);
	CHECK(button->moverState == MOVER_POS1 && !button->s.frame);
	CHECK(Distance(actor->r.currentOrigin, at) < 0.02f);
	trap_UnlinkEntity(button);

	gentity_t *shot = SPAWN("targetname", "shotplate", "classname", "q1_func_button", "model", "*7",
	                        "angle", "-2", "lip", "152", "wait", "0.2", "health", "4");
	CHECK(shot && !shot->touch && shot->die);
	G_Damage(shot, actor, actor, NULL, NULL, 8, 0, MOD_MACHINEGUN);
	CHECK(shot->moverState == MOVER_1TO2 && !shot->takedamage);
	for (int i = 0; i < 24 && shot->moverState != MOVER_2TO1; ++i) wired_step_mover(shot);
	CHECK(shot->moverState == MOVER_2TO1 && shot->takedamage && !shot->s.frame);
	G_Damage(shot, actor, actor, NULL, NULL, 8, 0, MOD_MACHINEGUN);
	CHECK(shot->moverState == MOVER_1TO2 && !shot->takedamage);
	trap_UnlinkEntity(shot);

	gentity_t *called = SPAWN("targetname", "called", "classname", "q1_func_plat", "model", "*7", "spawnflags", "1");
	CHECK(called && called->use && called->moverState == MOVER_POS2);
	called->use(called, player, player);
	CHECK(!called->use && called->moverState == MOVER_2TO1);
	shaft = wired_shaft(called);
	CHECK(shaft && shaft->r.maxs[2] - shaft->r.mins[2] == 8);
	trap_UnlinkEntity(called);

	gentity_t *door = SPAWN("targetname", "crushdoor", "classname", "q1_func_door", "model", "*7");
	CHECK(door && door->blocked && door->use);
	door->use(door, player, player);
	CHECK(door->moverState == MOVER_1TO2);
	door->blocked(door, actor);
	CHECK(door->moverState == MOVER_2TO1 && actor->inuse && actor->health == hp - 3);
	trap_UnlinkEntity(door);
	gentity_t *train = SPAWN("targetname", "crushtrain", "classname", "q1_func_train", "model", "*7",
	                         "target", "station", "dmg", "3");
	CHECK(train && train->blocked);
	train->blocked(train, actor);
	train->blocked(train, actor);
	CHECK(actor->inuse && actor->health == hp - 6);
	level.time += 500;
	train->blocked(train, actor);
	CHECK(actor->inuse && actor->health == hp - 9);
	actor->takedamage = qfalse;
	level.time += 500;
	train->blocked(train, actor);
	CHECK(actor->inuse);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS Q1 mover interactions\n");
}
