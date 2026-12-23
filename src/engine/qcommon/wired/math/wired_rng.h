// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

/*
===========================================================================
wired_rng.h -- explicit-state random streams for the game simulation

Every draw names the stream it comes from (wired_rng_t), so one system's
draws do not shift another's sequence, and a stream is reseeded wherever its
owner starts (a level, a bot brain).

Stage 1 (this file as first committed): the API only.  Every stream is still
backed by the C library's rand(), exactly as the Quake 3 random()/crandom()
macros were, so routing a call site through it changes no result.  The
generator, the seeding and the stream separation come in a following change.
===========================================================================
*/

#ifndef WIRED_RNG_H
#define WIRED_RNG_H

#include <stdint.h>
#include <stdlib.h>

typedef struct wired_rng_s {
	uint64_t	state;
	uint64_t	inc;
} wired_rng_t;

/* Seed the backing generator (stage 1: the C library's srand). */
static inline void wired_rng_seed_libc( unsigned seed ) {
	srand( seed );
}

/* Raw draw, the range of the C library's rand() (0..RAND_MAX). */
static inline int wired_rng_int( wired_rng_t *rng ) {
	(void)rng;
	return rand();
}

/* Same value as Quake 3's random(): ((rand() & 0x7fff) / (float)0x7fff). */
static inline float wired_rng_float01( wired_rng_t *rng ) {
	return ( wired_rng_int( rng ) & 0x7fff ) / ( (float)0x7fff );
}

/* Same value and type as Quake 3's crandom(): 2.0 * (random() - 0.5) is a
   double, and callers' arithmetic (crandom() * 10.0f) is done in double. */
static inline double wired_rng_crandom( wired_rng_t *rng ) {
	return 2.0 * ( wired_rng_float01( rng ) - 0.5 );
}

#endif /* WIRED_RNG_H */
