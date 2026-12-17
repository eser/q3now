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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
        let _e94 = c;
        if (_e94 < 3i) {
            let _e96 = c;
            let _e99 = unnamed.cascadeMVP[_e96];
            let _e100 = (*worldPos);
            p = (_e99 * vec4<f32>(_e100.x, _e100.y, _e100.z, 1f)).xyz;
            let _e108 = p[0u];
            let _e111 = p[1u];
            let _e114 = (max(abs(_e108), abs(_e111)) >= 0.99f);
            phi_325_ = _e114;
            if !(_e114) {
                let _e117 = p[2u];
                phi_325_ = (_e117 <= 0f);
            }
            let _e120 = phi_325_;
            phi_332_ = _e120;
            if !(_e120) {
                let _e123 = p[2u];
                phi_332_ = (_e123 >= 1f);
            }
            let _e126 = phi_332_;
            if _e126 {
                continue;
            }
            let _e127 = c;
            (*outCascade) = _e127;
            let _e128 = p;
            let _e133 = vec2<i32>(((_e128.xy * 128f) + vec2(128f)));
            let _e134 = c;
            xy = vec3<i32>(_e133.x, _e133.y, _e134);
            let _e139 = p[2u];
            let _e140 = c;
            let _e141 = c;
            z = (_e139 - ((1.5f + (f32((_e140 * _e141)) * 2f)) / 8192f));
            let _e148 = xy;
            let _e154 = textureLoad(shadowMap, vec2<i32>(_e148.x, _e148.y), i32(_e148.z), 0i);
            let _e156 = z;
            world = select(1f, 0.88f, (_e154.x < _e156));
            let _e159 = xy;
            let _e160 = (_e159 + vec3<i32>(256i, 0i, 0i));
            let _e166 = textureLoad(shadowMap, vec2<i32>(_e160.x, _e160.y), i32(_e160.z), 0i);
            let _e168 = z;
            model = select(1f, 0.48f, (_e166.x < _e168));
            let _e171 = world;
            let _e172 = model;
            return (_e171 * _e172);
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
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e91 = (*rgb);
    let _e92 = shadowData_1;
    param = _e92.xyz;
    let _e95 = shadowData_1[3u];
    param_1 = _e95;
    let _e96 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e97 = param_2;
    ignoredCascade = _e97;
    return (_e91 * _e96);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_3_ {
        let _e90 = (*rgb_1);
        param_3 = _e90;
        let _e91 = frag_tex_coord0_1;
        param_4 = _e91;
        let _e92 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e92;
    }
    if override_type_3_1 {
        let _e93 = (*rgb_1);
        param_5 = _e93;
        let _e94 = frag_tex_coord1_1;
        param_6 = _e94;
        let _e95 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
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
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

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
        param_7 = _e120.xyz;
        let _e122 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e122.x;
        c_2[1u] = _e122.y;
        c_2[2u] = _e122.z;
    }
    let _e129 = (*slot);
    if (lightmap_slot == (_e129 + 1i)) {
        let _e132 = c_2;
        param_8 = _e132.xyz;
        let _e134 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e134.x;
        c_2[1u] = _e134.y;
        c_2[2u] = _e134.z;
    }
    let _e141 = c_2;
    return _e141;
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
    var frag_color: vec4<f32>;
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

    let _e108 = unnamed.packed_indices[0i][3u];
    let _e114 = unnamed.packed_indices[0i][3u];
    let _e119 = fog_tex_coord_1;
    let _e120 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    fog = _e120;
    param_9 = 0u;
    let _e121 = frag_tex_coord0_1;
    param_10 = _e121;
    param_11 = 0i;
    let _e122 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor0_ = _e122;
    param_12 = 1u;
    let _e123 = frag_tex_coord1_1;
    param_13 = _e123;
    param_14 = 1i;
    let _e124 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor1_ = _e124;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e129 = sampledColor0_;
    let _e130 = frag_color;
    color0_ = (_e129 * _e130);
    if override_type_3_2 {
        let _e132 = sampledColor1_;
        color1_ = _e132;
        let _e133 = color0_;
        let _e135 = color1_;
        let _e137 = (_e133.xyz + _e135.xyz);
        let _e139 = color0_[3u];
        let _e141 = color1_[3u];
        base = vec4<f32>(_e137.x, _e137.y, _e137.z, (_e139 * _e141));
    } else {
        if override_type_3_3 {
            let _e147 = sampledColor1_;
            let _e148 = frag_color;
            color1_1 = (_e147 * _e148);
            let _e150 = color0_;
            let _e152 = color1_1;
            let _e154 = (_e150.xyz + _e152.xyz);
            let _e156 = color0_[3u];
            let _e158 = color1_1[3u];
            base = vec4<f32>(_e154.x, _e154.y, _e154.z, (_e156 * _e158));
        } else {
            let _e164 = sampledColor1_;
            let _e165 = frag_color;
            color1_2 = (_e164 * _e165);
            let _e167 = color0_;
            let _e169 = color1_2;
            let _e171 = (_e167.xyz * _e169.xyz);
            base[0u] = _e171.x;
            base[1u] = _e171.y;
            base[2u] = _e171.z;
            let _e179 = color0_[3u];
            let _e181 = color1_2[3u];
            base[3u] = (_e179 * _e181);
        }
    }
    let _e184 = base;
    param_15 = _e184.xyz;
    let _e186 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e186.x;
    base[1u] = _e186.y;
    base[2u] = _e186.z;
    if override_type_3_4 {
        let _e195 = unnamed.worldLightParams[1u];
        wetness = clamp(_e195, 0f, 1f);
        let _e199 = unnamed.worldLightParams[2u];
        frost = clamp(_e199, 0f, 1f);
        let _e201 = base;
        luminance = dot(_e201.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e204 = wetness;
        let _e206 = base;
        let _e208 = (_e206.xyz * mix(1f, 0.82f, _e204));
        base[0u] = _e208.x;
        base[1u] = _e208.y;
        base[2u] = _e208.z;
        let _e215 = base;
        let _e217 = luminance;
        let _e219 = luminance;
        let _e221 = luminance;
        let _e223 = frost;
        let _e226 = mix(_e215.xyz, vec3<f32>((_e217 * 0.88f), (_e219 * 0.94f), _e221), vec3((_e223 * 0.55f)));
        base[0u] = _e226.x;
        base[1u] = _e226.y;
        base[2u] = _e226.z;
    }
    let _e235 = unnamed.materialFactors[0u];
    if (_e235 >= 0f) {
        let _e238 = unnamed.materialBaseColor;
        let _e239 = base;
        base = (_e239 * _e238);
    }
    let _e241 = color0_;
    let _e244 = unnamed.emissionRadiance;
    let _e247 = base;
    let _e249 = (_e247.xyz + (_e241.xyz * _e244.xyz));
    base[0u] = _e249.x;
    base[1u] = _e249.y;
    base[2u] = _e249.z;
    let _e256 = wired_advanced_fog_enabled_u0028_();
    if _e256 {
        let _e257 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e257;
        if override_type_3_5 {
            let _e258 = fogAmount;
            let _e260 = base;
            let _e262 = (_e260.xyz * (1f - _e258));
            base[0u] = _e262.x;
            base[1u] = _e262.y;
            base[2u] = _e262.z;
        } else {
            if override_type_3_6 {
                let _e269 = fogAmount;
                let _e271 = base;
                base = (_e271 * (1f - _e269));
            } else {
                if override_type_3_7 {
                    let _e273 = fogAmount;
                    let _e276 = base[3u];
                    base[3u] = (_e276 * (1f - _e273));
                } else {
                    let _e279 = base;
                    let _e282 = unnamed.advancedFogColorDensity;
                    let _e284 = fogAmount;
                    let _e286 = mix(_e279.xyz, _e282.xyz, vec3(_e284));
                    base[0u] = _e286.x;
                    base[1u] = _e286.y;
                    base[2u] = _e286.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e293 = base;
            let _e296 = fog[3u];
            let _e298 = (_e293.xyz * (1f - _e296));
            base[0u] = _e298.x;
            base[1u] = _e298.y;
            base[2u] = _e298.z;
        } else {
            if override_type_3_9 {
                let _e305 = base;
                let _e307 = fog[3u];
                base = (_e305 * (1f - _e307));
            } else {
                if override_type_3_10 {
                    let _e311 = base[3u];
                    let _e313 = fog[3u];
                    base[3u] = (_e311 * (1f - _e313));
                } else {
                    let _e317 = base;
                    let _e318 = fog;
                    let _e320 = unnamed.fogColor;
                    let _e323 = fog[3u];
                    base = mix(_e317, (_e318 * _e320), vec4(_e323));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e327 = base[3u];
        if (_e327 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e329 = base;
            let _e331 = base;
            if (dot(_e329.xyz, _e331.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e335 = base;
    out_color = _e335;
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
