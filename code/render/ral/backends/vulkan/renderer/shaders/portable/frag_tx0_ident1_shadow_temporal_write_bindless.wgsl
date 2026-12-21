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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e84 = (*value);
    let _e85 = (*value);
    let _e87 = all((_e84 == _e85));
    phi_100_ = _e87;
    if _e87 {
        let _e88 = (*value);
        phi_100_ = all((abs(_e88) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e93 = phi_100_;
    return _e93;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e84 = (*value_1);
    let _e85 = (*value_1);
    let _e87 = all((_e84 == _e85));
    phi_85_ = _e87;
    if _e87 {
        let _e88 = (*value_1);
        phi_85_ = all((abs(_e88) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e93 = phi_85_;
    return _e93;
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
    let _e95 = temporalOutcome_1;
    let _e96 = (_e95 != 1u);
    phi_124_ = _e96;
    if !(_e96) {
        let _e98 = temporalCurrentClip_1;
        param = _e98;
        let _e99 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e99);
    }
    let _e102 = phi_124_;
    phi_133_ = _e102;
    if !(_e102) {
        let _e104 = temporalPreviousClip_1;
        param_1 = _e104;
        let _e105 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e105);
    }
    let _e108 = phi_133_;
    phi_143_ = _e108;
    if !(_e108) {
        let _e111 = temporalCurrentClip_1[3u];
        phi_143_ = (_e111 <= 0.000001f);
    }
    let _e114 = phi_143_;
    phi_150_ = _e114;
    if !(_e114) {
        let _e117 = temporalPreviousClip_1[3u];
        phi_150_ = (_e117 <= 0.000001f);
    }
    let _e120 = phi_150_;
    if _e120 {
        return;
    }
    let _e121 = temporalCurrentClip_1;
    let _e124 = temporalCurrentClip_1[3u];
    currentNdc = (_e121.xy / vec2(_e124));
    let _e127 = temporalPreviousClip_1;
    let _e130 = temporalPreviousClip_1[3u];
    previousNdc = (_e127.xy / vec2(_e130));
    let _e133 = currentNdc;
    param_2 = _e133;
    let _e134 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e135 = !(_e134);
    phi_179_ = _e135;
    if !(_e135) {
        let _e137 = previousNdc;
        param_3 = _e137;
        let _e138 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e138);
    }
    let _e141 = phi_179_;
    if _e141 {
        return;
    }
    let _e142 = currentNdc;
    currentUv = ((_e142 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e145 = previousNdc;
    previousUv = ((_e145 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e148 = currentUv;
    let _e149 = previousUv;
    velocity = (_e148 - _e149);
    let _e151 = velocity;
    param_4 = _e151;
    let _e152 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e152) {
        return;
    }
    let _e154 = velocity;
    out_temporal_velocity = _e154;
    let _e155 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e155, 0f, 1f), 0f, 0f, 1f);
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

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e90 = (*receiver);
    let _e91 = (*bias);
    z = (_e90 - _e91);
    let _e93 = (*worldDepth);
    let _e94 = z;
    world = select(1f, 0.88f, (_e93 < _e94));
    let _e97 = (*modelDepth);
    let _e98 = z;
    let _e99 = (_e97 >= _e98);
    phi_461_ = _e99;
    if !(_e99) {
        let _e101 = (*worldDepth);
        let _e102 = (*modelDepth);
        let _e104 = (*worldDepth);
        let _e105 = z;
        phi_461_ = ((_e101 > _e102) && (_e104 < _e105));
    }
    let _e109 = phi_461_;
    if _e109 {
        let _e110 = world;
        return _e110;
    }
    let _e111 = (*receiver);
    let _e112 = (*modelDepth);
    gap = ((_e111 - _e112) * 8192f);
    let _e115 = world;
    let _e116 = gap;
    return (_e115 * (0.48f + (0.52f * smoothstep(80f, 112f, _e116))));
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
        let _e95 = c;
        if (_e95 < 3i) {
            let _e97 = c;
            let _e100 = unnamed.cascadeMVP[_e97];
            let _e101 = (*worldPos);
            p = (_e100 * vec4<f32>(_e101.x, _e101.y, _e101.z, 1f)).xyz;
            let _e109 = p[0u];
            let _e112 = p[1u];
            let _e115 = (max(abs(_e109), abs(_e112)) >= 0.99f);
            phi_520_ = _e115;
            if !(_e115) {
                let _e118 = p[2u];
                phi_520_ = (_e118 <= 0f);
            }
            let _e121 = phi_520_;
            phi_527_ = _e121;
            if !(_e121) {
                let _e124 = p[2u];
                phi_527_ = (_e124 >= 1f);
            }
            let _e127 = phi_527_;
            if _e127 {
                continue;
            }
            let _e128 = c;
            (*outCascade) = _e128;
            let _e129 = p;
            let _e134 = vec2<i32>(((_e129.xy * 128f) + vec2(128f)));
            let _e135 = c;
            xy = vec3<i32>(_e134.x, _e134.y, _e135);
            let _e139 = xy;
            let _e145 = textureLoad(shadowMap, vec2<i32>(_e139.x, _e139.y), i32(_e139.z), 0i);
            world_1 = _e145.x;
            let _e147 = xy;
            let _e148 = (_e147 + vec3<i32>(256i, 0i, 0i));
            let _e154 = textureLoad(shadowMap, vec2<i32>(_e148.x, _e148.y), i32(_e148.z), 0i);
            model = _e154.x;
            let _e156 = c;
            let _e157 = c;
            let _e163 = world_1;
            param_5 = _e163;
            let _e164 = model;
            param_6 = _e164;
            let _e166 = p[2u];
            param_7 = _e166;
            param_8 = ((1.5f + (f32((_e156 * _e157)) * 2f)) / 8192f);
            let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e167;
        } else {
            break;
        }
        continuing {
            let _e168 = c;
            c = (_e168 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e89 = (*rgb);
    let _e90 = shadowData_1;
    param_9 = _e90.xyz;
    let _e93 = shadowData_1[3u];
    param_10 = _e93;
    let _e94 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e95 = param_11;
    ignoredCascade = _e95;
    return (_e89 * _e94);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;

    if override_type_3_ {
        let _e86 = (*rgb_1);
        param_12 = _e86;
        let _e87 = frag_tex_coord0_1;
        param_13 = _e87;
        let _e88 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e88;
    }
    let _e89 = (*rgb_1);
    return _e89;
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
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;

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
        param_14 = _e118.xyz;
        let _e120 = sRGBToLinear_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e120.x;
        c_2[1u] = _e120.y;
        c_2[2u] = _e120.z;
    }
    let _e127 = (*slot);
    if (lightmap_slot == (_e127 + 1i)) {
        let _e130 = c_2;
        param_15 = _e130.xyz;
        let _e132 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_15));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = c_2;
    return _e139;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_19: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_20: f32;
    var param_21: vec4<f32>;

    param_16 = 0u;
    let _e96 = frag_tex_coord0_1;
    param_17 = _e96;
    param_18 = 0i;
    let _e97 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e97;
    let _e98 = sampledColor0_;
    color0_ = _e98;
    let _e99 = color0_;
    base = _e99;
    let _e100 = color0_;
    base = _e100;
    let _e101 = base;
    param_19 = _e101.xyz;
    let _e103 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e103.x;
    base[1u] = _e103.y;
    base[2u] = _e103.z;
    if override_type_3_1 {
        let _e112 = unnamed.worldLightParams[1u];
        wetness = clamp(_e112, 0f, 1f);
        let _e116 = unnamed.worldLightParams[2u];
        frost = clamp(_e116, 0f, 1f);
        let _e118 = base;
        luminance = dot(_e118.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e121 = wetness;
        let _e123 = base;
        let _e125 = (_e123.xyz * mix(1f, 0.82f, _e121));
        base[0u] = _e125.x;
        base[1u] = _e125.y;
        base[2u] = _e125.z;
        let _e132 = base;
        let _e134 = luminance;
        let _e136 = luminance;
        let _e138 = luminance;
        let _e140 = frost;
        let _e143 = mix(_e132.xyz, vec3<f32>((_e134 * 0.88f), (_e136 * 0.94f), _e138), vec3((_e140 * 0.55f)));
        base[0u] = _e143.x;
        base[1u] = _e143.y;
        base[2u] = _e143.z;
    }
    let _e152 = unnamed.materialFactors[0u];
    if (_e152 >= 0f) {
        let _e155 = unnamed.materialBaseColor;
        let _e156 = base;
        base = (_e156 * _e155);
    }
    let _e158 = color0_;
    let _e161 = unnamed.emissionRadiance;
    let _e164 = base;
    let _e166 = (_e164.xyz + (_e158.xyz * _e161.xyz));
    base[0u] = _e166.x;
    base[1u] = _e166.y;
    base[2u] = _e166.z;
    let _e173 = wired_advanced_fog_enabled_u0028_();
    if _e173 {
        let _e174 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e174;
        let _e175 = base;
        let _e178 = unnamed.advancedFogColorDensity;
        let _e180 = fogAmount;
        let _e182 = mix(_e175.xyz, _e178.xyz, vec3(_e180));
        base[0u] = _e182.x;
        base[1u] = _e182.y;
        base[2u] = _e182.z;
    }
    if override_type_3_2 {
        let _e190 = base[3u];
        if (_e190 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e192 = base;
            let _e194 = base;
            if (dot(_e192.xyz, _e194.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e198 = base;
    out_color = _e198;
    param_20 = 1f;
    let _e199 = base;
    param_21 = _e199;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_20), (&param_21));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
