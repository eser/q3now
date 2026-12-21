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
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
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
    var param_16: vec3<f32>;
    var param_17: vec2<f32>;

    if override_type_3_ {
        let _e107 = (*rgb_1);
        param_12 = _e107;
        let _e108 = frag_tex_coord0_1;
        param_13 = _e108;
        let _e109 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e109;
    }
    if override_type_3_1 {
        let _e110 = (*rgb_1);
        param_14 = _e110;
        let _e111 = frag_tex_coord1_1;
        param_15 = _e111;
        let _e112 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e112;
    }
    if override_type_3_2 {
        let _e113 = (*rgb_1);
        param_16 = _e113;
        let _e114 = frag_tex_coord2_1;
        param_17 = _e114;
        let _e115 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_16), (&param_17));
        return _e115;
    }
    let _e116 = (*rgb_1);
    return _e116;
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
    var param_18: vec3<f32>;
    var param_19: vec3<f32>;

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
        param_18 = _e135.xyz;
        let _e137 = sRGBToLinear_u0028_vf3_u003b((&param_18));
        c_2[0u] = _e137.x;
        c_2[1u] = _e137.y;
        c_2[2u] = _e137.z;
    }
    let _e144 = (*slot);
    if (lightmap_slot == (_e144 + 1i)) {
        let _e147 = c_2;
        param_19 = _e147.xyz;
        let _e149 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_19));
        c_2[0u] = _e149.x;
        c_2[1u] = _e149.y;
        c_2[2u] = _e149.z;
    }
    let _e156 = c_2;
    return _e156;
}

fn main_1() {
    var fog: vec4<f32>;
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

    let _e133 = unnamed.packed_indices[0i][3u];
    let _e139 = unnamed.packed_indices[0i][3u];
    let _e144 = fog_tex_coord_1;
    let _e145 = textureSample(wired_bindless_images[(_e133 & 4095u)], wired_bindless_samplers[((_e139 >> bitcast<u32>(12i)) & 255u)], _e144);
    fog = _e145;
    let _e146 = frag_color0In_1;
    param_20 = _e146.xyz;
    let _e148 = sRGBToLinear_u0028_vf3_u003b((&param_20));
    let _e150 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e148.x, _e148.y, _e148.z, _e150);
    param_21 = 0u;
    let _e155 = frag_tex_coord0_1;
    param_22 = _e155;
    param_23 = 0i;
    let _e156 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor0_ = _e156;
    param_24 = 1u;
    let _e157 = frag_tex_coord1_1;
    param_25 = _e157;
    param_26 = 1i;
    let _e158 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_24), (&param_25), (&param_26));
    sampledColor1_ = _e158;
    param_27 = 2u;
    let _e159 = frag_tex_coord2_1;
    param_28 = _e159;
    param_29 = 2i;
    let _e160 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_27), (&param_28), (&param_29));
    sampledColor2_ = _e160;
    let _e161 = sampledColor0_;
    let _e162 = frag_color0_;
    color0_ = (_e161 * _e162);
    if override_type_3_3 {
        let _e164 = sampledColor1_;
        color1_ = _e164;
        let _e165 = sampledColor2_;
        color2_ = _e165;
        let _e166 = color0_;
        let _e168 = color1_;
        let _e171 = color2_;
        let _e173 = ((_e166.xyz + _e168.xyz) + _e171.xyz);
        let _e175 = color0_[3u];
        let _e177 = color1_[3u];
        let _e180 = color2_[3u];
        base = vec4<f32>(_e173.x, _e173.y, _e173.z, ((_e175 * _e177) * _e180));
    } else {
        if override_type_3_4 {
            let _e186 = sampledColor1_;
            let _e187 = frag_color0_;
            color1_1 = (_e186 * _e187);
            let _e189 = sampledColor2_;
            let _e190 = frag_color0_;
            color2_1 = (_e189 * _e190);
            let _e192 = color0_;
            let _e194 = color1_1;
            let _e197 = color2_1;
            let _e199 = ((_e192.xyz + _e194.xyz) + _e197.xyz);
            let _e201 = color0_[3u];
            let _e203 = color1_1[3u];
            let _e206 = color2_1[3u];
            base = vec4<f32>(_e199.x, _e199.y, _e199.z, ((_e201 * _e203) * _e206));
        } else {
            let _e212 = sampledColor1_;
            color1_2 = _e212;
            let _e213 = sampledColor2_;
            color2_2 = _e213;
            let _e214 = color0_;
            let _e216 = color1_2;
            let _e219 = color2_2;
            let _e221 = ((_e214.xyz * _e216.xyz) * _e219.xyz);
            base[0u] = _e221.x;
            base[1u] = _e221.y;
            base[2u] = _e221.z;
            let _e229 = color0_[3u];
            let _e231 = color1_2[3u];
            let _e234 = color2_2[3u];
            base[3u] = ((_e229 * _e231) * _e234);
        }
    }
    let _e237 = base;
    param_30 = _e237.xyz;
    let _e239 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_30));
    base[0u] = _e239.x;
    base[1u] = _e239.y;
    base[2u] = _e239.z;
    if override_type_3_5 {
        let _e248 = unnamed.worldLightParams[1u];
        wetness = clamp(_e248, 0f, 1f);
        let _e252 = unnamed.worldLightParams[2u];
        frost = clamp(_e252, 0f, 1f);
        let _e254 = base;
        luminance = dot(_e254.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e257 = wetness;
        let _e259 = base;
        let _e261 = (_e259.xyz * mix(1f, 0.82f, _e257));
        base[0u] = _e261.x;
        base[1u] = _e261.y;
        base[2u] = _e261.z;
        let _e268 = base;
        let _e270 = luminance;
        let _e272 = luminance;
        let _e274 = luminance;
        let _e276 = frost;
        let _e279 = mix(_e268.xyz, vec3<f32>((_e270 * 0.88f), (_e272 * 0.94f), _e274), vec3((_e276 * 0.55f)));
        base[0u] = _e279.x;
        base[1u] = _e279.y;
        base[2u] = _e279.z;
    }
    let _e288 = unnamed.materialFactors[0u];
    if (_e288 >= 0f) {
        let _e291 = unnamed.materialBaseColor;
        let _e292 = base;
        base = (_e292 * _e291);
    }
    let _e294 = color0_;
    let _e297 = unnamed.emissionRadiance;
    let _e300 = base;
    let _e302 = (_e300.xyz + (_e294.xyz * _e297.xyz));
    base[0u] = _e302.x;
    base[1u] = _e302.y;
    base[2u] = _e302.z;
    let _e309 = wired_advanced_fog_enabled_u0028_();
    if _e309 {
        let _e310 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e310;
        if override_type_3_6 {
            let _e311 = fogAmount;
            let _e313 = base;
            let _e315 = (_e313.xyz * (1f - _e311));
            base[0u] = _e315.x;
            base[1u] = _e315.y;
            base[2u] = _e315.z;
        } else {
            if override_type_3_7 {
                let _e322 = fogAmount;
                let _e324 = base;
                base = (_e324 * (1f - _e322));
            } else {
                if override_type_3_8 {
                    let _e326 = fogAmount;
                    let _e329 = base[3u];
                    base[3u] = (_e329 * (1f - _e326));
                } else {
                    let _e332 = base;
                    let _e335 = unnamed.advancedFogColorDensity;
                    let _e337 = fogAmount;
                    let _e339 = mix(_e332.xyz, _e335.xyz, vec3(_e337));
                    base[0u] = _e339.x;
                    base[1u] = _e339.y;
                    base[2u] = _e339.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e346 = base;
            let _e349 = fog[3u];
            let _e351 = (_e346.xyz * (1f - _e349));
            base[0u] = _e351.x;
            base[1u] = _e351.y;
            base[2u] = _e351.z;
        } else {
            if override_type_3_10 {
                let _e358 = base;
                let _e360 = fog[3u];
                base = (_e358 * (1f - _e360));
            } else {
                if override_type_3_11 {
                    let _e364 = base[3u];
                    let _e366 = fog[3u];
                    base[3u] = (_e364 * (1f - _e366));
                } else {
                    let _e370 = base;
                    let _e371 = fog;
                    let _e373 = unnamed.fogColor;
                    let _e376 = fog[3u];
                    base = mix(_e370, (_e371 * _e373), vec4(_e376));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e380 = base[3u];
        if (_e380 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e382 = base;
            let _e384 = base;
            if (dot(_e382.xyz, _e384.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e388 = base;
    out_color = _e388;
    param_31 = 1f;
    let _e389 = base;
    param_32 = _e389;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_31), (&param_32));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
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
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
