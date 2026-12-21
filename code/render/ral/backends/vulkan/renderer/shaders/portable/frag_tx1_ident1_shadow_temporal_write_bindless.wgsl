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
override override_type_3_1: bool = (lightmap_slot == 2i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_5: bool = (discard_mode == 1i);
override override_type_3_6: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e89 = (*value);
    let _e90 = (*value);
    let _e92 = all((_e89 == _e90));
    phi_100_ = _e92;
    if _e92 {
        let _e93 = (*value);
        phi_100_ = all((abs(_e93) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e98 = phi_100_;
    return _e98;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e89 = (*value_1);
    let _e90 = (*value_1);
    let _e92 = all((_e89 == _e90));
    phi_85_ = _e92;
    if _e92 {
        let _e93 = (*value_1);
        phi_85_ = all((abs(_e93) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e98 = phi_85_;
    return _e98;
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
    let _e100 = temporalOutcome_1;
    let _e101 = (_e100 != 1u);
    phi_124_ = _e101;
    if !(_e101) {
        let _e103 = temporalCurrentClip_1;
        param = _e103;
        let _e104 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e104);
    }
    let _e107 = phi_124_;
    phi_133_ = _e107;
    if !(_e107) {
        let _e109 = temporalPreviousClip_1;
        param_1 = _e109;
        let _e110 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e110);
    }
    let _e113 = phi_133_;
    phi_143_ = _e113;
    if !(_e113) {
        let _e116 = temporalCurrentClip_1[3u];
        phi_143_ = (_e116 <= 0.000001f);
    }
    let _e119 = phi_143_;
    phi_150_ = _e119;
    if !(_e119) {
        let _e122 = temporalPreviousClip_1[3u];
        phi_150_ = (_e122 <= 0.000001f);
    }
    let _e125 = phi_150_;
    if _e125 {
        return;
    }
    let _e126 = temporalCurrentClip_1;
    let _e129 = temporalCurrentClip_1[3u];
    currentNdc = (_e126.xy / vec2(_e129));
    let _e132 = temporalPreviousClip_1;
    let _e135 = temporalPreviousClip_1[3u];
    previousNdc = (_e132.xy / vec2(_e135));
    let _e138 = currentNdc;
    param_2 = _e138;
    let _e139 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e140 = !(_e139);
    phi_179_ = _e140;
    if !(_e140) {
        let _e142 = previousNdc;
        param_3 = _e142;
        let _e143 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e143);
    }
    let _e146 = phi_179_;
    if _e146 {
        return;
    }
    let _e147 = currentNdc;
    currentUv = ((_e147 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e150 = previousNdc;
    previousUv = ((_e150 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e153 = currentUv;
    let _e154 = previousUv;
    velocity = (_e153 - _e154);
    let _e156 = velocity;
    param_4 = _e156;
    let _e157 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e157) {
        return;
    }
    let _e159 = velocity;
    out_temporal_velocity = _e159;
    let _e160 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e160, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e91 + 0.5f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e98 = fogType;
    let _e101 = fogType;
    return (((_e96 > 0.5f) && (_e98 >= 1i)) && (_e101 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e91 = wired_advanced_fog_enabled_u0028_();
    if !(_e91) {
        return 0f;
    }
    let _e94 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e94, 0.000001f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e99 + 0.5f));
    let _e102 = fogType_1;
    if (_e102 == 1i) {
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e106 <= 0f) {
            return 0f;
        }
        let _e108 = viewDepth;
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e108 / _e111), 0f, 1f);
    }
    let _e116 = unnamed.advancedFogColorDensity[3u];
    let _e118 = viewDepth;
    opticalDepth = (max(_e116, 0f) * _e118);
    let _e120 = fogType_1;
    if (_e120 == 2i) {
        let _e122 = opticalDepth;
        return clamp((1f - exp(-(_e122))), 0f, 1f);
    }
    let _e127 = opticalDepth;
    let _e128 = opticalDepth;
    return clamp((1f - exp(-((_e127 * _e128)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e95 = (*receiver);
    let _e96 = (*bias);
    z = (_e95 - _e96);
    let _e98 = (*worldDepth);
    let _e99 = z;
    world = select(1f, 0.88f, (_e98 < _e99));
    let _e102 = (*modelDepth);
    let _e103 = z;
    let _e104 = (_e102 >= _e103);
    phi_461_ = _e104;
    if !(_e104) {
        let _e106 = (*worldDepth);
        let _e107 = (*modelDepth);
        let _e109 = (*worldDepth);
        let _e110 = z;
        phi_461_ = ((_e106 > _e107) && (_e109 < _e110));
    }
    let _e114 = phi_461_;
    if _e114 {
        let _e115 = world;
        return _e115;
    }
    let _e116 = (*receiver);
    let _e117 = (*modelDepth);
    gap = ((_e116 - _e117) * 8192f);
    let _e120 = world;
    let _e121 = gap;
    return (_e120 * (0.48f + (0.52f * smoothstep(80f, 112f, _e121))));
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
        let _e100 = c;
        if (_e100 < 3i) {
            let _e102 = c;
            let _e105 = unnamed.cascadeMVP[_e102];
            let _e106 = (*worldPos);
            p = (_e105 * vec4<f32>(_e106.x, _e106.y, _e106.z, 1f)).xyz;
            let _e114 = p[0u];
            let _e117 = p[1u];
            let _e120 = (max(abs(_e114), abs(_e117)) >= 0.99f);
            phi_520_ = _e120;
            if !(_e120) {
                let _e123 = p[2u];
                phi_520_ = (_e123 <= 0f);
            }
            let _e126 = phi_520_;
            phi_527_ = _e126;
            if !(_e126) {
                let _e129 = p[2u];
                phi_527_ = (_e129 >= 1f);
            }
            let _e132 = phi_527_;
            if _e132 {
                continue;
            }
            let _e133 = c;
            (*outCascade) = _e133;
            let _e134 = p;
            let _e139 = vec2<i32>(((_e134.xy * 128f) + vec2(128f)));
            let _e140 = c;
            xy = vec3<i32>(_e139.x, _e139.y, _e140);
            let _e144 = xy;
            let _e150 = textureLoad(shadowMap, vec2<i32>(_e144.x, _e144.y), i32(_e144.z), 0i);
            world_1 = _e150.x;
            let _e152 = xy;
            let _e153 = (_e152 + vec3<i32>(256i, 0i, 0i));
            let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
            model = _e159.x;
            let _e161 = c;
            let _e162 = c;
            let _e168 = world_1;
            param_5 = _e168;
            let _e169 = model;
            param_6 = _e169;
            let _e171 = p[2u];
            param_7 = _e171;
            param_8 = ((1.5f + (f32((_e161 * _e162)) * 2f)) / 8192f);
            let _e172 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e172;
        } else {
            break;
        }
        continuing {
            let _e173 = c;
            c = (_e173 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e94 = (*rgb);
    let _e95 = shadowData_1;
    param_9 = _e95.xyz;
    let _e98 = shadowData_1[3u];
    param_10 = _e98;
    let _e99 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e100 = param_11;
    ignoredCascade = _e100;
    return (_e94 * _e99);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;

    if override_type_3_ {
        let _e93 = (*rgb_1);
        param_12 = _e93;
        let _e94 = frag_tex_coord0_1;
        param_13 = _e94;
        let _e95 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e95;
    }
    if override_type_3_1 {
        let _e96 = (*rgb_1);
        param_14 = _e96;
        let _e97 = frag_tex_coord1_1;
        param_15 = _e97;
        let _e98 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_14), (&param_15));
        return _e98;
    }
    let _e99 = (*rgb_1);
    return _e99;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e91 = (*rgb_2);
    let _e94 = unnamed.worldLightParams[0u];
    boosted = (_e91 * _e94);
    let _e97 = boosted[0u];
    let _e99 = boosted[1u];
    let _e101 = boosted[2u];
    peak = max(_e97, max(_e99, _e101));
    let _e104 = peak;
    if (_e104 > 1f) {
        let _e106 = peak;
        let _e107 = boosted;
        boosted = (_e107 / vec3(_e106));
    }
    let _e110 = boosted;
    return _e110;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e92 = (*c_1);
    (*c_1) = max(_e92, vec3<f32>(0f, 0f, 0f));
    let _e94 = (*c_1);
    cutoff = (_e94 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e96 = (*c_1);
    lo = (_e96 / vec3(12.92f));
    let _e99 = (*c_1);
    hi = pow(((_e99 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e104 = hi;
    let _e105 = lo;
    let _e106 = cutoff;
    return mix(_e104, _e105, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e106));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_16: vec3<f32>;
    var param_17: vec3<f32>;

    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e104 = (*role);
    let _e106 = (*role);
    let _e111 = unnamed.packed_indices[(_e104 / 4u)][(_e106 % 4u)];
    let _e116 = (*uv);
    let _e117 = textureSample(wired_bindless_images[(_e101 & 4095u)], wired_bindless_samplers[((_e111 >> bitcast<u32>(12i)) & 255u)], _e116);
    c_2 = _e117;
    let _e118 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e118))) == 0i) {
        let _e123 = c_2;
        param_16 = _e123.xyz;
        let _e125 = sRGBToLinear_u0028_vf3_u003b((&param_16));
        c_2[0u] = _e125.x;
        c_2[1u] = _e125.y;
        c_2[2u] = _e125.z;
    }
    let _e132 = (*slot);
    if (lightmap_slot == (_e132 + 1i)) {
        let _e135 = c_2;
        param_17 = _e135.xyz;
        let _e137 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_17));
        c_2[0u] = _e137.x;
        c_2[1u] = _e137.y;
        c_2[2u] = _e137.z;
    }
    let _e144 = c_2;
    return _e144;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var sampledColor1_: vec4<f32>;
    var param_21: u32;
    var param_22: vec2<f32>;
    var param_23: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_24: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_25: f32;
    var param_26: vec4<f32>;

    param_18 = 0u;
    let _e108 = frag_tex_coord0_1;
    param_19 = _e108;
    param_20 = 0i;
    let _e109 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor0_ = _e109;
    param_21 = 1u;
    let _e110 = frag_tex_coord1_1;
    param_22 = _e110;
    param_23 = 1i;
    let _e111 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor1_ = _e111;
    let _e112 = sampledColor0_;
    color0_ = _e112;
    if override_type_3_2 {
        let _e113 = sampledColor1_;
        color1_ = _e113;
        let _e114 = color0_;
        let _e116 = color1_;
        let _e118 = (_e114.xyz + _e116.xyz);
        let _e120 = color0_[3u];
        let _e122 = color1_[3u];
        base = vec4<f32>(_e118.x, _e118.y, _e118.z, (_e120 * _e122));
    } else {
        if override_type_3_3 {
            let _e128 = sampledColor1_;
            color1_1 = _e128;
            let _e129 = color0_;
            let _e131 = color1_1;
            let _e133 = (_e129.xyz + _e131.xyz);
            let _e135 = color0_[3u];
            let _e137 = color1_1[3u];
            base = vec4<f32>(_e133.x, _e133.y, _e133.z, (_e135 * _e137));
        } else {
            let _e143 = sampledColor1_;
            color1_2 = _e143;
            let _e144 = color0_;
            let _e146 = color1_2;
            let _e148 = (_e144.xyz * _e146.xyz);
            base[0u] = _e148.x;
            base[1u] = _e148.y;
            base[2u] = _e148.z;
            let _e156 = color0_[3u];
            let _e158 = color1_2[3u];
            base[3u] = (_e156 * _e158);
        }
    }
    let _e161 = base;
    param_24 = _e161.xyz;
    let _e163 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_24));
    base[0u] = _e163.x;
    base[1u] = _e163.y;
    base[2u] = _e163.z;
    if override_type_3_4 {
        let _e172 = unnamed.worldLightParams[1u];
        wetness = clamp(_e172, 0f, 1f);
        let _e176 = unnamed.worldLightParams[2u];
        frost = clamp(_e176, 0f, 1f);
        let _e178 = base;
        luminance = dot(_e178.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e181 = wetness;
        let _e183 = base;
        let _e185 = (_e183.xyz * mix(1f, 0.82f, _e181));
        base[0u] = _e185.x;
        base[1u] = _e185.y;
        base[2u] = _e185.z;
        let _e192 = base;
        let _e194 = luminance;
        let _e196 = luminance;
        let _e198 = luminance;
        let _e200 = frost;
        let _e203 = mix(_e192.xyz, vec3<f32>((_e194 * 0.88f), (_e196 * 0.94f), _e198), vec3((_e200 * 0.55f)));
        base[0u] = _e203.x;
        base[1u] = _e203.y;
        base[2u] = _e203.z;
    }
    let _e212 = unnamed.materialFactors[0u];
    if (_e212 >= 0f) {
        let _e215 = unnamed.materialBaseColor;
        let _e216 = base;
        base = (_e216 * _e215);
    }
    let _e218 = color0_;
    let _e221 = unnamed.emissionRadiance;
    let _e224 = base;
    let _e226 = (_e224.xyz + (_e218.xyz * _e221.xyz));
    base[0u] = _e226.x;
    base[1u] = _e226.y;
    base[2u] = _e226.z;
    let _e233 = wired_advanced_fog_enabled_u0028_();
    if _e233 {
        let _e234 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e234;
        let _e235 = base;
        let _e238 = unnamed.advancedFogColorDensity;
        let _e240 = fogAmount;
        let _e242 = mix(_e235.xyz, _e238.xyz, vec3(_e240));
        base[0u] = _e242.x;
        base[1u] = _e242.y;
        base[2u] = _e242.z;
    }
    if override_type_3_5 {
        let _e250 = base[3u];
        if (_e250 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e252 = base;
            let _e254 = base;
            if (dot(_e252.xyz, _e254.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e258 = base;
    out_color = _e258;
    param_25 = 1f;
    let _e259 = base;
    param_26 = _e259;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_25), (&param_26));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
