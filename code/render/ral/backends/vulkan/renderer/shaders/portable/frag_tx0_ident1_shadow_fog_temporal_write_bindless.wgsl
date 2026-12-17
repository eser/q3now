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

    let _e90 = (*value);
    let _e91 = (*value);
    let _e93 = all((_e90 == _e91));
    phi_93_ = _e93;
    if _e93 {
        let _e94 = (*value);
        phi_93_ = all((abs(_e94) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e99 = phi_93_;
    return _e99;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e90 = (*value_1);
    let _e91 = (*value_1);
    let _e93 = all((_e90 == _e91));
    phi_78_ = _e93;
    if _e93 {
        let _e94 = (*value_1);
        phi_78_ = all((abs(_e94) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e99 = phi_78_;
    return _e99;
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
    let _e101 = temporalOutcome_1;
    let _e102 = (_e101 != 1u);
    phi_117_ = _e102;
    if !(_e102) {
        let _e104 = temporalCurrentClip_1;
        param = _e104;
        let _e105 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e105);
    }
    let _e108 = phi_117_;
    phi_126_ = _e108;
    if !(_e108) {
        let _e110 = temporalPreviousClip_1;
        param_1 = _e110;
        let _e111 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e111);
    }
    let _e114 = phi_126_;
    phi_136_ = _e114;
    if !(_e114) {
        let _e117 = temporalCurrentClip_1[3u];
        phi_136_ = (_e117 <= 0.000001f);
    }
    let _e120 = phi_136_;
    phi_143_ = _e120;
    if !(_e120) {
        let _e123 = temporalPreviousClip_1[3u];
        phi_143_ = (_e123 <= 0.000001f);
    }
    let _e126 = phi_143_;
    if _e126 {
        return;
    }
    let _e127 = temporalCurrentClip_1;
    let _e130 = temporalCurrentClip_1[3u];
    currentNdc = (_e127.xy / vec2(_e130));
    let _e133 = temporalPreviousClip_1;
    let _e136 = temporalPreviousClip_1[3u];
    previousNdc = (_e133.xy / vec2(_e136));
    let _e139 = currentNdc;
    param_2 = _e139;
    let _e140 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e141 = !(_e140);
    phi_172_ = _e141;
    if !(_e141) {
        let _e143 = previousNdc;
        param_3 = _e143;
        let _e144 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e144);
    }
    let _e147 = phi_172_;
    if _e147 {
        return;
    }
    let _e148 = currentNdc;
    currentUv = ((_e148 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e151 = previousNdc;
    previousUv = ((_e151 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e154 = currentUv;
    let _e155 = previousUv;
    velocity = (_e154 - _e155);
    let _e157 = velocity;
    param_4 = _e157;
    let _e158 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e158) {
        return;
    }
    let _e160 = velocity;
    out_temporal_velocity = _e160;
    let _e161 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e161, 0f, 1f), 0f, 0f, 1f);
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
        let _e98 = c;
        if (_e98 < 3i) {
            let _e100 = c;
            let _e103 = unnamed.cascadeMVP[_e100];
            let _e104 = (*worldPos);
            p = (_e103 * vec4<f32>(_e104.x, _e104.y, _e104.z, 1f)).xyz;
            let _e112 = p[0u];
            let _e115 = p[1u];
            let _e118 = (max(abs(_e112), abs(_e115)) >= 0.99f);
            phi_467_ = _e118;
            if !(_e118) {
                let _e121 = p[2u];
                phi_467_ = (_e121 <= 0f);
            }
            let _e124 = phi_467_;
            phi_474_ = _e124;
            if !(_e124) {
                let _e127 = p[2u];
                phi_474_ = (_e127 >= 1f);
            }
            let _e130 = phi_474_;
            if _e130 {
                continue;
            }
            let _e131 = c;
            (*outCascade) = _e131;
            let _e132 = p;
            let _e137 = vec2<i32>(((_e132.xy * 128f) + vec2(128f)));
            let _e138 = c;
            xy = vec3<i32>(_e137.x, _e137.y, _e138);
            let _e143 = p[2u];
            let _e144 = c;
            let _e145 = c;
            z = (_e143 - ((1.5f + (f32((_e144 * _e145)) * 2f)) / 8192f));
            let _e152 = xy;
            let _e158 = textureLoad(shadowMap, vec2<i32>(_e152.x, _e152.y), i32(_e152.z), 0i);
            let _e160 = z;
            world = select(1f, 0.88f, (_e158.x < _e160));
            let _e163 = xy;
            let _e164 = (_e163 + vec3<i32>(256i, 0i, 0i));
            let _e170 = textureLoad(shadowMap, vec2<i32>(_e164.x, _e164.y), i32(_e164.z), 0i);
            let _e172 = z;
            model = select(1f, 0.48f, (_e170.x < _e172));
            let _e175 = world;
            let _e176 = model;
            return (_e175 * _e176);
        } else {
            break;
        }
        continuing {
            let _e178 = c;
            c = (_e178 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e95 = (*rgb);
    let _e96 = shadowData_1;
    param_5 = _e96.xyz;
    let _e99 = shadowData_1[3u];
    param_6 = _e99;
    let _e100 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e101 = param_7;
    ignoredCascade = _e101;
    return (_e95 * _e100);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;

    if override_type_3_ {
        let _e92 = (*rgb_1);
        param_8 = _e92;
        let _e93 = frag_tex_coord0_1;
        param_9 = _e93;
        let _e94 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e94;
    }
    let _e95 = (*rgb_1);
    return _e95;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e92 = (*rgb_2);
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
    var param_10: vec3<f32>;
    var param_11: vec3<f32>;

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
        param_10 = _e124.xyz;
        let _e126 = sRGBToLinear_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e126.x;
        c_2[1u] = _e126.y;
        c_2[2u] = _e126.z;
    }
    let _e133 = (*slot);
    if (lightmap_slot == (_e133 + 1i)) {
        let _e136 = c_2;
        param_11 = _e136.xyz;
        let _e138 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e138.x;
        c_2[1u] = _e138.y;
        c_2[2u] = _e138.z;
    }
    let _e145 = c_2;
    return _e145;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_15: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_16: f32;
    var param_17: vec4<f32>;

    let _e106 = unnamed.packed_indices[0i][3u];
    let _e112 = unnamed.packed_indices[0i][3u];
    let _e117 = fog_tex_coord_1;
    let _e118 = textureSample(wired_bindless_images[(_e106 & 4095u)], wired_bindless_samplers[((_e112 >> bitcast<u32>(12i)) & 255u)], _e117);
    fog = _e118;
    param_12 = 0u;
    let _e119 = frag_tex_coord0_1;
    param_13 = _e119;
    param_14 = 0i;
    let _e120 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e120;
    let _e121 = sampledColor0_;
    color0_ = _e121;
    let _e122 = color0_;
    base = _e122;
    let _e123 = color0_;
    base = _e123;
    let _e124 = base;
    param_15 = _e124.xyz;
    let _e126 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e126.x;
    base[1u] = _e126.y;
    base[2u] = _e126.z;
    if override_type_3_1 {
        let _e135 = unnamed.worldLightParams[1u];
        wetness = clamp(_e135, 0f, 1f);
        let _e139 = unnamed.worldLightParams[2u];
        frost = clamp(_e139, 0f, 1f);
        let _e141 = base;
        luminance = dot(_e141.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e144 = wetness;
        let _e146 = base;
        let _e148 = (_e146.xyz * mix(1f, 0.82f, _e144));
        base[0u] = _e148.x;
        base[1u] = _e148.y;
        base[2u] = _e148.z;
        let _e155 = base;
        let _e157 = luminance;
        let _e159 = luminance;
        let _e161 = luminance;
        let _e163 = frost;
        let _e166 = mix(_e155.xyz, vec3<f32>((_e157 * 0.88f), (_e159 * 0.94f), _e161), vec3((_e163 * 0.55f)));
        base[0u] = _e166.x;
        base[1u] = _e166.y;
        base[2u] = _e166.z;
    }
    let _e175 = unnamed.materialFactors[0u];
    if (_e175 >= 0f) {
        let _e178 = unnamed.materialBaseColor;
        let _e179 = base;
        base = (_e179 * _e178);
    }
    let _e181 = color0_;
    let _e184 = unnamed.emissionRadiance;
    let _e187 = base;
    let _e189 = (_e187.xyz + (_e181.xyz * _e184.xyz));
    base[0u] = _e189.x;
    base[1u] = _e189.y;
    base[2u] = _e189.z;
    let _e196 = wired_advanced_fog_enabled_u0028_();
    if _e196 {
        let _e197 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e197;
        if override_type_3_2 {
            let _e198 = fogAmount;
            let _e200 = base;
            let _e202 = (_e200.xyz * (1f - _e198));
            base[0u] = _e202.x;
            base[1u] = _e202.y;
            base[2u] = _e202.z;
        } else {
            if override_type_3_3 {
                let _e209 = fogAmount;
                let _e211 = base;
                base = (_e211 * (1f - _e209));
            } else {
                if override_type_3_4 {
                    let _e213 = fogAmount;
                    let _e216 = base[3u];
                    base[3u] = (_e216 * (1f - _e213));
                } else {
                    let _e219 = base;
                    let _e222 = unnamed.advancedFogColorDensity;
                    let _e224 = fogAmount;
                    let _e226 = mix(_e219.xyz, _e222.xyz, vec3(_e224));
                    base[0u] = _e226.x;
                    base[1u] = _e226.y;
                    base[2u] = _e226.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e233 = base;
            let _e236 = fog[3u];
            let _e238 = (_e233.xyz * (1f - _e236));
            base[0u] = _e238.x;
            base[1u] = _e238.y;
            base[2u] = _e238.z;
        } else {
            if override_type_3_6 {
                let _e245 = base;
                let _e247 = fog[3u];
                base = (_e245 * (1f - _e247));
            } else {
                if override_type_3_7 {
                    let _e251 = base[3u];
                    let _e253 = fog[3u];
                    base[3u] = (_e251 * (1f - _e253));
                } else {
                    let _e257 = base;
                    let _e258 = fog;
                    let _e260 = unnamed.fogColor;
                    let _e263 = fog[3u];
                    base = mix(_e257, (_e258 * _e260), vec4(_e263));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e267 = base[3u];
        if (_e267 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e269 = base;
            let _e271 = base;
            if (dot(_e269.xyz, _e271.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e275 = base;
    out_color = _e275;
    param_16 = 1f;
    let _e276 = base;
    param_17 = _e276;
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
