// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Scale linear BSP irradiance once, after any style blend. Preserve hue on
// overflow. Authored emission and direct light are added separately.
#ifdef __METAL_VERSION__
#define WIRED_LIGHTMAP_RGB float3
#else
#define WIRED_LIGHTMAP_RGB vec3
#endif
WIRED_LIGHTMAP_RGB wired_boost_legacy_lightmap(WIRED_LIGHTMAP_RGB rgb, float boost) {
    WIRED_LIGHTMAP_RGB boosted = rgb * boost;
    float peak = max(boosted.r, max(boosted.g, boosted.b));
    if (peak > 1.0)
        boosted /= peak;
    return boosted;
}
#undef WIRED_LIGHTMAP_RGB
