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
@id(10) override acff: i32 = 0i;
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
override override_type_3_8: bool = (acff == 1i);
override override_type_3_9: bool = (acff == 2i);
override override_type_3_10: bool = (acff == 3i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_93_: bool;

    let _e95 = (*value);
    let _e96 = (*value);
    let _e98 = all((_e95 == _e96));
    phi_93_ = _e98;
    if _e98 {
        let _e99 = (*value);
        phi_93_ = all((abs(_e99) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e104 = phi_93_;
    return _e104;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e95 = (*value_1);
    let _e96 = (*value_1);
    let _e98 = all((_e95 == _e96));
    phi_78_ = _e98;
    if _e98 {
        let _e99 = (*value_1);
        phi_78_ = all((abs(_e99) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e104 = phi_78_;
    return _e104;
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
    let _e106 = temporalOutcome_1;
    let _e107 = (_e106 != 1u);
    phi_117_ = _e107;
    if !(_e107) {
        let _e109 = temporalCurrentClip_1;
        param = _e109;
        let _e110 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e110);
    }
    let _e113 = phi_117_;
    phi_126_ = _e113;
    if !(_e113) {
        let _e115 = temporalPreviousClip_1;
        param_1 = _e115;
        let _e116 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e116);
    }
    let _e119 = phi_126_;
    phi_136_ = _e119;
    if !(_e119) {
        let _e122 = temporalCurrentClip_1[3u];
        phi_136_ = (_e122 <= 0.000001f);
    }
    let _e125 = phi_136_;
    phi_143_ = _e125;
    if !(_e125) {
        let _e128 = temporalPreviousClip_1[3u];
        phi_143_ = (_e128 <= 0.000001f);
    }
    let _e131 = phi_143_;
    if _e131 {
        return;
    }
    let _e132 = temporalCurrentClip_1;
    let _e135 = temporalCurrentClip_1[3u];
    currentNdc = (_e132.xy / vec2(_e135));
    let _e138 = temporalPreviousClip_1;
    let _e141 = temporalPreviousClip_1[3u];
    previousNdc = (_e138.xy / vec2(_e141));
    let _e144 = currentNdc;
    param_2 = _e144;
    let _e145 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e146 = !(_e145);
    phi_172_ = _e146;
    if !(_e146) {
        let _e148 = previousNdc;
        param_3 = _e148;
        let _e149 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e149);
    }
    let _e152 = phi_172_;
    if _e152 {
        return;
    }
    let _e153 = currentNdc;
    currentUv = ((_e153 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e156 = previousNdc;
    previousUv = ((_e156 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e159 = currentUv;
    let _e160 = previousUv;
    velocity = (_e159 - _e160);
    let _e162 = velocity;
    param_4 = _e162;
    let _e163 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e163) {
        return;
    }
    let _e165 = velocity;
    out_temporal_velocity = _e165;
    let _e166 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e166, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e97 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e97 + 0.5f));
    let _e102 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e104 = fogType;
    let _e107 = fogType;
    return (((_e102 > 0.5f) && (_e104 >= 1i)) && (_e107 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e97 = wired_advanced_fog_enabled_u0028_();
    if !(_e97) {
        return 0f;
    }
    let _e100 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e100, 0.000001f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e105 + 0.5f));
    let _e108 = fogType_1;
    if (_e108 == 1i) {
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e112 <= 0f) {
            return 0f;
        }
        let _e114 = viewDepth;
        let _e117 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e114 / _e117), 0f, 1f);
    }
    let _e122 = unnamed.advancedFogColorDensity[3u];
    let _e124 = viewDepth;
    opticalDepth = (max(_e122, 0f) * _e124);
    let _e126 = fogType_1;
    if (_e126 == 2i) {
        let _e128 = opticalDepth;
        return clamp((1f - exp(-(_e128))), 0f, 1f);
    }
    let _e133 = opticalDepth;
    let _e134 = opticalDepth;
    return clamp((1f - exp(-((_e133 * _e134)))), 0f, 1f);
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
        let _e103 = c;
        if (_e103 < 3i) {
            let _e105 = c;
            let _e108 = unnamed.cascadeMVP[_e105];
            let _e109 = (*worldPos);
            p = (_e108 * vec4<f32>(_e109.x, _e109.y, _e109.z, 1f)).xyz;
            let _e117 = p[0u];
            let _e120 = p[1u];
            let _e123 = (max(abs(_e117), abs(_e120)) >= 0.99f);
            phi_467_ = _e123;
            if !(_e123) {
                let _e126 = p[2u];
                phi_467_ = (_e126 <= 0f);
            }
            let _e129 = phi_467_;
            phi_474_ = _e129;
            if !(_e129) {
                let _e132 = p[2u];
                phi_474_ = (_e132 >= 1f);
            }
            let _e135 = phi_474_;
            if _e135 {
                continue;
            }
            let _e136 = c;
            (*outCascade) = _e136;
            let _e137 = p;
            let _e142 = vec2<i32>(((_e137.xy * 128f) + vec2(128f)));
            let _e143 = c;
            xy = vec3<i32>(_e142.x, _e142.y, _e143);
            let _e148 = p[2u];
            let _e149 = c;
            let _e150 = c;
            z = (_e148 - ((1.5f + (f32((_e149 * _e150)) * 2f)) / 8192f));
            let _e157 = xy;
            let _e163 = textureLoad(shadowMap, vec2<i32>(_e157.x, _e157.y), i32(_e157.z), 0i);
            let _e165 = z;
            world = select(1f, 0.88f, (_e163.x < _e165));
            let _e168 = xy;
            let _e169 = (_e168 + vec3<i32>(256i, 0i, 0i));
            let _e175 = textureLoad(shadowMap, vec2<i32>(_e169.x, _e169.y), i32(_e169.z), 0i);
            let _e177 = z;
            model = select(1f, 0.48f, (_e175.x < _e177));
            let _e180 = world;
            let _e181 = model;
            return (_e180 * _e181);
        } else {
            break;
        }
        continuing {
            let _e183 = c;
            c = (_e183 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e100 = (*rgb);
    let _e101 = shadowData_1;
    param_5 = _e101.xyz;
    let _e104 = shadowData_1[3u];
    param_6 = _e104;
    let _e105 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e106 = param_7;
    ignoredCascade = _e106;
    return (_e100 * _e105);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;

    if override_type_3_ {
        let _e99 = (*rgb_1);
        param_8 = _e99;
        let _e100 = frag_tex_coord0_1;
        param_9 = _e100;
        let _e101 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e101;
    }
    if override_type_3_1 {
        let _e102 = (*rgb_1);
        param_10 = _e102;
        let _e103 = frag_tex_coord1_1;
        param_11 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_10), (&param_11));
        return _e104;
    }
    let _e105 = (*rgb_1);
    return _e105;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e97 = (*rgb_2);
    let _e100 = unnamed.worldLightParams[0u];
    boosted = (_e97 * _e100);
    let _e103 = boosted[0u];
    let _e105 = boosted[1u];
    let _e107 = boosted[2u];
    peak = max(_e103, max(_e105, _e107));
    let _e110 = peak;
    if (_e110 > 1f) {
        let _e112 = peak;
        let _e113 = boosted;
        boosted = (_e113 / vec3(_e112));
    }
    let _e116 = boosted;
    return _e116;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e98 = (*c_1);
    (*c_1) = max(_e98, vec3<f32>(0f, 0f, 0f));
    let _e100 = (*c_1);
    cutoff = (_e100 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e102 = (*c_1);
    lo = (_e102 / vec3(12.92f));
    let _e105 = (*c_1);
    hi = pow(((_e105 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e110 = hi;
    let _e111 = lo;
    let _e112 = cutoff;
    return mix(_e110, _e111, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e112));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;

    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e122 = (*uv);
    let _e123 = textureSample(wired_bindless_images[(_e107 & 4095u)], wired_bindless_samplers[((_e117 >> bitcast<u32>(12i)) & 255u)], _e122);
    c_2 = _e123;
    let _e124 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e124))) == 0i) {
        let _e129 = c_2;
        param_12 = _e129.xyz;
        let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e131.x;
        c_2[1u] = _e131.y;
        c_2[2u] = _e131.z;
    }
    let _e138 = (*slot);
    if (lightmap_slot == (_e138 + 1i)) {
        let _e141 = c_2;
        param_13 = _e141.xyz;
        let _e143 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e143.x;
        c_2[1u] = _e143.y;
        c_2[2u] = _e143.z;
    }
    let _e150 = c_2;
    return _e150;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var sampledColor1_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_20: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_21: f32;
    var param_22: vec4<f32>;

    let _e118 = unnamed.packed_indices[0i][3u];
    let _e124 = unnamed.packed_indices[0i][3u];
    let _e129 = fog_tex_coord_1;
    let _e130 = textureSample(wired_bindless_images[(_e118 & 4095u)], wired_bindless_samplers[((_e124 >> bitcast<u32>(12i)) & 255u)], _e129);
    fog = _e130;
    param_14 = 0u;
    let _e131 = frag_tex_coord0_1;
    param_15 = _e131;
    param_16 = 0i;
    let _e132 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor0_ = _e132;
    param_17 = 1u;
    let _e133 = frag_tex_coord1_1;
    param_18 = _e133;
    param_19 = 1i;
    let _e134 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor1_ = _e134;
    let _e135 = sampledColor0_;
    color0_ = _e135;
    if override_type_3_2 {
        let _e136 = sampledColor1_;
        color1_ = _e136;
        let _e137 = color0_;
        let _e139 = color1_;
        let _e141 = (_e137.xyz + _e139.xyz);
        let _e143 = color0_[3u];
        let _e145 = color1_[3u];
        base = vec4<f32>(_e141.x, _e141.y, _e141.z, (_e143 * _e145));
    } else {
        if override_type_3_3 {
            let _e151 = sampledColor1_;
            color1_1 = _e151;
            let _e152 = color0_;
            let _e154 = color1_1;
            let _e156 = (_e152.xyz + _e154.xyz);
            let _e158 = color0_[3u];
            let _e160 = color1_1[3u];
            base = vec4<f32>(_e156.x, _e156.y, _e156.z, (_e158 * _e160));
        } else {
            let _e166 = sampledColor1_;
            color1_2 = _e166;
            let _e167 = color0_;
            let _e169 = color1_2;
            let _e171 = (_e167.xyz * _e169.xyz);
            base[0u] = _e171.x;
            base[1u] = _e171.y;
            base[2u] = _e171.z;
            let _e179 = color0_[3u];
            let _e181 = color1_2[3u];
            base[3u] = (_e179 * _e181);
        }
    }
    let _e184 = base;
    param_20 = _e184.xyz;
    let _e186 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_20));
    base[0u] = _e186.x;
    base[1u] = _e186.y;
    base[2u] = _e186.z;
    if override_type_3_4 {
        let _e195 = unnamed.worldLightParams[1u];
        wetness = clamp(_e195, 0f, 1f);
        let _e199 = unnamed.worldLightParams[2u];
        frost = clamp(_e199, 0f, 1f);
        let _e201 = base;
        luminance = dot(_e201.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e204 = wetness;
        let _e206 = base;
        let _e208 = (_e206.xyz * mix(1f, 0.82f, _e204));
        base[0u] = _e208.x;
        base[1u] = _e208.y;
        base[2u] = _e208.z;
        let _e215 = base;
        let _e217 = luminance;
        let _e219 = luminance;
        let _e221 = luminance;
        let _e223 = frost;
        let _e226 = mix(_e215.xyz, vec3<f32>((_e217 * 0.88f), (_e219 * 0.94f), _e221), vec3((_e223 * 0.55f)));
        base[0u] = _e226.x;
        base[1u] = _e226.y;
        base[2u] = _e226.z;
    }
    let _e235 = unnamed.materialFactors[0u];
    if (_e235 >= 0f) {
        let _e238 = unnamed.materialBaseColor;
        let _e239 = base;
        base = (_e239 * _e238);
    }
    let _e241 = color0_;
    let _e244 = unnamed.emissionRadiance;
    let _e247 = base;
    let _e249 = (_e247.xyz + (_e241.xyz * _e244.xyz));
    base[0u] = _e249.x;
    base[1u] = _e249.y;
    base[2u] = _e249.z;
    let _e256 = wired_advanced_fog_enabled_u0028_();
    if _e256 {
        let _e257 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e257;
        if override_type_3_5 {
            let _e258 = fogAmount;
            let _e260 = base;
            let _e262 = (_e260.xyz * (1f - _e258));
            base[0u] = _e262.x;
            base[1u] = _e262.y;
            base[2u] = _e262.z;
        } else {
            if override_type_3_6 {
                let _e269 = fogAmount;
                let _e271 = base;
                base = (_e271 * (1f - _e269));
            } else {
                if override_type_3_7 {
                    let _e273 = fogAmount;
                    let _e276 = base[3u];
                    base[3u] = (_e276 * (1f - _e273));
                } else {
                    let _e279 = base;
                    let _e282 = unnamed.advancedFogColorDensity;
                    let _e284 = fogAmount;
                    let _e286 = mix(_e279.xyz, _e282.xyz, vec3(_e284));
                    base[0u] = _e286.x;
                    base[1u] = _e286.y;
                    base[2u] = _e286.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e293 = base;
            let _e296 = fog[3u];
            let _e298 = (_e293.xyz * (1f - _e296));
            base[0u] = _e298.x;
            base[1u] = _e298.y;
            base[2u] = _e298.z;
        } else {
            if override_type_3_9 {
                let _e305 = base;
                let _e307 = fog[3u];
                base = (_e305 * (1f - _e307));
            } else {
                if override_type_3_10 {
                    let _e311 = base[3u];
                    let _e313 = fog[3u];
                    base[3u] = (_e311 * (1f - _e313));
                } else {
                    let _e317 = base;
                    let _e318 = fog;
                    let _e320 = unnamed.fogColor;
                    let _e323 = fog[3u];
                    base = mix(_e317, (_e318 * _e320), vec4(_e323));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e327 = base[3u];
        if (_e327 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e329 = base;
            let _e331 = base;
            if (dot(_e329.xyz, _e331.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e335 = base;
    out_color = _e335;
    param_21 = 1f;
    let _e336 = base;
    param_22 = _e336;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_21), (&param_22));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
