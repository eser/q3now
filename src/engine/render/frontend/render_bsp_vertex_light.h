// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#pragma once

// Q3 vertex lighting stores one stop of headroom in display-space bytes.
// Restore it before interpolation, scaling all channels by the same factor
// when the brightest would clip. Only touch RGB so light-grid triplets are safe too.
static inline void wired_bsp_vertex_light( const unsigned char *src, unsigned char *dst ) {
	const int rg = src[0] > src[1] ? src[0] : src[1];
	const int peak = rg > src[2] ? rg : src[2];
	for ( int i = 0; i < 3; ++i )
		dst[i] = (unsigned char)( peak > 127 ? src[i] * 255 / peak : src[i] * 2 );
}
