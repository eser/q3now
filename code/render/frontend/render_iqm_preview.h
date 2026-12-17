// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RENDER_IQM_PREVIEW_H
#define WIRED_RENDER_IQM_PREVIEW_H

// A worldless character view has no BSP light grid. Supply one neutral
// sample in the same normalized sRGB units that the IQM shaders consume.
// The key faces the camera from above and stays fixed as the model turns.
static const float wired_preview_ambient = 154.0f / 255.0f;
static const float wired_preview_directed = 101.0f / 255.0f;
static const float wired_preview_direction[3] = { 2.0f / 3.0f, 1.0f / 3.0f, 2.0f / 3.0f };

static inline void wired_iqm_preview_grid( float sh[4][4] ) {
	for ( int c = 0; c < 3; ++c ) {
		sh[0][c] = wired_preview_ambient;
		for ( int axis = 0; axis < 3; ++axis )
			sh[axis + 1][c] = wired_preview_direction[axis] * wired_preview_directed;
	}
}

#endif
