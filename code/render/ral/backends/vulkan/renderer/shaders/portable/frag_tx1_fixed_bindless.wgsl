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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
    var sampledColor0_: vec4<f32>;
    var param_2: u32;
    var param_3: vec2<f32>;
    var param_4: i32;
    var sampledColor1_: vec4<f32>;
    var param_5: u32;
    var param_6: vec2<f32>;
    var param_7: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_374_: bool;

    param_2 = 0u;
    let _e79 = frag_tex_coord0_1;
    param_3 = _e79;
    param_4 = 0i;
    let _e80 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e80;
    param_5 = 1u;
    let _e81 = frag_tex_coord1_1;
    param_6 = _e81;
    param_7 = 1i;
    let _e82 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e82;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e87 = sampledColor0_;
    let _e88 = frag_color;
    color0_ = (_e87 * _e88);
    if override_type_3_ {
        let _e90 = sampledColor1_;
        color1_ = _e90;
        let _e91 = color0_;
        let _e93 = color1_;
        let _e95 = (_e91.xyz + _e93.xyz);
        let _e97 = color0_[3u];
        let _e99 = color1_[3u];
        base = vec4<f32>(_e95.x, _e95.y, _e95.z, (_e97 * _e99));
    } else {
        if override_type_3_1 {
            let _e105 = sampledColor1_;
            let _e106 = frag_color;
            color1_1 = (_e105 * _e106);
            let _e108 = color0_;
            let _e110 = color1_1;
            let _e112 = (_e108.xyz + _e110.xyz);
            let _e114 = color0_[3u];
            let _e116 = color1_1[3u];
            base = vec4<f32>(_e112.x, _e112.y, _e112.z, (_e114 * _e116));
        } else {
            let _e122 = sampledColor1_;
            let _e123 = frag_color;
            color1_2 = (_e122 * _e123);
            let _e125 = color0_;
            let _e127 = color1_2;
            let _e129 = (_e125.xyz * _e127.xyz);
            base[0u] = _e129.x;
            base[1u] = _e129.y;
            base[2u] = _e129.z;
            let _e137 = color0_[3u];
            let _e139 = color1_2[3u];
            base[3u] = (_e137 * _e139);
        }
    }
    phi_374_ = override_type_3_2;
    if override_type_3_2 {
        let _e143 = unnamed.worldLightParams;
        phi_374_ = any((_e143.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e148 = phi_374_;
    if _e148 {
        let _e151 = unnamed.worldLightParams[1u];
        wetness = clamp(_e151, 0f, 1f);
        let _e155 = unnamed.worldLightParams[2u];
        frost = clamp(_e155, 0f, 1f);
        let _e157 = base;
        luminance = dot(_e157.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e160 = wetness;
        let _e162 = base;
        let _e164 = (_e162.xyz * mix(1f, 0.82f, _e160));
        base[0u] = _e164.x;
        base[1u] = _e164.y;
        base[2u] = _e164.z;
        let _e171 = base;
        let _e173 = luminance;
        let _e175 = luminance;
        let _e177 = luminance;
        let _e179 = frost;
        let _e182 = mix(_e171.xyz, vec3<f32>((_e173 * 0.88f), (_e175 * 0.94f), _e177), vec3((_e179 * 0.55f)));
        base[0u] = _e182.x;
        base[1u] = _e182.y;
        base[2u] = _e182.z;
    }
    let _e191 = unnamed.materialFactors[0u];
    if (_e191 >= 0f) {
        let _e194 = unnamed.materialBaseColor;
        let _e195 = base;
        base = (_e195 * _e194);
    }
    let _e197 = color0_;
    let _e200 = unnamed.emissionRadiance;
    let _e203 = base;
    let _e205 = (_e203.xyz + (_e197.xyz * _e200.xyz));
    base[0u] = _e205.x;
    base[1u] = _e205.y;
    base[2u] = _e205.z;
    let _e212 = wired_advanced_fog_enabled_u0028_();
    if _e212 {
        let _e213 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e213;
        let _e214 = base;
        let _e217 = unnamed.advancedFogColorDensity;
        let _e219 = fogAmount;
        let _e221 = mix(_e214.xyz, _e217.xyz, vec3(_e219));
        base[0u] = _e221.x;
        base[1u] = _e221.y;
        base[2u] = _e221.z;
    }
    if override_type_3_3 {
        let _e229 = base[3u];
        if (_e229 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e231 = base;
            let _e233 = base;
            if (dot(_e231.xyz, _e233.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e237 = base;
    out_color = _e237;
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
