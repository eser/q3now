// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// The legacy game adapter serves the game-v1 definition mounted by base.
// Other adapters can prepare independent packages without a game connection.
static char wired_game_id[MAX_QPATH];
static char wired_game_console_path[MAX_QPATH];

static qboolean wired_valid_app_id( const char *id ) {
	return *id && strlen(id) <= 32 &&
		strspn( id, "abcdefghijklmnopqrstuvwxyz0123456789_-" ) == strlen(id);
}

static qboolean wired_game_package( const char *packages, const char *end, const char *role ) {
	const char *value = JSON_ObjectGetNamedValue( packages, end, role );
	char name[MAX_QPATH];
	if ( !value || JSON_ValueGetType( value, end ) != JSONTYPE_STRING ) return qfalse;
	int len = JSON_ValueGetString( value, end, name, sizeof(name) );
	return len > 5 && len < (int)sizeof(name) && !strcmp( name + len - 5, ".sw3z" ) &&
		strspn( name, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-" ) == len - 5;
}

// Native console exports are optional. Resolve only a relative Lua entry
// from this definition, never a default script left by another package.
static qboolean wired_game_console_entry( const char *json, const char *end ) {
	const char *value = JSON_ObjectGetNamedValue( json, end, "console" );
	char path[MAX_QPATH];
	if ( !value ) return qtrue;
	if ( JSON_ValueGetType( value, end ) != JSONTYPE_STRING ) return qfalse;
	unsigned len = JSON_ValueGetString( value, end, path, sizeof(path) );
	if ( len <= 4 || len >= sizeof(path) || strcmp( path + len - 4, ".lua" ) ||
	     path[0] == '/' || strstr( path, "//" ) || strstr( path, ".." ) ||
	     path[0] == '.' || strstr( path, "/." ) ||
	     strspn( path, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-./" ) != len )
		return qfalse;
	Q_strncpyz( wired_game_console_path, path, sizeof(wired_game_console_path) );
	return qtrue;
}

static qboolean wired_game_definition( void ) {
	void *data = NULL;
	int length = FS_ReadFile( "app.json", &data );
	wired_game_id[0] = 0;
	wired_game_console_path[0] = 0;
	if ( length < 0 ) {
		// Old installations predate the descriptor in the shared package.
		Q_strncpyz( wired_game_id, PRODUCT_NAME, sizeof(wired_game_id) );
		return qtrue;
	}
	const char *json = data;
	qboolean ok = qfalse;
	if ( length > 0 && length <= 4096 && !memchr( json, 0, length ) ) {
		const char *end = json + length;
		const char *id = JSON_ObjectGetNamedValue( json, end, "id" );
		const char *packages = JSON_ObjectGetNamedValue( json, end, "packages" );
		ok = id && packages && JSON_ValueGetType( id, end ) == JSONTYPE_STRING &&
			JSON_ValueGetString( id, end, wired_game_id, sizeof(wired_game_id) ) <= 32 &&
			wired_valid_app_id( wired_game_id ) &&
			wired_app_field( json, end, "schema", "wired.app/v1" ) &&
			wired_app_field( json, end, "runtime", "game-v1" ) &&
			wired_app_field( json, end, "client", "vm/gamecl.wasm" ) &&
			wired_app_field( json, end, "server", "vm/gamesv.wasm" ) &&
			wired_game_package( packages, end, "shared" ) &&
			wired_game_package( packages, end, "client" ) &&
			wired_game_package( packages, end, "server" ) &&
			wired_game_console_entry( json, end );
	}
	if ( data ) FS_FreeFile( data );
	if ( !ok ) wired_game_id[0] = 0;
	return ok;
}

// App IDs identify definitions. Only an unambiguous running name is
// accepted as a convenience when a command actually targets an instance.
static int wired_instance_count( const char *appId ) {
	int count = 0;
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i )
		if ( clientApps[i].appId[0] && !strcmp( clientApps[i].appId, appId ) ) ++count;
	return count;
}

static clientApp_t *wired_instance_find( const char *target ) {
	if ( !*target ) return NULL;
	qboolean numeric = strspn( target, "0123456789" ) == strlen(target);
	clientApp_t *found = NULL;
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *app = &clientApps[i];
		if ( !app->appId[0] || app->lifecycle != WIRED_APP_RUNNING ) continue;
		char key[32];
		Com_sprintf( key, sizeof(key), "%llu", (unsigned long long)app->generation );
		if ( !strcmp( target, key ) ) return app;
		if ( !numeric && !strcmp( app->appId, target ) ) {
			if ( found ) return NULL;
			found = app;
		}
	}
	return found;
}

// Inspect installed definitions independently of the running instance list.
// A running package remains visible if its files disappear after launch.
static void wired_definitions( void (*emit)( const char *id ) ) {
	if ( *wired_game_id ) emit( wired_game_id );
#ifndef __EMSCRIPTEN__
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		const char *id = clientApps[i].appId;
		if ( !*id || !strcmp( id, wired_game_id ) ) continue;
		int j = 0;
		while ( j < i && strcmp( clientApps[j].appId, id ) ) ++j;
		if ( j == i ) emit( id );
	}
	int count = 0;
	char **dirs = Sys_ListFiles( FS_BuildOSPath( FS_GetInstallResourcePath(), "apps", NULL ),
		"/", NULL, &count, 0 );
	for ( int i = 0; i < count; ++i ) {
		const char *id = dirs[i];
		if ( wired_valid_app_id( id ) && strcmp( id, wired_game_id ) &&
				!wired_instance_count( id ) && wired_canvas_package( id, NULL, NULL ) ) emit( id );
	}
	Sys_FreeFileList( dirs );
#endif
}

// Snapshot app_list on entry to the shell. Arrow keys never mount a package.
static struct {
	char (*ids)[MAX_QPATH];
	int count, capacity, index;
} wired_picker;

static void wired_picker_clear( void ) {
	if ( wired_picker.ids ) Z_Free( wired_picker.ids );
	memset( &wired_picker, 0, sizeof(wired_picker) );
}

static void wired_picker_add( const char *id ) {
	if ( wired_picker.count == wired_picker.capacity ) {
		int capacity = wired_picker.capacity ? wired_picker.capacity * 2 : 8;
		char (*ids)[MAX_QPATH] = Z_Malloc( capacity * sizeof(*ids) );
		if ( wired_picker.ids ) {
			memcpy( ids, wired_picker.ids, wired_picker.count * sizeof(*ids) );
			Z_Free( wired_picker.ids );
		}
		wired_picker.ids = ids;
		wired_picker.capacity = capacity;
	}
	Q_strncpyz( wired_picker.ids[wired_picker.count++], id, MAX_QPATH );
}

static void wired_picker_show( void ) {
	Cvar_Set( "wired_shellSelection", wired_picker.count ?
		va( "<  %s  >    %d / %d", wired_picker.ids[wired_picker.index],
			wired_picker.index + 1, wired_picker.count ) : "No applications installed" );
}

static void wired_picker_refresh( void ) {
	wired_picker.count = wired_picker.index = 0;
	wired_definitions( wired_picker_add );
	wired_picker_show();
}

// Keep the disconnected legacy cursor off the canvas. It has no generation,
// VM or arenas until a game is published. Move only between frame callbacks.
static void wired_game_cursor( clientApp_t *app ) {
	if ( clientActiveApp == app ) return;
	clientActiveApp = cl_frameApp = app;
	inputSlot = CL_ActiveCgameInstance();
	CL_SetState( app, CA_DISCONNECTED );
}

void wired_select_ui( clientApp_t *app ) {
	if ( app && app->runtime == WIRED_RUNTIME_GAME ) wired_focus( (int)(app - clientApps) );
	// Reasserting focus must preserve the worker deadline and queued input.
	if ( app ? wired_app_resolve( wired_foreground ) == app : wired_shell_active() ) return;
	// Never replay a departing page from a different owner.
	wired_ui_release_input();
	wired_release_surface_pointer();
	Key_ClearStates();
	wired_reset_game_input( wired_input_app() );
	Con_Close();
	wired_foreground = wired_app_token( app, qfalse );
	if ( !app ) wired_picker_refresh();
#ifndef __EMSCRIPTEN__
	wired_export_focus( app );
#endif
	// Visible siblings share a scheduling policy but never an input owner.
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		clientApp_t *canvas = wired_canvas_at( i );
		if ( canvas ) wired_canvas_focus( canvas, wired_canvas_active(), app == canvas );
	}
}

static void wired_shell_apps( void ) {
	char list[MAX_STRING_CHARS] = "";
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		const clientApp_t *app = &clientApps[i];
		if ( app->appId[0] ) {
			size_t used = strlen(list);
			Com_sprintf( list + used, sizeof(list) - used, "[%d]  %s (%llu)     ", i + 1, app->appId, (unsigned long long)app->generation );
		}
	}
	Cvar_Set( "wired_shellApps", *list ? list : "No applications running" );
}

void wired_shell_key( int key ) {
	int slot = key - '1';
	if ( (unsigned)slot < MAX_LOCAL_CGAME_VMS && clientApps[slot].appId[0] ) {
		wired_select_ui( &clientApps[slot] );
	} else if ( wired_picker.count && (key == K_LEFTARROW || key == K_RIGHTARROW) ) {
		int delta = key == K_LEFTARROW ? -1 : 1;
		wired_picker.index = (wired_picker.index + delta + wired_picker.count) % wired_picker.count;
		wired_picker_show();
	} else if ( wired_picker.count && (key == K_ENTER || key == K_KP_ENTER) ) {
		// Only validated manager IDs enter the command buffer. Launch outside input dispatch.
		Cbuf_ExecuteText( EXEC_INSERT, va( "app_open %s\n", wired_picker.ids[wired_picker.index] ) );
	}
}

static void wired_running_names( void (*emit)( const char * ) ) {
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		const clientApp_t *app = &clientApps[i];
		if ( app->lifecycle != WIRED_APP_RUNNING || !app->appId[0] ) continue;
		char key[32];
		Com_sprintf( key, sizeof(key), "%llu", (unsigned long long)app->generation );
		emit( key );
		if ( wired_instance_count( app->appId ) == 1 ) emit( app->appId );
	}
}

static void wired_focus_names( void (*emit)( const char * ) ) {
	emit( "shell" );
	wired_running_names( emit );
}

static void wired_complete_app_target( const char *args, int argNum ) {
	if ( argNum != 2 ) return;
	if ( !Q_stricmpn( args, "app_open", 8 ) ) Field_CompleteList( wired_definitions );
	else Field_CompleteList( !Q_stricmpn( args, "app_focus", 9 ) ? wired_focus_names : wired_running_names );
}

static void wired_instance_focus_f( void ) {
	const char *id = Cmd_Argv(1);
	clientApp_t *app = wired_instance_find( id );
	if ( Cmd_Argc() != 2 || (!app && strcmp( id, "shell" )) ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client), "app_focus <instance ID | unique app ID | shell>\n" );
		return;
	}
	wired_select_ui( app );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "UI focus %s\n", id );
}

// Reserve the first unused save lane for this definition. Closing an older
// sibling never moves a surviving instance onto a different file.
static void wired_canvas_profile( const char *id, char *path, int size ) {
	for ( int lane = 1; ; ++lane ) {
		if ( lane == 1 ) Com_sprintf( path, size, "apps/%s/save.txt", id );
		else Com_sprintf( path, size, "apps/%s/save%d.txt", id, lane );
		int i = 0;
		for ( ; i < MAX_LOCAL_CGAME_VMS; ++i ) {
			clientApp_t *other = wired_canvas_at( i );
			if ( other && !strcmp( other->ui.canvas.profile, path ) ) break;
		}
		if ( i == MAX_LOCAL_CGAME_VMS ) return;
	}
}

static qboolean wired_instance_open( const char *id ) {
	if ( !wired_valid_app_id( id ) || CL_FrameAbortArmed() ) return qfalse;
	wired_runtime_t runtime = !strcmp( id, wired_game_id ) ? WIRED_RUNTIME_GAME : WIRED_RUNTIME_CANVAS;
	int slot = 0;
	while ( slot < MAX_LOCAL_CGAME_VMS && clientApps[slot].lifecycle != WIRED_APP_EMPTY ) ++slot;
	if ( slot == MAX_LOCAL_CGAME_VMS ) return qfalse;
	clientApp_t *app = &clientApps[slot];
	clientApp_t *cursor = clientActiveApp;
	lua_State *script = NULL;
	char profile[MAX_QPATH];
	void *scene = NULL;
	if ( runtime == WIRED_RUNTIME_CANVAS ) {
		if ( app == cursor ) {
			// An existing transport association must never be renumbered.
			int spare = slot + 1;
			while ( spare < MAX_LOCAL_CGAME_VMS && clientApps[spare].lifecycle != WIRED_APP_EMPTY ) ++spare;
			if ( spare == MAX_LOCAL_CGAME_VMS ) return qfalse;
			if ( wired_has_client_peers() ) {
				slot = spare;
				app = &clientApps[slot];
			} else cursor = &clientApps[spare];
		}
		wired_canvas_profile( id, profile, sizeof(profile) );
		script = wired_canvas_prepare( id, profile, &scene );
		if ( !script ) {
#if defined(__APPLE__) && !defined(__EMSCRIPTEN__)
			wired_scene_destroy( scene );
#endif
			return qfalse;
		}
	} else {
		if ( cursor->lifecycle != WIRED_APP_EMPTY ) {
#if defined(__EMSCRIPTEN__) || !FEAT_WASM
			COM_WARN( LOG_CH(ch_client), "Multiple game instances require a native Wired build with WASM support\n" );
			return qfalse;
#endif
		} else if ( wired_has_client_peers() ) {
			app = cursor;
			slot = CL_ActiveCgameInstance();
		} else cursor = app;
#ifndef __EMSCRIPTEN__
		if ( *wired_game_console_path ) script = wired_game_console( wired_game_console_path );
#endif
	}

	// Only the commit touches the registry. No candidate can steal focus
	// or change the transport routing while its entry point is loading.
	app->runtime = runtime;
	app->viewClient = runtime == WIRED_RUNTIME_GAME && app != cursor;
	CL_InitAppMemory( app, slot );
	Q_strncpyz( app->appId, id, sizeof(app->appId) );
	app->script = script;
#ifndef __EMSCRIPTEN__
	// Freeze the declared functions before the canvas worker owns the VM.
	wired_export_publish( app, qtrue );
#endif
	wired_game_cursor( cursor );
	if ( runtime == WIRED_RUNTIME_CANVAS ) {
		if ( !wired_canvas_publish( app, profile, scene ) ) {
			wired_manage_app( slot, WIRED_RETIRE );
			return qfalse;
		}
	} else CL_SetState( app, CA_DISCONNECTED );
	if ( runtime == WIRED_RUNTIME_CANVAS || !wired_canvas_active() ) wired_select_ui( app );
	wired_shell_apps();
	Com_Log( SEV_INFO, LOG_CH(ch_client), "app[%d] opened %s generation=%llu\n",
		slot, app->appId, (unsigned long long)app->generation );
	return qtrue;
}

static qboolean wired_ensure_game( void ) {
	return clientActiveApp->runtime == WIRED_RUNTIME_GAME || wired_instance_open( wired_game_id );
}

static void wired_instance_close( clientApp_t *app ) {
	if ( !app || !app->appId[0] || app->lifecycle != WIRED_APP_RUNNING ) return;
	int slot = (int)(app - clientApps);
	if ( app->runtime == WIRED_RUNTIME_GAME ) {
		if ( CL_FrameAbortArmed() || app->disconnecting || (app->cgvm && app->cgvm->callLevel) ) return;
		// The listen server has its own lifetime, as for /disconnect.
		CL_Disconnect( app, qfalse );
		if ( app->contentScopeMounted ) return;
		app->servername[0] = 0;
	}
	if ( wired_foreground.generation == app->generation ) {
		clientApp_t *next = wired_first_canvas( app );
		for ( int i = 0; !next && i < MAX_LOCAL_CGAME_VMS; ++i )
			if ( &clientApps[i] != app && clientApps[i].runtime == WIRED_RUNTIME_GAME )
				next = &clientApps[i];
		wired_select_ui( next && next->appId[0] ? next : NULL );
	}
	Com_Log( SEV_INFO, LOG_CH(ch_client), "app[%d] closed %s generation=%llu\n",
		slot, app->appId, (unsigned long long)app->generation );
	wired_manage_app( slot, WIRED_RETIRE );
	wired_shell_apps();
}

static void wired_app_open_f( void ) {
	if ( Cmd_Argc() != 2 || !wired_instance_open( Cmd_Argv(1) ) )
		Com_Log( SEV_WARN, LOG_CH(ch_client), "app_open rejected: %s\n", Cmd_Argv(1) );
}

static void wired_instance_close_f( void ) {
	clientApp_t *app = Cmd_Argc() == 2 ? wired_instance_find( Cmd_Argv(1) )
		: wired_app_resolve( wired_foreground );
	if ( Cmd_Argc() > 2 || !app || !app->appId[0] ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client), "app_close [instance ID | unique app ID]\n" );
		return;
	}
	wired_instance_close( app );
}

static void wired_instance_ui_f( void ) {
	clientApp_t *app = wired_app_resolve( wired_foreground );
	if ( !app ) {
		Com_Log( SEV_INFO, LOG_CH(ch_client), "UI shell theme=system view=%s modal=none hud=0\n",
			WiredUI_FindMenu( "wired_shell" ) ? "wired_shell" : "none" );
	} else if ( app->runtime == WIRED_RUNTIME_CANVAS ) {
		char state[256];
		if ( !wired_app_call( wired_foreground, "ui", "", state, sizeof(state) ) )
			Q_strncpyz( state, "canvas", sizeof(state) );
		Com_Log( SEV_INFO, LOG_CH(ch_client), "UI %s %s\n", app->appId, state );
	} else {
		const char *popup = WiredUI_FrontPopupName();
		const char *top = WiredUI_GetMenuStackTop();
		Com_Log( SEV_INFO, LOG_CH(ch_client), "UI %s theme=%s view=%s modal=%s hud=%d depth=%d\n",
			app->appId, Cvar_VariableString( "ui_palette_accent" ), *top ? top : "none",
			popup ? popup : "none", wiredHud_state_valid && WiredHud_DrawEnabled(),
			WiredUI_GetMenuStackDepth() );
	}
}

static void wired_list_definition( const char *id ) {
	int count = wired_instance_count( id );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "%s  (%s)  %d instance%s\n", id,
		!strcmp( id, wired_game_id ) ? "game-v1" : "lua-canvas-v1", count, count == 1 ? "" : "s" );
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i ) {
		const clientApp_t *app = &clientApps[i];
		if ( strcmp( app->appId, id ) ) continue;
		unsigned long long instance = (unsigned long long)app->generation;
		Com_Log( SEV_INFO, LOG_CH(ch_client), "    %llu  %s  wired.instances[%llu]\n",
			instance, app->lifecycle == WIRED_APP_SUSPENDED ? "suspended" :
			wired_foreground.generation == app->generation ? "focused" : "running", instance );
	}
}

static void wired_app_list_f( void ) {
	int instances = 0;
	for ( int i = 0; i < MAX_LOCAL_CGAME_VMS; ++i )
		if ( clientApps[i].appId[0] ) ++instances;
	wired_definitions( wired_list_definition );
	Com_Log( SEV_INFO, LOG_CH(ch_client), "Running instances: %d\n", instances );
}

static void wired_instances_boot( void ) {
	Cvar_Get( "wired_shellSelection", "", CVAR_ROM );
	Cvar_Get( "wired_shellApps", "", CVAR_ROM );
	wired_shell_apps();
	memset( &wired_shell_ui, 0, sizeof(wired_shell_ui) );
	wired_shell_ui.focusItem = -1;
	wired_shell_ui.cursorX = 320;
	wired_shell_ui.cursorY = 240;
	memset( &wired_foreground, 0, sizeof(wired_foreground) );
	const char *start = Cvar_Get( "cl_startApp", "", CVAR_INIT )->string;
	wired_game_id[0] = 0;
	if ( !wired_system_only() && !wired_game_definition() )
		Com_Log( SEV_WARN, LOG_CH(ch_client), "Invalid game application definition\n" );
	// Discovery makes the game available to app_open without launching it.
	if ( *start && !wired_instance_open( start ) )
		Com_Log( SEV_WARN, LOG_CH(ch_client), "Application startup rejected: %s\n", start );
	if ( wired_shell_active() ) wired_picker_refresh();
}
