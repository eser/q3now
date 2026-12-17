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
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (override_type_3_2 || override_type_3_3);
override override_type_3_5: bool = (tex_mode == 3i);
override override_type_3_6: bool = (tex_mode == 4i);
override override_type_3_7: bool = (tex_mode == 5i);
override override_type_3_8: bool = (tex_mode == 6i);
override override_type_3_9: bool = (tex_mode == 7i);
override override_type_3_10: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_11: bool = (discard_mode == 1i);
override override_type_3_12: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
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

    if override_type_3_ {
        let _e91 = (*rgb_1);
        param_3 = _e91;
        let _e92 = frag_tex_coord0_1;
        param_4 = _e92;
        let _e93 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e93;
    }
    if override_type_3_1 {
        let _e94 = (*rgb_1);
        param_5 = _e94;
        let _e95 = frag_tex_coord1_1;
        param_6 = _e95;
        let _e96 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e96;
    }
    let _e97 = (*rgb_1);
    return _e97;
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
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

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
        param_7 = _e121.xyz;
        let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e123.x;
        c_2[1u] = _e123.y;
        c_2[2u] = _e123.z;
    }
    let _e130 = (*slot);
    if (lightmap_slot == (_e130 + 1i)) {
        let _e133 = c_2;
        param_8 = _e133.xyz;
        let _e135 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e135.x;
        c_2[1u] = _e135.y;
        c_2[2u] = _e135.z;
    }
    let _e142 = c_2;
    return _e142;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_9: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_10: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var sampledColor1_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_17: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e112 = frag_color0In_1;
    param_9 = _e112.xyz;
    let _e114 = sRGBToLinear_u0028_vf3_u003b((&param_9));
    let _e116 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e114.x, _e114.y, _e114.z, _e116);
    let _e121 = frag_color1In_1;
    param_10 = _e121.xyz;
    let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e125 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e123.x, _e123.y, _e123.z, _e125);
    param_11 = 0u;
    let _e130 = frag_tex_coord0_1;
    param_12 = _e130;
    param_13 = 0i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e131;
    param_14 = 1u;
    let _e132 = frag_tex_coord1_1;
    param_15 = _e132;
    param_16 = 1i;
    let _e133 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e133;
    let _e134 = sampledColor0_;
    let _e135 = frag_color0_;
    color0_ = (_e134 * _e135);
    if override_type_3_4 {
        let _e137 = sampledColor1_;
        let _e138 = frag_color1_;
        color1_ = (_e137 * _e138);
        let _e140 = color0_;
        let _e142 = color1_;
        let _e144 = (_e140.xyz + _e142.xyz);
        let _e146 = color0_[3u];
        let _e148 = color1_[3u];
        base = vec4<f32>(_e144.x, _e144.y, _e144.z, (_e146 * _e148));
    } else {
        if override_type_3_5 {
            let _e154 = sampledColor1_;
            let _e155 = frag_color1_;
            color1_1 = (_e154 * _e155);
            let _e158 = color0_[3u];
            let _e159 = color0_;
            color0_ = (_e159 * _e158);
            let _e162 = color1_1[3u];
            let _e163 = color1_1;
            color1_1 = (_e163 * _e162);
            let _e165 = color0_;
            let _e167 = color1_1;
            let _e169 = (_e165.xyz + _e167.xyz);
            let _e171 = color0_[3u];
            let _e173 = color1_1[3u];
            base = vec4<f32>(_e169.x, _e169.y, _e169.z, (_e171 * _e173));
        } else {
            if override_type_3_6 {
                let _e179 = sampledColor1_;
                let _e180 = frag_color1_;
                color1_2 = (_e179 * _e180);
                let _e183 = color0_[3u];
                let _e185 = color0_;
                color0_ = (_e185 * (1f - _e183));
                let _e188 = color1_2[3u];
                let _e190 = color1_2;
                color1_2 = (_e190 * (1f - _e188));
                let _e192 = color0_;
                let _e194 = color1_2;
                let _e196 = (_e192.xyz + _e194.xyz);
                let _e198 = color0_[3u];
                let _e200 = color1_2[3u];
                base = vec4<f32>(_e196.x, _e196.y, _e196.z, (_e198 * _e200));
            } else {
                if override_type_3_7 {
                    let _e206 = sampledColor1_;
                    let _e207 = frag_color1_;
                    color1_3 = (_e206 * _e207);
                    let _e209 = color0_;
                    let _e210 = color1_3;
                    let _e212 = color1_3[3u];
                    base = mix(_e209, _e210, vec4(_e212));
                } else {
                    if override_type_3_8 {
                        let _e215 = sampledColor1_;
                        let _e216 = frag_color1_;
                        color1_4 = (_e215 * _e216);
                        let _e218 = color1_4;
                        let _e219 = color0_;
                        let _e221 = color1_4[3u];
                        base = mix(_e218, _e219, vec4(_e221));
                    } else {
                        if override_type_3_9 {
                            let _e224 = sampledColor1_;
                            let _e225 = frag_color1_;
                            color1_5 = (_e224 * _e225);
                            let _e227 = color1_5;
                            let _e229 = color1_5[3u];
                            let _e232 = color0_;
                            base = ((_e227 + vec4(_e229)) * _e232);
                        } else {
                            let _e234 = sampledColor1_;
                            let _e235 = frag_color1_;
                            color1_6 = (_e234 * _e235);
                            let _e237 = color0_;
                            let _e239 = color1_6;
                            let _e241 = (_e237.xyz * _e239.xyz);
                            base[0u] = _e241.x;
                            base[1u] = _e241.y;
                            base[2u] = _e241.z;
                            let _e249 = color0_[3u];
                            let _e251 = color1_6[3u];
                            base[3u] = (_e249 * _e251);
                        }
                    }
                }
            }
        }
    }
    let _e254 = base;
    param_17 = _e254.xyz;
    let _e256 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_17));
    base[0u] = _e256.x;
    base[1u] = _e256.y;
    base[2u] = _e256.z;
    if override_type_3_10 {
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
    let _e311 = color0_;
    let _e314 = unnamed.emissionRadiance;
    let _e317 = base;
    let _e319 = (_e317.xyz + (_e311.xyz * _e314.xyz));
    base[0u] = _e319.x;
    base[1u] = _e319.y;
    base[2u] = _e319.z;
    let _e326 = wired_advanced_fog_enabled_u0028_();
    if _e326 {
        let _e327 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e327;
        let _e328 = base;
        let _e331 = unnamed.advancedFogColorDensity;
        let _e333 = fogAmount;
        let _e335 = mix(_e328.xyz, _e331.xyz, vec3(_e333));
        base[0u] = _e335.x;
        base[1u] = _e335.y;
        base[2u] = _e335.z;
    }
    if override_type_3_11 {
        let _e343 = base[3u];
        if (_e343 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e345 = base;
            let _e347 = base;
            if (dot(_e345.xyz, _e347.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e351 = base;
    out_color = _e351;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    main_1();
    let _e13 = out_color;
    return _e13;
}
