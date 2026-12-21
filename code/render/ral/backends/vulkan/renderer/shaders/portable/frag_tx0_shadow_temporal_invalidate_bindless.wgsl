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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e83 = (*sceneColor)[0u];
    let _e85 = (*sceneColor)[1u];
    let _e87 = (*sceneColor)[2u];
    let _e92 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e83, max(_e85, _e87)), 0f, 1f), 0f, 0f, clamp(_e92, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e83 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e83 + 0.5f));
    let _e88 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e90 = fogType;
    let _e93 = fogType;
    return (((_e88 > 0.5f) && (_e90 >= 1i)) && (_e93 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e83 = wired_advanced_fog_enabled_u0028_();
    if !(_e83) {
        return 0f;
    }
    let _e86 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e86, 0.000001f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e91 + 0.5f));
    let _e94 = fogType_1;
    if (_e94 == 1i) {
        let _e98 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e98 <= 0f) {
            return 0f;
        }
        let _e100 = viewDepth;
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e100 / _e103), 0f, 1f);
    }
    let _e108 = unnamed.advancedFogColorDensity[3u];
    let _e110 = viewDepth;
    opticalDepth = (max(_e108, 0f) * _e110);
    let _e112 = fogType_1;
    if (_e112 == 2i) {
        let _e114 = opticalDepth;
        return clamp((1f - exp(-(_e114))), 0f, 1f);
    }
    let _e119 = opticalDepth;
    let _e120 = opticalDepth;
    return clamp((1f - exp(-((_e119 * _e120)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e87 = (*receiver);
    let _e88 = (*bias);
    z = (_e87 - _e88);
    let _e90 = (*worldDepth);
    let _e91 = z;
    world = select(1f, 0.88f, (_e90 < _e91));
    let _e94 = (*modelDepth);
    let _e95 = z;
    let _e96 = (_e94 >= _e95);
    phi_343_ = _e96;
    if !(_e96) {
        let _e98 = (*worldDepth);
        let _e99 = (*modelDepth);
        let _e101 = (*worldDepth);
        let _e102 = z;
        phi_343_ = ((_e98 > _e99) && (_e101 < _e102));
    }
    let _e106 = phi_343_;
    if _e106 {
        let _e107 = world;
        return _e107;
    }
    let _e108 = (*receiver);
    let _e109 = (*modelDepth);
    gap = ((_e108 - _e109) * 8192f);
    let _e112 = world;
    let _e113 = gap;
    return (_e112 * (0.48f + (0.52f * smoothstep(80f, 112f, _e113))));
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
        let _e92 = c;
        if (_e92 < 3i) {
            let _e94 = c;
            let _e97 = unnamed.cascadeMVP[_e94];
            let _e98 = (*worldPos);
            p = (_e97 * vec4<f32>(_e98.x, _e98.y, _e98.z, 1f)).xyz;
            let _e106 = p[0u];
            let _e109 = p[1u];
            let _e112 = (max(abs(_e106), abs(_e109)) >= 0.99f);
            phi_402_ = _e112;
            if !(_e112) {
                let _e115 = p[2u];
                phi_402_ = (_e115 <= 0f);
            }
            let _e118 = phi_402_;
            phi_409_ = _e118;
            if !(_e118) {
                let _e121 = p[2u];
                phi_409_ = (_e121 >= 1f);
            }
            let _e124 = phi_409_;
            if _e124 {
                continue;
            }
            let _e125 = c;
            (*outCascade) = _e125;
            let _e126 = p;
            let _e131 = vec2<i32>(((_e126.xy * 128f) + vec2(128f)));
            let _e132 = c;
            xy = vec3<i32>(_e131.x, _e131.y, _e132);
            let _e136 = xy;
            let _e142 = textureLoad(shadowMap, vec2<i32>(_e136.x, _e136.y), i32(_e136.z), 0i);
            world_1 = _e142.x;
            let _e144 = xy;
            let _e145 = (_e144 + vec3<i32>(256i, 0i, 0i));
            let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
            model = _e151.x;
            let _e153 = c;
            let _e154 = c;
            let _e160 = world_1;
            param = _e160;
            let _e161 = model;
            param_1 = _e161;
            let _e163 = p[2u];
            param_2 = _e163;
            param_3 = ((1.5f + (f32((_e153 * _e154)) * 2f)) / 8192f);
            let _e164 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e164;
        } else {
            break;
        }
        continuing {
            let _e165 = c;
            c = (_e165 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e86 = (*rgb);
    let _e87 = shadowData_1;
    param_4 = _e87.xyz;
    let _e90 = shadowData_1[3u];
    param_5 = _e90;
    let _e91 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e92 = param_6;
    ignoredCascade = _e92;
    return (_e86 * _e91);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_6_ {
        let _e83 = (*rgb_1);
        param_7 = _e83;
        let _e84 = frag_tex_coord0_1;
        param_8 = _e84;
        let _e85 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e85;
    }
    let _e86 = (*rgb_1);
    return _e86;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e83 = (*rgb_2);
    let _e86 = unnamed.worldLightParams[0u];
    boosted = (_e83 * _e86);
    let _e89 = boosted[0u];
    let _e91 = boosted[1u];
    let _e93 = boosted[2u];
    peak = max(_e89, max(_e91, _e93));
    let _e96 = peak;
    if (_e96 > 1f) {
        let _e98 = peak;
        let _e99 = boosted;
        boosted = (_e99 / vec3(_e98));
    }
    let _e102 = boosted;
    return _e102;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e84 = (*c_1);
    (*c_1) = max(_e84, vec3<f32>(0f, 0f, 0f));
    let _e86 = (*c_1);
    cutoff = (_e86 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e88 = (*c_1);
    lo = (_e88 / vec3(12.92f));
    let _e91 = (*c_1);
    hi = pow(((_e91 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e96 = hi;
    let _e97 = lo;
    let _e98 = cutoff;
    return mix(_e96, _e97, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e98));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e86 = (*role);
    let _e88 = (*role);
    let _e93 = unnamed.packed_indices[(_e86 / 4u)][(_e88 % 4u)];
    let _e96 = (*role);
    let _e98 = (*role);
    let _e103 = unnamed.packed_indices[(_e96 / 4u)][(_e98 % 4u)];
    let _e108 = (*uv);
    let _e109 = textureSample(wired_bindless_images[(_e93 & 4095u)], wired_bindless_samplers[((_e103 >> bitcast<u32>(12i)) & 255u)], _e108);
    c_2 = _e109;
    let _e110 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e110))) == 0i) {
        let _e115 = c_2;
        param_9 = _e115.xyz;
        let _e117 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e117.x;
        c_2[1u] = _e117.y;
        c_2[2u] = _e117.z;
    }
    let _e124 = (*slot);
    if (lightmap_slot == (_e124 + 1i)) {
        let _e127 = c_2;
        param_10 = _e127.xyz;
        let _e129 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e129.x;
        c_2[1u] = _e129.y;
        c_2[2u] = _e129.z;
    }
    let _e136 = c_2;
    return _e136;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_11: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_15: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_16: f32;
    var param_17: vec4<f32>;

    let _e95 = frag_color0In_1;
    param_11 = _e95.xyz;
    let _e97 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e99 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e97.x, _e97.y, _e97.z, _e99);
    param_12 = 0u;
    let _e104 = frag_tex_coord0_1;
    param_13 = _e104;
    param_14 = 0i;
    let _e105 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e105;
    let _e106 = sampledColor0_;
    let _e107 = frag_color0_;
    color0_ = (_e106 * _e107);
    let _e109 = color0_;
    base = _e109;
    let _e110 = color0_;
    base = _e110;
    let _e111 = base;
    param_15 = _e111.xyz;
    let _e113 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e113.x;
    base[1u] = _e113.y;
    base[2u] = _e113.z;
    if override_type_6_1 {
        let _e122 = unnamed.worldLightParams[1u];
        wetness = clamp(_e122, 0f, 1f);
        let _e126 = unnamed.worldLightParams[2u];
        frost = clamp(_e126, 0f, 1f);
        let _e128 = base;
        luminance = dot(_e128.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e131 = wetness;
        let _e133 = base;
        let _e135 = (_e133.xyz * mix(1f, 0.82f, _e131));
        base[0u] = _e135.x;
        base[1u] = _e135.y;
        base[2u] = _e135.z;
        let _e142 = base;
        let _e144 = luminance;
        let _e146 = luminance;
        let _e148 = luminance;
        let _e150 = frost;
        let _e153 = mix(_e142.xyz, vec3<f32>((_e144 * 0.88f), (_e146 * 0.94f), _e148), vec3((_e150 * 0.55f)));
        base[0u] = _e153.x;
        base[1u] = _e153.y;
        base[2u] = _e153.z;
    }
    let _e162 = unnamed.materialFactors[0u];
    if (_e162 >= 0f) {
        let _e165 = unnamed.materialBaseColor;
        let _e166 = base;
        base = (_e166 * _e165);
    }
    let _e168 = color0_;
    let _e171 = unnamed.emissionRadiance;
    let _e174 = base;
    let _e176 = (_e174.xyz + (_e168.xyz * _e171.xyz));
    base[0u] = _e176.x;
    base[1u] = _e176.y;
    base[2u] = _e176.z;
    let _e183 = wired_advanced_fog_enabled_u0028_();
    if _e183 {
        let _e184 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e184;
        let _e185 = base;
        let _e188 = unnamed.advancedFogColorDensity;
        let _e190 = fogAmount;
        let _e192 = mix(_e185.xyz, _e188.xyz, vec3(_e190));
        base[0u] = _e192.x;
        base[1u] = _e192.y;
        base[2u] = _e192.z;
    }
    if override_type_6_2 {
        let _e200 = base[3u];
        if (_e200 == 0f) {
            discard;
        }
    } else {
        if override_type_6_3 {
            let _e202 = base;
            let _e204 = base;
            if (dot(_e202.xyz, _e204.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e208 = base;
    out_color = _e208;
    param_16 = 1f;
    let _e209 = base;
    param_17 = _e209;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
