// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RAL_UI_POLICY_H
#define WIRED_RAL_UI_POLICY_H
#include "q_shared.h"

// Unscripted HUD icons shrink to a few pixels. Keep their full-resolution
// base level and generate a filtered pyramid. Distance fields and explicit
// material sampler directives retain their authored base-level policy.
static inline qboolean wired_ui_base_level_only( int distanceField, qboolean noMipMaps ) {
	return distanceField || noMipMaps ? qtrue : qfalse;
}

#endif
