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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e73 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e73 + 0.5f));
    let _e78 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e80 = fogType;
    let _e83 = fogType;
    return (((_e78 > 0.5f) && (_e80 >= 1i)) && (_e83 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e73 = wired_advanced_fog_enabled_u0028_();
    if !(_e73) {
        return 0f;
    }
    let _e76 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e76, 0.000001f));
    let _e81 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e81 + 0.5f));
    let _e84 = fogType_1;
    if (_e84 == 1i) {
        let _e88 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e88 <= 0f) {
            return 0f;
        }
        let _e90 = viewDepth;
        let _e93 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e90 / _e93), 0f, 1f);
    }
    let _e98 = unnamed.advancedFogColorDensity[3u];
    let _e100 = viewDepth;
    opticalDepth = (max(_e98, 0f) * _e100);
    let _e102 = fogType_1;
    if (_e102 == 2i) {
        let _e104 = opticalDepth;
        return clamp((1f - exp(-(_e104))), 0f, 1f);
    }
    let _e109 = opticalDepth;
    let _e110 = opticalDepth;
    return clamp((1f - exp(-((_e109 * _e110)))), 0f, 1f);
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
        let _e79 = c;
        if (_e79 < 3i) {
            let _e81 = c;
            let _e84 = unnamed.cascadeMVP[_e81];
            let _e85 = (*worldPos);
            p = (_e84 * vec4<f32>(_e85.x, _e85.y, _e85.z, 1f)).xyz;
            let _e93 = p[0u];
            let _e96 = p[1u];
            let _e99 = (max(abs(_e93), abs(_e96)) >= 0.99f);
            phi_325_ = _e99;
            if !(_e99) {
                let _e102 = p[2u];
                phi_325_ = (_e102 <= 0f);
            }
            let _e105 = phi_325_;
            phi_332_ = _e105;
            if !(_e105) {
                let _e108 = p[2u];
                phi_332_ = (_e108 >= 1f);
            }
            let _e111 = phi_332_;
            if _e111 {
                continue;
            }
            let _e112 = c;
            (*outCascade) = _e112;
            let _e113 = p;
            let _e118 = vec2<i32>(((_e113.xy * 128f) + vec2(128f)));
            let _e119 = c;
            xy = vec3<i32>(_e118.x, _e118.y, _e119);
            let _e124 = p[2u];
            let _e125 = c;
            let _e126 = c;
            z = (_e124 - ((1.5f + (f32((_e125 * _e126)) * 2f)) / 8192f));
            let _e133 = xy;
            let _e139 = textureLoad(shadowMap, vec2<i32>(_e133.x, _e133.y), i32(_e133.z), 0i);
            let _e141 = z;
            world = select(1f, 0.88f, (_e139.x < _e141));
            let _e144 = xy;
            let _e145 = (_e144 + vec3<i32>(256i, 0i, 0i));
            let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
            let _e153 = z;
            model = select(1f, 0.48f, (_e151.x < _e153));
            let _e156 = world;
            let _e157 = model;
            return (_e156 * _e157);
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
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e76 = (*rgb);
    let _e77 = shadowData_1;
    param = _e77.xyz;
    let _e80 = shadowData_1[3u];
    param_1 = _e80;
    let _e81 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e82 = param_2;
    ignoredCascade = _e82;
    return (_e76 * _e81);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;

    if override_type_3_ {
        let _e73 = (*rgb_1);
        param_3 = _e73;
        let _e74 = frag_tex_coord0_1;
        param_4 = _e74;
        let _e75 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e75;
    }
    let _e76 = (*rgb_1);
    return _e76;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e73 = (*rgb_2);
    let _e76 = unnamed.worldLightParams[0u];
    boosted = (_e73 * _e76);
    let _e79 = boosted[0u];
    let _e81 = boosted[1u];
    let _e83 = boosted[2u];
    peak = max(_e79, max(_e81, _e83));
    let _e86 = peak;
    if (_e86 > 1f) {
        let _e88 = peak;
        let _e89 = boosted;
        boosted = (_e89 / vec3(_e88));
    }
    let _e92 = boosted;
    return _e92;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e74 = (*c_1);
    (*c_1) = max(_e74, vec3<f32>(0f, 0f, 0f));
    let _e76 = (*c_1);
    cutoff = (_e76 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e78 = (*c_1);
    lo = (_e78 / vec3(12.92f));
    let _e81 = (*c_1);
    hi = pow(((_e81 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e86 = hi;
    let _e87 = lo;
    let _e88 = cutoff;
    return mix(_e86, _e87, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e88));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e76 = (*role);
    let _e78 = (*role);
    let _e83 = unnamed.packed_indices[(_e76 / 4u)][(_e78 % 4u)];
    let _e86 = (*role);
    let _e88 = (*role);
    let _e93 = unnamed.packed_indices[(_e86 / 4u)][(_e88 % 4u)];
    let _e98 = (*uv);
    let _e99 = textureSample(wired_bindless_images[(_e83 & 4095u)], wired_bindless_samplers[((_e93 >> bitcast<u32>(12i)) & 255u)], _e98);
    c_2 = _e99;
    let _e100 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e100))) == 0i) {
        let _e105 = c_2;
        param_5 = _e105.xyz;
        let _e107 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e107.x;
        c_2[1u] = _e107.y;
        c_2[2u] = _e107.z;
    }
    let _e114 = (*slot);
    if (lightmap_slot == (_e114 + 1i)) {
        let _e117 = c_2;
        param_6 = _e117.xyz;
        let _e119 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e119.x;
        c_2[1u] = _e119.y;
        c_2[2u] = _e119.z;
    }
    let _e126 = c_2;
    return _e126;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_7: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_8: u32;
    var param_9: vec2<f32>;
    var param_10: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_11: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e83 = frag_color0In_1;
    param_7 = _e83.xyz;
    let _e85 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e87 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e85.x, _e85.y, _e85.z, _e87);
    param_8 = 0u;
    let _e92 = frag_tex_coord0_1;
    param_9 = _e92;
    param_10 = 0i;
    let _e93 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor0_ = _e93;
    let _e94 = sampledColor0_;
    let _e95 = frag_color0_;
    color0_ = (_e94 * _e95);
    let _e97 = color0_;
    base = _e97;
    let _e98 = color0_;
    base = _e98;
    let _e99 = base;
    param_11 = _e99.xyz;
    let _e101 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_11));
    base[0u] = _e101.x;
    base[1u] = _e101.y;
    base[2u] = _e101.z;
    if override_type_3_1 {
        let _e110 = unnamed.worldLightParams[1u];
        wetness = clamp(_e110, 0f, 1f);
        let _e114 = unnamed.worldLightParams[2u];
        frost = clamp(_e114, 0f, 1f);
        let _e116 = base;
        luminance = dot(_e116.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e119 = wetness;
        let _e121 = base;
        let _e123 = (_e121.xyz * mix(1f, 0.82f, _e119));
        base[0u] = _e123.x;
        base[1u] = _e123.y;
        base[2u] = _e123.z;
        let _e130 = base;
        let _e132 = luminance;
        let _e134 = luminance;
        let _e136 = luminance;
        let _e138 = frost;
        let _e141 = mix(_e130.xyz, vec3<f32>((_e132 * 0.88f), (_e134 * 0.94f), _e136), vec3((_e138 * 0.55f)));
        base[0u] = _e141.x;
        base[1u] = _e141.y;
        base[2u] = _e141.z;
    }
    let _e150 = unnamed.materialFactors[0u];
    if (_e150 >= 0f) {
        let _e153 = unnamed.materialBaseColor;
        let _e154 = base;
        base = (_e154 * _e153);
    }
    let _e156 = color0_;
    let _e159 = unnamed.emissionRadiance;
    let _e162 = base;
    let _e164 = (_e162.xyz + (_e156.xyz * _e159.xyz));
    base[0u] = _e164.x;
    base[1u] = _e164.y;
    base[2u] = _e164.z;
    let _e171 = wired_advanced_fog_enabled_u0028_();
    if _e171 {
        let _e172 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e172;
        let _e173 = base;
        let _e176 = unnamed.advancedFogColorDensity;
        let _e178 = fogAmount;
        let _e180 = mix(_e173.xyz, _e176.xyz, vec3(_e178));
        base[0u] = _e180.x;
        base[1u] = _e180.y;
        base[2u] = _e180.z;
    }
    if override_type_3_2 {
        let _e188 = base[3u];
        if (_e188 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e190 = base;
            let _e192 = base;
            if (dot(_e190.xyz, _e192.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e196 = base;
    out_color = _e196;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e9 = out_color;
    return _e9;
}
