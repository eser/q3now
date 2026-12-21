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
override override_type_3_: bool = (lightmap_slot == 1i);
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_2: bool = (discard_mode == 1i);
override override_type_3_3: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
var<private> temporalOutcome_1: u32;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e85 = (*value);
    let _e86 = (*value);
    let _e88 = all((_e85 == _e86));
    phi_100_ = _e88;
    if _e88 {
        let _e89 = (*value);
        phi_100_ = all((abs(_e89) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e94 = phi_100_;
    return _e94;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e85 = (*value_1);
    let _e86 = (*value_1);
    let _e88 = all((_e85 == _e86));
    phi_85_ = _e88;
    if _e88 {
        let _e89 = (*value_1);
        phi_85_ = all((abs(_e89) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e94 = phi_85_;
    return _e94;
}

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    var param: vec4<f32>;
    var param_1: vec4<f32>;
    var currentNdc: vec2<f32>;
    var previousNdc: vec2<f32>;
    var param_2: vec2<f32>;
    var param_3: vec2<f32>;
    var currentUv: vec2<f32>;
    var previousUv: vec2<f32>;
    var velocity: vec2<f32>;
    var param_4: vec2<f32>;
    var phi_124_: bool;
    var phi_133_: bool;
    var phi_143_: bool;
    var phi_150_: bool;
    var phi_179_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e96 = temporalOutcome_1;
    let _e97 = (_e96 != 1u);
    phi_124_ = _e97;
    if !(_e97) {
        let _e99 = temporalCurrentClip_1;
        param = _e99;
        let _e100 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e100);
    }
    let _e103 = phi_124_;
    phi_133_ = _e103;
    if !(_e103) {
        let _e105 = temporalPreviousClip_1;
        param_1 = _e105;
        let _e106 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e106);
    }
    let _e109 = phi_133_;
    phi_143_ = _e109;
    if !(_e109) {
        let _e112 = temporalCurrentClip_1[3u];
        phi_143_ = (_e112 <= 0.000001f);
    }
    let _e115 = phi_143_;
    phi_150_ = _e115;
    if !(_e115) {
        let _e118 = temporalPreviousClip_1[3u];
        phi_150_ = (_e118 <= 0.000001f);
    }
    let _e121 = phi_150_;
    if _e121 {
        return;
    }
    let _e122 = temporalCurrentClip_1;
    let _e125 = temporalCurrentClip_1[3u];
    currentNdc = (_e122.xy / vec2(_e125));
    let _e128 = temporalPreviousClip_1;
    let _e131 = temporalPreviousClip_1[3u];
    previousNdc = (_e128.xy / vec2(_e131));
    let _e134 = currentNdc;
    param_2 = _e134;
    let _e135 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e136 = !(_e135);
    phi_179_ = _e136;
    if !(_e136) {
        let _e138 = previousNdc;
        param_3 = _e138;
        let _e139 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e139);
    }
    let _e142 = phi_179_;
    if _e142 {
        return;
    }
    let _e143 = currentNdc;
    currentUv = ((_e143 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e146 = previousNdc;
    previousUv = ((_e146 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e149 = currentUv;
    let _e150 = previousUv;
    velocity = (_e149 - _e150);
    let _e152 = velocity;
    param_4 = _e152;
    let _e153 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e153) {
        return;
    }
    let _e155 = velocity;
    out_temporal_velocity = _e155;
    let _e156 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e156, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e87 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e87 + 0.5f));
    let _e92 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e94 = fogType;
    let _e97 = fogType;
    return (((_e92 > 0.5f) && (_e94 >= 1i)) && (_e97 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e87 = wired_advanced_fog_enabled_u0028_();
    if !(_e87) {
        return 0f;
    }
    let _e90 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e90, 0.000001f));
    let _e95 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e95 + 0.5f));
    let _e98 = fogType_1;
    if (_e98 == 1i) {
        let _e102 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e102 <= 0f) {
            return 0f;
        }
        let _e104 = viewDepth;
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e104 / _e107), 0f, 1f);
    }
    let _e112 = unnamed.advancedFogColorDensity[3u];
    let _e114 = viewDepth;
    opticalDepth = (max(_e112, 0f) * _e114);
    let _e116 = fogType_1;
    if (_e116 == 2i) {
        let _e118 = opticalDepth;
        return clamp((1f - exp(-(_e118))), 0f, 1f);
    }
    let _e123 = opticalDepth;
    let _e124 = opticalDepth;
    return clamp((1f - exp(-((_e123 * _e124)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e91 = (*receiver);
    let _e92 = (*bias);
    z = (_e91 - _e92);
    let _e94 = (*worldDepth);
    let _e95 = z;
    world = select(1f, 0.88f, (_e94 < _e95));
    let _e98 = (*modelDepth);
    let _e99 = z;
    let _e100 = (_e98 >= _e99);
    phi_461_ = _e100;
    if !(_e100) {
        let _e102 = (*worldDepth);
        let _e103 = (*modelDepth);
        let _e105 = (*worldDepth);
        let _e106 = z;
        phi_461_ = ((_e102 > _e103) && (_e105 < _e106));
    }
    let _e110 = phi_461_;
    if _e110 {
        let _e111 = world;
        return _e111;
    }
    let _e112 = (*receiver);
    let _e113 = (*modelDepth);
    gap = ((_e112 - _e113) * 8192f);
    let _e116 = world;
    let _e117 = gap;
    return (_e116 * (0.48f + (0.52f * smoothstep(80f, 112f, _e117))));
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var world_1: f32;
    var model: f32;
    var param_5: f32;
    var param_6: f32;
    var param_7: f32;
    var param_8: f32;
    var phi_520_: bool;
    var phi_527_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e96 = c;
        if (_e96 < 3i) {
            let _e98 = c;
            let _e101 = unnamed.cascadeMVP[_e98];
            let _e102 = (*worldPos);
            p = (_e101 * vec4<f32>(_e102.x, _e102.y, _e102.z, 1f)).xyz;
            let _e110 = p[0u];
            let _e113 = p[1u];
            let _e116 = (max(abs(_e110), abs(_e113)) >= 0.99f);
            phi_520_ = _e116;
            if !(_e116) {
                let _e119 = p[2u];
                phi_520_ = (_e119 <= 0f);
            }
            let _e122 = phi_520_;
            phi_527_ = _e122;
            if !(_e122) {
                let _e125 = p[2u];
                phi_527_ = (_e125 >= 1f);
            }
            let _e128 = phi_527_;
            if _e128 {
                continue;
            }
            let _e129 = c;
            (*outCascade) = _e129;
            let _e130 = p;
            let _e135 = vec2<i32>(((_e130.xy * 128f) + vec2(128f)));
            let _e136 = c;
            xy = vec3<i32>(_e135.x, _e135.y, _e136);
            let _e140 = xy;
            let _e146 = textureLoad(shadowMap, vec2<i32>(_e140.x, _e140.y), i32(_e140.z), 0i);
            world_1 = _e146.x;
            let _e148 = xy;
            let _e149 = (_e148 + vec3<i32>(256i, 0i, 0i));
            let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
            model = _e155.x;
            let _e157 = c;
            let _e158 = c;
            let _e164 = world_1;
            param_5 = _e164;
            let _e165 = model;
            param_6 = _e165;
            let _e167 = p[2u];
            param_7 = _e167;
            param_8 = ((1.5f + (f32((_e157 * _e158)) * 2f)) / 8192f);
            let _e168 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e168;
        } else {
            break;
        }
        continuing {
            let _e169 = c;
            c = (_e169 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e90 = (*rgb);
    let _e91 = shadowData_1;
    param_9 = _e91.xyz;
    let _e94 = shadowData_1[3u];
    param_10 = _e94;
    let _e95 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e96 = param_11;
    ignoredCascade = _e96;
    return (_e90 * _e95);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;

    if override_type_3_ {
        let _e87 = (*rgb_1);
        param_12 = _e87;
        let _e88 = frag_tex_coord0_1;
        param_13 = _e88;
        let _e89 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e89;
    }
    let _e90 = (*rgb_1);
    return _e90;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e87 = (*rgb_2);
    let _e90 = unnamed.worldLightParams[0u];
    boosted = (_e87 * _e90);
    let _e93 = boosted[0u];
    let _e95 = boosted[1u];
    let _e97 = boosted[2u];
    peak = max(_e93, max(_e95, _e97));
    let _e100 = peak;
    if (_e100 > 1f) {
        let _e102 = peak;
        let _e103 = boosted;
        boosted = (_e103 / vec3(_e102));
    }
    let _e106 = boosted;
    return _e106;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e88 = (*c_1);
    (*c_1) = max(_e88, vec3<f32>(0f, 0f, 0f));
    let _e90 = (*c_1);
    cutoff = (_e90 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e92 = (*c_1);
    lo = (_e92 / vec3(12.92f));
    let _e95 = (*c_1);
    hi = pow(((_e95 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e100 = hi;
    let _e101 = lo;
    let _e102 = cutoff;
    return mix(_e100, _e101, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e102));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;

    let _e90 = (*role);
    let _e92 = (*role);
    let _e97 = unnamed.packed_indices[(_e90 / 4u)][(_e92 % 4u)];
    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e112 = (*uv);
    let _e113 = textureSample(wired_bindless_images[(_e97 & 4095u)], wired_bindless_samplers[((_e107 >> bitcast<u32>(12i)) & 255u)], _e112);
    c_2 = _e113;
    let _e114 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e114))) == 0i) {
        let _e119 = c_2;
        param_14 = _e119.xyz;
        let _e121 = sRGBToLinear_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e121.x;
        c_2[1u] = _e121.y;
        c_2[2u] = _e121.z;
    }
    let _e128 = (*slot);
    if (lightmap_slot == (_e128 + 1i)) {
        let _e131 = c_2;
        param_15 = _e131.xyz;
        let _e133 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_15));
        c_2[0u] = _e133.x;
        c_2[1u] = _e133.y;
        c_2[2u] = _e133.z;
    }
    let _e140 = c_2;
    return _e140;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_16: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_20: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_21: f32;
    var param_22: vec4<f32>;

    let _e99 = frag_color0In_1;
    param_16 = _e99.xyz;
    let _e101 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e103 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e101.x, _e101.y, _e101.z, _e103);
    param_17 = 0u;
    let _e108 = frag_tex_coord0_1;
    param_18 = _e108;
    param_19 = 0i;
    let _e109 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor0_ = _e109;
    let _e110 = sampledColor0_;
    let _e111 = frag_color0_;
    color0_ = (_e110 * _e111);
    let _e113 = color0_;
    base = _e113;
    let _e114 = color0_;
    base = _e114;
    let _e115 = base;
    param_20 = _e115.xyz;
    let _e117 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_20));
    base[0u] = _e117.x;
    base[1u] = _e117.y;
    base[2u] = _e117.z;
    if override_type_3_1 {
        let _e126 = unnamed.worldLightParams[1u];
        wetness = clamp(_e126, 0f, 1f);
        let _e130 = unnamed.worldLightParams[2u];
        frost = clamp(_e130, 0f, 1f);
        let _e132 = base;
        luminance = dot(_e132.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e135 = wetness;
        let _e137 = base;
        let _e139 = (_e137.xyz * mix(1f, 0.82f, _e135));
        base[0u] = _e139.x;
        base[1u] = _e139.y;
        base[2u] = _e139.z;
        let _e146 = base;
        let _e148 = luminance;
        let _e150 = luminance;
        let _e152 = luminance;
        let _e154 = frost;
        let _e157 = mix(_e146.xyz, vec3<f32>((_e148 * 0.88f), (_e150 * 0.94f), _e152), vec3((_e154 * 0.55f)));
        base[0u] = _e157.x;
        base[1u] = _e157.y;
        base[2u] = _e157.z;
    }
    let _e166 = unnamed.materialFactors[0u];
    if (_e166 >= 0f) {
        let _e169 = unnamed.materialBaseColor;
        let _e170 = base;
        base = (_e170 * _e169);
    }
    let _e172 = color0_;
    let _e175 = unnamed.emissionRadiance;
    let _e178 = base;
    let _e180 = (_e178.xyz + (_e172.xyz * _e175.xyz));
    base[0u] = _e180.x;
    base[1u] = _e180.y;
    base[2u] = _e180.z;
    let _e187 = wired_advanced_fog_enabled_u0028_();
    if _e187 {
        let _e188 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e188;
        let _e189 = base;
        let _e192 = unnamed.advancedFogColorDensity;
        let _e194 = fogAmount;
        let _e196 = mix(_e189.xyz, _e192.xyz, vec3(_e194));
        base[0u] = _e196.x;
        base[1u] = _e196.y;
        base[2u] = _e196.z;
    }
    if override_type_3_2 {
        let _e204 = base[3u];
        if (_e204 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e206 = base;
            let _e208 = base;
            if (dot(_e206.xyz, _e208.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e212 = base;
    out_color = _e212;
    param_21 = 1f;
    let _e213 = base;
    param_22 = _e213;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_21), (&param_22));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
