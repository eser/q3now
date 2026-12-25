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
@id(6) override tex_mode: i32 = 0i;
override override_type_3_: bool = (tex_mode == 1i);
override override_type_3_1: bool = (tex_mode == 2i);
override override_type_3_2: bool = (override_type_3_ || override_type_3_1);
override override_type_3_3: bool = (tex_mode == 3i);
override override_type_3_4: bool = (tex_mode == 4i);
override override_type_3_5: bool = (tex_mode == 5i);
override override_type_3_6: bool = (tex_mode == 6i);
override override_type_3_7: bool = (tex_mode == 7i);
override override_type_3_8: bool = (lightmap_slot != 0i);
override override_type_3_9: bool = (lightmap_slot != 0i);
override override_type_3_10: bool = (lightmap_slot == 1i);
override override_type_3_11: bool = (lightmap_slot == 2i);
override override_type_3_12: bool = (lightmap_slot == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_13: bool = (discard_mode == 1i);
override override_type_3_14: bool = (discard_mode == 2i);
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e100 + 0.5f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e107 = fogType;
    let _e110 = fogType;
    return (((_e105 > 0.5f) && (_e107 >= 1i)) && (_e110 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e100 = wired_advanced_fog_enabled_u0028_();
    if !(_e100) {
        return 0f;
    }
    let _e103 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e103, 0.000001f));
    let _e108 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e108 + 0.5f));
    let _e111 = fogType_1;
    if (_e111 == 1i) {
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e115 <= 0f) {
            return 0f;
        }
        let _e117 = viewDepth;
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e117 / _e120), 0f, 1f);
    }
    let _e125 = unnamed.advancedFogColorDensity[3u];
    let _e127 = viewDepth;
    opticalDepth = (max(_e125, 0f) * _e127);
    let _e129 = fogType_1;
    if (_e129 == 2i) {
        let _e131 = opticalDepth;
        return clamp((1f - exp(-(_e131))), 0f, 1f);
    }
    let _e136 = opticalDepth;
    let _e137 = opticalDepth;
    return clamp((1f - exp(-((_e136 * _e137)))), 0f, 1f);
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

    let _e110 = (*hist)[1u];
    let _e111 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e110 * _e111) - 1f))));
    let _e118 = (*hist)[0u];
    raw = clamp(_e118, 0f, 1f);
    let _e120 = raw;
    let _e121 = raw;
    let _e125 = confidence;
    v = mix(1f, (_e120 * (0.35f + (0.65f * _e121))), _e125);
    let _e127 = (*tint);
    c = clamp(_e127, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e129 = c;
    let _e132 = v;
    let _e134 = c;
    let _e138 = v;
    let _e140 = c;
    let _e144 = v;
    bounce = (((((((((_e129 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e132) - (_e134 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e138) + (_e140 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e144);
    let _e146 = (*baked);
    light = dot(_e146, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e148 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e148)));
    let _e152 = weight;
    let _e154 = v;
    let _e156 = v;
    gain = (1f - (((0.72f * _e152) * _e154) * (1f - _e156)));
    let _e160 = gain;
    let _e161 = bounce;
    let _e162 = v;
    let _e165 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e161, vec3(_e162), vec3<f32>(1f, 1f, 1f)), vec3(_e165)) * _e160);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e100 = (*rgb);
    let _e103 = unnamed.worldLightParams[0u];
    boosted = (_e100 * _e103);
    let _e106 = boosted[0u];
    let _e108 = boosted[1u];
    let _e110 = boosted[2u];
    peak = max(_e106, max(_e108, _e110));
    let _e113 = peak;
    if (_e113 > 1f) {
        let _e115 = peak;
        let _e116 = boosted;
        boosted = (_e116 / vec3(_e115));
    }
    let _e119 = boosted;
    return _e119;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e101 = (*c_1);
    (*c_1) = max(_e101, vec3<f32>(0f, 0f, 0f));
    let _e103 = (*c_1);
    cutoff = (_e103 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e105 = (*c_1);
    lo = (_e105 / vec3(12.92f));
    let _e108 = (*c_1);
    hi = pow(((_e108 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e113 = hi;
    let _e114 = lo;
    let _e115 = cutoff;
    return mix(_e113, _e114, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e115));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e113 = (*role);
    let _e115 = (*role);
    let _e120 = unnamed.packed_indices[(_e113 / 4u)][(_e115 % 4u)];
    let _e125 = (*uv);
    let _e126 = textureSample(wired_bindless_images[(_e110 & 4095u)], wired_bindless_samplers[((_e120 >> bitcast<u32>(12i)) & 255u)], _e125);
    c_2 = _e126;
    let _e127 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e127))) == 0i) {
        let _e132 = c_2;
        param = _e132.xyz;
        let _e134 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e134.x;
        c_2[1u] = _e134.y;
        c_2[2u] = _e134.z;
    }
    let _e141 = (*slot);
    if (lightmap_slot == (_e141 + 1i)) {
        let _e144 = c_2;
        param_1 = _e144.xyz;
        let _e146 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e146.x;
        c_2[1u] = _e146.y;
        c_2[2u] = _e146.z;
    }
    let _e153 = c_2;
    return _e153;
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;
    var param_16: vec2<f32>;
    var param_17: f32;
    var fogAmount: f32;
    var phi_676_: bool;
    var phi_751_: bool;

    let _e141 = frag_color0In_1;
    param_2 = _e141.xyz;
    let _e143 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e145 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e143.x, _e143.y, _e143.z, _e145);
    let _e150 = frag_color1In_1;
    param_3 = _e150.xyz;
    let _e152 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e154 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e152.x, _e152.y, _e152.z, _e154);
    let _e159 = frag_color2In_1;
    param_4 = _e159.xyz;
    let _e161 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    let _e163 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e161.x, _e161.y, _e161.z, _e163);
    param_5 = 0u;
    let _e168 = frag_tex_coord0_1;
    param_6 = _e168;
    param_7 = 0i;
    let _e169 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor0_ = _e169;
    param_8 = 1u;
    let _e170 = frag_tex_coord1_1;
    param_9 = _e170;
    param_10 = 1i;
    let _e171 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor1_ = _e171;
    param_11 = 2u;
    let _e172 = frag_tex_coord2_1;
    param_12 = _e172;
    param_13 = 2i;
    let _e173 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor2_ = _e173;
    let _e174 = sampledColor0_;
    let _e175 = frag_color0_;
    color0_ = (_e174 * _e175);
    if override_type_3_2 {
        let _e177 = sampledColor1_;
        let _e178 = frag_color1_;
        color1_ = (_e177 * _e178);
        let _e180 = sampledColor2_;
        let _e181 = frag_color2_;
        color2_ = (_e180 * _e181);
        let _e183 = color0_;
        let _e185 = color1_;
        let _e188 = color2_;
        let _e190 = ((_e183.xyz + _e185.xyz) + _e188.xyz);
        let _e192 = color0_[3u];
        let _e194 = color1_[3u];
        let _e197 = color2_[3u];
        base = vec4<f32>(_e190.x, _e190.y, _e190.z, ((_e192 * _e194) * _e197));
    } else {
        if override_type_3_3 {
            let _e203 = sampledColor1_;
            let _e204 = frag_color1_;
            color1_1 = (_e203 * _e204);
            let _e206 = sampledColor2_;
            let _e207 = frag_color2_;
            color2_1 = (_e206 * _e207);
            let _e210 = color0_[3u];
            let _e211 = color0_;
            color0_ = (_e211 * _e210);
            let _e214 = color1_1[3u];
            let _e215 = color1_1;
            color1_1 = (_e215 * _e214);
            let _e218 = color2_1[3u];
            let _e219 = color2_1;
            color2_1 = (_e219 * _e218);
            let _e221 = color0_;
            let _e223 = color1_1;
            let _e226 = color2_1;
            let _e228 = ((_e221.xyz + _e223.xyz) + _e226.xyz);
            let _e230 = color0_[3u];
            let _e232 = color1_1[3u];
            let _e235 = color2_1[3u];
            base = vec4<f32>(_e228.x, _e228.y, _e228.z, ((_e230 * _e232) * _e235));
        } else {
            if override_type_3_4 {
                let _e241 = sampledColor1_;
                let _e242 = frag_color1_;
                color1_2 = (_e241 * _e242);
                let _e244 = sampledColor2_;
                let _e245 = frag_color2_;
                color2_2 = (_e244 * _e245);
                let _e248 = color0_[3u];
                let _e250 = color0_;
                color0_ = (_e250 * (1f - _e248));
                let _e253 = color1_2[3u];
                let _e255 = color1_2;
                color1_2 = (_e255 * (1f - _e253));
                let _e258 = color2_2[3u];
                let _e260 = color2_2;
                color2_2 = (_e260 * (1f - _e258));
                let _e262 = color0_;
                let _e264 = color1_2;
                let _e267 = color2_2;
                let _e269 = ((_e262.xyz + _e264.xyz) + _e267.xyz);
                let _e271 = color0_[3u];
                let _e273 = color1_2[3u];
                let _e276 = color2_2[3u];
                base = vec4<f32>(_e269.x, _e269.y, _e269.z, ((_e271 * _e273) * _e276));
            } else {
                if override_type_3_5 {
                    let _e282 = sampledColor1_;
                    let _e283 = frag_color1_;
                    color1_3 = (_e282 * _e283);
                    let _e285 = sampledColor2_;
                    let _e286 = frag_color2_;
                    color2_3 = (_e285 * _e286);
                    let _e288 = color0_;
                    let _e289 = color1_3;
                    let _e291 = color1_3[3u];
                    let _e294 = color2_3;
                    let _e296 = color2_3[3u];
                    base = mix(mix(_e288, _e289, vec4(_e291)), _e294, vec4(_e296));
                } else {
                    if override_type_3_6 {
                        let _e299 = sampledColor1_;
                        let _e300 = frag_color1_;
                        color1_4 = (_e299 * _e300);
                        let _e302 = sampledColor2_;
                        let _e303 = frag_color2_;
                        color2_4 = (_e302 * _e303);
                        let _e305 = color2_4;
                        let _e306 = color1_4;
                        let _e307 = color0_;
                        let _e309 = color1_4[3u];
                        let _e313 = color2_4[3u];
                        base = mix(_e305, mix(_e306, _e307, vec4(_e309)), vec4(_e313));
                    } else {
                        if override_type_3_7 {
                            let _e316 = sampledColor1_;
                            let _e317 = frag_color1_;
                            color1_5 = (_e316 * _e317);
                            let _e319 = sampledColor2_;
                            let _e320 = frag_color2_;
                            color2_5 = (_e319 * _e320);
                            let _e322 = color2_5;
                            let _e324 = color2_5[3u];
                            let _e327 = color1_5;
                            let _e329 = color1_5[3u];
                            let _e333 = color0_;
                            base = (((_e322 + vec4(_e324)) * (_e327 + vec4(_e329))) * _e333);
                        } else {
                            let _e335 = sampledColor1_;
                            let _e336 = frag_color1_;
                            color1_6 = (_e335 * _e336);
                            let _e338 = sampledColor2_;
                            let _e339 = frag_color2_;
                            color2_6 = (_e338 * _e339);
                            let _e341 = color0_;
                            let _e343 = color1_6;
                            let _e346 = color2_6;
                            let _e348 = ((_e341.xyz * _e343.xyz) * _e346.xyz);
                            base[0u] = _e348.x;
                            base[1u] = _e348.y;
                            base[2u] = _e348.z;
                            let _e356 = color0_[3u];
                            let _e358 = color1_6[3u];
                            let _e361 = color2_6[3u];
                            base[3u] = ((_e356 * _e358) * _e361);
                        }
                    }
                }
            }
        }
    }
    phi_676_ = override_type_3_8;
    if override_type_3_8 {
        let _e365 = unnamed.worldLightParams;
        phi_676_ = any((_e365.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e370 = phi_676_;
    if _e370 {
        let _e373 = unnamed.worldLightParams[1u];
        wetness = clamp(_e373, 0f, 1f);
        let _e377 = unnamed.worldLightParams[2u];
        frost = clamp(_e377, 0f, 1f);
        let _e379 = base;
        luminance = dot(_e379.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e382 = wetness;
        let _e384 = base;
        let _e386 = (_e384.xyz * mix(1f, 0.82f, _e382));
        base[0u] = _e386.x;
        base[1u] = _e386.y;
        base[2u] = _e386.z;
        let _e393 = base;
        let _e395 = luminance;
        let _e397 = luminance;
        let _e399 = luminance;
        let _e401 = frost;
        let _e404 = mix(_e393.xyz, vec3<f32>((_e395 * 0.88f), (_e397 * 0.94f), _e399), vec3((_e401 * 0.55f)));
        base[0u] = _e404.x;
        base[1u] = _e404.y;
        base[2u] = _e404.z;
    }
    let _e413 = unnamed.materialFactors[0u];
    if (_e413 >= 0f) {
        let _e416 = unnamed.materialBaseColor;
        let _e417 = base;
        base = (_e417 * _e416);
    }
    let _e422 = unnamed.packed_indices[2i][3u];
    let _e424 = ((_e422 != 0u) && override_type_3_9);
    phi_751_ = _e424;
    if _e424 {
        let _e425 = textureDimensions(gtaoMap, 0i);
        phi_751_ = (vec2<i32>(_e425).x > 8i);
    }
    let _e430 = phi_751_;
    if _e430 {
        let _e431 = sampledColor0_;
        tint_1 = _e431.xyz;
        if override_type_3_10 {
            let _e433 = sampledColor1_;
            tint_1 = _e433.xyz;
        }
        let _e435 = sampledColor0_;
        baked_1 = _e435.xyz;
        if override_type_3_11 {
            let _e437 = sampledColor1_;
            baked_1 = _e437.xyz;
        }
        if override_type_3_12 {
            let _e439 = sampledColor2_;
            baked_1 = _e439.xyz;
        }
        let _e441 = gl_FragCoord_1;
        let _e444 = textureLoad(gtaoMap, vec2<i32>(_e441.xy), 0i);
        let _e445 = tint_1;
        param_14 = _e445;
        let _e446 = baked_1;
        param_15 = _e446;
        param_16 = _e444.xy;
        let _e449 = gl_FragCoord_1[3u];
        param_17 = _e449;
        let _e450 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_14), (&param_15), (&param_16), (&param_17));
        let _e451 = base;
        let _e453 = (_e451.xyz * _e450);
        base[0u] = _e453.x;
        base[1u] = _e453.y;
        base[2u] = _e453.z;
    }
    let _e460 = color0_;
    let _e463 = unnamed.emissionRadiance;
    let _e466 = base;
    let _e468 = (_e466.xyz + (_e460.xyz * _e463.xyz));
    base[0u] = _e468.x;
    base[1u] = _e468.y;
    base[2u] = _e468.z;
    let _e475 = wired_advanced_fog_enabled_u0028_();
    if _e475 {
        let _e476 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e476;
        let _e477 = base;
        let _e480 = unnamed.advancedFogColorDensity;
        let _e482 = fogAmount;
        let _e484 = mix(_e477.xyz, _e480.xyz, vec3(_e482));
        base[0u] = _e484.x;
        base[1u] = _e484.y;
        base[2u] = _e484.z;
    }
    if override_type_3_13 {
        let _e492 = base[3u];
        if (_e492 == 0f) {
            discard;
        }
    } else {
        if override_type_3_14 {
            let _e494 = base;
            let _e496 = base;
            if (dot(_e494.xyz, _e496.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e500 = base;
    out_color = _e500;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e15 = out_color;
    return _e15;
}
