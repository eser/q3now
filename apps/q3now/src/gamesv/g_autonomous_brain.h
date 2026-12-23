// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef G_AUTONOMOUS_BRAIN_H
#define G_AUTONOMOUS_BRAIN_H

// Providers supply feasible actions only. Declaration order breaks ties
// (protect the actor first), independently of path enumeration or RNG.
typedef enum {
	WI_GOAL_COVER, WI_GOAL_ESCAPE, WI_GOAL_ATTACK, WI_GOAL_AMBUSH,
	WI_GOAL_ENGAGE, WI_GOAL_SEARCH, WI_GOAL_COUNT
} wired_goal_t;

typedef struct {
	int available[WI_GOAL_COUNT];
	int courage, aggression, discipline, curiosity;
	int health, morale, fear, stress;
} wired_brain_input_t;

typedef struct {
	wired_goal_t selected;
	int scores[WI_GOAL_COUNT]; // -1 means ineligible
} wired_decision_t;

static inline int wired_low_health( int courage, int aggression ) {
	int offset = (150 - 2 * courage - aggression) / 15;
	return 30 + (offset < -5 ? -5 : offset > 3 ? 3 : offset);
}

static inline wired_decision_t wired_choose_goal( const wired_brain_input_t *in ) {
	wired_decision_t out;
	out.selected = WI_GOAL_COUNT;
	int best = -1;
	for ( int i = 0; i < WI_GOAL_COUNT; ++i ) {
		out.scores[i] = -1;
		if ( !in->available[i] ) continue;
		int score;
		switch ( i ) {
		case WI_GOAL_COVER:
		case WI_GOAL_ESCAPE:
			// At neutral morale the individual injury threshold is
			// competitive with engaging. Fear favours gaining distance.
			score = 65 + 3 * (wired_low_health( in->courage, in->aggression ) - in->health)
			        + (50 - in->morale) / 2 + in->stress / 10;
			// Leave headroom for the escape preference at critical health.
			if ( score > 95 ) score = 95;
			if ( i == WI_GOAL_ESCAPE ) score += (30 - in->morale + in->fear) / 5;
			break;
		case WI_GOAL_ATTACK: score = 65 + in->aggression / 10 + (in->morale - 50) / 10; break;
		case WI_GOAL_AMBUSH: score = 64 + in->discipline / 5 + (100 - in->aggression) / 10 + (in->morale - 50) / 5; break;
		case WI_GOAL_ENGAGE: score = 64; break;
		case WI_GOAL_SEARCH: score = 40 + in->curiosity / 3; break;
		default: continue;
		}
		score = score < 0 ? 0 : score > 100 ? 100 : score;
		out.scores[i] = score;
		if ( score > best ) {
			out.selected = (wired_goal_t)i;
			best = score;
		}
	}
	return out;
}
#endif
