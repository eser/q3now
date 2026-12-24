// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "g_behavior.h"
void G_SpawnGEntityFromSpawnVars(void);

static gentity_t *gunner;
static int probeStart, attackStart, previousFrame = -1, dog, knight, hell, ogre, sham, zombie, wizard, demon, fish, enforcer, shalrath, tarbaby;

static void wired_probe_chthon(void) {
	static int phase;
	gentity_t *player = g_entities;
	if (!gunner) {
		if (!player->client || player->client->sess.sessionTeam == TEAM_SPECTATOR) return;
		gunner = G_Find(NULL, FOFS(classname), "q1_monster_boss");
		gentity_t *rune = G_Find(NULL, FOFS(classname), "q1_item_sigil");
		if (!gunner || !rune || !rune->touch) {
			trap_SendConsoleCommand(EXEC_APPEND, "quit\n");
			return;
		}
		vec3_t at = {-54,64,48}, angles = {-4,0,0};
		player->client->noclip = qtrue;
		player->flags |= FL_GODMODE;
		G_SetOrigin(player, at);
		VectorCopy(at, player->client->ps.origin);
		VectorClear(player->client->ps.velocity);
		SetClientViewAngle(player, angles);
		rune->touch(rune, player, NULL);
		probeStart = level.time;
		Com_Log(SEV_INFO, LOG_CH(ch_game), "POSE spawn %d\n", gunner->s.number);
	}
	if (!gunner->inuse || level.time - probeStart > 24000) {
		trap_SendConsoleCommand(EXEC_APPEND, "quit\n");
		return;
	}
	if (gunner->s.frame != previousFrame) {
		previousFrame = gunner->s.frame;
		Com_Log(SEV_INFO, LOG_CH(ch_game), "POSE server %d %d %d\n",
		        level.time - probeStart, previousFrame, gunner->health);
	}
	if (level.time - probeStart < 3980 || gunner->health <= 0) return;
	gentity_t *a = G_Find(NULL, FOFS(targetname), "t12");
	gentity_t *b = G_Find(NULL, FOFS(targetname), "t13");
	gentity_t *event = G_Find(NULL, FOFS(targetname), "t14");
	if (!phase && a->moverState == MOVER_POS1 && b->moverState == MOVER_POS1) {
		a->use(a, NULL, player);
		b->use(b, NULL, player);
		phase = 1;
	} else if (phase && a->moverState == MOVER_POS2 && b->moverState == MOVER_POS2) {
		event->use(event, NULL, player);
		phase = 0;
	}
}

static void wired_probe_oldone(void) {
	static gentity_t *train, *portal;
	static int finished;
	gentity_t *player = g_entities;
	if (!gunner) {
		if (!player->client || player->client->sess.sessionTeam == TEAM_SPECTATOR) return;
		gunner = G_Find(NULL, FOFS(classname), "q1_monster_oldone");
		train = G_Find(NULL, FOFS(targetname), "t33");
		portal = G_Find(NULL, FOFS(target), "t33");
		if (!gunner || !train || !portal) { trap_SendConsoleCommand(EXEC_APPEND, "quit\n"); return; }
		if (!G_ClassnameIs(portal, "trigger_teleport")) portal = G_Find(portal, FOFS(target), "t33");
		if (!portal || !portal->touch) { trap_SendConsoleCommand(EXEC_APPEND, "quit\n"); return; }
		FindIntermissionPoint();
		player->client->noclip = qtrue;
		player->flags |= FL_GODMODE;
		G_SetOrigin(player, level.intermission_origin);
		VectorCopy(level.intermission_origin, player->client->ps.origin);
		VectorClear(player->client->ps.velocity);
		SetClientViewAngle(player, level.intermission_angle);
		if (train->use) train->use(train, NULL, player);
		probeStart = level.time;
		Com_Log(SEV_INFO, LOG_CH(ch_game), "POSE spawn %d\n", gunner->s.number);
	}
	if (!gunner->inuse || finished) {
		if (!finished) finished = level.time;
		if (level.time - finished == 300) trap_SendConsoleCommand(EXEC_APPEND, "screenshot burst png silent\n");
		if (level.time - finished > 600) trap_SendConsoleCommand(EXEC_APPEND, "quit\n");
		return;
	}
	if (gunner->s.frame != previousFrame) {
		previousFrame = gunner->s.frame;
		Com_Log(SEV_INFO, LOG_CH(ch_game), "POSE server %d %d %d\n",
		        level.time - probeStart, previousFrame, gunner->health);
	}
	if (!level.q1Finale && Distance(train->r.currentOrigin, gunner->r.currentOrigin) < 115)
		portal->touch(portal, player, NULL);
}

static void wired_probe_start(void) {
	if (trap_Cvar_VariableIntegerValue("pose_oldone") && trap_Cvar_VariableIntegerValue("pose_probe")) {
		wired_probe_oldone();
		return;
	}
	if (trap_Cvar_VariableIntegerValue("pose_chthon") && trap_Cvar_VariableIntegerValue("pose_probe")) {
		wired_probe_chthon();
		return;
	}
	if (gunner) {
		int duration = dog ? 780 : knight == 2 || hell == 2 ? 1080 : knight || hell ? 980 : 960;
		if (tarbaby && attackStart) {
			static int killed, captured;
			duration = 1290;
			if (!killed && level.time - attackStart >= 880) {
				killed = level.time;
				G_Damage(gunner, NULL, NULL, NULL, NULL, 500, DAMAGE_NO_PROTECTION, MOD_SHOTGUN);
				Com_Log(SEV_INFO, LOG_CH(ch_game), "POSE tar death %d %d\n",
				        gunner->s.frame, gunner->nextthink - killed);
			}
			if (killed && !captured && level.time - killed >= 240) {
				captured = 1;
				trap_SendConsoleCommand(EXEC_APPEND, "screenshot burst png silent\n");
			}
		}
		if (shalrath) duration = 1070;
		if (enforcer) duration = 1370;
		if (fish) duration = 1770;
		if (demon) {
			int last = demon == 1 ? 68 : 38;
			duration = previousFrame == last ? gunner->s.time - attackStart + 70 : 7000;
		}
		if (wizard && attackStart) {
			static int lastShot;
			gentity_t *bolt = G_Find(NULL, FOFS(classname), "q1_wizard_spike");
			if (bolt && bolt->s.eType == ET_MISSILE && bolt->s.pos.trTime != lastShot) {
				lastShot = bolt->s.pos.trTime;
				Com_Log(SEV_INFO, LOG_CH(ch_game), "POSE spike %d\n", lastShot - attackStart);
			}
		}
		if (zombie) {
			const int ticks[] = {0,13,14,12,80};
			duration = ticks[zombie] * 100 - 20;
		}
		if (sham) {
			const int last[] = {0,46,55,64,76};
			duration = previousFrame == last[sham] ? gunner->s.time - attackStart + 70 : 7000;
		}
		if (ogre) {
			// The smash recovery pause varies. Wait for the actual last pose.
			int last = ogre == 1 ? 46 : ogre == 2 ? 60 : 66;
			duration = previousFrame == last ? gunner->s.time - attackStart + 70 : 7000;
		}
		if (level.time - probeStart > (zombie == 4 ? 10000 : 7000) || (attackStart && level.time - attackStart > duration))
			trap_SendConsoleCommand(EXEC_APPEND, "quit\n");
		return;
	}
	if (!trap_Cvar_VariableIntegerValue("pose_probe")) return;
	gentity_t *player = &g_entities[0];
	if (!player->inuse || !player->client || player->client->sess.sessionTeam == TEAM_SPECTATOR) return;
	dog = trap_Cvar_VariableIntegerValue("pose_dog");
	vec3_t at = {144,554,24.125f}, angles = {15,180,0};
	if (dog) angles[0] = 29;
	knight = trap_Cvar_VariableIntegerValue("pose_knight");
	if (knight == 2) at[0] = 180;
	hell = trap_Cvar_VariableIntegerValue("pose_hell");
	ogre = trap_Cvar_VariableIntegerValue("pose_ogre");
	sham = trap_Cvar_VariableIntegerValue("pose_shambler");
	if (sham < 0 || sham > 4) sham = 0;
	tarbaby = trap_Cvar_VariableIntegerValue("pose_tarbaby");
	shalrath = trap_Cvar_VariableIntegerValue("pose_shalrath");
	enforcer = trap_Cvar_VariableIntegerValue("pose_enforcer");
	fish = trap_Cvar_VariableIntegerValue("pose_fish");
	demon = trap_Cvar_VariableIntegerValue("pose_demon");
	wizard = trap_Cvar_VariableIntegerValue("pose_wizard");
	zombie = trap_Cvar_VariableIntegerValue("pose_zombie");
	if (zombie < 0 || zombie > 4) zombie = 0;
	if (fish) {
		VectorSet(at, 618, 978, -342);
		angles[0] = 26; // Look down toward the submerged bite.
	}
	if (demon) at[0] = 170;
	if (sham || ogre || demon) angles[0] = 0;
	if (hell == 2 || sham || ogre || zombie || wizard || enforcer || shalrath || tarbaby) at[0] = 180; // Keep the player clear of the hazard at x=220.
	G_SetOrigin(player, at);
	VectorCopy(at, player->client->ps.origin);
	VectorClear(player->client->ps.velocity);
	SetClientViewAngle(player, angles);
	player->client->ps.stats[STAT_ARMOR] = 0;
	player->client->ps.powerups[PW_BATTLESUIT] = 0;
	player->health = player->client->ps.stats[STAT_HEALTH] = 100;
	trap_LinkEntity(player);
	level.spawning = qtrue;
	level.numSpawnVars = 3;
	level.spawnVars[0][0] = "targetname"; level.spawnVars[0][1] = "comparison";
	level.spawnVars[1][0] = "classname";
	level.spawnVars[1][1] = tarbaby ? "q1_monster_tarbaby" :
	                        shalrath ? "q1_monster_shalrath" :
	                        enforcer ? "q1_monster_enforcer" : fish ? "q1_monster_fish" :
	                        demon ? "q1_monster_demon1" : wizard ? "q1_monster_wizard" : zombie ? "q1_monster_zombie" :
	                        sham ? "q1_monster_shambler" : ogre ? "q1_monster_ogre" :
	                        hell ? "q1_monster_hell_knight" : dog ? "q1_monster_dog" :
	                        knight ? "q1_monster_knight" : "q1_monster_army";
	level.spawnVars[2][0] = "origin";
	level.spawnVars[2][1] = fish ? "552 978 -342" : wizard ? "80 554 56.125" :
	                        hell == 2 || sham == 4 || ogre == 3 || demon == 2 ? "40 554 24.125" : "80 554 24.125";
	G_SpawnGEntityFromSpawnVars();
	level.spawning = qfalse;
	level.numSpawnVars = 0;
	gunner = G_Find(NULL, FOFS(targetname), "comparison");
	if (!gunner) { trap_SendConsoleCommand(EXEC_APPEND, "quit\n"); return; }
	if (demon) gunner->s.groundEntityNum = ENTITYNUM_WORLD;
	if (sham == 2 || sham == 3) gunner->health--;
	gunner->behaviorState->difficultySkill = 3;
	gunner->behaviorState->enemy = 0;
	probeStart = level.time;
	Com_Log(SEV_INFO, LOG_CH(ch_game), "POSE spawn %d\n", gunner->s.number);
}

static int wired_probe_sounds(void) {
	int n = 0;
	for (int i = MAX_CLIENTS; i < level.num_entities; i++)
		if (g_entities[i].inuse && g_entities[i].s.eType == ET_EVENTS + EV_GENERAL_SOUND) n++;
	return n;
}

static void wired_probe_behavior(gentity_t *ent) {
	if (!gunner) { G_RunBehavior(ent); return; }
	if (ent != gunner) { trap_UnlinkEntity(ent); return; }
	if (trap_Cvar_VariableIntegerValue("pose_chthon") || trap_Cvar_VariableIntegerValue("pose_oldone")) { G_RunBehavior(ent); return; }
	if (level.time - probeStart < 600) return;
	int hp = g_entities[0].health, sounds = wired_probe_sounds(), light = ent->s.constantLight;
	// Pin pellet spread as well as melee rolls so both renderers
	// receive the same knockback during the light coverage comparison.
	wired_rng_seed_libc(419u + level.time - probeStart);
	if (hell == 2 && !attackStart) wired_rng_seed_libc(2);
	if (tarbaby) wired_rng_seed_libc(1);
	if ((wizard || enforcer || shalrath) && !attackStart) wired_rng_seed_libc(1);
	if (zombie && !attackStart) {
		const unsigned seed[] = {0,3,1,2};
		if (zombie == 4) G_Damage(ent, NULL, NULL, NULL, NULL, 25, 0, MOD_SHOTGUN);
		else wired_rng_seed_libc(seed[zombie]);
	}
	if (sham && !attackStart) wired_rng_seed_libc(sham == 3 ? 2 : 1);
	if (ogre && !attackStart) wired_rng_seed_libc(ogre == 1 ? 2 : 1);
	G_RunBehavior(ent);
	if ((ent->s.legsAnim & ~ANIM_TOGGLEBIT) != (zombie == 4 ? MANIM_PAIN : MANIM_ATTACK) || !ent->s.time2) return;
	if (!attackStart) attackStart = level.time;
	int damage = hp - g_entities[0].health, sound = wired_probe_sounds() - sounds;
	if (previousFrame == ent->s.frame && !damage && !sound && light == ent->s.constantLight) return;
	previousFrame = ent->s.frame;
	Com_Log(SEV_INFO, LOG_CH(ch_game), "POSE server %d %d %d %d %d\n",
	        level.time - attackStart, ent->s.frame, damage, sound, !light && !!ent->s.constantLight);
}
