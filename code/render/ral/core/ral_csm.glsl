// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Only the static lighting operand receives cascaded shadows. Zero denotes
// a vertex-lit or emissive draw. Direct lights have separate visibility.
bool wired_csm_receiver(int staticLighting) {
    return staticLighting > 0;
}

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

// A thin shell attenuates 35% as much as an opaque caster. Retain the
// stronger shadow at overlaps and never attenuate the world term twice.
float wired_csm_shell(float opaque, float shell, float worldDepth, float receiver, float bias) {
    float world = worldDepth < receiver - bias ? 0.88 : 1.0;
    float filtered = world + (shell - world) * 0.35;
    return opaque < filtered ? opaque : filtered;
}

// Compare before interpolating. Keep the world test at the receiver's
// own texel so neighbouring surfaces do not darken sloped geometry.
// Callers stay inside the cascade's 1% guard band (>=1.28 texels).
float wired_csm_pcf(float worldDepth, float d00, float d10, float d01, float d11,
                    float x, float y, float receiver, float bias) {
    // Both model layers are sparse. When no tap can occlude the receiver,
    // all four comparisons reduce to the same world-only factor.
    float z = receiver - bias;
    // Depth attachments contain finite normalized values. Reduce the four
    // taps before branching so sparse tiles need one receiver comparison.
    if (min(min(d00, d10), min(d01, d11)) >= z)
        return worldDepth < z ? 0.88 : 1.0;
    float a = wired_csm_factor(worldDepth, d00, receiver, bias);
    float b = wired_csm_factor(worldDepth, d10, receiver, bias);
    float c = wired_csm_factor(worldDepth, d01, receiver, bias);
    float d = wired_csm_factor(worldDepth, d11, receiver, bias);
    // Limit the transition to half a texel so a one-texel feature has
    // a fully shaded centre even between neighbouring sample centres.
    x = smoothstep(0.25, 0.75, x);
    y = smoothstep(0.25, 0.75, y);
    float row0 = a + (b - a) * x;
    float row1 = c + (d - c) * x;
    float mean = row0 + (row1 - row0) * y;
    // Recover thin silhouettes using weighted variance. Uniform samples
    // (including distance fade) stay unchanged. The factor range is at
    // most 0.52, so a gain below 1/0.52 cannot overshoot the darkest tap.
    float sq0 = a*a + (b*b - a*a) * x;
    float sq1 = c*c + (d*d - c*c) * x;
    float variance = sq0 + (sq1 - sq0) * y - mean*mean;
    return mean - 1.75 * variance;
}
