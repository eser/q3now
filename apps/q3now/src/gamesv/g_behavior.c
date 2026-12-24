// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
===========================================================================
g_behavior.c -- non-client monster behavior tick (the decision layer).

A monster is two stacked non-client systems: it DECIDES (this behavior layer)
and it MOVES (the nav-follower movement layer in g_bot_nav.c). G_RunBehavior is
the upper hook — dispatched each server frame from G_RunFrame when ent->aiThink
is set.
===========================================================================
*/

#include "g_local.h"
#include "g_behavior.h"
#include "wired/core/events/hearing.h"

#if FEAT_MONSTER_AI

LOG_DECLARE_CHANNEL( ch_behavior, "game.behavior" );
LOG_DECLARE_CHANNEL( ch_botai, "botlib.ai" );   /* shared bot-nav telemetry stream */

/* ── Per-monster behavior-state pool ──────────────────────────────────────
 *
 * A non-client monster acquires one of these slots into ent->behaviorState to
 * store its behavior-FSM state — the decision-layer analog of the nav-movement
 * pool (navEntityPool in g_bot_nav.c). On demand rather than a flat
 * MAX_GENTITIES array; sized to MAX_MONSTERS, the shared cap that also sizes
 * the nav pool, so a monster that both moves and thinks gets a slot from each
 * without the caps diverging. Acquire/release are balanced; the pool resets
 * each map. */
static behaviorState_t behaviorPool[MAX_MONSTERS];
static gentity_t      *behaviorOwners[MAX_MONSTERS];
#if FEAT_RECAST_NAVMESH
// Transient path validation, rebuilt on load. The FSM and goal remain
// authoritative in the campaign save.
typedef struct {
	int spentHealth, deadline, nextCheck, plans, holdUntil, lastProgress;
	float remaining;
} wired_retreat_t;
static wired_retreat_t retreats[MAX_MONSTERS];

typedef struct {
	vec3_t motion, watch, hide, exit;
	int deadline, sample, enemy;
	unsigned stamp;
} wired_ambush_t;
static wired_ambush_t ambushes[MAX_MONSTERS];

static wired_ambush_t *wired_ambush_for( gentity_t *ent ) {
	return &ambushes[ent->behaviorState - behaviorPool];
}
static qboolean wired_ambushing( int state ) {
	return state == BSTATE_STALK || state == BSTATE_AMBUSH || state == BSTATE_EMERGE;
}
static void wired_drop_ambush( gentity_t *ent, int state, const char *reason );

static wired_retreat_t *wired_retreat_for( gentity_t *ent ) {
	return &retreats[ent->behaviorState - behaviorPool];
}
#endif

#define Q1_AI_TICK_MS 100
#include "g_q1_walk.inc"
#include "g_personality.inc"
#include "g_squad.inc"
#include "g_tactics.inc"

// FireWeapon resolves hits before ClientEvents emits the sound. Scope the
// hit mask to that call, so distinct shots in one server frame stay distinct.
static gentity_t *wired_shooter;
static byte wired_hit[MAX_MONSTERS];

void wired_shot_begin( gentity_t *shooter ) {
	wired_shooter = shooter;
	memset( wired_hit, 0, sizeof(wired_hit) );
}

void wired_shot_end( void ) {
	wired_shooter = NULL;
}

// VM handles belong to this world only. Keep them outside serialized slots.
// Key by entity so reset also works after a save load wipes g_entities.
static int monsterCharacters[MAX_GENTITIES];
static int q1SightEntity = ENTITYNUM_NONE;
static int q1SightTime;

int Behavior_Q1ExplosionDamage( gentity_t *ent, int damage ) {
	if ( !ent->behaviorState || !monsterCharacters[ent->s.number] ) return damage;
	int percent = Q1_Walker( ent )->explosionPercent;
	return percent > 0 && percent < 100 ? damage * percent / 100 : damage;
}

static void Behavior_UnbindCharacter( int number )
{
	if ( q1SightEntity == number ) q1SightEntity = ENTITYNUM_NONE;
	int handle = monsterCharacters[number];
	if ( !handle ) return;
	monsterCharacters[number] = 0;
	trap_MonsterLuaUnbind( number );
	trap_BotFreeCharacter( handle );
}

static void Q1_LoadAttacks( gentity_t *ent, const char *name );

qboolean Behavior_BindCharacter( gentity_t *ent, const char *name )
{
	char path[MAX_QPATH + 32];
	int number = ent->s.number;
	behaviorState_t *bs = ent->behaviorState;
	float skill = ( Com_Clamp( 1, 5, bs->difficultySkill ) - 1 ) / 4.0f;

	Behavior_UnbindCharacter( number );
	bs->luaDecide = qfalse;
	Com_sprintf( path, sizeof( path ), "characters/%s/main.lua", name );
	int handle = trap_BotLoadCharacter( path, skill );
	// Bot API uses negative Lua handles, the monster API takes their magnitude.
	int bound = handle < 0 ? trap_MonsterLuaBind( number, -handle ) : 0;
	if ( !bound ) {
		if ( handle ) trap_BotFreeCharacter( handle );
		Com_Log( SEV_WARN, LOG_CH(ch_behavior), "monster %d: cannot bind '%s'\n", number, name );
		return qfalse;
	}
	monsterCharacters[number] = handle;
	wired_init_personality( ent, name );
	Q1_LoadWalk( ent, name );
	Q1_LoadAttacks( ent, name );
	bs->luaDecide = ( bound == 2 );
	return qtrue;
}

/*
=================
Behavior_ResetPool — free every slot (called on map/game init)
=================
*/
void Behavior_ResetPool( void )
{
	for ( int i = 0; i < MAX_GENTITIES; i++ ) Behavior_UnbindCharacter( i );
	wired_shot_end();
	memset( behaviorPool, 0, sizeof( behaviorPool ) );
	memset( behaviorOwners, 0, sizeof( behaviorOwners ) );
	memset( squadSlots, 0, sizeof( squadSlots ) );
}

/*
=================
Behavior_AcquireState — grab a free pool slot for this entity

Zeroes the slot, marks it active, points ent->behaviorState at it. Returns NULL
if the pool is exhausted (the caller must handle having no behavior-state).
=================
*/
struct behaviorState_s *Behavior_AcquireState( gentity_t *ent )
{
	int i;

	if ( !ent ) return NULL;
	if ( ent->behaviorState ) return ent->behaviorState;   /* already holds one */

	for ( i = 0; i < MAX_MONSTERS; i++ ) {
		if ( !behaviorOwners[i] ) {
			behaviorOwners[i] = ent;
#if FEAT_RECAST_NAVMESH
			retreats[i] = (wired_retreat_t){0};
			ambushes[i] = (wired_ambush_t){0};
#endif
			memset( &behaviorPool[i], 0, sizeof( behaviorPool[i] ) );
			wired_hit[i] = 0;
			behaviorPool[i].active = qtrue;
			behaviorPool[i].scriptTarget = ENTITYNUM_NONE;
			behaviorPool[i].emotions.morale = 50;
			behaviorPool[i].commitment = wired_new_order( WI_BALANCED );
			ent->behaviorState = &behaviorPool[i];
			return ent->behaviorState;
		}
	}

	Com_Log( SEV_WARN, LOG_CH(ch_behavior),
		"behavior-state pool exhausted (%d slots) — entity %d gets no behavior\n",
		MAX_MONSTERS, (int)( ent - g_entities ) );
	return NULL;
}

/*
=================
Behavior_ReleaseState — return this entity's slot to the pool

Idempotent: releasing an entity with no behavior-state (or a pointer outside the
pool) is a no-op. Clears ent->behaviorState.
=================
*/
void Behavior_ReleaseState( gentity_t *ent )
{
	if ( !ent || !ent->behaviorState ) return;

	ptrdiff_t idx = ent->behaviorState - behaviorPool;
	if ( idx >= 0 && idx < MAX_MONSTERS ) {
		Behavior_UnbindCharacter( ent->s.number );
		squadSlots[idx] = (wired_squad_slot_t){0};
		behaviorOwners[idx] = NULL;
	}
	ent->behaviorState = NULL;
}

/*
=================
Behavior_SlotSize / Behavior_SaveSlot / Behavior_LoadSlot — savegame accessors

The pool (behaviorPool / behaviorOwners) is file-static, so the Phase-4
serializer reaches a slot only through these. behaviorState_t is pure data (all
int/float/qboolean; entity refs are ENTITYNUM values, not pointers), so a slot
serializes as a verbatim blob. Slot<->entity association is recovered on load by
re-acquiring a slot for the entity, so the pool's internal owner map is NOT
serialized — it is rebuilt by the load re-acquiring exactly the saved entities.
=================
*/
size_t Behavior_SlotSize( void )
{
	return sizeof( behaviorState_t );
}

int Behavior_SaveSlot( gentity_t *ent, void *out, size_t slotBytes )
{
	if ( !ent || !ent->behaviorState || slotBytes != sizeof( behaviorState_t ) ) {
		return 0;   // no slot to save (or a size-mismatch guard)
	}
	behaviorState_t saved = *ent->behaviorState;
	if ( !wired_confidence( &saved.observation, saved.enemy, level.time ) )
		saved.observation = (wired_observation_t){0};
	if ( saved.action.kind )
		saved.action.kind |= saved.action.kind > WIRED_ACTION_ID_MASK ? WIRED_ACTION_EXTENDED : WIRED_ACTION_VERSION;
	memcpy( out, &saved, sizeof(saved) );
	return 1;
}

static void Q1_RestoreAttack( gentity_t *ent );

int Behavior_LoadSlot( gentity_t *ent, const void *in, size_t slotBytes )
{
	behaviorState_t *bs;

	if ( !ent || (slotBytes != sizeof( behaviorState_t ) && slotBytes != WIRED_COMMITMENT_BEHAVIOR_BYTES &&
	               slotBytes != WIRED_REACTION_BEHAVIOR_BYTES &&
	               slotBytes != WIRED_EMOTION_BEHAVIOR_BYTES &&
	               slotBytes != WIRED_PERSONALITY_BEHAVIOR_BYTES &&
	               slotBytes != WIRED_LEGACY_BEHAVIOR_BYTES) ) {
		return 0;
	}
	bs = Behavior_AcquireState( ent );   // grabs a free pool slot, links ent->behaviorState
	if ( !bs ) {
		return 0;   // pool exhausted
	}
	memcpy( bs, in, WIRED_LEGACY_BEHAVIOR_BYTES );
	bs->active = qtrue;
	// Old saves stored a hearing timestamp here, with no verifiable source.
	if ( !wired_observation_source( &bs->observation ) )
		bs->observation = (wired_observation_t){0};
	bs->luaDecide = qfalse;
	if ( ent->aiThink && ent->s.modelindex2 > 0 && ent->s.modelindex2 < MAX_MODELS ) {
		char tag[MAX_QPATH];
		trap_GetConfigstring( CS_MODELS + ent->s.modelindex2, tag, sizeof( tag ) );
		if ( !strncmp( tag, "characters/", 11 ) ) {
			char *end = strchr( tag + 11, '/' );
			if ( end && !strcmp( end, "/tag" ) ) {
				*end = '\0';
				if ( !Behavior_BindCharacter( ent, tag + 11 ) ) return 0;
			}
		}
	}
	// Binding creates a fresh profile for legacy saves only. New records
	// retain the original individual even if the manifest has changed.
	if ( slotBytes >= WIRED_PERSONALITY_BEHAVIOR_BYTES )
		memcpy( &bs->personality, (const byte *)in + WIRED_LEGACY_BEHAVIOR_BYTES, sizeof(bs->personality) );
	if ( slotBytes >= WIRED_EMOTION_BEHAVIOR_BYTES )
		memcpy( &bs->emotions, (const byte *)in + WIRED_PERSONALITY_BEHAVIOR_BYTES, sizeof(bs->emotions) );
	else
		bs->emotions = (wired_emotions_t){ .morale = 50 };
	bs->reaction = (wired_reaction_t){0};
	if ( slotBytes >= WIRED_REACTION_BEHAVIOR_BYTES )
		memcpy( &bs->reaction, (const byte *)in + WIRED_EMOTION_BEHAVIOR_BYTES, sizeof(bs->reaction) );
	bs->commitment = wired_new_order( WI_BALANCED );
	if ( slotBytes >= WIRED_COMMITMENT_BEHAVIOR_BYTES )
		memcpy( &bs->commitment, (const byte *)in + WIRED_REACTION_BEHAVIOR_BYTES, sizeof(bs->commitment) );
	if ( slotBytes == sizeof(*bs) )
		memcpy( (byte *)bs + WIRED_COMMITMENT_BEHAVIOR_BYTES, (const byte *)in + WIRED_COMMITMENT_BEHAVIOR_BYTES,
		        sizeof(*bs) - WIRED_COMMITMENT_BEHAVIOR_BYTES );
	Q1_RestoreAttack( ent );
#if FEAT_RECAST_NAVMESH
	// Revalidate transient positions against the restored world before use.
	if ( wired_ambushing( bs->state ) ) wired_drop_ambush( ent, BSTATE_HUNT, "restore" );
#endif
	return 1;
}

/* ── The first native behavior states ─────────────────────────────────────
 *
 * Battle / Hunt / TakeCover — a small monster-agnostic combat FSM. The DECIDE
 * (which state) is pure C and throttled: it re-evaluates on a slow tick
 * (BEHAVIOR_THINK_MS), NOT every server frame, so N monsters cost N cheap
 * decides per ~150ms, not per frame. Between decides the current state keeps
 * ACTING every frame (Battle keeps swinging on its own timer; Hunt/TakeCover
 * ride the nav-follower, which advances continuously below). This decide-slow /
 * act-fast split is what makes a crowd of monsters affordable — the behavior
 * analog of the nav-follower's per-leg (not per-frame) re-steer.
 *
 * No Lua here: the decide is 100% native. A monster with a Lua decide-override
 * is a later opt-in; the C FSM is the floor every monster falls to. */

#define BEHAVIOR_THINK_MS      150    /* re-decide cadence (≈6-7 decides/sec)  */
#define BEHAVIOR_ATTACK_MS     600    /* min gap between melee swings          */
#define BEHAVIOR_SIGHT_RANGE   2000.0f /* beyond this the enemy is "lost"      */
#define BEHAVIOR_BATTLE_RANGE  80.0f  /* within this = in melee range          */
#define BEHAVIOR_MELEE_REACH   80.0f  /* melee trace length                    */
#define BEHAVIOR_MELEE_DAMAGE  15     /* per-swing damage                      */
#define BEHAVIOR_EYE_HEIGHT    48.0f  /* monster eye above its origin          */
#define BEHAVIOR_LOWHEALTH     30     /* at/below this health → TakeCover      */
#define BEHAVIOR_COVER_DIST    400.0f /* how far to retreat for cover          */
#define BEHAVIOR_HUNT_GIVEUP   8000   /* ms hunting a cold trail before idle   */
#define BEHAVIOR_COVER_HOLD    8000   /* ms hard cap in cover before re-engage */
#define BEHAVIOR_SIGHT_GRACE   500    /* ms a lost LOS is tolerated before Hunt */
#define BEHAVIOR_COVER_REGEN   10     /* health regained per decide tick in cover */
#define BEHAVIOR_HEALTH_FULL   100    /* absolute health ceiling (full)         */
#define BEHAVIOR_COVER_CAP     50     /* in-cover regen ceiling: recover enough
                                       * to clear the low-health line and re-engage,
                                       * but NEVER back to full — so damage taken
                                       * across fights accumulates and a monster
                                       * under sustained fire stays killable
                                       * (LOWHEALTH < this < HEALTH_FULL)        */

/* ── awareness axis tunables ── */
#define BEHAVIOR_QUERY_ARRIVE  64.0f  /* investigate goal reached within this    */
#define BEHAVIOR_ALERT_GIVEUP  10000  /* ms searching (alert) before relax       */
#define BEHAVIOR_WANDER_RADIUS 48.0f  /* patrol wander goal reached within this  */
#define BEHAVIOR_FLEE_DIST     600.0f /* how far to run in a no-cover flee        */

#define Q1_SPAWNFLAG_NEARSIGHTED 8192
/* g_skill=3 is exact authored identity.  Easier/harder levels change a small
 * native attribute band, not the number of behavior ticks per server frame:
 * perception, reaction cadence and attack cadence/damage.  The value is
 * snapped at spawn into behaviorState_t, so this adds no cvar work to the hot
 * loop and gives the later character-table bands a stable carrier. */
static int Behavior_SkillIndex( const behaviorState_t *bs )
{
	return Com_Clamp( 1, 5, bs ? bs->difficultySkill : 3 ) - 1;
}

static int Behavior_ThinkInterval( const behaviorState_t *bs )
{
	static const int value[5] = { 220, 180, BEHAVIOR_THINK_MS, 125, 100 };
	return value[Behavior_SkillIndex( bs )];
}

static int Behavior_AttackInterval( const behaviorState_t *bs )
{
	static const int value[5] = { 800, 700, BEHAVIOR_ATTACK_MS, 525, 450 };
	return value[Behavior_SkillIndex( bs )];
}

static int Behavior_MeleeDamage( const behaviorState_t *bs )
{
	static const int value[5] = { 10, 12, BEHAVIOR_MELEE_DAMAGE, 18, 20 };
	return value[Behavior_SkillIndex( bs )];
}

/*
=================
Behavior_EnemyEnt — resolve the current enemy entity, or NULL

Returns NULL when there is no enemy, the enemy slot is free, or the enemy is
dead — so every state can treat NULL as "no valid target".
=================
*/
static gentity_t *Behavior_EnemyEnt( behaviorState_t *bs )
{
	gentity_t *enemy;

	if ( bs->enemy < 0 || bs->enemy >= MAX_GENTITIES || bs->enemy == ENTITYNUM_NONE ) {
		return NULL;
	}
	enemy = &g_entities[bs->enemy];
	if ( !enemy->inuse || enemy->health <= 0 ) {
		return NULL;
	}
	return enemy;
}

// swimmonster_start_go sets a lower view offset than walk/fly monsters.
static float Q1_EyeHeight( const gentity_t *ent ) {
	return ent->navMovement == NAVMOVE_SWIM ? 10 : 25;
}

/*
=================
Behavior_CanSeeEnemy — throttled line-of-sight test

Reuses CanDamage (a solid-only multi-sample trace to the target bounds) from the
monster's eye. Cheap: a handful of traces, and only ever called from the decide
tick (BEHAVIOR_THINK_MS), never per frame.
=================
*/
static qboolean Behavior_CanSeeEnemy( gentity_t *ent, gentity_t *enemy )
{
	vec3_t eye;

	if ( !enemy || (enemy->flags & (FL_CLOAK | FL_NOTARGET)) ||
	     (enemy->client && enemy->client->ps.powerups[PW_INVIS] > level.time) ) return qfalse;

	VectorCopy( ent->r.currentOrigin, eye );
	eye[2] += ( ent->flags & FL_Q1MONSTER ) ? Q1_EyeHeight( ent ) : BEHAVIOR_EYE_HEIGHT;
	return CanDamage( enemy, eye );
}

// quakec_mg3/ai.qc FindTarget and FoundTarget. A newly alerted monster
// briefly becomes a visible cue for nearby monsters. Ambush ignores that
// cue, but still allows direct sight and retaliation against a shooter.
static qboolean Behavior_Q1Player( gentity_t *ent, gentity_t *player )
{
	return player && player->inuse && player->client && player->health > 0 &&
	       player->client->sess.sessionTeam != TEAM_SPECTATOR &&
	       !( player->flags & FL_NOTARGET ) && !G_SameSquad( ent, player );
}

static qboolean Q1_LineOfSight( gentity_t *ent, const vec3_t eye, const vec3_t target, const gentity_t *victim )
{
	// From air, trace liquid brushes too, even when both eyes are dry.
	// Underwater the same mask would start solid inside the liquid.
	trace_t tr;
	int mask = victim ? MASK_SHOT : MASK_SOLID;
	if ( trap_PointContents( eye, ent->s.number ) & MASK_WATER ) {
		if ( !( trap_PointContents( target, ENTITYNUM_NONE ) & MASK_WATER ) ) return qfalse;
	} else {
		mask |= MASK_WATER;
	}
	trap_Trace( &tr, eye, NULL, NULL, target, ent->s.number, mask );
	return !tr.startsolid && ( victim ? tr.entityNum == victim->s.number : tr.fraction == 1 );
}

#include "g_emotions.inc"

// quake-rerelease-qc 634eefa, quakec_mg3/ai.qc:282-365,569-654.
// An attack relaxes the near facing test only. Even a loud target must
// have an unobstructed eye-to-eye line, ignoring other actors.
static qboolean Behavior_Q1Visible( gentity_t *ent, gentity_t *other )
{
	const qboolean nearsighted = ( ent->spawnflags & Q1_SPAWNFLAG_NEARSIGHTED ) != 0;
	const qboolean hostile = !other->client || ( other->client->q1HostileUntil &&
	                          other->client->q1HostileUntil >= level.time );
	vec3_t eye, target, dir, forward;
	VectorCopy( ent->r.currentOrigin, eye );
	VectorCopy( other->r.currentOrigin, target );
	eye[2] += Q1_EyeHeight( ent );
	target[2] += other->client ? other->client->ps.viewheight : Q1_EyeHeight( other );
	float distance = Distance( eye, target );
	if ( distance >= ( nearsighted ? 340 : 1000 ) ) return qfalse;
	if ( distance >= 120 && ( !hostile || distance >= ( nearsighted ? 300 : 500 ) ) ) {
		VectorSubtract( other->r.currentOrigin, ent->r.currentOrigin, dir );
		VectorNormalize( dir );
		AngleVectors( ent->r.currentAngles, forward, NULL, NULL );
		if ( DotProduct( forward, dir ) <= ( nearsighted ? 0.866f : 0.3f ) ) return qfalse;
	}
	return Q1_LineOfSight( ent, eye, target, NULL );
}

static void Behavior_Q1Wake( gentity_t *ent, gentity_t *player )
{
	ent->behaviorState->enemy = player->s.number;
	// ai.qc:380-386 HuntTarget, subs.qc:435-440 SUB_AttackFinished.
	ent->behaviorState->bbInt[BB_Q1_ATTACK_READY] = level.time + 1000;
	q1SightEntity = ent->s.number;
	q1SightTime = level.time;
}

static void Behavior_Transition( gentity_t *ent, behaviorState_t *bs, int newState, const char *why );

// Script_SpawnDriven creates a generic actor even for a Q1 character.
// A live marker order can be suspended. All other script verbs own the actor.
static qboolean wired_marker_order( const gentity_t *ent ) {
	const behaviorState_t *bs = ent->behaviorState;
	return bs && bs->scripted && bs->state == BSTATE_HUNT && ent->navFollower;
}

static qboolean wired_can_investigate( gentity_t *ent, gentity_t *player )
{
	const behaviorState_t *bs = ent->behaviorState;
	return ent->inuse && ent->health > 0 && !(ent->flags & FL_Q1_FIXED) && ent->aiThink && bs &&
	       ((!bs->scripted && (ent->flags & FL_Q1MONSTER)) || bs->reaction.mode || wired_marker_order( ent )) &&
	       Behavior_Q1Player( ent, player );
}

// Listen at emission time. Unlike client bots, map actors have no client
// slot from which to drain a sound ring. Never sample the sender later.
void wired_hear_event( wce_event_type_t type, int clientNum, const vec3_t origin, int param1 )
{
	float volume, range;
	if ( !origin || clientNum < 0 || clientNum >= level.maxclients ||
	     type == WCE_WORLD_SOUND || type == WCE_PLAYER_DEATH ||
	     !wired_sound_profile( type, param1, &volume, &range ) ) return;
	gentity_t *player = &g_entities[clientNum];
	for ( int i = 0; i < MAX_MONSTERS; ++i ) {
		gentity_t *ent = behaviorOwners[i];
		if ( !ent || ( ent->spawnflags & 3 ) || !wired_can_investigate( ent, player ) ) continue;
		behaviorState_t *bs = ent->behaviorState;
		// Do not divert combat or replace a confirmed trail with noise.
		wired_observation_source_t source = wired_observation_source( &bs->observation );
		qboolean confirmed = ( source == WI_OBS_SIGHT || source == WI_OBS_DAMAGE ) &&
		                     wired_confidence( &bs->observation, bs->enemy, level.time );
		qboolean fire = type == WCE_PLAYER_ATTACK_PRIMARY || type == WCE_PLAYER_ATTACK_SECONDARY;
		if ( bs->scripted && !fire ) continue;
		qboolean pressure = fire && (wired_shooter != player || !wired_hit[i]);
		if ( confirmed && !pressure ) continue;
		float distance = Distance( origin, ent->r.currentOrigin );
		if ( !wired_sound_level( volume, range, distance, qfalse ) ) continue;
		trace_t tr;
		trap_Trace( &tr, origin, NULL, NULL, ent->r.currentOrigin, clientNum, MASK_OPAQUE );
		if ( !wired_sound_level( volume, range, distance, tr.fraction < 1 ) ) continue;
		if ( pressure ) wired_feel( ent, WI_PRESSURE );
		if ( confirmed || bs->reaction.mode ) continue;
		if ( bs->scripted && bs->enemy != ENTITYNUM_NONE && bs->enemy != clientNum &&
		     Behavior_Q1Player( ent, Behavior_EnemyEnt( bs ) ) ) continue;
		// A loyal listener follows a fresh ally alert over a competing sound.
		if ( source == WI_OBS_ALERT && wired_confidence( &bs->observation, bs->enemy, level.time ) &&
		     wired_trait( bs, WI_LOYALTY ) > wired_trait( bs, WI_CURIOSITY ) ) continue;
		bs->enemy = clientNum;
		wired_observe( &bs->observation, clientNum, WI_OBS_SOUND, origin, level.time );
	}
}

void Behavior_Q1DamageAlert( gentity_t *ent, gentity_t *attacker, const vec3_t dir )
{
	if ( ent->behaviorState && ent->health > 0 && ent->aiThink ) {
		int slot = ent->behaviorState - behaviorPool;
		if ( ent->s.modelindex2 && !ent->s.origin2[WIRED_LEAP_AT] )
			ent->s.origin2[WIRED_HURT_AT] = level.time;
		if ( !wired_shooter || attacker != wired_shooter || !wired_hit[slot] )
			wired_feel( ent, WI_HURT );
		if ( wired_shooter && attacker == wired_shooter ) wired_hit[slot] = 1;
	}
	if ( !wired_can_investigate( ent, attacker ) ) return;
	if ( ent->behaviorState->reaction.mode ) return;
	// Defer the interrupt until the next behavior frame. Never cancel
	// an attack reentrantly inside damage resolution.
	if ( 4LL * ent->health <= Q1_Walker( ent )->maxHealth &&
	     (!ent->behaviorState->scripted || ent->behaviorState->enemy == ENTITYNUM_NONE ||
	      ent->behaviorState->enemy == attacker->s.number) )
		ent->behaviorState->commitment.criticalHit = 1;
#if FEAT_RECAST_NAVMESH
	if ( wired_ambushing( ent->behaviorState->state ) )
		wired_drop_ambush( ent, BSTATE_HUNT, "hit" );
	// Being hit breaks the uninterrupted second needed for recovery.
	wired_retreat_for( ent )->holdUntil = 0;
#endif
	behaviorState_t *bs = ent->behaviorState;
	// Keep an ongoing fight intact. A hit during a stale pursuit can
	// redirect the search even before the last sighting expires.
	if ( bs->state != BSTATE_HUNT && wired_observation_source( &bs->observation ) == WI_OBS_SIGHT &&
	     wired_confidence( &bs->observation, bs->enemy, level.time ) ) return;
	// A hit gives a bearing, not the shooter's position. Probe a short
	// horizontal segment and stop at cover. No bearing means search here.
	vec3_t point;
	VectorCopy( ent->r.currentOrigin, point );
	if ( dir ) {
		vec3_t bearing = { dir[0], dir[1], 0 };
		if ( VectorNormalize( bearing ) > 0 ) {
			trace_t tr;
			VectorMA( ent->r.currentOrigin, -128, bearing, point );
			trap_Trace( &tr, ent->r.currentOrigin, NULL, NULL, point, ent->s.number, MASK_PLAYERSOLID );
			VectorCopy( tr.endpos, point );
		}
	}
	if ( bs->scripted ) {
		if ( bs->enemy == ENTITYNUM_NONE || bs->enemy == attacker->s.number ) {
			bs->enemy = attacker->s.number;
			wired_observe( &bs->observation, bs->enemy, WI_OBS_DAMAGE, point, level.time );
		}
		return;
	}
	Behavior_Q1Wake( ent, attacker );
	wired_observe( &bs->observation, bs->enemy, WI_OBS_DAMAGE, point, level.time );
	Behavior_Transition( ent, bs, BSTATE_QUERY, "hit" );
	bs->nextThink = level.time;
}

static gentity_t *Behavior_Q1FindPlayer( gentity_t *ent )
{
	// Bit 2 is the alternate ambush flag for zombies (bit 1 is crucified).
	if ( !( ent->spawnflags & 3 ) && q1SightEntity != ENTITYNUM_NONE &&
	     level.time - q1SightTime <= Q1_AI_TICK_MS ) {
		gentity_t *source = &g_entities[q1SightEntity];
		if ( source != ent && source->aiThink && source->behaviorState &&
		     !source->squad && !ent->squad ) {
			gentity_t *player = Behavior_EnemyEnt( source->behaviorState );
			if ( Behavior_Q1Player( ent, player ) && Behavior_Q1Visible( ent, source ) &&
			     wired_confidence( &source->behaviorState->observation, player->s.number, level.time ) ) {
				wired_observe( &ent->behaviorState->observation, player->s.number, WI_OBS_ALERT,
				               source->r.currentOrigin, level.time );
				return player;
			}
		}
	}
	for ( int i = 0; i < level.maxclients; i++ ) {
		gentity_t *player = &g_entities[i];
		if ( !Behavior_Q1Player( ent, player ) || ( player->flags & FL_CLOAK ) ||
		     player->client->ps.powerups[PW_INVIS] > level.time ) continue;
		if ( Behavior_Q1Visible( ent, player ) ) return player;
	}
	// Direct sight takes priority. A ping is only a dated search cue.
	if ( ent->squad && !(ent->spawnflags & 3) && wired_ping_valid( ent ) ) {
		wired_observation_t *cue = &wired_squad_slot( ent )->contact;
		int target = wired_observation_target( cue );
		if ( wired_confidence( cue, target, level.time ) && Behavior_Q1Player( ent, &g_entities[target] ) ) {
			ent->behaviorState->observation = *cue;
			return &g_entities[target];
		}
	}
	return NULL;
}

/*
=================
Behavior_MeleeAttack — one melee swing toward the enemy

No reusable client-free melee helper exists (the gauntlet paths hard-require a
client), so this inlines the minimal trace-then-damage the gauntlet does: a
forward trace from the eye toward the enemy, G_Damage on whatever solid body it
hits. Self-throttled by BEHAVIOR_ATTACK_MS via the blackboard so it swings on
its own timer independent of the decide tick.
=================
*/
static void Behavior_MeleeAttack( gentity_t *ent, behaviorState_t *bs, gentity_t *enemy )
{
	vec3_t    dir, muzzle, end;
	trace_t   tr;
	gentity_t *hit;

	if ( level.time - bs->bbInt[BB_LAST_ATTACK] < Behavior_AttackInterval( bs ) ) {
		return;   /* still in the swing cooldown */
	}

	VectorSubtract( enemy->r.currentOrigin, ent->r.currentOrigin, dir );
	dir[2] = 0.0f;
	if ( VectorNormalize( dir ) < 0.001f ) {
		return;   /* enemy exactly on top of us — no direction */
	}

	VectorCopy( ent->r.currentOrigin, muzzle );
	muzzle[2] += BEHAVIOR_EYE_HEIGHT;
	VectorMA( muzzle, BEHAVIOR_MELEE_REACH, dir, end );

	trap_Trace( &tr, muzzle, NULL, NULL, end, ent->s.number, MASK_SHOT );
	hit = &g_entities[tr.entityNum];

	if ( hit->takedamage ) {
		G_Damage( hit, ent, ent, dir, tr.endpos, Behavior_MeleeDamage( bs ), 0, MOD_GAUNTLET );
	}

	bs->bbInt[BB_LAST_ATTACK] = level.time;
	ent->s.torsoAnim = TORSO_ATTACK;
}

/*
=================
Behavior_RangedAttack — lob an aimed projectile at the enemy

A ranged monster (attackMode == ATTACK_RANGED) fires from a distance instead of a melee
swing. Unlike the melee path it aims in FULL 3D — it keeps dir[2] so a lobbed projectile
leads the enemy's height (the melee path flattens dir[2] because a swing is horizontal).
Self-throttled by the same BB_LAST_ATTACK cooldown so it fires on its own timer.
=================
*/
#define BEHAVIOR_RANGED_SPEED  600.0f  /* lavaball launch speed (arcs under gravity) */

static void Behavior_RangedAttack( gentity_t *ent, behaviorState_t *bs, gentity_t *enemy )
{
	vec3_t dir, muzzle;

	if ( level.time - bs->bbInt[BB_LAST_ATTACK] < Behavior_AttackInterval( bs ) ) {
		return;   /* still in the throw cooldown */
	}

	/* Muzzle at eye height so the ball leaves the model, not the feet. */
	VectorCopy( ent->r.currentOrigin, muzzle );
	muzzle[2] += BEHAVIOR_EYE_HEIGHT;

	/* Aim at the enemy in 3D — keep dir[2] so the lob leads the player's height. */
	VectorSubtract( enemy->r.currentOrigin, muzzle, dir );
	if ( VectorNormalize( dir ) < 0.001f ) {
		return;   /* enemy exactly on the muzzle — no direction */
	}

	fire_q1_lavaball( ent, muzzle, dir, BEHAVIOR_RANGED_SPEED );

	bs->bbInt[BB_LAST_ATTACK] = level.time;
	ent->s.torsoAnim = TORSO_ATTACK;
}

/*
=================
Behavior_FaceEnemy — yaw the monster toward the enemy (visible-state only)

Sets s.apos so the monster body points at its target; no movement.
=================
*/
static void Behavior_FaceEnemy( gentity_t *ent, gentity_t *enemy )
{
	vec3_t dir, ang;

	VectorSubtract( enemy->r.currentOrigin, ent->r.currentOrigin, dir );
	dir[2] = 0.0f;
	if ( VectorNormalize( dir ) < 0.001f ) return;

	vectoangles( dir, ang );
	if ( Q1_FliesOrSwims( ent ) ) {
		float yaw = ent->r.currentAngles[YAW];
		ang[YAW] = yaw + Com_Clamp( -10, 10, AngleSubtract( ang[YAW], yaw ) );
	}
	ent->s.apos.trType = TR_STATIONARY;
	VectorCopy( ang, ent->s.apos.trBase );
	ent->s.angles[YAW] = ang[YAW];
	if ( ent->flags & FL_Q1MONSTER ) ent->r.currentAngles[YAW] = ang[YAW];
}

/*
=================
Behavior_WanderGoal — pick a random reachable nav point to patrol toward

RELAXED patrol: a random walkable navmesh point (trap_Nav_GetRandomPoint,
NAVPOLY_WALKABLE). Returns qfalse if the navmesh has no point (then RELAXED just
idles). The nav layer owns the RNG, so this is cheap + deterministic.
=================
*/
static qboolean Behavior_WanderGoal( vec3_t out )
{
#if FEAT_RECAST_NAVMESH
	return trap_Nav_GetRandomPoint( NAVPOLY_WALKABLE, out );
#else
	(void)out;
	return qfalse;
#endif
}

/*
=================
Behavior_StopNav — cancel any nav goal this monster handed the follower

The behavior FSM owns the follower for a thinking monster: it starts it (Hunt /
TakeCover) and stops it (Battle, or on give-up). Clearing navFollower returns
the monster to a stand; the nav-state slot stays acquired for the next drive.
=================
*/
static void Behavior_EndMove( void *actor, wired_action_result_t result )
{
	gentity_t *ent = actor;
	(void)result;
	if ( ent->navFollower ) {
		ent->navFollower  = qfalse;
		// Cancelling an order cannot cancel an airborne trajectory.
		if ( ent->s.pos.trType == TR_GRAVITY ) return;
		if ( (ent->flags & FL_Q1MONSTER) || (ent->behaviorState && ent->behaviorState->reaction.mode) ) {
			VectorCopy( ent->r.currentOrigin, ent->s.pos.trBase );
			ent->s.time2 = 0;
		}
		VectorClear( ent->s.pos.trDelta );
		ent->s.pos.trType = TR_STATIONARY;
		ent->s.pos.trTime = level.time;
	}
}

static qboolean Behavior_CanMove( void *actor, byte kind )
{
	gentity_t *ent = actor;
	return kind == WIRED_ACTION_MOVE && !(ent->flags & FL_Q1_FIXED) &&
	       ent->health > 0 && (!ent->behaviorState->scripted || ent->behaviorState->reaction.mode);
}

static wired_action_result_t Behavior_AdvanceMove( void *actor )
{
	gentity_t *ent = actor;
	return Nav_StartFollower( ent, ent->navGoal, 0 ) ? ACTION_RUNNING : ACTION_CANCELLED;
}

static const wired_action_ops_t moveOps = { Behavior_CanMove, NULL, Behavior_AdvanceMove, Behavior_EndMove };

static void Behavior_StopNav( gentity_t *ent )
{
	wired_action_t *action = ent->behaviorState ? &ent->behaviorState->action : NULL;
	if ( action && action->kind == WIRED_ACTION_MOVE )
		wired_action_finish( action, &moveOps, ent, ACTION_CANCELLED );
	else
		Behavior_EndMove( ent, ACTION_CANCELLED );
}

/*
=================
Behavior_DriveToGoal — send the monster walking to goal via the nav-follower

The seam where the decision layer hands off to the movement layer: it calls
Nav_StartFollower to acquire a route and set the goal. Q1 walkers consume
the route one animation step at a time. Other actors use G_RunNavFollower.
=================
*/
static qboolean Behavior_DriveToGoal( gentity_t *ent, const vec3_t goal )
{
	wired_action_t *action = &ent->behaviorState->action;
	if ( action->kind && action->kind != WIRED_ACTION_MOVE ) return qfalse;
	VectorCopy( goal, ent->navGoal );
	return wired_action_run( action, &moveOps, ent, WIRED_ACTION_MOVE, 0 ) == ACTION_RUNNING;
}

// Legacy steering outside ground navigation.
static void wired_retreat_goal( gentity_t *ent, const vec3_t threat, int state )
{
	Behavior_StopNav( ent );
	// Retain steering for flying/swimming actors and worlds without a mesh.
	vec3_t goal, dir;
	VectorSubtract( ent->r.currentOrigin, threat, dir );
	dir[2] = 0;
	if ( VectorNormalize( dir ) < 0.001f ) dir[0] = 1;
	float distance = state == BSTATE_FLEE ? BEHAVIOR_FLEE_DIST : BEHAVIOR_COVER_DIST;
	VectorMA( ent->r.currentOrigin, distance, dir, goal );
	Behavior_DriveToGoal( ent, goal );
}

/*
=================
Behavior_Transition — enter a new state, stamping the entry time

Logs the transition (state A→B with the trigger) so the FSM is observable, and
resets stateEntered for the new state's timers.
=================
*/
static const char *Behavior_StateName( int state )
{
	switch ( state ) {
	case BSTATE_IDLE:      return "idle";
	case BSTATE_RELAXED:   return "relaxed";
	case BSTATE_QUERY:     return "query";
	case BSTATE_ALERT:     return "alert";
	case BSTATE_BATTLE:    return "battle";
	case BSTATE_HUNT:      return "hunt";
	case BSTATE_TAKECOVER: return "takecover";
	case BSTATE_FLEE:      return "flee";
	case BSTATE_STALK:     return "stalk";
	case BSTATE_AMBUSH:    return "ambush";
	case BSTATE_EMERGE:    return "emerge";
	default:               return "?";
	}
}

static void Behavior_Transition( gentity_t *ent, behaviorState_t *bs, int newState, const char *why )
{
	if ( newState == BSTATE_IDLE ) bs->commitment.goal = WI_GOAL_COUNT;
	if ( bs->state == newState ) return;

	Com_Log( SEV_INFO, LOG_CH(ch_behavior),
		"monster %d: %s -> %s (%s)\n",
		(int)( ent - g_entities ),
		Behavior_StateName( bs->state ), Behavior_StateName( newState ), why );

#if FEAT_RECAST_NAVMESH
	if ( newState != BSTATE_HUNT && newState != BSTATE_BATTLE ) {
		wired_squad_slot( ent )->planSquad = 0;
		wired_squad_slot( ent )->phase = WI_FORMING;
	}
	if ( newState != BSTATE_TAKECOVER && !wired_ambushing( newState ) )
		wired_squad_slot( ent )->ownerSquad = 0;
	if ( newState != BSTATE_TAKECOVER && newState != BSTATE_FLEE )
		wired_retreat_for( ent )->deadline = 0;
#endif
	bs->state        = newState;
	bs->stateEntered = level.time;
}

static void wired_record_sight( gentity_t *ent, gentity_t *enemy ) {
	behaviorState_t *bs = ent->behaviorState;
	if ( wired_observation_source( &bs->observation ) != WI_OBS_SIGHT ||
	     !wired_confidence( &bs->observation, bs->enemy, level.time ) )
		wired_witness( ent, WI_SUPPORT );
#if FEAT_RECAST_NAVMESH
	// Estimate half a second of travel only from consecutive sightings.
	wired_ambush_t *a = wired_ambush_for( ent );
	int elapsed = level.time - bs->observation.observedAt;
	VectorClear( a->motion );
	if ( elapsed > 0 && elapsed <= 300 && wired_observation_source( &bs->observation ) == WI_OBS_SIGHT &&
	     wired_confidence( &bs->observation, bs->enemy, level.time ) ) {
		VectorSubtract( enemy->r.currentOrigin, bs->observation.origin, a->motion );
		a->motion[2] = 0;
		float speed = VectorNormalize( a->motion ) * 1000 / elapsed;
		VectorScale( a->motion, speed > 600 ? 0 : MIN( 96, speed * 0.5f ), a->motion );
	}
#endif
	wired_observe( &bs->observation, bs->enemy, WI_OBS_SIGHT, enemy->r.currentOrigin, level.time );
	if ( ent->squad > 0 ) {
		wired_squad_slot_t *slot = wired_squad_slot( ent );
		if ( slot->lastTarget != bs->enemy + 1 || level.time - slot->sentAt >= 500 ) {
			wired_team_ping( ent, bs->enemy, bs->observation.origin );
			slot->lastTarget = bs->enemy + 1;
			slot->sentAt = level.time;
		}
	}
}

#include "g_q1_attack.inc"
#include "g_q1_idle.inc"
#include "g_q1_death.inc"
#include "g_retreat.inc"
#include "g_ambush.inc"
#include "g_reaction.inc"
#include "g_coordination.inc"
#include "g_monster_goals.inc"

/*
=================
Behavior_KeyToState — map a Lua-returned state-key string onto a state

The Lua decide-fn returns a state-key (the same string vocabulary as the bot
decide oracle). Only the SELECTION comes from Lua; the native C states still
EXECUTE. Recognized keys map to a combat state; anything unknown/empty returns
BSTATE_COUNT so the caller falls back to the C FSM (graceful).
=================
*/
static int Behavior_KeyToState( const char *key )
{
	if ( !key || !key[0] )                       return BSTATE_COUNT;   /* unknown → C */
	/* combat axis */
	if ( !Q_stricmp( key, "battle" ) )           return BSTATE_BATTLE;
	if ( !Q_stricmp( key, "fight" ) )            return BSTATE_BATTLE;
	if ( !Q_stricmp( key, "attack" ) )           return BSTATE_BATTLE;
	if ( !Q_stricmp( key, "hunt" ) )             return BSTATE_HUNT;
	if ( !Q_stricmp( key, "chase" ) )            return BSTATE_HUNT;
	if ( !Q_stricmp( key, "takecover" ) )        return BSTATE_TAKECOVER;
	if ( !Q_stricmp( key, "retreat" ) )          return BSTATE_TAKECOVER;
	if ( !Q_stricmp( key, "cover" ) )            return BSTATE_TAKECOVER;
	if ( !Q_stricmp( key, "flee" ) )             return BSTATE_FLEE;
	if ( !Q_stricmp( key, "panic" ) )            return BSTATE_FLEE;
	/* awareness axis */
	if ( !Q_stricmp( key, "relaxed" ) )          return BSTATE_RELAXED;
	if ( !Q_stricmp( key, "patrol" ) )           return BSTATE_RELAXED;
	if ( !Q_stricmp( key, "wander" ) )           return BSTATE_RELAXED;
	if ( !Q_stricmp( key, "query" ) )            return BSTATE_QUERY;
	if ( !Q_stricmp( key, "investigate" ) )      return BSTATE_QUERY;
	if ( !Q_stricmp( key, "alert" ) )            return BSTATE_ALERT;
	if ( !Q_stricmp( key, "search" ) )           return BSTATE_ALERT;
	if ( !Q_stricmp( key, "idle" ) )             return BSTATE_IDLE;
	if ( !Q_stricmp( key, "roam" ) )             return BSTATE_RELAXED;
	return BSTATE_COUNT;   /* unrecognized → fall to C FSM */
}

/*
=================
Behavior_CoverRegen — the monster's in-cover health recovery, applied once/think

The single source of the TakeCover regen, shared by both the C-FSM decide path and
the Lua act path so the two can never drift or double-apply. A non-client monster
has no other health recovery, and the TakeCover exit keys on health rising back
above the low-health line — so recovery must happen, but it is CAPPED below full:
a monster recovers just enough to clear the low-health line and re-engage, never
back to full. That keeps damage cumulative across fights (the ceiling is below full,
so sustained fire finishes a monster instead of it resetting to full each retreat)
while still letting it legitimately leave cover (the cap sits above the low-health
line, so health always crosses the exit threshold — no livelock).
=================
*/
static void Behavior_CoverRegen( gentity_t *ent )
{
	if ( ent->health < BEHAVIOR_COVER_CAP ) {
		ent->health += BEHAVIOR_COVER_REGEN;
		if ( ent->health > BEHAVIOR_COVER_CAP ) ent->health = BEHAVIOR_COVER_CAP;
	}
}

/*
=================
Behavior_ActState — run the native ACTION for a state, every decide tick

The F2-hybrid ACT half: given the state the decision layer chose, this drives its
native behavior each tick — Battle closes to melee, TakeCover retreats + regens,
Hunt walks/keeps its goal. It performs the MAINTENANCE the C switch does per tick
(nav re-drive, health regen) but takes NO exit decision — leaving a state is the
decision layer's job (Lua on the Lua path). Entering a new state seeds its goal;
staying in one maintains it. Used by the Lua path so a Lua-selected state acts
exactly like a C-selected one, without the C exit-transition logic Lua replaces.
=================
*/
static void Behavior_ActState( gentity_t *ent, behaviorState_t *bs, gentity_t *enemy, int newState )
{
	vec3_t goal;
	qboolean entering = ( newState != bs->state );
#if FEAT_RECAST_NAVMESH
	if ( enemy && (newState == BSTATE_TAKECOVER || newState == BSTATE_FLEE) && wired_ground_nav( ent ) ) {
		wired_run_retreat( ent, newState, NULL );
		return;
	}
#endif

	if ( entering ) {
		Behavior_Transition( ent, bs, newState, "lua" );
	}

	switch ( newState ) {
	case BSTATE_BATTLE:
		/* close to melee via nav when out of range, else stand (the per-frame
		 * act path swings). Mirrors the C Battle maintenance. */
		if ( enemy && Distance( ent->r.currentOrigin, bs->observation.origin ) > BEHAVIOR_BATTLE_RANGE ) {
			if ( !ent->navFollower ) {
				Behavior_DriveToGoal( ent, bs->observation.origin );
			}
		} else {
			Behavior_StopNav( ent );
		}
		break;
	case BSTATE_HUNT:
	case BSTATE_ALERT:
		/* walk to the last-known/last-sensed enemy pos; (re)issue if not moving.
		 * Alert is Hunt's more-aware sibling (same drive; the decision layer
		 * gives up faster from Alert). */
		if ( !ent->navFollower ) {
			VectorCopy( bs->observation.origin, goal );
			Behavior_DriveToGoal( ent, goal );
		}
		break;
	case BSTATE_QUERY:
		/* investigate the last-sensed point: walk toward where the noise/glimpse
		 * came from. (re)issue the goal if not already moving. */
		if ( !ent->navFollower ) {
			VectorCopy( bs->observation.origin, goal );
			Behavior_DriveToGoal( ent, goal );
		}
		break;
	case BSTATE_RELAXED:
		/* patrol: wander to a random nav point, pick a fresh one on arrival */
		if ( !ent->navFollower ) {
			if ( Behavior_WanderGoal( goal ) ) {
				Behavior_DriveToGoal( ent, goal );
			}
		}
		break;
	case BSTATE_TAKECOVER:
	case BSTATE_FLEE:
		if ( newState == BSTATE_TAKECOVER ) Behavior_CoverRegen( ent );
		if ( entering && enemy ) wired_retreat_goal( ent, bs->observation.origin, newState );
		break;
	case BSTATE_IDLE:
	default:
		Behavior_StopNav( ent );
		break;
	}
}

/*
=================
Behavior_LuaDecide — Lua selects the next state; the native C state then acts

Opt-in and throttled: only called when bs->luaDecide and only at the decide tick
(~6.7/sec, never per-frame). Builds the decide context, calls the monster Lua
trap for a state-key, maps it, and runs that state's native action via
Behavior_ActState (so a Lua-selected state moves/attacks/regens exactly like a
C-selected one — the F2-hybrid contract: Lua decides WHICH, native C ACTS).
Returns qfalse (caller runs the full C FSM) when the key is unknown/empty or the
trap declined — an ill-behaved Lua-fn degrades gracefully to native C.
=================
*/
static qboolean Behavior_LuaDecide( gentity_t *ent, behaviorState_t *bs,
                                    gentity_t *enemy, qboolean canSee, qboolean canHear, float dist )
{
	wbDecideCtx_t ctx;
	char          key[64];
	int           entnum = (int)( ent - g_entities );
	int           newState;

	memset( &ctx, 0, sizeof( ctx ) );
	ctx.health       = ent->health;
	ctx.armor        = 0;
	ctx.enemyVisible = canSee ? 1 : 0;
	ctx.enemyDist    = dist;
	ctx.enemyHealth  = canSee && enemy ? enemy->health : 0;
	ctx.underFire    = 0;
	ctx.timeLeft     = 0;
	/* Awareness inputs — heard/sensed without sight, and the distance. Lets the
	 * Lua decide-fn drive the RELAXED→QUERY→ALERT escalation. */
	ctx.sensedNoise  = ( canHear && !canSee ) ? 1 : 0;
	ctx.noiseDist    = canHear ? dist : 0.0f;

	key[0] = '\0';
	if ( !trap_MonsterLuaDecide( entnum, &ctx, key, sizeof( key ) ) ) {
		return qfalse;   /* trap declined (unbound / no ctx) → C FSM */
	}

	newState = Behavior_KeyToState( key );
	if ( newState == BSTATE_COUNT ) {
		return qfalse;   /* unrecognized key → C FSM (graceful) */
	}

#if FEAT_RECAST_NAVMESH
	if ( wired_ambushing( bs->state ) ) wired_drop_ambush( ent, BSTATE_IDLE, "Lua order" );
#endif
	Behavior_ActState( ent, bs, enemy, newState );
	return qtrue;
}

/*
=================
Behavior_Decide — the throttled FSM tick: evaluate + transition

Pure C. Runs at most once per BEHAVIOR_THINK_MS. Two composed axes:

  AWARENESS (perception): with no confirmed threat the monster sits on the
    awareness axis — RELAXED (patrol) when nothing is sensed, QUERY (investigate)
    when it HEARS but cannot SEE the enemy, escalating to ALERT/COMBAT on sight.
    It de-escalates back down as the threat goes stale.
  COMBAT (action): once the enemy is SEEN, the monster enters the combat cluster
    — Battle / Hunt / TakeCover — exactly as before.

Only sight samples a live position. Noise investigation requires a dated cue. A Lua decide-fn (opt-in) can override the
state selection; the pure-C FSM below is the default + the FPS floor.
=================
*/
static void Behavior_Decide( gentity_t *ent, behaviorState_t *bs, qboolean canStart, qboolean *legacyAttack )
{
	gentity_t *enemy;
	qboolean   canSee, canHear;
	float      dist;
	vec3_t     lkp;
	qboolean   sightRecent;

	enemy = Behavior_EnemyEnt( bs );
	// Explicit targets without an observation retain the caller's attack timer.
	const qboolean assigned = enemy && !bs->observation.stamp;
	if ( !enemy && ( ent->flags & FL_Q1MONSTER ) ) {
		bs->enemy = ENTITYNUM_NONE;
		if ( !( ent->flags & FL_Q1_FIXED ) ) enemy = Behavior_Q1FindPlayer( ent );
		if ( !enemy ) {
			Q1_Patrol( ent, bs );
			return;
		}
		bs->enemy = enemy->s.number;
	}

	/* No valid enemy at all → relax and patrol (the top of the awareness axis).
	 * A wandering RELAXED monster still re-acquires when a target is assigned. */
	if ( !enemy ) {
		if ( bs->state != BSTATE_RELAXED ) {
			Behavior_StopNav( ent );
			Behavior_Transition( ent, bs, BSTATE_RELAXED, "no threat" );
		}
		Behavior_ActState( ent, bs, NULL, BSTATE_RELAXED );   /* keep patrolling */
		return;
	}

#if FEAT_RECAST_NAVMESH
	if ( wired_ambushing( bs->state ) ) {
		if ( bs->luaDecide ) {
			qboolean visible = Behavior_Q1Visible( ent, enemy ) && Behavior_CanSeeEnemy( ent, enemy );
			if ( visible ) wired_record_sight( ent, enemy );
			if ( Behavior_LuaDecide( ent, bs, enemy, visible, qfalse,
			                         Distance( ent->r.currentOrigin, bs->observation.origin ) ) ) return;
		}
		wired_run_ambush( ent, enemy );
		return;
	}
#endif
	const qboolean acquiring = !assigned && ( ent->flags & FL_Q1MONSTER ) &&
	                            wired_observation_source( &bs->observation ) != WI_OBS_SIGHT;
	canSee = ( !acquiring || Behavior_Q1Visible( ent, enemy ) ) && Behavior_CanSeeEnemy( ent, enemy );
	if ( canSee && acquiring && wired_observation_source( &bs->observation ) != WI_OBS_DAMAGE ) {
		Behavior_Q1Wake( ent, enemy );
		Q1_Voice( ent, "sight" );
	}
	if ( canSee ) wired_record_sight( ent, enemy );
	if ( !wired_confidence( &bs->observation, bs->enemy, level.time ) ) {
		Behavior_StopNav( ent );
		bs->observation = (wired_observation_t){0};
		bs->enemy = ENTITYNUM_NONE;
		Behavior_Transition( ent, bs, BSTATE_IDLE, "no current observation" );
		return;
	}
	dist = Distance( ent->r.currentOrigin, bs->observation.origin );
	const int age = level.time - bs->observation.observedAt;
	canHear = wired_observation_source( &bs->observation ) == WI_OBS_SOUND;
	sightRecent = wired_observation_source( &bs->observation ) == WI_OBS_SIGHT &&
	              age <= BEHAVIOR_SIGHT_GRACE;

	// Some run loops open with ai_face ticks before the first ai_run
	// attack check. A completed jump chain handles its own next windup.
	if ( canStart && canSee && (ent->flags & FL_Q1MONSTER) && !bs->reaction.mode ) {
		const q1Gait_t *run = &Q1_Walker( ent )->run;
		if ( run->turnFrames ) {
			int next = (ent->s.legsAnim & ~ANIM_TOGGLEBIT) == MANIM_RUN && ent->s.time2
			           ? (ent->s.frame - run->first + 1) % run->count : 0;
			if ( next < run->turnFrames && Behavior_DriveToGoal( ent, bs->observation.origin ) ) {
				Behavior_Transition( ent, bs, BSTATE_HUNT, "turn toward target" );
				*legacyAttack = qfalse;
				return;
			}
		}
	}

	/* Lua-decide opt-in: a monster bound to a character with a Lua "decide"
	 * override lets Lua SELECT the next state (the native C states still act).
	 * Opt-in only — luaDecide is false for every other monster, which then runs
	 * the pure-C FSM below. Same throttled tick as the C FSM (this whole function
	 * fires once per BEHAVIOR_THINK_MS), so a Lua monster makes ~6.7 VM-calls/sec.
	 * A declined/unknown key returns qfalse and falls through to the C FSM. */
	if ( !bs->reaction.mode && bs->luaDecide && Behavior_LuaDecide( ent, bs, enemy, canSee, canHear, dist ) ) {
		// A Lua battle order still uses the character's authored attack chain.
		if ( canStart && canSee && bs->state == BSTATE_BATTLE && (ent->flags & FL_Q1MONSTER) &&
		     !(ent->flags & FL_Q1_FIXED) && (ent->navMovement == NAVMOVE_GROUND || Q1_FliesOrSwims( ent )) && Q1_Combat( ent )->authored )
			Q1_AttackFrame( ent, enemy, Q1_CheckAttack( ent, enemy ) );
		return;
	}

	if ( Q1_FliesOrSwims( ent ) ) {
		*legacyAttack = qfalse;
		if ( canStart && canSee && Q1_AttackFrame( ent, enemy, Q1_CheckAttack( ent, enemy ) ) ) return;
		float scale = ent->spawnflags & Q1_SPAWNFLAG_NEARSIGHTED ? 0.8f : 1;
		qboolean slide = ent->navMovement == NAVMOVE_FLY && canSee && dist < 500 * scale && Q1_ClearShot( ent, enemy );
		Behavior_Transition( ent, bs, slide ? BSTATE_BATTLE : BSTATE_HUNT, ent->navMovement == NAVMOVE_SWIM ? "swim" : "flight" );
		if ( ent->navFollower ) VectorCopy( bs->observation.origin, ent->navGoal );
		else Behavior_DriveToGoal( ent, bs->observation.origin );
		return;
	}

	if ( (ent->flags & FL_Q1MONSTER) && ent->navMovement == NAVMOVE_GROUND &&
	     !(ent->flags & FL_Q1_FIXED) && !bs->reaction.mode ) {
		*legacyAttack = qfalse; // The tactical decision owns native attacks too.
#if FEAT_RECAST_NAVMESH
		if ( (bs->state == BSTATE_TAKECOVER || bs->state == BSTATE_FLEE) && wired_ground_nav( ent ) ) {
			wired_run_retreat( ent, BSTATE_TAKECOVER, NULL );
			return;
		}
		if ( wired_coordinate( ent, enemy, canSee, canStart ) ) return;
#endif
		if ( wired_monster_goal( ent, enemy, canSee, canStart, dist ) ) return;
	}

	// An indirect cue alone cannot start combat or relay an alarm.
	if ( acquiring && !canSee ) {
		wired_investigate( ent, dist );
		return;
	}

#if FEAT_RECAST_NAVMESH
	if ( !(ent->flags & FL_Q1MONSTER) && !bs->reaction.mode && wired_needs_retreat( ent ) ) {
		wired_run_retreat( ent, BSTATE_TAKECOVER, NULL );
		return;
	}
#endif
	// Pursue the last observation. A hidden target cannot steer the route.
	if ( ((ent->flags & FL_Q1MONSTER) || bs->reaction.mode) && ent->navMovement == NAVMOVE_GROUND ) {
		Behavior_Transition( ent, bs, canSee ? BSTATE_BATTLE : BSTATE_HUNT,
		                     canSee ? "enemy visible" : "pursuing enemy" );
		if ( canSee && dist <= BEHAVIOR_BATTLE_RANGE ) {
			Behavior_StopNav( ent );
		} else if ( !ent->navFollower ) {
			Behavior_DriveToGoal( ent, bs->observation.origin );
		} else {
			VectorCopy( bs->observation.origin, ent->navGoal );
		}
		return;
	}

	/* ── AWARENESS gate (pure-C default) ────────────────────────────────────
	 * Before the combat cluster: a monster NOT already engaged (i.e. sitting on
	 * the awareness axis — Idle/Relaxed/Query) that has no recent sight sits on
	 * that axis: Query if a noise lingers, else Relaxed patrol, escalating to
	 * Battle on fresh sight. The engaged combat states (Battle/Hunt/TakeCover/
	 * Alert) are excluded — each owns its own de-escalation below. */
	if ( !sightRecent
	     && bs->state != BSTATE_BATTLE && bs->state != BSTATE_HUNT
	     && bs->state != BSTATE_TAKECOVER && bs->state != BSTATE_ALERT ) {
		if ( canSee ) {
			/* fresh sight while relaxed/querying → engage */
			Behavior_StopNav( ent );
			Behavior_Transition( ent, bs, BSTATE_BATTLE, "sighted enemy" );
			/* fall through into the combat switch below */
		} else if ( canHear ) {
			/* heard but not seen → investigate */
			if ( bs->state != BSTATE_QUERY ) {
				Behavior_Transition( ent, bs, BSTATE_QUERY, "heard enemy" );
			}
			Behavior_ActState( ent, bs, enemy, bs->state );
			return;
		} else {
			/* nothing sensed → relax and patrol */
			if ( bs->state != BSTATE_RELAXED ) {
				Behavior_StopNav( ent );
				Behavior_Transition( ent, bs, BSTATE_RELAXED, "threat lost" );
			}
			Behavior_ActState( ent, bs, NULL, BSTATE_RELAXED );
			return;
		}
	}

	/* Rule 1 — low health outranks everything: take cover. */
	// The generic cover threshold exceeds a healthy dog’s entire HP pool.
	if ( !( ent->flags & FL_Q1MONSTER ) && ent->health <= BEHAVIOR_LOWHEALTH &&
#if FEAT_RECAST_NAVMESH
	     !wired_ground_nav( ent ) &&
#endif
	     bs->state != BSTATE_TAKECOVER ) {
		Behavior_Transition( ent, bs, BSTATE_TAKECOVER, "low health" );
		wired_retreat_goal( ent, bs->observation.origin, BSTATE_TAKECOVER );
		return;
	}

	switch ( bs->state ) {
	case BSTATE_ALERT:
		/* actively searching a known-but-unseen enemy (Hunt's aware sibling):
		 * re-sight → engage; heard again → keep searching; long silence → relax */
		if ( canSee ) {
			Behavior_StopNav( ent );
			Behavior_Transition( ent, bs, BSTATE_BATTLE, "re-sighted enemy" );
		} else if ( level.time - bs->stateEntered > BEHAVIOR_ALERT_GIVEUP ) {
			Behavior_StopNav( ent );
			Behavior_Transition( ent, bs, BSTATE_RELAXED, "search exhausted" );
		} else {
			Behavior_ActState( ent, bs, enemy, BSTATE_ALERT );   /* keep searching */
		}
		break;

	case BSTATE_TAKECOVER:
		/* Recover health while holding cover — this is the whole point of taking
		 * cover, and it is what lets the monster legitimately exit (a non-client
		 * monster has no other health regen). Without recovery a permanently-low
		 * monster would re-trip Rule 1 the instant it left cover and livelock. The
		 * recovery is capped below full (Behavior_CoverRegen) so it clears the
		 * low-health line and re-engages, but does not reset to full every retreat. */
		Behavior_CoverRegen( ent );

		/* Exit once actually recovered above the low-health line → re-engage
		 * (Battle if visible, else Hunt). The hard-cap timer is a give-up: if it
		 * somehow never recovers, forget the enemy and idle rather than flap. */
		if ( ent->health > BEHAVIOR_LOWHEALTH ) {
			Behavior_StopNav( ent );
			if ( canSee ) {
				Behavior_Transition( ent, bs, BSTATE_BATTLE, "recovered, enemy in sight" );
			} else {
				Behavior_Transition( ent, bs, BSTATE_HUNT, "recovered, enemy unseen" );
				VectorCopy( bs->observation.origin, lkp );
				Behavior_DriveToGoal( ent, lkp );
			}
		} else if ( level.time - bs->stateEntered > BEHAVIOR_COVER_HOLD ) {
			/* never recovered → break contact and drop to the awareness axis */
			Behavior_StopNav( ent );
			Behavior_Transition( ent, bs, BSTATE_RELAXED, "cover timed out" );
		}
		break;

	case BSTATE_BATTLE:
		if ( !sightRecent ) {
			/* sustained loss of sight (past the grace window) → hunt the
			 * last-known position */
			Behavior_Transition( ent, bs, BSTATE_HUNT, "lost sight" );
			VectorCopy( bs->observation.origin, lkp );
			Behavior_DriveToGoal( ent, lkp );
		} else if ( dist > BEHAVIOR_BATTLE_RANGE ) {
			/* in-sight but out of melee → close in via nav (still "battle"
			 * intent, drive toward the live enemy pos). Re-issue only when not
			 * already following, so an in-flight leg is not reset each tick. */
			if ( !ent->navFollower ) {
				Behavior_DriveToGoal( ent, bs->observation.origin );
			}
		} else {
			/* in range → stand and swing */
			Behavior_StopNav( ent );
		}
		break;

	case BSTATE_HUNT:
		if ( canSee ) {
			/* re-sighted → engage */
			Behavior_StopNav( ent );
			Behavior_Transition( ent, bs, BSTATE_BATTLE, "re-sighted enemy" );
		} else if ( level.time - bs->stateEntered > BEHAVIOR_HUNT_GIVEUP ) {
			/* reached the last-known spot and found nothing → de-escalate one
			 * step to ALERT (keep the target, widen the search) rather than
			 * dropping straight to relaxed. The awareness axis keeps the assigned
			 * enemy for re-acquisition; Alert's own give-up relaxes it fully. */
			Behavior_StopNav( ent );
			Behavior_Transition( ent, bs, BSTATE_ALERT, "trail cold, searching" );
			VectorCopy( bs->observation.origin, lkp );
			Behavior_DriveToGoal( ent, lkp );
		}
		/* else keep walking to last-known pos (nav-follower already driving) */
		break;

	case BSTATE_IDLE:
	default:
		/* Idle/relaxed with a target in hand → engage per what we sense. */
		if ( canSee ) {
			Behavior_Transition( ent, bs, BSTATE_BATTLE, "enemy sighted" );
		} else {
			Behavior_Transition( ent, bs, BSTATE_HUNT, "enemy known, unseen" );
			VectorCopy( bs->observation.origin, lkp );
			Behavior_DriveToGoal( ent, lkp );
		}
		break;
	}
}

/*
=================
Behavior_MonsterDie — a behaving monster's death callback

Non-client monsters have no client death path (no respawn queue, no corpse
handling), so a killed monster simply frees its entity. G_FreeEntity returns
both the behavior-state and nav-state pool slots, so nothing is stranded. Without
a die handler an entity with takedamage set would NULL-deref ent->die when killed.
=================
*/
void Behavior_MonsterDie( gentity_t *self, gentity_t *inflictor, gentity_t *attacker,
                          int damage, int mod )
{
	(void)inflictor; (void)damage; (void)mod;

	Com_Log( SEV_INFO, LOG_CH(ch_behavior),
		"monster %d: killed\n", (int)( self - g_entities ) );

	wired_witness( self, WI_LOSS );

	// Gameplay telemetry on the shared bot-nav stream: which killer dropped which
	// monster, plus the running census, so a playthrough harness can count kills.
	// attacker is NULL for world/environmental damage (lava, crusher) → killer -1.
	level.numMonstersKilled++;
	Com_Log( SEV_INFO, LOG_CH(ch_botai),
		"monster %d killed by %d (%d/%d)\n",
		(int)( self - g_entities ),
		attacker ? (int)( attacker - g_entities ) : -1,
		level.numMonstersKilled, level.numMonstersSpawned );

	if ( self->behaviorState && self->behaviorState->action.kind != WIRED_ACTION_MOVE )
		wired_action_finish( &self->behaviorState->action, &q1AttackOps, self, ACTION_CANCELLED );

	/* Fire the death event BEFORE the entity frees, so its death block can run a
	 * final verb (e.g. trigger a downstream event). No-op for a non-scripted
	 * monster. The death block cannot outlive the free — it runs its immediate
	 * verbs here; a block that then yields is cut off when the slot releases. */
	Script_FireEvent( self, "death", NULL );
	G_RunScriptDispatcher( self );

	vec3_t fall;
	qboolean airborne = (self->flags & FL_Q1MONSTER) && self->s.pos.trType == TR_GRAVITY;
	if ( airborne ) BG_EvaluateTrajectoryDelta( &self->s.pos, level.time, fall );
	Behavior_UnbindCharacter( self->s.number );
	if ( self->flags & FL_Q1MONSTER ) {
		self->s.constantLight = 0;
		self->s.time2 = 0;
		self->s.pos.trType = TR_STATIONARY;
		VectorCopy( self->r.currentOrigin, self->s.pos.trBase );
		VectorClear( self->s.pos.trDelta );
	}
	self->aiThink    = qfalse;
	self->takedamage = qfalse;
	Behavior_StopNav( self );

	self->s.generic1 = 0;
	VectorClear( self->s.origin2 );
	VectorClear( self->s.angles2 );
	self->s.legsAnim = ( ( self->s.legsAnim & ANIM_TOGGLEBIT ) ^ ANIM_TOGGLEBIT ) | MANIM_DEATH;
	self->think     = G_FreeEntity;
	self->nextthink = level.time + 2000;
	if ( !Q1_StartDeath( self, airborne ? fall : NULL ) ) {
		self->r.contents = 0;
		trap_LinkEntity( self );
	}
}

/*
=================
Behavior_UpdateAnim — map the behavior state to a monster animation code

Sets ent->s.legsAnim to a monsterAnim_t the client resolves to a frame range. The
mapping is the behavior taxonomy -> the 6 Q1 monster anims: idle states -> STAND,
investigate/approach -> WALK, close/flee -> RUN, in-range battle -> ATTACK. PAIN
and DEATH are event-driven (set on damage/death, not by steady-state), so they are
not produced here. ANIM_TOGGLEBIT is flipped on a code change so the client
restarts the sequence (same convention the player uses).
=================
*/
static void Behavior_UpdateAnim( gentity_t *ent, const behaviorState_t *bs )
{
	int code;

	switch ( bs->state ) {
	case BSTATE_IDLE:
	case BSTATE_RELAXED:
		code = (ent->flags & FL_Q1MONSTER) && ent->navFollower ? MANIM_WALK : MANIM_STAND;
		break;
	case BSTATE_AMBUSH:
		code = MANIM_STAND;
		break;
	case BSTATE_EMERGE:
		code = MANIM_RUN;
		break;
	case BSTATE_STALK:
	case BSTATE_QUERY:
	case BSTATE_ALERT:
	case BSTATE_HUNT:
		code = ( ent->flags & FL_Q1MONSTER ) && bs->state == BSTATE_HUNT ? MANIM_RUN : MANIM_WALK;
		break;
	case BSTATE_TAKECOVER:
	case BSTATE_FLEE:
		code = ent->navFollower ? MANIM_RUN : MANIM_STAND;
		break;
	case BSTATE_BATTLE:
		/* Closing on the enemy (out of melee, nav-driven) plays locomotion, not the
		 * in-place swing: navFollower is the live "moving this frame" signal — set by
		 * Behavior_Decide's closing-Battle branch when the enemy is out of melee range,
		 * and cleared by Behavior_StopNav / G_RunNavFollower on arrival. Without this a
		 * battling soldier that is still approaching the player translates its origin
		 * (nav) while the legs hold the stationary ATTACK cycle — a frozen-feet slide.
		 * In melee range nav is stopped (navFollower clear) → the ATTACK swing plays. */
		code = ent->navFollower ? (Q1_FliesOrSwims( ent ) ? MANIM_WALK : MANIM_RUN) : MANIM_ATTACK;
		if ( !ent->navFollower && (ent->flags & FL_Q1MONSTER) && !bs->scripted && Q1_Combat( ent )->authored )
			code = MANIM_STAND;
		break;
	default:
		code = MANIM_STAND;
		break;
	}

	/* Only re-issue (and flip the toggle) when the code actually changes, so the
	 * client's per-code restart fires once per transition, not every frame. */
	if ( ( ent->s.legsAnim & ~ANIM_TOGGLEBIT ) != code ) {
		if ( ent->flags & FL_Q1MONSTER ) {
			ent->s.time2 = 0;
			ent->s.frame = 0;
		}
		ent->s.legsAnim = ( ( ent->s.legsAnim & ANIM_TOGGLEBIT ) ^ ANIM_TOGGLEBIT ) | code;
	}
}

static void wired_run_behavior( gentity_t *ent )
{
	behaviorState_t *bs = ent->behaviorState;
	gentity_t       *enemy;

	if ( !bs ) {           /* aiThink set but no state slot — nothing to run */
		G_RunThink( ent );
		return;
	}

	wired_settle( bs );
	if ( ent->health > 0 && ent->s.pos.trType != TR_GRAVITY && Behavior_Q1Revives( ent ) ) {
		const q1Walk_t *w = Q1_Walker( ent );
		if ( (ent->flags & FL_Q1_FIXED) && w->fixedCount ) {
			if ( !ent->s.time2 || level.time >= bs->nextThink ) {
				int next = ent->s.time2 ? (ent->s.frame - w->fixedFirst + 1) % w->fixedCount : 0;
				ent->s.time2 = (ent->s.time2 ? ent->s.frame : w->fixedFirst) + 1;
				ent->s.frame = w->fixedFirst + next;
				ent->s.legsAnim = MANIM_STAND;
				ent->s.time = level.time;
				bs->nextThink = level.time + Q1_AI_TICK_MS + (int)(100 * Q1_Roll());
				if ( !next && Q1_Roll() < 0.1f ) Q1_Voice( ent, "fixed" );
			}
			G_RunThink( ent );
			return;
		}
		// Recovery owns the body even if a hit triggered an urgent reaction.
		if ( bs->painChain ) {
			Q1_PlayStep( ent );
			if ( Q1_PainFrame( ent, bs ) ) {
				G_RunThink( ent );
				return;
			}
		}
	}
	const qboolean mobile = !(ent->flags & FL_Q1_FIXED) && ent->navMovement == NAVMOVE_GROUND;
	const qboolean mapWalker = mobile && (ent->flags & FL_Q1MONSTER);
	if ( bs->reaction.mode || bs->reaction.latched ||
	     (ent->health > 0 && (mapWalker || (mobile && wired_marker_order( ent )))) )
		wired_update_reaction( ent );
	qboolean legacyAttack = qfalse;
#if FEAT_RECAST_NAVMESH
	if ( wired_ambushing( bs->state ) ) wired_check_ambush_order( ent );
#endif
	// Invalidate before an attack can advance, including between AI ticks.
	if ( !bs->scripted && bs->observation.stamp &&
	     (!wired_confidence( &bs->observation, bs->enemy, level.time ) ||
	      (wired_observation_source( &bs->observation ) == WI_OBS_PING && !wired_ping_valid( ent ))) ) {
		if ( wired_observation_target( &bs->observation ) == bs->enemy )
			bs->enemy = ENTITYNUM_NONE;
		bs->observation = (wired_observation_t){0};
		if ( ent->navFollower ) Behavior_StopNav( ent );
		Behavior_Transition( ent, bs, BSTATE_IDLE, "observation expired" );
		if ( bs->enemy == ENTITYNUM_NONE )
			bs->nextThink = level.time + ((ent->flags & FL_Q1MONSTER) ? Q1_AI_TICK_MS : Behavior_ThinkInterval( bs ));
	}
	const qboolean fliesOrSwims = Q1_FliesOrSwims( ent );
	const qboolean walker = ((mapWalker || fliesOrSwims) && !bs->scripted) || bs->reaction.mode;
	if ( bs->action.kind == WIRED_ACTION_MOVE ) {
		if ( !Behavior_CanMove( ent, WIRED_ACTION_MOVE ) )
			Behavior_StopNav( ent );
		else if ( !ent->navFollower )
			wired_action_finish( &bs->action, &moveOps, ent, ACTION_SUCCEEDED );
	} else {
		Q1_ValidateAttack( ent, walker );
	}
	if ( ent->health <= 0 && (ent->flags & FL_Q1MONSTER) ) {
		G_RunThink( ent );
		return;
	}
	// Flight owns movement through landing, even after script takeover or
	// loss of the target. Cancel damage immediately, defer the next move.
	if ( mobile && ent->s.pos.trType == TR_GRAVITY &&
	     (mapWalker || bs->reaction.mode || bs->reaction.latched) ) {
		Q1_FlyLeap( ent );
		if ( bs->action.kind != Q1_LEAP ) {
			G_RunThink( ent );
			return;
		}
	}
	if ( walker && ( ent->navFollower || bs->action.kind || bs->painChain ) ) Q1_PlayStep( ent );
	if ( (mapWalker || fliesOrSwims) && Q1_PainFrame( ent, bs ) ) {
		G_RunThink( ent );
		return;
	}

	/* ── DECIDE (throttled) ─────────────────────────────────────────────── */
	/* Scripted monsters run their dispatcher every frame. Autonomous Q1
	 * monsters validate their target every frame and decide at 10 Hz. */
	if ( bs->scripted && !bs->reaction.mode ) {
		G_RunScriptDispatcher( ent );
	} else {
		const qboolean q1 = (ent->flags & FL_Q1MONSTER) || bs->reaction.mode;
		// Allegiance and spectator status can change between decision ticks.
		if ( q1 && bs->enemy != ENTITYNUM_NONE &&
		     !Behavior_Q1Player( ent, Behavior_EnemyEnt( bs ) ) ) {
			bs->enemy = ENTITYNUM_NONE;
			bs->observation = (wired_observation_t){0};
			if ( ent->navFollower ) Behavior_StopNav( ent );
			Behavior_Transition( ent, bs, BSTATE_IDLE, "target no longer hostile" );
			bs->nextThink = level.time;
		}
		if ( level.time >= bs->nextThink ) {
			if ( q1 ) {
				// Keep the 10 Hz phase across fractional server frames. After a
				// stall skip missed decisions instead of replaying stale attacks.
				int late = level.time - bs->nextThink;
				bs->nextThink = level.time + Q1_AI_TICK_MS - late % Q1_AI_TICK_MS;
			} else {
				bs->nextThink = level.time + Behavior_ThinkInterval( bs );
			}
			// Continue committed frames before arbitration. Fresh attacks
			// compete with the other goals unless rage owns this tick.
			qboolean attacking = bs->action.kind && bs->action.kind != WIRED_ACTION_MOVE;
			if ( bs->reaction.mode == WI_PANIC || bs->reaction.mode == WI_EVADE ) {
				wired_panic_move( ent );
			} else {
				if ( walker && (attacking || bs->reaction.mode == WI_RAGE) ) {
					gentity_t *target = Behavior_EnemyEnt( bs );
					int kind = !attacking && target && Q1_Combat( ent )->authored
					           ? Q1_CheckAttack( ent, target ) : Q1_NO_ATTACK;
					if ( Q1_AttackFrame( ent, target, kind ) ) {
						G_RunThink( ent );
						return;
					}
				}
				legacyAttack = qtrue;
				Behavior_Decide( ent, bs, !attacking, &legacyAttack );
				if ( bs->action.kind && bs->action.kind != WIRED_ACTION_MOVE ) {
					G_RunThink( ent );
					return;
				}
			}
			if ( bs->reaction.mode && ent->navFollower )
				VectorCopy( ent->navGoal, bs->reaction.route );
		} else if ( walker && bs->action.kind && bs->action.kind != WIRED_ACTION_MOVE ) {
			G_RunThink( ent );
			return;
		}
	}

	/* ── ANIMATE ────────────────────────────────────────────────────────── */
	// Publish the intent first. Ground steps with an authored gait also
	// publish the exact frame pair for the client to interpolate.
	Behavior_UpdateAnim( ent, bs );
	if ( walker && !ent->navFollower && (ent->s.legsAnim & ~ANIM_TOGGLEBIT) == MANIM_STAND )
		Q1_StandFrame( ent );

	/* ── ACT (every frame) ──────────────────────────────────────────────── */
	enemy = Behavior_EnemyEnt( bs );

	if ( ent->navFollower ) {
		if ( walker ) {
			if ( level.time >= ent->navLegEnd && (fliesOrSwims || !Q1_TryRush( ent, enemy )) ) Q1_StartStep( ent );
			G_RunThink( ent );
			return;
		}
		/* Hunt / TakeCover / closing-Battle: ride the nav-follower this frame
		 * (continuous movement). It links the entity + evaluates arrival. */
		/* G_RunNavFollower clears navFollower on arrival; the next decide then
		 * re-plans (it reads ent->navFollower as the live-goal source of truth). */
		G_RunNavFollower( ent );
		return;   /* G_RunNavFollower already ran the think */
	}

	if ( bs->state == BSTATE_BATTLE && enemy && ((bs->scripted && !bs->reaction.mode) || Behavior_CanSeeEnemy( ent, enemy )) ) {
		/* face the enemy, then attack on the timer. A ranged monster lobs a projectile
		 * from any distance (it does not need to close); a melee monster only swings once
		 * it is in reach. The ranged branch is additive — a melee monster (attackMode 0)
		 * takes the exact unchanged range-gated melee path. */
		Behavior_FaceEnemy( ent, enemy );
		if ( ( (ent->flags & FL_Q1MONSTER) && !bs->scripted ) || bs->reaction.mode ) {
			// Authored attacks already dispatched their event above. Legacy
			// actions must also roll only once per AI tick, never per server frame.
			if ( legacyAttack && !Q1_Combat( ent )->authored &&
			     level.time - bs->bbInt[BB_LAST_ATTACK] >= Behavior_AttackInterval( bs ) ) {
				int attack = Q1_CheckAttack( ent, enemy );
				if ( attack == Q1_NATIVE_MELEE ) Behavior_MeleeAttack( ent, bs, enemy );
				if ( attack == Q1_NATIVE_MISSILE ) Behavior_RangedAttack( ent, bs, enemy );
			}
		} else if ( ent->attackMode == ATTACK_RANGED ) {
			Behavior_RangedAttack( ent, bs, enemy );
		} else if ( Distance( ent->r.currentOrigin, enemy->r.currentOrigin ) <= BEHAVIOR_BATTLE_RANGE ) {
			Behavior_MeleeAttack( ent, bs, enemy );
		}
	}

	G_RunThink( ent );
}

// Sample after the decision, including early returns during authored attacks.
// Never acquire a target for rendering or track an unseen player's live origin.
void G_RunBehavior( gentity_t *ent ) {
	// The map encounter owns even the zero-health shock and death ticks.
	if ( (ent->flags & FL_Q1_FIXED) &&
	     (G_ClassnameIs( ent, "monster_boss" ) || G_ClassnameIs( ent, "monster_oldone" )) ) {
		G_RunThink( ent );
		return;
	}
	wired_run_behavior( ent );
	if ( ent->inuse && ent->health > 0 && (ent->flags & FL_Q1MONSTER) &&
	     !(ent->flags & FL_Q1_FIXED) && ent->navMovement == NAVMOVE_GROUND ) {
		qboolean flying = ent->s.pos.trType == TR_GRAVITY;
		wired_q1_touch_jumps( ent );
		if ( !flying && ent->s.pos.trType == TR_GRAVITY && ent->behaviorState &&
		     Q1_IsAttack( ent->behaviorState->action.kind ) )
			wired_action_finish( &ent->behaviorState->action, &q1AttackOps, ent, ACTION_CANCELLED );
	}
	const behaviorState_t *bs = ent->behaviorState;
	if ( !ent->inuse || !ent->aiThink || !bs || !ent->s.modelindex2 || ent->health <= 0 ) return;
	entityState_t *s = &ent->s;
	// A delayed shot can fire during pain, outside the attack frame loop.
	if ( s->constantLight && ent->navMovement == NAVMOVE_FLY && (ent->flags & FL_Q1MONSTER) && level.time - bs->bbInt[BB_LAST_ATTACK] >= Q1_AI_TICK_MS )
		s->constantLight = 0;
	s->generic1 = (bs->action.kind == Q1_FAST || bs->action.kind == Q1_LASER) ? WIRED_NEXT_POSE : 0;
	if ( bs->action.kind == Q1_LEAP && Q1_Combat( ent )->leap.bounce ) s->generic1 |= WIRED_NEXT_POSE;
	if ( bs->action.kind == Q1_LEAP && s->pos.trType == TR_GRAVITY &&
	     (bs->action.cursor & Q1_FRAME_MASK) + 1 == Q1_Combat( ent )->leap.landPose )
		s->generic1 |= WIRED_NEXT_POSE;
	VectorClear( s->angles2 );
	if ( bs->action.kind == Q1_LEAP || s->pos.trType == TR_GRAVITY ) {
		if ( !s->origin2[WIRED_LEAP_AT] ) s->origin2[WIRED_LEAP_AT] = level.time;
		s->origin2[WIRED_SHOT_AT] = s->origin2[WIRED_HURT_AT] = 0;
		return;
	}
	s->origin2[WIRED_LEAP_AT] = 0;
	if ( bs->state == BSTATE_STALK || bs->state == BSTATE_AMBUSH ) s->generic1 |= WIRED_CROUCH;
	if ( wired_confidence( &bs->observation, bs->enemy, level.time ) &&
	     wired_observation_source( &bs->observation ) == WI_OBS_SIGHT ) {
		vec3_t dir;
		VectorSubtract( bs->observation.origin, ent->r.currentOrigin, dir );
		if ( VectorLengthSquared( dir ) > 1 ) {
			vectoangles( dir, s->angles2 );
			s->generic1 |= WIRED_LOOK;
		}
	}
}

#endif /* FEAT_MONSTER_AI */
