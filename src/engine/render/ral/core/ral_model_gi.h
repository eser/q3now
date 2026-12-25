// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#ifndef WIRED_RAL_MODEL_GI_H
#define WIRED_RAL_MODEL_GI_H

// Four groups of three float4s. Anchor.w is inverse squared support
// radius. A zero terminates the list. All channels are linear.
#define WIRED_MODEL_GI_TAPS 4
typedef struct {
	float anchor[4], normal[4], irradiance[4];
} wiredModelGiTap_t;

typedef struct {
	wiredModelGiTap_t taps[WIRED_MODEL_GI_TAPS];
} wiredModelGi_t;

#endif
