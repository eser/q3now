// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Private native test module. The shipping console has no probe command.
#define ConsoleCommand GameConsoleCommand
#include "g_svcmds.c"
#undef ConsoleCommand

void G_SpawnGEntityFromSpawnVars(void);

#define SPAWN(...) wired_test_spawn((char *[]){__VA_ARGS__, NULL})
#define CHECK(expr)                                                                                          \
	do {                                                                                                     \
		if (!(expr)) {                                                                                       \
			Com_Log(SEV_WARN, LOG_CH(ch_game), "Campaign check failed: %s\n", #expr);                         \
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

#include "q1_trigger_chains.inc"
#include "q1_monster_spawn.inc"
#include "q1_movers.inc"
void G_TouchTriggers(gentity_t *ent);
#include "q1_chthon.inc"
#include "q1_oldone.inc"
#include "q1_monsterjump.inc"
#include "q1_monster_idle.inc"
#include "q1_monster_motion.inc"
#include "q1_monster_attack.inc"
#include "q1_hknight.inc"
#include "q1_ogre.inc"
#include "q1_shambler.inc"
#include "q1_zombie.inc"
#include "q1_wizard.inc"
#include "q1_demon.inc"
#include "q1_fish.inc"
#include "q1_enforcer.inc"
#include "q1_shalrath.inc"
#include "q1_tarbaby.inc"
#include "q1_monster_leap.inc"
#include "q1_agent_orders.inc"
#include "q1_blackboard.inc"
#include "q1_clip_events.inc"
#include "q1_tactics.inc"
#include "q1_retreat.inc"
#include "q1_squad.inc"
#include "q1_coordination.inc"
#include "q1_personality.inc"
#include "q1_emotions.inc"
#include "q1_reaction.inc"
#include "q1_commitment.inc"
#include "q1_ambush.inc"
#include "q1_goals.inc"
#undef SPAWN
#undef CHECK

static int wired_test_hit_door(gentity_t *e) {
	for (int axis = 0; axis < 3; axis++)
		for (int side = 0; side < 2; side++)
			for (int a = 1; a < 6; a++)
				for (int b = 1; b < 6; b++) {
					vec3_t from, to;
					trace_t tr;
					for (int j = 0; j < 3; j++) {
						float f = (j == (axis + 1) % 3 ? a : b) / 6.f;
						from[j] = to[j] = e->r.absmin[j] + f * (e->r.absmax[j] - e->r.absmin[j]);
					}
					from[axis] = side ? e->r.absmax[axis] + 2 : e->r.absmin[axis] - 2;
					to[axis] = side ? e->r.absmin[axis] : e->r.absmax[axis];
					trap_Trace(&tr, from, NULL, NULL, to, ENTITYNUM_NONE, MASK_SHOT);
					if (!tr.startsolid && tr.entityNum == e->s.number)
						return 1;
				}
	return 0;
}

qboolean ConsoleCommand(void) {
	char cmd[64];
	trap_Argv(0, cmd, sizeof(cmd));
	if (!strcmp(cmd, "monsterprobe")) {
		trap_Argv(1, cmd, sizeof(cmd));
		if (!strcmp(cmd, "jumproute")) { wired_test_jump_route(); return qtrue; }
		if (!strcmp(cmd, "jump")) { wired_test_monsterjump(); return qtrue; }
		if (!strcmp(cmd, "oldone")) { wired_test_oldone(); return qtrue; }
		if (!strcmp(cmd, "chthon")) { wired_test_chthon(); return qtrue; }
		if (!strcmp(cmd, "ogre")) { wired_test_ogre(); return qtrue; }
		if (!strcmp(cmd, "shambler")) { wired_test_shambler(); return qtrue; }
		if (!strcmp(cmd, "zombie")) { wired_test_zombie(); return qtrue; }
		if (!strcmp(cmd, "wizard")) { wired_test_wizard(); return qtrue; }
		if (!strcmp(cmd, "demon")) { wired_test_demon(); return qtrue; }
		if (!strcmp(cmd, "fish")) { wired_test_fish(); return qtrue; }
		if (!strcmp(cmd, "tarbaby")) { wired_test_tarbaby(); return qtrue; }
		if (!strcmp(cmd, "shalrath")) { wired_test_shalrath(); return qtrue; }
		if (!strcmp(cmd, "enforcer")) { wired_test_enforcer(); return qtrue; }
		if (!strcmp(cmd, "hknight")) { wired_test_hell_knight(); return qtrue; }
		if (!strcmp(cmd, "movers")) { wired_test_movers(); return qtrue; }
		if (!strcmp(cmd, "dying")) { wired_test_death_save(); return qtrue; }
		if (!strcmp(cmd, "fallen")) { wired_test_death_resume(); return qtrue; }
		if (!strcmp(cmd, "patrol")) { wired_test_patrol(); return qtrue; }
		if (!strcmp(cmd, "forget")) {
			gentity_t *m = G_Find(NULL, FOFS(targetname), "patroller");
			if (m) {
				G_FreeEntity(m);
				if (!G_Find(NULL, FOFS(targetname), "patroller"))
					Com_Log(SEV_INFO, LOG_CH(ch_game), "PASS removed patroller before load\n");
			}
			return qtrue;
		}
		if (!strcmp(cmd, "resume")) { wired_test_patrol_resume(); return qtrue; }
		wired_test_monster_census();
		if (!strcmp(cmd, "attacks")) {
			wired_test_monster_attacks();
			wired_test_monster_deaths();
			wired_test_clip_events();
		} else if (!strcmp(cmd, "leapsave")) {
			wired_test_leap_save();
		} else if (!strcmp(cmd, "reaction")) {
			wired_test_reaction();
			wired_test_commitment();
		} else if (!strcmp(cmd, "emotions")) {
			wired_test_emotions();
		} else if (!strcmp(cmd, "personality")) {
			wired_test_personality();
		} else if (!strcmp(cmd, "memory")) {
			wired_test_blackboard();
		} else if (!strcmp(cmd, "investigate")) {
			wired_test_investigation();
		} else if (!strcmp(cmd, "orders")) {
			wired_test_agent_orders();
		} else if (!strcmp(cmd, "goals")) {
			wired_test_goals();
		} else if (!strcmp(cmd, "ambush")) {
			wired_test_ambush();
		} else if (!strcmp(cmd, "coordinate")) {
			wired_test_coordination();
		} else if (!strcmp(cmd, "squad")) {
			wired_test_squad();
		} else if (!strcmp(cmd, "retreat")) {
			wired_test_retreat();
		} else if (!strcmp(cmd, "tactics")) {
			wired_test_tactics();
		} else if (!strcmp(cmd, "stress")) {
			wired_test_tactics();
			wired_test_monster_routes();
			wired_test_monster_steps();
			wired_test_monster_stairs();
			wired_test_monster_stress();
		} else if (trap_Argc() > 1) wired_test_monster_lifecycle();
		return qtrue;
	}
	if (strcmp(cmd, "doorprobe"))
		return GameConsoleCommand();
	wired_test_monster_census();
	gentity_t *player = &g_entities[0];
	player->client = &level.clients[0];
	player->health = player->client->ps.stats[STAT_HEALTH] = 100;
	VectorSet(player->r.mins, -15, -15, -24);
	VectorSet(player->r.maxs, 15, 15, 32);
	for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !e->classname || strncmp(e->classname, "q1_func_door", 12))
			continue;
		gentity_t *m = e->teammaster ? e->teammaster : e;
		int hit = wired_test_hit_door(e);
		int before = m->moverState || m->count;
		G_Damage(e, player, player, NULL, NULL, 8, 0, MOD_MACHINEGUN);
		int after = m->moverState || m->count;
		Com_Log(SEV_INFO, LOG_CH(ch_game), "PROBE %s %s %d %s %s %d %d %d %d\n", e->classname, e->model,
				e->spawnflags, e->targetname ? e->targetname : "-", m->model, hit, e->takedamage, before,
				after);
	}
	for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !e->classname || strcmp(e->classname, "q1_trigger_secret"))
			continue;
		int before = level.q1_found_secrets;
		vec3_t center;
		VectorAdd(e->r.absmin, e->r.absmax, center);
		VectorScale(center, 0.5f, player->client->ps.origin);
		int contact = e->r.linked && (e->r.contents & CONTENTS_TRIGGER);
		G_TouchTriggers(player);
		G_TouchTriggers(player);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "AREA %s %d %d %d %d\n", e->model, contact,
				level.q1_found_secrets - before, !!e->touch, level.q1_total_secrets);
	}
	for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !e->classname || strcmp(e->classname, "q1_func_door") || !(e->spawnflags & 24))
			continue;
		player->client->ps.stats[STAT_HOLDABLE_BITS] = 0;
		if (e->touch)
			e->touch(e, player, NULL);
		int empty = e->moverState;
		player->client->ps.stats[STAT_HOLDABLE_BITS] =
			BG_HOLDABLE_BIT((e->spawnflags & 8) ? HI_KEY_SILVER : HI_KEY_GOLD);
		if (e->touch)
			e->touch(e, player, NULL);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "LOCK %s %d %d\n", e->model, empty, e->moverState);
	}
	player->client->ps.stats[STAT_HOLDABLE_BITS] = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !e->item || (e->item->giTag != HI_KEY_GOLD && e->item->giTag != HI_KEY_SILVER) ||
			e->item->giType != IT_HOLDABLE)
			continue;
		int tag = e->item->giTag;
		// A delayed holdable still has a touch callback but cannot be collected.
		VectorCopy(e->r.currentOrigin, player->client->ps.origin);
		G_TouchTriggers(player);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "PICK %d %d\n", tag,
				!!(player->client->ps.stats[STAT_HOLDABLE_BITS] & BG_HOLDABLE_BIT(tag)));
	}
	for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !e->classname || strcmp(e->classname, "q1_func_door") || !(e->spawnflags & 24))
			continue;
		if (e->touch)
			e->touch(e, player, NULL);
		Com_Log(SEV_INFO, LOG_CH(ch_game), "UNLOCK %s %d\n", e->model, e->moverState);
	}
	// Dispatch each target name once. A named slave must activate its master.
	for (int i = MAX_CLIENTS; i < level.num_entities; i++) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || !e->classname || strncmp(e->classname, "q1_func_door", 12) || !e->targetname)
			continue;
		gentity_t *m = e->teammaster ? e->teammaster : e;
		if (!m->moverState && !m->count) {
			gentity_t source = {0};
			source.inuse = qtrue;
			source.target = e->targetname;
			G_UseTargets(&source, player);
		}
		Com_Log(SEV_INFO, LOG_CH(ch_game), "TARGET %s %d\n", e->model, m->moverState || m->count);
	}
	char mode[16];
	trap_Argv(1, mode, sizeof(mode));
	if (!strcmp(mode, "chains"))
		wired_test_chains(player);
	if (!strcmp(mode, "timed"))
		wired_test_teleport_chain(player);
	return qtrue;
}
