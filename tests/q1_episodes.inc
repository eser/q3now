// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#include "g_behavior.h"

// Isolate brush contact from route finding. Use the production player
// dispatcher so linked volumes, trigger masks and one-shot rules all apply.
static qboolean wired_episode_place(gentity_t *player, gentity_t *volume) {
	// The origin of the bounding box can be outside a diagonal brush
	// (E3M4 *118). Sample the actual volume with the player hull.
	vec3_t center, point, mins, maxs, first = {0};
	qboolean contact = qfalse;
	VectorAdd(volume->r.absmin, volume->r.absmax, center);
	VectorScale(center, 0.5f, center);
	int span[3];
	for (int i = 0; i < 3; ++i)
		span[i] = (int)ceilf((volume->r.absmax[i] - volume->r.absmin[i]) / 16) + 3;
	for (int z = 0; z <= 2 * span[2]; z++)
		for (int y = 0; y <= 2 * span[1]; y++)
			for (int x = 0; x <= 2 * span[0]; x++) {
				int offset[] = {x, y, z};
				for (int i = 0; i < 3; ++i) {
					int k = offset[i];
					point[i] = center[i] + (k & 1 ? -8 : 8) * ((k + 1) / 2);
				}
				VectorAdd(point, player->r.mins, mins);
				VectorAdd(point, player->r.maxs, maxs);
				if (!trap_EntityContact(mins, maxs, volume)) continue;
				if (!contact) {
					contact = qtrue;
					VectorCopy(point, first);
				}
				trace_t tr;
				trap_Trace(&tr, point, player->r.mins, player->r.maxs, point, 0, MASK_PLAYERSOLID);
				if (tr.startsolid || tr.allsolid) continue;
				VectorCopy(point, player->client->ps.origin);
				VectorCopy(point, player->r.currentOrigin);
				if (x || y || z)
					Com_Log(SEV_INFO, LOG_CH(ch_game), "EP offset %s %s\n", volume->model, vtos(point));
				return qtrue;
			}
	Com_Log(SEV_WARN, LOG_CH(ch_game), "EP obstructed %s\n", volume->model);
	// Still exercise the callback behind closed geometry, but the verifier
	// must never credit this as a physically accessible contact.
	VectorCopy(first, player->client->ps.origin);
	VectorCopy(first, player->r.currentOrigin);
	return contact;
}

// Three secrets are awarded by targets. Send their incoming events through
// the original links, including both inputs of E1M4's trigger_counter.
static void wired_episode_fire(gentity_t *secret, gentity_t *player) {
	gentity_t *from = NULL;
	while ((from = G_Find(from, FOFS(target), secret->targetname))) {
		if (G_ClassnameIs(from, "trigger_counter") && from->targetname) {
			gentity_t *input = NULL;
			while ((input = G_Find(input, FOFS(target), from->targetname)))
				G_UseTargets(input, player);
		} else G_UseTargets(from, player);
	}
}

extern gentity_t *SelectInitialSpawnPoint(vec3_t origin, vec3_t angles, qboolean isbot);

// Reload a campaign snapshot after replacing the profile flags. The saved
// walls and the flags used for the next map must agree.
static void wired_episode_restore(void) {
	gentity_t *player = g_entities;
	player->inuse = qtrue;
	player->client = level.clients;
	player->client->pers.localClient = qtrue;
	player->client->pers.connected = CON_CONNECTED;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->health = player->client->ps.stats[STAT_HEALTH] = 100;
	g_cheats.integer = 1;
	int saved = level.time;
	int flags = g_q1ServerFlags.integer;
	G_Save_Command("savecampaign");
	trap_Cvar_Set("g_q1ServerFlags", va("%d", flags ^ WIRED_Q1_SIGILS));
	trap_Cvar_Update(&g_q1ServerFlags);
	trap_Cvar_Set("g_resumeCampaign", "start");
	if (wired_resume_campaign(0) != saved || g_q1ServerFlags.integer != flags)
		Com_Log(SEV_WARN, LOG_CH(ch_game), "EP missed campaign restore\n");
}

// START has separate registered-only doors in front of the episode gates.
static void wired_episode_registered(void) {
	gentity_t *player = g_entities;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	int activated = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !G_ClassnameIs(e, "trigger_onlyregistered") || !e->target) continue;
		gentity_t *door = G_Find(NULL, FOFS(targetname), e->target);
		if (!door || !wired_episode_place(player, e)) continue;
		G_TouchTriggers(player);
		if (!e->inuse && door->moverState == MOVER_1TO2) ++activated;
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "EP registered %d\n", activated);
}

static void wired_episode_hub(void) {
	int closed = 0, boss = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !e->r.linked || !e->r.bmodel || !(e->r.contents & CONTENTS_SOLID)) continue;
		if (!G_ClassnameIs(e, "func_episodegate") && !G_ClassnameIs(e, "func_bossgate")) continue;
		vec3_t center;
		VectorAdd(e->r.absmin, e->r.absmax, center);
		VectorScale(center, 0.5f, center);
		if (!trap_EntityContact(center, center, e)) continue;
		if (G_ClassnameIs(e, "func_episodegate")) closed |= e->spawnflags & WIRED_Q1_SIGILS;
		else ++boss;
	}
	vec3_t origin, angles;
	SelectInitialSpawnPoint(origin, angles, qfalse);
	Com_Log(SEV_INFO, LOG_CH(ch_game), "EP hub %d %d %d %s\n",
	        g_q1ServerFlags.integer, closed, boss, vtos(origin));
}

static void wired_episode_exit(const char *destination) {
	gentity_t *exit = NULL;
	while ((exit = G_Find(exit, FOFS(classname), "q1_trigger_changelevel"))) {
		if (!exit->target || strcmp(exit->target, destination)) continue;
		if (exit->touch && exit->r.linked && wired_episode_place(g_entities, exit)) {
			G_TouchTriggers(g_entities);
			if (!exit->touch) return;
		}
	}
	Com_Log(SEV_WARN, LOG_CH(ch_game), "EP missed exit %s\n", destination);
	trap_SendConsoleCommand(EXEC_APPEND, "quit\n");
}

static char wired_episode_pending[MAX_QPATH];

static void wired_episode_contacts(const char *destination) {
	gentity_t *player = g_entities, *rune = NULL;
	player->client = level.clients;
	player->client->sess.sessionTeam = TEAM_FREE;
	player->health = player->client->ps.stats[STAT_HEALTH] = 100;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	int bound = 0, secrets = 0, runes = 0, gates = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !e->classname) continue;
		if (e->flags & FL_Q1MONSTER) {
			wbDecideCtx_t ctx = {0};
			char decision[64];
			if (e->health > 0 && e->behaviorState && e->aiThink &&
			    trap_MonsterLuaDecide(i, &ctx, decision, sizeof(decision))) ++bound;
		}
		if (G_ClassnameIs(e, "item_sigil") && e->touch && e->r.linked) ++runes;
		if (G_ClassnameIs(e, "func_bossgate") && e->r.linked) ++gates;
		if (G_ClassnameIs(e, "item_sigil")) rune = e;
	}
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !G_ClassnameIs(e, "trigger_secret")) continue;
		if (!e->targetname && !wired_episode_place(player, e)) continue;
		int before = level.q1_found_secrets;
		if (e->targetname) wired_episode_fire(e, player);
		else G_TouchTriggers(player);
		int first = level.q1_found_secrets;
		if (e->targetname) wired_episode_fire(e, player);
		else G_TouchTriggers(player);
		if (first == before + 1 && first == level.q1_found_secrets && !e->touch && !e->use) ++secrets;
		else Com_Log(SEV_WARN, LOG_CH(ch_game), "EP missed %s\n", e->model);
	}
	Com_Log(SEV_INFO, LOG_CH(ch_game), "EP contacts %d %d %d %d %d %d %d\n",
	        bound, level.numMonstersSpawned, secrets, level.q1_found_secrets,
	        level.q1_total_secrets, runes, gates);
	if (rune && rune->touch) {
		int bit = rune->spawnflags & WIRED_Q1_SIGILS;
		int model = rune->s.modelindex;
		VectorCopy(rune->r.currentOrigin, player->client->ps.origin);
		VectorCopy(rune->r.currentOrigin, player->r.currentOrigin);
		player->client->sess.sessionTeam = TEAM_SPECTATOR;
		G_TouchTriggers(player);
		if (!rune->inuse || !rune->touch)
			Com_Log(SEV_WARN, LOG_CH(ch_game), "EP missed spectator rejection\n");
		player->client->sess.sessionTeam = TEAM_FREE;
		G_TouchTriggers(player);
		G_TouchTriggers(player);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "EP rune %d %d %d %d\n",
		        bit, g_q1ServerFlags.integer, model, rune->inuse);
		Q_strncpyz(wired_episode_pending, destination, sizeof(wired_episode_pending));
		return;
	}
	wired_episode_exit(destination);
}

// Separate combat from path planning. Find a clear, grounded spot in
// front of a live monster without changing its AI, health or awareness.
static void wired_episode_encounter(void) {
	gentity_t *bot = &g_entities[1];
	if (!bot->inuse || !bot->client || bot->health <= 0) return;
	for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !(e->flags & FL_Q1MONSTER) || e->health <= 0) continue;
		for (int yaw = 0; yaw < 360; yaw += 45) {
			vec3_t angles = {0, e->s.angles[YAW] + yaw, 0}, dir, top, bottom;
			AngleVectors(angles, dir, NULL, NULL);
			VectorMA(e->r.currentOrigin, 128, dir, top);
			top[2] += 32;
			VectorCopy(top, bottom);
			bottom[2] -= 96;
			trace_t floor, sight;
			trap_Trace(&floor, top, bot->r.mins, bot->r.maxs, bottom, 1, MASK_PLAYERSOLID);
			if (floor.startsolid || floor.fraction == 1 || floor.plane.normal[2] < 0.7f ||
			    floor.entityNum != ENTITYNUM_WORLD) continue;
			trap_Trace(&sight, floor.endpos, NULL, NULL, e->r.currentOrigin, 1, MASK_SHOT);
			if (sight.entityNum != i) continue;
			angles[YAW] += 180;
			Com_Log(SEV_INFO, LOG_CH(ch_game), "EP encounter %d %s %s\n", i, e->classname, vtos(floor.endpos));
			TeleportPlayer(bot, floor.endpos, angles, 0);
			return;
		}
	}
}

static void wired_episode_frame(void) {
	static int phase, start, report;
	char map[MAX_QPATH], source[MAX_QPATH], mode[MAX_QPATH];
	trap_Cvar_VariableStringBuffer("mapname", map, sizeof(map));
	trap_Cvar_VariableStringBuffer("episodeMap", source, sizeof(source));
	trap_Cvar_VariableStringBuffer("episodeMode", mode, sizeof(mode));
	if (level.time - level.startTime < 200) return;
	if (wired_episode_pending[0]) {
		if (level.time - level.startTime < 10200) return;
		for (int i = MAX_CLIENTS; i < level.num_entities; ++i) {
			gentity_t *e = &g_entities[i];
			if (e->inuse && G_ClassnameIs(e, "func_door") &&
			    e->moverState == MOVER_POS2)
				Com_Log(SEV_INFO, LOG_CH(ch_game), "EP open %s\n", e->model);
		}
		wired_episode_exit(wired_episode_pending);
		wired_episode_pending[0] = 0;
		return;
	}
	if (!strncmp(mode, "hub", 3)) {
		if (!phase) {
			wired_episode_hub();
			wired_episode_restore();
			wired_episode_hub();
			wired_episode_registered();
			trap_SendConsoleCommand(EXEC_APPEND, "quit\n");
			phase = 4;
		}
		return;
	}
	if (!strcmp(mode, "chain")) {
		static char previous[MAX_QPATH];
		char route[512];
		trap_Cvar_VariableStringBuffer("episodeRoute", route, sizeof(route));
		if (!strcmp(previous, map)) return;
		Q_strncpyz(previous, map, sizeof(previous));
		if (!strcmp(map, "start")) wired_episode_hub();
		int hop = trap_Cvar_VariableIntegerValue("episodeHop");
		Com_Log(SEV_INFO, LOG_CH(ch_game), "EP chain %d %s\n", hop, map);
		char *current = route;
		for (int i = 0; i < hop && current; ++i) {
			current = strchr(current, ',');
			if (current) ++current;
		}
		char *nextMap = current ? strchr(current, ',') : NULL;
		if (nextMap) *nextMap++ = 0;
		if (!current || strcmp(current, map) || !nextMap) {
			trap_SendConsoleCommand(EXEC_APPEND, "quit\n");
			return;
		}
		char next[MAX_QPATH];
		Q_strncpyz(next, nextMap, sizeof(next));
		char *comma = strchr(next, ',');
		if (comma) *comma = 0;
		trap_Cvar_Set("episodeHop", va("%d", hop+1));
		wired_episode_contacts(next);
		return;
	}
	if (phase == 4) return;
	if (strcmp(map, source)) {
		if (!strcmp(map, "start")) wired_episode_hub();
		Com_Log(SEV_INFO, LOG_CH(ch_game), "EP loaded %s %d\n", map, level.numMonstersSpawned);
		trap_SendConsoleCommand(EXEC_APPEND, "quit\n");
		phase = 4;
		return;
	}
	if (phase == 3) return;
	qboolean encounter = !strcmp(mode, "encounter");
	if (!encounter && strcmp(mode, "play")) {
		phase = 3;
		if (!strcmp(map, "start")) wired_episode_hub();
		wired_episode_contacts(mode);
		return;
	}
	if (!trap_Nav_IsReady()) return;
	if (!phase) {
		trap_SendConsoleCommand(EXEC_APPEND, "addbot visor 5 free 0\n");
		start = level.time;
		phase = 1;
	}
	if (phase == 1 && level.time - start >= 500) {
		trap_SendConsoleCommand(EXEC_APPEND, "bot_order visor exit\n");
		if (encounter) wired_episode_encounter();
		phase = 2;
	}
	int elapsed = level.time - start;
	if (elapsed >= report) {
		Com_Log(SEV_INFO, LOG_CH(ch_game), "EP play %d %d %d %d %d %s\n", elapsed,
		        level.numMonstersKilled, level.numMonstersSpawned, level.q1_found_secrets,
		        level.q1_total_secrets, vtos(g_entities[1].r.currentOrigin));
		report = elapsed + 1000;
	}
	if (elapsed >= (encounter ? 15000 : 120000)) {
		phase = 3;
		trap_SendConsoleCommand(EXEC_APPEND, "quit\n");
	}
}
