// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/* Compile the same trusted Lua tables as the native client. Only the used
 * prefix of each POD profile is emitted. Resource IDs belong to the running
 * client, so emit relocations instead of copying host handles. */
#include "../src/engine/qcommon/wired/core/scripting/wired_fx_authoring.h"
#include <lauxlib.h>
#include "../src/engine/qcommon/wired/core/vfs/fs_alias.h"
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static wiredFxProfile_t profile;
static FILE *output;

static uint32_t wired_emit_resource( wiredFxResourceType_t kind, const char *name,
		void *context, const uint32_t *field ) {
	const size_t offset = (const unsigned char *)field - (const unsigned char *)&profile;
	(void)context;
	if ( offset > sizeof( profile ) - sizeof( *field ) || !*name ) exit( 1 );
	fprintf( output, "{%zu,%u,\"", offset, (unsigned)kind );
	for ( const unsigned char *p = (const unsigned char *)name; *p; ++p )
		fprintf( output, "\\%03o", *p );
	fprintf( output, "\"},\n" );
	return 0;
}

static void wired_load_table( lua_State *L, const char *path ) {
	if ( !path || strncmp( path, "scripts/effects/", 16 ) || strstr( path, ".." )
			|| luaL_loadfile( L, path ) || lua_pcall( L, 0, 1, 0 ) || !lua_istable( L, -1 ) ) {
		fprintf( stderr, "Invalid effect table %s\n", path ? path : "(missing)" );
		exit( 1 );
	}
}

static int wired_compare_alias( const void *a, const void *b ) {
	return strcmp( ((const wired_fs_alias_pair_t *)a)->source, ((const wired_fs_alias_pair_t *)b)->source );
}

static int wired_compile_aliases( lua_State *L, const char *file ) {
	static wired_fs_alias_pair_t pairs[WIRED_FS_ALIAS_MAX_ENTRIES];
	size_t count = 0;
	lua_settop( L, 0 );
	if ( luaL_loadfile( L, "fs-aliases.lua" ) || lua_pcall( L, 0, 1, 0 ) || !lua_istable( L, 1 ) ) return 1;
	lua_getfield( L, 1, "files" );
	if ( !lua_istable( L, 2 ) ) return 1;
	lua_pushnil( L );
	while ( lua_next( L, 2 ) ) {
		if ( count == WIRED_FS_ALIAS_MAX_ENTRIES ) return 1;
		for ( int i = 0; i < 2; ++i ) {
			size_t n;
			if ( lua_type( L, 3+i ) != LUA_TSTRING ) return 1;
			const char *path = lua_tolstring( L, 3+i, &n );
			if ( !n || n >= WIRED_FS_ALIAS_PATH_MAX || strlen( path ) != n ) return 1;
			memcpy( i ? pairs[count].target : pairs[count].source, path, n+1 );
		}
		++count;
		lua_pop( L, 1 );
	}
	qsort( pairs, count, sizeof( pairs[0] ), wired_compare_alias );
	FILE *aliases = fopen( file, "w" );
	if ( !aliases ) return 1;
	for ( size_t i = 0; i < count; ++i ) {
		fprintf( aliases, "{" );
		for ( int j = 0; j < 2; ++j ) {
			const char *path = j ? pairs[i].target : pairs[i].source;
			fprintf( aliases, "\"" );
			for ( ; *path; ++path ) fprintf( aliases, "\\%03o", (unsigned char)*path );
			fprintf( aliases, "\"," );
		}
		fprintf( aliases, "},\n" );
	}
	return fclose( aliases ) != 0;
}

int main( int argc, char **argv ) {
	const wiredFxAuthoringResolver_t resolver = { wired_emit_resource, NULL };
	lua_State *L = luaL_newstate();
	const uint32_t endian = 1;
	if ( argc != 3 || !L || *(const byte *)&endian != 1 || !( output = fopen( argv[1], "w" ) ) ) return 1;
	wired_load_table( L, "scripts/effects/manifest.lua" );
	const int count = (int)lua_objlen( L, 1 );
	if ( !count ) return 1;
	fprintf( output, "_Static_assert(sizeof(wiredFxProfile_t)==%zu && offsetof(wiredFxProfile_t,actions)==%zu && sizeof(wiredFxAction_t)==%zu, \"WiredFX ABI mismatch\");\n",
		sizeof( profile ), offsetof( wiredFxProfile_t, actions ), sizeof( wiredFxAction_t ) );
	for ( int i = 1; i <= count; ++i ) {
		char error[192] = {0};
		lua_rawgeti( L, 1, i );
		lua_getfield( L, 2, "handle" );
		const int handle = lua_tointeger( L, -1 );
		if ( handle <= 0 ) return 1;
		lua_getfield( L, 2, "path" );
		const char *path = lua_tostring( L, -1 );
		wired_load_table( L, path );
		fprintf( output, "static const wiredFxLink_t links%d[]={\n", i );
		if ( !WiredFxAuthoring_ReadProfile( &profile, L, -1, &resolver, error, sizeof( error ) ) ) {
			fprintf( stderr, "%s: %s\n", path, error );
			return 1;
		}
		fprintf( output, "{0,0,NULL}};\nstatic const byte data%d[]={", i );
		const size_t bytes = offsetof( wiredFxProfile_t, actions ) + profile.actionCount * sizeof( wiredFxAction_t );
		for ( size_t j = 0; j < bytes; ++j )
			fprintf( output, "%s%u,", j % 32 ? "" : "\n", ((const byte *)&profile)[j] );
		fprintf( output, "};\nwired_load_fx_profile(%d,data%d,sizeof(data%d),links%d);\n", handle, i, i, i );
		lua_settop( L, 1 );
	}
	int failed = fclose( output ) != 0 || wired_compile_aliases( L, argv[2] );
	lua_close( L );
	return failed;
}
