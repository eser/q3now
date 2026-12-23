// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef G_AUTONOMOUS_BRAIN_H
#define G_AUTONOMOUS_BRAIN_H

// Wired Intel accompany orders and monster rally use the same spacing.
#define WIRED_FORMATION_DISTANCE (3.5f * 32.0f)

static inline int wired_in_formation( float distanceSquared, float spacing ) {
	return distanceSquared < spacing * spacing;
}

// TASK-5.2: determination belongs to the order, not the character.
// Locked directives never divert while the order remains valid.
typedef unsigned char wired_determination_t;
enum { WI_BALANCED = 50, WI_LOCKED = 100 };

static inline int wired_can_divert( wired_determination_t determination, int urgency ) {
	return determination < WI_LOCKED && urgency > determination;
}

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

typedef struct {
	int since, enemy;
	wired_determination_t determination;
	unsigned char goal, visible, criticalHit;
} wired_commitment_t;

static inline wired_commitment_t wired_new_order( wired_determination_t determination ) {
	wired_commitment_t order = {0};
	order.determination = determination;
	order.goal = WI_GOAL_COUNT;
	return order;
}

// Attack and approach are steps of one combat objective. A cooldown must
// neither restart commitment nor keep an eligible shot from being taken.
static inline const char *wired_arbitrate( wired_decision_t *d, wired_commitment_t *order,
                                          int now, int enemy, int visible, int urgent ) {
	int previous = order->goal;
	int next = d->selected;
	int valid = previous < WI_GOAL_COUNT && order->enemy == enemy && order->visible == visible;
	if ( valid && previous == WI_GOAL_ATTACK && d->scores[previous] < 0 ) previous = WI_GOAL_ENGAGE;
	valid = valid && d->scores[previous] >= 0;
	const char *reason = "selected";
	if ( valid && (previous == next || (previous == WI_GOAL_ENGAGE && next == WI_GOAL_ATTACK)) ) {
		order->goal = next;
		return "continue";
	}
	if ( !valid ) {
		if ( order->goal != WI_GOAL_COUNT ) reason = "invalidated";
	} else if ( urgent && previous != WI_GOAL_COVER && previous != WI_GOAL_ESCAPE &&
	            wired_can_divert( order->determination, 100 ) ) {
		// A small change between two safe routes isn't a new emergency.
		reason = "critical-health";
	} else {
		int minimum = 100 + 4 * order->determination;
		int margin = 2 + order->determination / 10;
		int holding = now - order->since < minimum;
		if ( holding || order->determination == WI_LOCKED || d->scores[next] - d->scores[previous] < margin ) {
			d->selected = (wired_goal_t)previous;
			order->goal = previous;
			return holding ? "minimum-duration" : "switch-margin";
		}
		reason = "higher-utility";
	}
	order->goal = next;
	order->since = now;
	order->enemy = enemy;
	order->visible = visible;
	return reason;
}

#endif
