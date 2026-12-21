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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e90 = (*value);
    let _e91 = (*value);
    let _e93 = all((_e90 == _e91));
    phi_100_ = _e93;
    if _e93 {
        let _e94 = (*value);
        phi_100_ = all((abs(_e94) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e99 = phi_100_;
    return _e99;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e90 = (*value_1);
    let _e91 = (*value_1);
    let _e93 = all((_e90 == _e91));
    phi_85_ = _e93;
    if _e93 {
        let _e94 = (*value_1);
        phi_85_ = all((abs(_e94) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e99 = phi_85_;
    return _e99;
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
    let _e101 = temporalOutcome_1;
    let _e102 = (_e101 != 1u);
    phi_124_ = _e102;
    if !(_e102) {
        let _e104 = temporalCurrentClip_1;
        param = _e104;
        let _e105 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e105);
    }
    let _e108 = phi_124_;
    phi_133_ = _e108;
    if !(_e108) {
        let _e110 = temporalPreviousClip_1;
        param_1 = _e110;
        let _e111 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e111);
    }
    let _e114 = phi_133_;
    phi_143_ = _e114;
    if !(_e114) {
        let _e117 = temporalCurrentClip_1[3u];
        phi_143_ = (_e117 <= 0.000001f);
    }
    let _e120 = phi_143_;
    phi_150_ = _e120;
    if !(_e120) {
        let _e123 = temporalPreviousClip_1[3u];
        phi_150_ = (_e123 <= 0.000001f);
    }
    let _e126 = phi_150_;
    if _e126 {
        return;
    }
    let _e127 = temporalCurrentClip_1;
    let _e130 = temporalCurrentClip_1[3u];
    currentNdc = (_e127.xy / vec2(_e130));
    let _e133 = temporalPreviousClip_1;
    let _e136 = temporalPreviousClip_1[3u];
    previousNdc = (_e133.xy / vec2(_e136));
    let _e139 = currentNdc;
    param_2 = _e139;
    let _e140 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e141 = !(_e140);
    phi_179_ = _e141;
    if !(_e141) {
        let _e143 = previousNdc;
        param_3 = _e143;
        let _e144 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e144);
    }
    let _e147 = phi_179_;
    if _e147 {
        return;
    }
    let _e148 = currentNdc;
    currentUv = ((_e148 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e151 = previousNdc;
    previousUv = ((_e151 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e154 = currentUv;
    let _e155 = previousUv;
    velocity = (_e154 - _e155);
    let _e157 = velocity;
    param_4 = _e157;
    let _e158 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e158) {
        return;
    }
    let _e160 = velocity;
    out_temporal_velocity = _e160;
    let _e161 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e161, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e92 + 0.5f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e99 = fogType;
    let _e102 = fogType;
    return (((_e97 > 0.5f) && (_e99 >= 1i)) && (_e102 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e92 = wired_advanced_fog_enabled_u0028_();
    if !(_e92) {
        return 0f;
    }
    let _e95 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e95, 0.000001f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e100 + 0.5f));
    let _e103 = fogType_1;
    if (_e103 == 1i) {
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e107 <= 0f) {
            return 0f;
        }
        let _e109 = viewDepth;
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e109 / _e112), 0f, 1f);
    }
    let _e117 = unnamed.advancedFogColorDensity[3u];
    let _e119 = viewDepth;
    opticalDepth = (max(_e117, 0f) * _e119);
    let _e121 = fogType_1;
    if (_e121 == 2i) {
        let _e123 = opticalDepth;
        return clamp((1f - exp(-(_e123))), 0f, 1f);
    }
    let _e128 = opticalDepth;
    let _e129 = opticalDepth;
    return clamp((1f - exp(-((_e128 * _e129)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e96 = (*receiver);
    let _e97 = (*bias);
    z = (_e96 - _e97);
    let _e99 = (*worldDepth);
    let _e100 = z;
    world = select(1f, 0.88f, (_e99 < _e100));
    let _e103 = (*modelDepth);
    let _e104 = z;
    let _e105 = (_e103 >= _e104);
    phi_461_ = _e105;
    if !(_e105) {
        let _e107 = (*worldDepth);
        let _e108 = (*modelDepth);
        let _e110 = (*worldDepth);
        let _e111 = z;
        phi_461_ = ((_e107 > _e108) && (_e110 < _e111));
    }
    let _e115 = phi_461_;
    if _e115 {
        let _e116 = world;
        return _e116;
    }
    let _e117 = (*receiver);
    let _e118 = (*modelDepth);
    gap = ((_e117 - _e118) * 8192f);
    let _e121 = world;
    let _e122 = gap;
    return (_e121 * (0.48f + (0.52f * smoothstep(80f, 112f, _e122))));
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
        let _e101 = c;
        if (_e101 < 3i) {
            let _e103 = c;
            let _e106 = unnamed.cascadeMVP[_e103];
            let _e107 = (*worldPos);
            p = (_e106 * vec4<f32>(_e107.x, _e107.y, _e107.z, 1f)).xyz;
            let _e115 = p[0u];
            let _e118 = p[1u];
            let _e121 = (max(abs(_e115), abs(_e118)) >= 0.99f);
            phi_520_ = _e121;
            if !(_e121) {
                let _e124 = p[2u];
                phi_520_ = (_e124 <= 0f);
            }
            let _e127 = phi_520_;
            phi_527_ = _e127;
            if !(_e127) {
                let _e130 = p[2u];
                phi_527_ = (_e130 >= 1f);
            }
            let _e133 = phi_527_;
            if _e133 {
                continue;
            }
            let _e134 = c;
            (*outCascade) = _e134;
            let _e135 = p;
            let _e140 = vec2<i32>(((_e135.xy * 128f) + vec2(128f)));
            let _e141 = c;
            xy = vec3<i32>(_e140.x, _e140.y, _e141);
            let _e145 = xy;
            let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
            world_1 = _e151.x;
            let _e153 = xy;
            let _e154 = (_e153 + vec3<i32>(256i, 0i, 0i));
            let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
            model = _e160.x;
            let _e162 = c;
            let _e163 = c;
            let _e169 = world_1;
            param_5 = _e169;
            let _e170 = model;
            param_6 = _e170;
            let _e172 = p[2u];
            param_7 = _e172;
            param_8 = ((1.5f + (f32((_e162 * _e163)) * 2f)) / 8192f);
            let _e173 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e173;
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
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e95 = (*rgb);
    let _e96 = shadowData_1;
    param_9 = _e96.xyz;
    let _e99 = shadowData_1[3u];
    param_10 = _e99;
    let _e100 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e101 = param_11;
    ignoredCascade = _e101;
    return (_e95 * _e100);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;

    if override_type_3_ {
        let _e94 = (*rgb_1);
        param_12 = _e94;
        let _e95 = frag_tex_coord0_1;
        param_13 = _e95;
        let _e96 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e96;
    }
    if override_type_3_1 {
        let _e97 = (*rgb_1);
        param_14 = _e97;
        let _e98 = frag_tex_coord1_1;
        param_15 = _e98;
        let _e99 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e99;
    }
    let _e100 = (*rgb_1);
    return _e100;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e92 = (*rgb_2);
    let _e95 = unnamed.worldLightParams[0u];
    boosted = (_e92 * _e95);
    let _e98 = boosted[0u];
    let _e100 = boosted[1u];
    let _e102 = boosted[2u];
    peak = max(_e98, max(_e100, _e102));
    let _e105 = peak;
    if (_e105 > 1f) {
        let _e107 = peak;
        let _e108 = boosted;
        boosted = (_e108 / vec3(_e107));
    }
    let _e111 = boosted;
    return _e111;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e93 = (*c_1);
    (*c_1) = max(_e93, vec3<f32>(0f, 0f, 0f));
    let _e95 = (*c_1);
    cutoff = (_e95 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e97 = (*c_1);
    lo = (_e97 / vec3(12.92f));
    let _e100 = (*c_1);
    hi = pow(((_e100 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e105 = hi;
    let _e106 = lo;
    let _e107 = cutoff;
    return mix(_e105, _e106, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e107));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;

    let _e95 = (*role);
    let _e97 = (*role);
    let _e102 = unnamed.packed_indices[(_e95 / 4u)][(_e97 % 4u)];
    let _e105 = (*role);
    let _e107 = (*role);
    let _e112 = unnamed.packed_indices[(_e105 / 4u)][(_e107 % 4u)];
    let _e117 = (*uv);
    let _e118 = textureSample(wired_bindless_images[(_e102 & 4095u)], wired_bindless_samplers[((_e112 >> bitcast<u32>(12i)) & 255u)], _e117);
    c_2 = _e118;
    let _e119 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e119))) == 0i) {
        let _e124 = c_2;
        param_16 = _e124.xyz;
        let _e126 = sRGBToLinear_u0028_vf3_u003b((&param_16));
        c_2[0u] = _e126.x;
        c_2[1u] = _e126.y;
        c_2[2u] = _e126.z;
    }
    let _e133 = (*slot);
    if (lightmap_slot == (_e133 + 1i)) {
        let _e136 = c_2;
        param_17 = _e136.xyz;
        let _e138 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_17));
        c_2[0u] = _e138.x;
        c_2[1u] = _e138.y;
        c_2[2u] = _e138.z;
    }
    let _e145 = c_2;
    return _e145;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_18: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var sampledColor1_: vec4<f32>;
    var param_22: u32;
    var param_23: vec2<f32>;
    var param_24: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_25: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_26: f32;
    var param_27: vec4<f32>;

    let _e111 = frag_color0In_1;
    param_18 = _e111.xyz;
    let _e113 = sRGBToLinear_u0028_vf3_u003b((&param_18));
    let _e115 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e113.x, _e113.y, _e113.z, _e115);
    param_19 = 0u;
    let _e120 = frag_tex_coord0_1;
    param_20 = _e120;
    param_21 = 0i;
    let _e121 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor0_ = _e121;
    param_22 = 1u;
    let _e122 = frag_tex_coord1_1;
    param_23 = _e122;
    param_24 = 1i;
    let _e123 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_22), (&param_23), (&param_24));
    sampledColor1_ = _e123;
    let _e124 = sampledColor0_;
    let _e125 = frag_color0_;
    color0_ = (_e124 * _e125);
    if override_type_3_2 {
        let _e127 = sampledColor1_;
        color1_ = _e127;
        let _e128 = color0_;
        let _e130 = color1_;
        let _e132 = (_e128.xyz + _e130.xyz);
        let _e134 = color0_[3u];
        let _e136 = color1_[3u];
        base = vec4<f32>(_e132.x, _e132.y, _e132.z, (_e134 * _e136));
    } else {
        if override_type_3_3 {
            let _e142 = sampledColor1_;
            let _e143 = frag_color0_;
            color1_1 = (_e142 * _e143);
            let _e145 = color0_;
            let _e147 = color1_1;
            let _e149 = (_e145.xyz + _e147.xyz);
            let _e151 = color0_[3u];
            let _e153 = color1_1[3u];
            base = vec4<f32>(_e149.x, _e149.y, _e149.z, (_e151 * _e153));
        } else {
            let _e159 = sampledColor1_;
            color1_2 = _e159;
            let _e160 = color0_;
            let _e162 = color1_2;
            let _e164 = (_e160.xyz * _e162.xyz);
            base[0u] = _e164.x;
            base[1u] = _e164.y;
            base[2u] = _e164.z;
            let _e172 = color0_[3u];
            let _e174 = color1_2[3u];
            base[3u] = (_e172 * _e174);
        }
    }
    let _e177 = base;
    param_25 = _e177.xyz;
    let _e179 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_25));
    base[0u] = _e179.x;
    base[1u] = _e179.y;
    base[2u] = _e179.z;
    if override_type_3_4 {
        let _e188 = unnamed.worldLightParams[1u];
        wetness = clamp(_e188, 0f, 1f);
        let _e192 = unnamed.worldLightParams[2u];
        frost = clamp(_e192, 0f, 1f);
        let _e194 = base;
        luminance = dot(_e194.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e197 = wetness;
        let _e199 = base;
        let _e201 = (_e199.xyz * mix(1f, 0.82f, _e197));
        base[0u] = _e201.x;
        base[1u] = _e201.y;
        base[2u] = _e201.z;
        let _e208 = base;
        let _e210 = luminance;
        let _e212 = luminance;
        let _e214 = luminance;
        let _e216 = frost;
        let _e219 = mix(_e208.xyz, vec3<f32>((_e210 * 0.88f), (_e212 * 0.94f), _e214), vec3((_e216 * 0.55f)));
        base[0u] = _e219.x;
        base[1u] = _e219.y;
        base[2u] = _e219.z;
    }
    let _e228 = unnamed.materialFactors[0u];
    if (_e228 >= 0f) {
        let _e231 = unnamed.materialBaseColor;
        let _e232 = base;
        base = (_e232 * _e231);
    }
    let _e234 = color0_;
    let _e237 = unnamed.emissionRadiance;
    let _e240 = base;
    let _e242 = (_e240.xyz + (_e234.xyz * _e237.xyz));
    base[0u] = _e242.x;
    base[1u] = _e242.y;
    base[2u] = _e242.z;
    let _e249 = wired_advanced_fog_enabled_u0028_();
    if _e249 {
        let _e250 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e250;
        let _e251 = base;
        let _e254 = unnamed.advancedFogColorDensity;
        let _e256 = fogAmount;
        let _e258 = mix(_e251.xyz, _e254.xyz, vec3(_e256));
        base[0u] = _e258.x;
        base[1u] = _e258.y;
        base[2u] = _e258.z;
    }
    if override_type_3_5 {
        let _e266 = base[3u];
        if (_e266 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e268 = base;
            let _e270 = base;
            if (dot(_e268.xyz, _e270.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e274 = base;
    out_color = _e274;
    param_26 = 1f;
    let _e275 = base;
    param_27 = _e275;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_26), (&param_27));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
