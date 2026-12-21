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
    var phi_100_: bool;

    let _e86 = (*value);
    let _e87 = (*value);
    let _e89 = all((_e86 == _e87));
    phi_100_ = _e89;
    if _e89 {
        let _e90 = (*value);
        phi_100_ = all((abs(_e90) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e95 = phi_100_;
    return _e95;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e86 = (*value_1);
    let _e87 = (*value_1);
    let _e89 = all((_e86 == _e87));
    phi_85_ = _e89;
    if _e89 {
        let _e90 = (*value_1);
        phi_85_ = all((abs(_e90) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e95 = phi_85_;
    return _e95;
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
    var phi_124_: bool;
    var phi_133_: bool;
    var phi_143_: bool;
    var phi_150_: bool;
    var phi_179_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e97 = temporalOutcome_1;
    let _e98 = (_e97 != 1u);
    phi_124_ = _e98;
    if !(_e98) {
        let _e100 = temporalCurrentClip_1;
        param = _e100;
        let _e101 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e101);
    }
    let _e104 = phi_124_;
    phi_133_ = _e104;
    if !(_e104) {
        let _e106 = temporalPreviousClip_1;
        param_1 = _e106;
        let _e107 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e107);
    }
    let _e110 = phi_133_;
    phi_143_ = _e110;
    if !(_e110) {
        let _e113 = temporalCurrentClip_1[3u];
        phi_143_ = (_e113 <= 0.000001f);
    }
    let _e116 = phi_143_;
    phi_150_ = _e116;
    if !(_e116) {
        let _e119 = temporalPreviousClip_1[3u];
        phi_150_ = (_e119 <= 0.000001f);
    }
    let _e122 = phi_150_;
    if _e122 {
        return;
    }
    let _e123 = temporalCurrentClip_1;
    let _e126 = temporalCurrentClip_1[3u];
    currentNdc = (_e123.xy / vec2(_e126));
    let _e129 = temporalPreviousClip_1;
    let _e132 = temporalPreviousClip_1[3u];
    previousNdc = (_e129.xy / vec2(_e132));
    let _e135 = currentNdc;
    param_2 = _e135;
    let _e136 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e137 = !(_e136);
    phi_179_ = _e137;
    if !(_e137) {
        let _e139 = previousNdc;
        param_3 = _e139;
        let _e140 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e140);
    }
    let _e143 = phi_179_;
    if _e143 {
        return;
    }
    let _e144 = currentNdc;
    currentUv = ((_e144 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e147 = previousNdc;
    previousUv = ((_e147 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e150 = currentUv;
    let _e151 = previousUv;
    velocity = (_e150 - _e151);
    let _e153 = velocity;
    param_4 = _e153;
    let _e154 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e154) {
        return;
    }
    let _e156 = velocity;
    out_temporal_velocity = _e156;
    let _e157 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e157, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e88 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e88 + 0.5f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e95 = fogType;
    let _e98 = fogType;
    return (((_e93 > 0.5f) && (_e95 >= 1i)) && (_e98 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e88 = wired_advanced_fog_enabled_u0028_();
    if !(_e88) {
        return 0f;
    }
    let _e91 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e91, 0.000001f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e96 + 0.5f));
    let _e99 = fogType_1;
    if (_e99 == 1i) {
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e103 <= 0f) {
            return 0f;
        }
        let _e105 = viewDepth;
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e105 / _e108), 0f, 1f);
    }
    let _e113 = unnamed.advancedFogColorDensity[3u];
    let _e115 = viewDepth;
    opticalDepth = (max(_e113, 0f) * _e115);
    let _e117 = fogType_1;
    if (_e117 == 2i) {
        let _e119 = opticalDepth;
        return clamp((1f - exp(-(_e119))), 0f, 1f);
    }
    let _e124 = opticalDepth;
    let _e125 = opticalDepth;
    return clamp((1f - exp(-((_e124 * _e125)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e92 = (*receiver);
    let _e93 = (*bias);
    z = (_e92 - _e93);
    let _e95 = (*worldDepth);
    let _e96 = z;
    world = select(1f, 0.88f, (_e95 < _e96));
    let _e99 = (*modelDepth);
    let _e100 = z;
    let _e101 = (_e99 >= _e100);
    phi_461_ = _e101;
    if !(_e101) {
        let _e103 = (*worldDepth);
        let _e104 = (*modelDepth);
        let _e106 = (*worldDepth);
        let _e107 = z;
        phi_461_ = ((_e103 > _e104) && (_e106 < _e107));
    }
    let _e111 = phi_461_;
    if _e111 {
        let _e112 = world;
        return _e112;
    }
    let _e113 = (*receiver);
    let _e114 = (*modelDepth);
    gap = ((_e113 - _e114) * 8192f);
    let _e117 = world;
    let _e118 = gap;
    return (_e117 * (0.48f + (0.52f * smoothstep(80f, 112f, _e118))));
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var world_1: f32;
    var model: f32;
    var param_5: f32;
    var param_6: f32;
    var param_7: f32;
    var param_8: f32;
    var phi_520_: bool;
    var phi_527_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e97 = c;
        if (_e97 < 3i) {
            let _e99 = c;
            let _e102 = unnamed.cascadeMVP[_e99];
            let _e103 = (*worldPos);
            p = (_e102 * vec4<f32>(_e103.x, _e103.y, _e103.z, 1f)).xyz;
            let _e111 = p[0u];
            let _e114 = p[1u];
            let _e117 = (max(abs(_e111), abs(_e114)) >= 0.99f);
            phi_520_ = _e117;
            if !(_e117) {
                let _e120 = p[2u];
                phi_520_ = (_e120 <= 0f);
            }
            let _e123 = phi_520_;
            phi_527_ = _e123;
            if !(_e123) {
                let _e126 = p[2u];
                phi_527_ = (_e126 >= 1f);
            }
            let _e129 = phi_527_;
            if _e129 {
                continue;
            }
            let _e130 = c;
            (*outCascade) = _e130;
            let _e131 = p;
            let _e136 = vec2<i32>(((_e131.xy * 128f) + vec2(128f)));
            let _e137 = c;
            xy = vec3<i32>(_e136.x, _e136.y, _e137);
            let _e141 = xy;
            let _e147 = textureLoad(shadowMap, vec2<i32>(_e141.x, _e141.y), i32(_e141.z), 0i);
            world_1 = _e147.x;
            let _e149 = xy;
            let _e150 = (_e149 + vec3<i32>(256i, 0i, 0i));
            let _e156 = textureLoad(shadowMap, vec2<i32>(_e150.x, _e150.y), i32(_e150.z), 0i);
            model = _e156.x;
            let _e158 = c;
            let _e159 = c;
            let _e165 = world_1;
            param_5 = _e165;
            let _e166 = model;
            param_6 = _e166;
            let _e168 = p[2u];
            param_7 = _e168;
            param_8 = ((1.5f + (f32((_e158 * _e159)) * 2f)) / 8192f);
            let _e169 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e169;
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
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e91 = (*rgb);
    let _e92 = shadowData_1;
    param_9 = _e92.xyz;
    let _e95 = shadowData_1[3u];
    param_10 = _e95;
    let _e96 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e97 = param_11;
    ignoredCascade = _e97;
    return (_e91 * _e96);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;

    if override_type_3_ {
        let _e88 = (*rgb_1);
        param_12 = _e88;
        let _e89 = frag_tex_coord0_1;
        param_13 = _e89;
        let _e90 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e90;
    }
    let _e91 = (*rgb_1);
    return _e91;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e88 = (*rgb_2);
    let _e91 = unnamed.worldLightParams[0u];
    boosted = (_e88 * _e91);
    let _e94 = boosted[0u];
    let _e96 = boosted[1u];
    let _e98 = boosted[2u];
    peak = max(_e94, max(_e96, _e98));
    let _e101 = peak;
    if (_e101 > 1f) {
        let _e103 = peak;
        let _e104 = boosted;
        boosted = (_e104 / vec3(_e103));
    }
    let _e107 = boosted;
    return _e107;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e89 = (*c_1);
    (*c_1) = max(_e89, vec3<f32>(0f, 0f, 0f));
    let _e91 = (*c_1);
    cutoff = (_e91 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e93 = (*c_1);
    lo = (_e93 / vec3(12.92f));
    let _e96 = (*c_1);
    hi = pow(((_e96 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e101 = hi;
    let _e102 = lo;
    let _e103 = cutoff;
    return mix(_e101, _e102, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e103));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;

    let _e91 = (*role);
    let _e93 = (*role);
    let _e98 = unnamed.packed_indices[(_e91 / 4u)][(_e93 % 4u)];
    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e113 = (*uv);
    let _e114 = textureSample(wired_bindless_images[(_e98 & 4095u)], wired_bindless_samplers[((_e108 >> bitcast<u32>(12i)) & 255u)], _e113);
    c_2 = _e114;
    let _e115 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e115))) == 0i) {
        let _e120 = c_2;
        param_14 = _e120.xyz;
        let _e122 = sRGBToLinear_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e122.x;
        c_2[1u] = _e122.y;
        c_2[2u] = _e122.z;
    }
    let _e129 = (*slot);
    if (lightmap_slot == (_e129 + 1i)) {
        let _e132 = c_2;
        param_15 = _e132.xyz;
        let _e134 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_15));
        c_2[0u] = _e134.x;
        c_2[1u] = _e134.y;
        c_2[2u] = _e134.z;
    }
    let _e141 = c_2;
    return _e141;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_19: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_20: f32;
    var param_21: vec4<f32>;

    param_16 = 0u;
    let _e99 = frag_tex_coord0_1;
    param_17 = _e99;
    param_18 = 0i;
    let _e100 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e100;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e105 = sampledColor0_;
    let _e106 = frag_color;
    color0_ = (_e105 * _e106);
    let _e108 = color0_;
    base = _e108;
    let _e109 = color0_;
    base = _e109;
    let _e110 = base;
    param_19 = _e110.xyz;
    let _e112 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e112.x;
    base[1u] = _e112.y;
    base[2u] = _e112.z;
    if override_type_3_1 {
        let _e121 = unnamed.worldLightParams[1u];
        wetness = clamp(_e121, 0f, 1f);
        let _e125 = unnamed.worldLightParams[2u];
        frost = clamp(_e125, 0f, 1f);
        let _e127 = base;
        luminance = dot(_e127.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e130 = wetness;
        let _e132 = base;
        let _e134 = (_e132.xyz * mix(1f, 0.82f, _e130));
        base[0u] = _e134.x;
        base[1u] = _e134.y;
        base[2u] = _e134.z;
        let _e141 = base;
        let _e143 = luminance;
        let _e145 = luminance;
        let _e147 = luminance;
        let _e149 = frost;
        let _e152 = mix(_e141.xyz, vec3<f32>((_e143 * 0.88f), (_e145 * 0.94f), _e147), vec3((_e149 * 0.55f)));
        base[0u] = _e152.x;
        base[1u] = _e152.y;
        base[2u] = _e152.z;
    }
    let _e161 = unnamed.materialFactors[0u];
    if (_e161 >= 0f) {
        let _e164 = unnamed.materialBaseColor;
        let _e165 = base;
        base = (_e165 * _e164);
    }
    let _e167 = color0_;
    let _e170 = unnamed.emissionRadiance;
    let _e173 = base;
    let _e175 = (_e173.xyz + (_e167.xyz * _e170.xyz));
    base[0u] = _e175.x;
    base[1u] = _e175.y;
    base[2u] = _e175.z;
    let _e182 = wired_advanced_fog_enabled_u0028_();
    if _e182 {
        let _e183 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e183;
        let _e184 = base;
        let _e187 = unnamed.advancedFogColorDensity;
        let _e189 = fogAmount;
        let _e191 = mix(_e184.xyz, _e187.xyz, vec3(_e189));
        base[0u] = _e191.x;
        base[1u] = _e191.y;
        base[2u] = _e191.z;
    }
    if override_type_3_2 {
        let _e199 = base[3u];
        if (_e199 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e201 = base;
            let _e203 = base;
            if (dot(_e201.xyz, _e203.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e207 = base;
    out_color = _e207;
    param_20 = 1f;
    let _e208 = base;
    param_21 = _e208;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_20), (&param_21));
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
