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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_5: bool = (discard_mode == 1i);
override override_type_6_6: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e89 = (*sceneColor)[0u];
    let _e91 = (*sceneColor)[1u];
    let _e93 = (*sceneColor)[2u];
    let _e98 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e89, max(_e91, _e93)), 0f, 1f), 0f, 0f, clamp(_e98, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e89 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e89 + 0.5f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e96 = fogType;
    let _e99 = fogType;
    return (((_e94 > 0.5f) && (_e96 >= 1i)) && (_e99 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e89 = wired_advanced_fog_enabled_u0028_();
    if !(_e89) {
        return 0f;
    }
    let _e92 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e92, 0.000001f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e97 + 0.5f));
    let _e100 = fogType_1;
    if (_e100 == 1i) {
        let _e104 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e104 <= 0f) {
            return 0f;
        }
        let _e106 = viewDepth;
        let _e109 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e106 / _e109), 0f, 1f);
    }
    let _e114 = unnamed.advancedFogColorDensity[3u];
    let _e116 = viewDepth;
    opticalDepth = (max(_e114, 0f) * _e116);
    let _e118 = fogType_1;
    if (_e118 == 2i) {
        let _e120 = opticalDepth;
        return clamp((1f - exp(-(_e120))), 0f, 1f);
    }
    let _e125 = opticalDepth;
    let _e126 = opticalDepth;
    return clamp((1f - exp(-((_e125 * _e126)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e93 = (*receiver);
    let _e94 = (*bias);
    z = (_e93 - _e94);
    let _e96 = (*worldDepth);
    let _e97 = z;
    world = select(1f, 0.88f, (_e96 < _e97));
    let _e100 = (*modelDepth);
    let _e101 = z;
    let _e102 = (_e100 >= _e101);
    phi_343_ = _e102;
    if !(_e102) {
        let _e104 = (*worldDepth);
        let _e105 = (*modelDepth);
        let _e107 = (*worldDepth);
        let _e108 = z;
        phi_343_ = ((_e104 > _e105) && (_e107 < _e108));
    }
    let _e112 = phi_343_;
    if _e112 {
        let _e113 = world;
        return _e113;
    }
    let _e114 = (*receiver);
    let _e115 = (*modelDepth);
    gap = ((_e114 - _e115) * 8192f);
    let _e118 = world;
    let _e119 = gap;
    return (_e118 * (0.48f + (0.52f * smoothstep(80f, 112f, _e119))));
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
        let _e98 = c;
        if (_e98 < 3i) {
            let _e100 = c;
            let _e103 = unnamed.cascadeMVP[_e100];
            let _e104 = (*worldPos);
            p = (_e103 * vec4<f32>(_e104.x, _e104.y, _e104.z, 1f)).xyz;
            let _e112 = p[0u];
            let _e115 = p[1u];
            let _e118 = (max(abs(_e112), abs(_e115)) >= 0.99f);
            phi_402_ = _e118;
            if !(_e118) {
                let _e121 = p[2u];
                phi_402_ = (_e121 <= 0f);
            }
            let _e124 = phi_402_;
            phi_409_ = _e124;
            if !(_e124) {
                let _e127 = p[2u];
                phi_409_ = (_e127 >= 1f);
            }
            let _e130 = phi_409_;
            if _e130 {
                continue;
            }
            let _e131 = c;
            (*outCascade) = _e131;
            let _e132 = p;
            let _e137 = vec2<i32>(((_e132.xy * 128f) + vec2(128f)));
            let _e138 = c;
            xy = vec3<i32>(_e137.x, _e137.y, _e138);
            let _e142 = xy;
            let _e148 = textureLoad(shadowMap, vec2<i32>(_e142.x, _e142.y), i32(_e142.z), 0i);
            world_1 = _e148.x;
            let _e150 = xy;
            let _e151 = (_e150 + vec3<i32>(256i, 0i, 0i));
            let _e157 = textureLoad(shadowMap, vec2<i32>(_e151.x, _e151.y), i32(_e151.z), 0i);
            model = _e157.x;
            let _e159 = c;
            let _e160 = c;
            let _e166 = world_1;
            param = _e166;
            let _e167 = model;
            param_1 = _e167;
            let _e169 = p[2u];
            param_2 = _e169;
            param_3 = ((1.5f + (f32((_e159 * _e160)) * 2f)) / 8192f);
            let _e170 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e170;
        } else {
            break;
        }
        continuing {
            let _e171 = c;
            c = (_e171 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e92 = (*rgb);
    let _e93 = shadowData_1;
    param_4 = _e93.xyz;
    let _e96 = shadowData_1[3u];
    param_5 = _e96;
    let _e97 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e98 = param_6;
    ignoredCascade = _e98;
    return (_e92 * _e97);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_6_ {
        let _e91 = (*rgb_1);
        param_7 = _e91;
        let _e92 = frag_tex_coord0_1;
        param_8 = _e92;
        let _e93 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e93;
    }
    if override_type_6_1 {
        let _e94 = (*rgb_1);
        param_9 = _e94;
        let _e95 = frag_tex_coord1_1;
        param_10 = _e95;
        let _e96 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e96;
    }
    let _e97 = (*rgb_1);
    return _e97;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e89 = (*rgb_2);
    let _e92 = unnamed.worldLightParams[0u];
    boosted = (_e89 * _e92);
    let _e95 = boosted[0u];
    let _e97 = boosted[1u];
    let _e99 = boosted[2u];
    peak = max(_e95, max(_e97, _e99));
    let _e102 = peak;
    if (_e102 > 1f) {
        let _e104 = peak;
        let _e105 = boosted;
        boosted = (_e105 / vec3(_e104));
    }
    let _e108 = boosted;
    return _e108;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e90 = (*c_1);
    (*c_1) = max(_e90, vec3<f32>(0f, 0f, 0f));
    let _e92 = (*c_1);
    cutoff = (_e92 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e94 = (*c_1);
    lo = (_e94 / vec3(12.92f));
    let _e97 = (*c_1);
    hi = pow(((_e97 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e102 = hi;
    let _e103 = lo;
    let _e104 = cutoff;
    return mix(_e102, _e103, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e104));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

    let _e92 = (*role);
    let _e94 = (*role);
    let _e99 = unnamed.packed_indices[(_e92 / 4u)][(_e94 % 4u)];
    let _e102 = (*role);
    let _e104 = (*role);
    let _e109 = unnamed.packed_indices[(_e102 / 4u)][(_e104 % 4u)];
    let _e114 = (*uv);
    let _e115 = textureSample(wired_bindless_images[(_e99 & 4095u)], wired_bindless_samplers[((_e109 >> bitcast<u32>(12i)) & 255u)], _e114);
    c_2 = _e115;
    let _e116 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e116))) == 0i) {
        let _e121 = c_2;
        param_11 = _e121.xyz;
        let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e123.x;
        c_2[1u] = _e123.y;
        c_2[2u] = _e123.z;
    }
    let _e130 = (*slot);
    if (lightmap_slot == (_e130 + 1i)) {
        let _e133 = c_2;
        param_12 = _e133.xyz;
        let _e135 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e135.x;
        c_2[1u] = _e135.y;
        c_2[2u] = _e135.z;
    }
    let _e142 = c_2;
    return _e142;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var sampledColor1_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_19: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_20: f32;
    var param_21: vec4<f32>;

    param_13 = 0u;
    let _e107 = frag_tex_coord0_1;
    param_14 = _e107;
    param_15 = 0i;
    let _e108 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e108;
    param_16 = 1u;
    let _e109 = frag_tex_coord1_1;
    param_17 = _e109;
    param_18 = 1i;
    let _e110 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e110;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e115 = sampledColor0_;
    let _e116 = frag_color;
    color0_ = (_e115 * _e116);
    if override_type_6_2 {
        let _e118 = sampledColor1_;
        color1_ = _e118;
        let _e119 = color0_;
        let _e121 = color1_;
        let _e123 = (_e119.xyz + _e121.xyz);
        let _e125 = color0_[3u];
        let _e127 = color1_[3u];
        base = vec4<f32>(_e123.x, _e123.y, _e123.z, (_e125 * _e127));
    } else {
        if override_type_6_3 {
            let _e133 = sampledColor1_;
            let _e134 = frag_color;
            color1_1 = (_e133 * _e134);
            let _e136 = color0_;
            let _e138 = color1_1;
            let _e140 = (_e136.xyz + _e138.xyz);
            let _e142 = color0_[3u];
            let _e144 = color1_1[3u];
            base = vec4<f32>(_e140.x, _e140.y, _e140.z, (_e142 * _e144));
        } else {
            let _e150 = sampledColor1_;
            let _e151 = frag_color;
            color1_2 = (_e150 * _e151);
            let _e153 = color0_;
            let _e155 = color1_2;
            let _e157 = (_e153.xyz * _e155.xyz);
            base[0u] = _e157.x;
            base[1u] = _e157.y;
            base[2u] = _e157.z;
            let _e165 = color0_[3u];
            let _e167 = color1_2[3u];
            base[3u] = (_e165 * _e167);
        }
    }
    let _e170 = base;
    param_19 = _e170.xyz;
    let _e172 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e172.x;
    base[1u] = _e172.y;
    base[2u] = _e172.z;
    if override_type_6_4 {
        let _e181 = unnamed.worldLightParams[1u];
        wetness = clamp(_e181, 0f, 1f);
        let _e185 = unnamed.worldLightParams[2u];
        frost = clamp(_e185, 0f, 1f);
        let _e187 = base;
        luminance = dot(_e187.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e190 = wetness;
        let _e192 = base;
        let _e194 = (_e192.xyz * mix(1f, 0.82f, _e190));
        base[0u] = _e194.x;
        base[1u] = _e194.y;
        base[2u] = _e194.z;
        let _e201 = base;
        let _e203 = luminance;
        let _e205 = luminance;
        let _e207 = luminance;
        let _e209 = frost;
        let _e212 = mix(_e201.xyz, vec3<f32>((_e203 * 0.88f), (_e205 * 0.94f), _e207), vec3((_e209 * 0.55f)));
        base[0u] = _e212.x;
        base[1u] = _e212.y;
        base[2u] = _e212.z;
    }
    let _e221 = unnamed.materialFactors[0u];
    if (_e221 >= 0f) {
        let _e224 = unnamed.materialBaseColor;
        let _e225 = base;
        base = (_e225 * _e224);
    }
    let _e227 = color0_;
    let _e230 = unnamed.emissionRadiance;
    let _e233 = base;
    let _e235 = (_e233.xyz + (_e227.xyz * _e230.xyz));
    base[0u] = _e235.x;
    base[1u] = _e235.y;
    base[2u] = _e235.z;
    let _e242 = wired_advanced_fog_enabled_u0028_();
    if _e242 {
        let _e243 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e243;
        let _e244 = base;
        let _e247 = unnamed.advancedFogColorDensity;
        let _e249 = fogAmount;
        let _e251 = mix(_e244.xyz, _e247.xyz, vec3(_e249));
        base[0u] = _e251.x;
        base[1u] = _e251.y;
        base[2u] = _e251.z;
    }
    if override_type_6_5 {
        let _e259 = base[3u];
        if (_e259 == 0f) {
            discard;
        }
    } else {
        if override_type_6_6 {
            let _e261 = base;
            let _e263 = base;
            if (dot(_e261.xyz, _e263.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e267 = base;
    out_color = _e267;
    param_20 = 1f;
    let _e268 = base;
    param_21 = _e268;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_20), (&param_21));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
