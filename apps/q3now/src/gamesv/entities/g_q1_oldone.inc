// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1996-2022 id Software LLC
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Base quakec/monsters/shub.qc. Keep the idle cursor running during
// the first three seconds of the finale, independently of the two cues.
static void wired_oldone_sound( gentity_t *boss, const char *slot ) {
	char path[MAX_QPATH];
	if ( trap_GetValue( path, sizeof(path), va("char:oldone:sounds.%s", slot) ) && path[0] )
		G_Sound( boss, CHAN_VOICE, G_SoundIndex( path ) );
}

static void wired_oldone_burst( gentity_t *boss ) {
	wired_oldone_sound( boss, "gib" );
	gentity_t *burst = G_TempEntity( boss->r.currentOrigin, EV_GIB_PLAYER );
	burst->s.generic1 = WIRED_Q1_SHUB;
	burst->s.eventParm = 255;

	if ( trap_FS_FOpenFile( "progs/player.mdl", NULL, FS_READ ) > 0 ) {
		gentity_t *hero = G_Spawn();
		hero->classname = "q1_finale_player";
		hero->s.modelindex = G_ModelIndex( "progs/player.mdl" );
		hero->s.frame = 1;
		hero->s.apos.trBase[YAW] = 290;
		vec3_t offset = { -32, -264, 0 }, origin;
		VectorAdd( boss->r.currentOrigin, offset, origin );
		G_SetOrigin( hero, origin );
		trap_LinkEntity( hero );
	}
	trap_SetConfigstring( CS_LIGHTSTYLES, "m" );
	trap_SetConfigstring( CS_INTERMISSION, WIRED_Q1_EPILOGUE );
	G_FreeEntity( boss );
}

static void wired_oldone_tick( gentity_t *boss ) {
	char value[32];
	boss->nextthink = level.time + 100;
	// s.time is the previous animation tick. Crossing a cue fires it once
	// even when the server frame does not land exactly on its deadline.
	int elapsed = level.time - level.intermissiontime;
	int previous = boss->s.time - level.intermissiontime;
	qboolean dying = level.q1Finale && boss->health <= 0;
	if ( dying && previous < 1000 && elapsed >= 1000 ) {
		vec3_t point;
		VectorCopy( boss->r.currentOrigin, point );
		point[1] -= 100;
		G_TempEntity( point, EV_PLAYER_TELEPORT_IN )->s.generic1 = WIRED_Q1_SHUB;
		wired_oldone_sound( boss, "impact" );
	}
	qboolean shake = dying && elapsed >= 3000;
	if ( shake && previous < 3000 ) {
		boss->count = 0;
		wired_oldone_sound( boss, "death" );
	}
	const char *chain = shake ? "shake" : "idle";
	if ( !trap_GetValue( value, sizeof(value), va("char:oldone:chains.%s.count", chain) ) || atoi(value) <= 0 ) return;
	if ( boss->count >= atoi(value) ) boss->count = 0;
	int step = ++boss->count;
	if ( !trap_GetValue( value, sizeof(value), va("char:oldone:chains.%s.first", chain) ) ) return;
	int frame = atoi(value);
	int pose = trap_GetValue( value, sizeof(value), va("char:oldone:chains.%s.%d.pose", chain, step) ) ? atoi(value) : 0;
	boss->s.time2 = boss->s.frame + 1;
	boss->s.frame = frame + (pose ? pose : step) - 1;
	boss->s.time = level.time;
	boss->s.legsAnim = shake ? MANIM_DEATH : MANIM_STAND;
	if ( shake && trap_GetValue( value, sizeof(value), va("char:oldone:chains.shake.%d.event", step) ) ) {
		if ( !strcmp( value, "burst" ) ) wired_oldone_burst( boss );
		else trap_SetConfigstring( CS_LIGHTSTYLES, value );
	}
}

static void wired_oldone_die( gentity_t *boss, gentity_t *inflictor, gentity_t *attacker, int damage, int mod ) {
	if ( level.q1Finale ) return;
	boss->takedamage = qfalse;
	boss->r.contents = 0;
	trap_LinkEntity( boss );
	level.numMonstersKilled++;
	level.q1Finale = qtrue;
	level.intermissiontime = level.time;
	trap_SetConfigstring( CS_INTERMISSION, WIRED_Q1_FINALE );
	gentity_t *train = G_Find( NULL, FOFS(classname), "q1_misc_teleporttrain" );
	if ( train ) G_FreeEntity( train );
	for ( int i = 0; i < level.maxclients; ++i ) {
		gentity_t *player = &g_entities[i];
		if ( !player->inuse || !player->client ) continue;
		MoveClientToIntermission( player );
		player->takedamage = qfalse;
		player->client->ps.viewheight = 0;
		VectorClear( player->client->ps.velocity );
		VectorCopy( player->client->ps.origin, player->r.currentOrigin );
		trap_LinkEntity( player );
	}
}
