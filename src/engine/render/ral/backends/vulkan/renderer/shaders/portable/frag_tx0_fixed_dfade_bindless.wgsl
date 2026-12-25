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

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e98 = (*hist)[1u];
    let _e99 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e98 * _e99) - 1f))));
    let _e106 = (*hist)[0u];
    raw = clamp(_e106, 0f, 1f);
    let _e108 = raw;
    let _e109 = raw;
    let _e113 = confidence;
    v = mix(1f, (_e108 * (0.35f + (0.65f * _e109))), _e113);
    let _e115 = (*tint);
    c = clamp(_e115, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e117 = c;
    let _e120 = v;
    let _e122 = c;
    let _e126 = v;
    let _e128 = c;
    let _e132 = v;
    bounce = (((((((((_e117 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e120) - (_e122 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e126) + (_e128 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e132);
    let _e134 = (*baked);
    light = dot(_e134, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e136 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e136)));
    let _e140 = weight;
    let _e142 = v;
    let _e144 = v;
    gain = (1f - (((0.72f * _e140) * _e142) * (1f - _e144)));
    let _e148 = gain;
    let _e149 = bounce;
    let _e150 = v;
    let _e153 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e149, vec3(_e150), vec3<f32>(1f, 1f, 1f)), vec3(_e153)) * _e148);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e88 = (*rgb);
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
    var param: vec3<f32>;
    var param_1: vec3<f32>;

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
        param = _e120.xyz;
        let _e122 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e122.x;
        c_2[1u] = _e122.y;
        c_2[2u] = _e122.z;
    }
    let _e129 = (*slot);
    if (lightmap_slot == (_e129 + 1i)) {
        let _e132 = c_2;
        param_1 = _e132.xyz;
        let _e134 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e134.x;
        c_2[1u] = _e134.y;
        c_2[2u] = _e134.z;
    }
    let _e141 = c_2;
    return _e141;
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
    var phi_434_: bool;
    var phi_509_: bool;

    param_2 = 0u;
    let _e107 = frag_tex_coord0_1;
    param_3 = _e107;
    param_4 = 0i;
    let _e108 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e108;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e113 = sampledColor0_;
    let _e114 = frag_color;
    color0_ = (_e113 * _e114);
    let _e116 = color0_;
    base = _e116;
    if override_type_3_ {
        let _e118 = color0_[3u];
        if (_e118 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e121 = color0_[3u];
            if (_e121 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e124 = color0_[3u];
                if (_e124 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e126 = color0_;
    base = _e126;
    phi_434_ = override_type_3_3;
    if override_type_3_3 {
        let _e128 = unnamed.worldLightParams;
        phi_434_ = any((_e128.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e133 = phi_434_;
    if _e133 {
        let _e136 = unnamed.worldLightParams[1u];
        wetness = clamp(_e136, 0f, 1f);
        let _e140 = unnamed.worldLightParams[2u];
        frost = clamp(_e140, 0f, 1f);
        let _e142 = base;
        luminance = dot(_e142.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e145 = wetness;
        let _e147 = base;
        let _e149 = (_e147.xyz * mix(1f, 0.82f, _e145));
        base[0u] = _e149.x;
        base[1u] = _e149.y;
        base[2u] = _e149.z;
        let _e156 = base;
        let _e158 = luminance;
        let _e160 = luminance;
        let _e162 = luminance;
        let _e164 = frost;
        let _e167 = mix(_e156.xyz, vec3<f32>((_e158 * 0.88f), (_e160 * 0.94f), _e162), vec3((_e164 * 0.55f)));
        base[0u] = _e167.x;
        base[1u] = _e167.y;
        base[2u] = _e167.z;
    }
    let _e176 = unnamed.materialFactors[0u];
    if (_e176 >= 0f) {
        let _e179 = unnamed.materialBaseColor;
        let _e180 = base;
        base = (_e180 * _e179);
    }
    let _e185 = unnamed.packed_indices[2i][3u];
    let _e187 = ((_e185 != 0u) && override_type_3_4);
    phi_509_ = _e187;
    if _e187 {
        let _e188 = textureDimensions(gtaoMap, 0i);
        phi_509_ = (vec2<i32>(_e188).x > 8i);
    }
    let _e193 = phi_509_;
    if _e193 {
        let _e194 = sampledColor0_;
        tint_1 = _e194.xyz;
        let _e196 = sampledColor0_;
        baked_1 = _e196.xyz;
        let _e198 = gl_FragCoord_1;
        let _e201 = textureLoad(gtaoMap, vec2<i32>(_e198.xy), 0i);
        let _e202 = tint_1;
        param_5 = _e202;
        let _e203 = baked_1;
        param_6 = _e203;
        param_7 = _e201.xy;
        let _e206 = gl_FragCoord_1[3u];
        param_8 = _e206;
        let _e207 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
        let _e208 = base;
        let _e210 = (_e208.xyz * _e207);
        base[0u] = _e210.x;
        base[1u] = _e210.y;
        base[2u] = _e210.z;
    }
    let _e217 = color0_;
    let _e220 = unnamed.emissionRadiance;
    let _e223 = base;
    let _e225 = (_e223.xyz + (_e217.xyz * _e220.xyz));
    base[0u] = _e225.x;
    base[1u] = _e225.y;
    base[2u] = _e225.z;
    let _e232 = wired_advanced_fog_enabled_u0028_();
    if _e232 {
        let _e233 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e233;
        let _e234 = base;
        let _e237 = unnamed.advancedFogColorDensity;
        let _e239 = fogAmount;
        let _e241 = mix(_e234.xyz, _e237.xyz, vec3(_e239));
        base[0u] = _e241.x;
        base[1u] = _e241.y;
        base[2u] = _e241.z;
    }
    if override_type_3_5 {
        let _e249 = base[3u];
        if (_e249 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e251 = base;
            let _e253 = base;
            if (dot(_e251.xyz, _e253.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e257 = gl_FragCoord_1;
    let _e262 = unnamed.packed_indices[1i][0u];
    let _e268 = unnamed.packed_indices[1i][0u];
    let _e273 = textureDimensions(wired_bindless_images[(_e262 & 4095u)], 0i);
    screenUV = (_e257.xy / vec2<f32>(vec2<i32>(_e273)));
    let _e280 = unnamed.packed_indices[1i][0u];
    let _e286 = unnamed.packed_indices[1i][0u];
    let _e291 = screenUV;
    let _e292 = textureSample(wired_bindless_images[(_e280 & 4095u)], wired_bindless_samplers[((_e286 >> bitcast<u32>(12i)) & 255u)], _e291);
    sceneDepth = _e292.x;
    let _e295 = gl_FragCoord_1[2u];
    fragDepth = _e295;
    let _e296 = fragDepth;
    let _e297 = sceneDepth;
    depthDiff = (_e296 - _e297);
    let _e300 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e300);
    let _e302 = fadeFactor;
    let _e304 = base[3u];
    base[3u] = (_e304 * _e302);
    let _e307 = fadeFactor;
    let _e308 = base;
    let _e310 = (_e308.xyz * _e307);
    base[0u] = _e310.x;
    base[1u] = _e310.y;
    base[2u] = _e310.z;
    let _e317 = base;
    out_color = _e317;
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
