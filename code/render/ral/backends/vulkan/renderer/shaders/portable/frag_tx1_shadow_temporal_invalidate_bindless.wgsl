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
    _pad_to_cascadeMVP: array<vec4<f32>, 1>,
    cascadeMVP: array<mat4x4<f32>, 4>,
    cascadeSplits: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 8>,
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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_6_: bool = (lightmap_slot == 1i);
override override_type_6_1: bool = (lightmap_slot == 2i);
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_5: bool = (discard_mode == 1i);
override override_type_6_6: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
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
@group(2) @binding(0)
var shadowMap: texture_2d_array<f32>;
@group(2) @binding(32)
var shadowMap_sampler: sampler;
var<private> shadowData_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e88 = (*sceneColor)[0u];
    let _e90 = (*sceneColor)[1u];
    let _e92 = (*sceneColor)[2u];
    let _e97 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e88, max(_e90, _e92)), 0f, 1f), 0f, 0f, clamp(_e97, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e88 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e88 + 0.5f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e95 = fogType;
    let _e98 = fogType;
    return (((_e93 > 0.5f) && (_e95 >= 1i)) && (_e98 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e88 = wired_advanced_fog_enabled_u0028_();
    if !(_e88) {
        return 0f;
    }
    let _e91 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e91, 0.000001f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e96 + 0.5f));
    let _e99 = fogType_1;
    if (_e99 == 1i) {
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e103 <= 0f) {
            return 0f;
        }
        let _e105 = viewDepth;
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e105 / _e108), 0f, 1f);
    }
    let _e113 = unnamed.advancedFogColorDensity[3u];
    let _e115 = viewDepth;
    opticalDepth = (max(_e113, 0f) * _e115);
    let _e117 = fogType_1;
    if (_e117 == 2i) {
        let _e119 = opticalDepth;
        return clamp((1f - exp(-(_e119))), 0f, 1f);
    }
    let _e124 = opticalDepth;
    let _e125 = opticalDepth;
    return clamp((1f - exp(-((_e124 * _e125)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e92 = (*receiver);
    let _e93 = (*bias);
    z = (_e92 - _e93);
    let _e95 = (*worldDepth);
    let _e96 = z;
    world = select(1f, 0.88f, (_e95 < _e96));
    let _e99 = (*modelDepth);
    let _e100 = z;
    let _e101 = (_e99 >= _e100);
    phi_343_ = _e101;
    if !(_e101) {
        let _e103 = (*worldDepth);
        let _e104 = (*modelDepth);
        let _e106 = (*worldDepth);
        let _e107 = z;
        phi_343_ = ((_e103 > _e104) && (_e106 < _e107));
    }
    let _e111 = phi_343_;
    if _e111 {
        let _e112 = world;
        return _e112;
    }
    let _e113 = (*receiver);
    let _e114 = (*modelDepth);
    gap = ((_e113 - _e114) * 8192f);
    let _e117 = world;
    let _e118 = gap;
    return (_e117 * (0.48f + (0.52f * smoothstep(80f, 112f, _e118))));
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var world_1: f32;
    var model: f32;
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;
    var phi_402_: bool;
    var phi_409_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e97 = c;
        if (_e97 < 3i) {
            let _e99 = c;
            let _e102 = unnamed.cascadeMVP[_e99];
            let _e103 = (*worldPos);
            p = (_e102 * vec4<f32>(_e103.x, _e103.y, _e103.z, 1f)).xyz;
            let _e111 = p[0u];
            let _e114 = p[1u];
            let _e117 = (max(abs(_e111), abs(_e114)) >= 0.99f);
            phi_402_ = _e117;
            if !(_e117) {
                let _e120 = p[2u];
                phi_402_ = (_e120 <= 0f);
            }
            let _e123 = phi_402_;
            phi_409_ = _e123;
            if !(_e123) {
                let _e126 = p[2u];
                phi_409_ = (_e126 >= 1f);
            }
            let _e129 = phi_409_;
            if _e129 {
                continue;
            }
            let _e130 = c;
            (*outCascade) = _e130;
            let _e131 = p;
            let _e136 = vec2<i32>(((_e131.xy * 128f) + vec2(128f)));
            let _e137 = c;
            xy = vec3<i32>(_e136.x, _e136.y, _e137);
            let _e141 = xy;
            let _e147 = textureLoad(shadowMap, vec2<i32>(_e141.x, _e141.y), i32(_e141.z), 0i);
            world_1 = _e147.x;
            let _e149 = xy;
            let _e150 = (_e149 + vec3<i32>(256i, 0i, 0i));
            let _e156 = textureLoad(shadowMap, vec2<i32>(_e150.x, _e150.y), i32(_e150.z), 0i);
            model = _e156.x;
            let _e158 = c;
            let _e159 = c;
            let _e165 = world_1;
            param = _e165;
            let _e166 = model;
            param_1 = _e166;
            let _e168 = p[2u];
            param_2 = _e168;
            param_3 = ((1.5f + (f32((_e158 * _e159)) * 2f)) / 8192f);
            let _e169 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e169;
        } else {
            break;
        }
        continuing {
            let _e170 = c;
            c = (_e170 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e91 = (*rgb);
    let _e92 = shadowData_1;
    param_4 = _e92.xyz;
    let _e95 = shadowData_1[3u];
    param_5 = _e95;
    let _e96 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e97 = param_6;
    ignoredCascade = _e97;
    return (_e91 * _e96);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_6_ {
        let _e90 = (*rgb_1);
        param_7 = _e90;
        let _e91 = frag_tex_coord0_1;
        param_8 = _e91;
        let _e92 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e92;
    }
    if override_type_6_1 {
        let _e93 = (*rgb_1);
        param_9 = _e93;
        let _e94 = frag_tex_coord1_1;
        param_10 = _e94;
        let _e95 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e95;
    }
    let _e96 = (*rgb_1);
    return _e96;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e88 = (*rgb_2);
    let _e91 = unnamed.worldLightParams[0u];
    boosted = (_e88 * _e91);
    let _e94 = boosted[0u];
    let _e96 = boosted[1u];
    let _e98 = boosted[2u];
    peak = max(_e94, max(_e96, _e98));
    let _e101 = peak;
    if (_e101 > 1f) {
        let _e103 = peak;
        let _e104 = boosted;
        boosted = (_e104 / vec3(_e103));
    }
    let _e107 = boosted;
    return _e107;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e89 = (*c_1);
    (*c_1) = max(_e89, vec3<f32>(0f, 0f, 0f));
    let _e91 = (*c_1);
    cutoff = (_e91 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e93 = (*c_1);
    lo = (_e93 / vec3(12.92f));
    let _e96 = (*c_1);
    hi = pow(((_e96 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e101 = hi;
    let _e102 = lo;
    let _e103 = cutoff;
    return mix(_e101, _e102, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e103));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

    let _e91 = (*role);
    let _e93 = (*role);
    let _e98 = unnamed.packed_indices[(_e91 / 4u)][(_e93 % 4u)];
    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e113 = (*uv);
    let _e114 = textureSample(wired_bindless_images[(_e98 & 4095u)], wired_bindless_samplers[((_e108 >> bitcast<u32>(12i)) & 255u)], _e113);
    c_2 = _e114;
    let _e115 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e115))) == 0i) {
        let _e120 = c_2;
        param_11 = _e120.xyz;
        let _e122 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e122.x;
        c_2[1u] = _e122.y;
        c_2[2u] = _e122.z;
    }
    let _e129 = (*slot);
    if (lightmap_slot == (_e129 + 1i)) {
        let _e132 = c_2;
        param_12 = _e132.xyz;
        let _e134 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e134.x;
        c_2[1u] = _e134.y;
        c_2[2u] = _e134.z;
    }
    let _e141 = c_2;
    return _e141;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_13: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var sampledColor1_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_20: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_21: f32;
    var param_22: vec4<f32>;

    let _e107 = frag_color0In_1;
    param_13 = _e107.xyz;
    let _e109 = sRGBToLinear_u0028_vf3_u003b((&param_13));
    let _e111 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e109.x, _e109.y, _e109.z, _e111);
    param_14 = 0u;
    let _e116 = frag_tex_coord0_1;
    param_15 = _e116;
    param_16 = 0i;
    let _e117 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor0_ = _e117;
    param_17 = 1u;
    let _e118 = frag_tex_coord1_1;
    param_18 = _e118;
    param_19 = 1i;
    let _e119 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor1_ = _e119;
    let _e120 = sampledColor0_;
    let _e121 = frag_color0_;
    color0_ = (_e120 * _e121);
    if override_type_6_2 {
        let _e123 = sampledColor1_;
        color1_ = _e123;
        let _e124 = color0_;
        let _e126 = color1_;
        let _e128 = (_e124.xyz + _e126.xyz);
        let _e130 = color0_[3u];
        let _e132 = color1_[3u];
        base = vec4<f32>(_e128.x, _e128.y, _e128.z, (_e130 * _e132));
    } else {
        if override_type_6_3 {
            let _e138 = sampledColor1_;
            let _e139 = frag_color0_;
            color1_1 = (_e138 * _e139);
            let _e141 = color0_;
            let _e143 = color1_1;
            let _e145 = (_e141.xyz + _e143.xyz);
            let _e147 = color0_[3u];
            let _e149 = color1_1[3u];
            base = vec4<f32>(_e145.x, _e145.y, _e145.z, (_e147 * _e149));
        } else {
            let _e155 = sampledColor1_;
            color1_2 = _e155;
            let _e156 = color0_;
            let _e158 = color1_2;
            let _e160 = (_e156.xyz * _e158.xyz);
            base[0u] = _e160.x;
            base[1u] = _e160.y;
            base[2u] = _e160.z;
            let _e168 = color0_[3u];
            let _e170 = color1_2[3u];
            base[3u] = (_e168 * _e170);
        }
    }
    let _e173 = base;
    param_20 = _e173.xyz;
    let _e175 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_20));
    base[0u] = _e175.x;
    base[1u] = _e175.y;
    base[2u] = _e175.z;
    if override_type_6_4 {
        let _e184 = unnamed.worldLightParams[1u];
        wetness = clamp(_e184, 0f, 1f);
        let _e188 = unnamed.worldLightParams[2u];
        frost = clamp(_e188, 0f, 1f);
        let _e190 = base;
        luminance = dot(_e190.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e193 = wetness;
        let _e195 = base;
        let _e197 = (_e195.xyz * mix(1f, 0.82f, _e193));
        base[0u] = _e197.x;
        base[1u] = _e197.y;
        base[2u] = _e197.z;
        let _e204 = base;
        let _e206 = luminance;
        let _e208 = luminance;
        let _e210 = luminance;
        let _e212 = frost;
        let _e215 = mix(_e204.xyz, vec3<f32>((_e206 * 0.88f), (_e208 * 0.94f), _e210), vec3((_e212 * 0.55f)));
        base[0u] = _e215.x;
        base[1u] = _e215.y;
        base[2u] = _e215.z;
    }
    let _e224 = unnamed.materialFactors[0u];
    if (_e224 >= 0f) {
        let _e227 = unnamed.materialBaseColor;
        let _e228 = base;
        base = (_e228 * _e227);
    }
    let _e230 = color0_;
    let _e233 = unnamed.emissionRadiance;
    let _e236 = base;
    let _e238 = (_e236.xyz + (_e230.xyz * _e233.xyz));
    base[0u] = _e238.x;
    base[1u] = _e238.y;
    base[2u] = _e238.z;
    let _e245 = wired_advanced_fog_enabled_u0028_();
    if _e245 {
        let _e246 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e246;
        let _e247 = base;
        let _e250 = unnamed.advancedFogColorDensity;
        let _e252 = fogAmount;
        let _e254 = mix(_e247.xyz, _e250.xyz, vec3(_e252));
        base[0u] = _e254.x;
        base[1u] = _e254.y;
        base[2u] = _e254.z;
    }
    if override_type_6_5 {
        let _e262 = base[3u];
        if (_e262 == 0f) {
            discard;
        }
    } else {
        if override_type_6_6 {
            let _e264 = base;
            let _e266 = base;
            if (dot(_e264.xyz, _e266.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e270 = base;
    out_color = _e270;
    param_21 = 1f;
    let _e271 = base;
    param_22 = _e271;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_21), (&param_22));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
