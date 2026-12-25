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
@id(14) override ibl_enabled: i32 = 0i;
override override_type_3_13: bool = (ibl_enabled != 0i);
override override_type_3_14: bool = (ibl_enabled == 1i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_15: bool = (discard_mode == 1i);
override override_type_3_16: bool = (discard_mode == 2i);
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

    let _e116 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e116 + 0.5f));
    let _e121 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e123 = fogType;
    let _e126 = fogType;
    return (((_e121 > 0.5f) && (_e123 >= 1i)) && (_e126 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e116 = wired_advanced_fog_enabled_u0028_();
    if !(_e116) {
        return 0f;
    }
    let _e119 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e119, 0.000001f));
    let _e124 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e124 + 0.5f));
    let _e127 = fogType_1;
    if (_e127 == 1i) {
        let _e131 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e131 <= 0f) {
            return 0f;
        }
        let _e133 = viewDepth;
        let _e136 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e133 / _e136), 0f, 1f);
    }
    let _e141 = unnamed.advancedFogColorDensity[3u];
    let _e143 = viewDepth;
    opticalDepth = (max(_e141, 0f) * _e143);
    let _e145 = fogType_1;
    if (_e145 == 2i) {
        let _e147 = opticalDepth;
        return clamp((1f - exp(-(_e147))), 0f, 1f);
    }
    let _e152 = opticalDepth;
    let _e153 = opticalDepth;
    return clamp((1f - exp(-((_e152 * _e153)))), 0f, 1f);
}

fn fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b(cosTheta: ptr<function, f32>, F0_: ptr<function, vec3<f32>>, roughness: ptr<function, f32>) -> vec3<f32> {
    var t: f32;
    var t2_: f32;
    var Fmax: vec3<f32>;

    let _e119 = (*cosTheta);
    t = (1f - _e119);
    let _e121 = t;
    let _e122 = t;
    t2_ = (_e121 * _e122);
    let _e124 = (*roughness);
    let _e127 = (*F0_);
    Fmax = max(vec3((1f - _e124)), _e127);
    let _e129 = (*F0_);
    let _e130 = Fmax;
    let _e131 = (*F0_);
    let _e133 = t2_;
    let _e134 = t2_;
    let _e136 = t;
    return (_e129 + ((_e130 - _e131) * ((_e133 * _e134) * _e136)));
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

    let _e126 = (*hist)[1u];
    let _e127 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e126 * _e127) - 1f))));
    let _e134 = (*hist)[0u];
    raw = clamp(_e134, 0f, 1f);
    let _e136 = raw;
    let _e137 = raw;
    let _e141 = confidence;
    v = mix(1f, (_e136 * (0.35f + (0.65f * _e137))), _e141);
    let _e143 = (*tint);
    c = clamp(_e143, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e145 = c;
    let _e148 = v;
    let _e150 = c;
    let _e154 = v;
    let _e156 = c;
    let _e160 = v;
    bounce = (((((((((_e145 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e148) - (_e150 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e154) + (_e156 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e160);
    let _e162 = (*baked);
    light = dot(_e162, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e164 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e164)));
    let _e168 = weight;
    let _e170 = v;
    let _e172 = v;
    gain = (1f - (((0.72f * _e168) * _e170) * (1f - _e172)));
    let _e176 = gain;
    let _e177 = bounce;
    let _e178 = v;
    let _e181 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e177, vec3(_e178), vec3<f32>(1f, 1f, 1f)), vec3(_e181)) * _e176);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e116 = (*rgb);
    let _e119 = unnamed.worldLightParams[0u];
    boosted = (_e116 * _e119);
    let _e122 = boosted[0u];
    let _e124 = boosted[1u];
    let _e126 = boosted[2u];
    peak = max(_e122, max(_e124, _e126));
    let _e129 = peak;
    if (_e129 > 1f) {
        let _e131 = peak;
        let _e132 = boosted;
        boosted = (_e132 / vec3(_e131));
    }
    let _e135 = boosted;
    return _e135;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e117 = (*c_1);
    (*c_1) = max(_e117, vec3<f32>(0f, 0f, 0f));
    let _e119 = (*c_1);
    cutoff = (_e119 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e121 = (*c_1);
    lo = (_e121 / vec3(12.92f));
    let _e124 = (*c_1);
    hi = pow(((_e124 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e129 = hi;
    let _e130 = lo;
    let _e131 = cutoff;
    return mix(_e129, _e130, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e131));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e119 = (*role);
    let _e121 = (*role);
    let _e126 = unnamed.packed_indices[(_e119 / 4u)][(_e121 % 4u)];
    let _e129 = (*role);
    let _e131 = (*role);
    let _e136 = unnamed.packed_indices[(_e129 / 4u)][(_e131 % 4u)];
    let _e141 = (*uv);
    let _e142 = textureSample(wired_bindless_images[(_e126 & 4095u)], wired_bindless_samplers[((_e136 >> bitcast<u32>(12i)) & 255u)], _e141);
    c_2 = _e142;
    let _e143 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e143))) == 0i) {
        let _e148 = c_2;
        param = _e148.xyz;
        let _e150 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e150.x;
        c_2[1u] = _e150.y;
        c_2[2u] = _e150.z;
    }
    let _e157 = (*slot);
    if (lightmap_slot == (_e157 + 1i)) {
        let _e160 = c_2;
        param_1 = _e160.xyz;
        let _e162 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e162.x;
        c_2[1u] = _e162.y;
        c_2[2u] = _e162.z;
    }
    let _e169 = c_2;
    return _e169;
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_10: vec3<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;
    var param_13: f32;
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
    var local_3: f32;
    var fogAmount: f32;
    var phi_623_: bool;
    var phi_727_: bool;

    let _e172 = frag_color0In_1;
    param_2 = _e172.xyz;
    let _e174 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e176 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e174.x, _e174.y, _e174.z, _e176);
    let _e181 = frag_color1In_1;
    param_3 = _e181.xyz;
    let _e183 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e185 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e183.x, _e183.y, _e183.z, _e185);
    param_4 = 0u;
    let _e190 = frag_tex_coord0_1;
    param_5 = _e190;
    param_6 = 0i;
    let _e191 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    sampledColor0_ = _e191;
    param_7 = 1u;
    let _e192 = frag_tex_coord1_1;
    param_8 = _e192;
    param_9 = 1i;
    let _e193 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor1_ = _e193;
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
        let _e205 = color0_;
        let _e207 = color1_;
        let _e209 = (_e205.xyz + _e207.xyz);
        let _e211 = color0_[3u];
        let _e213 = color1_[3u];
        base = vec4<f32>(_e209.x, _e209.y, _e209.z, (_e211 * _e213));
    } else {
        if override_type_3_4 {
            let _e219 = sampledColor1_;
            let _e220 = frag_color1_;
            color1_1 = (_e219 * _e220);
            let _e223 = color0_[3u];
            let _e224 = color0_;
            color0_ = (_e224 * _e223);
            let _e227 = color1_1[3u];
            let _e228 = color1_1;
            color1_1 = (_e228 * _e227);
            let _e230 = color0_;
            let _e232 = color1_1;
            let _e234 = (_e230.xyz + _e232.xyz);
            let _e236 = color0_[3u];
            let _e238 = color1_1[3u];
            base = vec4<f32>(_e234.x, _e234.y, _e234.z, (_e236 * _e238));
        } else {
            if override_type_3_5 {
                let _e244 = sampledColor1_;
                let _e245 = frag_color1_;
                color1_2 = (_e244 * _e245);
                let _e248 = color0_[3u];
                let _e250 = color0_;
                color0_ = (_e250 * (1f - _e248));
                let _e253 = color1_2[3u];
                let _e255 = color1_2;
                color1_2 = (_e255 * (1f - _e253));
                let _e257 = color0_;
                let _e259 = color1_2;
                let _e261 = (_e257.xyz + _e259.xyz);
                let _e263 = color0_[3u];
                let _e265 = color1_2[3u];
                base = vec4<f32>(_e261.x, _e261.y, _e261.z, (_e263 * _e265));
            } else {
                if override_type_3_6 {
                    let _e271 = sampledColor1_;
                    let _e272 = frag_color1_;
                    color1_3 = (_e271 * _e272);
                    let _e274 = color0_;
                    let _e275 = color1_3;
                    let _e277 = color1_3[3u];
                    base = mix(_e274, _e275, vec4(_e277));
                } else {
                    if override_type_3_7 {
                        let _e280 = sampledColor1_;
                        let _e281 = frag_color1_;
                        color1_4 = (_e280 * _e281);
                        let _e283 = color1_4;
                        let _e284 = color0_;
                        let _e286 = color1_4[3u];
                        base = mix(_e283, _e284, vec4(_e286));
                    } else {
                        if override_type_3_8 {
                            let _e289 = sampledColor1_;
                            let _e290 = frag_color1_;
                            color1_5 = (_e289 * _e290);
                            let _e292 = color1_5;
                            let _e294 = color1_5[3u];
                            let _e297 = color0_;
                            base = ((_e292 + vec4(_e294)) * _e297);
                        } else {
                            let _e299 = sampledColor1_;
                            let _e300 = frag_color1_;
                            color1_6 = (_e299 * _e300);
                            let _e302 = color0_;
                            let _e304 = color1_6;
                            let _e306 = (_e302.xyz * _e304.xyz);
                            base[0u] = _e306.x;
                            base[1u] = _e306.y;
                            base[2u] = _e306.z;
                            let _e314 = color0_[3u];
                            let _e316 = color1_6[3u];
                            base[3u] = (_e314 * _e316);
                        }
                    }
                }
            }
        }
    }
    phi_623_ = override_type_3_9;
    if override_type_3_9 {
        let _e320 = unnamed.worldLightParams;
        phi_623_ = any((_e320.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e325 = phi_623_;
    if _e325 {
        let _e328 = unnamed.worldLightParams[1u];
        wetness = clamp(_e328, 0f, 1f);
        let _e332 = unnamed.worldLightParams[2u];
        frost = clamp(_e332, 0f, 1f);
        let _e334 = base;
        luminance = dot(_e334.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e337 = wetness;
        let _e339 = base;
        let _e341 = (_e339.xyz * mix(1f, 0.82f, _e337));
        base[0u] = _e341.x;
        base[1u] = _e341.y;
        base[2u] = _e341.z;
        let _e348 = base;
        let _e350 = luminance;
        let _e352 = luminance;
        let _e354 = luminance;
        let _e356 = frost;
        let _e359 = mix(_e348.xyz, vec3<f32>((_e350 * 0.88f), (_e352 * 0.94f), _e354), vec3((_e356 * 0.55f)));
        base[0u] = _e359.x;
        base[1u] = _e359.y;
        base[2u] = _e359.z;
        let _e366 = ibl_N_1;
        upward = smoothstep(0.35f, 0.85f, normalize(_e366).z);
        let _e372 = unnamed.worldLightParams[3u];
        let _e374 = upward;
        snowCoverage = (clamp(_e372, 0f, 1f) * _e374);
        let _e376 = base;
        let _e378 = snowCoverage;
        let _e381 = mix(_e376.xyz, vec3<f32>(0.82f, 0.86f, 0.9f), vec3((_e378 * 0.82f)));
        base[0u] = _e381.x;
        base[1u] = _e381.y;
        base[2u] = _e381.z;
    }
    let _e390 = unnamed.materialFactors[0u];
    if (_e390 >= 0f) {
        let _e393 = unnamed.materialBaseColor;
        let _e394 = base;
        base = (_e394 * _e393);
    }
    let _e399 = unnamed.packed_indices[2i][3u];
    let _e401 = ((_e399 != 0u) && override_type_3_10);
    phi_727_ = _e401;
    if _e401 {
        let _e402 = textureDimensions(gtaoMap, 0i);
        phi_727_ = (vec2<i32>(_e402).x > 8i);
    }
    let _e407 = phi_727_;
    if _e407 {
        let _e408 = sampledColor0_;
        tint_1 = _e408.xyz;
        if override_type_3_11 {
            let _e410 = sampledColor1_;
            tint_1 = _e410.xyz;
        }
        let _e412 = sampledColor0_;
        baked_1 = _e412.xyz;
        if override_type_3_12 {
            let _e414 = sampledColor1_;
            baked_1 = _e414.xyz;
        }
        let _e416 = gl_FragCoord_1;
        let _e419 = textureLoad(gtaoMap, vec2<i32>(_e416.xy), 0i);
        let _e420 = tint_1;
        param_10 = _e420;
        let _e421 = baked_1;
        param_11 = _e421;
        param_12 = _e419.xy;
        let _e424 = gl_FragCoord_1[3u];
        param_13 = _e424;
        let _e425 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_10), (&param_11), (&param_12), (&param_13));
        let _e426 = base;
        let _e428 = (_e426.xyz * _e425);
        base[0u] = _e428.x;
        base[1u] = _e428.y;
        base[2u] = _e428.z;
    }
    let _e435 = color0_;
    let _e438 = unnamed.emissionRadiance;
    let _e441 = base;
    let _e443 = (_e441.xyz + (_e435.xyz * _e438.xyz));
    base[0u] = _e443.x;
    base[1u] = _e443.y;
    base[2u] = _e443.z;
    if override_type_3_13 {
        if override_type_3_14 {
            let _e453 = unnamed.packed_indices[2i][0u];
            let _e459 = unnamed.packed_indices[2i][0u];
            let _e464 = frag_tex_coord0_1;
            let _e465 = textureSample(wired_bindless_images[(_e453 & 4095u)], wired_bindless_samplers[((_e459 >> bitcast<u32>(12i)) & 255u)], _e464);
            local_1 = _e465.xyz;
        } else {
            local_1 = vec3<f32>(1f, 1f, 1f);
        }
        let _e467 = local_1;
        orm = _e467;
        let _e469 = orm[0u];
        let _e472 = unnamed.materialFactors[2u];
        ao = mix(1f, _e469, clamp(_e472, 0f, 1f));
        let _e476 = orm[1u];
        let _e479 = unnamed.materialFactors[1u];
        let _e483 = unnamed.worldLightParams[1u];
        let _e488 = unnamed.worldLightParams[2u];
        let _e493 = unnamed.worldLightParams[3u];
        roughness_1 = clamp(((((_e476 * _e479) - (0.35f * _e483)) + (0.3f * _e488)) + (0.4f * _e493)), 0.04f, 1f);
        let _e498 = orm[2u];
        let _e501 = unnamed.materialFactors[0u];
        metalness = clamp((_e498 * _e501), 0f, 1f);
        let _e504 = ibl_N_1;
        ibl_n = normalize(_e504);
        let _e506 = ibl_V_1;
        ibl_v = normalize(_e506);
        let _e508 = materialAlbedo;
        let _e510 = unnamed.materialBaseColor;
        let _e513 = metalness;
        F0_1 = mix(vec3<f32>(0.04f, 0.04f, 0.04f), (_e508 * _e510.xyz), vec3(_e513));
        let _e516 = ibl_n;
        let _e517 = ibl_v;
        NdotV = max(dot(_e516, _e517), 0f);
        let _e520 = NdotV;
        param_14 = _e520;
        let _e521 = F0_1;
        param_15 = _e521;
        let _e522 = roughness_1;
        param_16 = _e522;
        let _e523 = fresnelSchlickRoughness_u0028_f1_u003b_vf3_u003b_f1_u003b((&param_14), (&param_15), (&param_16));
        F_amb = _e523;
        let _e524 = ibl_v;
        let _e526 = ibl_n;
        R = reflect(-(_e524), _e526);
        let _e530 = unnamed.materialFactors[3u];
        environmentBlend = clamp(_e530, 0f, 1f);
        previousPrefiltered = vec3<f32>(0f, 0f, 0f);
        let _e532 = environmentBlend;
        if (_e532 < 1f) {
            let _e534 = R;
            let _e535 = roughness_1;
            let _e536 = textureNumLevels(previousRadianceCube);
            let _e541 = textureSampleLevel(previousRadianceCube, previousRadianceCube_sampler, _e534, (_e535 * f32((i32(_e536) - 1i))));
            previousPrefiltered = _e541.xyz;
        }
        let _e543 = previousPrefiltered;
        prefiltered = _e543;
        let _e544 = environmentBlend;
        if (_e544 > 0f) {
            let _e546 = R;
            let _e547 = roughness_1;
            let _e548 = textureNumLevels(radianceCube);
            let _e553 = textureSampleLevel(radianceCube, radianceCube_sampler, _e546, (_e547 * f32((i32(_e548) - 1i))));
            currentPrefiltered = _e553.xyz;
            let _e555 = environmentBlend;
            if (_e555 == 1f) {
                let _e557 = currentPrefiltered;
                local_2 = _e557;
            } else {
                let _e558 = previousPrefiltered;
                let _e559 = currentPrefiltered;
                let _e560 = environmentBlend;
                local_2 = mix(_e558, _e559, vec3(_e560));
            }
            let _e563 = local_2;
            prefiltered = _e563;
        }
        let _e564 = NdotV;
        let _e565 = roughness_1;
        let _e567 = textureSampleLevel(brdfLut, brdfLut_sampler, vec2<f32>(_e564, _e565), 0f);
        envBRDF = _e567.xy;
        let _e569 = prefiltered;
        let _e570 = F_amb;
        let _e572 = envBRDF[0u];
        let _e575 = envBRDF[1u];
        let _e579 = ao;
        specularIBL = ((_e569 * ((_e570 * _e572) + vec3(_e575))) * _e579);
        let _e581 = gl_FragCoord_1;
        let _e583 = textureDimensions(gtaoMap, 0i);
        gtaoUV = (_e581.xy / vec2<f32>(vec2<i32>(_e583)));
        let _e590 = unnamed.packed_indices[2i][3u];
        if (_e590 != 0u) {
            let _e592 = gtaoUV;
            let _e593 = textureSampleLevel(gtaoMap, gtaoMap_sampler, _e592, 0f);
            local_3 = _e593.x;
        } else {
            local_3 = 1f;
        }
        let _e595 = local_3;
        gtao_vis = _e595;
        let _e596 = gtao_vis;
        let _e597 = specularIBL;
        specularIBL = (_e597 * _e596);
        let _e599 = specularIBL;
        let _e600 = base;
        let _e602 = (_e600.xyz + _e599);
        base[0u] = _e602.x;
        base[1u] = _e602.y;
        base[2u] = _e602.z;
    }
    let _e609 = wired_advanced_fog_enabled_u0028_();
    if _e609 {
        let _e610 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e610;
        let _e611 = base;
        let _e614 = unnamed.advancedFogColorDensity;
        let _e616 = fogAmount;
        let _e618 = mix(_e611.xyz, _e614.xyz, vec3(_e616));
        base[0u] = _e618.x;
        base[1u] = _e618.y;
        base[2u] = _e618.z;
    }
    if override_type_3_15 {
        let _e626 = base[3u];
        if (_e626 == 0f) {
            discard;
        }
    } else {
        if override_type_3_16 {
            let _e628 = base;
            let _e630 = base;
            if (dot(_e628.xyz, _e630.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e634 = base;
    out_color = _e634;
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
