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
override override_type_3_10: bool = (lightmap_slot != 0i);
override override_type_3_11: bool = (lightmap_slot == 1i);
override override_type_3_12: bool = (lightmap_slot == 2i);
override override_type_3_13: bool = (lightmap_slot == 3i);
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_14: bool = (ibl_enabled != 0i);
override override_type_3_15: bool = (ibl_enabled == 1i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_16: bool = (discard_mode == 1i);
override override_type_3_17: bool = (discard_mode == 2i);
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

    let _e119 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e119 + 0.5f));
    let _e124 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e126 = fogType;
    let _e129 = fogType;
    return (((_e124 > 0.5f) && (_e126 >= 1i)) && (_e129 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e119 = wired_advanced_fog_enabled_u0028_();
    if !(_e119) {
        return 0f;
    }
    let _e122 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e122, 0.000001f));
    let _e127 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e127 + 0.5f));
    let _e130 = fogType_1;
    if (_e130 == 1i) {
        let _e134 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e134 <= 0f) {
            return 0f;
        }
        let _e136 = viewDepth;
        let _e139 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e136 / _e139), 0f, 1f);
    }
    let _e144 = unnamed.advancedFogColorDensity[3u];
    let _e146 = viewDepth;
    opticalDepth = (max(_e144, 0f) * _e146);
    let _e148 = fogType_1;
    if (_e148 == 2i) {
        let _e150 = opticalDepth;
        return clamp((1f - exp(-(_e150))), 0f, 1f);
    }
    let _e155 = opticalDepth;
    let _e156 = opticalDepth;
    return clamp((1f - exp(-((_e155 * _e156)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e122 = (*cosTheta);
    t = (1f - _e122);
    let _e124 = t;
    let _e125 = t;
    t2_ = (_e124 * _e125);
    let _e127 = (*roughness);
    let _e130 = (*F0_);
    Fmax = max(vec3((1f - _e127)), _e130);
    let _e132 = (*F0_);
    let _e133 = Fmax;
    let _e134 = (*F0_);
    let _e136 = t2_;
    let _e137 = t2_;
    let _e139 = t;
    return (_e132 + ((_e133 - _e134) * ((_e136 * _e137) * _e139)));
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

    let _e129 = (*hist)[1u];
    let _e130 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e129 * _e130) - 1f))));
    let _e137 = (*hist)[0u];
    raw = clamp(_e137, 0f, 1f);
    let _e139 = raw;
    let _e140 = raw;
    let _e144 = confidence;
    v = mix(1f, (_e139 * (0.35f + (0.65f * _e140))), _e144);
    let _e146 = (*tint);
    c = clamp(_e146, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e148 = c;
    let _e151 = v;
    let _e153 = c;
    let _e157 = v;
    let _e159 = c;
    let _e163 = v;
    bounce = (((((((((_e148 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e151) - (_e153 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e157) + (_e159 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e163);
    let _e165 = (*baked);
    light = dot(_e165, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e167 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e167)));
    let _e171 = weight;
    let _e173 = v;
    let _e175 = v;
    gain = (1f - (((0.72f * _e171) * _e173) * (1f - _e175)));
    let _e179 = gain;
    let _e180 = bounce;
    let _e181 = v;
    let _e184 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e180, vec3(_e181), vec3<f32>(1f, 1f, 1f)), vec3(_e184)) * _e179);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e119 = (*rgb);
    let _e122 = unnamed.worldLightParams[0u];
    boosted = (_e119 * _e122);
    let _e125 = boosted[0u];
    let _e127 = boosted[1u];
    let _e129 = boosted[2u];
    peak = max(_e125, max(_e127, _e129));
    let _e132 = peak;
    if (_e132 > 1f) {
        let _e134 = peak;
        let _e135 = boosted;
        boosted = (_e135 / vec3(_e134));
    }
    let _e138 = boosted;
    return _e138;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e120 = (*c_1);
    (*c_1) = max(_e120, vec3<f32>(0f, 0f, 0f));
    let _e122 = (*c_1);
    cutoff = (_e122 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e124 = (*c_1);
    lo = (_e124 / vec3(12.92f));
    let _e127 = (*c_1);
    hi = pow(((_e127 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e132 = hi;
    let _e133 = lo;
    let _e134 = cutoff;
    return mix(_e132, _e133, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e134));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e122 = (*role);
    let _e124 = (*role);
    let _e129 = unnamed.packed_indices[(_e122 / 4u)][(_e124 % 4u)];
    let _e132 = (*role);
    let _e134 = (*role);
    let _e139 = unnamed.packed_indices[(_e132 / 4u)][(_e134 % 4u)];
    let _e144 = (*uv);
    let _e145 = textureSample(wired_bindless_images[(_e129 & 4095u)], wired_bindless_samplers[((_e139 >> bitcast<u32>(12i)) & 255u)], _e144);
    c_2 = _e145;
    let _e146 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e146))) == 0i) {
        let _e151 = c_2;
        param = _e151.xyz;
        let _e153 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e153.x;
        c_2[1u] = _e153.y;
        c_2[2u] = _e153.z;
    }
    let _e160 = (*slot);
    if (lightmap_slot == (_e160 + 1i)) {
        let _e163 = c_2;
        param_1 = _e163.xyz;
        let _e165 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e165.x;
        c_2[1u] = _e165.y;
        c_2[2u] = _e165.z;
    }
    let _e172 = c_2;
    return _e172;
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;
    var param_16: vec2<f32>;
    var param_17: f32;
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
    var param_18: f32;
    var param_19: vec3<f32>;
    var param_20: f32;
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
    var phi_719_: bool;
    var phi_823_: bool;

    let _e188 = frag_color0In_1;
    param_2 = _e188.xyz;
    let _e190 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e192 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e190.x, _e190.y, _e190.z, _e192);
    let _e197 = frag_color1In_1;
    param_3 = _e197.xyz;
    let _e199 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e201 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e199.x, _e199.y, _e199.z, _e201);
    let _e206 = frag_color2In_1;
    param_4 = _e206.xyz;
    let _e208 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    let _e210 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e208.x, _e208.y, _e208.z, _e210);
    param_5 = 0u;
    let _e215 = frag_tex_coord0_1;
    param_6 = _e215;
    param_7 = 0i;
    let _e216 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor0_ = _e216;
    param_8 = 1u;
    let _e217 = frag_tex_coord1_1;
    param_9 = _e217;
    param_10 = 1i;
    let _e218 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor1_ = _e218;
    param_11 = 2u;
    let _e219 = frag_tex_coord2_1;
    param_12 = _e219;
    param_13 = 2i;
    let _e220 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor2_ = _e220;
    if override_type_3_ {
        let _e221 = sampledColor1_;
        local = _e221.xyz;
    } else {
        let _e223 = sampledColor0_;
        local = _e223.xyz;
    }
    let _e225 = local;
    materialAlbedo = _e225;
    let _e226 = sampledColor0_;
    let _e227 = frag_color0_;
    color0_ = (_e226 * _e227);
    if override_type_3_3 {
        let _e229 = sampledColor1_;
        let _e230 = frag_color1_;
        color1_ = (_e229 * _e230);
        let _e232 = sampledColor2_;
        let _e233 = frag_color2_;
        color2_ = (_e232 * _e233);
        let _e235 = color0_;
        let _e237 = color1_;
        let _e240 = color2_;
        let _e242 = ((_e235.xyz + _e237.xyz) + _e240.xyz);
        let _e244 = color0_[3u];
        let _e246 = color1_[3u];
        let _e249 = color2_[3u];
        base = vec4<f32>(_e242.x, _e242.y, _e242.z, ((_e244 * _e246) * _e249));
    } else {
        if override_type_3_4 {
            let _e255 = sampledColor1_;
            let _e256 = frag_color1_;
            color1_1 = (_e255 * _e256);
            let _e258 = sampledColor2_;
            let _e259 = frag_color2_;
            color2_1 = (_e258 * _e259);
            let _e262 = color0_[3u];
            let _e263 = color0_;
            color0_ = (_e263 * _e262);
            let _e266 = color1_1[3u];
            let _e267 = color1_1;
            color1_1 = (_e267 * _e266);
            let _e270 = color2_1[3u];
            let _e271 = color2_1;
            color2_1 = (_e271 * _e270);
            let _e273 = color0_;
            let _e275 = color1_1;
            let _e278 = color2_1;
            let _e280 = ((_e273.xyz + _e275.xyz) + _e278.xyz);
            let _e282 = color0_[3u];
            let _e284 = color1_1[3u];
            let _e287 = color2_1[3u];
            base = vec4<f32>(_e280.x, _e280.y, _e280.z, ((_e282 * _e284) * _e287));
        } else {
            if override_type_3_5 {
                let _e293 = sampledColor1_;
                let _e294 = frag_color1_;
                color1_2 = (_e293 * _e294);
                let _e296 = sampledColor2_;
                let _e297 = frag_color2_;
                color2_2 = (_e296 * _e297);
                let _e300 = color0_[3u];
                let _e302 = color0_;
                color0_ = (_e302 * (1f - _e300));
                let _e305 = color1_2[3u];
                let _e307 = color1_2;
                color1_2 = (_e307 * (1f - _e305));
                let _e310 = color2_2[3u];
                let _e312 = color2_2;
                color2_2 = (_e312 * (1f - _e310));
                let _e314 = color0_;
                let _e316 = color1_2;
                let _e319 = color2_2;
                let _e321 = ((_e314.xyz + _e316.xyz) + _e319.xyz);
                let _e323 = color0_[3u];
                let _e325 = color1_2[3u];
                let _e328 = color2_2[3u];
                base = vec4<f32>(_e321.x, _e321.y, _e321.z, ((_e323 * _e325) * _e328));
            } else {
                if override_type_3_6 {
                    let _e334 = sampledColor1_;
                    let _e335 = frag_color1_;
                    color1_3 = (_e334 * _e335);
                    let _e337 = sampledColor2_;
                    let _e338 = frag_color2_;
                    color2_3 = (_e337 * _e338);
                    let _e340 = color0_;
                    let _e341 = color1_3;
                    let _e343 = color1_3[3u];
                    let _e346 = color2_3;
                    let _e348 = color2_3[3u];
                    base = mix(mix(_e340, _e341, vec4(_e343)), _e346, vec4(_e348));
                } else {
                    if override_type_3_7 {
                        let _e351 = sampledColor1_;
                        let _e352 = frag_color1_;
                        color1_4 = (_e351 * _e352);
                        let _e354 = sampledColor2_;
                        let _e355 = frag_color2_;
                        color2_4 = (_e354 * _e355);
                        let _e357 = color2_4;
                        let _e358 = color1_4;
                        let _e359 = color0_;
                        let _e361 = color1_4[3u];
                        let _e365 = color2_4[3u];
                        base = mix(_e357, mix(_e358, _e359, vec4(_e361)), vec4(_e365));
                    } else {
                        if override_type_3_8 {
                            let _e368 = sampledColor1_;
                            let _e369 = frag_color1_;
                            color1_5 = (_e368 * _e369);
                            let _e371 = sampledColor2_;
                            let _e372 = frag_color2_;
                            color2_5 = (_e371 * _e372);
                            let _e374 = color2_5;
                            let _e376 = color2_5[3u];
                            let _e379 = color1_5;
                            let _e381 = color1_5[3u];
                            let _e385 = color0_;
                            base = (((_e374 + vec4(_e376)) * (_e379 + vec4(_e381))) * _e385);
                        } else {
                            let _e387 = sampledColor1_;
                            let _e388 = frag_color1_;
                            color1_6 = (_e387 * _e388);
                            let _e390 = sampledColor2_;
                            let _e391 = frag_color2_;
                            color2_6 = (_e390 * _e391);
                            let _e393 = color0_;
                            let _e395 = color1_6;
                            let _e398 = color2_6;
                            let _e400 = ((_e393.xyz * _e395.xyz) * _e398.xyz);
                            base[0u] = _e400.x;
                            base[1u] = _e400.y;
                            base[2u] = _e400.z;
                            let _e408 = color0_[3u];
                            let _e410 = color1_6[3u];
                            let _e413 = color2_6[3u];
                            base[3u] = ((_e408 * _e410) * _e413);
                        }
                    }
                }
            }
        }
    }
    phi_719_ = override_type_3_9;
    if override_type_3_9 {
        let _e417 = unnamed.worldLightParams;
        phi_719_ = any((_e417.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e422 = phi_719_;
    if _e422 {
        let _e425 = unnamed.worldLightParams[1u];
        wetness = clamp(_e425, 0f, 1f);
        let _e429 = unnamed.worldLightParams[2u];
        frost = clamp(_e429, 0f, 1f);
        let _e431 = base;
        luminance = dot(_e431.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e434 = wetness;
        let _e436 = base;
        let _e438 = (_e436.xyz * mix(1f, 0.82f, _e434));
        base[0u] = _e438.x;
        base[1u] = _e438.y;
        base[2u] = _e438.z;
        let _e445 = base;
        let _e447 = luminance;
        let _e449 = luminance;
        let _e451 = luminance;
        let _e453 = frost;
        let _e456 = mix(_e445.xyz, vec3<f32>((_e447 * 0.88f), (_e449 * 0.94f), _e451), vec3((_e453 * 0.55f)));
        base[0u] = _e456.x;
        base[1u] = _e456.y;
        base[2u] = _e456.z;
        let _e463 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e463).z);
        let _e469 = unnamed.worldLightParams[3u];
        let _e471 = upward;
        snowCoverage = (clamp(_e469, 0f, 1f) * _e471);
        let _e473 = base;
        let _e475 = snowCoverage;
        let _e478 = mix(_e473.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e475 * 0.82f)));
        base[0u] = _e478.x;
        base[1u] = _e478.y;
        base[2u] = _e478.z;
    }
    let _e487 = unnamed.materialFactors[0u];
    if (_e487 >= 0f) {
        let _e490 = unnamed.materialBaseColor;
        let _e491 = base;
        base = (_e491 * _e490);
    }
    let _e496 = unnamed.packed_indices[2i][3u];
    let _e498 = ((_e496 != 0u) && override_type_3_10);
    phi_823_ = _e498;
    if _e498 {
        let _e499 = textureDimensions(gtaoMap, 0i);
        phi_823_ = (vec2<i32>(_e499).x > 8i);
    }
    let _e504 = phi_823_;
    if _e504 {
        let _e505 = sampledColor0_;
        tint_1 = _e505.xyz;
        if override_type_3_11 {
            let _e507 = sampledColor1_;
            tint_1 = _e507.xyz;
        }
        let _e509 = sampledColor0_;
        baked_1 = _e509.xyz;
        if override_type_3_12 {
            let _e511 = sampledColor1_;
            baked_1 = _e511.xyz;
        }
        if override_type_3_13 {
            let _e513 = sampledColor2_;
            baked_1 = _e513.xyz;
        }
        let _e515 = gl_FragCoord_1;
        let _e518 = textureLoad(gtaoMap, vec2<i32>(_e515.xy), 0i);
        let _e519 = tint_1;
        param_14 = _e519;
        let _e520 = baked_1;
        param_15 = _e520;
        param_16 = _e518.xy;
        let _e523 = gl_FragCoord_1[3u];
        param_17 = _e523;
        let _e524 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_14), (&param_15), (&param_16), (&param_17));
        let _e525 = base;
        let _e527 = (_e525.xyz * _e524);
        base[0u] = _e527.x;
        base[1u] = _e527.y;
        base[2u] = _e527.z;
    }
    let _e534 = color0_;
    let _e537 = unnamed.emissionRadiance;
    let _e540 = base;
    let _e542 = (_e540.xyz + (_e534.xyz * _e537.xyz));
    base[0u] = _e542.x;
    base[1u] = _e542.y;
    base[2u] = _e542.z;
    if override_type_3_14 {
        if override_type_3_15 {
            let _e552 = unnamed.packed_indices[2i][0u];
            let _e558 = unnamed.packed_indices[2i][0u];
            let _e563 = frag_tex_coord0_1;
            let _e564 = textureSample(wired_bindless_images[(_e552 & 4095u)], wired_bindless_samplers[((_e558 >> bitcast<u32>(12i)) & 255u)], _e563);
            local_1 = _e564.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e566 = local_1;
        orm = _e566;
        let _e568 = orm[0u];
        let _e571 = unnamed.materialFactors[2u];
        ao = mix(1f, _e568, clamp(_e571, 0f, 1f));
        let _e575 = orm[1u];
        let _e578 = unnamed.materialFactors[1u];
        let _e582 = unnamed.worldLightParams[1u];
        let _e587 = unnamed.worldLightParams[2u];
        let _e592 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e575 * _e578) - (0.35f * _e582)) + (0.3f * _e587)) + (0.4f * _e592)), 0.04f, 1f);
        let _e597 = orm[2u];
        let _e600 = unnamed.materialFactors[0u];
        metalness = clamp((_e597 * _e600), 0f, 1f);
        let _e603 = ibl_N_1;
        ibl_n = normalize(_e603);
        let _e605 = ibl_V_1;
        ibl_v = normalize(_e605);
        let _e607 = materialAlbedo;
        let _e609 = unnamed.materialBaseColor;
        let _e612 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e607 * _e609.xyz), vec3(_e612));
        let _e615 = ibl_n;
        let _e616 = ibl_v;
        NdotV = max(dot(_e615, _e616), 0f);
        let _e619 = NdotV;
        param_18 = _e619;
        let _e620 = F0_1;
        param_19 = _e620;
        let _e621 = roughness_1;
        param_20 = _e621;
        let _e622 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_18), (&param_19), (&param_20));
        F_amb = _e622;
        let _e623 = ibl_v;
        let _e625 = ibl_n;
        R = reflect(-(_e623), _e625);
        let _e629 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e629, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e631 = environmentBlend;
        if (_e631 < 1f) {
            let _e633 = R;
            let _e634 = roughness_1;
            let _e635 = textureNumLevels(previousRadianceCube);
            let _e640 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e633, (_e634 * f32((i32(_e635) - 1i))));
            previousPrefiltered = _e640.xyz;
        }
        let _e642 = previousPrefiltered;
        prefiltered = _e642;
        let _e643 = environmentBlend;
        if (_e643 > 0f) {
            let _e645 = R;
            let _e646 = roughness_1;
            let _e647 = textureNumLevels(radianceCube);
            let _e652 = textureSampleLevel(radianceCube, radianceCube_sampler, _e645, (_e646 * f32((i32(_e647) - 1i))));
            currentPrefiltered = _e652.xyz;
            let _e654 = environmentBlend;
            if (_e654 == 1f) {
                let _e656 = currentPrefiltered;
                local_2 = _e656;
            } else {
                let _e657 = previousPrefiltered;
                let _e658 = currentPrefiltered;
                let _e659 = environmentBlend;
                local_2 = mix(_e657, _e658, vec3(_e659));
            }
            let _e662 = local_2;
            prefiltered = _e662;
        }
        let _e663 = NdotV;
        let _e664 = roughness_1;
        let _e666 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e663, _e664), 0f);
        envBRDF = _e666.xy;
        let _e668 = prefiltered;
        let _e669 = F_amb;
        let _e671 = envBRDF[0u];
        let _e674 = envBRDF[1u];
        let _e678 = ao;
        specularIBL = ((_e668 * ((_e669 * _e671) + vec3(_e674))) * _e678);
        let _e680 = gl_FragCoord_1;
        let _e682 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e680.xy / vec2<f32>(vec2<i32>(_e682)));
        let _e689 = unnamed.packed_indices[2i][3u];
        if (_e689 != 0u) {
            let _e691 = gtaoUV;
            let _e692 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e691, 0f);
            local_3 = _e692.x;
        } else {
            local_3 = 1f;
        }
        let _e694 = local_3;
        gtao_vis = _e694;
        let _e695 = gtao_vis;
        let _e696 = specularIBL;
        specularIBL = (_e696 * _e695);
        let _e698 = specularIBL;
        let _e699 = base;
        let _e701 = (_e699.xyz + _e698);
        base[0u] = _e701.x;
        base[1u] = _e701.y;
        base[2u] = _e701.z;
    }
    let _e708 = wired_advanced_fog_enabled_u0028_();
    if _e708 {
        let _e709 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e709;
        let _e710 = base;
        let _e713 = unnamed.advancedFogColorDensity;
        let _e715 = fogAmount;
        let _e717 = mix(_e710.xyz, _e713.xyz, vec3(_e715));
        base[0u] = _e717.x;
        base[1u] = _e717.y;
        base[2u] = _e717.z;
    }
    if override_type_3_16 {
        let _e725 = base[3u];
        if (_e725 == 0f) {
            discard;
        }
    } else {
        if override_type_3_17 {
            let _e727 = base;
            let _e729 = base;
            if (dot(_e727.xyz, _e729.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e733 = base;
    out_color = _e733;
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
