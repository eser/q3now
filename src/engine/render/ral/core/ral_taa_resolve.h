// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors
#pragma once

#include <stdint.h>

#define WIRED_TAA_DEPTH_ABSOLUTE 0.125f
#define WIRED_TAA_DEPTH_RELATIVE 0.02f
#define WIRED_TAA_HISTORY_WEIGHT 0.875f
// Variance clipping, velocity dilation and spatial fallback. Upper bytes encode the flash mask.
#define WIRED_TAA_QUALITY_FLAGS 7u

// temporal_resolve.comp uses 52 bytes of push constants. The translated
// shaders require the same fields with an 8-byte aligned uniform size.
typedef struct {
	uint32_t extent[2];
	float currentEffectiveJitterUv[2], previousEffectiveJitterUv[2];
	float zNear, zFar;
	float depthThresholdAbsolute, depthThresholdRelative;
	float historyWeight;
	uint32_t historyReadIndex, qualityFlags;
} wiredTaaResolve_t;

typedef struct {
	wiredTaaResolve_t params;
	uint32_t pad;
} wiredTaaUniform_t;

// Supply jitter in the image's UV convention and the projection's actual
// depth range. Both depend on the backend's projection and depth encoding.
static inline wiredTaaResolve_t wired_taa_resolve_params(
		uint32_t width, uint32_t height, const float current[2], const float previous[2],
		float zNear, float zFar, uint32_t readIndex, uint32_t flags ) {
	const wiredTaaResolve_t params = {
		{ width, height }, { current[0], current[1] }, { previous[0], previous[1] },
		zNear, zFar, WIRED_TAA_DEPTH_ABSOLUTE, WIRED_TAA_DEPTH_RELATIVE,
		WIRED_TAA_HISTORY_WEIGHT, readIndex, flags
	};
	return params;
}
