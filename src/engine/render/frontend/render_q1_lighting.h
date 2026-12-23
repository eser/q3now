// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

#pragma once

#include <math.h>

#define WIRED_MODEL_DEFAULT_LIGHT 150.0f

// BSP29 skies have no explicit sun. Match the miptex name case-insensitively.
static inline int wired_q1_sun( const char *name, float direction[3] ) {
	if ( (name[0] != 's' && name[0] != 'S') || (name[1] != 'k' && name[1] != 'K')
			|| (name[2] != 'y' && name[2] != 'Y') || !name[3] || name[4] ) return 0;
	float x, y, z;
	switch ( name[3] ) {
	case '1': x = 0.30f; y = 0.25f; z = 0.92f; break;
	case '3': x = 0.00f; y = 0.35f; z = 0.94f; break;
	case '4': x = -0.35f; y = -0.20f; z = 0.92f; break;
	default: return 0;
	}
	float scale = 1.0f / sqrtf( x*x + y*y + z*z );
	direction[0] = x*scale; direction[1] = y*scale; direction[2] = z*scale;
	return 1;
}
