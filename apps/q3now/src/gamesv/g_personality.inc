// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

LOG_DECLARE_CHANNEL( ch_personality, "game.behavior.personality" );

static void wired_init_personality( gentity_t *ent, const char *name ) {
	static const char *fields[WI_TRAITS] = {
		"personality.courage", "personality.aggression", "personality.discipline",
		"personality.loyalty", "personality.curiosity", "personality.stability"
	};
	wired_personality_t *p = &ent->behaviorState->personality;
	char value[32];
	int spread = Q1_WalkField( name, "personality.variation", value ) ? atoi( value ) : 0;
	// Map and spawn slot give repeatable individuals without consuming
	// combat rolls or depending on the order of behavior pool allocation.
	unsigned seed = (unsigned)trap_Cvar_VariableIntegerValue( "sv_mapChecksum" ) ^
	                (unsigned)ent->s.number * 2654435761u;
	for ( int i = 0; i < WI_TRAITS; ++i ) {
		int center = Q1_WalkField( name, fields[i], value ) ? atoi( value ) : 50;
		seed = seed * 1664525u + 1013904223u;
		int offset = (int)((seed >> 16) % (2 * spread + 1)) - spread;
		p->base[i] = MAX( 0, MIN( 100, center + offset ) );
		p->learned[i] = 0;
	}
}

static int wired_trait( const behaviorState_t *bs, wired_trait_t trait ) {
	const wired_personality_t *p = &bs->personality;
	int value = p->base[trait] + p->learned[trait];
	return MAX( 0, MIN( 100, value ) );
}

#if FEAT_RECAST_NAVMESH
static void wired_learn( gentity_t *ent, wired_trait_t trait, int direction ) {
	behaviorState_t *bs = ent->behaviorState;
	wired_personality_t *p = &bs->personality;
	int step = 3 - wired_trait( bs, WI_STABILITY ) / 40;
	int delta = p->learned[trait] + direction * step;
	int low = MAX( -WIRED_LEARNING_LIMIT, -(int)p->base[trait] );
	int high = MIN( WIRED_LEARNING_LIMIT, 100 - p->base[trait] );
	p->learned[trait] = MAX( low, MIN( high, delta ) );
	Com_Log( SEV_DEBUG, LOG_CH(ch_personality), "actor=%d trait=%d base=%d learned=%d effective=%d\n",
	         ent->s.number, trait, p->base[trait], p->learned[trait], wired_trait( bs, trait ) );
}
#endif
