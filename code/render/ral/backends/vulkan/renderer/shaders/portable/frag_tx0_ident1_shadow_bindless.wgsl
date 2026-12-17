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

    let _e72 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e72 + 0.5f));
    let _e77 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e79 = fogType;
    let _e82 = fogType;
    return (((_e77 > 0.5f) && (_e79 >= 1i)) && (_e82 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e72 = wired_advanced_fog_enabled_u0028_();
    if !(_e72) {
        return 0f;
    }
    let _e75 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e75, 0.000001f));
    let _e80 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e80 + 0.5f));
    let _e83 = fogType_1;
    if (_e83 == 1i) {
        let _e87 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e87 <= 0f) {
            return 0f;
        }
        let _e89 = viewDepth;
        let _e92 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e89 / _e92), 0f, 1f);
    }
    let _e97 = unnamed.advancedFogColorDensity[3u];
    let _e99 = viewDepth;
    opticalDepth = (max(_e97, 0f) * _e99);
    let _e101 = fogType_1;
    if (_e101 == 2i) {
        let _e103 = opticalDepth;
        return clamp((1f - exp(-(_e103))), 0f, 1f);
    }
    let _e108 = opticalDepth;
    let _e109 = opticalDepth;
    return clamp((1f - exp(-((_e108 * _e109)))), 0f, 1f);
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
        let _e78 = c;
        if (_e78 < 3i) {
            let _e80 = c;
            let _e83 = unnamed.cascadeMVP[_e80];
            let _e84 = (*worldPos);
            p = (_e83 * vec4<f32>(_e84.x, _e84.y, _e84.z, 1f)).xyz;
            let _e92 = p[0u];
            let _e95 = p[1u];
            let _e98 = (max(abs(_e92), abs(_e95)) >= 0.99f);
            phi_325_ = _e98;
            if !(_e98) {
                let _e101 = p[2u];
                phi_325_ = (_e101 <= 0f);
            }
            let _e104 = phi_325_;
            phi_332_ = _e104;
            if !(_e104) {
                let _e107 = p[2u];
                phi_332_ = (_e107 >= 1f);
            }
            let _e110 = phi_332_;
            if _e110 {
                continue;
            }
            let _e111 = c;
            (*outCascade) = _e111;
            let _e112 = p;
            let _e117 = vec2<i32>(((_e112.xy * 128f) + vec2(128f)));
            let _e118 = c;
            xy = vec3<i32>(_e117.x, _e117.y, _e118);
            let _e123 = p[2u];
            let _e124 = c;
            let _e125 = c;
            z = (_e123 - ((1.5f + (f32((_e124 * _e125)) * 2f)) / 8192f));
            let _e132 = xy;
            let _e138 = textureLoad(shadowMap, vec2<i32>(_e132.x, _e132.y), i32(_e132.z), 0i);
            let _e140 = z;
            world = select(1f, 0.88f, (_e138.x < _e140));
            let _e143 = xy;
            let _e144 = (_e143 + vec3<i32>(256i, 0i, 0i));
            let _e150 = textureLoad(shadowMap, vec2<i32>(_e144.x, _e144.y), i32(_e144.z), 0i);
            let _e152 = z;
            model = select(1f, 0.48f, (_e150.x < _e152));
            let _e155 = world;
            let _e156 = model;
            return (_e155 * _e156);
        } else {
            break;
        }
        continuing {
            let _e158 = c;
            c = (_e158 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e75 = (*rgb);
    let _e76 = shadowData_1;
    param = _e76.xyz;
    let _e79 = shadowData_1[3u];
    param_1 = _e79;
    let _e80 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e81 = param_2;
    ignoredCascade = _e81;
    return (_e75 * _e80);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;

    if override_type_3_ {
        let _e72 = (*rgb_1);
        param_3 = _e72;
        let _e73 = frag_tex_coord0_1;
        param_4 = _e73;
        let _e74 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e74;
    }
    let _e75 = (*rgb_1);
    return _e75;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e72 = (*rgb_2);
    let _e75 = unnamed.worldLightParams[0u];
    boosted = (_e72 * _e75);
    let _e78 = boosted[0u];
    let _e80 = boosted[1u];
    let _e82 = boosted[2u];
    peak = max(_e78, max(_e80, _e82));
    let _e85 = peak;
    if (_e85 > 1f) {
        let _e87 = peak;
        let _e88 = boosted;
        boosted = (_e88 / vec3(_e87));
    }
    let _e91 = boosted;
    return _e91;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e73 = (*c_1);
    (*c_1) = max(_e73, vec3<f32>(0f, 0f, 0f));
    let _e75 = (*c_1);
    cutoff = (_e75 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e77 = (*c_1);
    lo = (_e77 / vec3(12.92f));
    let _e80 = (*c_1);
    hi = pow(((_e80 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e85 = hi;
    let _e86 = lo;
    let _e87 = cutoff;
    return mix(_e85, _e86, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e87));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e75 = (*role);
    let _e77 = (*role);
    let _e82 = unnamed.packed_indices[(_e75 / 4u)][(_e77 % 4u)];
    let _e85 = (*role);
    let _e87 = (*role);
    let _e92 = unnamed.packed_indices[(_e85 / 4u)][(_e87 % 4u)];
    let _e97 = (*uv);
    let _e98 = textureSample(wired_bindless_images[(_e82 & 4095u)], wired_bindless_samplers[((_e92 >> bitcast<u32>(12i)) & 255u)], _e97);
    c_2 = _e98;
    let _e99 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e99))) == 0i) {
        let _e104 = c_2;
        param_5 = _e104.xyz;
        let _e106 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e106.x;
        c_2[1u] = _e106.y;
        c_2[2u] = _e106.z;
    }
    let _e113 = (*slot);
    if (lightmap_slot == (_e113 + 1i)) {
        let _e116 = c_2;
        param_6 = _e116.xyz;
        let _e118 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e118.x;
        c_2[1u] = _e118.y;
        c_2[2u] = _e118.z;
    }
    let _e125 = c_2;
    return _e125;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_7: u32;
    var param_8: vec2<f32>;
    var param_9: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_10: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    param_7 = 0u;
    let _e80 = frag_tex_coord0_1;
    param_8 = _e80;
    param_9 = 0i;
    let _e81 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e81;
    let _e82 = sampledColor0_;
    color0_ = _e82;
    let _e83 = color0_;
    base = _e83;
    let _e84 = color0_;
    base = _e84;
    let _e85 = base;
    param_10 = _e85.xyz;
    let _e87 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_10));
    base[0u] = _e87.x;
    base[1u] = _e87.y;
    base[2u] = _e87.z;
    if override_type_3_1 {
        let _e96 = unnamed.worldLightParams[1u];
        wetness = clamp(_e96, 0f, 1f);
        let _e100 = unnamed.worldLightParams[2u];
        frost = clamp(_e100, 0f, 1f);
        let _e102 = base;
        luminance = dot(_e102.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e105 = wetness;
        let _e107 = base;
        let _e109 = (_e107.xyz * mix(1f, 0.82f, _e105));
        base[0u] = _e109.x;
        base[1u] = _e109.y;
        base[2u] = _e109.z;
        let _e116 = base;
        let _e118 = luminance;
        let _e120 = luminance;
        let _e122 = luminance;
        let _e124 = frost;
        let _e127 = mix(_e116.xyz, vec3<f32>((_e118 * 0.88f), (_e120 * 0.94f), _e122), vec3((_e124 * 0.55f)));
        base[0u] = _e127.x;
        base[1u] = _e127.y;
        base[2u] = _e127.z;
    }
    let _e136 = unnamed.materialFactors[0u];
    if (_e136 >= 0f) {
        let _e139 = unnamed.materialBaseColor;
        let _e140 = base;
        base = (_e140 * _e139);
    }
    let _e142 = color0_;
    let _e145 = unnamed.emissionRadiance;
    let _e148 = base;
    let _e150 = (_e148.xyz + (_e142.xyz * _e145.xyz));
    base[0u] = _e150.x;
    base[1u] = _e150.y;
    base[2u] = _e150.z;
    let _e157 = wired_advanced_fog_enabled_u0028_();
    if _e157 {
        let _e158 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e158;
        let _e159 = base;
        let _e162 = unnamed.advancedFogColorDensity;
        let _e164 = fogAmount;
        let _e166 = mix(_e159.xyz, _e162.xyz, vec3(_e164));
        base[0u] = _e166.x;
        base[1u] = _e166.y;
        base[2u] = _e166.z;
    }
    if override_type_3_2 {
        let _e174 = base[3u];
        if (_e174 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e176 = base;
            let _e178 = base;
            if (dot(_e176.xyz, _e178.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e182 = base;
    out_color = _e182;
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
