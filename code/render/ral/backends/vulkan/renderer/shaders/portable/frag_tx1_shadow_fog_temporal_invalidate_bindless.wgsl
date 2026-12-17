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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e94 = (*sceneColor)[0u];
    let _e96 = (*sceneColor)[1u];
    let _e98 = (*sceneColor)[2u];
    let _e103 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e94, max(_e96, _e98)), 0f, 1f), 0f, 0f, clamp(_e103, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e94 + 0.5f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e101 = fogType;
    let _e104 = fogType;
    return (((_e99 > 0.5f) && (_e101 >= 1i)) && (_e104 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e94 = wired_advanced_fog_enabled_u0028_();
    if !(_e94) {
        return 0f;
    }
    let _e97 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e97, 0.000001f));
    let _e102 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e102 + 0.5f));
    let _e105 = fogType_1;
    if (_e105 == 1i) {
        let _e109 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e109 <= 0f) {
            return 0f;
        }
        let _e111 = viewDepth;
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e111 / _e114), 0f, 1f);
    }
    let _e119 = unnamed.advancedFogColorDensity[3u];
    let _e121 = viewDepth;
    opticalDepth = (max(_e119, 0f) * _e121);
    let _e123 = fogType_1;
    if (_e123 == 2i) {
        let _e125 = opticalDepth;
        return clamp((1f - exp(-(_e125))), 0f, 1f);
    }
    let _e130 = opticalDepth;
    let _e131 = opticalDepth;
    return clamp((1f - exp(-((_e130 * _e131)))), 0f, 1f);
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_349_: bool;
    var phi_356_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e100 = c;
        if (_e100 < 3i) {
            let _e102 = c;
            let _e105 = unnamed.cascadeMVP[_e102];
            let _e106 = (*worldPos);
            p = (_e105 * vec4<f32>(_e106.x, _e106.y, _e106.z, 1f)).xyz;
            let _e114 = p[0u];
            let _e117 = p[1u];
            let _e120 = (max(abs(_e114), abs(_e117)) >= 0.99f);
            phi_349_ = _e120;
            if !(_e120) {
                let _e123 = p[2u];
                phi_349_ = (_e123 <= 0f);
            }
            let _e126 = phi_349_;
            phi_356_ = _e126;
            if !(_e126) {
                let _e129 = p[2u];
                phi_356_ = (_e129 >= 1f);
            }
            let _e132 = phi_356_;
            if _e132 {
                continue;
            }
            let _e133 = c;
            (*outCascade) = _e133;
            let _e134 = p;
            let _e139 = vec2<i32>(((_e134.xy * 128f) + vec2(128f)));
            let _e140 = c;
            xy = vec3<i32>(_e139.x, _e139.y, _e140);
            let _e145 = p[2u];
            let _e146 = c;
            let _e147 = c;
            z = (_e145 - ((1.5f + (f32((_e146 * _e147)) * 2f)) / 8192f));
            let _e154 = xy;
            let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
            let _e162 = z;
            world = select(1f, 0.88f, (_e160.x < _e162));
            let _e165 = xy;
            let _e166 = (_e165 + vec3<i32>(256i, 0i, 0i));
            let _e172 = textureLoad(shadowMap, vec2<i32>(_e166.x, _e166.y), i32(_e166.z), 0i);
            let _e174 = z;
            model = select(1f, 0.48f, (_e172.x < _e174));
            let _e177 = world;
            let _e178 = model;
            return (_e177 * _e178);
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
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e97 = (*rgb);
    let _e98 = shadowData_1;
    param = _e98.xyz;
    let _e101 = shadowData_1[3u];
    param_1 = _e101;
    let _e102 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e103 = param_2;
    ignoredCascade = _e103;
    return (_e97 * _e102);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_6_ {
        let _e96 = (*rgb_1);
        param_3 = _e96;
        let _e97 = frag_tex_coord0_1;
        param_4 = _e97;
        let _e98 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e98;
    }
    if override_type_6_1 {
        let _e99 = (*rgb_1);
        param_5 = _e99;
        let _e100 = frag_tex_coord1_1;
        param_6 = _e100;
        let _e101 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e101;
    }
    let _e102 = (*rgb_1);
    return _e102;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e94 = (*rgb_2);
    let _e97 = unnamed.worldLightParams[0u];
    boosted = (_e94 * _e97);
    let _e100 = boosted[0u];
    let _e102 = boosted[1u];
    let _e104 = boosted[2u];
    peak = max(_e100, max(_e102, _e104));
    let _e107 = peak;
    if (_e107 > 1f) {
        let _e109 = peak;
        let _e110 = boosted;
        boosted = (_e110 / vec3(_e109));
    }
    let _e113 = boosted;
    return _e113;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e95 = (*c_1);
    (*c_1) = max(_e95, vec3<f32>(0f, 0f, 0f));
    let _e97 = (*c_1);
    cutoff = (_e97 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e99 = (*c_1);
    lo = (_e99 / vec3(12.92f));
    let _e102 = (*c_1);
    hi = pow(((_e102 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e107 = hi;
    let _e108 = lo;
    let _e109 = cutoff;
    return mix(_e107, _e108, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e109));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

    let _e97 = (*role);
    let _e99 = (*role);
    let _e104 = unnamed.packed_indices[(_e97 / 4u)][(_e99 % 4u)];
    let _e107 = (*role);
    let _e109 = (*role);
    let _e114 = unnamed.packed_indices[(_e107 / 4u)][(_e109 % 4u)];
    let _e119 = (*uv);
    let _e120 = textureSample(wired_bindless_images[(_e104 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    c_2 = _e120;
    let _e121 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e121))) == 0i) {
        let _e126 = c_2;
        param_7 = _e126.xyz;
        let _e128 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e128.x;
        c_2[1u] = _e128.y;
        c_2[2u] = _e128.z;
    }
    let _e135 = (*slot);
    if (lightmap_slot == (_e135 + 1i)) {
        let _e138 = c_2;
        param_8 = _e138.xyz;
        let _e140 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e140.x;
        c_2[1u] = _e140.y;
        c_2[2u] = _e140.z;
    }
    let _e147 = c_2;
    return _e147;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_9: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_10: u32;
    var param_11: vec2<f32>;
    var param_12: i32;
    var sampledColor1_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_16: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_17: f32;
    var param_18: vec4<f32>;

    let _e117 = unnamed.packed_indices[0i][3u];
    let _e123 = unnamed.packed_indices[0i][3u];
    let _e128 = fog_tex_coord_1;
    let _e129 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    fog = _e129;
    let _e130 = frag_color0In_1;
    param_9 = _e130.xyz;
    let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_9));
    let _e134 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e132.x, _e132.y, _e132.z, _e134);
    param_10 = 0u;
    let _e139 = frag_tex_coord0_1;
    param_11 = _e139;
    param_12 = 0i;
    let _e140 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e140;
    param_13 = 1u;
    let _e141 = frag_tex_coord1_1;
    param_14 = _e141;
    param_15 = 1i;
    let _e142 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e142;
    let _e143 = sampledColor0_;
    let _e144 = frag_color0_;
    color0_ = (_e143 * _e144);
    if override_type_6_2 {
        let _e146 = sampledColor1_;
        color1_ = _e146;
        let _e147 = color0_;
        let _e149 = color1_;
        let _e151 = (_e147.xyz + _e149.xyz);
        let _e153 = color0_[3u];
        let _e155 = color1_[3u];
        base = vec4<f32>(_e151.x, _e151.y, _e151.z, (_e153 * _e155));
    } else {
        if override_type_6_3 {
            let _e161 = sampledColor1_;
            let _e162 = frag_color0_;
            color1_1 = (_e161 * _e162);
            let _e164 = color0_;
            let _e166 = color1_1;
            let _e168 = (_e164.xyz + _e166.xyz);
            let _e170 = color0_[3u];
            let _e172 = color1_1[3u];
            base = vec4<f32>(_e168.x, _e168.y, _e168.z, (_e170 * _e172));
        } else {
            let _e178 = sampledColor1_;
            color1_2 = _e178;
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
    param_16 = _e196.xyz;
    let _e198 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_16));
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
    param_17 = 1f;
    let _e348 = base;
    param_18 = _e348;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_17), (&param_18));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
