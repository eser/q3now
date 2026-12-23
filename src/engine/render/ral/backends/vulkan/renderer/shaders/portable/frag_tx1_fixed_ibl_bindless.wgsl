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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
    var frag_color: vec4<f32>;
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
    var phi_417_: bool;

    param_2 = 0u;
    let _e129 = frag_tex_coord0_1;
    param_3 = _e129;
    param_4 = 0i;
    let _e130 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e130;
    param_5 = 1u;
    let _e131 = frag_tex_coord1_1;
    param_6 = _e131;
    param_7 = 1i;
    let _e132 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e132;
    if override_type_3_ {
        let _e133 = sampledColor1_;
        local = _e133.xyz;
    } else {
        let _e135 = sampledColor0_;
        local = _e135.xyz;
    }
    let _e137 = local;
    materialAlbedo = _e137;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e142 = sampledColor0_;
    let _e143 = frag_color;
    color0_ = (_e142 * _e143);
    if override_type_3_1 {
        let _e145 = sampledColor1_;
        color1_ = _e145;
        let _e146 = color0_;
        let _e148 = color1_;
        let _e150 = (_e146.xyz + _e148.xyz);
        let _e152 = color0_[3u];
        let _e154 = color1_[3u];
        base = vec4<f32>(_e150.x, _e150.y, _e150.z, (_e152 * _e154));
    } else {
        if override_type_3_2 {
            let _e160 = sampledColor1_;
            let _e161 = frag_color;
            color1_1 = (_e160 * _e161);
            let _e163 = color0_;
            let _e165 = color1_1;
            let _e167 = (_e163.xyz + _e165.xyz);
            let _e169 = color0_[3u];
            let _e171 = color1_1[3u];
            base = vec4<f32>(_e167.x, _e167.y, _e167.z, (_e169 * _e171));
        } else {
            let _e177 = sampledColor1_;
            let _e178 = frag_color;
            color1_2 = (_e177 * _e178);
            let _e180 = color0_;
            let _e182 = color1_2;
            let _e184 = (_e180.xyz * _e182.xyz);
            base[0u] = _e184.x;
            base[1u] = _e184.y;
            base[2u] = _e184.z;
            let _e192 = color0_[3u];
            let _e194 = color1_2[3u];
            base[3u] = (_e192 * _e194);
        }
    }
    phi_417_ = override_type_3_3;
    if override_type_3_3 {
        let _e198 = unnamed.worldLightParams;
        phi_417_ = any((_e198.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e203 = phi_417_;
    if _e203 {
        let _e206 = unnamed.worldLightParams[1u];
        wetness = clamp(_e206, 0f, 1f);
        let _e210 = unnamed.worldLightParams[2u];
        frost = clamp(_e210, 0f, 1f);
        let _e212 = base;
        luminance = dot(_e212.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e215 = wetness;
        let _e217 = base;
        let _e219 = (_e217.xyz * mix(1f, 0.82f, _e215));
        base[0u] = _e219.x;
        base[1u] = _e219.y;
        base[2u] = _e219.z;
        let _e226 = base;
        let _e228 = luminance;
        let _e230 = luminance;
        let _e232 = luminance;
        let _e234 = frost;
        let _e237 = mix(_e226.xyz, vec3<f32>((_e228 * 0.88f), (_e230 * 0.94f), _e232), vec3((_e234 * 0.55f)));
        base[0u] = _e237.x;
        base[1u] = _e237.y;
        base[2u] = _e237.z;
        let _e244 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e244).z);
        let _e250 = unnamed.worldLightParams[3u];
        let _e252 = upward;
        snowCoverage = (clamp(_e250, 0f, 1f) * _e252);
        let _e254 = base;
        let _e256 = snowCoverage;
        let _e259 = mix(_e254.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e256 * 0.82f)));
        base[0u] = _e259.x;
        base[1u] = _e259.y;
        base[2u] = _e259.z;
    }
    let _e268 = unnamed.materialFactors[0u];
    if (_e268 >= 0f) {
        let _e271 = unnamed.materialBaseColor;
        let _e272 = base;
        base = (_e272 * _e271);
    }
    let _e274 = color0_;
    let _e277 = unnamed.emissionRadiance;
    let _e280 = base;
    let _e282 = (_e280.xyz + (_e274.xyz * _e277.xyz));
    base[0u] = _e282.x;
    base[1u] = _e282.y;
    base[2u] = _e282.z;
    if override_type_3_4 {
        if override_type_3_5 {
            let _e292 = unnamed.packed_indices[2i][0u];
            let _e298 = unnamed.packed_indices[2i][0u];
            let _e303 = frag_tex_coord0_1;
            let _e304 = textureSample(wired_bindless_images[(_e292 & 4095u)], wired_bindless_samplers[((_e298 >> bitcast<u32>(12i)) & 255u)], _e303);
            local_1 = _e304.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e306 = local_1;
        orm = _e306;
        let _e308 = orm[0u];
        let _e311 = unnamed.materialFactors[2u];
        ao = mix(1f, _e308, clamp(_e311, 0f, 1f));
        let _e315 = orm[1u];
        let _e318 = unnamed.materialFactors[1u];
        let _e322 = unnamed.worldLightParams[1u];
        let _e327 = unnamed.worldLightParams[2u];
        let _e332 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e315 * _e318) - (0.35f * _e322)) + (0.3f * _e327)) + (0.4f * _e332)), 0.04f, 1f);
        let _e337 = orm[2u];
        let _e340 = unnamed.materialFactors[0u];
        metalness = clamp((_e337 * _e340), 0f, 1f);
        let _e343 = ibl_N_1;
        ibl_n = normalize(_e343);
        let _e345 = ibl_V_1;
        ibl_v = normalize(_e345);
        let _e347 = materialAlbedo;
        let _e349 = unnamed.materialBaseColor;
        let _e352 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e347 * _e349.xyz), vec3(_e352));
        let _e355 = ibl_n;
        let _e356 = ibl_v;
        NdotV = max(dot(_e355, _e356), 0f);
        let _e359 = NdotV;
        param_8 = _e359;
        let _e360 = F0_1;
        param_9 = _e360;
        let _e361 = roughness_1;
        param_10 = _e361;
        let _e362 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_8), (&param_9), (&param_10));
        F_amb = _e362;
        let _e363 = ibl_v;
        let _e365 = ibl_n;
        R = reflect(-(_e363), _e365);
        let _e369 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e369, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e371 = environmentBlend;
        if (_e371 < 1f) {
            let _e373 = R;
            let _e374 = roughness_1;
            let _e375 = textureNumLevels(previousRadianceCube);
            let _e380 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e373, (_e374 * f32((i32(_e375) - 1i))));
            previousPrefiltered = _e380.xyz;
        }
        let _e382 = previousPrefiltered;
        prefiltered = _e382;
        let _e383 = environmentBlend;
        if (_e383 > 0f) {
            let _e385 = R;
            let _e386 = roughness_1;
            let _e387 = textureNumLevels(radianceCube);
            let _e392 = textureSampleLevel(radianceCube, radianceCube_sampler, _e385, (_e386 * f32((i32(_e387) - 1i))));
            currentPrefiltered = _e392.xyz;
            let _e394 = environmentBlend;
            if (_e394 == 1f) {
                let _e396 = currentPrefiltered;
                local_2 = _e396;
            } else {
                let _e397 = previousPrefiltered;
                let _e398 = currentPrefiltered;
                let _e399 = environmentBlend;
                local_2 = mix(_e397, _e398, vec3(_e399));
            }
            let _e402 = local_2;
            prefiltered = _e402;
        }
        let _e403 = NdotV;
        let _e404 = roughness_1;
        let _e406 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e403, _e404), 0f);
        envBRDF = _e406.xy;
        let _e408 = prefiltered;
        let _e409 = F_amb;
        let _e411 = envBRDF[0u];
        let _e414 = envBRDF[1u];
        let _e418 = ao;
        specularIBL = ((_e408 * ((_e409 * _e411) + vec3(_e414))) * _e418);
        let _e420 = gl_FragCoord_1;
        let _e422 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e420.xy / vec2<f32>(vec2<i32>(_e422)));
        let _e426 = gtaoUV;
        let _e427 = textureSample(gtaoMap, gtaoMap_sampler, _e426);
        gtao_vis = _e427.x;
        let _e429 = gtao_vis;
        let _e430 = specularIBL;
        specularIBL = (_e430 * _e429);
        let _e432 = specularIBL;
        let _e433 = base;
        let _e435 = (_e433.xyz + _e432);
        base[0u] = _e435.x;
        base[1u] = _e435.y;
        base[2u] = _e435.z;
    }
    let _e442 = wired_advanced_fog_enabled_u0028_();
    if _e442 {
        let _e443 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e443;
        let _e444 = base;
        let _e447 = unnamed.advancedFogColorDensity;
        let _e449 = fogAmount;
        let _e451 = mix(_e444.xyz, _e447.xyz, vec3(_e449));
        base[0u] = _e451.x;
        base[1u] = _e451.y;
        base[2u] = _e451.z;
    }
    if override_type_3_6 {
        let _e459 = base[3u];
        if (_e459 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e461 = base;
            let _e463 = base;
            if (dot(_e461.xyz, _e463.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e467 = base;
    out_color = _e467;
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
