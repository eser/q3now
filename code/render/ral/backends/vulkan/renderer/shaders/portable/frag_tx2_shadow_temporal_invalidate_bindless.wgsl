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
    let _e90 = (*sceneColor)[0u];
    let _e92 = (*sceneColor)[1u];
    let _e94 = (*sceneColor)[2u];
    let _e99 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e90, max(_e92, _e94)), 0f, 1f), 0f, 0f, clamp(_e99, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e90 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e90 + 0.5f));
    let _e95 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e97 = fogType;
    let _e100 = fogType;
    return (((_e95 > 0.5f) && (_e97 >= 1i)) && (_e100 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e90 = wired_advanced_fog_enabled_u0028_();
    if !(_e90) {
        return 0f;
    }
    let _e93 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e93, 0.000001f));
    let _e98 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e98 + 0.5f));
    let _e101 = fogType_1;
    if (_e101 == 1i) {
        let _e105 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e105 <= 0f) {
            return 0f;
        }
        let _e107 = viewDepth;
        let _e110 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e107 / _e110), 0f, 1f);
    }
    let _e115 = unnamed.advancedFogColorDensity[3u];
    let _e117 = viewDepth;
    opticalDepth = (max(_e115, 0f) * _e117);
    let _e119 = fogType_1;
    if (_e119 == 2i) {
        let _e121 = opticalDepth;
        return clamp((1f - exp(-(_e121))), 0f, 1f);
    }
    let _e126 = opticalDepth;
    let _e127 = opticalDepth;
    return clamp((1f - exp(-((_e126 * _e127)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e94 = (*receiver);
    let _e95 = (*bias);
    z = (_e94 - _e95);
    let _e97 = (*worldDepth);
    let _e98 = z;
    world = select(1f, 0.88f, (_e97 < _e98));
    let _e101 = (*modelDepth);
    let _e102 = z;
    let _e103 = (_e101 >= _e102);
    phi_343_ = _e103;
    if !(_e103) {
        let _e105 = (*worldDepth);
        let _e106 = (*modelDepth);
        let _e108 = (*worldDepth);
        let _e109 = z;
        phi_343_ = ((_e105 > _e106) && (_e108 < _e109));
    }
    let _e113 = phi_343_;
    if _e113 {
        let _e114 = world;
        return _e114;
    }
    let _e115 = (*receiver);
    let _e116 = (*modelDepth);
    gap = ((_e115 - _e116) * 8192f);
    let _e119 = world;
    let _e120 = gap;
    return (_e119 * (0.48f + (0.52f * smoothstep(80f, 112f, _e120))));
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var world_1: f32;
    var model: f32;
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;
    var phi_402_: bool;
    var phi_409_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e99 = c;
        if (_e99 < 3i) {
            let _e101 = c;
            let _e104 = unnamed.cascadeMVP[_e101];
            let _e105 = (*worldPos);
            p = (_e104 * vec4<f32>(_e105.x, _e105.y, _e105.z, 1f)).xyz;
            let _e113 = p[0u];
            let _e116 = p[1u];
            let _e119 = (max(abs(_e113), abs(_e116)) >= 0.99f);
            phi_402_ = _e119;
            if !(_e119) {
                let _e122 = p[2u];
                phi_402_ = (_e122 <= 0f);
            }
            let _e125 = phi_402_;
            phi_409_ = _e125;
            if !(_e125) {
                let _e128 = p[2u];
                phi_409_ = (_e128 >= 1f);
            }
            let _e131 = phi_409_;
            if _e131 {
                continue;
            }
            let _e132 = c;
            (*outCascade) = _e132;
            let _e133 = p;
            let _e138 = vec2<i32>(((_e133.xy * 128f) + vec2(128f)));
            let _e139 = c;
            xy = vec3<i32>(_e138.x, _e138.y, _e139);
            let _e143 = xy;
            let _e149 = textureLoad(shadowMap, vec2<i32>(_e143.x, _e143.y), i32(_e143.z), 0i);
            world_1 = _e149.x;
            let _e151 = xy;
            let _e152 = (_e151 + vec3<i32>(256i, 0i, 0i));
            let _e158 = textureLoad(shadowMap, vec2<i32>(_e152.x, _e152.y), i32(_e152.z), 0i);
            model = _e158.x;
            let _e160 = c;
            let _e161 = c;
            let _e167 = world_1;
            param = _e167;
            let _e168 = model;
            param_1 = _e168;
            let _e170 = p[2u];
            param_2 = _e170;
            param_3 = ((1.5f + (f32((_e160 * _e161)) * 2f)) / 8192f);
            let _e171 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e171;
        } else {
            break;
        }
        continuing {
            let _e172 = c;
            c = (_e172 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e93 = (*rgb);
    let _e94 = shadowData_1;
    param_4 = _e94.xyz;
    let _e97 = shadowData_1[3u];
    param_5 = _e97;
    let _e98 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e99 = param_6;
    ignoredCascade = _e99;
    return (_e93 * _e98);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;

    if override_type_6_ {
        let _e94 = (*rgb_1);
        param_7 = _e94;
        let _e95 = frag_tex_coord0_1;
        param_8 = _e95;
        let _e96 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e96;
    }
    if override_type_6_1 {
        let _e97 = (*rgb_1);
        param_9 = _e97;
        let _e98 = frag_tex_coord1_1;
        param_10 = _e98;
        let _e99 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e99;
    }
    if override_type_6_2 {
        let _e100 = (*rgb_1);
        param_11 = _e100;
        let _e101 = frag_tex_coord2_1;
        param_12 = _e101;
        let _e102 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_11), (&param_12));
        return _e102;
    }
    let _e103 = (*rgb_1);
    return _e103;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e90 = (*rgb_2);
    let _e93 = unnamed.worldLightParams[0u];
    boosted = (_e90 * _e93);
    let _e96 = boosted[0u];
    let _e98 = boosted[1u];
    let _e100 = boosted[2u];
    peak = max(_e96, max(_e98, _e100));
    let _e103 = peak;
    if (_e103 > 1f) {
        let _e105 = peak;
        let _e106 = boosted;
        boosted = (_e106 / vec3(_e105));
    }
    let _e109 = boosted;
    return _e109;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e91 = (*c_1);
    (*c_1) = max(_e91, vec3<f32>(0f, 0f, 0f));
    let _e93 = (*c_1);
    cutoff = (_e93 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e95 = (*c_1);
    lo = (_e95 / vec3(12.92f));
    let _e98 = (*c_1);
    hi = pow(((_e98 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e103 = hi;
    let _e104 = lo;
    let _e105 = cutoff;
    return mix(_e103, _e104, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e105));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;

    let _e93 = (*role);
    let _e95 = (*role);
    let _e100 = unnamed.packed_indices[(_e93 / 4u)][(_e95 % 4u)];
    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e115 = (*uv);
    let _e116 = textureSample(wired_bindless_images[(_e100 & 4095u)], wired_bindless_samplers[((_e110 >> bitcast<u32>(12i)) & 255u)], _e115);
    c_2 = _e116;
    let _e117 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e117))) == 0i) {
        let _e122 = c_2;
        param_13 = _e122.xyz;
        let _e124 = sRGBToLinear_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e124.x;
        c_2[1u] = _e124.y;
        c_2[2u] = _e124.z;
    }
    let _e131 = (*slot);
    if (lightmap_slot == (_e131 + 1i)) {
        let _e134 = c_2;
        param_14 = _e134.xyz;
        let _e136 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e136.x;
        c_2[1u] = _e136.y;
        c_2[2u] = _e136.z;
    }
    let _e143 = c_2;
    return _e143;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_15: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var sampledColor1_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var sampledColor2_: vec4<f32>;
    var param_22: u32;
    var param_23: vec2<f32>;
    var param_24: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_25: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_26: f32;
    var param_27: vec4<f32>;

    let _e116 = frag_color0In_1;
    param_15 = _e116.xyz;
    let _e118 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e120 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e118.x, _e118.y, _e118.z, _e120);
    param_16 = 0u;
    let _e125 = frag_tex_coord0_1;
    param_17 = _e125;
    param_18 = 0i;
    let _e126 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e126;
    param_19 = 1u;
    let _e127 = frag_tex_coord1_1;
    param_20 = _e127;
    param_21 = 1i;
    let _e128 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor1_ = _e128;
    param_22 = 2u;
    let _e129 = frag_tex_coord2_1;
    param_23 = _e129;
    param_24 = 2i;
    let _e130 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_22), (&param_23), (&param_24));
    sampledColor2_ = _e130;
    let _e131 = sampledColor0_;
    let _e132 = frag_color0_;
    color0_ = (_e131 * _e132);
    if override_type_6_3 {
        let _e134 = sampledColor1_;
        color1_ = _e134;
        let _e135 = sampledColor2_;
        color2_ = _e135;
        let _e136 = color0_;
        let _e138 = color1_;
        let _e141 = color2_;
        let _e143 = ((_e136.xyz + _e138.xyz) + _e141.xyz);
        let _e145 = color0_[3u];
        let _e147 = color1_[3u];
        let _e150 = color2_[3u];
        base = vec4<f32>(_e143.x, _e143.y, _e143.z, ((_e145 * _e147) * _e150));
    } else {
        if override_type_6_4 {
            let _e156 = sampledColor1_;
            let _e157 = frag_color0_;
            color1_1 = (_e156 * _e157);
            let _e159 = sampledColor2_;
            let _e160 = frag_color0_;
            color2_1 = (_e159 * _e160);
            let _e162 = color0_;
            let _e164 = color1_1;
            let _e167 = color2_1;
            let _e169 = ((_e162.xyz + _e164.xyz) + _e167.xyz);
            let _e171 = color0_[3u];
            let _e173 = color1_1[3u];
            let _e176 = color2_1[3u];
            base = vec4<f32>(_e169.x, _e169.y, _e169.z, ((_e171 * _e173) * _e176));
        } else {
            let _e182 = sampledColor1_;
            color1_2 = _e182;
            let _e183 = sampledColor2_;
            color2_2 = _e183;
            let _e184 = color0_;
            let _e186 = color1_2;
            let _e189 = color2_2;
            let _e191 = ((_e184.xyz * _e186.xyz) * _e189.xyz);
            base[0u] = _e191.x;
            base[1u] = _e191.y;
            base[2u] = _e191.z;
            let _e199 = color0_[3u];
            let _e201 = color1_2[3u];
            let _e204 = color2_2[3u];
            base[3u] = ((_e199 * _e201) * _e204);
        }
    }
    let _e207 = base;
    param_25 = _e207.xyz;
    let _e209 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_25));
    base[0u] = _e209.x;
    base[1u] = _e209.y;
    base[2u] = _e209.z;
    if override_type_6_5 {
        let _e218 = unnamed.worldLightParams[1u];
        wetness = clamp(_e218, 0f, 1f);
        let _e222 = unnamed.worldLightParams[2u];
        frost = clamp(_e222, 0f, 1f);
        let _e224 = base;
        luminance = dot(_e224.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e227 = wetness;
        let _e229 = base;
        let _e231 = (_e229.xyz * mix(1f, 0.82f, _e227));
        base[0u] = _e231.x;
        base[1u] = _e231.y;
        base[2u] = _e231.z;
        let _e238 = base;
        let _e240 = luminance;
        let _e242 = luminance;
        let _e244 = luminance;
        let _e246 = frost;
        let _e249 = mix(_e238.xyz, vec3<f32>((_e240 * 0.88f), (_e242 * 0.94f), _e244), vec3((_e246 * 0.55f)));
        base[0u] = _e249.x;
        base[1u] = _e249.y;
        base[2u] = _e249.z;
    }
    let _e258 = unnamed.materialFactors[0u];
    if (_e258 >= 0f) {
        let _e261 = unnamed.materialBaseColor;
        let _e262 = base;
        base = (_e262 * _e261);
    }
    let _e264 = color0_;
    let _e267 = unnamed.emissionRadiance;
    let _e270 = base;
    let _e272 = (_e270.xyz + (_e264.xyz * _e267.xyz));
    base[0u] = _e272.x;
    base[1u] = _e272.y;
    base[2u] = _e272.z;
    let _e279 = wired_advanced_fog_enabled_u0028_();
    if _e279 {
        let _e280 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e280;
        let _e281 = base;
        let _e284 = unnamed.advancedFogColorDensity;
        let _e286 = fogAmount;
        let _e288 = mix(_e281.xyz, _e284.xyz, vec3(_e286));
        base[0u] = _e288.x;
        base[1u] = _e288.y;
        base[2u] = _e288.z;
    }
    if override_type_6_6 {
        let _e296 = base[3u];
        if (_e296 == 0f) {
            discard;
        }
    } else {
        if override_type_6_7 {
            let _e298 = base;
            let _e300 = base;
            if (dot(_e298.xyz, _e300.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e304 = base;
    out_color = _e304;
    param_26 = 1f;
    let _e305 = base;
    param_27 = _e305;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_26), (&param_27));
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
