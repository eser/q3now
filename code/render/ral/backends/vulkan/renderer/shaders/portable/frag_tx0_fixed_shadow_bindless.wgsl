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

    let _e74 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e74 + 0.5f));
    let _e79 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e81 = fogType;
    let _e84 = fogType;
    return (((_e79 > 0.5f) && (_e81 >= 1i)) && (_e84 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e74 = wired_advanced_fog_enabled_u0028_();
    if !(_e74) {
        return 0f;
    }
    let _e77 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e77, 0.000001f));
    let _e82 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e82 + 0.5f));
    let _e85 = fogType_1;
    if (_e85 == 1i) {
        let _e89 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e89 <= 0f) {
            return 0f;
        }
        let _e91 = viewDepth;
        let _e94 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e91 / _e94), 0f, 1f);
    }
    let _e99 = unnamed.advancedFogColorDensity[3u];
    let _e101 = viewDepth;
    opticalDepth = (max(_e99, 0f) * _e101);
    let _e103 = fogType_1;
    if (_e103 == 2i) {
        let _e105 = opticalDepth;
        return clamp((1f - exp(-(_e105))), 0f, 1f);
    }
    let _e110 = opticalDepth;
    let _e111 = opticalDepth;
    return clamp((1f - exp(-((_e110 * _e111)))), 0f, 1f);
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
        let _e80 = c;
        if (_e80 < 3i) {
            let _e82 = c;
            let _e85 = unnamed.cascadeMVP[_e82];
            let _e86 = (*worldPos);
            p = (_e85 * vec4<f32>(_e86.x, _e86.y, _e86.z, 1f)).xyz;
            let _e94 = p[0u];
            let _e97 = p[1u];
            let _e100 = (max(abs(_e94), abs(_e97)) >= 0.99f);
            phi_325_ = _e100;
            if !(_e100) {
                let _e103 = p[2u];
                phi_325_ = (_e103 <= 0f);
            }
            let _e106 = phi_325_;
            phi_332_ = _e106;
            if !(_e106) {
                let _e109 = p[2u];
                phi_332_ = (_e109 >= 1f);
            }
            let _e112 = phi_332_;
            if _e112 {
                continue;
            }
            let _e113 = c;
            (*outCascade) = _e113;
            let _e114 = p;
            let _e119 = vec2<i32>(((_e114.xy * 128f) + vec2(128f)));
            let _e120 = c;
            xy = vec3<i32>(_e119.x, _e119.y, _e120);
            let _e125 = p[2u];
            let _e126 = c;
            let _e127 = c;
            z = (_e125 - ((1.5f + (f32((_e126 * _e127)) * 2f)) / 8192f));
            let _e134 = xy;
            let _e140 = textureLoad(shadowMap, vec2<i32>(_e134.x, _e134.y), i32(_e134.z), 0i);
            let _e142 = z;
            world = select(1f, 0.88f, (_e140.x < _e142));
            let _e145 = xy;
            let _e146 = (_e145 + vec3<i32>(256i, 0i, 0i));
            let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
            let _e154 = z;
            model = select(1f, 0.48f, (_e152.x < _e154));
            let _e157 = world;
            let _e158 = model;
            return (_e157 * _e158);
        } else {
            break;
        }
        continuing {
            let _e160 = c;
            c = (_e160 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e77 = (*rgb);
    let _e78 = shadowData_1;
    param = _e78.xyz;
    let _e81 = shadowData_1[3u];
    param_1 = _e81;
    let _e82 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e83 = param_2;
    ignoredCascade = _e83;
    return (_e77 * _e82);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;

    if override_type_3_ {
        let _e74 = (*rgb_1);
        param_3 = _e74;
        let _e75 = frag_tex_coord0_1;
        param_4 = _e75;
        let _e76 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e76;
    }
    let _e77 = (*rgb_1);
    return _e77;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e74 = (*rgb_2);
    let _e77 = unnamed.worldLightParams[0u];
    boosted = (_e74 * _e77);
    let _e80 = boosted[0u];
    let _e82 = boosted[1u];
    let _e84 = boosted[2u];
    peak = max(_e80, max(_e82, _e84));
    let _e87 = peak;
    if (_e87 > 1f) {
        let _e89 = peak;
        let _e90 = boosted;
        boosted = (_e90 / vec3(_e89));
    }
    let _e93 = boosted;
    return _e93;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e75 = (*c_1);
    (*c_1) = max(_e75, vec3<f32>(0f, 0f, 0f));
    let _e77 = (*c_1);
    cutoff = (_e77 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e79 = (*c_1);
    lo = (_e79 / vec3(12.92f));
    let _e82 = (*c_1);
    hi = pow(((_e82 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e87 = hi;
    let _e88 = lo;
    let _e89 = cutoff;
    return mix(_e87, _e88, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e89));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e77 = (*role);
    let _e79 = (*role);
    let _e84 = unnamed.packed_indices[(_e77 / 4u)][(_e79 % 4u)];
    let _e87 = (*role);
    let _e89 = (*role);
    let _e94 = unnamed.packed_indices[(_e87 / 4u)][(_e89 % 4u)];
    let _e99 = (*uv);
    let _e100 = textureSample(wired_bindless_images[(_e84 & 4095u)], wired_bindless_samplers[((_e94 >> bitcast<u32>(12i)) & 255u)], _e99);
    c_2 = _e100;
    let _e101 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e101))) == 0i) {
        let _e106 = c_2;
        param_5 = _e106.xyz;
        let _e108 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e108.x;
        c_2[1u] = _e108.y;
        c_2[2u] = _e108.z;
    }
    let _e115 = (*slot);
    if (lightmap_slot == (_e115 + 1i)) {
        let _e118 = c_2;
        param_6 = _e118.xyz;
        let _e120 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e120.x;
        c_2[1u] = _e120.y;
        c_2[2u] = _e120.z;
    }
    let _e127 = c_2;
    return _e127;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_7: u32;
    var param_8: vec2<f32>;
    var param_9: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_10: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    param_7 = 0u;
    let _e83 = frag_tex_coord0_1;
    param_8 = _e83;
    param_9 = 0i;
    let _e84 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e84;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e89 = sampledColor0_;
    let _e90 = frag_color;
    color0_ = (_e89 * _e90);
    let _e92 = color0_;
    base = _e92;
    let _e93 = color0_;
    base = _e93;
    let _e94 = base;
    param_10 = _e94.xyz;
    let _e96 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_10));
    base[0u] = _e96.x;
    base[1u] = _e96.y;
    base[2u] = _e96.z;
    if override_type_3_1 {
        let _e105 = unnamed.worldLightParams[1u];
        wetness = clamp(_e105, 0f, 1f);
        let _e109 = unnamed.worldLightParams[2u];
        frost = clamp(_e109, 0f, 1f);
        let _e111 = base;
        luminance = dot(_e111.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e114 = wetness;
        let _e116 = base;
        let _e118 = (_e116.xyz * mix(1f, 0.82f, _e114));
        base[0u] = _e118.x;
        base[1u] = _e118.y;
        base[2u] = _e118.z;
        let _e125 = base;
        let _e127 = luminance;
        let _e129 = luminance;
        let _e131 = luminance;
        let _e133 = frost;
        let _e136 = mix(_e125.xyz, vec3<f32>((_e127 * 0.88f), (_e129 * 0.94f), _e131), vec3((_e133 * 0.55f)));
        base[0u] = _e136.x;
        base[1u] = _e136.y;
        base[2u] = _e136.z;
    }
    let _e145 = unnamed.materialFactors[0u];
    if (_e145 >= 0f) {
        let _e148 = unnamed.materialBaseColor;
        let _e149 = base;
        base = (_e149 * _e148);
    }
    let _e151 = color0_;
    let _e154 = unnamed.emissionRadiance;
    let _e157 = base;
    let _e159 = (_e157.xyz + (_e151.xyz * _e154.xyz));
    base[0u] = _e159.x;
    base[1u] = _e159.y;
    base[2u] = _e159.z;
    let _e166 = wired_advanced_fog_enabled_u0028_();
    if _e166 {
        let _e167 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e167;
        let _e168 = base;
        let _e171 = unnamed.advancedFogColorDensity;
        let _e173 = fogAmount;
        let _e175 = mix(_e168.xyz, _e171.xyz, vec3(_e173));
        base[0u] = _e175.x;
        base[1u] = _e175.y;
        base[2u] = _e175.z;
    }
    if override_type_3_2 {
        let _e183 = base[3u];
        if (_e183 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e185 = base;
            let _e187 = base;
            if (dot(_e185.xyz, _e187.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e191 = base;
    out_color = _e191;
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
