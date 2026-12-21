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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_100_: bool;

    let _e94 = (*value);
    let _e95 = (*value);
    let _e97 = all((_e94 == _e95));
    phi_100_ = _e97;
    if _e97 {
        let _e98 = (*value);
        phi_100_ = all((abs(_e98) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e103 = phi_100_;
    return _e103;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_85_: bool;

    let _e94 = (*value_1);
    let _e95 = (*value_1);
    let _e97 = all((_e94 == _e95));
    phi_85_ = _e97;
    if _e97 {
        let _e98 = (*value_1);
        phi_85_ = all((abs(_e98) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e103 = phi_85_;
    return _e103;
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
    let _e105 = temporalOutcome_1;
    let _e106 = (_e105 != 1u);
    phi_124_ = _e106;
    if !(_e106) {
        let _e108 = temporalCurrentClip_1;
        param = _e108;
        let _e109 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_124_ = !(_e109);
    }
    let _e112 = phi_124_;
    phi_133_ = _e112;
    if !(_e112) {
        let _e114 = temporalPreviousClip_1;
        param_1 = _e114;
        let _e115 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_133_ = !(_e115);
    }
    let _e118 = phi_133_;
    phi_143_ = _e118;
    if !(_e118) {
        let _e121 = temporalCurrentClip_1[3u];
        phi_143_ = (_e121 <= 0.000001f);
    }
    let _e124 = phi_143_;
    phi_150_ = _e124;
    if !(_e124) {
        let _e127 = temporalPreviousClip_1[3u];
        phi_150_ = (_e127 <= 0.000001f);
    }
    let _e130 = phi_150_;
    if _e130 {
        return;
    }
    let _e131 = temporalCurrentClip_1;
    let _e134 = temporalCurrentClip_1[3u];
    currentNdc = (_e131.xy / vec2(_e134));
    let _e137 = temporalPreviousClip_1;
    let _e140 = temporalPreviousClip_1[3u];
    previousNdc = (_e137.xy / vec2(_e140));
    let _e143 = currentNdc;
    param_2 = _e143;
    let _e144 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e145 = !(_e144);
    phi_179_ = _e145;
    if !(_e145) {
        let _e147 = previousNdc;
        param_3 = _e147;
        let _e148 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_179_ = !(_e148);
    }
    let _e151 = phi_179_;
    if _e151 {
        return;
    }
    let _e152 = currentNdc;
    currentUv = ((_e152 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e155 = previousNdc;
    previousUv = ((_e155 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e158 = currentUv;
    let _e159 = previousUv;
    velocity = (_e158 - _e159);
    let _e161 = velocity;
    param_4 = _e161;
    let _e162 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e162) {
        return;
    }
    let _e164 = velocity;
    out_temporal_velocity = _e164;
    let _e165 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e165, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e96 + 0.5f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e103 = fogType;
    let _e106 = fogType;
    return (((_e101 > 0.5f) && (_e103 >= 1i)) && (_e106 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e96 = wired_advanced_fog_enabled_u0028_();
    if !(_e96) {
        return 0f;
    }
    let _e99 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e99, 0.000001f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e104 + 0.5f));
    let _e107 = fogType_1;
    if (_e107 == 1i) {
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e111 <= 0f) {
            return 0f;
        }
        let _e113 = viewDepth;
        let _e116 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e113 / _e116), 0f, 1f);
    }
    let _e121 = unnamed.advancedFogColorDensity[3u];
    let _e123 = viewDepth;
    opticalDepth = (max(_e121, 0f) * _e123);
    let _e125 = fogType_1;
    if (_e125 == 2i) {
        let _e127 = opticalDepth;
        return clamp((1f - exp(-(_e127))), 0f, 1f);
    }
    let _e132 = opticalDepth;
    let _e133 = opticalDepth;
    return clamp((1f - exp(-((_e132 * _e133)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_461_: bool;

    let _e100 = (*receiver);
    let _e101 = (*bias);
    z = (_e100 - _e101);
    let _e103 = (*worldDepth);
    let _e104 = z;
    world = select(1f, 0.88f, (_e103 < _e104));
    let _e107 = (*modelDepth);
    let _e108 = z;
    let _e109 = (_e107 >= _e108);
    phi_461_ = _e109;
    if !(_e109) {
        let _e111 = (*worldDepth);
        let _e112 = (*modelDepth);
        let _e114 = (*worldDepth);
        let _e115 = z;
        phi_461_ = ((_e111 > _e112) && (_e114 < _e115));
    }
    let _e119 = phi_461_;
    if _e119 {
        let _e120 = world;
        return _e120;
    }
    let _e121 = (*receiver);
    let _e122 = (*modelDepth);
    gap = ((_e121 - _e122) * 8192f);
    let _e125 = world;
    let _e126 = gap;
    return (_e125 * (0.48f + (0.52f * smoothstep(80f, 112f, _e126))));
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
        let _e105 = c;
        if (_e105 < 3i) {
            let _e107 = c;
            let _e110 = unnamed.cascadeMVP[_e107];
            let _e111 = (*worldPos);
            p = (_e110 * vec4<f32>(_e111.x, _e111.y, _e111.z, 1f)).xyz;
            let _e119 = p[0u];
            let _e122 = p[1u];
            let _e125 = (max(abs(_e119), abs(_e122)) >= 0.99f);
            phi_520_ = _e125;
            if !(_e125) {
                let _e128 = p[2u];
                phi_520_ = (_e128 <= 0f);
            }
            let _e131 = phi_520_;
            phi_527_ = _e131;
            if !(_e131) {
                let _e134 = p[2u];
                phi_527_ = (_e134 >= 1f);
            }
            let _e137 = phi_527_;
            if _e137 {
                continue;
            }
            let _e138 = c;
            (*outCascade) = _e138;
            let _e139 = p;
            let _e144 = vec2<i32>(((_e139.xy * 128f) + vec2(128f)));
            let _e145 = c;
            xy = vec3<i32>(_e144.x, _e144.y, _e145);
            let _e149 = xy;
            let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
            world_1 = _e155.x;
            let _e157 = xy;
            let _e158 = (_e157 + vec3<i32>(256i, 0i, 0i));
            let _e164 = textureLoad(shadowMap, vec2<i32>(_e158.x, _e158.y), i32(_e158.z), 0i);
            model = _e164.x;
            let _e166 = c;
            let _e167 = c;
            let _e173 = world_1;
            param_5 = _e173;
            let _e174 = model;
            param_6 = _e174;
            let _e176 = p[2u];
            param_7 = _e176;
            param_8 = ((1.5f + (f32((_e166 * _e167)) * 2f)) / 8192f);
            let _e177 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
            return _e177;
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
    var param_9: vec3<f32>;
    var param_10: f32;
    var param_11: i32;

    let _e99 = (*rgb);
    let _e100 = shadowData_1;
    param_9 = _e100.xyz;
    let _e103 = shadowData_1[3u];
    param_10 = _e103;
    let _e104 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    let _e105 = param_11;
    ignoredCascade = _e105;
    return (_e99 * _e104);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;

    if override_type_3_ {
        let _e96 = (*rgb_1);
        param_12 = _e96;
        let _e97 = frag_tex_coord0_1;
        param_13 = _e97;
        let _e98 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e98;
    }
    let _e99 = (*rgb_1);
    return _e99;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e96 = (*rgb_2);
    let _e99 = unnamed.worldLightParams[0u];
    boosted = (_e96 * _e99);
    let _e102 = boosted[0u];
    let _e104 = boosted[1u];
    let _e106 = boosted[2u];
    peak = max(_e102, max(_e104, _e106));
    let _e109 = peak;
    if (_e109 > 1f) {
        let _e111 = peak;
        let _e112 = boosted;
        boosted = (_e112 / vec3(_e111));
    }
    let _e115 = boosted;
    return _e115;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e97 = (*c_1);
    (*c_1) = max(_e97, vec3<f32>(0f, 0f, 0f));
    let _e99 = (*c_1);
    cutoff = (_e99 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e101 = (*c_1);
    lo = (_e101 / vec3(12.92f));
    let _e104 = (*c_1);
    hi = pow(((_e104 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e109 = hi;
    let _e110 = lo;
    let _e111 = cutoff;
    return mix(_e109, _e110, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e111));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;

    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e109 = (*role);
    let _e111 = (*role);
    let _e116 = unnamed.packed_indices[(_e109 / 4u)][(_e111 % 4u)];
    let _e121 = (*uv);
    let _e122 = textureSample(wired_bindless_images[(_e106 & 4095u)], wired_bindless_samplers[((_e116 >> bitcast<u32>(12i)) & 255u)], _e121);
    c_2 = _e122;
    let _e123 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e123))) == 0i) {
        let _e128 = c_2;
        param_14 = _e128.xyz;
        let _e130 = sRGBToLinear_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e130.x;
        c_2[1u] = _e130.y;
        c_2[2u] = _e130.z;
    }
    let _e137 = (*slot);
    if (lightmap_slot == (_e137 + 1i)) {
        let _e140 = c_2;
        param_15 = _e140.xyz;
        let _e142 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_15));
        c_2[0u] = _e142.x;
        c_2[1u] = _e142.y;
        c_2[2u] = _e142.z;
    }
    let _e149 = c_2;
    return _e149;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_16: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_20: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_21: f32;
    var param_22: vec4<f32>;

    let _e112 = unnamed.packed_indices[0i][3u];
    let _e118 = unnamed.packed_indices[0i][3u];
    let _e123 = fog_tex_coord_1;
    let _e124 = textureSample(wired_bindless_images[(_e112 & 4095u)], wired_bindless_samplers[((_e118 >> bitcast<u32>(12i)) & 255u)], _e123);
    fog = _e124;
    let _e125 = frag_color0In_1;
    param_16 = _e125.xyz;
    let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e129 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e127.x, _e127.y, _e127.z, _e129);
    param_17 = 0u;
    let _e134 = frag_tex_coord0_1;
    param_18 = _e134;
    param_19 = 0i;
    let _e135 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor0_ = _e135;
    let _e136 = sampledColor0_;
    let _e137 = frag_color0_;
    color0_ = (_e136 * _e137);
    let _e139 = color0_;
    base = _e139;
    let _e140 = color0_;
    base = _e140;
    let _e141 = base;
    param_20 = _e141.xyz;
    let _e143 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_20));
    base[0u] = _e143.x;
    base[1u] = _e143.y;
    base[2u] = _e143.z;
    if override_type_3_1 {
        let _e152 = unnamed.worldLightParams[1u];
        wetness = clamp(_e152, 0f, 1f);
        let _e156 = unnamed.worldLightParams[2u];
        frost = clamp(_e156, 0f, 1f);
        let _e158 = base;
        luminance = dot(_e158.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e161 = wetness;
        let _e163 = base;
        let _e165 = (_e163.xyz * mix(1f, 0.82f, _e161));
        base[0u] = _e165.x;
        base[1u] = _e165.y;
        base[2u] = _e165.z;
        let _e172 = base;
        let _e174 = luminance;
        let _e176 = luminance;
        let _e178 = luminance;
        let _e180 = frost;
        let _e183 = mix(_e172.xyz, vec3<f32>((_e174 * 0.88f), (_e176 * 0.94f), _e178), vec3((_e180 * 0.55f)));
        base[0u] = _e183.x;
        base[1u] = _e183.y;
        base[2u] = _e183.z;
    }
    let _e192 = unnamed.materialFactors[0u];
    if (_e192 >= 0f) {
        let _e195 = unnamed.materialBaseColor;
        let _e196 = base;
        base = (_e196 * _e195);
    }
    let _e198 = color0_;
    let _e201 = unnamed.emissionRadiance;
    let _e204 = base;
    let _e206 = (_e204.xyz + (_e198.xyz * _e201.xyz));
    base[0u] = _e206.x;
    base[1u] = _e206.y;
    base[2u] = _e206.z;
    let _e213 = wired_advanced_fog_enabled_u0028_();
    if _e213 {
        let _e214 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e214;
        if override_type_3_2 {
            let _e215 = fogAmount;
            let _e217 = base;
            let _e219 = (_e217.xyz * (1f - _e215));
            base[0u] = _e219.x;
            base[1u] = _e219.y;
            base[2u] = _e219.z;
        } else {
            if override_type_3_3 {
                let _e226 = fogAmount;
                let _e228 = base;
                base = (_e228 * (1f - _e226));
            } else {
                if override_type_3_4 {
                    let _e230 = fogAmount;
                    let _e233 = base[3u];
                    base[3u] = (_e233 * (1f - _e230));
                } else {
                    let _e236 = base;
                    let _e239 = unnamed.advancedFogColorDensity;
                    let _e241 = fogAmount;
                    let _e243 = mix(_e236.xyz, _e239.xyz, vec3(_e241));
                    base[0u] = _e243.x;
                    base[1u] = _e243.y;
                    base[2u] = _e243.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e250 = base;
            let _e253 = fog[3u];
            let _e255 = (_e250.xyz * (1f - _e253));
            base[0u] = _e255.x;
            base[1u] = _e255.y;
            base[2u] = _e255.z;
        } else {
            if override_type_3_6 {
                let _e262 = base;
                let _e264 = fog[3u];
                base = (_e262 * (1f - _e264));
            } else {
                if override_type_3_7 {
                    let _e268 = base[3u];
                    let _e270 = fog[3u];
                    base[3u] = (_e268 * (1f - _e270));
                } else {
                    let _e274 = base;
                    let _e275 = fog;
                    let _e277 = unnamed.fogColor;
                    let _e280 = fog[3u];
                    base = mix(_e274, (_e275 * _e277), vec4(_e280));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e284 = base[3u];
        if (_e284 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e286 = base;
            let _e288 = base;
            if (dot(_e286.xyz, _e288.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e292 = base;
    out_color = _e292;
    param_21 = 1f;
    let _e293 = base;
    param_22 = _e293;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_21), (&param_22));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
