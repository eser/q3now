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

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_: bool = (tex_mode == 1i);
override override_type_6_1: bool = (tex_mode == 2i);
override override_type_6_2: bool = (override_type_6_ || override_type_6_1);
override override_type_6_3: bool = (tex_mode == 3i);
override override_type_6_4: bool = (tex_mode == 4i);
override override_type_6_5: bool = (tex_mode == 5i);
override override_type_6_6: bool = (tex_mode == 6i);
override override_type_6_7: bool = (tex_mode == 7i);
override override_type_6_8: bool = (lightmap_slot != 0i);
override override_type_6_9: bool = (lightmap_slot != 0i);
override override_type_6_10: bool = (lightmap_slot == 1i);
override override_type_6_11: bool = (lightmap_slot == 2i);
override override_type_6_12: bool = (lightmap_slot == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_13: bool = (discard_mode == 1i);
override override_type_6_14: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e107 = (*sceneColor)[0u];
    let _e109 = (*sceneColor)[1u];
    let _e111 = (*sceneColor)[2u];
    let _e116 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e107, max(_e109, _e111)), 0f, 1f), 0f, 0f, clamp(_e116, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e107 + 0.5f));
    let _e112 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e114 = fogType;
    let _e117 = fogType;
    return (((_e112 > 0.5f) && (_e114 >= 1i)) && (_e117 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e107 = wired_advanced_fog_enabled_u0028_();
    if !(_e107) {
        return 0f;
    }
    let _e110 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e110, 0.000001f));
    let _e115 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e115 + 0.5f));
    let _e118 = fogType_1;
    if (_e118 == 1i) {
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e122 <= 0f) {
            return 0f;
        }
        let _e124 = viewDepth;
        let _e127 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e124 / _e127), 0f, 1f);
    }
    let _e132 = unnamed.advancedFogColorDensity[3u];
    let _e134 = viewDepth;
    opticalDepth = (max(_e132, 0f) * _e134);
    let _e136 = fogType_1;
    if (_e136 == 2i) {
        let _e138 = opticalDepth;
        return clamp((1f - exp(-(_e138))), 0f, 1f);
    }
    let _e143 = opticalDepth;
    let _e144 = opticalDepth;
    return clamp((1f - exp(-((_e143 * _e144)))), 0f, 1f);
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

    let _e117 = (*hist)[1u];
    let _e118 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e117 * _e118) - 1f))));
    let _e125 = (*hist)[0u];
    raw = clamp(_e125, 0f, 1f);
    let _e127 = raw;
    let _e128 = raw;
    let _e132 = confidence;
    v = mix(1f, (_e127 * (0.35f + (0.65f * _e128))), _e132);
    let _e134 = (*tint);
    c = clamp(_e134, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e136 = c;
    let _e139 = v;
    let _e141 = c;
    let _e145 = v;
    let _e147 = c;
    let _e151 = v;
    bounce = (((((((((_e136 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e139) - (_e141 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e145) + (_e147 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e151);
    let _e153 = (*baked);
    light = dot(_e153, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e155 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e155)));
    let _e159 = weight;
    let _e161 = v;
    let _e163 = v;
    gain = (1f - (((0.72f * _e159) * _e161) * (1f - _e163)));
    let _e167 = gain;
    let _e168 = bounce;
    let _e169 = v;
    let _e172 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e168, vec3(_e169), vec3<f32>(1f, 1f, 1f)), vec3(_e172)) * _e167);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e107 = (*rgb);
    let _e110 = unnamed.worldLightParams[0u];
    boosted = (_e107 * _e110);
    let _e113 = boosted[0u];
    let _e115 = boosted[1u];
    let _e117 = boosted[2u];
    peak = max(_e113, max(_e115, _e117));
    let _e120 = peak;
    if (_e120 > 1f) {
        let _e122 = peak;
        let _e123 = boosted;
        boosted = (_e123 / vec3(_e122));
    }
    let _e126 = boosted;
    return _e126;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e108 = (*c_1);
    (*c_1) = max(_e108, vec3<f32>(0f, 0f, 0f));
    let _e110 = (*c_1);
    cutoff = (_e110 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e112 = (*c_1);
    lo = (_e112 / vec3(12.92f));
    let _e115 = (*c_1);
    hi = pow(((_e115 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e120 = hi;
    let _e121 = lo;
    let _e122 = cutoff;
    return mix(_e120, _e121, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e122));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e120 = (*role);
    let _e122 = (*role);
    let _e127 = unnamed.packed_indices[(_e120 / 4u)][(_e122 % 4u)];
    let _e132 = (*uv);
    let _e133 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e127 >> bitcast<u32>(12i)) & 255u)], _e132);
    c_2 = _e133;
    let _e134 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e134))) == 0i) {
        let _e139 = c_2;
        param = _e139.xyz;
        let _e141 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e141.x;
        c_2[1u] = _e141.y;
        c_2[2u] = _e141.z;
    }
    let _e148 = (*slot);
    if (lightmap_slot == (_e148 + 1i)) {
        let _e151 = c_2;
        param_1 = _e151.xyz;
        let _e153 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e153.x;
        c_2[1u] = _e153.y;
        c_2[2u] = _e153.z;
    }
    let _e160 = c_2;
    return _e160;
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
    var param_18: f32;
    var param_19: vec4<f32>;
    var phi_700_: bool;
    var phi_775_: bool;

    let _e150 = frag_color0In_1;
    param_2 = _e150.xyz;
    let _e152 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e154 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e152.x, _e152.y, _e152.z, _e154);
    let _e159 = frag_color1In_1;
    param_3 = _e159.xyz;
    let _e161 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e163 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e161.x, _e161.y, _e161.z, _e163);
    let _e168 = frag_color2In_1;
    param_4 = _e168.xyz;
    let _e170 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    let _e172 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e170.x, _e170.y, _e170.z, _e172);
    param_5 = 0u;
    let _e177 = frag_tex_coord0_1;
    param_6 = _e177;
    param_7 = 0i;
    let _e178 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor0_ = _e178;
    param_8 = 1u;
    let _e179 = frag_tex_coord1_1;
    param_9 = _e179;
    param_10 = 1i;
    let _e180 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor1_ = _e180;
    param_11 = 2u;
    let _e181 = frag_tex_coord2_1;
    param_12 = _e181;
    param_13 = 2i;
    let _e182 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor2_ = _e182;
    let _e183 = sampledColor0_;
    let _e184 = frag_color0_;
    color0_ = (_e183 * _e184);
    if override_type_6_2 {
        let _e186 = sampledColor1_;
        let _e187 = frag_color1_;
        color1_ = (_e186 * _e187);
        let _e189 = sampledColor2_;
        let _e190 = frag_color2_;
        color2_ = (_e189 * _e190);
        let _e192 = color0_;
        let _e194 = color1_;
        let _e197 = color2_;
        let _e199 = ((_e192.xyz + _e194.xyz) + _e197.xyz);
        let _e201 = color0_[3u];
        let _e203 = color1_[3u];
        let _e206 = color2_[3u];
        base = vec4<f32>(_e199.x, _e199.y, _e199.z, ((_e201 * _e203) * _e206));
    } else {
        if override_type_6_3 {
            let _e212 = sampledColor1_;
            let _e213 = frag_color1_;
            color1_1 = (_e212 * _e213);
            let _e215 = sampledColor2_;
            let _e216 = frag_color2_;
            color2_1 = (_e215 * _e216);
            let _e219 = color0_[3u];
            let _e220 = color0_;
            color0_ = (_e220 * _e219);
            let _e223 = color1_1[3u];
            let _e224 = color1_1;
            color1_1 = (_e224 * _e223);
            let _e227 = color2_1[3u];
            let _e228 = color2_1;
            color2_1 = (_e228 * _e227);
            let _e230 = color0_;
            let _e232 = color1_1;
            let _e235 = color2_1;
            let _e237 = ((_e230.xyz + _e232.xyz) + _e235.xyz);
            let _e239 = color0_[3u];
            let _e241 = color1_1[3u];
            let _e244 = color2_1[3u];
            base = vec4<f32>(_e237.x, _e237.y, _e237.z, ((_e239 * _e241) * _e244));
        } else {
            if override_type_6_4 {
                let _e250 = sampledColor1_;
                let _e251 = frag_color1_;
                color1_2 = (_e250 * _e251);
                let _e253 = sampledColor2_;
                let _e254 = frag_color2_;
                color2_2 = (_e253 * _e254);
                let _e257 = color0_[3u];
                let _e259 = color0_;
                color0_ = (_e259 * (1f - _e257));
                let _e262 = color1_2[3u];
                let _e264 = color1_2;
                color1_2 = (_e264 * (1f - _e262));
                let _e267 = color2_2[3u];
                let _e269 = color2_2;
                color2_2 = (_e269 * (1f - _e267));
                let _e271 = color0_;
                let _e273 = color1_2;
                let _e276 = color2_2;
                let _e278 = ((_e271.xyz + _e273.xyz) + _e276.xyz);
                let _e280 = color0_[3u];
                let _e282 = color1_2[3u];
                let _e285 = color2_2[3u];
                base = vec4<f32>(_e278.x, _e278.y, _e278.z, ((_e280 * _e282) * _e285));
            } else {
                if override_type_6_5 {
                    let _e291 = sampledColor1_;
                    let _e292 = frag_color1_;
                    color1_3 = (_e291 * _e292);
                    let _e294 = sampledColor2_;
                    let _e295 = frag_color2_;
                    color2_3 = (_e294 * _e295);
                    let _e297 = color0_;
                    let _e298 = color1_3;
                    let _e300 = color1_3[3u];
                    let _e303 = color2_3;
                    let _e305 = color2_3[3u];
                    base = mix(mix(_e297, _e298, vec4(_e300)), _e303, vec4(_e305));
                } else {
                    if override_type_6_6 {
                        let _e308 = sampledColor1_;
                        let _e309 = frag_color1_;
                        color1_4 = (_e308 * _e309);
                        let _e311 = sampledColor2_;
                        let _e312 = frag_color2_;
                        color2_4 = (_e311 * _e312);
                        let _e314 = color2_4;
                        let _e315 = color1_4;
                        let _e316 = color0_;
                        let _e318 = color1_4[3u];
                        let _e322 = color2_4[3u];
                        base = mix(_e314, mix(_e315, _e316, vec4(_e318)), vec4(_e322));
                    } else {
                        if override_type_6_7 {
                            let _e325 = sampledColor1_;
                            let _e326 = frag_color1_;
                            color1_5 = (_e325 * _e326);
                            let _e328 = sampledColor2_;
                            let _e329 = frag_color2_;
                            color2_5 = (_e328 * _e329);
                            let _e331 = color2_5;
                            let _e333 = color2_5[3u];
                            let _e336 = color1_5;
                            let _e338 = color1_5[3u];
                            let _e342 = color0_;
                            base = (((_e331 + vec4(_e333)) * (_e336 + vec4(_e338))) * _e342);
                        } else {
                            let _e344 = sampledColor1_;
                            let _e345 = frag_color1_;
                            color1_6 = (_e344 * _e345);
                            let _e347 = sampledColor2_;
                            let _e348 = frag_color2_;
                            color2_6 = (_e347 * _e348);
                            let _e350 = color0_;
                            let _e352 = color1_6;
                            let _e355 = color2_6;
                            let _e357 = ((_e350.xyz * _e352.xyz) * _e355.xyz);
                            base[0u] = _e357.x;
                            base[1u] = _e357.y;
                            base[2u] = _e357.z;
                            let _e365 = color0_[3u];
                            let _e367 = color1_6[3u];
                            let _e370 = color2_6[3u];
                            base[3u] = ((_e365 * _e367) * _e370);
                        }
                    }
                }
            }
        }
    }
    phi_700_ = override_type_6_8;
    if override_type_6_8 {
        let _e374 = unnamed.worldLightParams;
        phi_700_ = any((_e374.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e379 = phi_700_;
    if _e379 {
        let _e382 = unnamed.worldLightParams[1u];
        wetness = clamp(_e382, 0f, 1f);
        let _e386 = unnamed.worldLightParams[2u];
        frost = clamp(_e386, 0f, 1f);
        let _e388 = base;
        luminance = dot(_e388.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e391 = wetness;
        let _e393 = base;
        let _e395 = (_e393.xyz * mix(1f, 0.82f, _e391));
        base[0u] = _e395.x;
        base[1u] = _e395.y;
        base[2u] = _e395.z;
        let _e402 = base;
        let _e404 = luminance;
        let _e406 = luminance;
        let _e408 = luminance;
        let _e410 = frost;
        let _e413 = mix(_e402.xyz, vec3<f32>((_e404 * 0.88f), (_e406 * 0.94f), _e408), vec3((_e410 * 0.55f)));
        base[0u] = _e413.x;
        base[1u] = _e413.y;
        base[2u] = _e413.z;
    }
    let _e422 = unnamed.materialFactors[0u];
    if (_e422 >= 0f) {
        let _e425 = unnamed.materialBaseColor;
        let _e426 = base;
        base = (_e426 * _e425);
    }
    let _e431 = unnamed.packed_indices[2i][3u];
    let _e433 = ((_e431 != 0u) && override_type_6_9);
    phi_775_ = _e433;
    if _e433 {
        let _e434 = textureDimensions(gtaoMap, 0i);
        phi_775_ = (vec2<i32>(_e434).x > 8i);
    }
    let _e439 = phi_775_;
    if _e439 {
        let _e440 = sampledColor0_;
        tint_1 = _e440.xyz;
        if override_type_6_10 {
            let _e442 = sampledColor1_;
            tint_1 = _e442.xyz;
        }
        let _e444 = sampledColor0_;
        baked_1 = _e444.xyz;
        if override_type_6_11 {
            let _e446 = sampledColor1_;
            baked_1 = _e446.xyz;
        }
        if override_type_6_12 {
            let _e448 = sampledColor2_;
            baked_1 = _e448.xyz;
        }
        let _e450 = gl_FragCoord_1;
        let _e453 = textureLoad(gtaoMap, vec2<i32>(_e450.xy), 0i);
        let _e454 = tint_1;
        param_14 = _e454;
        let _e455 = baked_1;
        param_15 = _e455;
        param_16 = _e453.xy;
        let _e458 = gl_FragCoord_1[3u];
        param_17 = _e458;
        let _e459 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_14), (&param_15), (&param_16), (&param_17));
        let _e460 = base;
        let _e462 = (_e460.xyz * _e459);
        base[0u] = _e462.x;
        base[1u] = _e462.y;
        base[2u] = _e462.z;
    }
    let _e469 = color0_;
    let _e472 = unnamed.emissionRadiance;
    let _e475 = base;
    let _e477 = (_e475.xyz + (_e469.xyz * _e472.xyz));
    base[0u] = _e477.x;
    base[1u] = _e477.y;
    base[2u] = _e477.z;
    let _e484 = wired_advanced_fog_enabled_u0028_();
    if _e484 {
        let _e485 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e485;
        let _e486 = base;
        let _e489 = unnamed.advancedFogColorDensity;
        let _e491 = fogAmount;
        let _e493 = mix(_e486.xyz, _e489.xyz, vec3(_e491));
        base[0u] = _e493.x;
        base[1u] = _e493.y;
        base[2u] = _e493.z;
    }
    if override_type_6_13 {
        let _e501 = base[3u];
        if (_e501 == 0f) {
            discard;
        }
    } else {
        if override_type_6_14 {
            let _e503 = base;
            let _e505 = base;
            if (dot(_e503.xyz, _e505.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e509 = base;
    out_color = _e509;
    param_18 = 1f;
    let _e510 = base;
    param_19 = _e510;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_18), (&param_19));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
