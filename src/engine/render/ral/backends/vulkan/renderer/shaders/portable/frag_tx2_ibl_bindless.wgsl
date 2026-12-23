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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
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

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e90 = (*cosTheta);
    t = (1f - _e90);
    let _e92 = t;
    let _e93 = t;
    t2_ = (_e92 * _e93);
    let _e95 = (*roughness);
    let _e98 = (*F0_);
    Fmax = max(vec3((1f - _e95)), _e98);
    let _e100 = (*F0_);
    let _e101 = Fmax;
    let _e102 = (*F0_);
    let _e104 = t2_;
    let _e105 = t2_;
    let _e107 = t;
    return (_e100 + ((_e101 - _e102) * ((_e104 * _e105) * _e107)));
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

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e88 = (*c);
    (*c) = max(_e88, vec3<f32>(0f, 0f, 0f));
    let _e90 = (*c);
    cutoff = (_e90 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e92 = (*c);
    lo = (_e92 / vec3(12.92f));
    let _e95 = (*c);
    hi = pow(((_e95 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e100 = hi;
    let _e101 = lo;
    let _e102 = cutoff;
    return mix(_e100, _e101, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e102));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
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
    c_1 = _e113;
    let _e114 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e114))) == 0i) {
        let _e119 = c_1;
        param = _e119.xyz;
        let _e121 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e121.x;
        c_1[1u] = _e121.y;
        c_1[2u] = _e121.z;
    }
    let _e128 = (*slot);
    if (lightmap_slot == (_e128 + 1i)) {
        let _e131 = c_1;
        param_1 = _e131.xyz;
        let _e133 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e133.x;
        c_1[1u] = _e133.y;
        c_1[2u] = _e133.z;
    }
    let _e140 = c_1;
    return _e140;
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
    var param_12: f32;
    var param_13: vec3<f32>;
    var param_14: f32;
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
    var phi_453_: bool;

    let _e137 = frag_color0In_1;
    param_2 = _e137.xyz;
    let _e139 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e141 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e139.x, _e139.y, _e139.z, _e141);
    param_3 = 0u;
    let _e146 = frag_tex_coord0_1;
    param_4 = _e146;
    param_5 = 0i;
    let _e147 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e147;
    param_6 = 1u;
    let _e148 = frag_tex_coord1_1;
    param_7 = _e148;
    param_8 = 1i;
    let _e149 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_6), (&param_7), (&param_8));
    sampledColor1_ = _e149;
    param_9 = 2u;
    let _e150 = frag_tex_coord2_1;
    param_10 = _e150;
    param_11 = 2i;
    let _e151 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor2_ = _e151;
    if override_type_3_ {
        let _e152 = sampledColor1_;
        local = _e152.xyz;
    } else {
        let _e154 = sampledColor0_;
        local = _e154.xyz;
    }
    let _e156 = local;
    materialAlbedo = _e156;
    let _e157 = sampledColor0_;
    let _e158 = frag_color0_;
    color0_ = (_e157 * _e158);
    if override_type_3_1 {
        let _e160 = sampledColor1_;
        color1_ = _e160;
        let _e161 = sampledColor2_;
        color2_ = _e161;
        let _e162 = color0_;
        let _e164 = color1_;
        let _e167 = color2_;
        let _e169 = ((_e162.xyz + _e164.xyz) + _e167.xyz);
        let _e171 = color0_[3u];
        let _e173 = color1_[3u];
        let _e176 = color2_[3u];
        base = vec4<f32>(_e169.x, _e169.y, _e169.z, ((_e171 * _e173) * _e176));
    } else {
        if override_type_3_2 {
            let _e182 = sampledColor1_;
            let _e183 = frag_color0_;
            color1_1 = (_e182 * _e183);
            let _e185 = sampledColor2_;
            let _e186 = frag_color0_;
            color2_1 = (_e185 * _e186);
            let _e188 = color0_;
            let _e190 = color1_1;
            let _e193 = color2_1;
            let _e195 = ((_e188.xyz + _e190.xyz) + _e193.xyz);
            let _e197 = color0_[3u];
            let _e199 = color1_1[3u];
            let _e202 = color2_1[3u];
            base = vec4<f32>(_e195.x, _e195.y, _e195.z, ((_e197 * _e199) * _e202));
        } else {
            let _e208 = sampledColor1_;
            color1_2 = _e208;
            let _e209 = sampledColor2_;
            color2_2 = _e209;
            let _e210 = color0_;
            let _e212 = color1_2;
            let _e215 = color2_2;
            let _e217 = ((_e210.xyz * _e212.xyz) * _e215.xyz);
            base[0u] = _e217.x;
            base[1u] = _e217.y;
            base[2u] = _e217.z;
            let _e225 = color0_[3u];
            let _e227 = color1_2[3u];
            let _e230 = color2_2[3u];
            base[3u] = ((_e225 * _e227) * _e230);
        }
    }
    phi_453_ = override_type_3_3;
    if override_type_3_3 {
        let _e234 = unnamed.worldLightParams;
        phi_453_ = any((_e234.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e239 = phi_453_;
    if _e239 {
        let _e242 = unnamed.worldLightParams[1u];
        wetness = clamp(_e242, 0f, 1f);
        let _e246 = unnamed.worldLightParams[2u];
        frost = clamp(_e246, 0f, 1f);
        let _e248 = base;
        luminance = dot(_e248.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e251 = wetness;
        let _e253 = base;
        let _e255 = (_e253.xyz * mix(1f, 0.82f, _e251));
        base[0u] = _e255.x;
        base[1u] = _e255.y;
        base[2u] = _e255.z;
        let _e262 = base;
        let _e264 = luminance;
        let _e266 = luminance;
        let _e268 = luminance;
        let _e270 = frost;
        let _e273 = mix(_e262.xyz, vec3<f32>((_e264 * 0.88f), (_e266 * 0.94f), _e268), vec3((_e270 * 0.55f)));
        base[0u] = _e273.x;
        base[1u] = _e273.y;
        base[2u] = _e273.z;
        let _e280 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e280).z);
        let _e286 = unnamed.worldLightParams[3u];
        let _e288 = upward;
        snowCoverage = (clamp(_e286, 0f, 1f) * _e288);
        let _e290 = base;
        let _e292 = snowCoverage;
        let _e295 = mix(_e290.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e292 * 0.82f)));
        base[0u] = _e295.x;
        base[1u] = _e295.y;
        base[2u] = _e295.z;
    }
    let _e304 = unnamed.materialFactors[0u];
    if (_e304 >= 0f) {
        let _e307 = unnamed.materialBaseColor;
        let _e308 = base;
        base = (_e308 * _e307);
    }
    let _e310 = color0_;
    let _e313 = unnamed.emissionRadiance;
    let _e316 = base;
    let _e318 = (_e316.xyz + (_e310.xyz * _e313.xyz));
    base[0u] = _e318.x;
    base[1u] = _e318.y;
    base[2u] = _e318.z;
    if override_type_3_4 {
        if override_type_3_5 {
            let _e328 = unnamed.packed_indices[2i][0u];
            let _e334 = unnamed.packed_indices[2i][0u];
            let _e339 = frag_tex_coord0_1;
            let _e340 = textureSample(wired_bindless_images[(_e328 & 4095u)], wired_bindless_samplers[((_e334 >> bitcast<u32>(12i)) & 255u)], _e339);
            local_1 = _e340.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e342 = local_1;
        orm = _e342;
        let _e344 = orm[0u];
        let _e347 = unnamed.materialFactors[2u];
        ao = mix(1f, _e344, clamp(_e347, 0f, 1f));
        let _e351 = orm[1u];
        let _e354 = unnamed.materialFactors[1u];
        let _e358 = unnamed.worldLightParams[1u];
        let _e363 = unnamed.worldLightParams[2u];
        let _e368 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e351 * _e354) - (0.35f * _e358)) + (0.3f * _e363)) + (0.4f * _e368)), 0.04f, 1f);
        let _e373 = orm[2u];
        let _e376 = unnamed.materialFactors[0u];
        metalness = clamp((_e373 * _e376), 0f, 1f);
        let _e379 = ibl_N_1;
        ibl_n = normalize(_e379);
        let _e381 = ibl_V_1;
        ibl_v = normalize(_e381);
        let _e383 = materialAlbedo;
        let _e385 = unnamed.materialBaseColor;
        let _e388 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e383 * _e385.xyz), vec3(_e388));
        let _e391 = ibl_n;
        let _e392 = ibl_v;
        NdotV = max(dot(_e391, _e392), 0f);
        let _e395 = NdotV;
        param_12 = _e395;
        let _e396 = F0_1;
        param_13 = _e396;
        let _e397 = roughness_1;
        param_14 = _e397;
        let _e398 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_12), (&param_13), (&param_14));
        F_amb = _e398;
        let _e399 = ibl_v;
        let _e401 = ibl_n;
        R = reflect(-(_e399), _e401);
        let _e405 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e405, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e407 = environmentBlend;
        if (_e407 < 1f) {
            let _e409 = R;
            let _e410 = roughness_1;
            let _e411 = textureNumLevels(previousRadianceCube);
            let _e416 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e409, (_e410 * f32((i32(_e411) - 1i))));
            previousPrefiltered = _e416.xyz;
        }
        let _e418 = previousPrefiltered;
        prefiltered = _e418;
        let _e419 = environmentBlend;
        if (_e419 > 0f) {
            let _e421 = R;
            let _e422 = roughness_1;
            let _e423 = textureNumLevels(radianceCube);
            let _e428 = textureSampleLevel(radianceCube, radianceCube_sampler, _e421, (_e422 * f32((i32(_e423) - 1i))));
            currentPrefiltered = _e428.xyz;
            let _e430 = environmentBlend;
            if (_e430 == 1f) {
                let _e432 = currentPrefiltered;
                local_2 = _e432;
            } else {
                let _e433 = previousPrefiltered;
                let _e434 = currentPrefiltered;
                let _e435 = environmentBlend;
                local_2 = mix(_e433, _e434, vec3(_e435));
            }
            let _e438 = local_2;
            prefiltered = _e438;
        }
        let _e439 = NdotV;
        let _e440 = roughness_1;
        let _e442 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e439, _e440), 0f);
        envBRDF = _e442.xy;
        let _e444 = prefiltered;
        let _e445 = F_amb;
        let _e447 = envBRDF[0u];
        let _e450 = envBRDF[1u];
        let _e454 = ao;
        specularIBL = ((_e444 * ((_e445 * _e447) + vec3(_e450))) * _e454);
        let _e456 = gl_FragCoord_1;
        let _e458 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e456.xy / vec2<f32>(vec2<i32>(_e458)));
        let _e462 = gtaoUV;
        let _e463 = textureSample(gtaoMap, gtaoMap_sampler, _e462);
        gtao_vis = _e463.x;
        let _e465 = gtao_vis;
        let _e466 = specularIBL;
        specularIBL = (_e466 * _e465);
        let _e468 = specularIBL;
        let _e469 = base;
        let _e471 = (_e469.xyz + _e468);
        base[0u] = _e471.x;
        base[1u] = _e471.y;
        base[2u] = _e471.z;
    }
    let _e478 = wired_advanced_fog_enabled_u0028_();
    if _e478 {
        let _e479 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e479;
        let _e480 = base;
        let _e483 = unnamed.advancedFogColorDensity;
        let _e485 = fogAmount;
        let _e487 = mix(_e480.xyz, _e483.xyz, vec3(_e485));
        base[0u] = _e487.x;
        base[1u] = _e487.y;
        base[2u] = _e487.z;
    }
    if override_type_3_6 {
        let _e495 = base[3u];
        if (_e495 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e497 = base;
            let _e499 = base;
            if (dot(_e497.xyz, _e499.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e503 = base;
    out_color = _e503;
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
