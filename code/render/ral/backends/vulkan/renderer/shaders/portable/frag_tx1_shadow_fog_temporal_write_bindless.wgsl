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
    var phi_93_: bool;

    let _e96 = (*value);
    let _e97 = (*value);
    let _e99 = all((_e96 == _e97));
    phi_93_ = _e99;
    if _e99 {
        let _e100 = (*value);
        phi_93_ = all((abs(_e100) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e105 = phi_93_;
    return _e105;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e96 = (*value_1);
    let _e97 = (*value_1);
    let _e99 = all((_e96 == _e97));
    phi_78_ = _e99;
    if _e99 {
        let _e100 = (*value_1);
        phi_78_ = all((abs(_e100) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e105 = phi_78_;
    return _e105;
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
    var phi_117_: bool;
    var phi_126_: bool;
    var phi_136_: bool;
    var phi_143_: bool;
    var phi_172_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e107 = temporalOutcome_1;
    let _e108 = (_e107 != 1u);
    phi_117_ = _e108;
    if !(_e108) {
        let _e110 = temporalCurrentClip_1;
        param = _e110;
        let _e111 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e111);
    }
    let _e114 = phi_117_;
    phi_126_ = _e114;
    if !(_e114) {
        let _e116 = temporalPreviousClip_1;
        param_1 = _e116;
        let _e117 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e117);
    }
    let _e120 = phi_126_;
    phi_136_ = _e120;
    if !(_e120) {
        let _e123 = temporalCurrentClip_1[3u];
        phi_136_ = (_e123 <= 0.000001f);
    }
    let _e126 = phi_136_;
    phi_143_ = _e126;
    if !(_e126) {
        let _e129 = temporalPreviousClip_1[3u];
        phi_143_ = (_e129 <= 0.000001f);
    }
    let _e132 = phi_143_;
    if _e132 {
        return;
    }
    let _e133 = temporalCurrentClip_1;
    let _e136 = temporalCurrentClip_1[3u];
    currentNdc = (_e133.xy / vec2(_e136));
    let _e139 = temporalPreviousClip_1;
    let _e142 = temporalPreviousClip_1[3u];
    previousNdc = (_e139.xy / vec2(_e142));
    let _e145 = currentNdc;
    param_2 = _e145;
    let _e146 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e147 = !(_e146);
    phi_172_ = _e147;
    if !(_e147) {
        let _e149 = previousNdc;
        param_3 = _e149;
        let _e150 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e150);
    }
    let _e153 = phi_172_;
    if _e153 {
        return;
    }
    let _e154 = currentNdc;
    currentUv = ((_e154 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e157 = previousNdc;
    previousUv = ((_e157 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e160 = currentUv;
    let _e161 = previousUv;
    velocity = (_e160 - _e161);
    let _e163 = velocity;
    param_4 = _e163;
    let _e164 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e164) {
        return;
    }
    let _e166 = velocity;
    out_temporal_velocity = _e166;
    let _e167 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e167, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e98 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e98 + 0.5f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e105 = fogType;
    let _e108 = fogType;
    return (((_e103 > 0.5f) && (_e105 >= 1i)) && (_e108 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e98 = wired_advanced_fog_enabled_u0028_();
    if !(_e98) {
        return 0f;
    }
    let _e101 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e101, 0.000001f));
    let _e106 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e106 + 0.5f));
    let _e109 = fogType_1;
    if (_e109 == 1i) {
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e113 <= 0f) {
            return 0f;
        }
        let _e115 = viewDepth;
        let _e118 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e115 / _e118), 0f, 1f);
    }
    let _e123 = unnamed.advancedFogColorDensity[3u];
    let _e125 = viewDepth;
    opticalDepth = (max(_e123, 0f) * _e125);
    let _e127 = fogType_1;
    if (_e127 == 2i) {
        let _e129 = opticalDepth;
        return clamp((1f - exp(-(_e129))), 0f, 1f);
    }
    let _e134 = opticalDepth;
    let _e135 = opticalDepth;
    return clamp((1f - exp(-((_e134 * _e135)))), 0f, 1f);
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_467_: bool;
    var phi_474_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e104 = c;
        if (_e104 < 3i) {
            let _e106 = c;
            let _e109 = unnamed.cascadeMVP[_e106];
            let _e110 = (*worldPos);
            p = (_e109 * vec4<f32>(_e110.x, _e110.y, _e110.z, 1f)).xyz;
            let _e118 = p[0u];
            let _e121 = p[1u];
            let _e124 = (max(abs(_e118), abs(_e121)) >= 0.99f);
            phi_467_ = _e124;
            if !(_e124) {
                let _e127 = p[2u];
                phi_467_ = (_e127 <= 0f);
            }
            let _e130 = phi_467_;
            phi_474_ = _e130;
            if !(_e130) {
                let _e133 = p[2u];
                phi_474_ = (_e133 >= 1f);
            }
            let _e136 = phi_474_;
            if _e136 {
                continue;
            }
            let _e137 = c;
            (*outCascade) = _e137;
            let _e138 = p;
            let _e143 = vec2<i32>(((_e138.xy * 128f) + vec2(128f)));
            let _e144 = c;
            xy = vec3<i32>(_e143.x, _e143.y, _e144);
            let _e149 = p[2u];
            let _e150 = c;
            let _e151 = c;
            z = (_e149 - ((1.5f + (f32((_e150 * _e151)) * 2f)) / 8192f));
            let _e158 = xy;
            let _e164 = textureLoad(shadowMap, vec2<i32>(_e158.x, _e158.y), i32(_e158.z), 0i);
            let _e166 = z;
            world = select(1f, 0.88f, (_e164.x < _e166));
            let _e169 = xy;
            let _e170 = (_e169 + vec3<i32>(256i, 0i, 0i));
            let _e176 = textureLoad(shadowMap, vec2<i32>(_e170.x, _e170.y), i32(_e170.z), 0i);
            let _e178 = z;
            model = select(1f, 0.48f, (_e176.x < _e178));
            let _e181 = world;
            let _e182 = model;
            return (_e181 * _e182);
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
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e101 = (*rgb);
    let _e102 = shadowData_1;
    param_5 = _e102.xyz;
    let _e105 = shadowData_1[3u];
    param_6 = _e105;
    let _e106 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e107 = param_7;
    ignoredCascade = _e107;
    return (_e101 * _e106);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;

    if override_type_3_ {
        let _e100 = (*rgb_1);
        param_8 = _e100;
        let _e101 = frag_tex_coord0_1;
        param_9 = _e101;
        let _e102 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e102;
    }
    if override_type_3_1 {
        let _e103 = (*rgb_1);
        param_10 = _e103;
        let _e104 = frag_tex_coord1_1;
        param_11 = _e104;
        let _e105 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_10), (&param_11));
        return _e105;
    }
    let _e106 = (*rgb_1);
    return _e106;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e98 = (*rgb_2);
    let _e101 = unnamed.worldLightParams[0u];
    boosted = (_e98 * _e101);
    let _e104 = boosted[0u];
    let _e106 = boosted[1u];
    let _e108 = boosted[2u];
    peak = max(_e104, max(_e106, _e108));
    let _e111 = peak;
    if (_e111 > 1f) {
        let _e113 = peak;
        let _e114 = boosted;
        boosted = (_e114 / vec3(_e113));
    }
    let _e117 = boosted;
    return _e117;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e99 = (*c_1);
    (*c_1) = max(_e99, vec3<f32>(0f, 0f, 0f));
    let _e101 = (*c_1);
    cutoff = (_e101 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e103 = (*c_1);
    lo = (_e103 / vec3(12.92f));
    let _e106 = (*c_1);
    hi = pow(((_e106 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e111 = hi;
    let _e112 = lo;
    let _e113 = cutoff;
    return mix(_e111, _e112, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e113));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;

    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e111 = (*role);
    let _e113 = (*role);
    let _e118 = unnamed.packed_indices[(_e111 / 4u)][(_e113 % 4u)];
    let _e123 = (*uv);
    let _e124 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e118 >> bitcast<u32>(12i)) & 255u)], _e123);
    c_2 = _e124;
    let _e125 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e125))) == 0i) {
        let _e130 = c_2;
        param_12 = _e130.xyz;
        let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = (*slot);
    if (lightmap_slot == (_e139 + 1i)) {
        let _e142 = c_2;
        param_13 = _e142.xyz;
        let _e144 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e144.x;
        c_2[1u] = _e144.y;
        c_2[2u] = _e144.z;
    }
    let _e151 = c_2;
    return _e151;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_14: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_15: u32;
    var param_16: vec2<f32>;
    var param_17: i32;
    var sampledColor1_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_21: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_22: f32;
    var param_23: vec4<f32>;

    let _e121 = unnamed.packed_indices[0i][3u];
    let _e127 = unnamed.packed_indices[0i][3u];
    let _e132 = fog_tex_coord_1;
    let _e133 = textureSample(wired_bindless_images[(_e121 & 4095u)], wired_bindless_samplers[((_e127 >> bitcast<u32>(12i)) & 255u)], _e132);
    fog = _e133;
    let _e134 = frag_color0In_1;
    param_14 = _e134.xyz;
    let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_14));
    let _e138 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e136.x, _e136.y, _e136.z, _e138);
    param_15 = 0u;
    let _e143 = frag_tex_coord0_1;
    param_16 = _e143;
    param_17 = 0i;
    let _e144 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e144;
    param_18 = 1u;
    let _e145 = frag_tex_coord1_1;
    param_19 = _e145;
    param_20 = 1i;
    let _e146 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor1_ = _e146;
    let _e147 = sampledColor0_;
    let _e148 = frag_color0_;
    color0_ = (_e147 * _e148);
    if override_type_3_2 {
        let _e150 = sampledColor1_;
        color1_ = _e150;
        let _e151 = color0_;
        let _e153 = color1_;
        let _e155 = (_e151.xyz + _e153.xyz);
        let _e157 = color0_[3u];
        let _e159 = color1_[3u];
        base = vec4<f32>(_e155.x, _e155.y, _e155.z, (_e157 * _e159));
    } else {
        if override_type_3_3 {
            let _e165 = sampledColor1_;
            let _e166 = frag_color0_;
            color1_1 = (_e165 * _e166);
            let _e168 = color0_;
            let _e170 = color1_1;
            let _e172 = (_e168.xyz + _e170.xyz);
            let _e174 = color0_[3u];
            let _e176 = color1_1[3u];
            base = vec4<f32>(_e172.x, _e172.y, _e172.z, (_e174 * _e176));
        } else {
            let _e182 = sampledColor1_;
            color1_2 = _e182;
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
    param_21 = _e200.xyz;
    let _e202 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_21));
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
    param_22 = 1f;
    let _e352 = base;
    param_23 = _e352;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_22), (&param_23));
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
