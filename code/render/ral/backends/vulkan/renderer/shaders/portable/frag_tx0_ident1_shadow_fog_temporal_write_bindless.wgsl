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
    var phi_100_: bool;

    let _e93 = (*value);
    let _e94 = (*value);
    let _e96 = all((_e93 == _e94));
    phi_100_ = _e96;
    if _e96 {
        let _e97 = (*value);
        phi_100_ = all((abs(_e97) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e102 = phi_100_;
    return _e102;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e93 = (*value_1);
    let _e94 = (*value_1);
    let _e96 = all((_e93 == _e94));
    phi_85_ = _e96;
    if _e96 {
        let _e97 = (*value_1);
        phi_85_ = all((abs(_e97) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e102 = phi_85_;
    return _e102;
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
    let _e104 = temporalOutcome_1;
    let _e105 = (_e104 != 1u);
    phi_124_ = _e105;
    if !(_e105) {
        let _e107 = temporalCurrentClip_1;
        param = _e107;
        let _e108 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e108);
    }
    let _e111 = phi_124_;
    phi_133_ = _e111;
    if !(_e111) {
        let _e113 = temporalPreviousClip_1;
        param_1 = _e113;
        let _e114 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e114);
    }
    let _e117 = phi_133_;
    phi_143_ = _e117;
    if !(_e117) {
        let _e120 = temporalCurrentClip_1[3u];
        phi_143_ = (_e120 <= 0.000001f);
    }
    let _e123 = phi_143_;
    phi_150_ = _e123;
    if !(_e123) {
        let _e126 = temporalPreviousClip_1[3u];
        phi_150_ = (_e126 <= 0.000001f);
    }
    let _e129 = phi_150_;
    if _e129 {
        return;
    }
    let _e130 = temporalCurrentClip_1;
    let _e133 = temporalCurrentClip_1[3u];
    currentNdc = (_e130.xy / vec2(_e133));
    let _e136 = temporalPreviousClip_1;
    let _e139 = temporalPreviousClip_1[3u];
    previousNdc = (_e136.xy / vec2(_e139));
    let _e142 = currentNdc;
    param_2 = _e142;
    let _e143 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e144 = !(_e143);
    phi_179_ = _e144;
    if !(_e144) {
        let _e146 = previousNdc;
        param_3 = _e146;
        let _e147 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e147);
    }
    let _e150 = phi_179_;
    if _e150 {
        return;
    }
    let _e151 = currentNdc;
    currentUv = ((_e151 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e154 = previousNdc;
    previousUv = ((_e154 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e157 = currentUv;
    let _e158 = previousUv;
    velocity = (_e157 - _e158);
    let _e160 = velocity;
    param_4 = _e160;
    let _e161 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e161) {
        return;
    }
    let _e163 = velocity;
    out_temporal_velocity = _e163;
    let _e164 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e164, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e95 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e95 + 0.5f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e102 = fogType;
    let _e105 = fogType;
    return (((_e100 > 0.5f) && (_e102 >= 1i)) && (_e105 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e95 = wired_advanced_fog_enabled_u0028_();
    if !(_e95) {
        return 0f;
    }
    let _e98 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e98, 0.000001f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e103 + 0.5f));
    let _e106 = fogType_1;
    if (_e106 == 1i) {
        let _e110 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e110 <= 0f) {
            return 0f;
        }
        let _e112 = viewDepth;
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e112 / _e115), 0f, 1f);
    }
    let _e120 = unnamed.advancedFogColorDensity[3u];
    let _e122 = viewDepth;
    opticalDepth = (max(_e120, 0f) * _e122);
    let _e124 = fogType_1;
    if (_e124 == 2i) {
        let _e126 = opticalDepth;
        return clamp((1f - exp(-(_e126))), 0f, 1f);
    }
    let _e131 = opticalDepth;
    let _e132 = opticalDepth;
    return clamp((1f - exp(-((_e131 * _e132)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e99 = (*receiver);
    let _e100 = (*bias);
    z = (_e99 - _e100);
    let _e102 = (*worldDepth);
    let _e103 = z;
    world = select(1f, 0.88f, (_e102 < _e103));
    let _e106 = (*modelDepth);
    let _e107 = z;
    let _e108 = (_e106 >= _e107);
    phi_461_ = _e108;
    if !(_e108) {
        let _e110 = (*worldDepth);
        let _e111 = (*modelDepth);
        let _e113 = (*worldDepth);
        let _e114 = z;
        phi_461_ = ((_e110 > _e111) && (_e113 < _e114));
    }
    let _e118 = phi_461_;
    if _e118 {
        let _e119 = world;
        return _e119;
    }
    let _e120 = (*receiver);
    let _e121 = (*modelDepth);
    gap = ((_e120 - _e121) * 8192f);
    let _e124 = world;
    let _e125 = gap;
    return (_e124 * (0.48f + (0.52f * smoothstep(80f, 112f, _e125))));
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
        let _e104 = c;
        if (_e104 < 3i) {
            let _e106 = c;
            let _e109 = unnamed.cascadeMVP[_e106];
            let _e110 = (*worldPos);
            p = (_e109 * vec4<f32>(_e110.x, _e110.y, _e110.z, 1f)).xyz;
            let _e118 = p[0u];
            let _e121 = p[1u];
            let _e124 = (max(abs(_e118), abs(_e121)) >= 0.99f);
            phi_520_ = _e124;
            if !(_e124) {
                let _e127 = p[2u];
                phi_520_ = (_e127 <= 0f);
            }
            let _e130 = phi_520_;
            phi_527_ = _e130;
            if !(_e130) {
                let _e133 = p[2u];
                phi_527_ = (_e133 >= 1f);
            }
            let _e136 = phi_527_;
            if _e136 {
                continue;
            }
            let _e137 = c;
            (*outCascade) = _e137;
            let _e138 = p;
            let _e143 = vec2<i32>(((_e138.xy * 128f) + vec2(128f)));
            let _e144 = c;
            xy = vec3<i32>(_e143.x, _e143.y, _e144);
            let _e148 = xy;
            let _e154 = textureLoad(shadowMap, vec2<i32>(_e148.x, _e148.y), i32(_e148.z), 0i);
            world_1 = _e154.x;
            let _e156 = xy;
            let _e157 = (_e156 + vec3<i32>(256i, 0i, 0i));
            let _e163 = textureLoad(shadowMap, vec2<i32>(_e157.x, _e157.y), i32(_e157.z), 0i);
            model = _e163.x;
            let _e165 = c;
            let _e166 = c;
            let _e172 = world_1;
            param_5 = _e172;
            let _e173 = model;
            param_6 = _e173;
            let _e175 = p[2u];
            param_7 = _e175;
            param_8 = ((1.5f + (f32((_e165 * _e166)) * 2f)) / 8192f);
            let _e176 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e176;
        } else {
            break;
        }
        continuing {
            let _e177 = c;
            c = (_e177 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e98 = (*rgb);
    let _e99 = shadowData_1;
    param_9 = _e99.xyz;
    let _e102 = shadowData_1[3u];
    param_10 = _e102;
    let _e103 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e104 = param_11;
    ignoredCascade = _e104;
    return (_e98 * _e103);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;

    if override_type_3_ {
        let _e95 = (*rgb_1);
        param_12 = _e95;
        let _e96 = frag_tex_coord0_1;
        param_13 = _e96;
        let _e97 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e97;
    }
    let _e98 = (*rgb_1);
    return _e98;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e95 = (*rgb_2);
    let _e98 = unnamed.worldLightParams[0u];
    boosted = (_e95 * _e98);
    let _e101 = boosted[0u];
    let _e103 = boosted[1u];
    let _e105 = boosted[2u];
    peak = max(_e101, max(_e103, _e105));
    let _e108 = peak;
    if (_e108 > 1f) {
        let _e110 = peak;
        let _e111 = boosted;
        boosted = (_e111 / vec3(_e110));
    }
    let _e114 = boosted;
    return _e114;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e96 = (*c_1);
    (*c_1) = max(_e96, vec3<f32>(0f, 0f, 0f));
    let _e98 = (*c_1);
    cutoff = (_e98 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e100 = (*c_1);
    lo = (_e100 / vec3(12.92f));
    let _e103 = (*c_1);
    hi = pow(((_e103 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e108 = hi;
    let _e109 = lo;
    let _e110 = cutoff;
    return mix(_e108, _e109, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e110));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;

    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e108 = (*role);
    let _e110 = (*role);
    let _e115 = unnamed.packed_indices[(_e108 / 4u)][(_e110 % 4u)];
    let _e120 = (*uv);
    let _e121 = textureSample(wired_bindless_images[(_e105 & 4095u)], wired_bindless_samplers[((_e115 >> bitcast<u32>(12i)) & 255u)], _e120);
    c_2 = _e121;
    let _e122 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e122))) == 0i) {
        let _e127 = c_2;
        param_14 = _e127.xyz;
        let _e129 = sRGBToLinear_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e129.x;
        c_2[1u] = _e129.y;
        c_2[2u] = _e129.z;
    }
    let _e136 = (*slot);
    if (lightmap_slot == (_e136 + 1i)) {
        let _e139 = c_2;
        param_15 = _e139.xyz;
        let _e141 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_15));
        c_2[0u] = _e141.x;
        c_2[1u] = _e141.y;
        c_2[2u] = _e141.z;
    }
    let _e148 = c_2;
    return _e148;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_19: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_20: f32;
    var param_21: vec4<f32>;

    let _e109 = unnamed.packed_indices[0i][3u];
    let _e115 = unnamed.packed_indices[0i][3u];
    let _e120 = fog_tex_coord_1;
    let _e121 = textureSample(wired_bindless_images[(_e109 & 4095u)], wired_bindless_samplers[((_e115 >> bitcast<u32>(12i)) & 255u)], _e120);
    fog = _e121;
    param_16 = 0u;
    let _e122 = frag_tex_coord0_1;
    param_17 = _e122;
    param_18 = 0i;
    let _e123 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e123;
    let _e124 = sampledColor0_;
    color0_ = _e124;
    let _e125 = color0_;
    base = _e125;
    let _e126 = color0_;
    base = _e126;
    let _e127 = base;
    param_19 = _e127.xyz;
    let _e129 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e129.x;
    base[1u] = _e129.y;
    base[2u] = _e129.z;
    if override_type_3_1 {
        let _e138 = unnamed.worldLightParams[1u];
        wetness = clamp(_e138, 0f, 1f);
        let _e142 = unnamed.worldLightParams[2u];
        frost = clamp(_e142, 0f, 1f);
        let _e144 = base;
        luminance = dot(_e144.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e147 = wetness;
        let _e149 = base;
        let _e151 = (_e149.xyz * mix(1f, 0.82f, _e147));
        base[0u] = _e151.x;
        base[1u] = _e151.y;
        base[2u] = _e151.z;
        let _e158 = base;
        let _e160 = luminance;
        let _e162 = luminance;
        let _e164 = luminance;
        let _e166 = frost;
        let _e169 = mix(_e158.xyz, vec3<f32>((_e160 * 0.88f), (_e162 * 0.94f), _e164), vec3((_e166 * 0.55f)));
        base[0u] = _e169.x;
        base[1u] = _e169.y;
        base[2u] = _e169.z;
    }
    let _e178 = unnamed.materialFactors[0u];
    if (_e178 >= 0f) {
        let _e181 = unnamed.materialBaseColor;
        let _e182 = base;
        base = (_e182 * _e181);
    }
    let _e184 = color0_;
    let _e187 = unnamed.emissionRadiance;
    let _e190 = base;
    let _e192 = (_e190.xyz + (_e184.xyz * _e187.xyz));
    base[0u] = _e192.x;
    base[1u] = _e192.y;
    base[2u] = _e192.z;
    let _e199 = wired_advanced_fog_enabled_u0028_();
    if _e199 {
        let _e200 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e200;
        if override_type_3_2 {
            let _e201 = fogAmount;
            let _e203 = base;
            let _e205 = (_e203.xyz * (1f - _e201));
            base[0u] = _e205.x;
            base[1u] = _e205.y;
            base[2u] = _e205.z;
        } else {
            if override_type_3_3 {
                let _e212 = fogAmount;
                let _e214 = base;
                base = (_e214 * (1f - _e212));
            } else {
                if override_type_3_4 {
                    let _e216 = fogAmount;
                    let _e219 = base[3u];
                    base[3u] = (_e219 * (1f - _e216));
                } else {
                    let _e222 = base;
                    let _e225 = unnamed.advancedFogColorDensity;
                    let _e227 = fogAmount;
                    let _e229 = mix(_e222.xyz, _e225.xyz, vec3(_e227));
                    base[0u] = _e229.x;
                    base[1u] = _e229.y;
                    base[2u] = _e229.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e236 = base;
            let _e239 = fog[3u];
            let _e241 = (_e236.xyz * (1f - _e239));
            base[0u] = _e241.x;
            base[1u] = _e241.y;
            base[2u] = _e241.z;
        } else {
            if override_type_3_6 {
                let _e248 = base;
                let _e250 = fog[3u];
                base = (_e248 * (1f - _e250));
            } else {
                if override_type_3_7 {
                    let _e254 = base[3u];
                    let _e256 = fog[3u];
                    base[3u] = (_e254 * (1f - _e256));
                } else {
                    let _e260 = base;
                    let _e261 = fog;
                    let _e263 = unnamed.fogColor;
                    let _e266 = fog[3u];
                    base = mix(_e260, (_e261 * _e263), vec4(_e266));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e270 = base[3u];
        if (_e270 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e272 = base;
            let _e274 = base;
            if (dot(_e272.xyz, _e274.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e278 = base;
    out_color = _e278;
    param_20 = 1f;
    let _e279 = base;
    param_21 = _e279;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_20), (&param_21));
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
