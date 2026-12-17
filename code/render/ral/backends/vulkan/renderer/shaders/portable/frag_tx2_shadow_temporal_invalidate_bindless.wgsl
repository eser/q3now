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
override override_type_6_: bool = (lightmap_slot == 1i);
override override_type_6_1: bool = (lightmap_slot == 2i);
override override_type_6_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_6_3: bool = (tex_mode == 1i);
override override_type_6_4: bool = (tex_mode == 2i);
override override_type_6_5: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_6: bool = (discard_mode == 1i);
override override_type_6_7: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e87 = (*sceneColor)[0u];
    let _e89 = (*sceneColor)[1u];
    let _e91 = (*sceneColor)[2u];
    let _e96 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e87, max(_e89, _e91)), 0f, 1f), 0f, 0f, clamp(_e96, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e87 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e87 + 0.5f));
    let _e92 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e94 = fogType;
    let _e97 = fogType;
    return (((_e92 > 0.5f) && (_e94 >= 1i)) && (_e97 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e87 = wired_advanced_fog_enabled_u0028_();
    if !(_e87) {
        return 0f;
    }
    let _e90 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e90, 0.000001f));
    let _e95 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e95 + 0.5f));
    let _e98 = fogType_1;
    if (_e98 == 1i) {
        let _e102 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e102 <= 0f) {
            return 0f;
        }
        let _e104 = viewDepth;
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e104 / _e107), 0f, 1f);
    }
    let _e112 = unnamed.advancedFogColorDensity[3u];
    let _e114 = viewDepth;
    opticalDepth = (max(_e112, 0f) * _e114);
    let _e116 = fogType_1;
    if (_e116 == 2i) {
        let _e118 = opticalDepth;
        return clamp((1f - exp(-(_e118))), 0f, 1f);
    }
    let _e123 = opticalDepth;
    let _e124 = opticalDepth;
    return clamp((1f - exp(-((_e123 * _e124)))), 0f, 1f);
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_349_: bool;
    var phi_356_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e93 = c;
        if (_e93 < 3i) {
            let _e95 = c;
            let _e98 = unnamed.cascadeMVP[_e95];
            let _e99 = (*worldPos);
            p = (_e98 * vec4<f32>(_e99.x, _e99.y, _e99.z, 1f)).xyz;
            let _e107 = p[0u];
            let _e110 = p[1u];
            let _e113 = (max(abs(_e107), abs(_e110)) >= 0.99f);
            phi_349_ = _e113;
            if !(_e113) {
                let _e116 = p[2u];
                phi_349_ = (_e116 <= 0f);
            }
            let _e119 = phi_349_;
            phi_356_ = _e119;
            if !(_e119) {
                let _e122 = p[2u];
                phi_356_ = (_e122 >= 1f);
            }
            let _e125 = phi_356_;
            if _e125 {
                continue;
            }
            let _e126 = c;
            (*outCascade) = _e126;
            let _e127 = p;
            let _e132 = vec2<i32>(((_e127.xy * 128f) + vec2(128f)));
            let _e133 = c;
            xy = vec3<i32>(_e132.x, _e132.y, _e133);
            let _e138 = p[2u];
            let _e139 = c;
            let _e140 = c;
            z = (_e138 - ((1.5f + (f32((_e139 * _e140)) * 2f)) / 8192f));
            let _e147 = xy;
            let _e153 = textureLoad(shadowMap, vec2<i32>(_e147.x, _e147.y), i32(_e147.z), 0i);
            let _e155 = z;
            world = select(1f, 0.88f, (_e153.x < _e155));
            let _e158 = xy;
            let _e159 = (_e158 + vec3<i32>(256i, 0i, 0i));
            let _e165 = textureLoad(shadowMap, vec2<i32>(_e159.x, _e159.y), i32(_e159.z), 0i);
            let _e167 = z;
            model = select(1f, 0.48f, (_e165.x < _e167));
            let _e170 = world;
            let _e171 = model;
            return (_e170 * _e171);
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
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e90 = (*rgb);
    let _e91 = shadowData_1;
    param = _e91.xyz;
    let _e94 = shadowData_1[3u];
    param_1 = _e94;
    let _e95 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e96 = param_2;
    ignoredCascade = _e96;
    return (_e90 * _e95);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_6_ {
        let _e91 = (*rgb_1);
        param_3 = _e91;
        let _e92 = frag_tex_coord0_1;
        param_4 = _e92;
        let _e93 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e93;
    }
    if override_type_6_1 {
        let _e94 = (*rgb_1);
        param_5 = _e94;
        let _e95 = frag_tex_coord1_1;
        param_6 = _e95;
        let _e96 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e96;
    }
    if override_type_6_2 {
        let _e97 = (*rgb_1);
        param_7 = _e97;
        let _e98 = frag_tex_coord2_1;
        param_8 = _e98;
        let _e99 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e99;
    }
    let _e100 = (*rgb_1);
    return _e100;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e87 = (*rgb_2);
    let _e90 = unnamed.worldLightParams[0u];
    boosted = (_e87 * _e90);
    let _e93 = boosted[0u];
    let _e95 = boosted[1u];
    let _e97 = boosted[2u];
    peak = max(_e93, max(_e95, _e97));
    let _e100 = peak;
    if (_e100 > 1f) {
        let _e102 = peak;
        let _e103 = boosted;
        boosted = (_e103 / vec3(_e102));
    }
    let _e106 = boosted;
    return _e106;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e88 = (*c_1);
    (*c_1) = max(_e88, vec3<f32>(0f, 0f, 0f));
    let _e90 = (*c_1);
    cutoff = (_e90 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e92 = (*c_1);
    lo = (_e92 / vec3(12.92f));
    let _e95 = (*c_1);
    hi = pow(((_e95 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e100 = hi;
    let _e101 = lo;
    let _e102 = cutoff;
    return mix(_e100, _e101, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e102));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e90 = (*role);
    let _e92 = (*role);
    let _e97 = unnamed.packed_indices[(_e90 / 4u)][(_e92 % 4u)];
    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e112 = (*uv);
    let _e113 = textureSample(wired_bindless_images[(_e97 & 4095u)], wired_bindless_samplers[((_e107 >> bitcast<u32>(12i)) & 255u)], _e112);
    c_2 = _e113;
    let _e114 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e114))) == 0i) {
        let _e119 = c_2;
        param_9 = _e119.xyz;
        let _e121 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e121.x;
        c_2[1u] = _e121.y;
        c_2[2u] = _e121.z;
    }
    let _e128 = (*slot);
    if (lightmap_slot == (_e128 + 1i)) {
        let _e131 = c_2;
        param_10 = _e131.xyz;
        let _e133 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e133.x;
        c_2[1u] = _e133.y;
        c_2[2u] = _e133.z;
    }
    let _e140 = c_2;
    return _e140;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_11: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var sampledColor1_: vec4<f32>;
    var param_15: u32;
    var param_16: vec2<f32>;
    var param_17: i32;
    var sampledColor2_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_21: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_22: f32;
    var param_23: vec4<f32>;

    let _e113 = frag_color0In_1;
    param_11 = _e113.xyz;
    let _e115 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e117 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e115.x, _e115.y, _e115.z, _e117);
    param_12 = 0u;
    let _e122 = frag_tex_coord0_1;
    param_13 = _e122;
    param_14 = 0i;
    let _e123 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e123;
    param_15 = 1u;
    let _e124 = frag_tex_coord1_1;
    param_16 = _e124;
    param_17 = 1i;
    let _e125 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor1_ = _e125;
    param_18 = 2u;
    let _e126 = frag_tex_coord2_1;
    param_19 = _e126;
    param_20 = 2i;
    let _e127 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor2_ = _e127;
    let _e128 = sampledColor0_;
    let _e129 = frag_color0_;
    color0_ = (_e128 * _e129);
    if override_type_6_3 {
        let _e131 = sampledColor1_;
        color1_ = _e131;
        let _e132 = sampledColor2_;
        color2_ = _e132;
        let _e133 = color0_;
        let _e135 = color1_;
        let _e138 = color2_;
        let _e140 = ((_e133.xyz + _e135.xyz) + _e138.xyz);
        let _e142 = color0_[3u];
        let _e144 = color1_[3u];
        let _e147 = color2_[3u];
        base = vec4<f32>(_e140.x, _e140.y, _e140.z, ((_e142 * _e144) * _e147));
    } else {
        if override_type_6_4 {
            let _e153 = sampledColor1_;
            let _e154 = frag_color0_;
            color1_1 = (_e153 * _e154);
            let _e156 = sampledColor2_;
            let _e157 = frag_color0_;
            color2_1 = (_e156 * _e157);
            let _e159 = color0_;
            let _e161 = color1_1;
            let _e164 = color2_1;
            let _e166 = ((_e159.xyz + _e161.xyz) + _e164.xyz);
            let _e168 = color0_[3u];
            let _e170 = color1_1[3u];
            let _e173 = color2_1[3u];
            base = vec4<f32>(_e166.x, _e166.y, _e166.z, ((_e168 * _e170) * _e173));
        } else {
            let _e179 = sampledColor1_;
            color1_2 = _e179;
            let _e180 = sampledColor2_;
            color2_2 = _e180;
            let _e181 = color0_;
            let _e183 = color1_2;
            let _e186 = color2_2;
            let _e188 = ((_e181.xyz * _e183.xyz) * _e186.xyz);
            base[0u] = _e188.x;
            base[1u] = _e188.y;
            base[2u] = _e188.z;
            let _e196 = color0_[3u];
            let _e198 = color1_2[3u];
            let _e201 = color2_2[3u];
            base[3u] = ((_e196 * _e198) * _e201);
        }
    }
    let _e204 = base;
    param_21 = _e204.xyz;
    let _e206 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_21));
    base[0u] = _e206.x;
    base[1u] = _e206.y;
    base[2u] = _e206.z;
    if override_type_6_5 {
        let _e215 = unnamed.worldLightParams[1u];
        wetness = clamp(_e215, 0f, 1f);
        let _e219 = unnamed.worldLightParams[2u];
        frost = clamp(_e219, 0f, 1f);
        let _e221 = base;
        luminance = dot(_e221.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e224 = wetness;
        let _e226 = base;
        let _e228 = (_e226.xyz * mix(1f, 0.82f, _e224));
        base[0u] = _e228.x;
        base[1u] = _e228.y;
        base[2u] = _e228.z;
        let _e235 = base;
        let _e237 = luminance;
        let _e239 = luminance;
        let _e241 = luminance;
        let _e243 = frost;
        let _e246 = mix(_e235.xyz, vec3<f32>((_e237 * 0.88f), (_e239 * 0.94f), _e241), vec3((_e243 * 0.55f)));
        base[0u] = _e246.x;
        base[1u] = _e246.y;
        base[2u] = _e246.z;
    }
    let _e255 = unnamed.materialFactors[0u];
    if (_e255 >= 0f) {
        let _e258 = unnamed.materialBaseColor;
        let _e259 = base;
        base = (_e259 * _e258);
    }
    let _e261 = color0_;
    let _e264 = unnamed.emissionRadiance;
    let _e267 = base;
    let _e269 = (_e267.xyz + (_e261.xyz * _e264.xyz));
    base[0u] = _e269.x;
    base[1u] = _e269.y;
    base[2u] = _e269.z;
    let _e276 = wired_advanced_fog_enabled_u0028_();
    if _e276 {
        let _e277 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e277;
        let _e278 = base;
        let _e281 = unnamed.advancedFogColorDensity;
        let _e283 = fogAmount;
        let _e285 = mix(_e278.xyz, _e281.xyz, vec3(_e283));
        base[0u] = _e285.x;
        base[1u] = _e285.y;
        base[2u] = _e285.z;
    }
    if override_type_6_6 {
        let _e293 = base[3u];
        if (_e293 == 0f) {
            discard;
        }
    } else {
        if override_type_6_7 {
            let _e295 = base;
            let _e297 = base;
            if (dot(_e295.xyz, _e297.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e301 = base;
    out_color = _e301;
    param_22 = 1f;
    let _e302 = base;
    param_23 = _e302;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_22), (&param_23));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
