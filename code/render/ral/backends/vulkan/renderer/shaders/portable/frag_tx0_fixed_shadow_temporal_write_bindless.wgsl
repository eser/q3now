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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_93_: bool;

    let _e83 = (*value);
    let _e84 = (*value);
    let _e86 = all((_e83 == _e84));
    phi_93_ = _e86;
    if _e86 {
        let _e87 = (*value);
        phi_93_ = all((abs(_e87) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e92 = phi_93_;
    return _e92;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e83 = (*value_1);
    let _e84 = (*value_1);
    let _e86 = all((_e83 == _e84));
    phi_78_ = _e86;
    if _e86 {
        let _e87 = (*value_1);
        phi_78_ = all((abs(_e87) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e92 = phi_78_;
    return _e92;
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
    let _e94 = temporalOutcome_1;
    let _e95 = (_e94 != 1u);
    phi_117_ = _e95;
    if !(_e95) {
        let _e97 = temporalCurrentClip_1;
        param = _e97;
        let _e98 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e98);
    }
    let _e101 = phi_117_;
    phi_126_ = _e101;
    if !(_e101) {
        let _e103 = temporalPreviousClip_1;
        param_1 = _e103;
        let _e104 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e104);
    }
    let _e107 = phi_126_;
    phi_136_ = _e107;
    if !(_e107) {
        let _e110 = temporalCurrentClip_1[3u];
        phi_136_ = (_e110 <= 0.000001f);
    }
    let _e113 = phi_136_;
    phi_143_ = _e113;
    if !(_e113) {
        let _e116 = temporalPreviousClip_1[3u];
        phi_143_ = (_e116 <= 0.000001f);
    }
    let _e119 = phi_143_;
    if _e119 {
        return;
    }
    let _e120 = temporalCurrentClip_1;
    let _e123 = temporalCurrentClip_1[3u];
    currentNdc = (_e120.xy / vec2(_e123));
    let _e126 = temporalPreviousClip_1;
    let _e129 = temporalPreviousClip_1[3u];
    previousNdc = (_e126.xy / vec2(_e129));
    let _e132 = currentNdc;
    param_2 = _e132;
    let _e133 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e134 = !(_e133);
    phi_172_ = _e134;
    if !(_e134) {
        let _e136 = previousNdc;
        param_3 = _e136;
        let _e137 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e137);
    }
    let _e140 = phi_172_;
    if _e140 {
        return;
    }
    let _e141 = currentNdc;
    currentUv = ((_e141 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e144 = previousNdc;
    previousUv = ((_e144 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e147 = currentUv;
    let _e148 = previousUv;
    velocity = (_e147 - _e148);
    let _e150 = velocity;
    param_4 = _e150;
    let _e151 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e151) {
        return;
    }
    let _e153 = velocity;
    out_temporal_velocity = _e153;
    let _e154 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e154, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e85 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e85 + 0.5f));
    let _e90 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e92 = fogType;
    let _e95 = fogType;
    return (((_e90 > 0.5f) && (_e92 >= 1i)) && (_e95 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e85 = wired_advanced_fog_enabled_u0028_();
    if !(_e85) {
        return 0f;
    }
    let _e88 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e88, 0.000001f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e93 + 0.5f));
    let _e96 = fogType_1;
    if (_e96 == 1i) {
        let _e100 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e100 <= 0f) {
            return 0f;
        }
        let _e102 = viewDepth;
        let _e105 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e102 / _e105), 0f, 1f);
    }
    let _e110 = unnamed.advancedFogColorDensity[3u];
    let _e112 = viewDepth;
    opticalDepth = (max(_e110, 0f) * _e112);
    let _e114 = fogType_1;
    if (_e114 == 2i) {
        let _e116 = opticalDepth;
        return clamp((1f - exp(-(_e116))), 0f, 1f);
    }
    let _e121 = opticalDepth;
    let _e122 = opticalDepth;
    return clamp((1f - exp(-((_e121 * _e122)))), 0f, 1f);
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
        let _e91 = c;
        if (_e91 < 3i) {
            let _e93 = c;
            let _e96 = unnamed.cascadeMVP[_e93];
            let _e97 = (*worldPos);
            p = (_e96 * vec4<f32>(_e97.x, _e97.y, _e97.z, 1f)).xyz;
            let _e105 = p[0u];
            let _e108 = p[1u];
            let _e111 = (max(abs(_e105), abs(_e108)) >= 0.99f);
            phi_467_ = _e111;
            if !(_e111) {
                let _e114 = p[2u];
                phi_467_ = (_e114 <= 0f);
            }
            let _e117 = phi_467_;
            phi_474_ = _e117;
            if !(_e117) {
                let _e120 = p[2u];
                phi_474_ = (_e120 >= 1f);
            }
            let _e123 = phi_474_;
            if _e123 {
                continue;
            }
            let _e124 = c;
            (*outCascade) = _e124;
            let _e125 = p;
            let _e130 = vec2<i32>(((_e125.xy * 128f) + vec2(128f)));
            let _e131 = c;
            xy = vec3<i32>(_e130.x, _e130.y, _e131);
            let _e136 = p[2u];
            let _e137 = c;
            let _e138 = c;
            z = (_e136 - ((1.5f + (f32((_e137 * _e138)) * 2f)) / 8192f));
            let _e145 = xy;
            let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
            let _e153 = z;
            world = select(1f, 0.88f, (_e151.x < _e153));
            let _e156 = xy;
            let _e157 = (_e156 + vec3<i32>(256i, 0i, 0i));
            let _e163 = textureLoad(shadowMap, vec2<i32>(_e157.x, _e157.y), i32(_e157.z), 0i);
            let _e165 = z;
            model = select(1f, 0.48f, (_e163.x < _e165));
            let _e168 = world;
            let _e169 = model;
            return (_e168 * _e169);
        } else {
            break;
        }
        continuing {
            let _e171 = c;
            c = (_e171 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e88 = (*rgb);
    let _e89 = shadowData_1;
    param_5 = _e89.xyz;
    let _e92 = shadowData_1[3u];
    param_6 = _e92;
    let _e93 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e94 = param_7;
    ignoredCascade = _e94;
    return (_e88 * _e93);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;

    if override_type_3_ {
        let _e85 = (*rgb_1);
        param_8 = _e85;
        let _e86 = frag_tex_coord0_1;
        param_9 = _e86;
        let _e87 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e87;
    }
    let _e88 = (*rgb_1);
    return _e88;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e85 = (*rgb_2);
    let _e88 = unnamed.worldLightParams[0u];
    boosted = (_e85 * _e88);
    let _e91 = boosted[0u];
    let _e93 = boosted[1u];
    let _e95 = boosted[2u];
    peak = max(_e91, max(_e93, _e95));
    let _e98 = peak;
    if (_e98 > 1f) {
        let _e100 = peak;
        let _e101 = boosted;
        boosted = (_e101 / vec3(_e100));
    }
    let _e104 = boosted;
    return _e104;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e86 = (*c_1);
    (*c_1) = max(_e86, vec3<f32>(0f, 0f, 0f));
    let _e88 = (*c_1);
    cutoff = (_e88 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e90 = (*c_1);
    lo = (_e90 / vec3(12.92f));
    let _e93 = (*c_1);
    hi = pow(((_e93 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e98 = hi;
    let _e99 = lo;
    let _e100 = cutoff;
    return mix(_e98, _e99, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e100));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_10: vec3<f32>;
    var param_11: vec3<f32>;

    let _e88 = (*role);
    let _e90 = (*role);
    let _e95 = unnamed.packed_indices[(_e88 / 4u)][(_e90 % 4u)];
    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e110 = (*uv);
    let _e111 = textureSample(wired_bindless_images[(_e95 & 4095u)], wired_bindless_samplers[((_e105 >> bitcast<u32>(12i)) & 255u)], _e110);
    c_2 = _e111;
    let _e112 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e112))) == 0i) {
        let _e117 = c_2;
        param_10 = _e117.xyz;
        let _e119 = sRGBToLinear_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e119.x;
        c_2[1u] = _e119.y;
        c_2[2u] = _e119.z;
    }
    let _e126 = (*slot);
    if (lightmap_slot == (_e126 + 1i)) {
        let _e129 = c_2;
        param_11 = _e129.xyz;
        let _e131 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e131.x;
        c_2[1u] = _e131.y;
        c_2[2u] = _e131.z;
    }
    let _e138 = c_2;
    return _e138;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_15: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_16: f32;
    var param_17: vec4<f32>;

    param_12 = 0u;
    let _e96 = frag_tex_coord0_1;
    param_13 = _e96;
    param_14 = 0i;
    let _e97 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e97;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e102 = sampledColor0_;
    let _e103 = frag_color;
    color0_ = (_e102 * _e103);
    let _e105 = color0_;
    base = _e105;
    let _e106 = color0_;
    base = _e106;
    let _e107 = base;
    param_15 = _e107.xyz;
    let _e109 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e109.x;
    base[1u] = _e109.y;
    base[2u] = _e109.z;
    if override_type_3_1 {
        let _e118 = unnamed.worldLightParams[1u];
        wetness = clamp(_e118, 0f, 1f);
        let _e122 = unnamed.worldLightParams[2u];
        frost = clamp(_e122, 0f, 1f);
        let _e124 = base;
        luminance = dot(_e124.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e127 = wetness;
        let _e129 = base;
        let _e131 = (_e129.xyz * mix(1f, 0.82f, _e127));
        base[0u] = _e131.x;
        base[1u] = _e131.y;
        base[2u] = _e131.z;
        let _e138 = base;
        let _e140 = luminance;
        let _e142 = luminance;
        let _e144 = luminance;
        let _e146 = frost;
        let _e149 = mix(_e138.xyz, vec3<f32>((_e140 * 0.88f), (_e142 * 0.94f), _e144), vec3((_e146 * 0.55f)));
        base[0u] = _e149.x;
        base[1u] = _e149.y;
        base[2u] = _e149.z;
    }
    let _e158 = unnamed.materialFactors[0u];
    if (_e158 >= 0f) {
        let _e161 = unnamed.materialBaseColor;
        let _e162 = base;
        base = (_e162 * _e161);
    }
    let _e164 = color0_;
    let _e167 = unnamed.emissionRadiance;
    let _e170 = base;
    let _e172 = (_e170.xyz + (_e164.xyz * _e167.xyz));
    base[0u] = _e172.x;
    base[1u] = _e172.y;
    base[2u] = _e172.z;
    let _e179 = wired_advanced_fog_enabled_u0028_();
    if _e179 {
        let _e180 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e180;
        let _e181 = base;
        let _e184 = unnamed.advancedFogColorDensity;
        let _e186 = fogAmount;
        let _e188 = mix(_e181.xyz, _e184.xyz, vec3(_e186));
        base[0u] = _e188.x;
        base[1u] = _e188.y;
        base[2u] = _e188.z;
    }
    if override_type_3_2 {
        let _e196 = base[3u];
        if (_e196 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e198 = base;
            let _e200 = base;
            if (dot(_e198.xyz, _e200.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e204 = base;
    out_color = _e204;
    param_16 = 1f;
    let _e205 = base;
    param_17 = _e205;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
