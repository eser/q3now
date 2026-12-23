// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#include "wired_file_aliases.h"
#include <lua.h>
#include <lauxlib.h>
#include <luajit.h>

LOG_DECLARE_CHANNEL( ch_scripting, "scripting" );

static qboolean WiredScript_AppendFileAliasManifest( lua_State *L, fsMountScopeId_t scope,
	const char *manifestPath, wired_fs_alias_pair_t *pairs,
	size_t *pairCount ) {
	fileHandle_t file = FS_INVALID_HANDLE;
	char *source = NULL;
	int base = lua_gettop( L );
	int length;
	int status;
	int filesIndex;
	qboolean success = qfalse;

	length = wired_fs_manifest_open( scope, manifestPath, &file );
	if ( length < 0 || file == FS_INVALID_HANDLE ) {
		return qtrue;
	}

	source = Z_Malloc( (size_t)length + 1 );
	if ( FS_Read( source, length, file ) != length ) {
		COM_ERROR( LOG_CH(ch_scripting),
			"WiredCore/VFS: short read for %s; previous alias generation retained\n",
			manifestPath );
		goto cleanup;
	}
	source[length] = '\0';
	FS_FCloseFile( file );
	file = FS_INVALID_HANDLE;

	status = luaL_loadbufferx( L, source, (size_t)length, manifestPath, "t" );
	if ( status != 0 ) {
		COM_ERROR( LOG_CH(ch_scripting),
			"WiredCore/VFS: alias manifest compile failed (%s): %s\n",
			manifestPath, lua_tostring( L, -1 ) );
		goto cleanup;
	}
	status = lua_pcall( L, 0, 1, 0 );
	if ( status != 0 ) {
		COM_ERROR( LOG_CH(ch_scripting),
			"WiredCore/VFS: alias manifest execution failed (%s): %s\n",
			manifestPath, lua_tostring( L, -1 ) );
		goto cleanup;
	}
	if ( !lua_istable( L, -1 ) ) {
		COM_ERROR( LOG_CH(ch_scripting),
			"WiredCore/VFS: %s must return a table\n", manifestPath );
		goto cleanup;
	}
	lua_getfield( L, -1, "files" );
	if ( !lua_istable( L, -1 ) ) {
		COM_ERROR( LOG_CH(ch_scripting),
			"WiredCore/VFS: %s must return a table with a files table\n",
			manifestPath );
		goto cleanup;
	}
	filesIndex = lua_gettop( L );
	lua_pushnil( L );
	while ( lua_next( L, filesIndex ) != 0 ) {
		const char *sourcePath;
		const char *targetPath;
		size_t i;
		qboolean duplicate = qfalse;

		if ( lua_type( L, -2 ) != LUA_TSTRING
			|| lua_type( L, -1 ) != LUA_TSTRING ) {
			COM_ERROR( LOG_CH(ch_scripting),
				"WiredCore/VFS: %s files entries must be string qpath pairs\n",
				manifestPath );
			goto cleanup;
		}
		sourcePath = lua_tostring( L, -2 );
		targetPath = lua_tostring( L, -1 );
		if ( strlen( sourcePath ) >= sizeof( pairs[0].source )
			|| strlen( targetPath ) >= sizeof( pairs[0].target ) ) {
			COM_ERROR( LOG_CH(ch_scripting),
				"WiredCore/VFS: alias qpath exceeds %d bytes in %s\n",
				WIRED_FS_ALIAS_PATH_MAX - 1, manifestPath );
			goto cleanup;
		}
		for ( i = 0; i < *pairCount; i++ ) {
			if ( Q_stricmp( pairs[i].source, sourcePath ) ) {
				continue;
			}
			if ( Q_stricmp( pairs[i].target, targetPath ) ) {
				COM_ERROR( LOG_CH(ch_scripting),
					"WiredCore/VFS: conflicting file alias source '%s' in %s\n",
					sourcePath, manifestPath );
				goto cleanup;
			}
			duplicate = qtrue;
			break;
		}
		if ( !duplicate ) {
			if ( *pairCount >= WIRED_FS_ALIAS_MAX_ENTRIES ) {
				COM_ERROR( LOG_CH(ch_scripting),
					"WiredCore/VFS: merged alias manifests exceed %d entries\n",
					WIRED_FS_ALIAS_MAX_ENTRIES );
				goto cleanup;
			}
			Q_strncpyz( pairs[*pairCount].source, sourcePath,
				sizeof( pairs[*pairCount].source ) );
			Q_strncpyz( pairs[*pairCount].target, targetPath,
				sizeof( pairs[*pairCount].target ) );
			( *pairCount )++;
		}
		lua_pop( L, 1 );
	}
	success = qtrue;

cleanup:
	if ( file != FS_INVALID_HANDLE ) {
		FS_FCloseFile( file );
	}
	if ( source ) {
		Z_Free( source );
	}
	lua_settop( L, base );
	return success;
}

static void wired_alias_limit( lua_State *L, lua_Debug *ar ) {
	(void)ar;
	luaL_error( L, "application alias manifest instruction limit" );
}

qboolean wired_read_isolated_aliases( fsMountScopeId_t scope, wired_fs_alias_pair_t *pairs, size_t *count ) {
	// A private manifest only describes data. Give it no system bindings.
	lua_State *L = luaL_newstate();
	if ( !L ) return qfalse;
	luaJIT_setmode( L, 0, LUAJIT_MODE_ENGINE | LUAJIT_MODE_OFF );
	lua_sethook( L, wired_alias_limit, LUA_MASKCOUNT, 100000 );
	qboolean ok = WiredScript_AppendFileAliasManifest( L, scope, "fs-aliases.lua", pairs, count );
	lua_close( L );
	return ok;
}

qboolean wired_install_file_aliases( lua_State *L ) {
	char error[256];
	size_t pairCount = 0;
	wired_fs_alias_pair_t *pairs = Z_Malloc( sizeof( *pairs ) * WIRED_FS_ALIAS_MAX_ENTRIES );
	qboolean success = L
		? WiredScript_AppendFileAliasManifest( L, FS_MOUNT_SCOPE_GLOBAL, "fs-aliases.lua", pairs, &pairCount )
		: wired_read_isolated_aliases( FS_MOUNT_SCOPE_GLOBAL, pairs, &pairCount );

	if ( success && !FS_InstallFileAliases( pairs, pairCount, error, sizeof( error ) ) ) {
		COM_ERROR( LOG_CH(ch_scripting),
			"WiredCore/VFS: alias catalog rejected (%s); previous generation retained\n",
			error[0] ? error : "unknown validation failure" );
		success = qfalse;
	}
	if ( success ) {
		Com_Log( SEV_INFO, LOG_CH(ch_scripting),
			"WiredCore/VFS: published alias generation %u with %zu exact mapping(s)\n",
			FS_FileAliasGeneration(), pairCount );
	}
	Z_Free( pairs );
	return success;
}
