// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Only compiler diagnostics can request another line. A runtime error
// containing the same string must never lead to replaying the chunk.
static qboolean wired_incomplete( lua_State *L, int status ) {
	if ( status != LUA_ERRSYNTAX ) return qfalse;
	const char *message = lua_tostring( L, -1 );
	const char suffix[] = "near '<eof>'";
	size_t len = strlen( message );
	return len >= sizeof(suffix)-1 && !strcmp( message + len - (sizeof(suffix)-1), suffix );
}

// Called under lua_pcall, including result formatting and __tostring.
static int wired_repl( lua_State *L ) {
	const char *text = lua_tostring( L, 1 );
	const qboolean interactive = lua_toboolean( L, 2 );
	const qboolean force = interactive && *text == '=';
	if ( force ) ++text;
	const int base = lua_gettop( L );
	const char *expr = lua_pushfstring( L, "return %s", text );
	int status = luaL_loadbufferx( L, expr, strlen(expr), "=console", "t" );
	lua_remove( L, -2 );
	qboolean expressionPending = interactive && wired_incomplete( L, status );
	if ( status == LUA_ERRSYNTAX && !force ) {
		lua_pop( L, 1 );
		status = luaL_loadbufferx( L, text, strlen(text), "=console", "t" );
	}
	if ( interactive && status == LUA_ERRSYNTAX && (expressionPending || wired_incomplete( L, status )) ) {
		lua_pushboolean( L, 1 );
		return 1;
	}
	if ( interactive ) Com_Log( SEV_INFO, LOG_CH(ch_scripting), "]%s\n", lua_tostring( L, 1 ) );
	if ( status ) return lua_error( L );
	lua_call( L, 0, LUA_MULTRET );
	if ( lua_gettop( L ) > base ) {
		lua_remove( L, 1 );
		lua_remove( L, 1 );
		return WiredScript_Print( L );
	}
	return 0;
}

static qboolean wired_eval( const char *text, qboolean interactive ) {
	if ( !s_ws || !s_ws->lua || !text || !*text ) return qfalse;
	lua_State *L = s_ws->lua;
	lua_pushcfunction( L, wired_repl );
	lua_pushstring( L, text );
	lua_pushboolean( L, interactive );
	if ( lua_pcall( L, 2, 1, 0 ) ) {
		const char *err = lua_tostring( L, -1 );
		COM_ERROR( LOG_CH(ch_scripting), "Lua error: %s\n", err ? err : "unknown" );
		lua_pop( L, 1 );
		return qtrue;
	}
	qboolean complete = !lua_toboolean( L, -1 );
	lua_pop( L, 1 );
	return complete;
}

qboolean WiredScript_TryEval( const char *text ) {
	return wired_eval( text, qfalse );
}

qboolean wired_console_eval( const char *text ) {
	return wired_eval( text, qtrue );
}
