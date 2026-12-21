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
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e104 = (*value);
    let _e105 = (*value);
    let _e107 = all((_e104 == _e105));
    phi_100_ = _e107;
    if _e107 {
        let _e108 = (*value);
        phi_100_ = all((abs(_e108) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e113 = phi_100_;
    return _e113;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e104 = (*value_1);
    let _e105 = (*value_1);
    let _e107 = all((_e104 == _e105));
    phi_85_ = _e107;
    if _e107 {
        let _e108 = (*value_1);
        phi_85_ = all((abs(_e108) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e113 = phi_85_;
    return _e113;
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
    let _e115 = temporalOutcome_1;
    let _e116 = (_e115 != 1u);
    phi_124_ = _e116;
    if !(_e116) {
        let _e118 = temporalCurrentClip_1;
        param = _e118;
        let _e119 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e119);
    }
    let _e122 = phi_124_;
    phi_133_ = _e122;
    if !(_e122) {
        let _e124 = temporalPreviousClip_1;
        param_1 = _e124;
        let _e125 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e125);
    }
    let _e128 = phi_133_;
    phi_143_ = _e128;
    if !(_e128) {
        let _e131 = temporalCurrentClip_1[3u];
        phi_143_ = (_e131 <= 0.000001f);
    }
    let _e134 = phi_143_;
    phi_150_ = _e134;
    if !(_e134) {
        let _e137 = temporalPreviousClip_1[3u];
        phi_150_ = (_e137 <= 0.000001f);
    }
    let _e140 = phi_150_;
    if _e140 {
        return;
    }
    let _e141 = temporalCurrentClip_1;
    let _e144 = temporalCurrentClip_1[3u];
    currentNdc = (_e141.xy / vec2(_e144));
    let _e147 = temporalPreviousClip_1;
    let _e150 = temporalPreviousClip_1[3u];
    previousNdc = (_e147.xy / vec2(_e150));
    let _e153 = currentNdc;
    param_2 = _e153;
    let _e154 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e155 = !(_e154);
    phi_179_ = _e155;
    if !(_e155) {
        let _e157 = previousNdc;
        param_3 = _e157;
        let _e158 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e158);
    }
    let _e161 = phi_179_;
    if _e161 {
        return;
    }
    let _e162 = currentNdc;
    currentUv = ((_e162 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e165 = previousNdc;
    previousUv = ((_e165 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e168 = currentUv;
    let _e169 = previousUv;
    velocity = (_e168 - _e169);
    let _e171 = velocity;
    param_4 = _e171;
    let _e172 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e172) {
        return;
    }
    let _e174 = velocity;
    out_temporal_velocity = _e174;
    let _e175 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e175, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e106 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e106 + 0.5f));
    let _e111 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e113 = fogType;
    let _e116 = fogType;
    return (((_e111 > 0.5f) && (_e113 >= 1i)) && (_e116 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e106 = wired_advanced_fog_enabled_u0028_();
    if !(_e106) {
        return 0f;
    }
    let _e109 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e109, 0.000001f));
    let _e114 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e114 + 0.5f));
    let _e117 = fogType_1;
    if (_e117 == 1i) {
        let _e121 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e121 <= 0f) {
            return 0f;
        }
        let _e123 = viewDepth;
        let _e126 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e123 / _e126), 0f, 1f);
    }
    let _e131 = unnamed.advancedFogColorDensity[3u];
    let _e133 = viewDepth;
    opticalDepth = (max(_e131, 0f) * _e133);
    let _e135 = fogType_1;
    if (_e135 == 2i) {
        let _e137 = opticalDepth;
        return clamp((1f - exp(-(_e137))), 0f, 1f);
    }
    let _e142 = opticalDepth;
    let _e143 = opticalDepth;
    return clamp((1f - exp(-((_e142 * _e143)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e110 = (*receiver);
    let _e111 = (*bias);
    z = (_e110 - _e111);
    let _e113 = (*worldDepth);
    let _e114 = z;
    world = select(1f, 0.88f, (_e113 < _e114));
    let _e117 = (*modelDepth);
    let _e118 = z;
    let _e119 = (_e117 >= _e118);
    phi_461_ = _e119;
    if !(_e119) {
        let _e121 = (*worldDepth);
        let _e122 = (*modelDepth);
        let _e124 = (*worldDepth);
        let _e125 = z;
        phi_461_ = ((_e121 > _e122) && (_e124 < _e125));
    }
    let _e129 = phi_461_;
    if _e129 {
        let _e130 = world;
        return _e130;
    }
    let _e131 = (*receiver);
    let _e132 = (*modelDepth);
    gap = ((_e131 - _e132) * 8192f);
    let _e135 = world;
    let _e136 = gap;
    return (_e135 * (0.48f + (0.52f * smoothstep(80f, 112f, _e136))));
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
        let _e115 = c;
        if (_e115 < 3i) {
            let _e117 = c;
            let _e120 = unnamed.cascadeMVP[_e117];
            let _e121 = (*worldPos);
            p = (_e120 * vec4<f32>(_e121.x, _e121.y, _e121.z, 1f)).xyz;
            let _e129 = p[0u];
            let _e132 = p[1u];
            let _e135 = (max(abs(_e129), abs(_e132)) >= 0.99f);
            phi_520_ = _e135;
            if !(_e135) {
                let _e138 = p[2u];
                phi_520_ = (_e138 <= 0f);
            }
            let _e141 = phi_520_;
            phi_527_ = _e141;
            if !(_e141) {
                let _e144 = p[2u];
                phi_527_ = (_e144 >= 1f);
            }
            let _e147 = phi_527_;
            if _e147 {
                continue;
            }
            let _e148 = c;
            (*outCascade) = _e148;
            let _e149 = p;
            let _e154 = vec2<i32>(((_e149.xy * 128f) + vec2(128f)));
            let _e155 = c;
            xy = vec3<i32>(_e154.x, _e154.y, _e155);
            let _e159 = xy;
            let _e165 = textureLoad(shadowMap, vec2<i32>(_e159.x, _e159.y), i32(_e159.z), 0i);
            world_1 = _e165.x;
            let _e167 = xy;
            let _e168 = (_e167 + vec3<i32>(256i, 0i, 0i));
            let _e174 = textureLoad(shadowMap, vec2<i32>(_e168.x, _e168.y), i32(_e168.z), 0i);
            model = _e174.x;
            let _e176 = c;
            let _e177 = c;
            let _e183 = world_1;
            param_5 = _e183;
            let _e184 = model;
            param_6 = _e184;
            let _e186 = p[2u];
            param_7 = _e186;
            param_8 = ((1.5f + (f32((_e176 * _e177)) * 2f)) / 8192f);
            let _e187 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e187;
        } else {
            break;
        }
        continuing {
            let _e188 = c;
            c = (_e188 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e109 = (*rgb);
    let _e110 = shadowData_1;
    param_9 = _e110.xyz;
    let _e113 = shadowData_1[3u];
    param_10 = _e113;
    let _e114 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e115 = param_11;
    ignoredCascade = _e115;
    return (_e109 * _e114);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;
    var param_16: vec3<f32>;
    var param_17: vec2<f32>;

    if override_type_3_ {
        let _e110 = (*rgb_1);
        param_12 = _e110;
        let _e111 = frag_tex_coord0_1;
        param_13 = _e111;
        let _e112 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e112;
    }
    if override_type_3_1 {
        let _e113 = (*rgb_1);
        param_14 = _e113;
        let _e114 = frag_tex_coord1_1;
        param_15 = _e114;
        let _e115 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e115;
    }
    if override_type_3_2 {
        let _e116 = (*rgb_1);
        param_16 = _e116;
        let _e117 = frag_tex_coord2_1;
        param_17 = _e117;
        let _e118 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_16), (&param_17));
        return _e118;
    }
    let _e119 = (*rgb_1);
    return _e119;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e106 = (*rgb_2);
    let _e109 = unnamed.worldLightParams[0u];
    boosted = (_e106 * _e109);
    let _e112 = boosted[0u];
    let _e114 = boosted[1u];
    let _e116 = boosted[2u];
    peak = max(_e112, max(_e114, _e116));
    let _e119 = peak;
    if (_e119 > 1f) {
        let _e121 = peak;
        let _e122 = boosted;
        boosted = (_e122 / vec3(_e121));
    }
    let _e125 = boosted;
    return _e125;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e107 = (*c_1);
    (*c_1) = max(_e107, vec3<f32>(0f, 0f, 0f));
    let _e109 = (*c_1);
    cutoff = (_e109 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e111 = (*c_1);
    lo = (_e111 / vec3(12.92f));
    let _e114 = (*c_1);
    hi = pow(((_e114 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e119 = hi;
    let _e120 = lo;
    let _e121 = cutoff;
    return mix(_e119, _e120, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e121));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_18: vec3<f32>;
    var param_19: vec3<f32>;

    let _e109 = (*role);
    let _e111 = (*role);
    let _e116 = unnamed.packed_indices[(_e109 / 4u)][(_e111 % 4u)];
    let _e119 = (*role);
    let _e121 = (*role);
    let _e126 = unnamed.packed_indices[(_e119 / 4u)][(_e121 % 4u)];
    let _e131 = (*uv);
    let _e132 = textureSample(wired_bindless_images[(_e116 & 4095u)], wired_bindless_samplers[((_e126 >> bitcast<u32>(12i)) & 255u)], _e131);
    c_2 = _e132;
    let _e133 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e133))) == 0i) {
        let _e138 = c_2;
        param_18 = _e138.xyz;
        let _e140 = sRGBToLinear_u0028_vf3_u003b((&param_18));
        c_2[0u] = _e140.x;
        c_2[1u] = _e140.y;
        c_2[2u] = _e140.z;
    }
    let _e147 = (*slot);
    if (lightmap_slot == (_e147 + 1i)) {
        let _e150 = c_2;
        param_19 = _e150.xyz;
        let _e152 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_19));
        c_2[0u] = _e152.x;
        c_2[1u] = _e152.y;
        c_2[2u] = _e152.z;
    }
    let _e159 = c_2;
    return _e159;
}

fn main_1() {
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

    let _e144 = frag_color0In_1;
    param_20 = _e144.xyz;
    let _e146 = sRGBToLinear_u0028_vf3_u003b((&param_20));
    let _e148 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e146.x, _e146.y, _e146.z, _e148);
    let _e153 = frag_color1In_1;
    param_21 = _e153.xyz;
    let _e155 = sRGBToLinear_u0028_vf3_u003b((&param_21));
    let _e157 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e155.x, _e155.y, _e155.z, _e157);
    let _e162 = frag_color2In_1;
    param_22 = _e162.xyz;
    let _e164 = sRGBToLinear_u0028_vf3_u003b((&param_22));
    let _e166 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e164.x, _e164.y, _e164.z, _e166);
    param_23 = 0u;
    let _e171 = frag_tex_coord0_1;
    param_24 = _e171;
    param_25 = 0i;
    let _e172 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_23), (&param_24), (&param_25));
    sampledColor0_ = _e172;
    param_26 = 1u;
    let _e173 = frag_tex_coord1_1;
    param_27 = _e173;
    param_28 = 1i;
    let _e174 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_26), (&param_27), (&param_28));
    sampledColor1_ = _e174;
    param_29 = 2u;
    let _e175 = frag_tex_coord2_1;
    param_30 = _e175;
    param_31 = 2i;
    let _e176 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_29), (&param_30), (&param_31));
    sampledColor2_ = _e176;
    let _e177 = sampledColor0_;
    let _e178 = frag_color0_;
    color0_ = (_e177 * _e178);
    if override_type_3_5 {
        let _e180 = sampledColor1_;
        let _e181 = frag_color1_;
        color1_ = (_e180 * _e181);
        let _e183 = sampledColor2_;
        let _e184 = frag_color2_;
        color2_ = (_e183 * _e184);
        let _e186 = color0_;
        let _e188 = color1_;
        let _e191 = color2_;
        let _e193 = ((_e186.xyz + _e188.xyz) + _e191.xyz);
        let _e195 = color0_[3u];
        let _e197 = color1_[3u];
        let _e200 = color2_[3u];
        base = vec4<f32>(_e193.x, _e193.y, _e193.z, ((_e195 * _e197) * _e200));
    } else {
        if override_type_3_6 {
            let _e206 = sampledColor1_;
            let _e207 = frag_color1_;
            color1_1 = (_e206 * _e207);
            let _e209 = sampledColor2_;
            let _e210 = frag_color2_;
            color2_1 = (_e209 * _e210);
            let _e213 = color0_[3u];
            let _e214 = color0_;
            color0_ = (_e214 * _e213);
            let _e217 = color1_1[3u];
            let _e218 = color1_1;
            color1_1 = (_e218 * _e217);
            let _e221 = color2_1[3u];
            let _e222 = color2_1;
            color2_1 = (_e222 * _e221);
            let _e224 = color0_;
            let _e226 = color1_1;
            let _e229 = color2_1;
            let _e231 = ((_e224.xyz + _e226.xyz) + _e229.xyz);
            let _e233 = color0_[3u];
            let _e235 = color1_1[3u];
            let _e238 = color2_1[3u];
            base = vec4<f32>(_e231.x, _e231.y, _e231.z, ((_e233 * _e235) * _e238));
        } else {
            if override_type_3_7 {
                let _e244 = sampledColor1_;
                let _e245 = frag_color1_;
                color1_2 = (_e244 * _e245);
                let _e247 = sampledColor2_;
                let _e248 = frag_color2_;
                color2_2 = (_e247 * _e248);
                let _e251 = color0_[3u];
                let _e253 = color0_;
                color0_ = (_e253 * (1f - _e251));
                let _e256 = color1_2[3u];
                let _e258 = color1_2;
                color1_2 = (_e258 * (1f - _e256));
                let _e261 = color2_2[3u];
                let _e263 = color2_2;
                color2_2 = (_e263 * (1f - _e261));
                let _e265 = color0_;
                let _e267 = color1_2;
                let _e270 = color2_2;
                let _e272 = ((_e265.xyz + _e267.xyz) + _e270.xyz);
                let _e274 = color0_[3u];
                let _e276 = color1_2[3u];
                let _e279 = color2_2[3u];
                base = vec4<f32>(_e272.x, _e272.y, _e272.z, ((_e274 * _e276) * _e279));
            } else {
                if override_type_3_8 {
                    let _e285 = sampledColor1_;
                    let _e286 = frag_color1_;
                    color1_3 = (_e285 * _e286);
                    let _e288 = sampledColor2_;
                    let _e289 = frag_color2_;
                    color2_3 = (_e288 * _e289);
                    let _e291 = color0_;
                    let _e292 = color1_3;
                    let _e294 = color1_3[3u];
                    let _e297 = color2_3;
                    let _e299 = color2_3[3u];
                    base = mix(mix(_e291, _e292, vec4(_e294)), _e297, vec4(_e299));
                } else {
                    if override_type_3_9 {
                        let _e302 = sampledColor1_;
                        let _e303 = frag_color1_;
                        color1_4 = (_e302 * _e303);
                        let _e305 = sampledColor2_;
                        let _e306 = frag_color2_;
                        color2_4 = (_e305 * _e306);
                        let _e308 = color2_4;
                        let _e309 = color1_4;
                        let _e310 = color0_;
                        let _e312 = color1_4[3u];
                        let _e316 = color2_4[3u];
                        base = mix(_e308, mix(_e309, _e310, vec4(_e312)), vec4(_e316));
                    } else {
                        if override_type_3_10 {
                            let _e319 = sampledColor1_;
                            let _e320 = frag_color1_;
                            color1_5 = (_e319 * _e320);
                            let _e322 = sampledColor2_;
                            let _e323 = frag_color2_;
                            color2_5 = (_e322 * _e323);
                            let _e325 = color2_5;
                            let _e327 = color2_5[3u];
                            let _e330 = color1_5;
                            let _e332 = color1_5[3u];
                            let _e336 = color0_;
                            base = (((_e325 + vec4(_e327)) * (_e330 + vec4(_e332))) * _e336);
                        } else {
                            let _e338 = sampledColor1_;
                            let _e339 = frag_color1_;
                            color1_6 = (_e338 * _e339);
                            let _e341 = sampledColor2_;
                            let _e342 = frag_color2_;
                            color2_6 = (_e341 * _e342);
                            let _e344 = color0_;
                            let _e346 = color1_6;
                            let _e349 = color2_6;
                            let _e351 = ((_e344.xyz * _e346.xyz) * _e349.xyz);
                            base[0u] = _e351.x;
                            base[1u] = _e351.y;
                            base[2u] = _e351.z;
                            let _e359 = color0_[3u];
                            let _e361 = color1_6[3u];
                            let _e364 = color2_6[3u];
                            base[3u] = ((_e359 * _e361) * _e364);
                        }
                    }
                }
            }
        }
    }
    let _e367 = base;
    param_32 = _e367.xyz;
    let _e369 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_32));
    base[0u] = _e369.x;
    base[1u] = _e369.y;
    base[2u] = _e369.z;
    if override_type_3_11 {
        let _e378 = unnamed.worldLightParams[1u];
        wetness = clamp(_e378, 0f, 1f);
        let _e382 = unnamed.worldLightParams[2u];
        frost = clamp(_e382, 0f, 1f);
        let _e384 = base;
        luminance = dot(_e384.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e387 = wetness;
        let _e389 = base;
        let _e391 = (_e389.xyz * mix(1f, 0.82f, _e387));
        base[0u] = _e391.x;
        base[1u] = _e391.y;
        base[2u] = _e391.z;
        let _e398 = base;
        let _e400 = luminance;
        let _e402 = luminance;
        let _e404 = luminance;
        let _e406 = frost;
        let _e409 = mix(_e398.xyz, vec3<f32>((_e400 * 0.88f), (_e402 * 0.94f), _e404), vec3((_e406 * 0.55f)));
        base[0u] = _e409.x;
        base[1u] = _e409.y;
        base[2u] = _e409.z;
    }
    let _e418 = unnamed.materialFactors[0u];
    if (_e418 >= 0f) {
        let _e421 = unnamed.materialBaseColor;
        let _e422 = base;
        base = (_e422 * _e421);
    }
    let _e424 = color0_;
    let _e427 = unnamed.emissionRadiance;
    let _e430 = base;
    let _e432 = (_e430.xyz + (_e424.xyz * _e427.xyz));
    base[0u] = _e432.x;
    base[1u] = _e432.y;
    base[2u] = _e432.z;
    let _e439 = wired_advanced_fog_enabled_u0028_();
    if _e439 {
        let _e440 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e440;
        let _e441 = base;
        let _e444 = unnamed.advancedFogColorDensity;
        let _e446 = fogAmount;
        let _e448 = mix(_e441.xyz, _e444.xyz, vec3(_e446));
        base[0u] = _e448.x;
        base[1u] = _e448.y;
        base[2u] = _e448.z;
    }
    if override_type_3_12 {
        let _e456 = base[3u];
        if (_e456 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e458 = base;
            let _e460 = base;
            if (dot(_e458.xyz, _e460.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e464 = base;
    out_color = _e464;
    param_33 = 1f;
    let _e465 = base;
    param_34 = _e465;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_33), (&param_34));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e25 = out_temporal_velocity;
    let _e26 = out_temporal_validity;
    let _e27 = out_color;
    return FragmentOutput(_e25, _e26, _e27);
}
