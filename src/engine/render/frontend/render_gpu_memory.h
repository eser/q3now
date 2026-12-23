// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_GPU_MEMORY_H
#define WIRED_RENDER_GPU_MEMORY_H

#include "tr_public.h"
#include <string.h>

// Scratch lives only for the synchronous diagnostics query. Identical content
// in distinct allocations counts twice. Aliases of a live texture count once.
typedef struct {
	uintptr_t identities[4096];
} wired_gpu_cache_set_t;

static inline void wired_gpu_cache_add( refGpuMemory_t *out, wired_gpu_cache_set_t *set,
		uintptr_t identity, uint64_t bytes ) {
	if ( !identity ) return;
	size_t index = ( ( identity ^ ( identity >> 8 ) ) * 2654435761u ) & 4095u;
	for ( size_t n = 0; n < 4096u; ++n, index = ( index + 1u ) & 4095u ) {
		if ( set->identities[index] == identity ) return;
		if ( set->identities[index] ) continue;
		set->identities[index] = identity;
		if ( !bytes ) out->unknownResources++;
		else out->sharedTextureBytes += bytes;
		return;
	}
	out->unknownResources++;
}

// Portable product material caches use 2D RGBA8 and a full or partial mip chain.
static inline uint64_t wired_gpu_rgba8_bytes( uint32_t w, uint32_t h, uint32_t levels ) {
	uint64_t bytes = 0;
	for ( ; levels && w && h; --levels ) {
		bytes += (uint64_t)w * h * 4u;
		if ( w == 1 && h == 1 ) break;
		if ( w > 1 ) w >>= 1;
		if ( h > 1 ) h >>= 1;
	}
	return bytes;
}
#endif
