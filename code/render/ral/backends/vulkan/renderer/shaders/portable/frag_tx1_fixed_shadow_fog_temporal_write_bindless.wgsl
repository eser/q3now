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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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

    let _e97 = (*value);
    let _e98 = (*value);
    let _e100 = all((_e97 == _e98));
    phi_93_ = _e100;
    if _e100 {
        let _e101 = (*value);
        phi_93_ = all((abs(_e101) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e106 = phi_93_;
    return _e106;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e97 = (*value_1);
    let _e98 = (*value_1);
    let _e100 = all((_e97 == _e98));
    phi_78_ = _e100;
    if _e100 {
        let _e101 = (*value_1);
        phi_78_ = all((abs(_e101) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e106 = phi_78_;
    return _e106;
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
    let _e108 = temporalOutcome_1;
    let _e109 = (_e108 != 1u);
    phi_117_ = _e109;
    if !(_e109) {
        let _e111 = temporalCurrentClip_1;
        param = _e111;
        let _e112 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e112);
    }
    let _e115 = phi_117_;
    phi_126_ = _e115;
    if !(_e115) {
        let _e117 = temporalPreviousClip_1;
        param_1 = _e117;
        let _e118 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e118);
    }
    let _e121 = phi_126_;
    phi_136_ = _e121;
    if !(_e121) {
        let _e124 = temporalCurrentClip_1[3u];
        phi_136_ = (_e124 <= 0.000001f);
    }
    let _e127 = phi_136_;
    phi_143_ = _e127;
    if !(_e127) {
        let _e130 = temporalPreviousClip_1[3u];
        phi_143_ = (_e130 <= 0.000001f);
    }
    let _e133 = phi_143_;
    if _e133 {
        return;
    }
    let _e134 = temporalCurrentClip_1;
    let _e137 = temporalCurrentClip_1[3u];
    currentNdc = (_e134.xy / vec2(_e137));
    let _e140 = temporalPreviousClip_1;
    let _e143 = temporalPreviousClip_1[3u];
    previousNdc = (_e140.xy / vec2(_e143));
    let _e146 = currentNdc;
    param_2 = _e146;
    let _e147 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e148 = !(_e147);
    phi_172_ = _e148;
    if !(_e148) {
        let _e150 = previousNdc;
        param_3 = _e150;
        let _e151 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e151);
    }
    let _e154 = phi_172_;
    if _e154 {
        return;
    }
    let _e155 = currentNdc;
    currentUv = ((_e155 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e158 = previousNdc;
    previousUv = ((_e158 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e161 = currentUv;
    let _e162 = previousUv;
    velocity = (_e161 - _e162);
    let _e164 = velocity;
    param_4 = _e164;
    let _e165 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e165) {
        return;
    }
    let _e167 = velocity;
    out_temporal_velocity = _e167;
    let _e168 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e168, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e99 + 0.5f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e106 = fogType;
    let _e109 = fogType;
    return (((_e104 > 0.5f) && (_e106 >= 1i)) && (_e109 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e99 = wired_advanced_fog_enabled_u0028_();
    if !(_e99) {
        return 0f;
    }
    let _e102 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e102, 0.000001f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e107 + 0.5f));
    let _e110 = fogType_1;
    if (_e110 == 1i) {
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e114 <= 0f) {
            return 0f;
        }
        let _e116 = viewDepth;
        let _e119 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e116 / _e119), 0f, 1f);
    }
    let _e124 = unnamed.advancedFogColorDensity[3u];
    let _e126 = viewDepth;
    opticalDepth = (max(_e124, 0f) * _e126);
    let _e128 = fogType_1;
    if (_e128 == 2i) {
        let _e130 = opticalDepth;
        return clamp((1f - exp(-(_e130))), 0f, 1f);
    }
    let _e135 = opticalDepth;
    let _e136 = opticalDepth;
    return clamp((1f - exp(-((_e135 * _e136)))), 0f, 1f);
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
        let _e105 = c;
        if (_e105 < 3i) {
            let _e107 = c;
            let _e110 = unnamed.cascadeMVP[_e107];
            let _e111 = (*worldPos);
            p = (_e110 * vec4<f32>(_e111.x, _e111.y, _e111.z, 1f)).xyz;
            let _e119 = p[0u];
            let _e122 = p[1u];
            let _e125 = (max(abs(_e119), abs(_e122)) >= 0.99f);
            phi_467_ = _e125;
            if !(_e125) {
                let _e128 = p[2u];
                phi_467_ = (_e128 <= 0f);
            }
            let _e131 = phi_467_;
            phi_474_ = _e131;
            if !(_e131) {
                let _e134 = p[2u];
                phi_474_ = (_e134 >= 1f);
            }
            let _e137 = phi_474_;
            if _e137 {
                continue;
            }
            let _e138 = c;
            (*outCascade) = _e138;
            let _e139 = p;
            let _e144 = vec2<i32>(((_e139.xy * 128f) + vec2(128f)));
            let _e145 = c;
            xy = vec3<i32>(_e144.x, _e144.y, _e145);
            let _e150 = p[2u];
            let _e151 = c;
            let _e152 = c;
            z = (_e150 - ((1.5f + (f32((_e151 * _e152)) * 2f)) / 8192f));
            let _e159 = xy;
            let _e165 = textureLoad(shadowMap, vec2<i32>(_e159.x, _e159.y), i32(_e159.z), 0i);
            let _e167 = z;
            world = select(1f, 0.88f, (_e165.x < _e167));
            let _e170 = xy;
            let _e171 = (_e170 + vec3<i32>(256i, 0i, 0i));
            let _e177 = textureLoad(shadowMap, vec2<i32>(_e171.x, _e171.y), i32(_e171.z), 0i);
            let _e179 = z;
            model = select(1f, 0.48f, (_e177.x < _e179));
            let _e182 = world;
            let _e183 = model;
            return (_e182 * _e183);
        } else {
            break;
        }
        continuing {
            let _e185 = c;
            c = (_e185 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e102 = (*rgb);
    let _e103 = shadowData_1;
    param_5 = _e103.xyz;
    let _e106 = shadowData_1[3u];
    param_6 = _e106;
    let _e107 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e108 = param_7;
    ignoredCascade = _e108;
    return (_e102 * _e107);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;
    var param_10: vec3<f32>;
    var param_11: vec2<f32>;

    if override_type_3_ {
        let _e101 = (*rgb_1);
        param_8 = _e101;
        let _e102 = frag_tex_coord0_1;
        param_9 = _e102;
        let _e103 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e103;
    }
    if override_type_3_1 {
        let _e104 = (*rgb_1);
        param_10 = _e104;
        let _e105 = frag_tex_coord1_1;
        param_11 = _e105;
        let _e106 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_10), (&param_11));
        return _e106;
    }
    let _e107 = (*rgb_1);
    return _e107;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e99 = (*rgb_2);
    let _e102 = unnamed.worldLightParams[0u];
    boosted = (_e99 * _e102);
    let _e105 = boosted[0u];
    let _e107 = boosted[1u];
    let _e109 = boosted[2u];
    peak = max(_e105, max(_e107, _e109));
    let _e112 = peak;
    if (_e112 > 1f) {
        let _e114 = peak;
        let _e115 = boosted;
        boosted = (_e115 / vec3(_e114));
    }
    let _e118 = boosted;
    return _e118;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e100 = (*c_1);
    (*c_1) = max(_e100, vec3<f32>(0f, 0f, 0f));
    let _e102 = (*c_1);
    cutoff = (_e102 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e104 = (*c_1);
    lo = (_e104 / vec3(12.92f));
    let _e107 = (*c_1);
    hi = pow(((_e107 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e112 = hi;
    let _e113 = lo;
    let _e114 = cutoff;
    return mix(_e112, _e113, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e114));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;

    let _e102 = (*role);
    let _e104 = (*role);
    let _e109 = unnamed.packed_indices[(_e102 / 4u)][(_e104 % 4u)];
    let _e112 = (*role);
    let _e114 = (*role);
    let _e119 = unnamed.packed_indices[(_e112 / 4u)][(_e114 % 4u)];
    let _e124 = (*uv);
    let _e125 = textureSample(wired_bindless_images[(_e109 & 4095u)], wired_bindless_samplers[((_e119 >> bitcast<u32>(12i)) & 255u)], _e124);
    c_2 = _e125;
    let _e126 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e126))) == 0i) {
        let _e131 = c_2;
        param_12 = _e131.xyz;
        let _e133 = sRGBToLinear_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e133.x;
        c_2[1u] = _e133.y;
        c_2[2u] = _e133.z;
    }
    let _e140 = (*slot);
    if (lightmap_slot == (_e140 + 1i)) {
        let _e143 = c_2;
        param_13 = _e143.xyz;
        let _e145 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e145.x;
        c_2[1u] = _e145.y;
        c_2[2u] = _e145.z;
    }
    let _e152 = c_2;
    return _e152;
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
    var frag_color: vec4<f32>;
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

    let _e121 = unnamed.packed_indices[0i][3u];
    let _e127 = unnamed.packed_indices[0i][3u];
    let _e132 = fog_tex_coord_1;
    let _e133 = textureSample(wired_bindless_images[(_e121 & 4095u)], wired_bindless_samplers[((_e127 >> bitcast<u32>(12i)) & 255u)], _e132);
    fog = _e133;
    param_14 = 0u;
    let _e134 = frag_tex_coord0_1;
    param_15 = _e134;
    param_16 = 0i;
    let _e135 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor0_ = _e135;
    param_17 = 1u;
    let _e136 = frag_tex_coord1_1;
    param_18 = _e136;
    param_19 = 1i;
    let _e137 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor1_ = _e137;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e142 = sampledColor0_;
    let _e143 = frag_color;
    color0_ = (_e142 * _e143);
    if override_type_3_2 {
        let _e145 = sampledColor1_;
        color1_ = _e145;
        let _e146 = color0_;
        let _e148 = color1_;
        let _e150 = (_e146.xyz + _e148.xyz);
        let _e152 = color0_[3u];
        let _e154 = color1_[3u];
        base = vec4<f32>(_e150.x, _e150.y, _e150.z, (_e152 * _e154));
    } else {
        if override_type_3_3 {
            let _e160 = sampledColor1_;
            let _e161 = frag_color;
            color1_1 = (_e160 * _e161);
            let _e163 = color0_;
            let _e165 = color1_1;
            let _e167 = (_e163.xyz + _e165.xyz);
            let _e169 = color0_[3u];
            let _e171 = color1_1[3u];
            base = vec4<f32>(_e167.x, _e167.y, _e167.z, (_e169 * _e171));
        } else {
            let _e177 = sampledColor1_;
            let _e178 = frag_color;
            color1_2 = (_e177 * _e178);
            let _e180 = color0_;
            let _e182 = color1_2;
            let _e184 = (_e180.xyz * _e182.xyz);
            base[0u] = _e184.x;
            base[1u] = _e184.y;
            base[2u] = _e184.z;
            let _e192 = color0_[3u];
            let _e194 = color1_2[3u];
            base[3u] = (_e192 * _e194);
        }
    }
    let _e197 = base;
    param_20 = _e197.xyz;
    let _e199 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_20));
    base[0u] = _e199.x;
    base[1u] = _e199.y;
    base[2u] = _e199.z;
    if override_type_3_4 {
        let _e208 = unnamed.worldLightParams[1u];
        wetness = clamp(_e208, 0f, 1f);
        let _e212 = unnamed.worldLightParams[2u];
        frost = clamp(_e212, 0f, 1f);
        let _e214 = base;
        luminance = dot(_e214.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e217 = wetness;
        let _e219 = base;
        let _e221 = (_e219.xyz * mix(1f, 0.82f, _e217));
        base[0u] = _e221.x;
        base[1u] = _e221.y;
        base[2u] = _e221.z;
        let _e228 = base;
        let _e230 = luminance;
        let _e232 = luminance;
        let _e234 = luminance;
        let _e236 = frost;
        let _e239 = mix(_e228.xyz, vec3<f32>((_e230 * 0.88f), (_e232 * 0.94f), _e234), vec3((_e236 * 0.55f)));
        base[0u] = _e239.x;
        base[1u] = _e239.y;
        base[2u] = _e239.z;
    }
    let _e248 = unnamed.materialFactors[0u];
    if (_e248 >= 0f) {
        let _e251 = unnamed.materialBaseColor;
        let _e252 = base;
        base = (_e252 * _e251);
    }
    let _e254 = color0_;
    let _e257 = unnamed.emissionRadiance;
    let _e260 = base;
    let _e262 = (_e260.xyz + (_e254.xyz * _e257.xyz));
    base[0u] = _e262.x;
    base[1u] = _e262.y;
    base[2u] = _e262.z;
    let _e269 = wired_advanced_fog_enabled_u0028_();
    if _e269 {
        let _e270 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e270;
        if override_type_3_5 {
            let _e271 = fogAmount;
            let _e273 = base;
            let _e275 = (_e273.xyz * (1f - _e271));
            base[0u] = _e275.x;
            base[1u] = _e275.y;
            base[2u] = _e275.z;
        } else {
            if override_type_3_6 {
                let _e282 = fogAmount;
                let _e284 = base;
                base = (_e284 * (1f - _e282));
            } else {
                if override_type_3_7 {
                    let _e286 = fogAmount;
                    let _e289 = base[3u];
                    base[3u] = (_e289 * (1f - _e286));
                } else {
                    let _e292 = base;
                    let _e295 = unnamed.advancedFogColorDensity;
                    let _e297 = fogAmount;
                    let _e299 = mix(_e292.xyz, _e295.xyz, vec3(_e297));
                    base[0u] = _e299.x;
                    base[1u] = _e299.y;
                    base[2u] = _e299.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e306 = base;
            let _e309 = fog[3u];
            let _e311 = (_e306.xyz * (1f - _e309));
            base[0u] = _e311.x;
            base[1u] = _e311.y;
            base[2u] = _e311.z;
        } else {
            if override_type_3_9 {
                let _e318 = base;
                let _e320 = fog[3u];
                base = (_e318 * (1f - _e320));
            } else {
                if override_type_3_10 {
                    let _e324 = base[3u];
                    let _e326 = fog[3u];
                    base[3u] = (_e324 * (1f - _e326));
                } else {
                    let _e330 = base;
                    let _e331 = fog;
                    let _e333 = unnamed.fogColor;
                    let _e336 = fog[3u];
                    base = mix(_e330, (_e331 * _e333), vec4(_e336));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e340 = base[3u];
        if (_e340 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e342 = base;
            let _e344 = base;
            if (dot(_e342.xyz, _e344.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e348 = base;
    out_color = _e348;
    param_21 = 1f;
    let _e349 = base;
    param_22 = _e349;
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
