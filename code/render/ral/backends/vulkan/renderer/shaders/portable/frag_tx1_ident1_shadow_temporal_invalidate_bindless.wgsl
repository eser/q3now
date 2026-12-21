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

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e91 = (*receiver);
    let _e92 = (*bias);
    z = (_e91 - _e92);
    let _e94 = (*worldDepth);
    let _e95 = z;
    world = select(1f, 0.88f, (_e94 < _e95));
    let _e98 = (*modelDepth);
    let _e99 = z;
    let _e100 = (_e98 >= _e99);
    phi_343_ = _e100;
    if !(_e100) {
        let _e102 = (*worldDepth);
        let _e103 = (*modelDepth);
        let _e105 = (*worldDepth);
        let _e106 = z;
        phi_343_ = ((_e102 > _e103) && (_e105 < _e106));
    }
    let _e110 = phi_343_;
    if _e110 {
        let _e111 = world;
        return _e111;
    }
    let _e112 = (*receiver);
    let _e113 = (*modelDepth);
    gap = ((_e112 - _e113) * 8192f);
    let _e116 = world;
    let _e117 = gap;
    return (_e116 * (0.48f + (0.52f * smoothstep(80f, 112f, _e117))));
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
        let _e96 = c;
        if (_e96 < 3i) {
            let _e98 = c;
            let _e101 = unnamed.cascadeMVP[_e98];
            let _e102 = (*worldPos);
            p = (_e101 * vec4<f32>(_e102.x, _e102.y, _e102.z, 1f)).xyz;
            let _e110 = p[0u];
            let _e113 = p[1u];
            let _e116 = (max(abs(_e110), abs(_e113)) >= 0.99f);
            phi_402_ = _e116;
            if !(_e116) {
                let _e119 = p[2u];
                phi_402_ = (_e119 <= 0f);
            }
            let _e122 = phi_402_;
            phi_409_ = _e122;
            if !(_e122) {
                let _e125 = p[2u];
                phi_409_ = (_e125 >= 1f);
            }
            let _e128 = phi_409_;
            if _e128 {
                continue;
            }
            let _e129 = c;
            (*outCascade) = _e129;
            let _e130 = p;
            let _e135 = vec2<i32>(((_e130.xy * 128f) + vec2(128f)));
            let _e136 = c;
            xy = vec3<i32>(_e135.x, _e135.y, _e136);
            let _e140 = xy;
            let _e146 = textureLoad(shadowMap, vec2<i32>(_e140.x, _e140.y), i32(_e140.z), 0i);
            world_1 = _e146.x;
            let _e148 = xy;
            let _e149 = (_e148 + vec3<i32>(256i, 0i, 0i));
            let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
            model = _e155.x;
            let _e157 = c;
            let _e158 = c;
            let _e164 = world_1;
            param = _e164;
            let _e165 = model;
            param_1 = _e165;
            let _e167 = p[2u];
            param_2 = _e167;
            param_3 = ((1.5f + (f32((_e157 * _e158)) * 2f)) / 8192f);
            let _e168 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e168;
        } else {
            break;
        }
        continuing {
            let _e169 = c;
            c = (_e169 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e90 = (*rgb);
    let _e91 = shadowData_1;
    param_4 = _e91.xyz;
    let _e94 = shadowData_1[3u];
    param_5 = _e94;
    let _e95 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e96 = param_6;
    ignoredCascade = _e96;
    return (_e90 * _e95);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_6_ {
        let _e89 = (*rgb_1);
        param_7 = _e89;
        let _e90 = frag_tex_coord0_1;
        param_8 = _e90;
        let _e91 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e91;
    }
    if override_type_6_1 {
        let _e92 = (*rgb_1);
        param_9 = _e92;
        let _e93 = frag_tex_coord1_1;
        param_10 = _e93;
        let _e94 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e94;
    }
    let _e95 = (*rgb_1);
    return _e95;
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
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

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
        param_11 = _e119.xyz;
        let _e121 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e121.x;
        c_2[1u] = _e121.y;
        c_2[2u] = _e121.z;
    }
    let _e128 = (*slot);
    if (lightmap_slot == (_e128 + 1i)) {
        let _e131 = c_2;
        param_12 = _e131.xyz;
        let _e133 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e133.x;
        c_2[1u] = _e133.y;
        c_2[2u] = _e133.z;
    }
    let _e140 = c_2;
    return _e140;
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
    let _e104 = frag_tex_coord0_1;
    param_14 = _e104;
    param_15 = 0i;
    let _e105 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e105;
    param_16 = 1u;
    let _e106 = frag_tex_coord1_1;
    param_17 = _e106;
    param_18 = 1i;
    let _e107 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e107;
    let _e108 = sampledColor0_;
    color0_ = _e108;
    if override_type_6_2 {
        let _e109 = sampledColor1_;
        color1_ = _e109;
        let _e110 = color0_;
        let _e112 = color1_;
        let _e114 = (_e110.xyz + _e112.xyz);
        let _e116 = color0_[3u];
        let _e118 = color1_[3u];
        base = vec4<f32>(_e114.x, _e114.y, _e114.z, (_e116 * _e118));
    } else {
        if override_type_6_3 {
            let _e124 = sampledColor1_;
            color1_1 = _e124;
            let _e125 = color0_;
            let _e127 = color1_1;
            let _e129 = (_e125.xyz + _e127.xyz);
            let _e131 = color0_[3u];
            let _e133 = color1_1[3u];
            base = vec4<f32>(_e129.x, _e129.y, _e129.z, (_e131 * _e133));
        } else {
            let _e139 = sampledColor1_;
            color1_2 = _e139;
            let _e140 = color0_;
            let _e142 = color1_2;
            let _e144 = (_e140.xyz * _e142.xyz);
            base[0u] = _e144.x;
            base[1u] = _e144.y;
            base[2u] = _e144.z;
            let _e152 = color0_[3u];
            let _e154 = color1_2[3u];
            base[3u] = (_e152 * _e154);
        }
    }
    let _e157 = base;
    param_19 = _e157.xyz;
    let _e159 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e159.x;
    base[1u] = _e159.y;
    base[2u] = _e159.z;
    if override_type_6_4 {
        let _e168 = unnamed.worldLightParams[1u];
        wetness = clamp(_e168, 0f, 1f);
        let _e172 = unnamed.worldLightParams[2u];
        frost = clamp(_e172, 0f, 1f);
        let _e174 = base;
        luminance = dot(_e174.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e177 = wetness;
        let _e179 = base;
        let _e181 = (_e179.xyz * mix(1f, 0.82f, _e177));
        base[0u] = _e181.x;
        base[1u] = _e181.y;
        base[2u] = _e181.z;
        let _e188 = base;
        let _e190 = luminance;
        let _e192 = luminance;
        let _e194 = luminance;
        let _e196 = frost;
        let _e199 = mix(_e188.xyz, vec3<f32>((_e190 * 0.88f), (_e192 * 0.94f), _e194), vec3((_e196 * 0.55f)));
        base[0u] = _e199.x;
        base[1u] = _e199.y;
        base[2u] = _e199.z;
    }
    let _e208 = unnamed.materialFactors[0u];
    if (_e208 >= 0f) {
        let _e211 = unnamed.materialBaseColor;
        let _e212 = base;
        base = (_e212 * _e211);
    }
    let _e214 = color0_;
    let _e217 = unnamed.emissionRadiance;
    let _e220 = base;
    let _e222 = (_e220.xyz + (_e214.xyz * _e217.xyz));
    base[0u] = _e222.x;
    base[1u] = _e222.y;
    base[2u] = _e222.z;
    let _e229 = wired_advanced_fog_enabled_u0028_();
    if _e229 {
        let _e230 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e230;
        let _e231 = base;
        let _e234 = unnamed.advancedFogColorDensity;
        let _e236 = fogAmount;
        let _e238 = mix(_e231.xyz, _e234.xyz, vec3(_e236));
        base[0u] = _e238.x;
        base[1u] = _e238.y;
        base[2u] = _e238.z;
    }
    if override_type_6_5 {
        let _e246 = base[3u];
        if (_e246 == 0f) {
            discard;
        }
    } else {
        if override_type_6_6 {
            let _e248 = base;
            let _e250 = base;
            if (dot(_e248.xyz, _e250.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e254 = base;
    out_color = _e254;
    param_20 = 1f;
    let _e255 = base;
    param_21 = _e255;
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
