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
override override_type_3_4: bool = (override_type_3_2 || override_type_3_3);
override override_type_3_5: bool = (tex_mode == 3i);
override override_type_3_6: bool = (tex_mode == 4i);
override override_type_3_7: bool = (tex_mode == 5i);
override override_type_3_8: bool = (tex_mode == 6i);
override override_type_3_9: bool = (tex_mode == 7i);
override override_type_3_10: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_11: bool = (discard_mode == 1i);
override override_type_3_12: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_93_: bool;

    let _e98 = (*value);
    let _e99 = (*value);
    let _e101 = all((_e98 == _e99));
    phi_93_ = _e101;
    if _e101 {
        let _e102 = (*value);
        phi_93_ = all((abs(_e102) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e107 = phi_93_;
    return _e107;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e98 = (*value_1);
    let _e99 = (*value_1);
    let _e101 = all((_e98 == _e99));
    phi_78_ = _e101;
    if _e101 {
        let _e102 = (*value_1);
        phi_78_ = all((abs(_e102) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e107 = phi_78_;
    return _e107;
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
    let _e109 = temporalOutcome_1;
    let _e110 = (_e109 != 1u);
    phi_117_ = _e110;
    if !(_e110) {
        let _e112 = temporalCurrentClip_1;
        param = _e112;
        let _e113 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e113);
    }
    let _e116 = phi_117_;
    phi_126_ = _e116;
    if !(_e116) {
        let _e118 = temporalPreviousClip_1;
        param_1 = _e118;
        let _e119 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e119);
    }
    let _e122 = phi_126_;
    phi_136_ = _e122;
    if !(_e122) {
        let _e125 = temporalCurrentClip_1[3u];
        phi_136_ = (_e125 <= 0.000001f);
    }
    let _e128 = phi_136_;
    phi_143_ = _e128;
    if !(_e128) {
        let _e131 = temporalPreviousClip_1[3u];
        phi_143_ = (_e131 <= 0.000001f);
    }
    let _e134 = phi_143_;
    if _e134 {
        return;
    }
    let _e135 = temporalCurrentClip_1;
    let _e138 = temporalCurrentClip_1[3u];
    currentNdc = (_e135.xy / vec2(_e138));
    let _e141 = temporalPreviousClip_1;
    let _e144 = temporalPreviousClip_1[3u];
    previousNdc = (_e141.xy / vec2(_e144));
    let _e147 = currentNdc;
    param_2 = _e147;
    let _e148 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e149 = !(_e148);
    phi_172_ = _e149;
    if !(_e149) {
        let _e151 = previousNdc;
        param_3 = _e151;
        let _e152 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e152);
    }
    let _e155 = phi_172_;
    if _e155 {
        return;
    }
    let _e156 = currentNdc;
    currentUv = ((_e156 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e159 = previousNdc;
    previousUv = ((_e159 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e162 = currentUv;
    let _e163 = previousUv;
    velocity = (_e162 - _e163);
    let _e165 = velocity;
    param_4 = _e165;
    let _e166 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e166) {
        return;
    }
    let _e168 = velocity;
    out_temporal_velocity = _e168;
    let _e169 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e169, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e100 + 0.5f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e107 = fogType;
    let _e110 = fogType;
    return (((_e105 > 0.5f) && (_e107 >= 1i)) && (_e110 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e100 = wired_advanced_fog_enabled_u0028_();
    if !(_e100) {
        return 0f;
    }
    let _e103 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e103, 0.000001f));
    let _e108 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e108 + 0.5f));
    let _e111 = fogType_1;
    if (_e111 == 1i) {
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e115 <= 0f) {
            return 0f;
        }
        let _e117 = viewDepth;
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e117 / _e120), 0f, 1f);
    }
    let _e125 = unnamed.advancedFogColorDensity[3u];
    let _e127 = viewDepth;
    opticalDepth = (max(_e125, 0f) * _e127);
    let _e129 = fogType_1;
    if (_e129 == 2i) {
        let _e131 = opticalDepth;
        return clamp((1f - exp(-(_e131))), 0f, 1f);
    }
    let _e136 = opticalDepth;
    let _e137 = opticalDepth;
    return clamp((1f - exp(-((_e136 * _e137)))), 0f, 1f);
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
        let _e106 = c;
        if (_e106 < 3i) {
            let _e108 = c;
            let _e111 = unnamed.cascadeMVP[_e108];
            let _e112 = (*worldPos);
            p = (_e111 * vec4<f32>(_e112.x, _e112.y, _e112.z, 1f)).xyz;
            let _e120 = p[0u];
            let _e123 = p[1u];
            let _e126 = (max(abs(_e120), abs(_e123)) >= 0.99f);
            phi_467_ = _e126;
            if !(_e126) {
                let _e129 = p[2u];
                phi_467_ = (_e129 <= 0f);
            }
            let _e132 = phi_467_;
            phi_474_ = _e132;
            if !(_e132) {
                let _e135 = p[2u];
                phi_474_ = (_e135 >= 1f);
            }
            let _e138 = phi_474_;
            if _e138 {
                continue;
            }
            let _e139 = c;
            (*outCascade) = _e139;
            let _e140 = p;
            let _e145 = vec2<i32>(((_e140.xy * 128f) + vec2(128f)));
            let _e146 = c;
            xy = vec3<i32>(_e145.x, _e145.y, _e146);
            let _e151 = p[2u];
            let _e152 = c;
            let _e153 = c;
            z = (_e151 - ((1.5f + (f32((_e152 * _e153)) * 2f)) / 8192f));
            let _e160 = xy;
            let _e166 = textureLoad(shadowMap, vec2<i32>(_e160.x, _e160.y), i32(_e160.z), 0i);
            let _e168 = z;
            world = select(1f, 0.88f, (_e166.x < _e168));
            let _e171 = xy;
            let _e172 = (_e171 + vec3<i32>(256i, 0i, 0i));
            let _e178 = textureLoad(shadowMap, vec2<i32>(_e172.x, _e172.y), i32(_e172.z), 0i);
            let _e180 = z;
            model = select(1f, 0.48f, (_e178.x < _e180));
            let _e183 = world;
            let _e184 = model;
            return (_e183 * _e184);
        } else {
            break;
        }
        continuing {
            let _e186 = c;
            c = (_e186 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e103 = (*rgb);
    let _e104 = shadowData_1;
    param_5 = _e104.xyz;
    let _e107 = shadowData_1[3u];
    param_6 = _e107;
    let _e108 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e109 = param_7;
    ignoredCascade = _e109;
    return (_e103 * _e108);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;

    if override_type_3_ {
        let _e102 = (*rgb_1);
        param_8 = _e102;
        let _e103 = frag_tex_coord0_1;
        param_9 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e104;
    }
    if override_type_3_1 {
        let _e105 = (*rgb_1);
        param_10 = _e105;
        let _e106 = frag_tex_coord1_1;
        param_11 = _e106;
        let _e107 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_10), (&param_11));
        return _e107;
    }
    let _e108 = (*rgb_1);
    return _e108;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e100 = (*rgb_2);
    let _e103 = unnamed.worldLightParams[0u];
    boosted = (_e100 * _e103);
    let _e106 = boosted[0u];
    let _e108 = boosted[1u];
    let _e110 = boosted[2u];
    peak = max(_e106, max(_e108, _e110));
    let _e113 = peak;
    if (_e113 > 1f) {
        let _e115 = peak;
        let _e116 = boosted;
        boosted = (_e116 / vec3(_e115));
    }
    let _e119 = boosted;
    return _e119;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e101 = (*c_1);
    (*c_1) = max(_e101, vec3<f32>(0f, 0f, 0f));
    let _e103 = (*c_1);
    cutoff = (_e103 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e105 = (*c_1);
    lo = (_e105 / vec3(12.92f));
    let _e108 = (*c_1);
    hi = pow(((_e108 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e113 = hi;
    let _e114 = lo;
    let _e115 = cutoff;
    return mix(_e113, _e114, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e115));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;

    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e113 = (*role);
    let _e115 = (*role);
    let _e120 = unnamed.packed_indices[(_e113 / 4u)][(_e115 % 4u)];
    let _e125 = (*uv);
    let _e126 = textureSample(wired_bindless_images[(_e110 & 4095u)], wired_bindless_samplers[((_e120 >> bitcast<u32>(12i)) & 255u)], _e125);
    c_2 = _e126;
    let _e127 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e127))) == 0i) {
        let _e132 = c_2;
        param_12 = _e132.xyz;
        let _e134 = sRGBToLinear_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e134.x;
        c_2[1u] = _e134.y;
        c_2[2u] = _e134.z;
    }
    let _e141 = (*slot);
    if (lightmap_slot == (_e141 + 1i)) {
        let _e144 = c_2;
        param_13 = _e144.xyz;
        let _e146 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e146.x;
        c_2[1u] = _e146.y;
        c_2[2u] = _e146.z;
    }
    let _e153 = c_2;
    return _e153;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_14: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_15: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var sampledColor1_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_22: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_23: f32;
    var param_24: vec4<f32>;

    let _e125 = frag_color0In_1;
    param_14 = _e125.xyz;
    let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_14));
    let _e129 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e127.x, _e127.y, _e127.z, _e129);
    let _e134 = frag_color1In_1;
    param_15 = _e134.xyz;
    let _e136 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e138 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e136.x, _e136.y, _e136.z, _e138);
    param_16 = 0u;
    let _e143 = frag_tex_coord0_1;
    param_17 = _e143;
    param_18 = 0i;
    let _e144 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e144;
    param_19 = 1u;
    let _e145 = frag_tex_coord1_1;
    param_20 = _e145;
    param_21 = 1i;
    let _e146 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor1_ = _e146;
    let _e147 = sampledColor0_;
    let _e148 = frag_color0_;
    color0_ = (_e147 * _e148);
    if override_type_3_4 {
        let _e150 = sampledColor1_;
        let _e151 = frag_color1_;
        color1_ = (_e150 * _e151);
        let _e153 = color0_;
        let _e155 = color1_;
        let _e157 = (_e153.xyz + _e155.xyz);
        let _e159 = color0_[3u];
        let _e161 = color1_[3u];
        base = vec4<f32>(_e157.x, _e157.y, _e157.z, (_e159 * _e161));
    } else {
        if override_type_3_5 {
            let _e167 = sampledColor1_;
            let _e168 = frag_color1_;
            color1_1 = (_e167 * _e168);
            let _e171 = color0_[3u];
            let _e172 = color0_;
            color0_ = (_e172 * _e171);
            let _e175 = color1_1[3u];
            let _e176 = color1_1;
            color1_1 = (_e176 * _e175);
            let _e178 = color0_;
            let _e180 = color1_1;
            let _e182 = (_e178.xyz + _e180.xyz);
            let _e184 = color0_[3u];
            let _e186 = color1_1[3u];
            base = vec4<f32>(_e182.x, _e182.y, _e182.z, (_e184 * _e186));
        } else {
            if override_type_3_6 {
                let _e192 = sampledColor1_;
                let _e193 = frag_color1_;
                color1_2 = (_e192 * _e193);
                let _e196 = color0_[3u];
                let _e198 = color0_;
                color0_ = (_e198 * (1f - _e196));
                let _e201 = color1_2[3u];
                let _e203 = color1_2;
                color1_2 = (_e203 * (1f - _e201));
                let _e205 = color0_;
                let _e207 = color1_2;
                let _e209 = (_e205.xyz + _e207.xyz);
                let _e211 = color0_[3u];
                let _e213 = color1_2[3u];
                base = vec4<f32>(_e209.x, _e209.y, _e209.z, (_e211 * _e213));
            } else {
                if override_type_3_7 {
                    let _e219 = sampledColor1_;
                    let _e220 = frag_color1_;
                    color1_3 = (_e219 * _e220);
                    let _e222 = color0_;
                    let _e223 = color1_3;
                    let _e225 = color1_3[3u];
                    base = mix(_e222, _e223, vec4(_e225));
                } else {
                    if override_type_3_8 {
                        let _e228 = sampledColor1_;
                        let _e229 = frag_color1_;
                        color1_4 = (_e228 * _e229);
                        let _e231 = color1_4;
                        let _e232 = color0_;
                        let _e234 = color1_4[3u];
                        base = mix(_e231, _e232, vec4(_e234));
                    } else {
                        if override_type_3_9 {
                            let _e237 = sampledColor1_;
                            let _e238 = frag_color1_;
                            color1_5 = (_e237 * _e238);
                            let _e240 = color1_5;
                            let _e242 = color1_5[3u];
                            let _e245 = color0_;
                            base = ((_e240 + vec4(_e242)) * _e245);
                        } else {
                            let _e247 = sampledColor1_;
                            let _e248 = frag_color1_;
                            color1_6 = (_e247 * _e248);
                            let _e250 = color0_;
                            let _e252 = color1_6;
                            let _e254 = (_e250.xyz * _e252.xyz);
                            base[0u] = _e254.x;
                            base[1u] = _e254.y;
                            base[2u] = _e254.z;
                            let _e262 = color0_[3u];
                            let _e264 = color1_6[3u];
                            base[3u] = (_e262 * _e264);
                        }
                    }
                }
            }
        }
    }
    let _e267 = base;
    param_22 = _e267.xyz;
    let _e269 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_22));
    base[0u] = _e269.x;
    base[1u] = _e269.y;
    base[2u] = _e269.z;
    if override_type_3_10 {
        let _e278 = unnamed.worldLightParams[1u];
        wetness = clamp(_e278, 0f, 1f);
        let _e282 = unnamed.worldLightParams[2u];
        frost = clamp(_e282, 0f, 1f);
        let _e284 = base;
        luminance = dot(_e284.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e287 = wetness;
        let _e289 = base;
        let _e291 = (_e289.xyz * mix(1f, 0.82f, _e287));
        base[0u] = _e291.x;
        base[1u] = _e291.y;
        base[2u] = _e291.z;
        let _e298 = base;
        let _e300 = luminance;
        let _e302 = luminance;
        let _e304 = luminance;
        let _e306 = frost;
        let _e309 = mix(_e298.xyz, vec3<f32>((_e300 * 0.88f), (_e302 * 0.94f), _e304), vec3((_e306 * 0.55f)));
        base[0u] = _e309.x;
        base[1u] = _e309.y;
        base[2u] = _e309.z;
    }
    let _e318 = unnamed.materialFactors[0u];
    if (_e318 >= 0f) {
        let _e321 = unnamed.materialBaseColor;
        let _e322 = base;
        base = (_e322 * _e321);
    }
    let _e324 = color0_;
    let _e327 = unnamed.emissionRadiance;
    let _e330 = base;
    let _e332 = (_e330.xyz + (_e324.xyz * _e327.xyz));
    base[0u] = _e332.x;
    base[1u] = _e332.y;
    base[2u] = _e332.z;
    let _e339 = wired_advanced_fog_enabled_u0028_();
    if _e339 {
        let _e340 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e340;
        let _e341 = base;
        let _e344 = unnamed.advancedFogColorDensity;
        let _e346 = fogAmount;
        let _e348 = mix(_e341.xyz, _e344.xyz, vec3(_e346));
        base[0u] = _e348.x;
        base[1u] = _e348.y;
        base[2u] = _e348.z;
    }
    if override_type_3_11 {
        let _e356 = base[3u];
        if (_e356 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e358 = base;
            let _e360 = base;
            if (dot(_e358.xyz, _e360.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e364 = base;
    out_color = _e364;
    param_23 = 1f;
    let _e365 = base;
    param_24 = _e365;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_23), (&param_24));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
