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
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_7: bool = (ibl_enabled != 0i);
override override_type_3_8: bool = (ibl_enabled == 1i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_9: bool = (discard_mode == 1i);
override override_type_3_10: bool = (discard_mode == 2i);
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

    let _e104 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e104 + 0.5f));
    let _e109 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e111 = fogType;
    let _e114 = fogType;
    return (((_e109 > 0.5f) && (_e111 >= 1i)) && (_e114 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e104 = wired_advanced_fog_enabled_u0028_();
    if !(_e104) {
        return 0f;
    }
    let _e107 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e107, 0.000001f));
    let _e112 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e112 + 0.5f));
    let _e115 = fogType_1;
    if (_e115 == 1i) {
        let _e119 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e119 <= 0f) {
            return 0f;
        }
        let _e121 = viewDepth;
        let _e124 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e121 / _e124), 0f, 1f);
    }
    let _e129 = unnamed.advancedFogColorDensity[3u];
    let _e131 = viewDepth;
    opticalDepth = (max(_e129, 0f) * _e131);
    let _e133 = fogType_1;
    if (_e133 == 2i) {
        let _e135 = opticalDepth;
        return clamp((1f - exp(-(_e135))), 0f, 1f);
    }
    let _e140 = opticalDepth;
    let _e141 = opticalDepth;
    return clamp((1f - exp(-((_e140 * _e141)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e107 = (*cosTheta);
    t = (1f - _e107);
    let _e109 = t;
    let _e110 = t;
    t2_ = (_e109 * _e110);
    let _e112 = (*roughness);
    let _e115 = (*F0_);
    Fmax = max(vec3((1f - _e112)), _e115);
    let _e117 = (*F0_);
    let _e118 = Fmax;
    let _e119 = (*F0_);
    let _e121 = t2_;
    let _e122 = t2_;
    let _e124 = t;
    return (_e117 + ((_e118 - _e119) * ((_e121 * _e122) * _e124)));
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

    let _e114 = (*hist)[1u];
    let _e115 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e114 * _e115) - 1f))));
    let _e122 = (*hist)[0u];
    raw = clamp(_e122, 0f, 1f);
    let _e124 = raw;
    let _e125 = raw;
    let _e129 = confidence;
    v = mix(1f, (_e124 * (0.35f + (0.65f * _e125))), _e129);
    let _e131 = (*tint);
    c = clamp(_e131, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e133 = c;
    let _e136 = v;
    let _e138 = c;
    let _e142 = v;
    let _e144 = c;
    let _e148 = v;
    bounce = (((((((((_e133 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e136) - (_e138 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e142) + (_e144 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e148);
    let _e150 = (*baked);
    light = dot(_e150, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e152 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e152)));
    let _e156 = weight;
    let _e158 = v;
    let _e160 = v;
    gain = (1f - (((0.72f * _e156) * _e158) * (1f - _e160)));
    let _e164 = gain;
    let _e165 = bounce;
    let _e166 = v;
    let _e169 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e165, vec3(_e166), vec3<f32>(1f, 1f, 1f)), vec3(_e169)) * _e164);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e104 = (*rgb);
    let _e107 = unnamed.worldLightParams[0u];
    boosted = (_e104 * _e107);
    let _e110 = boosted[0u];
    let _e112 = boosted[1u];
    let _e114 = boosted[2u];
    peak = max(_e110, max(_e112, _e114));
    let _e117 = peak;
    if (_e117 > 1f) {
        let _e119 = peak;
        let _e120 = boosted;
        boosted = (_e120 / vec3(_e119));
    }
    let _e123 = boosted;
    return _e123;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e105 = (*c_1);
    (*c_1) = max(_e105, vec3<f32>(0f, 0f, 0f));
    let _e107 = (*c_1);
    cutoff = (_e107 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e109 = (*c_1);
    lo = (_e109 / vec3(12.92f));
    let _e112 = (*c_1);
    hi = pow(((_e112 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e117 = hi;
    let _e118 = lo;
    let _e119 = cutoff;
    return mix(_e117, _e118, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e119));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e107 = (*role);
    let _e109 = (*role);
    let _e114 = unnamed.packed_indices[(_e107 / 4u)][(_e109 % 4u)];
    let _e117 = (*role);
    let _e119 = (*role);
    let _e124 = unnamed.packed_indices[(_e117 / 4u)][(_e119 % 4u)];
    let _e129 = (*uv);
    let _e130 = textureSample(wired_bindless_images[(_e114 & 4095u)], wired_bindless_samplers[((_e124 >> bitcast<u32>(12i)) & 255u)], _e129);
    c_2 = _e130;
    let _e131 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e131))) == 0i) {
        let _e136 = c_2;
        param = _e136.xyz;
        let _e138 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e138.x;
        c_2[1u] = _e138.y;
        c_2[2u] = _e138.z;
    }
    let _e145 = (*slot);
    if (lightmap_slot == (_e145 + 1i)) {
        let _e148 = c_2;
        param_1 = _e148.xyz;
        let _e150 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e150.x;
        c_2[1u] = _e150.y;
        c_2[2u] = _e150.z;
    }
    let _e157 = c_2;
    return _e157;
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_8: vec3<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: f32;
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
    var local_3: f32;
    var fogAmount: f32;
    var phi_502_: bool;
    var phi_606_: bool;

    param_2 = 0u;
    let _e152 = frag_tex_coord0_1;
    param_3 = _e152;
    param_4 = 0i;
    let _e153 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e153;
    param_5 = 1u;
    let _e154 = frag_tex_coord1_1;
    param_6 = _e154;
    param_7 = 1i;
    let _e155 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e155;
    if override_type_3_ {
        let _e156 = sampledColor1_;
        local = _e156.xyz;
    } else {
        let _e158 = sampledColor0_;
        local = _e158.xyz;
    }
    let _e160 = local;
    materialAlbedo = _e160;
    let _e161 = sampledColor0_;
    color0_ = _e161;
    if override_type_3_1 {
        let _e162 = sampledColor1_;
        color1_ = _e162;
        let _e163 = color0_;
        let _e165 = color1_;
        let _e167 = (_e163.xyz + _e165.xyz);
        let _e169 = color0_[3u];
        let _e171 = color1_[3u];
        base = vec4<f32>(_e167.x, _e167.y, _e167.z, (_e169 * _e171));
    } else {
        if override_type_3_2 {
            let _e177 = sampledColor1_;
            color1_1 = _e177;
            let _e178 = color0_;
            let _e180 = color1_1;
            let _e182 = (_e178.xyz + _e180.xyz);
            let _e184 = color0_[3u];
            let _e186 = color1_1[3u];
            base = vec4<f32>(_e182.x, _e182.y, _e182.z, (_e184 * _e186));
        } else {
            let _e192 = sampledColor1_;
            color1_2 = _e192;
            let _e193 = color0_;
            let _e195 = color1_2;
            let _e197 = (_e193.xyz * _e195.xyz);
            base[0u] = _e197.x;
            base[1u] = _e197.y;
            base[2u] = _e197.z;
            let _e205 = color0_[3u];
            let _e207 = color1_2[3u];
            base[3u] = (_e205 * _e207);
        }
    }
    phi_502_ = override_type_3_3;
    if override_type_3_3 {
        let _e211 = unnamed.worldLightParams;
        phi_502_ = any((_e211.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e216 = phi_502_;
    if _e216 {
        let _e219 = unnamed.worldLightParams[1u];
        wetness = clamp(_e219, 0f, 1f);
        let _e223 = unnamed.worldLightParams[2u];
        frost = clamp(_e223, 0f, 1f);
        let _e225 = base;
        luminance = dot(_e225.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e228 = wetness;
        let _e230 = base;
        let _e232 = (_e230.xyz * mix(1f, 0.82f, _e228));
        base[0u] = _e232.x;
        base[1u] = _e232.y;
        base[2u] = _e232.z;
        let _e239 = base;
        let _e241 = luminance;
        let _e243 = luminance;
        let _e245 = luminance;
        let _e247 = frost;
        let _e250 = mix(_e239.xyz, vec3<f32>((_e241 * 0.88f), (_e243 * 0.94f), _e245), vec3((_e247 * 0.55f)));
        base[0u] = _e250.x;
        base[1u] = _e250.y;
        base[2u] = _e250.z;
        let _e257 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e257).z);
        let _e263 = unnamed.worldLightParams[3u];
        let _e265 = upward;
        snowCoverage = (clamp(_e263, 0f, 1f) * _e265);
        let _e267 = base;
        let _e269 = snowCoverage;
        let _e272 = mix(_e267.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e269 * 0.82f)));
        base[0u] = _e272.x;
        base[1u] = _e272.y;
        base[2u] = _e272.z;
    }
    let _e281 = unnamed.materialFactors[0u];
    if (_e281 >= 0f) {
        let _e284 = unnamed.materialBaseColor;
        let _e285 = base;
        base = (_e285 * _e284);
    }
    let _e290 = unnamed.packed_indices[2i][3u];
    let _e292 = ((_e290 != 0u) && override_type_3_4);
    phi_606_ = _e292;
    if _e292 {
        let _e293 = textureDimensions(gtaoMap, 0i);
        phi_606_ = (vec2<i32>(_e293).x > 8i);
    }
    let _e298 = phi_606_;
    if _e298 {
        let _e299 = sampledColor0_;
        tint_1 = _e299.xyz;
        if override_type_3_5 {
            let _e301 = sampledColor1_;
            tint_1 = _e301.xyz;
        }
        let _e303 = sampledColor0_;
        baked_1 = _e303.xyz;
        if override_type_3_6 {
            let _e305 = sampledColor1_;
            baked_1 = _e305.xyz;
        }
        let _e307 = gl_FragCoord_1;
        let _e310 = textureLoad(gtaoMap, vec2<i32>(_e307.xy), 0i);
        let _e311 = tint_1;
        param_8 = _e311;
        let _e312 = baked_1;
        param_9 = _e312;
        param_10 = _e310.xy;
        let _e315 = gl_FragCoord_1[3u];
        param_11 = _e315;
        let _e316 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
        let _e317 = base;
        let _e319 = (_e317.xyz * _e316);
        base[0u] = _e319.x;
        base[1u] = _e319.y;
        base[2u] = _e319.z;
    }
    let _e326 = color0_;
    let _e329 = unnamed.emissionRadiance;
    let _e332 = base;
    let _e334 = (_e332.xyz + (_e326.xyz * _e329.xyz));
    base[0u] = _e334.x;
    base[1u] = _e334.y;
    base[2u] = _e334.z;
    if override_type_3_7 {
        if override_type_3_8 {
            let _e344 = unnamed.packed_indices[2i][0u];
            let _e350 = unnamed.packed_indices[2i][0u];
            let _e355 = frag_tex_coord0_1;
            let _e356 = textureSample(wired_bindless_images[(_e344 & 4095u)], wired_bindless_samplers[((_e350 >> bitcast<u32>(12i)) & 255u)], _e355);
            local_1 = _e356.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e358 = local_1;
        orm = _e358;
        let _e360 = orm[0u];
        let _e363 = unnamed.materialFactors[2u];
        ao = mix(1f, _e360, clamp(_e363, 0f, 1f));
        let _e367 = orm[1u];
        let _e370 = unnamed.materialFactors[1u];
        let _e374 = unnamed.worldLightParams[1u];
        let _e379 = unnamed.worldLightParams[2u];
        let _e384 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e367 * _e370) - (0.35f * _e374)) + (0.3f * _e379)) + (0.4f * _e384)), 0.04f, 1f);
        let _e389 = orm[2u];
        let _e392 = unnamed.materialFactors[0u];
        metalness = clamp((_e389 * _e392), 0f, 1f);
        let _e395 = ibl_N_1;
        ibl_n = normalize(_e395);
        let _e397 = ibl_V_1;
        ibl_v = normalize(_e397);
        let _e399 = materialAlbedo;
        let _e401 = unnamed.materialBaseColor;
        let _e404 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e399 * _e401.xyz), vec3(_e404));
        let _e407 = ibl_n;
        let _e408 = ibl_v;
        NdotV = max(dot(_e407, _e408), 0f);
        let _e411 = NdotV;
        param_12 = _e411;
        let _e412 = F0_1;
        param_13 = _e412;
        let _e413 = roughness_1;
        param_14 = _e413;
        let _e414 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_12), (&param_13), (&param_14));
        F_amb = _e414;
        let _e415 = ibl_v;
        let _e417 = ibl_n;
        R = reflect(-(_e415), _e417);
        let _e421 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e421, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e423 = environmentBlend;
        if (_e423 < 1f) {
            let _e425 = R;
            let _e426 = roughness_1;
            let _e427 = textureNumLevels(previousRadianceCube);
            let _e432 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e425, (_e426 * f32((i32(_e427) - 1i))));
            previousPrefiltered = _e432.xyz;
        }
        let _e434 = previousPrefiltered;
        prefiltered = _e434;
        let _e435 = environmentBlend;
        if (_e435 > 0f) {
            let _e437 = R;
            let _e438 = roughness_1;
            let _e439 = textureNumLevels(radianceCube);
            let _e444 = textureSampleLevel(radianceCube, radianceCube_sampler, _e437, (_e438 * f32((i32(_e439) - 1i))));
            currentPrefiltered = _e444.xyz;
            let _e446 = environmentBlend;
            if (_e446 == 1f) {
                let _e448 = currentPrefiltered;
                local_2 = _e448;
            } else {
                let _e449 = previousPrefiltered;
                let _e450 = currentPrefiltered;
                let _e451 = environmentBlend;
                local_2 = mix(_e449, _e450, vec3(_e451));
            }
            let _e454 = local_2;
            prefiltered = _e454;
        }
        let _e455 = NdotV;
        let _e456 = roughness_1;
        let _e458 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e455, _e456), 0f);
        envBRDF = _e458.xy;
        let _e460 = prefiltered;
        let _e461 = F_amb;
        let _e463 = envBRDF[0u];
        let _e466 = envBRDF[1u];
        let _e470 = ao;
        specularIBL = ((_e460 * ((_e461 * _e463) + vec3(_e466))) * _e470);
        let _e472 = gl_FragCoord_1;
        let _e474 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e472.xy / vec2<f32>(vec2<i32>(_e474)));
        let _e481 = unnamed.packed_indices[2i][3u];
        if (_e481 != 0u) {
            let _e483 = gtaoUV;
            let _e484 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e483, 0f);
            local_3 = _e484.x;
        } else {
            local_3 = 1f;
        }
        let _e486 = local_3;
        gtao_vis = _e486;
        let _e487 = gtao_vis;
        let _e488 = specularIBL;
        specularIBL = (_e488 * _e487);
        let _e490 = specularIBL;
        let _e491 = base;
        let _e493 = (_e491.xyz + _e490);
        base[0u] = _e493.x;
        base[1u] = _e493.y;
        base[2u] = _e493.z;
    }
    let _e500 = wired_advanced_fog_enabled_u0028_();
    if _e500 {
        let _e501 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e501;
        let _e502 = base;
        let _e505 = unnamed.advancedFogColorDensity;
        let _e507 = fogAmount;
        let _e509 = mix(_e502.xyz, _e505.xyz, vec3(_e507));
        base[0u] = _e509.x;
        base[1u] = _e509.y;
        base[2u] = _e509.z;
    }
    if override_type_3_9 {
        let _e517 = base[3u];
        if (_e517 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e519 = base;
            let _e521 = base;
            if (dot(_e519.xyz, _e521.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e525 = base;
    out_color = _e525;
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
