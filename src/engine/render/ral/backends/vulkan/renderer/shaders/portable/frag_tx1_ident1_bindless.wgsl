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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e62 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e62 + 0.5f));
    let _e67 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e69 = fogType;
    let _e72 = fogType;
    return (((_e67 > 0.5f) && (_e69 >= 1i)) && (_e72 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e62 = wired_advanced_fog_enabled_u0028_();
    if !(_e62) {
        return 0f;
    }
    let _e65 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e65, 0.000001f));
    let _e70 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e70 + 0.5f));
    let _e73 = fogType_1;
    if (_e73 == 1i) {
        let _e77 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e77 <= 0f) {
            return 0f;
        }
        let _e79 = viewDepth;
        let _e82 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e79 / _e82), 0f, 1f);
    }
    let _e87 = unnamed.advancedFogColorDensity[3u];
    let _e89 = viewDepth;
    opticalDepth = (max(_e87, 0f) * _e89);
    let _e91 = fogType_1;
    if (_e91 == 2i) {
        let _e93 = opticalDepth;
        return clamp((1f - exp(-(_e93))), 0f, 1f);
    }
    let _e98 = opticalDepth;
    let _e99 = opticalDepth;
    return clamp((1f - exp(-((_e98 * _e99)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e62 = (*rgb);
    let _e65 = unnamed.worldLightParams[0u];
    boosted = (_e62 * _e65);
    let _e68 = boosted[0u];
    let _e70 = boosted[1u];
    let _e72 = boosted[2u];
    peak = max(_e68, max(_e70, _e72));
    let _e75 = peak;
    if (_e75 > 1f) {
        let _e77 = peak;
        let _e78 = boosted;
        boosted = (_e78 / vec3(_e77));
    }
    let _e81 = boosted;
    return _e81;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e63 = (*c);
    (*c) = max(_e63, vec3<f32>(0f, 0f, 0f));
    let _e65 = (*c);
    cutoff = (_e65 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e67 = (*c);
    lo = (_e67 / vec3(12.92f));
    let _e70 = (*c);
    hi = pow(((_e70 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e75 = hi;
    let _e76 = lo;
    let _e77 = cutoff;
    return mix(_e75, _e76, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e77));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e65 = (*role);
    let _e67 = (*role);
    let _e72 = unnamed.packed_indices[(_e65 / 4u)][(_e67 % 4u)];
    let _e75 = (*role);
    let _e77 = (*role);
    let _e82 = unnamed.packed_indices[(_e75 / 4u)][(_e77 % 4u)];
    let _e87 = (*uv);
    let _e88 = textureSample(wired_bindless_images[(_e72 & 4095u)], wired_bindless_samplers[((_e82 >> bitcast<u32>(12i)) & 255u)], _e87);
    c_1 = _e88;
    let _e89 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e89))) == 0i) {
        let _e94 = c_1;
        param = _e94.xyz;
        let _e96 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e96.x;
        c_1[1u] = _e96.y;
        c_1[2u] = _e96.z;
    }
    let _e103 = (*slot);
    if (lightmap_slot == (_e103 + 1i)) {
        let _e106 = c_1;
        param_1 = _e106.xyz;
        let _e108 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e108.x;
        c_1[1u] = _e108.y;
        c_1[2u] = _e108.z;
    }
    let _e115 = c_1;
    return _e115;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_2: u32;
    var param_3: vec2<f32>;
    var param_4: i32;
    var sampledColor1_: vec4<f32>;
    var param_5: u32;
    var param_6: vec2<f32>;
    var param_7: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_361_: bool;

    param_2 = 0u;
    let _e76 = frag_tex_coord0_1;
    param_3 = _e76;
    param_4 = 0i;
    let _e77 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e77;
    param_5 = 1u;
    let _e78 = frag_tex_coord1_1;
    param_6 = _e78;
    param_7 = 1i;
    let _e79 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e79;
    let _e80 = sampledColor0_;
    color0_ = _e80;
    if override_type_3_ {
        let _e81 = sampledColor1_;
        color1_ = _e81;
        let _e82 = color0_;
        let _e84 = color1_;
        let _e86 = (_e82.xyz + _e84.xyz);
        let _e88 = color0_[3u];
        let _e90 = color1_[3u];
        base = vec4<f32>(_e86.x, _e86.y, _e86.z, (_e88 * _e90));
    } else {
        if override_type_3_1 {
            let _e96 = sampledColor1_;
            color1_1 = _e96;
            let _e97 = color0_;
            let _e99 = color1_1;
            let _e101 = (_e97.xyz + _e99.xyz);
            let _e103 = color0_[3u];
            let _e105 = color1_1[3u];
            base = vec4<f32>(_e101.x, _e101.y, _e101.z, (_e103 * _e105));
        } else {
            let _e111 = sampledColor1_;
            color1_2 = _e111;
            let _e112 = color0_;
            let _e114 = color1_2;
            let _e116 = (_e112.xyz * _e114.xyz);
            base[0u] = _e116.x;
            base[1u] = _e116.y;
            base[2u] = _e116.z;
            let _e124 = color0_[3u];
            let _e126 = color1_2[3u];
            base[3u] = (_e124 * _e126);
        }
    }
    phi_361_ = override_type_3_2;
    if override_type_3_2 {
        let _e130 = unnamed.worldLightParams;
        phi_361_ = any((_e130.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e135 = phi_361_;
    if _e135 {
        let _e138 = unnamed.worldLightParams[1u];
        wetness = clamp(_e138, 0f, 1f);
        let _e142 = unnamed.worldLightParams[2u];
        frost = clamp(_e142, 0f, 1f);
        let _e144 = base;
        luminance = dot(_e144.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e147 = wetness;
        let _e149 = base;
        let _e151 = (_e149.xyz * mix(1f, 0.82f, _e147));
        base[0u] = _e151.x;
        base[1u] = _e151.y;
        base[2u] = _e151.z;
        let _e158 = base;
        let _e160 = luminance;
        let _e162 = luminance;
        let _e164 = luminance;
        let _e166 = frost;
        let _e169 = mix(_e158.xyz, vec3<f32>((_e160 * 0.88f), (_e162 * 0.94f), _e164), vec3((_e166 * 0.55f)));
        base[0u] = _e169.x;
        base[1u] = _e169.y;
        base[2u] = _e169.z;
    }
    let _e178 = unnamed.materialFactors[0u];
    if (_e178 >= 0f) {
        let _e181 = unnamed.materialBaseColor;
        let _e182 = base;
        base = (_e182 * _e181);
    }
    let _e184 = color0_;
    let _e187 = unnamed.emissionRadiance;
    let _e190 = base;
    let _e192 = (_e190.xyz + (_e184.xyz * _e187.xyz));
    base[0u] = _e192.x;
    base[1u] = _e192.y;
    base[2u] = _e192.z;
    let _e199 = wired_advanced_fog_enabled_u0028_();
    if _e199 {
        let _e200 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e200;
        let _e201 = base;
        let _e204 = unnamed.advancedFogColorDensity;
        let _e206 = fogAmount;
        let _e208 = mix(_e201.xyz, _e204.xyz, vec3(_e206));
        base[0u] = _e208.x;
        base[1u] = _e208.y;
        base[2u] = _e208.z;
    }
    if override_type_3_3 {
        let _e216 = base[3u];
        if (_e216 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e218 = base;
            let _e220 = base;
            if (dot(_e218.xyz, _e220.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e224 = base;
    out_color = _e224;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e7 = out_color;
    return _e7;
}
