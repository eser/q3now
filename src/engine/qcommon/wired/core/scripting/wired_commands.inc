// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Only published entries belong to Cmd. A file builds a replacement list
// privately until its chunk returns successfully.
typedef struct wired_lua_cmd_s {
	wired_cmd_binding_t binding;
	struct wired_lua_cmd_s *next;
	char name[64], owner[MAX_OSPATH], description[192];
	char choices[32][64];
	int count, ref;
	unsigned generation;
} wired_lua_cmd_t;

typedef struct {
	char owner[MAX_OSPATH];
	wired_lua_cmd_t *pending;
} wired_command_load_t;

static wired_command_load_t *wired_loading;
static wired_lua_cmd_t *wired_active;
static unsigned wired_generation;
static int wired_callback_depth;

static wired_lua_cmd_t *wired_find_lua_cmd( const char *name ) {
	return (wired_lua_cmd_t *)wired_cmd_binding( name );
}

static void wired_free_lua_cmd( wired_lua_cmd_t *cmd ) {
	luaL_unref( s_ws->lua, LUA_REGISTRYINDEX, cmd->ref );
	Z_Free( cmd );
}

static void wired_release_lua_cmd( wired_cmd_binding_t *binding ) {
	wired_lua_cmd_t **link = &wired_active;
	while ( *link && &(*link)->binding != binding ) link = &(*link)->next;
	if ( *link ) {
		wired_lua_cmd_t *cmd = *link;
		*link = cmd->next;
		wired_free_lua_cmd( cmd );
	}
}

static void wired_remove_owner( const char *owner ) {
	for ( wired_lua_cmd_t *cmd = wired_active, *next; cmd; cmd = next ) {
		next = cmd->next;
		if ( !owner || !FS_FilenameCompare( owner, cmd->owner ) ) Cmd_RemoveCommand( cmd->name );
	}
}

static int wired_invoke_lua_cmd( lua_State *L, int argc, int results ) {
	++wired_callback_depth;
	int status = lua_pcall( L, argc, results, 0 );
	--wired_callback_depth;
	return status;
}

// Lua calls preserve argument types and multiple results. Retained closures
// never follow a name to a different registration.
static int wired_lua_call( lua_State *L ) {
	const char *name = lua_tostring( L, lua_upvalueindex(1) );
	wired_lua_cmd_t *cmd = wired_find_lua_cmd( name );
	if ( !cmd || cmd->generation != lua_tonumber( L, lua_upvalueindex(2) ) )
		return luaL_error( L, "Command unavailable: %s", name );
	int argc = lua_gettop( L );
	lua_rawgeti( L, LUA_REGISTRYINDEX, cmd->ref );
	lua_insert( L, 1 );
	if ( wired_invoke_lua_cmd( L, argc, LUA_MULTRET ) ) return lua_error( L );
	return lua_gettop( L );
}

static void wired_lua_dispatch( void ) {
	lua_State *L = s_ws->lua;
	wired_lua_cmd_t *cmd = wired_find_lua_cmd( Cmd_Argv(0) );
	int argc = Cmd_Argc();
	if ( !cmd || !lua_checkstack( L, argc + 1 ) ) return;
	lua_rawgeti( L, LUA_REGISTRYINDEX, cmd->ref );
	for ( int i = 1; i < argc; ++i ) lua_pushstring( L, Cmd_Argv(i) );
	if ( wired_invoke_lua_cmd( L, argc - 1, 0 ) ) {
		const char *error = lua_tostring( L, -1 );
		COM_ERROR( LOG_CH(ch_scripting), "Lua command error: %s\n", error ? error : "unknown" );
		lua_pop( L, 1 );
	}
}

// Field_CompleteList runs both passes synchronously without entering Lua.
static const wired_lua_cmd_t *wired_completing_cmd;
static void wired_enumerate_choices( void (*emit)(const char *) ) {
	for ( int i = 0; i < wired_completing_cmd->count; ++i ) emit( wired_completing_cmd->choices[i] );
}

static void wired_lua_complete( const char *args, int argNum ) {
	char name[64];
	size_t len = strcspn( args, " \t" );
	if ( argNum != 2 || len >= sizeof(name) ) return;
	memcpy( name, args, len );
	name[len] = 0;
	wired_completing_cmd = wired_find_lua_cmd( name );
	if ( wired_completing_cmd ) Field_CompleteList( wired_enumerate_choices );
	wired_completing_cmd = NULL;
}

static void wired_publish_lua_cmd( wired_lua_cmd_t *cmd ) {
	cmd->generation = ++wired_generation;
	cmd->binding.help = cmd->description;
	cmd->binding.release = wired_release_lua_cmd;
	cmd->next = wired_active;
	wired_active = cmd;
	wired_cmd_publish( cmd->name, wired_lua_dispatch, cmd->count ? wired_lua_complete : NULL, &cmd->binding );
}

static const char *wired_command_string( lua_State *L, int index, size_t limit ) {
	luaL_checktype( L, index, LUA_TSTRING );
	size_t len;
	const char *s = lua_tolstring( L, index, &len );
	if ( !len || len >= limit || len != strcspn( s, "\r\n" ) )
		luaL_error( L, "Invalid command text" );
	return s;
}

static qboolean wired_name_available( const char *name, const char *owner ) {
	if ( Cvar_FindVarPublic( name ) ) return qfalse;
	if ( !Cmd_Exists( name ) ) return qtrue;
	wired_lua_cmd_t *old = wired_find_lua_cmd( name );
	return old && owner && !FS_FilenameCompare( old->owner, owner );
}

static void wired_check_registration( lua_State *L ) {
	if ( !s_ws->lua || wired_callback_depth )
		luaL_error( L, "Cannot change commands during callback or shutdown" );
}

static int wired_register_cmd( lua_State *L ) {
	static const char letters[] = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_";
	static const char keywords[] = " and break do else elseif end false for function goto if in local nil not or repeat return then true until while ";
	wired_lua_cmd_t spec = { 0 };
	wired_check_registration( L );
	const char *name = wired_command_string( L, 1, sizeof(spec.name) );
	luaL_checktype( L, 2, LUA_TFUNCTION );
	if ( !strchr( letters, *name ) || strspn( name, "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789" ) != strlen(name)
		|| strstr( keywords, va( " %s ", name ) ) ) return luaL_error( L, "Invalid command name: %s", name );
	if ( !lua_isnoneornil( L, 3 ) ) {
		luaL_checktype( L, 3, LUA_TTABLE );
		lua_getfield( L, 3, "help" );
		if ( !lua_isnil( L, -1 ) )
			Q_strncpyz( spec.description, wired_command_string( L, -1, sizeof(spec.description) ), sizeof(spec.description) );
		lua_pop( L, 1 );
		lua_getfield( L, 3, "choices" );
		if ( !lua_isnil( L, -1 ) ) {
			luaL_checktype( L, -1, LUA_TTABLE );
			if ( lua_objlen( L, -1 ) > ARRAY_LEN(spec.choices) ) return luaL_error( L, "Too many choices" );
			spec.count = (int)lua_objlen( L, -1 );
			for ( int i = 0; i < spec.count; ++i ) {
				lua_rawgeti( L, -1, i + 1 );
				const char *choice = wired_command_string( L, -1, sizeof(spec.choices[i]) );
				if ( strpbrk( choice, " \t\"'\\;" ) ) return luaL_error( L, "Invalid completion choice" );
				Q_strncpyz( spec.choices[i], choice, sizeof(spec.choices[i]) );
				lua_pop( L, 1 );
			}
		}
		lua_pop( L, 1 );
	}
	lua_pushvalue( L, 1 );
	lua_rawget( L, LUA_GLOBALSINDEX );
	if ( !lua_isnil( L, -1 ) || !wired_name_available( name, wired_loading ? wired_loading->owner : NULL ) )
		return luaL_error( L, "Name already in use: %s", name );
	if ( wired_loading ) {
		for ( wired_lua_cmd_t *it = wired_loading->pending; it; it = it->next )
			if ( !Q_stricmp( name, it->name ) ) return luaL_error( L, "Duplicate command: %s", name );
		Q_strncpyz( spec.owner, wired_loading->owner, sizeof(spec.owner) );
	}
	Q_strncpyz( spec.name, name, sizeof(spec.name) );
	lua_pushvalue( L, 2 );
	spec.ref = luaL_ref( L, LUA_REGISTRYINDEX );
	wired_lua_cmd_t *cmd = Z_Malloc( sizeof(*cmd) );
	*cmd = spec;
	if ( wired_loading ) {
		cmd->next = wired_loading->pending;
		wired_loading->pending = cmd;
	} else wired_publish_lua_cmd( cmd );
	return 0;
}

static int wired_unregister_cmd( lua_State *L ) {
	wired_check_registration( L );
	const char *name = wired_command_string( L, 1, 64 );
	if ( wired_loading ) {
		wired_lua_cmd_t **link = &wired_loading->pending;
		while ( *link && Q_stricmp( (*link)->name, name ) ) link = &(*link)->next;
		if ( !*link ) return luaL_error( L, "No pending command: %s", name );
		wired_lua_cmd_t *cmd = *link;
		*link = cmd->next;
		wired_free_lua_cmd( cmd );
	} else {
		wired_lua_cmd_t *cmd = wired_find_lua_cmd( name );
		if ( !cmd || *cmd->owner ) return luaL_error( L, "Not a session command: %s", name );
		Cmd_RemoveCommand( name );
	}
	return 0;
}

static int wired_unload_commands( lua_State *L ) {
	wired_check_registration( L );
	if ( wired_loading ) return luaL_error( L, "Cannot unload commands during file load" );
	wired_remove_owner( wired_command_string( L, 1, MAX_OSPATH ) );
	return 0;
}

static int wired_run_command_file( lua_State *L, const char *filename ) {
	wired_command_load_t load = { 0 }, *previous = wired_loading;
	if ( strlen(filename) >= sizeof(load.owner) ) {
		lua_pop( L, 1 );
		lua_pushliteral( L, "Command owner path too long" );
		return LUA_ERRRUN;
	}
	Q_strncpyz( load.owner, filename, sizeof(load.owner) );
	wired_loading = &load;
	int status = lua_pcall( L, 0, 0, 0 );
	wired_loading = previous;
	// A nested load or late cvar registration may have claimed a name.
	for ( wired_lua_cmd_t *it = load.pending; !status && it; it = it->next ) {
		if ( !wired_name_available( it->name, load.owner ) ) {
			lua_pushfstring( L, "Name already in use: %s", it->name );
			status = LUA_ERRRUN;
		}
	}
	if ( !status ) wired_remove_owner( load.owner );
	while ( load.pending ) {
		wired_lua_cmd_t *cmd = load.pending;
		load.pending = cmd->next;
		if ( status ) wired_free_lua_cmd( cmd );
		else wired_publish_lua_cmd( cmd );
	}
	return status;
}
