// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_CORE_VPAGE_H
#define WIRED_CORE_VPAGE_H

#include <stdint.h>

// A bank covers up to 32 physical slots. Its owner serializes writes and
// retires pending work before reusing the backing storage. Fixed mappings
// only need the mask. Associative banks also supply one tag per slot.
typedef struct { uint32_t resident; } wired_vpage_bank_t;
typedef struct {
	uint32_t id, variant;
	uint64_t touched;
} wired_vpage_tag_t;

static inline uint32_t wired_vpage_missing( const wired_vpage_bank_t *bank, uint32_t requested ) {
	return requested & ~bank->resident;
}

static inline void wired_vpage_update( wired_vpage_bank_t *bank, uint32_t complete, uint32_t stale ) {
	bank->resident = (bank->resident | complete) & ~stale;
}

static inline int wired_vpage_find( const wired_vpage_bank_t *bank, const wired_vpage_tag_t *tags,
		unsigned count, uint32_t id, uint32_t variant ) {
	for ( unsigned i = 0; i < count && i < 32; ++i )
		if ( (bank->resident & (1u << i)) && tags[i].id == id && tags[i].variant == variant )
			return (int)i;
	return -1;
}

// Use an empty slot first, then the least recently used eligible slot.
// Owners exclude pinned slots from eligible.
static inline int wired_vpage_select( const wired_vpage_bank_t *bank, const wired_vpage_tag_t *tags,
		uint32_t eligible ) {
	int best = -1;
	for ( unsigned i = 0; eligible; ++i, eligible >>= 1 ) {
		if ( !(eligible & 1u) ) continue;
		if ( !(bank->resident & (1u << i)) ) return (int)i;
		if ( best < 0 || tags[i].touched < tags[best].touched ) best = (int)i;
	}
	return best;
}
#endif
