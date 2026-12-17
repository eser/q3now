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
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (override_type_3_3 || override_type_3_4);
override override_type_3_6: bool = (tex_mode == 3i);
override override_type_3_7: bool = (tex_mode == 4i);
override override_type_3_8: bool = (tex_mode == 5i);
override override_type_3_9: bool = (tex_mode == 6i);
override override_type_3_10: bool = (tex_mode == 7i);
override override_type_3_11: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_12: bool = (acff == 1i);
override override_type_3_13: bool = (acff == 2i);
override override_type_3_14: bool = (acff == 3i);
override override_type_3_15: bool = (acff == 1i);
override override_type_3_16: bool = (acff == 2i);
override override_type_3_17: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_18: bool = (discard_mode == 1i);
override override_type_3_19: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_93_: bool;

    let _e109 = (*value);
    let _e110 = (*value);
    let _e112 = all((_e109 == _e110));
    phi_93_ = _e112;
    if _e112 {
        let _e113 = (*value);
        phi_93_ = all((abs(_e113) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e118 = phi_93_;
    return _e118;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e109 = (*value_1);
    let _e110 = (*value_1);
    let _e112 = all((_e109 == _e110));
    phi_78_ = _e112;
    if _e112 {
        let _e113 = (*value_1);
        phi_78_ = all((abs(_e113) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e118 = phi_78_;
    return _e118;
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
    let _e120 = temporalOutcome_1;
    let _e121 = (_e120 != 1u);
    phi_117_ = _e121;
    if !(_e121) {
        let _e123 = temporalCurrentClip_1;
        param = _e123;
        let _e124 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e124);
    }
    let _e127 = phi_117_;
    phi_126_ = _e127;
    if !(_e127) {
        let _e129 = temporalPreviousClip_1;
        param_1 = _e129;
        let _e130 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e130);
    }
    let _e133 = phi_126_;
    phi_136_ = _e133;
    if !(_e133) {
        let _e136 = temporalCurrentClip_1[3u];
        phi_136_ = (_e136 <= 0.000001f);
    }
    let _e139 = phi_136_;
    phi_143_ = _e139;
    if !(_e139) {
        let _e142 = temporalPreviousClip_1[3u];
        phi_143_ = (_e142 <= 0.000001f);
    }
    let _e145 = phi_143_;
    if _e145 {
        return;
    }
    let _e146 = temporalCurrentClip_1;
    let _e149 = temporalCurrentClip_1[3u];
    currentNdc = (_e146.xy / vec2(_e149));
    let _e152 = temporalPreviousClip_1;
    let _e155 = temporalPreviousClip_1[3u];
    previousNdc = (_e152.xy / vec2(_e155));
    let _e158 = currentNdc;
    param_2 = _e158;
    let _e159 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e160 = !(_e159);
    phi_172_ = _e160;
    if !(_e160) {
        let _e162 = previousNdc;
        param_3 = _e162;
        let _e163 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e163);
    }
    let _e166 = phi_172_;
    if _e166 {
        return;
    }
    let _e167 = currentNdc;
    currentUv = ((_e167 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e170 = previousNdc;
    previousUv = ((_e170 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e173 = currentUv;
    let _e174 = previousUv;
    velocity = (_e173 - _e174);
    let _e176 = velocity;
    param_4 = _e176;
    let _e177 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e177) {
        return;
    }
    let _e179 = velocity;
    out_temporal_velocity = _e179;
    let _e180 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e180, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e111 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e111 + 0.5f));
    let _e116 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e118 = fogType;
    let _e121 = fogType;
    return (((_e116 > 0.5f) && (_e118 >= 1i)) && (_e121 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e111 = wired_advanced_fog_enabled_u0028_();
    if !(_e111) {
        return 0f;
    }
    let _e114 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e114, 0.000001f));
    let _e119 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e119 + 0.5f));
    let _e122 = fogType_1;
    if (_e122 == 1i) {
        let _e126 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e126 <= 0f) {
            return 0f;
        }
        let _e128 = viewDepth;
        let _e131 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e128 / _e131), 0f, 1f);
    }
    let _e136 = unnamed.advancedFogColorDensity[3u];
    let _e138 = viewDepth;
    opticalDepth = (max(_e136, 0f) * _e138);
    let _e140 = fogType_1;
    if (_e140 == 2i) {
        let _e142 = opticalDepth;
        return clamp((1f - exp(-(_e142))), 0f, 1f);
    }
    let _e147 = opticalDepth;
    let _e148 = opticalDepth;
    return clamp((1f - exp(-((_e147 * _e148)))), 0f, 1f);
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
        let _e117 = c;
        if (_e117 < 3i) {
            let _e119 = c;
            let _e122 = unnamed.cascadeMVP[_e119];
            let _e123 = (*worldPos);
            p = (_e122 * vec4<f32>(_e123.x, _e123.y, _e123.z, 1f)).xyz;
            let _e131 = p[0u];
            let _e134 = p[1u];
            let _e137 = (max(abs(_e131), abs(_e134)) >= 0.99f);
            phi_467_ = _e137;
            if !(_e137) {
                let _e140 = p[2u];
                phi_467_ = (_e140 <= 0f);
            }
            let _e143 = phi_467_;
            phi_474_ = _e143;
            if !(_e143) {
                let _e146 = p[2u];
                phi_474_ = (_e146 >= 1f);
            }
            let _e149 = phi_474_;
            if _e149 {
                continue;
            }
            let _e150 = c;
            (*outCascade) = _e150;
            let _e151 = p;
            let _e156 = vec2<i32>(((_e151.xy * 128f) + vec2(128f)));
            let _e157 = c;
            xy = vec3<i32>(_e156.x, _e156.y, _e157);
            let _e162 = p[2u];
            let _e163 = c;
            let _e164 = c;
            z = (_e162 - ((1.5f + (f32((_e163 * _e164)) * 2f)) / 8192f));
            let _e171 = xy;
            let _e177 = textureLoad(shadowMap, vec2<i32>(_e171.x, _e171.y), i32(_e171.z), 0i);
            let _e179 = z;
            world = select(1f, 0.88f, (_e177.x < _e179));
            let _e182 = xy;
            let _e183 = (_e182 + vec3<i32>(256i, 0i, 0i));
            let _e189 = textureLoad(shadowMap, vec2<i32>(_e183.x, _e183.y), i32(_e183.z), 0i);
            let _e191 = z;
            model = select(1f, 0.48f, (_e189.x < _e191));
            let _e194 = world;
            let _e195 = model;
            return (_e194 * _e195);
        } else {
            break;
        }
        continuing {
            let _e197 = c;
            c = (_e197 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e114 = (*rgb);
    let _e115 = shadowData_1;
    param_5 = _e115.xyz;
    let _e118 = shadowData_1[3u];
    param_6 = _e118;
    let _e119 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e120 = param_7;
    ignoredCascade = _e120;
    return (_e114 * _e119);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;
    var param_12: vec3<f32>;
    var param_13: vec2<f32>;

    if override_type_3_ {
        let _e115 = (*rgb_1);
        param_8 = _e115;
        let _e116 = frag_tex_coord0_1;
        param_9 = _e116;
        let _e117 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e117;
    }
    if override_type_3_1 {
        let _e118 = (*rgb_1);
        param_10 = _e118;
        let _e119 = frag_tex_coord1_1;
        param_11 = _e119;
        let _e120 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_10), (&param_11));
        return _e120;
    }
    if override_type_3_2 {
        let _e121 = (*rgb_1);
        param_12 = _e121;
        let _e122 = frag_tex_coord2_1;
        param_13 = _e122;
        let _e123 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_12), (&param_13));
        return _e123;
    }
    let _e124 = (*rgb_1);
    return _e124;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e111 = (*rgb_2);
    let _e114 = unnamed.worldLightParams[0u];
    boosted = (_e111 * _e114);
    let _e117 = boosted[0u];
    let _e119 = boosted[1u];
    let _e121 = boosted[2u];
    peak = max(_e117, max(_e119, _e121));
    let _e124 = peak;
    if (_e124 > 1f) {
        let _e126 = peak;
        let _e127 = boosted;
        boosted = (_e127 / vec3(_e126));
    }
    let _e130 = boosted;
    return _e130;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e112 = (*c_1);
    (*c_1) = max(_e112, vec3<f32>(0f, 0f, 0f));
    let _e114 = (*c_1);
    cutoff = (_e114 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e116 = (*c_1);
    lo = (_e116 / vec3(12.92f));
    let _e119 = (*c_1);
    hi = pow(((_e119 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e124 = hi;
    let _e125 = lo;
    let _e126 = cutoff;
    return mix(_e124, _e125, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e126));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;

    let _e114 = (*role);
    let _e116 = (*role);
    let _e121 = unnamed.packed_indices[(_e114 / 4u)][(_e116 % 4u)];
    let _e124 = (*role);
    let _e126 = (*role);
    let _e131 = unnamed.packed_indices[(_e124 / 4u)][(_e126 % 4u)];
    let _e136 = (*uv);
    let _e137 = textureSample(wired_bindless_images[(_e121 & 4095u)], wired_bindless_samplers[((_e131 >> bitcast<u32>(12i)) & 255u)], _e136);
    c_2 = _e137;
    let _e138 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e138))) == 0i) {
        let _e143 = c_2;
        param_14 = _e143.xyz;
        let _e145 = sRGBToLinear_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e145.x;
        c_2[1u] = _e145.y;
        c_2[2u] = _e145.z;
    }
    let _e152 = (*slot);
    if (lightmap_slot == (_e152 + 1i)) {
        let _e155 = c_2;
        param_15 = _e155.xyz;
        let _e157 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_15));
        c_2[0u] = _e157.x;
        c_2[1u] = _e157.y;
        c_2[2u] = _e157.z;
    }
    let _e164 = c_2;
    return _e164;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_16: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_17: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_18: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var sampledColor1_: vec4<f32>;
    var param_22: u32;
    var param_23: vec2<f32>;
    var param_24: i32;
    var sampledColor2_: vec4<f32>;
    var param_25: u32;
    var param_26: vec2<f32>;
    var param_27: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var param_28: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_29: f32;
    var param_30: vec4<f32>;

    let _e153 = unnamed.packed_indices[0i][3u];
    let _e159 = unnamed.packed_indices[0i][3u];
    let _e164 = fog_tex_coord_1;
    let _e165 = textureSample(wired_bindless_images[(_e153 & 4095u)], wired_bindless_samplers[((_e159 >> bitcast<u32>(12i)) & 255u)], _e164);
    fog = _e165;
    let _e166 = frag_color0In_1;
    param_16 = _e166.xyz;
    let _e168 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e170 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e168.x, _e168.y, _e168.z, _e170);
    let _e175 = frag_color1In_1;
    param_17 = _e175.xyz;
    let _e177 = sRGBToLinear_u0028_vf3_u003b((&param_17));
    let _e179 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e177.x, _e177.y, _e177.z, _e179);
    let _e184 = frag_color2In_1;
    param_18 = _e184.xyz;
    let _e186 = sRGBToLinear_u0028_vf3_u003b((&param_18));
    let _e188 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e186.x, _e186.y, _e186.z, _e188);
    param_19 = 0u;
    let _e193 = frag_tex_coord0_1;
    param_20 = _e193;
    param_21 = 0i;
    let _e194 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor0_ = _e194;
    param_22 = 1u;
    let _e195 = frag_tex_coord1_1;
    param_23 = _e195;
    param_24 = 1i;
    let _e196 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_22), (&param_23), (&param_24));
    sampledColor1_ = _e196;
    param_25 = 2u;
    let _e197 = frag_tex_coord2_1;
    param_26 = _e197;
    param_27 = 2i;
    let _e198 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_25), (&param_26), (&param_27));
    sampledColor2_ = _e198;
    let _e199 = sampledColor0_;
    let _e200 = frag_color0_;
    color0_ = (_e199 * _e200);
    if override_type_3_5 {
        let _e202 = sampledColor1_;
        let _e203 = frag_color1_;
        color1_ = (_e202 * _e203);
        let _e205 = sampledColor2_;
        let _e206 = frag_color2_;
        color2_ = (_e205 * _e206);
        let _e208 = color0_;
        let _e210 = color1_;
        let _e213 = color2_;
        let _e215 = ((_e208.xyz + _e210.xyz) + _e213.xyz);
        let _e217 = color0_[3u];
        let _e219 = color1_[3u];
        let _e222 = color2_[3u];
        base = vec4<f32>(_e215.x, _e215.y, _e215.z, ((_e217 * _e219) * _e222));
    } else {
        if override_type_3_6 {
            let _e228 = sampledColor1_;
            let _e229 = frag_color1_;
            color1_1 = (_e228 * _e229);
            let _e231 = sampledColor2_;
            let _e232 = frag_color2_;
            color2_1 = (_e231 * _e232);
            let _e235 = color0_[3u];
            let _e236 = color0_;
            color0_ = (_e236 * _e235);
            let _e239 = color1_1[3u];
            let _e240 = color1_1;
            color1_1 = (_e240 * _e239);
            let _e243 = color2_1[3u];
            let _e244 = color2_1;
            color2_1 = (_e244 * _e243);
            let _e246 = color0_;
            let _e248 = color1_1;
            let _e251 = color2_1;
            let _e253 = ((_e246.xyz + _e248.xyz) + _e251.xyz);
            let _e255 = color0_[3u];
            let _e257 = color1_1[3u];
            let _e260 = color2_1[3u];
            base = vec4<f32>(_e253.x, _e253.y, _e253.z, ((_e255 * _e257) * _e260));
        } else {
            if override_type_3_7 {
                let _e266 = sampledColor1_;
                let _e267 = frag_color1_;
                color1_2 = (_e266 * _e267);
                let _e269 = sampledColor2_;
                let _e270 = frag_color2_;
                color2_2 = (_e269 * _e270);
                let _e273 = color0_[3u];
                let _e275 = color0_;
                color0_ = (_e275 * (1f - _e273));
                let _e278 = color1_2[3u];
                let _e280 = color1_2;
                color1_2 = (_e280 * (1f - _e278));
                let _e283 = color2_2[3u];
                let _e285 = color2_2;
                color2_2 = (_e285 * (1f - _e283));
                let _e287 = color0_;
                let _e289 = color1_2;
                let _e292 = color2_2;
                let _e294 = ((_e287.xyz + _e289.xyz) + _e292.xyz);
                let _e296 = color0_[3u];
                let _e298 = color1_2[3u];
                let _e301 = color2_2[3u];
                base = vec4<f32>(_e294.x, _e294.y, _e294.z, ((_e296 * _e298) * _e301));
            } else {
                if override_type_3_8 {
                    let _e307 = sampledColor1_;
                    let _e308 = frag_color1_;
                    color1_3 = (_e307 * _e308);
                    let _e310 = sampledColor2_;
                    let _e311 = frag_color2_;
                    color2_3 = (_e310 * _e311);
                    let _e313 = color0_;
                    let _e314 = color1_3;
                    let _e316 = color1_3[3u];
                    let _e319 = color2_3;
                    let _e321 = color2_3[3u];
                    base = mix(mix(_e313, _e314, vec4(_e316)), _e319, vec4(_e321));
                } else {
                    if override_type_3_9 {
                        let _e324 = sampledColor1_;
                        let _e325 = frag_color1_;
                        color1_4 = (_e324 * _e325);
                        let _e327 = sampledColor2_;
                        let _e328 = frag_color2_;
                        color2_4 = (_e327 * _e328);
                        let _e330 = color2_4;
                        let _e331 = color1_4;
                        let _e332 = color0_;
                        let _e334 = color1_4[3u];
                        let _e338 = color2_4[3u];
                        base = mix(_e330, mix(_e331, _e332, vec4(_e334)), vec4(_e338));
                    } else {
                        if override_type_3_10 {
                            let _e341 = sampledColor1_;
                            let _e342 = frag_color1_;
                            color1_5 = (_e341 * _e342);
                            let _e344 = sampledColor2_;
                            let _e345 = frag_color2_;
                            color2_5 = (_e344 * _e345);
                            let _e347 = color2_5;
                            let _e349 = color2_5[3u];
                            let _e352 = color1_5;
                            let _e354 = color1_5[3u];
                            let _e358 = color0_;
                            base = (((_e347 + vec4(_e349)) * (_e352 + vec4(_e354))) * _e358);
                        } else {
                            let _e360 = sampledColor1_;
                            let _e361 = frag_color1_;
                            color1_6 = (_e360 * _e361);
                            let _e363 = sampledColor2_;
                            let _e364 = frag_color2_;
                            color2_6 = (_e363 * _e364);
                            let _e366 = color0_;
                            let _e368 = color1_6;
                            let _e371 = color2_6;
                            let _e373 = ((_e366.xyz * _e368.xyz) * _e371.xyz);
                            base[0u] = _e373.x;
                            base[1u] = _e373.y;
                            base[2u] = _e373.z;
                            let _e381 = color0_[3u];
                            let _e383 = color1_6[3u];
                            let _e386 = color2_6[3u];
                            base[3u] = ((_e381 * _e383) * _e386);
                        }
                    }
                }
            }
        }
    }
    let _e389 = base;
    param_28 = _e389.xyz;
    let _e391 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_28));
    base[0u] = _e391.x;
    base[1u] = _e391.y;
    base[2u] = _e391.z;
    if override_type_3_11 {
        let _e400 = unnamed.worldLightParams[1u];
        wetness = clamp(_e400, 0f, 1f);
        let _e404 = unnamed.worldLightParams[2u];
        frost = clamp(_e404, 0f, 1f);
        let _e406 = base;
        luminance = dot(_e406.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e409 = wetness;
        let _e411 = base;
        let _e413 = (_e411.xyz * mix(1f, 0.82f, _e409));
        base[0u] = _e413.x;
        base[1u] = _e413.y;
        base[2u] = _e413.z;
        let _e420 = base;
        let _e422 = luminance;
        let _e424 = luminance;
        let _e426 = luminance;
        let _e428 = frost;
        let _e431 = mix(_e420.xyz, vec3<f32>((_e422 * 0.88f), (_e424 * 0.94f), _e426), vec3((_e428 * 0.55f)));
        base[0u] = _e431.x;
        base[1u] = _e431.y;
        base[2u] = _e431.z;
    }
    let _e440 = unnamed.materialFactors[0u];
    if (_e440 >= 0f) {
        let _e443 = unnamed.materialBaseColor;
        let _e444 = base;
        base = (_e444 * _e443);
    }
    let _e446 = color0_;
    let _e449 = unnamed.emissionRadiance;
    let _e452 = base;
    let _e454 = (_e452.xyz + (_e446.xyz * _e449.xyz));
    base[0u] = _e454.x;
    base[1u] = _e454.y;
    base[2u] = _e454.z;
    let _e461 = wired_advanced_fog_enabled_u0028_();
    if _e461 {
        let _e462 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e462;
        if override_type_3_12 {
            let _e463 = fogAmount;
            let _e465 = base;
            let _e467 = (_e465.xyz * (1f - _e463));
            base[0u] = _e467.x;
            base[1u] = _e467.y;
            base[2u] = _e467.z;
        } else {
            if override_type_3_13 {
                let _e474 = fogAmount;
                let _e476 = base;
                base = (_e476 * (1f - _e474));
            } else {
                if override_type_3_14 {
                    let _e478 = fogAmount;
                    let _e481 = base[3u];
                    base[3u] = (_e481 * (1f - _e478));
                } else {
                    let _e484 = base;
                    let _e487 = unnamed.advancedFogColorDensity;
                    let _e489 = fogAmount;
                    let _e491 = mix(_e484.xyz, _e487.xyz, vec3(_e489));
                    base[0u] = _e491.x;
                    base[1u] = _e491.y;
                    base[2u] = _e491.z;
                }
            }
        }
    } else {
        if override_type_3_15 {
            let _e498 = base;
            let _e501 = fog[3u];
            let _e503 = (_e498.xyz * (1f - _e501));
            base[0u] = _e503.x;
            base[1u] = _e503.y;
            base[2u] = _e503.z;
        } else {
            if override_type_3_16 {
                let _e510 = base;
                let _e512 = fog[3u];
                base = (_e510 * (1f - _e512));
            } else {
                if override_type_3_17 {
                    let _e516 = base[3u];
                    let _e518 = fog[3u];
                    base[3u] = (_e516 * (1f - _e518));
                } else {
                    let _e522 = base;
                    let _e523 = fog;
                    let _e525 = unnamed.fogColor;
                    let _e528 = fog[3u];
                    base = mix(_e522, (_e523 * _e525), vec4(_e528));
                }
            }
        }
    }
    if override_type_3_18 {
        let _e532 = base[3u];
        if (_e532 == 0f) {
            discard;
        }
    } else {
        if override_type_3_19 {
            let _e534 = base;
            let _e536 = base;
            if (dot(_e534.xyz, _e536.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e540 = base;
    out_color = _e540;
    param_29 = 1f;
    let _e541 = base;
    param_30 = _e541;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_29), (&param_30));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e27 = out_temporal_velocity;
    let _e28 = out_temporal_validity;
    let _e29 = out_color;
    return FragmentOutput(_e27, _e28, _e29);
}
