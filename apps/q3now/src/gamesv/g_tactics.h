// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#pragma once

#if FEAT_MONSTER_AI && FEAT_RECAST_NAVMESH
#define WI_TACTICAL_POINTS 12
#define WI_TACTICAL_TRACES 192

typedef enum { WI_HIDE, WI_ESCAPE, WI_AMBUSH, WI_RETREAT, WI_FLANK, WI_RALLY } wired_tactic_t;
typedef enum {
	WI_REACHABLE, WI_NO_FLOOR, WI_NO_ROOM, WI_NO_MESH, WI_NO_ROUTE, WI_WRONG_FLOOR,
	WI_CLOSED, WI_TOO_LONG, WI_EXPOSED, WI_NO_GAIN, WI_NO_SHOT, WI_RESERVED
} wired_rejection_t;

typedef struct {
	vec3_t origin;
	wired_rejection_t reason;
	int flags, score;
	float cost, gain, exposure, angle; // route units, separation gained, visible fraction, flank degrees
	qboolean visible, escape;
} wired_tactical_point_t;

typedef struct {
	int count, accepted, paths, traces;
	wired_tactical_point_t points[WI_TACTICAL_POINTS]; // accepted first, best to worst
} wired_tactical_result_t;

// Supply actor origins, not floor coordinates. NULL samples a local ring pair.
// The threat is a remembered position. The query never reads an enemy entity.
int wired_rank_points( gentity_t *actor, const vec3_t threat, wired_tactic_t tactic,
                       const vec3_t *seeds, int count, wired_tactical_result_t *result );
#endif
