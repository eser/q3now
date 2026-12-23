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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e67 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e67 + 0.5f));
    let _e72 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e74 = fogType;
    let _e77 = fogType;
    return (((_e72 > 0.5f) && (_e74 >= 1i)) && (_e77 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e67 = wired_advanced_fog_enabled_u0028_();
    if !(_e67) {
        return 0f;
    }
    let _e70 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e70, 0.000001f));
    let _e75 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e75 + 0.5f));
    let _e78 = fogType_1;
    if (_e78 == 1i) {
        let _e82 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e82 <= 0f) {
            return 0f;
        }
        let _e84 = viewDepth;
        let _e87 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e84 / _e87), 0f, 1f);
    }
    let _e92 = unnamed.advancedFogColorDensity[3u];
    let _e94 = viewDepth;
    opticalDepth = (max(_e92, 0f) * _e94);
    let _e96 = fogType_1;
    if (_e96 == 2i) {
        let _e98 = opticalDepth;
        return clamp((1f - exp(-(_e98))), 0f, 1f);
    }
    let _e103 = opticalDepth;
    let _e104 = opticalDepth;
    return clamp((1f - exp(-((_e103 * _e104)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e67 = (*rgb);
    let _e70 = unnamed.worldLightParams[0u];
    boosted = (_e67 * _e70);
    let _e73 = boosted[0u];
    let _e75 = boosted[1u];
    let _e77 = boosted[2u];
    peak = max(_e73, max(_e75, _e77));
    let _e80 = peak;
    if (_e80 > 1f) {
        let _e82 = peak;
        let _e83 = boosted;
        boosted = (_e83 / vec3(_e82));
    }
    let _e86 = boosted;
    return _e86;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e68 = (*c);
    (*c) = max(_e68, vec3<f32>(0f, 0f, 0f));
    let _e70 = (*c);
    cutoff = (_e70 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e72 = (*c);
    lo = (_e72 / vec3(12.92f));
    let _e75 = (*c);
    hi = pow(((_e75 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e80 = hi;
    let _e81 = lo;
    let _e82 = cutoff;
    return mix(_e80, _e81, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e82));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e70 = (*role);
    let _e72 = (*role);
    let _e77 = unnamed.packed_indices[(_e70 / 4u)][(_e72 % 4u)];
    let _e80 = (*role);
    let _e82 = (*role);
    let _e87 = unnamed.packed_indices[(_e80 / 4u)][(_e82 % 4u)];
    let _e92 = (*uv);
    let _e93 = textureSample(wired_bindless_images[(_e77 & 4095u)], wired_bindless_samplers[((_e87 >> bitcast<u32>(12i)) & 255u)], _e92);
    c_1 = _e93;
    let _e94 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e94))) == 0i) {
        let _e99 = c_1;
        param = _e99.xyz;
        let _e101 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e101.x;
        c_1[1u] = _e101.y;
        c_1[2u] = _e101.z;
    }
    let _e108 = (*slot);
    if (lightmap_slot == (_e108 + 1i)) {
        let _e111 = c_1;
        param_1 = _e111.xyz;
        let _e113 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e113.x;
        c_1[1u] = _e113.y;
        c_1[2u] = _e113.z;
    }
    let _e120 = c_1;
    return _e120;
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
    var screenUV: vec2<f32>;
    var sceneDepth: f32;
    var fragDepth: f32;
    var depthDiff: f32;
    var fadeFactor: f32;
    var phi_336_: bool;

    param_2 = 0u;
    let _e80 = frag_tex_coord0_1;
    param_3 = _e80;
    param_4 = 0i;
    let _e81 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e81;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e86 = sampledColor0_;
    let _e87 = frag_color;
    color0_ = (_e86 * _e87);
    let _e89 = color0_;
    base = _e89;
    if override_type_3_ {
        let _e91 = color0_[3u];
        if (_e91 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e94 = color0_[3u];
            if (_e94 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e97 = color0_[3u];
                if (_e97 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e99 = color0_;
    base = _e99;
    phi_336_ = override_type_3_3;
    if override_type_3_3 {
        let _e101 = unnamed.worldLightParams;
        phi_336_ = any((_e101.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e106 = phi_336_;
    if _e106 {
        let _e109 = unnamed.worldLightParams[1u];
        wetness = clamp(_e109, 0f, 1f);
        let _e113 = unnamed.worldLightParams[2u];
        frost = clamp(_e113, 0f, 1f);
        let _e115 = base;
        luminance = dot(_e115.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e118 = wetness;
        let _e120 = base;
        let _e122 = (_e120.xyz * mix(1f, 0.82f, _e118));
        base[0u] = _e122.x;
        base[1u] = _e122.y;
        base[2u] = _e122.z;
        let _e129 = base;
        let _e131 = luminance;
        let _e133 = luminance;
        let _e135 = luminance;
        let _e137 = frost;
        let _e140 = mix(_e129.xyz, vec3<f32>((_e131 * 0.88f), (_e133 * 0.94f), _e135), vec3((_e137 * 0.55f)));
        base[0u] = _e140.x;
        base[1u] = _e140.y;
        base[2u] = _e140.z;
    }
    let _e149 = unnamed.materialFactors[0u];
    if (_e149 >= 0f) {
        let _e152 = unnamed.materialBaseColor;
        let _e153 = base;
        base = (_e153 * _e152);
    }
    let _e155 = color0_;
    let _e158 = unnamed.emissionRadiance;
    let _e161 = base;
    let _e163 = (_e161.xyz + (_e155.xyz * _e158.xyz));
    base[0u] = _e163.x;
    base[1u] = _e163.y;
    base[2u] = _e163.z;
    let _e170 = wired_advanced_fog_enabled_u0028_();
    if _e170 {
        let _e171 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e171;
        let _e172 = base;
        let _e175 = unnamed.advancedFogColorDensity;
        let _e177 = fogAmount;
        let _e179 = mix(_e172.xyz, _e175.xyz, vec3(_e177));
        base[0u] = _e179.x;
        base[1u] = _e179.y;
        base[2u] = _e179.z;
    }
    if override_type_3_4 {
        let _e187 = base[3u];
        if (_e187 == 0f) {
            discard;
        }
    } else {
        if override_type_3_5 {
            let _e189 = base;
            let _e191 = base;
            if (dot(_e189.xyz, _e191.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e195 = gl_FragCoord_1;
    let _e200 = unnamed.packed_indices[1i][0u];
    let _e206 = unnamed.packed_indices[1i][0u];
    let _e211 = textureDimensions(wired_bindless_images[(_e200 & 4095u)], 0i);
    screenUV = (_e195.xy / vec2<f32>(vec2<i32>(_e211)));
    let _e218 = unnamed.packed_indices[1i][0u];
    let _e224 = unnamed.packed_indices[1i][0u];
    let _e229 = screenUV;
    let _e230 = textureSample(wired_bindless_images[(_e218 & 4095u)], wired_bindless_samplers[((_e224 >> bitcast<u32>(12i)) & 255u)], _e229);
    sceneDepth = _e230.x;
    let _e233 = gl_FragCoord_1[2u];
    fragDepth = _e233;
    let _e234 = fragDepth;
    let _e235 = sceneDepth;
    depthDiff = (_e234 - _e235);
    let _e238 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e238);
    let _e240 = fadeFactor;
    let _e242 = base[3u];
    base[3u] = (_e242 * _e240);
    let _e245 = fadeFactor;
    let _e246 = base;
    let _e248 = (_e246.xyz * _e245);
    base[0u] = _e248.x;
    base[1u] = _e248.y;
    base[2u] = _e248.z;
    let _e255 = base;
    out_color = _e255;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e5 = out_color;
    return _e5;
}
