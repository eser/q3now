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
@id(7) override discard_mode: i32 = 0i;
override override_type_3_5: bool = (discard_mode == 1i);
override override_type_3_6: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_93_: bool;

    let _e87 = (*value);
    let _e88 = (*value);
    let _e90 = all((_e87 == _e88));
    phi_93_ = _e90;
    if _e90 {
        let _e91 = (*value);
        phi_93_ = all((abs(_e91) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e96 = phi_93_;
    return _e96;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e87 = (*value_1);
    let _e88 = (*value_1);
    let _e90 = all((_e87 == _e88));
    phi_78_ = _e90;
    if _e90 {
        let _e91 = (*value_1);
        phi_78_ = all((abs(_e91) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e96 = phi_78_;
    return _e96;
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
    let _e98 = temporalOutcome_1;
    let _e99 = (_e98 != 1u);
    phi_117_ = _e99;
    if !(_e99) {
        let _e101 = temporalCurrentClip_1;
        param = _e101;
        let _e102 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e102);
    }
    let _e105 = phi_117_;
    phi_126_ = _e105;
    if !(_e105) {
        let _e107 = temporalPreviousClip_1;
        param_1 = _e107;
        let _e108 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e108);
    }
    let _e111 = phi_126_;
    phi_136_ = _e111;
    if !(_e111) {
        let _e114 = temporalCurrentClip_1[3u];
        phi_136_ = (_e114 <= 0.000001f);
    }
    let _e117 = phi_136_;
    phi_143_ = _e117;
    if !(_e117) {
        let _e120 = temporalPreviousClip_1[3u];
        phi_143_ = (_e120 <= 0.000001f);
    }
    let _e123 = phi_143_;
    if _e123 {
        return;
    }
    let _e124 = temporalCurrentClip_1;
    let _e127 = temporalCurrentClip_1[3u];
    currentNdc = (_e124.xy / vec2(_e127));
    let _e130 = temporalPreviousClip_1;
    let _e133 = temporalPreviousClip_1[3u];
    previousNdc = (_e130.xy / vec2(_e133));
    let _e136 = currentNdc;
    param_2 = _e136;
    let _e137 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e138 = !(_e137);
    phi_172_ = _e138;
    if !(_e138) {
        let _e140 = previousNdc;
        param_3 = _e140;
        let _e141 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e141);
    }
    let _e144 = phi_172_;
    if _e144 {
        return;
    }
    let _e145 = currentNdc;
    currentUv = ((_e145 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e148 = previousNdc;
    previousUv = ((_e148 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e151 = currentUv;
    let _e152 = previousUv;
    velocity = (_e151 - _e152);
    let _e154 = velocity;
    param_4 = _e154;
    let _e155 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e155) {
        return;
    }
    let _e157 = velocity;
    out_temporal_velocity = _e157;
    let _e158 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e158, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e89 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e89 + 0.5f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e96 = fogType;
    let _e99 = fogType;
    return (((_e94 > 0.5f) && (_e96 >= 1i)) && (_e99 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e89 = wired_advanced_fog_enabled_u0028_();
    if !(_e89) {
        return 0f;
    }
    let _e92 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e92, 0.000001f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e97 + 0.5f));
    let _e100 = fogType_1;
    if (_e100 == 1i) {
        let _e104 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e104 <= 0f) {
            return 0f;
        }
        let _e106 = viewDepth;
        let _e109 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e106 / _e109), 0f, 1f);
    }
    let _e114 = unnamed.advancedFogColorDensity[3u];
    let _e116 = viewDepth;
    opticalDepth = (max(_e114, 0f) * _e116);
    let _e118 = fogType_1;
    if (_e118 == 2i) {
        let _e120 = opticalDepth;
        return clamp((1f - exp(-(_e120))), 0f, 1f);
    }
    let _e125 = opticalDepth;
    let _e126 = opticalDepth;
    return clamp((1f - exp(-((_e125 * _e126)))), 0f, 1f);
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
        let _e95 = c;
        if (_e95 < 3i) {
            let _e97 = c;
            let _e100 = unnamed.cascadeMVP[_e97];
            let _e101 = (*worldPos);
            p = (_e100 * vec4<f32>(_e101.x, _e101.y, _e101.z, 1f)).xyz;
            let _e109 = p[0u];
            let _e112 = p[1u];
            let _e115 = (max(abs(_e109), abs(_e112)) >= 0.99f);
            phi_467_ = _e115;
            if !(_e115) {
                let _e118 = p[2u];
                phi_467_ = (_e118 <= 0f);
            }
            let _e121 = phi_467_;
            phi_474_ = _e121;
            if !(_e121) {
                let _e124 = p[2u];
                phi_474_ = (_e124 >= 1f);
            }
            let _e127 = phi_474_;
            if _e127 {
                continue;
            }
            let _e128 = c;
            (*outCascade) = _e128;
            let _e129 = p;
            let _e134 = vec2<i32>(((_e129.xy * 128f) + vec2(128f)));
            let _e135 = c;
            xy = vec3<i32>(_e134.x, _e134.y, _e135);
            let _e140 = p[2u];
            let _e141 = c;
            let _e142 = c;
            z = (_e140 - ((1.5f + (f32((_e141 * _e142)) * 2f)) / 8192f));
            let _e149 = xy;
            let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
            let _e157 = z;
            world = select(1f, 0.88f, (_e155.x < _e157));
            let _e160 = xy;
            let _e161 = (_e160 + vec3<i32>(256i, 0i, 0i));
            let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
            let _e169 = z;
            model = select(1f, 0.48f, (_e167.x < _e169));
            let _e172 = world;
            let _e173 = model;
            return (_e172 * _e173);
        } else {
            break;
        }
        continuing {
            let _e175 = c;
            c = (_e175 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e92 = (*rgb);
    let _e93 = shadowData_1;
    param_5 = _e93.xyz;
    let _e96 = shadowData_1[3u];
    param_6 = _e96;
    let _e97 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e98 = param_7;
    ignoredCascade = _e98;
    return (_e92 * _e97);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;

    if override_type_3_ {
        let _e91 = (*rgb_1);
        param_8 = _e91;
        let _e92 = frag_tex_coord0_1;
        param_9 = _e92;
        let _e93 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e93;
    }
    if override_type_3_1 {
        let _e94 = (*rgb_1);
        param_10 = _e94;
        let _e95 = frag_tex_coord1_1;
        param_11 = _e95;
        let _e96 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_10), (&param_11));
        return _e96;
    }
    let _e97 = (*rgb_1);
    return _e97;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e89 = (*rgb_2);
    let _e92 = unnamed.worldLightParams[0u];
    boosted = (_e89 * _e92);
    let _e95 = boosted[0u];
    let _e97 = boosted[1u];
    let _e99 = boosted[2u];
    peak = max(_e95, max(_e97, _e99));
    let _e102 = peak;
    if (_e102 > 1f) {
        let _e104 = peak;
        let _e105 = boosted;
        boosted = (_e105 / vec3(_e104));
    }
    let _e108 = boosted;
    return _e108;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e90 = (*c_1);
    (*c_1) = max(_e90, vec3<f32>(0f, 0f, 0f));
    let _e92 = (*c_1);
    cutoff = (_e92 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e94 = (*c_1);
    lo = (_e94 / vec3(12.92f));
    let _e97 = (*c_1);
    hi = pow(((_e97 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e102 = hi;
    let _e103 = lo;
    let _e104 = cutoff;
    return mix(_e102, _e103, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e104));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;

    let _e92 = (*role);
    let _e94 = (*role);
    let _e99 = unnamed.packed_indices[(_e92 / 4u)][(_e94 % 4u)];
    let _e102 = (*role);
    let _e104 = (*role);
    let _e109 = unnamed.packed_indices[(_e102 / 4u)][(_e104 % 4u)];
    let _e114 = (*uv);
    let _e115 = textureSample(wired_bindless_images[(_e99 & 4095u)], wired_bindless_samplers[((_e109 >> bitcast<u32>(12i)) & 255u)], _e114);
    c_2 = _e115;
    let _e116 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e116))) == 0i) {
        let _e121 = c_2;
        param_12 = _e121.xyz;
        let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e123.x;
        c_2[1u] = _e123.y;
        c_2[2u] = _e123.z;
    }
    let _e130 = (*slot);
    if (lightmap_slot == (_e130 + 1i)) {
        let _e133 = c_2;
        param_13 = _e133.xyz;
        let _e135 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e135.x;
        c_2[1u] = _e135.y;
        c_2[2u] = _e135.z;
    }
    let _e142 = c_2;
    return _e142;
}

fn main_1() {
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

    let _e108 = frag_color0In_1;
    param_14 = _e108.xyz;
    let _e110 = sRGBToLinear_u0028_vf3_u003b((&param_14));
    let _e112 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e110.x, _e110.y, _e110.z, _e112);
    param_15 = 0u;
    let _e117 = frag_tex_coord0_1;
    param_16 = _e117;
    param_17 = 0i;
    let _e118 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e118;
    param_18 = 1u;
    let _e119 = frag_tex_coord1_1;
    param_19 = _e119;
    param_20 = 1i;
    let _e120 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor1_ = _e120;
    let _e121 = sampledColor0_;
    let _e122 = frag_color0_;
    color0_ = (_e121 * _e122);
    if override_type_3_2 {
        let _e124 = sampledColor1_;
        color1_ = _e124;
        let _e125 = color0_;
        let _e127 = color1_;
        let _e129 = (_e125.xyz + _e127.xyz);
        let _e131 = color0_[3u];
        let _e133 = color1_[3u];
        base = vec4<f32>(_e129.x, _e129.y, _e129.z, (_e131 * _e133));
    } else {
        if override_type_3_3 {
            let _e139 = sampledColor1_;
            let _e140 = frag_color0_;
            color1_1 = (_e139 * _e140);
            let _e142 = color0_;
            let _e144 = color1_1;
            let _e146 = (_e142.xyz + _e144.xyz);
            let _e148 = color0_[3u];
            let _e150 = color1_1[3u];
            base = vec4<f32>(_e146.x, _e146.y, _e146.z, (_e148 * _e150));
        } else {
            let _e156 = sampledColor1_;
            color1_2 = _e156;
            let _e157 = color0_;
            let _e159 = color1_2;
            let _e161 = (_e157.xyz * _e159.xyz);
            base[0u] = _e161.x;
            base[1u] = _e161.y;
            base[2u] = _e161.z;
            let _e169 = color0_[3u];
            let _e171 = color1_2[3u];
            base[3u] = (_e169 * _e171);
        }
    }
    let _e174 = base;
    param_21 = _e174.xyz;
    let _e176 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_21));
    base[0u] = _e176.x;
    base[1u] = _e176.y;
    base[2u] = _e176.z;
    if override_type_3_4 {
        let _e185 = unnamed.worldLightParams[1u];
        wetness = clamp(_e185, 0f, 1f);
        let _e189 = unnamed.worldLightParams[2u];
        frost = clamp(_e189, 0f, 1f);
        let _e191 = base;
        luminance = dot(_e191.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e194 = wetness;
        let _e196 = base;
        let _e198 = (_e196.xyz * mix(1f, 0.82f, _e194));
        base[0u] = _e198.x;
        base[1u] = _e198.y;
        base[2u] = _e198.z;
        let _e205 = base;
        let _e207 = luminance;
        let _e209 = luminance;
        let _e211 = luminance;
        let _e213 = frost;
        let _e216 = mix(_e205.xyz, vec3<f32>((_e207 * 0.88f), (_e209 * 0.94f), _e211), vec3((_e213 * 0.55f)));
        base[0u] = _e216.x;
        base[1u] = _e216.y;
        base[2u] = _e216.z;
    }
    let _e225 = unnamed.materialFactors[0u];
    if (_e225 >= 0f) {
        let _e228 = unnamed.materialBaseColor;
        let _e229 = base;
        base = (_e229 * _e228);
    }
    let _e231 = color0_;
    let _e234 = unnamed.emissionRadiance;
    let _e237 = base;
    let _e239 = (_e237.xyz + (_e231.xyz * _e234.xyz));
    base[0u] = _e239.x;
    base[1u] = _e239.y;
    base[2u] = _e239.z;
    let _e246 = wired_advanced_fog_enabled_u0028_();
    if _e246 {
        let _e247 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e247;
        let _e248 = base;
        let _e251 = unnamed.advancedFogColorDensity;
        let _e253 = fogAmount;
        let _e255 = mix(_e248.xyz, _e251.xyz, vec3(_e253));
        base[0u] = _e255.x;
        base[1u] = _e255.y;
        base[2u] = _e255.z;
    }
    if override_type_3_5 {
        let _e263 = base[3u];
        if (_e263 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e265 = base;
            let _e267 = base;
            if (dot(_e265.xyz, _e267.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e271 = base;
    out_color = _e271;
    param_22 = 1f;
    let _e272 = base;
    param_23 = _e272;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_22), (&param_23));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
