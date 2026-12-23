// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Link the real sampler with only metadata traps. No event, sound or
// damage entry points are available to a client sampling a pose.
#include "cg_local.h"
#include <stdio.h>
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
		{ "attack", 10, 3, 24, 0 }, { "shoot", 40, 17, 30, 0 }
	};
	if (model != 7 || limit < 4) return 0;
	memcpy(out, clips, sizeof(clips));
	return variant == 4 ? 0 : 5 - variant;
}

int main(void) {
	const int rates[] = { 30, 60, 144, 250 };
	cg_animSpeed.integer = 1;
	for (variant = 0; variant <= 4; ++variant) {
		clientInfo_t ci = {0};
		ci.bodyModel = 7;
		ci.iqmModel = variant != 0;
		wired_body_anims_t body;
		wired_bind_body(&body, "fixture", &ci);
		CHECK(body.count == (variant == 3 ? 2 : 3));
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
				if (!variant || variant == 4) CHECK(frame == es->frame && old == es->time2 - 1);
				if (variant == 1) CHECK(frame >= 40 && frame <= 56 && old >= 40 && old <= 56 && frame - old <= 1);
				if (variant == 2) CHECK(frame >= 10 && frame <= 12 && old >= 10 && old <= 12);
				if (variant == 3) CHECK(frame >= 2 && frame <= 5 && old >= 2 && old <= 5);
				if (es->time == 400 && variant < 3) CHECK(frame == (variant == 0 ? 85 : variant == 1 ? 44 : 11));
			}
			if (variant > 0 && variant < 4) {
				int frame, old;
				float back;
				es->frame = 61;
				es->time2 = 86;
				CHECK(wired_body_frame(&cent, &body, &frame, &old, &back));
				CHECK(frame == 31 && old == frame);
			}
		}
	}
	return 0;
}
