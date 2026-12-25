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
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_5: bool = (discard_mode == 1i);
override override_type_3_6: bool = (discard_mode == 2i);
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e86 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e86 + 0.5f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e93 = fogType;
    let _e96 = fogType;
    return (((_e91 > 0.5f) && (_e93 >= 1i)) && (_e96 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e86 = wired_advanced_fog_enabled_u0028_();
    if !(_e86) {
        return 0f;
    }
    let _e89 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e89, 0.000001f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e94 + 0.5f));
    let _e97 = fogType_1;
    if (_e97 == 1i) {
        let _e101 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e101 <= 0f) {
            return 0f;
        }
        let _e103 = viewDepth;
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e103 / _e106), 0f, 1f);
    }
    let _e111 = unnamed.advancedFogColorDensity[3u];
    let _e113 = viewDepth;
    opticalDepth = (max(_e111, 0f) * _e113);
    let _e115 = fogType_1;
    if (_e115 == 2i) {
        let _e117 = opticalDepth;
        return clamp((1f - exp(-(_e117))), 0f, 1f);
    }
    let _e122 = opticalDepth;
    let _e123 = opticalDepth;
    return clamp((1f - exp(-((_e122 * _e123)))), 0f, 1f);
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

    let _e96 = (*hist)[1u];
    let _e97 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e96 * _e97) - 1f))));
    let _e104 = (*hist)[0u];
    raw = clamp(_e104, 0f, 1f);
    let _e106 = raw;
    let _e107 = raw;
    let _e111 = confidence;
    v = mix(1f, (_e106 * (0.35f + (0.65f * _e107))), _e111);
    let _e113 = (*tint);
    c = clamp(_e113, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e115 = c;
    let _e118 = v;
    let _e120 = c;
    let _e124 = v;
    let _e126 = c;
    let _e130 = v;
    bounce = (((((((((_e115 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e118) - (_e120 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e124) + (_e126 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e130);
    let _e132 = (*baked);
    light = dot(_e132, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e134 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e134)));
    let _e138 = weight;
    let _e140 = v;
    let _e142 = v;
    gain = (1f - (((0.72f * _e138) * _e140) * (1f - _e142)));
    let _e146 = gain;
    let _e147 = bounce;
    let _e148 = v;
    let _e151 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e147, vec3(_e148), vec3<f32>(1f, 1f, 1f)), vec3(_e151)) * _e146);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e86 = (*rgb);
    let _e89 = unnamed.worldLightParams[0u];
    boosted = (_e86 * _e89);
    let _e92 = boosted[0u];
    let _e94 = boosted[1u];
    let _e96 = boosted[2u];
    peak = max(_e92, max(_e94, _e96));
    let _e99 = peak;
    if (_e99 > 1f) {
        let _e101 = peak;
        let _e102 = boosted;
        boosted = (_e102 / vec3(_e101));
    }
    let _e105 = boosted;
    return _e105;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e87 = (*c_1);
    (*c_1) = max(_e87, vec3<f32>(0f, 0f, 0f));
    let _e89 = (*c_1);
    cutoff = (_e89 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e91 = (*c_1);
    lo = (_e91 / vec3(12.92f));
    let _e94 = (*c_1);
    hi = pow(((_e94 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e99 = hi;
    let _e100 = lo;
    let _e101 = cutoff;
    return mix(_e99, _e100, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e101));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e89 = (*role);
    let _e91 = (*role);
    let _e96 = unnamed.packed_indices[(_e89 / 4u)][(_e91 % 4u)];
    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e111 = (*uv);
    let _e112 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e106 >> bitcast<u32>(12i)) & 255u)], _e111);
    c_2 = _e112;
    let _e113 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e113))) == 0i) {
        let _e118 = c_2;
        param = _e118.xyz;
        let _e120 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e120.x;
        c_2[1u] = _e120.y;
        c_2[2u] = _e120.z;
    }
    let _e127 = (*slot);
    if (lightmap_slot == (_e127 + 1i)) {
        let _e130 = c_2;
        param_1 = _e130.xyz;
        let _e132 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = c_2;
    return _e139;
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
    var screenUV: vec2<f32>;
    var sceneDepth: f32;
    var fragDepth: f32;
    var depthDiff: f32;
    var fadeFactor: f32;
    var phi_425_: bool;
    var phi_500_: bool;

    param_2 = 0u;
    let _e104 = frag_tex_coord0_1;
    param_3 = _e104;
    param_4 = 0i;
    let _e105 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e105;
    let _e106 = sampledColor0_;
    color0_ = _e106;
    let _e107 = color0_;
    base = _e107;
    if override_type_3_ {
        let _e109 = color0_[3u];
        if (_e109 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e112 = color0_[3u];
            if (_e112 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e115 = color0_[3u];
                if (_e115 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e117 = color0_;
    base = _e117;
    phi_425_ = override_type_3_3;
    if override_type_3_3 {
        let _e119 = unnamed.worldLightParams;
        phi_425_ = any((_e119.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e124 = phi_425_;
    if _e124 {
        let _e127 = unnamed.worldLightParams[1u];
        wetness = clamp(_e127, 0f, 1f);
        let _e131 = unnamed.worldLightParams[2u];
        frost = clamp(_e131, 0f, 1f);
        let _e133 = base;
        luminance = dot(_e133.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e136 = wetness;
        let _e138 = base;
        let _e140 = (_e138.xyz * mix(1f, 0.82f, _e136));
        base[0u] = _e140.x;
        base[1u] = _e140.y;
        base[2u] = _e140.z;
        let _e147 = base;
        let _e149 = luminance;
        let _e151 = luminance;
        let _e153 = luminance;
        let _e155 = frost;
        let _e158 = mix(_e147.xyz, vec3<f32>((_e149 * 0.88f), (_e151 * 0.94f), _e153), vec3((_e155 * 0.55f)));
        base[0u] = _e158.x;
        base[1u] = _e158.y;
        base[2u] = _e158.z;
    }
    let _e167 = unnamed.materialFactors[0u];
    if (_e167 >= 0f) {
        let _e170 = unnamed.materialBaseColor;
        let _e171 = base;
        base = (_e171 * _e170);
    }
    let _e176 = unnamed.packed_indices[2i][3u];
    let _e178 = ((_e176 != 0u) && override_type_3_4);
    phi_500_ = _e178;
    if _e178 {
        let _e179 = textureDimensions(gtaoMap, 0i);
        phi_500_ = (vec2<i32>(_e179).x > 8i);
    }
    let _e184 = phi_500_;
    if _e184 {
        let _e185 = sampledColor0_;
        tint_1 = _e185.xyz;
        let _e187 = sampledColor0_;
        baked_1 = _e187.xyz;
        let _e189 = gl_FragCoord_1;
        let _e192 = textureLoad(gtaoMap, vec2<i32>(_e189.xy), 0i);
        let _e193 = tint_1;
        param_5 = _e193;
        let _e194 = baked_1;
        param_6 = _e194;
        param_7 = _e192.xy;
        let _e197 = gl_FragCoord_1[3u];
        param_8 = _e197;
        let _e198 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
        let _e199 = base;
        let _e201 = (_e199.xyz * _e198);
        base[0u] = _e201.x;
        base[1u] = _e201.y;
        base[2u] = _e201.z;
    }
    let _e208 = color0_;
    let _e211 = unnamed.emissionRadiance;
    let _e214 = base;
    let _e216 = (_e214.xyz + (_e208.xyz * _e211.xyz));
    base[0u] = _e216.x;
    base[1u] = _e216.y;
    base[2u] = _e216.z;
    let _e223 = wired_advanced_fog_enabled_u0028_();
    if _e223 {
        let _e224 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e224;
        let _e225 = base;
        let _e228 = unnamed.advancedFogColorDensity;
        let _e230 = fogAmount;
        let _e232 = mix(_e225.xyz, _e228.xyz, vec3(_e230));
        base[0u] = _e232.x;
        base[1u] = _e232.y;
        base[2u] = _e232.z;
    }
    if override_type_3_5 {
        let _e240 = base[3u];
        if (_e240 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e242 = base;
            let _e244 = base;
            if (dot(_e242.xyz, _e244.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e248 = gl_FragCoord_1;
    let _e253 = unnamed.packed_indices[1i][0u];
    let _e259 = unnamed.packed_indices[1i][0u];
    let _e264 = textureDimensions(wired_bindless_images[(_e253 & 4095u)], 0i);
    screenUV = (_e248.xy / vec2<f32>(vec2<i32>(_e264)));
    let _e271 = unnamed.packed_indices[1i][0u];
    let _e277 = unnamed.packed_indices[1i][0u];
    let _e282 = screenUV;
    let _e283 = textureSample(wired_bindless_images[(_e271 & 4095u)], wired_bindless_samplers[((_e277 >> bitcast<u32>(12i)) & 255u)], _e282);
    sceneDepth = _e283.x;
    let _e286 = gl_FragCoord_1[2u];
    fragDepth = _e286;
    let _e287 = fragDepth;
    let _e288 = sceneDepth;
    depthDiff = (_e287 - _e288);
    let _e291 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e291);
    let _e293 = fadeFactor;
    let _e295 = base[3u];
    base[3u] = (_e295 * _e293);
    let _e298 = fadeFactor;
    let _e299 = base;
    let _e301 = (_e299.xyz * _e298);
    base[0u] = _e301.x;
    base[1u] = _e301.y;
    base[2u] = _e301.z;
    let _e308 = base;
    out_color = _e308;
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
