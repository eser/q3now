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

    let _e75 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e75 + 0.5f));
    let _e80 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e82 = fogType;
    let _e85 = fogType;
    return (((_e80 > 0.5f) && (_e82 >= 1i)) && (_e85 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e75 = wired_advanced_fog_enabled_u0028_();
    if !(_e75) {
        return 0f;
    }
    let _e78 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e78, 0.000001f));
    let _e83 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e83 + 0.5f));
    let _e86 = fogType_1;
    if (_e86 == 1i) {
        let _e90 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e90 <= 0f) {
            return 0f;
        }
        let _e92 = viewDepth;
        let _e95 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e92 / _e95), 0f, 1f);
    }
    let _e100 = unnamed.advancedFogColorDensity[3u];
    let _e102 = viewDepth;
    opticalDepth = (max(_e100, 0f) * _e102);
    let _e104 = fogType_1;
    if (_e104 == 2i) {
        let _e106 = opticalDepth;
        return clamp((1f - exp(-(_e106))), 0f, 1f);
    }
    let _e111 = opticalDepth;
    let _e112 = opticalDepth;
    return clamp((1f - exp(-((_e111 * _e112)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e79 = (*receiver);
    let _e80 = (*bias);
    z = (_e79 - _e80);
    let _e82 = (*worldDepth);
    let _e83 = z;
    world = select(1f, 0.88f, (_e82 < _e83));
    let _e86 = (*modelDepth);
    let _e87 = z;
    let _e88 = (_e86 >= _e87);
    phi_319_ = _e88;
    if !(_e88) {
        let _e90 = (*worldDepth);
        let _e91 = (*modelDepth);
        let _e93 = (*worldDepth);
        let _e94 = z;
        phi_319_ = ((_e90 > _e91) && (_e93 < _e94));
    }
    let _e98 = phi_319_;
    if _e98 {
        let _e99 = world;
        return _e99;
    }
    let _e100 = (*receiver);
    let _e101 = (*modelDepth);
    gap = ((_e100 - _e101) * 8192f);
    let _e104 = world;
    let _e105 = gap;
    return (_e104 * (0.48f + (0.52f * smoothstep(80f, 112f, _e105))));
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
        let _e84 = c;
        if (_e84 < 3i) {
            let _e86 = c;
            let _e89 = unnamed.cascadeMVP[_e86];
            let _e90 = (*worldPos);
            p = (_e89 * vec4<f32>(_e90.x, _e90.y, _e90.z, 1f)).xyz;
            let _e98 = p[0u];
            let _e101 = p[1u];
            let _e104 = (max(abs(_e98), abs(_e101)) >= 0.99f);
            phi_378_ = _e104;
            if !(_e104) {
                let _e107 = p[2u];
                phi_378_ = (_e107 <= 0f);
            }
            let _e110 = phi_378_;
            phi_385_ = _e110;
            if !(_e110) {
                let _e113 = p[2u];
                phi_385_ = (_e113 >= 1f);
            }
            let _e116 = phi_385_;
            if _e116 {
                continue;
            }
            let _e117 = c;
            (*outCascade) = _e117;
            let _e118 = p;
            let _e123 = vec2<i32>(((_e118.xy * 128f) + vec2(128f)));
            let _e124 = c;
            xy = vec3<i32>(_e123.x, _e123.y, _e124);
            let _e128 = xy;
            let _e134 = textureLoad(shadowMap, vec2<i32>(_e128.x, _e128.y), i32(_e128.z), 0i);
            world_1 = _e134.x;
            let _e136 = xy;
            let _e137 = (_e136 + vec3<i32>(256i, 0i, 0i));
            let _e143 = textureLoad(shadowMap, vec2<i32>(_e137.x, _e137.y), i32(_e137.z), 0i);
            model = _e143.x;
            let _e145 = c;
            let _e146 = c;
            let _e152 = world_1;
            param = _e152;
            let _e153 = model;
            param_1 = _e153;
            let _e155 = p[2u];
            param_2 = _e155;
            param_3 = ((1.5f + (f32((_e145 * _e146)) * 2f)) / 8192f);
            let _e156 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e156;
        } else {
            break;
        }
        continuing {
            let _e157 = c;
            c = (_e157 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e78 = (*rgb);
    let _e79 = shadowData_1;
    param_4 = _e79.xyz;
    let _e82 = shadowData_1[3u];
    param_5 = _e82;
    let _e83 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e84 = param_6;
    ignoredCascade = _e84;
    return (_e78 * _e83);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_3_ {
        let _e75 = (*rgb_1);
        param_7 = _e75;
        let _e76 = frag_tex_coord0_1;
        param_8 = _e76;
        let _e77 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e77;
    }
    let _e78 = (*rgb_1);
    return _e78;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e75 = (*rgb_2);
    let _e78 = unnamed.worldLightParams[0u];
    boosted = (_e75 * _e78);
    let _e81 = boosted[0u];
    let _e83 = boosted[1u];
    let _e85 = boosted[2u];
    peak = max(_e81, max(_e83, _e85));
    let _e88 = peak;
    if (_e88 > 1f) {
        let _e90 = peak;
        let _e91 = boosted;
        boosted = (_e91 / vec3(_e90));
    }
    let _e94 = boosted;
    return _e94;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e76 = (*c_1);
    (*c_1) = max(_e76, vec3<f32>(0f, 0f, 0f));
    let _e78 = (*c_1);
    cutoff = (_e78 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e80 = (*c_1);
    lo = (_e80 / vec3(12.92f));
    let _e83 = (*c_1);
    hi = pow(((_e83 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e88 = hi;
    let _e89 = lo;
    let _e90 = cutoff;
    return mix(_e88, _e89, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e90));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e78 = (*role);
    let _e80 = (*role);
    let _e85 = unnamed.packed_indices[(_e78 / 4u)][(_e80 % 4u)];
    let _e88 = (*role);
    let _e90 = (*role);
    let _e95 = unnamed.packed_indices[(_e88 / 4u)][(_e90 % 4u)];
    let _e100 = (*uv);
    let _e101 = textureSample(wired_bindless_images[(_e85 & 4095u)], wired_bindless_samplers[((_e95 >> bitcast<u32>(12i)) & 255u)], _e100);
    c_2 = _e101;
    let _e102 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e102))) == 0i) {
        let _e107 = c_2;
        param_9 = _e107.xyz;
        let _e109 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e109.x;
        c_2[1u] = _e109.y;
        c_2[2u] = _e109.z;
    }
    let _e116 = (*slot);
    if (lightmap_slot == (_e116 + 1i)) {
        let _e119 = c_2;
        param_10 = _e119.xyz;
        let _e121 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e121.x;
        c_2[1u] = _e121.y;
        c_2[2u] = _e121.z;
    }
    let _e128 = c_2;
    return _e128;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_14: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    param_11 = 0u;
    let _e83 = frag_tex_coord0_1;
    param_12 = _e83;
    param_13 = 0i;
    let _e84 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e84;
    let _e85 = sampledColor0_;
    color0_ = _e85;
    let _e86 = color0_;
    base = _e86;
    let _e87 = color0_;
    base = _e87;
    let _e88 = base;
    param_14 = _e88.xyz;
    let _e90 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_14));
    base[0u] = _e90.x;
    base[1u] = _e90.y;
    base[2u] = _e90.z;
    if override_type_3_1 {
        let _e99 = unnamed.worldLightParams[1u];
        wetness = clamp(_e99, 0f, 1f);
        let _e103 = unnamed.worldLightParams[2u];
        frost = clamp(_e103, 0f, 1f);
        let _e105 = base;
        luminance = dot(_e105.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e108 = wetness;
        let _e110 = base;
        let _e112 = (_e110.xyz * mix(1f, 0.82f, _e108));
        base[0u] = _e112.x;
        base[1u] = _e112.y;
        base[2u] = _e112.z;
        let _e119 = base;
        let _e121 = luminance;
        let _e123 = luminance;
        let _e125 = luminance;
        let _e127 = frost;
        let _e130 = mix(_e119.xyz, vec3<f32>((_e121 * 0.88f), (_e123 * 0.94f), _e125), vec3((_e127 * 0.55f)));
        base[0u] = _e130.x;
        base[1u] = _e130.y;
        base[2u] = _e130.z;
    }
    let _e139 = unnamed.materialFactors[0u];
    if (_e139 >= 0f) {
        let _e142 = unnamed.materialBaseColor;
        let _e143 = base;
        base = (_e143 * _e142);
    }
    let _e145 = color0_;
    let _e148 = unnamed.emissionRadiance;
    let _e151 = base;
    let _e153 = (_e151.xyz + (_e145.xyz * _e148.xyz));
    base[0u] = _e153.x;
    base[1u] = _e153.y;
    base[2u] = _e153.z;
    let _e160 = wired_advanced_fog_enabled_u0028_();
    if _e160 {
        let _e161 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e161;
        let _e162 = base;
        let _e165 = unnamed.advancedFogColorDensity;
        let _e167 = fogAmount;
        let _e169 = mix(_e162.xyz, _e165.xyz, vec3(_e167));
        base[0u] = _e169.x;
        base[1u] = _e169.y;
        base[2u] = _e169.z;
    }
    if override_type_3_2 {
        let _e177 = base[3u];
        if (_e177 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e179 = base;
            let _e181 = base;
            if (dot(_e179.xyz, _e181.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e185 = base;
    out_color = _e185;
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
