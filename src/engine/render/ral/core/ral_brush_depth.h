// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RAL_BRUSH_DEPTH_H
#define WIRED_RAL_BRUSH_DEPTH_H

// A lowered Q1 lift can rest exactly on the floor. Prefer the world in
// that tie: the baked floor carries the wall shadows at the lower stop.
// Other flush brushes (notably switches) must win against their backing.
static inline float wired_brush_depth_bias( float displacementZ ) {
	return ( displacementZ < 0.0f ? -1.0f : 1.0f ) / 32768.0f;
}
#endif
