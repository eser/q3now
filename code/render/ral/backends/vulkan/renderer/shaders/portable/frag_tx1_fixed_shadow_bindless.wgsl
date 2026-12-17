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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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

    let _e79 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e79 + 0.5f));
    let _e84 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e86 = fogType;
    let _e89 = fogType;
    return (((_e84 > 0.5f) && (_e86 >= 1i)) && (_e89 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e79 = wired_advanced_fog_enabled_u0028_();
    if !(_e79) {
        return 0f;
    }
    let _e82 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e82, 0.000001f));
    let _e87 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e87 + 0.5f));
    let _e90 = fogType_1;
    if (_e90 == 1i) {
        let _e94 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e94 <= 0f) {
            return 0f;
        }
        let _e96 = viewDepth;
        let _e99 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e96 / _e99), 0f, 1f);
    }
    let _e104 = unnamed.advancedFogColorDensity[3u];
    let _e106 = viewDepth;
    opticalDepth = (max(_e104, 0f) * _e106);
    let _e108 = fogType_1;
    if (_e108 == 2i) {
        let _e110 = opticalDepth;
        return clamp((1f - exp(-(_e110))), 0f, 1f);
    }
    let _e115 = opticalDepth;
    let _e116 = opticalDepth;
    return clamp((1f - exp(-((_e115 * _e116)))), 0f, 1f);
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
        let _e85 = c;
        if (_e85 < 3i) {
            let _e87 = c;
            let _e90 = unnamed.cascadeMVP[_e87];
            let _e91 = (*worldPos);
            p = (_e90 * vec4<f32>(_e91.x, _e91.y, _e91.z, 1f)).xyz;
            let _e99 = p[0u];
            let _e102 = p[1u];
            let _e105 = (max(abs(_e99), abs(_e102)) >= 0.99f);
            phi_325_ = _e105;
            if !(_e105) {
                let _e108 = p[2u];
                phi_325_ = (_e108 <= 0f);
            }
            let _e111 = phi_325_;
            phi_332_ = _e111;
            if !(_e111) {
                let _e114 = p[2u];
                phi_332_ = (_e114 >= 1f);
            }
            let _e117 = phi_332_;
            if _e117 {
                continue;
            }
            let _e118 = c;
            (*outCascade) = _e118;
            let _e119 = p;
            let _e124 = vec2<i32>(((_e119.xy * 128f) + vec2(128f)));
            let _e125 = c;
            xy = vec3<i32>(_e124.x, _e124.y, _e125);
            let _e130 = p[2u];
            let _e131 = c;
            let _e132 = c;
            z = (_e130 - ((1.5f + (f32((_e131 * _e132)) * 2f)) / 8192f));
            let _e139 = xy;
            let _e145 = textureLoad(shadowMap, vec2<i32>(_e139.x, _e139.y), i32(_e139.z), 0i);
            let _e147 = z;
            world = select(1f, 0.88f, (_e145.x < _e147));
            let _e150 = xy;
            let _e151 = (_e150 + vec3<i32>(256i, 0i, 0i));
            let _e157 = textureLoad(shadowMap, vec2<i32>(_e151.x, _e151.y), i32(_e151.z), 0i);
            let _e159 = z;
            model = select(1f, 0.48f, (_e157.x < _e159));
            let _e162 = world;
            let _e163 = model;
            return (_e162 * _e163);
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
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e82 = (*rgb);
    let _e83 = shadowData_1;
    param = _e83.xyz;
    let _e86 = shadowData_1[3u];
    param_1 = _e86;
    let _e87 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e88 = param_2;
    ignoredCascade = _e88;
    return (_e82 * _e87);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_3_ {
        let _e81 = (*rgb_1);
        param_3 = _e81;
        let _e82 = frag_tex_coord0_1;
        param_4 = _e82;
        let _e83 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e83;
    }
    if override_type_3_1 {
        let _e84 = (*rgb_1);
        param_5 = _e84;
        let _e85 = frag_tex_coord1_1;
        param_6 = _e85;
        let _e86 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e86;
    }
    let _e87 = (*rgb_1);
    return _e87;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e79 = (*rgb_2);
    let _e82 = unnamed.worldLightParams[0u];
    boosted = (_e79 * _e82);
    let _e85 = boosted[0u];
    let _e87 = boosted[1u];
    let _e89 = boosted[2u];
    peak = max(_e85, max(_e87, _e89));
    let _e92 = peak;
    if (_e92 > 1f) {
        let _e94 = peak;
        let _e95 = boosted;
        boosted = (_e95 / vec3(_e94));
    }
    let _e98 = boosted;
    return _e98;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e80 = (*c_1);
    (*c_1) = max(_e80, vec3<f32>(0f, 0f, 0f));
    let _e82 = (*c_1);
    cutoff = (_e82 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e84 = (*c_1);
    lo = (_e84 / vec3(12.92f));
    let _e87 = (*c_1);
    hi = pow(((_e87 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e92 = hi;
    let _e93 = lo;
    let _e94 = cutoff;
    return mix(_e92, _e93, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e94));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

    let _e82 = (*role);
    let _e84 = (*role);
    let _e89 = unnamed.packed_indices[(_e82 / 4u)][(_e84 % 4u)];
    let _e92 = (*role);
    let _e94 = (*role);
    let _e99 = unnamed.packed_indices[(_e92 / 4u)][(_e94 % 4u)];
    let _e104 = (*uv);
    let _e105 = textureSample(wired_bindless_images[(_e89 & 4095u)], wired_bindless_samplers[((_e99 >> bitcast<u32>(12i)) & 255u)], _e104);
    c_2 = _e105;
    let _e106 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e106))) == 0i) {
        let _e111 = c_2;
        param_7 = _e111.xyz;
        let _e113 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e113.x;
        c_2[1u] = _e113.y;
        c_2[2u] = _e113.z;
    }
    let _e120 = (*slot);
    if (lightmap_slot == (_e120 + 1i)) {
        let _e123 = c_2;
        param_8 = _e123.xyz;
        let _e125 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e125.x;
        c_2[1u] = _e125.y;
        c_2[2u] = _e125.z;
    }
    let _e132 = c_2;
    return _e132;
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
    var frag_color: vec4<f32>;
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
    let _e95 = frag_tex_coord0_1;
    param_10 = _e95;
    param_11 = 0i;
    let _e96 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor0_ = _e96;
    param_12 = 1u;
    let _e97 = frag_tex_coord1_1;
    param_13 = _e97;
    param_14 = 1i;
    let _e98 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor1_ = _e98;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e103 = sampledColor0_;
    let _e104 = frag_color;
    color0_ = (_e103 * _e104);
    if override_type_3_2 {
        let _e106 = sampledColor1_;
        color1_ = _e106;
        let _e107 = color0_;
        let _e109 = color1_;
        let _e111 = (_e107.xyz + _e109.xyz);
        let _e113 = color0_[3u];
        let _e115 = color1_[3u];
        base = vec4<f32>(_e111.x, _e111.y, _e111.z, (_e113 * _e115));
    } else {
        if override_type_3_3 {
            let _e121 = sampledColor1_;
            let _e122 = frag_color;
            color1_1 = (_e121 * _e122);
            let _e124 = color0_;
            let _e126 = color1_1;
            let _e128 = (_e124.xyz + _e126.xyz);
            let _e130 = color0_[3u];
            let _e132 = color1_1[3u];
            base = vec4<f32>(_e128.x, _e128.y, _e128.z, (_e130 * _e132));
        } else {
            let _e138 = sampledColor1_;
            let _e139 = frag_color;
            color1_2 = (_e138 * _e139);
            let _e141 = color0_;
            let _e143 = color1_2;
            let _e145 = (_e141.xyz * _e143.xyz);
            base[0u] = _e145.x;
            base[1u] = _e145.y;
            base[2u] = _e145.z;
            let _e153 = color0_[3u];
            let _e155 = color1_2[3u];
            base[3u] = (_e153 * _e155);
        }
    }
    let _e158 = base;
    param_15 = _e158.xyz;
    let _e160 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e160.x;
    base[1u] = _e160.y;
    base[2u] = _e160.z;
    if override_type_3_4 {
        let _e169 = unnamed.worldLightParams[1u];
        wetness = clamp(_e169, 0f, 1f);
        let _e173 = unnamed.worldLightParams[2u];
        frost = clamp(_e173, 0f, 1f);
        let _e175 = base;
        luminance = dot(_e175.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e178 = wetness;
        let _e180 = base;
        let _e182 = (_e180.xyz * mix(1f, 0.82f, _e178));
        base[0u] = _e182.x;
        base[1u] = _e182.y;
        base[2u] = _e182.z;
        let _e189 = base;
        let _e191 = luminance;
        let _e193 = luminance;
        let _e195 = luminance;
        let _e197 = frost;
        let _e200 = mix(_e189.xyz, vec3<f32>((_e191 * 0.88f), (_e193 * 0.94f), _e195), vec3((_e197 * 0.55f)));
        base[0u] = _e200.x;
        base[1u] = _e200.y;
        base[2u] = _e200.z;
    }
    let _e209 = unnamed.materialFactors[0u];
    if (_e209 >= 0f) {
        let _e212 = unnamed.materialBaseColor;
        let _e213 = base;
        base = (_e213 * _e212);
    }
    let _e215 = color0_;
    let _e218 = unnamed.emissionRadiance;
    let _e221 = base;
    let _e223 = (_e221.xyz + (_e215.xyz * _e218.xyz));
    base[0u] = _e223.x;
    base[1u] = _e223.y;
    base[2u] = _e223.z;
    let _e230 = wired_advanced_fog_enabled_u0028_();
    if _e230 {
        let _e231 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e231;
        let _e232 = base;
        let _e235 = unnamed.advancedFogColorDensity;
        let _e237 = fogAmount;
        let _e239 = mix(_e232.xyz, _e235.xyz, vec3(_e237));
        base[0u] = _e239.x;
        base[1u] = _e239.y;
        base[2u] = _e239.z;
    }
    if override_type_3_5 {
        let _e247 = base[3u];
        if (_e247 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e249 = base;
            let _e251 = base;
            if (dot(_e249.xyz, _e251.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e255 = base;
    out_color = _e255;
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
