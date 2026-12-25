enable wgpu_binding_array;

struct UBO {
    eyePos: vec4<f32>,
    lightPos: vec4<f32>,
    lightColor: vec4<f32>,
    lightVector: vec4<f32>,
    fogDistanceVector: vec4<f32>,
    fogDepthVector: vec4<f32>,
    fogEyeT: vec4<f32>,
    fogColor: vec4<f32>,
    _pad_to_fog_light: array<vec4<f32>, 18>,
    fogLamp: vec4<f32>,
    fogRgb: vec4<f32>,
    fogMaskA: vec4<f32>,
    fogMaskB: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 4>,
    packed_indices: array<vec4<u32>, 3>,
    worldLightParams: vec4<f32>,
    advancedFogColorDensity: vec4<f32>,
    advancedFogTypeFarEnabled: vec4<f32>,
    emissionRadiance: vec4<f32>,
    materialBaseColor: vec4<f32>,
    materialFactors: vec4<f32>,
}

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(0) override alpha_test_func: i32 = 0i;
override override_type_6_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_6_1: bool = (alpha_test_func == 2i);
override override_type_6_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_6_3: bool = (alpha_test_func == 1i);
override override_type_6_4: bool = (alpha_test_func == 2i);
override override_type_6_5: bool = (alpha_test_func == 3i);
override override_type_6_6: bool = (lightmap_slot != 0i);
override override_type_6_7: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_8: bool = (discard_mode == 1i);
override override_type_6_9: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> modelPosition_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e98 = (*sceneColor)[0u];
    let _e100 = (*sceneColor)[1u];
    let _e102 = (*sceneColor)[2u];
    let _e107 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e98, max(_e100, _e102)), 0f, 1f), 0f, 0f, clamp(_e107, 0f, 1f));
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_6_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e100 = (*alpha);
        let _e103 = span;
        return clamp((abs((_e100 - alpha_test_value)) / _e103), 0f, 1f);
    } else {
        if override_type_6_1 {
            let _e106 = (*alpha);
            return clamp(((alpha_test_value - _e106) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_6_2 {
                let _e111 = (*alpha);
                return clamp(((_e111 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e98 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e98 + 0.5f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e105 = fogType;
    let _e108 = fogType;
    return (((_e103 > 0.5f) && (_e105 >= 1i)) && (_e108 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e98 = wired_advanced_fog_enabled_u0028_();
    if !(_e98) {
        return 0f;
    }
    let _e101 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e101, 0.000001f));
    let _e106 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e106 + 0.5f));
    let _e109 = fogType_1;
    if (_e109 == 1i) {
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e113 <= 0f) {
            return 0f;
        }
        let _e115 = viewDepth;
        let _e118 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e115 / _e118), 0f, 1f);
    }
    let _e123 = unnamed.advancedFogColorDensity[3u];
    let _e125 = viewDepth;
    opticalDepth = (max(_e123, 0f) * _e125);
    let _e127 = fogType_1;
    if (_e127 == 2i) {
        let _e129 = opticalDepth;
        return clamp((1f - exp(-(_e129))), 0f, 1f);
    }
    let _e134 = opticalDepth;
    let _e135 = opticalDepth;
    return clamp((1f - exp(-((_e134 * _e135)))), 0f, 1f);
}

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e108 = (*hist)[1u];
    let _e109 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e108 * _e109) - 1f))));
    let _e116 = (*hist)[0u];
    raw = clamp(_e116, 0f, 1f);
    let _e118 = raw;
    let _e119 = raw;
    let _e123 = confidence;
    v = mix(1f, (_e118 * (0.35f + (0.65f * _e119))), _e123);
    let _e125 = (*tint);
    c = clamp(_e125, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e127 = c;
    let _e130 = v;
    let _e132 = c;
    let _e136 = v;
    let _e138 = c;
    let _e142 = v;
    bounce = (((((((((_e127 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e130) - (_e132 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e136) + (_e138 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e142);
    let _e144 = (*baked);
    light = dot(_e144, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e146 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e146)));
    let _e150 = weight;
    let _e152 = v;
    let _e154 = v;
    gain = (1f - (((0.72f * _e150) * _e152) * (1f - _e154)));
    let _e158 = gain;
    let _e159 = bounce;
    let _e160 = v;
    let _e163 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e159, vec3(_e160), vec3<f32>(1f, 1f, 1f)), vec3(_e163)) * _e158);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e103 = (*position);
    let _e104 = (*anchor);
    delta = (_e103 - _e104.xyz);
    let _e107 = (*axis);
    let _e108 = (*normal);
    facing = max(dot(_e107, _e108), 0f);
    let _e111 = facing;
    let _e112 = delta;
    let _e113 = delta;
    let _e116 = (*anchor)[3u];
    w = (_e111 / (1f + (dot(_e112, _e113) * _e116)));
    let _e120 = (*irradiance);
    let _e125 = w;
    let _e126 = w;
    return (vec4<f32>(_e120.x, _e120.y, _e120.z, 1f) * (_e125 * _e126));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e98 = (*rgb);
    let _e101 = unnamed.worldLightParams[0u];
    boosted = (_e98 * _e101);
    let _e104 = boosted[0u];
    let _e106 = boosted[1u];
    let _e108 = boosted[2u];
    peak = max(_e104, max(_e106, _e108));
    let _e111 = peak;
    if (_e111 > 1f) {
        let _e113 = peak;
        let _e114 = boosted;
        boosted = (_e114 / vec3(_e113));
    }
    let _e117 = boosted;
    return _e117;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e99 = (*c_1);
    (*c_1) = max(_e99, vec3<f32>(0f, 0f, 0f));
    let _e101 = (*c_1);
    cutoff = (_e101 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e103 = (*c_1);
    lo = (_e103 / vec3(12.92f));
    let _e106 = (*c_1);
    hi = pow(((_e106 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e111 = hi;
    let _e112 = lo;
    let _e113 = cutoff;
    return mix(_e111, _e112, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e113));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e111 = (*role);
    let _e113 = (*role);
    let _e118 = unnamed.packed_indices[(_e111 / 4u)][(_e113 % 4u)];
    let _e123 = (*uv);
    let _e124 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e118 >> bitcast<u32>(12i)) & 255u)], _e123);
    c_2 = _e124;
    let _e125 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e125))) == 0i) {
        let _e130 = c_2;
        param = _e130.xyz;
        let _e132 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = (*slot);
    if (lightmap_slot == (_e139 + 1i)) {
        let _e142 = c_2;
        param_1 = _e142.xyz;
        let _e144 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e144.x;
        c_2[1u] = _e144.y;
        c_2[2u] = _e144.z;
    }
    let _e151 = c_2;
    return _e151;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_3: u32;
    var param_4: vec2<f32>;
    var param_5: i32;
    var color0_: vec4<f32>;
    var basis: mat3x3<f32>;
    var position_1: vec3<f32>;
    var n: vec3<f32>;
    var gi: vec4<f32>;
    var i: i32;
    var param_6: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: f32;
    var fogAmount: f32;
    var param_15: f32;
    var param_16: f32;
    var param_17: vec4<f32>;
    var phi_668_: bool;
    var phi_742_: bool;

    let _e126 = frag_color0In_1;
    param_2 = _e126.xyz;
    let _e128 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e130 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e128.x, _e128.y, _e128.z, _e130);
    param_3 = 0u;
    let _e135 = frag_tex_coord0_1;
    param_4 = _e135;
    param_5 = 0i;
    let _e136 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e136;
    let _e137 = sampledColor0_;
    let _e138 = frag_color0_;
    color0_ = (_e137 * _e138);
    let _e142 = unnamed.emissionRadiance[3u];
    if (_e142 == 1f) {
        let _e146 = unnamed._pad_to_fog_light[13i];
        let _e147 = _e146.xyz;
        let _e150 = unnamed._pad_to_fog_light[14i];
        let _e151 = _e150.xyz;
        let _e154 = unnamed._pad_to_fog_light[15i];
        let _e155 = _e154.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e147.x, _e147.y, _e147.z), vec3<f32>(_e151.x, _e151.y, _e151.z), vec3<f32>(_e155.x, _e155.y, _e155.z));
        let _e169 = basis;
        let _e170 = modelPosition_1;
        position_1 = (_e169 * _e170);
        let _e172 = position_1;
        let _e173 = dpdx(_e172);
        let _e174 = position_1;
        let _e175 = dpdy(_e174);
        n = cross(_e173, _e175);
        let _e177 = n;
        let _e178 = n;
        let _e182 = n;
        n = (_e182 * inverseSqrt(max(dot(_e177, _e178), 0.00000000000000000001f)));
        let _e184 = n;
        let _e187 = unnamed._pad_to_fog_light[16i];
        let _e189 = position_1;
        if (dot(_e184, (_e187.xyz - _e189)) < 0f) {
            let _e193 = n;
            n = -(_e193);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i = 1i;
        loop {
            let _e195 = i;
            if (_e195 < 13i) {
                let _e197 = i;
                let _e201 = unnamed._pad_to_fog_light[_e197][3u];
                if (_e201 <= 0f) {
                    break;
                }
                let _e203 = i;
                let _e204 = i;
                let _e206 = i;
                let _e210 = unnamed._pad_to_fog_light[_e203];
                param_6 = _e210;
                let _e213 = unnamed._pad_to_fog_light[(_e204 + 1i)];
                param_7 = _e213.xyz;
                let _e217 = unnamed._pad_to_fog_light[(_e206 + 2i)];
                param_8 = _e217.xyz;
                let _e219 = position_1;
                param_9 = _e219;
                let _e220 = n;
                param_10 = _e220;
                let _e221 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_6), (&param_7), (&param_8), (&param_9), (&param_10));
                let _e222 = gi;
                gi = (_e222 + _e221);
                continue;
            } else {
                break;
            }
            continuing {
                let _e224 = i;
                i = (_e224 + 3i);
            }
        }
        let _e226 = sampledColor0_;
        let _e228 = gi;
        let _e232 = gi[3u];
        let _e236 = color0_;
        let _e238 = (_e236.xyz + ((_e226.xyz * _e228.xyz) / vec3(max(1f, _e232))));
        color0_[0u] = _e238.x;
        color0_[1u] = _e238.y;
        color0_[2u] = _e238.z;
    }
    let _e245 = color0_;
    base = _e245;
    if override_type_6_3 {
        let _e247 = color0_[3u];
        if (_e247 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e250 = color0_[3u];
            if (_e250 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e253 = color0_[3u];
                if (_e253 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e255 = color0_;
    base = _e255;
    phi_668_ = override_type_6_6;
    if override_type_6_6 {
        let _e257 = unnamed.worldLightParams;
        phi_668_ = any((_e257.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e262 = phi_668_;
    if _e262 {
        let _e265 = unnamed.worldLightParams[1u];
        wetness = clamp(_e265, 0f, 1f);
        let _e269 = unnamed.worldLightParams[2u];
        frost = clamp(_e269, 0f, 1f);
        let _e271 = base;
        luminance = dot(_e271.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e274 = wetness;
        let _e276 = base;
        let _e278 = (_e276.xyz * mix(1f, 0.82f, _e274));
        base[0u] = _e278.x;
        base[1u] = _e278.y;
        base[2u] = _e278.z;
        let _e285 = base;
        let _e287 = luminance;
        let _e289 = luminance;
        let _e291 = luminance;
        let _e293 = frost;
        let _e296 = mix(_e285.xyz, vec3<f32>((_e287 * 0.88f), (_e289 * 0.94f), _e291), vec3((_e293 * 0.55f)));
        base[0u] = _e296.x;
        base[1u] = _e296.y;
        base[2u] = _e296.z;
    }
    let _e305 = unnamed.materialFactors[0u];
    if (_e305 >= 0f) {
        let _e308 = unnamed.materialBaseColor;
        let _e309 = base;
        base = (_e309 * _e308);
    }
    let _e314 = unnamed.packed_indices[2i][3u];
    let _e316 = ((_e314 != 0u) && override_type_6_7);
    phi_742_ = _e316;
    if _e316 {
        let _e317 = textureDimensions(gtaoMap, 0i);
        phi_742_ = (vec2<i32>(_e317).x > 8i);
    }
    let _e322 = phi_742_;
    if _e322 {
        let _e323 = sampledColor0_;
        tint_1 = _e323.xyz;
        let _e325 = sampledColor0_;
        baked_1 = _e325.xyz;
        let _e327 = gl_FragCoord_1;
        let _e330 = textureLoad(gtaoMap, vec2<i32>(_e327.xy), 0i);
        let _e331 = tint_1;
        param_11 = _e331;
        let _e332 = baked_1;
        param_12 = _e332;
        param_13 = _e330.xy;
        let _e335 = gl_FragCoord_1[3u];
        param_14 = _e335;
        let _e336 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_11), (&param_12), (&param_13), (&param_14));
        let _e337 = base;
        let _e339 = (_e337.xyz * _e336);
        base[0u] = _e339.x;
        base[1u] = _e339.y;
        base[2u] = _e339.z;
    }
    let _e346 = color0_;
    let _e349 = unnamed.emissionRadiance;
    let _e352 = base;
    let _e354 = (_e352.xyz + (_e346.xyz * _e349.xyz));
    base[0u] = _e354.x;
    base[1u] = _e354.y;
    base[2u] = _e354.z;
    let _e361 = wired_advanced_fog_enabled_u0028_();
    if _e361 {
        let _e362 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e362;
        let _e363 = base;
        let _e366 = unnamed.advancedFogColorDensity;
        let _e368 = fogAmount;
        let _e370 = mix(_e363.xyz, _e366.xyz, vec3(_e368));
        base[0u] = _e370.x;
        base[1u] = _e370.y;
        base[2u] = _e370.z;
    }
    if override_type_6_8 {
        let _e378 = base[3u];
        if (_e378 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e380 = base;
            let _e382 = base;
            if (dot(_e380.xyz, _e382.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e386 = base;
    out_color = _e386;
    let _e388 = color0_[3u];
    param_15 = _e388;
    let _e389 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_15));
    param_16 = _e389;
    let _e390 = base;
    param_17 = _e390;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
