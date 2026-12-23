// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
// Included only by the hidden client probe in cl_main.c.
// Run before the local server installs its global pure list. Both clients
// mount one identical archive, then a different mod with a colliding qpath.
#define WIRED_FS_CHECK(expr) do { if (!(expr)) { \
	Com_Log(SEV_ERROR, LOG_CH(ch_client), "app FS failed at %d: %s\n", __LINE__, #expr); \
	return; } } while (0)
static void wired_instance_file_probe( void ) {
	wired_app_fs_t clients[] = { { 0xfa101, 0, 111 }, { 0xfa102, 1, 222 } };
	wired_app_fs_t a = clients[0], b = clients[1];
	fsResolvedResource_t same[2], distinct[2], entry;
	fileHandle_t file, held;
	char buf[16];
	unsigned live;
	fsMountPurePolicy_t deny = { NULL, 0, qtrue };
	for ( int i = 0; i < 2; i++ ) {
		wired_app_fs_t app = clients[i];
		WIRED_FS_CHECK( wired_fs_mount_private(FS_GetHomePath(), "commonprobe", app.scope) == FS_MOUNT_OK );
		WIRED_FS_CHECK( wired_fs_mount_private(FS_GetHomePath(), i ? "modb" : "moda", app.scope) == FS_MOUNT_OK );
		WIRED_FS_CHECK( wired_fs_app_bind(app) );
	}
	wired_app_fs_t mixed = { a.scope, b.slot, b.profile };
	WIRED_FS_CHECK( !wired_fs_app_bind(mixed) );
	WIRED_FS_CHECK( wired_fs_app_open(mixed, "probe/common.dat", &file, FS_READ) == -1 && !file );
	WIRED_FS_CHECK( FS_FOpenFileRead("probe/other.dat", NULL, qtrue) == -1 );
	WIRED_FS_CHECK( !FS_ResolveResource("probe/alias.dat", &entry) );
	for ( int i = 0; i < 2; i++ ) {
		wired_app_fs_t app = clients[i], other = clients[1-i];
		WIRED_FS_CHECK( wired_fs_app_resolve(app, "probe/common.dat", &same[i]) );
		WIRED_FS_CHECK( wired_fs_app_resolve(app, "probe/local.dat", &distinct[i]) );
		WIRED_FS_CHECK( wired_fs_app_resolve(app, "probe/alias.dat", &entry) );
		WIRED_FS_CHECK( !strcmp(entry.canonicalPath, i ? "probe/modb.dat" : "probe/moda.dat") );
		WIRED_FS_CHECK( wired_fs_app_open(app, "probe/alias.dat", NULL, FS_READ) == 1 );
		WIRED_FS_CHECK( wired_fs_app_open(app, "probe/alias.dat", &file, FS_READ) == 1 );
		WIRED_FS_CHECK( wired_fs_app_owns(app, file) && !wired_fs_app_owns(other, file) );
		WIRED_FS_CHECK( FS_Read(buf, 1, file) == 1 && buf[0] == 'A'+i );
		FS_FCloseFile(file);
		WIRED_FS_CHECK( wired_fs_app_open(app, "probe/other.dat", &file, FS_READ) == (i ? 1 : -1) );
		if ( i ) FS_FCloseFile(file);
		WIRED_FS_CHECK( wired_fs_app_open(app, "../bad", &file, FS_WRITE) == -1 && !file );
		WIRED_FS_CHECK( wired_fs_app_open(app, "test.dll", &file, FS_WRITE) == -1 && !file );
		WIRED_FS_CHECK( wired_fs_app_open(app, "save/data.cfg", &file, FS_WRITE) == 0 );
		WIRED_FS_CHECK( FS_Write(i ? "B" : "A", 1, file) == 1 );
		FS_FCloseFile(file);
	}
	WIRED_FS_CHECK( same[0].sourceId == same[1].sourceId && distinct[0].sourceId != distinct[1].sourceId );
	for ( int i = 0; i < 2; i++ ) {
		WIRED_FS_CHECK( wired_fs_app_open(clients[i], "save/data.cfg", &file, FS_READ) == 1 );
		WIRED_FS_CHECK( FS_Read(buf, 1, file) == 1 && buf[0] == 'A'+i );
		FS_FCloseFile(file);
	}
	WIRED_FS_CHECK( wired_fs_app_open(a, "probe/common.dat", &held, FS_READ) == 3 );
	WIRED_FS_CHECK( FS_UnmountScope(a.scope, &live) == FS_MOUNT_SCOPE_BUSY && live == 1 );
	WIRED_FS_CHECK( FS_SetScopePurePolicy(b.scope, &deny, &live) == FS_MOUNT_OK );
	WIRED_FS_CHECK( wired_fs_app_bind(b) );
	WIRED_FS_CHECK( !wired_fs_app_resolve(b, "probe/common.dat", &entry) && !entry.sourceId );
	WIRED_FS_CHECK( wired_fs_app_open(b, "probe/common.dat", NULL, FS_READ) < 0 );
	WIRED_FS_CHECK( wired_fs_app_open(b, "save/data.cfg", &file, FS_READ) < 0 && !file );
	WIRED_FS_CHECK( FS_UnmountScope(b.scope, &live) == FS_MOUNT_OK );
	WIRED_FS_CHECK( !wired_fs_app_resolve(b, "probe/common.dat", &entry) );
	WIRED_FS_CHECK( FS_Read(buf, 3, held) == 3 && !memcmp(buf, "123", 3) );
	FS_FCloseFile(held);
	WIRED_FS_CHECK( wired_fs_app_resolve(a, "probe/common.dat", &entry) && entry.sourceId == same[0].sourceId );
	WIRED_FS_CHECK( FS_UnmountScope(a.scope, &live) == FS_MOUNT_OK );
	Com_Log(SEV_INFO, LOG_CH(ch_client), "app FS isolation passed\n");
}
#undef WIRED_FS_CHECK

#include <mach/mach.h>
static void wired_instance_probe( void ) {
	static wired_app_token_t host, connection, peer, level;
	static int pausedTime;
	static char preference[MAX_QPATH];
	clientApp_t *a = &clientApps[0], *b = &clientApps[1];
	char out[128];
	int phase = atoi( Cmd_Argv(1) );
	if ( phase == 10 ) {
		static wired_app_token_t owners[4];
		static int times[4];
		int damage[4], expected = 0;
		int visible = wired_surface_frame( damage );
		for ( int i = 0; i < 4; ++i ) expected += strcmp( Cmd_Argv(2+i), "-" ) != 0;
		Com_Log(SEV_INFO, LOG_CH(ch_client), "surfaces %d expected %d damage %d %d %d %d\n",
			visible, expected, damage[0], damage[1], damage[2], damage[3] );
		if ( visible != expected || damage[2] <= 0 || damage[3] <= 0 ) return;
		int panel = 0;
		for ( int i = 0; i < 4; ++i ) {
			clientApp_t *app = &clientApps[i];
			const char *map = Cmd_Argv(2+i);
			Com_Log(SEV_INFO, LOG_CH(ch_client), "panel %d state=%d map=%s hud=%d time=%d\n",
				i, app->state, app->cl.mapname, app->panelHud.time, app->cl.serverTime);
			if ( !strcmp(map, "-") ) {
				if ( app->cgvm || app->state > CA_DISCONNECTED ) return;
				continue;
			}
			int rows = (expected+1)/2, row = panel/2;
			int cols = MIN( 2, expected-2*row );
			int x = damage[0] + (2*(panel%2)+1)*damage[2]/(2*cols);
			int y = damage[1] + (2*row+1)*damage[3]/(2*rows);
			if ( wired_surface_hit(x, y) != i ) return;
			++panel;
			char id[64];
			Com_sprintf(id, sizeof(id), "main_scene_full#%d", i);
			if ( app->state != CA_ACTIVE || !app->cgvm || !app->collision ||
				!strstr(app->cl.mapname, map) || !app->panelHud.time || !app->panelHud.text[0] ||
				WiredUI_FindViewportOwner(i ? id : "main_scene_full") != app->cgvm ) return;
			if ( i && owners[i].generation && ( wired_app_resolve(owners[i]) != app ||
				app->panelHud.time <= times[i] ) ) return;
			owners[i] = wired_level_token(app);
			times[i] = app->panelHud.time;
		}
		Com_Log(SEV_INFO, LOG_CH(ch_client), "grid verified\n");
		return;
	}
	if ( phase == 11 ) {
		clientApp_t *tmp = a;
		a = b;
		b = tmp;
	}
	if ( phase == 6 || phase == 11 ) {
		static void *vm, *world, *collision, *viewWorld, *viewVM, *viewCollision;
		static conn_handle_t network, viewNetwork;
		static wired_app_token_t last;
		const char *dir = Cmd_Argv(2);
		if ( !vm ) {
			vm = a->cgvm;
			world = a->cgameBsp;
			viewWorld = b->cgameBsp;
			viewCollision = b->collision;
			collision = a->collision;
			network = a->clc.quic_conn;
			viewNetwork = b->clc.quic_conn;
			host = wired_app_token(a, qtrue);
		}
		if ( !vm || !world || !collision || !viewWorld || !b->cgvm ||
			a->state != CA_ACTIVE || b->state != CA_ACTIVE ||
			a->cgvm != vm || a->collision != collision || a->cgameBsp != world ||
			b->cgameBsp != viewWorld || b->collision != viewCollision || network != a->clc.quic_conn ||
			viewNetwork != b->clc.quic_conn || wired_app_resolve(host) != a ) return;
		if ( *dir ) {
			wired_app_fs_t fs = { b->contentScopeId, (int)(b-clientApps), b->fileProfile };
			if ( (viewVM == b->cgvm) != (Cmd_Argc() == 4) || strcmp(dir, b->contentGameDir) || wired_fs_app_open(fs, "probe/local.dat", NULL, FS_READ) != 1 ||
				( wired_app_resolve(last) == b ) != ( Cmd_Argc() == 4 ) ) return;
		}
		viewVM = b->cgvm;
		last = wired_app_token(b, qtrue);
		mach_task_basic_info_data_t stats;
		mach_msg_type_number_t count = MACH_TASK_BASIC_INFO_COUNT;
		if ( task_info(mach_task_self(), MACH_TASK_BASIC_INFO, (task_info_t)&stats, &count) != KERN_SUCCESS ) return;
		Com_Log(SEV_INFO, LOG_CH(ch_client), "MOD verified %s rss=%llu arena=%u\n",
			b->contentGameDir, (unsigned long long)stats.resident_size, (unsigned)Arena_Used(b->memory.appArena));
		return;
	}
	switch ( phase ) {
	case 0: {
		// Rotate only the level in a spare app, then only its connection.
		clientApp_t *test = &clientApps[2];
		if ( test->generation || !wired_manage_app(2, WIRED_CREATE) ) return;
		test->contentScopeId = CL_AllocateContentScopeId();
		test->connectionGeneration = CL_NextConnectionGeneration();
		wired_app_token_t instance = wired_app_token(test, qfalse);
		wired_app_token_t session = wired_app_token(test, qtrue);
		wired_app_token_t map = wired_level_token(test);
		if ( wired_app_resolve(map) != test ) return;
		Level_Reset( &test->memory );
		if ( wired_app_resolve(map) || wired_app_resolve(session) != test ||
				wired_app_call(map,"missing","",out,sizeof(out)) ) return;
		test->connectionGeneration = CL_NextConnectionGeneration();
		if ( wired_app_resolve(session) || wired_app_resolve(instance) != test ) return;
		test->contentScopeId = 0;
		test->connectionGeneration = 0;
		if ( !wired_manage_app(2, WIRED_RETIRE) || wired_app_resolve(instance) ||
				wired_manage_app(2, WIRED_RETIRE) ) return;
		wired_instance_file_probe();
		return;
	}
	case 1:
		// The host may already have loaded its packaged console exports.
		if ( b->script || !a->cgvm || !b->cgvm ) return;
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
	case 7:
#if FEAT_WIRED_UI
		if ( !wired_window_modal() ) return;
#endif
		level = wired_level_token( b );
		if ( wired_app_resolve(level) != b || wired_input_app() != b ) return;
		pausedTime = b->cl.serverTime;
		break;
	case 8:
#if FEAT_WIRED_UI
		if ( wired_window_modal() ) return;
#endif
		if ( b->lifecycle != WIRED_APP_SUSPENDED || b->cl.serverTime != pausedTime ||
				wired_input_app() != a || wired_app_resolve(level) || wired_app_resolve(peer) ||
				wired_app_call(level,"read","!",out,sizeof(out)) ) return;
		break;
	case 9: {
		if ( b->lifecycle != WIRED_APP_RUNNING || wired_app_resolve(level) ||
				wired_app_call(peer,"read","!",out,sizeof(out)) ) return;
		peer = wired_app_token( b, qfalse );
		level = wired_level_token( b );
		if ( !wired_app_call(level,"read","!",out,sizeof(out)) || strcmp(out,"peer:22!") ) return;
		// Isolate the level check from connection and slot reuse.
		wired_app_token_t stale = level;
		++stale.levelGeneration;
		if ( wired_app_call(stale,"read","!",out,sizeof(out)) ) return;
		stale = level;
		++stale.connectionGeneration;
		if ( wired_app_call(stale,"read","!",out,sizeof(out)) ) return;
		break;
	}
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
		if ( wired_app_resolve(level) || !b->cgvm || !b->script || wired_app_resolve(peer) || wired_app_call(peer,"read","!",out,sizeof(out)) ) return;
		if ( !wired_app_call(wired_app_token(b,qfalse),"read","!",out,sizeof(out)) || strcmp(out,"new!") ) return;
		break;
	case 5:
		if ( b->generation || b->lifecycle != WIRED_APP_EMPTY ) return;
		if ( a->state != CA_ACTIVE || wired_app_resolve(connection) || !wired_app_resolve(wired_app_token(a,qtrue)) ) return;
		if ( Cvar_FindVarPublic("probe_session") || Cvar_VariableIntegerValue("cg_zoomfov") != 43 ) return;
		if ( !wired_app_call(host,"read","!",out,sizeof(out)) || strcmp(out,"host:11!") ) return;
		break;
	default: return;
	}
	Com_Log( SEV_INFO, LOG_CH(ch_client), "INSTANCE passed %d\n", phase );
}
