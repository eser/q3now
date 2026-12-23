// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

LOG_DECLARE_CHANNEL( ch_emotions, "game.behavior.emotions" );

typedef enum { WI_HURT, WI_PRESSURE, WI_LOSS, WI_SUPPORT } wired_stimulus_t;

static byte wired_adjust( byte value, int change ) {
	int next = value + change;
	return MAX( 0, MIN( 100, next ) );
}

// Settle in whole simulation quanta, preserving the fractional remainder.
// The first quantum starts after the quiet period following a stimulus.
static void wired_settle( behaviorState_t *bs ) {
	wired_emotions_t *e = &bs->emotions;
	if ( level.time <= e->lastUpdate ) return;
	int ticks = (level.time - e->lastUpdate) / 250;
	if ( !ticks ) return;
	e->lastUpdate += ticks * 250;
	int amount = ticks * (1 + wired_trait( bs, WI_STABILITY ) / 40);
	e->fear = wired_adjust( e->fear, -amount );
	e->anger = wired_adjust( e->anger, -amount );
	e->stress = wired_adjust( e->stress, -amount );
	int gap = 50 - e->morale;
	e->morale = wired_adjust( e->morale, MAX( -amount, MIN( gap, amount ) ) );
}

static void wired_feel( gentity_t *ent, wired_stimulus_t event ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_emotions_t *e = &bs->emotions;
	wired_settle( bs );
	int fear = 15 - wired_trait( bs, WI_COURAGE ) / 8;
	int anger = 3 + wired_trait( bs, WI_AGGRESSION ) / 8;
	int strain = 15 - wired_trait( bs, WI_DISCIPLINE ) / 8;
	int bond = 4 + wired_trait( bs, WI_LOYALTY ) / 8;
	int morale = -fear / 2;
	switch ( event ) {
	case WI_HURT:
		strain += 5;
		break;
	case WI_PRESSURE:
		fear /= 2;
		anger /= 3;
		morale /= 2;
		break;
	case WI_LOSS:
		fear += bond / 2;
		anger += bond / 2;
		morale = -bond;
		break;
	case WI_SUPPORT:
		fear = -bond;
		anger = 0;
		strain = -bond;
		morale = bond;
		break;
	}
	e->fear = wired_adjust( e->fear, fear );
	e->anger = wired_adjust( e->anger, anger );
	e->stress = wired_adjust( e->stress, strain );
	e->morale = wired_adjust( e->morale, morale );
	e->lastUpdate = MIN( level.time, 0x7fffffff - WIRED_CALM_DELAY_MS ) + WIRED_CALM_DELAY_MS;
	static const char *names[] = { "hurt", "pressure", "loss", "support" };
	Com_Log( SEV_DEBUG, LOG_CH(ch_emotions), "actor=%d event=%s fear=%d anger=%d stress=%d morale=%d\n",
	         ent->s.number, names[event], e->fear, e->anger, e->stress, e->morale );
}

// Nearby unsquadded map monsters share a side. An explicit squad always
// takes precedence. A reinforcement must join the same known fight.
static void wired_witness( gentity_t *source, wired_stimulus_t event ) {
	if ( !(source->flags & FL_Q1MONSTER) ) return;
	vec3_t target;
	VectorCopy( source->r.currentOrigin, target );
	target[2] += 25;
	for ( int i = 0; i < MAX_MONSTERS; ++i ) {
		gentity_t *ally = behaviorOwners[i];
		if ( !ally || ally == source || !ally->inuse || !ally->aiThink || ally->health <= 0 ||
		     !(ally->flags & FL_Q1MONSTER) || DistanceSquared( ally->r.currentOrigin, source->r.currentOrigin ) > 768*768 )
			continue;
		if ( (source->squad || ally->squad) && !G_SameSquad( source, ally ) ) continue;
		behaviorState_t *bs = ally->behaviorState;
		if ( event == WI_SUPPORT && (bs->enemy != source->behaviorState->enemy ||
		     !wired_confidence( &bs->observation, bs->enemy, level.time )) ) continue;
		vec3_t eye;
		VectorCopy( ally->r.currentOrigin, eye );
		eye[2] += 25;
		if ( Q1_LineOfSight( ally, eye, target, NULL ) ) wired_feel( ally, event );
	}
}
