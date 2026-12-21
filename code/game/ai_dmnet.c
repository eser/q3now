// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//

/*****************************************************************************
 * name:		ai_dmnet.c
 *
 * desc:		Quake3 bot AI
 *
 * $Archive: /MissionPack/code/game/ai_dmnet.c $
 *
 *****************************************************************************/

#include "g_local.h"
#include "../botlib/botlib.h"
#include "../botlib/be_aas.h"
#include "../botlib/be_ea.h"
#include "../botlib/be_ai_char.h"
#include "../botlib/be_ai_chat.h"
#include "../botlib/be_ai_gen.h"
#include "../botlib/be_ai_goal.h"
#include "../botlib/be_ai_move.h"
#include "../botlib/be_ai_weap.h"
#include "ai_movement.h"
//
#include "ai_main.h"
#include "ai_dmq3.h"
#include "ai_chat.h"
#include "ai_cmd.h"
#include "ai_dmnet.h"
#include "ai_team.h"
#include "wired/bots/g_bot_scripts.h"
#include "wired/bots/g_wiredintel.h"
#include "wired/bots/g_sequenced_goal.h"
#include "../qcommon/q_feats.h"
#if FEAT_RECAST_NAVMESH
#include "g_bot_nav.h"

/* ── Recast-mode replacements for AAS-dependent bot traps ─────────────────
 * BotTouchingGoal calls AAS_PresenceTypeBoundingBox which fatals without
 * aasworld loaded.  Replicate the AABB test with hardcoded Q3 PRESENCE_NORMAL
 * player bounds — compile-time constants, no AAS data required.
 * BotItemGoalInVisButNotVisible calls AAS_EntityInfo; under Recast, item
 * liveness is tracked via g_entities[], so always return false (not-invisible).
 * These #defines scope to ai_dmnet.c only. */
static qboolean BotNavTouchingGoal( const vec3_t origin, const bot_goal_t *goal ) {
	/* Q3 PRESENCE_NORMAL: mins {-15,-15,-24} maxs {15,15,32} */
	static const float pMins[3] = { -15.f, -15.f, -24.f };
	static const float pMaxs[3] = {  15.f,  15.f,  32.f };
	int i;
	for ( i = 0; i < 3; i++ ) {
		float lo = goal->origin[i] + goal->mins[i] - pMaxs[i];
		float hi = goal->origin[i] + goal->maxs[i] - pMins[i];
		if ( origin[i] < lo || origin[i] > hi ) return qfalse;
	}
	return qtrue;
}
#define trap_BotTouchingGoal(o, g)                        BotNavTouchingGoal(o, g)
/* "The goal isn't there": the AAS version traced eye -> goal and, when the line was
 * clear, called the item gone if its entity had no recent update (an EF_NODRAW
 * item is not sent, so it stops updating).  Under Recast the game state answers
 * the same question directly — see WiredIntel_ItemGoalGone, which also refuses
 * non-item goals and items still worth waiting for.  The line-of-sight half is
 * kept so a bot does not "know" about a pickup behind a wall.  This was hardwired
 * to qfalse, so an item another player took stayed the bot's goal until a touch
 * or the 20 s ltg timeout. */
static qboolean BotNavItemGoalGone( int viewer, const vec3_t eye, const bot_goal_t *goal ) {
	bsp_trace_t trace;
	vec3_t mid;
	if ( !( goal->flags & GFL_ITEM ) || !WiredIntel_ItemGoalGone( goal ) ) {
		return qfalse;
	}
	VectorAdd( goal->mins, goal->maxs, mid );
	VectorScale( mid, 0.5f, mid );
	VectorAdd( goal->origin, mid, mid );
	BotAI_Trace( &trace, (float *)eye, NULL, NULL, mid, viewer, CONTENTS_SOLID );
	return ( trace.fraction >= 1.0f ) ? qtrue : qfalse;
}
#define trap_BotItemGoalInVisButNotVisible(e, eye, va, g) BotNavItemGoalGone(e, eye, g)
#endif
//data file headers
#include "../qcommon/wired/bot_characteristics.h"			//characteristics
#include "inv.h"			//indexes into the inventory
#include "syn.h"			//synonyms
#include "match.h"			//string matching types and vars

// for the voice chats
#include "../qcommon/menudef.h"
LOG_DECLARE_CHANNEL( ch_botlib, "botlib" );
LOG_DECLARE_CHANNEL( ch_botai, "botlib.ai" );

//goal flag GFL_AIR: see ai_main.h (shared with the nav follower)

int numnodeswitches;
char nodeswitch[MAX_NODESWITCHES+1][144];

#define LOOKAHEAD_DISTANCE			300

/*
==================
BotResetNodeSwitches
==================
*/
void BotResetNodeSwitches(void) {
	numnodeswitches = 0;
}

/*
==================
BotDumpNodeSwitches
==================
*/
void BotDumpNodeSwitches(bot_state_t *bs) {
	char netname[MAX_NETNAME];

	ClientName(bs->client, netname, sizeof(netname));
	BotAI_Print(PRT_MESSAGE, "%s at %1.1f switched more than %d AI nodes\n", netname, FloatTime(), MAX_NODESWITCHES);
	for (int i = 0; i < numnodeswitches; i++) {
		BotAI_Print(PRT_MESSAGE, "%s", nodeswitch[i]);
	}
	BotAI_Print(PRT_FATAL, "");
}

/*
==================
BotRecordNodeSwitch
==================
*/
void BotRecordNodeSwitch(bot_state_t *bs, char *node, char *str, char *s) {
	char netname[MAX_NETNAME];

	ClientName(bs->client, netname, sizeof(netname));
	Com_sprintf(nodeswitch[numnodeswitches], 144, "%s at %2.1f entered %s: %s from %s\n", netname, FloatTime(), node, str, s);
#ifdef DEBUG
	if (0) {
		BotAI_Print(PRT_MESSAGE, "%s", nodeswitch[numnodeswitches]);
	}
#endif //DEBUG
	numnodeswitches++;
}

// ── AI composite tree substrate ───────────────────────────────────────────
//
// See ai_main.h for the type/contract documentation. The substrate below
// provides the vocabulary (three composite kinds) and the dispatch mechanics,
// plus the byte-identical pass-through root wiring. This landing does NOT move
// any scattered in-node arbitration into the tree; the root simply reproduces
// bs->ainode's current selection.

/*
==================
AI_LeafInit

Initialize a leaf node that wraps an existing AINode_X function pointer.
==================
*/
void AI_LeafInit(aiNode_t *node, int (*fn)(bot_state_t *bs), aiNodePre_t pre, const char *name) {
	memset(node, 0, sizeof(*node));
	node->tick = AI_LeafTick;
	node->pre = pre;
	node->name = name;
	node->u.leaf.fn = fn;
}

/*
==================
AI_LeafTick

Unified tick for a leaf: run the wrapped AINode_X and return its qtrue/qfalse.
==================
*/
int AI_LeafTick(bot_state_t *bs, aiNode_t *self) {
	return self->u.leaf.fn(bs);
}

/*
==================
AI_CompositeInit

Initialize a composite node of the given arbitration kind. hysteresisMargin is
the PRIORITIZED dwell time (ms) a higher-priority challenger must remain
eligible before it displaces the incumbent; it is ignored by the other kinds.
==================
*/
void AI_CompositeInit(aiNode_t *node, aiCompositeKind_t kind, const char *name, float hysteresisMargin) {
	memset(node, 0, sizeof(*node));
	node->tick = AI_CompositeTick;
	node->pre = NULL;
	node->name = name;
	node->u.composite.kind = kind;
	node->u.composite.numChildren = 0;
	node->u.composite.incumbent = -1;
	node->u.composite.challenger = -1;
	node->u.composite.challengeStart = 0.0f;
	node->u.composite.hysteresisMargin = hysteresisMargin;
}

/*
==================
AI_CompositeAddChild
==================
*/
void AI_CompositeAddChild(aiNode_t *node, aiNode_t *child) {
	aiComposite_t *c = &node->u.composite;
	if (c->numChildren >= AI_MAX_COMPOSITE_CHILDREN) {
		BotAI_Print(PRT_ERROR, "AI_CompositeAddChild: composite '%s' full\n",
			node->name ? node->name : "?");
		return;
	}
	c->children[c->numChildren++] = child;
}

/*
==================
AI_ChildEligible

A child is eligible when it has no precondition (always) or its precondition
passes this tick.
==================
*/
static int AI_ChildEligible(bot_state_t *bs, aiNode_t *child) {
	if (!child->pre) return qtrue;
	return child->pre(bs, child);
}

/*
==================
AI_CompositeTick

Select and run child(ren) per the composite kind. Returns the leaf qtrue/qfalse
semantics (qtrue = done this frame, qfalse = a transition happened, run next):

  PRIORITIZED     — children are stored in priority order (index 0 highest). The
                    incumbent (chosen last tick) keeps the slot while its own
                    precondition still passes UNLESS a strictly higher-priority
                    child has been eligible continuously for hysteresisMargin ms.
                    If the incumbent loses its precondition it is replaced
                    immediately by the highest-priority eligible child.
  SIMULTANEOUS    — run EVERY eligible child this tick. The composite is "done"
                    (qtrue) only if every child that ran reported done; if any
                    child transitioned (qfalse) the composite reports qfalse.
  FIRST_AVAILABLE — run the first eligible child and stop; no hysteresis, no
                    incumbent tracking. Returns that child's result (qtrue if no
                    child was eligible — nothing to do this frame).
==================
*/
int AI_CompositeTick(bot_state_t *bs, aiNode_t *self) {
	aiComposite_t *c = &self->u.composite;
	int i;

	switch (c->kind) {
	case AI_COMPOSITE_PRIORITIZED: {
		int best = -1;			// highest-priority eligible child this tick
		int chosen;

		for (i = 0; i < c->numChildren; i++) {
			if (AI_ChildEligible(bs, c->children[i])) { best = i; break; }
		}

		// No eligible child at all: nothing runs, clear incumbent.
		if (best < 0) {
			c->incumbent = -1;
			c->challenger = -1;
			return qtrue;
		}

		// Is the incumbent still eligible? (index valid and precondition holds)
		int incumbentEligible = (c->incumbent >= 0 && c->incumbent < c->numChildren
			&& AI_ChildEligible(bs, c->children[c->incumbent]));

		if (!incumbentEligible) {
			// Incumbent lost its precondition (or none yet): take the best now.
			chosen = best;
			c->challenger = -1;
			c->challengeStart = 0.0f;
		} else if (best >= c->incumbent) {
			// No strictly-higher-priority challenger: incumbent wins, hysteresis idle.
			chosen = c->incumbent;
			c->challenger = -1;
			c->challengeStart = 0.0f;
		} else {
			// A strictly-higher-priority child (best < incumbent) is eligible.
			// It only displaces the incumbent after persisting hysteresisMargin ms.
			if (c->challenger != best) {
				c->challenger = best;
				c->challengeStart = FloatTime();
			}
			// FloatTime() is seconds; margins are expressed in ms.
			if ((FloatTime() - c->challengeStart) * 1000.0f >= c->hysteresisMargin) {
				chosen = best;			// challenger persisted past the margin
				c->challenger = -1;
				c->challengeStart = 0.0f;
			} else {
				chosen = c->incumbent;	// still within the dwell window
			}
		}

		c->incumbent = chosen;
		return c->children[chosen]->tick(bs, c->children[chosen]);
	}

	case AI_COMPOSITE_SIMULTANEOUS: {
		int allDone = qtrue;
		int ranAny = qfalse;
		for (i = 0; i < c->numChildren; i++) {
			if (AI_ChildEligible(bs, c->children[i])) {
				ranAny = qtrue;
				if (!c->children[i]->tick(bs, c->children[i])) {
					allDone = qfalse;	// this child transitioned
				}
			}
		}
		if (!ranAny) return qtrue;		// nothing eligible: done this frame
		return allDone;
	}

	case AI_COMPOSITE_FIRST_AVAILABLE: {
		for (i = 0; i < c->numChildren; i++) {
			if (AI_ChildEligible(bs, c->children[i])) {
				return c->children[i]->tick(bs, c->children[i]);
			}
		}
		return qtrue;					// nothing eligible: done this frame
	}
	}

	return qtrue;
}

// ── Fight/Chase line-of-sight sub-composite ───────────────────────────────
//
// The Fight->Chase and Chase->Fight visibility transitions used to be hand-
// rolled inside the two leaf bodies with an ad-hoc grace timer
// (BATTLE_FIGHT_VIS_GRACE_MS compared against enemyvisible_time). They now live
// in a PRIORITIZED sub-composite of two children so the substrate's incumbent-
// hysteresis damps the doorway/pillar single-tick occlusion:
//
//   child 0 (higher priority)  Chase leaf  pre: enemy currently UNSEEN AND
//                                                BotWantsToChase(bs)
//   child 1 (lower priority)   Fight leaf  pre: NULL (always eligible fallback)
//
// Fight is the always-eligible incumbent while the bot is engaging. When the
// enemy is occluded and the bot wants to chase, Chase becomes a strictly
// higher-priority challenger; the incumbent-hysteresis holds Fight for the
// margin (= the old grace) before Chase displaces it — reproducing "don't drop
// combat on a single-tick occlusion". When the enemy reappears in Chase, Chase
// loses its own precondition and Fight takes over immediately (no dwell), which
// matches the old immediate Chase->Fight-on-visible edge.
//
// ONLY the pure visibility pair moved here. Every other battle edge stays in
// the leaves: the Fight->Seek_LTG cluster-exit (unseen-past-grace AND NOT
// wants-chase), the Chase better-enemy edge (BotFindEnemy, enemy-switching not
// line-of-sight), the obelisk-out-of-sight edge, NBG, Retreat, SuicidalFight,
// the cluster-exit guards, and the stochastic random()<0.2 lose-track.

/*
==================
AI_FightChasePre_Chase

Precondition for the higher-priority Chase child: the enemy is NOT currently
visible AND the bot wants to chase it. When this is false the Chase child is
ineligible, so Fight (the always-eligible fallback) holds — either because the
enemy is visible, or because the bot does not want to chase (the Fight leaf then
runs its own grace-gated exit to Seek_LTG).
==================
*/
static int AI_FightChasePre_Chase(bot_state_t *bs, aiNode_t *self) {
	(void)self;
	if (bs->enemy < 0) return qfalse;
	if (BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, bs->enemy) > 0) return qfalse;
	return BotWantsToChase(bs) ? qtrue : qfalse;
}

/*
==================
AI_FightChaseLeaf_Fight / AI_FightChaseLeaf_Chase

Leaf ticks for the sub-composite's two children. When the composite selects a
child that is NOT the live bs->ainode, the child first fires the corresponding
AIEnter_Battle_X so the node switch is recorded and the entry side-effects
(chase_time reset, avoid-reach reset, BFL_FIGHTSUICIDAL clear) run exactly on a
real transition — never every tick. Then it runs the leaf body. This is the
single place the Fight<->Chase visibility transition is issued; the leaf bodies
no longer self-assign it.
==================
*/
static int AI_FightChaseLeaf_Fight(bot_state_t *bs, aiNode_t *self) {
	(void)self;
	if (bs->ainode != AINode_Battle_Fight) {
		AIEnter_Battle_Fight(bs, "battle fight: enemy visible");
	}
	return AINode_Battle_Fight(bs);
}

static int AI_FightChaseLeaf_Chase(bot_state_t *bs, aiNode_t *self) {
	(void)self;
	if (bs->ainode != AINode_Battle_Chase) {
		// Composite issued the Fight->Chase visibility transition after the
		// hysteresis dwell held combat through the grace window. Mirror the
		// Fight-leaf's Seek_LTG debug line so the transition is observable at the
		// same gate (wiredIntel + bot_debug >= 1).
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 )
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d enemy=%d unseen=%.2fs graceMs=%d -> chase\n",
				bs->client, bs->enemy,
				FloatTime() - bs->enemyvisible_time,
				BATTLE_FIGHT_VIS_GRACE_MS );
		AIEnter_Battle_Chase(bs, "battle fight: enemy out of sight");
	}
	return AINode_Battle_Chase(bs);
}

/*
==================
AI_TickFightChase

Tick the Fight/Chase sub-composite. The scattered non-visibility edges may still
self-transition Fight<->Chase inside the leaf bodies (e.g. Chase's better-enemy
BotFindEnemy edge sets bs->ainode = AINode_Battle_Fight); honor that by syncing
the composite's incumbent to the live node before arbitrating. Only the
incumbent index is written — the challenger/challengeStart dwell clock persists
across ticks, so the hysteresis window keeps accumulating.
==================
*/
static int AI_TickFightChase(bot_state_t *bs) {
	aiComposite_t *c = &bs->fightChaseComposite.u.composite;
	int r;
	// If bs->ainode was set out-of-band since the composite last ran (a leaf edge
	// like Retreat->Chase, or a fresh battle entry from nav), clear the stale
	// hysteresis dwell so a challenger clock from a prior engagement cannot skip
	// the grace on this re-entry.
	if (bs->ainode != bs->fightChaseLastNode) {
		c->challenger = -1;
		c->challengeStart = 0.0f;
	}
	// child 0 = Chase, child 1 = Fight (priority order set in AI_BuildRootComposite)
	c->incumbent = (bs->ainode == AINode_Battle_Chase) ? 0 : 1;
	r = bs->fightChaseComposite.tick(bs, &bs->fightChaseComposite);
	bs->fightChaseLastNode = bs->ainode;
	return r;
}

/*
==================
AI_LiveLeafTick

Run whatever node bs->ainode currently points at. For the two battle-visibility
nodes (Battle_Fight / Battle_Chase) the selection is delegated to the Fight/Chase
sub-composite, which arbitrates the pure line-of-sight pair with incumbent-
hysteresis; every other node ticks directly. The scattered in-node transitions
(bs->ainode = AINode_Y) remain the live selection mechanism for all non-vis edges.
==================
*/
static int AI_LiveLeafTick(bot_state_t *bs, aiNode_t *self) {
	(void)self;
	if (bs->ainode == AINode_Battle_Fight || bs->ainode == AINode_Battle_Chase) {
		return AI_TickFightChase(bs);
	}
	return bs->ainode(bs);
}

// ── Top-level cluster-exit guards ─────────────────────────────────────────
//
// observer/intermission/dead are out-of-game conditions that transition the
// bot out of the whole nav/battle regime (to Observer / Intermission /
// Respawn). They used to be re-checked, in this exact priority order, as the
// first statement of all six nav/battle nodes (Seek_NBG, Seek_LTG,
// Battle_Fight, Battle_Chase, Battle_Retreat, Battle_NBG). BotIsObserver,
// BotIntermission and BotIsDead are pure state reads (no side effects), so the
// six prologues were duplicated pure predicates. They are hoisted here as the
// three highest-priority children of the root PRIORITIZED composite.
//
// Byte-identical scope: each guard child is eligible ONLY when the live node is
// one of the six that carried the prologue (AI_GuardApplies) AND the guard's
// predicate holds. The four unguarded nodes (Observer, Intermission, Respawn,
// Stand) never carried the prologue, so the guards must NOT fire while one of
// them is live — otherwise, e.g., a still-dead bot in AINode_Respawn (which
// does not clear PM_DEAD within the frame) would have the dead-guard re-fire
// AIEnter_Respawn every dispatch iteration, an infinite re-entry the old
// per-node placement never produced. Gating on the live node reproduces the
// old placement exactly: guards run iff about to tick one of the six.
//
// Message text: each AIEnter_X's string argument is passed only to
// BotRecordNodeSwitch, i.e. it is debug audit text with no behavioral effect
// (the target node is the behavior). The old per-node messages differed only in
// their "which node" prefix ("seek nbg: observer" vs "battle fight: observer");
// consolidating to one message per guard here is byte-identical in behavior and
// changes only that debug audit string.

// True when the live node is one of the six nav/battle nodes that originally
// carried the guard prologue. The guards apply to exactly these and no others.
static int AI_GuardApplies(bot_state_t *bs) {
	return (bs->ainode == AINode_Seek_NBG
		|| bs->ainode == AINode_Seek_LTG
		|| bs->ainode == AINode_Battle_Fight
		|| bs->ainode == AINode_Battle_Chase
		|| bs->ainode == AINode_Battle_Retreat
		|| bs->ainode == AINode_Battle_NBG) ? qtrue : qfalse;
}

// Guard child preconditions: eligible when the guard applies to the live node
// AND the pure exit predicate holds. Priority order is fixed by child index in
// AI_BuildRootComposite (observer 0 > intermission 1 > dead 2), matching the
// original in-node prologue order.
static int AI_GuardPre_Observer(bot_state_t *bs, aiNode_t *self) {
	(void)self;
	return (AI_GuardApplies(bs) && BotIsObserver(bs)) ? qtrue : qfalse;
}
static int AI_GuardPre_Intermission(bot_state_t *bs, aiNode_t *self) {
	(void)self;
	return (AI_GuardApplies(bs) && BotIntermission(bs)) ? qtrue : qfalse;
}
static int AI_GuardPre_Dead(bot_state_t *bs, aiNode_t *self) {
	(void)self;
	return (AI_GuardApplies(bs) && BotIsDead(bs)) ? qtrue : qfalse;
}

// Guard child ticks: fire the same cluster-exit transition the per-node
// prologue used to, then return qfalse (a transition happened — the dispatch
// loop runs the newly-selected node next), exactly as the old
// "AIEnter_X(...); return qfalse;" prologue did.
static int AI_GuardTick_Observer(bot_state_t *bs, aiNode_t *self) {
	(void)self;
	AIEnter_Observer(bs, "cluster exit: observer");
	return qfalse;
}
static int AI_GuardTick_Intermission(bot_state_t *bs, aiNode_t *self) {
	(void)self;
	AIEnter_Intermission(bs, "cluster exit: intermission");
	return qfalse;
}
static int AI_GuardTick_Dead(bot_state_t *bs, aiNode_t *self) {
	(void)self;
	AIEnter_Respawn(bs, "cluster exit: bot dead");
	return qfalse;
}

/*
==================
AI_BuildRootComposite

Construct the root PRIORITIZED composite. Children in priority order:
  0 observer-guard     (pre: guard applies AND BotIsObserver)  -> AIEnter_Observer
  1 intermission-guard (pre: guard applies AND BotIntermission) -> AIEnter_Intermission
  2 dead-guard         (pre: guard applies AND BotIsDead)       -> AIEnter_Respawn
  3 live-ainode leaf   (no precondition, always eligible)       -> ticks bs->ainode

The three guards were formerly the first statement of every nav/battle node;
hoisting them (same priority order, same AIEnter_X targets, gated to the same
six live nodes) runs them once before node dispatch instead of six times, and
is byte-identical to the old per-node prologue. Hysteresis is idle here
(hysteresisMargin 0), so a guard displaces the live leaf the instant its
precondition holds — matching the old "checked first, every tick" behavior.
==================
*/
void AI_BuildRootComposite(bot_state_t *bs) {
	// live-selection leaf: no precondition (always eligible), custom tick.
	memset(&bs->aiLiveLeaf, 0, sizeof(bs->aiLiveLeaf));
	bs->aiLiveLeaf.tick = AI_LiveLeafTick;
	bs->aiLiveLeaf.pre = NULL;
	bs->aiLiveLeaf.name = "live-ainode";

	// cluster-exit guard leaves (priority order set by add order below).
	memset(&bs->aiObserverGuardLeaf, 0, sizeof(bs->aiObserverGuardLeaf));
	bs->aiObserverGuardLeaf.tick = AI_GuardTick_Observer;
	bs->aiObserverGuardLeaf.pre = AI_GuardPre_Observer;
	bs->aiObserverGuardLeaf.name = "guard-observer";

	memset(&bs->aiIntermissionGuardLeaf, 0, sizeof(bs->aiIntermissionGuardLeaf));
	bs->aiIntermissionGuardLeaf.tick = AI_GuardTick_Intermission;
	bs->aiIntermissionGuardLeaf.pre = AI_GuardPre_Intermission;
	bs->aiIntermissionGuardLeaf.name = "guard-intermission";

	memset(&bs->aiDeadGuardLeaf, 0, sizeof(bs->aiDeadGuardLeaf));
	bs->aiDeadGuardLeaf.tick = AI_GuardTick_Dead;
	bs->aiDeadGuardLeaf.pre = AI_GuardPre_Dead;
	bs->aiDeadGuardLeaf.name = "guard-dead";

	AI_CompositeInit(&bs->aiRoot, AI_COMPOSITE_PRIORITIZED, "root", 0.0f);
	AI_CompositeAddChild(&bs->aiRoot, &bs->aiObserverGuardLeaf);      // 0 observer (highest)
	AI_CompositeAddChild(&bs->aiRoot, &bs->aiIntermissionGuardLeaf);  // 1 intermission
	AI_CompositeAddChild(&bs->aiRoot, &bs->aiDeadGuardLeaf);          // 2 dead
	AI_CompositeAddChild(&bs->aiRoot, &bs->aiLiveLeaf);               // 3 live node (lowest, always eligible)

	// Fight/Chase line-of-sight sub-composite: PRIORITIZED, incumbent-hysteresis
	// margin = the old Fight-visibility grace so the Fight->Chase transition holds
	// through the same occlusion window. Children in priority order: Chase (higher,
	// eligible only when the enemy is unseen AND wants-chase) then Fight (lower,
	// always-eligible fallback incumbent).
	memset(&bs->fightLeaf, 0, sizeof(bs->fightLeaf));
	bs->fightLeaf.tick = AI_FightChaseLeaf_Fight;
	bs->fightLeaf.pre = NULL;                       // always eligible (fallback incumbent)
	bs->fightLeaf.name = "battle-fight";

	memset(&bs->chaseLeaf, 0, sizeof(bs->chaseLeaf));
	bs->chaseLeaf.tick = AI_FightChaseLeaf_Chase;
	bs->chaseLeaf.pre = AI_FightChasePre_Chase;     // unseen + wants-chase
	bs->chaseLeaf.name = "battle-chase";

	AI_CompositeInit(&bs->fightChaseComposite, AI_COMPOSITE_PRIORITIZED,
		"fight-chase", (float)BATTLE_FIGHT_VIS_GRACE_MS);
	AI_CompositeAddChild(&bs->fightChaseComposite, &bs->chaseLeaf);   // index 0 (higher priority)
	AI_CompositeAddChild(&bs->fightChaseComposite, &bs->fightLeaf);   // index 1 (lower priority)

	bs->aiRootInit = qtrue;
}

/*
==================
AI_TickRoot

Tick the bot's composite root once. Lazily (re)builds the root if it has not
been constructed for this bot state yet — BotResetState memsets bot_state_t to
zero, so aiRootInit is cleared on every reset and the root is rebuilt fresh
(no stale self-pointers survive a reset). Byte-identical to bs->ainode(bs).
==================
*/
int AI_TickRoot(bot_state_t *bs) {
	if (!bs->aiRootInit) {
		AI_BuildRootComposite(bs);
	}
	return bs->aiRoot.tick(bs, &bs->aiRoot);
}

// ── AI composite tree self-test (out of the shipped path) ─────────────────
//
// The three composite kinds are defined here but not yet all consumed by real
// arbitration (that lands in later sub-landings). This self-test mechanically
// proves each kind in isolation so none is a vacuous definition. It is gated on
// bot_debug >= 3 and runs at most once per process: normal play uses bot_debug
// 1 and 2 (see ai_dmq3.c / ai_dmnet.c), so at the shipped default (bot_debug 0)
// and at the debug levels the gate uses, this code never executes — it is out
// of the shipped path. It uses the existing bot_debug cvar (no new cvar) and is
// compiled but dormant. It touches only local stub nodes and a scratch
// bot_state_t; it never mutates a live bot.

// Controllable stub preconditions for the self-test. The bits in these masks
// decide which stub child is eligible; the run-order tally records which stub
// ticks actually fired, so an assertion can prove exactly-one / all / none.
static int  s_aiTestEligible;			// bit i set => stub child i is eligible
static int  s_aiTestRanMask;			// bit i set => stub child i's tick ran

// Each stub is a distinct function so its index is implicit in the pointer; a
// shared helper records the run and reports "done" (qtrue). Using distinct
// functions (rather than an index field) keeps the leaf/composite contract
// untouched by the test.
#define AI_TEST_STUB(idx) \
	static int AI_TestPre##idx(bot_state_t *bs, aiNode_t *self) { (void)bs; (void)self; return (s_aiTestEligible & (1 << idx)) ? qtrue : qfalse; } \
	static int AI_TestTick##idx(bot_state_t *bs, aiNode_t *self) { (void)bs; (void)self; s_aiTestRanMask |= (1 << idx); return qtrue; }

AI_TEST_STUB(0)
AI_TEST_STUB(1)
AI_TEST_STUB(2)

static void AI_TestMakeStub(aiNode_t *node, int (*tick)(bot_state_t*, aiNode_t*), aiNodePre_t pre, const char *name) {
	memset(node, 0, sizeof(*node));
	node->tick = tick;
	node->pre = pre;
	node->name = name;
}

/*
==================
AI_CompositeSelfTest

Prove the three composite kinds mechanically. Returns qtrue if every assertion
passed. Anti-vacuous: each kind is exercised with stubs whose eligibility is
toggled, and the assertions check the exact set of stubs that ran.
==================
*/
static qboolean AI_CompositeSelfTest(void) {
	bot_state_t scratch;
	aiNode_t stub0, stub1, stub2;
	aiNode_t comp;
	int r;
	int pass = qtrue;

	memset(&scratch, 0, sizeof(scratch));
	AI_TestMakeStub(&stub0, AI_TestTick0, AI_TestPre0, "stub0");
	AI_TestMakeStub(&stub1, AI_TestTick1, AI_TestPre1, "stub1");
	AI_TestMakeStub(&stub2, AI_TestTick2, AI_TestPre2, "stub2");

	// ── PRIORITIZED: highest-priority passing child wins ──────────────────
	// children in priority order [stub0(high), stub1, stub2(low)].
	AI_CompositeInit(&comp, AI_COMPOSITE_PRIORITIZED, "test-prio", 500.0f);
	AI_CompositeAddChild(&comp, &stub0);
	AI_CompositeAddChild(&comp, &stub1);
	AI_CompositeAddChild(&comp, &stub2);

	// FloatTime() is in seconds; the 500 ms margin below is 0.5 s. All ticks
	// in this test set floattime explicitly so the hysteresis clock is exact.

	// Tick 1 @ t=1.000: only stub1 and stub2 eligible => stub1 (higher
	// priority of the two) must run, alone, and become the incumbent.
	floattime = 1.000f;
	s_aiTestEligible = (1 << 1) | (1 << 2);
	s_aiTestRanMask = 0;
	r = comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 1)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "AIComposite-selftest: PRIORITIZED: expected only stub1 to run, ranMask=0x%x\n", s_aiTestRanMask); }
	else BotAI_Print(PRT_MESSAGE, "AIComposite-selftest: PRIORITIZED highest-priority pick: PASS (stub1, r=%d)\n", r);

	// ── PRIORITIZED incumbent-hysteresis ──────────────────────────────────
	// stub1 is now the incumbent. A strictly-higher-priority stub0 becomes
	// eligible; within the 500 ms margin the incumbent (stub1) must KEEP the
	// slot, and only past the margin does stub0 displace it.

	// Tick 2 @ t=1.100 (+100 ms): challenger stub0 appears; within margin =>
	// incumbent stub1 must still hold (challenge clock starts here).
	floattime = 1.100f; s_aiTestEligible = (1 << 0) | (1 << 1); s_aiTestRanMask = 0;
	comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 1)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "AIComposite-selftest: HYSTERESIS(hold): expected incumbent stub1, ranMask=0x%x\n", s_aiTestRanMask); }

	// Tick 3 @ t=1.400 (+300 ms since challenge start, still < 500 ms): hold.
	floattime = 1.400f; s_aiTestRanMask = 0; comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 1)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "AIComposite-selftest: HYSTERESIS(mid): expected incumbent stub1 held, ranMask=0x%x\n", s_aiTestRanMask); }

	// Tick 4 @ t=1.650 (+550 ms since challenge start, past 500 ms): stub0 wins.
	floattime = 1.650f; s_aiTestRanMask = 0; comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 0)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "AIComposite-selftest: HYSTERESIS(switch): expected stub0 to displace past margin, ranMask=0x%x\n", s_aiTestRanMask); }
	else BotAI_Print(PRT_MESSAGE, "AIComposite-selftest: PRIORITIZED incumbent-hysteresis (hold through 300ms, switch past 500ms): PASS\n");

	// ── PRIORITIZED immediate replace when incumbent loses precondition ───
	// stub0 is now the incumbent. Make it ineligible; stub2 (only remaining
	// eligible child) must take over immediately — no hysteresis dwell applies
	// when the incumbent itself loses its precondition.
	floattime = 1.700f; s_aiTestEligible = (1 << 2); s_aiTestRanMask = 0; comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 2)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "AIComposite-selftest: PRIORITIZED(drop): expected immediate stub2, ranMask=0x%x\n", s_aiTestRanMask); }
	else BotAI_Print(PRT_MESSAGE, "AIComposite-selftest: PRIORITIZED immediate-replace-on-precondition-loss: PASS\n");

	// ── SIMULTANEOUS: every eligible child runs ───────────────────────────
	AI_CompositeInit(&comp, AI_COMPOSITE_SIMULTANEOUS, "test-sim", 0.0f);
	AI_CompositeAddChild(&comp, &stub0);
	AI_CompositeAddChild(&comp, &stub1);
	AI_CompositeAddChild(&comp, &stub2);
	s_aiTestEligible = (1 << 0) | (1 << 2);	// stub1 NOT eligible
	s_aiTestRanMask = 0;
	r = comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != ((1 << 0) | (1 << 2))) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "AIComposite-selftest: SIMULTANEOUS: expected stub0+stub2, ranMask=0x%x\n", s_aiTestRanMask); }
	else BotAI_Print(PRT_MESSAGE, "AIComposite-selftest: SIMULTANEOUS all-eligible-run: PASS (stub0+stub2, r=%d)\n", r);

	// ── FIRST_AVAILABLE: only the first eligible child runs ───────────────
	AI_CompositeInit(&comp, AI_COMPOSITE_FIRST_AVAILABLE, "test-first", 0.0f);
	AI_CompositeAddChild(&comp, &stub0);
	AI_CompositeAddChild(&comp, &stub1);
	AI_CompositeAddChild(&comp, &stub2);
	s_aiTestEligible = (1 << 1) | (1 << 2);	// stub0 NOT eligible; stub1 first eligible
	s_aiTestRanMask = 0;
	r = comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 1)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "AIComposite-selftest: FIRST_AVAILABLE: expected only stub1 (short-circuit), ranMask=0x%x\n", s_aiTestRanMask); }
	else BotAI_Print(PRT_MESSAGE, "AIComposite-selftest: FIRST_AVAILABLE short-circuit: PASS (stub1 only, r=%d)\n", r);

	BotAI_Print(PRT_MESSAGE, "AIComposite-selftest: RESULT: %s\n", pass ? "ALL PASS" : "FAILURE");
	return pass;
}

// ── Fight/Chase arbitration mapping proof (out of the shipped path) ────────
//
// The self-test above proves the PRIORITIZED incumbent-hysteresis MECHANISM.
// This proves the Fight/Chase MAPPING: that the specific two-child shape built
// by AI_BuildRootComposite (Chase child 0, eligible only when the enemy is
// unseen AND wants-chase; Fight child 1, always-eligible fallback; margin =
// BATTLE_FIGHT_VIS_GRACE_MS) reproduces the combat-through-occlusion behavior.
// It drives the composite through the visibility scenarios and asserts the exact
// child that runs each tick. Same gating as the mechanism self-test (bot_debug
// >= 3, once per process, scratch state only — never a live bot).
//
// The stub for Chase's precondition is fed the same eligibility signal the real
// AI_FightChasePre_Chase computes (unseen AND wants-chase), so the priority +
// dwell arithmetic under test is byte-for-byte the shipped arbitration; only the
// world-query (BotEntityVisible/BotWantsToChase) is replaced by a driven bit.
static int s_fcChaseEligible;	// 1 => the enemy is unseen AND the bot wants to chase

static int AI_FCTestChasePre(bot_state_t *bs, aiNode_t *self) { (void)bs; (void)self; return s_fcChaseEligible ? qtrue : qfalse; }
static int AI_FCTestChaseTick(bot_state_t *bs, aiNode_t *self) { (void)bs; (void)self; s_aiTestRanMask |= (1 << 0); return qtrue; }
static int AI_FCTestFightTick(bot_state_t *bs, aiNode_t *self) { (void)bs; (void)self; s_aiTestRanMask |= (1 << 1); return qtrue; }

static qboolean AI_FightChaseArbitrationTest(void) {
	bot_state_t scratch;
	aiNode_t comp, chase, fight;
	qboolean pass = qtrue;
	float graceS = BATTLE_FIGHT_VIS_GRACE_MS * 0.001f;

	memset(&scratch, 0, sizeof(scratch));
	// Chase = child 0 (higher priority), Fight = child 1 (always-eligible fallback),
	// mirroring AI_BuildRootComposite exactly.
	AI_TestMakeStub(&chase, AI_FCTestChaseTick, AI_FCTestChasePre, "fc-chase");
	AI_TestMakeStub(&fight, AI_FCTestFightTick, NULL,              "fc-fight");
	AI_CompositeInit(&comp, AI_COMPOSITE_PRIORITIZED, "fc-test", (float)BATTLE_FIGHT_VIS_GRACE_MS);
	AI_CompositeAddChild(&comp, &chase);
	AI_CompositeAddChild(&comp, &fight);

	// Scenario 1 — enemy visible: only Fight runs, Fight is incumbent.
	floattime = 10.000f; s_fcChaseEligible = 0; s_aiTestRanMask = 0;
	comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 1)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "FightChase-test: visible-enemy: expected Fight, ranMask=0x%x\n", s_aiTestRanMask); }

	// Scenario 2 — brief occlusion (unseen + wants-chase) WITHIN the grace: Fight
	// HOLDS (incumbent-hysteresis dwell). This is the doorway/pillar flicker damp.
	floattime = 10.100f; s_fcChaseEligible = 1; s_aiTestRanMask = 0;	// challenge starts here
	comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 1)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "FightChase-test: occlusion-within-grace(+100ms): expected Fight held, ranMask=0x%x\n", s_aiTestRanMask); }
	floattime = 10.100f + graceS - 0.050f; s_aiTestRanMask = 0;	// still just under the margin
	comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 1)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "FightChase-test: occlusion-within-grace(just-under): expected Fight held, ranMask=0x%x\n", s_aiTestRanMask); }

	// Scenario 3 — genuine loss of sight past the grace: Chase displaces Fight.
	floattime = 10.100f + graceS + 0.010f; s_aiTestRanMask = 0;	// past the dwell margin
	comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 0)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "FightChase-test: loss-of-sight-past-grace: expected Chase, ranMask=0x%x\n", s_aiTestRanMask); }

	// Scenario 4 — reacquisition (enemy visible again): Chase loses its precondition,
	// Fight takes over IMMEDIATELY (no dwell). This is the Chase->Fight-on-visible edge.
	floattime += 0.016f; s_fcChaseEligible = 0; s_aiTestRanMask = 0;
	comp.tick(&scratch, &comp);
	if (s_aiTestRanMask != (1 << 1)) { pass = qfalse;
		BotAI_Print(PRT_ERROR, "FightChase-test: reacquire: expected immediate Fight, ranMask=0x%x\n", s_aiTestRanMask); }

	BotAI_Print(PRT_MESSAGE, "FightChase-test: hold-through-occlusion + chase-on-loss + fight-on-reacquire: %s\n",
		pass ? "PASS" : "FAILURE");
	return pass;
}

/*
==================
AI_CompositeSelfTestOnce

Run the self-test at most once per process, only when bot_debug >= 3 (out of
the shipped/normal path). Uses the existing bot_debug cvar — no new cvar.
==================
*/
void AI_CompositeSelfTestOnce(void) {
	static qboolean s_ran = qfalse;
	if (s_ran) return;
	if (trap_Cvar_VariableIntegerValue("bot_debug") < 3) return;
	s_ran = qtrue;
	AI_CompositeSelfTest();
	AI_FightChaseArbitrationTest();
}

/*
==================
BotGetAirGoal
==================
*/
int BotGetAirGoal(bot_state_t *bs, bot_goal_t *goal) {
	bsp_trace_t bsptrace;
	vec3_t end, mins = {-15, -15, -2}, maxs = {15, 15, 2};
	int areanum;

	//trace up until we hit solid
	VectorCopy(bs->origin, end);
	end[2] += 1000;
	BotAI_Trace(&bsptrace, bs->origin, mins, maxs, end, bs->entitynum, CONTENTS_SOLID|CONTENTS_PLAYERCLIP);
	//trace down until we hit water
	VectorCopy(bsptrace.endpos, end);
	BotAI_Trace(&bsptrace, end, mins, maxs, bs->origin, bs->entitynum, CONTENTS_WATER|CONTENTS_SLIME|CONTENTS_LAVA);
	//if we found the water surface
	if (bsptrace.fraction > 0) {
		areanum = BotPointAreaNum(bsptrace.endpos);
		if (areanum) {
			VectorCopy(bsptrace.endpos, goal->origin);
			goal->origin[2] -= 2;
			goal->areanum = areanum;
			goal->mins[0] = -15;
			goal->mins[1] = -15;
			goal->mins[2] = -1;
			goal->maxs[0] = 15;
			goal->maxs[1] = 15;
			goal->maxs[2] = 1;
			goal->flags = GFL_AIR;
			goal->number = 0;
			goal->iteminfo = 0;
			goal->entitynum = 0;
			return qtrue;
		}
	}
	return qfalse;
}

/*
==================
BotGoForAir
==================
*/
int BotGoForAir(bot_state_t *bs, int tfl, bot_goal_t *ltg, float range) {
	bot_goal_t goal;

	//if the bot needs air
	if (bs->lastair_time < FloatTime() - 6) {
		//
#ifdef DEBUG
		//BotAI_Print(PRT_MESSAGE, "going for air\n");
#endif //DEBUG
		//if we can find an air goal
		if (BotGetAirGoal(bs, &goal)) {
			trap_BotPushGoal(bs->gs, &goal);
			return qtrue;
		}
		//get a nearby goal outside the water
		while ( trap_BotChooseNBGItem( bs->gs, bs->origin, bs->inventory, tfl, ltg, range ) ) {
			trap_BotGetTopGoal( bs->gs, &goal );
			//if the goal is not in water
			if ( !( trap_PointContents( goal.origin, bs->entitynum ) & ( CONTENTS_WATER | CONTENTS_SLIME | CONTENTS_LAVA ) ) ) {
				return qtrue;
			}
			trap_BotPopGoal( bs->gs );
		}
		trap_BotResetAvoidGoals( bs->gs );
	}
	return qfalse;
}

/*
==================
BotNearbyGoal
==================
*/
int BotNearbyGoal(bot_state_t *bs, int tfl, bot_goal_t *ltg, float range) {
	int ret;

	//check if the bot should go for air
	if (BotGoForAir(bs, tfl, ltg, range)) return qtrue;
	// if the bot is carrying a flag or cubes
	if (BotCTFCarryingFlag(bs) || Bot1FCTFCarryingFlag(bs)
#if FEAT_HARVESTER
		|| BotHarvesterCarryingCubes(bs)
#endif
		) {
		//if the bot is just a few secs away from the base
		if (BotAASTravelTimeProxy(bs->origin, bs->teamgoal.origin) < 300) {
			//make the range really small
			range = 50;
		}
	}
	//
	if ( bs->wiredIntelActive ) {
		ret = WiredIntel_ChooseNBGItem( bs, tfl, ltg, range );
	} else {
		ret = trap_BotChooseNBGItem(bs->gs, bs->origin, bs->inventory, tfl, ltg, range);
	}
	/*
	if (ret)
	{
		char buf[128];
		//get the goal at the top of the stack
		trap_BotGetTopGoal(bs->gs, &goal);
		trap_BotGoalName(goal.number, buf, sizeof(buf));
		BotAI_Print(PRT_MESSAGE, "%1.1f: new nearby goal %s\n", FloatTime(), buf);
	}
    */
	return ret;
}

/*
==================
BotReachedGoal
==================
*/
int BotReachedGoal(bot_state_t *bs, bot_goal_t *goal) {
	if (goal->flags & GFL_ITEM) {
		//if touching the goal
		if (trap_BotTouchingGoal(bs->origin, goal)) {
			if (!(goal->flags & GFL_DROPPED)) {
				trap_BotSetAvoidGoalTime(bs->gs, goal->number, -1);
			}
			return qtrue;
		}
		//if the goal isn't there
		if (trap_BotItemGoalInVisButNotVisible(bs->entitynum, bs->eye, bs->viewangles, goal)) {
			return qtrue;
		}
	}
	else if (goal->flags & GFL_AIR) {
		//if touching the goal
		if (trap_BotTouchingGoal(bs->origin, goal)) return qtrue;
		//if the bot got air
		if (bs->lastair_time > FloatTime() - 1) return qtrue;
	}
	else {
		//if touching the goal
		if (trap_BotTouchingGoal(bs->origin, goal)) return qtrue;
	}
	return qfalse;
}

/*
==================
BotGetItemLongTermGoal
==================
*/
int BotGetItemLongTermGoal(bot_state_t *bs, int tfl, bot_goal_t *goal) {
	//if the bot has no goal
	if (!trap_BotGetTopGoal(bs->gs, goal)) {
		//BotAI_Print(PRT_MESSAGE, "no ltg on stack\n");
		bs->ltg_time = 0;
	}
	//if the bot touches the current goal
	else if (BotReachedGoal(bs, goal)) {
		BotChooseWeapon(bs);
		bs->ltg_time = 0;
	}
	//if it is time to find a new long term goal
	if (bs->ltg_time < FloatTime()) {
		//pop the current goal from the stack
		trap_BotPopGoal(bs->gs);
		//BotAI_Print(PRT_MESSAGE, "%s: choosing new ltg\n", ClientName(bs->client, netname, sizeof(netname)));
		//choose a new goal
		//BotAI_Print(PRT_MESSAGE, "%6.1f client %d: BotChooseLTGItem\n", FloatTime(), bs->client);
		const int chosen = bs->wiredIntelActive ? WiredIntel_ChooseLTGItem( bs, tfl ) : trap_BotChooseLTGItem(bs->gs, bs->origin, bs->inventory, tfl);
		if ( chosen ) {
			/*
			char buf[128];
			//get the goal at the top of the stack
			trap_BotGetTopGoal(bs->gs, goal);
			trap_BotGoalName(goal->number, buf, sizeof(buf));
			BotAI_Print(PRT_MESSAGE, "%1.1f: new long term goal %s\n", FloatTime(), buf);
            */
			/* A wait/roam goal is held briefly so a respawned item is seen soon. */
			bs->ltg_time = FloatTime() + ( chosen == WI_LTG_HOLD ? 2 : 20 );
		}
		else {//the bot gets sorta stuck with all the avoid timings, shouldn't happen though
			//
#ifdef DEBUG
			char netname[128];

			BotAI_Print(PRT_MESSAGE, "%s: no valid ltg (probably stuck)\n", ClientName(bs->client, netname, sizeof(netname)));
#endif
			//trap_BotDumpAvoidGoals(bs->gs);
			//reset the avoid goals and the avoid reach
			trap_BotResetAvoidGoals(bs->gs);
			trap_BotResetAvoidReach(bs->ms);
		}
		//get the goal at the top of the stack
		return trap_BotGetTopGoal(bs->gs, goal);
	}
	return qtrue;
}

/*
==================
BotGetLongTermGoal

we could also create a separate AI node for every long term goal type
however this saves us a lot of code
==================
*/
int BotGetLongTermGoal(bot_state_t *bs, int tfl, int retreat, bot_goal_t *goal) {
	vec3_t target, dir, dir2;
	char netname[MAX_NETNAME];
	char buf[MAX_MESSAGE_SIZE];
	int areanum;
	float croucher;

	/* ── SEQUENCED-GOAL AUTHORITY (single arbitration gate) ──────────────────
	   While a directive-locked sequenced step has an ACTIVE MOVEMENT goal (a GOTO
	   or JUMP_TOUCH step that projected a destination into ltgtype/teamgoal this
	   frame), goal selection yields to it UNCONDITIONALLY: return the step's goal
	   and do not fall through to item/roam/defend selection.  This is the ONE point
	   where the long-term goal is decided, so one gate here makes the sequence
	   out-rank the single-goal item AI for every sequenced interaction identically —
	   jump-touch, the elevator ride, and any future GOTO-interaction.  The step's
	   own driver (WiredIntel_StepSequencedGoal) already wrote teamgoal + the lock
	   before BotAI ran; a WAIT step claims no movement goal, so normal selection is
	   free during a hold.  The deadlock watchdog + bounded retries in the step
	   guarantee the sequence releases authority rather than wedging the bot. */
	if ( bs->wiredIntelActive && !retreat &&
	     bs->directives.directiveLocked &&
	     WiredIntel_SequencedGoalHasMovementGoal( bs ) ) {
		memcpy( goal, &bs->teamgoal, sizeof(bot_goal_t) );
		return qtrue;
	}
	aas_entityinfo_t entinfo, botinfo;
	bot_waypoint_t *wp;

	if (bs->ltgtype == LTG_TEAMHELP && !retreat) {
		//check for bot typing status message
		if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
			BotAI_BotInitialChat(bs, "help_start", EasyClientName(bs->teammate, netname, sizeof(netname)), NULL);
			trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
			if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_ACK_YES, NULL); else BotVoiceChatOnly(bs, bs->decisionmaker, VOICECHAT_YES);
			trap_EA_Action(bs->client, ACTION_AFFIRMATIVE);
			bs->teammessage_time = 0;
		}
		//if trying to help the team mate for more than a minute
		if (bs->teamgoal_time < FloatTime())
			bs->ltgtype = 0;
		//if the team mate IS visible for quite some time
		if (bs->teammatevisible_time < FloatTime() - 10) bs->ltgtype = 0;
		//get entity information of the companion
		BotEntityInfo(bs->teammate, &entinfo);
		//if the team mate is visible
		if (BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, bs->teammate)) {
			//if close just stand still there
			VectorSubtract(entinfo.origin, bs->origin, dir);
			if (VectorLengthSquared(dir) < Square(100)) {
				trap_BotResetAvoidReach(bs->ms);
				return qfalse;
			}
		}
		else {
			//last time the bot was NOT visible
			bs->teammatevisible_time = FloatTime();
		}
		//if the entity information is valid (entity in PVS)
		if (entinfo.valid) {
			areanum = BotPointAreaNum(entinfo.origin);
			//nonzero areanum is a valid Recast poly ref, which already means the
			//point is on the navmesh (reachable) - subsumes the old AAS reachability check
			if (areanum) {
				//update team goal
				bs->teamgoal.entitynum = bs->teammate;
				bs->teamgoal.areanum = areanum;
				VectorCopy(entinfo.origin, bs->teamgoal.origin);
				VectorSet(bs->teamgoal.mins, -8, -8, -8);
				VectorSet(bs->teamgoal.maxs, 8, 8, 8);
			}
		}
		memcpy(goal, &bs->teamgoal, sizeof(bot_goal_t));
		return qtrue;
	}
	//if the bot accompanies someone
	if (bs->ltgtype == LTG_TEAMACCOMPANY && !retreat) {
		//check for bot typing status message
		if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
			BotAI_BotInitialChat(bs, "accompany_start", EasyClientName(bs->teammate, netname, sizeof(netname)), NULL);
			trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
			if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_ACK_YES, NULL); else BotVoiceChatOnly(bs, bs->decisionmaker, VOICECHAT_YES);
			trap_EA_Action(bs->client, ACTION_AFFIRMATIVE);
			bs->teammessage_time = 0;
		}
		//if accompanying the companion for 3 minutes
		if (bs->teamgoal_time < FloatTime()) {
			BotAI_BotInitialChat(bs, "accompany_stop", EasyClientName(bs->teammate, netname, sizeof(netname)), NULL);
			trap_BotEnterChat(bs->cs, bs->teammate, CHAT_TELL);
			bs->ltgtype = 0;
		}
		//get entity information of the companion
		BotEntityInfo(bs->teammate, &entinfo);
		//if the companion is visible
		if (BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, bs->teammate)) {
			//update visible time
			bs->teammatevisible_time = FloatTime();
			VectorSubtract(entinfo.origin, bs->origin, dir);
			if (VectorLengthSquared(dir) < Square(bs->formation_dist)) {
				//
				// if the client being followed bumps into this bot then
				// the bot should back up
				BotEntityInfo(bs->entitynum, &botinfo);
				// if the followed client is not standing ontop of the bot
				if (botinfo.origin[2] + botinfo.maxs[2] > entinfo.origin[2] + entinfo.mins[2]) {
					// if the bounding boxes touch each other
					if (botinfo.origin[0] + botinfo.maxs[0] > entinfo.origin[0] + entinfo.mins[0] - 4&&
						botinfo.origin[0] + botinfo.mins[0] < entinfo.origin[0] + entinfo.maxs[0] + 4) {
						if (botinfo.origin[1] + botinfo.maxs[1] > entinfo.origin[1] + entinfo.mins[1] - 4 &&
							botinfo.origin[1] + botinfo.mins[1] < entinfo.origin[1] + entinfo.maxs[1] + 4) {
							if (botinfo.origin[2] + botinfo.maxs[2] > entinfo.origin[2] + entinfo.mins[2] - 4 &&
								botinfo.origin[2] + botinfo.mins[2] < entinfo.origin[2] + entinfo.maxs[2] + 4) {
								// if the followed client looks in the direction of this bot
								AngleVectors(entinfo.angles, dir, NULL, NULL);
								dir[2] = 0;
								VectorNormalize(dir);
								//VectorSubtract(entinfo.origin, entinfo.lastvisorigin, dir);
								VectorSubtract(bs->origin, entinfo.origin, dir2);
								VectorNormalize(dir2);
								if (DotProduct(dir, dir2) > 0.7) {
									// back up
									BotSetupForMovement(bs);
									trap_BotMoveInDirection(bs->ms, dir2, 400, MOVE_WALK);
								}
							}
						}
					}
				}
				//check if the bot wants to crouch
				//don't crouch if crouched less than 5 seconds ago
				if (bs->attackcrouch_time < FloatTime() - 5) {
					if ( bs->wiredIntelActive ) {
						croucher = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_DODGING, 0.2f );
					} else {
						croucher = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_CROUCHER, 0, 1);
					}
					if (wired_rng_float01( G_RNG_BOT( bs ) ) < bs->thinktime * croucher) {
						bs->attackcrouch_time = FloatTime() + 5 + croucher * 15;
					}
				}
				//don't crouch when swimming
				if (trap_PointContents(bs->origin, bs->entitynum) & MASK_WATER) bs->attackcrouch_time = FloatTime() - 1;
				//if not arrived yet or arived some time ago
				if (bs->arrive_time < FloatTime() - 2) {
					//if not arrived yet
					if (!bs->arrive_time) {
						trap_EA_Gesture(bs->client);
						BotAI_BotInitialChat(bs, "accompany_arrive", EasyClientName(bs->teammate, netname, sizeof(netname)), NULL);
						trap_BotEnterChat(bs->cs, bs->teammate, CHAT_TELL);
						bs->arrive_time = FloatTime();
					}
					//if the bot wants to crouch
					else if (bs->attackcrouch_time > FloatTime()) {
						trap_EA_Crouch(bs->client);
					}
					//else do some model taunts
					else if (wired_rng_float01( G_RNG_BOT( bs ) ) < bs->thinktime * 0.05) {
						//do a gesture :)
						trap_EA_Gesture(bs->client);
					}
				}
				//if just arrived look at the companion
				if (bs->arrive_time > FloatTime() - 2) {
					VectorSubtract(entinfo.origin, bs->origin, dir);
					dir[2] = 0;
					vectoangles(dir, bs->ideal_viewangles);
					bs->ideal_viewangles[2] *= 0.5;
				}
				//else look strategically around for enemies
				else if (wired_rng_float01( G_RNG_BOT( bs ) ) < bs->thinktime * 0.8) {
					BotRoamGoal(bs, target);
					VectorSubtract(target, bs->origin, dir);
					dir[2] = 0;
					vectoangles(dir, bs->ideal_viewangles);
					bs->ideal_viewangles[2] *= 0.5;
				}
				//check if the bot wants to go for air
				if (BotGoForAir(bs, bs->tfl, &bs->teamgoal, 400)) {
					trap_BotResetLastAvoidReach(bs->ms);
					//get the goal at the top of the stack
					//trap_BotGetTopGoal(bs->gs, &tmpgoal);
					//trap_BotGoalName(tmpgoal.number, buf, 144);
					//BotAI_Print(PRT_MESSAGE, "new nearby goal %s\n", buf);
					//time the bot gets to pick up the nearby goal item
					bs->nbg_time = FloatTime() + 8;
					AIEnter_Seek_NBG(bs, "BotLongTermGoal: go for air");
					return qfalse;
				}
				//
				trap_BotResetAvoidReach(bs->ms);
				return qfalse;
			}
		}
		//if the entity information is valid (entity in PVS)
		if (entinfo.valid) {
			areanum = BotPointAreaNum(entinfo.origin);
			//nonzero areanum is a valid Recast poly ref, which already means the
			//point is on the navmesh (reachable) - subsumes the old AAS reachability check
			if (areanum) {
				//update team goal
				bs->teamgoal.entitynum = bs->teammate;
				bs->teamgoal.areanum = areanum;
				VectorCopy(entinfo.origin, bs->teamgoal.origin);
				VectorSet(bs->teamgoal.mins, -8, -8, -8);
				VectorSet(bs->teamgoal.maxs, 8, 8, 8);
			}
		}
		//the goal the bot should go for
		memcpy(goal, &bs->teamgoal, sizeof(bot_goal_t));
		//if the companion is NOT visible for too long
		if (bs->teammatevisible_time < FloatTime() - 60) {
			BotAI_BotInitialChat(bs, "accompany_cannotfind", EasyClientName(bs->teammate, netname, sizeof(netname)), NULL);
			trap_BotEnterChat(bs->cs, bs->teammate, CHAT_TELL);
			bs->ltgtype = 0;
			// just to make sure the bot won't spam this message
			bs->teammatevisible_time = FloatTime();
		}
		return qtrue;
	}
	//
	if (bs->ltgtype == LTG_DEFENDKEYAREA) {
		if (BotAASTravelTimeProxy(bs->origin, bs->teamgoal.origin) > bs->defendaway_range) {
			bs->defendaway_time = 0;
		}
	}
	//if defending a key area
	if (bs->ltgtype == LTG_DEFENDKEYAREA && !retreat &&
				bs->defendaway_time < FloatTime()) {
		//check for bot typing status message
		if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
			trap_BotGoalName(bs->teamgoal.number, buf, sizeof(buf));
			BotAI_BotInitialChat(bs, "defend_start", buf, NULL);
			trap_BotEnterChat(bs->cs, 0, CHAT_TEAM);
			if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_STATUS_DEFENSE, NULL); else BotVoiceChatOnly(bs, -1, VOICECHAT_ONDEFENSE);
			bs->teammessage_time = 0;
		}
		//set the bot goal
		memcpy(goal, &bs->teamgoal, sizeof(bot_goal_t));
		//stop after 2 minutes
		if (bs->teamgoal_time < FloatTime()) {
			trap_BotGoalName(bs->teamgoal.number, buf, sizeof(buf));
			BotAI_BotInitialChat(bs, "defend_stop", buf, NULL);
			trap_BotEnterChat(bs->cs, 0, CHAT_TEAM);
			bs->ltgtype = 0;
		}
		//if very close... go away for some time
		VectorSubtract(goal->origin, bs->origin, dir);
		if (VectorLengthSquared(dir) < Square(70)) {
			trap_BotResetAvoidReach(bs->ms);
			bs->defendaway_time = FloatTime() + 3 + 3 * wired_rng_float01( G_RNG_BOT( bs ) );
			if (BotHasPersistantPowerupAndWeapon(bs)) {
				bs->defendaway_range = 100;
			}
			else {
				bs->defendaway_range = 350;
			}
		}
		return qtrue;
	}
	//going to kill someone
	if (bs->ltgtype == LTG_KILL && !retreat) {
		//check for bot typing status message
		if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
			EasyClientName(bs->teamgoal.entitynum, buf, sizeof(buf));
			BotAI_BotInitialChat(bs, "kill_start", buf, NULL);
			trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
			bs->teammessage_time = 0;
		}
		//
		if (bs->killedenemy_time > bs->teamgoal_time - TEAM_KILL_SOMEONE && bs->lastkilledplayer == bs->teamgoal.entitynum) {
			EasyClientName(bs->teamgoal.entitynum, buf, sizeof(buf));
			BotAI_BotInitialChat(bs, "kill_done", buf, NULL);
			trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
			bs->ltgtype = 0;
		}
		//
		if (bs->teamgoal_time < FloatTime()) {
			bs->ltgtype = 0;
		}
		//just roam around
		return BotGetItemLongTermGoal(bs, tfl, goal);
	}
	//get an item
	if (bs->ltgtype == LTG_GETITEM && !retreat) {
		//check for bot typing status message
		if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
			trap_BotGoalName(bs->teamgoal.number, buf, sizeof(buf));
			BotAI_BotInitialChat(bs, "getitem_start", buf, NULL);
			trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
			if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_ACK_YES, NULL); else BotVoiceChatOnly(bs, bs->decisionmaker, VOICECHAT_YES);
			trap_EA_Action(bs->client, ACTION_AFFIRMATIVE);
			bs->teammessage_time = 0;
		}
		//set the bot goal
		memcpy(goal, &bs->teamgoal, sizeof(bot_goal_t));
		//stop after some time
		if (bs->teamgoal_time < FloatTime()) {
			bs->ltgtype = 0;
		}
		//
		if (trap_BotItemGoalInVisButNotVisible(bs->entitynum, bs->eye, bs->viewangles, goal)) {
			trap_BotGoalName(bs->teamgoal.number, buf, sizeof(buf));
			BotAI_BotInitialChat(bs, "getitem_notthere", buf, NULL);
			trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
			bs->ltgtype = 0;
		}
		else if (BotReachedGoal(bs, goal)) {
			trap_BotGoalName(bs->teamgoal.number, buf, sizeof(buf));
			BotAI_BotInitialChat(bs, "getitem_gotit", buf, NULL);
			trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
			bs->ltgtype = 0;
		}
		return qtrue;
	}
	//if camping somewhere
	if ((bs->ltgtype == LTG_CAMP || bs->ltgtype == LTG_CAMPORDER) && !retreat) {
		//check for bot typing status message
		if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
			if (bs->ltgtype == LTG_CAMPORDER) {
				BotAI_BotInitialChat(bs, "camp_start", EasyClientName(bs->teammate, netname, sizeof(netname)), NULL);
				trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
				if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_ACK_YES, NULL); else BotVoiceChatOnly(bs, bs->decisionmaker, VOICECHAT_YES);
				trap_EA_Action(bs->client, ACTION_AFFIRMATIVE);
			}
			bs->teammessage_time = 0;
		}
		//set the bot goal
		memcpy(goal, &bs->teamgoal, sizeof(bot_goal_t));
		//
		if (bs->teamgoal_time < FloatTime()) {
			if (bs->ltgtype == LTG_CAMPORDER) {
				BotAI_BotInitialChat(bs, "camp_stop", NULL);
				trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
			}
			bs->ltgtype = 0;
		}
		//if really near the camp spot
		VectorSubtract(goal->origin, bs->origin, dir);
		if (VectorLengthSquared(dir) < Square(60))
		{
			//if not arrived yet
			if (!bs->arrive_time) {
				if (bs->ltgtype == LTG_CAMPORDER) {
					BotAI_BotInitialChat(bs, "camp_arrive", EasyClientName(bs->teammate, netname, sizeof(netname)), NULL);
					trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
					if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_STATUS_INPOSITION, NULL); else BotVoiceChatOnly(bs, bs->decisionmaker, VOICECHAT_INPOSITION);
				}
				bs->arrive_time = FloatTime();
			}
			//look strategically around for enemies
			if (wired_rng_float01( G_RNG_BOT( bs ) ) < bs->thinktime * 0.8) {
				BotRoamGoal(bs, target);
				VectorSubtract(target, bs->origin, dir);
				dir[2] = 0;
				vectoangles(dir, bs->ideal_viewangles);
				bs->ideal_viewangles[2] *= 0.5;
			}
			//check if the bot wants to crouch
			//don't crouch if crouched less than 5 seconds ago
			if (bs->attackcrouch_time < FloatTime() - 5) {
				if ( bs->wiredIntelActive ) {
					croucher = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_DODGING, 0.2f );
				} else {
					croucher = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_CROUCHER, 0, 1);
				}
				if (wired_rng_float01( G_RNG_BOT( bs ) ) < bs->thinktime * croucher) {
					bs->attackcrouch_time = FloatTime() + 5 + croucher * 15;
				}
			}
			//if the bot wants to crouch
			if (bs->attackcrouch_time > FloatTime()) {
				trap_EA_Crouch(bs->client);
			}
			//don't crouch when swimming
			if (trap_PointContents(bs->origin, bs->entitynum) & MASK_WATER) bs->attackcrouch_time = FloatTime() - 1;
			//make sure the bot is not gonna drown
			if (trap_PointContents(bs->eye,bs->entitynum) & (CONTENTS_WATER|CONTENTS_SLIME|CONTENTS_LAVA)) {
				if (bs->ltgtype == LTG_CAMPORDER) {
					BotAI_BotInitialChat(bs, "camp_stop", NULL);
					trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
					//
					if (bs->lastgoal_ltgtype == LTG_CAMPORDER) {
						bs->lastgoal_ltgtype = 0;
					}
				}
				bs->ltgtype = 0;
			}
			//
			//FIXME: move around a bit
			//
			trap_BotResetAvoidReach(bs->ms);
			return qfalse;
		}
		return qtrue;
	}
	//patrolling along several waypoints
	if (bs->ltgtype == LTG_PATROL && !retreat) {
		//check for bot typing status message
		if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
			strcpy(buf, "");
			for (wp = bs->patrolpoints; wp; wp = wp->next) {
				strcat(buf, wp->name);
				if (wp->next) strcat(buf, " to ");
			}
			BotAI_BotInitialChat(bs, "patrol_start", buf, NULL);
			trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
			if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_ACK_YES, NULL); else BotVoiceChatOnly(bs, bs->decisionmaker, VOICECHAT_YES);
			trap_EA_Action(bs->client, ACTION_AFFIRMATIVE);
			bs->teammessage_time = 0;
		}
		//
		if (!bs->curpatrolpoint) {
			bs->ltgtype = 0;
			return qfalse;
		}
		//if the bot touches the current goal
		if (trap_BotTouchingGoal(bs->origin, &bs->curpatrolpoint->goal)) {
			if (bs->patrolflags & PATROL_BACK) {
				if (bs->curpatrolpoint->prev) {
					bs->curpatrolpoint = bs->curpatrolpoint->prev;
				}
				else {
					bs->curpatrolpoint = bs->curpatrolpoint->next;
					bs->patrolflags &= ~PATROL_BACK;
				}
			}
			else {
				if (bs->curpatrolpoint->next) {
					bs->curpatrolpoint = bs->curpatrolpoint->next;
				}
				else {
					bs->curpatrolpoint = bs->curpatrolpoint->prev;
					bs->patrolflags |= PATROL_BACK;
				}
			}
		}
		//stop after 5 minutes
		if (bs->teamgoal_time < FloatTime()) {
			BotAI_BotInitialChat(bs, "patrol_stop", NULL);
			trap_BotEnterChat(bs->cs, bs->decisionmaker, CHAT_TELL);
			bs->ltgtype = 0;
		}
		if (!bs->curpatrolpoint) {
			bs->ltgtype = 0;
			return qfalse;
		}
		memcpy(goal, &bs->curpatrolpoint->goal, sizeof(bot_goal_t));
		return qtrue;
	}
	if (gametype == GT_CTF) {
		//if going for enemy flag
		if (bs->ltgtype == LTG_GETFLAG) {
			//check for bot typing status message
			if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
				BotAI_BotInitialChat(bs, "captureflag_start", NULL);
				trap_BotEnterChat(bs->cs, 0, CHAT_TEAM);
				if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_STATUS_GETFLAG, NULL); else BotVoiceChatOnly(bs, -1, VOICECHAT_ONGETFLAG);
				bs->teammessage_time = 0;
			}
			//
			switch(BotTeam(bs)) {
				case TEAM_RED: memcpy(goal, &ctf_blueflag, sizeof(bot_goal_t)); break;
				case TEAM_BLUE: memcpy(goal, &ctf_redflag, sizeof(bot_goal_t)); break;
				default: bs->ltgtype = 0; return qfalse;
			}
			//if touching the flag
			if (trap_BotTouchingGoal(bs->origin, goal)) {
				// make sure the bot knows the flag isn't there anymore
				switch(BotTeam(bs)) {
					case TEAM_RED: bs->blueflagstatus = 1; break;
					case TEAM_BLUE: bs->redflagstatus = 1; break;
				}
				bs->ltgtype = 0;
			}
			//stop after 3 minutes
			if (bs->teamgoal_time < FloatTime()) {
				bs->ltgtype = 0;
			}
			BotAlternateRoute(bs, goal);
			return qtrue;
		}
		//if rushing to the base
		if (bs->ltgtype == LTG_RUSHBASE && bs->rushbaseaway_time < FloatTime()) {
			switch(BotTeam(bs)) {
				case TEAM_RED: memcpy(goal, &ctf_redflag, sizeof(bot_goal_t)); break;
				case TEAM_BLUE: memcpy(goal, &ctf_blueflag, sizeof(bot_goal_t)); break;
				default: bs->ltgtype = 0; return qfalse;
			}
			//if not carrying the flag anymore
			if (!BotCTFCarryingFlag(bs)) bs->ltgtype = 0;
			//quit rushing after 2 minutes
			if (bs->teamgoal_time < FloatTime()) bs->ltgtype = 0;
			//if touching the base flag the bot should loose the enemy flag
			if (trap_BotTouchingGoal(bs->origin, goal)) {
				//if the bot is still carrying the enemy flag then the
				//base flag is gone, now just walk near the base a bit
				if (BotCTFCarryingFlag(bs)) {
					trap_BotResetAvoidReach(bs->ms);
					bs->rushbaseaway_time = FloatTime() + 5 + 10 * wired_rng_float01( G_RNG_BOT( bs ) );
					//FIXME: add chat to tell the others to get back the flag
				}
				else {
					bs->ltgtype = 0;
				}
			}
			BotAlternateRoute(bs, goal);
			return qtrue;
		}
		//returning flag
		if (bs->ltgtype == LTG_RETURNFLAG) {
			//check for bot typing status message
			if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
				BotAI_BotInitialChat(bs, "returnflag_start", NULL);
				trap_BotEnterChat(bs->cs, 0, CHAT_TEAM);
				if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_STATUS_RETURNFLAG, NULL); else BotVoiceChatOnly(bs, -1, VOICECHAT_ONRETURNFLAG);
				bs->teammessage_time = 0;
			}
			//
			switch(BotTeam(bs)) {
				case TEAM_RED: memcpy(goal, &ctf_blueflag, sizeof(bot_goal_t)); break;
				case TEAM_BLUE: memcpy(goal, &ctf_redflag, sizeof(bot_goal_t)); break;
				default: bs->ltgtype = 0; return qfalse;
			}
			//if touching the flag
			if (trap_BotTouchingGoal(bs->origin, goal)) bs->ltgtype = 0;
			//stop after 3 minutes
			if (bs->teamgoal_time < FloatTime()) {
				bs->ltgtype = 0;
			}
			BotAlternateRoute(bs, goal);
			return qtrue;
		}
	}
	else if (gametype == GT_1FCTF) {
		if (bs->ltgtype == LTG_GETFLAG) {
			//check for bot typing status message
			if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
				BotAI_BotInitialChat(bs, "captureflag_start", NULL);
				trap_BotEnterChat(bs->cs, 0, CHAT_TEAM);
				if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_STATUS_GETFLAG, NULL); else BotVoiceChatOnly(bs, -1, VOICECHAT_ONGETFLAG);
				bs->teammessage_time = 0;
			}
			memcpy(goal, &ctf_neutralflag, sizeof(bot_goal_t));
			//if touching the flag
			if (trap_BotTouchingGoal(bs->origin, goal)) {
				bs->ltgtype = 0;
			}
			//stop after 3 minutes
			if (bs->teamgoal_time < FloatTime()) {
				bs->ltgtype = 0;
			}
			return qtrue;
		}
		//if rushing to the base
		if (bs->ltgtype == LTG_RUSHBASE) {
			switch(BotTeam(bs)) {
				case TEAM_RED: memcpy(goal, &ctf_blueflag, sizeof(bot_goal_t)); break;
				case TEAM_BLUE: memcpy(goal, &ctf_redflag, sizeof(bot_goal_t)); break;
				default: bs->ltgtype = 0; return qfalse;
			}
			//if not carrying the flag anymore
			if (!Bot1FCTFCarryingFlag(bs)) {
				bs->ltgtype = 0;
			}
			//quit rushing after 2 minutes
			if (bs->teamgoal_time < FloatTime()) {
				bs->ltgtype = 0;
			}
			//if touching the base flag the bot should loose the enemy flag
			if (trap_BotTouchingGoal(bs->origin, goal)) {
				bs->ltgtype = 0;
			}
			BotAlternateRoute(bs, goal);
			return qtrue;
		}
		//attack the enemy base
		if (bs->ltgtype == LTG_ATTACKENEMYBASE &&
				bs->attackaway_time < FloatTime()) {
			//check for bot typing status message
			if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
				BotAI_BotInitialChat(bs, "attackenemybase_start", NULL);
				trap_BotEnterChat(bs->cs, 0, CHAT_TEAM);
				if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_STATUS_OFFENSE, NULL); else BotVoiceChatOnly(bs, -1, VOICECHAT_ONOFFENSE);
				bs->teammessage_time = 0;
			}
			switch(BotTeam(bs)) {
				case TEAM_RED: memcpy(goal, &ctf_blueflag, sizeof(bot_goal_t)); break;
				case TEAM_BLUE: memcpy(goal, &ctf_redflag, sizeof(bot_goal_t)); break;
				default: bs->ltgtype = 0; return qfalse;
			}
			//quit rushing after 2 minutes
			if (bs->teamgoal_time < FloatTime()) {
				bs->ltgtype = 0;
			}
			//if touching the base flag the bot should loose the enemy flag
			if (trap_BotTouchingGoal(bs->origin, goal)) {
				bs->attackaway_time = FloatTime() + 2 + 5 * wired_rng_float01( G_RNG_BOT( bs ) );
			}
			return qtrue;
		}
		//returning flag
		if (bs->ltgtype == LTG_RETURNFLAG) {
			//check for bot typing status message
			if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
				BotAI_BotInitialChat(bs, "returnflag_start", NULL);
				trap_BotEnterChat(bs->cs, 0, CHAT_TEAM);
				if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_STATUS_RETURNFLAG, NULL); else BotVoiceChatOnly(bs, -1, VOICECHAT_ONRETURNFLAG);
				bs->teammessage_time = 0;
			}
			//
			if (bs->teamgoal_time < FloatTime()) {
				bs->ltgtype = 0;
			}
			//just roam around
			return BotGetItemLongTermGoal(bs, tfl, goal);
		}
	}
#if FEAT_OVERLOAD
	else if (gametype == GT_OBELISK) {
		if (bs->ltgtype == LTG_ATTACKENEMYBASE &&
				bs->attackaway_time < FloatTime()) {

			//check for bot typing status message
			if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
				BotAI_BotInitialChat(bs, "attackenemybase_start", NULL);
				trap_BotEnterChat(bs->cs, 0, CHAT_TEAM);
				if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_STATUS_OFFENSE, NULL); else BotVoiceChatOnly(bs, -1, VOICECHAT_ONOFFENSE);
				bs->teammessage_time = 0;
			}
			switch(BotTeam(bs)) {
				case TEAM_RED: memcpy(goal, &blueobelisk, sizeof(bot_goal_t)); break;
				case TEAM_BLUE: memcpy(goal, &redobelisk, sizeof(bot_goal_t)); break;
				default: bs->ltgtype = 0; return qfalse;
			}
			//if the bot no longer wants to attack the obelisk
			if (BotFeelingBad(bs) > 50) {
				return BotGetItemLongTermGoal(bs, tfl, goal);
			}
			//if touching the obelisk
			if (trap_BotTouchingGoal(bs->origin, goal)) {
				bs->attackaway_time = FloatTime() + 3 + 5 * wired_rng_float01( G_RNG_BOT( bs ) );
			}
			// or very close to the obelisk
			VectorSubtract(bs->origin, goal->origin, dir);
			if (VectorLengthSquared(dir) < Square(60)) {
				bs->attackaway_time = FloatTime() + 3 + 5 * wired_rng_float01( G_RNG_BOT( bs ) );
			}
			//quit rushing after 2 minutes
			if (bs->teamgoal_time < FloatTime()) {
				bs->ltgtype = 0;
			}
			BotAlternateRoute(bs, goal);
			//just move towards the obelisk
			return qtrue;
		}
	}
#endif
#if FEAT_HARVESTER
	else if (gametype == GT_HARVESTER) {
		//if rushing to the base
		if (bs->ltgtype == LTG_RUSHBASE) {
			switch(BotTeam(bs)) {
				case TEAM_RED: memcpy(goal, &blueobelisk, sizeof(bot_goal_t)); break;
				case TEAM_BLUE: memcpy(goal, &redobelisk, sizeof(bot_goal_t)); break;
				default: BotGoHarvest(bs); return qfalse;
			}
			//if not carrying any cubes
			if (!BotHarvesterCarryingCubes(bs)) {
				BotGoHarvest(bs);
				return qfalse;
			}
			//quit rushing after 2 minutes
			if (bs->teamgoal_time < FloatTime()) {
				BotGoHarvest(bs);
				return qfalse;
			}
			//if touching the base flag the bot should loose the enemy flag
			if (trap_BotTouchingGoal(bs->origin, goal)) {
				BotGoHarvest(bs);
				return qfalse;
			}
			BotAlternateRoute(bs, goal);
			return qtrue;
		}
		//attack the enemy base
		if (bs->ltgtype == LTG_ATTACKENEMYBASE &&
				bs->attackaway_time < FloatTime()) {
			//check for bot typing status message
			if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
				BotAI_BotInitialChat(bs, "attackenemybase_start", NULL);
				trap_BotEnterChat(bs->cs, 0, CHAT_TEAM);
				if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_STATUS_OFFENSE, NULL); else BotVoiceChatOnly(bs, -1, VOICECHAT_ONOFFENSE);
				bs->teammessage_time = 0;
			}
			switch(BotTeam(bs)) {
				case TEAM_RED: memcpy(goal, &blueobelisk, sizeof(bot_goal_t)); break;
				case TEAM_BLUE: memcpy(goal, &redobelisk, sizeof(bot_goal_t)); break;
				default: bs->ltgtype = 0; return qfalse;
			}
			//quit rushing after 2 minutes
			if (bs->teamgoal_time < FloatTime()) {
				bs->ltgtype = 0;
			}
			//if touching the base flag the bot should loose the enemy flag
			if (trap_BotTouchingGoal(bs->origin, goal)) {
				bs->attackaway_time = FloatTime() + 2 + 5 * wired_rng_float01( G_RNG_BOT( bs ) );
			}
			return qtrue;
		}
		//harvest cubes
		if (bs->ltgtype == LTG_HARVEST &&
			bs->harvestaway_time < FloatTime()) {
			//check for bot typing status message
			if (bs->teammessage_time && bs->teammessage_time < FloatTime()) {
				BotAI_BotInitialChat(bs, "harvest_start", NULL);
				trap_BotEnterChat(bs->cs, 0, CHAT_TEAM);
				if (bs->wiredIntelActive) WiredIntel_Announce(bs, WI_STATUS_OFFENSE, NULL); else BotVoiceChatOnly(bs, -1, VOICECHAT_ONOFFENSE);
				bs->teammessage_time = 0;
			}
			memcpy(goal, &neutralobelisk, sizeof(bot_goal_t));
			//
			if (bs->teamgoal_time < FloatTime()) {
				bs->ltgtype = 0;
			}
			//
			if (trap_BotTouchingGoal(bs->origin, goal)) {
				bs->harvestaway_time = FloatTime() + 4 + 3 * wired_rng_float01( G_RNG_BOT( bs ) );
			}
			return qtrue;
		}
	}
#endif
	//normal goal stuff
	return BotGetItemLongTermGoal(bs, tfl, goal);
}

/*
==================
BotLongTermGoal
==================
*/
int BotLongTermGoal(bot_state_t *bs, int tfl, int retreat, bot_goal_t *goal) {
	aas_entityinfo_t entinfo;
	char teammate[MAX_MESSAGE_SIZE];
	float squaredist;
	int areanum;
	vec3_t dir;

	//FIXME: also have air long term goals?
	//
	//if the bot is leading someone and not retreating
	if (bs->lead_time > 0 && !retreat) {
		if (bs->lead_time < FloatTime()) {
			BotAI_BotInitialChat(bs, "lead_stop", EasyClientName(bs->lead_teammate, teammate, sizeof(teammate)), NULL);
			trap_BotEnterChat(bs->cs, bs->teammate, CHAT_TELL);
			bs->lead_time = 0;
			return BotGetLongTermGoal(bs, tfl, retreat, goal);
		}
		//
		if (bs->leadmessage_time < 0 && -bs->leadmessage_time < FloatTime()) {
			BotAI_BotInitialChat(bs, "followme", EasyClientName(bs->lead_teammate, teammate, sizeof(teammate)), NULL);
			trap_BotEnterChat(bs->cs, bs->teammate, CHAT_TELL);
			bs->leadmessage_time = FloatTime();
		}
		//get entity information of the companion
		BotEntityInfo(bs->lead_teammate, &entinfo);
		//
		if (entinfo.valid) {
			areanum = BotPointAreaNum(entinfo.origin);
			//nonzero areanum is a valid Recast poly ref, which already means the
			//point is on the navmesh (reachable) - subsumes the old AAS reachability check
			if (areanum) {
				//update team goal
				bs->lead_teamgoal.entitynum = bs->lead_teammate;
				bs->lead_teamgoal.areanum = areanum;
				VectorCopy(entinfo.origin, bs->lead_teamgoal.origin);
				VectorSet(bs->lead_teamgoal.mins, -8, -8, -8);
				VectorSet(bs->lead_teamgoal.maxs, 8, 8, 8);
			}
		}
		//if the team mate is visible
		if (BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, bs->lead_teammate)) {
			bs->leadvisible_time = FloatTime();
		}
		//if the team mate is not visible for 1 seconds
		if (bs->leadvisible_time < FloatTime() - 1) {
			bs->leadbackup_time = FloatTime() + 2;
		}
		//distance towards the team mate
		VectorSubtract(bs->origin, bs->lead_teamgoal.origin, dir);
		squaredist = VectorLengthSquared(dir);
		//if backing up towards the team mate
		if (bs->leadbackup_time > FloatTime()) {
			if (bs->leadmessage_time < FloatTime() - 20) {
				BotAI_BotInitialChat(bs, "followme", EasyClientName(bs->lead_teammate, teammate, sizeof(teammate)), NULL);
				trap_BotEnterChat(bs->cs, bs->teammate, CHAT_TELL);
				bs->leadmessage_time = FloatTime();
			}
			//if very close to the team mate
			if (squaredist < Square(100)) {
				bs->leadbackup_time = 0;
			}
			//the bot should go back to the team mate
			memcpy(goal, &bs->lead_teamgoal, sizeof(bot_goal_t));
			return qtrue;
		}
		//if quite distant from the team mate
		if ( squaredist > Square( 500 ) ) {
			if ( bs->leadmessage_time < FloatTime() - 20 ) {
				BotAI_BotInitialChat( bs, "followme", EasyClientName( bs->lead_teammate, teammate, sizeof( teammate ) ),
									  NULL );
				trap_BotEnterChat( bs->cs, bs->teammate, CHAT_TELL );
				bs->leadmessage_time = FloatTime();
			}
			//look at the team mate
			VectorSubtract( entinfo.origin, bs->origin, dir );
			dir[2] = 0;
			vectoangles( dir, bs->ideal_viewangles );
			bs->ideal_viewangles[2] *= 0.5;
			//just wait for the team mate
			return qfalse;
		}
	}
	return BotGetLongTermGoal(bs, tfl, retreat, goal);
}

/*
==================
AIEnter_Intermission
==================
*/
void AIEnter_Intermission(bot_state_t *bs, char *s) {
	BotRecordNodeSwitch(bs, "intermission", "", s);
	//reset the bot state
	BotResetState(bs);
	//check for end level chat
	if (BotChat_EndLevel(bs)) {
		if ( !bs->wiredIntelActive ) {
			trap_BotEnterChat(bs->cs, 0, bs->chatto);
		}
	}
	bs->ainode = AINode_Intermission;
}

/*
==================
AINode_Intermission
==================
*/
int AINode_Intermission(bot_state_t *bs) {
	//if the intermission ended
	if (!BotIntermission(bs)) {
		if (BotChat_StartLevel(bs)) {
			bs->stand_time = FloatTime() + BotChatTime(bs);
		}
		else {
			bs->stand_time = FloatTime() + 2;
		}
		AIEnter_Stand(bs, "intermission: chat");
	}
	return qtrue;
}

/*
==================
AIEnter_Observer
==================
*/
void AIEnter_Observer(bot_state_t *bs, char *s) {
	BotRecordNodeSwitch(bs, "observer", "", s);
	//reset the bot state
	BotResetState(bs);
	bs->ainode = AINode_Observer;
}

/*
==================
AINode_Observer
==================
*/
int AINode_Observer(bot_state_t *bs) {
	//if the bot left observer mode
	if (!BotIsObserver(bs)) {
		AIEnter_Stand(bs, "observer: left observer");
	}
	return qtrue;
}

/*
==================
AIEnter_Stand
==================
*/
void AIEnter_Stand(bot_state_t *bs, char *s) {
	BotRecordNodeSwitch(bs, "stand", "", s);
	bs->standfindenemy_time = FloatTime() + 1;
	bs->ainode = AINode_Stand;
}

/*
==================
AINode_Stand
==================
*/
int AINode_Stand(bot_state_t *bs) {

	//if the bot's health decreased
	if (bs->lastframe_health > bs->inventory[INVENTORY_HEALTH]) {
		if (BotChat_HitTalking(bs)) {
			bs->standfindenemy_time = FloatTime() + BotChatTime(bs) + 0.1;
			bs->stand_time = FloatTime() + BotChatTime(bs) + 0.1;
		}
	}
	if (bs->standfindenemy_time < FloatTime()) {
		if (BotFindEnemy(bs, -1)) {
			AIEnter_Battle_Fight(bs, "stand: found enemy");
			return qfalse;
		}
		bs->standfindenemy_time = FloatTime() + 1;
	}
	// put up chat icon
	trap_EA_Talk(bs->client);
	// when done standing
	if (bs->stand_time < FloatTime()) {
		if ( !bs->wiredIntelActive ) {
			trap_BotEnterChat(bs->cs, 0, bs->chatto);
		}
		AIEnter_Seek_LTG(bs, "stand: time out");
		return qfalse;
	}
	//
	return qtrue;
}

/*
==================
AIEnter_Respawn
==================
*/
void AIEnter_Respawn(bot_state_t *bs, char *s) {
	BotRecordNodeSwitch(bs, "respawn", "", s);
	/* ── void death diagnostic (temporary) ───────────────────────────── */
	if ( bs->botdeathtype == MOD_FALLING || bs->botdeathtype == MOD_TRIGGER_HURT ) {
		char diag_name[MAX_NETNAME];
		ClientName( bs->client, diag_name, sizeof(diag_name) );
		Com_Log( SEV_INFO, LOG_CH(ch_botlib), "BOT VOID DEATH: %s was %s, groundEnt=%d, vel=[%.0f,%.0f,%.0f], lastNode=%d\n",
		            diag_name,
		            bs->cur_ps.groundEntityNum == ENTITYNUM_NONE ? "AIRBORNE" : "GROUNDED",
		            bs->cur_ps.groundEntityNum,
		            bs->velocity[0], bs->velocity[1], bs->velocity[2],
		            bs->areanum );
	}
	//clear directive on death — coach must re-issue after respawn
	BotDirective_OnDeath( bs );
	//reset some states
	bs->edge_block_until = 0.0f;
	trap_BotResetMoveState(bs->ms);
	trap_BotResetGoalState(bs->gs);
	trap_BotResetAvoidGoals(bs->gs);
	trap_BotResetAvoidReach(bs->ms);
	/* on void death (falling out of world only): record the fatal ledge position in the persistent list.
	   MOD_TRIGGER_HURT intentionally excluded — covers lava/hazards, not void ledges.
	   Avoidance is enforced in BotMovementThink (game-layer check), NOT via trap_BotAddAvoidSpot
	   which is wiped every frame by BotCheckSnapshot's AVOID_CLEAR. */
	if ( bs->botdeathtype == MOD_FALLING
	     && (bs->last_ground_pos[0] != 0.0f || bs->last_ground_pos[1] != 0.0f || bs->last_ground_pos[2] != 0.0f) ) {
		if ( bs->num_void_spots < 8 ) {
			VectorCopy( bs->last_ground_pos, bs->void_spots[bs->num_void_spots] );
			bs->num_void_spots++;
		}
	}
	//if the bot wants to chat
	if (BotChat_Death(bs)) {
		if ( bs->wiredIntelActive ) {
			bs->respawn_time = FloatTime() + 0.2f;
			bs->respawnchat_time = 0;
		} else {
			bs->respawn_time = FloatTime() + BotChatTime(bs);
			bs->respawnchat_time = FloatTime();
		}
	}
	else {
		bs->respawn_time = FloatTime() + 1 + wired_rng_float01( G_RNG_BOT( bs ) );
		bs->respawnchat_time = 0;
	}
	//set respawn state
	bs->respawn_wait = qfalse;
	bs->ainode = AINode_Respawn;
}

/*
==================
AINode_Respawn
==================
*/
int AINode_Respawn(bot_state_t *bs) {
	// if waiting for the actual respawn
	if (bs->respawn_wait) {
		if (!BotIsDead(bs)) {
			AIEnter_Seek_LTG(bs, "respawn: respawned");
		}
		else {
			trap_EA_Respawn(bs->client);
		}
	}
	else if (bs->respawn_time < FloatTime()) {
		// wait until respawned
		bs->respawn_wait = qtrue;
		// elementary action respawn
		trap_EA_Respawn(bs->client);
		//
		if (!bs->wiredIntelActive && bs->respawnchat_time) {
			trap_BotEnterChat(bs->cs, 0, bs->chatto);
			bs->enemy = -1;
		}
	}
	if (bs->respawnchat_time && bs->respawnchat_time < FloatTime() - 0.5) {
		trap_EA_Talk(bs->client);
	}
	//
	return qtrue;
}

/*
==================
BotSelectActivateWeapon
==================
*/
int BotSelectActivateWeapon(bot_state_t *bs) {
	//
	if (bs->inventory[INVENTORY_MACHINEGUN] > 0 && bs->inventory[INVENTORY_BULLETS] > 0)
		return WEAPONINDEX_MACHINEGUN;
	if ( bs->inventory[INVENTORY_SHOTGUN] > 0 && bs->inventory[INVENTORY_SHELLS] > 0 )
		return WEAPONINDEX_SHOTGUN;
	if ( bs->inventory[INVENTORY_PLASMA_RIFLE] > 0 && bs->inventory[INVENTORY_CELLS] > 0 )
		return WEAPONINDEX_PLASMAGUN;
	if ( bs->inventory[INVENTORY_LIGHTNING_GUN] > 0 && bs->inventory[INVENTORY_LIGHTNING] > 0 )
		return WEAPONINDEX_LIGHTNING;
	if ( bs->inventory[INVENTORY_GRENADE_LAUNCHER] > 0 && bs->inventory[INVENTORY_GRENADES] > 0 )
		return WEAPONINDEX_GRENADE_LAUNCHER;
	if ( bs->inventory[INVENTORY_RAILGUN] > 0 && bs->inventory[INVENTORY_SLUGS] > 0 )
		return WEAPONINDEX_RAILGUN;
	if ( bs->inventory[INVENTORY_ROCKET_LAUNCHER] > 0 && bs->inventory[INVENTORY_ROCKETS] > 0 )
		return WEAPONINDEX_ROCKET_LAUNCHER;
	return -1;
}

/*
==================
BotClearPath

 try to deactivate obstacles like proximity mines on the bot's path
==================
*/
void BotClearPath(bot_state_t *bs, bot_moveresult_t *moveresult) {
	vec3_t target, dir;
	bsp_trace_t bsptrace;
	entityState_t state;

	// if there is a dead body wearing kamikze nearby
	if (bs->kamikazebody) {
		// if the bot's view angles and weapon are not used for movement
		if ( !(moveresult->flags & (MOVERESULT_MOVEMENTVIEW | MOVERESULT_MOVEMENTWEAPON)) ) {
			//
			BotAI_GetEntityState(bs->kamikazebody, &state);
			VectorCopy(state.pos.trBase, target);
			target[2] += 8;
			VectorSubtract(target, bs->eye, dir);
			vectoangles(dir, moveresult->ideal_viewangles);
			//
			moveresult->weapon = BotSelectActivateWeapon(bs);
			if (moveresult->weapon == -1) {
				// FIXME: run away!
				moveresult->weapon = 0;
			}
			if (moveresult->weapon) {
				//
				moveresult->flags |= MOVERESULT_MOVEMENTWEAPON | MOVERESULT_MOVEMENTVIEW;
				// if holding the right weapon
				if (bs->cur_ps.weapon == moveresult->weapon) {
					// if the bot is pretty close with its aim
					if (InFieldOfVision(bs->viewangles, 20, moveresult->ideal_viewangles)) {
						//
						BotAI_Trace(&bsptrace, bs->eye, NULL, NULL, target, bs->entitynum, MASK_SHOT);
						// if the mine is visible from the current position
						if (bsptrace.fraction >= 1.0 || bsptrace.ent == state.number) {
							// shoot at the mine
							trap_EA_Attack(bs->client);
						}
					}
				}
			}
		}
	}
	if (moveresult->flags & MOVERESULT_BLOCKEDBYAVOIDSPOT) {
		bs->blockedbyavoidspot_time = FloatTime() + 5;
	}
}

/*
==================
AIEnter_Seek_NBG
==================
*/
void AIEnter_Seek_NBG(bot_state_t *bs, char *s) {
	bot_goal_t goal;
	char buf[144];

	if (trap_BotGetTopGoal(bs->gs, &goal)) {
		trap_BotGoalName(goal.number, buf, 144);
		BotRecordNodeSwitch(bs, "seek NBG", buf, s);
	}
	else {
		BotRecordNodeSwitch(bs, "seek NBG", "no goal", s);
	}
	bs->ainode = AINode_Seek_NBG;
}

/*
==================
AINode_Seek_NBG
==================
*/
int AINode_Seek_NBG(bot_state_t *bs) {
	bot_goal_t goal;
	vec3_t target, dir;
	bot_moveresult_t moveresult;

	// observer/intermission/dead cluster-exit guards are arbitrated once at the
	// root composite (AI_BuildRootComposite) before this node is dispatched.
	//
	bs->tfl = TFL_DEFAULT;
	if (WiredIntel_ProfileFieldOr(bs, WI_PROFILE_GRAPPLE, 0.0f) > 0.3f) bs->tfl |= TFL_GRAPPLEHOOK;
	//if in lava or slime the bot should be able to get out
	if (BotInLavaOrSlime(bs)) bs->tfl |= TFL_LAVA|TFL_SLIME;
	//
	if (BotCanAndWantsToRocketJump(bs)) {
		bs->tfl |= TFL_ROCKETJUMP;
	}
	//map specific code
	BotMapScripts(bs);
	/* no enemy — but ONLY when this frame will re-decide the enemy from scratch.
	 *
	 * The clear is vanilla's design and is correct under vanilla's contract: assume no
	 * enemy, re-search below, and ON SUCCESS LEAVE this node for a Battle node.  The
	 * assumption is transient precisely because the node is exited.  Measured on the
	 * e1m1 specimen: on the non-locked path the bot entered Battle 6 times against 6
	 * acquisitions — a perfect 1:1, so the contract holds and this clear is harmless.
	 *
	 * The directive-locked branch below breaks that contract deliberately: it calls
	 * WiredIntel_DefensiveCombat and STAYS in this node, so that the goal authority
	 * (BotGetLongTermGoal, never called inside Battle_Fight) keeps running.  Staying is
	 * an intended property and is NOT changed here.  But combined with an unconditional
	 * clear it means the next frame re-enters and clears again: measured 4,161 clears
	 * against 12 Battle entries — 352 acquisitions per exit.  Each clear forces a fresh
	 * acquisition, which re-stamps enemysight_time, so the reaction gate is permanently
	 * starved and the bot never fires (fired=0 of 4,500).
	 *
	 * So the reset is conditioned on the same predicate that decides whether the frame
	 * exits.  This generalises the pattern the engine already uses for persisting
	 * nodes — Battle_Fight (:2647) and Battle_Retreat (:2906) re-stamp
	 * enemyvisible_time = FloatTime() rather than dropping enemy state — instead of
	 * adding a special case.  A persisting node keeps its enemy state current; an
	 * exiting node may safely discard it. */
	if ( !bs->directives.directiveLocked ) {
		if ( bs->enemy >= 0 && bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 )
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d was=%d (nbg-state reset)\n", bs->client, bs->enemy );
		bs->enemy = -1;
		bs->enemyvisible_time = 0;
	} else if ( bs->enemy >= 0 ) {
		/* Persisting node with a live enemy: keep the sighting current, exactly as the
		 * Battle nodes do.  Without this the enemy would age out of every visibility
		 * consumer while the bot is still looking straight at it. */
		bs->enemyvisible_time = FloatTime();
	}
	//if the bot has no goal
	if (!trap_BotGetTopGoal(bs->gs, &goal)) bs->nbg_time = 0;
	//if the bot touches the current goal
	else if (BotReachedGoal(bs, &goal)) {
		BotChooseWeapon(bs);
		bs->nbg_time = 0;
	}
	//
	if (bs->nbg_time < FloatTime()) {
		//pop the current goal from the stack
		trap_BotPopGoal(bs->gs);
		//check for new nearby items right away
		//NOTE: we canNOT reset the check_time to zero because it would create an endless loop of node switches
		bs->check_time = FloatTime() + 0.05;
		//go back to seek ltg
		AIEnter_Seek_LTG(bs, "seek nbg: time out");
		return qfalse;
	}
	//predict obstacles
	if (BotAIPredictObstacles(bs, &goal))
		return qfalse;
	//initialize the movement state
	BotSetupForMovement(bs);
	//move towards the goal
	BotNav_MoveToGoal(bs, &goal, &moveresult);
	//if the movement failed
	if (moveresult.failure) {
		bs->nbg_time = 0;
	}
	//check if the bot is blocked
	BotAIBlocked(bs, &moveresult, qtrue);
	//
	BotClearPath(bs, &moveresult);
	BotMovementThink(bs, &moveresult);
	if (!bs->strafejump_active) {
		//if the viewangles are used for the movement
		if (moveresult.flags & (MOVERESULT_MOVEMENTVIEWSET|MOVERESULT_MOVEMENTVIEW|MOVERESULT_SWIMVIEW)) {
			VectorCopy(moveresult.ideal_viewangles, bs->ideal_viewangles);
		}
		//if waiting for something
		else if (moveresult.flags & MOVERESULT_WAITING) {
			if (wired_rng_float01( G_RNG_BOT( bs ) ) < bs->thinktime * 0.8) {
				BotRoamGoal(bs, target);
				VectorSubtract(target, bs->origin, dir);
				dir[2] = 0;
				vectoangles(dir, bs->ideal_viewangles);
				bs->ideal_viewangles[2] *= 0.5;
			}
		}
		else if (!(bs->flags & BFL_IDEALVIEWSET)) {
			if (!trap_BotGetSecondGoal(bs->gs, &goal)) trap_BotGetTopGoal(bs->gs, &goal);
			if (BotNav_MovementViewTarget(bs->client, &goal, target)) {
				VectorSubtract(target, bs->origin, dir);
				dir[2] = 0;
				vectoangles(dir, bs->ideal_viewangles);
			}
			//FIXME: look at cluster portals?
			else vectoangles(moveresult.movedir, bs->ideal_viewangles);
			bs->ideal_viewangles[2] *= 0.5;
		}
	}
	//if the weapon is used for the bot movement
	if (moveresult.flags & MOVERESULT_MOVEMENTWEAPON) bs->weaponnum = moveresult.weapon;
	//if there is an enemy
	if ( bs->directives.directiveLocked ) {
		/* Directive locked: keep pursuing objective, fire defensively */
		WiredIntel_DefensiveCombat( bs );
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d directiveLocked — defensive combat only\n", bs->client );
		}
	} else if (BotFindEnemy(bs, -1)) {
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BotFindEnemy=TRUE enemy=%d\n", bs->client, bs->enemy );
		}
		if (BotWantsToRetreat(bs)) {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d WantsToRetreat=TRUE -> Battle_NBG\n", bs->client );
			}
			//keep the current long term goal and retreat
			AIEnter_Battle_NBG(bs, "seek nbg: found enemy");
		}
		else {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d WantsToRetreat=FALSE -> Battle_Fight\n", bs->client );
			}
			trap_BotResetLastAvoidReach(bs->ms);
			//empty the goal stack
			trap_BotEmptyGoalStack(bs->gs);
			//go fight
			AIEnter_Battle_Fight(bs, "seek nbg: found enemy");
		}
	} else if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
		static float s_noEnemyNBG[MAX_CLIENTS];
		if ( FloatTime() - s_noEnemyNBG[bs->client] > 2.0f ) {
			s_noEnemyNBG[bs->client] = FloatTime();
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BotFindEnemy=FALSE hp=%d lasthp=%d\n",
				bs->client, bs->inventory[INVENTORY_HEALTH], bs->lasthealth );
		}
	}
	return qtrue;
}

/*
==================
AIEnter_Seek_LTG
==================
*/
void AIEnter_Seek_LTG(bot_state_t *bs, char *s) {
	bot_goal_t goal;
	char buf[144];

	if (trap_BotGetTopGoal(bs->gs, &goal)) {
		trap_BotGoalName(goal.number, buf, 144);
		BotRecordNodeSwitch(bs, "seek LTG", buf, s);
	}
	else {
		BotRecordNodeSwitch(bs, "seek LTG", "no goal", s);
	}
	bs->ainode = AINode_Seek_LTG;
}

/*
==================
AINode_Seek_LTG
==================
*/
int AINode_Seek_LTG(bot_state_t *bs)
{
	bot_goal_t goal;
	vec3_t target, dir;
	bot_moveresult_t moveresult;
	int range;
	//char buf[128];
	//bot_goal_t tmpgoal;

	// observer/intermission/dead cluster-exit guards are arbitrated once at the
	// root composite (AI_BuildRootComposite) before this node is dispatched.
	//
	if (BotChat_Random(bs)) {
		bs->stand_time = FloatTime() + BotChatTime(bs);
		AIEnter_Stand(bs, "seek ltg: random chat");
		return qfalse;
	}
	//
	bs->tfl = TFL_DEFAULT;
	if (WiredIntel_ProfileFieldOr(bs, WI_PROFILE_GRAPPLE, 0.0f) > 0.3f) bs->tfl |= TFL_GRAPPLEHOOK;
	//if in lava or slime the bot should be able to get out
	if (BotInLavaOrSlime(bs)) bs->tfl |= TFL_LAVA|TFL_SLIME;
	//
	if (BotCanAndWantsToRocketJump(bs)) {
		bs->tfl |= TFL_ROCKETJUMP;
	}
	//map specific code
	BotMapScripts(bs);
	/* Choose the objective before combat arbitration.  The enemy branch below
	 * returns into Battle_Fight before BotLongTermGoal, the only path that arms
	 * the exit directive (WiredIntel_TrySetExitGoal), so an autopilot that sees
	 * an enemy on its first thinks fights instead of advancing until it loses
	 * sight of it.  Measured on e1m1 (16 lanes): grunt 219 at spawn put the bot
	 * in Battle_Fight at 7.0 s, strafing into the wall at (561 -239) without a
	 * shot, and the exit was armed at 8.1-9.2 s.  Selection is unchanged (the
	 * item-vs-exit comparison still decides); only its order against the enemy
	 * search moves, for a bot with no directive yet on a map with an exit. */
	if ( bs->wiredIntelActive && bs->directives.tactical.type == DIR_NONE &&
	     WiredIntel_MapHasExit( bs ) ) {
		bot_goal_t first;
		BotTeamGoals( bs, qfalse );
		(void)BotLongTermGoal( bs, bs->tfl, qfalse, &first );
	}
	/* no enemy — same mechanism as the NBG twin above; see the reasoning there.
	 * The clear is only sound when this frame will exit the node on acquisition, which
	 * is false on the directive-locked path.  This is where it was measured: 4,161
	 * clears against 12 Battle entries on one run, starving the reaction gate so the
	 * bot never fired.  The two sites are one defect and are fixed together — repairing
	 * only the one that happened to be exercised would leave its twin latent. */
	if ( !bs->directives.directiveLocked ) {
		if ( bs->enemy >= 0 && bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 2 )
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d was=%d (ltg-state reset)\n", bs->client, bs->enemy );
		bs->enemy = -1;
		bs->enemyvisible_time = 0;
	} else if ( bs->enemy >= 0 ) {
		bs->enemyvisible_time = FloatTime();
	}
	//
	if (bs->killedenemy_time > FloatTime() - 2) {
		if (wired_rng_float01( G_RNG_BOT( bs ) ) < bs->thinktime * 1) {
			trap_EA_Gesture(bs->client);
		}
	}
	//if there is an enemy
	if ( bs->directives.directiveLocked ) {
		/* Directive locked: keep pursuing objective, fire defensively */
		WiredIntel_DefensiveCombat( bs );
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d directiveLocked — defensive combat only\n", bs->client );
		}
	} else if (BotFindEnemy(bs, -1)) {
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BotFindEnemy=TRUE enemy=%d\n", bs->client, bs->enemy );
		}
		if (BotWantsToRetreat(bs)) {
			if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
				Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d WantsToRetreat=TRUE -> Battle_Retreat\n", bs->client );
			}
			//keep the current long term goal and retreat
			AIEnter_Battle_Retreat(bs, "seek ltg: found enemy");
			return qfalse;
		}
		if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
			Com_Log( SEV_INFO, LOG_CH( ch_botai ), "cl=%d WantsToRetreat=FALSE -> Battle_Fight\n",
					 bs->client );
		}
		trap_BotResetLastAvoidReach( bs->ms );
		//empty the goal stack
		trap_BotEmptyGoalStack( bs->gs );
		//go fight
		AIEnter_Battle_Fight( bs, "seek ltg: found enemy" );
		return qfalse;

	} else if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 ) {
		static float s_noEnemyLTG[MAX_CLIENTS];
		if ( FloatTime() - s_noEnemyLTG[bs->client] > 2.0f ) {
			s_noEnemyLTG[bs->client] = FloatTime();
			Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d BotFindEnemy=FALSE hp=%d lasthp=%d\n",
				bs->client, bs->inventory[INVENTORY_HEALTH], bs->lasthealth );
		}
	}
	//
	BotTeamGoals(bs, qfalse);
	//get the current long term goal
	if (!BotLongTermGoal(bs, bs->tfl, qfalse, &goal)) {
		/* BotLongTermGoal failed (item not in AAS goal list or goal timer
		   expired).  If any directive locked a synthetic goal via FrameUpdate,
		   use it so movement continues instead of idling. */
		if ( bs->directives.directiveLocked && bs->teamgoal.areanum > 0 ) {
			goal = bs->teamgoal;
		} else if ( bs->directives.directiveLocked &&
		            bs->directives.tactical.type == DIR_SEEK_ITEM &&
		            bs->directives.useRawPosition ) {
			/* Raw EA movement (trap_EA_MoveForward/View) was already issued by
			   BotDirective_FrameUpdate.  Call BotSetupForMovement so the movement
			   engine flushes those commands into the user command, then return. */
			BotSetupForMovement(bs);
			return qtrue;
		} else {
			return qtrue;
		}
	}
	//if a WiredIntel directive specifies a fixed position, honor it precisely
	BotDirective_OverrideGoal(bs, &goal);
	//check for nearby goals periodicly
	if (bs->check_time < FloatTime()) {
		bs->check_time = FloatTime() + 0.5;
		//check if the bot wants to camp
		BotWantsToCamp(bs);
		//
		if (bs->ltgtype == LTG_DEFENDKEYAREA) range = 400;
		else range = 150;
		//
		if (gametype == GT_CTF) {
			//if carrying a flag the bot shouldn't be distracted too much
			if (BotCTFCarryingFlag(bs))
				range = 50;
		}
		else if (gametype == GT_1FCTF) {
			if (Bot1FCTFCarryingFlag(bs))
				range = 50;
		}
#if FEAT_HARVESTER
		else if (gametype == GT_HARVESTER) {
			if (BotHarvesterCarryingCubes(bs))
				range = 80;
		}
#endif
		//
		/* Directive-locked bots must not divert to nearby items — they have
		   a specific objective and picking up a shotgun on the way would
		   stall them in Seek_NBG for 4+ seconds per pickup. */
		if (!bs->directives.directiveLocked &&
		    BotNearbyGoal(bs, bs->tfl, &goal, range)) {
			trap_BotResetLastAvoidReach(bs->ms);
			//get the goal at the top of the stack
			//trap_BotGetTopGoal(bs->gs, &tmpgoal);
			//trap_BotGoalName(tmpgoal.number, buf, 144);
			//BotAI_Print(PRT_MESSAGE, "new nearby goal %s\n", buf);
			//time the bot gets to pick up the nearby goal item
			bs->nbg_time = FloatTime() + 4 + range * 0.01;
			AIEnter_Seek_NBG(bs, "ltg seek: nbg");
			return qfalse;
		}
	}
	//predict obstacles
	if (BotAIPredictObstacles(bs, &goal))
		return qfalse;
	//initialize the movement state
	BotSetupForMovement(bs);
	//move towards the goal
	BotNav_MoveToGoal(bs, &goal, &moveresult);
	//if the movement failed
	if (moveresult.failure) {
		//BotAI_Print(PRT_MESSAGE, "movement failure %d\n", moveresult.traveltype);
		bs->ltg_time = 0;
	}
	//
	BotAIBlocked(bs, &moveresult, qtrue);
	//
	BotClearPath(bs, &moveresult);
	BotMovementThink(bs, &moveresult);
	if (!bs->strafejump_active) {
		//if the viewangles are used for the movement
		if (moveresult.flags & (MOVERESULT_MOVEMENTVIEWSET|MOVERESULT_MOVEMENTVIEW|MOVERESULT_SWIMVIEW)) {
			VectorCopy(moveresult.ideal_viewangles, bs->ideal_viewangles);
		}
		//if waiting for something
		else if (moveresult.flags & MOVERESULT_WAITING) {
			if (wired_rng_float01( G_RNG_BOT( bs ) ) < bs->thinktime * 0.8) {
				BotRoamGoal(bs, target);
				VectorSubtract(target, bs->origin, dir);
				dir[2] = 0;
				vectoangles(dir, bs->ideal_viewangles);
				bs->ideal_viewangles[2] *= 0.5;
			}
		}
		else if (!(bs->flags & BFL_IDEALVIEWSET)) {
			if (BotNav_MovementViewTarget(bs->client, &goal, target)) {
				VectorSubtract(target, bs->origin, dir);
				dir[2] = 0;
				vectoangles(dir, bs->ideal_viewangles);
			}
			//FIXME: look at cluster portals?
			else if (VectorLengthSquared(moveresult.movedir)) {
				vectoangles(moveresult.movedir, bs->ideal_viewangles);
			}
			else if (wired_rng_float01( G_RNG_BOT( bs ) ) < bs->thinktime * 0.8) {
				BotRoamGoal(bs, target);
				VectorSubtract(target, bs->origin, dir);
				dir[2] = 0;
				vectoangles(dir, bs->ideal_viewangles);
				bs->ideal_viewangles[2] *= 0.5;
			}
			bs->ideal_viewangles[2] *= 0.5;
		}
	}
	//if the weapon is used for the bot movement
	if (moveresult.flags & MOVERESULT_MOVEMENTWEAPON) bs->weaponnum = moveresult.weapon;
	//
	return qtrue;
}

/*
==================
AIEnter_Battle_Fight
==================
*/
void AIEnter_Battle_Fight(bot_state_t *bs, char *s) {
	BotRecordNodeSwitch(bs, "battle fight", "", s);
	trap_BotResetLastAvoidReach(bs->ms);
	bs->ainode = AINode_Battle_Fight;
	bs->flags &= ~BFL_FIGHTSUICIDAL;
}

/*
==================
AIEnter_Battle_SuicidalFight
==================
*/
void AIEnter_Battle_SuicidalFight(bot_state_t *bs, char *s) {
	BotRecordNodeSwitch(bs, "battle fight", "", s);
	trap_BotResetLastAvoidReach(bs->ms);
	bs->ainode = AINode_Battle_Fight;
	bs->flags |= BFL_FIGHTSUICIDAL;
}

/*
==================
AINode_Battle_Fight
==================
*/
int AINode_Battle_Fight(bot_state_t *bs) {
	int areanum;
	vec3_t target;
	aas_entityinfo_t entinfo;
	bot_moveresult_t moveresult;

	// observer/intermission/dead cluster-exit guards are arbitrated once at the
	// root composite (AI_BuildRootComposite) before this node is dispatched.
	//
	// SEQUENCED-GOAL AUTHORITY: a directive-locked sequenced MOVEMENT step out-ranks
	// combat.  Seek_LTG's locked path already suppresses ENTERING a full fight (it
	// does defensive combat only), but a bot ALREADY in Battle_Fight when the step is
	// installed (an enemy found before the sequence began) would otherwise stay here,
	// where the single arbitration gate (BotGetLongTermGoal) is never called.  Bail
	// back to Seek_LTG so the gate runs and drives the step; the sequence's own
	// watchdog is the leash — if a monster genuinely blocks the launch, the step
	// aborts, authority releases, and normal AI (this fight) resumes.  Uses the
	// shipped AIEnter_Seek_LTG edge, not a new combat policy.
	if ( bs->wiredIntelActive && bs->directives.directiveLocked &&
	     WiredIntel_SequencedGoalHasMovementGoal( bs ) ) {
		AIEnter_Seek_LTG( bs, "battle fight: sequenced-goal authority" );
		return qfalse;
	}
	//if there is another better enemy
	if (BotFindEnemy(bs, bs->enemy)) {
#ifdef DEBUG
		BotAI_Print(PRT_MESSAGE, "found new better enemy\n");
#endif
	}
	//if no enemy
	if (bs->enemy < 0) {
		AIEnter_Seek_LTG(bs, "battle fight: no enemy");
		return qfalse;
	}
	//
	BotEntityInfo(bs->enemy, &entinfo);
	//if the enemy is dead
	if (bs->enemydeath_time) {
		if (bs->enemydeath_time < FloatTime() - 1.0) {
			bs->enemydeath_time = 0;
			if (bs->enemysuicide) {
				BotChat_EnemySuicide(bs);
			}
			if (bs->lastkilledplayer == bs->enemy && BotChat_Kill(bs)) {
				bs->stand_time = FloatTime() + BotChatTime(bs);
				AIEnter_Stand(bs, "battle fight: enemy dead");
			}
			else {
				bs->ltg_time = 0;
				AIEnter_Seek_LTG(bs, "battle fight: enemy dead");
			}
			return qfalse;
		}
	}
	else {
		if (EntityIsDead(&entinfo)) {
			bs->enemydeath_time = FloatTime();
		}
	}
	//if the enemy is invisible and not shooting the bot looses track easily
	if (EntityIsInvisible(&entinfo) && !EntityIsShooting(&entinfo)) {
		if (wired_rng_float01( G_RNG_BOT( bs ) ) < 0.2) {
			AIEnter_Seek_LTG(bs, "battle fight: invisible");
			return qfalse;
		}
	}
	//
	VectorCopy(entinfo.origin, target);
	// if not a player enemy
	if (bs->enemy >= MAX_CLIENTS) {
#if FEAT_OVERLOAD
		// if attacking an obelisk
		if ( bs->enemy == redobelisk.entitynum ||
			bs->enemy == blueobelisk.entitynum ) {
			target[2] += 16;
		}
#endif
	}
	//update the reachability area and origin if possible
	areanum = BotPointAreaNum(target);
	/* BotPointAreaNum returns 0 under Recast; always record last-seen position.
	 * Sentinel 1 satisfies Battle_Chase's non-zero check. */
	VectorCopy(target, bs->lastenemyorigin);
	bs->lastenemyareanum = 1;
	//mirror the last-seen threat into the belief store (threats producer)
	Belief_RecordThreat(bs, bs->enemy, target, bs->lastenemyareanum, FloatTime());
	//update the attack inventory values
	BotUpdateBattleInventory(bs, bs->enemy);
	//if the bot's health decreased
	if (bs->lastframe_health > bs->inventory[INVENTORY_HEALTH]) {
		if (BotChat_HitNoDeath(bs)) {
			bs->stand_time = FloatTime() + BotChatTime(bs);
			AIEnter_Stand(bs, "battle fight: chat health decreased");
			return qfalse;
		}
	}
	//if the bot hit someone
	if (bs->cur_ps.persistant[PERS_HITS] > bs->lasthitcount) {
		if (BotChat_HitNoKill(bs)) {
			bs->stand_time = FloatTime() + BotChatTime(bs);
			AIEnter_Stand(bs, "battle fight: chat hit someone");
			return qfalse;
		}
	}
	//if the enemy is not visible
	{
		float visNow = BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, bs->enemy);
		if (visNow > 0) {
			// keep enemyvisible_time current: other nodes (Chase/Retreat) and the
			// Seek_LTG exit below still read it, and the composite's Chase precondition
			// keys on the same live-visibility test.
			bs->enemyvisible_time = FloatTime();
		} else {
#if FEAT_OVERLOAD
			if (bs->enemy == redobelisk.entitynum || bs->enemy == blueobelisk.entitynum) {
				AIEnter_Battle_Chase(bs, "battle fight: obelisk out of sight");
				return qfalse;
			}
#endif
			// The Fight->Chase visibility transition (unseen-past-grace AND wants-chase)
			// now lives in the Fight/Chase sub-composite, whose incumbent-hysteresis
			// margin carries this same grace window. What stays here is the cluster-EXIT
			// to nav: when the bot has lost sight past the grace and does NOT want to
			// chase, it leaves combat for Seek_LTG. The grace check is preserved for
			// that exit; the wants-chase branch is the composite's job.
			if (bs->enemyvisible_time < FloatTime() - BATTLE_FIGHT_VIS_GRACE_MS * 0.001f) {
				if (!BotWantsToChase(bs)) {
					if ( bs->wiredIntelActive && trap_Cvar_VariableIntegerValue( "bot_debug" ) >= 1 )
						Com_Log( SEV_INFO, LOG_CH(ch_botai), "cl=%d enemy=%d unseen=%.2fs graceMs=%d -> seek-ltg\n",
							bs->client, bs->enemy,
							FloatTime() - bs->enemyvisible_time,
							BATTLE_FIGHT_VIS_GRACE_MS );
					AIEnter_Seek_LTG( bs, "battle fight: enemy out of sight" );
					return qfalse;
				}
			}
		}
	}
	//use holdable items
	BotBattleUseItems(bs);
	//
	bs->tfl = TFL_DEFAULT;
	if (WiredIntel_ProfileFieldOr(bs, WI_PROFILE_GRAPPLE, 0.0f) > 0.3f) bs->tfl |= TFL_GRAPPLEHOOK;
	//if in lava or slime the bot should be able to get out
	if (BotInLavaOrSlime(bs)) bs->tfl |= TFL_LAVA|TFL_SLIME;
	//
	if (BotCanAndWantsToRocketJump(bs)) {
		bs->tfl |= TFL_ROCKETJUMP;
	}
	//choose the best weapon to fight with
	BotChooseWeapon(bs);
	//do attack movements
	moveresult = BotAttackMove(bs, bs->tfl);
	//if the movement failed
	if (moveresult.failure) {
		//reset the avoid reach, otherwise bot is stuck in current area
		trap_BotResetAvoidReach(bs->ms);
		//BotAI_Print(PRT_MESSAGE, "movement failure %d\n", moveresult.traveltype);
		bs->ltg_time = 0;
	}
	//
	BotAIBlocked(bs, &moveresult, qfalse);
	BotMovementThink(bs, &moveresult);
	//aim at the enemy
	BotAimAtEnemy(bs);
	//attack the enemy if possible
	BotCheckAttack(bs);
	//if the bot wants to retreat
	if (!(bs->flags & BFL_FIGHTSUICIDAL)) {
		if (BotWantsToRetreat(bs)) {
			AIEnter_Battle_Retreat(bs, "battle fight: wants to retreat");
			return qtrue;
		}
	}
	return qtrue;
}

/*
==================
AIEnter_Battle_Chase
==================
*/
void AIEnter_Battle_Chase(bot_state_t *bs, char *s) {
	BotRecordNodeSwitch(bs, "battle chase", "", s);
	bs->chase_time = FloatTime();
	bs->ainode = AINode_Battle_Chase;
}

/*
==================
AINode_Battle_Chase
==================
*/
int AINode_Battle_Chase(bot_state_t *bs)
{
	bot_goal_t goal;
	vec3_t target, dir;
	bot_moveresult_t moveresult;
	float range;

	// observer/intermission/dead cluster-exit guards are arbitrated once at the
	// root composite (AI_BuildRootComposite) before this node is dispatched.
	// SEQUENCED-GOAL AUTHORITY (see AINode_Battle_Fight): a directive-locked movement
	// step out-ranks a chase; bail to Seek_LTG so the arbitration gate runs.
	if ( bs->wiredIntelActive && bs->directives.directiveLocked &&
	     WiredIntel_SequencedGoalHasMovementGoal( bs ) ) {
		AIEnter_Seek_LTG( bs, "battle chase: sequenced-goal authority" );
		return qfalse;
	}
	//if no enemy
	if (bs->enemy < 0) {
		AIEnter_Seek_LTG(bs, "battle chase: no enemy");
		return qfalse;
	}
	// The Chase->Fight visibility transition (enemy visible again) now lives in the
	// Fight/Chase sub-composite: when the enemy reappears, Chase loses its precondition
	// and the composite hands the slot back to Fight immediately (no dwell). It is not
	// re-issued here.
	//if there is another enemy — the better-enemy edge STAYS in the leaf. BotFindEnemy
	//selects a new target as a side effect (not a pure line-of-sight predicate), and it
	//is about enemy-switching, not the pure Fight<->Chase visibility arbitration.
	if (BotFindEnemy(bs, -1)) {
		AIEnter_Battle_Fight(bs, "battle chase: better enemy");
		return qfalse;
	}
	//there is no last enemy area
	if (!bs->lastenemyareanum) {
		AIEnter_Seek_LTG(bs, "battle chase: no enemy area");
		return qfalse;
	}
	//
	bs->tfl = TFL_DEFAULT;
	if (WiredIntel_ProfileFieldOr(bs, WI_PROFILE_GRAPPLE, 0.0f) > 0.3f) bs->tfl |= TFL_GRAPPLEHOOK;
	//if in lava or slime the bot should be able to get out
	if (BotInLavaOrSlime(bs)) bs->tfl |= TFL_LAVA|TFL_SLIME;
	//
	if (BotCanAndWantsToRocketJump(bs)) {
		bs->tfl |= TFL_ROCKETJUMP;
	}
	//map specific code
	BotMapScripts(bs);
	//create the chase goal
	goal.entitynum = bs->enemy;
	goal.areanum = bs->lastenemyareanum;
	VectorCopy(bs->lastenemyorigin, goal.origin);
	VectorSet(goal.mins, -8, -8, -8);
	VectorSet(goal.maxs, 8, 8, 8);
	//if the last seen enemy spot is reached the enemy could not be found
	if (trap_BotTouchingGoal(bs->origin, &goal)) bs->chase_time = 0;
	//if there's no chase time left
	if (!bs->chase_time || bs->chase_time < FloatTime() - 10) {
		AIEnter_Seek_LTG(bs, "battle chase: time out");
		return qfalse;
	}
	//check for nearby goals periodicly
	if (bs->check_time < FloatTime()) {
		bs->check_time = FloatTime() + 1;
		range = 150;
		//
		if (BotNearbyGoal(bs, bs->tfl, &goal, range)) {
			//the bot gets 5 seconds to pick up the nearby goal item
			bs->nbg_time = FloatTime() + 0.1 * range + 1;
			trap_BotResetLastAvoidReach(bs->ms);
			AIEnter_Battle_NBG(bs, "battle chase: nbg");
			return qfalse;
		}
	}
	//
	BotUpdateBattleInventory(bs, bs->enemy);
	//initialize the movement state
	BotSetupForMovement(bs);
	//move towards the goal
	BotNav_MoveToGoal(bs, &goal, &moveresult);
	//if the movement failed
	if (moveresult.failure) {
		//BotAI_Print(PRT_MESSAGE, "movement failure %d\n", moveresult.traveltype);
		bs->ltg_time = 0;
	}
	//
	BotAIBlocked(bs, &moveresult, qfalse);
	BotMovementThink(bs, &moveresult);
	//
	if (!(bs->flags & BFL_IDEALVIEWSET)) {
		if (bs->chase_time > FloatTime() - 2) {
			BotAimAtEnemy(bs);
		}
		else {
			if (BotNav_MovementViewTarget(bs->client, &goal, target)) {
				VectorSubtract(target, bs->origin, dir);
				vectoangles(dir, bs->ideal_viewangles);
			}
			else {
				vectoangles(moveresult.movedir, bs->ideal_viewangles);
			}
		}
		bs->ideal_viewangles[2] *= 0.5;
	}
	//if the weapon is used for the bot movement
	if (moveresult.flags & MOVERESULT_MOVEMENTWEAPON) bs->weaponnum = moveresult.weapon;
	//if the bot is in the area the enemy was last seen in
	if (bs->areanum == bs->lastenemyareanum) bs->chase_time = 0;
	//if the bot wants to retreat (the bot could have been damage during the chase)
	if (BotWantsToRetreat(bs)) {
		AIEnter_Battle_Retreat(bs, "battle chase: wants to retreat");
		return qtrue;
	}
	return qtrue;
}

/*
==================
AIEnter_Battle_Retreat
==================
*/
void AIEnter_Battle_Retreat(bot_state_t *bs, char *s) {
	BotRecordNodeSwitch(bs, "battle retreat", "", s);
	bs->ainode = AINode_Battle_Retreat;
}

/*
==================
AINode_Battle_Retreat
==================
*/
int AINode_Battle_Retreat(bot_state_t *bs) {
	bot_goal_t goal;
	aas_entityinfo_t entinfo;
	bot_moveresult_t moveresult;
	vec3_t target, dir;
	float attack_skill, range;
	int areanum;

	// observer/intermission/dead cluster-exit guards are arbitrated once at the
	// root composite (AI_BuildRootComposite) before this node is dispatched.
	//if no enemy
	if (bs->enemy < 0) {
		AIEnter_Seek_LTG(bs, "battle retreat: no enemy");
		return qfalse;
	}
	//
	BotEntityInfo(bs->enemy, &entinfo);
	if (EntityIsDead(&entinfo)) {
		AIEnter_Seek_LTG(bs, "battle retreat: enemy dead");
		return qfalse;
	}
	//if there is another better enemy
	if (BotFindEnemy(bs, bs->enemy)) {
#ifdef DEBUG
		BotAI_Print(PRT_MESSAGE, "found new better enemy\n");
#endif
	}
	//
	bs->tfl = TFL_DEFAULT;
	if (WiredIntel_ProfileFieldOr(bs, WI_PROFILE_GRAPPLE, 0.0f) > 0.3f) bs->tfl |= TFL_GRAPPLEHOOK;
	//if in lava or slime the bot should be able to get out
	if (BotInLavaOrSlime(bs)) bs->tfl |= TFL_LAVA|TFL_SLIME;
	//map specific code
	BotMapScripts(bs);
	//update the attack inventory values
	BotUpdateBattleInventory(bs, bs->enemy);
	//if the bot doesn't want to retreat anymore... probably picked up some nice items
	if (BotWantsToChase(bs)) {
		//empty the goal stack, when chasing, only the enemy is the goal
		trap_BotEmptyGoalStack(bs->gs);
		//go chase the enemy
		AIEnter_Battle_Chase(bs, "battle retreat: wants to chase");
		return qfalse;
	}
	//update the last time the enemy was visible
	if (BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, bs->enemy)) {
		bs->enemyvisible_time = FloatTime();
		VectorCopy(entinfo.origin, target);
		// if not a player enemy
		if (bs->enemy >= MAX_CLIENTS) {
#if FEAT_OVERLOAD
			// if attacking an obelisk
			if ( bs->enemy == redobelisk.entitynum ||
				bs->enemy == blueobelisk.entitynum ) {
				target[2] += 16;
			}
#endif
		}
		//update the reachability area and origin if possible
		areanum = BotPointAreaNum(target);
		VectorCopy(target, bs->lastenemyorigin);
		bs->lastenemyareanum = 1;
		//mirror the last-seen threat into the belief store (threats producer)
		Belief_RecordThreat(bs, bs->enemy, target, bs->lastenemyareanum, FloatTime());
	}
	//if the enemy is NOT visible for 4 seconds
	if (bs->enemyvisible_time < FloatTime() - 4) {
		AIEnter_Seek_LTG(bs, "battle retreat: lost enemy");
		return qfalse;
	}
	//else if the enemy is NOT visible
	if ( bs->enemyvisible_time < FloatTime() ) {
		//if there is another enemy
		if ( BotFindEnemy( bs, -1 ) ) {
			AIEnter_Battle_Fight( bs, "battle retreat: another enemy" );
			return qfalse;
		}
	}
	//
	BotTeamGoals(bs, qtrue);
	//use holdable items
	BotBattleUseItems(bs);
	//get the current long term goal while retreating
	if (!BotLongTermGoal(bs, bs->tfl, qtrue, &goal)) {
		AIEnter_Battle_SuicidalFight(bs, "battle retreat: no way out");
		return qfalse;
	}
	//check for nearby goals periodicly
	if (bs->check_time < FloatTime()) {
		bs->check_time = FloatTime() + 1;
		range = 150;
		if (gametype == GT_CTF) {
			//if carrying a flag the bot shouldn't be distracted too much
			if (BotCTFCarryingFlag(bs))
				range = 50;
		}
		else if (gametype == GT_1FCTF) {
			if (Bot1FCTFCarryingFlag(bs))
				range = 50;
		}
#if FEAT_HARVESTER
		else if (gametype == GT_HARVESTER) {
			if (BotHarvesterCarryingCubes(bs))
				range = 80;
		}
#endif
		//
		if (BotNearbyGoal(bs, bs->tfl, &goal, range)) {
			trap_BotResetLastAvoidReach(bs->ms);
			//time the bot gets to pick up the nearby goal item
			bs->nbg_time = FloatTime() + range / 100 + 1;
			AIEnter_Battle_NBG(bs, "battle retreat: nbg");
			return qfalse;
		}
	}
	//initialize the movement state
	BotSetupForMovement(bs);
	//move towards the goal
	BotNav_MoveToGoal(bs, &goal, &moveresult);
	//if the movement failed
	if (moveresult.failure) {
		//BotAI_Print(PRT_MESSAGE, "movement failure %d\n", moveresult.traveltype);
		bs->ltg_time = 0;
	}
	//
	BotAIBlocked(bs, &moveresult, qfalse);
	BotMovementThink(bs, &moveresult);
	//choose the best weapon to fight with
	BotChooseWeapon(bs);
	//if the view is fixed for the movement
	if (!(bs->flags & BFL_IDEALVIEWSET)) {
		if ( bs->wiredIntelActive ) {
			attack_skill = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_ATTACK_SKILL, 0.5f );
		} else {
			attack_skill = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_ATTACK_SKILL, 0, 1);
		}
		//if the bot is skilled enough
		if (attack_skill > 0.3) {
			BotAimAtEnemy(bs);
		}
		else {
			if (BotNav_MovementViewTarget(bs->client, &goal, target)) {
				VectorSubtract(target, bs->origin, dir);
				vectoangles(dir, bs->ideal_viewangles);
			}
			else {
				vectoangles(moveresult.movedir, bs->ideal_viewangles);
			}
			bs->ideal_viewangles[2] *= 0.5;
		}
	}
	//if the weapon is used for the bot movement
	if (moveresult.flags & MOVERESULT_MOVEMENTWEAPON) bs->weaponnum = moveresult.weapon;
	//attack the enemy if possible
	BotCheckAttack(bs);
	//
	return qtrue;
}

/*
==================
AIEnter_Battle_NBG
==================
*/
void AIEnter_Battle_NBG(bot_state_t *bs, char *s) {
	BotRecordNodeSwitch(bs, "battle NBG", "", s);
	bs->ainode = AINode_Battle_NBG;
}

/*
==================
AINode_Battle_NBG
==================
*/
int AINode_Battle_NBG(bot_state_t *bs) {
	int areanum;
	bot_goal_t goal;
	aas_entityinfo_t entinfo;
	bot_moveresult_t moveresult;
	float attack_skill;
	vec3_t target, dir;

	// observer/intermission/dead cluster-exit guards are arbitrated once at the
	// root composite (AI_BuildRootComposite) before this node is dispatched.
	//if no enemy
	if (bs->enemy < 0) {
		AIEnter_Seek_NBG(bs, "battle nbg: no enemy");
		return qfalse;
	}
	//
	BotEntityInfo(bs->enemy, &entinfo);
	if (EntityIsDead(&entinfo)) {
		AIEnter_Seek_NBG(bs, "battle nbg: enemy dead");
		return qfalse;
	}
	//
	bs->tfl = TFL_DEFAULT;
	if (WiredIntel_ProfileFieldOr(bs, WI_PROFILE_GRAPPLE, 0.0f) > 0.3f) bs->tfl |= TFL_GRAPPLEHOOK;
	//if in lava or slime the bot should be able to get out
	if (BotInLavaOrSlime(bs)) bs->tfl |= TFL_LAVA|TFL_SLIME;
	//
	if (BotCanAndWantsToRocketJump(bs)) {
		bs->tfl |= TFL_ROCKETJUMP;
	}
	//map specific code
	BotMapScripts(bs);
	//update the last time the enemy was visible
	if (BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, bs->enemy)) {
		bs->enemyvisible_time = FloatTime();
		VectorCopy(entinfo.origin, target);
		// if not a player enemy
		if (bs->enemy >= MAX_CLIENTS) {
#if FEAT_OVERLOAD
			// if attacking an obelisk
			if ( bs->enemy == redobelisk.entitynum ||
				bs->enemy == blueobelisk.entitynum ) {
				target[2] += 16;
			}
#endif
		}
		//update the reachability area and origin if possible
		areanum = BotPointAreaNum(target);
		VectorCopy(target, bs->lastenemyorigin);
		bs->lastenemyareanum = 1;
		//mirror the last-seen threat into the belief store (threats producer)
		Belief_RecordThreat(bs, bs->enemy, target, bs->lastenemyareanum, FloatTime());
	}
	//if the bot has no goal or touches the current goal
	if (!trap_BotGetTopGoal(bs->gs, &goal)) {
		bs->nbg_time = 0;
	}
	else if (BotReachedGoal(bs, &goal)) {
		bs->nbg_time = 0;
	}
	//
	if (bs->nbg_time < FloatTime()) {
		//pop the current goal from the stack
		trap_BotPopGoal(bs->gs);
		//if the bot still has a goal
		if (trap_BotGetTopGoal(bs->gs, &goal))
			AIEnter_Battle_Retreat(bs, "battle nbg: time out");
		else
			AIEnter_Battle_Fight(bs, "battle nbg: time out");
		//
		return qfalse;
	}
	//initialize the movement state
	BotSetupForMovement(bs);
	//move towards the goal
	BotNav_MoveToGoal(bs, &goal, &moveresult);
	//if the movement failed
	if (moveresult.failure) {
		//BotAI_Print(PRT_MESSAGE, "movement failure %d\n", moveresult.traveltype);
		bs->nbg_time = 0;
	}
	//
	BotAIBlocked(bs, &moveresult, qfalse);
	BotMovementThink(bs, &moveresult);
	//update the attack inventory values
	BotUpdateBattleInventory(bs, bs->enemy);
	//choose the best weapon to fight with
	BotChooseWeapon(bs);
	//if the view is fixed for the movement
	if (!(bs->flags & BFL_IDEALVIEWSET)) {
		if ( bs->wiredIntelActive ) {
			attack_skill = WiredIntel_ProfileFieldOr( bs, WI_PROFILE_ATTACK_SKILL, 0.5f );
		} else {
			attack_skill = trap_Characteristic_BFloat(bs->character, CHARACTERISTIC_ATTACK_SKILL, 0, 1);
		}
		//if the bot is skilled enough and the enemy is visible
		if (attack_skill > 0.3) {
			//&& BotEntityVisible(bs->entitynum, bs->eye, bs->viewangles, 360, bs->enemy)
			BotAimAtEnemy(bs);
		}
		else {
			if (BotNav_MovementViewTarget(bs->client, &goal, target)) {
				VectorSubtract(target, bs->origin, dir);
				vectoangles(dir, bs->ideal_viewangles);
			}
			else {
				vectoangles(moveresult.movedir, bs->ideal_viewangles);
			}
			bs->ideal_viewangles[2] *= 0.5;
		}
	}
	//if the weapon is used for the bot movement
	if (moveresult.flags & MOVERESULT_MOVEMENTWEAPON) bs->weaponnum = moveresult.weapon;
	//attack the enemy if possible
	BotCheckAttack(bs);
	//
	return qtrue;
}
