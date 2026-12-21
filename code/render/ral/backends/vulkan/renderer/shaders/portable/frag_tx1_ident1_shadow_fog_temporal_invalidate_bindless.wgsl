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
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e96 = (*sceneColor)[0u];
    let _e98 = (*sceneColor)[1u];
    let _e100 = (*sceneColor)[2u];
    let _e105 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e96, max(_e98, _e100)), 0f, 1f), 0f, 0f, clamp(_e105, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e96 + 0.5f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e103 = fogType;
    let _e106 = fogType;
    return (((_e101 > 0.5f) && (_e103 >= 1i)) && (_e106 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e96 = wired_advanced_fog_enabled_u0028_();
    if !(_e96) {
        return 0f;
    }
    let _e99 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e99, 0.000001f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e104 + 0.5f));
    let _e107 = fogType_1;
    if (_e107 == 1i) {
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e111 <= 0f) {
            return 0f;
        }
        let _e113 = viewDepth;
        let _e116 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e113 / _e116), 0f, 1f);
    }
    let _e121 = unnamed.advancedFogColorDensity[3u];
    let _e123 = viewDepth;
    opticalDepth = (max(_e121, 0f) * _e123);
    let _e125 = fogType_1;
    if (_e125 == 2i) {
        let _e127 = opticalDepth;
        return clamp((1f - exp(-(_e127))), 0f, 1f);
    }
    let _e132 = opticalDepth;
    let _e133 = opticalDepth;
    return clamp((1f - exp(-((_e132 * _e133)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e100 = (*receiver);
    let _e101 = (*bias);
    z = (_e100 - _e101);
    let _e103 = (*worldDepth);
    let _e104 = z;
    world = select(1f, 0.88f, (_e103 < _e104));
    let _e107 = (*modelDepth);
    let _e108 = z;
    let _e109 = (_e107 >= _e108);
    phi_343_ = _e109;
    if !(_e109) {
        let _e111 = (*worldDepth);
        let _e112 = (*modelDepth);
        let _e114 = (*worldDepth);
        let _e115 = z;
        phi_343_ = ((_e111 > _e112) && (_e114 < _e115));
    }
    let _e119 = phi_343_;
    if _e119 {
        let _e120 = world;
        return _e120;
    }
    let _e121 = (*receiver);
    let _e122 = (*modelDepth);
    gap = ((_e121 - _e122) * 8192f);
    let _e125 = world;
    let _e126 = gap;
    return (_e125 * (0.48f + (0.52f * smoothstep(80f, 112f, _e126))));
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
        let _e105 = c;
        if (_e105 < 3i) {
            let _e107 = c;
            let _e110 = unnamed.cascadeMVP[_e107];
            let _e111 = (*worldPos);
            p = (_e110 * vec4<f32>(_e111.x, _e111.y, _e111.z, 1f)).xyz;
            let _e119 = p[0u];
            let _e122 = p[1u];
            let _e125 = (max(abs(_e119), abs(_e122)) >= 0.99f);
            phi_402_ = _e125;
            if !(_e125) {
                let _e128 = p[2u];
                phi_402_ = (_e128 <= 0f);
            }
            let _e131 = phi_402_;
            phi_409_ = _e131;
            if !(_e131) {
                let _e134 = p[2u];
                phi_409_ = (_e134 >= 1f);
            }
            let _e137 = phi_409_;
            if _e137 {
                continue;
            }
            let _e138 = c;
            (*outCascade) = _e138;
            let _e139 = p;
            let _e144 = vec2<i32>(((_e139.xy * 128f) + vec2(128f)));
            let _e145 = c;
            xy = vec3<i32>(_e144.x, _e144.y, _e145);
            let _e149 = xy;
            let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
            world_1 = _e155.x;
            let _e157 = xy;
            let _e158 = (_e157 + vec3<i32>(256i, 0i, 0i));
            let _e164 = textureLoad(shadowMap, vec2<i32>(_e158.x, _e158.y), i32(_e158.z), 0i);
            model = _e164.x;
            let _e166 = c;
            let _e167 = c;
            let _e173 = world_1;
            param = _e173;
            let _e174 = model;
            param_1 = _e174;
            let _e176 = p[2u];
            param_2 = _e176;
            param_3 = ((1.5f + (f32((_e166 * _e167)) * 2f)) / 8192f);
            let _e177 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e177;
        } else {
            break;
        }
        continuing {
            let _e178 = c;
            c = (_e178 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e99 = (*rgb);
    let _e100 = shadowData_1;
    param_4 = _e100.xyz;
    let _e103 = shadowData_1[3u];
    param_5 = _e103;
    let _e104 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e105 = param_6;
    ignoredCascade = _e105;
    return (_e99 * _e104);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_6_ {
        let _e98 = (*rgb_1);
        param_7 = _e98;
        let _e99 = frag_tex_coord0_1;
        param_8 = _e99;
        let _e100 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e100;
    }
    if override_type_6_1 {
        let _e101 = (*rgb_1);
        param_9 = _e101;
        let _e102 = frag_tex_coord1_1;
        param_10 = _e102;
        let _e103 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e103;
    }
    let _e104 = (*rgb_1);
    return _e104;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e96 = (*rgb_2);
    let _e99 = unnamed.worldLightParams[0u];
    boosted = (_e96 * _e99);
    let _e102 = boosted[0u];
    let _e104 = boosted[1u];
    let _e106 = boosted[2u];
    peak = max(_e102, max(_e104, _e106));
    let _e109 = peak;
    if (_e109 > 1f) {
        let _e111 = peak;
        let _e112 = boosted;
        boosted = (_e112 / vec3(_e111));
    }
    let _e115 = boosted;
    return _e115;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e97 = (*c_1);
    (*c_1) = max(_e97, vec3<f32>(0f, 0f, 0f));
    let _e99 = (*c_1);
    cutoff = (_e99 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e101 = (*c_1);
    lo = (_e101 / vec3(12.92f));
    let _e104 = (*c_1);
    hi = pow(((_e104 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e109 = hi;
    let _e110 = lo;
    let _e111 = cutoff;
    return mix(_e109, _e110, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e111));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e109 = (*role);
    let _e111 = (*role);
    let _e116 = unnamed.packed_indices[(_e109 / 4u)][(_e111 % 4u)];
    let _e121 = (*uv);
    let _e122 = textureSample(wired_bindless_images[(_e106 & 4095u)], wired_bindless_samplers[((_e116 >> bitcast<u32>(12i)) & 255u)], _e121);
    c_2 = _e122;
    let _e123 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e123))) == 0i) {
        let _e128 = c_2;
        param_11 = _e128.xyz;
        let _e130 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e130.x;
        c_2[1u] = _e130.y;
        c_2[2u] = _e130.z;
    }
    let _e137 = (*slot);
    if (lightmap_slot == (_e137 + 1i)) {
        let _e140 = c_2;
        param_12 = _e140.xyz;
        let _e142 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e142.x;
        c_2[1u] = _e142.y;
        c_2[2u] = _e142.z;
    }
    let _e149 = c_2;
    return _e149;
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
    var param_20: f32;
    var param_21: vec4<f32>;

    let _e117 = unnamed.packed_indices[0i][3u];
    let _e123 = unnamed.packed_indices[0i][3u];
    let _e128 = fog_tex_coord_1;
    let _e129 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    fog = _e129;
    param_13 = 0u;
    let _e130 = frag_tex_coord0_1;
    param_14 = _e130;
    param_15 = 0i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e131;
    param_16 = 1u;
    let _e132 = frag_tex_coord1_1;
    param_17 = _e132;
    param_18 = 1i;
    let _e133 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e133;
    let _e134 = sampledColor0_;
    color0_ = _e134;
    if override_type_6_2 {
        let _e135 = sampledColor1_;
        color1_ = _e135;
        let _e136 = color0_;
        let _e138 = color1_;
        let _e140 = (_e136.xyz + _e138.xyz);
        let _e142 = color0_[3u];
        let _e144 = color1_[3u];
        base = vec4<f32>(_e140.x, _e140.y, _e140.z, (_e142 * _e144));
    } else {
        if override_type_6_3 {
            let _e150 = sampledColor1_;
            color1_1 = _e150;
            let _e151 = color0_;
            let _e153 = color1_1;
            let _e155 = (_e151.xyz + _e153.xyz);
            let _e157 = color0_[3u];
            let _e159 = color1_1[3u];
            base = vec4<f32>(_e155.x, _e155.y, _e155.z, (_e157 * _e159));
        } else {
            let _e165 = sampledColor1_;
            color1_2 = _e165;
            let _e166 = color0_;
            let _e168 = color1_2;
            let _e170 = (_e166.xyz * _e168.xyz);
            base[0u] = _e170.x;
            base[1u] = _e170.y;
            base[2u] = _e170.z;
            let _e178 = color0_[3u];
            let _e180 = color1_2[3u];
            base[3u] = (_e178 * _e180);
        }
    }
    let _e183 = base;
    param_19 = _e183.xyz;
    let _e185 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e185.x;
    base[1u] = _e185.y;
    base[2u] = _e185.z;
    if override_type_6_4 {
        let _e194 = unnamed.worldLightParams[1u];
        wetness = clamp(_e194, 0f, 1f);
        let _e198 = unnamed.worldLightParams[2u];
        frost = clamp(_e198, 0f, 1f);
        let _e200 = base;
        luminance = dot(_e200.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e203 = wetness;
        let _e205 = base;
        let _e207 = (_e205.xyz * mix(1f, 0.82f, _e203));
        base[0u] = _e207.x;
        base[1u] = _e207.y;
        base[2u] = _e207.z;
        let _e214 = base;
        let _e216 = luminance;
        let _e218 = luminance;
        let _e220 = luminance;
        let _e222 = frost;
        let _e225 = mix(_e214.xyz, vec3<f32>((_e216 * 0.88f), (_e218 * 0.94f), _e220), vec3((_e222 * 0.55f)));
        base[0u] = _e225.x;
        base[1u] = _e225.y;
        base[2u] = _e225.z;
    }
    let _e234 = unnamed.materialFactors[0u];
    if (_e234 >= 0f) {
        let _e237 = unnamed.materialBaseColor;
        let _e238 = base;
        base = (_e238 * _e237);
    }
    let _e240 = color0_;
    let _e243 = unnamed.emissionRadiance;
    let _e246 = base;
    let _e248 = (_e246.xyz + (_e240.xyz * _e243.xyz));
    base[0u] = _e248.x;
    base[1u] = _e248.y;
    base[2u] = _e248.z;
    let _e255 = wired_advanced_fog_enabled_u0028_();
    if _e255 {
        let _e256 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e256;
        if override_type_6_5 {
            let _e257 = fogAmount;
            let _e259 = base;
            let _e261 = (_e259.xyz * (1f - _e257));
            base[0u] = _e261.x;
            base[1u] = _e261.y;
            base[2u] = _e261.z;
        } else {
            if override_type_6_6 {
                let _e268 = fogAmount;
                let _e270 = base;
                base = (_e270 * (1f - _e268));
            } else {
                if override_type_6_7 {
                    let _e272 = fogAmount;
                    let _e275 = base[3u];
                    base[3u] = (_e275 * (1f - _e272));
                } else {
                    let _e278 = base;
                    let _e281 = unnamed.advancedFogColorDensity;
                    let _e283 = fogAmount;
                    let _e285 = mix(_e278.xyz, _e281.xyz, vec3(_e283));
                    base[0u] = _e285.x;
                    base[1u] = _e285.y;
                    base[2u] = _e285.z;
                }
            }
        }
    } else {
        if override_type_6_8 {
            let _e292 = base;
            let _e295 = fog[3u];
            let _e297 = (_e292.xyz * (1f - _e295));
            base[0u] = _e297.x;
            base[1u] = _e297.y;
            base[2u] = _e297.z;
        } else {
            if override_type_6_9 {
                let _e304 = base;
                let _e306 = fog[3u];
                base = (_e304 * (1f - _e306));
            } else {
                if override_type_6_10 {
                    let _e310 = base[3u];
                    let _e312 = fog[3u];
                    base[3u] = (_e310 * (1f - _e312));
                } else {
                    let _e316 = base;
                    let _e317 = fog;
                    let _e319 = unnamed.fogColor;
                    let _e322 = fog[3u];
                    base = mix(_e316, (_e317 * _e319), vec4(_e322));
                }
            }
        }
    }
    if override_type_6_11 {
        let _e326 = base[3u];
        if (_e326 == 0f) {
            discard;
        }
    } else {
        if override_type_6_12 {
            let _e328 = base;
            let _e330 = base;
            if (dot(_e328.xyz, _e330.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e334 = base;
    out_color = _e334;
    param_20 = 1f;
    let _e335 = base;
    param_21 = _e335;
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
