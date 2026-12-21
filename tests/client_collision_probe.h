// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Included only in the hidden, instrumented client. Slot zero stays focused.
typedef struct {
	trace_t ground, move;
	int contents, cluster, area;
} wired_probe_step_t;

static void wired_probe_step( cmWorld_t *world, int i, wired_probe_step_t *step ) {
	const vec3_t mins = { -15, -15, -24 }, maxs = { 15, 15, 32 };
	vec3_t from = { (i % 8 - 4) * 224, (i / 8 - 4) * 224, 1200 };
	vec3_t to = { from[0], from[1], -1600 };
	cmWorld_t *prev = CM_BindWorld( world );
	memset( step, 0, sizeof( *step ) );
	CM_BoxTrace( &step->ground, from, to, mins, maxs, 0, CONTENTS_SOLID, i & 1 );
	VectorCopy( step->ground.endpos, from );
	from[2] += 1;
	VectorCopy( from, to );
	to[0] += 137;
	to[1] -= 73;
	CM_BoxTrace( &step->move, from, to, mins, maxs, 0, CONTENTS_SOLID, i & 1 );
	step->contents = CM_PointContents( step->move.endpos, 0 );
	int leaf = CM_PointLeafnum( step->move.endpos );
	step->cluster = CM_LeafCluster( leaf );
	step->area = CM_LeafArea( leaf );
	CM_BindWorld( prev );
}

void wired_probe_pmove( vm_t *native, cmWorld_t *sibling );

static void wired_probe_collision( void ) {
	clientApp_t *a = &clientApps[0], *b = &clientApps[1];
	wired_probe_step_t ref[64], other[64], result;
	const char *map = !strcmp( a->cl.mapname, "maps/arena7.bsp" ) ? "maps/arena17.bsp" : "maps/arena7.bsp";
	if ( !Cvar_VariableIntegerValue( "test_cgameMemory" ) ) return;
	if ( clientActiveApp != a || !a->collision || AppMemory_IsInitialized( &b->memory ) || b->collision || b->cgvm )
		Com_Terminate( TERM_UNRECOVERABLE, "collision probe requires a spare client slot" );
	for ( int i = 0; i < 64; i++ ) wired_probe_step( NULL, i, &ref[i] );
	CL_InitAppMemory( b, 1 );
	CL_LoadClientMap( b, map );
	if ( !b->collision || b->collision == a->collision )
		Com_Terminate( TERM_UNRECOVERABLE, "shared collision world" );
	for ( int i = 0; i < 64; i++ ) wired_probe_step( b->collision, i, &other[i] );
	if ( !memcmp( ref, other, sizeof( ref ) ) )
		Com_Terminate( TERM_UNRECOVERABLE, "insensitive collision fixture" );
	for ( int i = 0; i < 64; i++ ) {
		wired_probe_step( a->collision, i, &result );
		if ( memcmp( &result, &ref[i], sizeof( result ) ) )
			Com_Terminate( TERM_UNRECOVERABLE, "client/server movement mismatch %d", i );
		wired_probe_step( b->collision, i, &result );
		if ( memcmp( &result, &other[i], sizeof( result ) ) )
			Com_Terminate( TERM_UNRECOVERABLE, "sibling movement mismatch %d", i );
	}
	if ( a->cgvm->dllHandle ) wired_probe_pmove( a->cgvm, b->collision );
	CL_ShutdownCGameLevel( b );
	Level_Reset( &b->memory );
	AppMemory_Destroy( &b->memory );
	b->commands = NULL;
	for ( int i = 0; i < 64; i++ ) {
		wired_probe_step( a->collision, i, &result );
		if ( memcmp( &result, &ref[i], sizeof( result ) ) )
			Com_Terminate( TERM_UNRECOVERABLE, "sibling teardown changed movement %d", i );
		wired_probe_step( NULL, i, &result );
		if ( memcmp( &result, &ref[i], sizeof( result ) ) )
			Com_Terminate( TERM_UNRECOVERABLE, "server world changed %d", i );
	}
	Com_Log( SEV_INFO, LOG_CH(ch_client), "collision probe %s %08x %s %08x\n",
		a->cl.mapname, Com_BlockChecksum( ref, sizeof( ref ) ), map, Com_BlockChecksum( other, sizeof( other ) ) );
}
