// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Only the manager creates these handles. A retained closure owns no VM
// pointer. Its registry reference has meaning only after token resolution.
typedef struct {
	wired_app_token_t token;
	int ref;
} wired_export_t;

typedef struct {
	int type;
	double number;
	char text[MAX_STRING_CHARS];
} wired_export_value_t;

typedef struct {
	wired_app_token_t token;
	char host[sizeof(clientActiveApp->servername)];
	Uint64 expires;
} wired_connect_request_t;
static wired_connect_request_t wired_pending_connect[MAX_LOCAL_CGAME_VMS];

static qboolean wired_export_read( lua_State *L, int index, wired_export_value_t *value ) {
	value->type = lua_type( L, index );
	switch ( value->type ) {
	case LUA_TNIL: break;
	case LUA_TBOOLEAN: value->number = lua_toboolean( L, index ); break;
	case LUA_TNUMBER:
		value->number = lua_tonumber( L, index );
		return isfinite( value->number ) ? qtrue : qfalse;
	case LUA_TSTRING: {
		size_t len;
		const char *str = lua_tolstring( L, index, &len );
		if ( len >= sizeof(value->text) || memchr( str, 0, len ) ) return qfalse;
		memcpy( value->text, str, len + 1 );
		break;
	}
	default: return qfalse;
	}
	return qtrue;
}

static void wired_export_push( lua_State *L, const wired_export_value_t *value ) {
	switch ( value->type ) {
	case LUA_TBOOLEAN: lua_pushboolean( L, value->number != 0 ); break;
	case LUA_TNUMBER: lua_pushnumber( L, value->number ); break;
	case LUA_TSTRING: lua_pushstring( L, value->text ); break;
	default: lua_pushnil( L ); break;
	}
}

// This hook runs only on the client's calling thread. App sandboxes have
// no entry point back into the system VM. The worker uses its own hook.
static Uint64 wired_export_deadline;
static int wired_export_remaining;
static void wired_export_hook( lua_State *L, lua_Debug *ar ) {
	(void)ar;
	wired_export_remaining -= 100;
	if ( wired_export_remaining <= 0 || SDL_GetTicksNS() >= wired_export_deadline )
		luaL_error( L, "app call budget exceeded" );
}

// A game capability, independent of the name of any exported function.
// Only a successful call may commit its request after leaving the app VM.
static int wired_game_request_connect( lua_State *L ) {
	luaL_checktype( L, 1, LUA_TSTRING );
	lua_pushvalue( L, 1 );
	lua_setfield( L, LUA_REGISTRYINDEX, "wired.connectRequest" );
	lua_pushliteral( L, "queued" );
	return 1;
}

static int wired_export_call( lua_State *L ) {
	const wired_export_t *handle = lua_touserdata( L, lua_upvalueindex(1) );
	clientApp_t *app = wired_app_resolve( handle->token );
	if ( !app || !app->script ) {
		if ( clientApps[handle->token.slot].generation == handle->token.generation &&
				clientApps[handle->token.slot].lifecycle == WIRED_APP_SUSPENDED )
			return luaL_error( L, "app suspended" );
		return luaL_error( L, "app closed or call cancelled" );
	}
	wired_export_value_t args[8], result;
	int argc = lua_gettop( L );
	if ( argc > ARRAY_LEN(args) ) return luaL_error( L, "Too many app arguments" );
	for ( int i = 0; i < argc; ++i )
		if ( !wired_export_read( L, i+1, &args[i] ) ) return luaL_error( L, "Invalid app argument %d", i+1 );

	wired_worker_t *worker = app->runtime == WIRED_RUNTIME_CANVAS ? app->ui.canvas.worker : NULL;
	wired_export_deadline = SDL_GetTicksNS() + 10000000ULL;
	wired_export_remaining = Cvar_VariableIntegerValue( "user_vm_instruction_limit" );
	if ( wired_export_remaining <= 0 ) wired_export_remaining = 100000;
	int mb = Cvar_VariableIntegerValue( "user_vm_memory_mb" );
	if ( app->runtime == WIRED_RUNTIME_CANVAS && !worker ) return luaL_error( L, "app unavailable" );
	if ( worker ) {
		while ( !SDL_TryLockMutex( worker->vm ) ) {
			if ( SDL_GetTicksNS() >= wired_export_deadline ) return luaL_error( L, "app busy" );
			SDL_Delay( 1 );
		}
		SDL_LockMutex( worker->lock );
		qboolean failed = worker->failed || worker->stop;
		SDL_UnlockMutex( worker->lock );
		if ( failed || SDL_GetTicksNS() >= wired_export_deadline ) {
			SDL_UnlockMutex( worker->vm );
			return luaL_error( L, failed ? "app failed or stopping" : "app busy" );
		}
	}

	// No system Lua calls while holding the VM lock, including error exits.
	lua_State *vm = app->script;
	int top = lua_gettop( vm );
	if ( app->runtime == WIRED_RUNTIME_GAME ) {
		lua_pushnil( vm );
		lua_setfield( vm, LUA_REGISTRYINDEX, "wired.connectRequest" );
		lua_newtable( vm );
		lua_pushcfunction( vm, wired_game_request_connect ); lua_setfield( vm, -2, "requestConnect" );
		lua_pushboolean( vm, app->state == CA_ACTIVE ); lua_setfield( vm, -2, "active" );
		lua_pushboolean( vm, app->state >= CA_CONNECTED ); lua_setfield( vm, -2, "connected" );
		lua_pushboolean( vm, app->state >= CA_CONNECTING ); lua_setfield( vm, -2, "connecting" );
		lua_pushstring( vm, app->servername ); lua_setfield( vm, -2, "server" );
		lua_setglobal( vm, "game" );
	}
	lua_rawgeti( vm, LUA_REGISTRYINDEX, handle->ref );
	for ( int i = 0; i < argc; ++i ) wired_export_push( vm, &args[i] );
	lua_sethook( vm, wired_export_hook, LUA_MASKCOUNT, 100 );
	int status = wired_app_lua_pcall( vm, argc, (size_t)(mb > 0 ? mb : 50) * 1024 * 1024 );
	lua_sethook( vm, NULL, 0, 0 );
	qboolean valid = wired_export_read( vm, -1, &result );
	wired_export_value_t request = {0};
	if ( !status && app->runtime == WIRED_RUNTIME_GAME ) {
		lua_getfield( vm, LUA_REGISTRYINDEX, "wired.connectRequest" );
		if ( !wired_export_read( vm, -1, &request ) ) valid = qfalse;
	}
	lua_settop( vm, top );
	if ( worker ) SDL_UnlockMutex( worker->vm );
	if ( status ) return luaL_error( L, "app error: %s",
		valid && result.type == LUA_TSTRING ? result.text : "call failed" );
	if ( SDL_GetTicksNS() >= wired_export_deadline ) return luaL_error( L, "app call timed out" );
	if ( !valid ) return luaL_error( L, "Invalid app result" );

	// game-v1 may accept the caller's address, never redirect the user or
	// inject command text. Connection setup must run outside both Lua stacks.
	if ( request.type == LUA_TSTRING ) {
		wired_connect_request_t *pending = &wired_pending_connect[handle->token.slot];
		if ( argc != 1 || args[0].type != LUA_TSTRING ||
			strcmp( args[0].text, request.text ) || !request.text[0] ||
			strlen(request.text) >= sizeof(pending->host) ||
			strspn( request.text, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.-:[]" ) != strlen(request.text) )
			return luaL_error( L, "Invalid connect address" );
		if ( pending->token.generation ) return luaL_error( L, "Connection already pending" );
		pending->token = handle->token;
		pending->expires = SDL_GetTicksNS() + 1000000000ULL;
		Q_strncpyz( pending->host, request.text, sizeof(pending->host) );
	}
	wired_export_push( L, &result );
	return 1;
}

// The generation identifies a single lifetime, even after slot reuse.
static void wired_export_focus( const clientApp_t *app ) {
	lua_State *L = WiredScript_GetState();
	if ( !L ) return;
	if ( app && wired_app_resolve( wired_foreground ) == app ) {
		lua_getfield( L, LUA_REGISTRYINDEX, "wired.instances" );
		lua_pushnumber( L, (lua_Number)app->generation );
		lua_rawget( L, -2 );
		lua_remove( L, -2 );
	} else lua_pushnil( L );
	lua_setfield( L, LUA_REGISTRYINDEX, "wired.focus" );
	wired_commands_changed();
}

static void wired_export_table( lua_State *L, clientApp_t *app ) {
	lua_State *vm = app->script;
	lua_newtable( L );
	lua_pushstring( L, app->appId );
	lua_setfield( L, -2, "appId" );
	if ( !vm ) return;
	int base = lua_gettop( vm );
	lua_getglobal( vm, "exports" );
	if ( lua_istable( vm, -1 ) ) {
		int count = 0;
		lua_pushnil( vm );
		while ( count < 64 && lua_next( vm, -2 ) ) {
			if ( lua_type( vm, -2 ) == LUA_TSTRING && lua_isfunction( vm, -1 ) ) {
				size_t len;
				const char *name = lua_tolstring( vm, -2, &len );
				if ( len && len < 64 && strcmp( name, "appId" ) && !isdigit( (unsigned char)*name ) &&
					strspn( name, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_" ) == len ) {
					wired_export_t *handle = lua_newuserdata( L, sizeof(*handle) );
					handle->token = wired_app_token( app, qfalse );
					lua_pushvalue( vm, -1 );
					handle->ref = luaL_ref( vm, LUA_REGISTRYINDEX );
					lua_pushcclosure( L, wired_export_call, 1 );
					lua_setfield( L, -2, name );
					++count;
				}
			}
			lua_pop( vm, 1 );
		}
	}
	lua_settop( vm, base );
}

static void wired_export_publish( clientApp_t *app, qboolean publish ) {
	if ( !app->appId[0] ) return;
	wired_connect_request_t *pending = &wired_pending_connect[app - clientApps];
	if ( !publish && pending->token.generation == app->generation )
		pending->token.generation = 0;
	lua_State *L = WiredScript_GetState();
	// Fail closed if this process ever exhausts LuaJIT's exact integer range.
	if ( !L || app->generation > 9007199254740991ULL ) return;
	int base = lua_gettop( L );
	lua_getfield( L, LUA_REGISTRYINDEX, "wired.instances" );
	lua_pushnumber( L, (lua_Number)app->generation );
	if ( publish ) wired_export_table( L, app );
	else lua_pushnil( L );
	lua_rawset( L, -3 );
	if ( wired_foreground.generation == app->generation ) wired_export_focus( publish ? app : NULL );
	lua_settop( L, base );
	wired_commands_changed();
}

static lua_State *wired_game_console( const char *path ) {
	void *data = NULL;
	int len = FS_ReadFile( path, &data );
	lua_State *vm = NULL;
	char error[MAX_STRING_CHARS] = "";
	if ( len <= 0 || len > 65536 || memchr( data, 0, len ) ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client), "Missing or invalid console script: %s\n", path );
	} else if ( !wired_app_lua_run( &vm, NULL, data, error, sizeof(error) ) ) {
		Com_Log( SEV_WARN, LOG_CH(ch_client), "Cannot load %s: %s\n", path, error );
		wired_app_lua_close( &vm );
	}
	if ( data ) FS_FreeFile( data );
	return vm;
}
