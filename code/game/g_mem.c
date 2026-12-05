// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
//
//
// g_mem.c
//


#include "g_local.h"
LOG_DECLARE_CHANNEL( ch_game, "game" );


#define POOLSIZE	(6 * 1024 * 1024)	// 128 clients: 128 x bot_state_t (16 KB) + gclient_t array + spawn strings (was 256 KB, enough for ~14 bots)

static char		memoryPool[POOLSIZE];
static int		allocPoint;

void *G_Alloc( int size ) {
	char	*p;

	if ( g_debugAlloc.integer ) {
		Com_Log( SEV_INFO, LOG_CH(ch_game), "G_Alloc of %i bytes (%i left)\n", size, POOLSIZE - allocPoint - ( ( size + 31 ) & ~31 ) );
	}

	if ( allocPoint + size > POOLSIZE ) {
	  Com_Terminate( TERM_CLIENT_DROP, "G_Alloc: failed on allocation of %i bytes", size );
		return NULL;
	}

	p = &memoryPool[allocPoint];

	allocPoint += ( size + 31 ) & ~31;

	/* Hand out zeroed memory.  Quake 3 reloaded the game VM on every map change, so
	   the pool was always fresh (static, zero) and callers rely on that; here the VM
	   is reused and G_InitMemory only rewinds allocPoint, so a block holds whatever
	   the previous level left at the same offset.  Measured on a map change
	   (e1m1 -> e1m1 with a bot): BotAISetupClient's new bot_state_t landed on the
	   old one, read inuse=1, refused ("client 1 already setup") and the bot was
	   dropped, then its disconnect freed stale botlib handles. */
	memset( p, 0, size );

	return p;
}

void G_InitMemory( void ) {
	allocPoint = 0;
}

void Svcmd_GameMem_f( void ) {
	Com_Log( SEV_INFO, LOG_CH(ch_game), "Game memory status: %i out of %i bytes allocated\n", allocPoint, POOLSIZE );
}
