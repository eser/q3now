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
@id(7) override discard_mode: i32 = 0i;
override override_type_6_9: bool = (discard_mode == 1i);
override override_type_6_10: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e83 = (*sceneColor)[0u];
    let _e85 = (*sceneColor)[1u];
    let _e87 = (*sceneColor)[2u];
    let _e92 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e83, max(_e85, _e87)), 0f, 1f), 0f, 0f, clamp(_e92, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e83 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e83 + 0.5f));
    let _e88 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e90 = fogType;
    let _e93 = fogType;
    return (((_e88 > 0.5f) && (_e90 >= 1i)) && (_e93 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e83 = wired_advanced_fog_enabled_u0028_();
    if !(_e83) {
        return 0f;
    }
    let _e86 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e86, 0.000001f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e91 + 0.5f));
    let _e94 = fogType_1;
    if (_e94 == 1i) {
        let _e98 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e98 <= 0f) {
            return 0f;
        }
        let _e100 = viewDepth;
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e100 / _e103), 0f, 1f);
    }
    let _e108 = unnamed.advancedFogColorDensity[3u];
    let _e110 = viewDepth;
    opticalDepth = (max(_e108, 0f) * _e110);
    let _e112 = fogType_1;
    if (_e112 == 2i) {
        let _e114 = opticalDepth;
        return clamp((1f - exp(-(_e114))), 0f, 1f);
    }
    let _e119 = opticalDepth;
    let _e120 = opticalDepth;
    return clamp((1f - exp(-((_e119 * _e120)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e83 = (*rgb);
    let _e86 = unnamed.worldLightParams[0u];
    boosted = (_e83 * _e86);
    let _e89 = boosted[0u];
    let _e91 = boosted[1u];
    let _e93 = boosted[2u];
    peak = max(_e89, max(_e91, _e93));
    let _e96 = peak;
    if (_e96 > 1f) {
        let _e98 = peak;
        let _e99 = boosted;
        boosted = (_e99 / vec3(_e98));
    }
    let _e102 = boosted;
    return _e102;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e84 = (*c);
    (*c) = max(_e84, vec3<f32>(0f, 0f, 0f));
    let _e86 = (*c);
    cutoff = (_e86 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e88 = (*c);
    lo = (_e88 / vec3(12.92f));
    let _e91 = (*c);
    hi = pow(((_e91 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e96 = hi;
    let _e97 = lo;
    let _e98 = cutoff;
    return mix(_e96, _e97, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e98));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e86 = (*role);
    let _e88 = (*role);
    let _e93 = unnamed.packed_indices[(_e86 / 4u)][(_e88 % 4u)];
    let _e96 = (*role);
    let _e98 = (*role);
    let _e103 = unnamed.packed_indices[(_e96 / 4u)][(_e98 % 4u)];
    let _e108 = (*uv);
    let _e109 = textureSample(wired_bindless_images[(_e93 & 4095u)], wired_bindless_samplers[((_e103 >> bitcast<u32>(12i)) & 255u)], _e108);
    c_1 = _e109;
    let _e110 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e110))) == 0i) {
        let _e115 = c_1;
        param = _e115.xyz;
        let _e117 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e117.x;
        c_1[1u] = _e117.y;
        c_1[2u] = _e117.z;
    }
    let _e124 = (*slot);
    if (lightmap_slot == (_e124 + 1i)) {
        let _e127 = c_1;
        param_1 = _e127.xyz;
        let _e129 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e129.x;
        c_1[1u] = _e129.y;
        c_1[2u] = _e129.z;
    }
    let _e136 = c_1;
    return _e136;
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
    var param_14: f32;
    var param_15: vec4<f32>;
    var phi_602_: bool;

    let _e120 = frag_color0In_1;
    param_2 = _e120.xyz;
    let _e122 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e124 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e122.x, _e122.y, _e122.z, _e124);
    let _e129 = frag_color1In_1;
    param_3 = _e129.xyz;
    let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e133 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e131.x, _e131.y, _e131.z, _e133);
    let _e138 = frag_color2In_1;
    param_4 = _e138.xyz;
    let _e140 = sRGBToLinear_u0028_vf3_u003b((&param_4));
    let _e142 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e140.x, _e140.y, _e140.z, _e142);
    param_5 = 0u;
    let _e147 = frag_tex_coord0_1;
    param_6 = _e147;
    param_7 = 0i;
    let _e148 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor0_ = _e148;
    param_8 = 1u;
    let _e149 = frag_tex_coord1_1;
    param_9 = _e149;
    param_10 = 1i;
    let _e150 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor1_ = _e150;
    param_11 = 2u;
    let _e151 = frag_tex_coord2_1;
    param_12 = _e151;
    param_13 = 2i;
    let _e152 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor2_ = _e152;
    let _e153 = sampledColor0_;
    let _e154 = frag_color0_;
    color0_ = (_e153 * _e154);
    if override_type_6_2 {
        let _e156 = sampledColor1_;
        let _e157 = frag_color1_;
        color1_ = (_e156 * _e157);
        let _e159 = sampledColor2_;
        let _e160 = frag_color2_;
        color2_ = (_e159 * _e160);
        let _e162 = color0_;
        let _e164 = color1_;
        let _e167 = color2_;
        let _e169 = ((_e162.xyz + _e164.xyz) + _e167.xyz);
        let _e171 = color0_[3u];
        let _e173 = color1_[3u];
        let _e176 = color2_[3u];
        base = vec4<f32>(_e169.x, _e169.y, _e169.z, ((_e171 * _e173) * _e176));
    } else {
        if override_type_6_3 {
            let _e182 = sampledColor1_;
            let _e183 = frag_color1_;
            color1_1 = (_e182 * _e183);
            let _e185 = sampledColor2_;
            let _e186 = frag_color2_;
            color2_1 = (_e185 * _e186);
            let _e189 = color0_[3u];
            let _e190 = color0_;
            color0_ = (_e190 * _e189);
            let _e193 = color1_1[3u];
            let _e194 = color1_1;
            color1_1 = (_e194 * _e193);
            let _e197 = color2_1[3u];
            let _e198 = color2_1;
            color2_1 = (_e198 * _e197);
            let _e200 = color0_;
            let _e202 = color1_1;
            let _e205 = color2_1;
            let _e207 = ((_e200.xyz + _e202.xyz) + _e205.xyz);
            let _e209 = color0_[3u];
            let _e211 = color1_1[3u];
            let _e214 = color2_1[3u];
            base = vec4<f32>(_e207.x, _e207.y, _e207.z, ((_e209 * _e211) * _e214));
        } else {
            if override_type_6_4 {
                let _e220 = sampledColor1_;
                let _e221 = frag_color1_;
                color1_2 = (_e220 * _e221);
                let _e223 = sampledColor2_;
                let _e224 = frag_color2_;
                color2_2 = (_e223 * _e224);
                let _e227 = color0_[3u];
                let _e229 = color0_;
                color0_ = (_e229 * (1f - _e227));
                let _e232 = color1_2[3u];
                let _e234 = color1_2;
                color1_2 = (_e234 * (1f - _e232));
                let _e237 = color2_2[3u];
                let _e239 = color2_2;
                color2_2 = (_e239 * (1f - _e237));
                let _e241 = color0_;
                let _e243 = color1_2;
                let _e246 = color2_2;
                let _e248 = ((_e241.xyz + _e243.xyz) + _e246.xyz);
                let _e250 = color0_[3u];
                let _e252 = color1_2[3u];
                let _e255 = color2_2[3u];
                base = vec4<f32>(_e248.x, _e248.y, _e248.z, ((_e250 * _e252) * _e255));
            } else {
                if override_type_6_5 {
                    let _e261 = sampledColor1_;
                    let _e262 = frag_color1_;
                    color1_3 = (_e261 * _e262);
                    let _e264 = sampledColor2_;
                    let _e265 = frag_color2_;
                    color2_3 = (_e264 * _e265);
                    let _e267 = color0_;
                    let _e268 = color1_3;
                    let _e270 = color1_3[3u];
                    let _e273 = color2_3;
                    let _e275 = color2_3[3u];
                    base = mix(mix(_e267, _e268, vec4(_e270)), _e273, vec4(_e275));
                } else {
                    if override_type_6_6 {
                        let _e278 = sampledColor1_;
                        let _e279 = frag_color1_;
                        color1_4 = (_e278 * _e279);
                        let _e281 = sampledColor2_;
                        let _e282 = frag_color2_;
                        color2_4 = (_e281 * _e282);
                        let _e284 = color2_4;
                        let _e285 = color1_4;
                        let _e286 = color0_;
                        let _e288 = color1_4[3u];
                        let _e292 = color2_4[3u];
                        base = mix(_e284, mix(_e285, _e286, vec4(_e288)), vec4(_e292));
                    } else {
                        if override_type_6_7 {
                            let _e295 = sampledColor1_;
                            let _e296 = frag_color1_;
                            color1_5 = (_e295 * _e296);
                            let _e298 = sampledColor2_;
                            let _e299 = frag_color2_;
                            color2_5 = (_e298 * _e299);
                            let _e301 = color2_5;
                            let _e303 = color2_5[3u];
                            let _e306 = color1_5;
                            let _e308 = color1_5[3u];
                            let _e312 = color0_;
                            base = (((_e301 + vec4(_e303)) * (_e306 + vec4(_e308))) * _e312);
                        } else {
                            let _e314 = sampledColor1_;
                            let _e315 = frag_color1_;
                            color1_6 = (_e314 * _e315);
                            let _e317 = sampledColor2_;
                            let _e318 = frag_color2_;
                            color2_6 = (_e317 * _e318);
                            let _e320 = color0_;
                            let _e322 = color1_6;
                            let _e325 = color2_6;
                            let _e327 = ((_e320.xyz * _e322.xyz) * _e325.xyz);
                            base[0u] = _e327.x;
                            base[1u] = _e327.y;
                            base[2u] = _e327.z;
                            let _e335 = color0_[3u];
                            let _e337 = color1_6[3u];
                            let _e340 = color2_6[3u];
                            base[3u] = ((_e335 * _e337) * _e340);
                        }
                    }
                }
            }
        }
    }
    phi_602_ = override_type_6_8;
    if override_type_6_8 {
        let _e344 = unnamed.worldLightParams;
        phi_602_ = any((_e344.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e349 = phi_602_;
    if _e349 {
        let _e352 = unnamed.worldLightParams[1u];
        wetness = clamp(_e352, 0f, 1f);
        let _e356 = unnamed.worldLightParams[2u];
        frost = clamp(_e356, 0f, 1f);
        let _e358 = base;
        luminance = dot(_e358.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e361 = wetness;
        let _e363 = base;
        let _e365 = (_e363.xyz * mix(1f, 0.82f, _e361));
        base[0u] = _e365.x;
        base[1u] = _e365.y;
        base[2u] = _e365.z;
        let _e372 = base;
        let _e374 = luminance;
        let _e376 = luminance;
        let _e378 = luminance;
        let _e380 = frost;
        let _e383 = mix(_e372.xyz, vec3<f32>((_e374 * 0.88f), (_e376 * 0.94f), _e378), vec3((_e380 * 0.55f)));
        base[0u] = _e383.x;
        base[1u] = _e383.y;
        base[2u] = _e383.z;
    }
    let _e392 = unnamed.materialFactors[0u];
    if (_e392 >= 0f) {
        let _e395 = unnamed.materialBaseColor;
        let _e396 = base;
        base = (_e396 * _e395);
    }
    let _e398 = color0_;
    let _e401 = unnamed.emissionRadiance;
    let _e404 = base;
    let _e406 = (_e404.xyz + (_e398.xyz * _e401.xyz));
    base[0u] = _e406.x;
    base[1u] = _e406.y;
    base[2u] = _e406.z;
    let _e413 = wired_advanced_fog_enabled_u0028_();
    if _e413 {
        let _e414 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e414;
        let _e415 = base;
        let _e418 = unnamed.advancedFogColorDensity;
        let _e420 = fogAmount;
        let _e422 = mix(_e415.xyz, _e418.xyz, vec3(_e420));
        base[0u] = _e422.x;
        base[1u] = _e422.y;
        base[2u] = _e422.z;
    }
    if override_type_6_9 {
        let _e430 = base[3u];
        if (_e430 == 0f) {
            discard;
        }
    } else {
        if override_type_6_10 {
            let _e432 = base;
            let _e434 = base;
            if (dot(_e432.xyz, _e434.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e438 = base;
    out_color = _e438;
    param_14 = 1f;
    let _e439 = base;
    param_15 = _e439;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_14), (&param_15));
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
