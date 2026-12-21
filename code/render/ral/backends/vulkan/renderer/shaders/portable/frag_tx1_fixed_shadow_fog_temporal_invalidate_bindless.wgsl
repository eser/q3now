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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_5: bool = (acff == 1i);
override override_type_6_6: bool = (acff == 2i);
override override_type_6_7: bool = (acff == 3i);
override override_type_6_8: bool = (acff == 1i);
override override_type_6_9: bool = (acff == 2i);
override override_type_6_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_11: bool = (discard_mode == 1i);
override override_type_6_12: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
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

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e102 = (*receiver);
    let _e103 = (*bias);
    z = (_e102 - _e103);
    let _e105 = (*worldDepth);
    let _e106 = z;
    world = select(1f, 0.88f, (_e105 < _e106));
    let _e109 = (*modelDepth);
    let _e110 = z;
    let _e111 = (_e109 >= _e110);
    phi_343_ = _e111;
    if !(_e111) {
        let _e113 = (*worldDepth);
        let _e114 = (*modelDepth);
        let _e116 = (*worldDepth);
        let _e117 = z;
        phi_343_ = ((_e113 > _e114) && (_e116 < _e117));
    }
    let _e121 = phi_343_;
    if _e121 {
        let _e122 = world;
        return _e122;
    }
    let _e123 = (*receiver);
    let _e124 = (*modelDepth);
    gap = ((_e123 - _e124) * 8192f);
    let _e127 = world;
    let _e128 = gap;
    return (_e127 * (0.48f + (0.52f * smoothstep(80f, 112f, _e128))));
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
        let _e107 = c;
        if (_e107 < 3i) {
            let _e109 = c;
            let _e112 = unnamed.cascadeMVP[_e109];
            let _e113 = (*worldPos);
            p = (_e112 * vec4<f32>(_e113.x, _e113.y, _e113.z, 1f)).xyz;
            let _e121 = p[0u];
            let _e124 = p[1u];
            let _e127 = (max(abs(_e121), abs(_e124)) >= 0.99f);
            phi_402_ = _e127;
            if !(_e127) {
                let _e130 = p[2u];
                phi_402_ = (_e130 <= 0f);
            }
            let _e133 = phi_402_;
            phi_409_ = _e133;
            if !(_e133) {
                let _e136 = p[2u];
                phi_409_ = (_e136 >= 1f);
            }
            let _e139 = phi_409_;
            if _e139 {
                continue;
            }
            let _e140 = c;
            (*outCascade) = _e140;
            let _e141 = p;
            let _e146 = vec2<i32>(((_e141.xy * 128f) + vec2(128f)));
            let _e147 = c;
            xy = vec3<i32>(_e146.x, _e146.y, _e147);
            let _e151 = xy;
            let _e157 = textureLoad(shadowMap, vec2<i32>(_e151.x, _e151.y), i32(_e151.z), 0i);
            world_1 = _e157.x;
            let _e159 = xy;
            let _e160 = (_e159 + vec3<i32>(256i, 0i, 0i));
            let _e166 = textureLoad(shadowMap, vec2<i32>(_e160.x, _e160.y), i32(_e160.z), 0i);
            model = _e166.x;
            let _e168 = c;
            let _e169 = c;
            let _e175 = world_1;
            param = _e175;
            let _e176 = model;
            param_1 = _e176;
            let _e178 = p[2u];
            param_2 = _e178;
            param_3 = ((1.5f + (f32((_e168 * _e169)) * 2f)) / 8192f);
            let _e179 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e179;
        } else {
            break;
        }
        continuing {
            let _e180 = c;
            c = (_e180 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e101 = (*rgb);
    let _e102 = shadowData_1;
    param_4 = _e102.xyz;
    let _e105 = shadowData_1[3u];
    param_5 = _e105;
    let _e106 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e107 = param_6;
    ignoredCascade = _e107;
    return (_e101 * _e106);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_6_ {
        let _e100 = (*rgb_1);
        param_7 = _e100;
        let _e101 = frag_tex_coord0_1;
        param_8 = _e101;
        let _e102 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e102;
    }
    if override_type_6_1 {
        let _e103 = (*rgb_1);
        param_9 = _e103;
        let _e104 = frag_tex_coord1_1;
        param_10 = _e104;
        let _e105 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e105;
    }
    let _e106 = (*rgb_1);
    return _e106;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e98 = (*rgb_2);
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
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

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
        param_11 = _e130.xyz;
        let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = (*slot);
    if (lightmap_slot == (_e139 + 1i)) {
        let _e142 = c_2;
        param_12 = _e142.xyz;
        let _e144 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e144.x;
        c_2[1u] = _e144.y;
        c_2[2u] = _e144.z;
    }
    let _e151 = c_2;
    return _e151;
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
    var frag_color: vec4<f32>;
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
    var param_20: f32;
    var param_21: vec4<f32>;

    let _e120 = unnamed.packed_indices[0i][3u];
    let _e126 = unnamed.packed_indices[0i][3u];
    let _e131 = fog_tex_coord_1;
    let _e132 = textureSample(wired_bindless_images[(_e120 & 4095u)], wired_bindless_samplers[((_e126 >> bitcast<u32>(12i)) & 255u)], _e131);
    fog = _e132;
    param_13 = 0u;
    let _e133 = frag_tex_coord0_1;
    param_14 = _e133;
    param_15 = 0i;
    let _e134 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e134;
    param_16 = 1u;
    let _e135 = frag_tex_coord1_1;
    param_17 = _e135;
    param_18 = 1i;
    let _e136 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e136;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e141 = sampledColor0_;
    let _e142 = frag_color;
    color0_ = (_e141 * _e142);
    if override_type_6_2 {
        let _e144 = sampledColor1_;
        color1_ = _e144;
        let _e145 = color0_;
        let _e147 = color1_;
        let _e149 = (_e145.xyz + _e147.xyz);
        let _e151 = color0_[3u];
        let _e153 = color1_[3u];
        base = vec4<f32>(_e149.x, _e149.y, _e149.z, (_e151 * _e153));
    } else {
        if override_type_6_3 {
            let _e159 = sampledColor1_;
            let _e160 = frag_color;
            color1_1 = (_e159 * _e160);
            let _e162 = color0_;
            let _e164 = color1_1;
            let _e166 = (_e162.xyz + _e164.xyz);
            let _e168 = color0_[3u];
            let _e170 = color1_1[3u];
            base = vec4<f32>(_e166.x, _e166.y, _e166.z, (_e168 * _e170));
        } else {
            let _e176 = sampledColor1_;
            let _e177 = frag_color;
            color1_2 = (_e176 * _e177);
            let _e179 = color0_;
            let _e181 = color1_2;
            let _e183 = (_e179.xyz * _e181.xyz);
            base[0u] = _e183.x;
            base[1u] = _e183.y;
            base[2u] = _e183.z;
            let _e191 = color0_[3u];
            let _e193 = color1_2[3u];
            base[3u] = (_e191 * _e193);
        }
    }
    let _e196 = base;
    param_19 = _e196.xyz;
    let _e198 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e198.x;
    base[1u] = _e198.y;
    base[2u] = _e198.z;
    if override_type_6_4 {
        let _e207 = unnamed.worldLightParams[1u];
        wetness = clamp(_e207, 0f, 1f);
        let _e211 = unnamed.worldLightParams[2u];
        frost = clamp(_e211, 0f, 1f);
        let _e213 = base;
        luminance = dot(_e213.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e216 = wetness;
        let _e218 = base;
        let _e220 = (_e218.xyz * mix(1f, 0.82f, _e216));
        base[0u] = _e220.x;
        base[1u] = _e220.y;
        base[2u] = _e220.z;
        let _e227 = base;
        let _e229 = luminance;
        let _e231 = luminance;
        let _e233 = luminance;
        let _e235 = frost;
        let _e238 = mix(_e227.xyz, vec3<f32>((_e229 * 0.88f), (_e231 * 0.94f), _e233), vec3((_e235 * 0.55f)));
        base[0u] = _e238.x;
        base[1u] = _e238.y;
        base[2u] = _e238.z;
    }
    let _e247 = unnamed.materialFactors[0u];
    if (_e247 >= 0f) {
        let _e250 = unnamed.materialBaseColor;
        let _e251 = base;
        base = (_e251 * _e250);
    }
    let _e253 = color0_;
    let _e256 = unnamed.emissionRadiance;
    let _e259 = base;
    let _e261 = (_e259.xyz + (_e253.xyz * _e256.xyz));
    base[0u] = _e261.x;
    base[1u] = _e261.y;
    base[2u] = _e261.z;
    let _e268 = wired_advanced_fog_enabled_u0028_();
    if _e268 {
        let _e269 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e269;
        if override_type_6_5 {
            let _e270 = fogAmount;
            let _e272 = base;
            let _e274 = (_e272.xyz * (1f - _e270));
            base[0u] = _e274.x;
            base[1u] = _e274.y;
            base[2u] = _e274.z;
        } else {
            if override_type_6_6 {
                let _e281 = fogAmount;
                let _e283 = base;
                base = (_e283 * (1f - _e281));
            } else {
                if override_type_6_7 {
                    let _e285 = fogAmount;
                    let _e288 = base[3u];
                    base[3u] = (_e288 * (1f - _e285));
                } else {
                    let _e291 = base;
                    let _e294 = unnamed.advancedFogColorDensity;
                    let _e296 = fogAmount;
                    let _e298 = mix(_e291.xyz, _e294.xyz, vec3(_e296));
                    base[0u] = _e298.x;
                    base[1u] = _e298.y;
                    base[2u] = _e298.z;
                }
            }
        }
    } else {
        if override_type_6_8 {
            let _e305 = base;
            let _e308 = fog[3u];
            let _e310 = (_e305.xyz * (1f - _e308));
            base[0u] = _e310.x;
            base[1u] = _e310.y;
            base[2u] = _e310.z;
        } else {
            if override_type_6_9 {
                let _e317 = base;
                let _e319 = fog[3u];
                base = (_e317 * (1f - _e319));
            } else {
                if override_type_6_10 {
                    let _e323 = base[3u];
                    let _e325 = fog[3u];
                    base[3u] = (_e323 * (1f - _e325));
                } else {
                    let _e329 = base;
                    let _e330 = fog;
                    let _e332 = unnamed.fogColor;
                    let _e335 = fog[3u];
                    base = mix(_e329, (_e330 * _e332), vec4(_e335));
                }
            }
        }
    }
    if override_type_6_11 {
        let _e339 = base[3u];
        if (_e339 == 0f) {
            discard;
        }
    } else {
        if override_type_6_12 {
            let _e341 = base;
            let _e343 = base;
            if (dot(_e341.xyz, _e343.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e347 = base;
    out_color = _e347;
    param_20 = 1f;
    let _e348 = base;
    param_21 = _e348;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_20), (&param_21));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
