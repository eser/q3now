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
override override_type_3_: bool = (tex_mode == 1i);
override override_type_3_1: bool = (tex_mode == 2i);
override override_type_3_2: bool = (lightmap_slot != 0i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot == 1i);
override override_type_3_5: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_6: bool = (discard_mode == 1i);
override override_type_3_7: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
var<private> temporalOutcome_1: u32;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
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

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_86_: bool;

    let _e95 = (*value);
    let _e96 = (*value);
    let _e98 = all((_e95 == _e96));
    phi_86_ = _e98;
    if _e98 {
        let _e99 = (*value);
        phi_86_ = all((abs(_e99) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e104 = phi_86_;
    return _e104;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_71_: bool;

    let _e95 = (*value_1);
    let _e96 = (*value_1);
    let _e98 = all((_e95 == _e96));
    phi_71_ = _e98;
    if _e98 {
        let _e99 = (*value_1);
        phi_71_ = all((abs(_e99) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e104 = phi_71_;
    return _e104;
}

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    var param: vec4<f32>;
    var param_1: vec4<f32>;
    var currentNdc: vec2<f32>;
    var previousNdc: vec2<f32>;
    var param_2: vec2<f32>;
    var param_3: vec2<f32>;
    var currentUv: vec2<f32>;
    var previousUv: vec2<f32>;
    var velocity: vec2<f32>;
    var param_4: vec2<f32>;
    var phi_110_: bool;
    var phi_119_: bool;
    var phi_129_: bool;
    var phi_136_: bool;
    var phi_165_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e106 = temporalOutcome_1;
    let _e107 = (_e106 != 1u);
    phi_110_ = _e107;
    if !(_e107) {
        let _e109 = temporalCurrentClip_1;
        param = _e109;
        let _e110 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_110_ = !(_e110);
    }
    let _e113 = phi_110_;
    phi_119_ = _e113;
    if !(_e113) {
        let _e115 = temporalPreviousClip_1;
        param_1 = _e115;
        let _e116 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_119_ = !(_e116);
    }
    let _e119 = phi_119_;
    phi_129_ = _e119;
    if !(_e119) {
        let _e122 = temporalCurrentClip_1[3u];
        phi_129_ = (_e122 <= 0.000001f);
    }
    let _e125 = phi_129_;
    phi_136_ = _e125;
    if !(_e125) {
        let _e128 = temporalPreviousClip_1[3u];
        phi_136_ = (_e128 <= 0.000001f);
    }
    let _e131 = phi_136_;
    if _e131 {
        return;
    }
    let _e132 = temporalCurrentClip_1;
    let _e135 = temporalCurrentClip_1[3u];
    currentNdc = (_e132.xy / vec2(_e135));
    let _e138 = temporalPreviousClip_1;
    let _e141 = temporalPreviousClip_1[3u];
    previousNdc = (_e138.xy / vec2(_e141));
    let _e144 = currentNdc;
    param_2 = _e144;
    let _e145 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e146 = !(_e145);
    phi_165_ = _e146;
    if !(_e146) {
        let _e148 = previousNdc;
        param_3 = _e148;
        let _e149 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_165_ = !(_e149);
    }
    let _e152 = phi_165_;
    if _e152 {
        return;
    }
    let _e153 = currentNdc;
    currentUv = ((_e153 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e156 = previousNdc;
    previousUv = ((_e156 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e159 = currentUv;
    let _e160 = previousUv;
    velocity = (_e159 - _e160);
    let _e162 = velocity;
    param_4 = _e162;
    let _e163 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e163) {
        return;
    }
    let _e165 = velocity;
    out_temporal_velocity = _e165;
    let _e166 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e166, 0f, 1f), 0f, 0f, 1f);
    return;
}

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
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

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
        param_5 = _e129.xyz;
        let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e131.x;
        c_2[1u] = _e131.y;
        c_2[2u] = _e131.z;
    }
    let _e138 = (*slot);
    if (lightmap_slot == (_e138 + 1i)) {
        let _e141 = c_2;
        param_6 = _e141.xyz;
        let _e143 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e143.x;
        c_2[1u] = _e143.y;
        c_2[2u] = _e143.z;
    }
    let _e150 = c_2;
    return _e150;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_7: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_8: u32;
    var param_9: vec2<f32>;
    var param_10: i32;
    var sampledColor1_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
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
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;
    var param_16: vec2<f32>;
    var param_17: f32;
    var fogAmount: f32;
    var param_18: f32;
    var param_19: vec4<f32>;
    var phi_617_: bool;
    var phi_692_: bool;

    let _e121 = frag_color0In_1;
    param_7 = _e121.xyz;
    let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e125 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e123.x, _e123.y, _e123.z, _e125);
    param_8 = 0u;
    let _e130 = frag_tex_coord0_1;
    param_9 = _e130;
    param_10 = 0i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor0_ = _e131;
    param_11 = 1u;
    let _e132 = frag_tex_coord1_1;
    param_12 = _e132;
    param_13 = 1i;
    let _e133 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor1_ = _e133;
    let _e134 = sampledColor0_;
    let _e135 = frag_color0_;
    color0_ = (_e134 * _e135);
    if override_type_3_ {
        let _e137 = sampledColor1_;
        color1_ = _e137;
        let _e138 = color0_;
        let _e140 = color1_;
        let _e142 = (_e138.xyz + _e140.xyz);
        let _e144 = color0_[3u];
        let _e146 = color1_[3u];
        base = vec4<f32>(_e142.x, _e142.y, _e142.z, (_e144 * _e146));
    } else {
        if override_type_3_1 {
            let _e152 = sampledColor1_;
            let _e153 = frag_color0_;
            color1_1 = (_e152 * _e153);
            let _e155 = color0_;
            let _e157 = color1_1;
            let _e159 = (_e155.xyz + _e157.xyz);
            let _e161 = color0_[3u];
            let _e163 = color1_1[3u];
            base = vec4<f32>(_e159.x, _e159.y, _e159.z, (_e161 * _e163));
        } else {
            let _e169 = sampledColor1_;
            color1_2 = _e169;
            let _e170 = color0_;
            let _e172 = color1_2;
            let _e174 = (_e170.xyz * _e172.xyz);
            base[0u] = _e174.x;
            base[1u] = _e174.y;
            base[2u] = _e174.z;
            let _e182 = color0_[3u];
            let _e184 = color1_2[3u];
            base[3u] = (_e182 * _e184);
        }
    }
    phi_617_ = override_type_3_2;
    if override_type_3_2 {
        let _e188 = unnamed.worldLightParams;
        phi_617_ = any((_e188.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e193 = phi_617_;
    if _e193 {
        let _e196 = unnamed.worldLightParams[1u];
        wetness = clamp(_e196, 0f, 1f);
        let _e200 = unnamed.worldLightParams[2u];
        frost = clamp(_e200, 0f, 1f);
        let _e202 = base;
        luminance = dot(_e202.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e205 = wetness;
        let _e207 = base;
        let _e209 = (_e207.xyz * mix(1f, 0.82f, _e205));
        base[0u] = _e209.x;
        base[1u] = _e209.y;
        base[2u] = _e209.z;
        let _e216 = base;
        let _e218 = luminance;
        let _e220 = luminance;
        let _e222 = luminance;
        let _e224 = frost;
        let _e227 = mix(_e216.xyz, vec3<f32>((_e218 * 0.88f), (_e220 * 0.94f), _e222), vec3((_e224 * 0.55f)));
        base[0u] = _e227.x;
        base[1u] = _e227.y;
        base[2u] = _e227.z;
    }
    let _e236 = unnamed.materialFactors[0u];
    if (_e236 >= 0f) {
        let _e239 = unnamed.materialBaseColor;
        let _e240 = base;
        base = (_e240 * _e239);
    }
    let _e245 = unnamed.packed_indices[2i][3u];
    let _e247 = ((_e245 != 0u) && override_type_3_3);
    phi_692_ = _e247;
    if _e247 {
        let _e248 = textureDimensions(gtaoMap, 0i);
        phi_692_ = (vec2<i32>(_e248).x > 8i);
    }
    let _e253 = phi_692_;
    if _e253 {
        let _e254 = sampledColor0_;
        tint_1 = _e254.xyz;
        if override_type_3_4 {
            let _e256 = sampledColor1_;
            tint_1 = _e256.xyz;
        }
        let _e258 = sampledColor0_;
        baked_1 = _e258.xyz;
        if override_type_3_5 {
            let _e260 = sampledColor1_;
            baked_1 = _e260.xyz;
        }
        let _e262 = gl_FragCoord_1;
        let _e265 = textureLoad(gtaoMap, vec2<i32>(_e262.xy), 0i);
        let _e266 = tint_1;
        param_14 = _e266;
        let _e267 = baked_1;
        param_15 = _e267;
        param_16 = _e265.xy;
        let _e270 = gl_FragCoord_1[3u];
        param_17 = _e270;
        let _e271 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_14), (&param_15), (&param_16), (&param_17));
        let _e272 = base;
        let _e274 = (_e272.xyz * _e271);
        base[0u] = _e274.x;
        base[1u] = _e274.y;
        base[2u] = _e274.z;
    }
    let _e281 = color0_;
    let _e284 = unnamed.emissionRadiance;
    let _e287 = base;
    let _e289 = (_e287.xyz + (_e281.xyz * _e284.xyz));
    base[0u] = _e289.x;
    base[1u] = _e289.y;
    base[2u] = _e289.z;
    let _e296 = wired_advanced_fog_enabled_u0028_();
    if _e296 {
        let _e297 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e297;
        let _e298 = base;
        let _e301 = unnamed.advancedFogColorDensity;
        let _e303 = fogAmount;
        let _e305 = mix(_e298.xyz, _e301.xyz, vec3(_e303));
        base[0u] = _e305.x;
        base[1u] = _e305.y;
        base[2u] = _e305.z;
    }
    if override_type_3_6 {
        let _e313 = base[3u];
        if (_e313 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e315 = base;
            let _e317 = base;
            if (dot(_e315.xyz, _e317.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e321 = base;
    out_color = _e321;
    param_18 = 1f;
    let _e322 = base;
    param_19 = _e322;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_18), (&param_19));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
