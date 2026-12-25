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
var<private> frag_color0In_1: vec4<f32>;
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

    let _e105 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e105 + 0.5f));
    let _e110 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e112 = fogType;
    let _e115 = fogType;
    return (((_e110 > 0.5f) && (_e112 >= 1i)) && (_e115 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e105 = wired_advanced_fog_enabled_u0028_();
    if !(_e105) {
        return 0f;
    }
    let _e108 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e108, 0.000001f));
    let _e113 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e113 + 0.5f));
    let _e116 = fogType_1;
    if (_e116 == 1i) {
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e120 <= 0f) {
            return 0f;
        }
        let _e122 = viewDepth;
        let _e125 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e122 / _e125), 0f, 1f);
    }
    let _e130 = unnamed.advancedFogColorDensity[3u];
    let _e132 = viewDepth;
    opticalDepth = (max(_e130, 0f) * _e132);
    let _e134 = fogType_1;
    if (_e134 == 2i) {
        let _e136 = opticalDepth;
        return clamp((1f - exp(-(_e136))), 0f, 1f);
    }
    let _e141 = opticalDepth;
    let _e142 = opticalDepth;
    return clamp((1f - exp(-((_e141 * _e142)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e108 = (*cosTheta);
    t = (1f - _e108);
    let _e110 = t;
    let _e111 = t;
    t2_ = (_e110 * _e111);
    let _e113 = (*roughness);
    let _e116 = (*F0_);
    Fmax = max(vec3((1f - _e113)), _e116);
    let _e118 = (*F0_);
    let _e119 = Fmax;
    let _e120 = (*F0_);
    let _e122 = t2_;
    let _e123 = t2_;
    let _e125 = t;
    return (_e118 + ((_e119 - _e120) * ((_e122 * _e123) * _e125)));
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

    let _e115 = (*hist)[1u];
    let _e116 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e115 * _e116) - 1f))));
    let _e123 = (*hist)[0u];
    raw = clamp(_e123, 0f, 1f);
    let _e125 = raw;
    let _e126 = raw;
    let _e130 = confidence;
    v = mix(1f, (_e125 * (0.35f + (0.65f * _e126))), _e130);
    let _e132 = (*tint);
    c = clamp(_e132, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e134 = c;
    let _e137 = v;
    let _e139 = c;
    let _e143 = v;
    let _e145 = c;
    let _e149 = v;
    bounce = (((((((((_e134 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e137) - (_e139 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e143) + (_e145 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e149);
    let _e151 = (*baked);
    light = dot(_e151, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e153 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e153)));
    let _e157 = weight;
    let _e159 = v;
    let _e161 = v;
    gain = (1f - (((0.72f * _e157) * _e159) * (1f - _e161)));
    let _e165 = gain;
    let _e166 = bounce;
    let _e167 = v;
    let _e170 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e166, vec3(_e167), vec3<f32>(1f, 1f, 1f)), vec3(_e170)) * _e165);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e105 = (*rgb);
    let _e108 = unnamed.worldLightParams[0u];
    boosted = (_e105 * _e108);
    let _e111 = boosted[0u];
    let _e113 = boosted[1u];
    let _e115 = boosted[2u];
    peak = max(_e111, max(_e113, _e115));
    let _e118 = peak;
    if (_e118 > 1f) {
        let _e120 = peak;
        let _e121 = boosted;
        boosted = (_e121 / vec3(_e120));
    }
    let _e124 = boosted;
    return _e124;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e106 = (*c_1);
    (*c_1) = max(_e106, vec3<f32>(0f, 0f, 0f));
    let _e108 = (*c_1);
    cutoff = (_e108 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e110 = (*c_1);
    lo = (_e110 / vec3(12.92f));
    let _e113 = (*c_1);
    hi = pow(((_e113 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e118 = hi;
    let _e119 = lo;
    let _e120 = cutoff;
    return mix(_e118, _e119, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e120));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e108 = (*role);
    let _e110 = (*role);
    let _e115 = unnamed.packed_indices[(_e108 / 4u)][(_e110 % 4u)];
    let _e118 = (*role);
    let _e120 = (*role);
    let _e125 = unnamed.packed_indices[(_e118 / 4u)][(_e120 % 4u)];
    let _e130 = (*uv);
    let _e131 = textureSample(wired_bindless_images[(_e115 & 4095u)], wired_bindless_samplers[((_e125 >> bitcast<u32>(12i)) & 255u)], _e130);
    c_2 = _e131;
    let _e132 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e132))) == 0i) {
        let _e137 = c_2;
        param = _e137.xyz;
        let _e139 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e139.x;
        c_2[1u] = _e139.y;
        c_2[2u] = _e139.z;
    }
    let _e146 = (*slot);
    if (lightmap_slot == (_e146 + 1i)) {
        let _e149 = c_2;
        param_1 = _e149.xyz;
        let _e151 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e151.x;
        c_2[1u] = _e151.y;
        c_2[2u] = _e151.z;
    }
    let _e158 = c_2;
    return _e158;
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;
    var param_12: f32;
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
    var param_13: f32;
    var param_14: vec3<f32>;
    var param_15: f32;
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
    var phi_518_: bool;
    var phi_622_: bool;

    let _e155 = frag_color0In_1;
    param_2 = _e155.xyz;
    let _e157 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e159 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e157.x, _e157.y, _e157.z, _e159);
    param_3 = 0u;
    let _e164 = frag_tex_coord0_1;
    param_4 = _e164;
    param_5 = 0i;
    let _e165 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e165;
    param_6 = 1u;
    let _e166 = frag_tex_coord1_1;
    param_7 = _e166;
    param_8 = 1i;
    let _e167 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_6), (&param_7), (&param_8));
    sampledColor1_ = _e167;
    if override_type_3_ {
        let _e168 = sampledColor1_;
        local = _e168.xyz;
    } else {
        let _e170 = sampledColor0_;
        local = _e170.xyz;
    }
    let _e172 = local;
    materialAlbedo = _e172;
    let _e173 = sampledColor0_;
    let _e174 = frag_color0_;
    color0_ = (_e173 * _e174);
    if override_type_3_1 {
        let _e176 = sampledColor1_;
        color1_ = _e176;
        let _e177 = color0_;
        let _e179 = color1_;
        let _e181 = (_e177.xyz + _e179.xyz);
        let _e183 = color0_[3u];
        let _e185 = color1_[3u];
        base = vec4<f32>(_e181.x, _e181.y, _e181.z, (_e183 * _e185));
    } else {
        if override_type_3_2 {
            let _e191 = sampledColor1_;
            let _e192 = frag_color0_;
            color1_1 = (_e191 * _e192);
            let _e194 = color0_;
            let _e196 = color1_1;
            let _e198 = (_e194.xyz + _e196.xyz);
            let _e200 = color0_[3u];
            let _e202 = color1_1[3u];
            base = vec4<f32>(_e198.x, _e198.y, _e198.z, (_e200 * _e202));
        } else {
            let _e208 = sampledColor1_;
            color1_2 = _e208;
            let _e209 = color0_;
            let _e211 = color1_2;
            let _e213 = (_e209.xyz * _e211.xyz);
            base[0u] = _e213.x;
            base[1u] = _e213.y;
            base[2u] = _e213.z;
            let _e221 = color0_[3u];
            let _e223 = color1_2[3u];
            base[3u] = (_e221 * _e223);
        }
    }
    phi_518_ = override_type_3_3;
    if override_type_3_3 {
        let _e227 = unnamed.worldLightParams;
        phi_518_ = any((_e227.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e232 = phi_518_;
    if _e232 {
        let _e235 = unnamed.worldLightParams[1u];
        wetness = clamp(_e235, 0f, 1f);
        let _e239 = unnamed.worldLightParams[2u];
        frost = clamp(_e239, 0f, 1f);
        let _e241 = base;
        luminance = dot(_e241.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e244 = wetness;
        let _e246 = base;
        let _e248 = (_e246.xyz * mix(1f, 0.82f, _e244));
        base[0u] = _e248.x;
        base[1u] = _e248.y;
        base[2u] = _e248.z;
        let _e255 = base;
        let _e257 = luminance;
        let _e259 = luminance;
        let _e261 = luminance;
        let _e263 = frost;
        let _e266 = mix(_e255.xyz, vec3<f32>((_e257 * 0.88f), (_e259 * 0.94f), _e261), vec3((_e263 * 0.55f)));
        base[0u] = _e266.x;
        base[1u] = _e266.y;
        base[2u] = _e266.z;
        let _e273 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e273).z);
        let _e279 = unnamed.worldLightParams[3u];
        let _e281 = upward;
        snowCoverage = (clamp(_e279, 0f, 1f) * _e281);
        let _e283 = base;
        let _e285 = snowCoverage;
        let _e288 = mix(_e283.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e285 * 0.82f)));
        base[0u] = _e288.x;
        base[1u] = _e288.y;
        base[2u] = _e288.z;
    }
    let _e297 = unnamed.materialFactors[0u];
    if (_e297 >= 0f) {
        let _e300 = unnamed.materialBaseColor;
        let _e301 = base;
        base = (_e301 * _e300);
    }
    let _e306 = unnamed.packed_indices[2i][3u];
    let _e308 = ((_e306 != 0u) && override_type_3_4);
    phi_622_ = _e308;
    if _e308 {
        let _e309 = textureDimensions(gtaoMap, 0i);
        phi_622_ = (vec2<i32>(_e309).x > 8i);
    }
    let _e314 = phi_622_;
    if _e314 {
        let _e315 = sampledColor0_;
        tint_1 = _e315.xyz;
        if override_type_3_5 {
            let _e317 = sampledColor1_;
            tint_1 = _e317.xyz;
        }
        let _e319 = sampledColor0_;
        baked_1 = _e319.xyz;
        if override_type_3_6 {
            let _e321 = sampledColor1_;
            baked_1 = _e321.xyz;
        }
        let _e323 = gl_FragCoord_1;
        let _e326 = textureLoad(gtaoMap, vec2<i32>(_e323.xy), 0i);
        let _e327 = tint_1;
        param_9 = _e327;
        let _e328 = baked_1;
        param_10 = _e328;
        param_11 = _e326.xy;
        let _e331 = gl_FragCoord_1[3u];
        param_12 = _e331;
        let _e332 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
        let _e333 = base;
        let _e335 = (_e333.xyz * _e332);
        base[0u] = _e335.x;
        base[1u] = _e335.y;
        base[2u] = _e335.z;
    }
    let _e342 = color0_;
    let _e345 = unnamed.emissionRadiance;
    let _e348 = base;
    let _e350 = (_e348.xyz + (_e342.xyz * _e345.xyz));
    base[0u] = _e350.x;
    base[1u] = _e350.y;
    base[2u] = _e350.z;
    if override_type_3_7 {
        if override_type_3_8 {
            let _e360 = unnamed.packed_indices[2i][0u];
            let _e366 = unnamed.packed_indices[2i][0u];
            let _e371 = frag_tex_coord0_1;
            let _e372 = textureSample(wired_bindless_images[(_e360 & 4095u)], wired_bindless_samplers[((_e366 >> bitcast<u32>(12i)) & 255u)], _e371);
            local_1 = _e372.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e374 = local_1;
        orm = _e374;
        let _e376 = orm[0u];
        let _e379 = unnamed.materialFactors[2u];
        ao = mix(1f, _e376, clamp(_e379, 0f, 1f));
        let _e383 = orm[1u];
        let _e386 = unnamed.materialFactors[1u];
        let _e390 = unnamed.worldLightParams[1u];
        let _e395 = unnamed.worldLightParams[2u];
        let _e400 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e383 * _e386) - (0.35f * _e390)) + (0.3f * _e395)) + (0.4f * _e400)), 0.04f, 1f);
        let _e405 = orm[2u];
        let _e408 = unnamed.materialFactors[0u];
        metalness = clamp((_e405 * _e408), 0f, 1f);
        let _e411 = ibl_N_1;
        ibl_n = normalize(_e411);
        let _e413 = ibl_V_1;
        ibl_v = normalize(_e413);
        let _e415 = materialAlbedo;
        let _e417 = unnamed.materialBaseColor;
        let _e420 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e415 * _e417.xyz), vec3(_e420));
        let _e423 = ibl_n;
        let _e424 = ibl_v;
        NdotV = max(dot(_e423, _e424), 0f);
        let _e427 = NdotV;
        param_13 = _e427;
        let _e428 = F0_1;
        param_14 = _e428;
        let _e429 = roughness_1;
        param_15 = _e429;
        let _e430 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_13), (&param_14), (&param_15));
        F_amb = _e430;
        let _e431 = ibl_v;
        let _e433 = ibl_n;
        R = reflect(-(_e431), _e433);
        let _e437 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e437, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e439 = environmentBlend;
        if (_e439 < 1f) {
            let _e441 = R;
            let _e442 = roughness_1;
            let _e443 = textureNumLevels(previousRadianceCube);
            let _e448 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e441, (_e442 * f32((i32(_e443) - 1i))));
            previousPrefiltered = _e448.xyz;
        }
        let _e450 = previousPrefiltered;
        prefiltered = _e450;
        let _e451 = environmentBlend;
        if (_e451 > 0f) {
            let _e453 = R;
            let _e454 = roughness_1;
            let _e455 = textureNumLevels(radianceCube);
            let _e460 = textureSampleLevel(radianceCube, radianceCube_sampler, _e453, (_e454 * f32((i32(_e455) - 1i))));
            currentPrefiltered = _e460.xyz;
            let _e462 = environmentBlend;
            if (_e462 == 1f) {
                let _e464 = currentPrefiltered;
                local_2 = _e464;
            } else {
                let _e465 = previousPrefiltered;
                let _e466 = currentPrefiltered;
                let _e467 = environmentBlend;
                local_2 = mix(_e465, _e466, vec3(_e467));
            }
            let _e470 = local_2;
            prefiltered = _e470;
        }
        let _e471 = NdotV;
        let _e472 = roughness_1;
        let _e474 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e471, _e472), 0f);
        envBRDF = _e474.xy;
        let _e476 = prefiltered;
        let _e477 = F_amb;
        let _e479 = envBRDF[0u];
        let _e482 = envBRDF[1u];
        let _e486 = ao;
        specularIBL = ((_e476 * ((_e477 * _e479) + vec3(_e482))) * _e486);
        let _e488 = gl_FragCoord_1;
        let _e490 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e488.xy / vec2<f32>(vec2<i32>(_e490)));
        let _e497 = unnamed.packed_indices[2i][3u];
        if (_e497 != 0u) {
            let _e499 = gtaoUV;
            let _e500 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e499, 0f);
            local_3 = _e500.x;
        } else {
            local_3 = 1f;
        }
        let _e502 = local_3;
        gtao_vis = _e502;
        let _e503 = gtao_vis;
        let _e504 = specularIBL;
        specularIBL = (_e504 * _e503);
        let _e506 = specularIBL;
        let _e507 = base;
        let _e509 = (_e507.xyz + _e506);
        base[0u] = _e509.x;
        base[1u] = _e509.y;
        base[2u] = _e509.z;
    }
    let _e516 = wired_advanced_fog_enabled_u0028_();
    if _e516 {
        let _e517 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e517;
        let _e518 = base;
        let _e521 = unnamed.advancedFogColorDensity;
        let _e523 = fogAmount;
        let _e525 = mix(_e518.xyz, _e521.xyz, vec3(_e523));
        base[0u] = _e525.x;
        base[1u] = _e525.y;
        base[2u] = _e525.z;
    }
    if override_type_3_9 {
        let _e533 = base[3u];
        if (_e533 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e535 = base;
            let _e537 = base;
            if (dot(_e535.xyz, _e537.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e541 = base;
    out_color = _e541;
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
