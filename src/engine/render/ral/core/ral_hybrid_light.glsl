// SPDX-License-Identifier: GPL-3.0-or-later
// SPDX-FileCopyrightText: 2024-present Wired Engine contributors

// Shared by the native Metal and translated RAL lighting paths. A negative
// endpoint.w tags a spot; the same three vec4s still hold points and tubes.
#ifdef __METAL_VERSION__
#define WIRED_F3 float3
#define WIRED_F2 float2
#else
#define WIRED_F3 vec3
#define WIRED_F2 vec2
#endif

// Resolve visibility after PCF. A solid silhouette inside glass stays
// opaque and multiple shell surfaces attenuate direct light only once.
float wired_point_transmission(float solid, float shell) {
    return solid * (0.65 + 0.35 * shell);
}

// Returns direct and diffuse spill weights. The angular mask affects only the
// spot lobe. Keep the spherical fill continuous behind and beside the source.
WIRED_F2 wired_hybrid_light(float tag, WIRED_F3 axis, WIRED_F3 toLight, float distance2) {
    uint bits = uint(-tag) - 1u;
    float inner = float(bits & 63u) / 63.0;
    float outer = float((bits >> 6u) & 63u) / 63.0;
    float fill = float((bits >> 12u) & 15u) / 15.0;
    uint curve = (bits >> 16u) & 3u;
    uint cookie = (bits >> 18u) & 3u;
    float bounce = float((bits >> 20u) & 3u) / 20.0;
    float cosine = dot(-toLight, axis);
    float cone = smoothstep(outer, inner, cosine);
    // Analytic cookies: soft cross, ring or split beam. Build the projector
    // only inside the cone; no texture lookup or descriptor per flash.
    if (cookie != 0u && cone > 0.0) {
        WIRED_F3 up = abs(axis.z) < 0.99 ? WIRED_F3(0,0,1) : WIRED_F3(0,1,0);
        WIRED_F3 right = normalize(cross(up, axis));
        WIRED_F2 uv = WIRED_F2(dot(toLight,right),dot(toLight,cross(axis,right)))
                    / max(cosine,0.05);
        float pattern = cookie == 1u ? min(abs(uv.x),abs(uv.y)) :
            (cookie == 2u ? abs(dot(uv,uv)-0.24) : abs(abs(uv.x)-0.32));
        cone *= 1.0 - 0.35 * smoothstep(0.03,0.32,pattern);
    }
    float edge = max(1.0-distance2,0.0);
    // Legacy, smooth, finite inverse-square and a tighter inverse-square.
    float radial = curve == 0u ? edge : (curve == 1u ? edge*edge :
        edge*edge / (1.0 + (curve == 2u ? 4.0 : 12.0)*distance2));
    return WIRED_F2(radial * mix(fill,1.0,cone), bounce * edge * edge);
}

// Shared forward surface response. Inputs are linear, before fog and exposure.
// The endpoint tag distinguishes points, finite tubes and hybrid cones.
#ifdef __METAL_VERSION__
#define WIRED_F4 float4
#else
#define WIRED_F4 vec4
#endif
// Major-axis perspective depth, face order +X,-X,+Y,-Y,+Z,-Z.
// xy is in face-local texels (centres at half integers). Never pack
// fractional coordinates in the high bits of a flattened buffer address.
WIRED_F4 wired_shadow_texel(WIRED_F3 delta, float slot, float edge) {
    WIRED_F3 a = abs(delta);
    float depth = max(max(a.x,a.y),a.z);
    float face = 0.0;
    WIRED_F2 uv;
    if (a.x >= a.y && a.x >= a.z) {
        face = delta.x < 0.0 ? 1.0 : 0.0;
        uv = delta.yz;
    } else if (a.y >= a.z) {
        face = delta.y < 0.0 ? 3.0 : 2.0;
        uv = delta.zx;
    } else {
        face = delta.z < 0.0 ? 5.0 : 4.0;
        uv = delta.xy;
    }
    uv = clamp(uv * (0.5*edge / max(depth, 0.001)) + 0.5*edge, 0.5, edge-0.5);
    float receiver = 1.0 - 4.0 / max(4.0, depth - max(1.0, depth*0.025));
    return WIRED_F4(uv, slot*6.0 + face, receiver);
}

// Compare before filtering. Match the hardware linear comparison sampler
// on Metal. The four depths are in row-major order.
float wired_point_pcf(WIRED_F4 depths, WIRED_F2 weight, float z) {
    float a = mix(step(z, depths.x), step(z, depths.y), weight.x);
    float b = mix(step(z, depths.z), step(z, depths.w), weight.x);
    return mix(a, b, weight.y);
}

WIRED_F3 wired_iqm_brdf(WIRED_F3 n, WIRED_F3 v, WIRED_F3 l, WIRED_F3 base, WIRED_F3 orm) {
	WIRED_F3 h = (l+v) / sqrt(max(dot(l+v,l+v),1e-10));
	float nl = clamp(dot(n,l),0.0,1.0), nv = max(dot(n,v),0.001), nh = clamp(dot(n,h),0.0,1.0);
	float r = clamp(orm.g,0.08,1.0);
	float a2 = r*r*r*r;
	float d = nh*nh*(a2-1.0)+1.0;
	float k = (r+1.0)*(r+1.0)*0.125;
	WIRED_F3 f0 = mix(WIRED_F3(0.04),base,orm.b);
	WIRED_F3 F = f0 + (1.0-f0)*pow(1.0-clamp(dot(v,h),0.0,1.0),5.0);
	return (1.0-F)*(1.0-orm.b)*base + F*a2/(4.0*d*d*mix(nv,1.0,k)*mix(nl,1.0,k));
}

// A posed irradiance sample represents one side of a diffuse surface.
// The fourth component lets the caller normalize overlapping footprints.
WIRED_F4 wired_model_gi(WIRED_F4 anchor, WIRED_F3 axis, WIRED_F3 irradiance,
        WIRED_F3 position, WIRED_F3 normal) {
    WIRED_F3 delta = position - anchor.xyz;
    float facing = max(dot(axis, normal), 0.0);
    float w = facing / (1.0 + dot(delta, delta) * anchor.w);
    return WIRED_F4(irradiance, 1.0) * (w*w);
}

// Negative occlusion marks a classic material without an ORM map.
WIRED_F3 wired_surface_light(WIRED_F4 source, WIRED_F4 radiance, WIRED_F4 endpoint,
        WIRED_F3 position, WIRED_F3 normal, WIRED_F3 viewDir, WIRED_F3 albedo, WIRED_F3 orm) {
    WIRED_F3 delta = source.xyz - position;
    if (endpoint.w > 0.5) {
        WIRED_F3 segment = endpoint.xyz - source.xyz;
        float len2 = dot(segment, segment);
        if (len2 > 1e-6) delta += segment * clamp(-dot(delta, segment) / len2, 0.0, 1.0);
    }
    float d2 = dot(delta, delta);
    float fraction = d2 * radiance.w;
    if (fraction >= 1.0 || d2 <= 1e-10) return WIRED_F3(0.0);
    WIRED_F3 dir = normalize(delta);
    WIRED_F2 weights = WIRED_F2(1.0 - fraction, 0.0);
    if (endpoint.w < 0.0)
        weights = wired_hybrid_light(endpoint.w, endpoint.xyz, dir, fraction);
    if (orm.x >= 0.0)
        return radiance.rgb * (wired_iqm_brdf(normal, viewDir, dir, albedo, orm)
            * max(dot(normal, dir), 0.0) * weights.x + albedo * weights.y);
    WIRED_F3 halfDir = dir + viewDir;
    float spec = max(dot(normal, halfDir) / sqrt(max(dot(halfDir,halfDir),1e-10)), 0.0);
    float diffuse = max(dot(normal, dir), 0.0);
#if defined(__METAL_VERSION__) && defined(WIRED_METAL_POWER_PROBE)
    // Fixed exponent on non-negative classic specular. Keep all taps and FP32.
    float s2 = spec * spec;
    float s4 = s2 * s2;
    return albedo * radiance.rgb * ((diffuse + 0.2 * ((s4 * s4) * s2)) * weights.x + weights.y);
#else
    return albedo * radiance.rgb * ((diffuse + 0.2 * pow(spec,10.0)) * weights.x + weights.y);
#endif
}
#undef WIRED_F4
#undef WIRED_F3
#undef WIRED_F2
