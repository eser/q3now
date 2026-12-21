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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_3_: bool = (lightmap_slot == 1i);
override override_type_3_1: bool = (lightmap_slot == 2i);
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_6: bool = (discard_mode == 1i);
override override_type_3_7: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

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
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e83 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e83 + 0.5f));
    let _e88 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e90 = fogType;
    let _e93 = fogType;
    return (((_e88 > 0.5f) && (_e90 >= 1i)) && (_e93 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e83 = wired_advanced_fog_enabled_u0028_();
    if !(_e83) {
        return 0f;
    }
    let _e86 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e86, 0.000001f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e91 + 0.5f));
    let _e94 = fogType_1;
    if (_e94 == 1i) {
        let _e98 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e98 <= 0f) {
            return 0f;
        }
        let _e100 = viewDepth;
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e100 / _e103), 0f, 1f);
    }
    let _e108 = unnamed.advancedFogColorDensity[3u];
    let _e110 = viewDepth;
    opticalDepth = (max(_e108, 0f) * _e110);
    let _e112 = fogType_1;
    if (_e112 == 2i) {
        let _e114 = opticalDepth;
        return clamp((1f - exp(-(_e114))), 0f, 1f);
    }
    let _e119 = opticalDepth;
    let _e120 = opticalDepth;
    return clamp((1f - exp(-((_e119 * _e120)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e87 = (*receiver);
    let _e88 = (*bias);
    z = (_e87 - _e88);
    let _e90 = (*worldDepth);
    let _e91 = z;
    world = select(1f, 0.88f, (_e90 < _e91));
    let _e94 = (*modelDepth);
    let _e95 = z;
    let _e96 = (_e94 >= _e95);
    phi_319_ = _e96;
    if !(_e96) {
        let _e98 = (*worldDepth);
        let _e99 = (*modelDepth);
        let _e101 = (*worldDepth);
        let _e102 = z;
        phi_319_ = ((_e98 > _e99) && (_e101 < _e102));
    }
    let _e106 = phi_319_;
    if _e106 {
        let _e107 = world;
        return _e107;
    }
    let _e108 = (*receiver);
    let _e109 = (*modelDepth);
    gap = ((_e108 - _e109) * 8192f);
    let _e112 = world;
    let _e113 = gap;
    return (_e112 * (0.48f + (0.52f * smoothstep(80f, 112f, _e113))));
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
    var phi_378_: bool;
    var phi_385_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e92 = c;
        if (_e92 < 3i) {
            let _e94 = c;
            let _e97 = unnamed.cascadeMVP[_e94];
            let _e98 = (*worldPos);
            p = (_e97 * vec4<f32>(_e98.x, _e98.y, _e98.z, 1f)).xyz;
            let _e106 = p[0u];
            let _e109 = p[1u];
            let _e112 = (max(abs(_e106), abs(_e109)) >= 0.99f);
            phi_378_ = _e112;
            if !(_e112) {
                let _e115 = p[2u];
                phi_378_ = (_e115 <= 0f);
            }
            let _e118 = phi_378_;
            phi_385_ = _e118;
            if !(_e118) {
                let _e121 = p[2u];
                phi_385_ = (_e121 >= 1f);
            }
            let _e124 = phi_385_;
            if _e124 {
                continue;
            }
            let _e125 = c;
            (*outCascade) = _e125;
            let _e126 = p;
            let _e131 = vec2<i32>(((_e126.xy * 128f) + vec2(128f)));
            let _e132 = c;
            xy = vec3<i32>(_e131.x, _e131.y, _e132);
            let _e136 = xy;
            let _e142 = textureLoad(shadowMap, vec2<i32>(_e136.x, _e136.y), i32(_e136.z), 0i);
            world_1 = _e142.x;
            let _e144 = xy;
            let _e145 = (_e144 + vec3<i32>(256i, 0i, 0i));
            let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
            model = _e151.x;
            let _e153 = c;
            let _e154 = c;
            let _e160 = world_1;
            param = _e160;
            let _e161 = model;
            param_1 = _e161;
            let _e163 = p[2u];
            param_2 = _e163;
            param_3 = ((1.5f + (f32((_e153 * _e154)) * 2f)) / 8192f);
            let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e164;
        } else {
            break;
        }
        continuing {
            let _e165 = c;
            c = (_e165 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e86 = (*rgb);
    let _e87 = shadowData_1;
    param_4 = _e87.xyz;
    let _e90 = shadowData_1[3u];
    param_5 = _e90;
    let _e91 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e92 = param_6;
    ignoredCascade = _e92;
    return (_e86 * _e91);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;

    if override_type_3_ {
        let _e87 = (*rgb_1);
        param_7 = _e87;
        let _e88 = frag_tex_coord0_1;
        param_8 = _e88;
        let _e89 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e89;
    }
    if override_type_3_1 {
        let _e90 = (*rgb_1);
        param_9 = _e90;
        let _e91 = frag_tex_coord1_1;
        param_10 = _e91;
        let _e92 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e92;
    }
    if override_type_3_2 {
        let _e93 = (*rgb_1);
        param_11 = _e93;
        let _e94 = frag_tex_coord2_1;
        param_12 = _e94;
        let _e95 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_11), (&param_12));
        return _e95;
    }
    let _e96 = (*rgb_1);
    return _e96;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e83 = (*rgb_2);
    let _e86 = unnamed.worldLightParams[0u];
    boosted = (_e83 * _e86);
    let _e89 = boosted[0u];
    let _e91 = boosted[1u];
    let _e93 = boosted[2u];
    peak = max(_e89, max(_e91, _e93));
    let _e96 = peak;
    if (_e96 > 1f) {
        let _e98 = peak;
        let _e99 = boosted;
        boosted = (_e99 / vec3(_e98));
    }
    let _e102 = boosted;
    return _e102;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e84 = (*c_1);
    (*c_1) = max(_e84, vec3<f32>(0f, 0f, 0f));
    let _e86 = (*c_1);
    cutoff = (_e86 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e88 = (*c_1);
    lo = (_e88 / vec3(12.92f));
    let _e91 = (*c_1);
    hi = pow(((_e91 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e96 = hi;
    let _e97 = lo;
    let _e98 = cutoff;
    return mix(_e96, _e97, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e98));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;

    let _e86 = (*role);
    let _e88 = (*role);
    let _e93 = unnamed.packed_indices[(_e86 / 4u)][(_e88 % 4u)];
    let _e96 = (*role);
    let _e98 = (*role);
    let _e103 = unnamed.packed_indices[(_e96 / 4u)][(_e98 % 4u)];
    let _e108 = (*uv);
    let _e109 = textureSample(wired_bindless_images[(_e93 & 4095u)], wired_bindless_samplers[((_e103 >> bitcast<u32>(12i)) & 255u)], _e108);
    c_2 = _e109;
    let _e110 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e110))) == 0i) {
        let _e115 = c_2;
        param_13 = _e115.xyz;
        let _e117 = sRGBToLinear_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e117.x;
        c_2[1u] = _e117.y;
        c_2[2u] = _e117.z;
    }
    let _e124 = (*slot);
    if (lightmap_slot == (_e124 + 1i)) {
        let _e127 = c_2;
        param_14 = _e127.xyz;
        let _e129 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e129.x;
        c_2[1u] = _e129.y;
        c_2[2u] = _e129.z;
    }
    let _e136 = c_2;
    return _e136;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_15: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var sampledColor1_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var sampledColor2_: vec4<f32>;
    var param_22: u32;
    var param_23: vec2<f32>;
    var param_24: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_25: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e107 = frag_color0In_1;
    param_15 = _e107.xyz;
    let _e109 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e111 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e109.x, _e109.y, _e109.z, _e111);
    param_16 = 0u;
    let _e116 = frag_tex_coord0_1;
    param_17 = _e116;
    param_18 = 0i;
    let _e117 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e117;
    param_19 = 1u;
    let _e118 = frag_tex_coord1_1;
    param_20 = _e118;
    param_21 = 1i;
    let _e119 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor1_ = _e119;
    param_22 = 2u;
    let _e120 = frag_tex_coord2_1;
    param_23 = _e120;
    param_24 = 2i;
    let _e121 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_22), (&param_23), (&param_24));
    sampledColor2_ = _e121;
    let _e122 = sampledColor0_;
    let _e123 = frag_color0_;
    color0_ = (_e122 * _e123);
    if override_type_3_3 {
        let _e125 = sampledColor1_;
        color1_ = _e125;
        let _e126 = sampledColor2_;
        color2_ = _e126;
        let _e127 = color0_;
        let _e129 = color1_;
        let _e132 = color2_;
        let _e134 = ((_e127.xyz + _e129.xyz) + _e132.xyz);
        let _e136 = color0_[3u];
        let _e138 = color1_[3u];
        let _e141 = color2_[3u];
        base = vec4<f32>(_e134.x, _e134.y, _e134.z, ((_e136 * _e138) * _e141));
    } else {
        if override_type_3_4 {
            let _e147 = sampledColor1_;
            let _e148 = frag_color0_;
            color1_1 = (_e147 * _e148);
            let _e150 = sampledColor2_;
            let _e151 = frag_color0_;
            color2_1 = (_e150 * _e151);
            let _e153 = color0_;
            let _e155 = color1_1;
            let _e158 = color2_1;
            let _e160 = ((_e153.xyz + _e155.xyz) + _e158.xyz);
            let _e162 = color0_[3u];
            let _e164 = color1_1[3u];
            let _e167 = color2_1[3u];
            base = vec4<f32>(_e160.x, _e160.y, _e160.z, ((_e162 * _e164) * _e167));
        } else {
            let _e173 = sampledColor1_;
            color1_2 = _e173;
            let _e174 = sampledColor2_;
            color2_2 = _e174;
            let _e175 = color0_;
            let _e177 = color1_2;
            let _e180 = color2_2;
            let _e182 = ((_e175.xyz * _e177.xyz) * _e180.xyz);
            base[0u] = _e182.x;
            base[1u] = _e182.y;
            base[2u] = _e182.z;
            let _e190 = color0_[3u];
            let _e192 = color1_2[3u];
            let _e195 = color2_2[3u];
            base[3u] = ((_e190 * _e192) * _e195);
        }
    }
    let _e198 = base;
    param_25 = _e198.xyz;
    let _e200 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_25));
    base[0u] = _e200.x;
    base[1u] = _e200.y;
    base[2u] = _e200.z;
    if override_type_3_5 {
        let _e209 = unnamed.worldLightParams[1u];
        wetness = clamp(_e209, 0f, 1f);
        let _e213 = unnamed.worldLightParams[2u];
        frost = clamp(_e213, 0f, 1f);
        let _e215 = base;
        luminance = dot(_e215.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e218 = wetness;
        let _e220 = base;
        let _e222 = (_e220.xyz * mix(1f, 0.82f, _e218));
        base[0u] = _e222.x;
        base[1u] = _e222.y;
        base[2u] = _e222.z;
        let _e229 = base;
        let _e231 = luminance;
        let _e233 = luminance;
        let _e235 = luminance;
        let _e237 = frost;
        let _e240 = mix(_e229.xyz, vec3<f32>((_e231 * 0.88f), (_e233 * 0.94f), _e235), vec3((_e237 * 0.55f)));
        base[0u] = _e240.x;
        base[1u] = _e240.y;
        base[2u] = _e240.z;
    }
    let _e249 = unnamed.materialFactors[0u];
    if (_e249 >= 0f) {
        let _e252 = unnamed.materialBaseColor;
        let _e253 = base;
        base = (_e253 * _e252);
    }
    let _e255 = color0_;
    let _e258 = unnamed.emissionRadiance;
    let _e261 = base;
    let _e263 = (_e261.xyz + (_e255.xyz * _e258.xyz));
    base[0u] = _e263.x;
    base[1u] = _e263.y;
    base[2u] = _e263.z;
    let _e270 = wired_advanced_fog_enabled_u0028_();
    if _e270 {
        let _e271 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e271;
        let _e272 = base;
        let _e275 = unnamed.advancedFogColorDensity;
        let _e277 = fogAmount;
        let _e279 = mix(_e272.xyz, _e275.xyz, vec3(_e277));
        base[0u] = _e279.x;
        base[1u] = _e279.y;
        base[2u] = _e279.z;
    }
    if override_type_3_6 {
        let _e287 = base[3u];
        if (_e287 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e289 = base;
            let _e291 = base;
            if (dot(_e289.xyz, _e291.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e295 = base;
    out_color = _e295;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e13 = out_color;
    return _e13;
}
