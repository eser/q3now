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
@id(7) override discard_mode: i32 = 0i;
override override_type_6_12: bool = (discard_mode == 1i);
override override_type_6_13: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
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
    let _e104 = (*sceneColor)[0u];
    let _e106 = (*sceneColor)[1u];
    let _e108 = (*sceneColor)[2u];
    let _e113 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e104, max(_e106, _e108)), 0f, 1f), 0f, 0f, clamp(_e113, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e104 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e104 + 0.5f));
    let _e109 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e111 = fogType;
    let _e114 = fogType;
    return (((_e109 > 0.5f) && (_e111 >= 1i)) && (_e114 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e104 = wired_advanced_fog_enabled_u0028_();
    if !(_e104) {
        return 0f;
    }
    let _e107 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e107, 0.000001f));
    let _e112 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e112 + 0.5f));
    let _e115 = fogType_1;
    if (_e115 == 1i) {
        let _e119 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e119 <= 0f) {
            return 0f;
        }
        let _e121 = viewDepth;
        let _e124 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e121 / _e124), 0f, 1f);
    }
    let _e129 = unnamed.advancedFogColorDensity[3u];
    let _e131 = viewDepth;
    opticalDepth = (max(_e129, 0f) * _e131);
    let _e133 = fogType_1;
    if (_e133 == 2i) {
        let _e135 = opticalDepth;
        return clamp((1f - exp(-(_e135))), 0f, 1f);
    }
    let _e140 = opticalDepth;
    let _e141 = opticalDepth;
    return clamp((1f - exp(-((_e140 * _e141)))), 0f, 1f);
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

    let _e114 = (*hist)[1u];
    let _e115 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e114 * _e115) - 1f))));
    let _e122 = (*hist)[0u];
    raw = clamp(_e122, 0f, 1f);
    let _e124 = raw;
    let _e125 = raw;
    let _e129 = confidence;
    v = mix(1f, (_e124 * (0.35f + (0.65f * _e125))), _e129);
    let _e131 = (*tint);
    c = clamp(_e131, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e133 = c;
    let _e136 = v;
    let _e138 = c;
    let _e142 = v;
    let _e144 = c;
    let _e148 = v;
    bounce = (((((((((_e133 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e136) - (_e138 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e142) + (_e144 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e148);
    let _e150 = (*baked);
    light = dot(_e150, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e152 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e152)));
    let _e156 = weight;
    let _e158 = v;
    let _e160 = v;
    gain = (1f - (((0.72f * _e156) * _e158) * (1f - _e160)));
    let _e164 = gain;
    let _e165 = bounce;
    let _e166 = v;
    let _e169 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e165, vec3(_e166), vec3<f32>(1f, 1f, 1f)), vec3(_e169)) * _e164);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e104 = (*rgb);
    let _e107 = unnamed.worldLightParams[0u];
    boosted = (_e104 * _e107);
    let _e110 = boosted[0u];
    let _e112 = boosted[1u];
    let _e114 = boosted[2u];
    peak = max(_e110, max(_e112, _e114));
    let _e117 = peak;
    if (_e117 > 1f) {
        let _e119 = peak;
        let _e120 = boosted;
        boosted = (_e120 / vec3(_e119));
    }
    let _e123 = boosted;
    return _e123;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e105 = (*c_1);
    (*c_1) = max(_e105, vec3<f32>(0f, 0f, 0f));
    let _e107 = (*c_1);
    cutoff = (_e107 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e109 = (*c_1);
    lo = (_e109 / vec3(12.92f));
    let _e112 = (*c_1);
    hi = pow(((_e112 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e117 = hi;
    let _e118 = lo;
    let _e119 = cutoff;
    return mix(_e117, _e118, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e119));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e107 = (*role);
    let _e109 = (*role);
    let _e114 = unnamed.packed_indices[(_e107 / 4u)][(_e109 % 4u)];
    let _e117 = (*role);
    let _e119 = (*role);
    let _e124 = unnamed.packed_indices[(_e117 / 4u)][(_e119 % 4u)];
    let _e129 = (*uv);
    let _e130 = textureSample(wired_bindless_images[(_e114 & 4095u)], wired_bindless_samplers[((_e124 >> bitcast<u32>(12i)) & 255u)], _e129);
    c_2 = _e130;
    let _e131 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e131))) == 0i) {
        let _e136 = c_2;
        param = _e136.xyz;
        let _e138 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e138.x;
        c_2[1u] = _e138.y;
        c_2[2u] = _e138.z;
    }
    let _e145 = (*slot);
    if (lightmap_slot == (_e145 + 1i)) {
        let _e148 = c_2;
        param_1 = _e148.xyz;
        let _e150 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e150.x;
        c_2[1u] = _e150.y;
        c_2[2u] = _e150.z;
    }
    let _e157 = c_2;
    return _e157;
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
    var param_14: f32;
    var param_15: vec4<f32>;
    var phi_604_: bool;
    var phi_679_: bool;

    let _e134 = frag_color0In_1;
    param_2 = _e134.xyz;
    let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e138 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e136.x, _e136.y, _e136.z, _e138);
    let _e143 = frag_color1In_1;
    param_3 = _e143.xyz;
    let _e145 = sRGBToLinear_u0028_vf3_u003b((&param_3));
    let _e147 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e145.x, _e145.y, _e145.z, _e147);
    param_4 = 0u;
    let _e152 = frag_tex_coord0_1;
    param_5 = _e152;
    param_6 = 0i;
    let _e153 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    sampledColor0_ = _e153;
    param_7 = 1u;
    let _e154 = frag_tex_coord1_1;
    param_8 = _e154;
    param_9 = 1i;
    let _e155 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor1_ = _e155;
    let _e156 = sampledColor0_;
    let _e157 = frag_color0_;
    color0_ = (_e156 * _e157);
    if override_type_6_2 {
        let _e159 = sampledColor1_;
        let _e160 = frag_color1_;
        color1_ = (_e159 * _e160);
        let _e162 = color0_;
        let _e164 = color1_;
        let _e166 = (_e162.xyz + _e164.xyz);
        let _e168 = color0_[3u];
        let _e170 = color1_[3u];
        base = vec4<f32>(_e166.x, _e166.y, _e166.z, (_e168 * _e170));
    } else {
        if override_type_6_3 {
            let _e176 = sampledColor1_;
            let _e177 = frag_color1_;
            color1_1 = (_e176 * _e177);
            let _e180 = color0_[3u];
            let _e181 = color0_;
            color0_ = (_e181 * _e180);
            let _e184 = color1_1[3u];
            let _e185 = color1_1;
            color1_1 = (_e185 * _e184);
            let _e187 = color0_;
            let _e189 = color1_1;
            let _e191 = (_e187.xyz + _e189.xyz);
            let _e193 = color0_[3u];
            let _e195 = color1_1[3u];
            base = vec4<f32>(_e191.x, _e191.y, _e191.z, (_e193 * _e195));
        } else {
            if override_type_6_4 {
                let _e201 = sampledColor1_;
                let _e202 = frag_color1_;
                color1_2 = (_e201 * _e202);
                let _e205 = color0_[3u];
                let _e207 = color0_;
                color0_ = (_e207 * (1f - _e205));
                let _e210 = color1_2[3u];
                let _e212 = color1_2;
                color1_2 = (_e212 * (1f - _e210));
                let _e214 = color0_;
                let _e216 = color1_2;
                let _e218 = (_e214.xyz + _e216.xyz);
                let _e220 = color0_[3u];
                let _e222 = color1_2[3u];
                base = vec4<f32>(_e218.x, _e218.y, _e218.z, (_e220 * _e222));
            } else {
                if override_type_6_5 {
                    let _e228 = sampledColor1_;
                    let _e229 = frag_color1_;
                    color1_3 = (_e228 * _e229);
                    let _e231 = color0_;
                    let _e232 = color1_3;
                    let _e234 = color1_3[3u];
                    base = mix(_e231, _e232, vec4(_e234));
                } else {
                    if override_type_6_6 {
                        let _e237 = sampledColor1_;
                        let _e238 = frag_color1_;
                        color1_4 = (_e237 * _e238);
                        let _e240 = color1_4;
                        let _e241 = color0_;
                        let _e243 = color1_4[3u];
                        base = mix(_e240, _e241, vec4(_e243));
                    } else {
                        if override_type_6_7 {
                            let _e246 = sampledColor1_;
                            let _e247 = frag_color1_;
                            color1_5 = (_e246 * _e247);
                            let _e249 = color1_5;
                            let _e251 = color1_5[3u];
                            let _e254 = color0_;
                            base = ((_e249 + vec4(_e251)) * _e254);
                        } else {
                            let _e256 = sampledColor1_;
                            let _e257 = frag_color1_;
                            color1_6 = (_e256 * _e257);
                            let _e259 = color0_;
                            let _e261 = color1_6;
                            let _e263 = (_e259.xyz * _e261.xyz);
                            base[0u] = _e263.x;
                            base[1u] = _e263.y;
                            base[2u] = _e263.z;
                            let _e271 = color0_[3u];
                            let _e273 = color1_6[3u];
                            base[3u] = (_e271 * _e273);
                        }
                    }
                }
            }
        }
    }
    phi_604_ = override_type_6_8;
    if override_type_6_8 {
        let _e277 = unnamed.worldLightParams;
        phi_604_ = any((_e277.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e282 = phi_604_;
    if _e282 {
        let _e285 = unnamed.worldLightParams[1u];
        wetness = clamp(_e285, 0f, 1f);
        let _e289 = unnamed.worldLightParams[2u];
        frost = clamp(_e289, 0f, 1f);
        let _e291 = base;
        luminance = dot(_e291.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e294 = wetness;
        let _e296 = base;
        let _e298 = (_e296.xyz * mix(1f, 0.82f, _e294));
        base[0u] = _e298.x;
        base[1u] = _e298.y;
        base[2u] = _e298.z;
        let _e305 = base;
        let _e307 = luminance;
        let _e309 = luminance;
        let _e311 = luminance;
        let _e313 = frost;
        let _e316 = mix(_e305.xyz, vec3<f32>((_e307 * 0.88f), (_e309 * 0.94f), _e311), vec3((_e313 * 0.55f)));
        base[0u] = _e316.x;
        base[1u] = _e316.y;
        base[2u] = _e316.z;
    }
    let _e325 = unnamed.materialFactors[0u];
    if (_e325 >= 0f) {
        let _e328 = unnamed.materialBaseColor;
        let _e329 = base;
        base = (_e329 * _e328);
    }
    let _e334 = unnamed.packed_indices[2i][3u];
    let _e336 = ((_e334 != 0u) && override_type_6_9);
    phi_679_ = _e336;
    if _e336 {
        let _e337 = textureDimensions(gtaoMap, 0i);
        phi_679_ = (vec2<i32>(_e337).x > 8i);
    }
    let _e342 = phi_679_;
    if _e342 {
        let _e343 = sampledColor0_;
        tint_1 = _e343.xyz;
        if override_type_6_10 {
            let _e345 = sampledColor1_;
            tint_1 = _e345.xyz;
        }
        let _e347 = sampledColor0_;
        baked_1 = _e347.xyz;
        if override_type_6_11 {
            let _e349 = sampledColor1_;
            baked_1 = _e349.xyz;
        }
        let _e351 = gl_FragCoord_1;
        let _e354 = textureLoad(gtaoMap, vec2<i32>(_e351.xy), 0i);
        let _e355 = tint_1;
        param_10 = _e355;
        let _e356 = baked_1;
        param_11 = _e356;
        param_12 = _e354.xy;
        let _e359 = gl_FragCoord_1[3u];
        param_13 = _e359;
        let _e360 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_10), (&param_11), (&param_12), (&param_13));
        let _e361 = base;
        let _e363 = (_e361.xyz * _e360);
        base[0u] = _e363.x;
        base[1u] = _e363.y;
        base[2u] = _e363.z;
    }
    let _e370 = color0_;
    let _e373 = unnamed.emissionRadiance;
    let _e376 = base;
    let _e378 = (_e376.xyz + (_e370.xyz * _e373.xyz));
    base[0u] = _e378.x;
    base[1u] = _e378.y;
    base[2u] = _e378.z;
    let _e385 = wired_advanced_fog_enabled_u0028_();
    if _e385 {
        let _e386 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e386;
        let _e387 = base;
        let _e390 = unnamed.advancedFogColorDensity;
        let _e392 = fogAmount;
        let _e394 = mix(_e387.xyz, _e390.xyz, vec3(_e392));
        base[0u] = _e394.x;
        base[1u] = _e394.y;
        base[2u] = _e394.z;
    }
    if override_type_6_12 {
        let _e402 = base[3u];
        if (_e402 == 0f) {
            discard;
        }
    } else {
        if override_type_6_13 {
            let _e404 = base;
            let _e406 = base;
            if (dot(_e404.xyz, _e406.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e410 = base;
    out_color = _e410;
    param_14 = 1f;
    let _e411 = base;
    param_15 = _e411;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_14), (&param_15));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
