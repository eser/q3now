// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Host-only dependencies for compiling the native Lua loader without the game.
#include <stdio.h>
#include <ctype.h>
#include <stdlib.h>
#include <string.h>

refexport_t re; // Shader handles are resolved at runtime.
#undef Com_Log
#define Com_Log(severity, channel, ...) do { if ((severity) >= SEV_WARN) fprintf(stderr, __VA_ARGS__); } while (0)
#define Com_sprintf snprintf

void Q_strncpyz( char *dst, const char *src, int size ) {
	if ( size <= 0 || strlen( src ) >= (size_t)size ) {
		fprintf( stderr, "Overlong character field: %s\n", src );
		exit( 1 );
	}
	memcpy( dst, src, strlen(src)+1 );
}

char *Q_strlwr( char *text ) {
	for ( char *p = text; *p; ++p ) *p = (char)tolower( (unsigned char)*p );
	return text;
}

int Q_stricmp( const char *a, const char *b ) {
	while ( *a && tolower((unsigned char)*a) == tolower((unsigned char)*b) ) { ++a; ++b; }
	return tolower((unsigned char)*a) - tolower((unsigned char)*b);
}

char *Q_CleanStr( char *text ) {
	char *out = text;
	for ( char *p = text; *p; ++p ) {
		if ( Q_IsColorString(p) ) ++p;
		else if ( (unsigned char)*p >= 32 && (unsigned char)*p < 127 ) *out++ = *p;
	}
	*out = 0;
	return text;
}
