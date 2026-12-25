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

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_: bool = (tex_mode == 1i);
override override_type_6_1: bool = (tex_mode == 2i);
override override_type_6_2: bool = (lightmap_slot != 0i);
override override_type_6_3: bool = (lightmap_slot != 0i);
override override_type_6_4: bool = (lightmap_slot == 1i);
override override_type_6_5: bool = (lightmap_slot == 2i);
override override_type_6_6: bool = (lightmap_slot == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_7: bool = (discard_mode == 1i);
override override_type_6_8: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e95 = (*sceneColor)[0u];
    let _e97 = (*sceneColor)[1u];
    let _e99 = (*sceneColor)[2u];
    let _e104 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e95, max(_e97, _e99)), 0f, 1f), 0f, 0f, clamp(_e104, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e95 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e95 + 0.5f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e102 = fogType;
    let _e105 = fogType;
    return (((_e100 > 0.5f) && (_e102 >= 1i)) && (_e105 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e95 = wired_advanced_fog_enabled_u0028_();
    if !(_e95) {
        return 0f;
    }
    let _e98 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e98, 0.000001f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e103 + 0.5f));
    let _e106 = fogType_1;
    if (_e106 == 1i) {
        let _e110 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e110 <= 0f) {
            return 0f;
        }
        let _e112 = viewDepth;
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e112 / _e115), 0f, 1f);
    }
    let _e120 = unnamed.advancedFogColorDensity[3u];
    let _e122 = viewDepth;
    opticalDepth = (max(_e120, 0f) * _e122);
    let _e124 = fogType_1;
    if (_e124 == 2i) {
        let _e126 = opticalDepth;
        return clamp((1f - exp(-(_e126))), 0f, 1f);
    }
    let _e131 = opticalDepth;
    let _e132 = opticalDepth;
    return clamp((1f - exp(-((_e131 * _e132)))), 0f, 1f);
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

    let _e105 = (*hist)[1u];
    let _e106 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e105 * _e106) - 1f))));
    let _e113 = (*hist)[0u];
    raw = clamp(_e113, 0f, 1f);
    let _e115 = raw;
    let _e116 = raw;
    let _e120 = confidence;
    v = mix(1f, (_e115 * (0.35f + (0.65f * _e116))), _e120);
    let _e122 = (*tint);
    c = clamp(_e122, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e124 = c;
    let _e127 = v;
    let _e129 = c;
    let _e133 = v;
    let _e135 = c;
    let _e139 = v;
    bounce = (((((((((_e124 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e127) - (_e129 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e133) + (_e135 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e139);
    let _e141 = (*baked);
    light = dot(_e141, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e143 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e143)));
    let _e147 = weight;
    let _e149 = v;
    let _e151 = v;
    gain = (1f - (((0.72f * _e147) * _e149) * (1f - _e151)));
    let _e155 = gain;
    let _e156 = bounce;
    let _e157 = v;
    let _e160 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e156, vec3(_e157), vec3<f32>(1f, 1f, 1f)), vec3(_e160)) * _e155);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e95 = (*rgb);
    let _e98 = unnamed.worldLightParams[0u];
    boosted = (_e95 * _e98);
    let _e101 = boosted[0u];
    let _e103 = boosted[1u];
    let _e105 = boosted[2u];
    peak = max(_e101, max(_e103, _e105));
    let _e108 = peak;
    if (_e108 > 1f) {
        let _e110 = peak;
        let _e111 = boosted;
        boosted = (_e111 / vec3(_e110));
    }
    let _e114 = boosted;
    return _e114;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e96 = (*c_1);
    (*c_1) = max(_e96, vec3<f32>(0f, 0f, 0f));
    let _e98 = (*c_1);
    cutoff = (_e98 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e100 = (*c_1);
    lo = (_e100 / vec3(12.92f));
    let _e103 = (*c_1);
    hi = pow(((_e103 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e108 = hi;
    let _e109 = lo;
    let _e110 = cutoff;
    return mix(_e108, _e109, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e110));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e108 = (*role);
    let _e110 = (*role);
    let _e115 = unnamed.packed_indices[(_e108 / 4u)][(_e110 % 4u)];
    let _e120 = (*uv);
    let _e121 = textureSample(wired_bindless_images[(_e105 & 4095u)], wired_bindless_samplers[((_e115 >> bitcast<u32>(12i)) & 255u)], _e120);
    c_2 = _e121;
    let _e122 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e122))) == 0i) {
        let _e127 = c_2;
        param = _e127.xyz;
        let _e129 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e129.x;
        c_2[1u] = _e129.y;
        c_2[2u] = _e129.z;
    }
    let _e136 = (*slot);
    if (lightmap_slot == (_e136 + 1i)) {
        let _e139 = c_2;
        param_1 = _e139.xyz;
        let _e141 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e141.x;
        c_2[1u] = _e141.y;
        c_2[2u] = _e141.z;
    }
    let _e148 = c_2;
    return _e148;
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
    var param_16: f32;
    var param_17: vec4<f32>;
    var phi_532_: bool;
    var phi_607_: bool;

    let _e126 = frag_color0In_1;
    param_2 = _e126.xyz;
    let _e128 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e130 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e128.x, _e128.y, _e128.z, _e130);
    param_3 = 0u;
    let _e135 = frag_tex_coord0_1;
    param_4 = _e135;
    param_5 = 0i;
    let _e136 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e136;
    param_6 = 1u;
    let _e137 = frag_tex_coord1_1;
    param_7 = _e137;
    param_8 = 1i;
    let _e138 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_6), (&param_7), (&param_8));
    sampledColor1_ = _e138;
    param_9 = 2u;
    let _e139 = frag_tex_coord2_1;
    param_10 = _e139;
    param_11 = 2i;
    let _e140 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor2_ = _e140;
    let _e141 = sampledColor0_;
    let _e142 = frag_color0_;
    color0_ = (_e141 * _e142);
    if override_type_6_ {
        let _e144 = sampledColor1_;
        color1_ = _e144;
        let _e145 = sampledColor2_;
        color2_ = _e145;
        let _e146 = color0_;
        let _e148 = color1_;
        let _e151 = color2_;
        let _e153 = ((_e146.xyz + _e148.xyz) + _e151.xyz);
        let _e155 = color0_[3u];
        let _e157 = color1_[3u];
        let _e160 = color2_[3u];
        base = vec4<f32>(_e153.x, _e153.y, _e153.z, ((_e155 * _e157) * _e160));
    } else {
        if override_type_6_1 {
            let _e166 = sampledColor1_;
            let _e167 = frag_color0_;
            color1_1 = (_e166 * _e167);
            let _e169 = sampledColor2_;
            let _e170 = frag_color0_;
            color2_1 = (_e169 * _e170);
            let _e172 = color0_;
            let _e174 = color1_1;
            let _e177 = color2_1;
            let _e179 = ((_e172.xyz + _e174.xyz) + _e177.xyz);
            let _e181 = color0_[3u];
            let _e183 = color1_1[3u];
            let _e186 = color2_1[3u];
            base = vec4<f32>(_e179.x, _e179.y, _e179.z, ((_e181 * _e183) * _e186));
        } else {
            let _e192 = sampledColor1_;
            color1_2 = _e192;
            let _e193 = sampledColor2_;
            color2_2 = _e193;
            let _e194 = color0_;
            let _e196 = color1_2;
            let _e199 = color2_2;
            let _e201 = ((_e194.xyz * _e196.xyz) * _e199.xyz);
            base[0u] = _e201.x;
            base[1u] = _e201.y;
            base[2u] = _e201.z;
            let _e209 = color0_[3u];
            let _e211 = color1_2[3u];
            let _e214 = color2_2[3u];
            base[3u] = ((_e209 * _e211) * _e214);
        }
    }
    phi_532_ = override_type_6_2;
    if override_type_6_2 {
        let _e218 = unnamed.worldLightParams;
        phi_532_ = any((_e218.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e223 = phi_532_;
    if _e223 {
        let _e226 = unnamed.worldLightParams[1u];
        wetness = clamp(_e226, 0f, 1f);
        let _e230 = unnamed.worldLightParams[2u];
        frost = clamp(_e230, 0f, 1f);
        let _e232 = base;
        luminance = dot(_e232.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e235 = wetness;
        let _e237 = base;
        let _e239 = (_e237.xyz * mix(1f, 0.82f, _e235));
        base[0u] = _e239.x;
        base[1u] = _e239.y;
        base[2u] = _e239.z;
        let _e246 = base;
        let _e248 = luminance;
        let _e250 = luminance;
        let _e252 = luminance;
        let _e254 = frost;
        let _e257 = mix(_e246.xyz, vec3<f32>((_e248 * 0.88f), (_e250 * 0.94f), _e252), vec3((_e254 * 0.55f)));
        base[0u] = _e257.x;
        base[1u] = _e257.y;
        base[2u] = _e257.z;
    }
    let _e266 = unnamed.materialFactors[0u];
    if (_e266 >= 0f) {
        let _e269 = unnamed.materialBaseColor;
        let _e270 = base;
        base = (_e270 * _e269);
    }
    let _e275 = unnamed.packed_indices[2i][3u];
    let _e277 = ((_e275 != 0u) && override_type_6_3);
    phi_607_ = _e277;
    if _e277 {
        let _e278 = textureDimensions(gtaoMap, 0i);
        phi_607_ = (vec2<i32>(_e278).x > 8i);
    }
    let _e283 = phi_607_;
    if _e283 {
        let _e284 = sampledColor0_;
        tint_1 = _e284.xyz;
        if override_type_6_4 {
            let _e286 = sampledColor1_;
            tint_1 = _e286.xyz;
        }
        let _e288 = sampledColor0_;
        baked_1 = _e288.xyz;
        if override_type_6_5 {
            let _e290 = sampledColor1_;
            baked_1 = _e290.xyz;
        }
        if override_type_6_6 {
            let _e292 = sampledColor2_;
            baked_1 = _e292.xyz;
        }
        let _e294 = gl_FragCoord_1;
        let _e297 = textureLoad(gtaoMap, vec2<i32>(_e294.xy), 0i);
        let _e298 = tint_1;
        param_12 = _e298;
        let _e299 = baked_1;
        param_13 = _e299;
        param_14 = _e297.xy;
        let _e302 = gl_FragCoord_1[3u];
        param_15 = _e302;
        let _e303 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
        let _e304 = base;
        let _e306 = (_e304.xyz * _e303);
        base[0u] = _e306.x;
        base[1u] = _e306.y;
        base[2u] = _e306.z;
    }
    let _e313 = color0_;
    let _e316 = unnamed.emissionRadiance;
    let _e319 = base;
    let _e321 = (_e319.xyz + (_e313.xyz * _e316.xyz));
    base[0u] = _e321.x;
    base[1u] = _e321.y;
    base[2u] = _e321.z;
    let _e328 = wired_advanced_fog_enabled_u0028_();
    if _e328 {
        let _e329 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e329;
        let _e330 = base;
        let _e333 = unnamed.advancedFogColorDensity;
        let _e335 = fogAmount;
        let _e337 = mix(_e330.xyz, _e333.xyz, vec3(_e335));
        base[0u] = _e337.x;
        base[1u] = _e337.y;
        base[2u] = _e337.z;
    }
    if override_type_6_7 {
        let _e345 = base[3u];
        if (_e345 == 0f) {
            discard;
        }
    } else {
        if override_type_6_8 {
            let _e347 = base;
            let _e349 = base;
            if (dot(_e347.xyz, _e349.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e353 = base;
    out_color = _e353;
    param_16 = 1f;
    let _e354 = base;
    param_17 = _e354;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
