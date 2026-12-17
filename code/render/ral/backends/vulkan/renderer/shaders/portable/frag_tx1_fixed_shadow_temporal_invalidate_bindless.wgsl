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
@id(7) override discard_mode: i32 = 0i;
override override_type_6_5: bool = (discard_mode == 1i);
override override_type_6_6: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e86 = (*sceneColor)[0u];
    let _e88 = (*sceneColor)[1u];
    let _e90 = (*sceneColor)[2u];
    let _e95 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e86, max(_e88, _e90)), 0f, 1f), 0f, 0f, clamp(_e95, 0f, 1f));
    return;
}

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
    var phi_349_: bool;
    var phi_356_: bool;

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
            phi_349_ = _e112;
            if !(_e112) {
                let _e115 = p[2u];
                phi_349_ = (_e115 <= 0f);
            }
            let _e118 = phi_349_;
            phi_356_ = _e118;
            if !(_e118) {
                let _e121 = p[2u];
                phi_356_ = (_e121 >= 1f);
            }
            let _e124 = phi_356_;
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

    if override_type_6_ {
        let _e88 = (*rgb_1);
        param_3 = _e88;
        let _e89 = frag_tex_coord0_1;
        param_4 = _e89;
        let _e90 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e90;
    }
    if override_type_6_1 {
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
    var param_16: f32;
    var param_17: vec4<f32>;

    param_9 = 0u;
    let _e104 = frag_tex_coord0_1;
    param_10 = _e104;
    param_11 = 0i;
    let _e105 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor0_ = _e105;
    param_12 = 1u;
    let _e106 = frag_tex_coord1_1;
    param_13 = _e106;
    param_14 = 1i;
    let _e107 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor1_ = _e107;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e112 = sampledColor0_;
    let _e113 = frag_color;
    color0_ = (_e112 * _e113);
    if override_type_6_2 {
        let _e115 = sampledColor1_;
        color1_ = _e115;
        let _e116 = color0_;
        let _e118 = color1_;
        let _e120 = (_e116.xyz + _e118.xyz);
        let _e122 = color0_[3u];
        let _e124 = color1_[3u];
        base = vec4<f32>(_e120.x, _e120.y, _e120.z, (_e122 * _e124));
    } else {
        if override_type_6_3 {
            let _e130 = sampledColor1_;
            let _e131 = frag_color;
            color1_1 = (_e130 * _e131);
            let _e133 = color0_;
            let _e135 = color1_1;
            let _e137 = (_e133.xyz + _e135.xyz);
            let _e139 = color0_[3u];
            let _e141 = color1_1[3u];
            base = vec4<f32>(_e137.x, _e137.y, _e137.z, (_e139 * _e141));
        } else {
            let _e147 = sampledColor1_;
            let _e148 = frag_color;
            color1_2 = (_e147 * _e148);
            let _e150 = color0_;
            let _e152 = color1_2;
            let _e154 = (_e150.xyz * _e152.xyz);
            base[0u] = _e154.x;
            base[1u] = _e154.y;
            base[2u] = _e154.z;
            let _e162 = color0_[3u];
            let _e164 = color1_2[3u];
            base[3u] = (_e162 * _e164);
        }
    }
    let _e167 = base;
    param_15 = _e167.xyz;
    let _e169 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e169.x;
    base[1u] = _e169.y;
    base[2u] = _e169.z;
    if override_type_6_4 {
        let _e178 = unnamed.worldLightParams[1u];
        wetness = clamp(_e178, 0f, 1f);
        let _e182 = unnamed.worldLightParams[2u];
        frost = clamp(_e182, 0f, 1f);
        let _e184 = base;
        luminance = dot(_e184.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e187 = wetness;
        let _e189 = base;
        let _e191 = (_e189.xyz * mix(1f, 0.82f, _e187));
        base[0u] = _e191.x;
        base[1u] = _e191.y;
        base[2u] = _e191.z;
        let _e198 = base;
        let _e200 = luminance;
        let _e202 = luminance;
        let _e204 = luminance;
        let _e206 = frost;
        let _e209 = mix(_e198.xyz, vec3<f32>((_e200 * 0.88f), (_e202 * 0.94f), _e204), vec3((_e206 * 0.55f)));
        base[0u] = _e209.x;
        base[1u] = _e209.y;
        base[2u] = _e209.z;
    }
    let _e218 = unnamed.materialFactors[0u];
    if (_e218 >= 0f) {
        let _e221 = unnamed.materialBaseColor;
        let _e222 = base;
        base = (_e222 * _e221);
    }
    let _e224 = color0_;
    let _e227 = unnamed.emissionRadiance;
    let _e230 = base;
    let _e232 = (_e230.xyz + (_e224.xyz * _e227.xyz));
    base[0u] = _e232.x;
    base[1u] = _e232.y;
    base[2u] = _e232.z;
    let _e239 = wired_advanced_fog_enabled_u0028_();
    if _e239 {
        let _e240 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e240;
        let _e241 = base;
        let _e244 = unnamed.advancedFogColorDensity;
        let _e246 = fogAmount;
        let _e248 = mix(_e241.xyz, _e244.xyz, vec3(_e246));
        base[0u] = _e248.x;
        base[1u] = _e248.y;
        base[2u] = _e248.z;
    }
    if override_type_6_5 {
        let _e256 = base[3u];
        if (_e256 == 0f) {
            discard;
        }
    } else {
        if override_type_6_6 {
            let _e258 = base;
            let _e260 = base;
            if (dot(_e258.xyz, _e260.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e264 = base;
    out_color = _e264;
    param_16 = 1f;
    let _e265 = base;
    param_17 = _e265;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
