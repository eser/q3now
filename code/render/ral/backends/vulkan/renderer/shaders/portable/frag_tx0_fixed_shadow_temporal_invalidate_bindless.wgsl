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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_6_1: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_2: bool = (discard_mode == 1i);
override override_type_6_3: bool = (discard_mode == 2i);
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
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e84 = (*sceneColor)[0u];
    let _e86 = (*sceneColor)[1u];
    let _e88 = (*sceneColor)[2u];
    let _e93 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e84, max(_e86, _e88)), 0f, 1f), 0f, 0f, clamp(_e93, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e84 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e84 + 0.5f));
    let _e89 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e91 = fogType;
    let _e94 = fogType;
    return (((_e89 > 0.5f) && (_e91 >= 1i)) && (_e94 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e84 = wired_advanced_fog_enabled_u0028_();
    if !(_e84) {
        return 0f;
    }
    let _e87 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e87, 0.000001f));
    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e92 + 0.5f));
    let _e95 = fogType_1;
    if (_e95 == 1i) {
        let _e99 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e99 <= 0f) {
            return 0f;
        }
        let _e101 = viewDepth;
        let _e104 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e101 / _e104), 0f, 1f);
    }
    let _e109 = unnamed.advancedFogColorDensity[3u];
    let _e111 = viewDepth;
    opticalDepth = (max(_e109, 0f) * _e111);
    let _e113 = fogType_1;
    if (_e113 == 2i) {
        let _e115 = opticalDepth;
        return clamp((1f - exp(-(_e115))), 0f, 1f);
    }
    let _e120 = opticalDepth;
    let _e121 = opticalDepth;
    return clamp((1f - exp(-((_e120 * _e121)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e88 = (*receiver);
    let _e89 = (*bias);
    z = (_e88 - _e89);
    let _e91 = (*worldDepth);
    let _e92 = z;
    world = select(1f, 0.88f, (_e91 < _e92));
    let _e95 = (*modelDepth);
    let _e96 = z;
    let _e97 = (_e95 >= _e96);
    phi_343_ = _e97;
    if !(_e97) {
        let _e99 = (*worldDepth);
        let _e100 = (*modelDepth);
        let _e102 = (*worldDepth);
        let _e103 = z;
        phi_343_ = ((_e99 > _e100) && (_e102 < _e103));
    }
    let _e107 = phi_343_;
    if _e107 {
        let _e108 = world;
        return _e108;
    }
    let _e109 = (*receiver);
    let _e110 = (*modelDepth);
    gap = ((_e109 - _e110) * 8192f);
    let _e113 = world;
    let _e114 = gap;
    return (_e113 * (0.48f + (0.52f * smoothstep(80f, 112f, _e114))));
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
        let _e93 = c;
        if (_e93 < 3i) {
            let _e95 = c;
            let _e98 = unnamed.cascadeMVP[_e95];
            let _e99 = (*worldPos);
            p = (_e98 * vec4<f32>(_e99.x, _e99.y, _e99.z, 1f)).xyz;
            let _e107 = p[0u];
            let _e110 = p[1u];
            let _e113 = (max(abs(_e107), abs(_e110)) >= 0.99f);
            phi_402_ = _e113;
            if !(_e113) {
                let _e116 = p[2u];
                phi_402_ = (_e116 <= 0f);
            }
            let _e119 = phi_402_;
            phi_409_ = _e119;
            if !(_e119) {
                let _e122 = p[2u];
                phi_409_ = (_e122 >= 1f);
            }
            let _e125 = phi_409_;
            if _e125 {
                continue;
            }
            let _e126 = c;
            (*outCascade) = _e126;
            let _e127 = p;
            let _e132 = vec2<i32>(((_e127.xy * 128f) + vec2(128f)));
            let _e133 = c;
            xy = vec3<i32>(_e132.x, _e132.y, _e133);
            let _e137 = xy;
            let _e143 = textureLoad(shadowMap, vec2<i32>(_e137.x, _e137.y), i32(_e137.z), 0i);
            world_1 = _e143.x;
            let _e145 = xy;
            let _e146 = (_e145 + vec3<i32>(256i, 0i, 0i));
            let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
            model = _e152.x;
            let _e154 = c;
            let _e155 = c;
            let _e161 = world_1;
            param = _e161;
            let _e162 = model;
            param_1 = _e162;
            let _e164 = p[2u];
            param_2 = _e164;
            param_3 = ((1.5f + (f32((_e154 * _e155)) * 2f)) / 8192f);
            let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e165;
        } else {
            break;
        }
        continuing {
            let _e166 = c;
            c = (_e166 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e87 = (*rgb);
    let _e88 = shadowData_1;
    param_4 = _e88.xyz;
    let _e91 = shadowData_1[3u];
    param_5 = _e91;
    let _e92 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e93 = param_6;
    ignoredCascade = _e93;
    return (_e87 * _e92);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_6_ {
        let _e84 = (*rgb_1);
        param_7 = _e84;
        let _e85 = frag_tex_coord0_1;
        param_8 = _e85;
        let _e86 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e86;
    }
    let _e87 = (*rgb_1);
    return _e87;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e84 = (*rgb_2);
    let _e87 = unnamed.worldLightParams[0u];
    boosted = (_e84 * _e87);
    let _e90 = boosted[0u];
    let _e92 = boosted[1u];
    let _e94 = boosted[2u];
    peak = max(_e90, max(_e92, _e94));
    let _e97 = peak;
    if (_e97 > 1f) {
        let _e99 = peak;
        let _e100 = boosted;
        boosted = (_e100 / vec3(_e99));
    }
    let _e103 = boosted;
    return _e103;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e85 = (*c_1);
    (*c_1) = max(_e85, vec3<f32>(0f, 0f, 0f));
    let _e87 = (*c_1);
    cutoff = (_e87 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e89 = (*c_1);
    lo = (_e89 / vec3(12.92f));
    let _e92 = (*c_1);
    hi = pow(((_e92 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e97 = hi;
    let _e98 = lo;
    let _e99 = cutoff;
    return mix(_e97, _e98, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e99));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e87 = (*role);
    let _e89 = (*role);
    let _e94 = unnamed.packed_indices[(_e87 / 4u)][(_e89 % 4u)];
    let _e97 = (*role);
    let _e99 = (*role);
    let _e104 = unnamed.packed_indices[(_e97 / 4u)][(_e99 % 4u)];
    let _e109 = (*uv);
    let _e110 = textureSample(wired_bindless_images[(_e94 & 4095u)], wired_bindless_samplers[((_e104 >> bitcast<u32>(12i)) & 255u)], _e109);
    c_2 = _e110;
    let _e111 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e111))) == 0i) {
        let _e116 = c_2;
        param_9 = _e116.xyz;
        let _e118 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e118.x;
        c_2[1u] = _e118.y;
        c_2[2u] = _e118.z;
    }
    let _e125 = (*slot);
    if (lightmap_slot == (_e125 + 1i)) {
        let _e128 = c_2;
        param_10 = _e128.xyz;
        let _e130 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e130.x;
        c_2[1u] = _e130.y;
        c_2[2u] = _e130.z;
    }
    let _e137 = c_2;
    return _e137;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_14: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_15: f32;
    var param_16: vec4<f32>;

    param_11 = 0u;
    let _e95 = frag_tex_coord0_1;
    param_12 = _e95;
    param_13 = 0i;
    let _e96 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e96;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e101 = sampledColor0_;
    let _e102 = frag_color;
    color0_ = (_e101 * _e102);
    let _e104 = color0_;
    base = _e104;
    let _e105 = color0_;
    base = _e105;
    let _e106 = base;
    param_14 = _e106.xyz;
    let _e108 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_14));
    base[0u] = _e108.x;
    base[1u] = _e108.y;
    base[2u] = _e108.z;
    if override_type_6_1 {
        let _e117 = unnamed.worldLightParams[1u];
        wetness = clamp(_e117, 0f, 1f);
        let _e121 = unnamed.worldLightParams[2u];
        frost = clamp(_e121, 0f, 1f);
        let _e123 = base;
        luminance = dot(_e123.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e126 = wetness;
        let _e128 = base;
        let _e130 = (_e128.xyz * mix(1f, 0.82f, _e126));
        base[0u] = _e130.x;
        base[1u] = _e130.y;
        base[2u] = _e130.z;
        let _e137 = base;
        let _e139 = luminance;
        let _e141 = luminance;
        let _e143 = luminance;
        let _e145 = frost;
        let _e148 = mix(_e137.xyz, vec3<f32>((_e139 * 0.88f), (_e141 * 0.94f), _e143), vec3((_e145 * 0.55f)));
        base[0u] = _e148.x;
        base[1u] = _e148.y;
        base[2u] = _e148.z;
    }
    let _e157 = unnamed.materialFactors[0u];
    if (_e157 >= 0f) {
        let _e160 = unnamed.materialBaseColor;
        let _e161 = base;
        base = (_e161 * _e160);
    }
    let _e163 = color0_;
    let _e166 = unnamed.emissionRadiance;
    let _e169 = base;
    let _e171 = (_e169.xyz + (_e163.xyz * _e166.xyz));
    base[0u] = _e171.x;
    base[1u] = _e171.y;
    base[2u] = _e171.z;
    let _e178 = wired_advanced_fog_enabled_u0028_();
    if _e178 {
        let _e179 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e179;
        let _e180 = base;
        let _e183 = unnamed.advancedFogColorDensity;
        let _e185 = fogAmount;
        let _e187 = mix(_e180.xyz, _e183.xyz, vec3(_e185));
        base[0u] = _e187.x;
        base[1u] = _e187.y;
        base[2u] = _e187.z;
    }
    if override_type_6_2 {
        let _e195 = base[3u];
        if (_e195 == 0f) {
            discard;
        }
    } else {
        if override_type_6_3 {
            let _e197 = base;
            let _e199 = base;
            if (dot(_e197.xyz, _e199.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e203 = base;
    out_color = _e203;
    param_15 = 1f;
    let _e204 = base;
    param_16 = _e204;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_15), (&param_16));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
