// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// soldier.qc:220-268, dog.qc:228-271. Corpses have no live AI slot on
// restore. Resolve the character from its saved tag and use the entity
// clock, frame and chain index so a restore cannot reroll the death.
static const char *const q1Deaths[] = { "death", "deathb", "deathc" };

static void Q1_DeathStep( gentity_t *ent, const char *name, int index ) {
	const char *chain = q1Deaths[ent->count];
	char field[64], value[32];
	Com_sprintf( field, sizeof(field), "chains.%s.%d.event", chain, index );
	if ( Q1_WalkField( name, field, value ) && !strcmp( value, "nonsolid" ) ) {
		ent->r.contents = 0;
		trap_LinkEntity( ent );
		qboolean rockets = Q1_WalkField( name, "drop_rockets", value );
		qboolean cells = !rockets && Q1_WalkField( name, "drop_cells", value );
		if ( rockets || cells || Q1_WalkField( name, "drop_shells", value ) ) {
			gitem_t *ammo = BG_FindItem( rockets ? "Rockets" : cells ? "Lightning Cells" : "Shells" );
			if ( ammo ) {
				// Use ammo pickups so a backpack never grants a weapon.
				gentity_t *pack = Drop_Item( ent, ammo, 0 );
				pack->s.eFlags |= EF_BACKPACK;
				pack->count = atoi( value );
				pack->nextthink = level.time + 120000;
			}
		}
	}
	Com_sprintf( field, sizeof(field), "chains.%s.%d.ai", chain, index );
	if ( !Q1_WalkField( name, field, value ) ) return;
	qboolean forward = !strcmp( value, "forward" );
	if ( !forward && strcmp( value, "back" ) ) return;
	Com_sprintf( field, sizeof(field), "chains.%s.%d.distance", chain, index );
	if ( !Q1_WalkField( name, field, value ) ) return;
	float distance = atof( value );
	if ( distance <= 0 ) return;
	ent->s.pos.trTime = ent->s.time;
	ent->s.pos.trDuration = Q1_AI_TICK_MS;
	ent->navLegEnd = ent->s.time + Q1_AI_TICK_MS;
	Q1_Recoil( ent, forward ? distance : -distance );
}

void wired_q1_corpse( gentity_t *ent ) {
	char tag[MAX_QPATH], value[32];
	Q1_PlayStep( ent );
	if ( level.time - ent->s.time < Q1_AI_TICK_MS ) {
		ent->nextthink = ent->s.pos.trType == TR_LINEAR_STOP ? level.time + 1 : ent->s.time + Q1_AI_TICK_MS;
		return;
	}
	if ( (unsigned)ent->count >= ARRAY_LEN(q1Deaths) ||
	     ent->s.modelindex2 <= 0 || ent->s.modelindex2 >= MAX_MODELS ) goto reap;
	trap_GetConfigstring( CS_MODELS + ent->s.modelindex2, tag, sizeof(tag) );
	if ( strncmp( tag, "characters/", 11 ) ) goto reap;
	char *name = tag + 11, *end = strchr( name, '/' );
	if ( !end || strcmp( end, "/tag" ) ) goto reap;
	*end = 0;
	const char *chain = q1Deaths[ent->count];
	if ( !Q1_WalkField( name, va("chains.%s.first", chain), value ) ) goto reap;
	int first = atoi( value );
	if ( !Q1_WalkField( name, va("chains.%s.count", chain), value ) ) goto reap;
	int count = atoi( value );
	int index = ent->s.frame - first + 1;
	if ( index < 1 || index > count || count > Q1_CHAIN_MAX ) goto reap;
	// Process each crossed event once even when the server misses a tick.
	while ( index < count && level.time - ent->s.time >= Q1_AI_TICK_MS ) {
		ent->s.time += Q1_AI_TICK_MS;
		ent->s.time2 = ent->s.frame + 1;
		ent->s.frame++;
		Q1_DeathStep( ent, name, ++index );
		if ( level.time - ent->s.time >= Q1_AI_TICK_MS ) Q1_PlayStep( ent );
	}
	if ( index < count || ent->s.pos.trType == TR_LINEAR_STOP ) {
		ent->nextthink = ent->s.pos.trType == TR_LINEAR_STOP ? level.time + 1 : ent->s.time + Q1_AI_TICK_MS;
		return;
	}
reap:
	ent->r.contents = 0;
	trap_LinkEntity( ent );
	ent->think = G_FreeEntity;
	// Long death chains (Rotfish has 21 frames) still need a full last pose.
	ent->nextthink = MAX( level.time + Q1_AI_TICK_MS, ent->timestamp );
}

// spawn.qc delays the blast by one pose. Keep the damage, sound and
// flight on the entity because a saved corpse has no live character slot.
void wired_q1_tar_blast( gentity_t *ent ) {
	vec3_t direction, effect, up = {0, 0, 1};
	BG_EvaluateTrajectoryDelta( &ent->s.pos, level.time, direction );
	VectorNormalize( direction );
	VectorMA( ent->r.currentOrigin, -8, direction, effect );
	G_RadiusDamage( ent->r.currentOrigin, ent, ent->splashDamage, ent->splashRadius,
	                ent, MOD_ROCKET_SPLASH, qfalse );
	if ( ent->noise_index ) G_Sound( ent, CHAN_VOICE, ent->noise_index );
	gentity_t *burst = G_TempEntity( effect, EV_MISSILE_MISS );
	burst->s.eventParm = DirToByte( up );
	burst->s.pType = PROJ_TAR;
	G_FreeEntity( ent );
}

static qboolean Q1_StartDeath( gentity_t *ent, const vec3_t fall ) {
	if ( !(ent->flags & FL_Q1MONSTER) || !ent->behaviorState ) return qfalse;
	const char *name = Q1_Walker( ent )->character;
	char value[32];
	qboolean gibOnly = Behavior_Q1Revives( ent );
	qboolean flying = ent->navMovement == NAVMOVE_FLY && Q1_FliesOrSwims( ent );
	if ( !gibOnly && !Q1_WalkField( name, "chains.death.first", value ) ) return qfalse;
	int first = gibOnly ? 0 : atoi( value );
	if ( !gibOnly && Q1_WalkField( name, "death_damage", value ) ) {
		ent->splashDamage = atoi( value );
		ent->splashRadius = 2 * ent->splashDamage;
		ent->s.pType = PROJ_TAR;
		char sound[MAX_QPATH];
		if ( trap_GetValue( sound, sizeof(sound), va("char:%s:sounds.death", name) ) )
			ent->noise_index = G_SoundIndex( sound );
		ent->s.frame = first;
		ent->s.time2 = ent->s.frame + 1;
		ent->s.time = level.time;
		ent->think = wired_q1_tar_blast;
		ent->nextthink = level.time + Q1_AI_TICK_MS;
		if ( fall ) {
			ent->physicsObject = qtrue;
			ent->physicsBounce = Q1_Combat( ent )->leap.bounce;
			ent->r.ownerNum = ent->s.number;
			ent->clipmask = MASK_PLAYERSOLID;
			ent->s.pos.trType = TR_GRAVITY;
			ent->s.pos.trTime = level.time;
			VectorCopy( fall, ent->s.pos.trDelta );
		}
		return qtrue;
	}
	if ( gibOnly || (ent->navMovement != NAVMOVE_SWIM && ent->health < Q1_Walker( ent )->gibBelow) ) {
		int piece = Q1_WalkField( name, "gib_piece", value ) ? atoi( value ) : 0;
		qboolean fragments = gibOnly || piece || Q1_WalkField( name, "sounds.gib.count", value );
		if ( fragments ) Q1_Voice( ent, gibOnly ? "death" : "gib" );
		GibEntity( ent, ENTITYNUM_WORLD );
		if ( fragments ) {
			ent->s.generic1 = piece == 2 ? WIRED_Q1_GIB2 : piece == 1 ? WIRED_Q1_GIB1 : WIRED_Q1_GIB;
			ent->s.eventParm = MIN(255, MAX(0, -ent->health));
		}
		// ET_INVISIBLE no longer renders the body. Its gib event can carry the head.
		ent->s.modelindex = Q1_Combat( ent )->gibHead;
		trap_LinkEntity( ent );
		return qtrue;
	}
	ent->count = 0;
	float roll = Q1_Roll();
	if ( Q1_Walker( ent )->soldier ? roll >= 0.5f : roll <= 0.5f ) {
		for ( int i = 1; i < ARRAY_LEN(q1Deaths); ++i ) {
			if ( Q1_WalkField( name, va("chains.%s.first", q1Deaths[i]), value ) ) {
				ent->count = i;
				first = atoi( value );
				break;
			}
		}
	}
	Q1_Voice( ent, "death" );
	ent->physicsObject = flying || fall != NULL;
	if ( ent->physicsObject ) {
		// The normal physics runner moves the corpse and invokes its
		// animation callback until the authored nonsolid event.
		ent->r.ownerNum = ent->s.number;
		ent->clipmask = MASK_SOLID;
		ent->physicsBounce = 0;
		ent->s.groundEntityNum = ENTITYNUM_NONE;
		ent->s.pos.trType = TR_GRAVITY;
		ent->s.pos.trTime = level.time;
		if ( fall ) {
			VectorCopy( fall, ent->s.pos.trDelta );
		} else {
			ent->s.pos.trDelta[0] = 400 * Q1_Roll() - 200;
			ent->s.pos.trDelta[1] = 400 * Q1_Roll() - 200;
			ent->s.pos.trDelta[2] = 100 + 100 * Q1_Roll();
		}
	}
	ent->s.time = level.time;
	ent->s.frame = first;
	ent->s.time2 = first + 1;
	ent->timestamp = ent->nextthink;
	ent->think = wired_q1_corpse;
	ent->nextthink = level.time + Q1_AI_TICK_MS;
	Q1_DeathStep( ent, name, 1 );
	return qtrue;
}
