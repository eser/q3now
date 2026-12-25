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

    let _e84 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e84 + 0.5f));
    let _e89 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e91 = fogType;
    let _e94 = fogType;
    return (((_e89 > 0.5f) && (_e91 >= 1i)) && (_e94 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e84 = wired_advanced_fog_enabled_u0028_();
    if !(_e84) {
        return 0f;
    }
    let _e87 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e87, 0.000001f));
    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e92 + 0.5f));
    let _e95 = fogType_1;
    if (_e95 == 1i) {
        let _e99 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e99 <= 0f) {
            return 0f;
        }
        let _e101 = viewDepth;
        let _e104 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e101 / _e104), 0f, 1f);
    }
    let _e109 = unnamed.advancedFogColorDensity[3u];
    let _e111 = viewDepth;
    opticalDepth = (max(_e109, 0f) * _e111);
    let _e113 = fogType_1;
    if (_e113 == 2i) {
        let _e115 = opticalDepth;
        return clamp((1f - exp(-(_e115))), 0f, 1f);
    }
    let _e120 = opticalDepth;
    let _e121 = opticalDepth;
    return clamp((1f - exp(-((_e120 * _e121)))), 0f, 1f);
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

    let _e94 = (*hist)[1u];
    let _e95 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e94 * _e95) - 1f))));
    let _e102 = (*hist)[0u];
    raw = clamp(_e102, 0f, 1f);
    let _e104 = raw;
    let _e105 = raw;
    let _e109 = confidence;
    v = mix(1f, (_e104 * (0.35f + (0.65f * _e105))), _e109);
    let _e111 = (*tint);
    c = clamp(_e111, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e113 = c;
    let _e116 = v;
    let _e118 = c;
    let _e122 = v;
    let _e124 = c;
    let _e128 = v;
    bounce = (((((((((_e113 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e116) - (_e118 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e122) + (_e124 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e128);
    let _e130 = (*baked);
    light = dot(_e130, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e132 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e132)));
    let _e136 = weight;
    let _e138 = v;
    let _e140 = v;
    gain = (1f - (((0.72f * _e136) * _e138) * (1f - _e140)));
    let _e144 = gain;
    let _e145 = bounce;
    let _e146 = v;
    let _e149 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e145, vec3(_e146), vec3<f32>(1f, 1f, 1f)), vec3(_e149)) * _e144);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e84 = (*rgb);
    let _e87 = unnamed.worldLightParams[0u];
    boosted = (_e84 * _e87);
    let _e90 = boosted[0u];
    let _e92 = boosted[1u];
    let _e94 = boosted[2u];
    peak = max(_e90, max(_e92, _e94));
    let _e97 = peak;
    if (_e97 > 1f) {
        let _e99 = peak;
        let _e100 = boosted;
        boosted = (_e100 / vec3(_e99));
    }
    let _e103 = boosted;
    return _e103;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e85 = (*c_1);
    (*c_1) = max(_e85, vec3<f32>(0f, 0f, 0f));
    let _e87 = (*c_1);
    cutoff = (_e87 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e89 = (*c_1);
    lo = (_e89 / vec3(12.92f));
    let _e92 = (*c_1);
    hi = pow(((_e92 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e97 = hi;
    let _e98 = lo;
    let _e99 = cutoff;
    return mix(_e97, _e98, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e99));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e87 = (*role);
    let _e89 = (*role);
    let _e94 = unnamed.packed_indices[(_e87 / 4u)][(_e89 % 4u)];
    let _e97 = (*role);
    let _e99 = (*role);
    let _e104 = unnamed.packed_indices[(_e97 / 4u)][(_e99 % 4u)];
    let _e109 = (*uv);
    let _e110 = textureSample(wired_bindless_images[(_e94 & 4095u)], wired_bindless_samplers[((_e104 >> bitcast<u32>(12i)) & 255u)], _e109);
    c_2 = _e110;
    let _e111 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e111))) == 0i) {
        let _e116 = c_2;
        param = _e116.xyz;
        let _e118 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e118.x;
        c_2[1u] = _e118.y;
        c_2[2u] = _e118.z;
    }
    let _e125 = (*slot);
    if (lightmap_slot == (_e125 + 1i)) {
        let _e128 = c_2;
        param_1 = _e128.xyz;
        let _e130 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e130.x;
        c_2[1u] = _e130.y;
        c_2[2u] = _e130.z;
    }
    let _e137 = c_2;
    return _e137;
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
    var phi_428_: bool;
    var phi_503_: bool;

    param_2 = 0u;
    let _e97 = frag_tex_coord0_1;
    param_3 = _e97;
    param_4 = 0i;
    let _e98 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e98;
    let _e99 = sampledColor0_;
    let _e101 = unnamed.ent_color0_;
    color0_ = (_e99 * _e101);
    let _e103 = color0_;
    base = _e103;
    if override_type_3_ {
        let _e105 = color0_[3u];
        if (_e105 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e108 = color0_[3u];
            if (_e108 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e111 = color0_[3u];
                if (_e111 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e113 = color0_;
    base = _e113;
    phi_428_ = override_type_3_3;
    if override_type_3_3 {
        let _e115 = unnamed.worldLightParams;
        phi_428_ = any((_e115.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e120 = phi_428_;
    if _e120 {
        let _e123 = unnamed.worldLightParams[1u];
        wetness = clamp(_e123, 0f, 1f);
        let _e127 = unnamed.worldLightParams[2u];
        frost = clamp(_e127, 0f, 1f);
        let _e129 = base;
        luminance = dot(_e129.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e132 = wetness;
        let _e134 = base;
        let _e136 = (_e134.xyz * mix(1f, 0.82f, _e132));
        base[0u] = _e136.x;
        base[1u] = _e136.y;
        base[2u] = _e136.z;
        let _e143 = base;
        let _e145 = luminance;
        let _e147 = luminance;
        let _e149 = luminance;
        let _e151 = frost;
        let _e154 = mix(_e143.xyz, vec3<f32>((_e145 * 0.88f), (_e147 * 0.94f), _e149), vec3((_e151 * 0.55f)));
        base[0u] = _e154.x;
        base[1u] = _e154.y;
        base[2u] = _e154.z;
    }
    let _e163 = unnamed.materialFactors[0u];
    if (_e163 >= 0f) {
        let _e166 = unnamed.materialBaseColor;
        let _e167 = base;
        base = (_e167 * _e166);
    }
    let _e172 = unnamed.packed_indices[2i][3u];
    let _e174 = ((_e172 != 0u) && override_type_3_4);
    phi_503_ = _e174;
    if _e174 {
        let _e175 = textureDimensions(gtaoMap, 0i);
        phi_503_ = (vec2<i32>(_e175).x > 8i);
    }
    let _e180 = phi_503_;
    if _e180 {
        let _e181 = sampledColor0_;
        tint_1 = _e181.xyz;
        let _e183 = sampledColor0_;
        baked_1 = _e183.xyz;
        let _e185 = gl_FragCoord_1;
        let _e188 = textureLoad(gtaoMap, vec2<i32>(_e185.xy), 0i);
        let _e189 = tint_1;
        param_5 = _e189;
        let _e190 = baked_1;
        param_6 = _e190;
        param_7 = _e188.xy;
        let _e193 = gl_FragCoord_1[3u];
        param_8 = _e193;
        let _e194 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
        let _e195 = base;
        let _e197 = (_e195.xyz * _e194);
        base[0u] = _e197.x;
        base[1u] = _e197.y;
        base[2u] = _e197.z;
    }
    let _e204 = color0_;
    let _e207 = unnamed.emissionRadiance;
    let _e210 = base;
    let _e212 = (_e210.xyz + (_e204.xyz * _e207.xyz));
    base[0u] = _e212.x;
    base[1u] = _e212.y;
    base[2u] = _e212.z;
    let _e219 = wired_advanced_fog_enabled_u0028_();
    if _e219 {
        let _e220 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e220;
        let _e221 = base;
        let _e224 = unnamed.advancedFogColorDensity;
        let _e226 = fogAmount;
        let _e228 = mix(_e221.xyz, _e224.xyz, vec3(_e226));
        base[0u] = _e228.x;
        base[1u] = _e228.y;
        base[2u] = _e228.z;
    }
    if override_type_3_5 {
        let _e236 = base[3u];
        if (_e236 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e238 = base;
            let _e240 = base;
            if (dot(_e238.xyz, _e240.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e244 = base;
    out_color = _e244;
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
