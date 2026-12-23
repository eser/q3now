// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Build-time only. Snapshot pointer-free records using the same Lua parser
// as the desktop client. No textures or model bytes enter this catalog.
static void wired_emit_records( FILE *file, const char *array, const char *countName,
		const void *data, size_t stride, int count ) {
	fprintf( file, "_Static_assert(sizeof(%s[0]) == %zu && ARRAY_LEN(%s) >= %d, \"character ABI\");\n",
		array, stride, array, count );
	fprintf( file, "static const byte %sData[] = {", array );
	for ( size_t i = 0; i < stride * count; ++i )
		fprintf( file, "%s%u,", i % 32 ? "" : "\n", ((const byte *)data)[i] );
	fprintf( file, "};\nmemcpy(%s, %sData, sizeof(%sData)); %s = %d;\n",
		array, array, array, countName, count );
}

int main( int argc, char **argv ) {
	const uint32_t endian = 1;
	lua_State *L = luaL_newstate();
	if ( argc < 3 || !L || *(const byte *)&endian != 1 ) return 1;
	// Schema validation uses base, math and string functions. Keep filesystem,
	// package loading and OS access unavailable to content.
	luaopen_base( L );
	luaopen_math( L );
	luaopen_string( L );
	lua_settop( L, 0 );
	lua_pushnil( L );
	lua_setglobal( L, "dofile" );
	lua_pushnil( L );
	lua_setglobal( L, "loadfile" );
	for ( int i = 2; i < argc; ++i ) {
		char name[MAX_QPATH];
		if ( strncmp( argv[i], "characters/", 11 ) ) return 1;
		const char *dir = argv[i] + strlen("characters/");
		const char *slash = strchr( dir, '/' );
		if ( !slash || slash == dir || slash-dir >= MAX_QPATH ) return 1;
		memcpy( name, dir, slash-dir );
		name[slash-dir] = 0;
		if ( !CL_Characters_LoadOne( L, name ) ) return 1;
	}
	lua_close( L );
	FILE *file = fopen( argv[1], "w" );
	if ( !file ) return 1;
	wired_emit_records( file, "s_clCharacters", "s_clCharacterCount",
		s_clCharacters, sizeof(s_clCharacters[0]), s_clCharacterCount );
	wired_emit_records( file, "s_characterSkins", "s_characterSkinCount",
		s_characterSkins, sizeof(s_characterSkins[0]), s_characterSkinCount );
	return ferror( file ) || fclose( file ) != 0;
}
