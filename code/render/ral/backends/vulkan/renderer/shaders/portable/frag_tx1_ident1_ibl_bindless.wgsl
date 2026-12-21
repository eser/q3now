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
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_4: bool = (ibl_enabled != 0i);
override override_type_3_5: bool = (ibl_enabled == 1i);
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
var<private> ibl_N_1: vec3<f32>;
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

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

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e88 = (*cosTheta);
    t = (1f - _e88);
    let _e90 = t;
    let _e91 = t;
    t2_ = (_e90 * _e91);
    let _e93 = (*roughness);
    let _e96 = (*F0_);
    Fmax = max(vec3((1f - _e93)), _e96);
    let _e98 = (*F0_);
    let _e99 = Fmax;
    let _e100 = (*F0_);
    let _e102 = t2_;
    let _e103 = t2_;
    let _e105 = t;
    return (_e98 + ((_e99 - _e100) * ((_e102 * _e103) * _e105)));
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

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e86 = (*c);
    (*c) = max(_e86, vec3<f32>(0f, 0f, 0f));
    let _e88 = (*c);
    cutoff = (_e88 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e90 = (*c);
    lo = (_e90 / vec3(12.92f));
    let _e93 = (*c);
    hi = pow(((_e93 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e98 = hi;
    let _e99 = lo;
    let _e100 = cutoff;
    return mix(_e98, _e99, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e100));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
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
    c_1 = _e111;
    let _e112 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e112))) == 0i) {
        let _e117 = c_1;
        param = _e117.xyz;
        let _e119 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e119.x;
        c_1[1u] = _e119.y;
        c_1[2u] = _e119.z;
    }
    let _e126 = (*slot);
    if (lightmap_slot == (_e126 + 1i)) {
        let _e129 = c_1;
        param_1 = _e129.xyz;
        let _e131 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e131.x;
        c_1[1u] = _e131.y;
        c_1[2u] = _e131.z;
    }
    let _e138 = c_1;
    return _e138;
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
    var materialAlbedo: vec3<f32>;
    var local: vec3<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var upward: f32;
    var snowCoverage: f32;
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
    var param_8: f32;
    var param_9: vec3<f32>;
    var param_10: f32;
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
    var fogAmount: f32;
    var phi_404_: bool;

    param_2 = 0u;
    let _e126 = frag_tex_coord0_1;
    param_3 = _e126;
    param_4 = 0i;
    let _e127 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e127;
    param_5 = 1u;
    let _e128 = frag_tex_coord1_1;
    param_6 = _e128;
    param_7 = 1i;
    let _e129 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e129;
    if override_type_3_ {
        let _e130 = sampledColor1_;
        local = _e130.xyz;
    } else {
        let _e132 = sampledColor0_;
        local = _e132.xyz;
    }
    let _e134 = local;
    materialAlbedo = _e134;
    let _e135 = sampledColor0_;
    color0_ = _e135;
    if override_type_3_1 {
        let _e136 = sampledColor1_;
        color1_ = _e136;
        let _e137 = color0_;
        let _e139 = color1_;
        let _e141 = (_e137.xyz + _e139.xyz);
        let _e143 = color0_[3u];
        let _e145 = color1_[3u];
        base = vec4<f32>(_e141.x, _e141.y, _e141.z, (_e143 * _e145));
    } else {
        if override_type_3_2 {
            let _e151 = sampledColor1_;
            color1_1 = _e151;
            let _e152 = color0_;
            let _e154 = color1_1;
            let _e156 = (_e152.xyz + _e154.xyz);
            let _e158 = color0_[3u];
            let _e160 = color1_1[3u];
            base = vec4<f32>(_e156.x, _e156.y, _e156.z, (_e158 * _e160));
        } else {
            let _e166 = sampledColor1_;
            color1_2 = _e166;
            let _e167 = color0_;
            let _e169 = color1_2;
            let _e171 = (_e167.xyz * _e169.xyz);
            base[0u] = _e171.x;
            base[1u] = _e171.y;
            base[2u] = _e171.z;
            let _e179 = color0_[3u];
            let _e181 = color1_2[3u];
            base[3u] = (_e179 * _e181);
        }
    }
    phi_404_ = override_type_3_3;
    if override_type_3_3 {
        let _e185 = unnamed.worldLightParams;
        phi_404_ = any((_e185.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e190 = phi_404_;
    if _e190 {
        let _e193 = unnamed.worldLightParams[1u];
        wetness = clamp(_e193, 0f, 1f);
        let _e197 = unnamed.worldLightParams[2u];
        frost = clamp(_e197, 0f, 1f);
        let _e199 = base;
        luminance = dot(_e199.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e202 = wetness;
        let _e204 = base;
        let _e206 = (_e204.xyz * mix(1f, 0.82f, _e202));
        base[0u] = _e206.x;
        base[1u] = _e206.y;
        base[2u] = _e206.z;
        let _e213 = base;
        let _e215 = luminance;
        let _e217 = luminance;
        let _e219 = luminance;
        let _e221 = frost;
        let _e224 = mix(_e213.xyz, vec3<f32>((_e215 * 0.88f), (_e217 * 0.94f), _e219), vec3((_e221 * 0.55f)));
        base[0u] = _e224.x;
        base[1u] = _e224.y;
        base[2u] = _e224.z;
        let _e231 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e231).z);
        let _e237 = unnamed.worldLightParams[3u];
        let _e239 = upward;
        snowCoverage = (clamp(_e237, 0f, 1f) * _e239);
        let _e241 = base;
        let _e243 = snowCoverage;
        let _e246 = mix(_e241.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e243 * 0.82f)));
        base[0u] = _e246.x;
        base[1u] = _e246.y;
        base[2u] = _e246.z;
    }
    let _e255 = unnamed.materialFactors[0u];
    if (_e255 >= 0f) {
        let _e258 = unnamed.materialBaseColor;
        let _e259 = base;
        base = (_e259 * _e258);
    }
    let _e261 = color0_;
    let _e264 = unnamed.emissionRadiance;
    let _e267 = base;
    let _e269 = (_e267.xyz + (_e261.xyz * _e264.xyz));
    base[0u] = _e269.x;
    base[1u] = _e269.y;
    base[2u] = _e269.z;
    if override_type_3_4 {
        if override_type_3_5 {
            let _e279 = unnamed.packed_indices[2i][0u];
            let _e285 = unnamed.packed_indices[2i][0u];
            let _e290 = frag_tex_coord0_1;
            let _e291 = textureSample(wired_bindless_images[(_e279 & 4095u)], wired_bindless_samplers[((_e285 >> bitcast<u32>(12i)) & 255u)], _e290);
            local_1 = _e291.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e293 = local_1;
        orm = _e293;
        let _e295 = orm[0u];
        let _e298 = unnamed.materialFactors[2u];
        ao = mix(1f, _e295, clamp(_e298, 0f, 1f));
        let _e302 = orm[1u];
        let _e305 = unnamed.materialFactors[1u];
        let _e309 = unnamed.worldLightParams[1u];
        let _e314 = unnamed.worldLightParams[2u];
        let _e319 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e302 * _e305) - (0.35f * _e309)) + (0.3f * _e314)) + (0.4f * _e319)), 0.04f, 1f);
        let _e324 = orm[2u];
        let _e327 = unnamed.materialFactors[0u];
        metalness = clamp((_e324 * _e327), 0f, 1f);
        let _e330 = ibl_N_1;
        ibl_n = normalize(_e330);
        let _e332 = ibl_V_1;
        ibl_v = normalize(_e332);
        let _e334 = materialAlbedo;
        let _e336 = unnamed.materialBaseColor;
        let _e339 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e334 * _e336.xyz), vec3(_e339));
        let _e342 = ibl_n;
        let _e343 = ibl_v;
        NdotV = max(dot(_e342, _e343), 0f);
        let _e346 = NdotV;
        param_8 = _e346;
        let _e347 = F0_1;
        param_9 = _e347;
        let _e348 = roughness_1;
        param_10 = _e348;
        let _e349 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_8), (&param_9), (&param_10));
        F_amb = _e349;
        let _e350 = ibl_v;
        let _e352 = ibl_n;
        R = reflect(-(_e350), _e352);
        let _e356 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e356, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e358 = environmentBlend;
        if (_e358 < 1f) {
            let _e360 = R;
            let _e361 = roughness_1;
            let _e362 = textureNumLevels(previousRadianceCube);
            let _e367 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e360, (_e361 * f32((i32(_e362) - 1i))));
            previousPrefiltered = _e367.xyz;
        }
        let _e369 = previousPrefiltered;
        prefiltered = _e369;
        let _e370 = environmentBlend;
        if (_e370 > 0f) {
            let _e372 = R;
            let _e373 = roughness_1;
            let _e374 = textureNumLevels(radianceCube);
            let _e379 = textureSampleLevel(radianceCube, radianceCube_sampler, _e372, (_e373 * f32((i32(_e374) - 1i))));
            currentPrefiltered = _e379.xyz;
            let _e381 = environmentBlend;
            if (_e381 == 1f) {
                let _e383 = currentPrefiltered;
                local_2 = _e383;
            } else {
                let _e384 = previousPrefiltered;
                let _e385 = currentPrefiltered;
                let _e386 = environmentBlend;
                local_2 = mix(_e384, _e385, vec3(_e386));
            }
            let _e389 = local_2;
            prefiltered = _e389;
        }
        let _e390 = NdotV;
        let _e391 = roughness_1;
        let _e393 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e390, _e391), 0f);
        envBRDF = _e393.xy;
        let _e395 = prefiltered;
        let _e396 = F_amb;
        let _e398 = envBRDF[0u];
        let _e401 = envBRDF[1u];
        let _e405 = ao;
        specularIBL = ((_e395 * ((_e396 * _e398) + vec3(_e401))) * _e405);
        let _e407 = gl_FragCoord_1;
        let _e409 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e407.xy / vec2<f32>(vec2<i32>(_e409)));
        let _e413 = gtaoUV;
        let _e414 = textureSample(gtaoMap, gtaoMap_sampler, _e413);
        gtao_vis = _e414.x;
        let _e416 = gtao_vis;
        let _e417 = specularIBL;
        specularIBL = (_e417 * _e416);
        let _e419 = specularIBL;
        let _e420 = base;
        let _e422 = (_e420.xyz + _e419);
        base[0u] = _e422.x;
        base[1u] = _e422.y;
        base[2u] = _e422.z;
    }
    let _e429 = wired_advanced_fog_enabled_u0028_();
    if _e429 {
        let _e430 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e430;
        let _e431 = base;
        let _e434 = unnamed.advancedFogColorDensity;
        let _e436 = fogAmount;
        let _e438 = mix(_e431.xyz, _e434.xyz, vec3(_e436));
        base[0u] = _e438.x;
        base[1u] = _e438.y;
        base[2u] = _e438.z;
    }
    if override_type_3_6 {
        let _e446 = base[3u];
        if (_e446 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e448 = base;
            let _e450 = base;
            if (dot(_e448.xyz, _e450.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e454 = base;
    out_color = _e454;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e11 = out_color;
    return _e11;
}
