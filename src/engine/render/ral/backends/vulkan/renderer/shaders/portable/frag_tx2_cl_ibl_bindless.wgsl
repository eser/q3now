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
var<private> frag_color2In_1: vec4<f32>;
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

    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e99 + 0.5f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e106 = fogType;
    let _e109 = fogType;
    return (((_e104 > 0.5f) && (_e106 >= 1i)) && (_e109 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e99 = wired_advanced_fog_enabled_u0028_();
    if !(_e99) {
        return 0f;
    }
    let _e102 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e102, 0.000001f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e107 + 0.5f));
    let _e110 = fogType_1;
    if (_e110 == 1i) {
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e114 <= 0f) {
            return 0f;
        }
        let _e116 = viewDepth;
        let _e119 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e116 / _e119), 0f, 1f);
    }
    let _e124 = unnamed.advancedFogColorDensity[3u];
    let _e126 = viewDepth;
    opticalDepth = (max(_e124, 0f) * _e126);
    let _e128 = fogType_1;
    if (_e128 == 2i) {
        let _e130 = opticalDepth;
        return clamp((1f - exp(-(_e130))), 0f, 1f);
    }
    let _e135 = opticalDepth;
    let _e136 = opticalDepth;
    return clamp((1f - exp(-((_e135 * _e136)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e102 = (*cosTheta);
    t = (1f - _e102);
    let _e104 = t;
    let _e105 = t;
    t2_ = (_e104 * _e105);
    let _e107 = (*roughness);
    let _e110 = (*F0_);
    Fmax = max(vec3((1f - _e107)), _e110);
    let _e112 = (*F0_);
    let _e113 = Fmax;
    let _e114 = (*F0_);
    let _e116 = t2_;
    let _e117 = t2_;
    let _e119 = t;
    return (_e112 + ((_e113 - _e114) * ((_e116 * _e117) * _e119)));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e99 = (*rgb);
    let _e102 = unnamed.worldLightParams[0u];
    boosted = (_e99 * _e102);
    let _e105 = boosted[0u];
    let _e107 = boosted[1u];
    let _e109 = boosted[2u];
    peak = max(_e105, max(_e107, _e109));
    let _e112 = peak;
    if (_e112 > 1f) {
        let _e114 = peak;
        let _e115 = boosted;
        boosted = (_e115 / vec3(_e114));
    }
    let _e118 = boosted;
    return _e118;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e100 = (*c);
    (*c) = max(_e100, vec3<f32>(0f, 0f, 0f));
    let _e102 = (*c);
    cutoff = (_e102 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e104 = (*c);
    lo = (_e104 / vec3(12.92f));
    let _e107 = (*c);
    hi = pow(((_e107 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e112 = hi;
    let _e113 = lo;
    let _e114 = cutoff;
    return mix(_e112, _e113, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e114));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e102 = (*role);
    let _e104 = (*role);
    let _e109 = unnamed.packed_indices[(_e102 / 4u)][(_e104 % 4u)];
    let _e112 = (*role);
    let _e114 = (*role);
    let _e119 = unnamed.packed_indices[(_e112 / 4u)][(_e114 % 4u)];
    let _e124 = (*uv);
    let _e125 = textureSample(wired_bindless_images[(_e109 & 4095u)], wired_bindless_samplers[((_e119 >> bitcast<u32>(12i)) & 255u)], _e124);
    c_1 = _e125;
    let _e126 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e126))) == 0i) {
        let _e131 = c_1;
        param = _e131.xyz;
        let _e133 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e133.x;
        c_1[1u] = _e133.y;
        c_1[2u] = _e133.z;
    }
    let _e140 = (*slot);
    if (lightmap_slot == (_e140 + 1i)) {
        let _e143 = c_1;
        param_1 = _e143.xyz;
        let _e145 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e145.x;
        c_1[1u] = _e145.y;
        c_1[2u] = _e145.z;
    }
    let _e152 = c_1;
    return _e152;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_3: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_4: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_5: u32;
    var param_6: vec2<f32>;
    var param_7: i32;
    var sampledColor1_: vec4<f32>;
    var param_8: u32;
    var param_9: vec2<f32>;
    var param_10: i32;
    var sampledColor2_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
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
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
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
    var param_14: f32;
    var param_15: vec3<f32>;
    var param_16: f32;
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
    var phi_621_: bool;

    let _e161 = frag_color0In_1;
    param_2 = _e161.xyz;
    let _e163 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e165 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e163.x, _e163.y, _e163.z, _e165);
    let _e170 = frag_color1In_1;
    param_3 = _e170.xyz;
    let _e172 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e174 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e172.x, _e172.y, _e172.z, _e174);
    let _e179 = frag_color2In_1;
    param_4 = _e179.xyz;
    let _e181 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    let _e183 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e181.x, _e181.y, _e181.z, _e183);
    param_5 = 0u;
    let _e188 = frag_tex_coord0_1;
    param_6 = _e188;
    param_7 = 0i;
    let _e189 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor0_ = _e189;
    param_8 = 1u;
    let _e190 = frag_tex_coord1_1;
    param_9 = _e190;
    param_10 = 1i;
    let _e191 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor1_ = _e191;
    param_11 = 2u;
    let _e192 = frag_tex_coord2_1;
    param_12 = _e192;
    param_13 = 2i;
    let _e193 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor2_ = _e193;
    if override_type_3_ {
        let _e194 = sampledColor1_;
        local = _e194.xyz;
    } else {
        let _e196 = sampledColor0_;
        local = _e196.xyz;
    }
    let _e198 = local;
    materialAlbedo = _e198;
    let _e199 = sampledColor0_;
    let _e200 = frag_color0_;
    color0_ = (_e199 * _e200);
    if override_type_3_3 {
        let _e202 = sampledColor1_;
        let _e203 = frag_color1_;
        color1_ = (_e202 * _e203);
        let _e205 = sampledColor2_;
        let _e206 = frag_color2_;
        color2_ = (_e205 * _e206);
        let _e208 = color0_;
        let _e210 = color1_;
        let _e213 = color2_;
        let _e215 = ((_e208.xyz + _e210.xyz) + _e213.xyz);
        let _e217 = color0_[3u];
        let _e219 = color1_[3u];
        let _e222 = color2_[3u];
        base = vec4<f32>(_e215.x, _e215.y, _e215.z, ((_e217 * _e219) * _e222));
    } else {
        if override_type_3_4 {
            let _e228 = sampledColor1_;
            let _e229 = frag_color1_;
            color1_1 = (_e228 * _e229);
            let _e231 = sampledColor2_;
            let _e232 = frag_color2_;
            color2_1 = (_e231 * _e232);
            let _e235 = color0_[3u];
            let _e236 = color0_;
            color0_ = (_e236 * _e235);
            let _e239 = color1_1[3u];
            let _e240 = color1_1;
            color1_1 = (_e240 * _e239);
            let _e243 = color2_1[3u];
            let _e244 = color2_1;
            color2_1 = (_e244 * _e243);
            let _e246 = color0_;
            let _e248 = color1_1;
            let _e251 = color2_1;
            let _e253 = ((_e246.xyz + _e248.xyz) + _e251.xyz);
            let _e255 = color0_[3u];
            let _e257 = color1_1[3u];
            let _e260 = color2_1[3u];
            base = vec4<f32>(_e253.x, _e253.y, _e253.z, ((_e255 * _e257) * _e260));
        } else {
            if override_type_3_5 {
                let _e266 = sampledColor1_;
                let _e267 = frag_color1_;
                color1_2 = (_e266 * _e267);
                let _e269 = sampledColor2_;
                let _e270 = frag_color2_;
                color2_2 = (_e269 * _e270);
                let _e273 = color0_[3u];
                let _e275 = color0_;
                color0_ = (_e275 * (1f - _e273));
                let _e278 = color1_2[3u];
                let _e280 = color1_2;
                color1_2 = (_e280 * (1f - _e278));
                let _e283 = color2_2[3u];
                let _e285 = color2_2;
                color2_2 = (_e285 * (1f - _e283));
                let _e287 = color0_;
                let _e289 = color1_2;
                let _e292 = color2_2;
                let _e294 = ((_e287.xyz + _e289.xyz) + _e292.xyz);
                let _e296 = color0_[3u];
                let _e298 = color1_2[3u];
                let _e301 = color2_2[3u];
                base = vec4<f32>(_e294.x, _e294.y, _e294.z, ((_e296 * _e298) * _e301));
            } else {
                if override_type_3_6 {
                    let _e307 = sampledColor1_;
                    let _e308 = frag_color1_;
                    color1_3 = (_e307 * _e308);
                    let _e310 = sampledColor2_;
                    let _e311 = frag_color2_;
                    color2_3 = (_e310 * _e311);
                    let _e313 = color0_;
                    let _e314 = color1_3;
                    let _e316 = color1_3[3u];
                    let _e319 = color2_3;
                    let _e321 = color2_3[3u];
                    base = mix(mix(_e313, _e314, vec4(_e316)), _e319, vec4(_e321));
                } else {
                    if override_type_3_7 {
                        let _e324 = sampledColor1_;
                        let _e325 = frag_color1_;
                        color1_4 = (_e324 * _e325);
                        let _e327 = sampledColor2_;
                        let _e328 = frag_color2_;
                        color2_4 = (_e327 * _e328);
                        let _e330 = color2_4;
                        let _e331 = color1_4;
                        let _e332 = color0_;
                        let _e334 = color1_4[3u];
                        let _e338 = color2_4[3u];
                        base = mix(_e330, mix(_e331, _e332, vec4(_e334)), vec4(_e338));
                    } else {
                        if override_type_3_8 {
                            let _e341 = sampledColor1_;
                            let _e342 = frag_color1_;
                            color1_5 = (_e341 * _e342);
                            let _e344 = sampledColor2_;
                            let _e345 = frag_color2_;
                            color2_5 = (_e344 * _e345);
                            let _e347 = color2_5;
                            let _e349 = color2_5[3u];
                            let _e352 = color1_5;
                            let _e354 = color1_5[3u];
                            let _e358 = color0_;
                            base = (((_e347 + vec4(_e349)) * (_e352 + vec4(_e354))) * _e358);
                        } else {
                            let _e360 = sampledColor1_;
                            let _e361 = frag_color1_;
                            color1_6 = (_e360 * _e361);
                            let _e363 = sampledColor2_;
                            let _e364 = frag_color2_;
                            color2_6 = (_e363 * _e364);
                            let _e366 = color0_;
                            let _e368 = color1_6;
                            let _e371 = color2_6;
                            let _e373 = ((_e366.xyz * _e368.xyz) * _e371.xyz);
                            base[0u] = _e373.x;
                            base[1u] = _e373.y;
                            base[2u] = _e373.z;
                            let _e381 = color0_[3u];
                            let _e383 = color1_6[3u];
                            let _e386 = color2_6[3u];
                            base[3u] = ((_e381 * _e383) * _e386);
                        }
                    }
                }
            }
        }
    }
    phi_621_ = override_type_3_9;
    if override_type_3_9 {
        let _e390 = unnamed.worldLightParams;
        phi_621_ = any((_e390.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e395 = phi_621_;
    if _e395 {
        let _e398 = unnamed.worldLightParams[1u];
        wetness = clamp(_e398, 0f, 1f);
        let _e402 = unnamed.worldLightParams[2u];
        frost = clamp(_e402, 0f, 1f);
        let _e404 = base;
        luminance = dot(_e404.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e407 = wetness;
        let _e409 = base;
        let _e411 = (_e409.xyz * mix(1f, 0.82f, _e407));
        base[0u] = _e411.x;
        base[1u] = _e411.y;
        base[2u] = _e411.z;
        let _e418 = base;
        let _e420 = luminance;
        let _e422 = luminance;
        let _e424 = luminance;
        let _e426 = frost;
        let _e429 = mix(_e418.xyz, vec3<f32>((_e420 * 0.88f), (_e422 * 0.94f), _e424), vec3((_e426 * 0.55f)));
        base[0u] = _e429.x;
        base[1u] = _e429.y;
        base[2u] = _e429.z;
        let _e436 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e436).z);
        let _e442 = unnamed.worldLightParams[3u];
        let _e444 = upward;
        snowCoverage = (clamp(_e442, 0f, 1f) * _e444);
        let _e446 = base;
        let _e448 = snowCoverage;
        let _e451 = mix(_e446.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e448 * 0.82f)));
        base[0u] = _e451.x;
        base[1u] = _e451.y;
        base[2u] = _e451.z;
    }
    let _e460 = unnamed.materialFactors[0u];
    if (_e460 >= 0f) {
        let _e463 = unnamed.materialBaseColor;
        let _e464 = base;
        base = (_e464 * _e463);
    }
    let _e466 = color0_;
    let _e469 = unnamed.emissionRadiance;
    let _e472 = base;
    let _e474 = (_e472.xyz + (_e466.xyz * _e469.xyz));
    base[0u] = _e474.x;
    base[1u] = _e474.y;
    base[2u] = _e474.z;
    if override_type_3_10 {
        if override_type_3_11 {
            let _e484 = unnamed.packed_indices[2i][0u];
            let _e490 = unnamed.packed_indices[2i][0u];
            let _e495 = frag_tex_coord0_1;
            let _e496 = textureSample(wired_bindless_images[(_e484 & 4095u)], wired_bindless_samplers[((_e490 >> bitcast<u32>(12i)) & 255u)], _e495);
            local_1 = _e496.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e498 = local_1;
        orm = _e498;
        let _e500 = orm[0u];
        let _e503 = unnamed.materialFactors[2u];
        ao = mix(1f, _e500, clamp(_e503, 0f, 1f));
        let _e507 = orm[1u];
        let _e510 = unnamed.materialFactors[1u];
        let _e514 = unnamed.worldLightParams[1u];
        let _e519 = unnamed.worldLightParams[2u];
        let _e524 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e507 * _e510) - (0.35f * _e514)) + (0.3f * _e519)) + (0.4f * _e524)), 0.04f, 1f);
        let _e529 = orm[2u];
        let _e532 = unnamed.materialFactors[0u];
        metalness = clamp((_e529 * _e532), 0f, 1f);
        let _e535 = ibl_N_1;
        ibl_n = normalize(_e535);
        let _e537 = ibl_V_1;
        ibl_v = normalize(_e537);
        let _e539 = materialAlbedo;
        let _e541 = unnamed.materialBaseColor;
        let _e544 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e539 * _e541.xyz), vec3(_e544));
        let _e547 = ibl_n;
        let _e548 = ibl_v;
        NdotV = max(dot(_e547, _e548), 0f);
        let _e551 = NdotV;
        param_14 = _e551;
        let _e552 = F0_1;
        param_15 = _e552;
        let _e553 = roughness_1;
        param_16 = _e553;
        let _e554 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_14), (&param_15), (&param_16));
        F_amb = _e554;
        let _e555 = ibl_v;
        let _e557 = ibl_n;
        R = reflect(-(_e555), _e557);
        let _e561 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e561, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e563 = environmentBlend;
        if (_e563 < 1f) {
            let _e565 = R;
            let _e566 = roughness_1;
            let _e567 = textureNumLevels(previousRadianceCube);
            let _e572 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e565, (_e566 * f32((i32(_e567) - 1i))));
            previousPrefiltered = _e572.xyz;
        }
        let _e574 = previousPrefiltered;
        prefiltered = _e574;
        let _e575 = environmentBlend;
        if (_e575 > 0f) {
            let _e577 = R;
            let _e578 = roughness_1;
            let _e579 = textureNumLevels(radianceCube);
            let _e584 = textureSampleLevel(radianceCube, radianceCube_sampler, _e577, (_e578 * f32((i32(_e579) - 1i))));
            currentPrefiltered = _e584.xyz;
            let _e586 = environmentBlend;
            if (_e586 == 1f) {
                let _e588 = currentPrefiltered;
                local_2 = _e588;
            } else {
                let _e589 = previousPrefiltered;
                let _e590 = currentPrefiltered;
                let _e591 = environmentBlend;
                local_2 = mix(_e589, _e590, vec3(_e591));
            }
            let _e594 = local_2;
            prefiltered = _e594;
        }
        let _e595 = NdotV;
        let _e596 = roughness_1;
        let _e598 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e595, _e596), 0f);
        envBRDF = _e598.xy;
        let _e600 = prefiltered;
        let _e601 = F_amb;
        let _e603 = envBRDF[0u];
        let _e606 = envBRDF[1u];
        let _e610 = ao;
        specularIBL = ((_e600 * ((_e601 * _e603) + vec3(_e606))) * _e610);
        let _e612 = gl_FragCoord_1;
        let _e614 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e612.xy / vec2<f32>(vec2<i32>(_e614)));
        let _e618 = gtaoUV;
        let _e619 = textureSample(gtaoMap, gtaoMap_sampler, _e618);
        gtao_vis = _e619.x;
        let _e621 = gtao_vis;
        let _e622 = specularIBL;
        specularIBL = (_e622 * _e621);
        let _e624 = specularIBL;
        let _e625 = base;
        let _e627 = (_e625.xyz + _e624);
        base[0u] = _e627.x;
        base[1u] = _e627.y;
        base[2u] = _e627.z;
    }
    let _e634 = wired_advanced_fog_enabled_u0028_();
    if _e634 {
        let _e635 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e635;
        let _e636 = base;
        let _e639 = unnamed.advancedFogColorDensity;
        let _e641 = fogAmount;
        let _e643 = mix(_e636.xyz, _e639.xyz, vec3(_e641));
        base[0u] = _e643.x;
        base[1u] = _e643.y;
        base[2u] = _e643.z;
    }
    if override_type_3_12 {
        let _e651 = base[3u];
        if (_e651 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e653 = base;
            let _e655 = base;
            if (dot(_e653.xyz, _e655.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e659 = base;
    out_color = _e659;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(8) ibl_N: vec3<f32>, @location(9) ibl_V: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    ibl_N_1 = ibl_N;
    ibl_V_1 = ibl_V;
    main_1();
    let _e19 = out_color;
    return _e19;
}
