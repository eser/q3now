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
override override_type_6_2: bool = (lightmap_slot != 0i);
override override_type_6_3: bool = (lightmap_slot != 0i);
override override_type_6_4: bool = (lightmap_slot == 1i);
override override_type_6_5: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_6: bool = (discard_mode == 1i);
override override_type_6_7: bool = (discard_mode == 2i);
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
    let _e92 = (*sceneColor)[0u];
    let _e94 = (*sceneColor)[1u];
    let _e96 = (*sceneColor)[2u];
    let _e101 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e92, max(_e94, _e96)), 0f, 1f), 0f, 0f, clamp(_e101, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e92 + 0.5f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e99 = fogType;
    let _e102 = fogType;
    return (((_e97 > 0.5f) && (_e99 >= 1i)) && (_e102 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e92 = wired_advanced_fog_enabled_u0028_();
    if !(_e92) {
        return 0f;
    }
    let _e95 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e95, 0.000001f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e100 + 0.5f));
    let _e103 = fogType_1;
    if (_e103 == 1i) {
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e107 <= 0f) {
            return 0f;
        }
        let _e109 = viewDepth;
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e109 / _e112), 0f, 1f);
    }
    let _e117 = unnamed.advancedFogColorDensity[3u];
    let _e119 = viewDepth;
    opticalDepth = (max(_e117, 0f) * _e119);
    let _e121 = fogType_1;
    if (_e121 == 2i) {
        let _e123 = opticalDepth;
        return clamp((1f - exp(-(_e123))), 0f, 1f);
    }
    let _e128 = opticalDepth;
    let _e129 = opticalDepth;
    return clamp((1f - exp(-((_e128 * _e129)))), 0f, 1f);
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

    let _e102 = (*hist)[1u];
    let _e103 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e102 * _e103) - 1f))));
    let _e110 = (*hist)[0u];
    raw = clamp(_e110, 0f, 1f);
    let _e112 = raw;
    let _e113 = raw;
    let _e117 = confidence;
    v = mix(1f, (_e112 * (0.35f + (0.65f * _e113))), _e117);
    let _e119 = (*tint);
    c = clamp(_e119, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e121 = c;
    let _e124 = v;
    let _e126 = c;
    let _e130 = v;
    let _e132 = c;
    let _e136 = v;
    bounce = (((((((((_e121 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e124) - (_e126 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e130) + (_e132 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e136);
    let _e138 = (*baked);
    light = dot(_e138, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e140 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e140)));
    let _e144 = weight;
    let _e146 = v;
    let _e148 = v;
    gain = (1f - (((0.72f * _e144) * _e146) * (1f - _e148)));
    let _e152 = gain;
    let _e153 = bounce;
    let _e154 = v;
    let _e157 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e153, vec3(_e154), vec3<f32>(1f, 1f, 1f)), vec3(_e157)) * _e152);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e92 = (*rgb);
    let _e95 = unnamed.worldLightParams[0u];
    boosted = (_e92 * _e95);
    let _e98 = boosted[0u];
    let _e100 = boosted[1u];
    let _e102 = boosted[2u];
    peak = max(_e98, max(_e100, _e102));
    let _e105 = peak;
    if (_e105 > 1f) {
        let _e107 = peak;
        let _e108 = boosted;
        boosted = (_e108 / vec3(_e107));
    }
    let _e111 = boosted;
    return _e111;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e93 = (*c_1);
    (*c_1) = max(_e93, vec3<f32>(0f, 0f, 0f));
    let _e95 = (*c_1);
    cutoff = (_e95 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e97 = (*c_1);
    lo = (_e97 / vec3(12.92f));
    let _e100 = (*c_1);
    hi = pow(((_e100 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e105 = hi;
    let _e106 = lo;
    let _e107 = cutoff;
    return mix(_e105, _e106, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e107));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e95 = (*role);
    let _e97 = (*role);
    let _e102 = unnamed.packed_indices[(_e95 / 4u)][(_e97 % 4u)];
    let _e105 = (*role);
    let _e107 = (*role);
    let _e112 = unnamed.packed_indices[(_e105 / 4u)][(_e107 % 4u)];
    let _e117 = (*uv);
    let _e118 = textureSample(wired_bindless_images[(_e102 & 4095u)], wired_bindless_samplers[((_e112 >> bitcast<u32>(12i)) & 255u)], _e117);
    c_2 = _e118;
    let _e119 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e119))) == 0i) {
        let _e124 = c_2;
        param = _e124.xyz;
        let _e126 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e126.x;
        c_2[1u] = _e126.y;
        c_2[2u] = _e126.z;
    }
    let _e133 = (*slot);
    if (lightmap_slot == (_e133 + 1i)) {
        let _e136 = c_2;
        param_1 = _e136.xyz;
        let _e138 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e138.x;
        c_2[1u] = _e138.y;
        c_2[2u] = _e138.z;
    }
    let _e145 = c_2;
    return _e145;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_2: u32;
    var param_3: vec2<f32>;
    var param_4: i32;
    var sampledColor1_: vec4<f32>;
    var param_5: u32;
    var param_6: vec2<f32>;
    var param_7: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_8: vec3<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: f32;
    var fogAmount: f32;
    var param_12: f32;
    var param_13: vec4<f32>;
    var phi_483_: bool;
    var phi_558_: bool;

    param_2 = 0u;
    let _e114 = frag_tex_coord0_1;
    param_3 = _e114;
    param_4 = 0i;
    let _e115 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e115;
    param_5 = 1u;
    let _e116 = frag_tex_coord1_1;
    param_6 = _e116;
    param_7 = 1i;
    let _e117 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e117;
    let _e118 = sampledColor0_;
    color0_ = _e118;
    if override_type_6_ {
        let _e119 = sampledColor1_;
        color1_ = _e119;
        let _e120 = color0_;
        let _e122 = color1_;
        let _e124 = (_e120.xyz + _e122.xyz);
        let _e126 = color0_[3u];
        let _e128 = color1_[3u];
        base = vec4<f32>(_e124.x, _e124.y, _e124.z, (_e126 * _e128));
    } else {
        if override_type_6_1 {
            let _e134 = sampledColor1_;
            color1_1 = _e134;
            let _e135 = color0_;
            let _e137 = color1_1;
            let _e139 = (_e135.xyz + _e137.xyz);
            let _e141 = color0_[3u];
            let _e143 = color1_1[3u];
            base = vec4<f32>(_e139.x, _e139.y, _e139.z, (_e141 * _e143));
        } else {
            let _e149 = sampledColor1_;
            color1_2 = _e149;
            let _e150 = color0_;
            let _e152 = color1_2;
            let _e154 = (_e150.xyz * _e152.xyz);
            base[0u] = _e154.x;
            base[1u] = _e154.y;
            base[2u] = _e154.z;
            let _e162 = color0_[3u];
            let _e164 = color1_2[3u];
            base[3u] = (_e162 * _e164);
        }
    }
    phi_483_ = override_type_6_2;
    if override_type_6_2 {
        let _e168 = unnamed.worldLightParams;
        phi_483_ = any((_e168.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e173 = phi_483_;
    if _e173 {
        let _e176 = unnamed.worldLightParams[1u];
        wetness = clamp(_e176, 0f, 1f);
        let _e180 = unnamed.worldLightParams[2u];
        frost = clamp(_e180, 0f, 1f);
        let _e182 = base;
        luminance = dot(_e182.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e185 = wetness;
        let _e187 = base;
        let _e189 = (_e187.xyz * mix(1f, 0.82f, _e185));
        base[0u] = _e189.x;
        base[1u] = _e189.y;
        base[2u] = _e189.z;
        let _e196 = base;
        let _e198 = luminance;
        let _e200 = luminance;
        let _e202 = luminance;
        let _e204 = frost;
        let _e207 = mix(_e196.xyz, vec3<f32>((_e198 * 0.88f), (_e200 * 0.94f), _e202), vec3((_e204 * 0.55f)));
        base[0u] = _e207.x;
        base[1u] = _e207.y;
        base[2u] = _e207.z;
    }
    let _e216 = unnamed.materialFactors[0u];
    if (_e216 >= 0f) {
        let _e219 = unnamed.materialBaseColor;
        let _e220 = base;
        base = (_e220 * _e219);
    }
    let _e225 = unnamed.packed_indices[2i][3u];
    let _e227 = ((_e225 != 0u) && override_type_6_3);
    phi_558_ = _e227;
    if _e227 {
        let _e228 = textureDimensions(gtaoMap, 0i);
        phi_558_ = (vec2<i32>(_e228).x > 8i);
    }
    let _e233 = phi_558_;
    if _e233 {
        let _e234 = sampledColor0_;
        tint_1 = _e234.xyz;
        if override_type_6_4 {
            let _e236 = sampledColor1_;
            tint_1 = _e236.xyz;
        }
        let _e238 = sampledColor0_;
        baked_1 = _e238.xyz;
        if override_type_6_5 {
            let _e240 = sampledColor1_;
            baked_1 = _e240.xyz;
        }
        let _e242 = gl_FragCoord_1;
        let _e245 = textureLoad(gtaoMap, vec2<i32>(_e242.xy), 0i);
        let _e246 = tint_1;
        param_8 = _e246;
        let _e247 = baked_1;
        param_9 = _e247;
        param_10 = _e245.xy;
        let _e250 = gl_FragCoord_1[3u];
        param_11 = _e250;
        let _e251 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
        let _e252 = base;
        let _e254 = (_e252.xyz * _e251);
        base[0u] = _e254.x;
        base[1u] = _e254.y;
        base[2u] = _e254.z;
    }
    let _e261 = color0_;
    let _e264 = unnamed.emissionRadiance;
    let _e267 = base;
    let _e269 = (_e267.xyz + (_e261.xyz * _e264.xyz));
    base[0u] = _e269.x;
    base[1u] = _e269.y;
    base[2u] = _e269.z;
    let _e276 = wired_advanced_fog_enabled_u0028_();
    if _e276 {
        let _e277 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e277;
        let _e278 = base;
        let _e281 = unnamed.advancedFogColorDensity;
        let _e283 = fogAmount;
        let _e285 = mix(_e278.xyz, _e281.xyz, vec3(_e283));
        base[0u] = _e285.x;
        base[1u] = _e285.y;
        base[2u] = _e285.z;
    }
    if override_type_6_6 {
        let _e293 = base[3u];
        if (_e293 == 0f) {
            discard;
        }
    } else {
        if override_type_6_7 {
            let _e295 = base;
            let _e297 = base;
            if (dot(_e295.xyz, _e297.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e301 = base;
    out_color = _e301;
    param_12 = 1f;
    let _e302 = base;
    param_13 = _e302;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_12), (&param_13));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
