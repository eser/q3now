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
@id(6) override tex_mode: i32 = 0i;
override override_type_3_: bool = (tex_mode == 1i);
override override_type_3_1: bool = (tex_mode == 2i);
override override_type_3_2: bool = (lightmap_slot != 0i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot == 1i);
override override_type_3_5: bool = (lightmap_slot == 2i);
override override_type_3_6: bool = (lightmap_slot == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_7: bool = (discard_mode == 1i);
override override_type_3_8: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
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
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_3: u32;
    var param_4: vec2<f32>;
    var param_5: i32;
    var sampledColor1_: vec4<f32>;
    var param_6: u32;
    var param_7: vec2<f32>;
    var param_8: i32;
    var sampledColor2_: vec4<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var param_11: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;
    var param_14: vec2<f32>;
    var param_15: f32;
    var fogAmount: f32;
    var phi_508_: bool;
    var phi_583_: bool;

    let _e117 = frag_color0In_1;
    param_2 = _e117.xyz;
    let _e119 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e121 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e119.x, _e119.y, _e119.z, _e121);
    param_3 = 0u;
    let _e126 = frag_tex_coord0_1;
    param_4 = _e126;
    param_5 = 0i;
    let _e127 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e127;
    param_6 = 1u;
    let _e128 = frag_tex_coord1_1;
    param_7 = _e128;
    param_8 = 1i;
    let _e129 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_6), (&param_7), (&param_8));
    sampledColor1_ = _e129;
    param_9 = 2u;
    let _e130 = frag_tex_coord2_1;
    param_10 = _e130;
    param_11 = 2i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor2_ = _e131;
    let _e132 = sampledColor0_;
    let _e133 = frag_color0_;
    color0_ = (_e132 * _e133);
    if override_type_3_ {
        let _e135 = sampledColor1_;
        color1_ = _e135;
        let _e136 = sampledColor2_;
        color2_ = _e136;
        let _e137 = color0_;
        let _e139 = color1_;
        let _e142 = color2_;
        let _e144 = ((_e137.xyz + _e139.xyz) + _e142.xyz);
        let _e146 = color0_[3u];
        let _e148 = color1_[3u];
        let _e151 = color2_[3u];
        base = vec4<f32>(_e144.x, _e144.y, _e144.z, ((_e146 * _e148) * _e151));
    } else {
        if override_type_3_1 {
            let _e157 = sampledColor1_;
            let _e158 = frag_color0_;
            color1_1 = (_e157 * _e158);
            let _e160 = sampledColor2_;
            let _e161 = frag_color0_;
            color2_1 = (_e160 * _e161);
            let _e163 = color0_;
            let _e165 = color1_1;
            let _e168 = color2_1;
            let _e170 = ((_e163.xyz + _e165.xyz) + _e168.xyz);
            let _e172 = color0_[3u];
            let _e174 = color1_1[3u];
            let _e177 = color2_1[3u];
            base = vec4<f32>(_e170.x, _e170.y, _e170.z, ((_e172 * _e174) * _e177));
        } else {
            let _e183 = sampledColor1_;
            color1_2 = _e183;
            let _e184 = sampledColor2_;
            color2_2 = _e184;
            let _e185 = color0_;
            let _e187 = color1_2;
            let _e190 = color2_2;
            let _e192 = ((_e185.xyz * _e187.xyz) * _e190.xyz);
            base[0u] = _e192.x;
            base[1u] = _e192.y;
            base[2u] = _e192.z;
            let _e200 = color0_[3u];
            let _e202 = color1_2[3u];
            let _e205 = color2_2[3u];
            base[3u] = ((_e200 * _e202) * _e205);
        }
    }
    phi_508_ = override_type_3_2;
    if override_type_3_2 {
        let _e209 = unnamed.worldLightParams;
        phi_508_ = any((_e209.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e214 = phi_508_;
    if _e214 {
        let _e217 = unnamed.worldLightParams[1u];
        wetness = clamp(_e217, 0f, 1f);
        let _e221 = unnamed.worldLightParams[2u];
        frost = clamp(_e221, 0f, 1f);
        let _e223 = base;
        luminance = dot(_e223.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e226 = wetness;
        let _e228 = base;
        let _e230 = (_e228.xyz * mix(1f, 0.82f, _e226));
        base[0u] = _e230.x;
        base[1u] = _e230.y;
        base[2u] = _e230.z;
        let _e237 = base;
        let _e239 = luminance;
        let _e241 = luminance;
        let _e243 = luminance;
        let _e245 = frost;
        let _e248 = mix(_e237.xyz, vec3<f32>((_e239 * 0.88f), (_e241 * 0.94f), _e243), vec3((_e245 * 0.55f)));
        base[0u] = _e248.x;
        base[1u] = _e248.y;
        base[2u] = _e248.z;
    }
    let _e257 = unnamed.materialFactors[0u];
    if (_e257 >= 0f) {
        let _e260 = unnamed.materialBaseColor;
        let _e261 = base;
        base = (_e261 * _e260);
    }
    let _e266 = unnamed.packed_indices[2i][3u];
    let _e268 = ((_e266 != 0u) && override_type_3_3);
    phi_583_ = _e268;
    if _e268 {
        let _e269 = textureDimensions(gtaoMap, 0i);
        phi_583_ = (vec2<i32>(_e269).x > 8i);
    }
    let _e274 = phi_583_;
    if _e274 {
        let _e275 = sampledColor0_;
        tint_1 = _e275.xyz;
        if override_type_3_4 {
            let _e277 = sampledColor1_;
            tint_1 = _e277.xyz;
        }
        let _e279 = sampledColor0_;
        baked_1 = _e279.xyz;
        if override_type_3_5 {
            let _e281 = sampledColor1_;
            baked_1 = _e281.xyz;
        }
        if override_type_3_6 {
            let _e283 = sampledColor2_;
            baked_1 = _e283.xyz;
        }
        let _e285 = gl_FragCoord_1;
        let _e288 = textureLoad(gtaoMap, vec2<i32>(_e285.xy), 0i);
        let _e289 = tint_1;
        param_12 = _e289;
        let _e290 = baked_1;
        param_13 = _e290;
        param_14 = _e288.xy;
        let _e293 = gl_FragCoord_1[3u];
        param_15 = _e293;
        let _e294 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
        let _e295 = base;
        let _e297 = (_e295.xyz * _e294);
        base[0u] = _e297.x;
        base[1u] = _e297.y;
        base[2u] = _e297.z;
    }
    let _e304 = color0_;
    let _e307 = unnamed.emissionRadiance;
    let _e310 = base;
    let _e312 = (_e310.xyz + (_e304.xyz * _e307.xyz));
    base[0u] = _e312.x;
    base[1u] = _e312.y;
    base[2u] = _e312.z;
    let _e319 = wired_advanced_fog_enabled_u0028_();
    if _e319 {
        let _e320 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e320;
        let _e321 = base;
        let _e324 = unnamed.advancedFogColorDensity;
        let _e326 = fogAmount;
        let _e328 = mix(_e321.xyz, _e324.xyz, vec3(_e326));
        base[0u] = _e328.x;
        base[1u] = _e328.y;
        base[2u] = _e328.z;
    }
    if override_type_3_7 {
        let _e336 = base[3u];
        if (_e336 == 0f) {
            discard;
        }
    } else {
        if override_type_3_8 {
            let _e338 = base;
            let _e340 = base;
            if (dot(_e338.xyz, _e340.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e344 = base;
    out_color = _e344;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e11 = out_color;
    return _e11;
}
