// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "../src/engine/client/client.h"
#include "../src/engine/client/snd_acoustic_world.inc"

extern cmWorld_t *wired_test_door_world(void);
static clientApp_t owner;
clientApp_t *wired_sound_app(void) { return &owner; }

static int exercise_door(void) {
	const vec3_t head = {-80,0,0}, source = {80,0,0};
	memset(&owner, 0, sizeof(owner));
	owner.collision = wired_test_door_world();
	owner.cl.snap.valid = qtrue;
	owner.cl.snap.numEntities = 1;
	entityState_t *door = &owner.cl.parseEntities[0];
	door->solid = SOLID_BMODEL;
	door->modelindex = 1;
	door->pos.trType = TR_LINEAR_STOP;
	door->pos.trDuration = 1000;
	door->pos.trDelta[1] = 100;
	wired_acoustics_t *w = &owner.cl.acoustics;
	for ( int i = 0; i < 3; i++ ) {
		unsigned before = w->generation;
		owner.cl.serverTime = (i & 1) * 1000;
		wired_ac_listener(&owner, head);
		if ( w->count != 1 || w->generation == before ) return 0;
		if ( wired_ac_hops(w,1,0) != (i == 1 ? 1 : -1) ) return 0;
		wired_route_t result = wired_ac_query(source);
		if ( result.filter != (i == 1 ? WIRED_AC_DRY : WIRED_AC_DOOR) ) return 0;
		if ( CM_BindWorld(NULL) != NULL ) return 0;
	}
	for ( int i = 0; i < 100; i++ ) wired_ac_query(source);
	return w->traces == WIRED_AC_TRACES;
}

extern int wired_test_inline_only;
int wired_test_acoustic_world(void) {
	if ( !exercise_door() ) return 0;
	wired_test_inline_only = 1;
	return exercise_door();
}
