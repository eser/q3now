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
@id(7) override discard_mode: i32 = 0i;
override override_type_6_7: bool = (discard_mode == 1i);
override override_type_6_8: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> modelPosition_1: vec3<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e78 = (*sceneColor)[0u];
    let _e80 = (*sceneColor)[1u];
    let _e82 = (*sceneColor)[2u];
    let _e87 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e78, max(_e80, _e82)), 0f, 1f), 0f, 0f, clamp(_e87, 0f, 1f));
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_6_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e80 = (*alpha);
        let _e83 = span;
        return clamp((abs((_e80 - alpha_test_value)) / _e83), 0f, 1f);
    } else {
        if override_type_6_1 {
            let _e86 = (*alpha);
            return clamp(((alpha_test_value - _e86) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_6_2 {
                let _e91 = (*alpha);
                return clamp(((_e91 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e78 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e78 + 0.5f));
    let _e83 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e85 = fogType;
    let _e88 = fogType;
    return (((_e83 > 0.5f) && (_e85 >= 1i)) && (_e88 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e78 = wired_advanced_fog_enabled_u0028_();
    if !(_e78) {
        return 0f;
    }
    let _e81 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e81, 0.000001f));
    let _e86 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e86 + 0.5f));
    let _e89 = fogType_1;
    if (_e89 == 1i) {
        let _e93 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e93 <= 0f) {
            return 0f;
        }
        let _e95 = viewDepth;
        let _e98 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e95 / _e98), 0f, 1f);
    }
    let _e103 = unnamed.advancedFogColorDensity[3u];
    let _e105 = viewDepth;
    opticalDepth = (max(_e103, 0f) * _e105);
    let _e107 = fogType_1;
    if (_e107 == 2i) {
        let _e109 = opticalDepth;
        return clamp((1f - exp(-(_e109))), 0f, 1f);
    }
    let _e114 = opticalDepth;
    let _e115 = opticalDepth;
    return clamp((1f - exp(-((_e114 * _e115)))), 0f, 1f);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e83 = (*position);
    let _e84 = (*anchor);
    delta = (_e83 - _e84.xyz);
    let _e87 = (*axis);
    let _e88 = (*normal);
    facing = max(dot(_e87, _e88), 0f);
    let _e91 = facing;
    let _e92 = delta;
    let _e93 = delta;
    let _e96 = (*anchor)[3u];
    w = (_e91 / (1f + (dot(_e92, _e93) * _e96)));
    let _e100 = (*irradiance);
    let _e105 = w;
    let _e106 = w;
    return (vec4<f32>(_e100.x, _e100.y, _e100.z, 1f) * (_e105 * _e106));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e78 = (*rgb);
    let _e81 = unnamed.worldLightParams[0u];
    boosted = (_e78 * _e81);
    let _e84 = boosted[0u];
    let _e86 = boosted[1u];
    let _e88 = boosted[2u];
    peak = max(_e84, max(_e86, _e88));
    let _e91 = peak;
    if (_e91 > 1f) {
        let _e93 = peak;
        let _e94 = boosted;
        boosted = (_e94 / vec3(_e93));
    }
    let _e97 = boosted;
    return _e97;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e79 = (*c);
    (*c) = max(_e79, vec3<f32>(0f, 0f, 0f));
    let _e81 = (*c);
    cutoff = (_e81 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e83 = (*c);
    lo = (_e83 / vec3(12.92f));
    let _e86 = (*c);
    hi = pow(((_e86 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e91 = hi;
    let _e92 = lo;
    let _e93 = cutoff;
    return mix(_e91, _e92, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e93));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e81 = (*role);
    let _e83 = (*role);
    let _e88 = unnamed.packed_indices[(_e81 / 4u)][(_e83 % 4u)];
    let _e91 = (*role);
    let _e93 = (*role);
    let _e98 = unnamed.packed_indices[(_e91 / 4u)][(_e93 % 4u)];
    let _e103 = (*uv);
    let _e104 = textureSample(wired_bindless_images[(_e88 & 4095u)], wired_bindless_samplers[((_e98 >> bitcast<u32>(12i)) & 255u)], _e103);
    c_1 = _e104;
    let _e105 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e105))) == 0i) {
        let _e110 = c_1;
        param = _e110.xyz;
        let _e112 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e112.x;
        c_1[1u] = _e112.y;
        c_1[2u] = _e112.z;
    }
    let _e119 = (*slot);
    if (lightmap_slot == (_e119 + 1i)) {
        let _e122 = c_1;
        param_1 = _e122.xyz;
        let _e124 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e124.x;
        c_1[1u] = _e124.y;
        c_1[2u] = _e124.z;
    }
    let _e131 = c_1;
    return _e131;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_3: u32;
    var param_4: vec2<f32>;
    var param_5: i32;
    var color0_: vec4<f32>;
    var basis: mat3x3<f32>;
    var position_1: vec3<f32>;
    var n: vec3<f32>;
    var gi: vec4<f32>;
    var i: i32;
    var param_6: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_11: f32;
    var param_12: f32;
    var param_13: vec4<f32>;
    var phi_570_: bool;

    let _e100 = frag_color0In_1;
    param_2 = _e100.xyz;
    let _e102 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e104 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e102.x, _e102.y, _e102.z, _e104);
    param_3 = 0u;
    let _e109 = frag_tex_coord0_1;
    param_4 = _e109;
    param_5 = 0i;
    let _e110 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e110;
    let _e111 = sampledColor0_;
    let _e112 = frag_color0_;
    color0_ = (_e111 * _e112);
    let _e116 = unnamed.emissionRadiance[3u];
    if (_e116 == 1f) {
        let _e120 = unnamed._pad_to_fog_light[13i];
        let _e121 = _e120.xyz;
        let _e124 = unnamed._pad_to_fog_light[14i];
        let _e125 = _e124.xyz;
        let _e128 = unnamed._pad_to_fog_light[15i];
        let _e129 = _e128.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e121.x, _e121.y, _e121.z), vec3<f32>(_e125.x, _e125.y, _e125.z), vec3<f32>(_e129.x, _e129.y, _e129.z));
        let _e143 = basis;
        let _e144 = modelPosition_1;
        position_1 = (_e143 * _e144);
        let _e146 = position_1;
        let _e147 = dpdx(_e146);
        let _e148 = position_1;
        let _e149 = dpdy(_e148);
        n = cross(_e147, _e149);
        let _e151 = n;
        let _e152 = n;
        let _e156 = n;
        n = (_e156 * inverseSqrt(max(dot(_e151, _e152), 0.00000000000000000001f)));
        let _e158 = n;
        let _e161 = unnamed._pad_to_fog_light[16i];
        let _e163 = position_1;
        if (dot(_e158, (_e161.xyz - _e163)) < 0f) {
            let _e167 = n;
            n = -(_e167);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i = 1i;
        loop {
            let _e169 = i;
            if (_e169 < 13i) {
                let _e171 = i;
                let _e175 = unnamed._pad_to_fog_light[_e171][3u];
                if (_e175 <= 0f) {
                    break;
                }
                let _e177 = i;
                let _e178 = i;
                let _e180 = i;
                let _e184 = unnamed._pad_to_fog_light[_e177];
                param_6 = _e184;
                let _e187 = unnamed._pad_to_fog_light[(_e178 + 1i)];
                param_7 = _e187.xyz;
                let _e191 = unnamed._pad_to_fog_light[(_e180 + 2i)];
                param_8 = _e191.xyz;
                let _e193 = position_1;
                param_9 = _e193;
                let _e194 = n;
                param_10 = _e194;
                let _e195 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_6), (&param_7), (&param_8), (&param_9), (&param_10));
                let _e196 = gi;
                gi = (_e196 + _e195);
                continue;
            } else {
                break;
            }
            continuing {
                let _e198 = i;
                i = (_e198 + 3i);
            }
        }
        let _e200 = sampledColor0_;
        let _e202 = gi;
        let _e206 = gi[3u];
        let _e210 = color0_;
        let _e212 = (_e210.xyz + ((_e200.xyz * _e202.xyz) / vec3(max(1f, _e206))));
        color0_[0u] = _e212.x;
        color0_[1u] = _e212.y;
        color0_[2u] = _e212.z;
    }
    let _e219 = color0_;
    base = _e219;
    if override_type_6_3 {
        let _e221 = color0_[3u];
        if (_e221 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e224 = color0_[3u];
            if (_e224 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e227 = color0_[3u];
                if (_e227 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e229 = color0_;
    base = _e229;
    phi_570_ = override_type_6_6;
    if override_type_6_6 {
        let _e231 = unnamed.worldLightParams;
        phi_570_ = any((_e231.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e236 = phi_570_;
    if _e236 {
        let _e239 = unnamed.worldLightParams[1u];
        wetness = clamp(_e239, 0f, 1f);
        let _e243 = unnamed.worldLightParams[2u];
        frost = clamp(_e243, 0f, 1f);
        let _e245 = base;
        luminance = dot(_e245.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e248 = wetness;
        let _e250 = base;
        let _e252 = (_e250.xyz * mix(1f, 0.82f, _e248));
        base[0u] = _e252.x;
        base[1u] = _e252.y;
        base[2u] = _e252.z;
        let _e259 = base;
        let _e261 = luminance;
        let _e263 = luminance;
        let _e265 = luminance;
        let _e267 = frost;
        let _e270 = mix(_e259.xyz, vec3<f32>((_e261 * 0.88f), (_e263 * 0.94f), _e265), vec3((_e267 * 0.55f)));
        base[0u] = _e270.x;
        base[1u] = _e270.y;
        base[2u] = _e270.z;
    }
    let _e279 = unnamed.materialFactors[0u];
    if (_e279 >= 0f) {
        let _e282 = unnamed.materialBaseColor;
        let _e283 = base;
        base = (_e283 * _e282);
    }
    let _e285 = color0_;
    let _e288 = unnamed.emissionRadiance;
    let _e291 = base;
    let _e293 = (_e291.xyz + (_e285.xyz * _e288.xyz));
    base[0u] = _e293.x;
    base[1u] = _e293.y;
    base[2u] = _e293.z;
    let _e300 = wired_advanced_fog_enabled_u0028_();
    if _e300 {
        let _e301 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e301;
        let _e302 = base;
        let _e305 = unnamed.advancedFogColorDensity;
        let _e307 = fogAmount;
        let _e309 = mix(_e302.xyz, _e305.xyz, vec3(_e307));
        base[0u] = _e309.x;
        base[1u] = _e309.y;
        base[2u] = _e309.z;
    }
    if override_type_6_7 {
        let _e317 = base[3u];
        if (_e317 == 0f) {
            discard;
        }
    } else {
        if override_type_6_8 {
            let _e319 = base;
            let _e321 = base;
            if (dot(_e319.xyz, _e321.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e325 = base;
    out_color = _e325;
    let _e327 = color0_[3u];
    param_11 = _e327;
    let _e328 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_11));
    param_12 = _e328;
    let _e329 = base;
    param_13 = _e329;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_12), (&param_13));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
