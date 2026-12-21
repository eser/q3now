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
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e69 = (*sceneColor)[0u];
    let _e71 = (*sceneColor)[1u];
    let _e73 = (*sceneColor)[2u];
    let _e78 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e69, max(_e71, _e73)), 0f, 1f), 0f, 0f, clamp(_e78, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e69 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e69 + 0.5f));
    let _e74 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e76 = fogType;
    let _e79 = fogType;
    return (((_e74 > 0.5f) && (_e76 >= 1i)) && (_e79 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e69 = wired_advanced_fog_enabled_u0028_();
    if !(_e69) {
        return 0f;
    }
    let _e72 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e72, 0.000001f));
    let _e77 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e77 + 0.5f));
    let _e80 = fogType_1;
    if (_e80 == 1i) {
        let _e84 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e84 <= 0f) {
            return 0f;
        }
        let _e86 = viewDepth;
        let _e89 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e86 / _e89), 0f, 1f);
    }
    let _e94 = unnamed.advancedFogColorDensity[3u];
    let _e96 = viewDepth;
    opticalDepth = (max(_e94, 0f) * _e96);
    let _e98 = fogType_1;
    if (_e98 == 2i) {
        let _e100 = opticalDepth;
        return clamp((1f - exp(-(_e100))), 0f, 1f);
    }
    let _e105 = opticalDepth;
    let _e106 = opticalDepth;
    return clamp((1f - exp(-((_e105 * _e106)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e69 = (*rgb);
    let _e72 = unnamed.worldLightParams[0u];
    boosted = (_e69 * _e72);
    let _e75 = boosted[0u];
    let _e77 = boosted[1u];
    let _e79 = boosted[2u];
    peak = max(_e75, max(_e77, _e79));
    let _e82 = peak;
    if (_e82 > 1f) {
        let _e84 = peak;
        let _e85 = boosted;
        boosted = (_e85 / vec3(_e84));
    }
    let _e88 = boosted;
    return _e88;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e70 = (*c);
    (*c) = max(_e70, vec3<f32>(0f, 0f, 0f));
    let _e72 = (*c);
    cutoff = (_e72 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e74 = (*c);
    lo = (_e74 / vec3(12.92f));
    let _e77 = (*c);
    hi = pow(((_e77 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e82 = hi;
    let _e83 = lo;
    let _e84 = cutoff;
    return mix(_e82, _e83, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e84));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e72 = (*role);
    let _e74 = (*role);
    let _e79 = unnamed.packed_indices[(_e72 / 4u)][(_e74 % 4u)];
    let _e82 = (*role);
    let _e84 = (*role);
    let _e89 = unnamed.packed_indices[(_e82 / 4u)][(_e84 % 4u)];
    let _e94 = (*uv);
    let _e95 = textureSample(wired_bindless_images[(_e79 & 4095u)], wired_bindless_samplers[((_e89 >> bitcast<u32>(12i)) & 255u)], _e94);
    c_1 = _e95;
    let _e96 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e96))) == 0i) {
        let _e101 = c_1;
        param = _e101.xyz;
        let _e103 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e103.x;
        c_1[1u] = _e103.y;
        c_1[2u] = _e103.z;
    }
    let _e110 = (*slot);
    if (lightmap_slot == (_e110 + 1i)) {
        let _e113 = c_1;
        param_1 = _e113.xyz;
        let _e115 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e115.x;
        c_1[1u] = _e115.y;
        c_1[2u] = _e115.z;
    }
    let _e122 = c_1;
    return _e122;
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
    var param_8: f32;
    var param_9: vec4<f32>;
    var phi_385_: bool;

    param_2 = 0u;
    let _e85 = frag_tex_coord0_1;
    param_3 = _e85;
    param_4 = 0i;
    let _e86 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e86;
    param_5 = 1u;
    let _e87 = frag_tex_coord1_1;
    param_6 = _e87;
    param_7 = 1i;
    let _e88 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    sampledColor1_ = _e88;
    let _e89 = sampledColor0_;
    color0_ = _e89;
    if override_type_6_ {
        let _e90 = sampledColor1_;
        color1_ = _e90;
        let _e91 = color0_;
        let _e93 = color1_;
        let _e95 = (_e91.xyz + _e93.xyz);
        let _e97 = color0_[3u];
        let _e99 = color1_[3u];
        base = vec4<f32>(_e95.x, _e95.y, _e95.z, (_e97 * _e99));
    } else {
        if override_type_6_1 {
            let _e105 = sampledColor1_;
            color1_1 = _e105;
            let _e106 = color0_;
            let _e108 = color1_1;
            let _e110 = (_e106.xyz + _e108.xyz);
            let _e112 = color0_[3u];
            let _e114 = color1_1[3u];
            base = vec4<f32>(_e110.x, _e110.y, _e110.z, (_e112 * _e114));
        } else {
            let _e120 = sampledColor1_;
            color1_2 = _e120;
            let _e121 = color0_;
            let _e123 = color1_2;
            let _e125 = (_e121.xyz * _e123.xyz);
            base[0u] = _e125.x;
            base[1u] = _e125.y;
            base[2u] = _e125.z;
            let _e133 = color0_[3u];
            let _e135 = color1_2[3u];
            base[3u] = (_e133 * _e135);
        }
    }
    phi_385_ = override_type_6_2;
    if override_type_6_2 {
        let _e139 = unnamed.worldLightParams;
        phi_385_ = any((_e139.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e144 = phi_385_;
    if _e144 {
        let _e147 = unnamed.worldLightParams[1u];
        wetness = clamp(_e147, 0f, 1f);
        let _e151 = unnamed.worldLightParams[2u];
        frost = clamp(_e151, 0f, 1f);
        let _e153 = base;
        luminance = dot(_e153.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e156 = wetness;
        let _e158 = base;
        let _e160 = (_e158.xyz * mix(1f, 0.82f, _e156));
        base[0u] = _e160.x;
        base[1u] = _e160.y;
        base[2u] = _e160.z;
        let _e167 = base;
        let _e169 = luminance;
        let _e171 = luminance;
        let _e173 = luminance;
        let _e175 = frost;
        let _e178 = mix(_e167.xyz, vec3<f32>((_e169 * 0.88f), (_e171 * 0.94f), _e173), vec3((_e175 * 0.55f)));
        base[0u] = _e178.x;
        base[1u] = _e178.y;
        base[2u] = _e178.z;
    }
    let _e187 = unnamed.materialFactors[0u];
    if (_e187 >= 0f) {
        let _e190 = unnamed.materialBaseColor;
        let _e191 = base;
        base = (_e191 * _e190);
    }
    let _e193 = color0_;
    let _e196 = unnamed.emissionRadiance;
    let _e199 = base;
    let _e201 = (_e199.xyz + (_e193.xyz * _e196.xyz));
    base[0u] = _e201.x;
    base[1u] = _e201.y;
    base[2u] = _e201.z;
    let _e208 = wired_advanced_fog_enabled_u0028_();
    if _e208 {
        let _e209 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e209;
        let _e210 = base;
        let _e213 = unnamed.advancedFogColorDensity;
        let _e215 = fogAmount;
        let _e217 = mix(_e210.xyz, _e213.xyz, vec3(_e215));
        base[0u] = _e217.x;
        base[1u] = _e217.y;
        base[2u] = _e217.z;
    }
    if override_type_6_3 {
        let _e225 = base[3u];
        if (_e225 == 0f) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e227 = base;
            let _e229 = base;
            if (dot(_e227.xyz, _e229.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e233 = base;
    out_color = _e233;
    param_8 = 1f;
    let _e234 = base;
    param_9 = _e234;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_8), (&param_9));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
