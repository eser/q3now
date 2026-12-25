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
var<private> frag_color0In_1: vec4<f32>;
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
    let _e93 = (*sceneColor)[0u];
    let _e95 = (*sceneColor)[1u];
    let _e97 = (*sceneColor)[2u];
    let _e102 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e93, max(_e95, _e97)), 0f, 1f), 0f, 0f, clamp(_e102, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e93 + 0.5f));
    let _e98 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e100 = fogType;
    let _e103 = fogType;
    return (((_e98 > 0.5f) && (_e100 >= 1i)) && (_e103 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e93 = wired_advanced_fog_enabled_u0028_();
    if !(_e93) {
        return 0f;
    }
    let _e96 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e96, 0.000001f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e101 + 0.5f));
    let _e104 = fogType_1;
    if (_e104 == 1i) {
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e108 <= 0f) {
            return 0f;
        }
        let _e110 = viewDepth;
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e110 / _e113), 0f, 1f);
    }
    let _e118 = unnamed.advancedFogColorDensity[3u];
    let _e120 = viewDepth;
    opticalDepth = (max(_e118, 0f) * _e120);
    let _e122 = fogType_1;
    if (_e122 == 2i) {
        let _e124 = opticalDepth;
        return clamp((1f - exp(-(_e124))), 0f, 1f);
    }
    let _e129 = opticalDepth;
    let _e130 = opticalDepth;
    return clamp((1f - exp(-((_e129 * _e130)))), 0f, 1f);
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

    let _e103 = (*hist)[1u];
    let _e104 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e103 * _e104) - 1f))));
    let _e111 = (*hist)[0u];
    raw = clamp(_e111, 0f, 1f);
    let _e113 = raw;
    let _e114 = raw;
    let _e118 = confidence;
    v = mix(1f, (_e113 * (0.35f + (0.65f * _e114))), _e118);
    let _e120 = (*tint);
    c = clamp(_e120, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e122 = c;
    let _e125 = v;
    let _e127 = c;
    let _e131 = v;
    let _e133 = c;
    let _e137 = v;
    bounce = (((((((((_e122 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e125) - (_e127 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e131) + (_e133 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e137);
    let _e139 = (*baked);
    light = dot(_e139, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e141 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e141)));
    let _e145 = weight;
    let _e147 = v;
    let _e149 = v;
    gain = (1f - (((0.72f * _e145) * _e147) * (1f - _e149)));
    let _e153 = gain;
    let _e154 = bounce;
    let _e155 = v;
    let _e158 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e154, vec3(_e155), vec3<f32>(1f, 1f, 1f)), vec3(_e158)) * _e153);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e93 = (*rgb);
    let _e96 = unnamed.worldLightParams[0u];
    boosted = (_e93 * _e96);
    let _e99 = boosted[0u];
    let _e101 = boosted[1u];
    let _e103 = boosted[2u];
    peak = max(_e99, max(_e101, _e103));
    let _e106 = peak;
    if (_e106 > 1f) {
        let _e108 = peak;
        let _e109 = boosted;
        boosted = (_e109 / vec3(_e108));
    }
    let _e112 = boosted;
    return _e112;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e94 = (*c_1);
    (*c_1) = max(_e94, vec3<f32>(0f, 0f, 0f));
    let _e96 = (*c_1);
    cutoff = (_e96 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e98 = (*c_1);
    lo = (_e98 / vec3(12.92f));
    let _e101 = (*c_1);
    hi = pow(((_e101 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e106 = hi;
    let _e107 = lo;
    let _e108 = cutoff;
    return mix(_e106, _e107, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e108));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e96 = (*role);
    let _e98 = (*role);
    let _e103 = unnamed.packed_indices[(_e96 / 4u)][(_e98 % 4u)];
    let _e106 = (*role);
    let _e108 = (*role);
    let _e113 = unnamed.packed_indices[(_e106 / 4u)][(_e108 % 4u)];
    let _e118 = (*uv);
    let _e119 = textureSample(wired_bindless_images[(_e103 & 4095u)], wired_bindless_samplers[((_e113 >> bitcast<u32>(12i)) & 255u)], _e118);
    c_2 = _e119;
    let _e120 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e120))) == 0i) {
        let _e125 = c_2;
        param = _e125.xyz;
        let _e127 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e127.x;
        c_2[1u] = _e127.y;
        c_2[2u] = _e127.z;
    }
    let _e134 = (*slot);
    if (lightmap_slot == (_e134 + 1i)) {
        let _e137 = c_2;
        param_1 = _e137.xyz;
        let _e139 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e139.x;
        c_2[1u] = _e139.y;
        c_2[2u] = _e139.z;
    }
    let _e146 = c_2;
    return _e146;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_3: u32;
    var param_4: vec2<f32>;
    var param_5: i32;
    var sampledColor1_: vec4<f32>;
    var param_6: u32;
    var param_7: vec2<f32>;
    var param_8: i32;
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
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;
    var param_12: f32;
    var fogAmount: f32;
    var param_13: f32;
    var param_14: vec4<f32>;
    var phi_499_: bool;
    var phi_574_: bool;

    let _e117 = frag_color0In_1;
    param_2 = _e117.xyz;
    let _e119 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e121 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e119.x, _e119.y, _e119.z, _e121);
    param_3 = 0u;
    let _e126 = frag_tex_coord0_1;
    param_4 = _e126;
    param_5 = 0i;
    let _e127 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e127;
    param_6 = 1u;
    let _e128 = frag_tex_coord1_1;
    param_7 = _e128;
    param_8 = 1i;
    let _e129 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_6), (&param_7), (&param_8));
    sampledColor1_ = _e129;
    let _e130 = sampledColor0_;
    let _e131 = frag_color0_;
    color0_ = (_e130 * _e131);
    if override_type_6_ {
        let _e133 = sampledColor1_;
        color1_ = _e133;
        let _e134 = color0_;
        let _e136 = color1_;
        let _e138 = (_e134.xyz + _e136.xyz);
        let _e140 = color0_[3u];
        let _e142 = color1_[3u];
        base = vec4<f32>(_e138.x, _e138.y, _e138.z, (_e140 * _e142));
    } else {
        if override_type_6_1 {
            let _e148 = sampledColor1_;
            let _e149 = frag_color0_;
            color1_1 = (_e148 * _e149);
            let _e151 = color0_;
            let _e153 = color1_1;
            let _e155 = (_e151.xyz + _e153.xyz);
            let _e157 = color0_[3u];
            let _e159 = color1_1[3u];
            base = vec4<f32>(_e155.x, _e155.y, _e155.z, (_e157 * _e159));
        } else {
            let _e165 = sampledColor1_;
            color1_2 = _e165;
            let _e166 = color0_;
            let _e168 = color1_2;
            let _e170 = (_e166.xyz * _e168.xyz);
            base[0u] = _e170.x;
            base[1u] = _e170.y;
            base[2u] = _e170.z;
            let _e178 = color0_[3u];
            let _e180 = color1_2[3u];
            base[3u] = (_e178 * _e180);
        }
    }
    phi_499_ = override_type_6_2;
    if override_type_6_2 {
        let _e184 = unnamed.worldLightParams;
        phi_499_ = any((_e184.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e189 = phi_499_;
    if _e189 {
        let _e192 = unnamed.worldLightParams[1u];
        wetness = clamp(_e192, 0f, 1f);
        let _e196 = unnamed.worldLightParams[2u];
        frost = clamp(_e196, 0f, 1f);
        let _e198 = base;
        luminance = dot(_e198.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e201 = wetness;
        let _e203 = base;
        let _e205 = (_e203.xyz * mix(1f, 0.82f, _e201));
        base[0u] = _e205.x;
        base[1u] = _e205.y;
        base[2u] = _e205.z;
        let _e212 = base;
        let _e214 = luminance;
        let _e216 = luminance;
        let _e218 = luminance;
        let _e220 = frost;
        let _e223 = mix(_e212.xyz, vec3<f32>((_e214 * 0.88f), (_e216 * 0.94f), _e218), vec3((_e220 * 0.55f)));
        base[0u] = _e223.x;
        base[1u] = _e223.y;
        base[2u] = _e223.z;
    }
    let _e232 = unnamed.materialFactors[0u];
    if (_e232 >= 0f) {
        let _e235 = unnamed.materialBaseColor;
        let _e236 = base;
        base = (_e236 * _e235);
    }
    let _e241 = unnamed.packed_indices[2i][3u];
    let _e243 = ((_e241 != 0u) && override_type_6_3);
    phi_574_ = _e243;
    if _e243 {
        let _e244 = textureDimensions(gtaoMap, 0i);
        phi_574_ = (vec2<i32>(_e244).x > 8i);
    }
    let _e249 = phi_574_;
    if _e249 {
        let _e250 = sampledColor0_;
        tint_1 = _e250.xyz;
        if override_type_6_4 {
            let _e252 = sampledColor1_;
            tint_1 = _e252.xyz;
        }
        let _e254 = sampledColor0_;
        baked_1 = _e254.xyz;
        if override_type_6_5 {
            let _e256 = sampledColor1_;
            baked_1 = _e256.xyz;
        }
        let _e258 = gl_FragCoord_1;
        let _e261 = textureLoad(gtaoMap, vec2<i32>(_e258.xy), 0i);
        let _e262 = tint_1;
        param_9 = _e262;
        let _e263 = baked_1;
        param_10 = _e263;
        param_11 = _e261.xy;
        let _e266 = gl_FragCoord_1[3u];
        param_12 = _e266;
        let _e267 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
        let _e268 = base;
        let _e270 = (_e268.xyz * _e267);
        base[0u] = _e270.x;
        base[1u] = _e270.y;
        base[2u] = _e270.z;
    }
    let _e277 = color0_;
    let _e280 = unnamed.emissionRadiance;
    let _e283 = base;
    let _e285 = (_e283.xyz + (_e277.xyz * _e280.xyz));
    base[0u] = _e285.x;
    base[1u] = _e285.y;
    base[2u] = _e285.z;
    let _e292 = wired_advanced_fog_enabled_u0028_();
    if _e292 {
        let _e293 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e293;
        let _e294 = base;
        let _e297 = unnamed.advancedFogColorDensity;
        let _e299 = fogAmount;
        let _e301 = mix(_e294.xyz, _e297.xyz, vec3(_e299));
        base[0u] = _e301.x;
        base[1u] = _e301.y;
        base[2u] = _e301.z;
    }
    if override_type_6_6 {
        let _e309 = base[3u];
        if (_e309 == 0f) {
            discard;
        }
    } else {
        if override_type_6_7 {
            let _e311 = base;
            let _e313 = base;
            if (dot(_e311.xyz, _e313.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e317 = base;
    out_color = _e317;
    param_13 = 1f;
    let _e318 = base;
    param_14 = _e318;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_13), (&param_14));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
