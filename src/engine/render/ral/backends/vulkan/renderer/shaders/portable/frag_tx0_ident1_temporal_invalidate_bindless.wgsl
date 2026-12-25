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
override override_type_6_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_6_1: bool = (alpha_test_func == 2i);
override override_type_6_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_6_3: bool = (alpha_test_func == 1i);
override override_type_6_4: bool = (alpha_test_func == 2i);
override override_type_6_5: bool = (alpha_test_func == 3i);
override override_type_6_6: bool = (lightmap_slot != 0i);
override override_type_6_7: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_8: bool = (discard_mode == 1i);
override override_type_6_9: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e94 = (*sceneColor)[0u];
    let _e96 = (*sceneColor)[1u];
    let _e98 = (*sceneColor)[2u];
    let _e103 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e94, max(_e96, _e98)), 0f, 1f), 0f, 0f, clamp(_e103, 0f, 1f));
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_6_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e96 = (*alpha);
        let _e99 = span;
        return clamp((abs((_e96 - alpha_test_value)) / _e99), 0f, 1f);
    } else {
        if override_type_6_1 {
            let _e102 = (*alpha);
            return clamp(((alpha_test_value - _e102) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_6_2 {
                let _e107 = (*alpha);
                return clamp(((_e107 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e94 + 0.5f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e101 = fogType;
    let _e104 = fogType;
    return (((_e99 > 0.5f) && (_e101 >= 1i)) && (_e104 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e94 = wired_advanced_fog_enabled_u0028_();
    if !(_e94) {
        return 0f;
    }
    let _e97 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e97, 0.000001f));
    let _e102 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e102 + 0.5f));
    let _e105 = fogType_1;
    if (_e105 == 1i) {
        let _e109 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e109 <= 0f) {
            return 0f;
        }
        let _e111 = viewDepth;
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e111 / _e114), 0f, 1f);
    }
    let _e119 = unnamed.advancedFogColorDensity[3u];
    let _e121 = viewDepth;
    opticalDepth = (max(_e119, 0f) * _e121);
    let _e123 = fogType_1;
    if (_e123 == 2i) {
        let _e125 = opticalDepth;
        return clamp((1f - exp(-(_e125))), 0f, 1f);
    }
    let _e130 = opticalDepth;
    let _e131 = opticalDepth;
    return clamp((1f - exp(-((_e130 * _e131)))), 0f, 1f);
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

    let _e104 = (*hist)[1u];
    let _e105 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e104 * _e105) - 1f))));
    let _e112 = (*hist)[0u];
    raw = clamp(_e112, 0f, 1f);
    let _e114 = raw;
    let _e115 = raw;
    let _e119 = confidence;
    v = mix(1f, (_e114 * (0.35f + (0.65f * _e115))), _e119);
    let _e121 = (*tint);
    c = clamp(_e121, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e123 = c;
    let _e126 = v;
    let _e128 = c;
    let _e132 = v;
    let _e134 = c;
    let _e138 = v;
    bounce = (((((((((_e123 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e126) - (_e128 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e132) + (_e134 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e138);
    let _e140 = (*baked);
    light = dot(_e140, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e142 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e142)));
    let _e146 = weight;
    let _e148 = v;
    let _e150 = v;
    gain = (1f - (((0.72f * _e146) * _e148) * (1f - _e150)));
    let _e154 = gain;
    let _e155 = bounce;
    let _e156 = v;
    let _e159 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e155, vec3(_e156), vec3<f32>(1f, 1f, 1f)), vec3(_e159)) * _e154);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e94 = (*rgb);
    let _e97 = unnamed.worldLightParams[0u];
    boosted = (_e94 * _e97);
    let _e100 = boosted[0u];
    let _e102 = boosted[1u];
    let _e104 = boosted[2u];
    peak = max(_e100, max(_e102, _e104));
    let _e107 = peak;
    if (_e107 > 1f) {
        let _e109 = peak;
        let _e110 = boosted;
        boosted = (_e110 / vec3(_e109));
    }
    let _e113 = boosted;
    return _e113;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e95 = (*c_1);
    (*c_1) = max(_e95, vec3<f32>(0f, 0f, 0f));
    let _e97 = (*c_1);
    cutoff = (_e97 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e99 = (*c_1);
    lo = (_e99 / vec3(12.92f));
    let _e102 = (*c_1);
    hi = pow(((_e102 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e107 = hi;
    let _e108 = lo;
    let _e109 = cutoff;
    return mix(_e107, _e108, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e109));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e97 = (*role);
    let _e99 = (*role);
    let _e104 = unnamed.packed_indices[(_e97 / 4u)][(_e99 % 4u)];
    let _e107 = (*role);
    let _e109 = (*role);
    let _e114 = unnamed.packed_indices[(_e107 / 4u)][(_e109 % 4u)];
    let _e119 = (*uv);
    let _e120 = textureSample(wired_bindless_images[(_e104 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    c_2 = _e120;
    let _e121 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e121))) == 0i) {
        let _e126 = c_2;
        param = _e126.xyz;
        let _e128 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e128.x;
        c_2[1u] = _e128.y;
        c_2[2u] = _e128.z;
    }
    let _e135 = (*slot);
    if (lightmap_slot == (_e135 + 1i)) {
        let _e138 = c_2;
        param_1 = _e138.xyz;
        let _e140 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e140.x;
        c_2[1u] = _e140.y;
        c_2[2u] = _e140.z;
    }
    let _e147 = c_2;
    return _e147;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_2: u32;
    var param_3: vec2<f32>;
    var param_4: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;
    var param_7: vec2<f32>;
    var param_8: f32;
    var fogAmount: f32;
    var param_9: f32;
    var param_10: f32;
    var param_11: vec4<f32>;
    var phi_490_: bool;
    var phi_565_: bool;

    param_2 = 0u;
    let _e110 = frag_tex_coord0_1;
    param_3 = _e110;
    param_4 = 0i;
    let _e111 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e111;
    let _e112 = sampledColor0_;
    color0_ = _e112;
    let _e113 = color0_;
    base = _e113;
    if override_type_6_3 {
        let _e115 = color0_[3u];
        if (_e115 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e118 = color0_[3u];
            if (_e118 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e121 = color0_[3u];
                if (_e121 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e123 = color0_;
    base = _e123;
    phi_490_ = override_type_6_6;
    if override_type_6_6 {
        let _e125 = unnamed.worldLightParams;
        phi_490_ = any((_e125.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e130 = phi_490_;
    if _e130 {
        let _e133 = unnamed.worldLightParams[1u];
        wetness = clamp(_e133, 0f, 1f);
        let _e137 = unnamed.worldLightParams[2u];
        frost = clamp(_e137, 0f, 1f);
        let _e139 = base;
        luminance = dot(_e139.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e142 = wetness;
        let _e144 = base;
        let _e146 = (_e144.xyz * mix(1f, 0.82f, _e142));
        base[0u] = _e146.x;
        base[1u] = _e146.y;
        base[2u] = _e146.z;
        let _e153 = base;
        let _e155 = luminance;
        let _e157 = luminance;
        let _e159 = luminance;
        let _e161 = frost;
        let _e164 = mix(_e153.xyz, vec3<f32>((_e155 * 0.88f), (_e157 * 0.94f), _e159), vec3((_e161 * 0.55f)));
        base[0u] = _e164.x;
        base[1u] = _e164.y;
        base[2u] = _e164.z;
    }
    let _e173 = unnamed.materialFactors[0u];
    if (_e173 >= 0f) {
        let _e176 = unnamed.materialBaseColor;
        let _e177 = base;
        base = (_e177 * _e176);
    }
    let _e182 = unnamed.packed_indices[2i][3u];
    let _e184 = ((_e182 != 0u) && override_type_6_7);
    phi_565_ = _e184;
    if _e184 {
        let _e185 = textureDimensions(gtaoMap, 0i);
        phi_565_ = (vec2<i32>(_e185).x > 8i);
    }
    let _e190 = phi_565_;
    if _e190 {
        let _e191 = sampledColor0_;
        tint_1 = _e191.xyz;
        let _e193 = sampledColor0_;
        baked_1 = _e193.xyz;
        let _e195 = gl_FragCoord_1;
        let _e198 = textureLoad(gtaoMap, vec2<i32>(_e195.xy), 0i);
        let _e199 = tint_1;
        param_5 = _e199;
        let _e200 = baked_1;
        param_6 = _e200;
        param_7 = _e198.xy;
        let _e203 = gl_FragCoord_1[3u];
        param_8 = _e203;
        let _e204 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
        let _e205 = base;
        let _e207 = (_e205.xyz * _e204);
        base[0u] = _e207.x;
        base[1u] = _e207.y;
        base[2u] = _e207.z;
    }
    let _e214 = color0_;
    let _e217 = unnamed.emissionRadiance;
    let _e220 = base;
    let _e222 = (_e220.xyz + (_e214.xyz * _e217.xyz));
    base[0u] = _e222.x;
    base[1u] = _e222.y;
    base[2u] = _e222.z;
    let _e229 = wired_advanced_fog_enabled_u0028_();
    if _e229 {
        let _e230 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e230;
        let _e231 = base;
        let _e234 = unnamed.advancedFogColorDensity;
        let _e236 = fogAmount;
        let _e238 = mix(_e231.xyz, _e234.xyz, vec3(_e236));
        base[0u] = _e238.x;
        base[1u] = _e238.y;
        base[2u] = _e238.z;
    }
    if override_type_6_8 {
        let _e246 = base[3u];
        if (_e246 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e248 = base;
            let _e250 = base;
            if (dot(_e248.xyz, _e250.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e254 = base;
    out_color = _e254;
    let _e256 = color0_[3u];
    param_9 = _e256;
    let _e257 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_9));
    param_10 = _e257;
    let _e258 = base;
    param_11 = _e258;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_10), (&param_11));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e13 = out_temporal_velocity;
    let _e14 = out_temporal_validity;
    let _e15 = out_color;
    return FragmentOutput(_e13, _e14, _e15);
}
