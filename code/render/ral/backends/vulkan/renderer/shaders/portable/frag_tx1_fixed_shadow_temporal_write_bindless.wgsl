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
override override_type_3_1: bool = (lightmap_slot == 2i);
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_5: bool = (discard_mode == 1i);
override override_type_3_6: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e91 = (*value);
    let _e92 = (*value);
    let _e94 = all((_e91 == _e92));
    phi_100_ = _e94;
    if _e94 {
        let _e95 = (*value);
        phi_100_ = all((abs(_e95) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e100 = phi_100_;
    return _e100;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e91 = (*value_1);
    let _e92 = (*value_1);
    let _e94 = all((_e91 == _e92));
    phi_85_ = _e94;
    if _e94 {
        let _e95 = (*value_1);
        phi_85_ = all((abs(_e95) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e100 = phi_85_;
    return _e100;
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
    let _e102 = temporalOutcome_1;
    let _e103 = (_e102 != 1u);
    phi_124_ = _e103;
    if !(_e103) {
        let _e105 = temporalCurrentClip_1;
        param = _e105;
        let _e106 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e106);
    }
    let _e109 = phi_124_;
    phi_133_ = _e109;
    if !(_e109) {
        let _e111 = temporalPreviousClip_1;
        param_1 = _e111;
        let _e112 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e112);
    }
    let _e115 = phi_133_;
    phi_143_ = _e115;
    if !(_e115) {
        let _e118 = temporalCurrentClip_1[3u];
        phi_143_ = (_e118 <= 0.000001f);
    }
    let _e121 = phi_143_;
    phi_150_ = _e121;
    if !(_e121) {
        let _e124 = temporalPreviousClip_1[3u];
        phi_150_ = (_e124 <= 0.000001f);
    }
    let _e127 = phi_150_;
    if _e127 {
        return;
    }
    let _e128 = temporalCurrentClip_1;
    let _e131 = temporalCurrentClip_1[3u];
    currentNdc = (_e128.xy / vec2(_e131));
    let _e134 = temporalPreviousClip_1;
    let _e137 = temporalPreviousClip_1[3u];
    previousNdc = (_e134.xy / vec2(_e137));
    let _e140 = currentNdc;
    param_2 = _e140;
    let _e141 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e142 = !(_e141);
    phi_179_ = _e142;
    if !(_e142) {
        let _e144 = previousNdc;
        param_3 = _e144;
        let _e145 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e145);
    }
    let _e148 = phi_179_;
    if _e148 {
        return;
    }
    let _e149 = currentNdc;
    currentUv = ((_e149 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e152 = previousNdc;
    previousUv = ((_e152 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e155 = currentUv;
    let _e156 = previousUv;
    velocity = (_e155 - _e156);
    let _e158 = velocity;
    param_4 = _e158;
    let _e159 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e159) {
        return;
    }
    let _e161 = velocity;
    out_temporal_velocity = _e161;
    let _e162 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e162, 0f, 1f), 0f, 0f, 1f);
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

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e97 = (*receiver);
    let _e98 = (*bias);
    z = (_e97 - _e98);
    let _e100 = (*worldDepth);
    let _e101 = z;
    world = select(1f, 0.88f, (_e100 < _e101));
    let _e104 = (*modelDepth);
    let _e105 = z;
    let _e106 = (_e104 >= _e105);
    phi_461_ = _e106;
    if !(_e106) {
        let _e108 = (*worldDepth);
        let _e109 = (*modelDepth);
        let _e111 = (*worldDepth);
        let _e112 = z;
        phi_461_ = ((_e108 > _e109) && (_e111 < _e112));
    }
    let _e116 = phi_461_;
    if _e116 {
        let _e117 = world;
        return _e117;
    }
    let _e118 = (*receiver);
    let _e119 = (*modelDepth);
    gap = ((_e118 - _e119) * 8192f);
    let _e122 = world;
    let _e123 = gap;
    return (_e122 * (0.48f + (0.52f * smoothstep(80f, 112f, _e123))));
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
        let _e102 = c;
        if (_e102 < 3i) {
            let _e104 = c;
            let _e107 = unnamed.cascadeMVP[_e104];
            let _e108 = (*worldPos);
            p = (_e107 * vec4<f32>(_e108.x, _e108.y, _e108.z, 1f)).xyz;
            let _e116 = p[0u];
            let _e119 = p[1u];
            let _e122 = (max(abs(_e116), abs(_e119)) >= 0.99f);
            phi_520_ = _e122;
            if !(_e122) {
                let _e125 = p[2u];
                phi_520_ = (_e125 <= 0f);
            }
            let _e128 = phi_520_;
            phi_527_ = _e128;
            if !(_e128) {
                let _e131 = p[2u];
                phi_527_ = (_e131 >= 1f);
            }
            let _e134 = phi_527_;
            if _e134 {
                continue;
            }
            let _e135 = c;
            (*outCascade) = _e135;
            let _e136 = p;
            let _e141 = vec2<i32>(((_e136.xy * 128f) + vec2(128f)));
            let _e142 = c;
            xy = vec3<i32>(_e141.x, _e141.y, _e142);
            let _e146 = xy;
            let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
            world_1 = _e152.x;
            let _e154 = xy;
            let _e155 = (_e154 + vec3<i32>(256i, 0i, 0i));
            let _e161 = textureLoad(shadowMap, vec2<i32>(_e155.x, _e155.y), i32(_e155.z), 0i);
            model = _e161.x;
            let _e163 = c;
            let _e164 = c;
            let _e170 = world_1;
            param_5 = _e170;
            let _e171 = model;
            param_6 = _e171;
            let _e173 = p[2u];
            param_7 = _e173;
            param_8 = ((1.5f + (f32((_e163 * _e164)) * 2f)) / 8192f);
            let _e174 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e174;
        } else {
            break;
        }
        continuing {
            let _e175 = c;
            c = (_e175 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e96 = (*rgb);
    let _e97 = shadowData_1;
    param_9 = _e97.xyz;
    let _e100 = shadowData_1[3u];
    param_10 = _e100;
    let _e101 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e102 = param_11;
    ignoredCascade = _e102;
    return (_e96 * _e101);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;

    if override_type_3_ {
        let _e95 = (*rgb_1);
        param_12 = _e95;
        let _e96 = frag_tex_coord0_1;
        param_13 = _e96;
        let _e97 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e97;
    }
    if override_type_3_1 {
        let _e98 = (*rgb_1);
        param_14 = _e98;
        let _e99 = frag_tex_coord1_1;
        param_15 = _e99;
        let _e100 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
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
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;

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
        param_16 = _e125.xyz;
        let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_16));
        c_2[0u] = _e127.x;
        c_2[1u] = _e127.y;
        c_2[2u] = _e127.z;
    }
    let _e134 = (*slot);
    if (lightmap_slot == (_e134 + 1i)) {
        let _e137 = c_2;
        param_17 = _e137.xyz;
        let _e139 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_17));
        c_2[0u] = _e139.x;
        c_2[1u] = _e139.y;
        c_2[2u] = _e139.z;
    }
    let _e146 = c_2;
    return _e146;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var sampledColor1_: vec4<f32>;
    var param_21: u32;
    var param_22: vec2<f32>;
    var param_23: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_24: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_25: f32;
    var param_26: vec4<f32>;

    param_18 = 0u;
    let _e111 = frag_tex_coord0_1;
    param_19 = _e111;
    param_20 = 0i;
    let _e112 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor0_ = _e112;
    param_21 = 1u;
    let _e113 = frag_tex_coord1_1;
    param_22 = _e113;
    param_23 = 1i;
    let _e114 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor1_ = _e114;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e119 = sampledColor0_;
    let _e120 = frag_color;
    color0_ = (_e119 * _e120);
    if override_type_3_2 {
        let _e122 = sampledColor1_;
        color1_ = _e122;
        let _e123 = color0_;
        let _e125 = color1_;
        let _e127 = (_e123.xyz + _e125.xyz);
        let _e129 = color0_[3u];
        let _e131 = color1_[3u];
        base = vec4<f32>(_e127.x, _e127.y, _e127.z, (_e129 * _e131));
    } else {
        if override_type_3_3 {
            let _e137 = sampledColor1_;
            let _e138 = frag_color;
            color1_1 = (_e137 * _e138);
            let _e140 = color0_;
            let _e142 = color1_1;
            let _e144 = (_e140.xyz + _e142.xyz);
            let _e146 = color0_[3u];
            let _e148 = color1_1[3u];
            base = vec4<f32>(_e144.x, _e144.y, _e144.z, (_e146 * _e148));
        } else {
            let _e154 = sampledColor1_;
            let _e155 = frag_color;
            color1_2 = (_e154 * _e155);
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
    param_24 = _e174.xyz;
    let _e176 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_24));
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
        let _e248 = base;
        let _e251 = unnamed.advancedFogColorDensity;
        let _e253 = fogAmount;
        let _e255 = mix(_e248.xyz, _e251.xyz, vec3(_e253));
        base[0u] = _e255.x;
        base[1u] = _e255.y;
        base[2u] = _e255.z;
    }
    if override_type_3_5 {
        let _e263 = base[3u];
        if (_e263 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e265 = base;
            let _e267 = base;
            if (dot(_e265.xyz, _e267.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e271 = base;
    out_color = _e271;
    param_25 = 1f;
    let _e272 = base;
    param_26 = _e272;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_25), (&param_26));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
