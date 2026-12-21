// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Test-only bridge. No game headers enter the engine build.
#include "../code/client/client.h"
#include "../code/game/bg_public.h"

static void (*move)( pmove_t * );
static void (*box)( trace_t *, const vec3_t, const vec3_t, const vec3_t, const vec3_t, int, int );
static int (*point)( const vec3_t, int );
static playerState_t players[2][2];
static qboolean direct;

static void wired_trace( trace_t *out, const vec3_t from, const vec3_t mins,
                         const vec3_t maxs, const vec3_t to, int skip, int mask ) {
	(void)skip;
	if ( direct ) CM_BoxTrace( out, from, to, mins, maxs, 0, mask, qfalse );
	else box( out, from, to, mins, maxs, 0, mask );
	out->entityNum = out->fraction < 1 ? ENTITYNUM_WORLD : ENTITYNUM_NONE;
}

static int wired_contents( const vec3_t pos, int skip ) {
	(void)skip;
	return direct ? CM_PointContents( pos, 0 ) : point( pos, 0 );
}

static intptr_t QDECL wired_tick( int tick, int reference, int unused, int reserved ) {
	(void)unused;
	(void)reserved;
	pmove_t pm = {0};
	direct = reference;
	pm.ps = &players[VM_CgameInstance( VM_ActiveNativeVM() )][reference];
	pm.trace = wired_trace;
	pm.pointcontents = wired_contents;
	pm.tracemask = MASK_PLAYERSOLID;
	pm.cmd.serverTime = tick * 8;
	pm.cmd.forwardmove = 127;
	pm.cmd.rightmove = tick < 32 ? 90 : -90;
	pm.cmd.upmove = tick == 8 ? 127 : 0;
	move( &pm );
	return 0;
}

// Use the loaded DLL and two test VM dispatch records. Only the executing
// slot changes. The real client remains focused on slot zero throughout.
void wired_probe_pmove( vm_t *native, cmWorld_t *sibling ) {
	vm_t vm = *native;
	vm.entryPoint = wired_tick;
	move = Sys_LoadFunction( vm.dllHandle, "Pmove" );
	box = Sys_LoadFunction( vm.dllHandle, "trap_CM_BoxTrace" );
	point = Sys_LoadFunction( vm.dllHandle, "trap_CM_PointContents" );
	if ( !move || !box || !point ) Com_Terminate( TERM_UNRECOVERABLE, "missing movement exports" );
	int differences = 0;
	for ( int i = 0; i < 16; i++ ) {
		playerState_t ps = {0};
		ps.stats[STAT_HEALTH] = 100;
		ps.speed = 320;
		ps.gravity = 800;
		ps.groundEntityNum = ENTITYNUM_NONE;
		VectorSet( ps.origin, (i % 4 - 2) * 224, (i / 4 - 2) * 224, 384 );
		for ( int s = 0; s < 2; s++ ) players[s][0] = players[s][1] = ps;
		for ( int tick = 1; tick <= 160; tick++ ) {
			for ( int s = 0; s < 2; s++ ) {
				vm.cgameInstance = s;
				cmWorld_t *prev = CM_BindWorld( s ? sibling : NULL );
				VM_Call( &vm, 1, tick, 1 );
				CM_BindWorld( prev );
				VM_Call( &vm, 1, tick, 0 );
				if ( memcmp( &players[s][0], &players[s][1], sizeof( ps ) ) )
					Com_Terminate( TERM_UNRECOVERABLE, "prediction diverged slot=%d step=%d", s, tick );
			}
			if ( !VectorCompare( players[0][0].origin, players[1][0].origin ) ) differences++;
		}
	}
	if ( !differences ) Com_Terminate( TERM_UNRECOVERABLE, "movement paths did not diverge" );
	Com_Log( SEV_INFO, Log_GetChannel( "client" ), "prediction probe 5120 steps, %d distinct positions\n", differences );
}
