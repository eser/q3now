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
    var phi_93_: bool;

    let _e89 = (*value);
    let _e90 = (*value);
    let _e92 = all((_e89 == _e90));
    phi_93_ = _e92;
    if _e92 {
        let _e93 = (*value);
        phi_93_ = all((abs(_e93) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e98 = phi_93_;
    return _e98;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e89 = (*value_1);
    let _e90 = (*value_1);
    let _e92 = all((_e89 == _e90));
    phi_78_ = _e92;
    if _e92 {
        let _e93 = (*value_1);
        phi_78_ = all((abs(_e93) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e98 = phi_78_;
    return _e98;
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
    let _e100 = temporalOutcome_1;
    let _e101 = (_e100 != 1u);
    phi_117_ = _e101;
    if !(_e101) {
        let _e103 = temporalCurrentClip_1;
        param = _e103;
        let _e104 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e104);
    }
    let _e107 = phi_117_;
    phi_126_ = _e107;
    if !(_e107) {
        let _e109 = temporalPreviousClip_1;
        param_1 = _e109;
        let _e110 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e110);
    }
    let _e113 = phi_126_;
    phi_136_ = _e113;
    if !(_e113) {
        let _e116 = temporalCurrentClip_1[3u];
        phi_136_ = (_e116 <= 0.000001f);
    }
    let _e119 = phi_136_;
    phi_143_ = _e119;
    if !(_e119) {
        let _e122 = temporalPreviousClip_1[3u];
        phi_143_ = (_e122 <= 0.000001f);
    }
    let _e125 = phi_143_;
    if _e125 {
        return;
    }
    let _e126 = temporalCurrentClip_1;
    let _e129 = temporalCurrentClip_1[3u];
    currentNdc = (_e126.xy / vec2(_e129));
    let _e132 = temporalPreviousClip_1;
    let _e135 = temporalPreviousClip_1[3u];
    previousNdc = (_e132.xy / vec2(_e135));
    let _e138 = currentNdc;
    param_2 = _e138;
    let _e139 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e140 = !(_e139);
    phi_172_ = _e140;
    if !(_e140) {
        let _e142 = previousNdc;
        param_3 = _e142;
        let _e143 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e143);
    }
    let _e146 = phi_172_;
    if _e146 {
        return;
    }
    let _e147 = currentNdc;
    currentUv = ((_e147 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e150 = previousNdc;
    previousUv = ((_e150 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e153 = currentUv;
    let _e154 = previousUv;
    velocity = (_e153 - _e154);
    let _e156 = velocity;
    param_4 = _e156;
    let _e157 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e157) {
        return;
    }
    let _e159 = velocity;
    out_temporal_velocity = _e159;
    let _e160 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e160, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e91 + 0.5f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e98 = fogType;
    let _e101 = fogType;
    return (((_e96 > 0.5f) && (_e98 >= 1i)) && (_e101 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e91 = wired_advanced_fog_enabled_u0028_();
    if !(_e91) {
        return 0f;
    }
    let _e94 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e94, 0.000001f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e99 + 0.5f));
    let _e102 = fogType_1;
    if (_e102 == 1i) {
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e106 <= 0f) {
            return 0f;
        }
        let _e108 = viewDepth;
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e108 / _e111), 0f, 1f);
    }
    let _e116 = unnamed.advancedFogColorDensity[3u];
    let _e118 = viewDepth;
    opticalDepth = (max(_e116, 0f) * _e118);
    let _e120 = fogType_1;
    if (_e120 == 2i) {
        let _e122 = opticalDepth;
        return clamp((1f - exp(-(_e122))), 0f, 1f);
    }
    let _e127 = opticalDepth;
    let _e128 = opticalDepth;
    return clamp((1f - exp(-((_e127 * _e128)))), 0f, 1f);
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
        let _e97 = c;
        if (_e97 < 3i) {
            let _e99 = c;
            let _e102 = unnamed.cascadeMVP[_e99];
            let _e103 = (*worldPos);
            p = (_e102 * vec4<f32>(_e103.x, _e103.y, _e103.z, 1f)).xyz;
            let _e111 = p[0u];
            let _e114 = p[1u];
            let _e117 = (max(abs(_e111), abs(_e114)) >= 0.99f);
            phi_467_ = _e117;
            if !(_e117) {
                let _e120 = p[2u];
                phi_467_ = (_e120 <= 0f);
            }
            let _e123 = phi_467_;
            phi_474_ = _e123;
            if !(_e123) {
                let _e126 = p[2u];
                phi_474_ = (_e126 >= 1f);
            }
            let _e129 = phi_474_;
            if _e129 {
                continue;
            }
            let _e130 = c;
            (*outCascade) = _e130;
            let _e131 = p;
            let _e136 = vec2<i32>(((_e131.xy * 128f) + vec2(128f)));
            let _e137 = c;
            xy = vec3<i32>(_e136.x, _e136.y, _e137);
            let _e142 = p[2u];
            let _e143 = c;
            let _e144 = c;
            z = (_e142 - ((1.5f + (f32((_e143 * _e144)) * 2f)) / 8192f));
            let _e151 = xy;
            let _e157 = textureLoad(shadowMap, vec2<i32>(_e151.x, _e151.y), i32(_e151.z), 0i);
            let _e159 = z;
            world = select(1f, 0.88f, (_e157.x < _e159));
            let _e162 = xy;
            let _e163 = (_e162 + vec3<i32>(256i, 0i, 0i));
            let _e169 = textureLoad(shadowMap, vec2<i32>(_e163.x, _e163.y), i32(_e163.z), 0i);
            let _e171 = z;
            model = select(1f, 0.48f, (_e169.x < _e171));
            let _e174 = world;
            let _e175 = model;
            return (_e174 * _e175);
        } else {
            break;
        }
        continuing {
            let _e177 = c;
            c = (_e177 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e94 = (*rgb);
    let _e95 = shadowData_1;
    param_5 = _e95.xyz;
    let _e98 = shadowData_1[3u];
    param_6 = _e98;
    let _e99 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e100 = param_7;
    ignoredCascade = _e100;
    return (_e94 * _e99);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;

    if override_type_3_ {
        let _e95 = (*rgb_1);
        param_8 = _e95;
        let _e96 = frag_tex_coord0_1;
        param_9 = _e96;
        let _e97 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e97;
    }
    if override_type_3_1 {
        let _e98 = (*rgb_1);
        param_10 = _e98;
        let _e99 = frag_tex_coord1_1;
        param_11 = _e99;
        let _e100 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_10), (&param_11));
        return _e100;
    }
    if override_type_3_2 {
        let _e101 = (*rgb_1);
        param_12 = _e101;
        let _e102 = frag_tex_coord2_1;
        param_13 = _e102;
        let _e103 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e103;
    }
    let _e104 = (*rgb_1);
    return _e104;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e91 = (*rgb_2);
    let _e94 = unnamed.worldLightParams[0u];
    boosted = (_e91 * _e94);
    let _e97 = boosted[0u];
    let _e99 = boosted[1u];
    let _e101 = boosted[2u];
    peak = max(_e97, max(_e99, _e101));
    let _e104 = peak;
    if (_e104 > 1f) {
        let _e106 = peak;
        let _e107 = boosted;
        boosted = (_e107 / vec3(_e106));
    }
    let _e110 = boosted;
    return _e110;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e92 = (*c_1);
    (*c_1) = max(_e92, vec3<f32>(0f, 0f, 0f));
    let _e94 = (*c_1);
    cutoff = (_e94 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e96 = (*c_1);
    lo = (_e96 / vec3(12.92f));
    let _e99 = (*c_1);
    hi = pow(((_e99 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e104 = hi;
    let _e105 = lo;
    let _e106 = cutoff;
    return mix(_e104, _e105, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e106));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;

    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e104 = (*role);
    let _e106 = (*role);
    let _e111 = unnamed.packed_indices[(_e104 / 4u)][(_e106 % 4u)];
    let _e116 = (*uv);
    let _e117 = textureSample(wired_bindless_images[(_e101 & 4095u)], wired_bindless_samplers[((_e111 >> bitcast<u32>(12i)) & 255u)], _e116);
    c_2 = _e117;
    let _e118 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e118))) == 0i) {
        let _e123 = c_2;
        param_14 = _e123.xyz;
        let _e125 = sRGBToLinear_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e125.x;
        c_2[1u] = _e125.y;
        c_2[2u] = _e125.z;
    }
    let _e132 = (*slot);
    if (lightmap_slot == (_e132 + 1i)) {
        let _e135 = c_2;
        param_15 = _e135.xyz;
        let _e137 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_15));
        c_2[0u] = _e137.x;
        c_2[1u] = _e137.y;
        c_2[2u] = _e137.z;
    }
    let _e144 = c_2;
    return _e144;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_16: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
    var sampledColor1_: vec4<f32>;
    var param_20: u32;
    var param_21: vec2<f32>;
    var param_22: i32;
    var sampledColor2_: vec4<f32>;
    var param_23: u32;
    var param_24: vec2<f32>;
    var param_25: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_26: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_27: f32;
    var param_28: vec4<f32>;

    let _e117 = frag_color0In_1;
    param_16 = _e117.xyz;
    let _e119 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e121 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e119.x, _e119.y, _e119.z, _e121);
    param_17 = 0u;
    let _e126 = frag_tex_coord0_1;
    param_18 = _e126;
    param_19 = 0i;
    let _e127 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor0_ = _e127;
    param_20 = 1u;
    let _e128 = frag_tex_coord1_1;
    param_21 = _e128;
    param_22 = 1i;
    let _e129 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_20), (&param_21), (&param_22));
    sampledColor1_ = _e129;
    param_23 = 2u;
    let _e130 = frag_tex_coord2_1;
    param_24 = _e130;
    param_25 = 2i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_23), (&param_24), (&param_25));
    sampledColor2_ = _e131;
    let _e132 = sampledColor0_;
    let _e133 = frag_color0_;
    color0_ = (_e132 * _e133);
    if override_type_3_3 {
        let _e135 = sampledColor1_;
        color1_ = _e135;
        let _e136 = sampledColor2_;
        color2_ = _e136;
        let _e137 = color0_;
        let _e139 = color1_;
        let _e142 = color2_;
        let _e144 = ((_e137.xyz + _e139.xyz) + _e142.xyz);
        let _e146 = color0_[3u];
        let _e148 = color1_[3u];
        let _e151 = color2_[3u];
        base = vec4<f32>(_e144.x, _e144.y, _e144.z, ((_e146 * _e148) * _e151));
    } else {
        if override_type_3_4 {
            let _e157 = sampledColor1_;
            let _e158 = frag_color0_;
            color1_1 = (_e157 * _e158);
            let _e160 = sampledColor2_;
            let _e161 = frag_color0_;
            color2_1 = (_e160 * _e161);
            let _e163 = color0_;
            let _e165 = color1_1;
            let _e168 = color2_1;
            let _e170 = ((_e163.xyz + _e165.xyz) + _e168.xyz);
            let _e172 = color0_[3u];
            let _e174 = color1_1[3u];
            let _e177 = color2_1[3u];
            base = vec4<f32>(_e170.x, _e170.y, _e170.z, ((_e172 * _e174) * _e177));
        } else {
            let _e183 = sampledColor1_;
            color1_2 = _e183;
            let _e184 = sampledColor2_;
            color2_2 = _e184;
            let _e185 = color0_;
            let _e187 = color1_2;
            let _e190 = color2_2;
            let _e192 = ((_e185.xyz * _e187.xyz) * _e190.xyz);
            base[0u] = _e192.x;
            base[1u] = _e192.y;
            base[2u] = _e192.z;
            let _e200 = color0_[3u];
            let _e202 = color1_2[3u];
            let _e205 = color2_2[3u];
            base[3u] = ((_e200 * _e202) * _e205);
        }
    }
    let _e208 = base;
    param_26 = _e208.xyz;
    let _e210 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_26));
    base[0u] = _e210.x;
    base[1u] = _e210.y;
    base[2u] = _e210.z;
    if override_type_3_5 {
        let _e219 = unnamed.worldLightParams[1u];
        wetness = clamp(_e219, 0f, 1f);
        let _e223 = unnamed.worldLightParams[2u];
        frost = clamp(_e223, 0f, 1f);
        let _e225 = base;
        luminance = dot(_e225.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e228 = wetness;
        let _e230 = base;
        let _e232 = (_e230.xyz * mix(1f, 0.82f, _e228));
        base[0u] = _e232.x;
        base[1u] = _e232.y;
        base[2u] = _e232.z;
        let _e239 = base;
        let _e241 = luminance;
        let _e243 = luminance;
        let _e245 = luminance;
        let _e247 = frost;
        let _e250 = mix(_e239.xyz, vec3<f32>((_e241 * 0.88f), (_e243 * 0.94f), _e245), vec3((_e247 * 0.55f)));
        base[0u] = _e250.x;
        base[1u] = _e250.y;
        base[2u] = _e250.z;
    }
    let _e259 = unnamed.materialFactors[0u];
    if (_e259 >= 0f) {
        let _e262 = unnamed.materialBaseColor;
        let _e263 = base;
        base = (_e263 * _e262);
    }
    let _e265 = color0_;
    let _e268 = unnamed.emissionRadiance;
    let _e271 = base;
    let _e273 = (_e271.xyz + (_e265.xyz * _e268.xyz));
    base[0u] = _e273.x;
    base[1u] = _e273.y;
    base[2u] = _e273.z;
    let _e280 = wired_advanced_fog_enabled_u0028_();
    if _e280 {
        let _e281 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e281;
        let _e282 = base;
        let _e285 = unnamed.advancedFogColorDensity;
        let _e287 = fogAmount;
        let _e289 = mix(_e282.xyz, _e285.xyz, vec3(_e287));
        base[0u] = _e289.x;
        base[1u] = _e289.y;
        base[2u] = _e289.z;
    }
    if override_type_3_6 {
        let _e297 = base[3u];
        if (_e297 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e299 = base;
            let _e301 = base;
            if (dot(_e299.xyz, _e301.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e305 = base;
    out_color = _e305;
    param_27 = 1f;
    let _e306 = base;
    param_28 = _e306;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_27), (&param_28));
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
