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
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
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

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_325_: bool;
    var phi_332_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e95 = c;
        if (_e95 < 3i) {
            let _e97 = c;
            let _e100 = unnamed.cascadeMVP[_e97];
            let _e101 = (*worldPos);
            p = (_e100 * vec4<f32>(_e101.x, _e101.y, _e101.z, 1f)).xyz;
            let _e109 = p[0u];
            let _e112 = p[1u];
            let _e115 = (max(abs(_e109), abs(_e112)) >= 0.99f);
            phi_325_ = _e115;
            if !(_e115) {
                let _e118 = p[2u];
                phi_325_ = (_e118 <= 0f);
            }
            let _e121 = phi_325_;
            phi_332_ = _e121;
            if !(_e121) {
                let _e124 = p[2u];
                phi_332_ = (_e124 >= 1f);
            }
            let _e127 = phi_332_;
            if _e127 {
                continue;
            }
            let _e128 = c;
            (*outCascade) = _e128;
            let _e129 = p;
            let _e134 = vec2<i32>(((_e129.xy * 128f) + vec2(128f)));
            let _e135 = c;
            xy = vec3<i32>(_e134.x, _e134.y, _e135);
            let _e140 = p[2u];
            let _e141 = c;
            let _e142 = c;
            z = (_e140 - ((1.5f + (f32((_e141 * _e142)) * 2f)) / 8192f));
            let _e149 = xy;
            let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
            let _e157 = z;
            world = select(1f, 0.88f, (_e155.x < _e157));
            let _e160 = xy;
            let _e161 = (_e160 + vec3<i32>(256i, 0i, 0i));
            let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
            let _e169 = z;
            model = select(1f, 0.48f, (_e167.x < _e169));
            let _e172 = world;
            let _e173 = model;
            return (_e172 * _e173);
        } else {
            break;
        }
        continuing {
            let _e175 = c;
            c = (_e175 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e92 = (*rgb);
    let _e93 = shadowData_1;
    param = _e93.xyz;
    let _e96 = shadowData_1[3u];
    param_1 = _e96;
    let _e97 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e98 = param_2;
    ignoredCascade = _e98;
    return (_e92 * _e97);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_3_ {
        let _e93 = (*rgb_1);
        param_3 = _e93;
        let _e94 = frag_tex_coord0_1;
        param_4 = _e94;
        let _e95 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e95;
    }
    if override_type_3_1 {
        let _e96 = (*rgb_1);
        param_5 = _e96;
        let _e97 = frag_tex_coord1_1;
        param_6 = _e97;
        let _e98 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e98;
    }
    if override_type_3_2 {
        let _e99 = (*rgb_1);
        param_7 = _e99;
        let _e100 = frag_tex_coord2_1;
        param_8 = _e100;
        let _e101 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e101;
    }
    let _e102 = (*rgb_1);
    return _e102;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e89 = (*rgb_2);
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
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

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
        param_9 = _e121.xyz;
        let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e123.x;
        c_2[1u] = _e123.y;
        c_2[2u] = _e123.z;
    }
    let _e130 = (*slot);
    if (lightmap_slot == (_e130 + 1i)) {
        let _e133 = c_2;
        param_10 = _e133.xyz;
        let _e135 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e135.x;
        c_2[1u] = _e135.y;
        c_2[2u] = _e135.z;
    }
    let _e142 = c_2;
    return _e142;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_11: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var sampledColor1_: vec4<f32>;
    var param_15: u32;
    var param_16: vec2<f32>;
    var param_17: i32;
    var sampledColor2_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_21: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e117 = unnamed.packed_indices[0i][3u];
    let _e123 = unnamed.packed_indices[0i][3u];
    let _e128 = fog_tex_coord_1;
    let _e129 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    fog = _e129;
    let _e130 = frag_color0In_1;
    param_11 = _e130.xyz;
    let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e134 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e132.x, _e132.y, _e132.z, _e134);
    param_12 = 0u;
    let _e139 = frag_tex_coord0_1;
    param_13 = _e139;
    param_14 = 0i;
    let _e140 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e140;
    param_15 = 1u;
    let _e141 = frag_tex_coord1_1;
    param_16 = _e141;
    param_17 = 1i;
    let _e142 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor1_ = _e142;
    param_18 = 2u;
    let _e143 = frag_tex_coord2_1;
    param_19 = _e143;
    param_20 = 2i;
    let _e144 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor2_ = _e144;
    let _e145 = sampledColor0_;
    let _e146 = frag_color0_;
    color0_ = (_e145 * _e146);
    if override_type_3_3 {
        let _e148 = sampledColor1_;
        color1_ = _e148;
        let _e149 = sampledColor2_;
        color2_ = _e149;
        let _e150 = color0_;
        let _e152 = color1_;
        let _e155 = color2_;
        let _e157 = ((_e150.xyz + _e152.xyz) + _e155.xyz);
        let _e159 = color0_[3u];
        let _e161 = color1_[3u];
        let _e164 = color2_[3u];
        base = vec4<f32>(_e157.x, _e157.y, _e157.z, ((_e159 * _e161) * _e164));
    } else {
        if override_type_3_4 {
            let _e170 = sampledColor1_;
            let _e171 = frag_color0_;
            color1_1 = (_e170 * _e171);
            let _e173 = sampledColor2_;
            let _e174 = frag_color0_;
            color2_1 = (_e173 * _e174);
            let _e176 = color0_;
            let _e178 = color1_1;
            let _e181 = color2_1;
            let _e183 = ((_e176.xyz + _e178.xyz) + _e181.xyz);
            let _e185 = color0_[3u];
            let _e187 = color1_1[3u];
            let _e190 = color2_1[3u];
            base = vec4<f32>(_e183.x, _e183.y, _e183.z, ((_e185 * _e187) * _e190));
        } else {
            let _e196 = sampledColor1_;
            color1_2 = _e196;
            let _e197 = sampledColor2_;
            color2_2 = _e197;
            let _e198 = color0_;
            let _e200 = color1_2;
            let _e203 = color2_2;
            let _e205 = ((_e198.xyz * _e200.xyz) * _e203.xyz);
            base[0u] = _e205.x;
            base[1u] = _e205.y;
            base[2u] = _e205.z;
            let _e213 = color0_[3u];
            let _e215 = color1_2[3u];
            let _e218 = color2_2[3u];
            base[3u] = ((_e213 * _e215) * _e218);
        }
    }
    let _e221 = base;
    param_21 = _e221.xyz;
    let _e223 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_21));
    base[0u] = _e223.x;
    base[1u] = _e223.y;
    base[2u] = _e223.z;
    if override_type_3_5 {
        let _e232 = unnamed.worldLightParams[1u];
        wetness = clamp(_e232, 0f, 1f);
        let _e236 = unnamed.worldLightParams[2u];
        frost = clamp(_e236, 0f, 1f);
        let _e238 = base;
        luminance = dot(_e238.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e241 = wetness;
        let _e243 = base;
        let _e245 = (_e243.xyz * mix(1f, 0.82f, _e241));
        base[0u] = _e245.x;
        base[1u] = _e245.y;
        base[2u] = _e245.z;
        let _e252 = base;
        let _e254 = luminance;
        let _e256 = luminance;
        let _e258 = luminance;
        let _e260 = frost;
        let _e263 = mix(_e252.xyz, vec3<f32>((_e254 * 0.88f), (_e256 * 0.94f), _e258), vec3((_e260 * 0.55f)));
        base[0u] = _e263.x;
        base[1u] = _e263.y;
        base[2u] = _e263.z;
    }
    let _e272 = unnamed.materialFactors[0u];
    if (_e272 >= 0f) {
        let _e275 = unnamed.materialBaseColor;
        let _e276 = base;
        base = (_e276 * _e275);
    }
    let _e278 = color0_;
    let _e281 = unnamed.emissionRadiance;
    let _e284 = base;
    let _e286 = (_e284.xyz + (_e278.xyz * _e281.xyz));
    base[0u] = _e286.x;
    base[1u] = _e286.y;
    base[2u] = _e286.z;
    let _e293 = wired_advanced_fog_enabled_u0028_();
    if _e293 {
        let _e294 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e294;
        if override_type_3_6 {
            let _e295 = fogAmount;
            let _e297 = base;
            let _e299 = (_e297.xyz * (1f - _e295));
            base[0u] = _e299.x;
            base[1u] = _e299.y;
            base[2u] = _e299.z;
        } else {
            if override_type_3_7 {
                let _e306 = fogAmount;
                let _e308 = base;
                base = (_e308 * (1f - _e306));
            } else {
                if override_type_3_8 {
                    let _e310 = fogAmount;
                    let _e313 = base[3u];
                    base[3u] = (_e313 * (1f - _e310));
                } else {
                    let _e316 = base;
                    let _e319 = unnamed.advancedFogColorDensity;
                    let _e321 = fogAmount;
                    let _e323 = mix(_e316.xyz, _e319.xyz, vec3(_e321));
                    base[0u] = _e323.x;
                    base[1u] = _e323.y;
                    base[2u] = _e323.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e330 = base;
            let _e333 = fog[3u];
            let _e335 = (_e330.xyz * (1f - _e333));
            base[0u] = _e335.x;
            base[1u] = _e335.y;
            base[2u] = _e335.z;
        } else {
            if override_type_3_10 {
                let _e342 = base;
                let _e344 = fog[3u];
                base = (_e342 * (1f - _e344));
            } else {
                if override_type_3_11 {
                    let _e348 = base[3u];
                    let _e350 = fog[3u];
                    base[3u] = (_e348 * (1f - _e350));
                } else {
                    let _e354 = base;
                    let _e355 = fog;
                    let _e357 = unnamed.fogColor;
                    let _e360 = fog[3u];
                    base = mix(_e354, (_e355 * _e357), vec4(_e360));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e364 = base[3u];
        if (_e364 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e366 = base;
            let _e368 = base;
            if (dot(_e366.xyz, _e368.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e372 = base;
    out_color = _e372;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e15 = out_color;
    return _e15;
}
