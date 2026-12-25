enable wgpu_binding_array;

struct UBO {
    eyePos: vec4<f32>,
    ent_color0_: vec4<f32>,
    ent_color1_: vec4<f32>,
    ent_color2_: vec4<f32>,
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
override override_type_3_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_3_1: bool = (alpha_test_func == 2i);
override override_type_3_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_3_3: bool = (alpha_test_func == 1i);
override override_type_3_4: bool = (alpha_test_func == 2i);
override override_type_3_5: bool = (alpha_test_func == 3i);
override override_type_3_6: bool = (lightmap_slot != 0i);
override override_type_3_7: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_8: bool = (discard_mode == 1i);
override override_type_3_9: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord0_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_90_: bool;

    let _e96 = (*value);
    let _e97 = (*value);
    let _e99 = all((_e96 == _e97));
    phi_90_ = _e99;
    if _e99 {
        let _e100 = (*value);
        phi_90_ = all((abs(_e100) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e105 = phi_90_;
    return _e105;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_75_: bool;

    let _e96 = (*value_1);
    let _e97 = (*value_1);
    let _e99 = all((_e96 == _e97));
    phi_75_ = _e99;
    if _e99 {
        let _e100 = (*value_1);
        phi_75_ = all((abs(_e100) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e105 = phi_75_;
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
    var phi_114_: bool;
    var phi_123_: bool;
    var phi_133_: bool;
    var phi_140_: bool;
    var phi_169_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e107 = temporalOutcome_1;
    let _e108 = (_e107 != 1u);
    phi_114_ = _e108;
    if !(_e108) {
        let _e110 = temporalCurrentClip_1;
        param = _e110;
        let _e111 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_114_ = !(_e111);
    }
    let _e114 = phi_114_;
    phi_123_ = _e114;
    if !(_e114) {
        let _e116 = temporalPreviousClip_1;
        param_1 = _e116;
        let _e117 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_123_ = !(_e117);
    }
    let _e120 = phi_123_;
    phi_133_ = _e120;
    if !(_e120) {
        let _e123 = temporalCurrentClip_1[3u];
        phi_133_ = (_e123 <= 0.000001f);
    }
    let _e126 = phi_133_;
    phi_140_ = _e126;
    if !(_e126) {
        let _e129 = temporalPreviousClip_1[3u];
        phi_140_ = (_e129 <= 0.000001f);
    }
    let _e132 = phi_140_;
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
    phi_169_ = _e147;
    if !(_e147) {
        let _e149 = previousNdc;
        param_3 = _e149;
        let _e150 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_169_ = !(_e150);
    }
    let _e153 = phi_169_;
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

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_3_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e100 = (*alpha);
        let _e103 = span;
        return clamp((abs((_e100 - alpha_test_value)) / _e103), 0f, 1f);
    } else {
        if override_type_3_1 {
            let _e106 = (*alpha);
            return clamp(((alpha_test_value - _e106) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_3_2 {
                let _e111 = (*alpha);
                return clamp(((_e111 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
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

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e108 = (*hist)[1u];
    let _e109 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e108 * _e109) - 1f))));
    let _e116 = (*hist)[0u];
    raw = clamp(_e116, 0f, 1f);
    let _e118 = raw;
    let _e119 = raw;
    let _e123 = confidence;
    v = mix(1f, (_e118 * (0.35f + (0.65f * _e119))), _e123);
    let _e125 = (*tint);
    c = clamp(_e125, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e127 = c;
    let _e130 = v;
    let _e132 = c;
    let _e136 = v;
    let _e138 = c;
    let _e142 = v;
    bounce = (((((((((_e127 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e130) - (_e132 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e136) + (_e138 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e142);
    let _e144 = (*baked);
    light = dot(_e144, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e146 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e146)));
    let _e150 = weight;
    let _e152 = v;
    let _e154 = v;
    gain = (1f - (((0.72f * _e150) * _e152) * (1f - _e154)));
    let _e158 = gain;
    let _e159 = bounce;
    let _e160 = v;
    let _e163 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e159, vec3(_e160), vec3<f32>(1f, 1f, 1f)), vec3(_e163)) * _e158);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e98 = (*rgb);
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
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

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
        param_5 = _e130.xyz;
        let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = (*slot);
    if (lightmap_slot == (_e139 + 1i)) {
        let _e142 = c_2;
        param_6 = _e142.xyz;
        let _e144 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e144.x;
        c_2[1u] = _e144.y;
        c_2[2u] = _e144.z;
    }
    let _e151 = c_2;
    return _e151;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_7: u32;
    var param_8: vec2<f32>;
    var param_9: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_10: vec3<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;
    var param_13: f32;
    var fogAmount: f32;
    var param_14: f32;
    var param_15: f32;
    var param_16: vec4<f32>;
    var phi_611_: bool;
    var phi_686_: bool;

    param_7 = 0u;
    let _e114 = frag_tex_coord0_1;
    param_8 = _e114;
    param_9 = 0i;
    let _e115 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e115;
    let _e116 = sampledColor0_;
    let _e118 = unnamed.ent_color0_;
    color0_ = (_e116 * _e118);
    let _e120 = color0_;
    base = _e120;
    if override_type_3_3 {
        let _e122 = color0_[3u];
        if (_e122 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e125 = color0_[3u];
            if (_e125 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_5 {
                let _e128 = color0_[3u];
                if (_e128 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e130 = color0_;
    base = _e130;
    phi_611_ = override_type_3_6;
    if override_type_3_6 {
        let _e132 = unnamed.worldLightParams;
        phi_611_ = any((_e132.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e137 = phi_611_;
    if _e137 {
        let _e140 = unnamed.worldLightParams[1u];
        wetness = clamp(_e140, 0f, 1f);
        let _e144 = unnamed.worldLightParams[2u];
        frost = clamp(_e144, 0f, 1f);
        let _e146 = base;
        luminance = dot(_e146.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e149 = wetness;
        let _e151 = base;
        let _e153 = (_e151.xyz * mix(1f, 0.82f, _e149));
        base[0u] = _e153.x;
        base[1u] = _e153.y;
        base[2u] = _e153.z;
        let _e160 = base;
        let _e162 = luminance;
        let _e164 = luminance;
        let _e166 = luminance;
        let _e168 = frost;
        let _e171 = mix(_e160.xyz, vec3<f32>((_e162 * 0.88f), (_e164 * 0.94f), _e166), vec3((_e168 * 0.55f)));
        base[0u] = _e171.x;
        base[1u] = _e171.y;
        base[2u] = _e171.z;
    }
    let _e180 = unnamed.materialFactors[0u];
    if (_e180 >= 0f) {
        let _e183 = unnamed.materialBaseColor;
        let _e184 = base;
        base = (_e184 * _e183);
    }
    let _e189 = unnamed.packed_indices[2i][3u];
    let _e191 = ((_e189 != 0u) && override_type_3_7);
    phi_686_ = _e191;
    if _e191 {
        let _e192 = textureDimensions(gtaoMap, 0i);
        phi_686_ = (vec2<i32>(_e192).x > 8i);
    }
    let _e197 = phi_686_;
    if _e197 {
        let _e198 = sampledColor0_;
        tint_1 = _e198.xyz;
        let _e200 = sampledColor0_;
        baked_1 = _e200.xyz;
        let _e202 = gl_FragCoord_1;
        let _e205 = textureLoad(gtaoMap, vec2<i32>(_e202.xy), 0i);
        let _e206 = tint_1;
        param_10 = _e206;
        let _e207 = baked_1;
        param_11 = _e207;
        param_12 = _e205.xy;
        let _e210 = gl_FragCoord_1[3u];
        param_13 = _e210;
        let _e211 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_10), (&param_11), (&param_12), (&param_13));
        let _e212 = base;
        let _e214 = (_e212.xyz * _e211);
        base[0u] = _e214.x;
        base[1u] = _e214.y;
        base[2u] = _e214.z;
    }
    let _e221 = color0_;
    let _e224 = unnamed.emissionRadiance;
    let _e227 = base;
    let _e229 = (_e227.xyz + (_e221.xyz * _e224.xyz));
    base[0u] = _e229.x;
    base[1u] = _e229.y;
    base[2u] = _e229.z;
    let _e236 = wired_advanced_fog_enabled_u0028_();
    if _e236 {
        let _e237 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e237;
        let _e238 = base;
        let _e241 = unnamed.advancedFogColorDensity;
        let _e243 = fogAmount;
        let _e245 = mix(_e238.xyz, _e241.xyz, vec3(_e243));
        base[0u] = _e245.x;
        base[1u] = _e245.y;
        base[2u] = _e245.z;
    }
    if override_type_3_8 {
        let _e253 = base[3u];
        if (_e253 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e255 = base;
            let _e257 = base;
            if (dot(_e255.xyz, _e257.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e261 = base;
    out_color = _e261;
    let _e263 = color0_[3u];
    param_14 = _e263;
    let _e264 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_14));
    param_15 = _e264;
    let _e265 = base;
    param_16 = _e265;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_15), (&param_16));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e13 = out_temporal_velocity;
    let _e14 = out_temporal_validity;
    let _e15 = out_color;
    return FragmentOutput(_e13, _e14, _e15);
}
