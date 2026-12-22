// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Included only by the hidden client probe in cl_main.c.
static void wired_instance_probe( void ) {
	static wired_app_token_t host, connection, peer;
	static char preference[MAX_QPATH];
	clientApp_t *a = &clientApps[0], *b = &clientApps[1];
	char out[128];
	int phase = atoi( Cmd_Argv(1) );
	switch ( phase ) {
	case 1:
		if ( a->script || b->script || !a->cgvm || !b->cgvm ) return;
		if ( wired_app_call( wired_app_token(b,qfalse), "missing", "", out, sizeof(out) ) || b->script ) return;
		host = wired_app_token( a, qfalse );
		connection = wired_app_token( a, qtrue );
		peer = wired_app_token( b, qfalse );
		if ( wired_app_resolve( connection ) != a || wired_app_resolve( peer ) != b ) return;
		Com_sprintf( preference, sizeof(preference), "view_%u_cg_zoomfov", (unsigned)b->preferenceScope );
		if ( !Cvar_FindVarPublic( preference ) || Cvar_FindVarPublic( preference )->ownerScopeId != b->preferenceScope ) return;
		Cvar_Set( preference, "37" );
		Cvar_Set( "cg_zoomfov", "43" );
		Cvar_GetScoped( a->contentScopeId, "probe_session", "live", 0 );
		Cmd_AddCgameCommand( "probe_duplicate", a->cgvm );
		Cmd_AddCgameCommand( "probe_duplicate", b->cgvm );
		wired_remove_cgame_command( "probe_duplicate", a->cgvm );
		if ( !Cmd_Exists( "probe_duplicate" ) ) return;
		break;
	case 2:
		if ( !a->script || !b->script || a->script == b->script ) return;
		if ( wired_app_lua_run( &b->script, NULL, "error('peer only')", out, sizeof(out) ) ) return;
		if ( !strstr(out,"peer only") ) return;
		if ( wired_app_lua_run( &b->script, NULL, "while true do end", out, sizeof(out) ) ) return;
		if ( !strstr(out,"instruction limit") ) return;
		if ( !wired_app_call( host, "read", "!", out, sizeof(out) ) || strcmp(out,"host:11!") ) return;
		if ( !wired_app_call( peer, "read", "!", out, sizeof(out) ) || strcmp(out,"peer:22!") ) return;
		if ( Cvar_VariableIntegerValue(preference) != 37 || Cvar_VariableIntegerValue("cg_zoomfov") != 43 ) return;
		break;
	case 3:
		if ( b->script || b->generation || Cvar_FindVarPublic(preference) || Cmd_Exists("probe_duplicate") ) return;
		if ( wired_app_resolve(peer) || !wired_app_resolve(host) ) return;
		break;
	case 4:
		if ( !b->cgvm || !b->script || wired_app_resolve(peer) || wired_app_call(peer,"read","!",out,sizeof(out)) ) return;
		if ( !wired_app_call(wired_app_token(b,qfalse),"read","!",out,sizeof(out)) || strcmp(out,"new!") ) return;
		break;
	case 5:
		if ( a->state != CA_ACTIVE || wired_app_resolve(connection) || !wired_app_resolve(wired_app_token(a,qtrue)) ) return;
		if ( Cvar_FindVarPublic("probe_session") || Cvar_VariableIntegerValue("cg_zoomfov") != 43 ) return;
		if ( !wired_app_call(host,"read","!",out,sizeof(out)) || strcmp(out,"host:11!") ) return;
		break;
	default: return;
	}
	Com_Log( SEV_INFO, LOG_CH(ch_client), "INSTANCE passed %d\n", phase );
}
