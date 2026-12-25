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
override override_type_3_: bool = (lightmap_slot == 1i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_1: bool = (tex_mode == 1i);
override override_type_3_2: bool = (tex_mode == 2i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot != 0i);
override override_type_3_5: bool = (lightmap_slot == 1i);
override override_type_3_6: bool = (lightmap_slot == 2i);
override override_type_3_7: bool = (lightmap_slot == 3i);
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_8: bool = (ibl_enabled != 0i);
override override_type_3_9: bool = (ibl_enabled == 1i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_10: bool = (discard_mode == 1i);
override override_type_3_11: bool = (discard_mode == 2i);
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
var<private> ibl_N_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> ibl_V_1: vec3<f32>;
@group(2) @binding(6)
var previousRadianceCube: texture_cube<f32>;
@group(2) @binding(38)
var previousRadianceCube_sampler: sampler;
@group(2) @binding(3)
var radianceCube: texture_cube<f32>;
@group(2) @binding(35)
var radianceCube_sampler: sampler;
@group(2) @binding(1)
var brdfLut: texture_2d<f32>;
@group(2) @binding(33)
var brdfLut_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e107 + 0.5f));
    let _e112 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e114 = fogType;
    let _e117 = fogType;
    return (((_e112 > 0.5f) && (_e114 >= 1i)) && (_e117 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e107 = wired_advanced_fog_enabled_u0028_();
    if !(_e107) {
        return 0f;
    }
    let _e110 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e110, 0.000001f));
    let _e115 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e115 + 0.5f));
    let _e118 = fogType_1;
    if (_e118 == 1i) {
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e122 <= 0f) {
            return 0f;
        }
        let _e124 = viewDepth;
        let _e127 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e124 / _e127), 0f, 1f);
    }
    let _e132 = unnamed.advancedFogColorDensity[3u];
    let _e134 = viewDepth;
    opticalDepth = (max(_e132, 0f) * _e134);
    let _e136 = fogType_1;
    if (_e136 == 2i) {
        let _e138 = opticalDepth;
        return clamp((1f - exp(-(_e138))), 0f, 1f);
    }
    let _e143 = opticalDepth;
    let _e144 = opticalDepth;
    return clamp((1f - exp(-((_e143 * _e144)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e110 = (*cosTheta);
    t = (1f - _e110);
    let _e112 = t;
    let _e113 = t;
    t2_ = (_e112 * _e113);
    let _e115 = (*roughness);
    let _e118 = (*F0_);
    Fmax = max(vec3((1f - _e115)), _e118);
    let _e120 = (*F0_);
    let _e121 = Fmax;
    let _e122 = (*F0_);
    let _e124 = t2_;
    let _e125 = t2_;
    let _e127 = t;
    return (_e120 + ((_e121 - _e122) * ((_e124 * _e125) * _e127)));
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

    let _e117 = (*hist)[1u];
    let _e118 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e117 * _e118) - 1f))));
    let _e125 = (*hist)[0u];
    raw = clamp(_e125, 0f, 1f);
    let _e127 = raw;
    let _e128 = raw;
    let _e132 = confidence;
    v = mix(1f, (_e127 * (0.35f + (0.65f * _e128))), _e132);
    let _e134 = (*tint);
    c = clamp(_e134, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e136 = c;
    let _e139 = v;
    let _e141 = c;
    let _e145 = v;
    let _e147 = c;
    let _e151 = v;
    bounce = (((((((((_e136 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e139) - (_e141 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e145) + (_e147 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e151);
    let _e153 = (*baked);
    light = dot(_e153, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e155 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e155)));
    let _e159 = weight;
    let _e161 = v;
    let _e163 = v;
    gain = (1f - (((0.72f * _e159) * _e161) * (1f - _e163)));
    let _e167 = gain;
    let _e168 = bounce;
    let _e169 = v;
    let _e172 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e168, vec3(_e169), vec3<f32>(1f, 1f, 1f)), vec3(_e172)) * _e167);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e107 = (*rgb);
    let _e110 = unnamed.worldLightParams[0u];
    boosted = (_e107 * _e110);
    let _e113 = boosted[0u];
    let _e115 = boosted[1u];
    let _e117 = boosted[2u];
    peak = max(_e113, max(_e115, _e117));
    let _e120 = peak;
    if (_e120 > 1f) {
        let _e122 = peak;
        let _e123 = boosted;
        boosted = (_e123 / vec3(_e122));
    }
    let _e126 = boosted;
    return _e126;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e108 = (*c_1);
    (*c_1) = max(_e108, vec3<f32>(0f, 0f, 0f));
    let _e110 = (*c_1);
    cutoff = (_e110 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e112 = (*c_1);
    lo = (_e112 / vec3(12.92f));
    let _e115 = (*c_1);
    hi = pow(((_e115 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e120 = hi;
    let _e121 = lo;
    let _e122 = cutoff;
    return mix(_e120, _e121, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e122));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e120 = (*role);
    let _e122 = (*role);
    let _e127 = unnamed.packed_indices[(_e120 / 4u)][(_e122 % 4u)];
    let _e132 = (*uv);
    let _e133 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e127 >> bitcast<u32>(12i)) & 255u)], _e132);
    c_2 = _e133;
    let _e134 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e134))) == 0i) {
        let _e139 = c_2;
        param = _e139.xyz;
        let _e141 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e141.x;
        c_2[1u] = _e141.y;
        c_2[2u] = _e141.z;
    }
    let _e148 = (*slot);
    if (lightmap_slot == (_e148 + 1i)) {
        let _e151 = c_2;
        param_1 = _e151.xyz;
        let _e153 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e153.x;
        c_2[1u] = _e153.y;
        c_2[2u] = _e153.z;
    }
    let _e160 = c_2;
    return _e160;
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
    var materialAlbedo: vec3<f32>;
    var local: vec3<f32>;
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
    var upward: f32;
    var snowCoverage: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;
    var param_14: vec2<f32>;
    var param_15: f32;
    var orm: vec3<f32>;
    var local_1: vec3<f32>;
    var ao: f32;
    var roughness_1: f32;
    var metalness: f32;
    var ibl_n: vec3<f32>;
    var ibl_v: vec3<f32>;
    var F0_1: vec3<f32>;
    var NdotV: f32;
    var F_amb: vec3<f32>;
    var param_16: f32;
    var param_17: vec3<f32>;
    var param_18: f32;
    var R: vec3<f32>;
    var environmentBlend: f32;
    var previousPrefiltered: vec3<f32>;
    var prefiltered: vec3<f32>;
    var currentPrefiltered: vec3<f32>;
    var local_2: vec3<f32>;
    var envBRDF: vec2<f32>;
    var specularIBL: vec3<f32>;
    var gtaoUV: vec2<f32>;
    var gtao_vis: f32;
    var local_3: f32;
    var fogAmount: f32;
    var phi_551_: bool;
    var phi_655_: bool;

    let _e164 = frag_color0In_1;
    param_2 = _e164.xyz;
    let _e166 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e168 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e166.x, _e166.y, _e166.z, _e168);
    param_3 = 0u;
    let _e173 = frag_tex_coord0_1;
    param_4 = _e173;
    param_5 = 0i;
    let _e174 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e174;
    param_6 = 1u;
    let _e175 = frag_tex_coord1_1;
    param_7 = _e175;
    param_8 = 1i;
    let _e176 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_6), (&param_7), (&param_8));
    sampledColor1_ = _e176;
    param_9 = 2u;
    let _e177 = frag_tex_coord2_1;
    param_10 = _e177;
    param_11 = 2i;
    let _e178 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor2_ = _e178;
    if override_type_3_ {
        let _e179 = sampledColor1_;
        local = _e179.xyz;
    } else {
        let _e181 = sampledColor0_;
        local = _e181.xyz;
    }
    let _e183 = local;
    materialAlbedo = _e183;
    let _e184 = sampledColor0_;
    let _e185 = frag_color0_;
    color0_ = (_e184 * _e185);
    if override_type_3_1 {
        let _e187 = sampledColor1_;
        color1_ = _e187;
        let _e188 = sampledColor2_;
        color2_ = _e188;
        let _e189 = color0_;
        let _e191 = color1_;
        let _e194 = color2_;
        let _e196 = ((_e189.xyz + _e191.xyz) + _e194.xyz);
        let _e198 = color0_[3u];
        let _e200 = color1_[3u];
        let _e203 = color2_[3u];
        base = vec4<f32>(_e196.x, _e196.y, _e196.z, ((_e198 * _e200) * _e203));
    } else {
        if override_type_3_2 {
            let _e209 = sampledColor1_;
            let _e210 = frag_color0_;
            color1_1 = (_e209 * _e210);
            let _e212 = sampledColor2_;
            let _e213 = frag_color0_;
            color2_1 = (_e212 * _e213);
            let _e215 = color0_;
            let _e217 = color1_1;
            let _e220 = color2_1;
            let _e222 = ((_e215.xyz + _e217.xyz) + _e220.xyz);
            let _e224 = color0_[3u];
            let _e226 = color1_1[3u];
            let _e229 = color2_1[3u];
            base = vec4<f32>(_e222.x, _e222.y, _e222.z, ((_e224 * _e226) * _e229));
        } else {
            let _e235 = sampledColor1_;
            color1_2 = _e235;
            let _e236 = sampledColor2_;
            color2_2 = _e236;
            let _e237 = color0_;
            let _e239 = color1_2;
            let _e242 = color2_2;
            let _e244 = ((_e237.xyz * _e239.xyz) * _e242.xyz);
            base[0u] = _e244.x;
            base[1u] = _e244.y;
            base[2u] = _e244.z;
            let _e252 = color0_[3u];
            let _e254 = color1_2[3u];
            let _e257 = color2_2[3u];
            base[3u] = ((_e252 * _e254) * _e257);
        }
    }
    phi_551_ = override_type_3_3;
    if override_type_3_3 {
        let _e261 = unnamed.worldLightParams;
        phi_551_ = any((_e261.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e266 = phi_551_;
    if _e266 {
        let _e269 = unnamed.worldLightParams[1u];
        wetness = clamp(_e269, 0f, 1f);
        let _e273 = unnamed.worldLightParams[2u];
        frost = clamp(_e273, 0f, 1f);
        let _e275 = base;
        luminance = dot(_e275.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e278 = wetness;
        let _e280 = base;
        let _e282 = (_e280.xyz * mix(1f, 0.82f, _e278));
        base[0u] = _e282.x;
        base[1u] = _e282.y;
        base[2u] = _e282.z;
        let _e289 = base;
        let _e291 = luminance;
        let _e293 = luminance;
        let _e295 = luminance;
        let _e297 = frost;
        let _e300 = mix(_e289.xyz, vec3<f32>((_e291 * 0.88f), (_e293 * 0.94f), _e295), vec3((_e297 * 0.55f)));
        base[0u] = _e300.x;
        base[1u] = _e300.y;
        base[2u] = _e300.z;
        let _e307 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e307).z);
        let _e313 = unnamed.worldLightParams[3u];
        let _e315 = upward;
        snowCoverage = (clamp(_e313, 0f, 1f) * _e315);
        let _e317 = base;
        let _e319 = snowCoverage;
        let _e322 = mix(_e317.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e319 * 0.82f)));
        base[0u] = _e322.x;
        base[1u] = _e322.y;
        base[2u] = _e322.z;
    }
    let _e331 = unnamed.materialFactors[0u];
    if (_e331 >= 0f) {
        let _e334 = unnamed.materialBaseColor;
        let _e335 = base;
        base = (_e335 * _e334);
    }
    let _e340 = unnamed.packed_indices[2i][3u];
    let _e342 = ((_e340 != 0u) && override_type_3_4);
    phi_655_ = _e342;
    if _e342 {
        let _e343 = textureDimensions(gtaoMap, 0i);
        phi_655_ = (vec2<i32>(_e343).x > 8i);
    }
    let _e348 = phi_655_;
    if _e348 {
        let _e349 = sampledColor0_;
        tint_1 = _e349.xyz;
        if override_type_3_5 {
            let _e351 = sampledColor1_;
            tint_1 = _e351.xyz;
        }
        let _e353 = sampledColor0_;
        baked_1 = _e353.xyz;
        if override_type_3_6 {
            let _e355 = sampledColor1_;
            baked_1 = _e355.xyz;
        }
        if override_type_3_7 {
            let _e357 = sampledColor2_;
            baked_1 = _e357.xyz;
        }
        let _e359 = gl_FragCoord_1;
        let _e362 = textureLoad(gtaoMap, vec2<i32>(_e359.xy), 0i);
        let _e363 = tint_1;
        param_12 = _e363;
        let _e364 = baked_1;
        param_13 = _e364;
        param_14 = _e362.xy;
        let _e367 = gl_FragCoord_1[3u];
        param_15 = _e367;
        let _e368 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
        let _e369 = base;
        let _e371 = (_e369.xyz * _e368);
        base[0u] = _e371.x;
        base[1u] = _e371.y;
        base[2u] = _e371.z;
    }
    let _e378 = color0_;
    let _e381 = unnamed.emissionRadiance;
    let _e384 = base;
    let _e386 = (_e384.xyz + (_e378.xyz * _e381.xyz));
    base[0u] = _e386.x;
    base[1u] = _e386.y;
    base[2u] = _e386.z;
    if override_type_3_8 {
        if override_type_3_9 {
            let _e396 = unnamed.packed_indices[2i][0u];
            let _e402 = unnamed.packed_indices[2i][0u];
            let _e407 = frag_tex_coord0_1;
            let _e408 = textureSample(wired_bindless_images[(_e396 & 4095u)], wired_bindless_samplers[((_e402 >> bitcast<u32>(12i)) & 255u)], _e407);
            local_1 = _e408.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e410 = local_1;
        orm = _e410;
        let _e412 = orm[0u];
        let _e415 = unnamed.materialFactors[2u];
        ao = mix(1f, _e412, clamp(_e415, 0f, 1f));
        let _e419 = orm[1u];
        let _e422 = unnamed.materialFactors[1u];
        let _e426 = unnamed.worldLightParams[1u];
        let _e431 = unnamed.worldLightParams[2u];
        let _e436 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e419 * _e422) - (0.35f * _e426)) + (0.3f * _e431)) + (0.4f * _e436)), 0.04f, 1f);
        let _e441 = orm[2u];
        let _e444 = unnamed.materialFactors[0u];
        metalness = clamp((_e441 * _e444), 0f, 1f);
        let _e447 = ibl_N_1;
        ibl_n = normalize(_e447);
        let _e449 = ibl_V_1;
        ibl_v = normalize(_e449);
        let _e451 = materialAlbedo;
        let _e453 = unnamed.materialBaseColor;
        let _e456 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e451 * _e453.xyz), vec3(_e456));
        let _e459 = ibl_n;
        let _e460 = ibl_v;
        NdotV = max(dot(_e459, _e460), 0f);
        let _e463 = NdotV;
        param_16 = _e463;
        let _e464 = F0_1;
        param_17 = _e464;
        let _e465 = roughness_1;
        param_18 = _e465;
        let _e466 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_16), (&param_17), (&param_18));
        F_amb = _e466;
        let _e467 = ibl_v;
        let _e469 = ibl_n;
        R = reflect(-(_e467), _e469);
        let _e473 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e473, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e475 = environmentBlend;
        if (_e475 < 1f) {
            let _e477 = R;
            let _e478 = roughness_1;
            let _e479 = textureNumLevels(previousRadianceCube);
            let _e484 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e477, (_e478 * f32((i32(_e479) - 1i))));
            previousPrefiltered = _e484.xyz;
        }
        let _e486 = previousPrefiltered;
        prefiltered = _e486;
        let _e487 = environmentBlend;
        if (_e487 > 0f) {
            let _e489 = R;
            let _e490 = roughness_1;
            let _e491 = textureNumLevels(radianceCube);
            let _e496 = textureSampleLevel(radianceCube, radianceCube_sampler, _e489, (_e490 * f32((i32(_e491) - 1i))));
            currentPrefiltered = _e496.xyz;
            let _e498 = environmentBlend;
            if (_e498 == 1f) {
                let _e500 = currentPrefiltered;
                local_2 = _e500;
            } else {
                let _e501 = previousPrefiltered;
                let _e502 = currentPrefiltered;
                let _e503 = environmentBlend;
                local_2 = mix(_e501, _e502, vec3(_e503));
            }
            let _e506 = local_2;
            prefiltered = _e506;
        }
        let _e507 = NdotV;
        let _e508 = roughness_1;
        let _e510 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e507, _e508), 0f);
        envBRDF = _e510.xy;
        let _e512 = prefiltered;
        let _e513 = F_amb;
        let _e515 = envBRDF[0u];
        let _e518 = envBRDF[1u];
        let _e522 = ao;
        specularIBL = ((_e512 * ((_e513 * _e515) + vec3(_e518))) * _e522);
        let _e524 = gl_FragCoord_1;
        let _e526 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e524.xy / vec2<f32>(vec2<i32>(_e526)));
        let _e533 = unnamed.packed_indices[2i][3u];
        if (_e533 != 0u) {
            let _e535 = gtaoUV;
            let _e536 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e535, 0f);
            local_3 = _e536.x;
        } else {
            local_3 = 1f;
        }
        let _e538 = local_3;
        gtao_vis = _e538;
        let _e539 = gtao_vis;
        let _e540 = specularIBL;
        specularIBL = (_e540 * _e539);
        let _e542 = specularIBL;
        let _e543 = base;
        let _e545 = (_e543.xyz + _e542);
        base[0u] = _e545.x;
        base[1u] = _e545.y;
        base[2u] = _e545.z;
    }
    let _e552 = wired_advanced_fog_enabled_u0028_();
    if _e552 {
        let _e553 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e553;
        let _e554 = base;
        let _e557 = unnamed.advancedFogColorDensity;
        let _e559 = fogAmount;
        let _e561 = mix(_e554.xyz, _e557.xyz, vec3(_e559));
        base[0u] = _e561.x;
        base[1u] = _e561.y;
        base[2u] = _e561.z;
    }
    if override_type_3_10 {
        let _e569 = base[3u];
        if (_e569 == 0f) {
            discard;
        }
    } else {
        if override_type_3_11 {
            let _e571 = base;
            let _e573 = base;
            if (dot(_e571.xyz, _e573.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e577 = base;
    out_color = _e577;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e15 = out_color;
    return _e15;
}
