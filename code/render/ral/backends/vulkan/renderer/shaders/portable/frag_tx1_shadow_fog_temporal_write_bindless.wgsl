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
@id(10) override acff: i32 = 0i;
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
override override_type_3_8: bool = (acff == 1i);
override override_type_3_9: bool = (acff == 2i);
override override_type_3_10: bool = (acff == 3i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e99 = (*value);
    let _e100 = (*value);
    let _e102 = all((_e99 == _e100));
    phi_100_ = _e102;
    if _e102 {
        let _e103 = (*value);
        phi_100_ = all((abs(_e103) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e108 = phi_100_;
    return _e108;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e99 = (*value_1);
    let _e100 = (*value_1);
    let _e102 = all((_e99 == _e100));
    phi_85_ = _e102;
    if _e102 {
        let _e103 = (*value_1);
        phi_85_ = all((abs(_e103) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e108 = phi_85_;
    return _e108;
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
    let _e110 = temporalOutcome_1;
    let _e111 = (_e110 != 1u);
    phi_124_ = _e111;
    if !(_e111) {
        let _e113 = temporalCurrentClip_1;
        param = _e113;
        let _e114 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e114);
    }
    let _e117 = phi_124_;
    phi_133_ = _e117;
    if !(_e117) {
        let _e119 = temporalPreviousClip_1;
        param_1 = _e119;
        let _e120 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e120);
    }
    let _e123 = phi_133_;
    phi_143_ = _e123;
    if !(_e123) {
        let _e126 = temporalCurrentClip_1[3u];
        phi_143_ = (_e126 <= 0.000001f);
    }
    let _e129 = phi_143_;
    phi_150_ = _e129;
    if !(_e129) {
        let _e132 = temporalPreviousClip_1[3u];
        phi_150_ = (_e132 <= 0.000001f);
    }
    let _e135 = phi_150_;
    if _e135 {
        return;
    }
    let _e136 = temporalCurrentClip_1;
    let _e139 = temporalCurrentClip_1[3u];
    currentNdc = (_e136.xy / vec2(_e139));
    let _e142 = temporalPreviousClip_1;
    let _e145 = temporalPreviousClip_1[3u];
    previousNdc = (_e142.xy / vec2(_e145));
    let _e148 = currentNdc;
    param_2 = _e148;
    let _e149 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e150 = !(_e149);
    phi_179_ = _e150;
    if !(_e150) {
        let _e152 = previousNdc;
        param_3 = _e152;
        let _e153 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e153);
    }
    let _e156 = phi_179_;
    if _e156 {
        return;
    }
    let _e157 = currentNdc;
    currentUv = ((_e157 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e160 = previousNdc;
    previousUv = ((_e160 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e163 = currentUv;
    let _e164 = previousUv;
    velocity = (_e163 - _e164);
    let _e166 = velocity;
    param_4 = _e166;
    let _e167 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e167) {
        return;
    }
    let _e169 = velocity;
    out_temporal_velocity = _e169;
    let _e170 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e170, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e101 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e101 + 0.5f));
    let _e106 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e108 = fogType;
    let _e111 = fogType;
    return (((_e106 > 0.5f) && (_e108 >= 1i)) && (_e111 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e101 = wired_advanced_fog_enabled_u0028_();
    if !(_e101) {
        return 0f;
    }
    let _e104 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e104, 0.000001f));
    let _e109 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e109 + 0.5f));
    let _e112 = fogType_1;
    if (_e112 == 1i) {
        let _e116 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e116 <= 0f) {
            return 0f;
        }
        let _e118 = viewDepth;
        let _e121 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e118 / _e121), 0f, 1f);
    }
    let _e126 = unnamed.advancedFogColorDensity[3u];
    let _e128 = viewDepth;
    opticalDepth = (max(_e126, 0f) * _e128);
    let _e130 = fogType_1;
    if (_e130 == 2i) {
        let _e132 = opticalDepth;
        return clamp((1f - exp(-(_e132))), 0f, 1f);
    }
    let _e137 = opticalDepth;
    let _e138 = opticalDepth;
    return clamp((1f - exp(-((_e137 * _e138)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e105 = (*receiver);
    let _e106 = (*bias);
    z = (_e105 - _e106);
    let _e108 = (*worldDepth);
    let _e109 = z;
    world = select(1f, 0.88f, (_e108 < _e109));
    let _e112 = (*modelDepth);
    let _e113 = z;
    let _e114 = (_e112 >= _e113);
    phi_461_ = _e114;
    if !(_e114) {
        let _e116 = (*worldDepth);
        let _e117 = (*modelDepth);
        let _e119 = (*worldDepth);
        let _e120 = z;
        phi_461_ = ((_e116 > _e117) && (_e119 < _e120));
    }
    let _e124 = phi_461_;
    if _e124 {
        let _e125 = world;
        return _e125;
    }
    let _e126 = (*receiver);
    let _e127 = (*modelDepth);
    gap = ((_e126 - _e127) * 8192f);
    let _e130 = world;
    let _e131 = gap;
    return (_e130 * (0.48f + (0.52f * smoothstep(80f, 112f, _e131))));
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
        let _e110 = c;
        if (_e110 < 3i) {
            let _e112 = c;
            let _e115 = unnamed.cascadeMVP[_e112];
            let _e116 = (*worldPos);
            p = (_e115 * vec4<f32>(_e116.x, _e116.y, _e116.z, 1f)).xyz;
            let _e124 = p[0u];
            let _e127 = p[1u];
            let _e130 = (max(abs(_e124), abs(_e127)) >= 0.99f);
            phi_520_ = _e130;
            if !(_e130) {
                let _e133 = p[2u];
                phi_520_ = (_e133 <= 0f);
            }
            let _e136 = phi_520_;
            phi_527_ = _e136;
            if !(_e136) {
                let _e139 = p[2u];
                phi_527_ = (_e139 >= 1f);
            }
            let _e142 = phi_527_;
            if _e142 {
                continue;
            }
            let _e143 = c;
            (*outCascade) = _e143;
            let _e144 = p;
            let _e149 = vec2<i32>(((_e144.xy * 128f) + vec2(128f)));
            let _e150 = c;
            xy = vec3<i32>(_e149.x, _e149.y, _e150);
            let _e154 = xy;
            let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
            world_1 = _e160.x;
            let _e162 = xy;
            let _e163 = (_e162 + vec3<i32>(256i, 0i, 0i));
            let _e169 = textureLoad(shadowMap, vec2<i32>(_e163.x, _e163.y), i32(_e163.z), 0i);
            model = _e169.x;
            let _e171 = c;
            let _e172 = c;
            let _e178 = world_1;
            param_5 = _e178;
            let _e179 = model;
            param_6 = _e179;
            let _e181 = p[2u];
            param_7 = _e181;
            param_8 = ((1.5f + (f32((_e171 * _e172)) * 2f)) / 8192f);
            let _e182 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e182;
        } else {
            break;
        }
        continuing {
            let _e183 = c;
            c = (_e183 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e104 = (*rgb);
    let _e105 = shadowData_1;
    param_9 = _e105.xyz;
    let _e108 = shadowData_1[3u];
    param_10 = _e108;
    let _e109 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e110 = param_11;
    ignoredCascade = _e110;
    return (_e104 * _e109);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;

    if override_type_3_ {
        let _e103 = (*rgb_1);
        param_12 = _e103;
        let _e104 = frag_tex_coord0_1;
        param_13 = _e104;
        let _e105 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e105;
    }
    if override_type_3_1 {
        let _e106 = (*rgb_1);
        param_14 = _e106;
        let _e107 = frag_tex_coord1_1;
        param_15 = _e107;
        let _e108 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e108;
    }
    let _e109 = (*rgb_1);
    return _e109;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e101 = (*rgb_2);
    let _e104 = unnamed.worldLightParams[0u];
    boosted = (_e101 * _e104);
    let _e107 = boosted[0u];
    let _e109 = boosted[1u];
    let _e111 = boosted[2u];
    peak = max(_e107, max(_e109, _e111));
    let _e114 = peak;
    if (_e114 > 1f) {
        let _e116 = peak;
        let _e117 = boosted;
        boosted = (_e117 / vec3(_e116));
    }
    let _e120 = boosted;
    return _e120;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e102 = (*c_1);
    (*c_1) = max(_e102, vec3<f32>(0f, 0f, 0f));
    let _e104 = (*c_1);
    cutoff = (_e104 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e106 = (*c_1);
    lo = (_e106 / vec3(12.92f));
    let _e109 = (*c_1);
    hi = pow(((_e109 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e114 = hi;
    let _e115 = lo;
    let _e116 = cutoff;
    return mix(_e114, _e115, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e116));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;

    let _e104 = (*role);
    let _e106 = (*role);
    let _e111 = unnamed.packed_indices[(_e104 / 4u)][(_e106 % 4u)];
    let _e114 = (*role);
    let _e116 = (*role);
    let _e121 = unnamed.packed_indices[(_e114 / 4u)][(_e116 % 4u)];
    let _e126 = (*uv);
    let _e127 = textureSample(wired_bindless_images[(_e111 & 4095u)], wired_bindless_samplers[((_e121 >> bitcast<u32>(12i)) & 255u)], _e126);
    c_2 = _e127;
    let _e128 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e128))) == 0i) {
        let _e133 = c_2;
        param_16 = _e133.xyz;
        let _e135 = sRGBToLinear_u0028_vf3_u003b((&param_16));
        c_2[0u] = _e135.x;
        c_2[1u] = _e135.y;
        c_2[2u] = _e135.z;
    }
    let _e142 = (*slot);
    if (lightmap_slot == (_e142 + 1i)) {
        let _e145 = c_2;
        param_17 = _e145.xyz;
        let _e147 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_17));
        c_2[0u] = _e147.x;
        c_2[1u] = _e147.y;
        c_2[2u] = _e147.z;
    }
    let _e154 = c_2;
    return _e154;
}

fn main_1() {
    var fog: vec4<f32>;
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

    let _e124 = unnamed.packed_indices[0i][3u];
    let _e130 = unnamed.packed_indices[0i][3u];
    let _e135 = fog_tex_coord_1;
    let _e136 = textureSample(wired_bindless_images[(_e124 & 4095u)], wired_bindless_samplers[((_e130 >> bitcast<u32>(12i)) & 255u)], _e135);
    fog = _e136;
    let _e137 = frag_color0In_1;
    param_18 = _e137.xyz;
    let _e139 = sRGBToLinear_u0028_vf3_u003b((&param_18));
    let _e141 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e139.x, _e139.y, _e139.z, _e141);
    param_19 = 0u;
    let _e146 = frag_tex_coord0_1;
    param_20 = _e146;
    param_21 = 0i;
    let _e147 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor0_ = _e147;
    param_22 = 1u;
    let _e148 = frag_tex_coord1_1;
    param_23 = _e148;
    param_24 = 1i;
    let _e149 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_22), (&param_23), (&param_24));
    sampledColor1_ = _e149;
    let _e150 = sampledColor0_;
    let _e151 = frag_color0_;
    color0_ = (_e150 * _e151);
    if override_type_3_2 {
        let _e153 = sampledColor1_;
        color1_ = _e153;
        let _e154 = color0_;
        let _e156 = color1_;
        let _e158 = (_e154.xyz + _e156.xyz);
        let _e160 = color0_[3u];
        let _e162 = color1_[3u];
        base = vec4<f32>(_e158.x, _e158.y, _e158.z, (_e160 * _e162));
    } else {
        if override_type_3_3 {
            let _e168 = sampledColor1_;
            let _e169 = frag_color0_;
            color1_1 = (_e168 * _e169);
            let _e171 = color0_;
            let _e173 = color1_1;
            let _e175 = (_e171.xyz + _e173.xyz);
            let _e177 = color0_[3u];
            let _e179 = color1_1[3u];
            base = vec4<f32>(_e175.x, _e175.y, _e175.z, (_e177 * _e179));
        } else {
            let _e185 = sampledColor1_;
            color1_2 = _e185;
            let _e186 = color0_;
            let _e188 = color1_2;
            let _e190 = (_e186.xyz * _e188.xyz);
            base[0u] = _e190.x;
            base[1u] = _e190.y;
            base[2u] = _e190.z;
            let _e198 = color0_[3u];
            let _e200 = color1_2[3u];
            base[3u] = (_e198 * _e200);
        }
    }
    let _e203 = base;
    param_25 = _e203.xyz;
    let _e205 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_25));
    base[0u] = _e205.x;
    base[1u] = _e205.y;
    base[2u] = _e205.z;
    if override_type_3_4 {
        let _e214 = unnamed.worldLightParams[1u];
        wetness = clamp(_e214, 0f, 1f);
        let _e218 = unnamed.worldLightParams[2u];
        frost = clamp(_e218, 0f, 1f);
        let _e220 = base;
        luminance = dot(_e220.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e223 = wetness;
        let _e225 = base;
        let _e227 = (_e225.xyz * mix(1f, 0.82f, _e223));
        base[0u] = _e227.x;
        base[1u] = _e227.y;
        base[2u] = _e227.z;
        let _e234 = base;
        let _e236 = luminance;
        let _e238 = luminance;
        let _e240 = luminance;
        let _e242 = frost;
        let _e245 = mix(_e234.xyz, vec3<f32>((_e236 * 0.88f), (_e238 * 0.94f), _e240), vec3((_e242 * 0.55f)));
        base[0u] = _e245.x;
        base[1u] = _e245.y;
        base[2u] = _e245.z;
    }
    let _e254 = unnamed.materialFactors[0u];
    if (_e254 >= 0f) {
        let _e257 = unnamed.materialBaseColor;
        let _e258 = base;
        base = (_e258 * _e257);
    }
    let _e260 = color0_;
    let _e263 = unnamed.emissionRadiance;
    let _e266 = base;
    let _e268 = (_e266.xyz + (_e260.xyz * _e263.xyz));
    base[0u] = _e268.x;
    base[1u] = _e268.y;
    base[2u] = _e268.z;
    let _e275 = wired_advanced_fog_enabled_u0028_();
    if _e275 {
        let _e276 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e276;
        if override_type_3_5 {
            let _e277 = fogAmount;
            let _e279 = base;
            let _e281 = (_e279.xyz * (1f - _e277));
            base[0u] = _e281.x;
            base[1u] = _e281.y;
            base[2u] = _e281.z;
        } else {
            if override_type_3_6 {
                let _e288 = fogAmount;
                let _e290 = base;
                base = (_e290 * (1f - _e288));
            } else {
                if override_type_3_7 {
                    let _e292 = fogAmount;
                    let _e295 = base[3u];
                    base[3u] = (_e295 * (1f - _e292));
                } else {
                    let _e298 = base;
                    let _e301 = unnamed.advancedFogColorDensity;
                    let _e303 = fogAmount;
                    let _e305 = mix(_e298.xyz, _e301.xyz, vec3(_e303));
                    base[0u] = _e305.x;
                    base[1u] = _e305.y;
                    base[2u] = _e305.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e312 = base;
            let _e315 = fog[3u];
            let _e317 = (_e312.xyz * (1f - _e315));
            base[0u] = _e317.x;
            base[1u] = _e317.y;
            base[2u] = _e317.z;
        } else {
            if override_type_3_9 {
                let _e324 = base;
                let _e326 = fog[3u];
                base = (_e324 * (1f - _e326));
            } else {
                if override_type_3_10 {
                    let _e330 = base[3u];
                    let _e332 = fog[3u];
                    base[3u] = (_e330 * (1f - _e332));
                } else {
                    let _e336 = base;
                    let _e337 = fog;
                    let _e339 = unnamed.fogColor;
                    let _e342 = fog[3u];
                    base = mix(_e336, (_e337 * _e339), vec4(_e342));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e346 = base[3u];
        if (_e346 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e348 = base;
            let _e350 = base;
            if (dot(_e348.xyz, _e350.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e354 = base;
    out_color = _e354;
    param_26 = 1f;
    let _e355 = base;
    param_27 = _e355;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_26), (&param_27));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
