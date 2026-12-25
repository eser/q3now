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

    let _e106 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e106 + 0.5f));
    let _e111 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e113 = fogType;
    let _e116 = fogType;
    return (((_e111 > 0.5f) && (_e113 >= 1i)) && (_e116 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e106 = wired_advanced_fog_enabled_u0028_();
    if !(_e106) {
        return 0f;
    }
    let _e109 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e109, 0.000001f));
    let _e114 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e114 + 0.5f));
    let _e117 = fogType_1;
    if (_e117 == 1i) {
        let _e121 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e121 <= 0f) {
            return 0f;
        }
        let _e123 = viewDepth;
        let _e126 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e123 / _e126), 0f, 1f);
    }
    let _e131 = unnamed.advancedFogColorDensity[3u];
    let _e133 = viewDepth;
    opticalDepth = (max(_e131, 0f) * _e133);
    let _e135 = fogType_1;
    if (_e135 == 2i) {
        let _e137 = opticalDepth;
        return clamp((1f - exp(-(_e137))), 0f, 1f);
    }
    let _e142 = opticalDepth;
    let _e143 = opticalDepth;
    return clamp((1f - exp(-((_e142 * _e143)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e109 = (*cosTheta);
    t = (1f - _e109);
    let _e111 = t;
    let _e112 = t;
    t2_ = (_e111 * _e112);
    let _e114 = (*roughness);
    let _e117 = (*F0_);
    Fmax = max(vec3((1f - _e114)), _e117);
    let _e119 = (*F0_);
    let _e120 = Fmax;
    let _e121 = (*F0_);
    let _e123 = t2_;
    let _e124 = t2_;
    let _e126 = t;
    return (_e119 + ((_e120 - _e121) * ((_e123 * _e124) * _e126)));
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

    let _e116 = (*hist)[1u];
    let _e117 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e116 * _e117) - 1f))));
    let _e124 = (*hist)[0u];
    raw = clamp(_e124, 0f, 1f);
    let _e126 = raw;
    let _e127 = raw;
    let _e131 = confidence;
    v = mix(1f, (_e126 * (0.35f + (0.65f * _e127))), _e131);
    let _e133 = (*tint);
    c = clamp(_e133, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e135 = c;
    let _e138 = v;
    let _e140 = c;
    let _e144 = v;
    let _e146 = c;
    let _e150 = v;
    bounce = (((((((((_e135 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e138) - (_e140 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e144) + (_e146 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e150);
    let _e152 = (*baked);
    light = dot(_e152, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e154 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e154)));
    let _e158 = weight;
    let _e160 = v;
    let _e162 = v;
    gain = (1f - (((0.72f * _e158) * _e160) * (1f - _e162)));
    let _e166 = gain;
    let _e167 = bounce;
    let _e168 = v;
    let _e171 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e167, vec3(_e168), vec3<f32>(1f, 1f, 1f)), vec3(_e171)) * _e166);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e106 = (*rgb);
    let _e109 = unnamed.worldLightParams[0u];
    boosted = (_e106 * _e109);
    let _e112 = boosted[0u];
    let _e114 = boosted[1u];
    let _e116 = boosted[2u];
    peak = max(_e112, max(_e114, _e116));
    let _e119 = peak;
    if (_e119 > 1f) {
        let _e121 = peak;
        let _e122 = boosted;
        boosted = (_e122 / vec3(_e121));
    }
    let _e125 = boosted;
    return _e125;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e107 = (*c_1);
    (*c_1) = max(_e107, vec3<f32>(0f, 0f, 0f));
    let _e109 = (*c_1);
    cutoff = (_e109 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e111 = (*c_1);
    lo = (_e111 / vec3(12.92f));
    let _e114 = (*c_1);
    hi = pow(((_e114 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e119 = hi;
    let _e120 = lo;
    let _e121 = cutoff;
    return mix(_e119, _e120, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e121));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e109 = (*role);
    let _e111 = (*role);
    let _e116 = unnamed.packed_indices[(_e109 / 4u)][(_e111 % 4u)];
    let _e119 = (*role);
    let _e121 = (*role);
    let _e126 = unnamed.packed_indices[(_e119 / 4u)][(_e121 % 4u)];
    let _e131 = (*uv);
    let _e132 = textureSample(wired_bindless_images[(_e116 & 4095u)], wired_bindless_samplers[((_e126 >> bitcast<u32>(12i)) & 255u)], _e131);
    c_2 = _e132;
    let _e133 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e133))) == 0i) {
        let _e138 = c_2;
        param = _e138.xyz;
        let _e140 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e140.x;
        c_2[1u] = _e140.y;
        c_2[2u] = _e140.z;
    }
    let _e147 = (*slot);
    if (lightmap_slot == (_e147 + 1i)) {
        let _e150 = c_2;
        param_1 = _e150.xyz;
        let _e152 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e152.x;
        c_2[1u] = _e152.y;
        c_2[2u] = _e152.z;
    }
    let _e159 = c_2;
    return _e159;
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
    var phi_515_: bool;
    var phi_619_: bool;

    param_2 = 0u;
    let _e155 = frag_tex_coord0_1;
    param_3 = _e155;
    param_4 = 0i;
    let _e156 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e156;
    param_5 = 1u;
    let _e157 = frag_tex_coord1_1;
    param_6 = _e157;
    param_7 = 1i;
    let _e158 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e158;
    if override_type_3_ {
        let _e159 = sampledColor1_;
        local = _e159.xyz;
    } else {
        let _e161 = sampledColor0_;
        local = _e161.xyz;
    }
    let _e163 = local;
    materialAlbedo = _e163;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e168 = sampledColor0_;
    let _e169 = frag_color;
    color0_ = (_e168 * _e169);
    if override_type_3_1 {
        let _e171 = sampledColor1_;
        color1_ = _e171;
        let _e172 = color0_;
        let _e174 = color1_;
        let _e176 = (_e172.xyz + _e174.xyz);
        let _e178 = color0_[3u];
        let _e180 = color1_[3u];
        base = vec4<f32>(_e176.x, _e176.y, _e176.z, (_e178 * _e180));
    } else {
        if override_type_3_2 {
            let _e186 = sampledColor1_;
            let _e187 = frag_color;
            color1_1 = (_e186 * _e187);
            let _e189 = color0_;
            let _e191 = color1_1;
            let _e193 = (_e189.xyz + _e191.xyz);
            let _e195 = color0_[3u];
            let _e197 = color1_1[3u];
            base = vec4<f32>(_e193.x, _e193.y, _e193.z, (_e195 * _e197));
        } else {
            let _e203 = sampledColor1_;
            let _e204 = frag_color;
            color1_2 = (_e203 * _e204);
            let _e206 = color0_;
            let _e208 = color1_2;
            let _e210 = (_e206.xyz * _e208.xyz);
            base[0u] = _e210.x;
            base[1u] = _e210.y;
            base[2u] = _e210.z;
            let _e218 = color0_[3u];
            let _e220 = color1_2[3u];
            base[3u] = (_e218 * _e220);
        }
    }
    phi_515_ = override_type_3_3;
    if override_type_3_3 {
        let _e224 = unnamed.worldLightParams;
        phi_515_ = any((_e224.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e229 = phi_515_;
    if _e229 {
        let _e232 = unnamed.worldLightParams[1u];
        wetness = clamp(_e232, 0f, 1f);
        let _e236 = unnamed.worldLightParams[2u];
        frost = clamp(_e236, 0f, 1f);
        let _e238 = base;
        luminance = dot(_e238.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e241 = wetness;
        let _e243 = base;
        let _e245 = (_e243.xyz * mix(1f, 0.82f, _e241));
        base[0u] = _e245.x;
        base[1u] = _e245.y;
        base[2u] = _e245.z;
        let _e252 = base;
        let _e254 = luminance;
        let _e256 = luminance;
        let _e258 = luminance;
        let _e260 = frost;
        let _e263 = mix(_e252.xyz, vec3<f32>((_e254 * 0.88f), (_e256 * 0.94f), _e258), vec3((_e260 * 0.55f)));
        base[0u] = _e263.x;
        base[1u] = _e263.y;
        base[2u] = _e263.z;
        let _e270 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e270).z);
        let _e276 = unnamed.worldLightParams[3u];
        let _e278 = upward;
        snowCoverage = (clamp(_e276, 0f, 1f) * _e278);
        let _e280 = base;
        let _e282 = snowCoverage;
        let _e285 = mix(_e280.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e282 * 0.82f)));
        base[0u] = _e285.x;
        base[1u] = _e285.y;
        base[2u] = _e285.z;
    }
    let _e294 = unnamed.materialFactors[0u];
    if (_e294 >= 0f) {
        let _e297 = unnamed.materialBaseColor;
        let _e298 = base;
        base = (_e298 * _e297);
    }
    let _e303 = unnamed.packed_indices[2i][3u];
    let _e305 = ((_e303 != 0u) && override_type_3_4);
    phi_619_ = _e305;
    if _e305 {
        let _e306 = textureDimensions(gtaoMap, 0i);
        phi_619_ = (vec2<i32>(_e306).x > 8i);
    }
    let _e311 = phi_619_;
    if _e311 {
        let _e312 = sampledColor0_;
        tint_1 = _e312.xyz;
        if override_type_3_5 {
            let _e314 = sampledColor1_;
            tint_1 = _e314.xyz;
        }
        let _e316 = sampledColor0_;
        baked_1 = _e316.xyz;
        if override_type_3_6 {
            let _e318 = sampledColor1_;
            baked_1 = _e318.xyz;
        }
        let _e320 = gl_FragCoord_1;
        let _e323 = textureLoad(gtaoMap, vec2<i32>(_e320.xy), 0i);
        let _e324 = tint_1;
        param_8 = _e324;
        let _e325 = baked_1;
        param_9 = _e325;
        param_10 = _e323.xy;
        let _e328 = gl_FragCoord_1[3u];
        param_11 = _e328;
        let _e329 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
        let _e330 = base;
        let _e332 = (_e330.xyz * _e329);
        base[0u] = _e332.x;
        base[1u] = _e332.y;
        base[2u] = _e332.z;
    }
    let _e339 = color0_;
    let _e342 = unnamed.emissionRadiance;
    let _e345 = base;
    let _e347 = (_e345.xyz + (_e339.xyz * _e342.xyz));
    base[0u] = _e347.x;
    base[1u] = _e347.y;
    base[2u] = _e347.z;
    if override_type_3_7 {
        if override_type_3_8 {
            let _e357 = unnamed.packed_indices[2i][0u];
            let _e363 = unnamed.packed_indices[2i][0u];
            let _e368 = frag_tex_coord0_1;
            let _e369 = textureSample(wired_bindless_images[(_e357 & 4095u)], wired_bindless_samplers[((_e363 >> bitcast<u32>(12i)) & 255u)], _e368);
            local_1 = _e369.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e371 = local_1;
        orm = _e371;
        let _e373 = orm[0u];
        let _e376 = unnamed.materialFactors[2u];
        ao = mix(1f, _e373, clamp(_e376, 0f, 1f));
        let _e380 = orm[1u];
        let _e383 = unnamed.materialFactors[1u];
        let _e387 = unnamed.worldLightParams[1u];
        let _e392 = unnamed.worldLightParams[2u];
        let _e397 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e380 * _e383) - (0.35f * _e387)) + (0.3f * _e392)) + (0.4f * _e397)), 0.04f, 1f);
        let _e402 = orm[2u];
        let _e405 = unnamed.materialFactors[0u];
        metalness = clamp((_e402 * _e405), 0f, 1f);
        let _e408 = ibl_N_1;
        ibl_n = normalize(_e408);
        let _e410 = ibl_V_1;
        ibl_v = normalize(_e410);
        let _e412 = materialAlbedo;
        let _e414 = unnamed.materialBaseColor;
        let _e417 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e412 * _e414.xyz), vec3(_e417));
        let _e420 = ibl_n;
        let _e421 = ibl_v;
        NdotV = max(dot(_e420, _e421), 0f);
        let _e424 = NdotV;
        param_12 = _e424;
        let _e425 = F0_1;
        param_13 = _e425;
        let _e426 = roughness_1;
        param_14 = _e426;
        let _e427 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_12), (&param_13), (&param_14));
        F_amb = _e427;
        let _e428 = ibl_v;
        let _e430 = ibl_n;
        R = reflect(-(_e428), _e430);
        let _e434 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e434, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e436 = environmentBlend;
        if (_e436 < 1f) {
            let _e438 = R;
            let _e439 = roughness_1;
            let _e440 = textureNumLevels(previousRadianceCube);
            let _e445 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e438, (_e439 * f32((i32(_e440) - 1i))));
            previousPrefiltered = _e445.xyz;
        }
        let _e447 = previousPrefiltered;
        prefiltered = _e447;
        let _e448 = environmentBlend;
        if (_e448 > 0f) {
            let _e450 = R;
            let _e451 = roughness_1;
            let _e452 = textureNumLevels(radianceCube);
            let _e457 = textureSampleLevel(radianceCube, radianceCube_sampler, _e450, (_e451 * f32((i32(_e452) - 1i))));
            currentPrefiltered = _e457.xyz;
            let _e459 = environmentBlend;
            if (_e459 == 1f) {
                let _e461 = currentPrefiltered;
                local_2 = _e461;
            } else {
                let _e462 = previousPrefiltered;
                let _e463 = currentPrefiltered;
                let _e464 = environmentBlend;
                local_2 = mix(_e462, _e463, vec3(_e464));
            }
            let _e467 = local_2;
            prefiltered = _e467;
        }
        let _e468 = NdotV;
        let _e469 = roughness_1;
        let _e471 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e468, _e469), 0f);
        envBRDF = _e471.xy;
        let _e473 = prefiltered;
        let _e474 = F_amb;
        let _e476 = envBRDF[0u];
        let _e479 = envBRDF[1u];
        let _e483 = ao;
        specularIBL = ((_e473 * ((_e474 * _e476) + vec3(_e479))) * _e483);
        let _e485 = gl_FragCoord_1;
        let _e487 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e485.xy / vec2<f32>(vec2<i32>(_e487)));
        let _e494 = unnamed.packed_indices[2i][3u];
        if (_e494 != 0u) {
            let _e496 = gtaoUV;
            let _e497 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e496, 0f);
            local_3 = _e497.x;
        } else {
            local_3 = 1f;
        }
        let _e499 = local_3;
        gtao_vis = _e499;
        let _e500 = gtao_vis;
        let _e501 = specularIBL;
        specularIBL = (_e501 * _e500);
        let _e503 = specularIBL;
        let _e504 = base;
        let _e506 = (_e504.xyz + _e503);
        base[0u] = _e506.x;
        base[1u] = _e506.y;
        base[2u] = _e506.z;
    }
    let _e513 = wired_advanced_fog_enabled_u0028_();
    if _e513 {
        let _e514 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e514;
        let _e515 = base;
        let _e518 = unnamed.advancedFogColorDensity;
        let _e520 = fogAmount;
        let _e522 = mix(_e515.xyz, _e518.xyz, vec3(_e520));
        base[0u] = _e522.x;
        base[1u] = _e522.y;
        base[2u] = _e522.z;
    }
    if override_type_3_9 {
        let _e530 = base[3u];
        if (_e530 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e532 = base;
            let _e534 = base;
            if (dot(_e532.xyz, _e534.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e538 = base;
    out_color = _e538;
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
