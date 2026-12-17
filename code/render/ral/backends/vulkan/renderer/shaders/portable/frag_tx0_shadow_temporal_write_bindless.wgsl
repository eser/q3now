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
    _pad_to_cascadeMVP: array<vec4<f32>, 1>,
    cascadeMVP: array<mat4x4<f32>, 4>,
    cascadeSplits: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 8>,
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
override override_type_3_: bool = (lightmap_slot == 1i);
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_2: bool = (discard_mode == 1i);
override override_type_3_3: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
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
@group(2) @binding(0)
var shadowMap: texture_2d_array<f32>;
@group(2) @binding(32)
var shadowMap_sampler: sampler;
var<private> shadowData_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_93_: bool;

    let _e82 = (*value);
    let _e83 = (*value);
    let _e85 = all((_e82 == _e83));
    phi_93_ = _e85;
    if _e85 {
        let _e86 = (*value);
        phi_93_ = all((abs(_e86) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e91 = phi_93_;
    return _e91;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e82 = (*value_1);
    let _e83 = (*value_1);
    let _e85 = all((_e82 == _e83));
    phi_78_ = _e85;
    if _e85 {
        let _e86 = (*value_1);
        phi_78_ = all((abs(_e86) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e91 = phi_78_;
    return _e91;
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
    var phi_117_: bool;
    var phi_126_: bool;
    var phi_136_: bool;
    var phi_143_: bool;
    var phi_172_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e93 = temporalOutcome_1;
    let _e94 = (_e93 != 1u);
    phi_117_ = _e94;
    if !(_e94) {
        let _e96 = temporalCurrentClip_1;
        param = _e96;
        let _e97 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e97);
    }
    let _e100 = phi_117_;
    phi_126_ = _e100;
    if !(_e100) {
        let _e102 = temporalPreviousClip_1;
        param_1 = _e102;
        let _e103 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e103);
    }
    let _e106 = phi_126_;
    phi_136_ = _e106;
    if !(_e106) {
        let _e109 = temporalCurrentClip_1[3u];
        phi_136_ = (_e109 <= 0.000001f);
    }
    let _e112 = phi_136_;
    phi_143_ = _e112;
    if !(_e112) {
        let _e115 = temporalPreviousClip_1[3u];
        phi_143_ = (_e115 <= 0.000001f);
    }
    let _e118 = phi_143_;
    if _e118 {
        return;
    }
    let _e119 = temporalCurrentClip_1;
    let _e122 = temporalCurrentClip_1[3u];
    currentNdc = (_e119.xy / vec2(_e122));
    let _e125 = temporalPreviousClip_1;
    let _e128 = temporalPreviousClip_1[3u];
    previousNdc = (_e125.xy / vec2(_e128));
    let _e131 = currentNdc;
    param_2 = _e131;
    let _e132 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e133 = !(_e132);
    phi_172_ = _e133;
    if !(_e133) {
        let _e135 = previousNdc;
        param_3 = _e135;
        let _e136 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e136);
    }
    let _e139 = phi_172_;
    if _e139 {
        return;
    }
    let _e140 = currentNdc;
    currentUv = ((_e140 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e143 = previousNdc;
    previousUv = ((_e143 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e146 = currentUv;
    let _e147 = previousUv;
    velocity = (_e146 - _e147);
    let _e149 = velocity;
    param_4 = _e149;
    let _e150 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e150) {
        return;
    }
    let _e152 = velocity;
    out_temporal_velocity = _e152;
    let _e153 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e153, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e84 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e84 + 0.5f));
    let _e89 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e91 = fogType;
    let _e94 = fogType;
    return (((_e89 > 0.5f) && (_e91 >= 1i)) && (_e94 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e84 = wired_advanced_fog_enabled_u0028_();
    if !(_e84) {
        return 0f;
    }
    let _e87 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e87, 0.000001f));
    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e92 + 0.5f));
    let _e95 = fogType_1;
    if (_e95 == 1i) {
        let _e99 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e99 <= 0f) {
            return 0f;
        }
        let _e101 = viewDepth;
        let _e104 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e101 / _e104), 0f, 1f);
    }
    let _e109 = unnamed.advancedFogColorDensity[3u];
    let _e111 = viewDepth;
    opticalDepth = (max(_e109, 0f) * _e111);
    let _e113 = fogType_1;
    if (_e113 == 2i) {
        let _e115 = opticalDepth;
        return clamp((1f - exp(-(_e115))), 0f, 1f);
    }
    let _e120 = opticalDepth;
    let _e121 = opticalDepth;
    return clamp((1f - exp(-((_e120 * _e121)))), 0f, 1f);
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_467_: bool;
    var phi_474_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e90 = c;
        if (_e90 < 3i) {
            let _e92 = c;
            let _e95 = unnamed.cascadeMVP[_e92];
            let _e96 = (*worldPos);
            p = (_e95 * vec4<f32>(_e96.x, _e96.y, _e96.z, 1f)).xyz;
            let _e104 = p[0u];
            let _e107 = p[1u];
            let _e110 = (max(abs(_e104), abs(_e107)) >= 0.99f);
            phi_467_ = _e110;
            if !(_e110) {
                let _e113 = p[2u];
                phi_467_ = (_e113 <= 0f);
            }
            let _e116 = phi_467_;
            phi_474_ = _e116;
            if !(_e116) {
                let _e119 = p[2u];
                phi_474_ = (_e119 >= 1f);
            }
            let _e122 = phi_474_;
            if _e122 {
                continue;
            }
            let _e123 = c;
            (*outCascade) = _e123;
            let _e124 = p;
            let _e129 = vec2<i32>(((_e124.xy * 128f) + vec2(128f)));
            let _e130 = c;
            xy = vec3<i32>(_e129.x, _e129.y, _e130);
            let _e135 = p[2u];
            let _e136 = c;
            let _e137 = c;
            z = (_e135 - ((1.5f + (f32((_e136 * _e137)) * 2f)) / 8192f));
            let _e144 = xy;
            let _e150 = textureLoad(shadowMap, vec2<i32>(_e144.x, _e144.y), i32(_e144.z), 0i);
            let _e152 = z;
            world = select(1f, 0.88f, (_e150.x < _e152));
            let _e155 = xy;
            let _e156 = (_e155 + vec3<i32>(256i, 0i, 0i));
            let _e162 = textureLoad(shadowMap, vec2<i32>(_e156.x, _e156.y), i32(_e156.z), 0i);
            let _e164 = z;
            model = select(1f, 0.48f, (_e162.x < _e164));
            let _e167 = world;
            let _e168 = model;
            return (_e167 * _e168);
        } else {
            break;
        }
        continuing {
            let _e170 = c;
            c = (_e170 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e87 = (*rgb);
    let _e88 = shadowData_1;
    param_5 = _e88.xyz;
    let _e91 = shadowData_1[3u];
    param_6 = _e91;
    let _e92 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e93 = param_7;
    ignoredCascade = _e93;
    return (_e87 * _e92);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;

    if override_type_3_ {
        let _e84 = (*rgb_1);
        param_8 = _e84;
        let _e85 = frag_tex_coord0_1;
        param_9 = _e85;
        let _e86 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e86;
    }
    let _e87 = (*rgb_1);
    return _e87;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e84 = (*rgb_2);
    let _e87 = unnamed.worldLightParams[0u];
    boosted = (_e84 * _e87);
    let _e90 = boosted[0u];
    let _e92 = boosted[1u];
    let _e94 = boosted[2u];
    peak = max(_e90, max(_e92, _e94));
    let _e97 = peak;
    if (_e97 > 1f) {
        let _e99 = peak;
        let _e100 = boosted;
        boosted = (_e100 / vec3(_e99));
    }
    let _e103 = boosted;
    return _e103;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e85 = (*c_1);
    (*c_1) = max(_e85, vec3<f32>(0f, 0f, 0f));
    let _e87 = (*c_1);
    cutoff = (_e87 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e89 = (*c_1);
    lo = (_e89 / vec3(12.92f));
    let _e92 = (*c_1);
    hi = pow(((_e92 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e97 = hi;
    let _e98 = lo;
    let _e99 = cutoff;
    return mix(_e97, _e98, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e99));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_10: vec3<f32>;
    var param_11: vec3<f32>;

    let _e87 = (*role);
    let _e89 = (*role);
    let _e94 = unnamed.packed_indices[(_e87 / 4u)][(_e89 % 4u)];
    let _e97 = (*role);
    let _e99 = (*role);
    let _e104 = unnamed.packed_indices[(_e97 / 4u)][(_e99 % 4u)];
    let _e109 = (*uv);
    let _e110 = textureSample(wired_bindless_images[(_e94 & 4095u)], wired_bindless_samplers[((_e104 >> bitcast<u32>(12i)) & 255u)], _e109);
    c_2 = _e110;
    let _e111 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e111))) == 0i) {
        let _e116 = c_2;
        param_10 = _e116.xyz;
        let _e118 = sRGBToLinear_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e118.x;
        c_2[1u] = _e118.y;
        c_2[2u] = _e118.z;
    }
    let _e125 = (*slot);
    if (lightmap_slot == (_e125 + 1i)) {
        let _e128 = c_2;
        param_11 = _e128.xyz;
        let _e130 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e130.x;
        c_2[1u] = _e130.y;
        c_2[2u] = _e130.z;
    }
    let _e137 = c_2;
    return _e137;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_12: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_16: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_17: f32;
    var param_18: vec4<f32>;

    let _e96 = frag_color0In_1;
    param_12 = _e96.xyz;
    let _e98 = sRGBToLinear_u0028_vf3_u003b((&param_12));
    let _e100 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e98.x, _e98.y, _e98.z, _e100);
    param_13 = 0u;
    let _e105 = frag_tex_coord0_1;
    param_14 = _e105;
    param_15 = 0i;
    let _e106 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e106;
    let _e107 = sampledColor0_;
    let _e108 = frag_color0_;
    color0_ = (_e107 * _e108);
    let _e110 = color0_;
    base = _e110;
    let _e111 = color0_;
    base = _e111;
    let _e112 = base;
    param_16 = _e112.xyz;
    let _e114 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_16));
    base[0u] = _e114.x;
    base[1u] = _e114.y;
    base[2u] = _e114.z;
    if override_type_3_1 {
        let _e123 = unnamed.worldLightParams[1u];
        wetness = clamp(_e123, 0f, 1f);
        let _e127 = unnamed.worldLightParams[2u];
        frost = clamp(_e127, 0f, 1f);
        let _e129 = base;
        luminance = dot(_e129.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e132 = wetness;
        let _e134 = base;
        let _e136 = (_e134.xyz * mix(1f, 0.82f, _e132));
        base[0u] = _e136.x;
        base[1u] = _e136.y;
        base[2u] = _e136.z;
        let _e143 = base;
        let _e145 = luminance;
        let _e147 = luminance;
        let _e149 = luminance;
        let _e151 = frost;
        let _e154 = mix(_e143.xyz, vec3<f32>((_e145 * 0.88f), (_e147 * 0.94f), _e149), vec3((_e151 * 0.55f)));
        base[0u] = _e154.x;
        base[1u] = _e154.y;
        base[2u] = _e154.z;
    }
    let _e163 = unnamed.materialFactors[0u];
    if (_e163 >= 0f) {
        let _e166 = unnamed.materialBaseColor;
        let _e167 = base;
        base = (_e167 * _e166);
    }
    let _e169 = color0_;
    let _e172 = unnamed.emissionRadiance;
    let _e175 = base;
    let _e177 = (_e175.xyz + (_e169.xyz * _e172.xyz));
    base[0u] = _e177.x;
    base[1u] = _e177.y;
    base[2u] = _e177.z;
    let _e184 = wired_advanced_fog_enabled_u0028_();
    if _e184 {
        let _e185 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e185;
        let _e186 = base;
        let _e189 = unnamed.advancedFogColorDensity;
        let _e191 = fogAmount;
        let _e193 = mix(_e186.xyz, _e189.xyz, vec3(_e191));
        base[0u] = _e193.x;
        base[1u] = _e193.y;
        base[2u] = _e193.z;
    }
    if override_type_3_2 {
        let _e201 = base[3u];
        if (_e201 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e203 = base;
            let _e205 = base;
            if (dot(_e203.xyz, _e205.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e209 = base;
    out_color = _e209;
    param_17 = 1f;
    let _e210 = base;
    param_18 = _e210;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_17), (&param_18));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
