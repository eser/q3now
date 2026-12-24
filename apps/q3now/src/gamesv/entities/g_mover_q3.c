// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//

#include "g_local.h"
#include "g_mover_train.h"
LOG_DECLARE_CHANNEL( ch_game, "game" );
/* Push failures (who blocked a pushed rider, and how); `log game debug` turns it on. */
LOG_DECLARE_CHANNEL( ch_game_mover, "game.mover" );



/*
===============================================================================

PUSHMOVE

===============================================================================
*/

typedef struct {
	gentity_t	*ent;
	vec3_t	origin, current, clientOrigin;
	int	ground, deltayaw;
} pushed_t;
pushed_t	pushed[MAX_GENTITIES], *pushed_p;


// Map monsters are pushable before they acquire a navigation goal.
// Their trajectory base can be a whole step behind the linked hull.
static qboolean wired_mover_actor( const gentity_t *ent ) {
	return (ent->flags & (FL_Q1MONSTER | FL_Q1_FIXED)) == FL_Q1MONSTER &&
	       (ent->r.contents & CONTENTS_BODY);
}

static void wired_restore_push( const pushed_t *p ) {
	gentity_t *ent = p->ent;
	VectorCopy( p->origin, ent->s.pos.trBase );
	VectorCopy( p->current, ent->r.currentOrigin );
	ent->s.groundEntityNum = p->ground;
	if ( ent->client ) {
		ent->client->ps.delta_angles[YAW] = p->deltayaw;
		VectorCopy( p->clientOrigin, ent->client->ps.origin );
	}
}

/*
============
G_TestEntityPosition

============
*/
gentity_t	*G_TestEntityPosition( gentity_t *ent ) {
	trace_t	tr;
	int		mask;

	if ( ent->clipmask ) {
		mask = ent->clipmask;
	} else {
		mask = MASK_SOLID;
	}
	if ( ent->client ) {
		trap_Trace( &tr, ent->client->ps.origin, ent->r.mins, ent->r.maxs, ent->client->ps.origin, ent->s.number, mask );
	} else {
		const float *origin = wired_mover_actor( ent ) ? ent->r.currentOrigin : ent->s.pos.trBase;
		trap_Trace( &tr, origin, ent->r.mins, ent->r.maxs, origin, ent->s.number, mask );
	}

	if (tr.startsolid)
		return &g_entities[ tr.entityNum ];

	return NULL;
}

/*
================
G_CreateRotationMatrix
================
*/
void G_CreateRotationMatrix(vec3_t angles, vec3_t matrix[3]) {
	AngleVectors(angles, matrix[0], matrix[1], matrix[2]);
	VectorInverse(matrix[1]);
}

/*
================
G_TransposeMatrix
================
*/
void G_TransposeMatrix(vec3_t matrix[3], vec3_t transpose[3]) {
	int i, j;
	for (i = 0; i < 3; i++) {
		for (j = 0; j < 3; j++) {
			transpose[i][j] = matrix[j][i];
		}
	}
}

/*
================
G_RotatePoint
================
*/
void G_RotatePoint(vec3_t point, vec3_t matrix[3]) {
	vec3_t tvec;

	VectorCopy(point, tvec);
	point[0] = DotProduct(matrix[0], tvec);
	point[1] = DotProduct(matrix[1], tvec);
	point[2] = DotProduct(matrix[2], tvec);
}

/*
==================
G_TryPushingEntity

Returns qfalse if the move is blocked
==================
*/
qboolean	G_TryPushingEntity( gentity_t *check, gentity_t *pusher, vec3_t move, vec3_t amove ) {
	vec3_t		matrix[3], transpose[3];
	vec3_t		org, org2, move2;
	gentity_t	*block;

	// EF_MOVER_STOP will just stop when contacting another entity
	// instead of pushing it, but entities can still ride on top of it
	if ( ( pusher->s.eFlags & EF_MOVER_STOP ) &&
		check->s.groundEntityNum != pusher->s.number ) {
		return qfalse;
	}

	// save off the old position
	if (pushed_p >= &pushed[MAX_GENTITIES]) {
		Com_Terminate( TERM_CLIENT_DROP, "pushed_p >= &pushed[MAX_GENTITIES]" );
	}
	pushed_p->ent = check;
	VectorCopy (check->s.pos.trBase, pushed_p->origin);
	VectorCopy( check->r.currentOrigin, pushed_p->current );
	pushed_p->ground = check->s.groundEntityNum;
	if ( check->client ) {
		pushed_p->deltayaw = check->client->ps.delta_angles[YAW];
		VectorCopy (check->client->ps.origin, pushed_p->clientOrigin);
	}
	pushed_p++;

	// try moving the contacted entity
	// figure movement due to the pusher's amove
	G_CreateRotationMatrix( amove, transpose );
	G_TransposeMatrix( transpose, matrix );
	if ( check->client ) {
		VectorSubtract (check->client->ps.origin, pusher->r.currentOrigin, org);
	}
	else {
		const float *origin = wired_mover_actor( check ) ? check->r.currentOrigin : check->s.pos.trBase;
		VectorSubtract( origin, pusher->r.currentOrigin, org );
	}
	VectorCopy( org, org2 );
	G_RotatePoint( org2, matrix );
	VectorSubtract (org2, org, move2);
	// Translate the live hull and trajectory by the same displacement.
	if ( wired_mover_actor( check ) ) {
		VectorAdd( check->r.currentOrigin, move, check->r.currentOrigin );
		VectorAdd( check->r.currentOrigin, move2, check->r.currentOrigin );
	}
	VectorAdd (check->s.pos.trBase, move, check->s.pos.trBase);
	VectorAdd (check->s.pos.trBase, move2, check->s.pos.trBase);
	if ( check->client ) {
		VectorAdd (check->client->ps.origin, move, check->client->ps.origin);
		VectorAdd (check->client->ps.origin, move2, check->client->ps.origin);
		// make sure the client's view rotates when on a rotating mover
		check->client->ps.delta_angles[YAW] += ANGLE2SHORT(amove[YAW]);
	}

	// may have pushed them off an edge
	if ( check->s.groundEntityNum != pusher->s.number ) {
		check->s.groundEntityNum = ENTITYNUM_NONE;
	}

	block = G_TestEntityPosition( check );
	if ( block ) {
		/* Diagnostic: the rider/pushed entity is in solid at the pushed position. */
		const float *o = check->client ? check->client->ps.origin :
		                 wired_mover_actor( check ) ? check->r.currentOrigin : check->s.pos.trBase;
		Com_Log( SEV_DEBUG, LOG_CH(ch_game_mover),
			"push-fail pusher=%d (%s) moverState=%d ent=%d blockedBy=%d (%s) move=(%.1f %.1f %.1f)"
			" pushedOrg=(%.1f %.1f %.1f) feetToPusherTop=%.1f ground=%d pusherAbs=(%.0f %.0f %.0f)-(%.0f %.0f %.0f)\n",
			pusher->s.number, pusher->classname ? pusher->classname : "-", (int)pusher->moverState,
			check->s.number, block->s.number, block->classname ? block->classname : "-",
			move[0], move[1], move[2], o[0], o[1], o[2],
			( o[2] + check->r.mins[2] ) - pusher->r.absmax[2], check->s.groundEntityNum,
			pusher->r.absmin[0], pusher->r.absmin[1], pusher->r.absmin[2],
			pusher->r.absmax[0], pusher->r.absmax[1], pusher->r.absmax[2] );
	}
	if (!block) {
		// pushed ok
		if ( check->client ) {
			VectorCopy( check->client->ps.origin, check->r.currentOrigin );
		} else if ( !wired_mover_actor( check ) ) {
			VectorCopy( check->s.pos.trBase, check->r.currentOrigin );
		}
		trap_LinkEntity (check);
		return qtrue;
	}

	// if it is ok to leave in the old position, do it
	// this is only relevant for riding entities, not pushed
	// Sliding trapdoors can cause this.
	wired_restore_push( pushed_p - 1 );
	block = G_TestEntityPosition (check);
	if ( !block ) {
		check->s.groundEntityNum = ENTITYNUM_NONE;
		pushed_p--;
		return qtrue;
	}
	Com_Log( SEV_DEBUG, LOG_CH(ch_game_mover),
		"push-fail pusher=%d ent=%d old position also blocked by %d (%s)\n",
		pusher->s.number, check->s.number, block->s.number, block->classname ? block->classname : "-" );

	// blocked
	return qfalse;
}


void G_ExplodeMissile( gentity_t *ent );

/*
============
G_MoverPush

Objects need to be moved back on a failed push,
otherwise riders would continue to slide.
If qfalse is returned, *obstacle will be the blocking entity
============
*/
qboolean G_MoverPush( gentity_t *pusher, vec3_t move, vec3_t amove, gentity_t **obstacle ) {
	int			i, e;
	gentity_t	*check;
	vec3_t		mins, maxs;
	pushed_t	*p;
	int			entityList[MAX_GENTITIES];
	int			listedEntities;
	vec3_t		totalMins, totalMaxs;

	*obstacle = NULL;


	// mins/maxs are the bounds at the destination
	// totalMins / totalMaxs are the bounds for the entire move
	if ( pusher->r.currentAngles[0] || pusher->r.currentAngles[1] || pusher->r.currentAngles[2]
		|| amove[0] || amove[1] || amove[2] ) {
		float		radius;

		radius = RadiusFromBounds( pusher->r.mins, pusher->r.maxs );
		for ( i = 0 ; i < 3 ; i++ ) {
			mins[i] = pusher->r.currentOrigin[i] + move[i] - radius;
			maxs[i] = pusher->r.currentOrigin[i] + move[i] + radius;
			totalMins[i] = mins[i] - move[i];
			totalMaxs[i] = maxs[i] - move[i];
		}
	} else {
		for (i=0 ; i<3 ; i++) {
			mins[i] = pusher->r.absmin[i] + move[i];
			maxs[i] = pusher->r.absmax[i] + move[i];
		}

		VectorCopy( pusher->r.absmin, totalMins );
		VectorCopy( pusher->r.absmax, totalMaxs );
		for (i=0 ; i<3 ; i++) {
			if ( move[i] > 0 ) {
				totalMaxs[i] += move[i];
			} else {
				totalMins[i] += move[i];
			}
		}
	}

	// unlink the pusher so we don't get it in the entityList
	trap_UnlinkEntity( pusher );

	listedEntities = trap_EntitiesInBox( totalMins, totalMaxs, entityList, MAX_GENTITIES );

	// move the pusher to its final position
	VectorAdd( pusher->r.currentOrigin, move, pusher->r.currentOrigin );
	VectorAdd( pusher->r.currentAngles, amove, pusher->r.currentAngles );
	trap_LinkEntity( pusher );

	// see if any solid entities are inside the final position
	for ( e = 0 ; e < listedEntities ; e++ ) {
		check = &g_entities[ entityList[ e ] ];

		// Map actors may still be waiting at their spawn point.
		if ( check->s.eType != ET_ITEM && check->s.eType != ET_PLAYER
			&& check->r.contents != CONTENTS_CORPSE && !check->physicsObject && !wired_mover_actor( check ) ) {
			continue;
		}

		// if the entity is standing on the pusher, it will definitely be moved
		if ( check->s.groundEntityNum != pusher->s.number ) {
			// see if the ent needs to be tested
			if ( check->r.absmin[0] >= maxs[0]
			|| check->r.absmin[1] >= maxs[1]
			|| check->r.absmin[2] >= maxs[2]
			|| check->r.absmax[0] <= mins[0]
			|| check->r.absmax[1] <= mins[1]
			|| check->r.absmax[2] <= mins[2] ) {
				continue;
			}
			// see if the ent's bbox is inside the pusher's final position
			// this does allow a fast moving object to pass through a thin entity...
			if (!G_TestEntityPosition (check)) {
				continue;
			}
		}

		// the entity needs to be pushed
		if ( G_TryPushingEntity( check, pusher, move, amove ) ) {
			continue;
		}

		// the move was blocked an entity

		// bobbing entities are instant-kill and never get blocked
		if ( pusher->s.pos.trType == TR_SINE || pusher->s.apos.trType == TR_SINE ) {
			G_Damage( check, pusher, pusher, NULL, NULL, 99999, 0, MOD_CRUSH );
			continue;
		}


		// save off the obstacle so we can call the block function (crush, etc)
		*obstacle = check;

		// move back any entities we already moved
		// go backwards, so if the same entity was pushed
		// twice, it goes back to the original position
		for ( p = pushed_p; p != pushed; ) {
			wired_restore_push( --p );
			trap_LinkEntity (p->ent);
		}
		return qfalse;
	}

	return qtrue;
}


/*
=================
G_MoverTeam
=================
*/
void G_MoverTeam( gentity_t *ent ) {
	vec3_t		move, amove;
	gentity_t	*part, *obstacle;
	vec3_t		origin, angles;
	qboolean	attempted;

	obstacle = NULL;
	attempted = qfalse;
	for ( part = ent ; part ; part = part->teamchain ) {
		BG_EvaluateTrajectory( &part->s.pos, level.time, origin );
		BG_EvaluateTrajectory( &part->s.apos, level.time, angles );
		if ( !VectorCompare( origin, part->r.currentOrigin ) ||
			 !VectorCompare( angles, part->r.currentAngles ) ) {
			attempted = qtrue;
			break;
		}
	}

	// make sure all team members can move before committing
	// any moves or calling any think functions
	// if the move is blocked, all moved objects will be backed out
	pushed_p = pushed;
	for (part = ent ; part ; part=part->teamchain) {
		// get current position
		BG_EvaluateTrajectory( &part->s.pos, level.time, origin );
		BG_EvaluateTrajectory( &part->s.apos, level.time, angles );
		VectorSubtract( origin, part->r.currentOrigin, move );
		VectorSubtract( angles, part->r.currentAngles, amove );
		// A non-solid portal marker follows the train clock without pushing riders.
		if ( !part->r.contents && G_ClassnameIs( part, "misc_teleporttrain" ) ) {
			VectorCopy( origin, part->r.currentOrigin );
			VectorCopy( angles, part->r.currentAngles );
			trap_LinkEntity( part );
			continue;
		}
		if ( !G_MoverPush( part, move, amove, &obstacle ) ) {
			break;	// move was blocked
		}
	}

	if (part) {
		/* The back-out below delays the trajectory by one frame, which undoes
		   exactly one frame of motion. A team whose state was set THIS frame
		   (a use reversing a door: Q3_SetMoverState already evaluated it at
		   level.time) attempted no motion, so a one-frame delay moves it
		   backwards along the new trajectory without a push. Measured on e1m1
		   (pit 1340): a bot touching the trigger of the Q1 door pair 138/139
		   every frame kept reversing it; each zero-move block was then backed
		   out one more frame toward the bot, which ended embedded in the closed
		   door and was crushed. Back out only motion that was attempted. (The
		   reversal itself still lets the door advance about one frame onto a
		   touching entity; that is a separate fault.) */
		// go back to the previous position
		for ( part = ent ; part ; part = part->teamchain ) {
			if ( !attempted ) {
				break;
			}
			part->s.pos.trTime += level.time - level.previousTime;
			part->s.apos.trTime += level.time - level.previousTime;
			BG_EvaluateTrajectory( &part->s.pos, level.time, part->r.currentOrigin );
			BG_EvaluateTrajectory( &part->s.apos, level.time, part->r.currentAngles );
			trap_LinkEntity( part );
		}

		// if the pusher has a "blocked" function, call it
		if (ent->blocked) {
			ent->blocked( ent, obstacle );
		}
		return;
	}

	// the move succeeded
	for ( part = ent ; part ; part = part->teamchain ) {
		// call the reached function if time is at or past end point
		if ( part->s.pos.trType == TR_LINEAR_STOP ) {
			if ( level.time >= part->s.pos.trTime + part->s.pos.trDuration ) {
				if ( part->reached ) {
					part->reached( part );
				}
			}
		}
	}
}

/*
================
G_RunMover

================
*/
void G_RunMover( gentity_t *ent ) {
	// if not a team captain, don't do anything, because
	// the captain will handle everything
	if ( ent->flags & FL_TEAMMEMBER ) {
		return;
	}

	// if stationary at one of the positions, don't move anything
	if ( ent->s.pos.trType != TR_STATIONARY || ent->s.apos.trType != TR_STATIONARY ) {
		G_MoverTeam( ent );
	}

	// check think function
	G_RunThink( ent );
}

/*
============================================================================

GENERAL MOVERS

Doors, plats, and buttons are all binary (two position) movers
Pos1 is "at rest", pos2 is "activated"
============================================================================
*/

#if FEAT_RECAST_NAVMESH
/*
===============
G_Nav_ApplyDoorFlags

Set/clear NAVPOLY_BLOCKED for a mover's nav polys based on its (about-to-be)
mover state. A door blocks its polys while closed/closing and clears them while
open/opening. Non-door movers, and movers whose name doesn't match a door entry
built by Nav_TagDoorAreas, return silently inside the trap. Unnamed doors are
keyed as "door_model_N" from their BSP submodel index (numeric part of
ent->model, e.g. "*3" → "door_model_3"). No-op while the navmesh isn't ready
(the async bake): G_Nav_ReconcileDoors re-applies these once it lands.
===============
*/
static void G_Nav_ApplyDoorFlags( const gentity_t *ent, moverState_t moverState ) {
	const char *navName = NULL;
	char        synthName[64];
	if ( ent->targetname ) {
		navName = ent->targetname;
	} else if ( ent->model && ent->model[0] == '*' ) {
		Com_sprintf( synthName, sizeof(synthName), "door_model_%d",
		             atoi( ent->model + 1 ) );
		navName = synthName;
	}
	if ( !navName ) return;
	switch ( moverState ) {
	case MOVER_1TO2:   /* door started opening */
	case MOVER_POS2:   /* door fully open (belt-and-suspenders + START_OPEN spawn) */
		/* Open: clear the OPENABLE_CLOSED marker so the opened door is plainly
		 * traversable at normal cost. */
		trap_Nav_SetPolyFlagsForDoor( navName, 0, NAVPOLY_OPENABLE_CLOSED );
		break;
	case MOVER_2TO1:   /* door started closing */
	case MOVER_POS1:   /* door fully closed (belt-and-suspenders + initial spawn) */
		/* Closed: mark the crossing OPENABLE_CLOSED -- the query filter INCLUDES it at
		 * high cost, so a bot PLANS THROUGH the closed door (committing to open it)
		 * instead of declaring the region unreachable.  BLOCKED is NOT set for doors:
		 * a closed door is openable, not a permanent obstacle (BLOCKED stays for
		 * finalize-disabled lying polys / physically-untraversable links). */
		trap_Nav_SetPolyFlagsForDoor( navName, NAVPOLY_OPENABLE_CLOSED, NAVPOLY_BLOCKED );
		break;
	}
}

/*
===============
G_Nav_ReconcileDoors

Re-apply every door's blocked-flags from its current mover state. Called once
when the async navmesh bake finishes (nav.ready false→true), because any door
whose spawn/close ran while the mesh was still baking applied its flags into a
not-ready mesh (a no-op). Walks all doors by their live moverState so a door left
closed at spawn correctly blocks its polys. Matches the door class in either map
format — a Q3 "func_door" or a Q1-prefixed "q1_func_door" — via G_ClassnameIs, so
a target-gated Q1 door that spawned closed during the bake gets its polys blocked
here too (the bot's gate detection recognizes exactly that door, so the two layers
must agree). G_Nav_ApplyDoorFlags is a no-op for any non-door mover.
===============
*/
void G_Nav_ReconcileDoors( void ) {
	int i;
	for ( i = MAX_CLIENTS; i < level.num_entities; i++ ) {
		gentity_t *ent = &g_entities[i];
		if ( !ent->inuse || !ent->classname ) continue;
		if ( !G_ClassnameIs( ent, "func_door" ) && !G_ClassnameIs( ent, "func_door_secret" ) ) continue;
		G_Nav_ApplyDoorFlags( ent, ent->moverState );
	}
}
#endif /* FEAT_RECAST_NAVMESH */

/*
===============
Q3_SetMoverState
===============
*/
void Q3_SetMoverState( gentity_t *ent, moverState_t moverState, int time ) {
	vec3_t			delta;
	float			f;
	vec3_t			prevOrg;
	const int		prevState = ent->moverState;
	const qboolean	wasLinked = ent->r.linked;

	VectorCopy( ent->r.currentOrigin, prevOrg );

#if FEAT_RECAST_NAVMESH
	/* D-19: update navpoly NAVPOLY_BLOCKED at transition-start (and on initial spawn).
	 * Fires before ent->moverState is updated so bots see the new passability
	 * as soon as the door starts moving, not only after it finishes. */
	G_Nav_ApplyDoorFlags( ent, moverState );

	/* The applied flags/areas above changed what the nav graph COSTS and what it
	 * ADMITS — but nothing had been asking for a new plan, so the change went
	 * unused: a corridor already planned under the old graph kept being followed
	 * until the plain time interval expired, by which point a short mover `wait`
	 * had reverted the change. Announce the transition here, at the one seam every
	 * mover of every format passes through (door, plat, button; Q1 and Q3 movers
	 * both route through this function), so the trigger is a property of "a mover
	 * changed state", not of any particular entity, map or actuation class. Only a
	 * REAL transition counts: an idempotent re-assert of the state the mover is
	 * already in changes no cost and must not invalidate anyone's corridor.
	 *
	 * SCOPE the announcement with WHAT moved, not merely THAT something moved. The
	 * bounds passed are the mover's FULL SWEPT VOLUME — the union of its extents at
	 * both endpoints (pos1 and pos2) — because either endpoint's volume is geometry a
	 * corridor may depend on: a door that opens VACATES its closed volume (the polys
	 * that just became cheap lie where the leaf used to be), and one that closes
	 * OCCUPIES it. Using only the current position would miss the half of the change
	 * that matters. The union is direction-agnostic, so opening and closing scope
	 * identically and no transition class is special-cased.
	 *
	 * This is what stops the trigger from invalidating the agent that CAUSED it: the
	 * presser's corridor terminates at the button, which is not inside the door's
	 * swept volume, so the presser is exonerated while an agent genuinely routed
	 * THROUGH the door is not. */
	if ( ent->moverState != moverState ) {
		vec3_t	navMin, navMax;
		int		na;
		for ( na = 0; na < 3; na++ ) {
			float	e1min = ent->pos1[na] + ent->r.mins[na];
			float	e1max = ent->pos1[na] + ent->r.maxs[na];
			float	e2min = ent->pos2[na] + ent->r.mins[na];
			float	e2max = ent->pos2[na] + ent->r.maxs[na];
			navMin[na] = ( e1min < e2min ) ? e1min : e2min;
			navMax[na] = ( e1max > e2max ) ? e1max : e2max;
		}
		Nav_WorldChanged( navMin, navMax );
	}
#endif /* FEAT_RECAST_NAVMESH */

	ent->moverState = moverState;

	ent->s.pos.trTime = time;
	switch( moverState ) {
	case MOVER_POS1:
		VectorCopy( ent->pos1, ent->s.pos.trBase );
		ent->s.pos.trType = TR_STATIONARY;
		break;
	case MOVER_POS2:
		VectorCopy( ent->pos2, ent->s.pos.trBase );
		ent->s.pos.trType = TR_STATIONARY;
		break;
	case MOVER_1TO2:
		VectorCopy( ent->pos1, ent->s.pos.trBase );
		VectorSubtract( ent->pos2, ent->pos1, delta );
		f = 1000.0 / ent->s.pos.trDuration;
		VectorScale( delta, f, ent->s.pos.trDelta );
		ent->s.pos.trType = TR_LINEAR_STOP;
		break;
	case MOVER_2TO1:
		VectorCopy( ent->pos2, ent->s.pos.trBase );
		VectorSubtract( ent->pos1, ent->pos2, delta );
		f = 1000.0 / ent->s.pos.trDuration;
		VectorScale( delta, f, ent->s.pos.trDelta );
		ent->s.pos.trType = TR_LINEAR_STOP;
		break;
	}
	BG_EvaluateTrajectory( &ent->s.pos, level.time, ent->r.currentOrigin );
	trap_LinkEntity( ent );
	/* Diagnostic: this relink places the mover with no push test, so any step
	   it takes (a reversal evaluated at a level.time the mover has not run to)
	   moves solid onto whatever stands there. */
	if ( wasLinked && Distance( prevOrg, ent->r.currentOrigin ) > 0.01f ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_game_mover),
			"mover-relink ent=%d (%s) state %d->%d trTime=%d level=%d prev=(%.1f %.1f %.1f) now=(%.1f %.1f %.1f) step=%.1f\n",
			ent->s.number, ent->classname ? ent->classname : "-", prevState, (int)moverState, time, level.time,
			prevOrg[0], prevOrg[1], prevOrg[2], ent->r.currentOrigin[0], ent->r.currentOrigin[1], ent->r.currentOrigin[2],
			Distance( prevOrg, ent->r.currentOrigin ) );
	}
}

/*
================
Q3_MatchTeam

All entities in a mover team will move from pos1 to pos2
in the same amount of time
================
*/
void Q3_MatchTeam( gentity_t *teamLeader, int moverState, int time ) {
	gentity_t		*member;

	for ( member = teamLeader ; member ; member = member->teamchain ) {
		Q3_SetMoverState( member, moverState, time );
	}
}



/*
================
Q3_ReturnToPos1
================
*/
void Q3_ReturnToPos1( gentity_t *ent ) {
	Q3_MatchTeam( ent, MOVER_2TO1, level.time );

	// looping sound
	ent->s.loopSound = ent->soundLoop;

	// starting sound
	if ( ent->sound2to1 ) {
		G_AddEvent( ent, EV_GENERAL_SOUND, ent->sound2to1 );
	}
}


/*
================
Q3_Reached_BinaryMover
================
*/
void Q3_Reached_BinaryMover( gentity_t *ent ) {

	// stop the looping sound
	ent->s.loopSound = ent->soundLoop;

	if ( ent->moverState == MOVER_1TO2 ) {
		// reached pos2
		Q3_SetMoverState( ent, MOVER_POS2, level.time );

		// play sound
		if ( ent->soundPos2 ) {
			G_AddEvent( ent, EV_GENERAL_SOUND, ent->soundPos2 );
		}

		// return to pos1 after a delay; wait < 0 means stay open forever
		if ( ent->wait >= 0 ) {
			ent->think = Q3_ReturnToPos1;
			ent->nextthink = level.time + (int)ent->wait;
		}

		// fire targets
		if ( !ent->activator ) {
			ent->activator = ent;
		}
		G_UseTargets( ent, ent->activator );
	} else if ( ent->moverState == MOVER_2TO1 ) {
		// reached pos1
		Q3_SetMoverState( ent, MOVER_POS1, level.time );

		// play sound
		if ( ent->soundPos1 ) {
			G_AddEvent( ent, EV_GENERAL_SOUND, ent->soundPos1 );
		}

		// close areaportals
		if ( ent->teammaster == ent || !ent->teammaster ) {
			trap_AdjustAreaPortalState( ent, qfalse );
		}

	} else {
		Com_Terminate( TERM_CLIENT_DROP, "Q3_Reached_BinaryMover: bad moverState" );
	}
}


/*
================
Q3_Use_BinaryMover
================
*/
void Q3_Use_BinaryMover( gentity_t *ent, gentity_t *other, gentity_t *activator ) {
	int		total;
	int		partial;

	// only the master should be used
	if ( ent->flags & FL_TEAMMEMBER ) {
		Q3_Use_BinaryMover( ent->teammaster, other, activator );
		return;
	}

	ent->activator = activator;

	if ( ent->moverState == MOVER_POS1 ) {
		/* ── PERMANENT actuation witness ────────────────────────────────────
		   CLASS RULE: an actuation event must leave a permanent, queryable
		   signal at the point the actuation ACTUALLY occurs — not on one of the
		   several paths that can produce it.  A capability whose only evidence
		   is temporary instrumentation is unverifiable once that instrumentation
		   is removed.

		   This is that point.  A press IS "a button mover leaves its rest state
		   because something touched it", and this branch is the unique place
		   where MOVER_POS1 -> MOVER_1TO2 happens.  EVERY actuation class funnels
		   here regardless of how the presser arrived: walk-on touch and
		   jump-touch both dispatch through G_TouchTriggers -> Q1_Button_Touch,
		   shoot-to-activate through Q1_Button_Die, and any future class through
		   its own ->use — all of them land on this one branch.  Emitting here
		   therefore measures the CAPABILITY, not one route to it; emitting in
		   the bot's queue-advance block measured only the walk-on-queue route
		   and was structurally blind to the jump-touch route that actually
		   worked.

		   Scoped to func_button so this stays a rare, meaningful capability
		   event (a press), not per-mover spam: doors/plats/trains driven by the
		   same helper do NOT emit.  The activator client number is included so a
		   bot press is distinguishable from a human/world one.  No cvar gate —
		   the signal is on by default, which is the whole point: it must be
		   queryable without first knowing to turn it on. */
		if ( G_ClassnameIs( ent, "func_button" ) ) {
			Com_Log( SEV_INFO, LOG_CH(ch_game),
				"button pressed: ent=%d activator=%d\n",
				(int)( ent - g_entities ),
				( activator && activator->client )
					? (int)( activator - g_entities ) : -1 );
		}

		// start moving 50 msec later, becase if this was player
		// triggered, level.time hasn't been advanced yet
		Q3_MatchTeam( ent, MOVER_1TO2, level.time + 50 );

		// starting sound
		if ( ent->sound1to2 ) {
			G_AddEvent( ent, EV_GENERAL_SOUND, ent->sound1to2 );
		}

		// looping sound
		ent->s.loopSound = ent->soundLoop;

		// open areaportal
		if ( ent->teammaster == ent || !ent->teammaster ) {
			trap_AdjustAreaPortalState( ent, qtrue );
		}
		return;
	}

	// if all the way up, just delay before coming down; wait < 0 means stay open forever
	if ( ent->moverState == MOVER_POS2 ) {
		if ( ent->wait >= 0 ) {
			ent->nextthink = level.time + (int)ent->wait;
		}
		return;
	}

	// only partway down before reversing
	if ( ent->moverState == MOVER_2TO1 ) {
		total = ent->s.pos.trDuration;
		partial = level.time - ent->s.pos.trTime;
		if ( partial > total ) {
			partial = total;
		}

		Q3_MatchTeam( ent, MOVER_1TO2, level.time - ( total - partial ) );

		if ( ent->sound1to2 ) {
			G_AddEvent( ent, EV_GENERAL_SOUND, ent->sound1to2 );
		}
		return;
	}

	// only partway up before reversing
	if ( ent->moverState == MOVER_1TO2 ) {
		total = ent->s.pos.trDuration;
		partial = level.time - ent->s.pos.trTime;
		if ( partial > total ) {
			partial = total;
		}

		Q3_MatchTeam( ent, MOVER_2TO1, level.time - ( total - partial ) );

		if ( ent->sound2to1 ) {
			G_AddEvent( ent, EV_GENERAL_SOUND, ent->sound2to1 );
		}
		return;
	}
}



/*
================
Q3_InitMover

"pos1", "pos2", and "speed" should be set before calling,
so the movement delta can be calculated
================
*/
void Q3_InitMover( gentity_t *ent ) {
	vec3_t		move;
	float		distance;
	float		light;
	vec3_t		color;
	qboolean	lightSet, colorSet;
	char		*sound;

	// if the "model2" key is set, use a separate model
	// for drawing, but clip against the brushes
	if ( ent->model2 ) {
		ent->s.modelindex2 = G_ModelIndex( ent->model2 );
	}

	// if the "loopsound" key is set, use a constant looping sound when moving
	if ( G_SpawnString( "noise", "100", &sound ) ) {
		ent->s.loopSound = G_SoundIndex( sound );
	}

	// if the "color" or "light" keys are set, setup constantLight
	lightSet = G_SpawnFloat( "light", "100", &light );
	colorSet = G_SpawnVector( "color", "1 1 1", color );
	if ( lightSet || colorSet ) {
		int		r, g, b, i;

		r = color[0] * 255;
		if ( r > 255 ) {
			r = 255;
		}
		g = color[1] * 255;
		if ( g > 255 ) {
			g = 255;
		}
		b = color[2] * 255;
		if ( b > 255 ) {
			b = 255;
		}
		i = light / 4;
		if ( i > 255 ) {
			i = 255;
		}
		ent->s.constantLight = r | ( g << 8 ) | ( b << 16 ) | ( i << 24 );
	}


	ent->use = Q3_Use_BinaryMover;
	ent->reached = Q3_Reached_BinaryMover;

	ent->moverState = MOVER_POS1;
	ent->r.svFlags = SVF_USE_CURRENT_ORIGIN;
	ent->s.eType = ET_MOVER;
	VectorCopy (ent->pos1, ent->r.currentOrigin);
	trap_LinkEntity (ent);

	ent->s.pos.trType = TR_STATIONARY;
	VectorCopy( ent->pos1, ent->s.pos.trBase );

	// calculate time to reach second position from speed
	VectorSubtract( ent->pos2, ent->pos1, move );
	distance = VectorLength( move );
	if ( ! ent->speed ) {
		ent->speed = 100;
	}
	VectorScale( move, ent->speed, ent->s.pos.trDelta );
	ent->s.pos.trDuration = distance * 1000 / ent->speed;
	if ( ent->s.pos.trDuration <= 0 ) {
		ent->s.pos.trDuration = 1;
	}
}


/*
===============================================================================

DOOR

A use can be triggered either by a touch function, by being shot, or by being
targeted by another entity.

===============================================================================
*/

/*
================
Q3_Blocked_Door
================
*/
void Q3_Blocked_Door( gentity_t *ent, gentity_t *other ) {
	// remove anything other than a client
	if ( !other->client ) {
		// except CTF flags!!!!
		if( other->s.eType == ET_ITEM && other->item->giType == IT_TEAM ) {
			Team_DroppedFlagThink( other );
			return;
		}
		G_TempEntity( other->s.origin, EV_ITEM_POP );
		G_FreeEntity( other );
		return;
	}

	if ( ent->damage ) {
		G_Damage( other, ent, ent, NULL, NULL, ent->damage, 0, MOD_CRUSH );
	}
	if ( ent->spawnflags & 4 ) {
		return;		// crushers don't reverse
	}

	// reverse direction
	Q3_Use_BinaryMover( ent, ent, other );
}

/*
================
Q3_Touch_DoorTriggerSpectator
================
*/
static void Q3_Touch_DoorTriggerSpectator( gentity_t *ent, gentity_t *other, trace_t *trace ) {
	int axis;
	float doorMin, doorMax;
	vec3_t origin;

	axis = ent->count;
	// the constants below relate to constants in Q3_Think_SpawnNewDoorTrigger()
	doorMin = ent->r.absmin[axis] + 100;
	doorMax = ent->r.absmax[axis] - 100;

	VectorCopy(other->client->ps.origin, origin);

	if (origin[axis] < doorMin || origin[axis] > doorMax) return;

	if (fabs(origin[axis] - doorMax) < fabs(origin[axis] - doorMin)) {
		origin[axis] = doorMin - 10;
	} else {
		origin[axis] = doorMax + 10;
	}

	TeleportPlayer(other, origin, tv(10000000.0, 0, 0), 400);
}

/*
================
Q3_Touch_DoorTrigger
================
*/
void Q3_Touch_DoorTrigger( gentity_t *ent, gentity_t *other, trace_t *trace ) {
	if ( other->client && other->client->sess.sessionTeam == TEAM_SPECTATOR ) {
		// if the door is not open and not opening
		if ( ent->parent->moverState != MOVER_1TO2 &&
			ent->parent->moverState != MOVER_POS2) {
			Q3_Touch_DoorTriggerSpectator( ent, other, trace );
		}
	}
	else if ( ent->parent->moverState != MOVER_1TO2 ) {
		if ( ent->parent->use )
			ent->parent->use( ent->parent, ent, other );
		else
			Q3_Use_BinaryMover( ent->parent, ent, other );
	}
}


/*
======================
Q3_Think_SpawnNewDoorTrigger

All of the parts of a door have been spawned, so create
a trigger that encloses all of them
======================
*/
void Q3_Think_SpawnNewDoorTrigger( gentity_t *ent ) {
	gentity_t		*other;
	vec3_t		mins, maxs;
	int			i, best;

	if (!ent) {
		return;
	}

	/* Q1 team doors: only the master creates the shared trigger.
	   Members get FL_TEAMMEMBER after SP_ returns, so by the time
	   this think fires the flag is already set. */
	if ( ent->flags & FL_TEAMMEMBER ) {
		return;
	}

	// set all of the members as shootable
	for ( other = ent ; other ; other = other->teamchain ) {
		other->takedamage = qtrue;
	}

	// find the bounds of everything on the team
	VectorCopy (ent->r.absmin, mins);
	VectorCopy (ent->r.absmax, maxs);

	for (other = ent->teamchain ; other ; other=other->teamchain) {
		AddPointToBounds (other->r.absmin, mins, maxs);
		AddPointToBounds (other->r.absmax, mins, maxs);
	}

	// find the thinnest axis, which will be the one we expand
	best = 0;
	for ( i = 1 ; i < 3 ; i++ ) {
		if ( maxs[i] - mins[i] < maxs[best] - mins[best] ) {
			best = i;
		}
	}
	maxs[best] += 120;
	mins[best] -= 120;

	// create a trigger with this size
	other = G_Spawn ();
	other->classname = "door_trigger";
	VectorCopy (mins, other->r.mins);
	VectorCopy (maxs, other->r.maxs);
	other->parent = ent;
	other->r.contents = CONTENTS_TRIGGER;
	other->touch = Q3_Touch_DoorTrigger;
	// remember the thinnest axis
	other->count = best;
	trap_LinkEntity (other);

	Q3_MatchTeam( ent, ent->moverState, level.time );
}

void Q3_Think_MatchTeam( gentity_t *ent ) {
	Q3_MatchTeam( ent, ent->moverState, level.time );
}


/*QUAKED func_door (0 .5 .8) ? START_OPEN x CRUSHER
TOGGLE		wait in both the start and end states for a trigger event.
START_OPEN	the door to moves to its destination when spawned, and operate in reverse.  It is used to temporarily or permanently close off an area when triggered (not useful for touch or takedamage doors).
NOMONSTER	monsters will not trigger this door

"model2"	.md3 model to also draw
"angle"		determines the opening direction
"targetname" if set, no touch field will be spawned and a remote button or trigger field activates the door.
"speed"		movement speed (100 default)
"wait"		wait before returning (3 default, -1 = never return)
"lip"		lip remaining at end of move (8 default)
"dmg"		damage to inflict when blocked (2 default)
"color"		constantLight color
"light"		constantLight radius
"health"	if set, the door must be shot open
*/
void SP_q3_func_door (gentity_t *ent) {
	vec3_t	abs_movedir;
	float	distance;
	vec3_t	size;
	float	lip;

	ent->sound1to2 = ent->sound2to1 = G_SoundIndex("sound/movers/doors/dr1_strt.opus");
	ent->soundPos1 = ent->soundPos2 = G_SoundIndex("sound/movers/doors/dr1_end.opus");

	ent->blocked = Q3_Blocked_Door;

	// default speed of 400
	if (!ent->speed)
		ent->speed = 400;

	// default wait of 2 seconds
	if (!ent->wait)
		ent->wait = 2;
	ent->wait *= 1000;

	// default lip of 8 units
	G_SpawnFloat( "lip", "8", &lip );

	// default damage of 2 points
	G_SpawnInt( "dmg", "2", &ent->damage );

	// first position at start
	VectorCopy( ent->s.origin, ent->pos1 );

	// calculate second position
	trap_SetBrushModel( ent, ent->model );
	G_SetMovedir (ent->s.angles, ent->movedir);
	abs_movedir[0] = fabs(ent->movedir[0]);
	abs_movedir[1] = fabs(ent->movedir[1]);
	abs_movedir[2] = fabs(ent->movedir[2]);
	VectorSubtract( ent->r.maxs, ent->r.mins, size );
	distance = DotProduct( abs_movedir, size ) - lip;
	VectorMA( ent->pos1, distance, ent->movedir, ent->pos2 );

	// if "start_open", reverse position 1 and 2
	if ( ent->spawnflags & 1 ) {
		vec3_t	temp;

		VectorCopy( ent->pos2, temp );
		VectorCopy( ent->s.origin, ent->pos2 );
		VectorCopy( temp, ent->pos1 );
	}

	Q3_InitMover( ent );

	Com_Log( SEV_INFO, LOG_CH(ch_game),
	         "SP_q3_func_door [post-Q3_InitMover]: model='%s'"
	         " s.origin=(%.0f,%.0f,%.0f)"
	         " r.currentOrigin=(%.0f,%.0f,%.0f)"
	         " pos1=(%.0f,%.0f,%.0f) pos2=(%.0f,%.0f,%.0f)"
	         " trBase=(%.0f,%.0f,%.0f) trType=%d"
	         " trDelta=(%.2f,%.2f,%.2f) s.solid=0x%x r.linked=%d\n",
	         ent->model ? ent->model : "<null>",
	         ent->s.origin[0], ent->s.origin[1], ent->s.origin[2],
	         ent->r.currentOrigin[0], ent->r.currentOrigin[1], ent->r.currentOrigin[2],
	         ent->pos1[0], ent->pos1[1], ent->pos1[2],
	         ent->pos2[0], ent->pos2[1], ent->pos2[2],
	         ent->s.pos.trBase[0], ent->s.pos.trBase[1], ent->s.pos.trBase[2],
	         (int)ent->s.pos.trType,
	         ent->s.pos.trDelta[0], ent->s.pos.trDelta[1], ent->s.pos.trDelta[2],
	         (unsigned)ent->s.solid, (int)ent->r.linked );

	ent->nextthink = level.time + FRAMETIME;

	if ( ! (ent->flags & FL_TEAMMEMBER ) ) {
		int health;

		G_SpawnInt( "health", "0", &health );
		if ( health ) {
			ent->takedamage = qtrue;
		}
		if ( ent->targetname || health ) {
			// non touch/shoot doors
			ent->think = Q3_Think_MatchTeam;
		} else {
			ent->think = Q3_Think_SpawnNewDoorTrigger;
		}
	}


}

/*
===============================================================================

PLAT

===============================================================================
*/

/*
==============
Q3_Touch_Plat

Don't allow decent if a living player is on it
===============
*/
void Q3_Touch_Plat( gentity_t *ent, gentity_t *other, trace_t *trace ) {
	if ( !other->client || other->client->ps.stats[STAT_HEALTH] <= 0 ) {
		return;
	}
	if ( ent->flags & FL_PLAT_NO_RIDER_HOLD ) {
		return;
	}

	// delay return-to-pos1 by one second
	if ( ent->moverState == MOVER_POS2 ) {
		ent->nextthink = level.time + 1000;
	}
}

/*
==============
Q3_Touch_PlatCenterTrigger

If the plat is at the bottom position, start it going up
===============
*/
void Q3_Touch_PlatCenterTrigger(gentity_t *ent, gentity_t *other, trace_t *trace ) {
	if ( !other->client ) {
		return;
	}

	gentity_t *plat = ent->parent;
	if ( !plat ) return;
	if ( plat->flags & FL_PLAT_NO_RIDER_HOLD ) {
		// Q1 plats.qc: only a living player inside the shaft holds it.
		if ( other->health <= 0 ) return;
		if ( plat->moverState == MOVER_POS2 ) plat->nextthink = level.time + 1000;
	}
	if ( plat->moverState == MOVER_POS1 ) Q3_Use_BinaryMover( plat, ent, other );
}


/*
================
wired_spawn_plat_trigger

Spawn a trigger in the middle of the plat's low position
Elevator cars require that the trigger extend through the entire low position,
not just sit on top of it.
================
*/
void wired_spawn_plat_trigger( gentity_t *ent, qboolean low ) {
	gentity_t	*trigger;
	vec3_t	tmin, tmax;

	// the middle trigger will be a thin trigger just
	// above the starting position
	trigger = G_Spawn();
	trigger->classname = "plat_trigger";
	trigger->touch = Q3_Touch_PlatCenterTrigger;
	trigger->r.contents = CONTENTS_TRIGGER;
	trigger->parent = ent;

	qboolean shaft = (ent->flags & FL_PLAT_NO_RIDER_HOLD) != 0;
	float inset = shaft ? 25 : 33;
	for ( int axis = 0; axis < 2; ++axis ) {
		tmin[axis] = ent->pos1[axis] + ent->r.mins[axis] + inset;
		tmax[axis] = ent->pos1[axis] + ent->r.maxs[axis] - inset;
		if ( tmax[axis] <= tmin[axis] ) {
			tmin[axis] = (tmin[axis] + tmax[axis]) * 0.5f;
			tmax[axis] = tmin[axis] + 1;
		}
	}
	if ( shaft ) {
		tmin[2] = ent->pos1[2] + ent->r.maxs[2];
		tmax[2] = (low ? ent->pos1[2] : ent->pos2[2]) + ent->r.maxs[2] + 8;
	} else {
		tmin[2] = ent->pos1[2] + ent->r.mins[2];
		tmax[2] = ent->pos1[2] + ent->r.maxs[2] + 8;
	}

	VectorCopy (tmin, trigger->r.mins);
	VectorCopy (tmax, trigger->r.maxs);

	trap_LinkEntity (trigger);
}


/*QUAKED func_plat (0 .5 .8) ?
Plats are always drawn in the extended position so they will light correctly.

"lip"		default 8, protrusion above rest position
"height"	total height of movement, defaults to model height
"speed"		overrides default 200.
"dmg"		overrides default 2
"model2"	.md3 model to also draw
"color"		constantLight color
"light"		constantLight radius
*/
void SP_q3_func_plat (gentity_t *ent) {
	float		lip, height;

	ent->sound1to2 = ent->sound2to1 = G_SoundIndex("sound/movers/plats/pt1_strt.opus");
	ent->soundPos1 = ent->soundPos2 = G_SoundIndex("sound/movers/plats/pt1_end.opus");

	VectorClear (ent->s.angles);

	G_SpawnFloat( "speed", "200", &ent->speed );
	G_SpawnInt( "dmg", "2", &ent->damage );
	G_SpawnFloat( "wait", "1", &ent->wait );
	G_SpawnFloat( "lip", "8", &lip );

	ent->wait = 1000;

	// create second position
	trap_SetBrushModel( ent, ent->model );

	if ( !G_SpawnFloat( "height", "0", &height ) ) {
		height = (ent->r.maxs[2] - ent->r.mins[2]) - lip;
	}

	// pos1 is the rest (bottom) position, pos2 is the top
	VectorCopy( ent->s.origin, ent->pos2 );
	VectorCopy( ent->pos2, ent->pos1 );
	ent->pos1[2] -= height;

	Q3_InitMover( ent );

	// touch function keeps the plat from returning while
	// a live player is standing on it
	ent->touch = Q3_Touch_Plat;

	ent->blocked = Q3_Blocked_Door;

	ent->parent = ent;	// so it can be treated as a door

	// spawn the trigger if one hasn't been custom made
	if ( !ent->targetname ) {
		wired_spawn_plat_trigger( ent, qfalse );
	}
}


/*
===============================================================================

BUTTON

===============================================================================
*/

/*
==============
Q3_Touch_Button

===============
*/
void Q3_Touch_Button(gentity_t *ent, gentity_t *other, trace_t *trace ) {
	if ( !other->client ) {
		return;
	}

	if ( ent->moverState == MOVER_POS1 ) {
		Q3_Use_BinaryMover( ent, other, other );
	}
}


/*QUAKED func_button (0 .5 .8) ?
When a button is touched, it moves some distance in the direction of its angle, triggers all of its targets, waits some time, then returns to its original position where it can be triggered again.

"model2"	.md3 model to also draw
"angle"		determines the opening direction
"target"	all entities with a matching targetname will be used
"speed"		override the default 40 speed
"wait"		override the default 1 second wait (-1 = never return)
"lip"		override the default 4 pixel lip remaining at end of move
"health"	if set, the button must be killed instead of touched
"color"		constantLight color
"light"		constantLight radius
*/
void SP_q3_func_button( gentity_t *ent ) {
	vec3_t		abs_movedir;
	float		distance;
	vec3_t		size;
	float		lip;

	ent->sound1to2 = G_SoundIndex("sound/movers/switches/butn2.opus");

	if ( !ent->speed ) {
		ent->speed = 40;
	}

	if ( !ent->wait ) {
		ent->wait = 1;
	}
	ent->wait *= 1000;

	// first position
	VectorCopy( ent->s.origin, ent->pos1 );

	// calculate second position
	trap_SetBrushModel( ent, ent->model );

	G_SpawnFloat( "lip", "4", &lip );

	G_SetMovedir( ent->s.angles, ent->movedir );
	abs_movedir[0] = fabs(ent->movedir[0]);
	abs_movedir[1] = fabs(ent->movedir[1]);
	abs_movedir[2] = fabs(ent->movedir[2]);
	VectorSubtract( ent->r.maxs, ent->r.mins, size );
	distance = abs_movedir[0] * size[0] + abs_movedir[1] * size[1] + abs_movedir[2] * size[2] - lip;
	VectorMA (ent->pos1, distance, ent->movedir, ent->pos2);

	if (ent->health) {
		// shootable button
		ent->takedamage = qtrue;
	} else {
		// touchable button
		ent->touch = Q3_Touch_Button;
	}

	Q3_InitMover( ent );
}



/*
===============================================================================

TRAIN

===============================================================================
*/


#define TRAIN_START_ON		1
#define TRAIN_TOGGLE		2
#define TRAIN_BLOCK_STOPS	4

/* Quake 3 train rules: the corner is the train's origin, a corner's "speed" sets the leg's speed, the first corner's "wait" delays
 * the first leg, and a corner fires its other targets. A negative "wait" never stopped a Quake 3 train (it was a past think time,
 * run on the next frame), so it is a zero wait here. */
static const trainRules_t q3TrainRules = {
	qfalse,	/* cornerIsMins */
	qtrue,	/* cornerSpeed */
	qtrue,	/* waitAtStart */
	qfalse,	/* negativeWaitStops */
	0,		/* defaultWaitMs */
	qtrue	/* fireCornerTargets */
};

/*
===============
Q3_Think_BeginMoving

The wait at a corner is over. The leg's trajectory already starts at the instant the wait ended (trTime, set by G_TrainAdvance),
so only its type changes; the origin stays at the corner and the next frame's push covers the travel since then.
===============
*/
void Q3_Think_BeginMoving( gentity_t *ent ) {
	ent->s.pos.trType = TR_LINEAR_STOP;
}

/*
===============
G_TrainAdvance

The train is at the corner it was heading to, or is starting (setup, use). A leg that ran to its end continues from the instant it
ended, not from the server frame that noticed it, so the schedule is the same at every sv_fps.
===============
*/
void G_TrainAdvance( gentity_t *ent, const trainRules_t *rules ) {
	gentity_t	*next;
	vec3_t		offset, move;
	float		speed, length;
	qboolean	starting;
	int			start, waitMs;

	next = ent->nextTrain;
	if ( !next || !next->nextTrain ) {
		return;		// just stop
	}
	starting = ent->s.pos.trType != TR_LINEAR_STOP ? qtrue : qfalse;
	start = starting ? level.time : ent->s.pos.trTime + ent->s.pos.trDuration;

	// fire all other targets
	if ( rules->fireCornerTargets ) {
		G_UseTargets( next, NULL );
	}

	// set the new trajectory
	ent->nextTrain = next->nextTrain;
	if ( rules->cornerIsMins ) {
		VectorNegate( ent->r.mins, offset );
	} else {
		VectorClear( offset );
	}
	VectorAdd( next->s.origin, offset, ent->pos1 );
	VectorAdd( next->nextTrain->s.origin, offset, ent->pos2 );

	// if the path_corner has a speed, use that, otherwise the train's speed
	speed = ( rules->cornerSpeed && next->speed ) ? next->speed : ent->speed;
	if ( speed < 1 ) {
		speed = 1;
	}

	// calculate duration
	VectorSubtract( ent->pos2, ent->pos1, move );
	length = VectorLength( move );

	ent->s.pos.trDuration = length * 1000 / speed;

	// Tequila comment: Be sure to send to clients after any fast move case
	ent->r.svFlags &= ~SVF_NOCLIENT;

	// Tequila comment: Fast move case
	if(ent->s.pos.trDuration<1) {
		// Tequila comment: As trDuration is used later in a division, we need to avoid that case now
		// With null trDuration,
		// the calculated rocks bounding box becomes infinite and the engine think for a short time
		// any entity is riding that mover but not the world entity... In rare case, I found it
		// can also stuck every map entities after func_door are used.
		// The desired effect with very very big speed is to have instant move, so any not null duration
		// lower than a frame duration should be sufficient.
		// Afaik, the negative case don't have to be supported.
		ent->s.pos.trDuration=1;

		// Tequila comment: Don't send entity to clients so it becomes really invisible
		ent->r.svFlags |= SVF_NOCLIENT;
	}

	// looping sound
	ent->s.loopSound = next->soundLoop;

	if ( rules->negativeWaitStops && next->wait < 0 && ( !starting || rules->waitAtStart ) ) {
		// parked at this corner for good
		ent->s.loopSound = 0;
		Q3_SetMoverState( ent, MOVER_POS1, start );
		return;
	}
	waitMs = next->wait ? (int)( next->wait * 1000 ) : rules->defaultWaitMs;
	if ( waitMs < 0 || ( starting && !rules->waitAtStart ) ) {
		waitMs = 0;
	}

	// start it going
	Q3_SetMoverState( ent, MOVER_1TO2, start );

	// if there is a wait at this corner, don't start moving yet: the leg begins when the wait ends
	if ( waitMs ) {
		ent->s.pos.trTime = start + waitMs;
		ent->s.pos.trType = TR_STATIONARY;
		ent->nextthink = start + waitMs;
		ent->think = Q3_Think_BeginMoving;
	}

	// Q3_SetMoverState evaluated the leg at level.time, which can be past the corner: keep the train at the corner so the next
	// frame pushes it through that travel (riders are carried, obstacles block)
	VectorCopy( ent->pos1, ent->r.currentOrigin );
	trap_LinkEntity( ent );

	Com_Log( SEV_DEBUG, LOG_CH(ch_game), "train %d leg start=%d duration=%d\n", ent->s.number, ent->s.pos.trTime,
		ent->s.pos.trDuration );
}

/*
===============
Q3_Reached_Train
===============
*/
void Q3_Reached_Train( gentity_t *ent ) {
	G_TrainAdvance( ent, &q3TrainRules );
}

/*
===============
G_TrainLinkCorners

Link all the corners together
===============
*/
qboolean G_TrainLinkCorners( gentity_t *ent ) {
	gentity_t		*path, *next, *start;

	ent->nextTrain = G_Find( NULL, FOFS(targetname), ent->target );
	if ( !ent->nextTrain ) {
		Com_Log( SEV_INFO, LOG_CH(ch_game), "func_train at %s with an unfound target\n",
			vtos(ent->r.absmin) );
		return qfalse;
	}

	/* Stop at a corner that is already linked, not only at the first one: a Quake 1
	   path may loop back to a middle corner (e1m2 t62 -> t63 -> t64 -> t66 -> t64,
	   e1m3 t72 -> t73 -> t77 -> t73), and waiting for the first corner there never
	   ends - the game module spun inside this loop on the trains' setup think and
	   e1m2/e1m3 never finished loading.  Each pass links one more corner, so the
	   walk ends; a path that returns to its first corner stops there as before. */
	start = NULL;
	for ( path = ent->nextTrain ; path != start && !path->nextTrain ; path = next ) {
		if ( !start ) {
			start = path;
		}

		if ( !path->target ) {
			Com_Log( SEV_INFO, LOG_CH(ch_game), "Train corner at %s without a target\n",
				vtos(path->s.origin) );
			return qfalse;
		}

		// find a path_corner among the targets (q1_path_corner too)
		// there may also be other targets that get fired when the corner
		// is reached
		next = NULL;
		do {
			next = G_Find( next, FOFS(targetname), path->target );
			if ( !next ) {
				Com_Log( SEV_INFO, LOG_CH(ch_game), "Train corner at %s without a target path_corner\n",
					vtos(path->s.origin) );
				return qfalse;
			}
		} while ( !G_ClassnameIs( next, "path_corner" ) );

		path->nextTrain = next;
	}
	return qtrue;
}

/*
===============
Q3_Think_SetupTrainTargets

Link all the corners together, then start the train moving from the first corner
===============
*/
void Q3_Think_SetupTrainTargets( gentity_t *ent ) {
	if ( G_TrainLinkCorners( ent ) ) {
		Q3_Reached_Train( ent );
	}
}



/*QUAKED path_corner (.5 .3 0) (-8 -8 -8) (8 8 8)
Train path corners.
Target: next path corner and other targets to fire
"speed" speed to move to the next corner
"wait" seconds to wait before behining move to next corner
*/
void SP_q3_path_corner( gentity_t *self ) {
	if ( !self->targetname ) {
		Com_Log( SEV_INFO, LOG_CH(ch_game), "path_corner with no targetname at %s\n", vtos(self->s.origin));
		G_FreeEntity( self );
		return;
	}
	// path corners don't need to be linked in
}



/*QUAKED func_train (0 .5 .8) ? START_ON TOGGLE BLOCK_STOPS
A train is a mover that moves between path_corner target points.
Trains MUST HAVE AN ORIGIN BRUSH.
The train spawns at the first target it is pointing at.
"model2"	.md3 model to also draw
"speed"		default 100
"dmg"		default	2
"noise"		looping sound to play when the train is in motion
"target"	next path corner
"color"		constantLight color
"light"		constantLight radius
*/
void SP_q3_func_train (gentity_t *self) {
	VectorClear (self->s.angles);

	if (self->spawnflags & TRAIN_BLOCK_STOPS) {
		self->damage = 0;
	} else {
		if (!self->damage) {
			self->damage = 2;
		}
	}

	if ( !self->speed ) {
		self->speed = 100;
	}

	if ( !self->target ) {
		Com_Log( SEV_INFO, LOG_CH(ch_game), "func_train without a target at %s\n", vtos(self->r.absmin));
		G_FreeEntity( self );
		return;
	}

	trap_SetBrushModel( self, self->model );
	Q3_InitMover( self );

	self->reached = Q3_Reached_Train;

	// start trains on the second frame, to make sure their targets have had
	// a chance to spawn
	self->nextthink = level.time + FRAMETIME;
	self->think = Q3_Think_SetupTrainTargets;
}

/*
===============================================================================

STATIC

===============================================================================
*/


/*QUAKED func_static (0 .5 .8) ?
A bmodel that just sits there, doing nothing.  Can be used for conditional walls and models.
"model2"	.md3 model to also draw
"color"		constantLight color
"light"		constantLight radius
*/
void SP_q3_func_static( gentity_t *ent ) {
	trap_SetBrushModel( ent, ent->model );
	Q3_InitMover( ent );
	VectorCopy( ent->s.origin, ent->s.pos.trBase );
	VectorCopy( ent->s.origin, ent->r.currentOrigin );
}


/*
===============================================================================

BREAKABLE

===============================================================================
*/

// number of debris chunks a breakable sprays when it has no explicit "count"
#define BREAKABLE_DEFAULT_DEBRIS	8

/*
=================
func_breakable_die

Brush shattered: spray debris + sound toward clients, deal optional radius
splash, fire targets, then remove. Generalizes the q1_misc_explobox barrel
death (g_misc_q1.c) from a point-barrel to a BSP brush — same shape (splash via
G_RadiusDamage, explosion temp-entity, G_UseTargets, G_FreeEntity), plus a debris
event so cgame spawns the fragment chunks.
=================
*/
static void func_breakable_die( gentity_t *self, gentity_t *inflictor, gentity_t *attacker,
                                int damage, int mod ) {
	gentity_t	*te;
	vec3_t		center;
	int			count;
	int			sound;

	// effects fire from the brush's world-space bounding-box center. Use absmin/
	// absmax (absolute, origin-folded by trap_LinkEntity) not mins/maxs (which are
	// the brush-model-local bounds) — a brush whose origin differs from its
	// geometry would otherwise spray debris at the wrong spot. Same midpoint
	// G_RadiusDamage itself uses for a target (g_combat.c).
	VectorAdd( self->r.absmin, self->r.absmax, center );
	VectorScale( center, 0.5f, center );

	// stop taking damage and fire whatever the brush targets before it goes away
	self->takedamage = qfalse;
	G_UseTargets( self, attacker );

	// snapshot the fields needed after the entity is freed
	count = ( self->count > 0 ) ? self->count : BREAKABLE_DEFAULT_DEBRIS;
	sound = self->soundPos2;

	// optional radius splash (map "dmg"/"radius" keys); reuses the rocket-splash
	// MOD like q1_misc_explobox rather than introducing a new means-of-death
	if ( self->damage > 0 ) {
		G_RadiusDamage( center, self, (float)self->damage, (float)self->splashRadius,
		                self, MOD_ROCKET_SPLASH, qfalse );
	}

	G_FreeEntity( self );

	// debris chunks (cgame spawns them via CG_LaunchGib); count rides eventParm
	te = G_TempEntity( center, EV_EMIT_DEBRIS );
	te->s.eventParm = count;

	// break sound, if the mapper set one (reuses the generic sound event)
	if ( sound ) {
		te = G_TempEntity( center, EV_GENERAL_SOUND );
		te->s.eventParm = sound;
	}
}

/*QUAKED func_breakable (0 .5 .8) ?
A brush that can be destroyed by damage. When its health is depleted it shatters
into debris, plays an optional sound, deals optional radius splash damage, and
fires its target(s).

"health"	damage required to break it (default 100)
"count"		number of debris chunks sprayed on break (default 8)
"dmg"		radius splash damage dealt on break (default 0 = none)
"radius"	splash damage radius (default 120, ~a rocket)
"breaksound"	sound played on break (e.g. sound/world/breakglass.wav)
"target"	entity group fired when broken
"target2"	secondary entity group fired when broken
"model2"	.md3 model to also draw
"color"		constantLight color
"light"		constantLight radius
*/
void SP_q3_func_breakable( gentity_t *ent ) {
	char	*noise;

	trap_SetBrushModel( ent, ent->model );

	ent->s.eType      = ET_MOVER;	// brush bmodels render through the mover path
	ent->s.pos.trType = TR_STATIONARY;
	VectorCopy( ent->s.origin, ent->s.pos.trBase );
	VectorCopy( ent->s.origin, ent->r.currentOrigin );
	ent->r.svFlags |= SVF_USE_CURRENT_ORIGIN;

	if ( ent->model2 ) {
		ent->s.modelindex2 = G_ModelIndex( ent->model2 );
	}

	if ( !ent->health ) {
		ent->health = 100;
	}
	ent->takedamage = qtrue;
	ent->die        = func_breakable_die;
	ent->r.contents = CONTENTS_SOLID;
	ent->clipmask   = MASK_SOLID;

	G_SpawnInt( "dmg", "0", &ent->damage );
	G_SpawnInt( "radius", "120", &ent->splashRadius );	// rocket-equivalent default

	if ( G_SpawnString( "breaksound", "", &noise ) && noise[0] ) {
		ent->soundPos2 = G_SoundIndex( noise );
	}

	trap_LinkEntity( ent );
}


/*
===============================================================================

ROTATING

===============================================================================
*/


/*QUAKED func_rotating (0 .5 .8) ? START_ON - X_AXIS Y_AXIS
You need to have an origin brush as part of this entity.  The center of that brush will be
the point around which it is rotated. It will rotate around the Z axis by default.  You can
check either the X_AXIS or Y_AXIS box to change that.

"model2"	.md3 model to also draw
"speed"		determines how fast it moves; default value is 100.
"dmg"		damage to inflict when blocked (2 default)
"color"		constantLight color
"light"		constantLight radius
*/
void SP_q3_func_rotating (gentity_t *ent) {
	if ( !ent->speed ) {
		ent->speed = 100;
	}

	// set the axis of rotation
	ent->s.apos.trType = TR_LINEAR;
	if ( ent->spawnflags & 4 ) {
		ent->s.apos.trDelta[2] = ent->speed;
	} else if ( ent->spawnflags & 8 ) {
		ent->s.apos.trDelta[0] = ent->speed;
	} else {
		ent->s.apos.trDelta[1] = ent->speed;
	}

	if (!ent->damage) {
		ent->damage = 2;
	}

	trap_SetBrushModel( ent, ent->model );
	Q3_InitMover( ent );

	VectorCopy( ent->s.origin, ent->s.pos.trBase );
	VectorCopy( ent->s.pos.trBase, ent->r.currentOrigin );
	VectorCopy( ent->s.apos.trBase, ent->r.currentAngles );

	trap_LinkEntity( ent );
}


/*
===============================================================================

BOBBING

===============================================================================
*/


/*QUAKED func_bobbing (0 .5 .8) ? X_AXIS Y_AXIS
Normally bobs on the Z axis
"model2"	.md3 model to also draw
"height"	amplitude of bob (32 default)
"speed"		seconds to complete a bob cycle (4 default)
"phase"		the 0.0 to 1.0 offset in the cycle to start at
"dmg"		damage to inflict when blocked (2 default)
"color"		constantLight color
"light"		constantLight radius
*/
void SP_q3_func_bobbing (gentity_t *ent) {
	float		height;
	float		phase;

	G_SpawnFloat( "speed", "4", &ent->speed );
	G_SpawnFloat( "height", "32", &height );
	G_SpawnInt( "dmg", "2", &ent->damage );
	G_SpawnFloat( "phase", "0", &phase );

	trap_SetBrushModel( ent, ent->model );
	Q3_InitMover( ent );

	VectorCopy( ent->s.origin, ent->s.pos.trBase );
	VectorCopy( ent->s.origin, ent->r.currentOrigin );

	ent->s.pos.trDuration = ent->speed * 1000;
	ent->s.pos.trTime = ent->s.pos.trDuration * phase;
	ent->s.pos.trType = TR_SINE;

	// set the axis of bobbing
	if ( ent->spawnflags & 1 ) {
		ent->s.pos.trDelta[0] = height;
	} else if ( ent->spawnflags & 2 ) {
		ent->s.pos.trDelta[1] = height;
	} else {
		ent->s.pos.trDelta[2] = height;
	}
}

/*
===============================================================================

PENDULUM

===============================================================================
*/


/*QUAKED func_pendulum (0 .5 .8) ?
You need to have an origin brush as part of this entity.
Pendulums always swing north / south on unrotated models.  Add an angles field to the model to allow rotation in other directions.
Pendulum frequency is a physical constant based on the length of the beam and gravity.
"model2"	.md3 model to also draw
"speed"		the number of degrees each way the pendulum swings, (30 default)
"phase"		the 0.0 to 1.0 offset in the cycle to start at
"dmg"		damage to inflict when blocked (2 default)
"color"		constantLight color
"light"		constantLight radius
*/
void SP_q3_func_pendulum(gentity_t *ent) {
	float		freq;
	float		length;
	float		phase;
	float		speed;

	G_SpawnFloat( "speed", "30", &speed );
	G_SpawnInt( "dmg", "2", &ent->damage );
	G_SpawnFloat( "phase", "0", &phase );

	trap_SetBrushModel( ent, ent->model );

	// find pendulum length
	length = fabs( ent->r.mins[2] );
	if ( length < 8 ) {
		length = 8;
	}

	freq = 1 / ( M_PI * 2 ) * sqrt( g_envGravity.value / ( 3 * length ) );

	ent->s.pos.trDuration = ( 1000 / freq );

	Q3_InitMover( ent );

	VectorCopy( ent->s.origin, ent->s.pos.trBase );
	VectorCopy( ent->s.origin, ent->r.currentOrigin );

	VectorCopy( ent->s.angles, ent->s.apos.trBase );

	ent->s.apos.trDuration = 1000 / freq;
	ent->s.apos.trTime = ent->s.apos.trDuration * phase;
	ent->s.apos.trType = TR_SINE;
	ent->s.apos.trDelta[2] = speed;
}

// ── savegame callback registry — TIER 2 file-local sub-list ──────────────────
// func_breakable_die is the one file-static callback here; the mover callbacks in
// this file (Q3_ReturnToPos1, Q3_Use_BinaryMover, Q3_Reached_Train, …) have
// external linkage and live in the central SG_CALLBACK_LIST instead. Name list
// single-sourced in g_save_localcbs.h (SG_LOCAL_CB_g_mover_q3). See g_save_funcs.h.
#include "g_save_funcs.h"
#include "g_save_localcbs.h"

SG_DEFINE_LOCAL_REGISTRY( SG_LOCAL_CB_g_mover_q3, SG_Register_g_mover_q3 )
