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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(0) override alpha_test_func: i32 = 0i;
override override_type_3_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_3_1: bool = (alpha_test_func == 2i);
override override_type_3_2: bool = (alpha_test_func == 3i);
override override_type_3_3: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_4: bool = (discard_mode == 1i);
override override_type_3_5: bool = (discard_mode == 2i);
@id(11) override depth_fade_scale: f32 = 2f;
@id(3) override alpha_to_coverage: i32 = 0i;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e66 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e66 + 0.5f));
    let _e71 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e73 = fogType;
    let _e76 = fogType;
    return (((_e71 > 0.5f) && (_e73 >= 1i)) && (_e76 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e66 = wired_advanced_fog_enabled_u0028_();
    if !(_e66) {
        return 0f;
    }
    let _e69 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e69, 0.000001f));
    let _e74 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e74 + 0.5f));
    let _e77 = fogType_1;
    if (_e77 == 1i) {
        let _e81 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e81 <= 0f) {
            return 0f;
        }
        let _e83 = viewDepth;
        let _e86 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e83 / _e86), 0f, 1f);
    }
    let _e91 = unnamed.advancedFogColorDensity[3u];
    let _e93 = viewDepth;
    opticalDepth = (max(_e91, 0f) * _e93);
    let _e95 = fogType_1;
    if (_e95 == 2i) {
        let _e97 = opticalDepth;
        return clamp((1f - exp(-(_e97))), 0f, 1f);
    }
    let _e102 = opticalDepth;
    let _e103 = opticalDepth;
    return clamp((1f - exp(-((_e102 * _e103)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e66 = (*rgb);
    let _e69 = unnamed.worldLightParams[0u];
    boosted = (_e66 * _e69);
    let _e72 = boosted[0u];
    let _e74 = boosted[1u];
    let _e76 = boosted[2u];
    peak = max(_e72, max(_e74, _e76));
    let _e79 = peak;
    if (_e79 > 1f) {
        let _e81 = peak;
        let _e82 = boosted;
        boosted = (_e82 / vec3(_e81));
    }
    let _e85 = boosted;
    return _e85;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e67 = (*c);
    (*c) = max(_e67, vec3<f32>(0f, 0f, 0f));
    let _e69 = (*c);
    cutoff = (_e69 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e71 = (*c);
    lo = (_e71 / vec3(12.92f));
    let _e74 = (*c);
    hi = pow(((_e74 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e79 = hi;
    let _e80 = lo;
    let _e81 = cutoff;
    return mix(_e79, _e80, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e81));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e69 = (*role);
    let _e71 = (*role);
    let _e76 = unnamed.packed_indices[(_e69 / 4u)][(_e71 % 4u)];
    let _e79 = (*role);
    let _e81 = (*role);
    let _e86 = unnamed.packed_indices[(_e79 / 4u)][(_e81 % 4u)];
    let _e91 = (*uv);
    let _e92 = textureSample(wired_bindless_images[(_e76 & 4095u)], wired_bindless_samplers[((_e86 >> bitcast<u32>(12i)) & 255u)], _e91);
    c_1 = _e92;
    let _e93 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e93))) == 0i) {
        let _e98 = c_1;
        param = _e98.xyz;
        let _e100 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e100.x;
        c_1[1u] = _e100.y;
        c_1[2u] = _e100.z;
    }
    let _e107 = (*slot);
    if (lightmap_slot == (_e107 + 1i)) {
        let _e110 = c_1;
        param_1 = _e110.xyz;
        let _e112 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e112.x;
        c_1[1u] = _e112.y;
        c_1[2u] = _e112.z;
    }
    let _e119 = c_1;
    return _e119;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_3: u32;
    var param_4: vec2<f32>;
    var param_5: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var screenUV: vec2<f32>;
    var sceneDepth: f32;
    var fragDepth: f32;
    var depthDiff: f32;
    var fadeFactor: f32;
    var phi_341_: bool;

    let _e80 = frag_color0In_1;
    param_2 = _e80.xyz;
    let _e82 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e84 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e82.x, _e82.y, _e82.z, _e84);
    param_3 = 0u;
    let _e89 = frag_tex_coord0_1;
    param_4 = _e89;
    param_5 = 0i;
    let _e90 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e90;
    let _e91 = sampledColor0_;
    let _e92 = frag_color0_;
    color0_ = (_e91 * _e92);
    let _e94 = color0_;
    base = _e94;
    if override_type_3_ {
        let _e96 = color0_[3u];
        if (_e96 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e99 = color0_[3u];
            if (_e99 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e102 = color0_[3u];
                if (_e102 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e104 = color0_;
    base = _e104;
    phi_341_ = override_type_3_3;
    if override_type_3_3 {
        let _e106 = unnamed.worldLightParams;
        phi_341_ = any((_e106.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e111 = phi_341_;
    if _e111 {
        let _e114 = unnamed.worldLightParams[1u];
        wetness = clamp(_e114, 0f, 1f);
        let _e118 = unnamed.worldLightParams[2u];
        frost = clamp(_e118, 0f, 1f);
        let _e120 = base;
        luminance = dot(_e120.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e123 = wetness;
        let _e125 = base;
        let _e127 = (_e125.xyz * mix(1f, 0.82f, _e123));
        base[0u] = _e127.x;
        base[1u] = _e127.y;
        base[2u] = _e127.z;
        let _e134 = base;
        let _e136 = luminance;
        let _e138 = luminance;
        let _e140 = luminance;
        let _e142 = frost;
        let _e145 = mix(_e134.xyz, vec3<f32>((_e136 * 0.88f), (_e138 * 0.94f), _e140), vec3((_e142 * 0.55f)));
        base[0u] = _e145.x;
        base[1u] = _e145.y;
        base[2u] = _e145.z;
    }
    let _e154 = unnamed.materialFactors[0u];
    if (_e154 >= 0f) {
        let _e157 = unnamed.materialBaseColor;
        let _e158 = base;
        base = (_e158 * _e157);
    }
    let _e160 = color0_;
    let _e163 = unnamed.emissionRadiance;
    let _e166 = base;
    let _e168 = (_e166.xyz + (_e160.xyz * _e163.xyz));
    base[0u] = _e168.x;
    base[1u] = _e168.y;
    base[2u] = _e168.z;
    let _e175 = wired_advanced_fog_enabled_u0028_();
    if _e175 {
        let _e176 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e176;
        let _e177 = base;
        let _e180 = unnamed.advancedFogColorDensity;
        let _e182 = fogAmount;
        let _e184 = mix(_e177.xyz, _e180.xyz, vec3(_e182));
        base[0u] = _e184.x;
        base[1u] = _e184.y;
        base[2u] = _e184.z;
    }
    if override_type_3_4 {
        let _e192 = base[3u];
        if (_e192 == 0f) {
            discard;
        }
    } else {
        if override_type_3_5 {
            let _e194 = base;
            let _e196 = base;
            if (dot(_e194.xyz, _e196.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e200 = gl_FragCoord_1;
    let _e205 = unnamed.packed_indices[1i][0u];
    let _e211 = unnamed.packed_indices[1i][0u];
    let _e216 = textureDimensions(wired_bindless_images[(_e205 & 4095u)], 0i);
    screenUV = (_e200.xy / vec2<f32>(vec2<i32>(_e216)));
    let _e223 = unnamed.packed_indices[1i][0u];
    let _e229 = unnamed.packed_indices[1i][0u];
    let _e234 = screenUV;
    let _e235 = textureSample(wired_bindless_images[(_e223 & 4095u)], wired_bindless_samplers[((_e229 >> bitcast<u32>(12i)) & 255u)], _e234);
    sceneDepth = _e235.x;
    let _e238 = gl_FragCoord_1[2u];
    fragDepth = _e238;
    let _e239 = fragDepth;
    let _e240 = sceneDepth;
    depthDiff = (_e239 - _e240);
    let _e243 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e243);
    let _e245 = fadeFactor;
    let _e247 = base[3u];
    base[3u] = (_e247 * _e245);
    let _e250 = fadeFactor;
    let _e251 = base;
    let _e253 = (_e251.xyz * _e250);
    base[0u] = _e253.x;
    base[1u] = _e253.y;
    base[2u] = _e253.z;
    let _e260 = base;
    out_color = _e260;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e7 = out_color;
    return _e7;
}
