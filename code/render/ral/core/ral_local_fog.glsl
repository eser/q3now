// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Returns transmission and single-scattered radiance relative to the authored tint.
// Eye and ray are world space. Each bound carries one packed irradiance probe.
vec3 wired_fog_stops(vec3 eye, vec3 ray, vec4 lower, vec4 upper, float extinction,
                     vec4 lamp, vec4 maskA, vec4 maskB) {
    vec3 lo = lower.xyz;
    vec3 hi = upper.xyz;
    vec3 inv = mix(vec3(-1.0), vec3(1.0), step(vec3(0.0), ray)) / max(abs(ray), vec3(0.00001));
    vec3 a = (lo - eye) * inv;
    vec3 b = (hi - eye) * inv;
    vec3 nearT = min(a, b);
    vec3 farT = max(a, b);
    float enter = max(0.0, max(nearT.x, max(nearT.y, nearT.z)));
    float leave = min(1.0, min(farT.x, min(farT.y, farT.z)));
    if (leave <= enter) return vec3(1.0, 0.0, 0.0);

    // Six bits each for xyz and energy, exactly representable in a float.
    vec4 scale = vec4(1.0, 64.0, 4096.0, 262144.0);
    vec4 p = floor(vec4(lower.w) / scale);
    vec4 q = floor(vec4(upper.w) / scale);
    p = (p - floor(p / 64.0) * 64.0) / 63.0;
    q = (q - floor(q / 64.0) * 64.0) / 63.0;
    vec3 extent = hi - lo + vec3(0.0, 0.0, 128.0);
    vec3 lightA = lo + p.xyz * extent;
    vec3 lightB = lo + q.xyz * extent;
    float edge = max(0.001, min(28.0, (hi.z - lo.z) * 0.4));
    float distanceToSurface = max(length(ray), 0.0001);
    vec3 direction = ray / distanceToSurface;
    float strideT = (leave - enter) * 0.25;
    float stepStops = distanceToSurface * strideT * extinction;
    float transmission = 1.0;
    float scatter = 0.0;
    float shaft = 0.0;
    vec3 gridLo = max(lo, lamp.xyz - vec3(lamp.w));
    vec3 gridHi = min(hi, lamp.xyz + vec3(lamp.w));
    vec3 gridScale = vec3(8.0, 8.0, 3.0) / max(gridHi - gridLo, vec3(0.001));
    for (int i = 0; i < 4; ++i) {
        vec3 pos = eye + ray * (enter + (float(i) + 0.5) * strideT);
        float height = max(hi.z - pos.z, 0.0);
        // Broad, world-anchored strata. Vary the falloff within the brush,
        // never its collision boundary. No temporal noise or history buffer.
        float fold = sin(dot(pos, vec3(0.023, 0.013, 0.017)));
        float strata = fold * sin(dot(pos, vec3(-0.009, 0.031, 0.012)) + fold);
        float layer = max(0.0, height * (1.0 + 0.32 * strata));
        float density = smoothstep(0.0, edge, layer) *
            (0.78 + 0.42 * min(height / 64.0, 1.0)) * (1.0 + 0.22 * strata);
        float nextT = transmission * exp2(-stepStops * density);
        vec3 da = lightA - pos;
        vec3 db = lightB - pos;
        // Soft finite emitters, forward-biased first-order phase function.
        float fallA = 16384.0 / (16384.0 + dot(da, da));
        float fallB = 16384.0 / (16384.0 + dot(db, db));
        float direct = p.w * fallA * (1.0 + 0.65 * dot(direction, da) * sqrt(fallA) / 128.0)
                     + q.w * fallB * (1.0 + 0.65 * dot(direction, db) * sqrt(fallB) / 128.0);
        float source = 1.0 - 0.12 * max(p.w, q.w) + 1.1 * direct;
        scatter += (transmission - nextT) * source;
        vec3 toLamp = lamp.xyz - pos;
        float d2 = dot(toLamp, toLamp);
        if (lamp.w > 0.0 && d2 < lamp.w * lamp.w) {
            // Trilinear reconstruction of the three BSP visibility slices.
            vec3 uv = clamp((pos - gridLo) * gridScale - vec3(0.5), vec3(0.0), vec3(7.0, 7.0, 2.0));
            vec3 cell = min(floor(uv), vec3(6.0, 6.0, 1.0));
            vec3 w = uv - cell;
            int x = int(cell.x);
            float a0 = x < 4 ? maskA[x & 3] : maskB[x & 3];
            float a1 = x < 3 ? maskA[(x+1) & 3] : maskB[(x+1) & 3];
            vec4 packedBits = vec4(a0, a1, a0, a1) * exp2(-cell.y - 8.0 * cell.z)
                            * vec4(1.0, 1.0, 0.00390625, 0.00390625);
            vec4 bits = floor(packedBits);
            vec4 shifted = floor(bits * 0.5);
            vec4 vis = mix(bits - shifted * 2.0, shifted - floor(shifted * 0.5) * 2.0, w.y);
            vec2 slices = mix(vis.xz, vis.yw, w.x);
            float visibility = mix(slices.x, slices.y, w.z);
            float radial = 1.0 - d2 / (lamp.w * lamp.w);
            float mu = dot(direction, toLamp) / sqrt(d2 + 64.0);
            // Henyey-Greenstein phase, g = 0.45, normalized to isotropic.
            float denom = 1.2025 - 0.9 * mu;
            float phase = 0.7975 / (denom * sqrt(denom));
            shaft += (transmission - nextT) * visibility * radial * radial * phase;
        }
        transmission = nextT;
    }
    return vec3(transmission, scatter, shaft);
}
