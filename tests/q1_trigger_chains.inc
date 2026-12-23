// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Included by the private campaign probe. Use E1M1 inline bounds but spawn
// synthetic entities through the production parser and both game dialects.
void G_SpawnGEntityFromSpawnVars(void);

#define SPAWN(...) wired_test_spawn((char *[]){__VA_ARGS__, NULL})
#define CHECK(expr)                                                                                          \
	do {                                                                                                     \
		if (!(expr)) {                                                                                       \
			Com_Log(SEV_WARN, LOG_CH(ch_game), "Trigger check failed: %s\n", #expr);                         \
			return;                                                                                          \
		}                                                                                                    \
	} while (0)

static gentity_t *wired_test_spawn(char **pairs) {
	level.spawning = qtrue;
	level.numSpawnVars = 0;
	for (int i = 0; pairs[i]; i += 2) {
		level.spawnVars[level.numSpawnVars][0] = pairs[i];
		level.spawnVars[level.numSpawnVars++][1] = pairs[i + 1];
	}
	G_SpawnGEntityFromSpawnVars();
	level.spawning = qfalse;
	level.numSpawnVars = 0;
	return G_Find(NULL, FOFS(targetname), pairs[1]);
}

static int calls;

static void wired_test_record(gentity_t *self, gentity_t *source, gentity_t *player) {
	calls++;
	self->count++;
	self->activator = player;
}

static void wired_test_chains(gentity_t *player) {
	gentity_t *a = G_Spawn(), *b = G_Spawn();
	a->targetname = b->targetname = "test_sink";
	a->use = b->use = wired_test_record;
	gentity_t *once = SPAWN("targetname", "test_once", "classname", "q1_trigger_once", "model", "*16",
							"spawnflags", "1", "target", "test_sink");
	CHECK(once && !once->touch && once->use);
	once->use(once, NULL, player);
	CHECK(!once->use && a->count == 1 && b->count == 1);

	gentity_t *multi = SPAWN("targetname", "test_multi", "classname", "q1_trigger_multiple", "model", "*16",
							 "angle", "90", "target", "test_sink");
	CHECK(multi && multi->touch);
	player->client->ps.viewangles[YAW] = -90;
	multi->touch(multi, player, NULL);
	CHECK(a->count == 1);
	player->client->ps.viewangles[YAW] = 90;
	multi->touch(multi, player, NULL);
	multi->use(multi, NULL, player);
	CHECK(a->count == 2 && multi->nextthink == level.time + 200);
	level.time += 200;
	G_RunThink(multi);
	multi->touch(multi, player, NULL);
	CHECK(a->count == 3);

	gentity_t *shot = SPAWN("targetname", "test_shot", "classname", "q1_trigger_multiple", "model", "*16",
							"health", "12", "wait", "1", "target", "test_sink");
	CHECK(shot && !shot->touch && shot->takedamage);
	G_Damage(shot, player, player, NULL, NULL, 8, 0, MOD_MACHINEGUN);
	CHECK(shot->health == 4 && a->count == 3);
	G_Damage(shot, player, player, NULL, NULL, 8, 0, MOD_MACHINEGUN);
	CHECK(a->count == 4 && !shot->takedamage && shot->nextthink == level.time + 1000);
	level.time += 1000;
	G_RunThink(shot);
	CHECK(shot->health == 12 && shot->takedamage);

	gentity_t *counter =
		SPAWN("targetname", "test_count", "classname", "q1_trigger_counter", "target", "test_sink");
	gentity_t *relay = SPAWN("targetname", "test_relay", "classname", "q1_trigger_relay", "target",
							 "test_count", "delay", "0.5");
	CHECK(counter && relay && relay->use);
	relay->use(relay, NULL, NULL);
	relay->use(relay, NULL, player);
	gentity_t *first = G_Find(NULL, FOFS(classname), "q1_delayed_use");
	CHECK(first && first->nextthink == level.time + 500 && counter->count == 2);
	gentity_t *second = G_Find(first, FOFS(classname), "q1_delayed_use");
	CHECK(second && second->activator == player && !first->activator);
	G_FreeEntity(relay);
	level.time += 500;
	G_RunThink(first);
	CHECK(!first->inuse && counter->count == 1 && a->count == 4);
	G_RunThink(second);
	CHECK(!second->inuse && !counter->use && a->count == 5 && b->count == 5 && a->activator == player);

	gentity_t *secret = SPAWN("targetname", "test_secret", "classname", "q1_trigger_secret", "model", "*16",
							  "target", "test_sink");
	int found = level.q1_found_secrets;
	CHECK(secret && secret->use);
	secret->use(secret, NULL, NULL);
	CHECK(level.q1_found_secrets == found);
	secret->touch(secret, player, NULL);
	CHECK(!secret->touch && !secret->use && level.q1_found_secrets == found + 1 && a->count == 6);

	gentity_t *vanilla = SPAWN("targetname", "test_q3", "classname", "trigger_multiple", "model", "*16",
							   "target", "test_sink", "spawnflags", "1", "wait", "1");
	CHECK(vanilla && vanilla->use);
	player->client->sess.sessionTeam = TEAM_BLUE;
	vanilla->use(vanilla, NULL, player);
	CHECK(a->count == 6);
	player->client->sess.sessionTeam = TEAM_RED;
	vanilla->use(vanilla, NULL, player);
	CHECK(a->count == 7 && vanilla->nextthink == level.time + 1000);

	// A vanilla TOGGLE delay cancels the previous use instead of queuing
	// independent QuakeC jobs.
	gentity_t *delay = SPAWN("targetname", "test_delay", "classname", "target_delay", "delay", "1",
							   "target", "test_sink", "spawnflags", "1");
	CHECK(delay && delay->use);
	delay->use(delay, NULL, player);
	CHECK(delay->nextthink == level.time + 1000);
	delay->use(delay, NULL, player);
	CHECK(!delay->nextthink && !G_Find(NULL, FOFS(classname), "q1_delayed_use"));

	gentity_t *button = SPAWN("targetname", "test_button", "classname", "q1_func_button", "model", "*4",
							  "health", "12", "target", "test_sink");
	CHECK(button && button->die && button->use);
	G_Damage(button, player, player, NULL, NULL, 8, 0, MOD_MACHINEGUN);
	CHECK(button->health == 4 && button->moverState == MOVER_POS1);
	G_Damage(button, player, player, NULL, NULL, 8, 0, MOD_MACHINEGUN);
	CHECK(button->moverState == MOVER_1TO2 && button->activator == player && !button->takedamage);
	button->reached(button);
	CHECK(a->count == 8 && b->activator == player);

	gentity_t *kill = SPAWN("targetname", "test_kill", "classname", "q1_trigger_relay", "killtarget",
							"test_sink", "target", "test_sink");
	CHECK(kill && kill->use);
	int beforeKill = calls;
	kill->use(kill, NULL, player);
	CHECK(calls == beforeKill);
	CHECK(!a->inuse && !b->inuse);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS trigger chains\n");
}

// E1M7 t18 -> t16 -> five delayed pairs of named teleport volumes.
static void wired_test_teleport_chain(gentity_t *player) {
	gentity_t *relay = G_Find(NULL, FOFS(targetname), "t18");
	CHECK(relay && relay->use);
	int start = level.time;
	relay->use(relay, NULL, player);
	const int times[] = {200, 2000, 2800, 4800, 6300};
	int arrived = 0;
	for (int i = 0; i < 5; i++) {
		gentity_t *job = NULL;
		while ((job = G_Find(job, FOFS(classname), "q1_delayed_use")) && job->nextthink != start + times[i]) {
		}
		CHECK(job && job->activator == player);
		gentity_t *gate = NULL;
		char *target = job->target;
		level.time = start + times[i] - 1;
		G_RunThink(job);
		CHECK(job->inuse);
		level.time++;
		G_RunThink(job);
		int gates = 0;
		while ((gate = G_Find(gate, FOFS(targetname), target))) {
			CHECK(gate->timestamp == level.time + 200);
			int fired = level.time;
			level.time = gate->timestamp + 1;
			vec3_t original;
			VectorCopy(player->client->ps.origin, original);
			gate->touch(gate, player, NULL);
			CHECK(VectorCompare(original, player->client->ps.origin));
			level.time = fired;
			gates++;
			gentity_t *dest = G_Find(NULL, FOFS(targetname), gate->target);
			CHECK(dest);
			int live = 0;
			gentity_t *mob = NULL;
			while ((mob = G_Find(mob, FOFS(classname), "monster_behavior"))) {
				if (VectorCompare(mob->r.currentOrigin, dest->s.origin)) {
					arrived++;
					if (mob->health > 0)
						live++;
				}
			}
			CHECK(live == 1);
		}
		CHECK(gates == 2);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "Teleport arrivals %d\n", arrived);
	CHECK(arrived == 20);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS timed teleport chain\n");
}
#undef SPAWN
#undef CHECK
