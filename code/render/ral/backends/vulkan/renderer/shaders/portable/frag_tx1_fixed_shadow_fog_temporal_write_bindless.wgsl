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

    let _e100 = (*value);
    let _e101 = (*value);
    let _e103 = all((_e100 == _e101));
    phi_100_ = _e103;
    if _e103 {
        let _e104 = (*value);
        phi_100_ = all((abs(_e104) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e109 = phi_100_;
    return _e109;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e100 = (*value_1);
    let _e101 = (*value_1);
    let _e103 = all((_e100 == _e101));
    phi_85_ = _e103;
    if _e103 {
        let _e104 = (*value_1);
        phi_85_ = all((abs(_e104) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e109 = phi_85_;
    return _e109;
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
    let _e111 = temporalOutcome_1;
    let _e112 = (_e111 != 1u);
    phi_124_ = _e112;
    if !(_e112) {
        let _e114 = temporalCurrentClip_1;
        param = _e114;
        let _e115 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e115);
    }
    let _e118 = phi_124_;
    phi_133_ = _e118;
    if !(_e118) {
        let _e120 = temporalPreviousClip_1;
        param_1 = _e120;
        let _e121 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e121);
    }
    let _e124 = phi_133_;
    phi_143_ = _e124;
    if !(_e124) {
        let _e127 = temporalCurrentClip_1[3u];
        phi_143_ = (_e127 <= 0.000001f);
    }
    let _e130 = phi_143_;
    phi_150_ = _e130;
    if !(_e130) {
        let _e133 = temporalPreviousClip_1[3u];
        phi_150_ = (_e133 <= 0.000001f);
    }
    let _e136 = phi_150_;
    if _e136 {
        return;
    }
    let _e137 = temporalCurrentClip_1;
    let _e140 = temporalCurrentClip_1[3u];
    currentNdc = (_e137.xy / vec2(_e140));
    let _e143 = temporalPreviousClip_1;
    let _e146 = temporalPreviousClip_1[3u];
    previousNdc = (_e143.xy / vec2(_e146));
    let _e149 = currentNdc;
    param_2 = _e149;
    let _e150 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e151 = !(_e150);
    phi_179_ = _e151;
    if !(_e151) {
        let _e153 = previousNdc;
        param_3 = _e153;
        let _e154 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e154);
    }
    let _e157 = phi_179_;
    if _e157 {
        return;
    }
    let _e158 = currentNdc;
    currentUv = ((_e158 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e161 = previousNdc;
    previousUv = ((_e161 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e164 = currentUv;
    let _e165 = previousUv;
    velocity = (_e164 - _e165);
    let _e167 = velocity;
    param_4 = _e167;
    let _e168 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e168) {
        return;
    }
    let _e170 = velocity;
    out_temporal_velocity = _e170;
    let _e171 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e171, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e102 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e102 + 0.5f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e109 = fogType;
    let _e112 = fogType;
    return (((_e107 > 0.5f) && (_e109 >= 1i)) && (_e112 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e102 = wired_advanced_fog_enabled_u0028_();
    if !(_e102) {
        return 0f;
    }
    let _e105 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e105, 0.000001f));
    let _e110 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e110 + 0.5f));
    let _e113 = fogType_1;
    if (_e113 == 1i) {
        let _e117 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e117 <= 0f) {
            return 0f;
        }
        let _e119 = viewDepth;
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e119 / _e122), 0f, 1f);
    }
    let _e127 = unnamed.advancedFogColorDensity[3u];
    let _e129 = viewDepth;
    opticalDepth = (max(_e127, 0f) * _e129);
    let _e131 = fogType_1;
    if (_e131 == 2i) {
        let _e133 = opticalDepth;
        return clamp((1f - exp(-(_e133))), 0f, 1f);
    }
    let _e138 = opticalDepth;
    let _e139 = opticalDepth;
    return clamp((1f - exp(-((_e138 * _e139)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e106 = (*receiver);
    let _e107 = (*bias);
    z = (_e106 - _e107);
    let _e109 = (*worldDepth);
    let _e110 = z;
    world = select(1f, 0.88f, (_e109 < _e110));
    let _e113 = (*modelDepth);
    let _e114 = z;
    let _e115 = (_e113 >= _e114);
    phi_461_ = _e115;
    if !(_e115) {
        let _e117 = (*worldDepth);
        let _e118 = (*modelDepth);
        let _e120 = (*worldDepth);
        let _e121 = z;
        phi_461_ = ((_e117 > _e118) && (_e120 < _e121));
    }
    let _e125 = phi_461_;
    if _e125 {
        let _e126 = world;
        return _e126;
    }
    let _e127 = (*receiver);
    let _e128 = (*modelDepth);
    gap = ((_e127 - _e128) * 8192f);
    let _e131 = world;
    let _e132 = gap;
    return (_e131 * (0.48f + (0.52f * smoothstep(80f, 112f, _e132))));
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
        let _e111 = c;
        if (_e111 < 3i) {
            let _e113 = c;
            let _e116 = unnamed.cascadeMVP[_e113];
            let _e117 = (*worldPos);
            p = (_e116 * vec4<f32>(_e117.x, _e117.y, _e117.z, 1f)).xyz;
            let _e125 = p[0u];
            let _e128 = p[1u];
            let _e131 = (max(abs(_e125), abs(_e128)) >= 0.99f);
            phi_520_ = _e131;
            if !(_e131) {
                let _e134 = p[2u];
                phi_520_ = (_e134 <= 0f);
            }
            let _e137 = phi_520_;
            phi_527_ = _e137;
            if !(_e137) {
                let _e140 = p[2u];
                phi_527_ = (_e140 >= 1f);
            }
            let _e143 = phi_527_;
            if _e143 {
                continue;
            }
            let _e144 = c;
            (*outCascade) = _e144;
            let _e145 = p;
            let _e150 = vec2<i32>(((_e145.xy * 128f) + vec2(128f)));
            let _e151 = c;
            xy = vec3<i32>(_e150.x, _e150.y, _e151);
            let _e155 = xy;
            let _e161 = textureLoad(shadowMap, vec2<i32>(_e155.x, _e155.y), i32(_e155.z), 0i);
            world_1 = _e161.x;
            let _e163 = xy;
            let _e164 = (_e163 + vec3<i32>(256i, 0i, 0i));
            let _e170 = textureLoad(shadowMap, vec2<i32>(_e164.x, _e164.y), i32(_e164.z), 0i);
            model = _e170.x;
            let _e172 = c;
            let _e173 = c;
            let _e179 = world_1;
            param_5 = _e179;
            let _e180 = model;
            param_6 = _e180;
            let _e182 = p[2u];
            param_7 = _e182;
            param_8 = ((1.5f + (f32((_e172 * _e173)) * 2f)) / 8192f);
            let _e183 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e183;
        } else {
            break;
        }
        continuing {
            let _e184 = c;
            c = (_e184 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e105 = (*rgb);
    let _e106 = shadowData_1;
    param_9 = _e106.xyz;
    let _e109 = shadowData_1[3u];
    param_10 = _e109;
    let _e110 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e111 = param_11;
    ignoredCascade = _e111;
    return (_e105 * _e110);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;

    if override_type_3_ {
        let _e104 = (*rgb_1);
        param_12 = _e104;
        let _e105 = frag_tex_coord0_1;
        param_13 = _e105;
        let _e106 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e106;
    }
    if override_type_3_1 {
        let _e107 = (*rgb_1);
        param_14 = _e107;
        let _e108 = frag_tex_coord1_1;
        param_15 = _e108;
        let _e109 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e109;
    }
    let _e110 = (*rgb_1);
    return _e110;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e102 = (*rgb_2);
    let _e105 = unnamed.worldLightParams[0u];
    boosted = (_e102 * _e105);
    let _e108 = boosted[0u];
    let _e110 = boosted[1u];
    let _e112 = boosted[2u];
    peak = max(_e108, max(_e110, _e112));
    let _e115 = peak;
    if (_e115 > 1f) {
        let _e117 = peak;
        let _e118 = boosted;
        boosted = (_e118 / vec3(_e117));
    }
    let _e121 = boosted;
    return _e121;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e103 = (*c_1);
    (*c_1) = max(_e103, vec3<f32>(0f, 0f, 0f));
    let _e105 = (*c_1);
    cutoff = (_e105 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e107 = (*c_1);
    lo = (_e107 / vec3(12.92f));
    let _e110 = (*c_1);
    hi = pow(((_e110 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e115 = hi;
    let _e116 = lo;
    let _e117 = cutoff;
    return mix(_e115, _e116, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e117));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;

    let _e105 = (*role);
    let _e107 = (*role);
    let _e112 = unnamed.packed_indices[(_e105 / 4u)][(_e107 % 4u)];
    let _e115 = (*role);
    let _e117 = (*role);
    let _e122 = unnamed.packed_indices[(_e115 / 4u)][(_e117 % 4u)];
    let _e127 = (*uv);
    let _e128 = textureSample(wired_bindless_images[(_e112 & 4095u)], wired_bindless_samplers[((_e122 >> bitcast<u32>(12i)) & 255u)], _e127);
    c_2 = _e128;
    let _e129 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e129))) == 0i) {
        let _e134 = c_2;
        param_16 = _e134.xyz;
        let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_16));
        c_2[0u] = _e136.x;
        c_2[1u] = _e136.y;
        c_2[2u] = _e136.z;
    }
    let _e143 = (*slot);
    if (lightmap_slot == (_e143 + 1i)) {
        let _e146 = c_2;
        param_17 = _e146.xyz;
        let _e148 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_17));
        c_2[0u] = _e148.x;
        c_2[1u] = _e148.y;
        c_2[2u] = _e148.z;
    }
    let _e155 = c_2;
    return _e155;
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

    let _e124 = unnamed.packed_indices[0i][3u];
    let _e130 = unnamed.packed_indices[0i][3u];
    let _e135 = fog_tex_coord_1;
    let _e136 = textureSample(wired_bindless_images[(_e124 & 4095u)], wired_bindless_samplers[((_e130 >> bitcast<u32>(12i)) & 255u)], _e135);
    fog = _e136;
    param_18 = 0u;
    let _e137 = frag_tex_coord0_1;
    param_19 = _e137;
    param_20 = 0i;
    let _e138 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor0_ = _e138;
    param_21 = 1u;
    let _e139 = frag_tex_coord1_1;
    param_22 = _e139;
    param_23 = 1i;
    let _e140 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor1_ = _e140;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e145 = sampledColor0_;
    let _e146 = frag_color;
    color0_ = (_e145 * _e146);
    if override_type_3_2 {
        let _e148 = sampledColor1_;
        color1_ = _e148;
        let _e149 = color0_;
        let _e151 = color1_;
        let _e153 = (_e149.xyz + _e151.xyz);
        let _e155 = color0_[3u];
        let _e157 = color1_[3u];
        base = vec4<f32>(_e153.x, _e153.y, _e153.z, (_e155 * _e157));
    } else {
        if override_type_3_3 {
            let _e163 = sampledColor1_;
            let _e164 = frag_color;
            color1_1 = (_e163 * _e164);
            let _e166 = color0_;
            let _e168 = color1_1;
            let _e170 = (_e166.xyz + _e168.xyz);
            let _e172 = color0_[3u];
            let _e174 = color1_1[3u];
            base = vec4<f32>(_e170.x, _e170.y, _e170.z, (_e172 * _e174));
        } else {
            let _e180 = sampledColor1_;
            let _e181 = frag_color;
            color1_2 = (_e180 * _e181);
            let _e183 = color0_;
            let _e185 = color1_2;
            let _e187 = (_e183.xyz * _e185.xyz);
            base[0u] = _e187.x;
            base[1u] = _e187.y;
            base[2u] = _e187.z;
            let _e195 = color0_[3u];
            let _e197 = color1_2[3u];
            base[3u] = (_e195 * _e197);
        }
    }
    let _e200 = base;
    param_24 = _e200.xyz;
    let _e202 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_24));
    base[0u] = _e202.x;
    base[1u] = _e202.y;
    base[2u] = _e202.z;
    if override_type_3_4 {
        let _e211 = unnamed.worldLightParams[1u];
        wetness = clamp(_e211, 0f, 1f);
        let _e215 = unnamed.worldLightParams[2u];
        frost = clamp(_e215, 0f, 1f);
        let _e217 = base;
        luminance = dot(_e217.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e220 = wetness;
        let _e222 = base;
        let _e224 = (_e222.xyz * mix(1f, 0.82f, _e220));
        base[0u] = _e224.x;
        base[1u] = _e224.y;
        base[2u] = _e224.z;
        let _e231 = base;
        let _e233 = luminance;
        let _e235 = luminance;
        let _e237 = luminance;
        let _e239 = frost;
        let _e242 = mix(_e231.xyz, vec3<f32>((_e233 * 0.88f), (_e235 * 0.94f), _e237), vec3((_e239 * 0.55f)));
        base[0u] = _e242.x;
        base[1u] = _e242.y;
        base[2u] = _e242.z;
    }
    let _e251 = unnamed.materialFactors[0u];
    if (_e251 >= 0f) {
        let _e254 = unnamed.materialBaseColor;
        let _e255 = base;
        base = (_e255 * _e254);
    }
    let _e257 = color0_;
    let _e260 = unnamed.emissionRadiance;
    let _e263 = base;
    let _e265 = (_e263.xyz + (_e257.xyz * _e260.xyz));
    base[0u] = _e265.x;
    base[1u] = _e265.y;
    base[2u] = _e265.z;
    let _e272 = wired_advanced_fog_enabled_u0028_();
    if _e272 {
        let _e273 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e273;
        if override_type_3_5 {
            let _e274 = fogAmount;
            let _e276 = base;
            let _e278 = (_e276.xyz * (1f - _e274));
            base[0u] = _e278.x;
            base[1u] = _e278.y;
            base[2u] = _e278.z;
        } else {
            if override_type_3_6 {
                let _e285 = fogAmount;
                let _e287 = base;
                base = (_e287 * (1f - _e285));
            } else {
                if override_type_3_7 {
                    let _e289 = fogAmount;
                    let _e292 = base[3u];
                    base[3u] = (_e292 * (1f - _e289));
                } else {
                    let _e295 = base;
                    let _e298 = unnamed.advancedFogColorDensity;
                    let _e300 = fogAmount;
                    let _e302 = mix(_e295.xyz, _e298.xyz, vec3(_e300));
                    base[0u] = _e302.x;
                    base[1u] = _e302.y;
                    base[2u] = _e302.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e309 = base;
            let _e312 = fog[3u];
            let _e314 = (_e309.xyz * (1f - _e312));
            base[0u] = _e314.x;
            base[1u] = _e314.y;
            base[2u] = _e314.z;
        } else {
            if override_type_3_9 {
                let _e321 = base;
                let _e323 = fog[3u];
                base = (_e321 * (1f - _e323));
            } else {
                if override_type_3_10 {
                    let _e327 = base[3u];
                    let _e329 = fog[3u];
                    base[3u] = (_e327 * (1f - _e329));
                } else {
                    let _e333 = base;
                    let _e334 = fog;
                    let _e336 = unnamed.fogColor;
                    let _e339 = fog[3u];
                    base = mix(_e333, (_e334 * _e336), vec4(_e339));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e343 = base[3u];
        if (_e343 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e345 = base;
            let _e347 = base;
            if (dot(_e345.xyz, _e347.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e351 = base;
    out_color = _e351;
    param_25 = 1f;
    let _e352 = base;
    param_26 = _e352;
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
