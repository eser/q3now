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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e76 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e76 + 0.5f));
    let _e81 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e83 = fogType;
    let _e86 = fogType;
    return (((_e81 > 0.5f) && (_e83 >= 1i)) && (_e86 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e76 = wired_advanced_fog_enabled_u0028_();
    if !(_e76) {
        return 0f;
    }
    let _e79 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e79, 0.000001f));
    let _e84 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e84 + 0.5f));
    let _e87 = fogType_1;
    if (_e87 == 1i) {
        let _e91 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e91 <= 0f) {
            return 0f;
        }
        let _e93 = viewDepth;
        let _e96 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e93 / _e96), 0f, 1f);
    }
    let _e101 = unnamed.advancedFogColorDensity[3u];
    let _e103 = viewDepth;
    opticalDepth = (max(_e101, 0f) * _e103);
    let _e105 = fogType_1;
    if (_e105 == 2i) {
        let _e107 = opticalDepth;
        return clamp((1f - exp(-(_e107))), 0f, 1f);
    }
    let _e112 = opticalDepth;
    let _e113 = opticalDepth;
    return clamp((1f - exp(-((_e112 * _e113)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e76 = (*rgb);
    let _e79 = unnamed.worldLightParams[0u];
    boosted = (_e76 * _e79);
    let _e82 = boosted[0u];
    let _e84 = boosted[1u];
    let _e86 = boosted[2u];
    peak = max(_e82, max(_e84, _e86));
    let _e89 = peak;
    if (_e89 > 1f) {
        let _e91 = peak;
        let _e92 = boosted;
        boosted = (_e92 / vec3(_e91));
    }
    let _e95 = boosted;
    return _e95;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e77 = (*c);
    (*c) = max(_e77, vec3<f32>(0f, 0f, 0f));
    let _e79 = (*c);
    cutoff = (_e79 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e81 = (*c);
    lo = (_e81 / vec3(12.92f));
    let _e84 = (*c);
    hi = pow(((_e84 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e89 = hi;
    let _e90 = lo;
    let _e91 = cutoff;
    return mix(_e89, _e90, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e91));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e79 = (*role);
    let _e81 = (*role);
    let _e86 = unnamed.packed_indices[(_e79 / 4u)][(_e81 % 4u)];
    let _e89 = (*role);
    let _e91 = (*role);
    let _e96 = unnamed.packed_indices[(_e89 / 4u)][(_e91 % 4u)];
    let _e101 = (*uv);
    let _e102 = textureSample(wired_bindless_images[(_e86 & 4095u)], wired_bindless_samplers[((_e96 >> bitcast<u32>(12i)) & 255u)], _e101);
    c_1 = _e102;
    let _e103 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e103))) == 0i) {
        let _e108 = c_1;
        param = _e108.xyz;
        let _e110 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e110.x;
        c_1[1u] = _e110.y;
        c_1[2u] = _e110.z;
    }
    let _e117 = (*slot);
    if (lightmap_slot == (_e117 + 1i)) {
        let _e120 = c_1;
        param_1 = _e120.xyz;
        let _e122 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e122.x;
        c_1[1u] = _e122.y;
        c_1[2u] = _e122.z;
    }
    let _e129 = c_1;
    return _e129;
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
    var fogAmount: f32;
    var phi_578_: bool;

    let _e111 = frag_color0In_1;
    param_2 = _e111.xyz;
    let _e113 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e115 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e113.x, _e113.y, _e113.z, _e115);
    let _e120 = frag_color1In_1;
    param_3 = _e120.xyz;
    let _e122 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e124 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e122.x, _e122.y, _e122.z, _e124);
    let _e129 = frag_color2In_1;
    param_4 = _e129.xyz;
    let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    let _e133 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e131.x, _e131.y, _e131.z, _e133);
    param_5 = 0u;
    let _e138 = frag_tex_coord0_1;
    param_6 = _e138;
    param_7 = 0i;
    let _e139 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor0_ = _e139;
    param_8 = 1u;
    let _e140 = frag_tex_coord1_1;
    param_9 = _e140;
    param_10 = 1i;
    let _e141 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor1_ = _e141;
    param_11 = 2u;
    let _e142 = frag_tex_coord2_1;
    param_12 = _e142;
    param_13 = 2i;
    let _e143 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor2_ = _e143;
    let _e144 = sampledColor0_;
    let _e145 = frag_color0_;
    color0_ = (_e144 * _e145);
    if override_type_3_2 {
        let _e147 = sampledColor1_;
        let _e148 = frag_color1_;
        color1_ = (_e147 * _e148);
        let _e150 = sampledColor2_;
        let _e151 = frag_color2_;
        color2_ = (_e150 * _e151);
        let _e153 = color0_;
        let _e155 = color1_;
        let _e158 = color2_;
        let _e160 = ((_e153.xyz + _e155.xyz) + _e158.xyz);
        let _e162 = color0_[3u];
        let _e164 = color1_[3u];
        let _e167 = color2_[3u];
        base = vec4<f32>(_e160.x, _e160.y, _e160.z, ((_e162 * _e164) * _e167));
    } else {
        if override_type_3_3 {
            let _e173 = sampledColor1_;
            let _e174 = frag_color1_;
            color1_1 = (_e173 * _e174);
            let _e176 = sampledColor2_;
            let _e177 = frag_color2_;
            color2_1 = (_e176 * _e177);
            let _e180 = color0_[3u];
            let _e181 = color0_;
            color0_ = (_e181 * _e180);
            let _e184 = color1_1[3u];
            let _e185 = color1_1;
            color1_1 = (_e185 * _e184);
            let _e188 = color2_1[3u];
            let _e189 = color2_1;
            color2_1 = (_e189 * _e188);
            let _e191 = color0_;
            let _e193 = color1_1;
            let _e196 = color2_1;
            let _e198 = ((_e191.xyz + _e193.xyz) + _e196.xyz);
            let _e200 = color0_[3u];
            let _e202 = color1_1[3u];
            let _e205 = color2_1[3u];
            base = vec4<f32>(_e198.x, _e198.y, _e198.z, ((_e200 * _e202) * _e205));
        } else {
            if override_type_3_4 {
                let _e211 = sampledColor1_;
                let _e212 = frag_color1_;
                color1_2 = (_e211 * _e212);
                let _e214 = sampledColor2_;
                let _e215 = frag_color2_;
                color2_2 = (_e214 * _e215);
                let _e218 = color0_[3u];
                let _e220 = color0_;
                color0_ = (_e220 * (1f - _e218));
                let _e223 = color1_2[3u];
                let _e225 = color1_2;
                color1_2 = (_e225 * (1f - _e223));
                let _e228 = color2_2[3u];
                let _e230 = color2_2;
                color2_2 = (_e230 * (1f - _e228));
                let _e232 = color0_;
                let _e234 = color1_2;
                let _e237 = color2_2;
                let _e239 = ((_e232.xyz + _e234.xyz) + _e237.xyz);
                let _e241 = color0_[3u];
                let _e243 = color1_2[3u];
                let _e246 = color2_2[3u];
                base = vec4<f32>(_e239.x, _e239.y, _e239.z, ((_e241 * _e243) * _e246));
            } else {
                if override_type_3_5 {
                    let _e252 = sampledColor1_;
                    let _e253 = frag_color1_;
                    color1_3 = (_e252 * _e253);
                    let _e255 = sampledColor2_;
                    let _e256 = frag_color2_;
                    color2_3 = (_e255 * _e256);
                    let _e258 = color0_;
                    let _e259 = color1_3;
                    let _e261 = color1_3[3u];
                    let _e264 = color2_3;
                    let _e266 = color2_3[3u];
                    base = mix(mix(_e258, _e259, vec4(_e261)), _e264, vec4(_e266));
                } else {
                    if override_type_3_6 {
                        let _e269 = sampledColor1_;
                        let _e270 = frag_color1_;
                        color1_4 = (_e269 * _e270);
                        let _e272 = sampledColor2_;
                        let _e273 = frag_color2_;
                        color2_4 = (_e272 * _e273);
                        let _e275 = color2_4;
                        let _e276 = color1_4;
                        let _e277 = color0_;
                        let _e279 = color1_4[3u];
                        let _e283 = color2_4[3u];
                        base = mix(_e275, mix(_e276, _e277, vec4(_e279)), vec4(_e283));
                    } else {
                        if override_type_3_7 {
                            let _e286 = sampledColor1_;
                            let _e287 = frag_color1_;
                            color1_5 = (_e286 * _e287);
                            let _e289 = sampledColor2_;
                            let _e290 = frag_color2_;
                            color2_5 = (_e289 * _e290);
                            let _e292 = color2_5;
                            let _e294 = color2_5[3u];
                            let _e297 = color1_5;
                            let _e299 = color1_5[3u];
                            let _e303 = color0_;
                            base = (((_e292 + vec4(_e294)) * (_e297 + vec4(_e299))) * _e303);
                        } else {
                            let _e305 = sampledColor1_;
                            let _e306 = frag_color1_;
                            color1_6 = (_e305 * _e306);
                            let _e308 = sampledColor2_;
                            let _e309 = frag_color2_;
                            color2_6 = (_e308 * _e309);
                            let _e311 = color0_;
                            let _e313 = color1_6;
                            let _e316 = color2_6;
                            let _e318 = ((_e311.xyz * _e313.xyz) * _e316.xyz);
                            base[0u] = _e318.x;
                            base[1u] = _e318.y;
                            base[2u] = _e318.z;
                            let _e326 = color0_[3u];
                            let _e328 = color1_6[3u];
                            let _e331 = color2_6[3u];
                            base[3u] = ((_e326 * _e328) * _e331);
                        }
                    }
                }
            }
        }
    }
    phi_578_ = override_type_3_8;
    if override_type_3_8 {
        let _e335 = unnamed.worldLightParams;
        phi_578_ = any((_e335.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e340 = phi_578_;
    if _e340 {
        let _e343 = unnamed.worldLightParams[1u];
        wetness = clamp(_e343, 0f, 1f);
        let _e347 = unnamed.worldLightParams[2u];
        frost = clamp(_e347, 0f, 1f);
        let _e349 = base;
        luminance = dot(_e349.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e352 = wetness;
        let _e354 = base;
        let _e356 = (_e354.xyz * mix(1f, 0.82f, _e352));
        base[0u] = _e356.x;
        base[1u] = _e356.y;
        base[2u] = _e356.z;
        let _e363 = base;
        let _e365 = luminance;
        let _e367 = luminance;
        let _e369 = luminance;
        let _e371 = frost;
        let _e374 = mix(_e363.xyz, vec3<f32>((_e365 * 0.88f), (_e367 * 0.94f), _e369), vec3((_e371 * 0.55f)));
        base[0u] = _e374.x;
        base[1u] = _e374.y;
        base[2u] = _e374.z;
    }
    let _e383 = unnamed.materialFactors[0u];
    if (_e383 >= 0f) {
        let _e386 = unnamed.materialBaseColor;
        let _e387 = base;
        base = (_e387 * _e386);
    }
    let _e389 = color0_;
    let _e392 = unnamed.emissionRadiance;
    let _e395 = base;
    let _e397 = (_e395.xyz + (_e389.xyz * _e392.xyz));
    base[0u] = _e397.x;
    base[1u] = _e397.y;
    base[2u] = _e397.z;
    let _e404 = wired_advanced_fog_enabled_u0028_();
    if _e404 {
        let _e405 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e405;
        let _e406 = base;
        let _e409 = unnamed.advancedFogColorDensity;
        let _e411 = fogAmount;
        let _e413 = mix(_e406.xyz, _e409.xyz, vec3(_e411));
        base[0u] = _e413.x;
        base[1u] = _e413.y;
        base[2u] = _e413.z;
    }
    if override_type_3_9 {
        let _e421 = base[3u];
        if (_e421 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e423 = base;
            let _e425 = base;
            if (dot(_e423.xyz, _e425.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e429 = base;
    out_color = _e429;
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
