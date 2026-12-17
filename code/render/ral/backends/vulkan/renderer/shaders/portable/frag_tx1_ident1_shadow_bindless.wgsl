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
override override_type_3_1: bool = (lightmap_slot == 2i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_5: bool = (discard_mode == 1i);
override override_type_3_6: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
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

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_325_: bool;
    var phi_332_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e83 = c;
        if (_e83 < 3i) {
            let _e85 = c;
            let _e88 = unnamed.cascadeMVP[_e85];
            let _e89 = (*worldPos);
            p = (_e88 * vec4<f32>(_e89.x, _e89.y, _e89.z, 1f)).xyz;
            let _e97 = p[0u];
            let _e100 = p[1u];
            let _e103 = (max(abs(_e97), abs(_e100)) >= 0.99f);
            phi_325_ = _e103;
            if !(_e103) {
                let _e106 = p[2u];
                phi_325_ = (_e106 <= 0f);
            }
            let _e109 = phi_325_;
            phi_332_ = _e109;
            if !(_e109) {
                let _e112 = p[2u];
                phi_332_ = (_e112 >= 1f);
            }
            let _e115 = phi_332_;
            if _e115 {
                continue;
            }
            let _e116 = c;
            (*outCascade) = _e116;
            let _e117 = p;
            let _e122 = vec2<i32>(((_e117.xy * 128f) + vec2(128f)));
            let _e123 = c;
            xy = vec3<i32>(_e122.x, _e122.y, _e123);
            let _e128 = p[2u];
            let _e129 = c;
            let _e130 = c;
            z = (_e128 - ((1.5f + (f32((_e129 * _e130)) * 2f)) / 8192f));
            let _e137 = xy;
            let _e143 = textureLoad(shadowMap, vec2<i32>(_e137.x, _e137.y), i32(_e137.z), 0i);
            let _e145 = z;
            world = select(1f, 0.88f, (_e143.x < _e145));
            let _e148 = xy;
            let _e149 = (_e148 + vec3<i32>(256i, 0i, 0i));
            let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
            let _e157 = z;
            model = select(1f, 0.48f, (_e155.x < _e157));
            let _e160 = world;
            let _e161 = model;
            return (_e160 * _e161);
        } else {
            break;
        }
        continuing {
            let _e163 = c;
            c = (_e163 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e80 = (*rgb);
    let _e81 = shadowData_1;
    param = _e81.xyz;
    let _e84 = shadowData_1[3u];
    param_1 = _e84;
    let _e85 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e86 = param_2;
    ignoredCascade = _e86;
    return (_e80 * _e85);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_3_ {
        let _e79 = (*rgb_1);
        param_3 = _e79;
        let _e80 = frag_tex_coord0_1;
        param_4 = _e80;
        let _e81 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e81;
    }
    if override_type_3_1 {
        let _e82 = (*rgb_1);
        param_5 = _e82;
        let _e83 = frag_tex_coord1_1;
        param_6 = _e83;
        let _e84 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e84;
    }
    let _e85 = (*rgb_1);
    return _e85;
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
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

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
        param_7 = _e109.xyz;
        let _e111 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e111.x;
        c_2[1u] = _e111.y;
        c_2[2u] = _e111.z;
    }
    let _e118 = (*slot);
    if (lightmap_slot == (_e118 + 1i)) {
        let _e121 = c_2;
        param_8 = _e121.xyz;
        let _e123 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e123.x;
        c_2[1u] = _e123.y;
        c_2[2u] = _e123.z;
    }
    let _e130 = c_2;
    return _e130;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var param_11: i32;
    var sampledColor1_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_15: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    param_9 = 0u;
    let _e92 = frag_tex_coord0_1;
    param_10 = _e92;
    param_11 = 0i;
    let _e93 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor0_ = _e93;
    param_12 = 1u;
    let _e94 = frag_tex_coord1_1;
    param_13 = _e94;
    param_14 = 1i;
    let _e95 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor1_ = _e95;
    let _e96 = sampledColor0_;
    color0_ = _e96;
    if override_type_3_2 {
        let _e97 = sampledColor1_;
        color1_ = _e97;
        let _e98 = color0_;
        let _e100 = color1_;
        let _e102 = (_e98.xyz + _e100.xyz);
        let _e104 = color0_[3u];
        let _e106 = color1_[3u];
        base = vec4<f32>(_e102.x, _e102.y, _e102.z, (_e104 * _e106));
    } else {
        if override_type_3_3 {
            let _e112 = sampledColor1_;
            color1_1 = _e112;
            let _e113 = color0_;
            let _e115 = color1_1;
            let _e117 = (_e113.xyz + _e115.xyz);
            let _e119 = color0_[3u];
            let _e121 = color1_1[3u];
            base = vec4<f32>(_e117.x, _e117.y, _e117.z, (_e119 * _e121));
        } else {
            let _e127 = sampledColor1_;
            color1_2 = _e127;
            let _e128 = color0_;
            let _e130 = color1_2;
            let _e132 = (_e128.xyz * _e130.xyz);
            base[0u] = _e132.x;
            base[1u] = _e132.y;
            base[2u] = _e132.z;
            let _e140 = color0_[3u];
            let _e142 = color1_2[3u];
            base[3u] = (_e140 * _e142);
        }
    }
    let _e145 = base;
    param_15 = _e145.xyz;
    let _e147 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e147.x;
    base[1u] = _e147.y;
    base[2u] = _e147.z;
    if override_type_3_4 {
        let _e156 = unnamed.worldLightParams[1u];
        wetness = clamp(_e156, 0f, 1f);
        let _e160 = unnamed.worldLightParams[2u];
        frost = clamp(_e160, 0f, 1f);
        let _e162 = base;
        luminance = dot(_e162.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e165 = wetness;
        let _e167 = base;
        let _e169 = (_e167.xyz * mix(1f, 0.82f, _e165));
        base[0u] = _e169.x;
        base[1u] = _e169.y;
        base[2u] = _e169.z;
        let _e176 = base;
        let _e178 = luminance;
        let _e180 = luminance;
        let _e182 = luminance;
        let _e184 = frost;
        let _e187 = mix(_e176.xyz, vec3<f32>((_e178 * 0.88f), (_e180 * 0.94f), _e182), vec3((_e184 * 0.55f)));
        base[0u] = _e187.x;
        base[1u] = _e187.y;
        base[2u] = _e187.z;
    }
    let _e196 = unnamed.materialFactors[0u];
    if (_e196 >= 0f) {
        let _e199 = unnamed.materialBaseColor;
        let _e200 = base;
        base = (_e200 * _e199);
    }
    let _e202 = color0_;
    let _e205 = unnamed.emissionRadiance;
    let _e208 = base;
    let _e210 = (_e208.xyz + (_e202.xyz * _e205.xyz));
    base[0u] = _e210.x;
    base[1u] = _e210.y;
    base[2u] = _e210.z;
    let _e217 = wired_advanced_fog_enabled_u0028_();
    if _e217 {
        let _e218 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e218;
        let _e219 = base;
        let _e222 = unnamed.advancedFogColorDensity;
        let _e224 = fogAmount;
        let _e226 = mix(_e219.xyz, _e222.xyz, vec3(_e224));
        base[0u] = _e226.x;
        base[1u] = _e226.y;
        base[2u] = _e226.z;
    }
    if override_type_3_5 {
        let _e234 = base[3u];
        if (_e234 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e236 = base;
            let _e238 = base;
            if (dot(_e236.xyz, _e238.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e242 = base;
    out_color = _e242;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e9 = out_color;
    return _e9;
}
