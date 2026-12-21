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
@id(7) override discard_mode: i32 = 0i;
override override_type_3_3: bool = (discard_mode == 1i);
override override_type_3_4: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_79_: bool;

    let _e73 = (*value);
    let _e74 = (*value);
    let _e76 = all((_e73 == _e74));
    phi_79_ = _e76;
    if _e76 {
        let _e77 = (*value);
        phi_79_ = all((abs(_e77) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e82 = phi_79_;
    return _e82;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_64_: bool;

    let _e73 = (*value_1);
    let _e74 = (*value_1);
    let _e76 = all((_e73 == _e74));
    phi_64_ = _e76;
    if _e76 {
        let _e77 = (*value_1);
        phi_64_ = all((abs(_e77) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e82 = phi_64_;
    return _e82;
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
    var phi_103_: bool;
    var phi_112_: bool;
    var phi_122_: bool;
    var phi_129_: bool;
    var phi_158_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e84 = temporalOutcome_1;
    let _e85 = (_e84 != 1u);
    phi_103_ = _e85;
    if !(_e85) {
        let _e87 = temporalCurrentClip_1;
        param = _e87;
        let _e88 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_103_ = !(_e88);
    }
    let _e91 = phi_103_;
    phi_112_ = _e91;
    if !(_e91) {
        let _e93 = temporalPreviousClip_1;
        param_1 = _e93;
        let _e94 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_112_ = !(_e94);
    }
    let _e97 = phi_112_;
    phi_122_ = _e97;
    if !(_e97) {
        let _e100 = temporalCurrentClip_1[3u];
        phi_122_ = (_e100 <= 0.000001f);
    }
    let _e103 = phi_122_;
    phi_129_ = _e103;
    if !(_e103) {
        let _e106 = temporalPreviousClip_1[3u];
        phi_129_ = (_e106 <= 0.000001f);
    }
    let _e109 = phi_129_;
    if _e109 {
        return;
    }
    let _e110 = temporalCurrentClip_1;
    let _e113 = temporalCurrentClip_1[3u];
    currentNdc = (_e110.xy / vec2(_e113));
    let _e116 = temporalPreviousClip_1;
    let _e119 = temporalPreviousClip_1[3u];
    previousNdc = (_e116.xy / vec2(_e119));
    let _e122 = currentNdc;
    param_2 = _e122;
    let _e123 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e124 = !(_e123);
    phi_158_ = _e124;
    if !(_e124) {
        let _e126 = previousNdc;
        param_3 = _e126;
        let _e127 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_158_ = !(_e127);
    }
    let _e130 = phi_158_;
    if _e130 {
        return;
    }
    let _e131 = currentNdc;
    currentUv = ((_e131 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e134 = previousNdc;
    previousUv = ((_e134 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e137 = currentUv;
    let _e138 = previousUv;
    velocity = (_e137 - _e138);
    let _e140 = velocity;
    param_4 = _e140;
    let _e141 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e141) {
        return;
    }
    let _e143 = velocity;
    out_temporal_velocity = _e143;
    let _e144 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e144, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e75 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e75 + 0.5f));
    let _e80 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e82 = fogType;
    let _e85 = fogType;
    return (((_e80 > 0.5f) && (_e82 >= 1i)) && (_e85 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e75 = wired_advanced_fog_enabled_u0028_();
    if !(_e75) {
        return 0f;
    }
    let _e78 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e78, 0.000001f));
    let _e83 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e83 + 0.5f));
    let _e86 = fogType_1;
    if (_e86 == 1i) {
        let _e90 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e90 <= 0f) {
            return 0f;
        }
        let _e92 = viewDepth;
        let _e95 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e92 / _e95), 0f, 1f);
    }
    let _e100 = unnamed.advancedFogColorDensity[3u];
    let _e102 = viewDepth;
    opticalDepth = (max(_e100, 0f) * _e102);
    let _e104 = fogType_1;
    if (_e104 == 2i) {
        let _e106 = opticalDepth;
        return clamp((1f - exp(-(_e106))), 0f, 1f);
    }
    let _e111 = opticalDepth;
    let _e112 = opticalDepth;
    return clamp((1f - exp(-((_e111 * _e112)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e75 = (*rgb);
    let _e78 = unnamed.worldLightParams[0u];
    boosted = (_e75 * _e78);
    let _e81 = boosted[0u];
    let _e83 = boosted[1u];
    let _e85 = boosted[2u];
    peak = max(_e81, max(_e83, _e85));
    let _e88 = peak;
    if (_e88 > 1f) {
        let _e90 = peak;
        let _e91 = boosted;
        boosted = (_e91 / vec3(_e90));
    }
    let _e94 = boosted;
    return _e94;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e76 = (*c);
    (*c) = max(_e76, vec3<f32>(0f, 0f, 0f));
    let _e78 = (*c);
    cutoff = (_e78 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e80 = (*c);
    lo = (_e80 / vec3(12.92f));
    let _e83 = (*c);
    hi = pow(((_e83 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e88 = hi;
    let _e89 = lo;
    let _e90 = cutoff;
    return mix(_e88, _e89, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e90));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e78 = (*role);
    let _e80 = (*role);
    let _e85 = unnamed.packed_indices[(_e78 / 4u)][(_e80 % 4u)];
    let _e88 = (*role);
    let _e90 = (*role);
    let _e95 = unnamed.packed_indices[(_e88 / 4u)][(_e90 % 4u)];
    let _e100 = (*uv);
    let _e101 = textureSample(wired_bindless_images[(_e85 & 4095u)], wired_bindless_samplers[((_e95 >> bitcast<u32>(12i)) & 255u)], _e100);
    c_1 = _e101;
    let _e102 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e102))) == 0i) {
        let _e107 = c_1;
        param_5 = _e107.xyz;
        let _e109 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e109.x;
        c_1[1u] = _e109.y;
        c_1[2u] = _e109.z;
    }
    let _e116 = (*slot);
    if (lightmap_slot == (_e116 + 1i)) {
        let _e119 = c_1;
        param_6 = _e119.xyz;
        let _e121 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e121.x;
        c_1[1u] = _e121.y;
        c_1[2u] = _e121.z;
    }
    let _e128 = c_1;
    return _e128;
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
    var sampledColor2_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_17: f32;
    var param_18: vec4<f32>;
    var phi_552_: bool;

    let _e100 = frag_color0In_1;
    param_7 = _e100.xyz;
    let _e102 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e104 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e102.x, _e102.y, _e102.z, _e104);
    param_8 = 0u;
    let _e109 = frag_tex_coord0_1;
    param_9 = _e109;
    param_10 = 0i;
    let _e110 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor0_ = _e110;
    param_11 = 1u;
    let _e111 = frag_tex_coord1_1;
    param_12 = _e111;
    param_13 = 1i;
    let _e112 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor1_ = _e112;
    param_14 = 2u;
    let _e113 = frag_tex_coord2_1;
    param_15 = _e113;
    param_16 = 2i;
    let _e114 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor2_ = _e114;
    let _e115 = sampledColor0_;
    let _e116 = frag_color0_;
    color0_ = (_e115 * _e116);
    if override_type_3_ {
        let _e118 = sampledColor1_;
        color1_ = _e118;
        let _e119 = sampledColor2_;
        color2_ = _e119;
        let _e120 = color0_;
        let _e122 = color1_;
        let _e125 = color2_;
        let _e127 = ((_e120.xyz + _e122.xyz) + _e125.xyz);
        let _e129 = color0_[3u];
        let _e131 = color1_[3u];
        let _e134 = color2_[3u];
        base = vec4<f32>(_e127.x, _e127.y, _e127.z, ((_e129 * _e131) * _e134));
    } else {
        if override_type_3_1 {
            let _e140 = sampledColor1_;
            let _e141 = frag_color0_;
            color1_1 = (_e140 * _e141);
            let _e143 = sampledColor2_;
            let _e144 = frag_color0_;
            color2_1 = (_e143 * _e144);
            let _e146 = color0_;
            let _e148 = color1_1;
            let _e151 = color2_1;
            let _e153 = ((_e146.xyz + _e148.xyz) + _e151.xyz);
            let _e155 = color0_[3u];
            let _e157 = color1_1[3u];
            let _e160 = color2_1[3u];
            base = vec4<f32>(_e153.x, _e153.y, _e153.z, ((_e155 * _e157) * _e160));
        } else {
            let _e166 = sampledColor1_;
            color1_2 = _e166;
            let _e167 = sampledColor2_;
            color2_2 = _e167;
            let _e168 = color0_;
            let _e170 = color1_2;
            let _e173 = color2_2;
            let _e175 = ((_e168.xyz * _e170.xyz) * _e173.xyz);
            base[0u] = _e175.x;
            base[1u] = _e175.y;
            base[2u] = _e175.z;
            let _e183 = color0_[3u];
            let _e185 = color1_2[3u];
            let _e188 = color2_2[3u];
            base[3u] = ((_e183 * _e185) * _e188);
        }
    }
    phi_552_ = override_type_3_2;
    if override_type_3_2 {
        let _e192 = unnamed.worldLightParams;
        phi_552_ = any((_e192.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e197 = phi_552_;
    if _e197 {
        let _e200 = unnamed.worldLightParams[1u];
        wetness = clamp(_e200, 0f, 1f);
        let _e204 = unnamed.worldLightParams[2u];
        frost = clamp(_e204, 0f, 1f);
        let _e206 = base;
        luminance = dot(_e206.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e209 = wetness;
        let _e211 = base;
        let _e213 = (_e211.xyz * mix(1f, 0.82f, _e209));
        base[0u] = _e213.x;
        base[1u] = _e213.y;
        base[2u] = _e213.z;
        let _e220 = base;
        let _e222 = luminance;
        let _e224 = luminance;
        let _e226 = luminance;
        let _e228 = frost;
        let _e231 = mix(_e220.xyz, vec3<f32>((_e222 * 0.88f), (_e224 * 0.94f), _e226), vec3((_e228 * 0.55f)));
        base[0u] = _e231.x;
        base[1u] = _e231.y;
        base[2u] = _e231.z;
    }
    let _e240 = unnamed.materialFactors[0u];
    if (_e240 >= 0f) {
        let _e243 = unnamed.materialBaseColor;
        let _e244 = base;
        base = (_e244 * _e243);
    }
    let _e246 = color0_;
    let _e249 = unnamed.emissionRadiance;
    let _e252 = base;
    let _e254 = (_e252.xyz + (_e246.xyz * _e249.xyz));
    base[0u] = _e254.x;
    base[1u] = _e254.y;
    base[2u] = _e254.z;
    let _e261 = wired_advanced_fog_enabled_u0028_();
    if _e261 {
        let _e262 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e262;
        let _e263 = base;
        let _e266 = unnamed.advancedFogColorDensity;
        let _e268 = fogAmount;
        let _e270 = mix(_e263.xyz, _e266.xyz, vec3(_e268));
        base[0u] = _e270.x;
        base[1u] = _e270.y;
        base[2u] = _e270.z;
    }
    if override_type_3_3 {
        let _e278 = base[3u];
        if (_e278 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e280 = base;
            let _e282 = base;
            if (dot(_e280.xyz, _e282.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e286 = base;
    out_color = _e286;
    param_17 = 1f;
    let _e287 = base;
    param_18 = _e287;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_17), (&param_18));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
