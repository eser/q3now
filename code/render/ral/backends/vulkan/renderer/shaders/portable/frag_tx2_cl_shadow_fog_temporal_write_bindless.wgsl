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
override override_type_3_5: bool = (override_type_3_3 || override_type_3_4);
override override_type_3_6: bool = (tex_mode == 3i);
override override_type_3_7: bool = (tex_mode == 4i);
override override_type_3_8: bool = (tex_mode == 5i);
override override_type_3_9: bool = (tex_mode == 6i);
override override_type_3_10: bool = (tex_mode == 7i);
override override_type_3_11: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
override override_type_3_15: bool = (acff == 1i);
override override_type_3_16: bool = (acff == 2i);
override override_type_3_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_18: bool = (discard_mode == 1i);
override override_type_3_19: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e112 = (*value);
    let _e113 = (*value);
    let _e115 = all((_e112 == _e113));
    phi_100_ = _e115;
    if _e115 {
        let _e116 = (*value);
        phi_100_ = all((abs(_e116) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e121 = phi_100_;
    return _e121;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e112 = (*value_1);
    let _e113 = (*value_1);
    let _e115 = all((_e112 == _e113));
    phi_85_ = _e115;
    if _e115 {
        let _e116 = (*value_1);
        phi_85_ = all((abs(_e116) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e121 = phi_85_;
    return _e121;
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
    let _e123 = temporalOutcome_1;
    let _e124 = (_e123 != 1u);
    phi_124_ = _e124;
    if !(_e124) {
        let _e126 = temporalCurrentClip_1;
        param = _e126;
        let _e127 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e127);
    }
    let _e130 = phi_124_;
    phi_133_ = _e130;
    if !(_e130) {
        let _e132 = temporalPreviousClip_1;
        param_1 = _e132;
        let _e133 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e133);
    }
    let _e136 = phi_133_;
    phi_143_ = _e136;
    if !(_e136) {
        let _e139 = temporalCurrentClip_1[3u];
        phi_143_ = (_e139 <= 0.000001f);
    }
    let _e142 = phi_143_;
    phi_150_ = _e142;
    if !(_e142) {
        let _e145 = temporalPreviousClip_1[3u];
        phi_150_ = (_e145 <= 0.000001f);
    }
    let _e148 = phi_150_;
    if _e148 {
        return;
    }
    let _e149 = temporalCurrentClip_1;
    let _e152 = temporalCurrentClip_1[3u];
    currentNdc = (_e149.xy / vec2(_e152));
    let _e155 = temporalPreviousClip_1;
    let _e158 = temporalPreviousClip_1[3u];
    previousNdc = (_e155.xy / vec2(_e158));
    let _e161 = currentNdc;
    param_2 = _e161;
    let _e162 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e163 = !(_e162);
    phi_179_ = _e163;
    if !(_e163) {
        let _e165 = previousNdc;
        param_3 = _e165;
        let _e166 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e166);
    }
    let _e169 = phi_179_;
    if _e169 {
        return;
    }
    let _e170 = currentNdc;
    currentUv = ((_e170 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e173 = previousNdc;
    previousUv = ((_e173 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e176 = currentUv;
    let _e177 = previousUv;
    velocity = (_e176 - _e177);
    let _e179 = velocity;
    param_4 = _e179;
    let _e180 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e180) {
        return;
    }
    let _e182 = velocity;
    out_temporal_velocity = _e182;
    let _e183 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e183, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e114 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e114 + 0.5f));
    let _e119 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e121 = fogType;
    let _e124 = fogType;
    return (((_e119 > 0.5f) && (_e121 >= 1i)) && (_e124 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e114 = wired_advanced_fog_enabled_u0028_();
    if !(_e114) {
        return 0f;
    }
    let _e117 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e117, 0.000001f));
    let _e122 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e122 + 0.5f));
    let _e125 = fogType_1;
    if (_e125 == 1i) {
        let _e129 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e129 <= 0f) {
            return 0f;
        }
        let _e131 = viewDepth;
        let _e134 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e131 / _e134), 0f, 1f);
    }
    let _e139 = unnamed.advancedFogColorDensity[3u];
    let _e141 = viewDepth;
    opticalDepth = (max(_e139, 0f) * _e141);
    let _e143 = fogType_1;
    if (_e143 == 2i) {
        let _e145 = opticalDepth;
        return clamp((1f - exp(-(_e145))), 0f, 1f);
    }
    let _e150 = opticalDepth;
    let _e151 = opticalDepth;
    return clamp((1f - exp(-((_e150 * _e151)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e118 = (*receiver);
    let _e119 = (*bias);
    z = (_e118 - _e119);
    let _e121 = (*worldDepth);
    let _e122 = z;
    world = select(1f, 0.88f, (_e121 < _e122));
    let _e125 = (*modelDepth);
    let _e126 = z;
    let _e127 = (_e125 >= _e126);
    phi_461_ = _e127;
    if !(_e127) {
        let _e129 = (*worldDepth);
        let _e130 = (*modelDepth);
        let _e132 = (*worldDepth);
        let _e133 = z;
        phi_461_ = ((_e129 > _e130) && (_e132 < _e133));
    }
    let _e137 = phi_461_;
    if _e137 {
        let _e138 = world;
        return _e138;
    }
    let _e139 = (*receiver);
    let _e140 = (*modelDepth);
    gap = ((_e139 - _e140) * 8192f);
    let _e143 = world;
    let _e144 = gap;
    return (_e143 * (0.48f + (0.52f * smoothstep(80f, 112f, _e144))));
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
        let _e123 = c;
        if (_e123 < 3i) {
            let _e125 = c;
            let _e128 = unnamed.cascadeMVP[_e125];
            let _e129 = (*worldPos);
            p = (_e128 * vec4<f32>(_e129.x, _e129.y, _e129.z, 1f)).xyz;
            let _e137 = p[0u];
            let _e140 = p[1u];
            let _e143 = (max(abs(_e137), abs(_e140)) >= 0.99f);
            phi_520_ = _e143;
            if !(_e143) {
                let _e146 = p[2u];
                phi_520_ = (_e146 <= 0f);
            }
            let _e149 = phi_520_;
            phi_527_ = _e149;
            if !(_e149) {
                let _e152 = p[2u];
                phi_527_ = (_e152 >= 1f);
            }
            let _e155 = phi_527_;
            if _e155 {
                continue;
            }
            let _e156 = c;
            (*outCascade) = _e156;
            let _e157 = p;
            let _e162 = vec2<i32>(((_e157.xy * 128f) + vec2(128f)));
            let _e163 = c;
            xy = vec3<i32>(_e162.x, _e162.y, _e163);
            let _e167 = xy;
            let _e173 = textureLoad(shadowMap, vec2<i32>(_e167.x, _e167.y), i32(_e167.z), 0i);
            world_1 = _e173.x;
            let _e175 = xy;
            let _e176 = (_e175 + vec3<i32>(256i, 0i, 0i));
            let _e182 = textureLoad(shadowMap, vec2<i32>(_e176.x, _e176.y), i32(_e176.z), 0i);
            model = _e182.x;
            let _e184 = c;
            let _e185 = c;
            let _e191 = world_1;
            param_5 = _e191;
            let _e192 = model;
            param_6 = _e192;
            let _e194 = p[2u];
            param_7 = _e194;
            param_8 = ((1.5f + (f32((_e184 * _e185)) * 2f)) / 8192f);
            let _e195 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e195;
        } else {
            break;
        }
        continuing {
            let _e196 = c;
            c = (_e196 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e117 = (*rgb);
    let _e118 = shadowData_1;
    param_9 = _e118.xyz;
    let _e121 = shadowData_1[3u];
    param_10 = _e121;
    let _e122 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e123 = param_11;
    ignoredCascade = _e123;
    return (_e117 * _e122);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;
    var param_16: vec3<f32>;
    var param_17: vec2<f32>;

    if override_type_3_ {
        let _e118 = (*rgb_1);
        param_12 = _e118;
        let _e119 = frag_tex_coord0_1;
        param_13 = _e119;
        let _e120 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e120;
    }
    if override_type_3_1 {
        let _e121 = (*rgb_1);
        param_14 = _e121;
        let _e122 = frag_tex_coord1_1;
        param_15 = _e122;
        let _e123 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e123;
    }
    if override_type_3_2 {
        let _e124 = (*rgb_1);
        param_16 = _e124;
        let _e125 = frag_tex_coord2_1;
        param_17 = _e125;
        let _e126 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_16), (&param_17));
        return _e126;
    }
    let _e127 = (*rgb_1);
    return _e127;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e114 = (*rgb_2);
    let _e117 = unnamed.worldLightParams[0u];
    boosted = (_e114 * _e117);
    let _e120 = boosted[0u];
    let _e122 = boosted[1u];
    let _e124 = boosted[2u];
    peak = max(_e120, max(_e122, _e124));
    let _e127 = peak;
    if (_e127 > 1f) {
        let _e129 = peak;
        let _e130 = boosted;
        boosted = (_e130 / vec3(_e129));
    }
    let _e133 = boosted;
    return _e133;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e115 = (*c_1);
    (*c_1) = max(_e115, vec3<f32>(0f, 0f, 0f));
    let _e117 = (*c_1);
    cutoff = (_e117 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e119 = (*c_1);
    lo = (_e119 / vec3(12.92f));
    let _e122 = (*c_1);
    hi = pow(((_e122 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e127 = hi;
    let _e128 = lo;
    let _e129 = cutoff;
    return mix(_e127, _e128, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e129));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_18: vec3<f32>;
    var param_19: vec3<f32>;

    let _e117 = (*role);
    let _e119 = (*role);
    let _e124 = unnamed.packed_indices[(_e117 / 4u)][(_e119 % 4u)];
    let _e127 = (*role);
    let _e129 = (*role);
    let _e134 = unnamed.packed_indices[(_e127 / 4u)][(_e129 % 4u)];
    let _e139 = (*uv);
    let _e140 = textureSample(wired_bindless_images[(_e124 & 4095u)], wired_bindless_samplers[((_e134 >> bitcast<u32>(12i)) & 255u)], _e139);
    c_2 = _e140;
    let _e141 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e141))) == 0i) {
        let _e146 = c_2;
        param_18 = _e146.xyz;
        let _e148 = sRGBToLinear_u0028_vf3_u003b((&param_18));
        c_2[0u] = _e148.x;
        c_2[1u] = _e148.y;
        c_2[2u] = _e148.z;
    }
    let _e155 = (*slot);
    if (lightmap_slot == (_e155 + 1i)) {
        let _e158 = c_2;
        param_19 = _e158.xyz;
        let _e160 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_19));
        c_2[0u] = _e160.x;
        c_2[1u] = _e160.y;
        c_2[2u] = _e160.z;
    }
    let _e167 = c_2;
    return _e167;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_20: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_21: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_22: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_23: u32;
    var param_24: vec2<f32>;
    var param_25: i32;
    var sampledColor1_: vec4<f32>;
    var param_26: u32;
    var param_27: vec2<f32>;
    var param_28: i32;
    var sampledColor2_: vec4<f32>;
    var param_29: u32;
    var param_30: vec2<f32>;
    var param_31: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var param_32: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_33: f32;
    var param_34: vec4<f32>;

    let _e156 = unnamed.packed_indices[0i][3u];
    let _e162 = unnamed.packed_indices[0i][3u];
    let _e167 = fog_tex_coord_1;
    let _e168 = textureSample(wired_bindless_images[(_e156 & 4095u)], wired_bindless_samplers[((_e162 >> bitcast<u32>(12i)) & 255u)], _e167);
    fog = _e168;
    let _e169 = frag_color0In_1;
    param_20 = _e169.xyz;
    let _e171 = sRGBToLinear_u0028_vf3_u003b((&param_20));
    let _e173 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e171.x, _e171.y, _e171.z, _e173);
    let _e178 = frag_color1In_1;
    param_21 = _e178.xyz;
    let _e180 = sRGBToLinear_u0028_vf3_u003b((&param_21));
    let _e182 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e180.x, _e180.y, _e180.z, _e182);
    let _e187 = frag_color2In_1;
    param_22 = _e187.xyz;
    let _e189 = sRGBToLinear_u0028_vf3_u003b((&param_22));
    let _e191 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e189.x, _e189.y, _e189.z, _e191);
    param_23 = 0u;
    let _e196 = frag_tex_coord0_1;
    param_24 = _e196;
    param_25 = 0i;
    let _e197 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_23), (&param_24), (&param_25));
    sampledColor0_ = _e197;
    param_26 = 1u;
    let _e198 = frag_tex_coord1_1;
    param_27 = _e198;
    param_28 = 1i;
    let _e199 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_26), (&param_27), (&param_28));
    sampledColor1_ = _e199;
    param_29 = 2u;
    let _e200 = frag_tex_coord2_1;
    param_30 = _e200;
    param_31 = 2i;
    let _e201 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_29), (&param_30), (&param_31));
    sampledColor2_ = _e201;
    let _e202 = sampledColor0_;
    let _e203 = frag_color0_;
    color0_ = (_e202 * _e203);
    if override_type_3_5 {
        let _e205 = sampledColor1_;
        let _e206 = frag_color1_;
        color1_ = (_e205 * _e206);
        let _e208 = sampledColor2_;
        let _e209 = frag_color2_;
        color2_ = (_e208 * _e209);
        let _e211 = color0_;
        let _e213 = color1_;
        let _e216 = color2_;
        let _e218 = ((_e211.xyz + _e213.xyz) + _e216.xyz);
        let _e220 = color0_[3u];
        let _e222 = color1_[3u];
        let _e225 = color2_[3u];
        base = vec4<f32>(_e218.x, _e218.y, _e218.z, ((_e220 * _e222) * _e225));
    } else {
        if override_type_3_6 {
            let _e231 = sampledColor1_;
            let _e232 = frag_color1_;
            color1_1 = (_e231 * _e232);
            let _e234 = sampledColor2_;
            let _e235 = frag_color2_;
            color2_1 = (_e234 * _e235);
            let _e238 = color0_[3u];
            let _e239 = color0_;
            color0_ = (_e239 * _e238);
            let _e242 = color1_1[3u];
            let _e243 = color1_1;
            color1_1 = (_e243 * _e242);
            let _e246 = color2_1[3u];
            let _e247 = color2_1;
            color2_1 = (_e247 * _e246);
            let _e249 = color0_;
            let _e251 = color1_1;
            let _e254 = color2_1;
            let _e256 = ((_e249.xyz + _e251.xyz) + _e254.xyz);
            let _e258 = color0_[3u];
            let _e260 = color1_1[3u];
            let _e263 = color2_1[3u];
            base = vec4<f32>(_e256.x, _e256.y, _e256.z, ((_e258 * _e260) * _e263));
        } else {
            if override_type_3_7 {
                let _e269 = sampledColor1_;
                let _e270 = frag_color1_;
                color1_2 = (_e269 * _e270);
                let _e272 = sampledColor2_;
                let _e273 = frag_color2_;
                color2_2 = (_e272 * _e273);
                let _e276 = color0_[3u];
                let _e278 = color0_;
                color0_ = (_e278 * (1f - _e276));
                let _e281 = color1_2[3u];
                let _e283 = color1_2;
                color1_2 = (_e283 * (1f - _e281));
                let _e286 = color2_2[3u];
                let _e288 = color2_2;
                color2_2 = (_e288 * (1f - _e286));
                let _e290 = color0_;
                let _e292 = color1_2;
                let _e295 = color2_2;
                let _e297 = ((_e290.xyz + _e292.xyz) + _e295.xyz);
                let _e299 = color0_[3u];
                let _e301 = color1_2[3u];
                let _e304 = color2_2[3u];
                base = vec4<f32>(_e297.x, _e297.y, _e297.z, ((_e299 * _e301) * _e304));
            } else {
                if override_type_3_8 {
                    let _e310 = sampledColor1_;
                    let _e311 = frag_color1_;
                    color1_3 = (_e310 * _e311);
                    let _e313 = sampledColor2_;
                    let _e314 = frag_color2_;
                    color2_3 = (_e313 * _e314);
                    let _e316 = color0_;
                    let _e317 = color1_3;
                    let _e319 = color1_3[3u];
                    let _e322 = color2_3;
                    let _e324 = color2_3[3u];
                    base = mix(mix(_e316, _e317, vec4(_e319)), _e322, vec4(_e324));
                } else {
                    if override_type_3_9 {
                        let _e327 = sampledColor1_;
                        let _e328 = frag_color1_;
                        color1_4 = (_e327 * _e328);
                        let _e330 = sampledColor2_;
                        let _e331 = frag_color2_;
                        color2_4 = (_e330 * _e331);
                        let _e333 = color2_4;
                        let _e334 = color1_4;
                        let _e335 = color0_;
                        let _e337 = color1_4[3u];
                        let _e341 = color2_4[3u];
                        base = mix(_e333, mix(_e334, _e335, vec4(_e337)), vec4(_e341));
                    } else {
                        if override_type_3_10 {
                            let _e344 = sampledColor1_;
                            let _e345 = frag_color1_;
                            color1_5 = (_e344 * _e345);
                            let _e347 = sampledColor2_;
                            let _e348 = frag_color2_;
                            color2_5 = (_e347 * _e348);
                            let _e350 = color2_5;
                            let _e352 = color2_5[3u];
                            let _e355 = color1_5;
                            let _e357 = color1_5[3u];
                            let _e361 = color0_;
                            base = (((_e350 + vec4(_e352)) * (_e355 + vec4(_e357))) * _e361);
                        } else {
                            let _e363 = sampledColor1_;
                            let _e364 = frag_color1_;
                            color1_6 = (_e363 * _e364);
                            let _e366 = sampledColor2_;
                            let _e367 = frag_color2_;
                            color2_6 = (_e366 * _e367);
                            let _e369 = color0_;
                            let _e371 = color1_6;
                            let _e374 = color2_6;
                            let _e376 = ((_e369.xyz * _e371.xyz) * _e374.xyz);
                            base[0u] = _e376.x;
                            base[1u] = _e376.y;
                            base[2u] = _e376.z;
                            let _e384 = color0_[3u];
                            let _e386 = color1_6[3u];
                            let _e389 = color2_6[3u];
                            base[3u] = ((_e384 * _e386) * _e389);
                        }
                    }
                }
            }
        }
    }
    let _e392 = base;
    param_32 = _e392.xyz;
    let _e394 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_32));
    base[0u] = _e394.x;
    base[1u] = _e394.y;
    base[2u] = _e394.z;
    if override_type_3_11 {
        let _e403 = unnamed.worldLightParams[1u];
        wetness = clamp(_e403, 0f, 1f);
        let _e407 = unnamed.worldLightParams[2u];
        frost = clamp(_e407, 0f, 1f);
        let _e409 = base;
        luminance = dot(_e409.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e412 = wetness;
        let _e414 = base;
        let _e416 = (_e414.xyz * mix(1f, 0.82f, _e412));
        base[0u] = _e416.x;
        base[1u] = _e416.y;
        base[2u] = _e416.z;
        let _e423 = base;
        let _e425 = luminance;
        let _e427 = luminance;
        let _e429 = luminance;
        let _e431 = frost;
        let _e434 = mix(_e423.xyz, vec3<f32>((_e425 * 0.88f), (_e427 * 0.94f), _e429), vec3((_e431 * 0.55f)));
        base[0u] = _e434.x;
        base[1u] = _e434.y;
        base[2u] = _e434.z;
    }
    let _e443 = unnamed.materialFactors[0u];
    if (_e443 >= 0f) {
        let _e446 = unnamed.materialBaseColor;
        let _e447 = base;
        base = (_e447 * _e446);
    }
    let _e449 = color0_;
    let _e452 = unnamed.emissionRadiance;
    let _e455 = base;
    let _e457 = (_e455.xyz + (_e449.xyz * _e452.xyz));
    base[0u] = _e457.x;
    base[1u] = _e457.y;
    base[2u] = _e457.z;
    let _e464 = wired_advanced_fog_enabled_u0028_();
    if _e464 {
        let _e465 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e465;
        if override_type_3_12 {
            let _e466 = fogAmount;
            let _e468 = base;
            let _e470 = (_e468.xyz * (1f - _e466));
            base[0u] = _e470.x;
            base[1u] = _e470.y;
            base[2u] = _e470.z;
        } else {
            if override_type_3_13 {
                let _e477 = fogAmount;
                let _e479 = base;
                base = (_e479 * (1f - _e477));
            } else {
                if override_type_3_14 {
                    let _e481 = fogAmount;
                    let _e484 = base[3u];
                    base[3u] = (_e484 * (1f - _e481));
                } else {
                    let _e487 = base;
                    let _e490 = unnamed.advancedFogColorDensity;
                    let _e492 = fogAmount;
                    let _e494 = mix(_e487.xyz, _e490.xyz, vec3(_e492));
                    base[0u] = _e494.x;
                    base[1u] = _e494.y;
                    base[2u] = _e494.z;
                }
            }
        }
    } else {
        if override_type_3_15 {
            let _e501 = base;
            let _e504 = fog[3u];
            let _e506 = (_e501.xyz * (1f - _e504));
            base[0u] = _e506.x;
            base[1u] = _e506.y;
            base[2u] = _e506.z;
        } else {
            if override_type_3_16 {
                let _e513 = base;
                let _e515 = fog[3u];
                base = (_e513 * (1f - _e515));
            } else {
                if override_type_3_17 {
                    let _e519 = base[3u];
                    let _e521 = fog[3u];
                    base[3u] = (_e519 * (1f - _e521));
                } else {
                    let _e525 = base;
                    let _e526 = fog;
                    let _e528 = unnamed.fogColor;
                    let _e531 = fog[3u];
                    base = mix(_e525, (_e526 * _e528), vec4(_e531));
                }
            }
        }
    }
    if override_type_3_18 {
        let _e535 = base[3u];
        if (_e535 == 0f) {
            discard;
        }
    } else {
        if override_type_3_19 {
            let _e537 = base;
            let _e539 = base;
            if (dot(_e537.xyz, _e539.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e543 = base;
    out_color = _e543;
    param_33 = 1f;
    let _e544 = base;
    param_34 = _e544;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_33), (&param_34));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e27 = out_temporal_velocity;
    let _e28 = out_temporal_validity;
    let _e29 = out_color;
    return FragmentOutput(_e27, _e28, _e29);
}
