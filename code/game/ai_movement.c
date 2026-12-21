// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
===========================================================================
ai_movement.c — Bot movement system

Five integrated components for bots operating under modern physics:

  1. BotPredictTrajectory  — forward Euler simulation of PM_AirMove
  2. BotAirSteer           — in-flight correction via air-control steering
  3. (Strafe jump)         — BotStrafeJumpCheck/Perform in ai_dmq3.c
  4. BotDoubleJumpThink    — coordinated two-jump sequence (pm_jump_z)
  5. BotWallJumpThink      — wall detection + jump-off (pm_walljumps)

BotMovementThink() is the master controller; it replaces the bare
BotStrafeJumpCheck() call in ai_dmnet.c.
===========================================================================
*/
#include "g_local.h"
#include "../botlib/botlib.h"
#include "../botlib/be_aas.h"
#include "../botlib/aasfile.h"
#include "../botlib/be_ea.h"
#include "../botlib/be_ai_char.h"
#include "../botlib/be_ai_chat.h"
#include "../botlib/be_ai_gen.h"
#include "../botlib/be_ai_goal.h"
#include "../botlib/be_ai_move.h"
#include "../botlib/be_ai_weap.h"
#include "ai_main.h"
#include "ai_movement.h"
#include "ai_dmq3.h"
#include "wired/bots/g_bot_motionsim.h"
#include "../qcommon/q_feats.h"
#if FEAT_RECAST_NAVMESH
qboolean BotNav_InOmcTransit( int clientNum );   /* g_bot_nav.c */
#endif
LOG_DECLARE_CHANNEL( ch_botai, "botlib.ai" );

/*
 * Modern physics parameters — defined as plain globals in bg_pmove.c.
 * No extern header exists for these; declare them here.
 */
extern float pm_airAccelerate;
extern float pm_airStopAccelerate;
extern float pm_aircontrol;
extern float pm_strafeAccelerate;
extern float pm_wishSpeed;
extern float pm_jumpTimer;
extern float pm_jumpDoubleJumpZ;
extern int   pm_walljumps;


/*
===================
BotPredictTrajectory

Forward Euler simulation of air movement (PM_AirMove).
No world-geometry tracing — free-flight approximation.

Each step replicates:
  - PM_CmdScale  (ps->speed = 320, no upmove)
  - PM_Accelerate (Q2 style)
  - PM_Aircontrol (pure forward / backward only)
  - gravity integration

Landing is detected when origin[2] drops to or below startOrigin[2]
with negative z-velocity.  Callers may do a single downward trace from
result.origin to find the actual ground contact point.
===================
*/
bot_trajectory_t BotPredictTrajectory( const vec3_t startOrigin,
                                        const vec3_t startVelocity,
                                        const vec3_t wishdir,
                                        float        forwardmove,
                                        float        rightmove,
                                        float        gravity )
{
	bot_trajectory_t result;
	vec3_t  origin, velocity;
	float   dt;
	int     step, i;

	VectorCopy( startOrigin,   origin );
	VectorCopy( startVelocity, velocity );
	VectorCopy( startOrigin,   result.origin );
	VectorCopy( startVelocity, result.velocity );
	result.time   = 0.0f;
	result.landed = qfalse;

	dt = TRAJ_STEP_MS / 1000.0f;   /* 0.008 s at 125 Hz */

	for ( step = 0; step < TRAJ_MAX_STEPS; step++ ) {
		float fmax = fabsf( forwardmove );
		if ( fabsf( rightmove ) > fmax ) fmax = fabsf( rightmove );

		if ( fmax > 0.5f ) {
			vec3_t  wishvel, wdir, rightdir;
			float   total, scale, wishspeedRaw, wishspeed, accel;
			float   currentspeed, addspeed, accelspeed;
			qboolean pureForward, pureStrafe;

			/* Right vector: 90° CW from wishdir in XY plane */
			rightdir[0] = -wishdir[1];
			rightdir[1] =  wishdir[0];
			rightdir[2] =  0.0f;

			/* Build wishvel = forward*fmove + right*smove (PM_AirMove) */
			wishvel[0] = wishdir[0]*forwardmove + rightdir[0]*rightmove;
			wishvel[1] = wishdir[1]*forwardmove + rightdir[1]*rightmove;
			wishvel[2] = 0.0f;

			/* PM_CmdScale equivalent — ps->speed assumed 320 */
			total = sqrtf( forwardmove*forwardmove + rightmove*rightmove );
			scale = 320.0f * fmax / ( 127.0f * total );

			VectorCopy( wishvel, wdir );
			wishspeedRaw = VectorNormalize( wdir );
			wishspeed    = wishspeedRaw * scale;

			pureStrafe  = ( fabsf(rightmove) > 0.5f && fabsf(forwardmove) < 0.5f );
			pureForward = ( fabsf(rightmove) < 0.5f );

			if ( pureStrafe ) {
				/* movementDir 2 or 6: cap to pm_wishspeed, use strafeaccel */
				if ( wishspeed > pm_wishSpeed ) wishspeed = pm_wishSpeed;
				accel = pm_strafeAccelerate;
			} else {
				accel = ( DotProduct( velocity, wdir ) < 0.0f )
				        ? pm_airStopAccelerate : pm_airAccelerate;
			}

			/* PM_Accelerate (Q2 style) */
			currentspeed = DotProduct( velocity, wdir );
			addspeed = wishspeed - currentspeed;
			if ( addspeed > 0.0f ) {
				accelspeed = accel * dt * wishspeed;
				if ( accelspeed > addspeed ) accelspeed = addspeed;
				for ( i = 0; i < 3; i++ )
					velocity[i] += accelspeed * wdir[i];
			}

			/* PM_Aircontrol — only for pure forward / backward input */
			if ( pureForward && pm_aircontrol > 0.0f && wishspeedRaw > 0.0f ) {
				float zspeed, speed, dot, k;
				zspeed = velocity[2];
				velocity[2] = 0.0f;
				speed = VectorNormalize( velocity );
				if ( speed > 0.0f ) {
					dot = DotProduct( velocity, wdir );
					k   = 32.0f * pm_aircontrol * dot * dot * dt;
					if ( dot > 0.0f ) {
						for ( i = 0; i < 2; i++ )
							velocity[i] = velocity[i] * speed + wdir[i] * k;
						VectorNormalize( velocity );
					}
					for ( i = 0; i < 2; i++ ) velocity[i] *= speed;
				}
				velocity[2] = zspeed;
			}
		}

		/* Gravity */
		velocity[2] -= gravity * dt;

		/* Integrate position */
		for ( i = 0; i < 3; i++ ) origin[i] += velocity[i] * dt;

		result.time += (float)TRAJ_STEP_MS;

		/* Approximate landing: descended below start height */
		if ( velocity[2] < 0.0f && origin[2] <= startOrigin[2] ) {
			result.landed = qtrue;
			break;
		}
	}

	VectorCopy( origin,   result.origin );
	VectorCopy( velocity, result.velocity );
	return result;
}


/*
===================
BotAirSteer

While airborne, continuously corrects trajectory toward the current
navigation goal.

Strategy: predict the coast trajectory (zero input) to find where the
bot will land, compare with goal, steer by facing the correction
direction and pressing forward. pm_aircontrol = 150 redirects velocity
toward the facing direction with pure forward input — far more effective
than mixing forwardmove + rightmove (which would trigger strafe mode
instead of air-control mode).

Skipped when the bot has a recently visible enemy (combat aim takes
priority) and when predicted landing is close enough (< 24 units error).

Skipped as well when the nav gave a move direction this think: that move
already steers along the route, and this routine aims at the goal in a
straight line, through walls if need be.  Its forward press overrode the
route's forwardmove (rightmove stayed the nav's), so the bot pushed toward
the goal while the route turned elsewhere.  Measured on arena1 before this
change: 36-148 airborne frames per 3-bot run had forwardmove forced to 127
against the nav's command, and those frames were the whole of the
intent->cmd gap (96.6-98.0 %, 99.0-99.9 % without them).  The prediction
reads bs->velocity, which is never written, so the "landing point" is the
bot's own position and the routine fired on every airborne think with a
goal within 600u.  It still runs when the nav has no direction (a gap
between path segments, a transition), its original case.
===================
*/
void BotAirSteer( bot_state_t *bs, const bot_moveresult_t *moveresult )
{
	bot_goal_t       goal;
	bot_trajectory_t coast;
	vec3_t           corrDir, corrAngles;
	float            errorDist;

	if ( bs->cur_ps.groundEntityNum != ENTITYNUM_NONE )
		return; /* on ground */

	if ( moveresult &&
	     moveresult->movedir[0] * moveresult->movedir[0] +
	     moveresult->movedir[1] * moveresult->movedir[1] > 0.01f )
		return; /* the nav is steering along the route */

	/* Skip during active combat — don't fight aim system */
	if ( bs->enemy >= 0 && bs->enemyvisible_time > bs->ltime - 1.0f )
		return;

#if FEAT_RECAST_NAVMESH
	/* An off-mesh link in progress owns the move.  Its per-mode actuation
	   (BotNav_MoveToGoal: WALK-rise jump, CLIMB, FALL, RIDE) steers toward the
	   LINK'S destination; this routine steers toward the top of the goal stack —
	   the long-term item/exit goal, which is usually somewhere else.  Measured on
	   e1m1's northbound WALK link (342,491,57)->(342,658,75): the WALK-rise jump
	   fired correctly (toLip 13, vh 320), then this routine faced the bot at the
	   long-term item 221 at (688,480,95) and pressed forward for the whole flight;
	   the bot drifted east from (336,511) to (448,585) and dropped into the pit at
	   z 24 instead of landing on the link's dest. */
	if ( BotNav_InOmcTransit( bs->client ) )
		return;
#endif

	/* Where will we land with current velocity and no further input? */
	coast = BotPredictTrajectory( bs->origin, bs->velocity,
	                               vec3_origin, 0.0f, 0.0f, 800.0f );

	if ( !trap_BotGetTopGoal( bs->gs, &goal ) )
		return;

	/* Horizontal error: predicted landing → goal */
	VectorSubtract( goal.origin, coast.origin, corrDir );
	corrDir[2] = 0.0f;
	errorDist  = VectorLength( corrDir );

	if ( errorDist < 24.0f )
		return; /* within tolerance */

	if ( errorDist > 600.0f )
		return; /* goal is too far away to be the landing target */

	VectorNormalize( corrDir );
	vectoangles( corrDir, corrAngles );
	bs->ideal_viewangles[YAW] = corrAngles[YAW];

	/* Full forward input — air control steers velocity toward facing dir */
	trap_EA_MoveForward( bs->client );
}


/*
===================
BotShouldDoubleJump

Returns qtrue if the bot's top goal is between 100-200 units above and
within 400 horizontal units — the window where double-jump adds height
that a normal jump cannot reach but which AAS considers unreachable.
===================
*/
qboolean BotShouldDoubleJump( bot_state_t *bs )
{
	bot_goal_t goal;
	vec3_t     diff;
	float      heightNeeded, horizDist;

	if ( pm_jumpDoubleJumpZ <= 0.0f ) return qfalse;
	if ( bs->cur_ps.groundEntityNum == ENTITYNUM_NONE ) return qfalse;

	if ( !trap_BotGetTopGoal( bs->gs, &goal ) ) return qfalse;

	VectorSubtract( goal.origin, bs->origin, diff );
	heightNeeded = diff[2];
	diff[2] = 0.0f;
	horizDist = VectorLength( diff );

	/* The window comes from the pmove rules, not from Q3 figures.  A jump rises
	   JUMP_VELOCITY^2 / 2g (45.6u at g 800); the double-jump bonus applies only to
	   a jump made within pm_jumpTimer ms of the previous one, giving
	   (JUMP_VELOCITY + pm_jumpDoubleJumpZ)^2 / 2g (85.6u).  The old 100-200u window
	   (112/213u model) only picked goals no jump can reach (arena1: a goal 143u up
	   -- a dropped weapon's in-flight origin -- started a 6.5 s wall-kick loop with
	   a plain hop).  From flat ground the first hop
	   lasts 2 JUMP_VELOCITY / g (675 ms), longer than pm_jumpTimer (400), so the
	   second jump can never get the bonus there: no attempt then. */
	{
		const float g      = bs->cur_ps.gravity > 0 ? (float)bs->cur_ps.gravity : 800.0f;
		const float vSingle = (float)JUMP_VELOCITY;
		const float vDouble = (float)JUMP_VELOCITY + pm_jumpDoubleJumpZ;
		const float hopMs   = 2.0f * vSingle / g * 1000.0f;
		if ( hopMs > pm_jumpTimer ) return qfalse;
		if ( heightNeeded <= vSingle * vSingle / ( 2.0f * g ) ||
		     heightNeeded >  vDouble * vDouble / ( 2.0f * g ) ) return qfalse;
	}
	if ( horizDist > 400.0f ) return qfalse;

	return qtrue;
}


/*
===================
BotDoubleJumpThink

Coordinates the two-jump sequence for targets 100-200 units above.

Phase 1 (on ground, no prior jump): issue first jump.
Phase 2 (airborne): wait for landing.
Phase 3 (on ground, STAT_JUMPTIME > 0): issue second jump — bg_pmove
         detects the open window and adds +pm_jumpDoubleJumpZ to velocity.

If STAT_JUMPTIME expires before the second jump is issued, the sequence
aborts cleanly; the bot reverts to normal navigation next frame.
===================
*/
void BotDoubleJumpThink( bot_state_t *bs )
{
	qboolean onGround = ( bs->cur_ps.groundEntityNum != ENTITYNUM_NONE );

	if ( !bs->doublejump.wantDoubleJump ) {
		if ( BotShouldDoubleJump( bs ) )
			bs->doublejump.wantDoubleJump = qtrue;
		else
			return;
	}

	/* Phase 1: issue first jump */
	if ( !bs->doublejump.firstJumpDone ) {
		if ( onGround ) {
			trap_EA_Jump( bs->client );
			bs->doublejump.firstJumpDone = qtrue;
#if FEAT_WIREDNET_OBSERVER
			trap_WiredNet_EmitBotEvent( bs->entitynum, "doublejump_start",
			                            1, 0, bs->origin );
#endif
		}
		return;
	}

	/* Phase 2: airborne — wait */
	if ( !onGround )
		return;

	/* Phase 3: landed — check window */
	if ( bs->cur_ps.stats[STAT_JUMPTIME] > 0 ) {
		trap_EA_Jump( bs->client );
#if FEAT_WIREDNET_OBSERVER
		trap_WiredNet_EmitBotEvent( bs->entitynum, "doublejump_second",
		                            1, (int)pm_jumpDoubleJumpZ, bs->origin );
#endif
	}
	/* Window expired or second jump issued — always reset */
	bs->doublejump.wantDoubleJump = qfalse;
	bs->doublejump.firstJumpDone  = qfalse;
	bs->doublejump.landTime       = 0;
}


/*
===================
BotFindWallJumpOpportunity

Scans 8 horizontal directions at 40-unit distance for solid walls.
On a hit, records the wall normal and point, sets wantWallJump = qtrue.

Called when airborne with a high target above.  bg_pmove's
PM_CheckWallJump does its own 1-unit forward trace; the bot just needs
to face toward the wall and press jump — the physics engine triggers
the wall jump automatically.
===================
*/
qboolean BotFindWallJumpOpportunity( bot_state_t *bs )
{
	bot_goal_t goal;
	trace_t    trace;
	vec3_t     testEnd, dir, toGoal;
	float      heightNeeded;
	int        i;

	if ( !pm_walljumps )                                       return qfalse;
	if ( bs->cur_ps.groundEntityNum != ENTITYNUM_NONE )          return qfalse;
	if ( bs->cur_ps.stats[STAT_WALLJUMPS] >= MAX_WALLJUMPS )     return qfalse;

	if ( bs->walljump.needGround )                               return qfalse;

	if ( !trap_BotGetTopGoal( bs->gs, &goal ) )                  return qfalse;
	heightNeeded = goal.origin[2] - bs->origin[2];
	if ( heightNeeded < 50.0f )                                  return qfalse;

	/* Out of reach: a jump with the wall kick added at takeoff rises at most
	   (JUMP_VELOCITY + WALLJUMP_BOOST)^2 / 2g (100u at g 800), and only once per
	   airtime (MAX_WALLJUMPS).  arena1: a goal 143u up (the frozen in-flight
	   origin of a dropped weapon) kept a bot kicking off a wall for 6.5 s. */
	{
		const float g = bs->cur_ps.gravity > 0 ? (float)bs->cur_ps.gravity : 800.0f;
		const float v = (float)( JUMP_VELOCITY + WALLJUMP_BOOST );
		if ( heightNeeded > v * v / ( 2.0f * g ) )               return qfalse;
	}
	VectorSubtract( goal.origin, bs->origin, toGoal );
	toGoal[2] = 0.0f;
	if ( VectorNormalize( toGoal ) < 1.0f )                      return qfalse;

	/* Don't wall-jump when falling too fast */
	if ( bs->cur_ps.velocity[2] < WALLJUMP_BOOST * -2 )         return qfalse;

	for ( i = 0; i < 8; i++ ) {
		float angle = i * 45.0f * ( M_PI / 180.0f );
		dir[0] = cosf( angle );
		dir[1] = sinf( angle );
		dir[2] = 0.0f;

		VectorMA( bs->origin, 40.0f, dir, testEnd );
		trap_Trace( &trace, bs->origin, NULL, NULL, testEnd,
		            bs->entitynum, MASK_PLAYERSOLID );

		if ( trace.fraction < 1.0f &&
		     ( trace.contents & (CONTENTS_SOLID | CONTENTS_PLAYERCLIP) ) &&
		     !( trace.surfaceFlags & SURF_SKY ) &&
		     /* The wall must stand between the bot and its goal: the kick goes
		        toward the facing (into the wall) and up, so a wall on the far
		        side pushes the bot away from the goal.  The arena1 bot above
		        faced yaw 180 with its goal at -45. */
		     -( trace.plane.normal[0] * toGoal[0] + trace.plane.normal[1] * toGoal[1] ) >= 0.5f )
		{
			VectorCopy( trace.plane.normal, bs->walljump.wallNormal );
			VectorCopy( trace.endpos,       bs->walljump.wallPoint  );
			bs->walljump.wantWallJump = qtrue;
			bs->walljump.latchTime    = level.time;
			if ( trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 )
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d WALLJUMP latch n=(%.2f %.2f) dz=%.0f\n",
					bs->client, trace.plane.normal[0], trace.plane.normal[1], heightNeeded );
			return qtrue;
		}
	}

	return qfalse;
}


/*
===================
BotWallJumpThink

Faces the detected wall (opposite of wall normal) and presses forward
+ jump.  bg_pmove's PM_CheckWallJump traces 1 unit forward from origin
using the player's actual facing direction; once the bot is close
enough and facing the wall, the wall jump fires automatically.

Clears wantWallJump if the bot lands without wall-jumping.
===================
*/
void BotWallJumpThink( bot_state_t *bs )
{
	vec3_t toWall, wallAngles;

	if ( !bs->walljump.wantWallJump ) return;

	if ( bs->cur_ps.groundEntityNum != ENTITYNUM_NONE ) {
		/* Landed before wall jump executed */
		bs->walljump.wantWallJump = qfalse;
		return;
	}

	/* The attempt ends once the kick has happened or after 300 ms (half a flat
	   hop), without waiting for a think to see the ground: this routine holds
	   jump, and the held jump relaunches the bot on its landing tick, so with
	   thinks 100 ms apart no think ever saw it grounded.  arena1 at sv_fps 10:
	   one bot stayed airborne 6.5 s, kicking off the same wall every hop.  No
	   new attempt until a grounded think (needGround). */
	if ( bs->cur_ps.stats[STAT_WALLJUMPS] >= MAX_WALLJUMPS ||
	     level.time - bs->walljump.latchTime > 300 ) {
		if ( trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 )
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d WALLJUMP clear %s after %d ms\n",
				bs->client, bs->cur_ps.stats[STAT_WALLJUMPS] >= MAX_WALLJUMPS ? "kicked" : "timeout",
				level.time - bs->walljump.latchTime );
		bs->walljump.wantWallJump = qfalse;
		bs->walljump.needGround   = qtrue;
		return;
	}

	/* Face toward the wall: negate the outward normal */
	VectorNegate( bs->walljump.wallNormal, toWall );
	toWall[2] = 0.0f;
	if ( VectorLength( toWall ) < 0.01f ) {
		bs->walljump.wantWallJump = qfalse;
		return;
	}
	VectorNormalize( toWall );
	vectoangles( toWall, wallAngles );
	bs->ideal_viewangles[YAW] = wallAngles[YAW];

	/* Move toward wall + hold jump — PM_WallJump triggers on 1-unit trace hit */
	trap_EA_MoveForward( bs->client );
	trap_EA_Jump( bs->client );

#if FEAT_WIREDNET_OBSERVER
	trap_WiredNet_EmitBotEvent( bs->entitynum, "walljump",
	                             1, 0, bs->origin );
#endif
}


/*
===================
BotMovementThink

Master movement controller.  Called after trap_BotMoveToGoal has issued
its normal navigation EA commands.  Overrides or supplements those
commands based on movement priority.

Replaces the bare BotStrafeJumpCheck() call in ai_dmnet.c so that all
movement goes through a single coordination point.

Priority (highest first):
  1. Active wall jump: wantWallJump already set from last frame
  2. New wall jump opportunity: airborne + high target + wall nearby
  3. Strafe jump: BotStrafeJumpCheck() decides, BotStrafeJumpPerform() acts
  4. Double jump: target 100-200 units above + double-jump window
  5. Air steering: general in-flight trajectory correction
===================
*/
void BotMovementThink( bot_state_t *bs, bot_moveresult_t *moveresult )
{
	qboolean airborne = ( bs->cur_ps.groundEntityNum == ENTITYNUM_NONE );

	/* Reset wall-jump attempt on landing */
	if ( !airborne ) {
		bs->walljump.wantWallJump = qfalse;
		bs->walljump.needGround   = qfalse;
	}

	/* ── Edge-detection: grounded + moving toward void ──────────────── *
	 * Phase A: if currently in a back-off window (set by a previous      *
	 * detection), keep backing up and let the AAS try a different path.  *
	 * Phase B: probe 4 frames ahead; if nothing solid within 600 units   *
	 * below the probe point, start the back-off window and back up.      *
	 * 600 units catches all Q3 maps including deep void shafts.          */
	if ( !airborne ) {
		VectorCopy( bs->origin, bs->last_ground_pos );  /* keep last safe position current */

		/* persistent void-ledge check: if within 200 units of a previously fatal position, back off */
		{
			int vi;
			for ( vi = 0; vi < bs->num_void_spots; vi++ ) {
				vec3_t diff;
				VectorSubtract( bs->origin, bs->void_spots[vi], diff );
				diff[2] = 0.0f;  /* horizontal distance only */
				if ( VectorLengthSquared( diff ) < (200.0f * 200.0f) ) {
					bs->edge_block_until = FloatTime() + 0.8f;
					trap_BotResetAvoidReach( bs->ms );
					trap_EA_ResetInput( bs->client );
					trap_EA_MoveBack( bs->client );
					return;
				}
			}
		}

		if ( FloatTime() < bs->edge_block_until ) {
			/* Still in back-off window: cancel forward movement, back up */
			trap_EA_ResetInput( bs->client );
			trap_EA_MoveBack( bs->client );
			return;
		}

		{
			vec3_t      hvel, probeEnd, downEnd;
			float       hspeed;
			bsp_trace_t tr;
			vec3_t      mins = {-15, -15, -24}, maxs = {15, 15, 32};

			hvel[0] = bs->velocity[0];
			hvel[1] = bs->velocity[1];
			hvel[2] = 0.0f;
			hspeed  = VectorLength( hvel );

			if ( hspeed > 10.0f ) {
				float  dt    = bs->thinktime > 0.001f ? bs->thinktime : 0.05f;
				float  probe = hspeed * dt * 8.0f;   /* 8-frame lookahead */
				vec3_t fwd;
				if ( probe < 96.0f ) probe = 96.0f;  /* minimum 96 units */

				VectorCopy( hvel, fwd );
				VectorNormalize( fwd );
				VectorMA( bs->origin, probe, fwd, probeEnd );
				VectorCopy( probeEnd, downEnd );
				downEnd[2] -= 600.0f;   /* deep enough for all Q3 map voids */

				BotAI_Trace( &tr, probeEnd, mins, maxs, downEnd,
				             bs->entitynum, CONTENTS_SOLID | CONTENTS_PLAYERCLIP );

				if ( tr.fraction >= 1.0f ) {
					/* Void ahead — back off for 0.8s and try a different path */
					bs->edge_block_until = FloatTime() + 0.8f;
					trap_BotResetAvoidReach( bs->ms );
					trap_EA_ResetInput( bs->client );
					trap_EA_MoveBack( bs->client );
					return;
				}
			}
		}
	}

	/* ── Airborne void check ────────────────────────────────────────── *
	 * Applies ONLY to random combat jumps (traveltype WALK/CROUCH/0).   *
	 * AAS-directed jumps (BARRIERJUMP, JUMP, WALKOFFLEDGE, STRAFEJUMP,  *
	 * JUMPPAD, etc.) are skipped — they have a computed landing target.  *
	 * Runs on both ascending and descending arcs so steering starts at   *
	 * the beginning of the jump, maximising correction time.            */
	if ( airborne ) {
		int tt = moveresult->traveltype & TRAVELTYPE_MASK;
		if ( tt < TRAVEL_BARRIERJUMP ) {   /* 0/INVALID/WALK/CROUCH only */
			vec3_t      hvel, probeEnd, downEnd;
			float       hspeed;
			bsp_trace_t tr;
			vec3_t      mins = {-15, -15, -24}, maxs = {15, 15, 32};

			hvel[0] = bs->velocity[0];
			hvel[1] = bs->velocity[1];
			hvel[2] = 0.0f;
			hspeed  = VectorLength( hvel );

			if ( hspeed > 50.0f ) {
				float  dt    = bs->thinktime > 0.001f ? bs->thinktime : 0.05f;
				float  probe = hspeed * dt * 6.0f;
				vec3_t fwd;
				if ( probe < 64.0f ) probe = 64.0f;

				VectorCopy( hvel, fwd );
				VectorNormalize( fwd );
				VectorMA( bs->origin, probe, fwd, probeEnd );
				VectorCopy( probeEnd, downEnd );
				downEnd[2] -= 800.0f;

				BotAI_Trace( &tr, probeEnd, mins, maxs, downEnd,
				             bs->entitynum, CONTENTS_SOLID | CONTENTS_PLAYERCLIP );

				if ( tr.fraction >= 1.0f ) {
					/* Void ahead during a combat jump.
					 * The bot is still facing toward the void, so MoveBack
					 * immediately activates PM_Aircontrol in the reverse direction,
					 * pushing velocity away from void without waiting for a turn. */
					trap_EA_ResetInput( bs->client );
					trap_EA_MoveBack( bs->client );
					return;
				}
			}
		}
	}

	/* Priority 1 & 2: wall jump */
	if ( airborne ) {
		if ( bs->walljump.wantWallJump ) {
			BotWallJumpThink( bs );
			return;
		}
		if ( BotFindWallJumpOpportunity( bs ) ) {
			BotWallJumpThink( bs );
			return;
		}
	}

	/* Priority 3: strafe jump — uses existing ai_dmq3.c implementation
	   which already accounts for air control angle geometry.     */
	{
		bot_strafejump_t sj;
		if ( G_BotMotionSim_SjHeld( bs, level.time ) ) {
			/* The planner replaced this launch with arm W (walk, the controller
			   unasked until W's landing): the think runs as one without a
			   strafe-jump, so the nav view target and the later priorities run. */
			bs->strafejump_active = qfalse;
		} else {
			BotStrafeJumpCheck( bs, moveresult, &sj );
			BotStrafeJumpPerform( bs, &sj );
		}
	}
	if ( bs->strafejump_active ) {
		/* Double jump can chain with the first landing of a strafe run */
		if ( bs->doublejump.wantDoubleJump )
			BotDoubleJumpThink( bs );
		return;
	}

	/* Priority 4: double jump for high targets */
	if ( bs->doublejump.wantDoubleJump || BotShouldDoubleJump( bs ) ) {
		BotDoubleJumpThink( bs );
		if ( airborne )
			BotAirSteer( bs, moveresult );
		return;
	}

	/* Priority 5: generic air steering (no special movement active) */
	if ( airborne )
		BotAirSteer( bs, moveresult );

	if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
		static int s_moveExitTick[MAX_CLIENTS];
		if ( ++s_moveExitTick[bs->client] % 30 == 0 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d ideal=(%.1f %.1f) wrote_ideal=0\n",
				bs->client,
				bs->ideal_viewangles[PITCH], bs->ideal_viewangles[YAW] );
		}
	}
}
