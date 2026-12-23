// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Link the real sampler with metadata and socket traps. No event, sound or
// damage entry points are available to a client sampling a pose.
#include "cg_local.h"
#include <stdio.h>
#include <stdlib.h>
#undef Com_Log
#define Com_Log(...) ((void)0)
#define Com_sprintf snprintf
#include "cg_monster.c"

cg_t cg;
cgs_t cgs;
vmCvar_t cg_debugAnim, cg_animSpeed;
static int variant;
#define CHECK(x) do { if (!(x)) { fprintf(stderr, "failed: %s\n", #x); return 1; } } while (0)

int Q_stricmp(const char *a, const char *b) { return strcmp(a, b); }
float Com_Clamp(float lo, float hi, float x) { return x < lo ? lo : x > hi ? hi : x; }
int trap_R_GetMDLAnimations(qhandle_t model, mdlAnimRange_t *out, int limit) { return variant == 4; }

qboolean trap_GetValue(char *out, int size, const char *key) {
	const wired_clip_map_t map = { 3, {
		{ "stand", "idle", "stand", 0, 8, 0, 0 },
		{ "attack", "shoot", "attack", 81, 9, 5, 5 },
		{ "attack", "leap", "attack", 60, 9, 2, 2 }
	} };
	if (size != sizeof(map) || strcmp(key, "char:fixture:clips")) return qfalse;
	memcpy(out, &map, sizeof(map));
	return qtrue;
}

int trap_R_GetIQMAnimations(qhandle_t model, iqmAnimInfo_t *out, int limit) {
	const iqmAnimInfo_t clips[] = {
		{ "idle", 2, 4, 8, 1 }, { "leap", 30, 8, 12, 0 },
		{ "attack", 10, 3, 24, 0 }, { "shoot", 40, 17, 30, 0 },
		{ "TORSO_RELOAD", 80, 10, 20, 0 }
	};
	if (model != 7 || limit < ARRAY_LEN(clips)) return 0;
	memcpy(out, clips, sizeof(clips));
	return variant == 4 ? 0 : 5 - variant;
}

#include "cg_iqm_parts.inc"
vmCvar_t cg_debugCharacterSkin;
static int draws, missingNeck;
static cgTemporalRole_t roles[9];
static refEntity_t submitted[9];

void CG_AddRefEntityWithPowerups(centity_t *cent, refEntity_t *part, entityState_t *s,
                                qboolean player, int team, cgTemporalRole_t role) {
	if (draws >= 9 || part->skinNum != draws || !(part->renderfx & WIRED_RF_IQM_SURFACE)) abort();
	submitted[draws] = *part;
	roles[draws++] = role;
}

#include "monster_foot_test.inc"

int trap_R_LerpTag(orientation_t *tag, clipHandle_t model, int old, int frame, float fraction, const char *name) {
	if (!strncmp(name, "ik_", 3)) return joint_fixture(tag, name);
	int neck = !strcmp(name, "tag_head");
	if (neck && missingNeck) return 0;
	AxisClear(tag->axis);
	VectorSet(tag->origin, 0, 0, neck ? 32 : frame < 20 ? 10 : 16);
	return 1;
}

static int layers(void) {
	clientInfo_t ci = {0};
	centity_t cent = {0};
	entityState_t *s = &cent.currentState;
	wired_body_anims_t body = {0};
	refEntity_t legs = {0}, torso = {0}, head = {0};
	int clips[] = {LEGS_WALKCR, LEGS_WALK, TORSO_DROP, TORSO_RAISE, TORSO_STAND, LEGS_JUMP, BOTH_DEATH1};
	for (int i = 0; i < ARRAY_LEN(clips); ++i) {
		animation_t *a = &ci.animations[clips[i]];
		a->firstFrame = i * 10;
		a->numFrames = 5;
		a->frameLerp = 50;
	}
	cg.time = 1300;
	s->generic1 = WIRED_CROUCH | WIRED_LOOK;
	s->legsAnim = MANIM_WALK;
	s->angles2[YAW] = 40;
	s->origin2[WIRED_SHOT_AT] = 1000;
	entityState_t original = *s;
	CHECK(wired_creature_layers(&cent, &ci, &body, &legs, &torso, &head));
	CHECK(legs.oldframe == 1 && torso.oldframe == 22);
	CHECK(torso.axis[0][1] > 0.27f && head.axis[0][1] > 0.40f);
	CHECK(!memcmp(&original, s, sizeof(original)));
	missingNeck = 1;
	CHECK(!wired_iqm_parts(&cent, &ci, &legs, &torso, &head, 0, 0, qtrue) && !draws);
	missingNeck = 0;
	CHECK(wired_iqm_parts(&cent, &ci, &legs, &torso, &head, 0, 0, qtrue));
	CHECK(draws == 3 && roles[0] != roles[1] && roles[1] != roles[2]);
	CHECK(torso.origin[2] == -6 && head.origin[2] == -6 && head.frame == torso.frame);
	CHECK(fabs(head.axis[0][1] - 0.642788f) < 0.001f);
	s->origin2[WIRED_HURT_AT] = 1260;
	CHECK(wired_creature_layers(&cent, &ci, &body, &legs, &torso, &head));
	CHECK(legs.oldframe == 1 && torso.oldframe == 22 && torso.axis[0][2] > 0.2f);
	cg.time = 1550;
	CHECK(wired_creature_layers(&cent, &ci, &body, &legs, &torso, &head));
	CHECK(torso.oldframe == 32 && torso.axis[0][2] == 0);
	ci.iqmModel = ci.iqmSegmented = qtrue;
	ci.bodyModel = 7;
	wired_bind_body(&body, "segmented", &ci);
	CHECK(!body.count && body.reload.numFrames == 10);
	CHECK(wired_creature_layers(&cent, &ci, &body, &legs, &torso, &head));
	CHECK(torso.oldframe == 87);
	s->origin2[WIRED_LEAP_AT] = 1500;
	CHECK(!wired_creature_layers(&cent, &ci, &body, &legs, &torso, &head));
	CHECK(legs.oldframe == 51);
	// Death supersedes an active leap even on a stale snapshot.
	s->legsAnim = MANIM_DEATH;
	CHECK(!wired_creature_layers(&cent, &ci, &body, &legs, &torso, &head));
	CHECK(legs.oldframe == 60 && draws == 3);
	memset(s, 0, sizeof(*s));
	CHECK(wired_creature_layers(&cent, &ci, &body, &legs, &torso, &head));
	CHECK(torso.oldframe >= 40 && head.axis[0][1] == 0 && !cent.pe.legs.animation);
	return 0;
}

int main(void) {
	const int rates[] = { 30, 60, 144, 250 };
	cg_animSpeed.integer = 1;
	CHECK(!layers());
	CHECK(!foot_test());
	for (variant = 0; variant <= 4; ++variant) {
		clientInfo_t ci = {0};
		ci.bodyModel = 7;
		ci.iqmModel = variant != 0;
		wired_body_anims_t body;
		wired_bind_body(&body, "fixture", &ci);
		CHECK(body.count == (variant == 3 ? 2 : 3));
		if (!variant || variant == 4) {
			centity_t corpse = {0};
			entityState_t *s = &corpse.currentState;
			s->legsAnim = MANIM_DEATH;
			s->frame = s->time2 = 20;
			s->time = 100;
			cg.time = 150;
			int frame, old;
			float back;
			CHECK(wired_body_frame(&corpse, &body, &frame, &old, &back));
			CHECK(frame == 20 && old == 19 && back == 0.5f);
		}
		for (int i = 0; i < ARRAY_LEN(rates); ++i) {
			centity_t cent = {0};
			entityState_t *es = &cent.currentState;
			es->legsAnim = MANIM_ATTACK;
			for (int j = 0; j * 1000 < 900 * rates[i]; ++j) {
				cg.time = j * 1000 / rates[i];
				es->time = cg.time / 100 * 100;
				es->frame = 81 + es->time / 100;
				es->time2 = es->frame == 81 ? 82 : es->frame;
				int frame, old, again, previous;
				float back, repeat;
				CHECK(wired_body_frame(&cent, &body, &frame, &old, &back));
				CHECK(wired_body_frame(&cent, &body, &again, &previous, &repeat));
				CHECK(frame == again && old == previous && back == repeat && back >= 0 && back <= 1);
				if (!variant || variant == 4) {
					CHECK(old == es->frame && frame == MIN(es->frame + 1, 89));
					if (old != frame) CHECK(fabsf(back - (1 - (cg.time - es->time) / 100.0f)) < 0.0001f);
					else CHECK(back == 1);
				}
				if (variant == 1) CHECK(frame >= 40 && frame <= 56 && old >= 40 && old <= 56 && frame - old <= 1);
				if (variant == 2) CHECK(frame >= 10 && frame <= 12 && old >= 10 && old <= 12);
				if (variant == 3) CHECK(frame >= 2 && frame <= 5 && old >= 2 && old <= 5);
				if (es->time == 400 && variant == 2) CHECK(frame == 11);
				if (es->time == 400 && variant == 1) CHECK(old >= 44);
			}
			if (variant > 0 && variant < 4) {
				int frame, old;
				float back;
				es->time = cg.time;
				es->frame = 61;
				es->time2 = 86;
				CHECK(wired_body_frame(&cent, &body, &frame, &old, &back));
				CHECK(old == 31 && frame == 32 && back == 1);
			}
		}
	}
	return 0;
}
