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
    let _e93 = (*sceneColor)[0u];
    let _e95 = (*sceneColor)[1u];
    let _e97 = (*sceneColor)[2u];
    let _e102 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e93, max(_e95, _e97)), 0f, 1f), 0f, 0f, clamp(_e102, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e93 + 0.5f));
    let _e98 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e100 = fogType;
    let _e103 = fogType;
    return (((_e98 > 0.5f) && (_e100 >= 1i)) && (_e103 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e93 = wired_advanced_fog_enabled_u0028_();
    if !(_e93) {
        return 0f;
    }
    let _e96 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e96, 0.000001f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e101 + 0.5f));
    let _e104 = fogType_1;
    if (_e104 == 1i) {
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e108 <= 0f) {
            return 0f;
        }
        let _e110 = viewDepth;
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e110 / _e113), 0f, 1f);
    }
    let _e118 = unnamed.advancedFogColorDensity[3u];
    let _e120 = viewDepth;
    opticalDepth = (max(_e118, 0f) * _e120);
    let _e122 = fogType_1;
    if (_e122 == 2i) {
        let _e124 = opticalDepth;
        return clamp((1f - exp(-(_e124))), 0f, 1f);
    }
    let _e129 = opticalDepth;
    let _e130 = opticalDepth;
    return clamp((1f - exp(-((_e129 * _e130)))), 0f, 1f);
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
        let _e99 = c;
        if (_e99 < 3i) {
            let _e101 = c;
            let _e104 = unnamed.cascadeMVP[_e101];
            let _e105 = (*worldPos);
            p = (_e104 * vec4<f32>(_e105.x, _e105.y, _e105.z, 1f)).xyz;
            let _e113 = p[0u];
            let _e116 = p[1u];
            let _e119 = (max(abs(_e113), abs(_e116)) >= 0.99f);
            phi_349_ = _e119;
            if !(_e119) {
                let _e122 = p[2u];
                phi_349_ = (_e122 <= 0f);
            }
            let _e125 = phi_349_;
            phi_356_ = _e125;
            if !(_e125) {
                let _e128 = p[2u];
                phi_356_ = (_e128 >= 1f);
            }
            let _e131 = phi_356_;
            if _e131 {
                continue;
            }
            let _e132 = c;
            (*outCascade) = _e132;
            let _e133 = p;
            let _e138 = vec2<i32>(((_e133.xy * 128f) + vec2(128f)));
            let _e139 = c;
            xy = vec3<i32>(_e138.x, _e138.y, _e139);
            let _e144 = p[2u];
            let _e145 = c;
            let _e146 = c;
            z = (_e144 - ((1.5f + (f32((_e145 * _e146)) * 2f)) / 8192f));
            let _e153 = xy;
            let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
            let _e161 = z;
            world = select(1f, 0.88f, (_e159.x < _e161));
            let _e164 = xy;
            let _e165 = (_e164 + vec3<i32>(256i, 0i, 0i));
            let _e171 = textureLoad(shadowMap, vec2<i32>(_e165.x, _e165.y), i32(_e165.z), 0i);
            let _e173 = z;
            model = select(1f, 0.48f, (_e171.x < _e173));
            let _e176 = world;
            let _e177 = model;
            return (_e176 * _e177);
        } else {
            break;
        }
        continuing {
            let _e179 = c;
            c = (_e179 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e96 = (*rgb);
    let _e97 = shadowData_1;
    param = _e97.xyz;
    let _e100 = shadowData_1[3u];
    param_1 = _e100;
    let _e101 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e102 = param_2;
    ignoredCascade = _e102;
    return (_e96 * _e101);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_6_ {
        let _e95 = (*rgb_1);
        param_3 = _e95;
        let _e96 = frag_tex_coord0_1;
        param_4 = _e96;
        let _e97 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e97;
    }
    if override_type_6_1 {
        let _e98 = (*rgb_1);
        param_5 = _e98;
        let _e99 = frag_tex_coord1_1;
        param_6 = _e99;
        let _e100 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e100;
    }
    let _e101 = (*rgb_1);
    return _e101;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e93 = (*rgb_2);
    let _e96 = unnamed.worldLightParams[0u];
    boosted = (_e93 * _e96);
    let _e99 = boosted[0u];
    let _e101 = boosted[1u];
    let _e103 = boosted[2u];
    peak = max(_e99, max(_e101, _e103));
    let _e106 = peak;
    if (_e106 > 1f) {
        let _e108 = peak;
        let _e109 = boosted;
        boosted = (_e109 / vec3(_e108));
    }
    let _e112 = boosted;
    return _e112;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e94 = (*c_1);
    (*c_1) = max(_e94, vec3<f32>(0f, 0f, 0f));
    let _e96 = (*c_1);
    cutoff = (_e96 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e98 = (*c_1);
    lo = (_e98 / vec3(12.92f));
    let _e101 = (*c_1);
    hi = pow(((_e101 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e106 = hi;
    let _e107 = lo;
    let _e108 = cutoff;
    return mix(_e106, _e107, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e108));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

    let _e96 = (*role);
    let _e98 = (*role);
    let _e103 = unnamed.packed_indices[(_e96 / 4u)][(_e98 % 4u)];
    let _e106 = (*role);
    let _e108 = (*role);
    let _e113 = unnamed.packed_indices[(_e106 / 4u)][(_e108 % 4u)];
    let _e118 = (*uv);
    let _e119 = textureSample(wired_bindless_images[(_e103 & 4095u)], wired_bindless_samplers[((_e113 >> bitcast<u32>(12i)) & 255u)], _e118);
    c_2 = _e119;
    let _e120 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e120))) == 0i) {
        let _e125 = c_2;
        param_7 = _e125.xyz;
        let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e127.x;
        c_2[1u] = _e127.y;
        c_2[2u] = _e127.z;
    }
    let _e134 = (*slot);
    if (lightmap_slot == (_e134 + 1i)) {
        let _e137 = c_2;
        param_8 = _e137.xyz;
        let _e139 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e139.x;
        c_2[1u] = _e139.y;
        c_2[2u] = _e139.z;
    }
    let _e146 = c_2;
    return _e146;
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
    var param_16: f32;
    var param_17: vec4<f32>;

    let _e114 = unnamed.packed_indices[0i][3u];
    let _e120 = unnamed.packed_indices[0i][3u];
    let _e125 = fog_tex_coord_1;
    let _e126 = textureSample(wired_bindless_images[(_e114 & 4095u)], wired_bindless_samplers[((_e120 >> bitcast<u32>(12i)) & 255u)], _e125);
    fog = _e126;
    param_9 = 0u;
    let _e127 = frag_tex_coord0_1;
    param_10 = _e127;
    param_11 = 0i;
    let _e128 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor0_ = _e128;
    param_12 = 1u;
    let _e129 = frag_tex_coord1_1;
    param_13 = _e129;
    param_14 = 1i;
    let _e130 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor1_ = _e130;
    let _e131 = sampledColor0_;
    color0_ = _e131;
    if override_type_6_2 {
        let _e132 = sampledColor1_;
        color1_ = _e132;
        let _e133 = color0_;
        let _e135 = color1_;
        let _e137 = (_e133.xyz + _e135.xyz);
        let _e139 = color0_[3u];
        let _e141 = color1_[3u];
        base = vec4<f32>(_e137.x, _e137.y, _e137.z, (_e139 * _e141));
    } else {
        if override_type_6_3 {
            let _e147 = sampledColor1_;
            color1_1 = _e147;
            let _e148 = color0_;
            let _e150 = color1_1;
            let _e152 = (_e148.xyz + _e150.xyz);
            let _e154 = color0_[3u];
            let _e156 = color1_1[3u];
            base = vec4<f32>(_e152.x, _e152.y, _e152.z, (_e154 * _e156));
        } else {
            let _e162 = sampledColor1_;
            color1_2 = _e162;
            let _e163 = color0_;
            let _e165 = color1_2;
            let _e167 = (_e163.xyz * _e165.xyz);
            base[0u] = _e167.x;
            base[1u] = _e167.y;
            base[2u] = _e167.z;
            let _e175 = color0_[3u];
            let _e177 = color1_2[3u];
            base[3u] = (_e175 * _e177);
        }
    }
    let _e180 = base;
    param_15 = _e180.xyz;
    let _e182 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e182.x;
    base[1u] = _e182.y;
    base[2u] = _e182.z;
    if override_type_6_4 {
        let _e191 = unnamed.worldLightParams[1u];
        wetness = clamp(_e191, 0f, 1f);
        let _e195 = unnamed.worldLightParams[2u];
        frost = clamp(_e195, 0f, 1f);
        let _e197 = base;
        luminance = dot(_e197.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e200 = wetness;
        let _e202 = base;
        let _e204 = (_e202.xyz * mix(1f, 0.82f, _e200));
        base[0u] = _e204.x;
        base[1u] = _e204.y;
        base[2u] = _e204.z;
        let _e211 = base;
        let _e213 = luminance;
        let _e215 = luminance;
        let _e217 = luminance;
        let _e219 = frost;
        let _e222 = mix(_e211.xyz, vec3<f32>((_e213 * 0.88f), (_e215 * 0.94f), _e217), vec3((_e219 * 0.55f)));
        base[0u] = _e222.x;
        base[1u] = _e222.y;
        base[2u] = _e222.z;
    }
    let _e231 = unnamed.materialFactors[0u];
    if (_e231 >= 0f) {
        let _e234 = unnamed.materialBaseColor;
        let _e235 = base;
        base = (_e235 * _e234);
    }
    let _e237 = color0_;
    let _e240 = unnamed.emissionRadiance;
    let _e243 = base;
    let _e245 = (_e243.xyz + (_e237.xyz * _e240.xyz));
    base[0u] = _e245.x;
    base[1u] = _e245.y;
    base[2u] = _e245.z;
    let _e252 = wired_advanced_fog_enabled_u0028_();
    if _e252 {
        let _e253 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e253;
        if override_type_6_5 {
            let _e254 = fogAmount;
            let _e256 = base;
            let _e258 = (_e256.xyz * (1f - _e254));
            base[0u] = _e258.x;
            base[1u] = _e258.y;
            base[2u] = _e258.z;
        } else {
            if override_type_6_6 {
                let _e265 = fogAmount;
                let _e267 = base;
                base = (_e267 * (1f - _e265));
            } else {
                if override_type_6_7 {
                    let _e269 = fogAmount;
                    let _e272 = base[3u];
                    base[3u] = (_e272 * (1f - _e269));
                } else {
                    let _e275 = base;
                    let _e278 = unnamed.advancedFogColorDensity;
                    let _e280 = fogAmount;
                    let _e282 = mix(_e275.xyz, _e278.xyz, vec3(_e280));
                    base[0u] = _e282.x;
                    base[1u] = _e282.y;
                    base[2u] = _e282.z;
                }
            }
        }
    } else {
        if override_type_6_8 {
            let _e289 = base;
            let _e292 = fog[3u];
            let _e294 = (_e289.xyz * (1f - _e292));
            base[0u] = _e294.x;
            base[1u] = _e294.y;
            base[2u] = _e294.z;
        } else {
            if override_type_6_9 {
                let _e301 = base;
                let _e303 = fog[3u];
                base = (_e301 * (1f - _e303));
            } else {
                if override_type_6_10 {
                    let _e307 = base[3u];
                    let _e309 = fog[3u];
                    base[3u] = (_e307 * (1f - _e309));
                } else {
                    let _e313 = base;
                    let _e314 = fog;
                    let _e316 = unnamed.fogColor;
                    let _e319 = fog[3u];
                    base = mix(_e313, (_e314 * _e316), vec4(_e319));
                }
            }
        }
    }
    if override_type_6_11 {
        let _e323 = base[3u];
        if (_e323 == 0f) {
            discard;
        }
    } else {
        if override_type_6_12 {
            let _e325 = base;
            let _e327 = base;
            if (dot(_e325.xyz, _e327.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e331 = base;
    out_color = _e331;
    param_16 = 1f;
    let _e332 = base;
    param_17 = _e332;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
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
