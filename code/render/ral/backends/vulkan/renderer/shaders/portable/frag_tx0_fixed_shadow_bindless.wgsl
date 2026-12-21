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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_3_: bool = (lightmap_slot == 1i);
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_2: bool = (discard_mode == 1i);
override override_type_3_3: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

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

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e77 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e77 + 0.5f));
    let _e82 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e84 = fogType;
    let _e87 = fogType;
    return (((_e82 > 0.5f) && (_e84 >= 1i)) && (_e87 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e77 = wired_advanced_fog_enabled_u0028_();
    if !(_e77) {
        return 0f;
    }
    let _e80 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e80, 0.000001f));
    let _e85 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e85 + 0.5f));
    let _e88 = fogType_1;
    if (_e88 == 1i) {
        let _e92 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e92 <= 0f) {
            return 0f;
        }
        let _e94 = viewDepth;
        let _e97 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e94 / _e97), 0f, 1f);
    }
    let _e102 = unnamed.advancedFogColorDensity[3u];
    let _e104 = viewDepth;
    opticalDepth = (max(_e102, 0f) * _e104);
    let _e106 = fogType_1;
    if (_e106 == 2i) {
        let _e108 = opticalDepth;
        return clamp((1f - exp(-(_e108))), 0f, 1f);
    }
    let _e113 = opticalDepth;
    let _e114 = opticalDepth;
    return clamp((1f - exp(-((_e113 * _e114)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e81 = (*receiver);
    let _e82 = (*bias);
    z = (_e81 - _e82);
    let _e84 = (*worldDepth);
    let _e85 = z;
    world = select(1f, 0.88f, (_e84 < _e85));
    let _e88 = (*modelDepth);
    let _e89 = z;
    let _e90 = (_e88 >= _e89);
    phi_319_ = _e90;
    if !(_e90) {
        let _e92 = (*worldDepth);
        let _e93 = (*modelDepth);
        let _e95 = (*worldDepth);
        let _e96 = z;
        phi_319_ = ((_e92 > _e93) && (_e95 < _e96));
    }
    let _e100 = phi_319_;
    if _e100 {
        let _e101 = world;
        return _e101;
    }
    let _e102 = (*receiver);
    let _e103 = (*modelDepth);
    gap = ((_e102 - _e103) * 8192f);
    let _e106 = world;
    let _e107 = gap;
    return (_e106 * (0.48f + (0.52f * smoothstep(80f, 112f, _e107))));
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
    var phi_378_: bool;
    var phi_385_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e86 = c;
        if (_e86 < 3i) {
            let _e88 = c;
            let _e91 = unnamed.cascadeMVP[_e88];
            let _e92 = (*worldPos);
            p = (_e91 * vec4<f32>(_e92.x, _e92.y, _e92.z, 1f)).xyz;
            let _e100 = p[0u];
            let _e103 = p[1u];
            let _e106 = (max(abs(_e100), abs(_e103)) >= 0.99f);
            phi_378_ = _e106;
            if !(_e106) {
                let _e109 = p[2u];
                phi_378_ = (_e109 <= 0f);
            }
            let _e112 = phi_378_;
            phi_385_ = _e112;
            if !(_e112) {
                let _e115 = p[2u];
                phi_385_ = (_e115 >= 1f);
            }
            let _e118 = phi_385_;
            if _e118 {
                continue;
            }
            let _e119 = c;
            (*outCascade) = _e119;
            let _e120 = p;
            let _e125 = vec2<i32>(((_e120.xy * 128f) + vec2(128f)));
            let _e126 = c;
            xy = vec3<i32>(_e125.x, _e125.y, _e126);
            let _e130 = xy;
            let _e136 = textureLoad(shadowMap, vec2<i32>(_e130.x, _e130.y), i32(_e130.z), 0i);
            world_1 = _e136.x;
            let _e138 = xy;
            let _e139 = (_e138 + vec3<i32>(256i, 0i, 0i));
            let _e145 = textureLoad(shadowMap, vec2<i32>(_e139.x, _e139.y), i32(_e139.z), 0i);
            model = _e145.x;
            let _e147 = c;
            let _e148 = c;
            let _e154 = world_1;
            param = _e154;
            let _e155 = model;
            param_1 = _e155;
            let _e157 = p[2u];
            param_2 = _e157;
            param_3 = ((1.5f + (f32((_e147 * _e148)) * 2f)) / 8192f);
            let _e158 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e158;
        } else {
            break;
        }
        continuing {
            let _e159 = c;
            c = (_e159 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e80 = (*rgb);
    let _e81 = shadowData_1;
    param_4 = _e81.xyz;
    let _e84 = shadowData_1[3u];
    param_5 = _e84;
    let _e85 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e86 = param_6;
    ignoredCascade = _e86;
    return (_e80 * _e85);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_3_ {
        let _e77 = (*rgb_1);
        param_7 = _e77;
        let _e78 = frag_tex_coord0_1;
        param_8 = _e78;
        let _e79 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e79;
    }
    let _e80 = (*rgb_1);
    return _e80;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e77 = (*rgb_2);
    let _e80 = unnamed.worldLightParams[0u];
    boosted = (_e77 * _e80);
    let _e83 = boosted[0u];
    let _e85 = boosted[1u];
    let _e87 = boosted[2u];
    peak = max(_e83, max(_e85, _e87));
    let _e90 = peak;
    if (_e90 > 1f) {
        let _e92 = peak;
        let _e93 = boosted;
        boosted = (_e93 / vec3(_e92));
    }
    let _e96 = boosted;
    return _e96;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e78 = (*c_1);
    (*c_1) = max(_e78, vec3<f32>(0f, 0f, 0f));
    let _e80 = (*c_1);
    cutoff = (_e80 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e82 = (*c_1);
    lo = (_e82 / vec3(12.92f));
    let _e85 = (*c_1);
    hi = pow(((_e85 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e90 = hi;
    let _e91 = lo;
    let _e92 = cutoff;
    return mix(_e90, _e91, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e92));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e80 = (*role);
    let _e82 = (*role);
    let _e87 = unnamed.packed_indices[(_e80 / 4u)][(_e82 % 4u)];
    let _e90 = (*role);
    let _e92 = (*role);
    let _e97 = unnamed.packed_indices[(_e90 / 4u)][(_e92 % 4u)];
    let _e102 = (*uv);
    let _e103 = textureSample(wired_bindless_images[(_e87 & 4095u)], wired_bindless_samplers[((_e97 >> bitcast<u32>(12i)) & 255u)], _e102);
    c_2 = _e103;
    let _e104 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e104))) == 0i) {
        let _e109 = c_2;
        param_9 = _e109.xyz;
        let _e111 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e111.x;
        c_2[1u] = _e111.y;
        c_2[2u] = _e111.z;
    }
    let _e118 = (*slot);
    if (lightmap_slot == (_e118 + 1i)) {
        let _e121 = c_2;
        param_10 = _e121.xyz;
        let _e123 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e123.x;
        c_2[1u] = _e123.y;
        c_2[2u] = _e123.z;
    }
    let _e130 = c_2;
    return _e130;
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

    param_11 = 0u;
    let _e86 = frag_tex_coord0_1;
    param_12 = _e86;
    param_13 = 0i;
    let _e87 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e87;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e92 = sampledColor0_;
    let _e93 = frag_color;
    color0_ = (_e92 * _e93);
    let _e95 = color0_;
    base = _e95;
    let _e96 = color0_;
    base = _e96;
    let _e97 = base;
    param_14 = _e97.xyz;
    let _e99 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_14));
    base[0u] = _e99.x;
    base[1u] = _e99.y;
    base[2u] = _e99.z;
    if override_type_3_1 {
        let _e108 = unnamed.worldLightParams[1u];
        wetness = clamp(_e108, 0f, 1f);
        let _e112 = unnamed.worldLightParams[2u];
        frost = clamp(_e112, 0f, 1f);
        let _e114 = base;
        luminance = dot(_e114.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e117 = wetness;
        let _e119 = base;
        let _e121 = (_e119.xyz * mix(1f, 0.82f, _e117));
        base[0u] = _e121.x;
        base[1u] = _e121.y;
        base[2u] = _e121.z;
        let _e128 = base;
        let _e130 = luminance;
        let _e132 = luminance;
        let _e134 = luminance;
        let _e136 = frost;
        let _e139 = mix(_e128.xyz, vec3<f32>((_e130 * 0.88f), (_e132 * 0.94f), _e134), vec3((_e136 * 0.55f)));
        base[0u] = _e139.x;
        base[1u] = _e139.y;
        base[2u] = _e139.z;
    }
    let _e148 = unnamed.materialFactors[0u];
    if (_e148 >= 0f) {
        let _e151 = unnamed.materialBaseColor;
        let _e152 = base;
        base = (_e152 * _e151);
    }
    let _e154 = color0_;
    let _e157 = unnamed.emissionRadiance;
    let _e160 = base;
    let _e162 = (_e160.xyz + (_e154.xyz * _e157.xyz));
    base[0u] = _e162.x;
    base[1u] = _e162.y;
    base[2u] = _e162.z;
    let _e169 = wired_advanced_fog_enabled_u0028_();
    if _e169 {
        let _e170 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e170;
        let _e171 = base;
        let _e174 = unnamed.advancedFogColorDensity;
        let _e176 = fogAmount;
        let _e178 = mix(_e171.xyz, _e174.xyz, vec3(_e176));
        base[0u] = _e178.x;
        base[1u] = _e178.y;
        base[2u] = _e178.z;
    }
    if override_type_3_2 {
        let _e186 = base[3u];
        if (_e186 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e188 = base;
            let _e190 = base;
            if (dot(_e188.xyz, _e190.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e194 = base;
    out_color = _e194;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e7 = out_color;
    return _e7;
}
