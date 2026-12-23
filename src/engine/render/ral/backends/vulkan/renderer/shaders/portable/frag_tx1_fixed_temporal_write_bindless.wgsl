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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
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
    var sampledColor0_: vec4<f32>;
    var param_7: u32;
    var param_8: vec2<f32>;
    var param_9: i32;
    var sampledColor1_: vec4<f32>;
    var param_10: u32;
    var param_11: vec2<f32>;
    var param_12: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_13: f32;
    var param_14: vec4<f32>;
    var phi_516_: bool;

    param_7 = 0u;
    let _e92 = frag_tex_coord0_1;
    param_8 = _e92;
    param_9 = 0i;
    let _e93 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e93;
    param_10 = 1u;
    let _e94 = frag_tex_coord1_1;
    param_11 = _e94;
    param_12 = 1i;
    let _e95 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor1_ = _e95;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e100 = sampledColor0_;
    let _e101 = frag_color;
    color0_ = (_e100 * _e101);
    if override_type_3_ {
        let _e103 = sampledColor1_;
        color1_ = _e103;
        let _e104 = color0_;
        let _e106 = color1_;
        let _e108 = (_e104.xyz + _e106.xyz);
        let _e110 = color0_[3u];
        let _e112 = color1_[3u];
        base = vec4<f32>(_e108.x, _e108.y, _e108.z, (_e110 * _e112));
    } else {
        if override_type_3_1 {
            let _e118 = sampledColor1_;
            let _e119 = frag_color;
            color1_1 = (_e118 * _e119);
            let _e121 = color0_;
            let _e123 = color1_1;
            let _e125 = (_e121.xyz + _e123.xyz);
            let _e127 = color0_[3u];
            let _e129 = color1_1[3u];
            base = vec4<f32>(_e125.x, _e125.y, _e125.z, (_e127 * _e129));
        } else {
            let _e135 = sampledColor1_;
            let _e136 = frag_color;
            color1_2 = (_e135 * _e136);
            let _e138 = color0_;
            let _e140 = color1_2;
            let _e142 = (_e138.xyz * _e140.xyz);
            base[0u] = _e142.x;
            base[1u] = _e142.y;
            base[2u] = _e142.z;
            let _e150 = color0_[3u];
            let _e152 = color1_2[3u];
            base[3u] = (_e150 * _e152);
        }
    }
    phi_516_ = override_type_3_2;
    if override_type_3_2 {
        let _e156 = unnamed.worldLightParams;
        phi_516_ = any((_e156.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e161 = phi_516_;
    if _e161 {
        let _e164 = unnamed.worldLightParams[1u];
        wetness = clamp(_e164, 0f, 1f);
        let _e168 = unnamed.worldLightParams[2u];
        frost = clamp(_e168, 0f, 1f);
        let _e170 = base;
        luminance = dot(_e170.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e173 = wetness;
        let _e175 = base;
        let _e177 = (_e175.xyz * mix(1f, 0.82f, _e173));
        base[0u] = _e177.x;
        base[1u] = _e177.y;
        base[2u] = _e177.z;
        let _e184 = base;
        let _e186 = luminance;
        let _e188 = luminance;
        let _e190 = luminance;
        let _e192 = frost;
        let _e195 = mix(_e184.xyz, vec3<f32>((_e186 * 0.88f), (_e188 * 0.94f), _e190), vec3((_e192 * 0.55f)));
        base[0u] = _e195.x;
        base[1u] = _e195.y;
        base[2u] = _e195.z;
    }
    let _e204 = unnamed.materialFactors[0u];
    if (_e204 >= 0f) {
        let _e207 = unnamed.materialBaseColor;
        let _e208 = base;
        base = (_e208 * _e207);
    }
    let _e210 = color0_;
    let _e213 = unnamed.emissionRadiance;
    let _e216 = base;
    let _e218 = (_e216.xyz + (_e210.xyz * _e213.xyz));
    base[0u] = _e218.x;
    base[1u] = _e218.y;
    base[2u] = _e218.z;
    let _e225 = wired_advanced_fog_enabled_u0028_();
    if _e225 {
        let _e226 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e226;
        let _e227 = base;
        let _e230 = unnamed.advancedFogColorDensity;
        let _e232 = fogAmount;
        let _e234 = mix(_e227.xyz, _e230.xyz, vec3(_e232));
        base[0u] = _e234.x;
        base[1u] = _e234.y;
        base[2u] = _e234.z;
    }
    if override_type_3_3 {
        let _e242 = base[3u];
        if (_e242 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e244 = base;
            let _e246 = base;
            if (dot(_e244.xyz, _e246.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e250 = base;
    out_color = _e250;
    param_13 = 1f;
    let _e251 = base;
    param_14 = _e251;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_13), (&param_14));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
