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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(0) override alpha_test_func: i32 = 0i;
override override_type_5_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_5_1: bool = (alpha_test_func == 2i);
override override_type_5_2: bool = (alpha_test_func == 3i);
override override_type_5_3: bool = (lightmap_slot != 0i);
override override_type_5_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_5: bool = (discard_mode == 1i);
override override_type_5_6: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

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

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e89 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e89 + 0.5f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e96 = fogType;
    let _e99 = fogType;
    return (((_e94 > 0.5f) && (_e96 >= 1i)) && (_e99 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e89 = wired_advanced_fog_enabled_u0028_();
    if !(_e89) {
        return 0f;
    }
    let _e92 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e92, 0.000001f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e97 + 0.5f));
    let _e100 = fogType_1;
    if (_e100 == 1i) {
        let _e104 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e104 <= 0f) {
            return 0f;
        }
        let _e106 = viewDepth;
        let _e109 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e106 / _e109), 0f, 1f);
    }
    let _e114 = unnamed.advancedFogColorDensity[3u];
    let _e116 = viewDepth;
    opticalDepth = (max(_e114, 0f) * _e116);
    let _e118 = fogType_1;
    if (_e118 == 2i) {
        let _e120 = opticalDepth;
        return clamp((1f - exp(-(_e120))), 0f, 1f);
    }
    let _e125 = opticalDepth;
    let _e126 = opticalDepth;
    return clamp((1f - exp(-((_e125 * _e126)))), 0f, 1f);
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

    let _e99 = (*hist)[1u];
    let _e100 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e99 * _e100) - 1f))));
    let _e107 = (*hist)[0u];
    raw = clamp(_e107, 0f, 1f);
    let _e109 = raw;
    let _e110 = raw;
    let _e114 = confidence;
    v = mix(1f, (_e109 * (0.35f + (0.65f * _e110))), _e114);
    let _e116 = (*tint);
    c = clamp(_e116, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e118 = c;
    let _e121 = v;
    let _e123 = c;
    let _e127 = v;
    let _e129 = c;
    let _e133 = v;
    bounce = (((((((((_e118 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e121) - (_e123 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e127) + (_e129 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e133);
    let _e135 = (*baked);
    light = dot(_e135, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e137 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e137)));
    let _e141 = weight;
    let _e143 = v;
    let _e145 = v;
    gain = (1f - (((0.72f * _e141) * _e143) * (1f - _e145)));
    let _e149 = gain;
    let _e150 = bounce;
    let _e151 = v;
    let _e154 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e150, vec3(_e151), vec3<f32>(1f, 1f, 1f)), vec3(_e154)) * _e149);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e94 = (*position);
    let _e95 = (*anchor);
    delta = (_e94 - _e95.xyz);
    let _e98 = (*axis);
    let _e99 = (*normal);
    facing = max(dot(_e98, _e99), 0f);
    let _e102 = facing;
    let _e103 = delta;
    let _e104 = delta;
    let _e107 = (*anchor)[3u];
    w = (_e102 / (1f + (dot(_e103, _e104) * _e107)));
    let _e111 = (*irradiance);
    let _e116 = w;
    let _e117 = w;
    return (vec4<f32>(_e111.x, _e111.y, _e111.z, 1f) * (_e116 * _e117));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e89 = (*rgb);
    let _e92 = unnamed.worldLightParams[0u];
    boosted = (_e89 * _e92);
    let _e95 = boosted[0u];
    let _e97 = boosted[1u];
    let _e99 = boosted[2u];
    peak = max(_e95, max(_e97, _e99));
    let _e102 = peak;
    if (_e102 > 1f) {
        let _e104 = peak;
        let _e105 = boosted;
        boosted = (_e105 / vec3(_e104));
    }
    let _e108 = boosted;
    return _e108;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e90 = (*c_1);
    (*c_1) = max(_e90, vec3<f32>(0f, 0f, 0f));
    let _e92 = (*c_1);
    cutoff = (_e92 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e94 = (*c_1);
    lo = (_e94 / vec3(12.92f));
    let _e97 = (*c_1);
    hi = pow(((_e97 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e102 = hi;
    let _e103 = lo;
    let _e104 = cutoff;
    return mix(_e102, _e103, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e104));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e92 = (*role);
    let _e94 = (*role);
    let _e99 = unnamed.packed_indices[(_e92 / 4u)][(_e94 % 4u)];
    let _e102 = (*role);
    let _e104 = (*role);
    let _e109 = unnamed.packed_indices[(_e102 / 4u)][(_e104 % 4u)];
    let _e114 = (*uv);
    let _e115 = textureSample(wired_bindless_images[(_e99 & 4095u)], wired_bindless_samplers[((_e109 >> bitcast<u32>(12i)) & 255u)], _e114);
    c_2 = _e115;
    let _e116 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e116))) == 0i) {
        let _e121 = c_2;
        param = _e121.xyz;
        let _e123 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e123.x;
        c_2[1u] = _e123.y;
        c_2[2u] = _e123.z;
    }
    let _e130 = (*slot);
    if (lightmap_slot == (_e130 + 1i)) {
        let _e133 = c_2;
        param_1 = _e133.xyz;
        let _e135 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e135.x;
        c_2[1u] = _e135.y;
        c_2[2u] = _e135.z;
    }
    let _e142 = c_2;
    return _e142;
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
    var phi_604_: bool;
    var phi_678_: bool;

    let _e114 = frag_color0In_1;
    param_2 = _e114.xyz;
    let _e116 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e118 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e116.x, _e116.y, _e116.z, _e118);
    param_3 = 0u;
    let _e123 = frag_tex_coord0_1;
    param_4 = _e123;
    param_5 = 0i;
    let _e124 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e124;
    let _e125 = sampledColor0_;
    let _e126 = frag_color0_;
    color0_ = (_e125 * _e126);
    let _e130 = unnamed.emissionRadiance[3u];
    if (_e130 == 1f) {
        let _e134 = unnamed._pad_to_fog_light[13i];
        let _e135 = _e134.xyz;
        let _e138 = unnamed._pad_to_fog_light[14i];
        let _e139 = _e138.xyz;
        let _e142 = unnamed._pad_to_fog_light[15i];
        let _e143 = _e142.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e135.x, _e135.y, _e135.z), vec3<f32>(_e139.x, _e139.y, _e139.z), vec3<f32>(_e143.x, _e143.y, _e143.z));
        let _e157 = basis;
        let _e158 = modelPosition_1;
        position_1 = (_e157 * _e158);
        let _e160 = position_1;
        let _e161 = dpdx(_e160);
        let _e162 = position_1;
        let _e163 = dpdy(_e162);
        n = cross(_e161, _e163);
        let _e165 = n;
        let _e166 = n;
        let _e170 = n;
        n = (_e170 * inverseSqrt(max(dot(_e165, _e166), 0.00000000000000000001f)));
        let _e172 = n;
        let _e175 = unnamed._pad_to_fog_light[16i];
        let _e177 = position_1;
        if (dot(_e172, (_e175.xyz - _e177)) < 0f) {
            let _e181 = n;
            n = -(_e181);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i = 1i;
        loop {
            let _e183 = i;
            if (_e183 < 13i) {
                let _e185 = i;
                let _e189 = unnamed._pad_to_fog_light[_e185][3u];
                if (_e189 <= 0f) {
                    break;
                }
                let _e191 = i;
                let _e192 = i;
                let _e194 = i;
                let _e198 = unnamed._pad_to_fog_light[_e191];
                param_6 = _e198;
                let _e201 = unnamed._pad_to_fog_light[(_e192 + 1i)];
                param_7 = _e201.xyz;
                let _e205 = unnamed._pad_to_fog_light[(_e194 + 2i)];
                param_8 = _e205.xyz;
                let _e207 = position_1;
                param_9 = _e207;
                let _e208 = n;
                param_10 = _e208;
                let _e209 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_6), (&param_7), (&param_8), (&param_9), (&param_10));
                let _e210 = gi;
                gi = (_e210 + _e209);
                continue;
            } else {
                break;
            }
            continuing {
                let _e212 = i;
                i = (_e212 + 3i);
            }
        }
        let _e214 = sampledColor0_;
        let _e216 = gi;
        let _e220 = gi[3u];
        let _e224 = color0_;
        let _e226 = (_e224.xyz + ((_e214.xyz * _e216.xyz) / vec3(max(1f, _e220))));
        color0_[0u] = _e226.x;
        color0_[1u] = _e226.y;
        color0_[2u] = _e226.z;
    }
    let _e233 = color0_;
    base = _e233;
    if override_type_5_ {
        let _e235 = color0_[3u];
        if (_e235 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_1 {
            let _e238 = color0_[3u];
            if (_e238 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_2 {
                let _e241 = color0_[3u];
                if (_e241 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e243 = color0_;
    base = _e243;
    phi_604_ = override_type_5_3;
    if override_type_5_3 {
        let _e245 = unnamed.worldLightParams;
        phi_604_ = any((_e245.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e250 = phi_604_;
    if _e250 {
        let _e253 = unnamed.worldLightParams[1u];
        wetness = clamp(_e253, 0f, 1f);
        let _e257 = unnamed.worldLightParams[2u];
        frost = clamp(_e257, 0f, 1f);
        let _e259 = base;
        luminance = dot(_e259.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e262 = wetness;
        let _e264 = base;
        let _e266 = (_e264.xyz * mix(1f, 0.82f, _e262));
        base[0u] = _e266.x;
        base[1u] = _e266.y;
        base[2u] = _e266.z;
        let _e273 = base;
        let _e275 = luminance;
        let _e277 = luminance;
        let _e279 = luminance;
        let _e281 = frost;
        let _e284 = mix(_e273.xyz, vec3<f32>((_e275 * 0.88f), (_e277 * 0.94f), _e279), vec3((_e281 * 0.55f)));
        base[0u] = _e284.x;
        base[1u] = _e284.y;
        base[2u] = _e284.z;
    }
    let _e293 = unnamed.materialFactors[0u];
    if (_e293 >= 0f) {
        let _e296 = unnamed.materialBaseColor;
        let _e297 = base;
        base = (_e297 * _e296);
    }
    let _e302 = unnamed.packed_indices[2i][3u];
    let _e304 = ((_e302 != 0u) && override_type_5_4);
    phi_678_ = _e304;
    if _e304 {
        let _e305 = textureDimensions(gtaoMap, 0i);
        phi_678_ = (vec2<i32>(_e305).x > 8i);
    }
    let _e310 = phi_678_;
    if _e310 {
        let _e311 = sampledColor0_;
        tint_1 = _e311.xyz;
        let _e313 = sampledColor0_;
        baked_1 = _e313.xyz;
        let _e315 = gl_FragCoord_1;
        let _e318 = textureLoad(gtaoMap, vec2<i32>(_e315.xy), 0i);
        let _e319 = tint_1;
        param_11 = _e319;
        let _e320 = baked_1;
        param_12 = _e320;
        param_13 = _e318.xy;
        let _e323 = gl_FragCoord_1[3u];
        param_14 = _e323;
        let _e324 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_11), (&param_12), (&param_13), (&param_14));
        let _e325 = base;
        let _e327 = (_e325.xyz * _e324);
        base[0u] = _e327.x;
        base[1u] = _e327.y;
        base[2u] = _e327.z;
    }
    let _e334 = color0_;
    let _e337 = unnamed.emissionRadiance;
    let _e340 = base;
    let _e342 = (_e340.xyz + (_e334.xyz * _e337.xyz));
    base[0u] = _e342.x;
    base[1u] = _e342.y;
    base[2u] = _e342.z;
    let _e349 = wired_advanced_fog_enabled_u0028_();
    if _e349 {
        let _e350 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e350;
        let _e351 = base;
        let _e354 = unnamed.advancedFogColorDensity;
        let _e356 = fogAmount;
        let _e358 = mix(_e351.xyz, _e354.xyz, vec3(_e356));
        base[0u] = _e358.x;
        base[1u] = _e358.y;
        base[2u] = _e358.z;
    }
    if override_type_5_5 {
        let _e366 = base[3u];
        if (_e366 == 0f) {
            discard;
        }
    } else {
        if override_type_5_6 {
            let _e368 = base;
            let _e370 = base;
            if (dot(_e368.xyz, _e370.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e374 = base;
    out_color = _e374;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    main_1();
    let _e9 = out_color;
    return _e9;
}
