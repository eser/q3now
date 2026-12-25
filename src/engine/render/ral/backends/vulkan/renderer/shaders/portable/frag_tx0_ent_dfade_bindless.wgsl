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
    var phi_428_: bool;
    var phi_503_: bool;

    param_2 = 0u;
    let _e104 = frag_tex_coord0_1;
    param_3 = _e104;
    param_4 = 0i;
    let _e105 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e105;
    let _e106 = sampledColor0_;
    let _e108 = unnamed.ent_color0_;
    color0_ = (_e106 * _e108);
    let _e110 = color0_;
    base = _e110;
    if override_type_3_ {
        let _e112 = color0_[3u];
        if (_e112 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e115 = color0_[3u];
            if (_e115 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e118 = color0_[3u];
                if (_e118 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e120 = color0_;
    base = _e120;
    phi_428_ = override_type_3_3;
    if override_type_3_3 {
        let _e122 = unnamed.worldLightParams;
        phi_428_ = any((_e122.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e127 = phi_428_;
    if _e127 {
        let _e130 = unnamed.worldLightParams[1u];
        wetness = clamp(_e130, 0f, 1f);
        let _e134 = unnamed.worldLightParams[2u];
        frost = clamp(_e134, 0f, 1f);
        let _e136 = base;
        luminance = dot(_e136.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e139 = wetness;
        let _e141 = base;
        let _e143 = (_e141.xyz * mix(1f, 0.82f, _e139));
        base[0u] = _e143.x;
        base[1u] = _e143.y;
        base[2u] = _e143.z;
        let _e150 = base;
        let _e152 = luminance;
        let _e154 = luminance;
        let _e156 = luminance;
        let _e158 = frost;
        let _e161 = mix(_e150.xyz, vec3<f32>((_e152 * 0.88f), (_e154 * 0.94f), _e156), vec3((_e158 * 0.55f)));
        base[0u] = _e161.x;
        base[1u] = _e161.y;
        base[2u] = _e161.z;
    }
    let _e170 = unnamed.materialFactors[0u];
    if (_e170 >= 0f) {
        let _e173 = unnamed.materialBaseColor;
        let _e174 = base;
        base = (_e174 * _e173);
    }
    let _e179 = unnamed.packed_indices[2i][3u];
    let _e181 = ((_e179 != 0u) && override_type_3_4);
    phi_503_ = _e181;
    if _e181 {
        let _e182 = textureDimensions(gtaoMap, 0i);
        phi_503_ = (vec2<i32>(_e182).x > 8i);
    }
    let _e187 = phi_503_;
    if _e187 {
        let _e188 = sampledColor0_;
        tint_1 = _e188.xyz;
        let _e190 = sampledColor0_;
        baked_1 = _e190.xyz;
        let _e192 = gl_FragCoord_1;
        let _e195 = textureLoad(gtaoMap, vec2<i32>(_e192.xy), 0i);
        let _e196 = tint_1;
        param_5 = _e196;
        let _e197 = baked_1;
        param_6 = _e197;
        param_7 = _e195.xy;
        let _e200 = gl_FragCoord_1[3u];
        param_8 = _e200;
        let _e201 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
        let _e202 = base;
        let _e204 = (_e202.xyz * _e201);
        base[0u] = _e204.x;
        base[1u] = _e204.y;
        base[2u] = _e204.z;
    }
    let _e211 = color0_;
    let _e214 = unnamed.emissionRadiance;
    let _e217 = base;
    let _e219 = (_e217.xyz + (_e211.xyz * _e214.xyz));
    base[0u] = _e219.x;
    base[1u] = _e219.y;
    base[2u] = _e219.z;
    let _e226 = wired_advanced_fog_enabled_u0028_();
    if _e226 {
        let _e227 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e227;
        let _e228 = base;
        let _e231 = unnamed.advancedFogColorDensity;
        let _e233 = fogAmount;
        let _e235 = mix(_e228.xyz, _e231.xyz, vec3(_e233));
        base[0u] = _e235.x;
        base[1u] = _e235.y;
        base[2u] = _e235.z;
    }
    if override_type_3_5 {
        let _e243 = base[3u];
        if (_e243 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e245 = base;
            let _e247 = base;
            if (dot(_e245.xyz, _e247.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e251 = gl_FragCoord_1;
    let _e256 = unnamed.packed_indices[1i][0u];
    let _e262 = unnamed.packed_indices[1i][0u];
    let _e267 = textureDimensions(wired_bindless_images[(_e256 & 4095u)], 0i);
    screenUV = (_e251.xy / vec2<f32>(vec2<i32>(_e267)));
    let _e274 = unnamed.packed_indices[1i][0u];
    let _e280 = unnamed.packed_indices[1i][0u];
    let _e285 = screenUV;
    let _e286 = textureSample(wired_bindless_images[(_e274 & 4095u)], wired_bindless_samplers[((_e280 >> bitcast<u32>(12i)) & 255u)], _e285);
    sceneDepth = _e286.x;
    let _e289 = gl_FragCoord_1[2u];
    fragDepth = _e289;
    let _e290 = fragDepth;
    let _e291 = sceneDepth;
    depthDiff = (_e290 - _e291);
    let _e294 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e294);
    let _e296 = fadeFactor;
    let _e298 = base[3u];
    base[3u] = (_e298 * _e296);
    let _e301 = fadeFactor;
    let _e302 = base;
    let _e304 = (_e302.xyz * _e301);
    base[0u] = _e304.x;
    base[1u] = _e304.y;
    base[2u] = _e304.z;
    let _e311 = base;
    out_color = _e311;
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
