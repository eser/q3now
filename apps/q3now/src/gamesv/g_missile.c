// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//
#include "g_local.h"
LOG_DECLARE_CHANNEL( ch_game, "game" );

#define	MISSILE_PRESTEP_TIME	50
#if FEAT_TELEPORTING_MISSILES
#define MISSILE_MAX_TELEPORTS   3
#endif

#if FEAT_DESTROYABLE_MISSILES
/*
============
G_MakeMissileDestroyable
Mark a missile entity as damageable so it can be shot down. (11B)
============
*/
static void G_MissileExplodeDie( gentity_t *self, gentity_t *inflictor, gentity_t *attacker, int damage, int mod ) {
	(void)inflictor; (void)attacker; (void)damage; (void)mod;
	G_ExplodeMissile( self );
}

static void G_MakeMissileDestroyable( gentity_t *bolt ) {
	bolt->takedamage = qtrue;
	bolt->health = 100;  // cvar value = missile HP
	bolt->die = G_MissileExplodeDie;
	bolt->r.contents = CONTENTS_BODY;               // hitscan can hit it
	VectorSet( bolt->r.mins, -4, -4, -4 );
	VectorSet( bolt->r.maxs,  4,  4,  4 );
}
#endif

/*
================
G_BounceMissile

================
*/
void G_BounceMissile( gentity_t *ent, trace_t *trace ) {
	vec3_t	velocity;
	float	dot;
	int		hitTime;

	// reflect the velocity on the trace plane
	hitTime = level.previousTime + ( level.time - level.previousTime ) * trace->fraction;
	BG_EvaluateTrajectoryDelta( &ent->s.pos, hitTime, velocity );
	dot = DotProduct( velocity, trace->plane.normal );

	if ( ent->s.eFlags & EF_GRENADE_BOUNCE ) {
		// Q1/Q2-style: overbounce 1.5 (halve normal component, preserve tangential)
		VectorMA( velocity, -1.5f * dot, trace->plane.normal, ent->s.pos.trDelta );
		// Q1/Q2 stop: freeze on near-flat floors when vertical velocity decays
		if ( trace->plane.normal[2] > 0.7f &&
			 ent->s.pos.trDelta[2] > -60 && ent->s.pos.trDelta[2] < 60 ) {
			// CG_Missile builds render axis[0] from pos.trDelta via VectorNormalize2.
			// G_SetOrigin will zero trDelta making axis[0] default to (0,0,1) — upright.
			// Capture the horizontal travel direction first so the grenade lies on its side.
			vec3_t hDir;
			hDir[0] = ent->s.pos.trDelta[0];
			hDir[1] = ent->s.pos.trDelta[1];
			hDir[2] = 0.0f;
			if ( VectorNormalize( hDir ) < 0.1f ) { hDir[0] = 1.0f; }

			G_SetOrigin( ent, trace->endpos );
			// restore non-zero horizontal trDelta so CG_Missile's VectorNormalize2 picks
			// a horizontal axis[0]; TR_STATIONARY means this has no effect on physics
			VectorScale( hDir, 64.0f, ent->s.pos.trDelta );

			BG_EvaluateTrajectory( &ent->s.apos, level.time, ent->s.angles );
			ent->s.angles[PITCH] = 0.0f;
			ent->s.angles[ROLL]  = 0.0f;
			VectorCopy( ent->s.angles, ent->s.apos.trBase );
			VectorClear( ent->s.apos.trDelta );
			ent->s.apos.trType = TR_STATIONARY;

			ent->s.time = level.time / 4;
			return;
		}
	} else {
		VectorMA( velocity, -2*dot, trace->plane.normal, ent->s.pos.trDelta );

		if ( ent->s.eFlags & EF_BOUNCE_HALF ) {
			VectorScale( ent->s.pos.trDelta, 0.65, ent->s.pos.trDelta );
			// check for stop
			if ( trace->plane.normal[2] > 0.2 && VectorLength( ent->s.pos.trDelta ) < 40 ) {
				G_SetOrigin( ent, trace->endpos );

				// freeze at current visual angle instead of snapping to axis
				BG_EvaluateTrajectory( &ent->s.apos, level.time, ent->s.angles );
				VectorCopy( ent->s.angles, ent->s.apos.trBase );
				VectorClear( ent->s.apos.trDelta );
				ent->s.apos.trType = TR_STATIONARY;

				ent->s.time = level.time / 4;
				return;
			}
		}
	}

	VectorAdd( ent->r.currentOrigin, trace->plane.normal, ent->r.currentOrigin);
	VectorCopy( ent->r.currentOrigin, ent->s.pos.trBase );
	ent->s.pos.trTime = level.time;
}


/*
================
G_ExplodeMissile

Explode a missile without an impact
================
*/
void G_ExplodeMissile( gentity_t *ent ) {
	vec3_t		dir;
	vec3_t		origin;

	BG_EvaluateTrajectory( &ent->s.pos, level.time, origin );
	SnapVector( origin );
	G_SetOrigin( ent, origin );

	// we don't have a valid direction, so just point straight up
	dir[0] = dir[1] = 0;
	dir[2] = 1;

	ent->s.eType = ET_GENERAL;
	ent->s.generic1 |= WIRED_MISSILE_EVENT_FREE_AIR;
	G_AddEvent( ent, EV_MISSILE_MISS, DirToByte( dir ) );
	trap_WCE_EmitEvent( WCE_PROJECTILE_IMPACT,
	                    g_entities[ent->r.ownerNum].s.number,
	                    ent->s.number,
	                    ent->r.currentOrigin,
	                    ent->s.pType,
	                    -1,
	                    0.0f, NULL );

	ent->freeAfterEvent = qtrue;

	// splash damage
	if ( ent->splashDamage &&
		G_RadiusDamage( ent->r.currentOrigin, ent->parent, ent->splashDamage, ent->splashRadius, ent, ent->splashMethodOfDeath, qfalse ) ) {
		int att = G_AttackFromMOD(ent->splashMethodOfDeath);

		if (g_entities[ent->r.ownerNum].client) {
			g_entities[ent->r.ownerNum].client->accuracy_hits++;

			if ( att > ATT_NONE && att < ATT_NUM_ATTACKS ) {
				g_entities[ent->r.ownerNum].client->attackStats[att].hits++;
			}
		}
	}

	trap_LinkEntity( ent );
}


#if FEAT_PROJECTILE_BOUNCE
/*
================
G_ReflectProjectile

Reflects a projectile's velocity off a surface normal.
Used when a missile hits an deflector shield (10H).
================
*/
static void G_ReflectProjectile( gentity_t *ent, trace_t *trace ) {
	vec3_t	velocity;
	float	dot;
	int		hitTime;

	// evaluate velocity at impact time
	hitTime = level.previousTime + ( level.time - level.previousTime ) * trace->fraction;
	BG_EvaluateTrajectoryDelta( &ent->s.pos, hitTime, velocity );

	// reflect velocity across surface normal: v' = v - 2(v . n)n
	dot = DotProduct( velocity, trace->plane.normal );
	VectorMA( velocity, -2 * dot, trace->plane.normal, ent->s.pos.trDelta );

	// nudge origin off the surface and reset trajectory
	VectorAdd( ent->r.currentOrigin, trace->plane.normal, ent->r.currentOrigin );
	VectorCopy( ent->r.currentOrigin, ent->s.pos.trBase );
	ent->s.pos.trTime = level.time;

	// snap for network bandwidth
	SnapVector( ent->s.pos.trDelta );
}
#endif

/*
================
G_MissileImpact
================
*/
void G_MissileImpact( gentity_t *ent, trace_t *trace, vec3_t impactDir ) {
	gentity_t		*other;
	qboolean		hitClient = qfalse;
	vec3_t			forward, impactpoint, bouncedir;
	int				eFlags;
    vec3_t	vec2; // CPM

	other = &g_entities[trace->entityNum];

	// skip collision between helix pair rockets
	if ( ent->helixPairEntity && other == ent->helixPairEntity ) {
		return;
	}

    // PM: copy velocity for special radius damage
    BG_EvaluateTrajectoryDelta(&ent->s.pos, level.time, vec2);

	// ZombieGrenadeTouch spends its damage on first contact. A missed
	// chunk drops straight down and disappears on the next touch.
	if ( ent->s.pType == PROJ_NONE && G_ClassnameIs( ent, "zombie_grenade" ) ) {
		if ( !ent->damage ) {
			G_FreeEntity( ent );
		} else if ( other->takedamage ) {
			if ( ent->noise_index ) G_Sound( ent, CHAN_WEAPON, ent->noise_index );
			G_Damage( other, ent, ent->parent, NULL, trace->endpos, ent->damage, 0, ent->methodOfDeath );
			G_FreeEntity( ent );
		} else {
			if ( ent->soundPos1 ) G_Sound( ent, CHAN_WEAPON, ent->soundPos1 );
			ent->damage = 0;
			VectorCopy( trace->endpos, ent->s.pos.trBase );
			VectorClear( ent->s.pos.trDelta );
			ent->s.pos.trTime = level.time;
			ent->s.apos.trType = TR_STATIONARY;
			VectorClear( ent->s.apos.trDelta );
		}
		return;
	}

	if ( ent->s.pType == PROJ_CHTHON ) {
		wired_q1_rocket_touch( ent, other, trace->endpos );
		if ( ent->noise_index ) G_Sound( ent, CHAN_WEAPON, ent->noise_index );
		vec3_t effect;
		VectorMA( trace->endpos, -8, impactDir, effect );
		G_SetOrigin( ent, effect );
		ent->s.eType = ET_GENERAL;
		ent->s.modelindex = 0;
		ent->s.generic1 |= WIRED_MISSILE_EVENT_FREE_AIR;
		G_AddEvent( ent, EV_MISSILE_MISS, DirToByte( trace->plane.normal ) );
		ent->freeAfterEvent = qtrue;
		trap_LinkEntity( ent );
		return;
	}
	if ( ent->s.pType == PROJ_VORE ) {
		// ShalMissileTouch has no direct hit except against a Zombie.
		if ( Behavior_Q1Revives( other ) )
			G_Damage( other, ent, ent, NULL, trace->endpos, ent->damage, 0, MOD_ROCKET );
		G_SetOrigin( ent, trace->endpos );
		if ( ent->noise_index ) G_Sound( ent, CHAN_WEAPON, ent->noise_index );
		ent->s.modelindex = 0;
		ent->think = NULL;
		ent->nextthink = 0;
		G_ExplodeMissile( ent );
		return;
	}

	// Quake GrenadeTouch detonates on actors and bounces off brushwork.
	// Use the fuse path for contact too, including the actor in the blast.
	qboolean ogreGrenade = ent->s.pType == PROJ_GRENADE && G_ClassnameIs( ent, "ogre_grenade" );
	if ( ogreGrenade && other->takedamage && (other->client || other->aiThink) ) {
		G_SetOrigin( ent, trace->endpos );
		G_ExplodeMissile( ent );
		return;
	}

	// check for bounce
	if ( (!other->takedamage || ogreGrenade) &&
		( ent->s.eFlags & ( EF_BOUNCE | EF_BOUNCE_HALF | EF_GRENADE_BOUNCE ) ) ) {
		G_BounceMissile( ent, trace );

		if ( level.time - ent->pain_debounce_time > 100 ) {  // max 10 bounces/sec
			if ( ogreGrenade && ent->noise_index ) G_Sound( ent, CHAN_WEAPON, ent->noise_index );
			else G_AddEvent( ent, EV_GRENADE_BOUNCE, 0 );
			ent->pain_debounce_time = level.time;
		}

		return;
	}

#if FEAT_PROJECTILE_BOUNCE
	// projectile bounce (10H): reflect missile off deflector shield
	if ( g_projectileBounce.integer && other->takedamage &&
		 other->client && other->client->ps.powerups[PW_BATTLESUIT] &&
		 other->client->ps.powerups[PW_BATTLESUIT] > level.time ) {
		G_ReflectProjectile( ent, trace );
		ent->target_ent = other;
		return;
	}
#endif

	if ( other->takedamage ) {
		if ( other->client && other->client->deflectorTime > level.time ) {
			//
			VectorCopy( ent->s.pos.trDelta, forward );
			VectorNormalize( forward );
			if (G_DeflectorEffect( other, forward, trace->endpos, impactpoint, bouncedir )) {
				VectorCopy( bouncedir, trace->plane.normal );
				eFlags = ent->s.eFlags & EF_BOUNCE_HALF;
				ent->s.eFlags &= ~EF_BOUNCE_HALF;
				G_BounceMissile( ent, trace );
				ent->s.eFlags |= eFlags;
			}
			ent->target_ent = other;
			return;
		}
	}

	// impact damage
	if (other->takedamage) {
		// FIXME: wrong damage direction?
		if ( ent->damage ) {
			vec3_t	velocity;

			if( LogAccuracyHit( other, &g_entities[ent->r.ownerNum] ) ) {
				int att;

				att = G_AttackFromMOD( ent->methodOfDeath );

				if (g_entities[ent->r.ownerNum].client) {
					g_entities[ent->r.ownerNum].client->accuracy_hits++;
					g_entities[ent->r.ownerNum].client->attackStats[att].hits++;
				}

				hitClient = qtrue;
			}

			BG_EvaluateTrajectoryDelta( &ent->s.pos, level.time, velocity );

			if ( VectorLength( velocity ) == 0 ) {
				velocity[2] = 1;	// stepped on a grenade
			}

			G_Damage (other, ent, &g_entities[ent->r.ownerNum], velocity,
				ent->s.origin, ent->damage,
				0, ent->methodOfDeath);
		}
	}

	if (!strcmp(ent->classname, "hook")) {
		gentity_t *nent;
		vec3_t v;

		nent = G_Spawn();
		if ( other->takedamage && other->client ) {

			G_AddEvent( nent, EV_MISSILE_HIT, DirToByte( trace->plane.normal ) );
			nent->s.otherEntityNum = other->s.number;

			ent->enemy = other;

			v[0] = other->r.currentOrigin[0] + (other->r.mins[0] + other->r.maxs[0]) * 0.5;
			v[1] = other->r.currentOrigin[1] + (other->r.mins[1] + other->r.maxs[1]) * 0.5;
			v[2] = other->r.currentOrigin[2] + (other->r.mins[2] + other->r.maxs[2]) * 0.5;

			SnapVectorTowards( v, ent->s.pos.trBase );	// save net bandwidth
		} else {
			VectorCopy(trace->endpos, v);
			G_AddEvent( nent, EV_MISSILE_MISS, DirToByte( trace->plane.normal ) );
			ent->enemy = NULL;
		}

		SnapVectorTowards( v, ent->s.pos.trBase );	// save net bandwidth

		nent->freeAfterEvent = qtrue;
		// change over to a normal entity right at the point of impact
		nent->s.eType = ET_GENERAL;
		ent->s.eType = ET_GRAPPLE;

		G_SetOrigin( ent, v );
		G_SetOrigin( nent, v );

		ent->think = Offhand_Grapple_Hook_Think;
		ent->nextthink = level.time + FRAMETIME;

		// use this to track when to damage the enemy
		ent->last_move_time = level.time - 10000;

		// The hook's parent is structurally always a client (fire_grapple's sole
		// caller, Offhand_Grapple_Fire, derefs ent->client before firing). Guard
		// the deref anyway for consistency with the grapple-cleanup path below
		// (which already checks ent->parent && ent->parent->client) and to stay
		// safe if a non-client ever spawns a "hook" entity.
		if ( ent->parent && ent->parent->client ) {
			ent->parent->client->ps.pm_flags |= PMF_GRAPPLE_PULL;
			VectorCopy( ent->r.currentOrigin, ent->parent->client->ps.grapplePoint);
		}

		trap_LinkEntity( ent );
		trap_LinkEntity( nent );

		return;
	}

	// is it cheaper in bandwidth to just remove this ent and create a new
	// one, rather than changing the missile into the explosion?

	if ( other->takedamage && other->client ) {
		G_AddEvent( ent, EV_MISSILE_HIT, DirToByte( trace->plane.normal ) );
		ent->s.otherEntityNum = other->s.number;
	} else if( trace->surfaceFlags & SURF_METALSTEPS ) {
		G_AddEvent( ent, EV_MISSILE_MISS_METAL, DirToByte( trace->plane.normal ) );
	} else {
		G_AddEvent( ent, EV_MISSILE_MISS, DirToByte( trace->plane.normal ) );
	}
	trap_WCE_EmitEvent( WCE_PROJECTILE_IMPACT,
	                    g_entities[ent->r.ownerNum].s.number,
	                    ent->s.number,
	                    trace->endpos,
	                    ent->s.pType,
	                    ( other->takedamage && other->client ) ? other->s.number : -1,
	                    0.0f, NULL );

	ent->freeAfterEvent = qtrue;

	// change over to a normal entity right at the point of impact
	ent->s.eType = ET_GENERAL;

	SnapVectorTowards( trace->endpos, ent->s.pos.trBase );	// save net bandwidth

	G_SetOrigin( ent, trace->endpos );
	if ( ent->s.pType == PROJ_LASER && ent->noise_index ) {
		G_Sound( ent, CHAN_WEAPON, ent->noise_index );
		// Laser_Touch places the impact effect eight units before contact.
		vec3_t effect;
		VectorMA( trace->endpos, -8, impactDir, effect );
		G_SetOrigin( ent, effect );
		ent->s.generic1 |= WIRED_MISSILE_EVENT_IMPACT_SOUND;
		ent->s.modelindex = ent->s.constantLight = 0;
	}
	if ( ent->s.pType == PROJ_SPIKE && (ent->s.modelindex || ent->noise_index) ) {
		if ( !other->takedamage && ent->noise_index ) G_Sound( ent, CHAN_AUTO, ent->noise_index );
		ent->s.modelindex = ent->s.constantLight = 0;
	}

	// splash damage (doesn't apply to person directly hit)
	if ( ent->splashDamage ) {
		// if( G_RadiusDamage( trace->endpos, ent->parent, ent->splashDamage, ent->splashRadius,
		//	other, ent->splashMethodOfDeath, qfalse ) ) {
		//	if( !hitClient ) {
		//		g_entities[ent->r.ownerNum].client->accuracy_hits++;
		//	}
		// }

        // PM: check new radius damage rules
        if (pm_radiusdamagefix)
        {
            // find "viewpoint" for explosion
            // backtrace 10 units
            VectorNormalize(vec2);
            VectorScale(vec2, 10, vec2);
            VectorSubtract(trace->endpos, vec2, vec2);
            // use new radius damage
            if (PM_RadiusDamage(trace->endpos, ent->parent, ent->splashDamage, ent->splashRadius, other, ent->splashMethodOfDeath, vec2)) {
				int att;

				att = G_AttackFromMOD( ent->splashMethodOfDeath );

                if (!hitClient && g_entities[ent->r.ownerNum].client) {
                    // owner may be a non-client (world/obelisk/turret projectile)
                    // → client is NULL; guard the accuracy_hits++ deref too, not
                    // just the attackStats line.
                    g_entities[ent->r.ownerNum].client->accuracy_hits++;
                    g_entities[ent->r.ownerNum].client->attackStats[att].hits++;
                }
            }
        }
        else if (G_RadiusDamage(trace->endpos, ent->parent, ent->splashDamage, ent->splashRadius, other, ent->splashMethodOfDeath, qfalse)) {
            if (!hitClient && g_entities[ent->r.ownerNum].client) {
				int att;

				att = G_AttackFromMOD( ent->splashMethodOfDeath );

				// guard the accuracy_hits++ deref — owner may be a non-client.
				g_entities[ent->r.ownerNum].client->accuracy_hits++;
				g_entities[ent->r.ownerNum].client->attackStats[att].hits++;
            }
        }
	}

	trap_LinkEntity( ent );
}

#if FEAT_TELEPORTING_MISSILES
/*
================
G_TeleportMissile
Teleports a missile through a teleporter trigger to its destination.
Rotates velocity to match the destination portal's orientation.
================
*/
void G_TeleportMissile( gentity_t *ent, trace_t *trace, gentity_t *portal ) {
	gentity_t *dest;
	vec3_t    velocity;
	vec3_t    portalInVec, portalInAngles, rotationAngles;
	vec3_t    rotationMatrix[3];
	vec3_t    tmp;
	vec_t     len_norm, len_neg_norm;
	int       hitTime;

	dest = G_PickTarget( portal->target );
	if ( !dest ) {
		Com_Log( SEV_INFO, LOG_CH(ch_game), "G_TeleportMissile: couldn't find destination\n" );
		return;
	}

	// evaluate velocity at impact time
	hitTime = level.previousTime + (int)( ( level.time - level.previousTime ) * trace->fraction );
	BG_EvaluateTrajectoryDelta( &ent->s.pos, hitTime, velocity );

	// pick the portal normal direction that opposes velocity
	VectorAdd( trace->plane.normal, velocity, tmp );
	len_norm = VectorLengthSquared( tmp );
	VectorNegate( trace->plane.normal, portalInVec );
	VectorAdd( portalInVec, velocity, tmp );
	len_neg_norm = VectorLengthSquared( tmp );

	vectoangles( portalInVec, portalInAngles );
	if ( len_norm > len_neg_norm ) {
		VectorSubtract( dest->s.angles, portalInAngles, rotationAngles );
	} else {
		VectorSubtract( portalInAngles, dest->s.angles, rotationAngles );
	}

	// rotate velocity to destination orientation
	AngleVectors( rotationAngles, rotationMatrix[0], rotationMatrix[1], rotationMatrix[2] );
	VectorInverse( rotationMatrix[1] );
	VectorRotate( velocity, (const vec3_t *)rotationMatrix, ent->s.pos.trDelta );
	SnapVector( ent->s.pos.trDelta );

	// flip teleport bit so clients play teleport effect
	ent->s.eFlags ^= EF_TELEPORT_BIT;

	// move to destination
	VectorCopy( dest->s.origin, ent->r.currentOrigin );
	VectorCopy( ent->r.currentOrigin, ent->s.pos.trBase );
	ent->s.pos.trTime = level.time;
}
#endif

/*
================
G_RunMissile
================
*/
void G_RunMissile( gentity_t *ent ) {
	vec3_t		origin;
	trace_t		tr;
	int			passent;
	vec3_t dir;

	// get current position
	BG_EvaluateTrajectory( &ent->s.pos, level.time, origin );

	// if this missile bounced off an deflector sphere
	if ( ent->target_ent ) {
		passent = ent->target_ent->s.number;
	}
	else {
		// ignore interactions with the missile owner
		passent = ent->r.ownerNum;
	}
	// trace a line from the previous position to the current position
	trap_Trace( &tr, ent->r.currentOrigin, ent->r.mins, ent->r.maxs, origin, passent, ent->clipmask );

#if FEAT_TELEPORTING_MISSILES
	// missile teleportation (2F): check for teleporter triggers along path
	if ( MISSILE_MAX_TELEPORTS > 0 && ent->classname && ( !strcmp( ent->classname, "rocket" ) || !strcmp( ent->classname, "plasma" ) ) ) {
		trace_t trTrig;
		trap_Trace( &trTrig, ent->r.currentOrigin, ent->r.mins, ent->r.maxs, origin, passent, ent->clipmask | CONTENTS_TRIGGER );
		if ( trTrig.fraction < tr.fraction && trTrig.entityNum != ENTITYNUM_NONE ) {
			gentity_t *trigEnt = &g_entities[trTrig.entityNum];
			if ( trigEnt->s.eType == ET_TELEPORT_TRIGGER && trigEnt->target ) {
				if ( ent->missileTeleportCount < MISSILE_MAX_TELEPORTS ) {
					G_TeleportMissile( ent, &trTrig, trigEnt );
					ent->missileTeleportCount++;
					// update origin after teleport
					BG_EvaluateTrajectory( &ent->s.pos, level.time, origin );
					trap_Trace( &tr, ent->r.currentOrigin, ent->r.mins, ent->r.maxs, origin, passent, ent->clipmask );
				}
			}
		}
	}
#endif

	// get the direction
	VectorSubtract(origin, ent->r.currentOrigin, dir);
	VectorNormalize(dir);

	if ( tr.startsolid || tr.allsolid ) {
		// make sure the tr.entityNum is set to the entity we're stuck in
		trap_Trace( &tr, ent->r.currentOrigin, ent->r.mins, ent->r.maxs, ent->r.currentOrigin, passent, ent->clipmask );
		tr.fraction = 0;
	}
	else {
		VectorCopy( tr.endpos, ent->r.currentOrigin );
	}

	trap_LinkEntity( ent );

	if ( tr.fraction != 1 ) {
		// ShalMissileTouch explodes on every surface, including sky.
		if ( (tr.surfaceFlags & SURF_NOIMPACT) && ent->s.pType != PROJ_VORE ) {
			// If grapple, reset owner
            if (ent->parent && ent->parent->client && ent->parent->client->hook == ent)
            {
                ent->parent->client->hook = NULL;
                if (g_grapple.integer) {
                    ent->parent->client->hookhasbeenfired = qfalse;
                    ent->parent->client->fireHeld = qfalse;
                }
            }

			G_FreeEntity( ent );
			return;
		}
		G_MissileImpact( ent, &tr, dir );
		if ( ent->s.eType != ET_MISSILE ) {
			return;		// exploded
		}
	}
	// check think function after bouncing
	G_RunThink( ent );
}


#if FEAT_UNLAGGED
/*
=================
G_SetMissileLaunchTime

Anchor a freshly-spawned missile's trajectory time to the instant the shooter
actually fired, not the (possibly much later) frame the server processed the
shot on. For a high-ping shooter the command arrives late, so its missile would
otherwise begin its flight from "now" and trace against client positions that
are already too recent — the shooter misses targets they saw dead-center.

Backdating s.pos.trTime to the shooter's attackTime puts the missile where it
would be had it launched on time (the trajectory math reads trTime directly, and
trTime is networked so every client renders the same advanced position). The
per-frame replay (G_MissileRunDelag) then re-traces the missed flight against the
matching client history. launchTime is a private copy of the backdated trTime so
a later bounce/teleport that resets s.pos.trTime doesn't lose the replay anchor.

Callers keep their own default trTime assignment; this only OVERRIDES it when the
missile is delag-eligible (client-owned + g_unlagged + g_unlaggedMissiles), so a
non-client / disabled missile keeps its vanilla spawn-frame trTime untouched.
=================
*/
void G_SetMissileLaunchTime( gentity_t *self, gentity_t *bolt ) {
	int launchTime;
	int maxLatency;

	bolt->needsDelag = qfalse;

	// Non-client owners (world, disconnected shooter) and the disabled paths keep
	// whatever trTime the spawn site already set — no backdate, no replay.
	if ( !self->client || !g_unlagged.integer || !g_unlaggedMissiles.integer ) {
		return;
	}

	// Honor the shooter's delag preference, like the hitscan path. The hitscan
	// per-weapon bitmask (G_DoTimeShiftFor's wpflags) only carries bits for the
	// four HITSCAN weapons — every projectile weapon maps to 0 there — so the
	// only meaningful gate for a missile is the player's global delag bit
	// (cg_delag userinfo -> pers.delag bit 1). A shooter who opted out of delag
	// gets the vanilla spawn-frame trTime (the U1 batch still rewinds their
	// missile this frame, but no missed-flight replay).
	if ( !( self->client->pers.delag & 1 ) ) {
		return;
	}

	launchTime = self->client->attackTime - g_unlaggedMissileNudge.integer;

	// Clamp into [now - maxLatency, now]: never reach further back than the
	// history ring can serve, and never anchor a missile in the future (which
	// would make it move backwards relative to its launch on the first step).
	maxLatency = g_unlaggedMissileMaxLatency.integer;
	if ( launchTime < level.time - maxLatency ) {
		launchTime = level.time - maxLatency;
	} else if ( launchTime > level.time ) {
		launchTime = level.time;
	}

	bolt->s.pos.trTime = launchTime;
	bolt->launchTime   = launchTime;
	bolt->needsDelag   = qtrue;
}

/*
=================
G_MissileRunDelag

Replay a late missile's missed flight. Stepping a local clock from the start of
the back-track window up to (but not into) the present frame, each step rewinds
all clients except the owner to that historical instant, evaluates the missile's
trajectory there, and traces it — so its early-flight impacts reconcile to where
the targets actually were. The present step (previousTime -> level.time) is NOT
run here; it is the job of the single G_RunFrame batch that follows, so each
missile advances exactly one present frame per real frame (no double-run).

stepmsec is the real server frame delta (level.time - level.previousTime), which
is also the granularity the client history ring is stored at. The window is
sv_fps-scaled off that same delta: maxLatency plus two frame periods of slack.
=================
*/
void G_MissileRunDelag( gentity_t *ent, int stepmsec ) {
	int maxBacktrack;
	int savedTime;
	int savedPrevTime;
	int replayTime;

	if ( !g_unlagged.integer || !g_unlaggedMissiles.integer || stepmsec <= 0 ) {
		return;
	}
	if ( !ent->inuse || ent->freeAfterEvent ||
	     ent->s.eType != ET_MISSILE || !ent->needsDelag ) {
		return;
	}

	// Back-track window, scaled to the actual frame step (no hardcoded sv_fps):
	// the latency cap plus two frame periods of slack.
	maxBacktrack = g_unlaggedMissileMaxLatency.integer + stepmsec * 2;
	if ( level.previousTime <= maxBacktrack ) {
		ent->needsDelag = qfalse;
		return;
	}

	savedTime     = level.time;
	savedPrevTime = level.previousTime;

	// Quantize the window start to a step boundary so each replay instant lines
	// up with a stored history frame.
	replayTime = level.previousTime - ( maxBacktrack / stepmsec ) * stepmsec;

	while ( replayTime < savedPrevTime ) {
		// Stop if a prior step already detonated / freed the missile.
		if ( !ent->inuse || ent->freeAfterEvent ) {
			break;
		}
		// Only replay instants at or after the true launch — earlier steps are
		// before the missile existed.
		if ( replayTime >= ent->launchTime ) {
			// Present this step AS its own frame to the whole shift machinery:
			// set level.time/previousTime to the historical step FIRST, so the
			// shift's save-once-per-frame bookkeeping (G_TimeShiftClient keys the
			// saved real position on level.time) and the matching unshift both key
			// on this same step value — a self-contained shift/unshift pair that
			// leaves savedHistory.time back at 0, never a stale value bleeding into
			// the next step, the following U1 batch, or a later hitscan bracket.
			level.time         = replayTime + stepmsec;
			level.previousTime = replayTime;

			// Rewind everyone but the owner (G_RunMissile already ignores the
			// owner via passent=ownerNum; skipping it here keeps the shooter from
			// being shifted into a self-collision).
			G_TimeShiftAllClients( replayTime, ent->parent );
			G_RunMissile( ent );
			G_UnTimeShiftAllClients( ent->parent );

			level.time         = savedTime;
			level.previousTime = savedPrevTime;
		}
		replayTime += stepmsec;
	}

	// Caught up to the present; the following G_RunFrame batch runs the present
	// step. Don't replay this missile again.
	ent->needsDelag = qfalse;
}
#endif


//=============================================================================

/*
=================
fire_plasma

=================
*/
#define PLASMA_SPREAD 500

gentity_t *fire_plasma(gentity_t *self, vec3_t start, vec3_t forward, vec3_t right, vec3_t up) {
	gentity_t	*bolt;
    vec3_t		dir;
    vec3_t		end;
    float		r, u, scale;
	float       baseSpeed, additionalSpeed;

	if (g_excessive.integer) {
		baseSpeed = 1000;
		additionalSpeed = 2200;
	}
	else {
		baseSpeed = 555;
		additionalSpeed = 1800;
	}

	bolt = G_Spawn();
	bolt->classname = "plasma";
	bolt->nextthink = level.time + 10000;
	bolt->think = G_ExplodeMissile;
	bolt->s.eType = ET_MISSILE;
	bolt->r.svFlags = SVF_USE_CURRENT_ORIGIN;
	bolt->s.weapon = WP_PLASMA_RIFLE;
	bolt->s.pType  = PROJ_PLASMA;
	bolt->r.ownerNum = self->s.number;
	bolt->parent = self;
#if FEAT_UNLAGGED
	bolt->s.otherEntityNum = self->s.number;
#endif
    bolt->damage = 20;
	bolt->methodOfDeath = MOD_PLASMA;
	bolt->clipmask = MASK_SHOT;
	bolt->target_ent = NULL;

    bolt->s.pos.trType = TR_ACCELERATE;
    bolt->s.pos.trDuration = 500;

	bolt->s.pos.trType = TR_LINEAR;
	// bolt->s.pos.trTime = level.time - MISSILE_PRESTEP_TIME;		// move a bit on the very first frame
    bolt->s.pos.trTime = level.time;
	VectorCopy( start, bolt->s.pos.trBase );

    r = wired_rng_float01( G_RNG_WORLD ) * M_PI * 2.0f;
    u = sin(r) * wired_rng_crandom( G_RNG_WORLD ) * PLASMA_SPREAD * 16;
    r = cos(r) * wired_rng_crandom( G_RNG_WORLD ) * PLASMA_SPREAD * 16;
    VectorMA(start, 8192 * 16, forward, end);
    VectorMA(end, r, right, end);
    VectorMA(end, u, up, end);
    VectorSubtract(end, start, dir);
    VectorNormalize(dir);

    scale = baseSpeed + (wired_rng_float01( G_RNG_WORLD ) * additionalSpeed);
    VectorScale(dir, scale, bolt->s.pos.trDelta);
	SnapVector( bolt->s.pos.trDelta );			// save net bandwidth

	VectorCopy (start, bolt->r.currentOrigin);

#if FEAT_UNLAGGED
	G_SetMissileLaunchTime( self, bolt );		// backdate trTime to the shooter's fire instant (delag)
#endif

#if FEAT_DESTROYABLE_MISSILES
	G_MakeMissileDestroyable( bolt );  // 11B
#endif

	return bolt;
}

//=============================================================================


/*
=================
fire_grenade
=================
*/
gentity_t *fire_grenade (gentity_t *self, vec3_t start, vec3_t dir, int time, qboolean bounce) {
	gentity_t	*bolt;
	float       speed;
	int         splashRadius;

	if (g_excessive.integer) {
		speed = 1200;
		splashRadius = 300;
	}
	else {
		speed = 600;
		splashRadius = 160;
	}

	VectorNormalize (dir);

	bolt = G_Spawn();
	bolt->classname = "grenade";
	bolt->nextthink = level.time + time;
	bolt->think = G_ExplodeMissile;
	bolt->s.eType = ET_MISSILE;
	bolt->r.svFlags = SVF_USE_CURRENT_ORIGIN;
	bolt->s.weapon = WP_GRENADE_LAUNCHER;
	bolt->s.pType  = PROJ_GRENADE;

	// give grenades angular velocity so they tumble and rest at natural angles
	bolt->s.apos.trType = TR_LINEAR;
	bolt->s.apos.trTime = level.time;
	bolt->s.angles[0] = wired_rng_int( G_RNG_WORLD ) % 360;
	bolt->s.angles[1] = wired_rng_int( G_RNG_WORLD ) % 360;
	VectorCopy( bolt->s.angles, bolt->s.apos.trBase );
	bolt->s.apos.trDelta[0] = 300 + (wired_rng_int( G_RNG_WORLD ) % 300);
	bolt->s.apos.trDelta[1] = 300 + (wired_rng_int( G_RNG_WORLD ) % 300);

	bolt->s.eFlags = (bounce) ? EF_GRENADE_BOUNCE : 0;
	bolt->r.ownerNum = self->s.number;
	bolt->parent = self;
#if FEAT_UNLAGGED
	bolt->s.otherEntityNum = self->s.number;
#endif
	bolt->damage = 120;
	bolt->splashDamage = 120;
	bolt->splashRadius = splashRadius;
	bolt->methodOfDeath = MOD_GRENADE;
	bolt->splashMethodOfDeath = MOD_GRENADE_SPLASH;
	bolt->clipmask = MASK_SHOT;
	bolt->target_ent = NULL;

	bolt->s.pos.trType = TR_GRAVITY;
	bolt->s.pos.trTime = level.time - MISSILE_PRESTEP_TIME;		// move a bit on the very first frame
	VectorCopy( start, bolt->s.pos.trBase );
	VectorScale( dir, speed, bolt->s.pos.trDelta );
	SnapVector( bolt->s.pos.trDelta );			// save net bandwidth

	VectorCopy (start, bolt->r.currentOrigin);

#if FEAT_UNLAGGED
	G_SetMissileLaunchTime( self, bolt );		// backdate trTime to the shooter's fire instant (delag)
#endif

#if FEAT_DESTROYABLE_MISSILES
	G_MakeMissileDestroyable( bolt );  // 11B
#endif

	return bolt;
}

//=============================================================================


/*
=================
fire_rocket
=================
*/
gentity_t *fire_rocket (gentity_t *self, vec3_t start, vec3_t dir) {
	gentity_t	*bolt;
	float       speed;
	int         splashRadius;

	if (g_excessive.integer) {
		speed = 2000;
		splashRadius = 240;
	}
	else {
		speed = 1000;
		splashRadius = 120;
	}

	VectorNormalize (dir);

	bolt = G_Spawn();
	bolt->classname = "rocket";
	bolt->nextthink = level.time + 15000;
	bolt->think = G_ExplodeMissile;
	bolt->s.eType = ET_MISSILE;
	bolt->r.svFlags = SVF_USE_CURRENT_ORIGIN;
	bolt->s.weapon = WP_ROCKET_LAUNCHER;
	bolt->s.pType  = PROJ_ROCKET;
	bolt->r.ownerNum = self->s.number;
	bolt->parent = self;
#if FEAT_UNLAGGED
	bolt->s.otherEntityNum = self->s.number;
#endif
	bolt->damage = 120;
	bolt->splashDamage = 120;
	bolt->splashRadius = splashRadius;
	bolt->methodOfDeath = MOD_ROCKET;
	bolt->splashMethodOfDeath = MOD_ROCKET_SPLASH;
	bolt->clipmask = MASK_SHOT;
	bolt->target_ent = NULL;

	bolt->s.pos.trType = TR_LINEAR;
	bolt->s.pos.trTime = level.time - MISSILE_PRESTEP_TIME;		// move a bit on the very first frame
	VectorCopy( start, bolt->s.pos.trBase );
    VectorScale(dir, speed, bolt->s.pos.trDelta);
	SnapVector( bolt->s.pos.trDelta );			// save net bandwidth
	VectorCopy (start, bolt->r.currentOrigin);

#if FEAT_UNLAGGED
	G_SetMissileLaunchTime( self, bolt );		// backdate trTime to the shooter's fire instant (delag)
#endif

#if FEAT_DESTROYABLE_MISSILES
	G_MakeMissileDestroyable( bolt );  // 11B
#endif

	return bolt;
}

/*
=================
fire_grapple
=================
*/
gentity_t *fire_grapple (gentity_t *self, vec3_t start, vec3_t dir) {
	gentity_t	*hook;
	float       speed;

	if (g_excessive.integer) {
		speed = 2800;
	}
	else {
		speed = 1800;
	}

	VectorNormalize (dir);

	hook = G_Spawn();
	hook->classname = "hook";
	hook->nextthink = level.time + 10000;
	hook->think = Offhand_Grapple_Free;
	hook->s.eType = ET_MISSILE;
	hook->r.svFlags = SVF_USE_CURRENT_ORIGIN;
	hook->s.weapon = WP_NONE;
	hook->s.pType  = PROJ_NONE;
	hook->r.ownerNum = self->s.number;
	hook->methodOfDeath = MOD_GRAPPLE;
	hook->clipmask = MASK_SHOT;
	hook->parent = self;
	hook->target_ent = NULL;

	hook->s.pos.trType = TR_GRAVITY_DOUBLE;
	hook->s.pos.trTime = level.time - MISSILE_PRESTEP_TIME;		// move a bit on the very first frame
	hook->s.otherEntityNum = self->s.number; // use to match beam in client
	VectorCopy( start, hook->s.pos.trBase );
	VectorScale( dir, speed, hook->s.pos.trDelta );
	SnapVector( hook->s.pos.trDelta );			// save net bandwidth
	VectorCopy (start, hook->r.currentOrigin);

	self->client->hook = hook;

	return hook;
}

/*
=================
fire_q1_spike

Q1 nail/spike projectile.  damage=9 for normal spike, 18 for super-spike.
speed: 1000 for player nailgun (weapons.qc launch_spike), 500 for traps (misc.qc spikeshooter_use).
No splash — direct hit only.  Silent expiry after 6 s.
=================
*/
gentity_t *fire_q1_spike( gentity_t *self, vec3_t start, vec3_t dir, int damage, int speed ) {
	gentity_t *bolt;

	VectorNormalize( dir );

	bolt = G_Spawn();
	bolt->classname       = "q1_spike";
	bolt->nextthink       = level.time + 6000;
	bolt->think           = G_FreeEntity;
	bolt->s.eType         = ET_MISSILE;
	bolt->r.svFlags       = SVF_USE_CURRENT_ORIGIN;
	bolt->s.weapon        = WP_NONE;
	bolt->s.pType         = PROJ_SPIKE;
	bolt->r.ownerNum      = self->s.number;
	bolt->parent          = self;
	bolt->damage          = damage;
	bolt->splashDamage    = 0;
	bolt->splashRadius    = 0;
	bolt->methodOfDeath   = MOD_NAIL;
	bolt->clipmask        = MASK_SHOT;
	bolt->target_ent      = NULL;

	bolt->s.pos.trType = TR_LINEAR;
	bolt->s.pos.trTime = level.time - MISSILE_PRESTEP_TIME;
	VectorCopy( start, bolt->s.pos.trBase );
	VectorScale( dir, (float)speed, bolt->s.pos.trDelta );
	SnapVector( bolt->s.pos.trDelta );
	VectorCopy( start, bolt->r.currentOrigin );

#if FEAT_UNLAGGED
	G_SetMissileLaunchTime( self, bolt );		// backdate trTime to the shooter's fire instant (delag)
#endif

	return bolt;
}

// QuakeC point projectiles start at the authored position without prestep.
gentity_t *wired_launch_q1_missile( gentity_t *self, vec3_t start, vec3_t dir, int speed ) {
	gentity_t *bolt = G_Spawn();
	bolt->s.eType = ET_MISSILE;
	bolt->r.svFlags = SVF_USE_CURRENT_ORIGIN;
	bolt->s.weapon = WP_NONE;
	bolt->r.ownerNum = self->s.number;
	bolt->parent = self;
	bolt->clipmask = MASK_SHOT;
	bolt->s.pos.trType = TR_LINEAR;
	bolt->s.pos.trTime = level.time;
	VectorCopy( start, bolt->s.pos.trBase );
	VectorNormalize( dir );
	VectorScale( dir, speed, bolt->s.pos.trDelta );
	VectorCopy( start, bolt->r.currentOrigin );
	return bolt;
}

// ShalHome locks the original target. The projectile carries its own
// timing and aim offset so the shooter can die before the next turn.
void wired_q1_home( gentity_t *bolt ) {
	gentity_t *target = bolt->enemy;
	if ( !target || !target->inuse || target->health < 1 ) {
		G_FreeEntity( bolt );
		return;
	}
	vec3_t dir;
	VectorSubtract( target->r.currentOrigin, bolt->r.currentOrigin, dir );
	VectorAdd( dir, bolt->movedir, dir );
	VectorNormalize( dir );
	VectorCopy( bolt->r.currentOrigin, bolt->s.pos.trBase );
	VectorScale( dir, bolt->speed, bolt->s.pos.trDelta );
	bolt->s.pos.trTime = level.time;
	bolt->nextthink = level.time + (int)bolt->wait;
}

gentity_t *wired_launch_q1_laser( gentity_t *self, vec3_t start, vec3_t dir, int speed, int damage, int lifetime ) {
	gentity_t *bolt = wired_launch_q1_missile( self, start, dir, speed );
	bolt->classname = "q1_laser";
	bolt->nextthink = level.time + lifetime;
	bolt->think = G_FreeEntity;
	bolt->s.pType = PROJ_LASER;
	bolt->damage = damage;
	bolt->methodOfDeath = MOD_NAIL;
	return bolt;
}

// Preserve the existing map trap timing and network quantization.
gentity_t *fire_q1_laser( gentity_t *self, vec3_t start, vec3_t dir ) {
	gentity_t *bolt = wired_launch_q1_laser( self, start, dir, 600, 15, 6000 );
	bolt->s.pos.trTime -= MISSILE_PRESTEP_TIME;
	SnapVector( bolt->s.pos.trDelta );
#if FEAT_UNLAGGED
	G_SetMissileLaunchTime( self, bolt );		// backdate trTime to the shooter's fire instant (delag)
#endif

	return bolt;
}

/*
=================
fire_q1_lavaball

Q1 lavaball projectile (misc_fireball child entity).
MOVETYPE_TOSS equivalent: TR_GRAVITY.  20 dmg, no splash.
Q1 ref: rerelease misc.qc:205–229 fire_fly, FTEQW misc.qc:166–195.
Silent expiry (Q1 vanilla removes lavaball on touch or timeout).
=================
*/
gentity_t *fire_q1_lavaball( gentity_t *self, vec3_t start, vec3_t dir, float speed ) {
	gentity_t *bolt;

	VectorNormalize( dir );

	bolt = G_Spawn();
	bolt->classname       = "q1_lavaball";
	bolt->nextthink       = level.time + 5000;
	bolt->think           = G_FreeEntity;
	bolt->s.eType         = ET_MISSILE;
	bolt->r.svFlags       = SVF_USE_CURRENT_ORIGIN;
	bolt->s.weapon        = WP_NONE;
	bolt->s.pType         = PROJ_LAVABALL;
	bolt->r.ownerNum      = self->s.number;
	bolt->parent          = self;
	bolt->damage          = 20;
	bolt->splashDamage    = 0;
	bolt->splashRadius    = 0;
	bolt->methodOfDeath   = MOD_LAVABALL;
	bolt->clipmask        = MASK_SHOT;
	bolt->target_ent      = NULL;

	bolt->s.pos.trType = TR_GRAVITY;
	bolt->s.pos.trTime = level.time - MISSILE_PRESTEP_TIME;
	VectorCopy( start, bolt->s.pos.trBase );
	VectorScale( dir, speed, bolt->s.pos.trDelta );
	SnapVector( bolt->s.pos.trDelta );
	VectorCopy( start, bolt->r.currentOrigin );

#if FEAT_UNLAGGED
	G_SetMissileLaunchTime( self, bolt );		// backdate trTime to the shooter's fire instant (delag)
#endif

	return bolt;
}

// ── savegame callback registry — TIER 2 file-local sub-list ──────────────────
// G_MissileExplodeDie (the die handler that lets a missile be shot down) only
// exists under FEAT_DESTROYABLE_MISSILES; the list (SG_LOCAL_CB_g_missile in
// g_save_localcbs.h) is guarded so it holds exactly what was compiled. When off
// the list is empty and SG_Register_g_missile registers a zero-entry table. See
// g_save_funcs.h.
#include "g_save_funcs.h"
#include "g_save_localcbs.h"

SG_DEFINE_LOCAL_REGISTRY( SG_LOCAL_CB_g_missile, SG_Register_g_missile )
