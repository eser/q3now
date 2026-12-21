// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#ifndef G_BOT_MOTIONSIM_H
#define G_BOT_MOTIONSIM_H

/*
===========================================================================
g_bot_motionsim.h — Pmove replay for bot motion planning.

A bot that plans its movement predicts where an input takes it by running the
real player physics (Pmove) on a copy of its player state.  Before that
prediction may steer anything it has to be shown to match what the server
actually does with the same input.  This module records, per bot, the player
state and usercmd handed to each real Pmove, replays the recorded commands on
a copy from K frames back, and reports the distance between the replayed and
the actual origin on channel botlib.nav.sim (DEBUG).

On top of that replay it scores candidate input programs at each eligible
think and, when one reaches the goal measurably sooner than the bot's own
input, commits it as a short plan: G_BotMotionSim_Drive then writes that
plan's move into the bot's usercmd.  That is the only game state it changes.
===========================================================================
*/

void G_BotMotionSim_ResetLevel( void );

/* Called from ClientThink_real for SVF_BOT clients, immediately before the
   real Pmove, with the pmove the server is about to run. */
void G_BotMotionSim_Frame( gentity_t *ent, const pmove_t *pmReal );

/* Called from BotUpdateInput on every frame with time advancing, after the
   usercmd is built (bs->lastucmd), with the bot input as read from the EA
   before conversion.  Declared only where botlib.h is in scope. */
#ifdef BOTLIB_API_VERSION
struct bot_state_s;
void G_BotMotionSim_Input( struct bot_state_s *bs, const struct bot_input_s *biRaw, int time, int elapsed );
/* Applies a committed plan to this frame's usercmd; returns 1 when it did. */
int  G_BotMotionSim_Drive( struct bot_state_s *bs, const struct bot_input_s *biRaw, usercmd_t *ucmd, int time, int elapsed );
/* 1 while a strafe-jump hold (arm W applied) owns this think: the movement
   seam then leaves the strafe-jump controller unasked. */
int  G_BotMotionSim_SjHeld( struct bot_state_s *bs, int time );
#endif

#endif /* G_BOT_MOTIONSIM_H */
