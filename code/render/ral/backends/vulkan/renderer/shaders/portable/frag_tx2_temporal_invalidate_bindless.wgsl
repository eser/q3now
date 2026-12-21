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

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_: bool = (tex_mode == 1i);
override override_type_6_1: bool = (tex_mode == 2i);
override override_type_6_2: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_3: bool = (discard_mode == 1i);
override override_type_6_4: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e71 = (*sceneColor)[0u];
    let _e73 = (*sceneColor)[1u];
    let _e75 = (*sceneColor)[2u];
    let _e80 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e71, max(_e73, _e75)), 0f, 1f), 0f, 0f, clamp(_e80, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e71 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e71 + 0.5f));
    let _e76 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e78 = fogType;
    let _e81 = fogType;
    return (((_e76 > 0.5f) && (_e78 >= 1i)) && (_e81 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e71 = wired_advanced_fog_enabled_u0028_();
    if !(_e71) {
        return 0f;
    }
    let _e74 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e74, 0.000001f));
    let _e79 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e79 + 0.5f));
    let _e82 = fogType_1;
    if (_e82 == 1i) {
        let _e86 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e86 <= 0f) {
            return 0f;
        }
        let _e88 = viewDepth;
        let _e91 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e88 / _e91), 0f, 1f);
    }
    let _e96 = unnamed.advancedFogColorDensity[3u];
    let _e98 = viewDepth;
    opticalDepth = (max(_e96, 0f) * _e98);
    let _e100 = fogType_1;
    if (_e100 == 2i) {
        let _e102 = opticalDepth;
        return clamp((1f - exp(-(_e102))), 0f, 1f);
    }
    let _e107 = opticalDepth;
    let _e108 = opticalDepth;
    return clamp((1f - exp(-((_e107 * _e108)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e71 = (*rgb);
    let _e74 = unnamed.worldLightParams[0u];
    boosted = (_e71 * _e74);
    let _e77 = boosted[0u];
    let _e79 = boosted[1u];
    let _e81 = boosted[2u];
    peak = max(_e77, max(_e79, _e81));
    let _e84 = peak;
    if (_e84 > 1f) {
        let _e86 = peak;
        let _e87 = boosted;
        boosted = (_e87 / vec3(_e86));
    }
    let _e90 = boosted;
    return _e90;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e72 = (*c);
    (*c) = max(_e72, vec3<f32>(0f, 0f, 0f));
    let _e74 = (*c);
    cutoff = (_e74 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e76 = (*c);
    lo = (_e76 / vec3(12.92f));
    let _e79 = (*c);
    hi = pow(((_e79 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e84 = hi;
    let _e85 = lo;
    let _e86 = cutoff;
    return mix(_e84, _e85, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e86));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e74 = (*role);
    let _e76 = (*role);
    let _e81 = unnamed.packed_indices[(_e74 / 4u)][(_e76 % 4u)];
    let _e84 = (*role);
    let _e86 = (*role);
    let _e91 = unnamed.packed_indices[(_e84 / 4u)][(_e86 % 4u)];
    let _e96 = (*uv);
    let _e97 = textureSample(wired_bindless_images[(_e81 & 4095u)], wired_bindless_samplers[((_e91 >> bitcast<u32>(12i)) & 255u)], _e96);
    c_1 = _e97;
    let _e98 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e98))) == 0i) {
        let _e103 = c_1;
        param = _e103.xyz;
        let _e105 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e105.x;
        c_1[1u] = _e105.y;
        c_1[2u] = _e105.z;
    }
    let _e112 = (*slot);
    if (lightmap_slot == (_e112 + 1i)) {
        let _e115 = c_1;
        param_1 = _e115.xyz;
        let _e117 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e117.x;
        c_1[1u] = _e117.y;
        c_1[2u] = _e117.z;
    }
    let _e124 = c_1;
    return _e124;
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
    var param_12: f32;
    var param_13: vec4<f32>;
    var phi_434_: bool;

    let _e96 = frag_color0In_1;
    param_2 = _e96.xyz;
    let _e98 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e100 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e98.x, _e98.y, _e98.z, _e100);
    param_3 = 0u;
    let _e105 = frag_tex_coord0_1;
    param_4 = _e105;
    param_5 = 0i;
    let _e106 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e106;
    param_6 = 1u;
    let _e107 = frag_tex_coord1_1;
    param_7 = _e107;
    param_8 = 1i;
    let _e108 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_6), (&param_7), (&param_8));
    sampledColor1_ = _e108;
    param_9 = 2u;
    let _e109 = frag_tex_coord2_1;
    param_10 = _e109;
    param_11 = 2i;
    let _e110 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor2_ = _e110;
    let _e111 = sampledColor0_;
    let _e112 = frag_color0_;
    color0_ = (_e111 * _e112);
    if override_type_6_ {
        let _e114 = sampledColor1_;
        color1_ = _e114;
        let _e115 = sampledColor2_;
        color2_ = _e115;
        let _e116 = color0_;
        let _e118 = color1_;
        let _e121 = color2_;
        let _e123 = ((_e116.xyz + _e118.xyz) + _e121.xyz);
        let _e125 = color0_[3u];
        let _e127 = color1_[3u];
        let _e130 = color2_[3u];
        base = vec4<f32>(_e123.x, _e123.y, _e123.z, ((_e125 * _e127) * _e130));
    } else {
        if override_type_6_1 {
            let _e136 = sampledColor1_;
            let _e137 = frag_color0_;
            color1_1 = (_e136 * _e137);
            let _e139 = sampledColor2_;
            let _e140 = frag_color0_;
            color2_1 = (_e139 * _e140);
            let _e142 = color0_;
            let _e144 = color1_1;
            let _e147 = color2_1;
            let _e149 = ((_e142.xyz + _e144.xyz) + _e147.xyz);
            let _e151 = color0_[3u];
            let _e153 = color1_1[3u];
            let _e156 = color2_1[3u];
            base = vec4<f32>(_e149.x, _e149.y, _e149.z, ((_e151 * _e153) * _e156));
        } else {
            let _e162 = sampledColor1_;
            color1_2 = _e162;
            let _e163 = sampledColor2_;
            color2_2 = _e163;
            let _e164 = color0_;
            let _e166 = color1_2;
            let _e169 = color2_2;
            let _e171 = ((_e164.xyz * _e166.xyz) * _e169.xyz);
            base[0u] = _e171.x;
            base[1u] = _e171.y;
            base[2u] = _e171.z;
            let _e179 = color0_[3u];
            let _e181 = color1_2[3u];
            let _e184 = color2_2[3u];
            base[3u] = ((_e179 * _e181) * _e184);
        }
    }
    phi_434_ = override_type_6_2;
    if override_type_6_2 {
        let _e188 = unnamed.worldLightParams;
        phi_434_ = any((_e188.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e193 = phi_434_;
    if _e193 {
        let _e196 = unnamed.worldLightParams[1u];
        wetness = clamp(_e196, 0f, 1f);
        let _e200 = unnamed.worldLightParams[2u];
        frost = clamp(_e200, 0f, 1f);
        let _e202 = base;
        luminance = dot(_e202.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e205 = wetness;
        let _e207 = base;
        let _e209 = (_e207.xyz * mix(1f, 0.82f, _e205));
        base[0u] = _e209.x;
        base[1u] = _e209.y;
        base[2u] = _e209.z;
        let _e216 = base;
        let _e218 = luminance;
        let _e220 = luminance;
        let _e222 = luminance;
        let _e224 = frost;
        let _e227 = mix(_e216.xyz, vec3<f32>((_e218 * 0.88f), (_e220 * 0.94f), _e222), vec3((_e224 * 0.55f)));
        base[0u] = _e227.x;
        base[1u] = _e227.y;
        base[2u] = _e227.z;
    }
    let _e236 = unnamed.materialFactors[0u];
    if (_e236 >= 0f) {
        let _e239 = unnamed.materialBaseColor;
        let _e240 = base;
        base = (_e240 * _e239);
    }
    let _e242 = color0_;
    let _e245 = unnamed.emissionRadiance;
    let _e248 = base;
    let _e250 = (_e248.xyz + (_e242.xyz * _e245.xyz));
    base[0u] = _e250.x;
    base[1u] = _e250.y;
    base[2u] = _e250.z;
    let _e257 = wired_advanced_fog_enabled_u0028_();
    if _e257 {
        let _e258 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e258;
        let _e259 = base;
        let _e262 = unnamed.advancedFogColorDensity;
        let _e264 = fogAmount;
        let _e266 = mix(_e259.xyz, _e262.xyz, vec3(_e264));
        base[0u] = _e266.x;
        base[1u] = _e266.y;
        base[2u] = _e266.z;
    }
    if override_type_6_3 {
        let _e274 = base[3u];
        if (_e274 == 0f) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e276 = base;
            let _e278 = base;
            if (dot(_e276.xyz, _e278.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e282 = base;
    out_color = _e282;
    param_12 = 1f;
    let _e283 = base;
    param_13 = _e283;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_12), (&param_13));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
