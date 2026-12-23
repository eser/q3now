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

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e89 = (*cosTheta);
    t = (1f - _e89);
    let _e91 = t;
    let _e92 = t;
    t2_ = (_e91 * _e92);
    let _e94 = (*roughness);
    let _e97 = (*F0_);
    Fmax = max(vec3((1f - _e94)), _e97);
    let _e99 = (*F0_);
    let _e100 = Fmax;
    let _e101 = (*F0_);
    let _e103 = t2_;
    let _e104 = t2_;
    let _e106 = t;
    return (_e99 + ((_e100 - _e101) * ((_e103 * _e104) * _e106)));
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

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e87 = (*c);
    (*c) = max(_e87, vec3<f32>(0f, 0f, 0f));
    let _e89 = (*c);
    cutoff = (_e89 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e91 = (*c);
    lo = (_e91 / vec3(12.92f));
    let _e94 = (*c);
    hi = pow(((_e94 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e99 = hi;
    let _e100 = lo;
    let _e101 = cutoff;
    return mix(_e99, _e100, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e101));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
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
    c_1 = _e112;
    let _e113 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e113))) == 0i) {
        let _e118 = c_1;
        param = _e118.xyz;
        let _e120 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e120.x;
        c_1[1u] = _e120.y;
        c_1[2u] = _e120.z;
    }
    let _e127 = (*slot);
    if (lightmap_slot == (_e127 + 1i)) {
        let _e130 = c_1;
        param_1 = _e130.xyz;
        let _e132 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e132.x;
        c_1[1u] = _e132.y;
        c_1[2u] = _e132.z;
    }
    let _e139 = c_1;
    return _e139;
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
    var param_9: f32;
    var param_10: vec3<f32>;
    var param_11: f32;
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
    var phi_420_: bool;

    let _e129 = frag_color0In_1;
    param_2 = _e129.xyz;
    let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e133 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e131.x, _e131.y, _e131.z, _e133);
    param_3 = 0u;
    let _e138 = frag_tex_coord0_1;
    param_4 = _e138;
    param_5 = 0i;
    let _e139 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e139;
    param_6 = 1u;
    let _e140 = frag_tex_coord1_1;
    param_7 = _e140;
    param_8 = 1i;
    let _e141 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_6), (&param_7), (&param_8));
    sampledColor1_ = _e141;
    if override_type_3_ {
        let _e142 = sampledColor1_;
        local = _e142.xyz;
    } else {
        let _e144 = sampledColor0_;
        local = _e144.xyz;
    }
    let _e146 = local;
    materialAlbedo = _e146;
    let _e147 = sampledColor0_;
    let _e148 = frag_color0_;
    color0_ = (_e147 * _e148);
    if override_type_3_1 {
        let _e150 = sampledColor1_;
        color1_ = _e150;
        let _e151 = color0_;
        let _e153 = color1_;
        let _e155 = (_e151.xyz + _e153.xyz);
        let _e157 = color0_[3u];
        let _e159 = color1_[3u];
        base = vec4<f32>(_e155.x, _e155.y, _e155.z, (_e157 * _e159));
    } else {
        if override_type_3_2 {
            let _e165 = sampledColor1_;
            let _e166 = frag_color0_;
            color1_1 = (_e165 * _e166);
            let _e168 = color0_;
            let _e170 = color1_1;
            let _e172 = (_e168.xyz + _e170.xyz);
            let _e174 = color0_[3u];
            let _e176 = color1_1[3u];
            base = vec4<f32>(_e172.x, _e172.y, _e172.z, (_e174 * _e176));
        } else {
            let _e182 = sampledColor1_;
            color1_2 = _e182;
            let _e183 = color0_;
            let _e185 = color1_2;
            let _e187 = (_e183.xyz * _e185.xyz);
            base[0u] = _e187.x;
            base[1u] = _e187.y;
            base[2u] = _e187.z;
            let _e195 = color0_[3u];
            let _e197 = color1_2[3u];
            base[3u] = (_e195 * _e197);
        }
    }
    phi_420_ = override_type_3_3;
    if override_type_3_3 {
        let _e201 = unnamed.worldLightParams;
        phi_420_ = any((_e201.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e206 = phi_420_;
    if _e206 {
        let _e209 = unnamed.worldLightParams[1u];
        wetness = clamp(_e209, 0f, 1f);
        let _e213 = unnamed.worldLightParams[2u];
        frost = clamp(_e213, 0f, 1f);
        let _e215 = base;
        luminance = dot(_e215.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e218 = wetness;
        let _e220 = base;
        let _e222 = (_e220.xyz * mix(1f, 0.82f, _e218));
        base[0u] = _e222.x;
        base[1u] = _e222.y;
        base[2u] = _e222.z;
        let _e229 = base;
        let _e231 = luminance;
        let _e233 = luminance;
        let _e235 = luminance;
        let _e237 = frost;
        let _e240 = mix(_e229.xyz, vec3<f32>((_e231 * 0.88f), (_e233 * 0.94f), _e235), vec3((_e237 * 0.55f)));
        base[0u] = _e240.x;
        base[1u] = _e240.y;
        base[2u] = _e240.z;
        let _e247 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e247).z);
        let _e253 = unnamed.worldLightParams[3u];
        let _e255 = upward;
        snowCoverage = (clamp(_e253, 0f, 1f) * _e255);
        let _e257 = base;
        let _e259 = snowCoverage;
        let _e262 = mix(_e257.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e259 * 0.82f)));
        base[0u] = _e262.x;
        base[1u] = _e262.y;
        base[2u] = _e262.z;
    }
    let _e271 = unnamed.materialFactors[0u];
    if (_e271 >= 0f) {
        let _e274 = unnamed.materialBaseColor;
        let _e275 = base;
        base = (_e275 * _e274);
    }
    let _e277 = color0_;
    let _e280 = unnamed.emissionRadiance;
    let _e283 = base;
    let _e285 = (_e283.xyz + (_e277.xyz * _e280.xyz));
    base[0u] = _e285.x;
    base[1u] = _e285.y;
    base[2u] = _e285.z;
    if override_type_3_4 {
        if override_type_3_5 {
            let _e295 = unnamed.packed_indices[2i][0u];
            let _e301 = unnamed.packed_indices[2i][0u];
            let _e306 = frag_tex_coord0_1;
            let _e307 = textureSample(wired_bindless_images[(_e295 & 4095u)], wired_bindless_samplers[((_e301 >> bitcast<u32>(12i)) & 255u)], _e306);
            local_1 = _e307.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e309 = local_1;
        orm = _e309;
        let _e311 = orm[0u];
        let _e314 = unnamed.materialFactors[2u];
        ao = mix(1f, _e311, clamp(_e314, 0f, 1f));
        let _e318 = orm[1u];
        let _e321 = unnamed.materialFactors[1u];
        let _e325 = unnamed.worldLightParams[1u];
        let _e330 = unnamed.worldLightParams[2u];
        let _e335 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e318 * _e321) - (0.35f * _e325)) + (0.3f * _e330)) + (0.4f * _e335)), 0.04f, 1f);
        let _e340 = orm[2u];
        let _e343 = unnamed.materialFactors[0u];
        metalness = clamp((_e340 * _e343), 0f, 1f);
        let _e346 = ibl_N_1;
        ibl_n = normalize(_e346);
        let _e348 = ibl_V_1;
        ibl_v = normalize(_e348);
        let _e350 = materialAlbedo;
        let _e352 = unnamed.materialBaseColor;
        let _e355 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e350 * _e352.xyz), vec3(_e355));
        let _e358 = ibl_n;
        let _e359 = ibl_v;
        NdotV = max(dot(_e358, _e359), 0f);
        let _e362 = NdotV;
        param_9 = _e362;
        let _e363 = F0_1;
        param_10 = _e363;
        let _e364 = roughness_1;
        param_11 = _e364;
        let _e365 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_9), (&param_10), (&param_11));
        F_amb = _e365;
        let _e366 = ibl_v;
        let _e368 = ibl_n;
        R = reflect(-(_e366), _e368);
        let _e372 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e372, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e374 = environmentBlend;
        if (_e374 < 1f) {
            let _e376 = R;
            let _e377 = roughness_1;
            let _e378 = textureNumLevels(previousRadianceCube);
            let _e383 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e376, (_e377 * f32((i32(_e378) - 1i))));
            previousPrefiltered = _e383.xyz;
        }
        let _e385 = previousPrefiltered;
        prefiltered = _e385;
        let _e386 = environmentBlend;
        if (_e386 > 0f) {
            let _e388 = R;
            let _e389 = roughness_1;
            let _e390 = textureNumLevels(radianceCube);
            let _e395 = textureSampleLevel(radianceCube, radianceCube_sampler, _e388, (_e389 * f32((i32(_e390) - 1i))));
            currentPrefiltered = _e395.xyz;
            let _e397 = environmentBlend;
            if (_e397 == 1f) {
                let _e399 = currentPrefiltered;
                local_2 = _e399;
            } else {
                let _e400 = previousPrefiltered;
                let _e401 = currentPrefiltered;
                let _e402 = environmentBlend;
                local_2 = mix(_e400, _e401, vec3(_e402));
            }
            let _e405 = local_2;
            prefiltered = _e405;
        }
        let _e406 = NdotV;
        let _e407 = roughness_1;
        let _e409 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e406, _e407), 0f);
        envBRDF = _e409.xy;
        let _e411 = prefiltered;
        let _e412 = F_amb;
        let _e414 = envBRDF[0u];
        let _e417 = envBRDF[1u];
        let _e421 = ao;
        specularIBL = ((_e411 * ((_e412 * _e414) + vec3(_e417))) * _e421);
        let _e423 = gl_FragCoord_1;
        let _e425 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e423.xy / vec2<f32>(vec2<i32>(_e425)));
        let _e429 = gtaoUV;
        let _e430 = textureSample(gtaoMap, gtaoMap_sampler, _e429);
        gtao_vis = _e430.x;
        let _e432 = gtao_vis;
        let _e433 = specularIBL;
        specularIBL = (_e433 * _e432);
        let _e435 = specularIBL;
        let _e436 = base;
        let _e438 = (_e436.xyz + _e435);
        base[0u] = _e438.x;
        base[1u] = _e438.y;
        base[2u] = _e438.z;
    }
    let _e445 = wired_advanced_fog_enabled_u0028_();
    if _e445 {
        let _e446 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e446;
        let _e447 = base;
        let _e450 = unnamed.advancedFogColorDensity;
        let _e452 = fogAmount;
        let _e454 = mix(_e447.xyz, _e450.xyz, vec3(_e452));
        base[0u] = _e454.x;
        base[1u] = _e454.y;
        base[2u] = _e454.z;
    }
    if override_type_3_6 {
        let _e462 = base[3u];
        if (_e462 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e464 = base;
            let _e466 = base;
            if (dot(_e464.xyz, _e466.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e470 = base;
    out_color = _e470;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e13 = out_color;
    return _e13;
}
