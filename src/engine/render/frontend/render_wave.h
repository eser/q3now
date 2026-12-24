// SPDX-License-Identifier: GPL-2.0-or-later
// SPDX-FileCopyrightText: 1999-2005 Id Software, Inc.
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#pragma once

#include <math.h>
#include <stdint.h>

/* Q3 table order, shared by genFunc_t and ralMaterialWaveFunction_t. */
enum { WIRED_WAVE_SIN = 1, WIRED_WAVE_SQUARE, WIRED_WAVE_TRIANGLE,
       WIRED_WAVE_SAW, WIRED_WAVE_INVERSE_SAW };

static inline float wired_wave_sample( int function, unsigned i ) {
	const float epsilon = 1e-6f;
	switch ( function ) {
	case WIRED_WAVE_SIN: return (float)sin( i * (6.28318530717958647692 / 1024.0) + 0.0001f );
	case WIRED_WAVE_SQUARE: return i < 512 ? 1.0f : -1.0f;
	case WIRED_WAVE_TRIANGLE: {
		float t = (i & 255u) ? (i & 255u) / 256.0f : epsilon;
		if ( i & 256u ) t = 1.0f - t;
		return i & 512u ? -t : t;
	}
	case WIRED_WAVE_SAW: return i ? i / 1024.0f : epsilon;
	case WIRED_WAVE_INVERSE_SAW: return 1.0f - (i ? i / 1024.0f : epsilon);
	default: return 0;
	}
}
