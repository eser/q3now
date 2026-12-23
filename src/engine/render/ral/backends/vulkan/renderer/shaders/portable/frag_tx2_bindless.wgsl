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
    _pad_to_fog_light: array<vec4<f32>, 18>,
    fogLamp: vec4<f32>,
    fogRgb: vec4<f32>,
    fogMaskA: vec4<f32>,
    fogMaskB: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 4>,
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
@id(6) override tex_mode: i32 = 0i;
override override_type_3_: bool = (tex_mode == 1i);
override override_type_3_1: bool = (tex_mode == 2i);
override override_type_3_2: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_3: bool = (discard_mode == 1i);
override override_type_3_4: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e64 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e64 + 0.5f));
    let _e69 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e71 = fogType;
    let _e74 = fogType;
    return (((_e69 > 0.5f) && (_e71 >= 1i)) && (_e74 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e64 = wired_advanced_fog_enabled_u0028_();
    if !(_e64) {
        return 0f;
    }
    let _e67 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e67, 0.000001f));
    let _e72 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e72 + 0.5f));
    let _e75 = fogType_1;
    if (_e75 == 1i) {
        let _e79 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e79 <= 0f) {
            return 0f;
        }
        let _e81 = viewDepth;
        let _e84 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e81 / _e84), 0f, 1f);
    }
    let _e89 = unnamed.advancedFogColorDensity[3u];
    let _e91 = viewDepth;
    opticalDepth = (max(_e89, 0f) * _e91);
    let _e93 = fogType_1;
    if (_e93 == 2i) {
        let _e95 = opticalDepth;
        return clamp((1f - exp(-(_e95))), 0f, 1f);
    }
    let _e100 = opticalDepth;
    let _e101 = opticalDepth;
    return clamp((1f - exp(-((_e100 * _e101)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e64 = (*rgb);
    let _e67 = unnamed.worldLightParams[0u];
    boosted = (_e64 * _e67);
    let _e70 = boosted[0u];
    let _e72 = boosted[1u];
    let _e74 = boosted[2u];
    peak = max(_e70, max(_e72, _e74));
    let _e77 = peak;
    if (_e77 > 1f) {
        let _e79 = peak;
        let _e80 = boosted;
        boosted = (_e80 / vec3(_e79));
    }
    let _e83 = boosted;
    return _e83;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e65 = (*c);
    (*c) = max(_e65, vec3<f32>(0f, 0f, 0f));
    let _e67 = (*c);
    cutoff = (_e67 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e69 = (*c);
    lo = (_e69 / vec3(12.92f));
    let _e72 = (*c);
    hi = pow(((_e72 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e77 = hi;
    let _e78 = lo;
    let _e79 = cutoff;
    return mix(_e77, _e78, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e79));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e67 = (*role);
    let _e69 = (*role);
    let _e74 = unnamed.packed_indices[(_e67 / 4u)][(_e69 % 4u)];
    let _e77 = (*role);
    let _e79 = (*role);
    let _e84 = unnamed.packed_indices[(_e77 / 4u)][(_e79 % 4u)];
    let _e89 = (*uv);
    let _e90 = textureSample(wired_bindless_images[(_e74 & 4095u)], wired_bindless_samplers[((_e84 >> bitcast<u32>(12i)) & 255u)], _e89);
    c_1 = _e90;
    let _e91 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e91))) == 0i) {
        let _e96 = c_1;
        param = _e96.xyz;
        let _e98 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e98.x;
        c_1[1u] = _e98.y;
        c_1[2u] = _e98.z;
    }
    let _e105 = (*slot);
    if (lightmap_slot == (_e105 + 1i)) {
        let _e108 = c_1;
        param_1 = _e108.xyz;
        let _e110 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e110.x;
        c_1[1u] = _e110.y;
        c_1[2u] = _e110.z;
    }
    let _e117 = c_1;
    return _e117;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_3: u32;
    var param_4: vec2<f32>;
    var param_5: i32;
    var sampledColor1_: vec4<f32>;
    var param_6: u32;
    var param_7: vec2<f32>;
    var param_8: i32;
    var sampledColor2_: vec4<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var param_11: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_410_: bool;

    let _e87 = frag_color0In_1;
    param_2 = _e87.xyz;
    let _e89 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e91 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e89.x, _e89.y, _e89.z, _e91);
    param_3 = 0u;
    let _e96 = frag_tex_coord0_1;
    param_4 = _e96;
    param_5 = 0i;
    let _e97 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e97;
    param_6 = 1u;
    let _e98 = frag_tex_coord1_1;
    param_7 = _e98;
    param_8 = 1i;
    let _e99 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_6), (&param_7), (&param_8));
    sampledColor1_ = _e99;
    param_9 = 2u;
    let _e100 = frag_tex_coord2_1;
    param_10 = _e100;
    param_11 = 2i;
    let _e101 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor2_ = _e101;
    let _e102 = sampledColor0_;
    let _e103 = frag_color0_;
    color0_ = (_e102 * _e103);
    if override_type_3_ {
        let _e105 = sampledColor1_;
        color1_ = _e105;
        let _e106 = sampledColor2_;
        color2_ = _e106;
        let _e107 = color0_;
        let _e109 = color1_;
        let _e112 = color2_;
        let _e114 = ((_e107.xyz + _e109.xyz) + _e112.xyz);
        let _e116 = color0_[3u];
        let _e118 = color1_[3u];
        let _e121 = color2_[3u];
        base = vec4<f32>(_e114.x, _e114.y, _e114.z, ((_e116 * _e118) * _e121));
    } else {
        if override_type_3_1 {
            let _e127 = sampledColor1_;
            let _e128 = frag_color0_;
            color1_1 = (_e127 * _e128);
            let _e130 = sampledColor2_;
            let _e131 = frag_color0_;
            color2_1 = (_e130 * _e131);
            let _e133 = color0_;
            let _e135 = color1_1;
            let _e138 = color2_1;
            let _e140 = ((_e133.xyz + _e135.xyz) + _e138.xyz);
            let _e142 = color0_[3u];
            let _e144 = color1_1[3u];
            let _e147 = color2_1[3u];
            base = vec4<f32>(_e140.x, _e140.y, _e140.z, ((_e142 * _e144) * _e147));
        } else {
            let _e153 = sampledColor1_;
            color1_2 = _e153;
            let _e154 = sampledColor2_;
            color2_2 = _e154;
            let _e155 = color0_;
            let _e157 = color1_2;
            let _e160 = color2_2;
            let _e162 = ((_e155.xyz * _e157.xyz) * _e160.xyz);
            base[0u] = _e162.x;
            base[1u] = _e162.y;
            base[2u] = _e162.z;
            let _e170 = color0_[3u];
            let _e172 = color1_2[3u];
            let _e175 = color2_2[3u];
            base[3u] = ((_e170 * _e172) * _e175);
        }
    }
    phi_410_ = override_type_3_2;
    if override_type_3_2 {
        let _e179 = unnamed.worldLightParams;
        phi_410_ = any((_e179.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e184 = phi_410_;
    if _e184 {
        let _e187 = unnamed.worldLightParams[1u];
        wetness = clamp(_e187, 0f, 1f);
        let _e191 = unnamed.worldLightParams[2u];
        frost = clamp(_e191, 0f, 1f);
        let _e193 = base;
        luminance = dot(_e193.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e196 = wetness;
        let _e198 = base;
        let _e200 = (_e198.xyz * mix(1f, 0.82f, _e196));
        base[0u] = _e200.x;
        base[1u] = _e200.y;
        base[2u] = _e200.z;
        let _e207 = base;
        let _e209 = luminance;
        let _e211 = luminance;
        let _e213 = luminance;
        let _e215 = frost;
        let _e218 = mix(_e207.xyz, vec3<f32>((_e209 * 0.88f), (_e211 * 0.94f), _e213), vec3((_e215 * 0.55f)));
        base[0u] = _e218.x;
        base[1u] = _e218.y;
        base[2u] = _e218.z;
    }
    let _e227 = unnamed.materialFactors[0u];
    if (_e227 >= 0f) {
        let _e230 = unnamed.materialBaseColor;
        let _e231 = base;
        base = (_e231 * _e230);
    }
    let _e233 = color0_;
    let _e236 = unnamed.emissionRadiance;
    let _e239 = base;
    let _e241 = (_e239.xyz + (_e233.xyz * _e236.xyz));
    base[0u] = _e241.x;
    base[1u] = _e241.y;
    base[2u] = _e241.z;
    let _e248 = wired_advanced_fog_enabled_u0028_();
    if _e248 {
        let _e249 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e249;
        let _e250 = base;
        let _e253 = unnamed.advancedFogColorDensity;
        let _e255 = fogAmount;
        let _e257 = mix(_e250.xyz, _e253.xyz, vec3(_e255));
        base[0u] = _e257.x;
        base[1u] = _e257.y;
        base[2u] = _e257.z;
    }
    if override_type_3_3 {
        let _e265 = base[3u];
        if (_e265 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e267 = base;
            let _e269 = base;
            if (dot(_e267.xyz, _e269.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e273 = base;
    out_color = _e273;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e11 = out_color;
    return _e11;
}
