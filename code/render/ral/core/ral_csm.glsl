// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Depth grows away from the light. Only a world hit *between* the model
// and the biased receiver blocks the projection. A roof before the model
// must not erase indoor contact shadows. The nearest world hit can hide
// further floors, so fade distant projections over 80..112 world units.
float wired_csm_factor(float worldDepth, float modelDepth, float receiver, float bias) {
    float z = receiver - bias;
    float world = worldDepth < z ? 0.88 : 1.0;
    if (modelDepth >= z || (worldDepth > modelDepth && worldDepth < z))
        return world;
    float gap = (receiver - modelDepth) * 8192.0;
    return world * (0.48 + 0.52 * smoothstep(80.0, 112.0, gap));
}
