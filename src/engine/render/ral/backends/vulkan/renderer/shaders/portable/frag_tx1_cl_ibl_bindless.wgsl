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
override override_type_3_3: bool = (override_type_3_1 || override_type_3_2);
override override_type_3_4: bool = (tex_mode == 3i);
override override_type_3_5: bool = (tex_mode == 4i);
override override_type_3_6: bool = (tex_mode == 5i);
override override_type_3_7: bool = (tex_mode == 6i);
override override_type_3_8: bool = (tex_mode == 7i);
override override_type_3_9: bool = (lightmap_slot != 0i);
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_10: bool = (ibl_enabled != 0i);
override override_type_3_11: bool = (ibl_enabled == 1i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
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

    let _e97 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e97 + 0.5f));
    let _e102 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e104 = fogType;
    let _e107 = fogType;
    return (((_e102 > 0.5f) && (_e104 >= 1i)) && (_e107 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e97 = wired_advanced_fog_enabled_u0028_();
    if !(_e97) {
        return 0f;
    }
    let _e100 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e100, 0.000001f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e105 + 0.5f));
    let _e108 = fogType_1;
    if (_e108 == 1i) {
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e112 <= 0f) {
            return 0f;
        }
        let _e114 = viewDepth;
        let _e117 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e114 / _e117), 0f, 1f);
    }
    let _e122 = unnamed.advancedFogColorDensity[3u];
    let _e124 = viewDepth;
    opticalDepth = (max(_e122, 0f) * _e124);
    let _e126 = fogType_1;
    if (_e126 == 2i) {
        let _e128 = opticalDepth;
        return clamp((1f - exp(-(_e128))), 0f, 1f);
    }
    let _e133 = opticalDepth;
    let _e134 = opticalDepth;
    return clamp((1f - exp(-((_e133 * _e134)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e100 = (*cosTheta);
    t = (1f - _e100);
    let _e102 = t;
    let _e103 = t;
    t2_ = (_e102 * _e103);
    let _e105 = (*roughness);
    let _e108 = (*F0_);
    Fmax = max(vec3((1f - _e105)), _e108);
    let _e110 = (*F0_);
    let _e111 = Fmax;
    let _e112 = (*F0_);
    let _e114 = t2_;
    let _e115 = t2_;
    let _e117 = t;
    return (_e110 + ((_e111 - _e112) * ((_e114 * _e115) * _e117)));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e97 = (*rgb);
    let _e100 = unnamed.worldLightParams[0u];
    boosted = (_e97 * _e100);
    let _e103 = boosted[0u];
    let _e105 = boosted[1u];
    let _e107 = boosted[2u];
    peak = max(_e103, max(_e105, _e107));
    let _e110 = peak;
    if (_e110 > 1f) {
        let _e112 = peak;
        let _e113 = boosted;
        boosted = (_e113 / vec3(_e112));
    }
    let _e116 = boosted;
    return _e116;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e98 = (*c);
    (*c) = max(_e98, vec3<f32>(0f, 0f, 0f));
    let _e100 = (*c);
    cutoff = (_e100 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e102 = (*c);
    lo = (_e102 / vec3(12.92f));
    let _e105 = (*c);
    hi = pow(((_e105 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e110 = hi;
    let _e111 = lo;
    let _e112 = cutoff;
    return mix(_e110, _e111, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e112));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e122 = (*uv);
    let _e123 = textureSample(wired_bindless_images[(_e107 & 4095u)], wired_bindless_samplers[((_e117 >> bitcast<u32>(12i)) & 255u)], _e122);
    c_1 = _e123;
    let _e124 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e124))) == 0i) {
        let _e129 = c_1;
        param = _e129.xyz;
        let _e131 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e131.x;
        c_1[1u] = _e131.y;
        c_1[2u] = _e131.z;
    }
    let _e138 = (*slot);
    if (lightmap_slot == (_e138 + 1i)) {
        let _e141 = c_1;
        param_1 = _e141.xyz;
        let _e143 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e143.x;
        c_1[1u] = _e143.y;
        c_1[2u] = _e143.z;
    }
    let _e150 = c_1;
    return _e150;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_3: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_4: u32;
    var param_5: vec2<f32>;
    var param_6: i32;
    var sampledColor1_: vec4<f32>;
    var param_7: u32;
    var param_8: vec2<f32>;
    var param_9: i32;
    var materialAlbedo: vec3<f32>;
    var local: vec3<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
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
    var param_10: f32;
    var param_11: vec3<f32>;
    var param_12: f32;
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
    var phi_525_: bool;

    let _e146 = frag_color0In_1;
    param_2 = _e146.xyz;
    let _e148 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e150 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e148.x, _e148.y, _e148.z, _e150);
    let _e155 = frag_color1In_1;
    param_3 = _e155.xyz;
    let _e157 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e159 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e157.x, _e157.y, _e157.z, _e159);
    param_4 = 0u;
    let _e164 = frag_tex_coord0_1;
    param_5 = _e164;
    param_6 = 0i;
    let _e165 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    sampledColor0_ = _e165;
    param_7 = 1u;
    let _e166 = frag_tex_coord1_1;
    param_8 = _e166;
    param_9 = 1i;
    let _e167 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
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
    if override_type_3_3 {
        let _e176 = sampledColor1_;
        let _e177 = frag_color1_;
        color1_ = (_e176 * _e177);
        let _e179 = color0_;
        let _e181 = color1_;
        let _e183 = (_e179.xyz + _e181.xyz);
        let _e185 = color0_[3u];
        let _e187 = color1_[3u];
        base = vec4<f32>(_e183.x, _e183.y, _e183.z, (_e185 * _e187));
    } else {
        if override_type_3_4 {
            let _e193 = sampledColor1_;
            let _e194 = frag_color1_;
            color1_1 = (_e193 * _e194);
            let _e197 = color0_[3u];
            let _e198 = color0_;
            color0_ = (_e198 * _e197);
            let _e201 = color1_1[3u];
            let _e202 = color1_1;
            color1_1 = (_e202 * _e201);
            let _e204 = color0_;
            let _e206 = color1_1;
            let _e208 = (_e204.xyz + _e206.xyz);
            let _e210 = color0_[3u];
            let _e212 = color1_1[3u];
            base = vec4<f32>(_e208.x, _e208.y, _e208.z, (_e210 * _e212));
        } else {
            if override_type_3_5 {
                let _e218 = sampledColor1_;
                let _e219 = frag_color1_;
                color1_2 = (_e218 * _e219);
                let _e222 = color0_[3u];
                let _e224 = color0_;
                color0_ = (_e224 * (1f - _e222));
                let _e227 = color1_2[3u];
                let _e229 = color1_2;
                color1_2 = (_e229 * (1f - _e227));
                let _e231 = color0_;
                let _e233 = color1_2;
                let _e235 = (_e231.xyz + _e233.xyz);
                let _e237 = color0_[3u];
                let _e239 = color1_2[3u];
                base = vec4<f32>(_e235.x, _e235.y, _e235.z, (_e237 * _e239));
            } else {
                if override_type_3_6 {
                    let _e245 = sampledColor1_;
                    let _e246 = frag_color1_;
                    color1_3 = (_e245 * _e246);
                    let _e248 = color0_;
                    let _e249 = color1_3;
                    let _e251 = color1_3[3u];
                    base = mix(_e248, _e249, vec4(_e251));
                } else {
                    if override_type_3_7 {
                        let _e254 = sampledColor1_;
                        let _e255 = frag_color1_;
                        color1_4 = (_e254 * _e255);
                        let _e257 = color1_4;
                        let _e258 = color0_;
                        let _e260 = color1_4[3u];
                        base = mix(_e257, _e258, vec4(_e260));
                    } else {
                        if override_type_3_8 {
                            let _e263 = sampledColor1_;
                            let _e264 = frag_color1_;
                            color1_5 = (_e263 * _e264);
                            let _e266 = color1_5;
                            let _e268 = color1_5[3u];
                            let _e271 = color0_;
                            base = ((_e266 + vec4(_e268)) * _e271);
                        } else {
                            let _e273 = sampledColor1_;
                            let _e274 = frag_color1_;
                            color1_6 = (_e273 * _e274);
                            let _e276 = color0_;
                            let _e278 = color1_6;
                            let _e280 = (_e276.xyz * _e278.xyz);
                            base[0u] = _e280.x;
                            base[1u] = _e280.y;
                            base[2u] = _e280.z;
                            let _e288 = color0_[3u];
                            let _e290 = color1_6[3u];
                            base[3u] = (_e288 * _e290);
                        }
                    }
                }
            }
        }
    }
    phi_525_ = override_type_3_9;
    if override_type_3_9 {
        let _e294 = unnamed.worldLightParams;
        phi_525_ = any((_e294.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e299 = phi_525_;
    if _e299 {
        let _e302 = unnamed.worldLightParams[1u];
        wetness = clamp(_e302, 0f, 1f);
        let _e306 = unnamed.worldLightParams[2u];
        frost = clamp(_e306, 0f, 1f);
        let _e308 = base;
        luminance = dot(_e308.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e311 = wetness;
        let _e313 = base;
        let _e315 = (_e313.xyz * mix(1f, 0.82f, _e311));
        base[0u] = _e315.x;
        base[1u] = _e315.y;
        base[2u] = _e315.z;
        let _e322 = base;
        let _e324 = luminance;
        let _e326 = luminance;
        let _e328 = luminance;
        let _e330 = frost;
        let _e333 = mix(_e322.xyz, vec3<f32>((_e324 * 0.88f), (_e326 * 0.94f), _e328), vec3((_e330 * 0.55f)));
        base[0u] = _e333.x;
        base[1u] = _e333.y;
        base[2u] = _e333.z;
        let _e340 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e340).z);
        let _e346 = unnamed.worldLightParams[3u];
        let _e348 = upward;
        snowCoverage = (clamp(_e346, 0f, 1f) * _e348);
        let _e350 = base;
        let _e352 = snowCoverage;
        let _e355 = mix(_e350.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e352 * 0.82f)));
        base[0u] = _e355.x;
        base[1u] = _e355.y;
        base[2u] = _e355.z;
    }
    let _e364 = unnamed.materialFactors[0u];
    if (_e364 >= 0f) {
        let _e367 = unnamed.materialBaseColor;
        let _e368 = base;
        base = (_e368 * _e367);
    }
    let _e370 = color0_;
    let _e373 = unnamed.emissionRadiance;
    let _e376 = base;
    let _e378 = (_e376.xyz + (_e370.xyz * _e373.xyz));
    base[0u] = _e378.x;
    base[1u] = _e378.y;
    base[2u] = _e378.z;
    if override_type_3_10 {
        if override_type_3_11 {
            let _e388 = unnamed.packed_indices[2i][0u];
            let _e394 = unnamed.packed_indices[2i][0u];
            let _e399 = frag_tex_coord0_1;
            let _e400 = textureSample(wired_bindless_images[(_e388 & 4095u)], wired_bindless_samplers[((_e394 >> bitcast<u32>(12i)) & 255u)], _e399);
            local_1 = _e400.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e402 = local_1;
        orm = _e402;
        let _e404 = orm[0u];
        let _e407 = unnamed.materialFactors[2u];
        ao = mix(1f, _e404, clamp(_e407, 0f, 1f));
        let _e411 = orm[1u];
        let _e414 = unnamed.materialFactors[1u];
        let _e418 = unnamed.worldLightParams[1u];
        let _e423 = unnamed.worldLightParams[2u];
        let _e428 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e411 * _e414) - (0.35f * _e418)) + (0.3f * _e423)) + (0.4f * _e428)), 0.04f, 1f);
        let _e433 = orm[2u];
        let _e436 = unnamed.materialFactors[0u];
        metalness = clamp((_e433 * _e436), 0f, 1f);
        let _e439 = ibl_N_1;
        ibl_n = normalize(_e439);
        let _e441 = ibl_V_1;
        ibl_v = normalize(_e441);
        let _e443 = materialAlbedo;
        let _e445 = unnamed.materialBaseColor;
        let _e448 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e443 * _e445.xyz), vec3(_e448));
        let _e451 = ibl_n;
        let _e452 = ibl_v;
        NdotV = max(dot(_e451, _e452), 0f);
        let _e455 = NdotV;
        param_10 = _e455;
        let _e456 = F0_1;
        param_11 = _e456;
        let _e457 = roughness_1;
        param_12 = _e457;
        let _e458 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_10), (&param_11), (&param_12));
        F_amb = _e458;
        let _e459 = ibl_v;
        let _e461 = ibl_n;
        R = reflect(-(_e459), _e461);
        let _e465 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e465, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e467 = environmentBlend;
        if (_e467 < 1f) {
            let _e469 = R;
            let _e470 = roughness_1;
            let _e471 = textureNumLevels(previousRadianceCube);
            let _e476 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e469, (_e470 * f32((i32(_e471) - 1i))));
            previousPrefiltered = _e476.xyz;
        }
        let _e478 = previousPrefiltered;
        prefiltered = _e478;
        let _e479 = environmentBlend;
        if (_e479 > 0f) {
            let _e481 = R;
            let _e482 = roughness_1;
            let _e483 = textureNumLevels(radianceCube);
            let _e488 = textureSampleLevel(radianceCube, radianceCube_sampler, _e481, (_e482 * f32((i32(_e483) - 1i))));
            currentPrefiltered = _e488.xyz;
            let _e490 = environmentBlend;
            if (_e490 == 1f) {
                let _e492 = currentPrefiltered;
                local_2 = _e492;
            } else {
                let _e493 = previousPrefiltered;
                let _e494 = currentPrefiltered;
                let _e495 = environmentBlend;
                local_2 = mix(_e493, _e494, vec3(_e495));
            }
            let _e498 = local_2;
            prefiltered = _e498;
        }
        let _e499 = NdotV;
        let _e500 = roughness_1;
        let _e502 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e499, _e500), 0f);
        envBRDF = _e502.xy;
        let _e504 = prefiltered;
        let _e505 = F_amb;
        let _e507 = envBRDF[0u];
        let _e510 = envBRDF[1u];
        let _e514 = ao;
        specularIBL = ((_e504 * ((_e505 * _e507) + vec3(_e510))) * _e514);
        let _e516 = gl_FragCoord_1;
        let _e518 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e516.xy / vec2<f32>(vec2<i32>(_e518)));
        let _e522 = gtaoUV;
        let _e523 = textureSample(gtaoMap, gtaoMap_sampler, _e522);
        gtao_vis = _e523.x;
        let _e525 = gtao_vis;
        let _e526 = specularIBL;
        specularIBL = (_e526 * _e525);
        let _e528 = specularIBL;
        let _e529 = base;
        let _e531 = (_e529.xyz + _e528);
        base[0u] = _e531.x;
        base[1u] = _e531.y;
        base[2u] = _e531.z;
    }
    let _e538 = wired_advanced_fog_enabled_u0028_();
    if _e538 {
        let _e539 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e539;
        let _e540 = base;
        let _e543 = unnamed.advancedFogColorDensity;
        let _e545 = fogAmount;
        let _e547 = mix(_e540.xyz, _e543.xyz, vec3(_e545));
        base[0u] = _e547.x;
        base[1u] = _e547.y;
        base[2u] = _e547.z;
    }
    if override_type_3_12 {
        let _e555 = base[3u];
        if (_e555 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e557 = base;
            let _e559 = base;
            if (dot(_e557.xyz, _e559.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e563 = base;
    out_color = _e563;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e15 = out_color;
    return _e15;
}
