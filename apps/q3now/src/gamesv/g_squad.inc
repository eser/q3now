// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

enum { WI_FORMING, WI_MOVING, WI_CROSSFIRE, WI_REGROUP };

// A single inbox and one lease per behavior slot. Both are transient:
// a new map, a restored world or a recycled owner starts with neither.
typedef struct {
	int squad, lastTarget, sentAt;
	wired_observation_t contact, sender;
#if FEAT_RECAST_NAVMESH
	int ownerSquad, renewed;
	int leader, support, wing, planSquad, opponent, phase, until, checkAt;
	vec3_t destination;
	vec3_t post;
#endif
} wired_squad_slot_t;

static wired_squad_slot_t squadSlots[MAX_MONSTERS];

static wired_squad_slot_t *wired_squad_slot( gentity_t *ent ) {
	return &squadSlots[ent->behaviorState - behaviorPool];
}

void wired_ping_monsters( gentity_t *sender, int target, const vec3_t position ) {
	if ( sender->squad <= 0 || target < 0 || target >= level.maxclients ||
	     !g_entities[target].inuse || !g_entities[target].client || g_entities[target].health <= 0 ||
	     G_SameSquad( sender, &g_entities[target] ) ) return;
	for ( int i = 0; i < MAX_MONSTERS; ++i ) {
		gentity_t *ally = behaviorOwners[i];
		if ( !ally || ally == sender || !ally->inuse || ally->health <= 0 ||
		     !(ally->flags & FL_Q1MONSTER) || (ally->flags & FL_Q1_FIXED) ||
		     (ally->spawnflags & 3) || ally->behaviorState->scripted || !G_SameSquad( sender, ally ) ) continue;
		wired_squad_slot_t *slot = &squadSlots[i];
		// Do not relabel a previous squad's search when membership changes.
		behaviorState_t *bs = ally->behaviorState;
		if ( wired_observation_source( &bs->observation ) == WI_OBS_PING &&
		     (slot->squad != ally->squad || bs->enemy != target) ) continue;
		slot->squad = sender->squad;
		wired_observe( &slot->contact, target, WI_OBS_PING, position, level.time );
		wired_observe( &slot->sender, sender->s.number, WI_OBS_PING, position, level.time );
		if ( wired_observation_source( &bs->observation ) == WI_OBS_PING &&
		     bs->observation.stamp == slot->contact.stamp ) bs->observation = slot->contact;
	}
}

static qboolean wired_ping_valid( gentity_t *ent ) {
	wired_squad_slot_t *slot = wired_squad_slot( ent );
	int from = wired_observation_target( &slot->sender );
	if ( !slot->squad || slot->squad != ent->squad ||
	     !wired_confidence( &slot->sender, from, level.time ) ||
	     !G_SameSquad( ent, &g_entities[from] ) ) {
		slot->squad = 0;
		return qfalse;
	}
	return qtrue;
}

#if FEAT_RECAST_NAVMESH
#define WI_POST_TTL_MS 1500

// A held post remains occupied after arrival. A cancelled route, dead
// owner or membership change invalidates it even before the owner's tick.
static qboolean wired_post_active( int i ) {
	wired_squad_slot_t *slot = &squadSlots[i];
	if ( !slot->ownerSquad ) return qfalse;
	gentity_t *owner = behaviorOwners[i];
	if ( owner && owner->inuse && owner->health > 0 && owner->squad == slot->ownerSquad &&
	     ((unsigned)level.time - (unsigned)slot->renewed) < WI_POST_TTL_MS &&
	     (owner->navFollower ? VectorCompare( owner->navGoal, slot->post ) :
	                           Distance( owner->r.currentOrigin, slot->post ) <= 12) ) return qtrue;
	slot->ownerSquad = 0;
	return qfalse;
}

static qboolean wired_post_taken( gentity_t *actor, const vec3_t point ) {
	if ( !actor->squad ) return qfalse;
	for ( int i = 0; i < MAX_MONSTERS; ++i ) {
		if ( behaviorOwners[i] == actor || !wired_post_active( i ) ||
		     !G_SameSquad( actor, behaviorOwners[i] ) ) continue;
		gentity_t *owner = behaviorOwners[i];
		// Adjacent samples that overlap the owner's hull are the same post.
		int axis;
		for ( axis = 0; axis < 3; ++axis ) {
			float delta = point[axis] - squadSlots[i].post[axis];
			if ( delta + actor->r.mins[axis] >= owner->r.maxs[axis] ||
			     delta + actor->r.maxs[axis] <= owner->r.mins[axis] ) break;
		}
		if ( axis == 3 ) return qtrue;
	}
	return qfalse;
}

static qboolean wired_claim_post( gentity_t *actor, const vec3_t point ) {
	wired_squad_slot_t *slot = wired_squad_slot( actor );
	if ( slot->ownerSquad && slot->ownerSquad != actor->squad ) {
		slot->ownerSquad = 0;
		return qfalse;
	}
	if ( !actor->squad ) return qtrue;
	if ( wired_post_taken( actor, point ) ) return qfalse;
	slot->ownerSquad = actor->squad;
	slot->renewed = level.time;
	VectorCopy( point, slot->post );
	return qtrue;
}
#endif
