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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e75 = (*sceneColor)[0u];
    let _e77 = (*sceneColor)[1u];
    let _e79 = (*sceneColor)[2u];
    let _e84 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e75, max(_e77, _e79)), 0f, 1f), 0f, 0f, clamp(_e84, 0f, 1f));
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_6_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e77 = (*alpha);
        let _e80 = span;
        return clamp((abs((_e77 - alpha_test_value)) / _e80), 0f, 1f);
    } else {
        if override_type_6_1 {
            let _e83 = (*alpha);
            return clamp(((alpha_test_value - _e83) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_6_2 {
                let _e88 = (*alpha);
                return clamp(((_e88 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e75 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e75 + 0.5f));
    let _e80 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e82 = fogType;
    let _e85 = fogType;
    return (((_e80 > 0.5f) && (_e82 >= 1i)) && (_e85 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e75 = wired_advanced_fog_enabled_u0028_();
    if !(_e75) {
        return 0f;
    }
    let _e78 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e78, 0.000001f));
    let _e83 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e83 + 0.5f));
    let _e86 = fogType_1;
    if (_e86 == 1i) {
        let _e90 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e90 <= 0f) {
            return 0f;
        }
        let _e92 = viewDepth;
        let _e95 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e92 / _e95), 0f, 1f);
    }
    let _e100 = unnamed.advancedFogColorDensity[3u];
    let _e102 = viewDepth;
    opticalDepth = (max(_e100, 0f) * _e102);
    let _e104 = fogType_1;
    if (_e104 == 2i) {
        let _e106 = opticalDepth;
        return clamp((1f - exp(-(_e106))), 0f, 1f);
    }
    let _e111 = opticalDepth;
    let _e112 = opticalDepth;
    return clamp((1f - exp(-((_e111 * _e112)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e75 = (*rgb);
    let _e78 = unnamed.worldLightParams[0u];
    boosted = (_e75 * _e78);
    let _e81 = boosted[0u];
    let _e83 = boosted[1u];
    let _e85 = boosted[2u];
    peak = max(_e81, max(_e83, _e85));
    let _e88 = peak;
    if (_e88 > 1f) {
        let _e90 = peak;
        let _e91 = boosted;
        boosted = (_e91 / vec3(_e90));
    }
    let _e94 = boosted;
    return _e94;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e76 = (*c);
    (*c) = max(_e76, vec3<f32>(0f, 0f, 0f));
    let _e78 = (*c);
    cutoff = (_e78 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e80 = (*c);
    lo = (_e80 / vec3(12.92f));
    let _e83 = (*c);
    hi = pow(((_e83 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e88 = hi;
    let _e89 = lo;
    let _e90 = cutoff;
    return mix(_e88, _e89, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e90));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e78 = (*role);
    let _e80 = (*role);
    let _e85 = unnamed.packed_indices[(_e78 / 4u)][(_e80 % 4u)];
    let _e88 = (*role);
    let _e90 = (*role);
    let _e95 = unnamed.packed_indices[(_e88 / 4u)][(_e90 % 4u)];
    let _e100 = (*uv);
    let _e101 = textureSample(wired_bindless_images[(_e85 & 4095u)], wired_bindless_samplers[((_e95 >> bitcast<u32>(12i)) & 255u)], _e100);
    c_1 = _e101;
    let _e102 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e102))) == 0i) {
        let _e107 = c_1;
        param = _e107.xyz;
        let _e109 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e109.x;
        c_1[1u] = _e109.y;
        c_1[2u] = _e109.z;
    }
    let _e116 = (*slot);
    if (lightmap_slot == (_e116 + 1i)) {
        let _e119 = c_1;
        param_1 = _e119.xyz;
        let _e121 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e121.x;
        c_1[1u] = _e121.y;
        c_1[2u] = _e121.z;
    }
    let _e128 = c_1;
    return _e128;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_2: u32;
    var param_3: vec2<f32>;
    var param_4: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_5: f32;
    var param_6: f32;
    var param_7: vec4<f32>;
    var phi_401_: bool;

    param_2 = 0u;
    let _e86 = frag_tex_coord0_1;
    param_3 = _e86;
    param_4 = 0i;
    let _e87 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e87;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e92 = sampledColor0_;
    let _e93 = frag_color;
    color0_ = (_e92 * _e93);
    let _e95 = color0_;
    base = _e95;
    if override_type_6_3 {
        let _e97 = color0_[3u];
        if (_e97 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e100 = color0_[3u];
            if (_e100 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e103 = color0_[3u];
                if (_e103 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e105 = color0_;
    base = _e105;
    phi_401_ = override_type_6_6;
    if override_type_6_6 {
        let _e107 = unnamed.worldLightParams;
        phi_401_ = any((_e107.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e112 = phi_401_;
    if _e112 {
        let _e115 = unnamed.worldLightParams[1u];
        wetness = clamp(_e115, 0f, 1f);
        let _e119 = unnamed.worldLightParams[2u];
        frost = clamp(_e119, 0f, 1f);
        let _e121 = base;
        luminance = dot(_e121.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e124 = wetness;
        let _e126 = base;
        let _e128 = (_e126.xyz * mix(1f, 0.82f, _e124));
        base[0u] = _e128.x;
        base[1u] = _e128.y;
        base[2u] = _e128.z;
        let _e135 = base;
        let _e137 = luminance;
        let _e139 = luminance;
        let _e141 = luminance;
        let _e143 = frost;
        let _e146 = mix(_e135.xyz, vec3<f32>((_e137 * 0.88f), (_e139 * 0.94f), _e141), vec3((_e143 * 0.55f)));
        base[0u] = _e146.x;
        base[1u] = _e146.y;
        base[2u] = _e146.z;
    }
    let _e155 = unnamed.materialFactors[0u];
    if (_e155 >= 0f) {
        let _e158 = unnamed.materialBaseColor;
        let _e159 = base;
        base = (_e159 * _e158);
    }
    let _e161 = color0_;
    let _e164 = unnamed.emissionRadiance;
    let _e167 = base;
    let _e169 = (_e167.xyz + (_e161.xyz * _e164.xyz));
    base[0u] = _e169.x;
    base[1u] = _e169.y;
    base[2u] = _e169.z;
    let _e176 = wired_advanced_fog_enabled_u0028_();
    if _e176 {
        let _e177 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e177;
        let _e178 = base;
        let _e181 = unnamed.advancedFogColorDensity;
        let _e183 = fogAmount;
        let _e185 = mix(_e178.xyz, _e181.xyz, vec3(_e183));
        base[0u] = _e185.x;
        base[1u] = _e185.y;
        base[2u] = _e185.z;
    }
    if override_type_6_7 {
        let _e193 = base[3u];
        if (_e193 == 0f) {
            discard;
        }
    } else {
        if override_type_6_8 {
            let _e195 = base;
            let _e197 = base;
            if (dot(_e195.xyz, _e197.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e201 = base;
    out_color = _e201;
    let _e203 = color0_[3u];
    param_5 = _e203;
    let _e204 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_5));
    param_6 = _e204;
    let _e205 = base;
    param_7 = _e205;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_6), (&param_7));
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
