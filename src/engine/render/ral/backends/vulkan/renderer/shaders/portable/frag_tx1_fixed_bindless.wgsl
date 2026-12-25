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
@id(6) override tex_mode: i32 = 0i;
override override_type_3_: bool = (tex_mode == 1i);
override override_type_3_1: bool = (tex_mode == 2i);
override override_type_3_2: bool = (lightmap_slot != 0i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot == 1i);
override override_type_3_5: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_6: bool = (discard_mode == 1i);
override override_type_3_7: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e87 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e87 + 0.5f));
    let _e92 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e94 = fogType;
    let _e97 = fogType;
    return (((_e92 > 0.5f) && (_e94 >= 1i)) && (_e97 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e87 = wired_advanced_fog_enabled_u0028_();
    if !(_e87) {
        return 0f;
    }
    let _e90 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e90, 0.000001f));
    let _e95 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e95 + 0.5f));
    let _e98 = fogType_1;
    if (_e98 == 1i) {
        let _e102 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e102 <= 0f) {
            return 0f;
        }
        let _e104 = viewDepth;
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e104 / _e107), 0f, 1f);
    }
    let _e112 = unnamed.advancedFogColorDensity[3u];
    let _e114 = viewDepth;
    opticalDepth = (max(_e112, 0f) * _e114);
    let _e116 = fogType_1;
    if (_e116 == 2i) {
        let _e118 = opticalDepth;
        return clamp((1f - exp(-(_e118))), 0f, 1f);
    }
    let _e123 = opticalDepth;
    let _e124 = opticalDepth;
    return clamp((1f - exp(-((_e123 * _e124)))), 0f, 1f);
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

    let _e97 = (*hist)[1u];
    let _e98 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e97 * _e98) - 1f))));
    let _e105 = (*hist)[0u];
    raw = clamp(_e105, 0f, 1f);
    let _e107 = raw;
    let _e108 = raw;
    let _e112 = confidence;
    v = mix(1f, (_e107 * (0.35f + (0.65f * _e108))), _e112);
    let _e114 = (*tint);
    c = clamp(_e114, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e116 = c;
    let _e119 = v;
    let _e121 = c;
    let _e125 = v;
    let _e127 = c;
    let _e131 = v;
    bounce = (((((((((_e116 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e119) - (_e121 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e125) + (_e127 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e131);
    let _e133 = (*baked);
    light = dot(_e133, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e135 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e135)));
    let _e139 = weight;
    let _e141 = v;
    let _e143 = v;
    gain = (1f - (((0.72f * _e139) * _e141) * (1f - _e143)));
    let _e147 = gain;
    let _e148 = bounce;
    let _e149 = v;
    let _e152 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e148, vec3(_e149), vec3<f32>(1f, 1f, 1f)), vec3(_e152)) * _e147);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e87 = (*rgb);
    let _e90 = unnamed.worldLightParams[0u];
    boosted = (_e87 * _e90);
    let _e93 = boosted[0u];
    let _e95 = boosted[1u];
    let _e97 = boosted[2u];
    peak = max(_e93, max(_e95, _e97));
    let _e100 = peak;
    if (_e100 > 1f) {
        let _e102 = peak;
        let _e103 = boosted;
        boosted = (_e103 / vec3(_e102));
    }
    let _e106 = boosted;
    return _e106;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e88 = (*c_1);
    (*c_1) = max(_e88, vec3<f32>(0f, 0f, 0f));
    let _e90 = (*c_1);
    cutoff = (_e90 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e92 = (*c_1);
    lo = (_e92 / vec3(12.92f));
    let _e95 = (*c_1);
    hi = pow(((_e95 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e100 = hi;
    let _e101 = lo;
    let _e102 = cutoff;
    return mix(_e100, _e101, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e102));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e90 = (*role);
    let _e92 = (*role);
    let _e97 = unnamed.packed_indices[(_e90 / 4u)][(_e92 % 4u)];
    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e112 = (*uv);
    let _e113 = textureSample(wired_bindless_images[(_e97 & 4095u)], wired_bindless_samplers[((_e107 >> bitcast<u32>(12i)) & 255u)], _e112);
    c_2 = _e113;
    let _e114 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e114))) == 0i) {
        let _e119 = c_2;
        param = _e119.xyz;
        let _e121 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e121.x;
        c_2[1u] = _e121.y;
        c_2[2u] = _e121.z;
    }
    let _e128 = (*slot);
    if (lightmap_slot == (_e128 + 1i)) {
        let _e131 = c_2;
        param_1 = _e131.xyz;
        let _e133 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e133.x;
        c_2[1u] = _e133.y;
        c_2[2u] = _e133.z;
    }
    let _e140 = c_2;
    return _e140;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_2: u32;
    var param_3: vec2<f32>;
    var param_4: i32;
    var sampledColor1_: vec4<f32>;
    var param_5: u32;
    var param_6: vec2<f32>;
    var param_7: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_8: vec3<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: f32;
    var fogAmount: f32;
    var phi_472_: bool;
    var phi_547_: bool;

    param_2 = 0u;
    let _e108 = frag_tex_coord0_1;
    param_3 = _e108;
    param_4 = 0i;
    let _e109 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e109;
    param_5 = 1u;
    let _e110 = frag_tex_coord1_1;
    param_6 = _e110;
    param_7 = 1i;
    let _e111 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e111;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e116 = sampledColor0_;
    let _e117 = frag_color;
    color0_ = (_e116 * _e117);
    if override_type_3_ {
        let _e119 = sampledColor1_;
        color1_ = _e119;
        let _e120 = color0_;
        let _e122 = color1_;
        let _e124 = (_e120.xyz + _e122.xyz);
        let _e126 = color0_[3u];
        let _e128 = color1_[3u];
        base = vec4<f32>(_e124.x, _e124.y, _e124.z, (_e126 * _e128));
    } else {
        if override_type_3_1 {
            let _e134 = sampledColor1_;
            let _e135 = frag_color;
            color1_1 = (_e134 * _e135);
            let _e137 = color0_;
            let _e139 = color1_1;
            let _e141 = (_e137.xyz + _e139.xyz);
            let _e143 = color0_[3u];
            let _e145 = color1_1[3u];
            base = vec4<f32>(_e141.x, _e141.y, _e141.z, (_e143 * _e145));
        } else {
            let _e151 = sampledColor1_;
            let _e152 = frag_color;
            color1_2 = (_e151 * _e152);
            let _e154 = color0_;
            let _e156 = color1_2;
            let _e158 = (_e154.xyz * _e156.xyz);
            base[0u] = _e158.x;
            base[1u] = _e158.y;
            base[2u] = _e158.z;
            let _e166 = color0_[3u];
            let _e168 = color1_2[3u];
            base[3u] = (_e166 * _e168);
        }
    }
    phi_472_ = override_type_3_2;
    if override_type_3_2 {
        let _e172 = unnamed.worldLightParams;
        phi_472_ = any((_e172.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e177 = phi_472_;
    if _e177 {
        let _e180 = unnamed.worldLightParams[1u];
        wetness = clamp(_e180, 0f, 1f);
        let _e184 = unnamed.worldLightParams[2u];
        frost = clamp(_e184, 0f, 1f);
        let _e186 = base;
        luminance = dot(_e186.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e189 = wetness;
        let _e191 = base;
        let _e193 = (_e191.xyz * mix(1f, 0.82f, _e189));
        base[0u] = _e193.x;
        base[1u] = _e193.y;
        base[2u] = _e193.z;
        let _e200 = base;
        let _e202 = luminance;
        let _e204 = luminance;
        let _e206 = luminance;
        let _e208 = frost;
        let _e211 = mix(_e200.xyz, vec3<f32>((_e202 * 0.88f), (_e204 * 0.94f), _e206), vec3((_e208 * 0.55f)));
        base[0u] = _e211.x;
        base[1u] = _e211.y;
        base[2u] = _e211.z;
    }
    let _e220 = unnamed.materialFactors[0u];
    if (_e220 >= 0f) {
        let _e223 = unnamed.materialBaseColor;
        let _e224 = base;
        base = (_e224 * _e223);
    }
    let _e229 = unnamed.packed_indices[2i][3u];
    let _e231 = ((_e229 != 0u) && override_type_3_3);
    phi_547_ = _e231;
    if _e231 {
        let _e232 = textureDimensions(gtaoMap, 0i);
        phi_547_ = (vec2<i32>(_e232).x > 8i);
    }
    let _e237 = phi_547_;
    if _e237 {
        let _e238 = sampledColor0_;
        tint_1 = _e238.xyz;
        if override_type_3_4 {
            let _e240 = sampledColor1_;
            tint_1 = _e240.xyz;
        }
        let _e242 = sampledColor0_;
        baked_1 = _e242.xyz;
        if override_type_3_5 {
            let _e244 = sampledColor1_;
            baked_1 = _e244.xyz;
        }
        let _e246 = gl_FragCoord_1;
        let _e249 = textureLoad(gtaoMap, vec2<i32>(_e246.xy), 0i);
        let _e250 = tint_1;
        param_8 = _e250;
        let _e251 = baked_1;
        param_9 = _e251;
        param_10 = _e249.xy;
        let _e254 = gl_FragCoord_1[3u];
        param_11 = _e254;
        let _e255 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
        let _e256 = base;
        let _e258 = (_e256.xyz * _e255);
        base[0u] = _e258.x;
        base[1u] = _e258.y;
        base[2u] = _e258.z;
    }
    let _e265 = color0_;
    let _e268 = unnamed.emissionRadiance;
    let _e271 = base;
    let _e273 = (_e271.xyz + (_e265.xyz * _e268.xyz));
    base[0u] = _e273.x;
    base[1u] = _e273.y;
    base[2u] = _e273.z;
    let _e280 = wired_advanced_fog_enabled_u0028_();
    if _e280 {
        let _e281 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e281;
        let _e282 = base;
        let _e285 = unnamed.advancedFogColorDensity;
        let _e287 = fogAmount;
        let _e289 = mix(_e282.xyz, _e285.xyz, vec3(_e287));
        base[0u] = _e289.x;
        base[1u] = _e289.y;
        base[2u] = _e289.z;
    }
    if override_type_3_6 {
        let _e297 = base[3u];
        if (_e297 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e299 = base;
            let _e301 = base;
            if (dot(_e299.xyz, _e301.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e305 = base;
    out_color = _e305;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e7 = out_color;
    return _e7;
}
