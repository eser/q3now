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
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_6: bool = (discard_mode == 1i);
override override_type_3_7: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e92 = (*value);
    let _e93 = (*value);
    let _e95 = all((_e92 == _e93));
    phi_100_ = _e95;
    if _e95 {
        let _e96 = (*value);
        phi_100_ = all((abs(_e96) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e101 = phi_100_;
    return _e101;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e92 = (*value_1);
    let _e93 = (*value_1);
    let _e95 = all((_e92 == _e93));
    phi_85_ = _e95;
    if _e95 {
        let _e96 = (*value_1);
        phi_85_ = all((abs(_e96) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e101 = phi_85_;
    return _e101;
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
    let _e103 = temporalOutcome_1;
    let _e104 = (_e103 != 1u);
    phi_124_ = _e104;
    if !(_e104) {
        let _e106 = temporalCurrentClip_1;
        param = _e106;
        let _e107 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e107);
    }
    let _e110 = phi_124_;
    phi_133_ = _e110;
    if !(_e110) {
        let _e112 = temporalPreviousClip_1;
        param_1 = _e112;
        let _e113 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e113);
    }
    let _e116 = phi_133_;
    phi_143_ = _e116;
    if !(_e116) {
        let _e119 = temporalCurrentClip_1[3u];
        phi_143_ = (_e119 <= 0.000001f);
    }
    let _e122 = phi_143_;
    phi_150_ = _e122;
    if !(_e122) {
        let _e125 = temporalPreviousClip_1[3u];
        phi_150_ = (_e125 <= 0.000001f);
    }
    let _e128 = phi_150_;
    if _e128 {
        return;
    }
    let _e129 = temporalCurrentClip_1;
    let _e132 = temporalCurrentClip_1[3u];
    currentNdc = (_e129.xy / vec2(_e132));
    let _e135 = temporalPreviousClip_1;
    let _e138 = temporalPreviousClip_1[3u];
    previousNdc = (_e135.xy / vec2(_e138));
    let _e141 = currentNdc;
    param_2 = _e141;
    let _e142 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e143 = !(_e142);
    phi_179_ = _e143;
    if !(_e143) {
        let _e145 = previousNdc;
        param_3 = _e145;
        let _e146 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e146);
    }
    let _e149 = phi_179_;
    if _e149 {
        return;
    }
    let _e150 = currentNdc;
    currentUv = ((_e150 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e153 = previousNdc;
    previousUv = ((_e153 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e156 = currentUv;
    let _e157 = previousUv;
    velocity = (_e156 - _e157);
    let _e159 = velocity;
    param_4 = _e159;
    let _e160 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e160) {
        return;
    }
    let _e162 = velocity;
    out_temporal_velocity = _e162;
    let _e163 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e163, 0f, 1f), 0f, 0f, 1f);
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

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e98 = (*receiver);
    let _e99 = (*bias);
    z = (_e98 - _e99);
    let _e101 = (*worldDepth);
    let _e102 = z;
    world = select(1f, 0.88f, (_e101 < _e102));
    let _e105 = (*modelDepth);
    let _e106 = z;
    let _e107 = (_e105 >= _e106);
    phi_461_ = _e107;
    if !(_e107) {
        let _e109 = (*worldDepth);
        let _e110 = (*modelDepth);
        let _e112 = (*worldDepth);
        let _e113 = z;
        phi_461_ = ((_e109 > _e110) && (_e112 < _e113));
    }
    let _e117 = phi_461_;
    if _e117 {
        let _e118 = world;
        return _e118;
    }
    let _e119 = (*receiver);
    let _e120 = (*modelDepth);
    gap = ((_e119 - _e120) * 8192f);
    let _e123 = world;
    let _e124 = gap;
    return (_e123 * (0.48f + (0.52f * smoothstep(80f, 112f, _e124))));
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
        let _e103 = c;
        if (_e103 < 3i) {
            let _e105 = c;
            let _e108 = unnamed.cascadeMVP[_e105];
            let _e109 = (*worldPos);
            p = (_e108 * vec4<f32>(_e109.x, _e109.y, _e109.z, 1f)).xyz;
            let _e117 = p[0u];
            let _e120 = p[1u];
            let _e123 = (max(abs(_e117), abs(_e120)) >= 0.99f);
            phi_520_ = _e123;
            if !(_e123) {
                let _e126 = p[2u];
                phi_520_ = (_e126 <= 0f);
            }
            let _e129 = phi_520_;
            phi_527_ = _e129;
            if !(_e129) {
                let _e132 = p[2u];
                phi_527_ = (_e132 >= 1f);
            }
            let _e135 = phi_527_;
            if _e135 {
                continue;
            }
            let _e136 = c;
            (*outCascade) = _e136;
            let _e137 = p;
            let _e142 = vec2<i32>(((_e137.xy * 128f) + vec2(128f)));
            let _e143 = c;
            xy = vec3<i32>(_e142.x, _e142.y, _e143);
            let _e147 = xy;
            let _e153 = textureLoad(shadowMap, vec2<i32>(_e147.x, _e147.y), i32(_e147.z), 0i);
            world_1 = _e153.x;
            let _e155 = xy;
            let _e156 = (_e155 + vec3<i32>(256i, 0i, 0i));
            let _e162 = textureLoad(shadowMap, vec2<i32>(_e156.x, _e156.y), i32(_e156.z), 0i);
            model = _e162.x;
            let _e164 = c;
            let _e165 = c;
            let _e171 = world_1;
            param_5 = _e171;
            let _e172 = model;
            param_6 = _e172;
            let _e174 = p[2u];
            param_7 = _e174;
            param_8 = ((1.5f + (f32((_e164 * _e165)) * 2f)) / 8192f);
            let _e175 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e175;
        } else {
            break;
        }
        continuing {
            let _e176 = c;
            c = (_e176 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e97 = (*rgb);
    let _e98 = shadowData_1;
    param_9 = _e98.xyz;
    let _e101 = shadowData_1[3u];
    param_10 = _e101;
    let _e102 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e103 = param_11;
    ignoredCascade = _e103;
    return (_e97 * _e102);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;
    var param_16: vec3<f32>;
    var param_17: vec2<f32>;

    if override_type_3_ {
        let _e98 = (*rgb_1);
        param_12 = _e98;
        let _e99 = frag_tex_coord0_1;
        param_13 = _e99;
        let _e100 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e100;
    }
    if override_type_3_1 {
        let _e101 = (*rgb_1);
        param_14 = _e101;
        let _e102 = frag_tex_coord1_1;
        param_15 = _e102;
        let _e103 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e103;
    }
    if override_type_3_2 {
        let _e104 = (*rgb_1);
        param_16 = _e104;
        let _e105 = frag_tex_coord2_1;
        param_17 = _e105;
        let _e106 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_16), (&param_17));
        return _e106;
    }
    let _e107 = (*rgb_1);
    return _e107;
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
    var param_18: vec3<f32>;
    var param_19: vec3<f32>;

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
        param_18 = _e126.xyz;
        let _e128 = sRGBToLinear_u0028_vf3_u003b((&param_18));
        c_2[0u] = _e128.x;
        c_2[1u] = _e128.y;
        c_2[2u] = _e128.z;
    }
    let _e135 = (*slot);
    if (lightmap_slot == (_e135 + 1i)) {
        let _e138 = c_2;
        param_19 = _e138.xyz;
        let _e140 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_19));
        c_2[0u] = _e140.x;
        c_2[1u] = _e140.y;
        c_2[2u] = _e140.z;
    }
    let _e147 = c_2;
    return _e147;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_20: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_21: u32;
    var param_22: vec2<f32>;
    var param_23: i32;
    var sampledColor1_: vec4<f32>;
    var param_24: u32;
    var param_25: vec2<f32>;
    var param_26: i32;
    var sampledColor2_: vec4<f32>;
    var param_27: u32;
    var param_28: vec2<f32>;
    var param_29: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_30: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_31: f32;
    var param_32: vec4<f32>;

    let _e120 = frag_color0In_1;
    param_20 = _e120.xyz;
    let _e122 = sRGBToLinear_u0028_vf3_u003b((&param_20));
    let _e124 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e122.x, _e122.y, _e122.z, _e124);
    param_21 = 0u;
    let _e129 = frag_tex_coord0_1;
    param_22 = _e129;
    param_23 = 0i;
    let _e130 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor0_ = _e130;
    param_24 = 1u;
    let _e131 = frag_tex_coord1_1;
    param_25 = _e131;
    param_26 = 1i;
    let _e132 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_24), (&param_25), (&param_26));
    sampledColor1_ = _e132;
    param_27 = 2u;
    let _e133 = frag_tex_coord2_1;
    param_28 = _e133;
    param_29 = 2i;
    let _e134 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_27), (&param_28), (&param_29));
    sampledColor2_ = _e134;
    let _e135 = sampledColor0_;
    let _e136 = frag_color0_;
    color0_ = (_e135 * _e136);
    if override_type_3_3 {
        let _e138 = sampledColor1_;
        color1_ = _e138;
        let _e139 = sampledColor2_;
        color2_ = _e139;
        let _e140 = color0_;
        let _e142 = color1_;
        let _e145 = color2_;
        let _e147 = ((_e140.xyz + _e142.xyz) + _e145.xyz);
        let _e149 = color0_[3u];
        let _e151 = color1_[3u];
        let _e154 = color2_[3u];
        base = vec4<f32>(_e147.x, _e147.y, _e147.z, ((_e149 * _e151) * _e154));
    } else {
        if override_type_3_4 {
            let _e160 = sampledColor1_;
            let _e161 = frag_color0_;
            color1_1 = (_e160 * _e161);
            let _e163 = sampledColor2_;
            let _e164 = frag_color0_;
            color2_1 = (_e163 * _e164);
            let _e166 = color0_;
            let _e168 = color1_1;
            let _e171 = color2_1;
            let _e173 = ((_e166.xyz + _e168.xyz) + _e171.xyz);
            let _e175 = color0_[3u];
            let _e177 = color1_1[3u];
            let _e180 = color2_1[3u];
            base = vec4<f32>(_e173.x, _e173.y, _e173.z, ((_e175 * _e177) * _e180));
        } else {
            let _e186 = sampledColor1_;
            color1_2 = _e186;
            let _e187 = sampledColor2_;
            color2_2 = _e187;
            let _e188 = color0_;
            let _e190 = color1_2;
            let _e193 = color2_2;
            let _e195 = ((_e188.xyz * _e190.xyz) * _e193.xyz);
            base[0u] = _e195.x;
            base[1u] = _e195.y;
            base[2u] = _e195.z;
            let _e203 = color0_[3u];
            let _e205 = color1_2[3u];
            let _e208 = color2_2[3u];
            base[3u] = ((_e203 * _e205) * _e208);
        }
    }
    let _e211 = base;
    param_30 = _e211.xyz;
    let _e213 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_30));
    base[0u] = _e213.x;
    base[1u] = _e213.y;
    base[2u] = _e213.z;
    if override_type_3_5 {
        let _e222 = unnamed.worldLightParams[1u];
        wetness = clamp(_e222, 0f, 1f);
        let _e226 = unnamed.worldLightParams[2u];
        frost = clamp(_e226, 0f, 1f);
        let _e228 = base;
        luminance = dot(_e228.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e231 = wetness;
        let _e233 = base;
        let _e235 = (_e233.xyz * mix(1f, 0.82f, _e231));
        base[0u] = _e235.x;
        base[1u] = _e235.y;
        base[2u] = _e235.z;
        let _e242 = base;
        let _e244 = luminance;
        let _e246 = luminance;
        let _e248 = luminance;
        let _e250 = frost;
        let _e253 = mix(_e242.xyz, vec3<f32>((_e244 * 0.88f), (_e246 * 0.94f), _e248), vec3((_e250 * 0.55f)));
        base[0u] = _e253.x;
        base[1u] = _e253.y;
        base[2u] = _e253.z;
    }
    let _e262 = unnamed.materialFactors[0u];
    if (_e262 >= 0f) {
        let _e265 = unnamed.materialBaseColor;
        let _e266 = base;
        base = (_e266 * _e265);
    }
    let _e268 = color0_;
    let _e271 = unnamed.emissionRadiance;
    let _e274 = base;
    let _e276 = (_e274.xyz + (_e268.xyz * _e271.xyz));
    base[0u] = _e276.x;
    base[1u] = _e276.y;
    base[2u] = _e276.z;
    let _e283 = wired_advanced_fog_enabled_u0028_();
    if _e283 {
        let _e284 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e284;
        let _e285 = base;
        let _e288 = unnamed.advancedFogColorDensity;
        let _e290 = fogAmount;
        let _e292 = mix(_e285.xyz, _e288.xyz, vec3(_e290));
        base[0u] = _e292.x;
        base[1u] = _e292.y;
        base[2u] = _e292.z;
    }
    if override_type_3_6 {
        let _e300 = base[3u];
        if (_e300 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e302 = base;
            let _e304 = base;
            if (dot(_e302.xyz, _e304.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e308 = base;
    out_color = _e308;
    param_31 = 1f;
    let _e309 = base;
    param_32 = _e309;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_31), (&param_32));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
