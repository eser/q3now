// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
===========================================================================
g_bot_motionsim.c — Pmove replay for bot motion planning (see the header).

Per bot, a ring holds the player state and usercmd of the last MS_RING real
Pmove calls, captured just before each call.  On every frame the commands of
the last K frames are replayed on a copy of the state recorded K frames ago,
for K = 1, 2, 4, 10, 20 (50 ms to 1 s at sv_fps 20), and the replayed origin is
compared with the actual origin now.  The inputs are the bot's real commands,
so the comparison qualifies the physics copy alone: whatever the server does to
the player outside Pmove (mover pushes, trigger pads, teleports, knockback, a
monster in the way) shows up as error, tagged so it can be told apart.

Nothing here writes game state.  Pmove keeps two file globals (pm, pml); both
are reassigned by the real Pmove that follows this call in ClientThink_real.
===========================================================================
*/

#include "../../g_local.h"
#include "botlib/botlib.h"
#include "botlib/be_aas.h"
#include "botlib/be_ai_goal.h"
#include "botlib/be_ai_move.h"
#include "../../ai_main.h"
#include "../../g_bot_nav.h"
#include "../../ai_dmq3.h"
#include "g_bot_motionsim.h"

LOG_DECLARE_CHANNEL( ch_botnav_sim, "botlib.nav.sim" );

#define MS_RING        21     /* K up to 20 needs 21 entries (the start state) */
#define MS_COST_FRAMES 100    /* cost line once every this many frames per bot */

typedef struct {
	playerState_t ps;            /* state handed to the real Pmove */
	usercmd_t     cmd;           /* command handed to the real Pmove */
	int           tracemask;
	int           pmove_fixed;
	int           pmove_msec;
	int           pmove_flags;
} msEntry_t;

typedef struct {
	msEntry_t ring[MS_RING];
	int       head;              /* index of the next write */
	int       count;             /* valid entries, <= MS_RING */
	int       costFrames;
	int       costPmoves;
	int       costTraces;
	int       costMs;
} msBot_t;

static msBot_t ms_bots[MAX_CLIENTS];

static int ms_traceCount;
static int ms_touchedEntity;

static void MS_Trace( trace_t *results, const vec3_t start, const vec3_t mins,
                      const vec3_t maxs, const vec3_t end, int passEntityNum,
                      int contentMask ) {
	ms_traceCount++;
	trap_Trace( results, start, mins, maxs, end, passEntityNum, contentMask );
}

static const msEntry_t *MS_Entry( const msBot_t *b, int back ) {
	/* back = 1 is the most recent entry */
	int idx = b->head - back;
	while ( idx < 0 ) {
		idx += MS_RING;
	}
	return &b->ring[idx];
}

/* Replays the last k recorded commands from the state recorded k frames ago.
   Writes the replayed origin and velocity. Returns the PmoveSingle-equivalent
   count (one per recorded command). */
static int MS_Replay( const msBot_t *b, int k, vec3_t outOrigin, vec3_t outVel ) {
	playerState_t ps;
	pmove_t       sim;
	int           i;

	ps = MS_Entry( b, k )->ps;
	for ( i = k; i >= 1; i-- ) {
		const msEntry_t *e = MS_Entry( b, i );
		int              t;

		memset( &sim, 0, sizeof( sim ) );
		sim.ps            = &ps;
		sim.cmd           = e->cmd;
		sim.tracemask     = e->tracemask;
		sim.pmove_fixed   = e->pmove_fixed;
		sim.pmove_msec    = e->pmove_msec;
		sim.pmove_flags   = e->pmove_flags;
		sim.trace         = MS_Trace;
		sim.pointcontents = trap_PointContents;
		Pmove( &sim );
		for ( t = 0; t < sim.numtouch; t++ ) {
			if ( sim.touchents[t] != ENTITYNUM_WORLD ) {
				ms_touchedEntity = 1;
			}
		}
	}
	VectorCopy( ps.origin, outOrigin );
	VectorCopy( ps.velocity, outVel );
	return k;
}

/* Tags for the window of the last k entries plus the current state:
   G standing on a mover, T teleport bit flipped, K knockback time,
   P not PM_NORMAL, E the replay touched a non-world entity. */
static void MS_Flags( const msBot_t *b, int k, const playerState_t *now,
                      int touched, char *out, int outSize ) {
	qboolean g = qfalse, kb = qfalse, p = qfalse;
	int      i, n = 0;

	for ( i = k; i >= 1; i-- ) {
		const playerState_t *ps = &MS_Entry( b, i )->ps;
		if ( ps->groundEntityNum != ENTITYNUM_WORLD &&
		     ps->groundEntityNum != ENTITYNUM_NONE ) {
			g = qtrue;
		}
		if ( ps->pm_flags & PMF_TIME_KNOCKBACK ) {
			kb = qtrue;
		}
		if ( ps->pm_type != PM_NORMAL ) {
			p = qtrue;
		}
	}
	if ( now->groundEntityNum != ENTITYNUM_WORLD &&
	     now->groundEntityNum != ENTITYNUM_NONE ) {
		g = qtrue;
	}
	if ( g && n < outSize - 1 ) out[n++] = 'G';
	if ( ( ( MS_Entry( b, k )->ps.eFlags ^ now->eFlags ) & EF_TELEPORT_BIT ) &&
	     n < outSize - 1 ) out[n++] = 'T';
	if ( kb && n < outSize - 1 ) out[n++] = 'K';
	if ( p && n < outSize - 1 ) out[n++] = 'P';
	if ( touched && n < outSize - 1 ) out[n++] = 'E';
	if ( n == 0 && n < outSize - 1 ) out[n++] = '-';
	out[n] = '\0';
}

void G_BotMotionSim_Frame( gentity_t *ent, const pmove_t *pmReal ) {
	static const int horizons[] = { 1, 2, 4, 10, 20 };
	char             field[5][40];
	msBot_t         *b;
	msEntry_t       *e;
	int              cn, h, t0;

	if ( !ent || !ent->client || !pmReal || !pmReal->ps ) {
		return;
	}
	cn = ent - g_entities;
	if ( cn < 0 || cn >= MAX_CLIENTS ) {
		return;
	}
	b = &ms_bots[cn];

	/* The ring is a chain: each recorded command must end where the current
	   state begins.  A break (respawn, a skipped frame, a spectator) restarts
	   it. */
	if ( b->count > 0 &&
	     MS_Entry( b, 1 )->cmd.serverTime != pmReal->ps->commandTime ) {
		b->count = 0;
	}

	if ( b->count > 0 && pmReal->ps->pm_type == PM_NORMAL ) {
		vec3_t simOrg, simVel, d;

		ms_traceCount = 0;
		t0 = trap_Milliseconds();
		for ( h = 0; h < 5; h++ ) {
			const int k = horizons[h];
			char      flags[8];
			if ( k > b->count ) {
				Com_sprintf( field[h], sizeof( field[h] ), "k%d=na", k );
				continue;
			}
			ms_touchedEntity = 0;
			b->costPmoves += MS_Replay( b, k, simOrg, simVel );
			VectorSubtract( pmReal->ps->origin, simOrg, d );
			MS_Flags( b, k, pmReal->ps, ms_touchedEntity, flags, sizeof( flags ) );
			Com_sprintf( field[h], sizeof( field[h] ), "k%d=%.2f:%s", k,
			             VectorLength( d ), flags );
		}
		b->costMs     += trap_Milliseconds() - t0;
		b->costTraces += ms_traceCount;
		b->costFrames++;

		Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
		         "cl=%d t=%d org=(%.1f %.1f %.1f) ground=%d %s %s %s %s %s pmcmd=(%d %d %d) st=%d\n",
		         cn, level.time, pmReal->ps->origin[0], pmReal->ps->origin[1],
		         pmReal->ps->origin[2], pmReal->ps->groundEntityNum,
		         field[0], field[1], field[2], field[3], field[4],
		         pmReal->cmd.forwardmove, pmReal->cmd.rightmove, pmReal->cmd.upmove, pmReal->cmd.serverTime );

		if ( b->costFrames >= MS_COST_FRAMES ) {
			Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
			         "cl=%d sim cost frames=%d pmoves=%d traces=%d ms=%d\n",
			         cn, b->costFrames, b->costPmoves, b->costTraces, b->costMs );
			b->costFrames = b->costPmoves = b->costTraces = b->costMs = 0;
		}
	}

	/* Record this frame's real input. */
	e = &b->ring[b->head];
	e->ps          = *pmReal->ps;
	e->cmd         = pmReal->cmd;
	e->tracemask   = pmReal->tracemask;
	e->pmove_fixed = pmReal->pmove_fixed;
	e->pmove_msec  = pmReal->pmove_msec;
	e->pmove_flags = pmReal->pmove_flags;
	b->head = ( b->head + 1 ) % MS_RING;
	if ( b->count < MS_RING ) {
		b->count++;
	}
}

/*
===========================================================================
Input model check.

A think sets the bot's elementary input (move direction, speed, buttons) once
per bot_thinktime; the server runs one usercmd per frame, and between thinks
only the view moves (BotChangeViewAngles every frame).  At each think this
predicts the NEXT frame's usercmd from the think's input and the view model
run on a copy of the bot state, then the state at the next think from the two
commands through Pmove.  Logged against what actually ran.
===========================================================================
*/


/*
===========================================================================
Open-loop rollout check.

Holds one think's input (move direction, speed, buttons, ideal view) for up
to a second: the view model runs every frame, the jump request alternates
per think window as EA_ResetInput / EA_Jump make a re-issued jump do, and
Pmove runs every frame from the actual state.  Compared with what actually
happened at 200, 500 and 1000 ms, tagged by what the real controller did
inside the window (how far its move direction and ideal view turned).
===========================================================================
*/

#define MS_ROLL_H        3
#define MS_ROLL_PENDING  32

static const int ms_rollFrames[MS_ROLL_H] = { 4, 10, 20 };

typedef struct {
	qboolean inuse;
	int      dueTime[MS_ROLL_H];
	vec3_t   pred[MS_ROLL_H];
	int      flagG[MS_ROLL_H], flagE[MS_ROLL_H];
	int      done;
	int      sj, transit, jump, jumpedLast;
	float    dirYaw, idealYaw;
	float    maxDirTurn, maxIdealTurn;
	int      dirZero;
	int      aflags0, flagChange;
	int      closed, plain, trunc[MS_ROLL_H];
	int      haveGoal, goalChange, worldChange;
	vec3_t   goal0;
	unsigned int worldGen0;
	int      startTime;
	/* per simulated think (every 2 frames): state before its steer, and the steer */
	vec3_t   trOrg[10], trVel[10], trDir[10];
	int      trIdx[10], trStop[10], nTr;
	float    speed0, maxSpeedChange;
} msRoll_t;

#define MS_SIM_CLIENTS 8   /* measurement only: the first clients (bots in the lab runs) */
static msRoll_t ms_roll[MS_SIM_CLIENTS][MS_ROLL_PENDING];
static bot_state_t ms_bsScratch;

static float MS_DirYaw( const vec3_t dir, int *zero ) {
	vec3_t a;
	if ( dir[0] == 0.0f && dir[1] == 0.0f ) {
		*zero = 1;
		return 0.0f;
	}
	*zero = 0;
	vectoangles( dir, a );
	return a[YAW];
}

static void MS_RollCheck( bot_state_t *bs, const bot_input_t *biRaw, int time ) {
	gclient_t *cl = g_entities[bs->client].client;
	int        i, h, z;
	float      dy = MS_DirYaw( biRaw->dir, &z );

	for ( i = 0; i < MS_ROLL_PENDING; i++ ) {
		msRoll_t *r = &ms_roll[bs->client][i];
		float     t;
		if ( !r->inuse ) continue;
		for ( h = 0; h < MS_ROLL_H; h++ ) {
			if ( ( r->done & ( 1 << h ) ) || time != r->dueTime[h] ) continue;
			{
				vec3_t d;
				float  herr;
				char   flags[4];
				int    n = 0;
				VectorSubtract( cl->ps.origin, r->pred[h], d );
				herr = sqrtf( d[0] * d[0] + d[1] * d[1] );
				if ( r->flagG[h] || ( cl->ps.groundEntityNum != ENTITYNUM_WORLD &&
				                      cl->ps.groundEntityNum != ENTITYNUM_NONE ) ) flags[n++] = 'G';
				if ( r->flagE[h] ) flags[n++] = 'E';
				if ( n == 0 ) flags[n++] = '-';
				flags[n] = '\0';
				Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
				         "cl=%d t=%d %s h=%d err=%.2f:%s sj=%d tr=%d j=%d/%d dz=%d ddir=%.1f dideal=%.1f herr=%.2f verr=%.2f fchg=%d dspd=%.0f plain=%d trunc=%d\n",
				         bs->client, time, r->closed ? "rollc" : "roll", ms_rollFrames[h] * 50, VectorLength( d ), flags,
				         r->sj, r->transit, r->jump, r->jumpedLast, r->dirZero,
				         r->maxDirTurn, r->maxIdealTurn, herr, d[2], r->flagChange, r->maxSpeedChange,
				         r->plain, r->trunc[h] );
				Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
				         "cl=%d t=%d %s h=%d ctx start=%d goalchg=%d worldchg=%d\n",
				         bs->client, time, r->closed ? "rollc" : "roll", ms_rollFrames[h] * 50,
				         r->startTime, r->goalChange, r->worldChange );
				if ( r->closed && h == MS_ROLL_H - 1 && VectorLength( d ) > 10.0f ) {
					int k;
					for ( k = 0; k < r->nTr; k++ ) {
						Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
						         "cl=%d t=%d rollc trace start=%d k=%d org=(%.1f %.1f %.1f) vel=(%.0f %.0f %.0f) dir=(%.2f %.2f) idx=%d stop=%d\n",
						         bs->client, time, r->startTime, k, r->trOrg[k][0], r->trOrg[k][1], r->trOrg[k][2],
						         r->trVel[k][0], r->trVel[k][1], r->trVel[k][2], r->trDir[k][0], r->trDir[k][1],
						         r->trIdx[k], r->trStop[k] );
					}
				}
			}
			r->done |= ( 1 << h );
		}
		if ( r->done == ( 1 << MS_ROLL_H ) - 1 ) {
			r->inuse = qfalse;
			continue;
		}
		/* What the real controller did since the rollout started (this think's output
		   applies from this frame on, so it counts for the horizons still open). */
		if ( z != r->dirZero ) {
			r->maxDirTurn = 999.0f;
		} else if ( !z ) {
			t = fabs( AngleDifference( dy, r->dirYaw ) );
			if ( t > r->maxDirTurn ) r->maxDirTurn = t;
		}
		t = fabs( AngleDifference( bs->ideal_viewangles[YAW], r->idealYaw ) );
		if ( t > r->maxIdealTurn ) r->maxIdealTurn = t;
		if ( ( biRaw->actionflags & ~ACTION_JUMPEDLASTFRAME ) != r->aflags0 ) r->flagChange = 1;
		{
			vec3_t g;
			if ( BotNav_LastSteerGoal( bs->client, g ) && ( !r->haveGoal || !VectorCompare( g, r->goal0 ) ) ) {
				r->goalChange = 1;
			}
			if ( BotNav_WorldGenNow() != r->worldGen0 ) r->worldChange = 1;
		}
		t = fabs( biRaw->speed - r->speed0 );
		if ( t > r->maxSpeedChange ) r->maxSpeedChange = t;
	}
}

static void MS_RollStart( bot_state_t *bs, const bot_input_t *biRaw, int time, int elapsed,
                          const msEntry_t *last, int closed ) {
	gclient_t    *cl = g_entities[bs->client].client;
	msRoll_t     *r = NULL;
	playerState_t ps;
	pmove_t       sim;
	int           i, f, t, h, g = 0, stop = 0;
	vec3_t        steerDir, realSteer;

	for ( i = 0; i < MS_ROLL_PENDING; i++ ) {
		if ( !ms_roll[bs->client][i].inuse ) {
			r = &ms_roll[bs->client][i];
			break;
		}
	}
	if ( !r ) return;
	memset( r, 0, sizeof( *r ) );
	r->inuse      = qtrue;
	r->sj         = bs->strafejump_active ? 1 : 0;
	r->transit    = BotNav_InOmcTransit( bs->client ) ? 1 : 0;
	r->jump       = ( biRaw->actionflags & ( ACTION_JUMP | ACTION_DELAYEDJUMP ) ) ? 1 : 0;
	r->jumpedLast = ( biRaw->actionflags & ACTION_JUMPEDLASTFRAME ) ? 1 : 0;
	r->dirYaw     = MS_DirYaw( biRaw->dir, &r->dirZero );
	r->idealYaw   = bs->ideal_viewangles[YAW];
	r->aflags0    = biRaw->actionflags & ~ACTION_JUMPEDLASTFRAME;
	r->speed0     = biRaw->speed;
	r->closed     = closed;
	r->startTime  = time;
	r->haveGoal   = BotNav_LastSteerGoal( bs->client, r->goal0 );
	r->worldGen0  = BotNav_WorldGenNow();
	/* Plain: this think's move input is the steering core's direction, untouched
	   by the MoveToGoal tail (transit arms, unwedge) or the strafe-jump controller. */
	if ( BotNav_LastSteerDir( bs->client, realSteer ) ) {
		vec3_t dd;
		VectorSubtract( realSteer, biRaw->dir, dd );
		r->plain = ( VectorLength( dd ) < 0.001f ) ? 1 : 0;
	}
	VectorCopy( biRaw->dir, steerDir );
	if ( closed ) {
		/* The nav state as this think left it: the next real think starts from it. */
		BotNav_RollBegin( bs->client );
	}

	memcpy( &ms_bsScratch, bs, sizeof( ms_bsScratch ) );
	ps = cl->ps;
	ms_touchedEntity = 0;
	h = 0;
	for ( f = 0; f < ms_rollFrames[MS_ROLL_H - 1]; f++ ) {
		memset( &sim, 0, sizeof( sim ) );
		sim.ps = &ps;
		if ( f == 0 ) {
			sim.cmd = bs->lastucmd;
		} else {
			bot_input_t bi = *biRaw;
			int         k;
			/* A think boundary: the steering core re-aims from the simulated state. */
			if ( closed && !( f & 1 ) && !stop ) {
				int idx = -1;
				if ( r->nTr < 10 ) {
					VectorCopy( ps.origin, r->trOrg[r->nTr] );
					VectorCopy( ps.velocity, r->trVel[r->nTr] );
				}
				stop = BotNav_RollSteer( bs->client, ps.origin, bs->velocity, time + f * elapsed, steerDir, &idx );
				if ( r->nTr < 10 ) {
					VectorCopy( steerDir, r->trDir[r->nTr] );
					r->trIdx[r->nTr]  = idx;
					r->trStop[r->nTr] = stop;
					r->nTr++;
				}
			}
			VectorCopy( steerDir, bi.dir );
			for ( k = 0; k < 3; k++ ) {
				ms_bsScratch.viewangles[k] = AngleMod( AngleMod( ms_bsScratch.viewangles[k] -
					SHORT2ANGLE( bs->cur_ps.delta_angles[k] ) ) + SHORT2ANGLE( bs->cur_ps.delta_angles[k] ) );
			}
			BotViewIntegrate( &ms_bsScratch, (float)elapsed / 1000.0f, time + f * elapsed );
			VectorCopy( ms_bsScratch.viewangles, bi.viewangles );
			/* A held jump request: pressed in the think's own window, released in
			   the next (EA_ResetInput marks it jumped, EA_Jump then clears it). */
			if ( r->jump && ( ( f / 2 ) & 1 ) ) {
				bi.actionflags &= ~( ACTION_JUMP | ACTION_DELAYEDJUMP );
			}
			BotInputToUserCommand( &bi, &sim.cmd, bs->cur_ps.delta_angles, time + f * elapsed );
		}
		sim.cmd.serverTime = ps.commandTime + elapsed;
		sim.tracemask     = last->tracemask;
		sim.pmove_fixed   = last->pmove_fixed;
		sim.pmove_msec    = last->pmove_msec;
		sim.pmove_flags   = last->pmove_flags;
		sim.trace         = MS_Trace;
		sim.pointcontents = trap_PointContents;
		Pmove( &sim );
		for ( t = 0; t < sim.numtouch; t++ ) {
			if ( sim.touchents[t] != ENTITYNUM_WORLD ) ms_touchedEntity = 1;
		}
		if ( ps.groundEntityNum != ENTITYNUM_WORLD && ps.groundEntityNum != ENTITYNUM_NONE ) g = 1;
		if ( f + 1 == ms_rollFrames[h] ) {
			VectorCopy( ps.origin, r->pred[h] );
			r->dueTime[h] = time + ms_rollFrames[h] * elapsed;
			r->flagG[h]   = g;
			r->flagE[h]   = ms_touchedEntity;
			r->trunc[h]   = stop;
			h++;
		}
	}
}


/*
===========================================================================
Candidate rollouts: explicit input programs scored on settled state.

At an eligible think (not on a mover, not in an off-mesh transit, not
strafe-jumping) each candidate replaces this think's move input for its own
first windows, then the steering core re-aims dry at every simulated think.
A rollout runs at least 10 frames (and at least as long as the real input's
rollout c0, so all are scored at a common time), then until the bot stands on
the world, capped at 30.  The score is the navmesh route length from the settled origin
to this think's goal.  Rule R2 (below) picks a winner and, with MS_DRIVE,
commits it as a plan that G_BotMotionSim_Drive applies frame by frame.
===========================================================================
*/

#define MS_CANDS 7
#define MS_DRIVE 1          /* 1: apply the planner's pick (drive); 0: shadow only */
#define MS_LINKREFS 16      /* off-mesh links compared per route (R2 route identity) */

/* A committed plan: the winning candidate's input program, applied frame by
   frame from its think.  Frames 0..endFrame-1 carry the candidate's own move
   direction; jumps are stripped from frame 2 on, as in the scored rollout. */
typedef struct {
	int    active;
	int    cand;
	int    startTime;
	int    endFrame;
	int    settle;
	float  speed;
	int    aflags;
	int    worldGen;
	int    lastThink;      /* time of the last think that confirmed the plan */
	int    applyTime;      /* frame the plan last wrote the command for */
	int    applyF;
	char   why[16];        /* why the last think did not confirm the plan */
	vec3_t dir;
	vec3_t goal;
	vec3_t predEnd;
} msCommit_t;

static msCommit_t ms_commit[MS_SIM_CLIENTS];

#define MS_SJ_APPLY 1       /* 1: apply the strafe-jump pick W (walk hold); 0: log it only */

/* A strafe-jump launch replaced by arm W: from the pick think until W's own
   landing frame the bot walks under the steering core and the strafe-jump
   controller is not asked (MS_SjArms picks, G_BotMotionSim_Drive strips the
   pick think's jump and forward, the movement seam skips the controller).  End
   times, not counts: BotAIStartFrame runs up to three times per frame. */
typedef struct {
	int    active;
	int    startTime;
	int    endTime;
	int    elapsed;
	int    teleBit;
	int    lastLog;
	vec3_t goal;
} msSjHold_t;

static msSjHold_t ms_sjHoldSt[MS_SIM_CLIENTS];

/* Frame 0 of arm W, from the input the think produced: no jump, no forward;
   the steering core's direction and speed stay.  The rollout and the applied
   pick both build it here. */
static int MS_SjWalkFlags( int actionflags ) {
	return actionflags & ~( ACTION_JUMP | ACTION_DELAYEDJUMP | ACTION_MOVEFORWARD );
}

#define MS_AFLAGS_PLAN ( ACTION_CROUCH | ACTION_WALK )

static void MS_RotZ( const vec3_t in, float deg, vec3_t out ) {
	float s, c, a = DEG2RAD( deg );
	s = sin( a );
	c = cos( a );
	out[0] = in[0] * c - in[1] * s;
	out[1] = in[0] * s + in[1] * c;
	out[2] = in[2];
}

/* Whether a rollout that touched entity n modelled it exactly: the rollout traces
   every entity where it stands now, which is exact only for one that cannot move or
   react within the horizon.  A mover-class entity (ET_MOVER: brush entities and
   solid props) with a stationary trajectory in both position and angles, and neither
   a mover's arrival callback (reached: doors, plats, buttons, trains, secret doors)
   nor a touch callback (a Q1 door opens on contact).  explobox, func_wall and
   func_breakable qualify; one that can be destroyed only stops blocking after it is
   gone, which the next think sees.  Players and monsters are not ET_MOVER: a monster
   keeps TR_STATIONARY while its think moves it, so the trajectory alone does not
   show it holds still. */
static qboolean MS_TouchStatic( int n ) {
	const gentity_t *e;
	if ( n == ENTITYNUM_WORLD ) return qtrue;
	if ( n < 0 || n >= ENTITYNUM_MAX_NORMAL ) return qfalse;
	e = &g_entities[n];
	return ( e->s.eType == ET_MOVER && !e->client && e->s.pos.trType == TR_STATIONARY &&
	         e->s.apos.trType == TR_STATIONARY && !e->reached && !e->touch ) ? qtrue : qfalse;
}

/* Rule R2's pick among the valid candidates (see MS_Candidates), or -1. */
static int MS_R2Pick( const int *valid, const float *eta, int lk[MS_CANDS][6],
                      navPolyRef_t lr[MS_CANDS][MS_LINKREFS], const int *nlr ) {
	int c, best = -1;
	if ( !valid[0] ) return -1;
	for ( c = 1; c < MS_CANDS; c++ ) {
		if ( c == 5 || !valid[c] || memcmp( lk[c], lk[0], sizeof( lk[0] ) ) ) continue;
		if ( nlr[0] < 0 || nlr[c] != nlr[0] || memcmp( lr[c], lr[0], nlr[0] * sizeof( lr[0][0] ) ) ) continue;
		if ( best < 0 || eta[c] < eta[best] ) best = c;
	}
	if ( best < 0 || eta[best] >= eta[0] - 50.0f / 320.0f ) return -1;
	return best;
}

static void MS_Candidates( bot_state_t *bs, const bot_input_t *biRaw, int time, int elapsed,
                           const msEntry_t *last ) {
	gclient_t *cl = g_entities[bs->client].client;
	vec3_t     goal, steer0;
	int        c;
	static const float offs[MS_CANDS] = { 0, 30, -30, 60, -60, 0, 0 };
	float      c0rem = -1.0f;
	int        minFrame = 9;   /* common horizon: no candidate settles before c0 does */
	float      eta[MS_CANDS];
	int        valid[MS_CANDS], lk[MS_CANDS][6], setl[MS_CANDS], fp0;
	navPolyRef_t lr[MS_CANDS][MS_LINKREFS];
	int        nlr[MS_CANDS];
	vec3_t     cdir[MS_CANDS], cend[MS_CANDS];
	msCommit_t *cm = &ms_commit[bs->client];
	qboolean   held = qfalse;

	Q_strncpyz( ms_commit[bs->client].why, "mover", sizeof( ms_commit[bs->client].why ) );
	if ( cl->ps.groundEntityNum != ENTITYNUM_WORLD && cl->ps.groundEntityNum != ENTITYNUM_NONE ) return;
	Q_strncpyz( ms_commit[bs->client].why, bs->strafejump_active ? "sj" : "transit", sizeof( ms_commit[bs->client].why ) );
	if ( BotNav_InOmcTransit( bs->client ) || bs->strafejump_active ) return;
	/* A strafe-jump hold owns the input until its end: W's prediction is the
	   policy that runs, and R2 never ran while the launch it replaces was live. */
	Q_strncpyz( ms_commit[bs->client].why, "sjhold", sizeof( ms_commit[bs->client].why ) );
	if ( ms_sjHoldSt[bs->client].active ) return;
	Q_strncpyz( ms_commit[bs->client].why, "nosteer", sizeof( ms_commit[bs->client].why ) );
	if ( !BotNav_LastSteerGoal( bs->client, goal ) || !BotNav_LastSteerDir( bs->client, steer0 ) ) return;
	Q_strncpyz( ms_commit[bs->client].why, "wait/talk/seq", sizeof( ms_commit[bs->client].why ) );

	/* The real bot's own route from where it stands now, scored the same way. */
	{
		int   st, lk[6];
		float rr = BotNav_RouteRemaining( bs->client, cl->ps.origin, goal, &st, lk );
		Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim), "cl=%d t=%d realrem=%.1f st=%d links=%d,%d,%d,%d,%d,%d\n",
		         bs->client, time, rr, st, lk[0], lk[1], lk[2], lk[3], lk[4], lk[5] );
	}
	/* Not a planner's think: the controller is holding still on purpose (zero move
	   speed: a wait or a chat pause), or a sequenced step owns this frame's input. */
	if ( biRaw->speed <= 0.0f || ( bs->lastucmd.buttons & BUTTON_TALK ) ) return;
	if ( bs->sequencedGoal.active && bs->sequencedGoal.sequenceId != 0 &&
	     bs->sequencedGoal.actFrameTime == level.time &&
	     ( bs->sequencedGoal.actActions || bs->sequencedGoal.actHaveMove || bs->sequencedGoal.actHaveView ) ) return;

	/* A plan inside its window holds unless the goal, the world or the
	   controller's action flags changed (replan triggers); a new jump request
	   is a flag change. */
	if ( cm->active ) {
		int f = ( time - cm->startTime ) / elapsed;
		if ( f < cm->endFrame && VectorCompare( goal, cm->goal ) && BotNav_WorldGenNow() == cm->worldGen &&
		     ( biRaw->actionflags & MS_AFLAGS_PLAN ) == ( cm->aflags & MS_AFLAGS_PLAN ) &&
		     !( biRaw->actionflags & ( ACTION_JUMP | ACTION_DELAYEDJUMP ) ) ) {
			cm->lastThink = time;
			held = qtrue;
		} else {
			Q_strncpyz( cm->why, !VectorCompare( goal, cm->goal ) ? "goal" :
			            BotNav_WorldGenNow() != cm->worldGen ? "world" :
			            ( biRaw->actionflags & ( ACTION_JUMP | ACTION_DELAYEDJUMP ) ) ? "jump" : "flags", sizeof( cm->why ) );
		}
	}
	fp0 = navFindPaths;

	for ( c = 0; c < MS_CANDS; c++ ) {
		playerState_t ps = cl->ps;
		pmove_t       sim;
		vec3_t        candDir, steerDir, o10;
		int           f, t, stop = 0, settled = 0, ent = 0, entMoving = 0, entNum = -1, cmdSame = -1, status, links[6];
		usercmd_t     cmd0;
		int           ovFrames = ( c >= 1 && c <= 4 ) ? 4 : ( c == 6 ? 999 : 2 );
		float         rem;

		if ( c >= 1 && c <= 4 ) MS_RotZ( steer0, offs[c], candDir );
		else VectorCopy( biRaw->dir, candDir );
		VectorCopy( candDir, steerDir );
		VectorClear( o10 );
		memcpy( &ms_bsScratch, bs, sizeof( ms_bsScratch ) );
		BotNav_RollBegin( bs->client );
		ms_touchedEntity = 0;

		for ( f = 0; f < 30; f++ ) {
			bot_input_t bi = *biRaw;
			int         k;
			if ( f >= 1 ) {
				for ( k = 0; k < 3; k++ ) {
					ms_bsScratch.viewangles[k] = AngleMod( AngleMod( ms_bsScratch.viewangles[k] -
						SHORT2ANGLE( bs->cur_ps.delta_angles[k] ) ) + SHORT2ANGLE( bs->cur_ps.delta_angles[k] ) );
				}
				BotViewIntegrate( &ms_bsScratch, (float)elapsed / 1000.0f, time + f * elapsed );
			}
			if ( !( f & 1 ) && f >= ovFrames ) {
				stop = BotNav_RollSteer( bs->client, ps.origin, bs->velocity, time + f * elapsed, steerDir, NULL );
				if ( stop ) break;
			}
			VectorCopy( f < ovFrames ? candDir : steerDir, bi.dir );
			if ( f >= ovFrames ) bi.speed = 400.0f;   /* the steering continuation's EA_Move speed */
			if ( f >= 2 ) bi.actionflags &= ~( ACTION_JUMP | ACTION_DELAYEDJUMP );
			if ( c == 5 && f < 2 ) bi.actionflags |= ACTION_JUMP;
			VectorCopy( ms_bsScratch.viewangles, bi.viewangles );
			memset( &sim, 0, sizeof( sim ) );
			BotInputToUserCommand( &bi, &sim.cmd, bs->cur_ps.delta_angles, time + f * elapsed );
			if ( f == 0 && c == 0 ) {
				const usercmd_t *a = &bs->lastucmd;
				cmdSame = ( a->forwardmove == sim.cmd.forwardmove && a->rightmove == sim.cmd.rightmove &&
				            a->upmove == sim.cmd.upmove && a->angles[0] == sim.cmd.angles[0] &&
				            a->angles[1] == sim.cmd.angles[1] && a->buttons == sim.cmd.buttons ) ? 1 : 0;
				cmd0 = sim.cmd;
				if ( !cmdSame ) {
					Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
					         "cl=%d t=%d cand cmd0 DIFF fw=%d/%d rt=%d/%d up=%d/%d a0=%d/%d a1=%d/%d btn=%d/%d\n",
					         bs->client, time, a->forwardmove, cmd0.forwardmove, a->rightmove, cmd0.rightmove,
					         a->upmove, cmd0.upmove, a->angles[0], cmd0.angles[0], a->angles[1], cmd0.angles[1],
					         a->buttons, cmd0.buttons );
				}
			}
			sim.ps            = &ps;
			sim.cmd.serverTime = ps.commandTime + elapsed;
			sim.tracemask     = last->tracemask;
			sim.pmove_fixed   = last->pmove_fixed;
			sim.pmove_msec    = last->pmove_msec;
			sim.pmove_flags   = last->pmove_flags;
			sim.trace         = MS_Trace;
			sim.pointcontents = trap_PointContents;
			Pmove( &sim );
			for ( t = 0; t < sim.numtouch; t++ ) {
				if ( sim.touchents[t] == ENTITYNUM_WORLD ) continue;
				ent = 1;
				if ( entNum < 0 ) entNum = sim.touchents[t];
				if ( !MS_TouchStatic( sim.touchents[t] ) ) entMoving = 1;
			}
			if ( f == 9 ) VectorCopy( ps.origin, o10 );
			if ( f >= minFrame && ps.groundEntityNum == ENTITYNUM_WORLD ) {
				settled = f + 1;
				break;
			}
		}
		if ( settled ) {
			rem = BotNav_RouteRemaining( bs->client, ps.origin, goal, &status, links );
			nlr[c] = BotNav_RouteLinkRefs( lr[c], MS_LINKREFS );
			if ( c == 0 ) { c0rem = rem; minFrame = settled - 1; }
			else if ( c0rem > 0.0f && rem >= 0.0f && rem < c0rem - 50.0f ) BotNav_RouteDump( bs->client, time, c );
		} else {
			memset( links, 0, sizeof( links ) );
			nlr[c] = -1;
			rem = -1.0f;
			status = stop ? 10 + stop : 9;   /* truncated / unsettled at the cap */
		}
		valid[c] = ( settled && rem >= 0.0f && ( status == 0 || status == 4 ) && !entMoving ) ? 1 : 0;
		eta[c]   = settled * 0.05f + rem / 320.0f;
		setl[c]  = settled;
		memcpy( lk[c], links, sizeof( links ) );
		VectorCopy( candDir, cdir[c] );
		VectorCopy( ps.origin, cend[c] );
		Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
		         "cl=%d t=%d cand c=%d rem=%.1f st=%d settle=%d ent=%d cmd0=%d o10=(%.1f %.1f %.1f) end=(%.1f %.1f %.1f) links=%d,%d,%d,%d,%d,%d touch=%d/%s mov=%d\n",
		         bs->client, time, c, rem, status, settled, ent, cmdSame,
		         o10[0], o10[1], o10[2], ps.origin[0], ps.origin[1], ps.origin[2],
		         links[0], links[1], links[2], links[3], links[4], links[5],
		         entNum, entNum >= 0 && g_entities[entNum].classname ? g_entities[entNum].classname : "-", entMoving );
	}
	Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim), "cl=%d t=%d cand findpaths=%d\n", bs->client, time, navFindPaths - fp0 );
	/* Measurement: the non-client bodies near the bot and their trajectory, so a
	   rollout's entity model can be checked against where they actually went. */
	{
		int n;
		for ( n = MAX_CLIENTS; n < level.num_entities; n++ ) {
			const gentity_t *e = &g_entities[n];
			if ( !e->inuse || e->client || !( e->r.contents & CONTENTS_BODY ) ) continue;
			if ( Distance( e->r.currentOrigin, cl->ps.origin ) > 300.0f ) continue;
			Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
			         "cl=%d t=%d cand body n=%d hp=%d fol=%d tr=%d base=(%.1f %.1f %.1f) delta=(%.1f %.1f %.1f) trTime=%d cur=(%.1f %.1f %.1f) box=(%.0f %.0f %.0f)-(%.0f %.0f %.0f)\n",
			         bs->client, time, n, e->health, e->navFollower ? 1 : 0, e->s.pos.trType,
			         e->s.pos.trBase[0], e->s.pos.trBase[1], e->s.pos.trBase[2],
			         e->s.pos.trDelta[0], e->s.pos.trDelta[1], e->s.pos.trDelta[2], e->s.pos.trTime,
			         e->r.currentOrigin[0], e->r.currentOrigin[1], e->r.currentOrigin[2],
			         e->r.mins[0], e->r.mins[1], e->r.mins[2], e->r.maxs[0], e->r.maxs[1], e->r.maxs[2] );
		}
	}

	/* Rule R2: the real input's rollout must be valid; the best valid candidate
	   (the jump program c5 stays shadow-only) must reach a route ETA at least
	   50u/320 sooner over the same route links.  Dropping the link-signature
	   condition was measured on 2026-12-16 (LKS): five of six pit seeds gained,
	   but the changed trajectory exposed a strafe-jump overshoot into liquid on
	   the sixth, so the condition stays until the strafe-jump decision is itself
	   simulated.  "Same route links" is the ordered off-mesh link polyrefs, not
	   only their per-mode counts: on e1m1 (seed 1337, placed on the start floor
	   at 29.9 s) c6 scored 601u ahead of c0 over a pit-level route whose two
	   links merely matched the corridor's in count, and whose mode-3 link lies
	   inside shut secret door 180; the follower refused it 0.8 s later and the
	   bot was left on the pit level.  A rollout that touched an entity stays
	   valid when the rollout modelled it exactly (MS_TouchStatic): on e1m1
	   (seed 1337, placed at (87 1540 -159)) the bot stood against explobox 271
	   from 31.7 s to the end of the run while a rotated candidate slid past its corner (c3: 82u
	   ahead at 33.05 s) on 2201 of the thinks after it, and every candidate was rejected only for
	   touching it. */
	if ( held ) return;
	{
		int best = MS_R2Pick( valid, eta, lk, lr, nlr );
		if ( best < 0 ) return;
		Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
		         "cl=%d t=%d drive APPLY c=%d eta=%.2f c0eta=%.2f settle=%d pred=(%.1f %.1f %.1f) mode=%d\n",
		         bs->client, time, best, eta[best], eta[0], setl[best],
		         cend[best][0], cend[best][1], cend[best][2], MS_DRIVE );
		if ( !MS_DRIVE ) return;
		cm->active    = 1;
		cm->cand      = best;
		cm->startTime = time;
		cm->endFrame  = ( best == 6 ) ? setl[best] : 4;
		cm->settle    = setl[best];
		cm->speed     = biRaw->speed;
		cm->aflags    = biRaw->actionflags;
		cm->worldGen  = BotNav_WorldGenNow();
		cm->lastThink = time;
		VectorCopy( cdir[best], cm->dir );
		VectorCopy( goal, cm->goal );
		VectorCopy( cend[best], cm->predEnd );
	}
}

/*
===========================================================================
Strafe-jump arms (shadow): at a think where the strafe-jump controller
launches from the ground, two rollouts from the same state.

L, the controller's own policy: at every simulated think the steering core
re-aims dry and BotStrafeJumpCheck runs on a copy of the bot state advanced
to the simulated pose (BotStrafeJumpSimulated: no log lines, no throttles);
a hop it keeps becomes forward + jump on the view it targets, with the EA's
jump toggle (a think after a jump presses none), and a hop it drops leaves
the steering input.  W: the same start with the jump and forward press
stripped and the controller never asked.  Both run MS_SJ_HORIZON frames,
then coast (no jump, controller off) until they stand on the world, capped
at MS_SJ_CAP.  The raw state at the horizon and at the landing is logged;
nothing is scored or applied.  L's origin at 10/20/30 frames is checked
against the real bot when those frames come (sjpred).
===========================================================================
*/

#define MS_SJ_HORIZON 30
#define MS_SJ_CAP     50
#define MS_SJ_H       3
#define MS_SJ_PENDING 24

static const int ms_sjFrames[MS_SJ_H] = { 10, 20, 30 };

typedef struct {
	qboolean inuse;
	int      startTime;
	int      done;
	int      due[MS_SJ_H];
	int      have[MS_SJ_H];
	int      hops[MS_SJ_H];      /* L's hops kept up to that frame */
	vec3_t   pred[MS_SJ_H];
	vec3_t   goal0;
	int      haveGoal;
	int      enemySeen;
	int      goalChange;
	int      teleBit;           /* EF_TELEPORT_BIT at the launch */
	int      tele;              /* the origin was reset since (teleport, respawn) */
	int      drive;             /* a committed plan drove the input in the window */
	int      nosteer;           /* a think in the window ran no steer (stand, chat) */
	int      act;               /* a think's input came from another mover: speed not 0/200/400, or a jump outside a strafe-jump */
	int      arm;               /* the arm predicted: 'L' the controller's policy, 'W' no jump, controller unasked */
	int      sjl;               /* the real bot was strafe-jumping at a think in the window */
	int      app;               /* arm W applied at this launch (a hold ran from startTime) */
	int      ctf;               /* arm L at an applied launch: the counterfactual */
	int      hold;              /* a strafe-jump hold was active at a think in the window */
	float    prem[MS_SJ_H];     /* the arm's route remaining at that frame */
} msSjPred_t;

static msSjPred_t ms_sjPred[MS_SIM_CLIENTS][MS_SJ_PENDING];

static void MS_SjCheck( bot_state_t *bs, const bot_input_t *biRaw, int time ) {
	gclient_t *cl = g_entities[bs->client].client;
	int        i, h;
	vec3_t     g;
	int        haveG = BotNav_LastSteerGoal( bs->client, g );

	for ( i = 0; i < MS_SJ_PENDING; i++ ) {
		msSjPred_t *p = &ms_sjPred[bs->client][i];
		if ( !p->inuse ) continue;
		if ( bs->enemy >= 0 ) p->enemySeen = 1;
		if ( ( cl->ps.eFlags & EF_TELEPORT_BIT ) != p->teleBit ) p->tele = 1;
		if ( ms_commit[bs->client].active ) p->drive = 1;
		if ( !haveG ) p->nosteer = 1;
		if ( ( biRaw->speed != 0.0f && biRaw->speed != 200.0f && biRaw->speed != 400.0f ) ||
		     ( ( biRaw->actionflags & ( ACTION_JUMP | ACTION_DELAYEDJUMP ) ) && !bs->strafejump_active ) ) p->act = 1;
		if ( haveG && ( !p->haveGoal || !VectorCompare( g, p->goal0 ) ) ) p->goalChange = 1;
		if ( bs->strafejump_active ) p->sjl = 1;
		if ( ms_sjHoldSt[bs->client].active ) p->hold = 1;
		for ( h = 0; h < MS_SJ_H; h++ ) {
			vec3_t d;
			float  rr = -1.0f;
			if ( ( p->done & ( 1 << h ) ) || time != p->due[h] ) continue;
			p->done |= ( 1 << h );
			if ( !p->have[h] ) continue;
			VectorSubtract( cl->ps.origin, p->pred[h], d );
			/* At an applied launch: the real bot's route remaining, against the
			   counterfactual L arm's predicted one (prem) at the same frame. */
			if ( ( p->app || p->ctf ) && p->haveGoal ) {
				int st, lk[6];
				rr = BotNav_RouteRemaining( bs->client, cl->ps.origin, p->goal0, &st, lk );
			}
			Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
			         "cl=%d t=%d sjpred k=%d err=%.1f herr=%.1f verr=%.1f start=%d hops=%d goalchg=%d en=%d tele=%d drive=%d nosteer=%d act=%d sjnow=%d arm=%c sjl=%d app=%d ctf=%d hold=%d rem=%.1f prem=%.1f\n",
			         bs->client, time, ms_sjFrames[h], VectorLength( d ), sqrtf( d[0] * d[0] + d[1] * d[1] ), d[2],
			         p->startTime, p->hops[h], p->goalChange, p->enemySeen, p->tele, p->drive, p->nosteer, p->act, bs->strafejump_active ? 1 : 0,
			         p->arm ? p->arm : 'L', p->sjl, p->app, p->ctf, p->hold, rr, p->prem[h] );
		}
		if ( p->done == ( 1 << MS_SJ_H ) - 1 ) p->inuse = qfalse;
	}
}

/* What frame 0 of an arm sends. */
#define MS_SJF0_REAL    0   /* the command the real bot sent this frame (arm L) */
#define MS_SJF0_NOJUMP  1   /* the raw input without jump or forward (arm W) */
#define MS_SJF0_LAUNCH  2   /* the launch the controller decides now, from the raw input (arms C, V) */

typedef struct {
	int    launched;                  /* MS_SJF0_LAUNCH: the controller launched at frame 0 */
	int    kind0, veto0;              /* MS_SJF0_LAUNCH: its decision and the check that refused */
	int    hops, abortF, stop, stopF;
	vec3_t hOrg;                      /* at the horizon */
	int    hG, hWl, hWt, hSt;
	float  hRem;
	vec3_t lOrg;                      /* first world floor at or past the horizon */
	int    lF, lWl, lSt;
	float  lRem;
	vec3_t tdOrg;                     /* first touchdown after the bot left the ground */
	int    tdF, tdWl, tdWt;
	int    nAt;                       /* frames simulated; orgAt[f] is the origin after f frames */
	vec3_t orgAt[MS_SJ_CAP + 1];
	int    wlAt[MS_SJ_CAP + 1];
} msSjOut_t;

/* One arm: the real bot's input on a copy of its state for up to MS_SJ_CAP
   frames, a think every second frame (EA_ResetInput, the steering core, then,
   with ctl, the strafe-jump controller with the checks in bypass skipped).
   ctl 0 never asks the controller; ctl n asks it from frame n-1 on, so 1 is
   every think and 11 a hold of ten frames. */
static void MS_SjRoll( bot_state_t *bs, const bot_input_t *biRaw, int time, int elapsed, const msEntry_t *last,
                       const vec3_t goal, const vec3_t steer0, int f0, int ctl, int bypass, int trace,
                       msSjPred_t *pp, msSjOut_t *o ) {
	gclient_t        *cl = g_entities[bs->client].client;
	playerState_t     ps = cl->ps;
	pmove_t           sim;
	bot_strafejump_t  sj;
	bot_moveresult_t  mr;
	vec3_t            dir;
	float             speed = biRaw->speed;
	int               flags = biRaw->actionflags & ~ACTION_JUMPEDLASTFRAME;
	int               f, h = 0, prevSj = 1, jumpedLast, links[6], airborne = 0;

	memset( o, 0, sizeof( *o ) );
	o->abortF = o->stopF = o->hG = o->hSt = o->lF = o->lSt = o->tdF = -1;
	o->hRem = o->lRem = -1.0f;
	memcpy( &ms_bsScratch, bs, sizeof( ms_bsScratch ) );
	BotNav_RollBegin( bs->client );
	VectorCopy( biRaw->dir, dir );
	if ( f0 == MS_SJF0_NOJUMP ) flags = MS_SjWalkFlags( flags );
	if ( f0 == MS_SJF0_LAUNCH ) {
		/* The think as BotStrafeJumpPerform would finish it: the hop's view
		   target, forward, and jump unless the last think jumped (EA_Jump). */
		memset( &mr, 0, sizeof( mr ) );
		VectorCopy( steer0, mr.movedir );
		BotStrafeJumpSimulated( qtrue );
		BotStrafeJumpBypass( bypass );
		BotStrafeJumpCheck( &ms_bsScratch, &mr, &sj );
		BotStrafeJumpBypass( 0 );
		BotStrafeJumpSimulated( qfalse );
		o->kind0 = sj.kind;
		o->veto0 = sj.veto;
		if ( sj.kind != SJ_LAUNCH ) return;
		o->launched = 1;
		VectorCopy( sj.angles, ms_bsScratch.ideal_viewangles );
		flags &= ~( ACTION_JUMP | ACTION_DELAYEDJUMP );
		flags |= ACTION_MOVEFORWARD;
		if ( !( biRaw->actionflags & ACTION_JUMPEDLASTFRAME ) ) flags |= ACTION_JUMP;
	}
	jumpedLast = ( flags & ACTION_JUMP ) ? 1 : 0;
	VectorCopy( ps.origin, o->orgAt[0] );

	for ( f = 0; f < MS_SJ_CAP; f++ ) {
		bot_input_t bi = *biRaw;
		int         k;
		if ( f >= 2 && !( f & 1 ) ) {
			/* A think: EA_ResetInput, the steering core, then the controller. */
			const int jl = jumpedLast;
			int       pidx = -1, tk = -1;
			/* The real caller passes bs->velocity (BotNav_MoveToGoal), which the
			   waypoint advance radius reads; ps.velocity widened it from 32u to
			   speed * 0.15 and consumed a waypoint under the airborne bot that the
			   real steer kept (pit 1340 t=48750: real dir (0 -1) at f=4, L none). */
			o->stop = BotNav_RollSteer( bs->client, ps.origin, bs->velocity, time + f * elapsed, dir, &pidx );
			if ( o->stop ) {
				o->stopF = f;
				if ( trace ) Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
					"cl=%d t=%d sjtr%s start=%d f=%d st=%d stop=%d pidx=%d\n",
					bs->client, time, trace == 2 ? "W" : "", time, f, time + f * elapsed, o->stop, pidx );
				break;
			}
			speed = 400.0f;
			flags = 0;
			/* A think before the controller is asked (arm W throughout, H until its
			   frame) runs as the applied hold does at the movement seam: not
			   strafe-jumping, which also lets the view model's roaming scan run. */
			if ( !ctl || f < ctl - 1 ) ms_bsScratch.strafejump_active = qfalse;
			if ( ctl && f >= ctl - 1 && f < MS_SJ_HORIZON ) {
				VectorCopy( ps.origin, ms_bsScratch.origin );
				ms_bsScratch.cur_ps = ps;
				memset( &mr, 0, sizeof( mr ) );
				VectorCopy( dir, mr.movedir );
				BotStrafeJumpSimulated( qtrue );
				BotStrafeJumpBypass( bypass );
				BotStrafeJumpCheck( &ms_bsScratch, &mr, &sj );
				BotStrafeJumpBypass( 0 );
				BotStrafeJumpSimulated( qfalse );
				tk = sj.kind;
				if ( sj.kind != SJ_NONE ) {
					VectorCopy( sj.angles, ms_bsScratch.ideal_viewangles );
					flags |= ACTION_MOVEFORWARD;
					if ( !jl ) flags |= ACTION_JUMP;
					if ( sj.kind == SJ_LAUNCH ) o->hops++;
				} else if ( prevSj && ps.groundEntityNum == ENTITYNUM_NONE && o->abortF < 0 ) {
					o->abortF = f;
				}
				prevSj = ( sj.kind != SJ_NONE ) ? 1 : 0;
			}
			jumpedLast = ( flags & ACTION_JUMP ) ? 1 : 0;
			/* A think without a strafe-jump: the Seek node turns the ideal view to
			   the nav's view target, the corridor point after the cursor, flat
			   (ai_dmnet.c, BotNav_MovementViewTarget).  Kept at the last hop's
			   angles, the simulated view drifted from the real one after every
			   in-air abort, and the air move, read relative to the view, with it. */
			if ( tk <= SJ_NONE ) {
				vec3_t vt, vd;
				if ( BotNav_RollViewTarget( vt ) ) {
					VectorSubtract( vt, ps.origin, vd );
					vd[2] = 0.0f;
				} else {
					VectorCopy( dir, vd );
				}
				vectoangles( vd, ms_bsScratch.ideal_viewangles );
				ms_bsScratch.ideal_viewangles[2] *= 0.5f;
			}
			/* Per-think trace of arm L, to align with the real think's INAUDIT row
			   at st: the inputs the controller saw and what it decided. */
			if ( trace ) Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
				"cl=%d t=%d sjtr%s start=%d f=%d st=%d org=(%.1f %.1f %.1f) vel=(%.0f %.0f %.0f) g=%d dir=(%.2f %.2f) "
				"pidx=%d toLink=%.1f view=%.1f ideal=%.1f side=%d kind=%d flags=%x\n",
				bs->client, time, trace == 2 ? "W" : "", time, f, time + f * elapsed, ps.origin[0], ps.origin[1], ps.origin[2],
				ps.velocity[0], ps.velocity[1], ps.velocity[2], ps.groundEntityNum, dir[0], dir[1],
				pidx, BotNav_RollDistToNextLink( ps.origin ), ps.viewangles[YAW],
				ms_bsScratch.ideal_viewangles[YAW], ms_bsScratch.strafejump_side, tk, flags );
		}
		/* The view model runs after the think, as BotUpdateInput follows BotAI:
		   a think's new ideal view moves the view in the same frame. */
		if ( f >= 1 ) {
			for ( k = 0; k < 3; k++ ) {
				ms_bsScratch.viewangles[k] = AngleMod( AngleMod( ms_bsScratch.viewangles[k] -
					SHORT2ANGLE( bs->cur_ps.delta_angles[k] ) ) + SHORT2ANGLE( bs->cur_ps.delta_angles[k] ) );
			}
			BotViewIntegrate( &ms_bsScratch, (float)elapsed / 1000.0f, time + f * elapsed );
		}
		VectorCopy( dir, bi.dir );
		bi.speed       = speed;
		bi.actionflags = flags;
		VectorCopy( ms_bsScratch.viewangles, bi.viewangles );
		memset( &sim, 0, sizeof( sim ) );
		if ( f == 0 && f0 == MS_SJF0_REAL ) sim.cmd = bs->lastucmd;
		else BotInputToUserCommand( &bi, &sim.cmd, bs->cur_ps.delta_angles, time + f * elapsed );
		sim.ps             = &ps;
		sim.cmd.serverTime = ps.commandTime + elapsed;
		sim.tracemask      = last->tracemask;
		sim.pmove_fixed    = last->pmove_fixed;
		sim.pmove_msec     = last->pmove_msec;
		sim.pmove_flags    = last->pmove_flags;
		sim.trace          = MS_Trace;
		sim.pointcontents  = trap_PointContents;
		Pmove( &sim );
		VectorCopy( ps.origin, o->orgAt[f + 1] );
		o->wlAt[f + 1] = sim.waterlevel;
		o->nAt = f + 1;
		if ( ps.groundEntityNum == ENTITYNUM_NONE ) {
			airborne = 1;
		} else if ( airborne && o->tdF < 0 ) {
			o->tdF  = f + 1;
			o->tdWl = sim.waterlevel;
			o->tdWt = sim.watertype;
			VectorCopy( ps.origin, o->tdOrg );
		}
		if ( pp && h < MS_SJ_H && f + 1 == ms_sjFrames[h] ) {
			VectorCopy( ps.origin, pp->pred[h] );
			pp->have[h] = 1;
			pp->hops[h] = o->hops;
			{
				int st, lk[6];
				pp->prem[h] = BotNav_RouteRemaining( bs->client, ps.origin, goal, &st, lk );
			}
			h++;
		}
		if ( f + 1 == MS_SJ_HORIZON ) {
			VectorCopy( ps.origin, o->hOrg );
			o->hG  = ps.groundEntityNum;
			o->hWl = sim.waterlevel;
			o->hWt = sim.watertype;
			o->hRem = BotNav_RouteRemaining( bs->client, ps.origin, goal, &o->hSt, links );
		}
		if ( f + 1 >= MS_SJ_HORIZON && ps.groundEntityNum == ENTITYNUM_WORLD ) {
			o->lF  = f + 1;
			o->lWl = sim.waterlevel;
			VectorCopy( ps.origin, o->lOrg );
			o->lRem = BotNav_RouteRemaining( bs->client, ps.origin, goal, &o->lSt, links );
			break;
		}
		if ( f + 1 == MS_SJ_CAP ) {
			o->lWl = sim.waterlevel;
			VectorCopy( ps.origin, o->lOrg );
		}
	}
}

static void MS_SjArmLog( bot_state_t *bs, int time, const char *name, int kind, int ctlSame, const msSjOut_t *o ) {
	Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
	         "cl=%d t=%d sjarm %s kind=%d ctl=%s hops=%d abort=%d stop=%d@%d hz org=(%.1f %.1f %.1f) g=%d wl=%d wt=%x rem=%.1f st=%d land f=%d org=(%.1f %.1f %.1f) wl=%d rem=%.1f st=%d\n",
	         bs->client, time, name, kind, ctlSame ? "SAME" : "DIFF", o->hops, o->abortF, o->stop, o->stopF,
	         o->hOrg[0], o->hOrg[1], o->hOrg[2], o->hG, o->hWl, o->hWt, o->hRem, o->hSt,
	         o->lF, o->lOrg[0], o->lOrg[1], o->lOrg[2], o->lWl, o->lRem, o->lSt );
}

static msSjOut_t ms_sjOut[2];
static msSjOut_t ms_sjHold;

/* A pending prediction of an arm's origin at 10/20/30 frames, checked against
   the real bot when those frames come (MS_SjCheck, sjpred). */
static msSjPred_t *MS_SjPredAlloc( bot_state_t *bs, int time, int elapsed, const vec3_t goal, int arm ) {
	gclient_t  *cl = g_entities[bs->client].client;
	msSjPred_t *pp = NULL;
	int         i;

	for ( i = 0; i < MS_SJ_PENDING; i++ ) {
		if ( !ms_sjPred[bs->client][i].inuse ) { pp = &ms_sjPred[bs->client][i]; break; }
	}
	if ( !pp ) return NULL;
	memset( pp, 0, sizeof( *pp ) );
	pp->inuse     = qtrue;
	pp->startTime = time;
	pp->arm       = arm;
	pp->haveGoal  = 1;
	VectorCopy( goal, pp->goal0 );
	pp->enemySeen = ( bs->enemy >= 0 ) ? 1 : 0;
	pp->teleBit   = cl->ps.eFlags & EF_TELEPORT_BIT;
	for ( i = 0; i < MS_SJ_H; i++ ) pp->due[i] = time + ms_sjFrames[i] * elapsed;
	return pp;
}

/* The pick at a strafe-jump launch between the controller's own policy L and
   arm W (no jump; the steering core walks and the controller is not asked until
   W's landing frame).  W where L's rollout drops its hop within the first 8
   frames, W is valid (no stop, a world landing, route status 0/4, dry) and W
   reaches the goal at least 50/320 s sooner, R2's margin, or L has no route
   landing at all (no world landing within the cap, or off the route: SAK3/1337
   followed L into slime at err 0 while W landed on the route).  Measured shadow
   (STE/SJS batches): every L abort at f<=8 aborted for real (62/62, out of
   sample 60/60); on clean windows the margin-passing W picks carried +5.5 s of
   the +6.7 s predicted, with W worse at one pick.  would= keeps the earlier
   rule without the margin for comparison.  Returns 1 for W. */
static int MS_SjPick( bot_state_t *bs, int time, int kind, const msSjOut_t *l, const msSjOut_t *w, const msSjOut_t *hd ) {
	const int   early  = ( l->abortF >= 0 && l->abortF <= 8 ) ? 1 : 0;
	const int   wValid = ( !w->stop && w->lF >= 0 && ( w->lSt == 0 || w->lSt == 4 ) && w->lRem >= 0.0f && w->lWl == 0 ) ? 1 : 0;
	const float etaL   = ( l->lF >= 0 && l->lRem >= 0.0f ) ? l->lF * 0.05f + l->lRem / 320.0f : -1.0f;
	const float etaW   = ( w->lF >= 0 && w->lRem >= 0.0f ) ? w->lF * 0.05f + w->lRem / 320.0f : -1.0f;
	const float etaH   = ( hd->lF >= 0 && hd->lRem >= 0.0f ) ? hd->lF * 0.05f + hd->lRem / 320.0f : -1.0f;
	const int   would  = ( kind == SJ_LAUNCH && early && wValid ) ? 1 : 0;
	const int   margin = ( etaW >= 0.0f && ( etaL < 0.0f || etaW < etaL - 50.0f / 320.0f ) ) ? 1 : 0;
	const int   pick   = ( would && margin ) ? 1 : 0;

	Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
	         "cl=%d t=%d sjpick would=%c kind=%d abortL=%d early=%d wValid=%d etaL=%.2f etaW=%.2f etaH=%.2f hopsH=%d abortH=%d margin=%d pick=%c apply=%d\n",
	         bs->client, time, would ? 'W' : 'L', kind, l->abortF, early, wValid,
	         etaL, etaW, etaH, hd->hops, hd->abortF, margin, pick ? 'W' : 'L', ( pick && MS_SJ_APPLY ) ? 1 : 0 );
	return pick;
}

/* Starts the hold that applies arm W from this think to W's landing frame. */
static void MS_SjHoldStart( bot_state_t *bs, int time, int elapsed, const vec3_t goal, const msSjOut_t *w ) {
	gclient_t  *cl = g_entities[bs->client].client;
	msSjHold_t *hs = &ms_sjHoldSt[bs->client];
	msCommit_t *cm = &ms_commit[bs->client];

	if ( cm->active ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim), "cl=%d t=%d drive CANCEL c=%d why=sjhold\n", bs->client, time, cm->cand );
		cm->active = 0;
	}
	memset( hs, 0, sizeof( *hs ) );
	hs->active    = 1;
	hs->startTime = time;
	hs->endTime   = time + w->lF * elapsed;
	hs->elapsed   = elapsed;
	hs->teleBit   = cl->ps.eFlags & EF_TELEPORT_BIT;
	hs->lastLog   = -1;
	VectorCopy( goal, hs->goal );
	Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
	         "cl=%d t=%d sjhold START end=%d lF=%d org=(%.1f %.1f %.1f) wLand=(%.1f %.1f %.1f) wRem=%.1f\n",
	         bs->client, time, hs->endTime, w->lF, cl->ps.origin[0], cl->ps.origin[1], cl->ps.origin[2],
	         w->lOrg[0], w->lOrg[1], w->lOrg[2], w->lRem );
}

/* At a think: ends the hold at its end time, or cancels it where W's rollout
   no longer describes what runs (teleport or respawn, a new steer goal, death).
   A think that changes the goal has already run held; the next one asks the
   controller again. */
static void MS_SjHoldThink( bot_state_t *bs, int time ) {
	gclient_t  *cl = g_entities[bs->client].client;
	msSjHold_t *hs = &ms_sjHoldSt[bs->client];
	vec3_t      g;
	const char *why = NULL;

	if ( !hs->active ) return;
	if ( time >= hs->endTime ) why = "END";
	else if ( ( cl->ps.eFlags & EF_TELEPORT_BIT ) != hs->teleBit ) why = "CANCEL tele";
	else if ( cl->ps.stats[STAT_HEALTH] <= 0 ) why = "CANCEL dead";
	else if ( !BotNav_LastSteerGoal( bs->client, g ) || !VectorCompare( g, hs->goal ) ) why = "CANCEL goal";
	if ( !why ) return;
	hs->active = 0;
	Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim), "cl=%d t=%d sjhold %s start=%d end=%d org=(%.1f %.1f %.1f)\n",
	         bs->client, time, why, hs->startTime, hs->endTime, cl->ps.origin[0], cl->ps.origin[1], cl->ps.origin[2] );
}

static void MS_SjArms( bot_state_t *bs, const bot_input_t *biRaw, int time, int elapsed, const msEntry_t *last ) {
	gclient_t        *cl = g_entities[bs->client].client;
	vec3_t            goal, steer0;
	bot_strafejump_t  sj;
	bot_moveresult_t  mr;
	msSjPred_t       *pp = NULL, *pw = NULL;
	int               kind, ctlSame, fp0;

	if ( cl->ps.groundEntityNum != ENTITYNUM_WORLD || !bs->strafejump_active ) return;
	if ( BotNav_InOmcTransit( bs->client ) ) return;
	if ( !BotNav_LastSteerGoal( bs->client, goal ) || !BotNav_LastSteerDir( bs->client, steer0 ) ) return;
	fp0 = navFindPaths;

	/* Known-answer control: the controller run again on the copy, with the
	   steering core's direction for the move direction, decides this launch. */
	memcpy( &ms_bsScratch, bs, sizeof( ms_bsScratch ) );
	memset( &mr, 0, sizeof( mr ) );
	VectorCopy( steer0, mr.movedir );
	BotNav_RollBegin( bs->client );
	BotStrafeJumpSimulated( qtrue );
	BotStrafeJumpCheck( &ms_bsScratch, &mr, &sj );
	BotStrafeJumpSimulated( qfalse );
	kind    = sj.kind;
	ctlSame = ( sj.kind != SJ_NONE && fabs( AngleDifference( sj.angles[YAW], bs->strafejump_angles[YAW] ) ) < 0.01f ) ? 1 : 0;

	pp = MS_SjPredAlloc( bs, time, elapsed, goal, 'L' );

	MS_SjRoll( bs, biRaw, time, elapsed, last, goal, steer0, MS_SJF0_REAL, 1, 0, 1, pp, &ms_sjOut[0] );
	MS_SjArmLog( bs, time, "L", kind, ctlSame, &ms_sjOut[0] );
	/* W's prediction is kept only where W is applied (checked where it runs).
	   Trace 2: per-think sjtrW rows of arm W (measurement only). */
	pw = MS_SjPredAlloc( bs, time, elapsed, goal, 'W' );
	MS_SjRoll( bs, biRaw, time, elapsed, last, goal, steer0, MS_SJF0_NOJUMP, 0, 0, 2, pw, &ms_sjOut[1] );
	MS_SjArmLog( bs, time, "W", kind, ctlSame, &ms_sjOut[1] );
	/* Hold arm H: no jump now, the controller back from frame 10 (ctl 11).  It
	   shows whether walking for one short window suffices, or whether the
	   controller relaunches into the same abort as soon as it is asked again. */
	MS_SjRoll( bs, biRaw, time, elapsed, last, goal, steer0, MS_SJF0_NOJUMP, 11, 0, 0, NULL, &ms_sjHold );
	MS_SjArmLog( bs, time, "H", kind, ctlSame, &ms_sjHold );
	if ( MS_SjPick( bs, time, kind, &ms_sjOut[0], &ms_sjOut[1], &ms_sjHold ) && MS_SJ_APPLY ) {
		MS_SjHoldStart( bs, time, elapsed, goal, &ms_sjOut[1] );
		if ( pp ) pp->ctf = 1;
		if ( pw ) pw->app = 1;
	} else if ( pw ) {
		pw->inuse = qfalse;
	}
	/* Control for the counterfactual arm: frame 0 built from the raw input as
	   at a refused launch; on an admitted launch it must reproduce L. */
	MS_SjRoll( bs, biRaw, time, elapsed, last, goal, steer0, MS_SJF0_LAUNCH, 1, 0, 0, NULL, &ms_sjOut[1] );
	MS_SjArmLog( bs, time, "C", ms_sjOut[1].kind0, ctlSame, &ms_sjOut[1] );
	Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim), "cl=%d t=%d sjarm findpaths=%d\n", bs->client, time, navFindPaths - fp0 );
}

/*
===========================================================================
Counterfactual veto arm (shadow)

At the first think of a streak where one launch check refused the real bot's
ground launch, arm V launches anyway with that one check skipped (on the ground
and in the air, for the whole arm), and arm W does not jump.  Both are scored
at V's first touchdown: route length left to the goal from each, liquid, route
status.  The checks' measured sites are the known answers: V must lose there.
Nothing is applied.
===========================================================================
*/
static int ms_sjVetoPrev[MS_SIM_CLIENTS];

static void MS_SjVeto( bot_state_t *bs, const bot_input_t *biRaw, int time, int elapsed, const msEntry_t *last ) {
	gclient_t *cl = g_entities[bs->client].client;
	vec3_t     goal, steer0, wOrg;
	int        veto, vt, prev, fp0, links[6], vSt = -1, wSt = -1, wF, wWl;
	float      vRem = -1.0f, wRem = -1.0f;
	msSjOut_t *v = &ms_sjOut[0], *w = &ms_sjOut[1];

	veto = BotStrafeJumpLastVeto( bs->client, &vt );
	if ( !veto || vt != time ) return;
	prev = ms_sjVetoPrev[bs->client];
	ms_sjVetoPrev[bs->client] = time;
	if ( prev > 0 && time - prev <= 2 * elapsed ) return;    /* not the first think of the streak */
	if ( cl->ps.groundEntityNum != ENTITYNUM_WORLD ) return;
	if ( BotNav_InOmcTransit( bs->client ) ) return;
	if ( !BotNav_LastSteerGoal( bs->client, goal ) || !BotNav_LastSteerDir( bs->client, steer0 ) ) return;
	fp0 = navFindPaths;

	MS_SjRoll( bs, biRaw, time, elapsed, last, goal, steer0, MS_SJF0_LAUNCH, 1, veto, 0, NULL, v );
	if ( !v->launched ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
		         "cl=%d t=%d sjveto v=%d org=(%.1f %.1f %.1f) blocked kind=%d by=%d\n",
		         bs->client, time, veto, cl->ps.origin[0], cl->ps.origin[1], cl->ps.origin[2], v->kind0, v->veto0 );
		return;
	}
	if ( v->tdF > 0 ) vRem = BotNav_RouteRemaining( bs->client, v->tdOrg, goal, &vSt, links );
	/* The real bot walks here (its launch was refused), so W's origin at 10/20/30
	   frames is checked against it: the W prediction qualified where W is what ran. */
	MS_SjRoll( bs, biRaw, time, elapsed, last, goal, steer0, MS_SJF0_NOJUMP, 0, 0, 0,
	           MS_SjPredAlloc( bs, time, elapsed, goal, 'W' ), w );
	wF = ( v->tdF > 0 ) ? v->tdF : v->nAt;
	if ( wF > w->nAt ) wF = w->nAt;
	VectorCopy( w->orgAt[wF], wOrg );
	wWl = w->wlAt[wF];
	wRem = BotNav_RouteRemaining( bs->client, wOrg, goal, &wSt, links );
	Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
	         "cl=%d t=%d sjveto v=%d org=(%.1f %.1f %.1f) V td f=%d org=(%.1f %.1f %.1f) wl=%d wt=%x rem=%.1f st=%d hops=%d abort=%d stop=%d@%d"
	         " | W f=%d org=(%.1f %.1f %.1f) wl=%d rem=%.1f st=%d stop=%d@%d | hz V rem=%.1f st=%d wl=%d W rem=%.1f st=%d wl=%d findpaths=%d\n",
	         bs->client, time, veto, cl->ps.origin[0], cl->ps.origin[1], cl->ps.origin[2],
	         v->tdF, v->tdOrg[0], v->tdOrg[1], v->tdOrg[2], v->tdWl, v->tdWt, vRem, vSt, v->hops, v->abortF, v->stop, v->stopF,
	         wF, wOrg[0], wOrg[1], wOrg[2], wWl, wRem, wSt, w->stop, w->stopF,
	         v->hRem, v->hSt, v->hWl, w->hRem, w->hSt, w->hWl, navFindPaths - fp0 );
}

/* Whether the movement seam should skip the strafe-jump controller at this
   think: a hold that started at an earlier think and has not ended. */
int G_BotMotionSim_SjHeld( struct bot_state_s *bs, int time ) {
	const msSjHold_t *hs;
	if ( !bs || bs->client < 0 || bs->client >= MS_SIM_CLIENTS ) return 0;
	hs = &ms_sjHoldSt[bs->client];
	return ( hs->active && time > hs->startTime && time < hs->endTime ) ? 1 : 0;
}

/* Apply a committed plan to this frame's input.  Returns 1 when the input was
   changed.  A think inside the window that did not confirm the plan
   (ineligible, or a replan trigger) cancels it. */
int G_BotMotionSim_Drive( struct bot_state_s *bs, const struct bot_input_s *biRaw, usercmd_t *ucmd, int time, int elapsed ) {
	msCommit_t  *cm;
	int          f;
	bot_input_t  b;
	bot_input_t *bi = &b;

	if ( !bs || !biRaw || !ucmd || bs->client < 0 || bs->client >= MS_SIM_CLIENTS ) return 0;
	{
		/* A strafe-jump hold: the pick think's two frames (the think and the frame
		   after it, which reuses its input) go out without jump or forward, built as
		   arm W's frame 0; later thinks skip the controller at the movement seam. */
		msSjHold_t *hs = &ms_sjHoldSt[bs->client];
		if ( hs->active && time >= hs->startTime && time < hs->startTime + 2 * hs->elapsed ) {
			const int fw0 = ucmd->forwardmove, up0 = ucmd->upmove;
			b = *biRaw;
			b.actionflags = MS_SjWalkFlags( b.actionflags );
			BotInputToUserCommand( &b, ucmd, bs->cur_ps.delta_angles, time );
			if ( hs->lastLog != time ) {
				hs->lastLog = time;
				Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim), "cl=%d t=%d sjhold FRAME f=%d cmd fw=%d->%d up=%d->%d\n",
				         bs->client, time, ( time - hs->startTime ) / hs->elapsed, fw0, ucmd->forwardmove, up0, ucmd->upmove );
			}
			return 1;
		}
	}
	cm = &ms_commit[bs->client];
	if ( !cm->active ) return 0;
	b = *biRaw;
	/* BotAIStartFrame can run again within one server frame (elapsed 0); each run
	   rebuilds and resubmits the command, and the last one is what physics reads.
	   Re-apply this frame's plan input on those runs. */
	if ( elapsed <= 0 ) {
		if ( cm->applyTime != time ) return 0;
		VectorCopy( cm->dir, b.dir );
		b.speed = cm->speed;
		if ( cm->applyF >= 2 ) b.actionflags &= ~( ACTION_JUMP | ACTION_DELAYEDJUMP );
		BotInputToUserCommand( &b, ucmd, bs->cur_ps.delta_angles, time );
		return 1;
	}
	f = ( time - cm->startTime ) / elapsed;
	if ( f < 0 || f >= cm->endFrame ) {
		cm->active = 0;
		return 0;
	}
	if ( time - cm->lastThink >= 100 ) {
		Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim), "cl=%d t=%d drive CANCEL c=%d f=%d why=%s\n",
		         bs->client, time, cm->cand, f, cm->why );
		cm->active = 0;
		return 0;
	}
	VectorCopy( cm->dir, bi->dir );
	bi->speed = cm->speed;
	if ( f >= 2 ) bi->actionflags &= ~( ACTION_JUMP | ACTION_DELAYEDJUMP );
	cm->applyTime = time;
	cm->applyF    = f;
	{
		int fw0 = ucmd->forwardmove, rt0 = ucmd->rightmove;
		BotInputToUserCommand( bi, ucmd, bs->cur_ps.delta_angles, time );
		Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim), "cl=%d t=%d drive FRAME c=%d f=%d dir=(%.2f %.2f) cmd=(%d %d)->(%d %d)\n",
		         bs->client, time, cm->cand, f, b.dir[0], b.dir[1], fw0, rt0, ucmd->forwardmove, ucmd->rightmove );
	}
	return 1;
}

typedef struct {
	float     lastLtime;
	qboolean  haveCmdPred;
	int       predCmdTime;
	usercmd_t predCmd;
	qboolean  havePosPred;
	int       predPosTime;
	vec3_t    predOrigin;
	int       predSj;
	int       predTouched;
} msInput_t;

static msInput_t   ms_in[MAX_CLIENTS];

// Client slots can be reassigned before the first think of the next level.
void G_BotMotionSim_ResetLevel( void ) {
	memset( ms_bots, 0, sizeof(ms_bots) );
	memset( ms_roll, 0, sizeof(ms_roll) );
	memset( ms_commit, 0, sizeof(ms_commit) );
	memset( ms_sjHoldSt, 0, sizeof(ms_sjHoldSt) );
	memset( ms_sjPred, 0, sizeof(ms_sjPred) );
	memset( ms_sjVetoPrev, 0, sizeof(ms_sjVetoPrev) );
	memset( ms_in, 0, sizeof(ms_in) );
}

void G_BotMotionSim_Input( struct bot_state_s *bs, const struct bot_input_s *biRaw, int time, int elapsed ) {
	msInput_t *st;
	gclient_t *cl;
	qboolean   think;
	int        cn;

	if ( !bs || !biRaw || elapsed <= 0 ) {
		return;
	}
	cn = bs->client;
	if ( cn < 0 || cn >= MAX_CLIENTS || !g_entities[cn].client ) {
		return;
	}
	if ( cn >= MS_SIM_CLIENTS ) {
		return;
	}
	cl = g_entities[cn].client;
	st = &ms_in[cn];
	think = ( bs->ltime != st->lastLtime ) ? qtrue : qfalse;
	st->lastLtime = bs->ltime;

	/* The frame after a think: its command against the prediction. */
	if ( st->haveCmdPred && time == st->predCmdTime ) {
		const usercmd_t *a = &bs->lastucmd;
		const usercmd_t *p = &st->predCmd;
		Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
		         "cl=%d t=%d cmdB %s fw=%d/%d rt=%d/%d up=%d/%d dpitch=%d dyaw=%d btn=%d/%d sj=%d\n",
		         cn, time,
		         ( a->forwardmove == p->forwardmove && a->rightmove == p->rightmove &&
		           a->upmove == p->upmove && a->angles[0] == p->angles[0] &&
		           a->angles[1] == p->angles[1] && a->buttons == p->buttons ) ? "SAME" : "DIFF",
		         a->forwardmove, p->forwardmove, a->rightmove, p->rightmove,
		         a->upmove, p->upmove, (short)( a->angles[0] - p->angles[0] ),
		         (short)( a->angles[1] - p->angles[1] ), a->buttons, p->buttons, st->predSj );
	}
	if ( st->haveCmdPred && time >= st->predCmdTime ) {
		st->haveCmdPred = qfalse;
	}

	if ( !think ) {
		return;
	}

	MS_SjHoldThink( bs, time );
	MS_RollCheck( bs, biRaw, time );
	MS_SjCheck( bs, biRaw, time );

	/* The steering core's dry prediction for this think against the real call. */
	{
		int   tr, gc, os, outs, bns, bm;
		float dd;
		if ( BotNav_SteerDryResult( cn, time, &tr, &gc, &os, &outs, &bns, &dd, &bm ) ) {
			Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
			         "cl=%d t=%d steerB %s trunc=%d goalchg=%d org=%d out=%d bn=%d bnmask=%x ddir=%.2f sj=%d tr=%d\n",
			         cn, time, ( !tr && outs && bns ) ? "SAME" : "DIFF", tr, gc, os, outs, bns, bm, dd,
			         bs->strafejump_active ? 1 : 0, BotNav_InOmcTransit( cn ) ? 1 : 0 );
		}
	}

	/* The state at this think is the result of the two predicted frames. */
	if ( st->havePosPred ) {
		if ( time == st->predPosTime ) {
			vec3_t d;
			char   flags[4];
			int    n = 0;
			VectorSubtract( cl->ps.origin, st->predOrigin, d );
			if ( cl->ps.groundEntityNum != ENTITYNUM_WORLD &&
			     cl->ps.groundEntityNum != ENTITYNUM_NONE ) flags[n++] = 'G';
			if ( st->predTouched ) flags[n++] = 'E';
			if ( n == 0 ) flags[n++] = '-';
			flags[n] = '\0';
			Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
			         "cl=%d t=%d pos100 err=%.2f:%s sj=%d\n", cn, time, VectorLength( d ),
			         flags, st->predSj );
		}
		st->havePosPred = qfalse;
	}

	if ( ms_bots[cn].count == 0 || cl->ps.pm_type != PM_NORMAL ) {
		return;
	}

	/* Next frame's view and command: the view model on a copy, the think's input. */
	{
		bot_input_t       bi = *biRaw;
		const msEntry_t  *last = MS_Entry( &ms_bots[cn], 1 );
		playerState_t     ps;
		pmove_t           sim;
		int               f, t;

		memcpy( &ms_bsScratch, bs, sizeof( ms_bsScratch ) );
		/* BotUpdateInput takes the delta angles off after this call and puts them
		   back at the start of the next frame: the same round trip, same rounding. */
		for ( f = 0; f < 3; f++ ) {
			ms_bsScratch.viewangles[f] = AngleMod( AngleMod( ms_bsScratch.viewangles[f] -
				SHORT2ANGLE( bs->cur_ps.delta_angles[f] ) ) + SHORT2ANGLE( bs->cur_ps.delta_angles[f] ) );
		}
		BotViewIntegrate( &ms_bsScratch, (float)elapsed / 1000.0f, time + elapsed );
		VectorCopy( ms_bsScratch.viewangles, bi.viewangles );
		BotInputToUserCommand( &bi, &st->predCmd, bs->cur_ps.delta_angles, time + elapsed );
		st->predCmdTime = time + elapsed;
		st->haveCmdPred = qtrue;
		st->predSj      = bs->strafejump_active ? 1 : 0;

		/* Two frames of physics: this frame's actual command, then the predicted one. */
		ps = cl->ps;
		ms_touchedEntity = 0;
		for ( f = 0; f < 2; f++ ) {
			memset( &sim, 0, sizeof( sim ) );
			sim.ps            = &ps;
			sim.cmd           = ( f == 0 ) ? bs->lastucmd : st->predCmd;
			/* ClientThink_real runs a bot command at level.time of the NEXT game
			   frame, one frame after the bot frame stamped it: each step is one
			   frame past the state's own commandTime. */
			sim.cmd.serverTime = ps.commandTime + elapsed;
			sim.tracemask     = last->tracemask;
			sim.pmove_fixed   = last->pmove_fixed;
			sim.pmove_msec    = last->pmove_msec;
			sim.pmove_flags   = last->pmove_flags;
			sim.trace         = MS_Trace;
			sim.pointcontents = trap_PointContents;
			Pmove( &sim );
			for ( t = 0; t < sim.numtouch; t++ ) {
				if ( sim.touchents[t] != ENTITYNUM_WORLD ) ms_touchedEntity = 1;
			}
		}
		VectorCopy( ps.origin, st->predOrigin );
		st->predTouched = ms_touchedEntity;
		st->predPosTime = time + 2 * elapsed;
		st->havePosPred = qtrue;
		BotNav_SteerDryPredict( cn, st->predOrigin, bs->velocity, st->predPosTime );
	}
	MS_RollStart( bs, biRaw, time, elapsed, MS_Entry( &ms_bots[cn], 1 ), 0 );
	MS_RollStart( bs, biRaw, time, elapsed, MS_Entry( &ms_bots[cn], 1 ), 1 );
	MS_Candidates( bs, biRaw, time, elapsed, MS_Entry( &ms_bots[cn], 1 ) );
	MS_SjArms( bs, biRaw, time, elapsed, MS_Entry( &ms_bots[cn], 1 ) );
	MS_SjVeto( bs, biRaw, time, elapsed, MS_Entry( &ms_bots[cn], 1 ) );
}
