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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e98 = (*value);
    let _e99 = (*value);
    let _e101 = all((_e98 == _e99));
    phi_100_ = _e101;
    if _e101 {
        let _e102 = (*value);
        phi_100_ = all((abs(_e102) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e107 = phi_100_;
    return _e107;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e98 = (*value_1);
    let _e99 = (*value_1);
    let _e101 = all((_e98 == _e99));
    phi_85_ = _e101;
    if _e101 {
        let _e102 = (*value_1);
        phi_85_ = all((abs(_e102) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e107 = phi_85_;
    return _e107;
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
    let _e109 = temporalOutcome_1;
    let _e110 = (_e109 != 1u);
    phi_124_ = _e110;
    if !(_e110) {
        let _e112 = temporalCurrentClip_1;
        param = _e112;
        let _e113 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e113);
    }
    let _e116 = phi_124_;
    phi_133_ = _e116;
    if !(_e116) {
        let _e118 = temporalPreviousClip_1;
        param_1 = _e118;
        let _e119 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e119);
    }
    let _e122 = phi_133_;
    phi_143_ = _e122;
    if !(_e122) {
        let _e125 = temporalCurrentClip_1[3u];
        phi_143_ = (_e125 <= 0.000001f);
    }
    let _e128 = phi_143_;
    phi_150_ = _e128;
    if !(_e128) {
        let _e131 = temporalPreviousClip_1[3u];
        phi_150_ = (_e131 <= 0.000001f);
    }
    let _e134 = phi_150_;
    if _e134 {
        return;
    }
    let _e135 = temporalCurrentClip_1;
    let _e138 = temporalCurrentClip_1[3u];
    currentNdc = (_e135.xy / vec2(_e138));
    let _e141 = temporalPreviousClip_1;
    let _e144 = temporalPreviousClip_1[3u];
    previousNdc = (_e141.xy / vec2(_e144));
    let _e147 = currentNdc;
    param_2 = _e147;
    let _e148 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e149 = !(_e148);
    phi_179_ = _e149;
    if !(_e149) {
        let _e151 = previousNdc;
        param_3 = _e151;
        let _e152 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e152);
    }
    let _e155 = phi_179_;
    if _e155 {
        return;
    }
    let _e156 = currentNdc;
    currentUv = ((_e156 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e159 = previousNdc;
    previousUv = ((_e159 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e162 = currentUv;
    let _e163 = previousUv;
    velocity = (_e162 - _e163);
    let _e165 = velocity;
    param_4 = _e165;
    let _e166 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e166) {
        return;
    }
    let _e168 = velocity;
    out_temporal_velocity = _e168;
    let _e169 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e169, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e100 + 0.5f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e107 = fogType;
    let _e110 = fogType;
    return (((_e105 > 0.5f) && (_e107 >= 1i)) && (_e110 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e100 = wired_advanced_fog_enabled_u0028_();
    if !(_e100) {
        return 0f;
    }
    let _e103 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e103, 0.000001f));
    let _e108 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e108 + 0.5f));
    let _e111 = fogType_1;
    if (_e111 == 1i) {
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e115 <= 0f) {
            return 0f;
        }
        let _e117 = viewDepth;
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e117 / _e120), 0f, 1f);
    }
    let _e125 = unnamed.advancedFogColorDensity[3u];
    let _e127 = viewDepth;
    opticalDepth = (max(_e125, 0f) * _e127);
    let _e129 = fogType_1;
    if (_e129 == 2i) {
        let _e131 = opticalDepth;
        return clamp((1f - exp(-(_e131))), 0f, 1f);
    }
    let _e136 = opticalDepth;
    let _e137 = opticalDepth;
    return clamp((1f - exp(-((_e136 * _e137)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e104 = (*receiver);
    let _e105 = (*bias);
    z = (_e104 - _e105);
    let _e107 = (*worldDepth);
    let _e108 = z;
    world = select(1f, 0.88f, (_e107 < _e108));
    let _e111 = (*modelDepth);
    let _e112 = z;
    let _e113 = (_e111 >= _e112);
    phi_461_ = _e113;
    if !(_e113) {
        let _e115 = (*worldDepth);
        let _e116 = (*modelDepth);
        let _e118 = (*worldDepth);
        let _e119 = z;
        phi_461_ = ((_e115 > _e116) && (_e118 < _e119));
    }
    let _e123 = phi_461_;
    if _e123 {
        let _e124 = world;
        return _e124;
    }
    let _e125 = (*receiver);
    let _e126 = (*modelDepth);
    gap = ((_e125 - _e126) * 8192f);
    let _e129 = world;
    let _e130 = gap;
    return (_e129 * (0.48f + (0.52f * smoothstep(80f, 112f, _e130))));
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
        let _e109 = c;
        if (_e109 < 3i) {
            let _e111 = c;
            let _e114 = unnamed.cascadeMVP[_e111];
            let _e115 = (*worldPos);
            p = (_e114 * vec4<f32>(_e115.x, _e115.y, _e115.z, 1f)).xyz;
            let _e123 = p[0u];
            let _e126 = p[1u];
            let _e129 = (max(abs(_e123), abs(_e126)) >= 0.99f);
            phi_520_ = _e129;
            if !(_e129) {
                let _e132 = p[2u];
                phi_520_ = (_e132 <= 0f);
            }
            let _e135 = phi_520_;
            phi_527_ = _e135;
            if !(_e135) {
                let _e138 = p[2u];
                phi_527_ = (_e138 >= 1f);
            }
            let _e141 = phi_527_;
            if _e141 {
                continue;
            }
            let _e142 = c;
            (*outCascade) = _e142;
            let _e143 = p;
            let _e148 = vec2<i32>(((_e143.xy * 128f) + vec2(128f)));
            let _e149 = c;
            xy = vec3<i32>(_e148.x, _e148.y, _e149);
            let _e153 = xy;
            let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
            world_1 = _e159.x;
            let _e161 = xy;
            let _e162 = (_e161 + vec3<i32>(256i, 0i, 0i));
            let _e168 = textureLoad(shadowMap, vec2<i32>(_e162.x, _e162.y), i32(_e162.z), 0i);
            model = _e168.x;
            let _e170 = c;
            let _e171 = c;
            let _e177 = world_1;
            param_5 = _e177;
            let _e178 = model;
            param_6 = _e178;
            let _e180 = p[2u];
            param_7 = _e180;
            param_8 = ((1.5f + (f32((_e170 * _e171)) * 2f)) / 8192f);
            let _e181 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e181;
        } else {
            break;
        }
        continuing {
            let _e182 = c;
            c = (_e182 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e103 = (*rgb);
    let _e104 = shadowData_1;
    param_9 = _e104.xyz;
    let _e107 = shadowData_1[3u];
    param_10 = _e107;
    let _e108 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e109 = param_11;
    ignoredCascade = _e109;
    return (_e103 * _e108);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;

    if override_type_3_ {
        let _e102 = (*rgb_1);
        param_12 = _e102;
        let _e103 = frag_tex_coord0_1;
        param_13 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e104;
    }
    if override_type_3_1 {
        let _e105 = (*rgb_1);
        param_14 = _e105;
        let _e106 = frag_tex_coord1_1;
        param_15 = _e106;
        let _e107 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e107;
    }
    let _e108 = (*rgb_1);
    return _e108;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e100 = (*rgb_2);
    let _e103 = unnamed.worldLightParams[0u];
    boosted = (_e100 * _e103);
    let _e106 = boosted[0u];
    let _e108 = boosted[1u];
    let _e110 = boosted[2u];
    peak = max(_e106, max(_e108, _e110));
    let _e113 = peak;
    if (_e113 > 1f) {
        let _e115 = peak;
        let _e116 = boosted;
        boosted = (_e116 / vec3(_e115));
    }
    let _e119 = boosted;
    return _e119;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e101 = (*c_1);
    (*c_1) = max(_e101, vec3<f32>(0f, 0f, 0f));
    let _e103 = (*c_1);
    cutoff = (_e103 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e105 = (*c_1);
    lo = (_e105 / vec3(12.92f));
    let _e108 = (*c_1);
    hi = pow(((_e108 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e113 = hi;
    let _e114 = lo;
    let _e115 = cutoff;
    return mix(_e113, _e114, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e115));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;

    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e113 = (*role);
    let _e115 = (*role);
    let _e120 = unnamed.packed_indices[(_e113 / 4u)][(_e115 % 4u)];
    let _e125 = (*uv);
    let _e126 = textureSample(wired_bindless_images[(_e110 & 4095u)], wired_bindless_samplers[((_e120 >> bitcast<u32>(12i)) & 255u)], _e125);
    c_2 = _e126;
    let _e127 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e127))) == 0i) {
        let _e132 = c_2;
        param_16 = _e132.xyz;
        let _e134 = sRGBToLinear_u0028_vf3_u003b((&param_16));
        c_2[0u] = _e134.x;
        c_2[1u] = _e134.y;
        c_2[2u] = _e134.z;
    }
    let _e141 = (*slot);
    if (lightmap_slot == (_e141 + 1i)) {
        let _e144 = c_2;
        param_17 = _e144.xyz;
        let _e146 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_17));
        c_2[0u] = _e146.x;
        c_2[1u] = _e146.y;
        c_2[2u] = _e146.z;
    }
    let _e153 = c_2;
    return _e153;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var sampledColor1_: vec4<f32>;
    var param_21: u32;
    var param_22: vec2<f32>;
    var param_23: i32;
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

    let _e121 = unnamed.packed_indices[0i][3u];
    let _e127 = unnamed.packed_indices[0i][3u];
    let _e132 = fog_tex_coord_1;
    let _e133 = textureSample(wired_bindless_images[(_e121 & 4095u)], wired_bindless_samplers[((_e127 >> bitcast<u32>(12i)) & 255u)], _e132);
    fog = _e133;
    param_18 = 0u;
    let _e134 = frag_tex_coord0_1;
    param_19 = _e134;
    param_20 = 0i;
    let _e135 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor0_ = _e135;
    param_21 = 1u;
    let _e136 = frag_tex_coord1_1;
    param_22 = _e136;
    param_23 = 1i;
    let _e137 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor1_ = _e137;
    let _e138 = sampledColor0_;
    color0_ = _e138;
    if override_type_3_2 {
        let _e139 = sampledColor1_;
        color1_ = _e139;
        let _e140 = color0_;
        let _e142 = color1_;
        let _e144 = (_e140.xyz + _e142.xyz);
        let _e146 = color0_[3u];
        let _e148 = color1_[3u];
        base = vec4<f32>(_e144.x, _e144.y, _e144.z, (_e146 * _e148));
    } else {
        if override_type_3_3 {
            let _e154 = sampledColor1_;
            color1_1 = _e154;
            let _e155 = color0_;
            let _e157 = color1_1;
            let _e159 = (_e155.xyz + _e157.xyz);
            let _e161 = color0_[3u];
            let _e163 = color1_1[3u];
            base = vec4<f32>(_e159.x, _e159.y, _e159.z, (_e161 * _e163));
        } else {
            let _e169 = sampledColor1_;
            color1_2 = _e169;
            let _e170 = color0_;
            let _e172 = color1_2;
            let _e174 = (_e170.xyz * _e172.xyz);
            base[0u] = _e174.x;
            base[1u] = _e174.y;
            base[2u] = _e174.z;
            let _e182 = color0_[3u];
            let _e184 = color1_2[3u];
            base[3u] = (_e182 * _e184);
        }
    }
    let _e187 = base;
    param_24 = _e187.xyz;
    let _e189 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_24));
    base[0u] = _e189.x;
    base[1u] = _e189.y;
    base[2u] = _e189.z;
    if override_type_3_4 {
        let _e198 = unnamed.worldLightParams[1u];
        wetness = clamp(_e198, 0f, 1f);
        let _e202 = unnamed.worldLightParams[2u];
        frost = clamp(_e202, 0f, 1f);
        let _e204 = base;
        luminance = dot(_e204.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e207 = wetness;
        let _e209 = base;
        let _e211 = (_e209.xyz * mix(1f, 0.82f, _e207));
        base[0u] = _e211.x;
        base[1u] = _e211.y;
        base[2u] = _e211.z;
        let _e218 = base;
        let _e220 = luminance;
        let _e222 = luminance;
        let _e224 = luminance;
        let _e226 = frost;
        let _e229 = mix(_e218.xyz, vec3<f32>((_e220 * 0.88f), (_e222 * 0.94f), _e224), vec3((_e226 * 0.55f)));
        base[0u] = _e229.x;
        base[1u] = _e229.y;
        base[2u] = _e229.z;
    }
    let _e238 = unnamed.materialFactors[0u];
    if (_e238 >= 0f) {
        let _e241 = unnamed.materialBaseColor;
        let _e242 = base;
        base = (_e242 * _e241);
    }
    let _e244 = color0_;
    let _e247 = unnamed.emissionRadiance;
    let _e250 = base;
    let _e252 = (_e250.xyz + (_e244.xyz * _e247.xyz));
    base[0u] = _e252.x;
    base[1u] = _e252.y;
    base[2u] = _e252.z;
    let _e259 = wired_advanced_fog_enabled_u0028_();
    if _e259 {
        let _e260 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e260;
        if override_type_3_5 {
            let _e261 = fogAmount;
            let _e263 = base;
            let _e265 = (_e263.xyz * (1f - _e261));
            base[0u] = _e265.x;
            base[1u] = _e265.y;
            base[2u] = _e265.z;
        } else {
            if override_type_3_6 {
                let _e272 = fogAmount;
                let _e274 = base;
                base = (_e274 * (1f - _e272));
            } else {
                if override_type_3_7 {
                    let _e276 = fogAmount;
                    let _e279 = base[3u];
                    base[3u] = (_e279 * (1f - _e276));
                } else {
                    let _e282 = base;
                    let _e285 = unnamed.advancedFogColorDensity;
                    let _e287 = fogAmount;
                    let _e289 = mix(_e282.xyz, _e285.xyz, vec3(_e287));
                    base[0u] = _e289.x;
                    base[1u] = _e289.y;
                    base[2u] = _e289.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e296 = base;
            let _e299 = fog[3u];
            let _e301 = (_e296.xyz * (1f - _e299));
            base[0u] = _e301.x;
            base[1u] = _e301.y;
            base[2u] = _e301.z;
        } else {
            if override_type_3_9 {
                let _e308 = base;
                let _e310 = fog[3u];
                base = (_e308 * (1f - _e310));
            } else {
                if override_type_3_10 {
                    let _e314 = base[3u];
                    let _e316 = fog[3u];
                    base[3u] = (_e314 * (1f - _e316));
                } else {
                    let _e320 = base;
                    let _e321 = fog;
                    let _e323 = unnamed.fogColor;
                    let _e326 = fog[3u];
                    base = mix(_e320, (_e321 * _e323), vec4(_e326));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e330 = base[3u];
        if (_e330 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e332 = base;
            let _e334 = base;
            if (dot(_e332.xyz, _e334.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e338 = base;
    out_color = _e338;
    param_25 = 1f;
    let _e339 = base;
    param_26 = _e339;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_25), (&param_26));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
