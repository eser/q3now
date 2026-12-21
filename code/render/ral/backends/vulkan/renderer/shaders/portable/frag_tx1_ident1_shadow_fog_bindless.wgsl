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

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e93 = (*receiver);
    let _e94 = (*bias);
    z = (_e93 - _e94);
    let _e96 = (*worldDepth);
    let _e97 = z;
    world = select(1f, 0.88f, (_e96 < _e97));
    let _e100 = (*modelDepth);
    let _e101 = z;
    let _e102 = (_e100 >= _e101);
    phi_319_ = _e102;
    if !(_e102) {
        let _e104 = (*worldDepth);
        let _e105 = (*modelDepth);
        let _e107 = (*worldDepth);
        let _e108 = z;
        phi_319_ = ((_e104 > _e105) && (_e107 < _e108));
    }
    let _e112 = phi_319_;
    if _e112 {
        let _e113 = world;
        return _e113;
    }
    let _e114 = (*receiver);
    let _e115 = (*modelDepth);
    gap = ((_e114 - _e115) * 8192f);
    let _e118 = world;
    let _e119 = gap;
    return (_e118 * (0.48f + (0.52f * smoothstep(80f, 112f, _e119))));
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
        let _e98 = c;
        if (_e98 < 3i) {
            let _e100 = c;
            let _e103 = unnamed.cascadeMVP[_e100];
            let _e104 = (*worldPos);
            p = (_e103 * vec4<f32>(_e104.x, _e104.y, _e104.z, 1f)).xyz;
            let _e112 = p[0u];
            let _e115 = p[1u];
            let _e118 = (max(abs(_e112), abs(_e115)) >= 0.99f);
            phi_378_ = _e118;
            if !(_e118) {
                let _e121 = p[2u];
                phi_378_ = (_e121 <= 0f);
            }
            let _e124 = phi_378_;
            phi_385_ = _e124;
            if !(_e124) {
                let _e127 = p[2u];
                phi_385_ = (_e127 >= 1f);
            }
            let _e130 = phi_385_;
            if _e130 {
                continue;
            }
            let _e131 = c;
            (*outCascade) = _e131;
            let _e132 = p;
            let _e137 = vec2<i32>(((_e132.xy * 128f) + vec2(128f)));
            let _e138 = c;
            xy = vec3<i32>(_e137.x, _e137.y, _e138);
            let _e142 = xy;
            let _e148 = textureLoad(shadowMap, vec2<i32>(_e142.x, _e142.y), i32(_e142.z), 0i);
            world_1 = _e148.x;
            let _e150 = xy;
            let _e151 = (_e150 + vec3<i32>(256i, 0i, 0i));
            let _e157 = textureLoad(shadowMap, vec2<i32>(_e151.x, _e151.y), i32(_e151.z), 0i);
            model = _e157.x;
            let _e159 = c;
            let _e160 = c;
            let _e166 = world_1;
            param = _e166;
            let _e167 = model;
            param_1 = _e167;
            let _e169 = p[2u];
            param_2 = _e169;
            param_3 = ((1.5f + (f32((_e159 * _e160)) * 2f)) / 8192f);
            let _e170 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e170;
        } else {
            break;
        }
        continuing {
            let _e171 = c;
            c = (_e171 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e92 = (*rgb);
    let _e93 = shadowData_1;
    param_4 = _e93.xyz;
    let _e96 = shadowData_1[3u];
    param_5 = _e96;
    let _e97 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e98 = param_6;
    ignoredCascade = _e98;
    return (_e92 * _e97);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_3_ {
        let _e91 = (*rgb_1);
        param_7 = _e91;
        let _e92 = frag_tex_coord0_1;
        param_8 = _e92;
        let _e93 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e93;
    }
    if override_type_3_1 {
        let _e94 = (*rgb_1);
        param_9 = _e94;
        let _e95 = frag_tex_coord1_1;
        param_10 = _e95;
        let _e96 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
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
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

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
        param_11 = _e121.xyz;
        let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e123.x;
        c_2[1u] = _e123.y;
        c_2[2u] = _e123.z;
    }
    let _e130 = (*slot);
    if (lightmap_slot == (_e130 + 1i)) {
        let _e133 = c_2;
        param_12 = _e133.xyz;
        let _e135 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e135.x;
        c_2[1u] = _e135.y;
        c_2[2u] = _e135.z;
    }
    let _e142 = c_2;
    return _e142;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var sampledColor1_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_19: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e108 = unnamed.packed_indices[0i][3u];
    let _e114 = unnamed.packed_indices[0i][3u];
    let _e119 = fog_tex_coord_1;
    let _e120 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    fog = _e120;
    param_13 = 0u;
    let _e121 = frag_tex_coord0_1;
    param_14 = _e121;
    param_15 = 0i;
    let _e122 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e122;
    param_16 = 1u;
    let _e123 = frag_tex_coord1_1;
    param_17 = _e123;
    param_18 = 1i;
    let _e124 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e124;
    let _e125 = sampledColor0_;
    color0_ = _e125;
    if override_type_3_2 {
        let _e126 = sampledColor1_;
        color1_ = _e126;
        let _e127 = color0_;
        let _e129 = color1_;
        let _e131 = (_e127.xyz + _e129.xyz);
        let _e133 = color0_[3u];
        let _e135 = color1_[3u];
        base = vec4<f32>(_e131.x, _e131.y, _e131.z, (_e133 * _e135));
    } else {
        if override_type_3_3 {
            let _e141 = sampledColor1_;
            color1_1 = _e141;
            let _e142 = color0_;
            let _e144 = color1_1;
            let _e146 = (_e142.xyz + _e144.xyz);
            let _e148 = color0_[3u];
            let _e150 = color1_1[3u];
            base = vec4<f32>(_e146.x, _e146.y, _e146.z, (_e148 * _e150));
        } else {
            let _e156 = sampledColor1_;
            color1_2 = _e156;
            let _e157 = color0_;
            let _e159 = color1_2;
            let _e161 = (_e157.xyz * _e159.xyz);
            base[0u] = _e161.x;
            base[1u] = _e161.y;
            base[2u] = _e161.z;
            let _e169 = color0_[3u];
            let _e171 = color1_2[3u];
            base[3u] = (_e169 * _e171);
        }
    }
    let _e174 = base;
    param_19 = _e174.xyz;
    let _e176 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e176.x;
    base[1u] = _e176.y;
    base[2u] = _e176.z;
    if override_type_3_4 {
        let _e185 = unnamed.worldLightParams[1u];
        wetness = clamp(_e185, 0f, 1f);
        let _e189 = unnamed.worldLightParams[2u];
        frost = clamp(_e189, 0f, 1f);
        let _e191 = base;
        luminance = dot(_e191.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e194 = wetness;
        let _e196 = base;
        let _e198 = (_e196.xyz * mix(1f, 0.82f, _e194));
        base[0u] = _e198.x;
        base[1u] = _e198.y;
        base[2u] = _e198.z;
        let _e205 = base;
        let _e207 = luminance;
        let _e209 = luminance;
        let _e211 = luminance;
        let _e213 = frost;
        let _e216 = mix(_e205.xyz, vec3<f32>((_e207 * 0.88f), (_e209 * 0.94f), _e211), vec3((_e213 * 0.55f)));
        base[0u] = _e216.x;
        base[1u] = _e216.y;
        base[2u] = _e216.z;
    }
    let _e225 = unnamed.materialFactors[0u];
    if (_e225 >= 0f) {
        let _e228 = unnamed.materialBaseColor;
        let _e229 = base;
        base = (_e229 * _e228);
    }
    let _e231 = color0_;
    let _e234 = unnamed.emissionRadiance;
    let _e237 = base;
    let _e239 = (_e237.xyz + (_e231.xyz * _e234.xyz));
    base[0u] = _e239.x;
    base[1u] = _e239.y;
    base[2u] = _e239.z;
    let _e246 = wired_advanced_fog_enabled_u0028_();
    if _e246 {
        let _e247 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e247;
        if override_type_3_5 {
            let _e248 = fogAmount;
            let _e250 = base;
            let _e252 = (_e250.xyz * (1f - _e248));
            base[0u] = _e252.x;
            base[1u] = _e252.y;
            base[2u] = _e252.z;
        } else {
            if override_type_3_6 {
                let _e259 = fogAmount;
                let _e261 = base;
                base = (_e261 * (1f - _e259));
            } else {
                if override_type_3_7 {
                    let _e263 = fogAmount;
                    let _e266 = base[3u];
                    base[3u] = (_e266 * (1f - _e263));
                } else {
                    let _e269 = base;
                    let _e272 = unnamed.advancedFogColorDensity;
                    let _e274 = fogAmount;
                    let _e276 = mix(_e269.xyz, _e272.xyz, vec3(_e274));
                    base[0u] = _e276.x;
                    base[1u] = _e276.y;
                    base[2u] = _e276.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e283 = base;
            let _e286 = fog[3u];
            let _e288 = (_e283.xyz * (1f - _e286));
            base[0u] = _e288.x;
            base[1u] = _e288.y;
            base[2u] = _e288.z;
        } else {
            if override_type_3_9 {
                let _e295 = base;
                let _e297 = fog[3u];
                base = (_e295 * (1f - _e297));
            } else {
                if override_type_3_10 {
                    let _e301 = base[3u];
                    let _e303 = fog[3u];
                    base[3u] = (_e301 * (1f - _e303));
                } else {
                    let _e307 = base;
                    let _e308 = fog;
                    let _e310 = unnamed.fogColor;
                    let _e313 = fog[3u];
                    base = mix(_e307, (_e308 * _e310), vec4(_e313));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e317 = base[3u];
        if (_e317 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e319 = base;
            let _e321 = base;
            if (dot(_e319.xyz, _e321.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e325 = base;
    out_color = _e325;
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
