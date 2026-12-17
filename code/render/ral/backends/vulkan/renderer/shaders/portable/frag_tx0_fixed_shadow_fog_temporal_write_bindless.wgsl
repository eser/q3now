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
@id(10) override acff: i32 = 0i;
override override_type_3_2: bool = (acff == 1i);
override override_type_3_3: bool = (acff == 2i);
override override_type_3_4: bool = (acff == 3i);
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_8: bool = (discard_mode == 1i);
override override_type_3_9: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_93_: bool;

    let _e92 = (*value);
    let _e93 = (*value);
    let _e95 = all((_e92 == _e93));
    phi_93_ = _e95;
    if _e95 {
        let _e96 = (*value);
        phi_93_ = all((abs(_e96) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e101 = phi_93_;
    return _e101;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e92 = (*value_1);
    let _e93 = (*value_1);
    let _e95 = all((_e92 == _e93));
    phi_78_ = _e95;
    if _e95 {
        let _e96 = (*value_1);
        phi_78_ = all((abs(_e96) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e101 = phi_78_;
    return _e101;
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
    let _e103 = temporalOutcome_1;
    let _e104 = (_e103 != 1u);
    phi_117_ = _e104;
    if !(_e104) {
        let _e106 = temporalCurrentClip_1;
        param = _e106;
        let _e107 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e107);
    }
    let _e110 = phi_117_;
    phi_126_ = _e110;
    if !(_e110) {
        let _e112 = temporalPreviousClip_1;
        param_1 = _e112;
        let _e113 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e113);
    }
    let _e116 = phi_126_;
    phi_136_ = _e116;
    if !(_e116) {
        let _e119 = temporalCurrentClip_1[3u];
        phi_136_ = (_e119 <= 0.000001f);
    }
    let _e122 = phi_136_;
    phi_143_ = _e122;
    if !(_e122) {
        let _e125 = temporalPreviousClip_1[3u];
        phi_143_ = (_e125 <= 0.000001f);
    }
    let _e128 = phi_143_;
    if _e128 {
        return;
    }
    let _e129 = temporalCurrentClip_1;
    let _e132 = temporalCurrentClip_1[3u];
    currentNdc = (_e129.xy / vec2(_e132));
    let _e135 = temporalPreviousClip_1;
    let _e138 = temporalPreviousClip_1[3u];
    previousNdc = (_e135.xy / vec2(_e138));
    let _e141 = currentNdc;
    param_2 = _e141;
    let _e142 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e143 = !(_e142);
    phi_172_ = _e143;
    if !(_e143) {
        let _e145 = previousNdc;
        param_3 = _e145;
        let _e146 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e146);
    }
    let _e149 = phi_172_;
    if _e149 {
        return;
    }
    let _e150 = currentNdc;
    currentUv = ((_e150 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e153 = previousNdc;
    previousUv = ((_e153 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e156 = currentUv;
    let _e157 = previousUv;
    velocity = (_e156 - _e157);
    let _e159 = velocity;
    param_4 = _e159;
    let _e160 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e160) {
        return;
    }
    let _e162 = velocity;
    out_temporal_velocity = _e162;
    let _e163 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e163, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e94 + 0.5f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e101 = fogType;
    let _e104 = fogType;
    return (((_e99 > 0.5f) && (_e101 >= 1i)) && (_e104 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e94 = wired_advanced_fog_enabled_u0028_();
    if !(_e94) {
        return 0f;
    }
    let _e97 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e97, 0.000001f));
    let _e102 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e102 + 0.5f));
    let _e105 = fogType_1;
    if (_e105 == 1i) {
        let _e109 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e109 <= 0f) {
            return 0f;
        }
        let _e111 = viewDepth;
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e111 / _e114), 0f, 1f);
    }
    let _e119 = unnamed.advancedFogColorDensity[3u];
    let _e121 = viewDepth;
    opticalDepth = (max(_e119, 0f) * _e121);
    let _e123 = fogType_1;
    if (_e123 == 2i) {
        let _e125 = opticalDepth;
        return clamp((1f - exp(-(_e125))), 0f, 1f);
    }
    let _e130 = opticalDepth;
    let _e131 = opticalDepth;
    return clamp((1f - exp(-((_e130 * _e131)))), 0f, 1f);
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
        let _e100 = c;
        if (_e100 < 3i) {
            let _e102 = c;
            let _e105 = unnamed.cascadeMVP[_e102];
            let _e106 = (*worldPos);
            p = (_e105 * vec4<f32>(_e106.x, _e106.y, _e106.z, 1f)).xyz;
            let _e114 = p[0u];
            let _e117 = p[1u];
            let _e120 = (max(abs(_e114), abs(_e117)) >= 0.99f);
            phi_467_ = _e120;
            if !(_e120) {
                let _e123 = p[2u];
                phi_467_ = (_e123 <= 0f);
            }
            let _e126 = phi_467_;
            phi_474_ = _e126;
            if !(_e126) {
                let _e129 = p[2u];
                phi_474_ = (_e129 >= 1f);
            }
            let _e132 = phi_474_;
            if _e132 {
                continue;
            }
            let _e133 = c;
            (*outCascade) = _e133;
            let _e134 = p;
            let _e139 = vec2<i32>(((_e134.xy * 128f) + vec2(128f)));
            let _e140 = c;
            xy = vec3<i32>(_e139.x, _e139.y, _e140);
            let _e145 = p[2u];
            let _e146 = c;
            let _e147 = c;
            z = (_e145 - ((1.5f + (f32((_e146 * _e147)) * 2f)) / 8192f));
            let _e154 = xy;
            let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
            let _e162 = z;
            world = select(1f, 0.88f, (_e160.x < _e162));
            let _e165 = xy;
            let _e166 = (_e165 + vec3<i32>(256i, 0i, 0i));
            let _e172 = textureLoad(shadowMap, vec2<i32>(_e166.x, _e166.y), i32(_e166.z), 0i);
            let _e174 = z;
            model = select(1f, 0.48f, (_e172.x < _e174));
            let _e177 = world;
            let _e178 = model;
            return (_e177 * _e178);
        } else {
            break;
        }
        continuing {
            let _e180 = c;
            c = (_e180 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e97 = (*rgb);
    let _e98 = shadowData_1;
    param_5 = _e98.xyz;
    let _e101 = shadowData_1[3u];
    param_6 = _e101;
    let _e102 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e103 = param_7;
    ignoredCascade = _e103;
    return (_e97 * _e102);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;

    if override_type_3_ {
        let _e94 = (*rgb_1);
        param_8 = _e94;
        let _e95 = frag_tex_coord0_1;
        param_9 = _e95;
        let _e96 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e96;
    }
    let _e97 = (*rgb_1);
    return _e97;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e94 = (*rgb_2);
    let _e97 = unnamed.worldLightParams[0u];
    boosted = (_e94 * _e97);
    let _e100 = boosted[0u];
    let _e102 = boosted[1u];
    let _e104 = boosted[2u];
    peak = max(_e100, max(_e102, _e104));
    let _e107 = peak;
    if (_e107 > 1f) {
        let _e109 = peak;
        let _e110 = boosted;
        boosted = (_e110 / vec3(_e109));
    }
    let _e113 = boosted;
    return _e113;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e95 = (*c_1);
    (*c_1) = max(_e95, vec3<f32>(0f, 0f, 0f));
    let _e97 = (*c_1);
    cutoff = (_e97 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e99 = (*c_1);
    lo = (_e99 / vec3(12.92f));
    let _e102 = (*c_1);
    hi = pow(((_e102 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e107 = hi;
    let _e108 = lo;
    let _e109 = cutoff;
    return mix(_e107, _e108, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e109));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_10: vec3<f32>;
    var param_11: vec3<f32>;

    let _e97 = (*role);
    let _e99 = (*role);
    let _e104 = unnamed.packed_indices[(_e97 / 4u)][(_e99 % 4u)];
    let _e107 = (*role);
    let _e109 = (*role);
    let _e114 = unnamed.packed_indices[(_e107 / 4u)][(_e109 % 4u)];
    let _e119 = (*uv);
    let _e120 = textureSample(wired_bindless_images[(_e104 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    c_2 = _e120;
    let _e121 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e121))) == 0i) {
        let _e126 = c_2;
        param_10 = _e126.xyz;
        let _e128 = sRGBToLinear_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e128.x;
        c_2[1u] = _e128.y;
        c_2[2u] = _e128.z;
    }
    let _e135 = (*slot);
    if (lightmap_slot == (_e135 + 1i)) {
        let _e138 = c_2;
        param_11 = _e138.xyz;
        let _e140 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e140.x;
        c_2[1u] = _e140.y;
        c_2[2u] = _e140.z;
    }
    let _e147 = c_2;
    return _e147;
}

fn main_1() {
    var fog: vec4<f32>;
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

    let _e109 = unnamed.packed_indices[0i][3u];
    let _e115 = unnamed.packed_indices[0i][3u];
    let _e120 = fog_tex_coord_1;
    let _e121 = textureSample(wired_bindless_images[(_e109 & 4095u)], wired_bindless_samplers[((_e115 >> bitcast<u32>(12i)) & 255u)], _e120);
    fog = _e121;
    param_12 = 0u;
    let _e122 = frag_tex_coord0_1;
    param_13 = _e122;
    param_14 = 0i;
    let _e123 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e123;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e128 = sampledColor0_;
    let _e129 = frag_color;
    color0_ = (_e128 * _e129);
    let _e131 = color0_;
    base = _e131;
    let _e132 = color0_;
    base = _e132;
    let _e133 = base;
    param_15 = _e133.xyz;
    let _e135 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e135.x;
    base[1u] = _e135.y;
    base[2u] = _e135.z;
    if override_type_3_1 {
        let _e144 = unnamed.worldLightParams[1u];
        wetness = clamp(_e144, 0f, 1f);
        let _e148 = unnamed.worldLightParams[2u];
        frost = clamp(_e148, 0f, 1f);
        let _e150 = base;
        luminance = dot(_e150.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e153 = wetness;
        let _e155 = base;
        let _e157 = (_e155.xyz * mix(1f, 0.82f, _e153));
        base[0u] = _e157.x;
        base[1u] = _e157.y;
        base[2u] = _e157.z;
        let _e164 = base;
        let _e166 = luminance;
        let _e168 = luminance;
        let _e170 = luminance;
        let _e172 = frost;
        let _e175 = mix(_e164.xyz, vec3<f32>((_e166 * 0.88f), (_e168 * 0.94f), _e170), vec3((_e172 * 0.55f)));
        base[0u] = _e175.x;
        base[1u] = _e175.y;
        base[2u] = _e175.z;
    }
    let _e184 = unnamed.materialFactors[0u];
    if (_e184 >= 0f) {
        let _e187 = unnamed.materialBaseColor;
        let _e188 = base;
        base = (_e188 * _e187);
    }
    let _e190 = color0_;
    let _e193 = unnamed.emissionRadiance;
    let _e196 = base;
    let _e198 = (_e196.xyz + (_e190.xyz * _e193.xyz));
    base[0u] = _e198.x;
    base[1u] = _e198.y;
    base[2u] = _e198.z;
    let _e205 = wired_advanced_fog_enabled_u0028_();
    if _e205 {
        let _e206 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e206;
        if override_type_3_2 {
            let _e207 = fogAmount;
            let _e209 = base;
            let _e211 = (_e209.xyz * (1f - _e207));
            base[0u] = _e211.x;
            base[1u] = _e211.y;
            base[2u] = _e211.z;
        } else {
            if override_type_3_3 {
                let _e218 = fogAmount;
                let _e220 = base;
                base = (_e220 * (1f - _e218));
            } else {
                if override_type_3_4 {
                    let _e222 = fogAmount;
                    let _e225 = base[3u];
                    base[3u] = (_e225 * (1f - _e222));
                } else {
                    let _e228 = base;
                    let _e231 = unnamed.advancedFogColorDensity;
                    let _e233 = fogAmount;
                    let _e235 = mix(_e228.xyz, _e231.xyz, vec3(_e233));
                    base[0u] = _e235.x;
                    base[1u] = _e235.y;
                    base[2u] = _e235.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e242 = base;
            let _e245 = fog[3u];
            let _e247 = (_e242.xyz * (1f - _e245));
            base[0u] = _e247.x;
            base[1u] = _e247.y;
            base[2u] = _e247.z;
        } else {
            if override_type_3_6 {
                let _e254 = base;
                let _e256 = fog[3u];
                base = (_e254 * (1f - _e256));
            } else {
                if override_type_3_7 {
                    let _e260 = base[3u];
                    let _e262 = fog[3u];
                    base[3u] = (_e260 * (1f - _e262));
                } else {
                    let _e266 = base;
                    let _e267 = fog;
                    let _e269 = unnamed.fogColor;
                    let _e272 = fog[3u];
                    base = mix(_e266, (_e267 * _e269), vec4(_e272));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e276 = base[3u];
        if (_e276 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e278 = base;
            let _e280 = base;
            if (dot(_e278.xyz, _e280.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e284 = base;
    out_color = _e284;
    param_16 = 1f;
    let _e285 = base;
    param_17 = _e285;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
