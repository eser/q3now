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
#include "../../../botlib/botlib.h"
#include "../../../botlib/be_aas.h"
#include "../../../botlib/be_ai_goal.h"
#include "../../../botlib/be_ai_move.h"
#include "../../ai_main.h"
#include "../../g_bot_nav.h"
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

#define MS_AFLAGS_PLAN ( ACTION_CROUCH | ACTION_WALK )

static void MS_RotZ( const vec3_t in, float deg, vec3_t out ) {
	float s, c, a = DEG2RAD( deg );
	s = sin( a );
	c = cos( a );
	out[0] = in[0] * c - in[1] * s;
	out[1] = in[0] * s + in[1] * c;
	out[2] = in[2];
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
	vec3_t     cdir[MS_CANDS], cend[MS_CANDS];
	msCommit_t *cm = &ms_commit[bs->client];
	qboolean   held = qfalse;

	Q_strncpyz( ms_commit[bs->client].why, "mover", sizeof( ms_commit[bs->client].why ) );
	if ( cl->ps.groundEntityNum != ENTITYNUM_WORLD && cl->ps.groundEntityNum != ENTITYNUM_NONE ) return;
	Q_strncpyz( ms_commit[bs->client].why, bs->strafejump_active ? "sj" : "transit", sizeof( ms_commit[bs->client].why ) );
	if ( BotNav_InOmcTransit( bs->client ) || bs->strafejump_active ) return;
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
		int           f, t, stop = 0, settled = 0, ent = 0, cmdSame = -1, status, links[6];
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
				if ( sim.touchents[t] != ENTITYNUM_WORLD ) ent = 1;
			}
			if ( f == 9 ) VectorCopy( ps.origin, o10 );
			if ( f >= minFrame && ps.groundEntityNum == ENTITYNUM_WORLD ) {
				settled = f + 1;
				break;
			}
		}
		if ( settled ) {
			rem = BotNav_RouteRemaining( bs->client, ps.origin, goal, &status, links );
			if ( c == 0 ) { c0rem = rem; minFrame = settled - 1; }
			else if ( c0rem > 0.0f && rem >= 0.0f && rem < c0rem - 50.0f ) BotNav_RouteDump( bs->client, time, c );
		} else {
			memset( links, 0, sizeof( links ) );
			rem = -1.0f;
			status = stop ? 10 + stop : 9;   /* truncated / unsettled at the cap */
		}
		valid[c] = ( settled && rem >= 0.0f && ( status == 0 || status == 4 ) && !ent ) ? 1 : 0;
		eta[c]   = settled * 0.05f + rem / 320.0f;
		setl[c]  = settled;
		memcpy( lk[c], links, sizeof( links ) );
		VectorCopy( candDir, cdir[c] );
		VectorCopy( ps.origin, cend[c] );
		Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim),
		         "cl=%d t=%d cand c=%d rem=%.1f st=%d settle=%d ent=%d cmd0=%d o10=(%.1f %.1f %.1f) end=(%.1f %.1f %.1f) links=%d,%d,%d,%d,%d,%d\n",
		         bs->client, time, c, rem, status, settled, ent, cmdSame,
		         o10[0], o10[1], o10[2], ps.origin[0], ps.origin[1], ps.origin[2],
		         links[0], links[1], links[2], links[3], links[4], links[5] );
	}
	Com_Log( SEV_DEBUG, LOG_CH(ch_botnav_sim), "cl=%d t=%d cand findpaths=%d\n", bs->client, time, navFindPaths - fp0 );

	/* Rule R2: the real input's rollout must be valid; the best valid candidate
	   (the jump program c5 stays shadow-only) must reach a route ETA at least
	   50u/320 sooner over the same route links.  Dropping the link-signature
	   condition was measured on 2026-12-16 (LKS): five of six pit seeds gained,
	   but the changed trajectory exposed a strafe-jump overshoot into liquid on
	   the sixth, so the condition stays until the strafe-jump decision is itself
	   simulated. */
	if ( held || !valid[0] ) return;
	{
		int best = -1;
		for ( c = 1; c < MS_CANDS; c++ ) {
			if ( c == 5 || !valid[c] || memcmp( lk[c], lk[0], sizeof( lk[0] ) ) ) continue;
			if ( best < 0 || eta[c] < eta[best] ) best = c;
		}
		if ( best < 0 || eta[best] >= eta[0] - 50.0f / 320.0f ) return;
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

/* Apply a committed plan to this frame's input.  Returns 1 when the input was
   changed.  A think inside the window that did not confirm the plan
   (ineligible, or a replan trigger) cancels it. */
int G_BotMotionSim_Drive( struct bot_state_s *bs, const struct bot_input_s *biRaw, usercmd_t *ucmd, int time, int elapsed ) {
	msCommit_t  *cm;
	int          f;
	bot_input_t  b;
	bot_input_t *bi = &b;

	if ( !bs || !biRaw || !ucmd || bs->client < 0 || bs->client >= MS_SIM_CLIENTS ) return 0;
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

	MS_RollCheck( bs, biRaw, time );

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
}
