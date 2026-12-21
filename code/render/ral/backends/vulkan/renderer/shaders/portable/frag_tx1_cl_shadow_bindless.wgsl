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

    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e92 + 0.5f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e99 = fogType;
    let _e102 = fogType;
    return (((_e97 > 0.5f) && (_e99 >= 1i)) && (_e102 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e92 = wired_advanced_fog_enabled_u0028_();
    if !(_e92) {
        return 0f;
    }
    let _e95 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e95, 0.000001f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e100 + 0.5f));
    let _e103 = fogType_1;
    if (_e103 == 1i) {
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e107 <= 0f) {
            return 0f;
        }
        let _e109 = viewDepth;
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e109 / _e112), 0f, 1f);
    }
    let _e117 = unnamed.advancedFogColorDensity[3u];
    let _e119 = viewDepth;
    opticalDepth = (max(_e117, 0f) * _e119);
    let _e121 = fogType_1;
    if (_e121 == 2i) {
        let _e123 = opticalDepth;
        return clamp((1f - exp(-(_e123))), 0f, 1f);
    }
    let _e128 = opticalDepth;
    let _e129 = opticalDepth;
    return clamp((1f - exp(-((_e128 * _e129)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e96 = (*receiver);
    let _e97 = (*bias);
    z = (_e96 - _e97);
    let _e99 = (*worldDepth);
    let _e100 = z;
    world = select(1f, 0.88f, (_e99 < _e100));
    let _e103 = (*modelDepth);
    let _e104 = z;
    let _e105 = (_e103 >= _e104);
    phi_319_ = _e105;
    if !(_e105) {
        let _e107 = (*worldDepth);
        let _e108 = (*modelDepth);
        let _e110 = (*worldDepth);
        let _e111 = z;
        phi_319_ = ((_e107 > _e108) && (_e110 < _e111));
    }
    let _e115 = phi_319_;
    if _e115 {
        let _e116 = world;
        return _e116;
    }
    let _e117 = (*receiver);
    let _e118 = (*modelDepth);
    gap = ((_e117 - _e118) * 8192f);
    let _e121 = world;
    let _e122 = gap;
    return (_e121 * (0.48f + (0.52f * smoothstep(80f, 112f, _e122))));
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
        let _e101 = c;
        if (_e101 < 3i) {
            let _e103 = c;
            let _e106 = unnamed.cascadeMVP[_e103];
            let _e107 = (*worldPos);
            p = (_e106 * vec4<f32>(_e107.x, _e107.y, _e107.z, 1f)).xyz;
            let _e115 = p[0u];
            let _e118 = p[1u];
            let _e121 = (max(abs(_e115), abs(_e118)) >= 0.99f);
            phi_378_ = _e121;
            if !(_e121) {
                let _e124 = p[2u];
                phi_378_ = (_e124 <= 0f);
            }
            let _e127 = phi_378_;
            phi_385_ = _e127;
            if !(_e127) {
                let _e130 = p[2u];
                phi_385_ = (_e130 >= 1f);
            }
            let _e133 = phi_385_;
            if _e133 {
                continue;
            }
            let _e134 = c;
            (*outCascade) = _e134;
            let _e135 = p;
            let _e140 = vec2<i32>(((_e135.xy * 128f) + vec2(128f)));
            let _e141 = c;
            xy = vec3<i32>(_e140.x, _e140.y, _e141);
            let _e145 = xy;
            let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
            world_1 = _e151.x;
            let _e153 = xy;
            let _e154 = (_e153 + vec3<i32>(256i, 0i, 0i));
            let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
            model = _e160.x;
            let _e162 = c;
            let _e163 = c;
            let _e169 = world_1;
            param = _e169;
            let _e170 = model;
            param_1 = _e170;
            let _e172 = p[2u];
            param_2 = _e172;
            param_3 = ((1.5f + (f32((_e162 * _e163)) * 2f)) / 8192f);
            let _e173 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e173;
        } else {
            break;
        }
        continuing {
            let _e174 = c;
            c = (_e174 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e95 = (*rgb);
    let _e96 = shadowData_1;
    param_4 = _e96.xyz;
    let _e99 = shadowData_1[3u];
    param_5 = _e99;
    let _e100 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e101 = param_6;
    ignoredCascade = _e101;
    return (_e95 * _e100);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_3_ {
        let _e94 = (*rgb_1);
        param_7 = _e94;
        let _e95 = frag_tex_coord0_1;
        param_8 = _e95;
        let _e96 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e96;
    }
    if override_type_3_1 {
        let _e97 = (*rgb_1);
        param_9 = _e97;
        let _e98 = frag_tex_coord1_1;
        param_10 = _e98;
        let _e99 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e99;
    }
    let _e100 = (*rgb_1);
    return _e100;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e92 = (*rgb_2);
    let _e95 = unnamed.worldLightParams[0u];
    boosted = (_e92 * _e95);
    let _e98 = boosted[0u];
    let _e100 = boosted[1u];
    let _e102 = boosted[2u];
    peak = max(_e98, max(_e100, _e102));
    let _e105 = peak;
    if (_e105 > 1f) {
        let _e107 = peak;
        let _e108 = boosted;
        boosted = (_e108 / vec3(_e107));
    }
    let _e111 = boosted;
    return _e111;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e93 = (*c_1);
    (*c_1) = max(_e93, vec3<f32>(0f, 0f, 0f));
    let _e95 = (*c_1);
    cutoff = (_e95 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e97 = (*c_1);
    lo = (_e97 / vec3(12.92f));
    let _e100 = (*c_1);
    hi = pow(((_e100 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e105 = hi;
    let _e106 = lo;
    let _e107 = cutoff;
    return mix(_e105, _e106, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e107));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

    let _e95 = (*role);
    let _e97 = (*role);
    let _e102 = unnamed.packed_indices[(_e95 / 4u)][(_e97 % 4u)];
    let _e105 = (*role);
    let _e107 = (*role);
    let _e112 = unnamed.packed_indices[(_e105 / 4u)][(_e107 % 4u)];
    let _e117 = (*uv);
    let _e118 = textureSample(wired_bindless_images[(_e102 & 4095u)], wired_bindless_samplers[((_e112 >> bitcast<u32>(12i)) & 255u)], _e117);
    c_2 = _e118;
    let _e119 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e119))) == 0i) {
        let _e124 = c_2;
        param_11 = _e124.xyz;
        let _e126 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e126.x;
        c_2[1u] = _e126.y;
        c_2[2u] = _e126.z;
    }
    let _e133 = (*slot);
    if (lightmap_slot == (_e133 + 1i)) {
        let _e136 = c_2;
        param_12 = _e136.xyz;
        let _e138 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e138.x;
        c_2[1u] = _e138.y;
        c_2[2u] = _e138.z;
    }
    let _e145 = c_2;
    return _e145;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_13: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_14: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_15: u32;
    var param_16: vec2<f32>;
    var param_17: i32;
    var sampledColor1_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_21: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e115 = frag_color0In_1;
    param_13 = _e115.xyz;
    let _e117 = sRGBToLinear_u0028_vf3_u003b((&param_13));
    let _e119 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e117.x, _e117.y, _e117.z, _e119);
    let _e124 = frag_color1In_1;
    param_14 = _e124.xyz;
    let _e126 = sRGBToLinear_u0028_vf3_u003b((&param_14));
    let _e128 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e126.x, _e126.y, _e126.z, _e128);
    param_15 = 0u;
    let _e133 = frag_tex_coord0_1;
    param_16 = _e133;
    param_17 = 0i;
    let _e134 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e134;
    param_18 = 1u;
    let _e135 = frag_tex_coord1_1;
    param_19 = _e135;
    param_20 = 1i;
    let _e136 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor1_ = _e136;
    let _e137 = sampledColor0_;
    let _e138 = frag_color0_;
    color0_ = (_e137 * _e138);
    if override_type_3_4 {
        let _e140 = sampledColor1_;
        let _e141 = frag_color1_;
        color1_ = (_e140 * _e141);
        let _e143 = color0_;
        let _e145 = color1_;
        let _e147 = (_e143.xyz + _e145.xyz);
        let _e149 = color0_[3u];
        let _e151 = color1_[3u];
        base = vec4<f32>(_e147.x, _e147.y, _e147.z, (_e149 * _e151));
    } else {
        if override_type_3_5 {
            let _e157 = sampledColor1_;
            let _e158 = frag_color1_;
            color1_1 = (_e157 * _e158);
            let _e161 = color0_[3u];
            let _e162 = color0_;
            color0_ = (_e162 * _e161);
            let _e165 = color1_1[3u];
            let _e166 = color1_1;
            color1_1 = (_e166 * _e165);
            let _e168 = color0_;
            let _e170 = color1_1;
            let _e172 = (_e168.xyz + _e170.xyz);
            let _e174 = color0_[3u];
            let _e176 = color1_1[3u];
            base = vec4<f32>(_e172.x, _e172.y, _e172.z, (_e174 * _e176));
        } else {
            if override_type_3_6 {
                let _e182 = sampledColor1_;
                let _e183 = frag_color1_;
                color1_2 = (_e182 * _e183);
                let _e186 = color0_[3u];
                let _e188 = color0_;
                color0_ = (_e188 * (1f - _e186));
                let _e191 = color1_2[3u];
                let _e193 = color1_2;
                color1_2 = (_e193 * (1f - _e191));
                let _e195 = color0_;
                let _e197 = color1_2;
                let _e199 = (_e195.xyz + _e197.xyz);
                let _e201 = color0_[3u];
                let _e203 = color1_2[3u];
                base = vec4<f32>(_e199.x, _e199.y, _e199.z, (_e201 * _e203));
            } else {
                if override_type_3_7 {
                    let _e209 = sampledColor1_;
                    let _e210 = frag_color1_;
                    color1_3 = (_e209 * _e210);
                    let _e212 = color0_;
                    let _e213 = color1_3;
                    let _e215 = color1_3[3u];
                    base = mix(_e212, _e213, vec4(_e215));
                } else {
                    if override_type_3_8 {
                        let _e218 = sampledColor1_;
                        let _e219 = frag_color1_;
                        color1_4 = (_e218 * _e219);
                        let _e221 = color1_4;
                        let _e222 = color0_;
                        let _e224 = color1_4[3u];
                        base = mix(_e221, _e222, vec4(_e224));
                    } else {
                        if override_type_3_9 {
                            let _e227 = sampledColor1_;
                            let _e228 = frag_color1_;
                            color1_5 = (_e227 * _e228);
                            let _e230 = color1_5;
                            let _e232 = color1_5[3u];
                            let _e235 = color0_;
                            base = ((_e230 + vec4(_e232)) * _e235);
                        } else {
                            let _e237 = sampledColor1_;
                            let _e238 = frag_color1_;
                            color1_6 = (_e237 * _e238);
                            let _e240 = color0_;
                            let _e242 = color1_6;
                            let _e244 = (_e240.xyz * _e242.xyz);
                            base[0u] = _e244.x;
                            base[1u] = _e244.y;
                            base[2u] = _e244.z;
                            let _e252 = color0_[3u];
                            let _e254 = color1_6[3u];
                            base[3u] = (_e252 * _e254);
                        }
                    }
                }
            }
        }
    }
    let _e257 = base;
    param_21 = _e257.xyz;
    let _e259 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_21));
    base[0u] = _e259.x;
    base[1u] = _e259.y;
    base[2u] = _e259.z;
    if override_type_3_10 {
        let _e268 = unnamed.worldLightParams[1u];
        wetness = clamp(_e268, 0f, 1f);
        let _e272 = unnamed.worldLightParams[2u];
        frost = clamp(_e272, 0f, 1f);
        let _e274 = base;
        luminance = dot(_e274.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e277 = wetness;
        let _e279 = base;
        let _e281 = (_e279.xyz * mix(1f, 0.82f, _e277));
        base[0u] = _e281.x;
        base[1u] = _e281.y;
        base[2u] = _e281.z;
        let _e288 = base;
        let _e290 = luminance;
        let _e292 = luminance;
        let _e294 = luminance;
        let _e296 = frost;
        let _e299 = mix(_e288.xyz, vec3<f32>((_e290 * 0.88f), (_e292 * 0.94f), _e294), vec3((_e296 * 0.55f)));
        base[0u] = _e299.x;
        base[1u] = _e299.y;
        base[2u] = _e299.z;
    }
    let _e308 = unnamed.materialFactors[0u];
    if (_e308 >= 0f) {
        let _e311 = unnamed.materialBaseColor;
        let _e312 = base;
        base = (_e312 * _e311);
    }
    let _e314 = color0_;
    let _e317 = unnamed.emissionRadiance;
    let _e320 = base;
    let _e322 = (_e320.xyz + (_e314.xyz * _e317.xyz));
    base[0u] = _e322.x;
    base[1u] = _e322.y;
    base[2u] = _e322.z;
    let _e329 = wired_advanced_fog_enabled_u0028_();
    if _e329 {
        let _e330 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e330;
        let _e331 = base;
        let _e334 = unnamed.advancedFogColorDensity;
        let _e336 = fogAmount;
        let _e338 = mix(_e331.xyz, _e334.xyz, vec3(_e336));
        base[0u] = _e338.x;
        base[1u] = _e338.y;
        base[2u] = _e338.z;
    }
    if override_type_3_11 {
        let _e346 = base[3u];
        if (_e346 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e348 = base;
            let _e350 = base;
            if (dot(_e348.xyz, _e350.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e354 = base;
    out_color = _e354;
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
