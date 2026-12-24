// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Read-only observer linked into a disposable gamesv module.
#include "g_behavior.h"
#include "botlib/botlib.h"
#include "botlib/be_aas.h"
#include "botlib/be_ea.h"
#include "botlib/be_ai_char.h"
#include "botlib/be_ai_chat.h"
#include "botlib/be_ai_gen.h"
#include "botlib/be_ai_goal.h"
#include "botlib/be_ai_move.h"
#include "botlib/be_ai_weap.h"
#include "ai_main.h"

static void wired_match_sample(void) {
	static int next;
	if (level.time < next) return;
	next = level.time + 100;
	for (int i = 0; i < level.num_entities; ++i) {
		gentity_t *e = &g_entities[i];
		if (!e->inuse || e->health <= 0) continue;
		gclient_t *c = e->client;
		int enemy = ENTITYNUM_NONE;
		char kind;
		if (c) {
			if (c->pers.connected != CON_CONNECTED || c->sess.sessionTeam == TEAM_SPECTATOR) continue;
			kind = (e->r.svFlags & SVF_BOT) ? 'B' : 'P';
			if (kind == 'B' && botstates[i]) enemy = botstates[i]->enemy;
		} else if ((e->flags & FL_Q1MONSTER) && e->behaviorState) {
			kind = 'M';
			enemy = e->behaviorState->enemy;
		} else continue;
		Com_Log(SEV_INFO, LOG_CH(ch_game), "MATCH41 %d %c %d %.1f %.1f %.1f %d %d %d %d %d %d\n",
		        level.time, kind, i, e->r.currentOrigin[0], e->r.currentOrigin[1], e->r.currentOrigin[2],
		        e->health, enemy, c ? c->accuracy_shots : 0, c ? c->accuracy_hits : 0,
		        c ? c->ps.persistant[PERS_SCORE] : 0, c ? c->lasthurt_client : -1);
	}
}
