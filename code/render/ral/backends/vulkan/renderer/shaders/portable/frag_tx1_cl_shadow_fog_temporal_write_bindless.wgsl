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
override override_type_3_4: bool = (override_type_3_2 || override_type_3_3);
override override_type_3_5: bool = (tex_mode == 3i);
override override_type_3_6: bool = (tex_mode == 4i);
override override_type_3_7: bool = (tex_mode == 5i);
override override_type_3_8: bool = (tex_mode == 6i);
override override_type_3_9: bool = (tex_mode == 7i);
override override_type_3_10: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_11: bool = (acff == 1i);
override override_type_3_12: bool = (acff == 2i);
override override_type_3_13: bool = (acff == 3i);
override override_type_3_14: bool = (acff == 1i);
override override_type_3_15: bool = (acff == 2i);
override override_type_3_16: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_17: bool = (discard_mode == 1i);
override override_type_3_18: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e109 = (*value);
    let _e110 = (*value);
    let _e112 = all((_e109 == _e110));
    phi_100_ = _e112;
    if _e112 {
        let _e113 = (*value);
        phi_100_ = all((abs(_e113) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e118 = phi_100_;
    return _e118;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e109 = (*value_1);
    let _e110 = (*value_1);
    let _e112 = all((_e109 == _e110));
    phi_85_ = _e112;
    if _e112 {
        let _e113 = (*value_1);
        phi_85_ = all((abs(_e113) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e118 = phi_85_;
    return _e118;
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
    let _e120 = temporalOutcome_1;
    let _e121 = (_e120 != 1u);
    phi_124_ = _e121;
    if !(_e121) {
        let _e123 = temporalCurrentClip_1;
        param = _e123;
        let _e124 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e124);
    }
    let _e127 = phi_124_;
    phi_133_ = _e127;
    if !(_e127) {
        let _e129 = temporalPreviousClip_1;
        param_1 = _e129;
        let _e130 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e130);
    }
    let _e133 = phi_133_;
    phi_143_ = _e133;
    if !(_e133) {
        let _e136 = temporalCurrentClip_1[3u];
        phi_143_ = (_e136 <= 0.000001f);
    }
    let _e139 = phi_143_;
    phi_150_ = _e139;
    if !(_e139) {
        let _e142 = temporalPreviousClip_1[3u];
        phi_150_ = (_e142 <= 0.000001f);
    }
    let _e145 = phi_150_;
    if _e145 {
        return;
    }
    let _e146 = temporalCurrentClip_1;
    let _e149 = temporalCurrentClip_1[3u];
    currentNdc = (_e146.xy / vec2(_e149));
    let _e152 = temporalPreviousClip_1;
    let _e155 = temporalPreviousClip_1[3u];
    previousNdc = (_e152.xy / vec2(_e155));
    let _e158 = currentNdc;
    param_2 = _e158;
    let _e159 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e160 = !(_e159);
    phi_179_ = _e160;
    if !(_e160) {
        let _e162 = previousNdc;
        param_3 = _e162;
        let _e163 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e163);
    }
    let _e166 = phi_179_;
    if _e166 {
        return;
    }
    let _e167 = currentNdc;
    currentUv = ((_e167 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e170 = previousNdc;
    previousUv = ((_e170 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e173 = currentUv;
    let _e174 = previousUv;
    velocity = (_e173 - _e174);
    let _e176 = velocity;
    param_4 = _e176;
    let _e177 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e177) {
        return;
    }
    let _e179 = velocity;
    out_temporal_velocity = _e179;
    let _e180 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e180, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e111 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e111 + 0.5f));
    let _e116 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e118 = fogType;
    let _e121 = fogType;
    return (((_e116 > 0.5f) && (_e118 >= 1i)) && (_e121 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e111 = wired_advanced_fog_enabled_u0028_();
    if !(_e111) {
        return 0f;
    }
    let _e114 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e114, 0.000001f));
    let _e119 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e119 + 0.5f));
    let _e122 = fogType_1;
    if (_e122 == 1i) {
        let _e126 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e126 <= 0f) {
            return 0f;
        }
        let _e128 = viewDepth;
        let _e131 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e128 / _e131), 0f, 1f);
    }
    let _e136 = unnamed.advancedFogColorDensity[3u];
    let _e138 = viewDepth;
    opticalDepth = (max(_e136, 0f) * _e138);
    let _e140 = fogType_1;
    if (_e140 == 2i) {
        let _e142 = opticalDepth;
        return clamp((1f - exp(-(_e142))), 0f, 1f);
    }
    let _e147 = opticalDepth;
    let _e148 = opticalDepth;
    return clamp((1f - exp(-((_e147 * _e148)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e115 = (*receiver);
    let _e116 = (*bias);
    z = (_e115 - _e116);
    let _e118 = (*worldDepth);
    let _e119 = z;
    world = select(1f, 0.88f, (_e118 < _e119));
    let _e122 = (*modelDepth);
    let _e123 = z;
    let _e124 = (_e122 >= _e123);
    phi_461_ = _e124;
    if !(_e124) {
        let _e126 = (*worldDepth);
        let _e127 = (*modelDepth);
        let _e129 = (*worldDepth);
        let _e130 = z;
        phi_461_ = ((_e126 > _e127) && (_e129 < _e130));
    }
    let _e134 = phi_461_;
    if _e134 {
        let _e135 = world;
        return _e135;
    }
    let _e136 = (*receiver);
    let _e137 = (*modelDepth);
    gap = ((_e136 - _e137) * 8192f);
    let _e140 = world;
    let _e141 = gap;
    return (_e140 * (0.48f + (0.52f * smoothstep(80f, 112f, _e141))));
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
        let _e120 = c;
        if (_e120 < 3i) {
            let _e122 = c;
            let _e125 = unnamed.cascadeMVP[_e122];
            let _e126 = (*worldPos);
            p = (_e125 * vec4<f32>(_e126.x, _e126.y, _e126.z, 1f)).xyz;
            let _e134 = p[0u];
            let _e137 = p[1u];
            let _e140 = (max(abs(_e134), abs(_e137)) >= 0.99f);
            phi_520_ = _e140;
            if !(_e140) {
                let _e143 = p[2u];
                phi_520_ = (_e143 <= 0f);
            }
            let _e146 = phi_520_;
            phi_527_ = _e146;
            if !(_e146) {
                let _e149 = p[2u];
                phi_527_ = (_e149 >= 1f);
            }
            let _e152 = phi_527_;
            if _e152 {
                continue;
            }
            let _e153 = c;
            (*outCascade) = _e153;
            let _e154 = p;
            let _e159 = vec2<i32>(((_e154.xy * 128f) + vec2(128f)));
            let _e160 = c;
            xy = vec3<i32>(_e159.x, _e159.y, _e160);
            let _e164 = xy;
            let _e170 = textureLoad(shadowMap, vec2<i32>(_e164.x, _e164.y), i32(_e164.z), 0i);
            world_1 = _e170.x;
            let _e172 = xy;
            let _e173 = (_e172 + vec3<i32>(256i, 0i, 0i));
            let _e179 = textureLoad(shadowMap, vec2<i32>(_e173.x, _e173.y), i32(_e173.z), 0i);
            model = _e179.x;
            let _e181 = c;
            let _e182 = c;
            let _e188 = world_1;
            param_5 = _e188;
            let _e189 = model;
            param_6 = _e189;
            let _e191 = p[2u];
            param_7 = _e191;
            param_8 = ((1.5f + (f32((_e181 * _e182)) * 2f)) / 8192f);
            let _e192 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e192;
        } else {
            break;
        }
        continuing {
            let _e193 = c;
            c = (_e193 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e114 = (*rgb);
    let _e115 = shadowData_1;
    param_9 = _e115.xyz;
    let _e118 = shadowData_1[3u];
    param_10 = _e118;
    let _e119 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e120 = param_11;
    ignoredCascade = _e120;
    return (_e114 * _e119);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;

    if override_type_3_ {
        let _e113 = (*rgb_1);
        param_12 = _e113;
        let _e114 = frag_tex_coord0_1;
        param_13 = _e114;
        let _e115 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e115;
    }
    if override_type_3_1 {
        let _e116 = (*rgb_1);
        param_14 = _e116;
        let _e117 = frag_tex_coord1_1;
        param_15 = _e117;
        let _e118 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e118;
    }
    let _e119 = (*rgb_1);
    return _e119;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e111 = (*rgb_2);
    let _e114 = unnamed.worldLightParams[0u];
    boosted = (_e111 * _e114);
    let _e117 = boosted[0u];
    let _e119 = boosted[1u];
    let _e121 = boosted[2u];
    peak = max(_e117, max(_e119, _e121));
    let _e124 = peak;
    if (_e124 > 1f) {
        let _e126 = peak;
        let _e127 = boosted;
        boosted = (_e127 / vec3(_e126));
    }
    let _e130 = boosted;
    return _e130;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e112 = (*c_1);
    (*c_1) = max(_e112, vec3<f32>(0f, 0f, 0f));
    let _e114 = (*c_1);
    cutoff = (_e114 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e116 = (*c_1);
    lo = (_e116 / vec3(12.92f));
    let _e119 = (*c_1);
    hi = pow(((_e119 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e124 = hi;
    let _e125 = lo;
    let _e126 = cutoff;
    return mix(_e124, _e125, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e126));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;

    let _e114 = (*role);
    let _e116 = (*role);
    let _e121 = unnamed.packed_indices[(_e114 / 4u)][(_e116 % 4u)];
    let _e124 = (*role);
    let _e126 = (*role);
    let _e131 = unnamed.packed_indices[(_e124 / 4u)][(_e126 % 4u)];
    let _e136 = (*uv);
    let _e137 = textureSample(wired_bindless_images[(_e121 & 4095u)], wired_bindless_samplers[((_e131 >> bitcast<u32>(12i)) & 255u)], _e136);
    c_2 = _e137;
    let _e138 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e138))) == 0i) {
        let _e143 = c_2;
        param_16 = _e143.xyz;
        let _e145 = sRGBToLinear_u0028_vf3_u003b((&param_16));
        c_2[0u] = _e145.x;
        c_2[1u] = _e145.y;
        c_2[2u] = _e145.z;
    }
    let _e152 = (*slot);
    if (lightmap_slot == (_e152 + 1i)) {
        let _e155 = c_2;
        param_17 = _e155.xyz;
        let _e157 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_17));
        c_2[0u] = _e157.x;
        c_2[1u] = _e157.y;
        c_2[2u] = _e157.z;
    }
    let _e164 = c_2;
    return _e164;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_18: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_19: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_20: u32;
    var param_21: vec2<f32>;
    var param_22: i32;
    var sampledColor1_: vec4<f32>;
    var param_23: u32;
    var param_24: vec2<f32>;
    var param_25: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_26: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_27: f32;
    var param_28: vec4<f32>;

    let _e140 = unnamed.packed_indices[0i][3u];
    let _e146 = unnamed.packed_indices[0i][3u];
    let _e151 = fog_tex_coord_1;
    let _e152 = textureSample(wired_bindless_images[(_e140 & 4095u)], wired_bindless_samplers[((_e146 >> bitcast<u32>(12i)) & 255u)], _e151);
    fog = _e152;
    let _e153 = frag_color0In_1;
    param_18 = _e153.xyz;
    let _e155 = sRGBToLinear_u0028_vf3_u003b((&param_18));
    let _e157 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e155.x, _e155.y, _e155.z, _e157);
    let _e162 = frag_color1In_1;
    param_19 = _e162.xyz;
    let _e164 = sRGBToLinear_u0028_vf3_u003b((&param_19));
    let _e166 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e164.x, _e164.y, _e164.z, _e166);
    param_20 = 0u;
    let _e171 = frag_tex_coord0_1;
    param_21 = _e171;
    param_22 = 0i;
    let _e172 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_20), (&param_21), (&param_22));
    sampledColor0_ = _e172;
    param_23 = 1u;
    let _e173 = frag_tex_coord1_1;
    param_24 = _e173;
    param_25 = 1i;
    let _e174 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_23), (&param_24), (&param_25));
    sampledColor1_ = _e174;
    let _e175 = sampledColor0_;
    let _e176 = frag_color0_;
    color0_ = (_e175 * _e176);
    if override_type_3_4 {
        let _e178 = sampledColor1_;
        let _e179 = frag_color1_;
        color1_ = (_e178 * _e179);
        let _e181 = color0_;
        let _e183 = color1_;
        let _e185 = (_e181.xyz + _e183.xyz);
        let _e187 = color0_[3u];
        let _e189 = color1_[3u];
        base = vec4<f32>(_e185.x, _e185.y, _e185.z, (_e187 * _e189));
    } else {
        if override_type_3_5 {
            let _e195 = sampledColor1_;
            let _e196 = frag_color1_;
            color1_1 = (_e195 * _e196);
            let _e199 = color0_[3u];
            let _e200 = color0_;
            color0_ = (_e200 * _e199);
            let _e203 = color1_1[3u];
            let _e204 = color1_1;
            color1_1 = (_e204 * _e203);
            let _e206 = color0_;
            let _e208 = color1_1;
            let _e210 = (_e206.xyz + _e208.xyz);
            let _e212 = color0_[3u];
            let _e214 = color1_1[3u];
            base = vec4<f32>(_e210.x, _e210.y, _e210.z, (_e212 * _e214));
        } else {
            if override_type_3_6 {
                let _e220 = sampledColor1_;
                let _e221 = frag_color1_;
                color1_2 = (_e220 * _e221);
                let _e224 = color0_[3u];
                let _e226 = color0_;
                color0_ = (_e226 * (1f - _e224));
                let _e229 = color1_2[3u];
                let _e231 = color1_2;
                color1_2 = (_e231 * (1f - _e229));
                let _e233 = color0_;
                let _e235 = color1_2;
                let _e237 = (_e233.xyz + _e235.xyz);
                let _e239 = color0_[3u];
                let _e241 = color1_2[3u];
                base = vec4<f32>(_e237.x, _e237.y, _e237.z, (_e239 * _e241));
            } else {
                if override_type_3_7 {
                    let _e247 = sampledColor1_;
                    let _e248 = frag_color1_;
                    color1_3 = (_e247 * _e248);
                    let _e250 = color0_;
                    let _e251 = color1_3;
                    let _e253 = color1_3[3u];
                    base = mix(_e250, _e251, vec4(_e253));
                } else {
                    if override_type_3_8 {
                        let _e256 = sampledColor1_;
                        let _e257 = frag_color1_;
                        color1_4 = (_e256 * _e257);
                        let _e259 = color1_4;
                        let _e260 = color0_;
                        let _e262 = color1_4[3u];
                        base = mix(_e259, _e260, vec4(_e262));
                    } else {
                        if override_type_3_9 {
                            let _e265 = sampledColor1_;
                            let _e266 = frag_color1_;
                            color1_5 = (_e265 * _e266);
                            let _e268 = color1_5;
                            let _e270 = color1_5[3u];
                            let _e273 = color0_;
                            base = ((_e268 + vec4(_e270)) * _e273);
                        } else {
                            let _e275 = sampledColor1_;
                            let _e276 = frag_color1_;
                            color1_6 = (_e275 * _e276);
                            let _e278 = color0_;
                            let _e280 = color1_6;
                            let _e282 = (_e278.xyz * _e280.xyz);
                            base[0u] = _e282.x;
                            base[1u] = _e282.y;
                            base[2u] = _e282.z;
                            let _e290 = color0_[3u];
                            let _e292 = color1_6[3u];
                            base[3u] = (_e290 * _e292);
                        }
                    }
                }
            }
        }
    }
    let _e295 = base;
    param_26 = _e295.xyz;
    let _e297 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_26));
    base[0u] = _e297.x;
    base[1u] = _e297.y;
    base[2u] = _e297.z;
    if override_type_3_10 {
        let _e306 = unnamed.worldLightParams[1u];
        wetness = clamp(_e306, 0f, 1f);
        let _e310 = unnamed.worldLightParams[2u];
        frost = clamp(_e310, 0f, 1f);
        let _e312 = base;
        luminance = dot(_e312.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e315 = wetness;
        let _e317 = base;
        let _e319 = (_e317.xyz * mix(1f, 0.82f, _e315));
        base[0u] = _e319.x;
        base[1u] = _e319.y;
        base[2u] = _e319.z;
        let _e326 = base;
        let _e328 = luminance;
        let _e330 = luminance;
        let _e332 = luminance;
        let _e334 = frost;
        let _e337 = mix(_e326.xyz, vec3<f32>((_e328 * 0.88f), (_e330 * 0.94f), _e332), vec3((_e334 * 0.55f)));
        base[0u] = _e337.x;
        base[1u] = _e337.y;
        base[2u] = _e337.z;
    }
    let _e346 = unnamed.materialFactors[0u];
    if (_e346 >= 0f) {
        let _e349 = unnamed.materialBaseColor;
        let _e350 = base;
        base = (_e350 * _e349);
    }
    let _e352 = color0_;
    let _e355 = unnamed.emissionRadiance;
    let _e358 = base;
    let _e360 = (_e358.xyz + (_e352.xyz * _e355.xyz));
    base[0u] = _e360.x;
    base[1u] = _e360.y;
    base[2u] = _e360.z;
    let _e367 = wired_advanced_fog_enabled_u0028_();
    if _e367 {
        let _e368 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e368;
        if override_type_3_11 {
            let _e369 = fogAmount;
            let _e371 = base;
            let _e373 = (_e371.xyz * (1f - _e369));
            base[0u] = _e373.x;
            base[1u] = _e373.y;
            base[2u] = _e373.z;
        } else {
            if override_type_3_12 {
                let _e380 = fogAmount;
                let _e382 = base;
                base = (_e382 * (1f - _e380));
            } else {
                if override_type_3_13 {
                    let _e384 = fogAmount;
                    let _e387 = base[3u];
                    base[3u] = (_e387 * (1f - _e384));
                } else {
                    let _e390 = base;
                    let _e393 = unnamed.advancedFogColorDensity;
                    let _e395 = fogAmount;
                    let _e397 = mix(_e390.xyz, _e393.xyz, vec3(_e395));
                    base[0u] = _e397.x;
                    base[1u] = _e397.y;
                    base[2u] = _e397.z;
                }
            }
        }
    } else {
        if override_type_3_14 {
            let _e404 = base;
            let _e407 = fog[3u];
            let _e409 = (_e404.xyz * (1f - _e407));
            base[0u] = _e409.x;
            base[1u] = _e409.y;
            base[2u] = _e409.z;
        } else {
            if override_type_3_15 {
                let _e416 = base;
                let _e418 = fog[3u];
                base = (_e416 * (1f - _e418));
            } else {
                if override_type_3_16 {
                    let _e422 = base[3u];
                    let _e424 = fog[3u];
                    base[3u] = (_e422 * (1f - _e424));
                } else {
                    let _e428 = base;
                    let _e429 = fog;
                    let _e431 = unnamed.fogColor;
                    let _e434 = fog[3u];
                    base = mix(_e428, (_e429 * _e431), vec4(_e434));
                }
            }
        }
    }
    if override_type_3_17 {
        let _e438 = base[3u];
        if (_e438 == 0f) {
            discard;
        }
    } else {
        if override_type_3_18 {
            let _e440 = base;
            let _e442 = base;
            if (dot(_e440.xyz, _e442.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e446 = base;
    out_color = _e446;
    param_27 = 1f;
    let _e447 = base;
    param_28 = _e447;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_27), (&param_28));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
