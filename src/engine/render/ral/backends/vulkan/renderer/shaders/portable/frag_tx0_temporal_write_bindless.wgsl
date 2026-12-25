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
    _pad_to_fog_light: array<vec4<f32>, 18>,
    fogLamp: vec4<f32>,
    fogRgb: vec4<f32>,
    fogMaskA: vec4<f32>,
    fogMaskB: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 4>,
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

@id(0) override alpha_test_func: i32 = 0i;
override override_type_5_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_5_1: bool = (alpha_test_func == 2i);
override override_type_5_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_5_3: bool = (alpha_test_func == 1i);
override override_type_5_4: bool = (alpha_test_func == 2i);
override override_type_5_5: bool = (alpha_test_func == 3i);
override override_type_5_6: bool = (lightmap_slot != 0i);
override override_type_5_7: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_8: bool = (discard_mode == 1i);
override override_type_5_9: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> modelPosition_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_132_: bool;

    let _e100 = (*value);
    let _e101 = (*value);
    let _e103 = all((_e100 == _e101));
    phi_132_ = _e103;
    if _e103 {
        let _e104 = (*value);
        phi_132_ = all((abs(_e104) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e109 = phi_132_;
    return _e109;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_117_: bool;

    let _e100 = (*value_1);
    let _e101 = (*value_1);
    let _e103 = all((_e100 == _e101));
    phi_117_ = _e103;
    if _e103 {
        let _e104 = (*value_1);
        phi_117_ = all((abs(_e104) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e109 = phi_117_;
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
    var phi_155_: bool;
    var phi_164_: bool;
    var phi_173_: bool;
    var phi_180_: bool;
    var phi_209_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e111 = temporalOutcome_1;
    let _e112 = (_e111 != 1u);
    phi_155_ = _e112;
    if !(_e112) {
        let _e114 = temporalCurrentClip_1;
        param = _e114;
        let _e115 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_155_ = !(_e115);
    }
    let _e118 = phi_155_;
    phi_164_ = _e118;
    if !(_e118) {
        let _e120 = temporalPreviousClip_1;
        param_1 = _e120;
        let _e121 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_164_ = !(_e121);
    }
    let _e124 = phi_164_;
    phi_173_ = _e124;
    if !(_e124) {
        let _e127 = temporalCurrentClip_1[3u];
        phi_173_ = (_e127 <= 0.000001f);
    }
    let _e130 = phi_173_;
    phi_180_ = _e130;
    if !(_e130) {
        let _e133 = temporalPreviousClip_1[3u];
        phi_180_ = (_e133 <= 0.000001f);
    }
    let _e136 = phi_180_;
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
    phi_209_ = _e151;
    if !(_e151) {
        let _e153 = previousNdc;
        param_3 = _e153;
        let _e154 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_209_ = !(_e154);
    }
    let _e157 = phi_209_;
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

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_5_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e104 = (*alpha);
        let _e107 = span;
        return clamp((abs((_e104 - alpha_test_value)) / _e107), 0f, 1f);
    } else {
        if override_type_5_1 {
            let _e110 = (*alpha);
            return clamp(((alpha_test_value - _e110) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_5_2 {
                let _e115 = (*alpha);
                return clamp(((_e115 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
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

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e112 = (*hist)[1u];
    let _e113 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e112 * _e113) - 1f))));
    let _e120 = (*hist)[0u];
    raw = clamp(_e120, 0f, 1f);
    let _e122 = raw;
    let _e123 = raw;
    let _e127 = confidence;
    v = mix(1f, (_e122 * (0.35f + (0.65f * _e123))), _e127);
    let _e129 = (*tint);
    c = clamp(_e129, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e131 = c;
    let _e134 = v;
    let _e136 = c;
    let _e140 = v;
    let _e142 = c;
    let _e146 = v;
    bounce = (((((((((_e131 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e134) - (_e136 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e140) + (_e142 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e146);
    let _e148 = (*baked);
    light = dot(_e148, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e150 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e150)));
    let _e154 = weight;
    let _e156 = v;
    let _e158 = v;
    gain = (1f - (((0.72f * _e154) * _e156) * (1f - _e158)));
    let _e162 = gain;
    let _e163 = bounce;
    let _e164 = v;
    let _e167 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e163, vec3(_e164), vec3<f32>(1f, 1f, 1f)), vec3(_e167)) * _e162);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e107 = (*position);
    let _e108 = (*anchor);
    delta = (_e107 - _e108.xyz);
    let _e111 = (*axis);
    let _e112 = (*normal);
    facing = max(dot(_e111, _e112), 0f);
    let _e115 = facing;
    let _e116 = delta;
    let _e117 = delta;
    let _e120 = (*anchor)[3u];
    w = (_e115 / (1f + (dot(_e116, _e117) * _e120)));
    let _e124 = (*irradiance);
    let _e129 = w;
    let _e130 = w;
    return (vec4<f32>(_e124.x, _e124.y, _e124.z, 1f) * (_e129 * _e130));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e102 = (*rgb);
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
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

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
        param_5 = _e134.xyz;
        let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e136.x;
        c_2[1u] = _e136.y;
        c_2[2u] = _e136.z;
    }
    let _e143 = (*slot);
    if (lightmap_slot == (_e143 + 1i)) {
        let _e146 = c_2;
        param_6 = _e146.xyz;
        let _e148 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e148.x;
        c_2[1u] = _e148.y;
        c_2[2u] = _e148.z;
    }
    let _e155 = c_2;
    return _e155;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_7: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_8: u32;
    var param_9: vec2<f32>;
    var param_10: i32;
    var color0_: vec4<f32>;
    var basis: mat3x3<f32>;
    var position_1: vec3<f32>;
    var n: vec3<f32>;
    var gi: vec4<f32>;
    var i: i32;
    var param_11: vec4<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;
    var param_18: vec2<f32>;
    var param_19: f32;
    var fogAmount: f32;
    var param_20: f32;
    var param_21: f32;
    var param_22: vec4<f32>;
    var phi_786_: bool;
    var phi_860_: bool;

    let _e130 = frag_color0In_1;
    param_7 = _e130.xyz;
    let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e134 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e132.x, _e132.y, _e132.z, _e134);
    param_8 = 0u;
    let _e139 = frag_tex_coord0_1;
    param_9 = _e139;
    param_10 = 0i;
    let _e140 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor0_ = _e140;
    let _e141 = sampledColor0_;
    let _e142 = frag_color0_;
    color0_ = (_e141 * _e142);
    let _e146 = unnamed.emissionRadiance[3u];
    if (_e146 == 1f) {
        let _e150 = unnamed._pad_to_fog_light[13i];
        let _e151 = _e150.xyz;
        let _e154 = unnamed._pad_to_fog_light[14i];
        let _e155 = _e154.xyz;
        let _e158 = unnamed._pad_to_fog_light[15i];
        let _e159 = _e158.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e151.x, _e151.y, _e151.z), vec3<f32>(_e155.x, _e155.y, _e155.z), vec3<f32>(_e159.x, _e159.y, _e159.z));
        let _e173 = basis;
        let _e174 = modelPosition_1;
        position_1 = (_e173 * _e174);
        let _e176 = position_1;
        let _e177 = dpdx(_e176);
        let _e178 = position_1;
        let _e179 = dpdy(_e178);
        n = cross(_e177, _e179);
        let _e181 = n;
        let _e182 = n;
        let _e186 = n;
        n = (_e186 * inverseSqrt(max(dot(_e181, _e182), 0.00000000000000000001f)));
        let _e188 = n;
        let _e191 = unnamed._pad_to_fog_light[16i];
        let _e193 = position_1;
        if (dot(_e188, (_e191.xyz - _e193)) < 0f) {
            let _e197 = n;
            n = -(_e197);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i = 1i;
        loop {
            let _e199 = i;
            if (_e199 < 13i) {
                let _e201 = i;
                let _e205 = unnamed._pad_to_fog_light[_e201][3u];
                if (_e205 <= 0f) {
                    break;
                }
                let _e207 = i;
                let _e208 = i;
                let _e210 = i;
                let _e214 = unnamed._pad_to_fog_light[_e207];
                param_11 = _e214;
                let _e217 = unnamed._pad_to_fog_light[(_e208 + 1i)];
                param_12 = _e217.xyz;
                let _e221 = unnamed._pad_to_fog_light[(_e210 + 2i)];
                param_13 = _e221.xyz;
                let _e223 = position_1;
                param_14 = _e223;
                let _e224 = n;
                param_15 = _e224;
                let _e225 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_11), (&param_12), (&param_13), (&param_14), (&param_15));
                let _e226 = gi;
                gi = (_e226 + _e225);
                continue;
            } else {
                break;
            }
            continuing {
                let _e228 = i;
                i = (_e228 + 3i);
            }
        }
        let _e230 = sampledColor0_;
        let _e232 = gi;
        let _e236 = gi[3u];
        let _e240 = color0_;
        let _e242 = (_e240.xyz + ((_e230.xyz * _e232.xyz) / vec3(max(1f, _e236))));
        color0_[0u] = _e242.x;
        color0_[1u] = _e242.y;
        color0_[2u] = _e242.z;
    }
    let _e249 = color0_;
    base = _e249;
    if override_type_5_3 {
        let _e251 = color0_[3u];
        if (_e251 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_4 {
            let _e254 = color0_[3u];
            if (_e254 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_5 {
                let _e257 = color0_[3u];
                if (_e257 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e259 = color0_;
    base = _e259;
    phi_786_ = override_type_5_6;
    if override_type_5_6 {
        let _e261 = unnamed.worldLightParams;
        phi_786_ = any((_e261.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e266 = phi_786_;
    if _e266 {
        let _e269 = unnamed.worldLightParams[1u];
        wetness = clamp(_e269, 0f, 1f);
        let _e273 = unnamed.worldLightParams[2u];
        frost = clamp(_e273, 0f, 1f);
        let _e275 = base;
        luminance = dot(_e275.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e278 = wetness;
        let _e280 = base;
        let _e282 = (_e280.xyz * mix(1f, 0.82f, _e278));
        base[0u] = _e282.x;
        base[1u] = _e282.y;
        base[2u] = _e282.z;
        let _e289 = base;
        let _e291 = luminance;
        let _e293 = luminance;
        let _e295 = luminance;
        let _e297 = frost;
        let _e300 = mix(_e289.xyz, vec3<f32>((_e291 * 0.88f), (_e293 * 0.94f), _e295), vec3((_e297 * 0.55f)));
        base[0u] = _e300.x;
        base[1u] = _e300.y;
        base[2u] = _e300.z;
    }
    let _e309 = unnamed.materialFactors[0u];
    if (_e309 >= 0f) {
        let _e312 = unnamed.materialBaseColor;
        let _e313 = base;
        base = (_e313 * _e312);
    }
    let _e318 = unnamed.packed_indices[2i][3u];
    let _e320 = ((_e318 != 0u) && override_type_5_7);
    phi_860_ = _e320;
    if _e320 {
        let _e321 = textureDimensions(gtaoMap, 0i);
        phi_860_ = (vec2<i32>(_e321).x > 8i);
    }
    let _e326 = phi_860_;
    if _e326 {
        let _e327 = sampledColor0_;
        tint_1 = _e327.xyz;
        let _e329 = sampledColor0_;
        baked_1 = _e329.xyz;
        let _e331 = gl_FragCoord_1;
        let _e334 = textureLoad(gtaoMap, vec2<i32>(_e331.xy), 0i);
        let _e335 = tint_1;
        param_16 = _e335;
        let _e336 = baked_1;
        param_17 = _e336;
        param_18 = _e334.xy;
        let _e339 = gl_FragCoord_1[3u];
        param_19 = _e339;
        let _e340 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19));
        let _e341 = base;
        let _e343 = (_e341.xyz * _e340);
        base[0u] = _e343.x;
        base[1u] = _e343.y;
        base[2u] = _e343.z;
    }
    let _e350 = color0_;
    let _e353 = unnamed.emissionRadiance;
    let _e356 = base;
    let _e358 = (_e356.xyz + (_e350.xyz * _e353.xyz));
    base[0u] = _e358.x;
    base[1u] = _e358.y;
    base[2u] = _e358.z;
    let _e365 = wired_advanced_fog_enabled_u0028_();
    if _e365 {
        let _e366 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e366;
        let _e367 = base;
        let _e370 = unnamed.advancedFogColorDensity;
        let _e372 = fogAmount;
        let _e374 = mix(_e367.xyz, _e370.xyz, vec3(_e372));
        base[0u] = _e374.x;
        base[1u] = _e374.y;
        base[2u] = _e374.z;
    }
    if override_type_5_8 {
        let _e382 = base[3u];
        if (_e382 == 0f) {
            discard;
        }
    } else {
        if override_type_5_9 {
            let _e384 = base;
            let _e386 = base;
            if (dot(_e384.xyz, _e386.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e390 = base;
    out_color = _e390;
    let _e392 = color0_[3u];
    param_20 = _e392;
    let _e393 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_20));
    param_21 = _e393;
    let _e394 = base;
    param_22 = _e394;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_21), (&param_22));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
