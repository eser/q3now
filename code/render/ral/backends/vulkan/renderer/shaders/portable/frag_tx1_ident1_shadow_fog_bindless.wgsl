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
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
override override_type_3_8: bool = (acff == 1i);
override override_type_3_9: bool = (acff == 2i);
override override_type_3_10: bool = (acff == 3i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e86 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e86 + 0.5f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e93 = fogType;
    let _e96 = fogType;
    return (((_e91 > 0.5f) && (_e93 >= 1i)) && (_e96 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e86 = wired_advanced_fog_enabled_u0028_();
    if !(_e86) {
        return 0f;
    }
    let _e89 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e89, 0.000001f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e94 + 0.5f));
    let _e97 = fogType_1;
    if (_e97 == 1i) {
        let _e101 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e101 <= 0f) {
            return 0f;
        }
        let _e103 = viewDepth;
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e103 / _e106), 0f, 1f);
    }
    let _e111 = unnamed.advancedFogColorDensity[3u];
    let _e113 = viewDepth;
    opticalDepth = (max(_e111, 0f) * _e113);
    let _e115 = fogType_1;
    if (_e115 == 2i) {
        let _e117 = opticalDepth;
        return clamp((1f - exp(-(_e117))), 0f, 1f);
    }
    let _e122 = opticalDepth;
    let _e123 = opticalDepth;
    return clamp((1f - exp(-((_e122 * _e123)))), 0f, 1f);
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
        let _e92 = c;
        if (_e92 < 3i) {
            let _e94 = c;
            let _e97 = unnamed.cascadeMVP[_e94];
            let _e98 = (*worldPos);
            p = (_e97 * vec4<f32>(_e98.x, _e98.y, _e98.z, 1f)).xyz;
            let _e106 = p[0u];
            let _e109 = p[1u];
            let _e112 = (max(abs(_e106), abs(_e109)) >= 0.99f);
            phi_325_ = _e112;
            if !(_e112) {
                let _e115 = p[2u];
                phi_325_ = (_e115 <= 0f);
            }
            let _e118 = phi_325_;
            phi_332_ = _e118;
            if !(_e118) {
                let _e121 = p[2u];
                phi_332_ = (_e121 >= 1f);
            }
            let _e124 = phi_332_;
            if _e124 {
                continue;
            }
            let _e125 = c;
            (*outCascade) = _e125;
            let _e126 = p;
            let _e131 = vec2<i32>(((_e126.xy * 128f) + vec2(128f)));
            let _e132 = c;
            xy = vec3<i32>(_e131.x, _e131.y, _e132);
            let _e137 = p[2u];
            let _e138 = c;
            let _e139 = c;
            z = (_e137 - ((1.5f + (f32((_e138 * _e139)) * 2f)) / 8192f));
            let _e146 = xy;
            let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
            let _e154 = z;
            world = select(1f, 0.88f, (_e152.x < _e154));
            let _e157 = xy;
            let _e158 = (_e157 + vec3<i32>(256i, 0i, 0i));
            let _e164 = textureLoad(shadowMap, vec2<i32>(_e158.x, _e158.y), i32(_e158.z), 0i);
            let _e166 = z;
            model = select(1f, 0.48f, (_e164.x < _e166));
            let _e169 = world;
            let _e170 = model;
            return (_e169 * _e170);
        } else {
            break;
        }
        continuing {
            let _e172 = c;
            c = (_e172 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e89 = (*rgb);
    let _e90 = shadowData_1;
    param = _e90.xyz;
    let _e93 = shadowData_1[3u];
    param_1 = _e93;
    let _e94 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e95 = param_2;
    ignoredCascade = _e95;
    return (_e89 * _e94);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_3_ {
        let _e88 = (*rgb_1);
        param_3 = _e88;
        let _e89 = frag_tex_coord0_1;
        param_4 = _e89;
        let _e90 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e90;
    }
    if override_type_3_1 {
        let _e91 = (*rgb_1);
        param_5 = _e91;
        let _e92 = frag_tex_coord1_1;
        param_6 = _e92;
        let _e93 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e93;
    }
    let _e94 = (*rgb_1);
    return _e94;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e86 = (*rgb_2);
    let _e89 = unnamed.worldLightParams[0u];
    boosted = (_e86 * _e89);
    let _e92 = boosted[0u];
    let _e94 = boosted[1u];
    let _e96 = boosted[2u];
    peak = max(_e92, max(_e94, _e96));
    let _e99 = peak;
    if (_e99 > 1f) {
        let _e101 = peak;
        let _e102 = boosted;
        boosted = (_e102 / vec3(_e101));
    }
    let _e105 = boosted;
    return _e105;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e87 = (*c_1);
    (*c_1) = max(_e87, vec3<f32>(0f, 0f, 0f));
    let _e89 = (*c_1);
    cutoff = (_e89 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e91 = (*c_1);
    lo = (_e91 / vec3(12.92f));
    let _e94 = (*c_1);
    hi = pow(((_e94 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e99 = hi;
    let _e100 = lo;
    let _e101 = cutoff;
    return mix(_e99, _e100, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e101));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

    let _e89 = (*role);
    let _e91 = (*role);
    let _e96 = unnamed.packed_indices[(_e89 / 4u)][(_e91 % 4u)];
    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e111 = (*uv);
    let _e112 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e106 >> bitcast<u32>(12i)) & 255u)], _e111);
    c_2 = _e112;
    let _e113 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e113))) == 0i) {
        let _e118 = c_2;
        param_7 = _e118.xyz;
        let _e120 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e120.x;
        c_2[1u] = _e120.y;
        c_2[2u] = _e120.z;
    }
    let _e127 = (*slot);
    if (lightmap_slot == (_e127 + 1i)) {
        let _e130 = c_2;
        param_8 = _e130.xyz;
        let _e132 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = c_2;
    return _e139;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var param_11: i32;
    var sampledColor1_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_15: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e105 = unnamed.packed_indices[0i][3u];
    let _e111 = unnamed.packed_indices[0i][3u];
    let _e116 = fog_tex_coord_1;
    let _e117 = textureSample(wired_bindless_images[(_e105 & 4095u)], wired_bindless_samplers[((_e111 >> bitcast<u32>(12i)) & 255u)], _e116);
    fog = _e117;
    param_9 = 0u;
    let _e118 = frag_tex_coord0_1;
    param_10 = _e118;
    param_11 = 0i;
    let _e119 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor0_ = _e119;
    param_12 = 1u;
    let _e120 = frag_tex_coord1_1;
    param_13 = _e120;
    param_14 = 1i;
    let _e121 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor1_ = _e121;
    let _e122 = sampledColor0_;
    color0_ = _e122;
    if override_type_3_2 {
        let _e123 = sampledColor1_;
        color1_ = _e123;
        let _e124 = color0_;
        let _e126 = color1_;
        let _e128 = (_e124.xyz + _e126.xyz);
        let _e130 = color0_[3u];
        let _e132 = color1_[3u];
        base = vec4<f32>(_e128.x, _e128.y, _e128.z, (_e130 * _e132));
    } else {
        if override_type_3_3 {
            let _e138 = sampledColor1_;
            color1_1 = _e138;
            let _e139 = color0_;
            let _e141 = color1_1;
            let _e143 = (_e139.xyz + _e141.xyz);
            let _e145 = color0_[3u];
            let _e147 = color1_1[3u];
            base = vec4<f32>(_e143.x, _e143.y, _e143.z, (_e145 * _e147));
        } else {
            let _e153 = sampledColor1_;
            color1_2 = _e153;
            let _e154 = color0_;
            let _e156 = color1_2;
            let _e158 = (_e154.xyz * _e156.xyz);
            base[0u] = _e158.x;
            base[1u] = _e158.y;
            base[2u] = _e158.z;
            let _e166 = color0_[3u];
            let _e168 = color1_2[3u];
            base[3u] = (_e166 * _e168);
        }
    }
    let _e171 = base;
    param_15 = _e171.xyz;
    let _e173 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e173.x;
    base[1u] = _e173.y;
    base[2u] = _e173.z;
    if override_type_3_4 {
        let _e182 = unnamed.worldLightParams[1u];
        wetness = clamp(_e182, 0f, 1f);
        let _e186 = unnamed.worldLightParams[2u];
        frost = clamp(_e186, 0f, 1f);
        let _e188 = base;
        luminance = dot(_e188.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e191 = wetness;
        let _e193 = base;
        let _e195 = (_e193.xyz * mix(1f, 0.82f, _e191));
        base[0u] = _e195.x;
        base[1u] = _e195.y;
        base[2u] = _e195.z;
        let _e202 = base;
        let _e204 = luminance;
        let _e206 = luminance;
        let _e208 = luminance;
        let _e210 = frost;
        let _e213 = mix(_e202.xyz, vec3<f32>((_e204 * 0.88f), (_e206 * 0.94f), _e208), vec3((_e210 * 0.55f)));
        base[0u] = _e213.x;
        base[1u] = _e213.y;
        base[2u] = _e213.z;
    }
    let _e222 = unnamed.materialFactors[0u];
    if (_e222 >= 0f) {
        let _e225 = unnamed.materialBaseColor;
        let _e226 = base;
        base = (_e226 * _e225);
    }
    let _e228 = color0_;
    let _e231 = unnamed.emissionRadiance;
    let _e234 = base;
    let _e236 = (_e234.xyz + (_e228.xyz * _e231.xyz));
    base[0u] = _e236.x;
    base[1u] = _e236.y;
    base[2u] = _e236.z;
    let _e243 = wired_advanced_fog_enabled_u0028_();
    if _e243 {
        let _e244 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e244;
        if override_type_3_5 {
            let _e245 = fogAmount;
            let _e247 = base;
            let _e249 = (_e247.xyz * (1f - _e245));
            base[0u] = _e249.x;
            base[1u] = _e249.y;
            base[2u] = _e249.z;
        } else {
            if override_type_3_6 {
                let _e256 = fogAmount;
                let _e258 = base;
                base = (_e258 * (1f - _e256));
            } else {
                if override_type_3_7 {
                    let _e260 = fogAmount;
                    let _e263 = base[3u];
                    base[3u] = (_e263 * (1f - _e260));
                } else {
                    let _e266 = base;
                    let _e269 = unnamed.advancedFogColorDensity;
                    let _e271 = fogAmount;
                    let _e273 = mix(_e266.xyz, _e269.xyz, vec3(_e271));
                    base[0u] = _e273.x;
                    base[1u] = _e273.y;
                    base[2u] = _e273.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e280 = base;
            let _e283 = fog[3u];
            let _e285 = (_e280.xyz * (1f - _e283));
            base[0u] = _e285.x;
            base[1u] = _e285.y;
            base[2u] = _e285.z;
        } else {
            if override_type_3_9 {
                let _e292 = base;
                let _e294 = fog[3u];
                base = (_e292 * (1f - _e294));
            } else {
                if override_type_3_10 {
                    let _e298 = base[3u];
                    let _e300 = fog[3u];
                    base[3u] = (_e298 * (1f - _e300));
                } else {
                    let _e304 = base;
                    let _e305 = fog;
                    let _e307 = unnamed.fogColor;
                    let _e310 = fog[3u];
                    base = mix(_e304, (_e305 * _e307), vec4(_e310));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e314 = base[3u];
        if (_e314 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e316 = base;
            let _e318 = base;
            if (dot(_e316.xyz, _e318.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e322 = base;
    out_color = _e322;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e11 = out_color;
    return _e11;
}
