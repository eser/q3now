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
@id(2) override depth_fragment: f32 = 0.85f;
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
var<private> gl_FragDepth: f32 = 0f;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e85 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e85 + 0.5f));
    let _e90 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e92 = fogType;
    let _e95 = fogType;
    return (((_e90 > 0.5f) && (_e92 >= 1i)) && (_e95 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e85 = wired_advanced_fog_enabled_u0028_();
    if !(_e85) {
        return 0f;
    }
    let _e88 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e88, 0.000001f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e93 + 0.5f));
    let _e96 = fogType_1;
    if (_e96 == 1i) {
        let _e100 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e100 <= 0f) {
            return 0f;
        }
        let _e102 = viewDepth;
        let _e105 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e102 / _e105), 0f, 1f);
    }
    let _e110 = unnamed.advancedFogColorDensity[3u];
    let _e112 = viewDepth;
    opticalDepth = (max(_e110, 0f) * _e112);
    let _e114 = fogType_1;
    if (_e114 == 2i) {
        let _e116 = opticalDepth;
        return clamp((1f - exp(-(_e116))), 0f, 1f);
    }
    let _e121 = opticalDepth;
    let _e122 = opticalDepth;
    return clamp((1f - exp(-((_e121 * _e122)))), 0f, 1f);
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

    let _e95 = (*hist)[1u];
    let _e96 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e95 * _e96) - 1f))));
    let _e103 = (*hist)[0u];
    raw = clamp(_e103, 0f, 1f);
    let _e105 = raw;
    let _e106 = raw;
    let _e110 = confidence;
    v = mix(1f, (_e105 * (0.35f + (0.65f * _e106))), _e110);
    let _e112 = (*tint);
    c = clamp(_e112, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e114 = c;
    let _e117 = v;
    let _e119 = c;
    let _e123 = v;
    let _e125 = c;
    let _e129 = v;
    bounce = (((((((((_e114 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e117) - (_e119 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e123) + (_e125 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e129);
    let _e131 = (*baked);
    light = dot(_e131, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e133 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e133)));
    let _e137 = weight;
    let _e139 = v;
    let _e141 = v;
    gain = (1f - (((0.72f * _e137) * _e139) * (1f - _e141)));
    let _e145 = gain;
    let _e146 = bounce;
    let _e147 = v;
    let _e150 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e146, vec3(_e147), vec3<f32>(1f, 1f, 1f)), vec3(_e150)) * _e145);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e85 = (*rgb);
    let _e88 = unnamed.worldLightParams[0u];
    boosted = (_e85 * _e88);
    let _e91 = boosted[0u];
    let _e93 = boosted[1u];
    let _e95 = boosted[2u];
    peak = max(_e91, max(_e93, _e95));
    let _e98 = peak;
    if (_e98 > 1f) {
        let _e100 = peak;
        let _e101 = boosted;
        boosted = (_e101 / vec3(_e100));
    }
    let _e104 = boosted;
    return _e104;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e86 = (*c_1);
    (*c_1) = max(_e86, vec3<f32>(0f, 0f, 0f));
    let _e88 = (*c_1);
    cutoff = (_e88 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e90 = (*c_1);
    lo = (_e90 / vec3(12.92f));
    let _e93 = (*c_1);
    hi = pow(((_e93 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e98 = hi;
    let _e99 = lo;
    let _e100 = cutoff;
    return mix(_e98, _e99, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e100));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e88 = (*role);
    let _e90 = (*role);
    let _e95 = unnamed.packed_indices[(_e88 / 4u)][(_e90 % 4u)];
    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e110 = (*uv);
    let _e111 = textureSample(wired_bindless_images[(_e95 & 4095u)], wired_bindless_samplers[((_e105 >> bitcast<u32>(12i)) & 255u)], _e110);
    c_2 = _e111;
    let _e112 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e112))) == 0i) {
        let _e117 = c_2;
        param = _e117.xyz;
        let _e119 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e119.x;
        c_2[1u] = _e119.y;
        c_2[2u] = _e119.z;
    }
    let _e126 = (*slot);
    if (lightmap_slot == (_e126 + 1i)) {
        let _e129 = c_2;
        param_1 = _e129.xyz;
        let _e131 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e131.x;
        c_2[1u] = _e131.y;
        c_2[2u] = _e131.z;
    }
    let _e138 = c_2;
    return _e138;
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
    var phi_425_: bool;
    var phi_500_: bool;

    param_2 = 0u;
    let _e98 = frag_tex_coord0_1;
    param_3 = _e98;
    param_4 = 0i;
    let _e99 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e99;
    let _e100 = sampledColor0_;
    color0_ = _e100;
    let _e101 = color0_;
    base = _e101;
    if override_type_3_ {
        let _e103 = color0_[3u];
        if (_e103 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e106 = color0_[3u];
            if (_e106 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e109 = color0_[3u];
                if (_e109 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e111 = color0_;
    base = _e111;
    phi_425_ = override_type_3_3;
    if override_type_3_3 {
        let _e113 = unnamed.worldLightParams;
        phi_425_ = any((_e113.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e118 = phi_425_;
    if _e118 {
        let _e121 = unnamed.worldLightParams[1u];
        wetness = clamp(_e121, 0f, 1f);
        let _e125 = unnamed.worldLightParams[2u];
        frost = clamp(_e125, 0f, 1f);
        let _e127 = base;
        luminance = dot(_e127.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e130 = wetness;
        let _e132 = base;
        let _e134 = (_e132.xyz * mix(1f, 0.82f, _e130));
        base[0u] = _e134.x;
        base[1u] = _e134.y;
        base[2u] = _e134.z;
        let _e141 = base;
        let _e143 = luminance;
        let _e145 = luminance;
        let _e147 = luminance;
        let _e149 = frost;
        let _e152 = mix(_e141.xyz, vec3<f32>((_e143 * 0.88f), (_e145 * 0.94f), _e147), vec3((_e149 * 0.55f)));
        base[0u] = _e152.x;
        base[1u] = _e152.y;
        base[2u] = _e152.z;
    }
    let _e161 = unnamed.materialFactors[0u];
    if (_e161 >= 0f) {
        let _e164 = unnamed.materialBaseColor;
        let _e165 = base;
        base = (_e165 * _e164);
    }
    let _e170 = unnamed.packed_indices[2i][3u];
    let _e172 = ((_e170 != 0u) && override_type_3_4);
    phi_500_ = _e172;
    if _e172 {
        let _e173 = textureDimensions(gtaoMap, 0i);
        phi_500_ = (vec2<i32>(_e173).x > 8i);
    }
    let _e178 = phi_500_;
    if _e178 {
        let _e179 = sampledColor0_;
        tint_1 = _e179.xyz;
        let _e181 = sampledColor0_;
        baked_1 = _e181.xyz;
        let _e183 = gl_FragCoord_1;
        let _e186 = textureLoad(gtaoMap, vec2<i32>(_e183.xy), 0i);
        let _e187 = tint_1;
        param_5 = _e187;
        let _e188 = baked_1;
        param_6 = _e188;
        param_7 = _e186.xy;
        let _e191 = gl_FragCoord_1[3u];
        param_8 = _e191;
        let _e192 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
        let _e193 = base;
        let _e195 = (_e193.xyz * _e192);
        base[0u] = _e195.x;
        base[1u] = _e195.y;
        base[2u] = _e195.z;
    }
    let _e202 = color0_;
    let _e205 = unnamed.emissionRadiance;
    let _e208 = base;
    let _e210 = (_e208.xyz + (_e202.xyz * _e205.xyz));
    base[0u] = _e210.x;
    base[1u] = _e210.y;
    base[2u] = _e210.z;
    let _e217 = wired_advanced_fog_enabled_u0028_();
    if _e217 {
        let _e218 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e218;
        let _e219 = base;
        let _e222 = unnamed.advancedFogColorDensity;
        let _e224 = fogAmount;
        let _e226 = mix(_e219.xyz, _e222.xyz, vec3(_e224));
        base[0u] = _e226.x;
        base[1u] = _e226.y;
        base[2u] = _e226.z;
    }
    if override_type_3_5 {
        let _e234 = base[3u];
        if (_e234 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e236 = base;
            let _e238 = base;
            if (dot(_e236.xyz, _e238.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e243 = base[3u];
    if (_e243 < depth_fragment) {
        discard;
    }
    let _e246 = gl_FragCoord_1[2u];
    gl_FragDepth = _e246;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> @builtin(frag_depth) f32 {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e5 = gl_FragDepth;
    return _e5;
}
