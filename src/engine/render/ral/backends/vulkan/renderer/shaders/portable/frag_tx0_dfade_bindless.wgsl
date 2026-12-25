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
override override_type_5_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_5_1: bool = (alpha_test_func == 2i);
override override_type_5_2: bool = (alpha_test_func == 3i);
override override_type_5_3: bool = (lightmap_slot != 0i);
override override_type_5_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_5: bool = (discard_mode == 1i);
override override_type_5_6: bool = (discard_mode == 2i);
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
var<private> modelPosition_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e91 + 0.5f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e98 = fogType;
    let _e101 = fogType;
    return (((_e96 > 0.5f) && (_e98 >= 1i)) && (_e101 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e91 = wired_advanced_fog_enabled_u0028_();
    if !(_e91) {
        return 0f;
    }
    let _e94 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e94, 0.000001f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e99 + 0.5f));
    let _e102 = fogType_1;
    if (_e102 == 1i) {
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e106 <= 0f) {
            return 0f;
        }
        let _e108 = viewDepth;
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e108 / _e111), 0f, 1f);
    }
    let _e116 = unnamed.advancedFogColorDensity[3u];
    let _e118 = viewDepth;
    opticalDepth = (max(_e116, 0f) * _e118);
    let _e120 = fogType_1;
    if (_e120 == 2i) {
        let _e122 = opticalDepth;
        return clamp((1f - exp(-(_e122))), 0f, 1f);
    }
    let _e127 = opticalDepth;
    let _e128 = opticalDepth;
    return clamp((1f - exp(-((_e127 * _e128)))), 0f, 1f);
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

    let _e101 = (*hist)[1u];
    let _e102 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e101 * _e102) - 1f))));
    let _e109 = (*hist)[0u];
    raw = clamp(_e109, 0f, 1f);
    let _e111 = raw;
    let _e112 = raw;
    let _e116 = confidence;
    v = mix(1f, (_e111 * (0.35f + (0.65f * _e112))), _e116);
    let _e118 = (*tint);
    c = clamp(_e118, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e120 = c;
    let _e123 = v;
    let _e125 = c;
    let _e129 = v;
    let _e131 = c;
    let _e135 = v;
    bounce = (((((((((_e120 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e123) - (_e125 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e129) + (_e131 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e135);
    let _e137 = (*baked);
    light = dot(_e137, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e139 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e139)));
    let _e143 = weight;
    let _e145 = v;
    let _e147 = v;
    gain = (1f - (((0.72f * _e143) * _e145) * (1f - _e147)));
    let _e151 = gain;
    let _e152 = bounce;
    let _e153 = v;
    let _e156 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e152, vec3(_e153), vec3<f32>(1f, 1f, 1f)), vec3(_e156)) * _e151);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e96 = (*position);
    let _e97 = (*anchor);
    delta = (_e96 - _e97.xyz);
    let _e100 = (*axis);
    let _e101 = (*normal);
    facing = max(dot(_e100, _e101), 0f);
    let _e104 = facing;
    let _e105 = delta;
    let _e106 = delta;
    let _e109 = (*anchor)[3u];
    w = (_e104 / (1f + (dot(_e105, _e106) * _e109)));
    let _e113 = (*irradiance);
    let _e118 = w;
    let _e119 = w;
    return (vec4<f32>(_e113.x, _e113.y, _e113.z, 1f) * (_e118 * _e119));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e91 = (*rgb);
    let _e94 = unnamed.worldLightParams[0u];
    boosted = (_e91 * _e94);
    let _e97 = boosted[0u];
    let _e99 = boosted[1u];
    let _e101 = boosted[2u];
    peak = max(_e97, max(_e99, _e101));
    let _e104 = peak;
    if (_e104 > 1f) {
        let _e106 = peak;
        let _e107 = boosted;
        boosted = (_e107 / vec3(_e106));
    }
    let _e110 = boosted;
    return _e110;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e92 = (*c_1);
    (*c_1) = max(_e92, vec3<f32>(0f, 0f, 0f));
    let _e94 = (*c_1);
    cutoff = (_e94 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e96 = (*c_1);
    lo = (_e96 / vec3(12.92f));
    let _e99 = (*c_1);
    hi = pow(((_e99 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e104 = hi;
    let _e105 = lo;
    let _e106 = cutoff;
    return mix(_e104, _e105, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e106));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e104 = (*role);
    let _e106 = (*role);
    let _e111 = unnamed.packed_indices[(_e104 / 4u)][(_e106 % 4u)];
    let _e116 = (*uv);
    let _e117 = textureSample(wired_bindless_images[(_e101 & 4095u)], wired_bindless_samplers[((_e111 >> bitcast<u32>(12i)) & 255u)], _e116);
    c_2 = _e117;
    let _e118 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e118))) == 0i) {
        let _e123 = c_2;
        param = _e123.xyz;
        let _e125 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e125.x;
        c_2[1u] = _e125.y;
        c_2[2u] = _e125.z;
    }
    let _e132 = (*slot);
    if (lightmap_slot == (_e132 + 1i)) {
        let _e135 = c_2;
        param_1 = _e135.xyz;
        let _e137 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e137.x;
        c_2[1u] = _e137.y;
        c_2[2u] = _e137.z;
    }
    let _e144 = c_2;
    return _e144;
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: f32;
    var fogAmount: f32;
    var screenUV: vec2<f32>;
    var sceneDepth: f32;
    var fragDepth: f32;
    var depthDiff: f32;
    var fadeFactor: f32;
    var phi_604_: bool;
    var phi_678_: bool;

    let _e121 = frag_color0In_1;
    param_2 = _e121.xyz;
    let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e125 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e123.x, _e123.y, _e123.z, _e125);
    param_3 = 0u;
    let _e130 = frag_tex_coord0_1;
    param_4 = _e130;
    param_5 = 0i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e131;
    let _e132 = sampledColor0_;
    let _e133 = frag_color0_;
    color0_ = (_e132 * _e133);
    let _e137 = unnamed.emissionRadiance[3u];
    if (_e137 == 1f) {
        let _e141 = unnamed._pad_to_fog_light[13i];
        let _e142 = _e141.xyz;
        let _e145 = unnamed._pad_to_fog_light[14i];
        let _e146 = _e145.xyz;
        let _e149 = unnamed._pad_to_fog_light[15i];
        let _e150 = _e149.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e142.x, _e142.y, _e142.z), vec3<f32>(_e146.x, _e146.y, _e146.z), vec3<f32>(_e150.x, _e150.y, _e150.z));
        let _e164 = basis;
        let _e165 = modelPosition_1;
        position_1 = (_e164 * _e165);
        let _e167 = position_1;
        let _e168 = dpdx(_e167);
        let _e169 = position_1;
        let _e170 = dpdy(_e169);
        n = cross(_e168, _e170);
        let _e172 = n;
        let _e173 = n;
        let _e177 = n;
        n = (_e177 * inverseSqrt(max(dot(_e172, _e173), 0.00000000000000000001f)));
        let _e179 = n;
        let _e182 = unnamed._pad_to_fog_light[16i];
        let _e184 = position_1;
        if (dot(_e179, (_e182.xyz - _e184)) < 0f) {
            let _e188 = n;
            n = -(_e188);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i = 1i;
        loop {
            let _e190 = i;
            if (_e190 < 13i) {
                let _e192 = i;
                let _e196 = unnamed._pad_to_fog_light[_e192][3u];
                if (_e196 <= 0f) {
                    break;
                }
                let _e198 = i;
                let _e199 = i;
                let _e201 = i;
                let _e205 = unnamed._pad_to_fog_light[_e198];
                param_6 = _e205;
                let _e208 = unnamed._pad_to_fog_light[(_e199 + 1i)];
                param_7 = _e208.xyz;
                let _e212 = unnamed._pad_to_fog_light[(_e201 + 2i)];
                param_8 = _e212.xyz;
                let _e214 = position_1;
                param_9 = _e214;
                let _e215 = n;
                param_10 = _e215;
                let _e216 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_6), (&param_7), (&param_8), (&param_9), (&param_10));
                let _e217 = gi;
                gi = (_e217 + _e216);
                continue;
            } else {
                break;
            }
            continuing {
                let _e219 = i;
                i = (_e219 + 3i);
            }
        }
        let _e221 = sampledColor0_;
        let _e223 = gi;
        let _e227 = gi[3u];
        let _e231 = color0_;
        let _e233 = (_e231.xyz + ((_e221.xyz * _e223.xyz) / vec3(max(1f, _e227))));
        color0_[0u] = _e233.x;
        color0_[1u] = _e233.y;
        color0_[2u] = _e233.z;
    }
    let _e240 = color0_;
    base = _e240;
    if override_type_5_ {
        let _e242 = color0_[3u];
        if (_e242 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_1 {
            let _e245 = color0_[3u];
            if (_e245 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_2 {
                let _e248 = color0_[3u];
                if (_e248 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e250 = color0_;
    base = _e250;
    phi_604_ = override_type_5_3;
    if override_type_5_3 {
        let _e252 = unnamed.worldLightParams;
        phi_604_ = any((_e252.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e257 = phi_604_;
    if _e257 {
        let _e260 = unnamed.worldLightParams[1u];
        wetness = clamp(_e260, 0f, 1f);
        let _e264 = unnamed.worldLightParams[2u];
        frost = clamp(_e264, 0f, 1f);
        let _e266 = base;
        luminance = dot(_e266.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e269 = wetness;
        let _e271 = base;
        let _e273 = (_e271.xyz * mix(1f, 0.82f, _e269));
        base[0u] = _e273.x;
        base[1u] = _e273.y;
        base[2u] = _e273.z;
        let _e280 = base;
        let _e282 = luminance;
        let _e284 = luminance;
        let _e286 = luminance;
        let _e288 = frost;
        let _e291 = mix(_e280.xyz, vec3<f32>((_e282 * 0.88f), (_e284 * 0.94f), _e286), vec3((_e288 * 0.55f)));
        base[0u] = _e291.x;
        base[1u] = _e291.y;
        base[2u] = _e291.z;
    }
    let _e300 = unnamed.materialFactors[0u];
    if (_e300 >= 0f) {
        let _e303 = unnamed.materialBaseColor;
        let _e304 = base;
        base = (_e304 * _e303);
    }
    let _e309 = unnamed.packed_indices[2i][3u];
    let _e311 = ((_e309 != 0u) && override_type_5_4);
    phi_678_ = _e311;
    if _e311 {
        let _e312 = textureDimensions(gtaoMap, 0i);
        phi_678_ = (vec2<i32>(_e312).x > 8i);
    }
    let _e317 = phi_678_;
    if _e317 {
        let _e318 = sampledColor0_;
        tint_1 = _e318.xyz;
        let _e320 = sampledColor0_;
        baked_1 = _e320.xyz;
        let _e322 = gl_FragCoord_1;
        let _e325 = textureLoad(gtaoMap, vec2<i32>(_e322.xy), 0i);
        let _e326 = tint_1;
        param_11 = _e326;
        let _e327 = baked_1;
        param_12 = _e327;
        param_13 = _e325.xy;
        let _e330 = gl_FragCoord_1[3u];
        param_14 = _e330;
        let _e331 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_11), (&param_12), (&param_13), (&param_14));
        let _e332 = base;
        let _e334 = (_e332.xyz * _e331);
        base[0u] = _e334.x;
        base[1u] = _e334.y;
        base[2u] = _e334.z;
    }
    let _e341 = color0_;
    let _e344 = unnamed.emissionRadiance;
    let _e347 = base;
    let _e349 = (_e347.xyz + (_e341.xyz * _e344.xyz));
    base[0u] = _e349.x;
    base[1u] = _e349.y;
    base[2u] = _e349.z;
    let _e356 = wired_advanced_fog_enabled_u0028_();
    if _e356 {
        let _e357 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e357;
        let _e358 = base;
        let _e361 = unnamed.advancedFogColorDensity;
        let _e363 = fogAmount;
        let _e365 = mix(_e358.xyz, _e361.xyz, vec3(_e363));
        base[0u] = _e365.x;
        base[1u] = _e365.y;
        base[2u] = _e365.z;
    }
    if override_type_5_5 {
        let _e373 = base[3u];
        if (_e373 == 0f) {
            discard;
        }
    } else {
        if override_type_5_6 {
            let _e375 = base;
            let _e377 = base;
            if (dot(_e375.xyz, _e377.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e381 = gl_FragCoord_1;
    let _e386 = unnamed.packed_indices[1i][0u];
    let _e392 = unnamed.packed_indices[1i][0u];
    let _e397 = textureDimensions(wired_bindless_images[(_e386 & 4095u)], 0i);
    screenUV = (_e381.xy / vec2<f32>(vec2<i32>(_e397)));
    let _e404 = unnamed.packed_indices[1i][0u];
    let _e410 = unnamed.packed_indices[1i][0u];
    let _e415 = screenUV;
    let _e416 = textureSample(wired_bindless_images[(_e404 & 4095u)], wired_bindless_samplers[((_e410 >> bitcast<u32>(12i)) & 255u)], _e415);
    sceneDepth = _e416.x;
    let _e419 = gl_FragCoord_1[2u];
    fragDepth = _e419;
    let _e420 = fragDepth;
    let _e421 = sceneDepth;
    depthDiff = (_e420 - _e421);
    let _e424 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e424);
    let _e426 = fadeFactor;
    let _e428 = base[3u];
    base[3u] = (_e428 * _e426);
    let _e431 = fadeFactor;
    let _e432 = base;
    let _e434 = (_e432.xyz * _e431);
    base[0u] = _e434.x;
    base[1u] = _e434.y;
    base[2u] = _e434.z;
    let _e441 = base;
    out_color = _e441;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    main_1();
    let _e9 = out_color;
    return _e9;
}
