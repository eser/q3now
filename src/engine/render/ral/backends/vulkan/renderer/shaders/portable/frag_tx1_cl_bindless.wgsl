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

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e107 = (*hist)[1u];
    let _e108 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e107 * _e108) - 1f))));
    let _e115 = (*hist)[0u];
    raw = clamp(_e115, 0f, 1f);
    let _e117 = raw;
    let _e118 = raw;
    let _e122 = confidence;
    v = mix(1f, (_e117 * (0.35f + (0.65f * _e118))), _e122);
    let _e124 = (*tint);
    c = clamp(_e124, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e126 = c;
    let _e129 = v;
    let _e131 = c;
    let _e135 = v;
    let _e137 = c;
    let _e141 = v;
    bounce = (((((((((_e126 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e129) - (_e131 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e135) + (_e137 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e141);
    let _e143 = (*baked);
    light = dot(_e143, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e145 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e145)));
    let _e149 = weight;
    let _e151 = v;
    let _e153 = v;
    gain = (1f - (((0.72f * _e149) * _e151) * (1f - _e153)));
    let _e157 = gain;
    let _e158 = bounce;
    let _e159 = v;
    let _e162 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e158, vec3(_e159), vec3<f32>(1f, 1f, 1f)), vec3(_e162)) * _e157);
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

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e98 = (*c_1);
    (*c_1) = max(_e98, vec3<f32>(0f, 0f, 0f));
    let _e100 = (*c_1);
    cutoff = (_e100 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e102 = (*c_1);
    lo = (_e102 / vec3(12.92f));
    let _e105 = (*c_1);
    hi = pow(((_e105 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e110 = hi;
    let _e111 = lo;
    let _e112 = cutoff;
    return mix(_e110, _e111, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e112));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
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
    c_2 = _e123;
    let _e124 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e124))) == 0i) {
        let _e129 = c_2;
        param = _e129.xyz;
        let _e131 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e131.x;
        c_2[1u] = _e131.y;
        c_2[2u] = _e131.z;
    }
    let _e138 = (*slot);
    if (lightmap_slot == (_e138 + 1i)) {
        let _e141 = c_2;
        param_1 = _e141.xyz;
        let _e143 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e143.x;
        c_2[1u] = _e143.y;
        c_2[2u] = _e143.z;
    }
    let _e150 = c_2;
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
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_10: vec3<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;
    var param_13: f32;
    var fogAmount: f32;
    var phi_580_: bool;
    var phi_655_: bool;

    let _e125 = frag_color0In_1;
    param_2 = _e125.xyz;
    let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e129 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e127.x, _e127.y, _e127.z, _e129);
    let _e134 = frag_color1In_1;
    param_3 = _e134.xyz;
    let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e138 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e136.x, _e136.y, _e136.z, _e138);
    param_4 = 0u;
    let _e143 = frag_tex_coord0_1;
    param_5 = _e143;
    param_6 = 0i;
    let _e144 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    sampledColor0_ = _e144;
    param_7 = 1u;
    let _e145 = frag_tex_coord1_1;
    param_8 = _e145;
    param_9 = 1i;
    let _e146 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor1_ = _e146;
    let _e147 = sampledColor0_;
    let _e148 = frag_color0_;
    color0_ = (_e147 * _e148);
    if override_type_3_2 {
        let _e150 = sampledColor1_;
        let _e151 = frag_color1_;
        color1_ = (_e150 * _e151);
        let _e153 = color0_;
        let _e155 = color1_;
        let _e157 = (_e153.xyz + _e155.xyz);
        let _e159 = color0_[3u];
        let _e161 = color1_[3u];
        base = vec4<f32>(_e157.x, _e157.y, _e157.z, (_e159 * _e161));
    } else {
        if override_type_3_3 {
            let _e167 = sampledColor1_;
            let _e168 = frag_color1_;
            color1_1 = (_e167 * _e168);
            let _e171 = color0_[3u];
            let _e172 = color0_;
            color0_ = (_e172 * _e171);
            let _e175 = color1_1[3u];
            let _e176 = color1_1;
            color1_1 = (_e176 * _e175);
            let _e178 = color0_;
            let _e180 = color1_1;
            let _e182 = (_e178.xyz + _e180.xyz);
            let _e184 = color0_[3u];
            let _e186 = color1_1[3u];
            base = vec4<f32>(_e182.x, _e182.y, _e182.z, (_e184 * _e186));
        } else {
            if override_type_3_4 {
                let _e192 = sampledColor1_;
                let _e193 = frag_color1_;
                color1_2 = (_e192 * _e193);
                let _e196 = color0_[3u];
                let _e198 = color0_;
                color0_ = (_e198 * (1f - _e196));
                let _e201 = color1_2[3u];
                let _e203 = color1_2;
                color1_2 = (_e203 * (1f - _e201));
                let _e205 = color0_;
                let _e207 = color1_2;
                let _e209 = (_e205.xyz + _e207.xyz);
                let _e211 = color0_[3u];
                let _e213 = color1_2[3u];
                base = vec4<f32>(_e209.x, _e209.y, _e209.z, (_e211 * _e213));
            } else {
                if override_type_3_5 {
                    let _e219 = sampledColor1_;
                    let _e220 = frag_color1_;
                    color1_3 = (_e219 * _e220);
                    let _e222 = color0_;
                    let _e223 = color1_3;
                    let _e225 = color1_3[3u];
                    base = mix(_e222, _e223, vec4(_e225));
                } else {
                    if override_type_3_6 {
                        let _e228 = sampledColor1_;
                        let _e229 = frag_color1_;
                        color1_4 = (_e228 * _e229);
                        let _e231 = color1_4;
                        let _e232 = color0_;
                        let _e234 = color1_4[3u];
                        base = mix(_e231, _e232, vec4(_e234));
                    } else {
                        if override_type_3_7 {
                            let _e237 = sampledColor1_;
                            let _e238 = frag_color1_;
                            color1_5 = (_e237 * _e238);
                            let _e240 = color1_5;
                            let _e242 = color1_5[3u];
                            let _e245 = color0_;
                            base = ((_e240 + vec4(_e242)) * _e245);
                        } else {
                            let _e247 = sampledColor1_;
                            let _e248 = frag_color1_;
                            color1_6 = (_e247 * _e248);
                            let _e250 = color0_;
                            let _e252 = color1_6;
                            let _e254 = (_e250.xyz * _e252.xyz);
                            base[0u] = _e254.x;
                            base[1u] = _e254.y;
                            base[2u] = _e254.z;
                            let _e262 = color0_[3u];
                            let _e264 = color1_6[3u];
                            base[3u] = (_e262 * _e264);
                        }
                    }
                }
            }
        }
    }
    phi_580_ = override_type_3_8;
    if override_type_3_8 {
        let _e268 = unnamed.worldLightParams;
        phi_580_ = any((_e268.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e273 = phi_580_;
    if _e273 {
        let _e276 = unnamed.worldLightParams[1u];
        wetness = clamp(_e276, 0f, 1f);
        let _e280 = unnamed.worldLightParams[2u];
        frost = clamp(_e280, 0f, 1f);
        let _e282 = base;
        luminance = dot(_e282.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e285 = wetness;
        let _e287 = base;
        let _e289 = (_e287.xyz * mix(1f, 0.82f, _e285));
        base[0u] = _e289.x;
        base[1u] = _e289.y;
        base[2u] = _e289.z;
        let _e296 = base;
        let _e298 = luminance;
        let _e300 = luminance;
        let _e302 = luminance;
        let _e304 = frost;
        let _e307 = mix(_e296.xyz, vec3<f32>((_e298 * 0.88f), (_e300 * 0.94f), _e302), vec3((_e304 * 0.55f)));
        base[0u] = _e307.x;
        base[1u] = _e307.y;
        base[2u] = _e307.z;
    }
    let _e316 = unnamed.materialFactors[0u];
    if (_e316 >= 0f) {
        let _e319 = unnamed.materialBaseColor;
        let _e320 = base;
        base = (_e320 * _e319);
    }
    let _e325 = unnamed.packed_indices[2i][3u];
    let _e327 = ((_e325 != 0u) && override_type_3_9);
    phi_655_ = _e327;
    if _e327 {
        let _e328 = textureDimensions(gtaoMap, 0i);
        phi_655_ = (vec2<i32>(_e328).x > 8i);
    }
    let _e333 = phi_655_;
    if _e333 {
        let _e334 = sampledColor0_;
        tint_1 = _e334.xyz;
        if override_type_3_10 {
            let _e336 = sampledColor1_;
            tint_1 = _e336.xyz;
        }
        let _e338 = sampledColor0_;
        baked_1 = _e338.xyz;
        if override_type_3_11 {
            let _e340 = sampledColor1_;
            baked_1 = _e340.xyz;
        }
        let _e342 = gl_FragCoord_1;
        let _e345 = textureLoad(gtaoMap, vec2<i32>(_e342.xy), 0i);
        let _e346 = tint_1;
        param_10 = _e346;
        let _e347 = baked_1;
        param_11 = _e347;
        param_12 = _e345.xy;
        let _e350 = gl_FragCoord_1[3u];
        param_13 = _e350;
        let _e351 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_10), (&param_11), (&param_12), (&param_13));
        let _e352 = base;
        let _e354 = (_e352.xyz * _e351);
        base[0u] = _e354.x;
        base[1u] = _e354.y;
        base[2u] = _e354.z;
    }
    let _e361 = color0_;
    let _e364 = unnamed.emissionRadiance;
    let _e367 = base;
    let _e369 = (_e367.xyz + (_e361.xyz * _e364.xyz));
    base[0u] = _e369.x;
    base[1u] = _e369.y;
    base[2u] = _e369.z;
    let _e376 = wired_advanced_fog_enabled_u0028_();
    if _e376 {
        let _e377 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e377;
        let _e378 = base;
        let _e381 = unnamed.advancedFogColorDensity;
        let _e383 = fogAmount;
        let _e385 = mix(_e378.xyz, _e381.xyz, vec3(_e383));
        base[0u] = _e385.x;
        base[1u] = _e385.y;
        base[2u] = _e385.z;
    }
    if override_type_3_12 {
        let _e393 = base[3u];
        if (_e393 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e395 = base;
            let _e397 = base;
            if (dot(_e395.xyz, _e397.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e401 = base;
    out_color = _e401;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e11 = out_color;
    return _e11;
}
