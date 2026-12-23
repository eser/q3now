// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "g_blackboard.h"

// Keep the old two timestamps + XYZ footprint. The high bit distinguishes
// the new stamp from a legacy nonnegative hearing time. Encode the slot and its
// generation separately so a retarget differs from reuse of the same slot.
#define WI_LIFETIME_MASK 0x0fffffffu
#define WI_OBSERVATION_V1 0x80000000u
static unsigned int wi_lifetimes[MAX_GENTITIES];

void wired_renew_identity( int number ) {
	unsigned int next = (wi_lifetimes[number] + MAX_GENTITIES) & WI_LIFETIME_MASK;
	wi_lifetimes[number] = (next >= MAX_GENTITIES ? next : MAX_GENTITIES) | number;
}

int wired_observation_target( const wired_observation_t *fact ) {
	return fact->stamp & (MAX_GENTITIES - 1);
}

wired_observation_source_t wired_observation_source( const wired_observation_t *fact ) {
	unsigned int source = (fact->stamp >> 28) & 7;
	if ( !(fact->stamp & WI_OBSERVATION_V1) || source > WI_OBS_DAMAGE ) return WI_OBS_NONE;
	return (wired_observation_source_t)source;
}

void wired_observe( wired_observation_t *fact, int number, wired_observation_source_t source,
                    const vec3_t origin, int now ) {
	if ( number < 0 || number >= ENTITYNUM_WORLD || !g_entities[number].inuse ||
	     source <= WI_OBS_NONE || source > WI_OBS_DAMAGE ) return;
	if ( !wi_lifetimes[number] ) wired_renew_identity( number );
	fact->stamp = WI_OBSERVATION_V1 | ((unsigned int)source << 28) | wi_lifetimes[number];
	fact->observedAt = now;
	VectorCopy( origin, fact->origin );
}

float wired_confidence( const wired_observation_t *fact, int number, int now ) {
	wired_observation_source_t source = wired_observation_source( fact );
	if ( !source || number < 0 || number >= ENTITYNUM_WORLD || !g_entities[number].inuse ||
	     !wi_lifetimes[number] || (fact->stamp & WI_LIFETIME_MASK) != wi_lifetimes[number] ) return 0;
	unsigned int age = (unsigned int)now - (unsigned int)fact->observedAt;
	int ttl = source == WI_OBS_SIGHT ? WI_SIGHT_MEMORY_MS : WI_CUE_MEMORY_MS;
	if ( age >= (unsigned int)ttl ) return 0;
	float initial = source == WI_OBS_SIGHT ? 1.0f : 0.5f;
	return initial * (1.0f - (float)age / ttl);
}
