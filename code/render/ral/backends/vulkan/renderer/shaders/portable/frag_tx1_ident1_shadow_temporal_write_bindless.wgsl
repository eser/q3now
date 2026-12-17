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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_93_: bool;

    let _e86 = (*value);
    let _e87 = (*value);
    let _e89 = all((_e86 == _e87));
    phi_93_ = _e89;
    if _e89 {
        let _e90 = (*value);
        phi_93_ = all((abs(_e90) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e95 = phi_93_;
    return _e95;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e86 = (*value_1);
    let _e87 = (*value_1);
    let _e89 = all((_e86 == _e87));
    phi_78_ = _e89;
    if _e89 {
        let _e90 = (*value_1);
        phi_78_ = all((abs(_e90) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e95 = phi_78_;
    return _e95;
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
    let _e97 = temporalOutcome_1;
    let _e98 = (_e97 != 1u);
    phi_117_ = _e98;
    if !(_e98) {
        let _e100 = temporalCurrentClip_1;
        param = _e100;
        let _e101 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e101);
    }
    let _e104 = phi_117_;
    phi_126_ = _e104;
    if !(_e104) {
        let _e106 = temporalPreviousClip_1;
        param_1 = _e106;
        let _e107 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e107);
    }
    let _e110 = phi_126_;
    phi_136_ = _e110;
    if !(_e110) {
        let _e113 = temporalCurrentClip_1[3u];
        phi_136_ = (_e113 <= 0.000001f);
    }
    let _e116 = phi_136_;
    phi_143_ = _e116;
    if !(_e116) {
        let _e119 = temporalPreviousClip_1[3u];
        phi_143_ = (_e119 <= 0.000001f);
    }
    let _e122 = phi_143_;
    if _e122 {
        return;
    }
    let _e123 = temporalCurrentClip_1;
    let _e126 = temporalCurrentClip_1[3u];
    currentNdc = (_e123.xy / vec2(_e126));
    let _e129 = temporalPreviousClip_1;
    let _e132 = temporalPreviousClip_1[3u];
    previousNdc = (_e129.xy / vec2(_e132));
    let _e135 = currentNdc;
    param_2 = _e135;
    let _e136 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e137 = !(_e136);
    phi_172_ = _e137;
    if !(_e137) {
        let _e139 = previousNdc;
        param_3 = _e139;
        let _e140 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e140);
    }
    let _e143 = phi_172_;
    if _e143 {
        return;
    }
    let _e144 = currentNdc;
    currentUv = ((_e144 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e147 = previousNdc;
    previousUv = ((_e147 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e150 = currentUv;
    let _e151 = previousUv;
    velocity = (_e150 - _e151);
    let _e153 = velocity;
    param_4 = _e153;
    let _e154 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e154) {
        return;
    }
    let _e156 = velocity;
    out_temporal_velocity = _e156;
    let _e157 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e157, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e88 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e88 + 0.5f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e95 = fogType;
    let _e98 = fogType;
    return (((_e93 > 0.5f) && (_e95 >= 1i)) && (_e98 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e88 = wired_advanced_fog_enabled_u0028_();
    if !(_e88) {
        return 0f;
    }
    let _e91 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e91, 0.000001f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e96 + 0.5f));
    let _e99 = fogType_1;
    if (_e99 == 1i) {
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e103 <= 0f) {
            return 0f;
        }
        let _e105 = viewDepth;
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e105 / _e108), 0f, 1f);
    }
    let _e113 = unnamed.advancedFogColorDensity[3u];
    let _e115 = viewDepth;
    opticalDepth = (max(_e113, 0f) * _e115);
    let _e117 = fogType_1;
    if (_e117 == 2i) {
        let _e119 = opticalDepth;
        return clamp((1f - exp(-(_e119))), 0f, 1f);
    }
    let _e124 = opticalDepth;
    let _e125 = opticalDepth;
    return clamp((1f - exp(-((_e124 * _e125)))), 0f, 1f);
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
        let _e94 = c;
        if (_e94 < 3i) {
            let _e96 = c;
            let _e99 = unnamed.cascadeMVP[_e96];
            let _e100 = (*worldPos);
            p = (_e99 * vec4<f32>(_e100.x, _e100.y, _e100.z, 1f)).xyz;
            let _e108 = p[0u];
            let _e111 = p[1u];
            let _e114 = (max(abs(_e108), abs(_e111)) >= 0.99f);
            phi_467_ = _e114;
            if !(_e114) {
                let _e117 = p[2u];
                phi_467_ = (_e117 <= 0f);
            }
            let _e120 = phi_467_;
            phi_474_ = _e120;
            if !(_e120) {
                let _e123 = p[2u];
                phi_474_ = (_e123 >= 1f);
            }
            let _e126 = phi_474_;
            if _e126 {
                continue;
            }
            let _e127 = c;
            (*outCascade) = _e127;
            let _e128 = p;
            let _e133 = vec2<i32>(((_e128.xy * 128f) + vec2(128f)));
            let _e134 = c;
            xy = vec3<i32>(_e133.x, _e133.y, _e134);
            let _e139 = p[2u];
            let _e140 = c;
            let _e141 = c;
            z = (_e139 - ((1.5f + (f32((_e140 * _e141)) * 2f)) / 8192f));
            let _e148 = xy;
            let _e154 = textureLoad(shadowMap, vec2<i32>(_e148.x, _e148.y), i32(_e148.z), 0i);
            let _e156 = z;
            world = select(1f, 0.88f, (_e154.x < _e156));
            let _e159 = xy;
            let _e160 = (_e159 + vec3<i32>(256i, 0i, 0i));
            let _e166 = textureLoad(shadowMap, vec2<i32>(_e160.x, _e160.y), i32(_e160.z), 0i);
            let _e168 = z;
            model = select(1f, 0.48f, (_e166.x < _e168));
            let _e171 = world;
            let _e172 = model;
            return (_e171 * _e172);
        } else {
            break;
        }
        continuing {
            let _e174 = c;
            c = (_e174 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e91 = (*rgb);
    let _e92 = shadowData_1;
    param_5 = _e92.xyz;
    let _e95 = shadowData_1[3u];
    param_6 = _e95;
    let _e96 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e97 = param_7;
    ignoredCascade = _e97;
    return (_e91 * _e96);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;

    if override_type_3_ {
        let _e90 = (*rgb_1);
        param_8 = _e90;
        let _e91 = frag_tex_coord0_1;
        param_9 = _e91;
        let _e92 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e92;
    }
    if override_type_3_1 {
        let _e93 = (*rgb_1);
        param_10 = _e93;
        let _e94 = frag_tex_coord1_1;
        param_11 = _e94;
        let _e95 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_10), (&param_11));
        return _e95;
    }
    let _e96 = (*rgb_1);
    return _e96;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e88 = (*rgb_2);
    let _e91 = unnamed.worldLightParams[0u];
    boosted = (_e88 * _e91);
    let _e94 = boosted[0u];
    let _e96 = boosted[1u];
    let _e98 = boosted[2u];
    peak = max(_e94, max(_e96, _e98));
    let _e101 = peak;
    if (_e101 > 1f) {
        let _e103 = peak;
        let _e104 = boosted;
        boosted = (_e104 / vec3(_e103));
    }
    let _e107 = boosted;
    return _e107;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e89 = (*c_1);
    (*c_1) = max(_e89, vec3<f32>(0f, 0f, 0f));
    let _e91 = (*c_1);
    cutoff = (_e91 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e93 = (*c_1);
    lo = (_e93 / vec3(12.92f));
    let _e96 = (*c_1);
    hi = pow(((_e96 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e101 = hi;
    let _e102 = lo;
    let _e103 = cutoff;
    return mix(_e101, _e102, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e103));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;

    let _e91 = (*role);
    let _e93 = (*role);
    let _e98 = unnamed.packed_indices[(_e91 / 4u)][(_e93 % 4u)];
    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e113 = (*uv);
    let _e114 = textureSample(wired_bindless_images[(_e98 & 4095u)], wired_bindless_samplers[((_e108 >> bitcast<u32>(12i)) & 255u)], _e113);
    c_2 = _e114;
    let _e115 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e115))) == 0i) {
        let _e120 = c_2;
        param_12 = _e120.xyz;
        let _e122 = sRGBToLinear_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e122.x;
        c_2[1u] = _e122.y;
        c_2[2u] = _e122.z;
    }
    let _e129 = (*slot);
    if (lightmap_slot == (_e129 + 1i)) {
        let _e132 = c_2;
        param_13 = _e132.xyz;
        let _e134 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e134.x;
        c_2[1u] = _e134.y;
        c_2[2u] = _e134.z;
    }
    let _e141 = c_2;
    return _e141;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var sampledColor1_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_20: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_21: f32;
    var param_22: vec4<f32>;

    param_14 = 0u;
    let _e105 = frag_tex_coord0_1;
    param_15 = _e105;
    param_16 = 0i;
    let _e106 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor0_ = _e106;
    param_17 = 1u;
    let _e107 = frag_tex_coord1_1;
    param_18 = _e107;
    param_19 = 1i;
    let _e108 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor1_ = _e108;
    let _e109 = sampledColor0_;
    color0_ = _e109;
    if override_type_3_2 {
        let _e110 = sampledColor1_;
        color1_ = _e110;
        let _e111 = color0_;
        let _e113 = color1_;
        let _e115 = (_e111.xyz + _e113.xyz);
        let _e117 = color0_[3u];
        let _e119 = color1_[3u];
        base = vec4<f32>(_e115.x, _e115.y, _e115.z, (_e117 * _e119));
    } else {
        if override_type_3_3 {
            let _e125 = sampledColor1_;
            color1_1 = _e125;
            let _e126 = color0_;
            let _e128 = color1_1;
            let _e130 = (_e126.xyz + _e128.xyz);
            let _e132 = color0_[3u];
            let _e134 = color1_1[3u];
            base = vec4<f32>(_e130.x, _e130.y, _e130.z, (_e132 * _e134));
        } else {
            let _e140 = sampledColor1_;
            color1_2 = _e140;
            let _e141 = color0_;
            let _e143 = color1_2;
            let _e145 = (_e141.xyz * _e143.xyz);
            base[0u] = _e145.x;
            base[1u] = _e145.y;
            base[2u] = _e145.z;
            let _e153 = color0_[3u];
            let _e155 = color1_2[3u];
            base[3u] = (_e153 * _e155);
        }
    }
    let _e158 = base;
    param_20 = _e158.xyz;
    let _e160 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_20));
    base[0u] = _e160.x;
    base[1u] = _e160.y;
    base[2u] = _e160.z;
    if override_type_3_4 {
        let _e169 = unnamed.worldLightParams[1u];
        wetness = clamp(_e169, 0f, 1f);
        let _e173 = unnamed.worldLightParams[2u];
        frost = clamp(_e173, 0f, 1f);
        let _e175 = base;
        luminance = dot(_e175.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e178 = wetness;
        let _e180 = base;
        let _e182 = (_e180.xyz * mix(1f, 0.82f, _e178));
        base[0u] = _e182.x;
        base[1u] = _e182.y;
        base[2u] = _e182.z;
        let _e189 = base;
        let _e191 = luminance;
        let _e193 = luminance;
        let _e195 = luminance;
        let _e197 = frost;
        let _e200 = mix(_e189.xyz, vec3<f32>((_e191 * 0.88f), (_e193 * 0.94f), _e195), vec3((_e197 * 0.55f)));
        base[0u] = _e200.x;
        base[1u] = _e200.y;
        base[2u] = _e200.z;
    }
    let _e209 = unnamed.materialFactors[0u];
    if (_e209 >= 0f) {
        let _e212 = unnamed.materialBaseColor;
        let _e213 = base;
        base = (_e213 * _e212);
    }
    let _e215 = color0_;
    let _e218 = unnamed.emissionRadiance;
    let _e221 = base;
    let _e223 = (_e221.xyz + (_e215.xyz * _e218.xyz));
    base[0u] = _e223.x;
    base[1u] = _e223.y;
    base[2u] = _e223.z;
    let _e230 = wired_advanced_fog_enabled_u0028_();
    if _e230 {
        let _e231 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e231;
        let _e232 = base;
        let _e235 = unnamed.advancedFogColorDensity;
        let _e237 = fogAmount;
        let _e239 = mix(_e232.xyz, _e235.xyz, vec3(_e237));
        base[0u] = _e239.x;
        base[1u] = _e239.y;
        base[2u] = _e239.z;
    }
    if override_type_3_5 {
        let _e247 = base[3u];
        if (_e247 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e249 = base;
            let _e251 = base;
            if (dot(_e249.xyz, _e251.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e255 = base;
    out_color = _e255;
    param_21 = 1f;
    let _e256 = base;
    param_22 = _e256;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_21), (&param_22));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
