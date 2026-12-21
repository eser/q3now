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
@id(7) override discard_mode: i32 = 0i;
override override_type_3_11: bool = (discard_mode == 1i);
override override_type_3_12: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e101 = (*value);
    let _e102 = (*value);
    let _e104 = all((_e101 == _e102));
    phi_100_ = _e104;
    if _e104 {
        let _e105 = (*value);
        phi_100_ = all((abs(_e105) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e110 = phi_100_;
    return _e110;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e101 = (*value_1);
    let _e102 = (*value_1);
    let _e104 = all((_e101 == _e102));
    phi_85_ = _e104;
    if _e104 {
        let _e105 = (*value_1);
        phi_85_ = all((abs(_e105) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e110 = phi_85_;
    return _e110;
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
    let _e112 = temporalOutcome_1;
    let _e113 = (_e112 != 1u);
    phi_124_ = _e113;
    if !(_e113) {
        let _e115 = temporalCurrentClip_1;
        param = _e115;
        let _e116 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e116);
    }
    let _e119 = phi_124_;
    phi_133_ = _e119;
    if !(_e119) {
        let _e121 = temporalPreviousClip_1;
        param_1 = _e121;
        let _e122 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e122);
    }
    let _e125 = phi_133_;
    phi_143_ = _e125;
    if !(_e125) {
        let _e128 = temporalCurrentClip_1[3u];
        phi_143_ = (_e128 <= 0.000001f);
    }
    let _e131 = phi_143_;
    phi_150_ = _e131;
    if !(_e131) {
        let _e134 = temporalPreviousClip_1[3u];
        phi_150_ = (_e134 <= 0.000001f);
    }
    let _e137 = phi_150_;
    if _e137 {
        return;
    }
    let _e138 = temporalCurrentClip_1;
    let _e141 = temporalCurrentClip_1[3u];
    currentNdc = (_e138.xy / vec2(_e141));
    let _e144 = temporalPreviousClip_1;
    let _e147 = temporalPreviousClip_1[3u];
    previousNdc = (_e144.xy / vec2(_e147));
    let _e150 = currentNdc;
    param_2 = _e150;
    let _e151 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e152 = !(_e151);
    phi_179_ = _e152;
    if !(_e152) {
        let _e154 = previousNdc;
        param_3 = _e154;
        let _e155 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e155);
    }
    let _e158 = phi_179_;
    if _e158 {
        return;
    }
    let _e159 = currentNdc;
    currentUv = ((_e159 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e162 = previousNdc;
    previousUv = ((_e162 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e165 = currentUv;
    let _e166 = previousUv;
    velocity = (_e165 - _e166);
    let _e168 = velocity;
    param_4 = _e168;
    let _e169 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e169) {
        return;
    }
    let _e171 = velocity;
    out_temporal_velocity = _e171;
    let _e172 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e172, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e103 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e103 + 0.5f));
    let _e108 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e110 = fogType;
    let _e113 = fogType;
    return (((_e108 > 0.5f) && (_e110 >= 1i)) && (_e113 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e103 = wired_advanced_fog_enabled_u0028_();
    if !(_e103) {
        return 0f;
    }
    let _e106 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e106, 0.000001f));
    let _e111 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e111 + 0.5f));
    let _e114 = fogType_1;
    if (_e114 == 1i) {
        let _e118 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e118 <= 0f) {
            return 0f;
        }
        let _e120 = viewDepth;
        let _e123 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e120 / _e123), 0f, 1f);
    }
    let _e128 = unnamed.advancedFogColorDensity[3u];
    let _e130 = viewDepth;
    opticalDepth = (max(_e128, 0f) * _e130);
    let _e132 = fogType_1;
    if (_e132 == 2i) {
        let _e134 = opticalDepth;
        return clamp((1f - exp(-(_e134))), 0f, 1f);
    }
    let _e139 = opticalDepth;
    let _e140 = opticalDepth;
    return clamp((1f - exp(-((_e139 * _e140)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e107 = (*receiver);
    let _e108 = (*bias);
    z = (_e107 - _e108);
    let _e110 = (*worldDepth);
    let _e111 = z;
    world = select(1f, 0.88f, (_e110 < _e111));
    let _e114 = (*modelDepth);
    let _e115 = z;
    let _e116 = (_e114 >= _e115);
    phi_461_ = _e116;
    if !(_e116) {
        let _e118 = (*worldDepth);
        let _e119 = (*modelDepth);
        let _e121 = (*worldDepth);
        let _e122 = z;
        phi_461_ = ((_e118 > _e119) && (_e121 < _e122));
    }
    let _e126 = phi_461_;
    if _e126 {
        let _e127 = world;
        return _e127;
    }
    let _e128 = (*receiver);
    let _e129 = (*modelDepth);
    gap = ((_e128 - _e129) * 8192f);
    let _e132 = world;
    let _e133 = gap;
    return (_e132 * (0.48f + (0.52f * smoothstep(80f, 112f, _e133))));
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
        let _e112 = c;
        if (_e112 < 3i) {
            let _e114 = c;
            let _e117 = unnamed.cascadeMVP[_e114];
            let _e118 = (*worldPos);
            p = (_e117 * vec4<f32>(_e118.x, _e118.y, _e118.z, 1f)).xyz;
            let _e126 = p[0u];
            let _e129 = p[1u];
            let _e132 = (max(abs(_e126), abs(_e129)) >= 0.99f);
            phi_520_ = _e132;
            if !(_e132) {
                let _e135 = p[2u];
                phi_520_ = (_e135 <= 0f);
            }
            let _e138 = phi_520_;
            phi_527_ = _e138;
            if !(_e138) {
                let _e141 = p[2u];
                phi_527_ = (_e141 >= 1f);
            }
            let _e144 = phi_527_;
            if _e144 {
                continue;
            }
            let _e145 = c;
            (*outCascade) = _e145;
            let _e146 = p;
            let _e151 = vec2<i32>(((_e146.xy * 128f) + vec2(128f)));
            let _e152 = c;
            xy = vec3<i32>(_e151.x, _e151.y, _e152);
            let _e156 = xy;
            let _e162 = textureLoad(shadowMap, vec2<i32>(_e156.x, _e156.y), i32(_e156.z), 0i);
            world_1 = _e162.x;
            let _e164 = xy;
            let _e165 = (_e164 + vec3<i32>(256i, 0i, 0i));
            let _e171 = textureLoad(shadowMap, vec2<i32>(_e165.x, _e165.y), i32(_e165.z), 0i);
            model = _e171.x;
            let _e173 = c;
            let _e174 = c;
            let _e180 = world_1;
            param_5 = _e180;
            let _e181 = model;
            param_6 = _e181;
            let _e183 = p[2u];
            param_7 = _e183;
            param_8 = ((1.5f + (f32((_e173 * _e174)) * 2f)) / 8192f);
            let _e184 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e184;
        } else {
            break;
        }
        continuing {
            let _e185 = c;
            c = (_e185 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e106 = (*rgb);
    let _e107 = shadowData_1;
    param_9 = _e107.xyz;
    let _e110 = shadowData_1[3u];
    param_10 = _e110;
    let _e111 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e112 = param_11;
    ignoredCascade = _e112;
    return (_e106 * _e111);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;

    if override_type_3_ {
        let _e105 = (*rgb_1);
        param_12 = _e105;
        let _e106 = frag_tex_coord0_1;
        param_13 = _e106;
        let _e107 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e107;
    }
    if override_type_3_1 {
        let _e108 = (*rgb_1);
        param_14 = _e108;
        let _e109 = frag_tex_coord1_1;
        param_15 = _e109;
        let _e110 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e110;
    }
    let _e111 = (*rgb_1);
    return _e111;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e103 = (*rgb_2);
    let _e106 = unnamed.worldLightParams[0u];
    boosted = (_e103 * _e106);
    let _e109 = boosted[0u];
    let _e111 = boosted[1u];
    let _e113 = boosted[2u];
    peak = max(_e109, max(_e111, _e113));
    let _e116 = peak;
    if (_e116 > 1f) {
        let _e118 = peak;
        let _e119 = boosted;
        boosted = (_e119 / vec3(_e118));
    }
    let _e122 = boosted;
    return _e122;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e104 = (*c_1);
    (*c_1) = max(_e104, vec3<f32>(0f, 0f, 0f));
    let _e106 = (*c_1);
    cutoff = (_e106 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e108 = (*c_1);
    lo = (_e108 / vec3(12.92f));
    let _e111 = (*c_1);
    hi = pow(((_e111 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e116 = hi;
    let _e117 = lo;
    let _e118 = cutoff;
    return mix(_e116, _e117, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e118));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;

    let _e106 = (*role);
    let _e108 = (*role);
    let _e113 = unnamed.packed_indices[(_e106 / 4u)][(_e108 % 4u)];
    let _e116 = (*role);
    let _e118 = (*role);
    let _e123 = unnamed.packed_indices[(_e116 / 4u)][(_e118 % 4u)];
    let _e128 = (*uv);
    let _e129 = textureSample(wired_bindless_images[(_e113 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    c_2 = _e129;
    let _e130 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e130))) == 0i) {
        let _e135 = c_2;
        param_16 = _e135.xyz;
        let _e137 = sRGBToLinear_u0028_vf3_u003b((&param_16));
        c_2[0u] = _e137.x;
        c_2[1u] = _e137.y;
        c_2[2u] = _e137.z;
    }
    let _e144 = (*slot);
    if (lightmap_slot == (_e144 + 1i)) {
        let _e147 = c_2;
        param_17 = _e147.xyz;
        let _e149 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_17));
        c_2[0u] = _e149.x;
        c_2[1u] = _e149.y;
        c_2[2u] = _e149.z;
    }
    let _e156 = c_2;
    return _e156;
}

fn main_1() {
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

    let _e128 = frag_color0In_1;
    param_18 = _e128.xyz;
    let _e130 = sRGBToLinear_u0028_vf3_u003b((&param_18));
    let _e132 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e130.x, _e130.y, _e130.z, _e132);
    let _e137 = frag_color1In_1;
    param_19 = _e137.xyz;
    let _e139 = sRGBToLinear_u0028_vf3_u003b((&param_19));
    let _e141 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e139.x, _e139.y, _e139.z, _e141);
    param_20 = 0u;
    let _e146 = frag_tex_coord0_1;
    param_21 = _e146;
    param_22 = 0i;
    let _e147 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_20), (&param_21), (&param_22));
    sampledColor0_ = _e147;
    param_23 = 1u;
    let _e148 = frag_tex_coord1_1;
    param_24 = _e148;
    param_25 = 1i;
    let _e149 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_23), (&param_24), (&param_25));
    sampledColor1_ = _e149;
    let _e150 = sampledColor0_;
    let _e151 = frag_color0_;
    color0_ = (_e150 * _e151);
    if override_type_3_4 {
        let _e153 = sampledColor1_;
        let _e154 = frag_color1_;
        color1_ = (_e153 * _e154);
        let _e156 = color0_;
        let _e158 = color1_;
        let _e160 = (_e156.xyz + _e158.xyz);
        let _e162 = color0_[3u];
        let _e164 = color1_[3u];
        base = vec4<f32>(_e160.x, _e160.y, _e160.z, (_e162 * _e164));
    } else {
        if override_type_3_5 {
            let _e170 = sampledColor1_;
            let _e171 = frag_color1_;
            color1_1 = (_e170 * _e171);
            let _e174 = color0_[3u];
            let _e175 = color0_;
            color0_ = (_e175 * _e174);
            let _e178 = color1_1[3u];
            let _e179 = color1_1;
            color1_1 = (_e179 * _e178);
            let _e181 = color0_;
            let _e183 = color1_1;
            let _e185 = (_e181.xyz + _e183.xyz);
            let _e187 = color0_[3u];
            let _e189 = color1_1[3u];
            base = vec4<f32>(_e185.x, _e185.y, _e185.z, (_e187 * _e189));
        } else {
            if override_type_3_6 {
                let _e195 = sampledColor1_;
                let _e196 = frag_color1_;
                color1_2 = (_e195 * _e196);
                let _e199 = color0_[3u];
                let _e201 = color0_;
                color0_ = (_e201 * (1f - _e199));
                let _e204 = color1_2[3u];
                let _e206 = color1_2;
                color1_2 = (_e206 * (1f - _e204));
                let _e208 = color0_;
                let _e210 = color1_2;
                let _e212 = (_e208.xyz + _e210.xyz);
                let _e214 = color0_[3u];
                let _e216 = color1_2[3u];
                base = vec4<f32>(_e212.x, _e212.y, _e212.z, (_e214 * _e216));
            } else {
                if override_type_3_7 {
                    let _e222 = sampledColor1_;
                    let _e223 = frag_color1_;
                    color1_3 = (_e222 * _e223);
                    let _e225 = color0_;
                    let _e226 = color1_3;
                    let _e228 = color1_3[3u];
                    base = mix(_e225, _e226, vec4(_e228));
                } else {
                    if override_type_3_8 {
                        let _e231 = sampledColor1_;
                        let _e232 = frag_color1_;
                        color1_4 = (_e231 * _e232);
                        let _e234 = color1_4;
                        let _e235 = color0_;
                        let _e237 = color1_4[3u];
                        base = mix(_e234, _e235, vec4(_e237));
                    } else {
                        if override_type_3_9 {
                            let _e240 = sampledColor1_;
                            let _e241 = frag_color1_;
                            color1_5 = (_e240 * _e241);
                            let _e243 = color1_5;
                            let _e245 = color1_5[3u];
                            let _e248 = color0_;
                            base = ((_e243 + vec4(_e245)) * _e248);
                        } else {
                            let _e250 = sampledColor1_;
                            let _e251 = frag_color1_;
                            color1_6 = (_e250 * _e251);
                            let _e253 = color0_;
                            let _e255 = color1_6;
                            let _e257 = (_e253.xyz * _e255.xyz);
                            base[0u] = _e257.x;
                            base[1u] = _e257.y;
                            base[2u] = _e257.z;
                            let _e265 = color0_[3u];
                            let _e267 = color1_6[3u];
                            base[3u] = (_e265 * _e267);
                        }
                    }
                }
            }
        }
    }
    let _e270 = base;
    param_26 = _e270.xyz;
    let _e272 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_26));
    base[0u] = _e272.x;
    base[1u] = _e272.y;
    base[2u] = _e272.z;
    if override_type_3_10 {
        let _e281 = unnamed.worldLightParams[1u];
        wetness = clamp(_e281, 0f, 1f);
        let _e285 = unnamed.worldLightParams[2u];
        frost = clamp(_e285, 0f, 1f);
        let _e287 = base;
        luminance = dot(_e287.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e290 = wetness;
        let _e292 = base;
        let _e294 = (_e292.xyz * mix(1f, 0.82f, _e290));
        base[0u] = _e294.x;
        base[1u] = _e294.y;
        base[2u] = _e294.z;
        let _e301 = base;
        let _e303 = luminance;
        let _e305 = luminance;
        let _e307 = luminance;
        let _e309 = frost;
        let _e312 = mix(_e301.xyz, vec3<f32>((_e303 * 0.88f), (_e305 * 0.94f), _e307), vec3((_e309 * 0.55f)));
        base[0u] = _e312.x;
        base[1u] = _e312.y;
        base[2u] = _e312.z;
    }
    let _e321 = unnamed.materialFactors[0u];
    if (_e321 >= 0f) {
        let _e324 = unnamed.materialBaseColor;
        let _e325 = base;
        base = (_e325 * _e324);
    }
    let _e327 = color0_;
    let _e330 = unnamed.emissionRadiance;
    let _e333 = base;
    let _e335 = (_e333.xyz + (_e327.xyz * _e330.xyz));
    base[0u] = _e335.x;
    base[1u] = _e335.y;
    base[2u] = _e335.z;
    let _e342 = wired_advanced_fog_enabled_u0028_();
    if _e342 {
        let _e343 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e343;
        let _e344 = base;
        let _e347 = unnamed.advancedFogColorDensity;
        let _e349 = fogAmount;
        let _e351 = mix(_e344.xyz, _e347.xyz, vec3(_e349));
        base[0u] = _e351.x;
        base[1u] = _e351.y;
        base[2u] = _e351.z;
    }
    if override_type_3_11 {
        let _e359 = base[3u];
        if (_e359 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e361 = base;
            let _e363 = base;
            if (dot(_e361.xyz, _e363.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e367 = base;
    out_color = _e367;
    param_27 = 1f;
    let _e368 = base;
    param_28 = _e368;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_27), (&param_28));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
