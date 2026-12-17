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

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_6_: bool = (lightmap_slot == 1i);
override override_type_6_1: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_2: bool = (discard_mode == 1i);
override override_type_6_3: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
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
@group(2) @binding(0)
var shadowMap: texture_2d_array<f32>;
@group(2) @binding(32)
var shadowMap_sampler: sampler;
var<private> shadowData_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e79 = (*sceneColor)[0u];
    let _e81 = (*sceneColor)[1u];
    let _e83 = (*sceneColor)[2u];
    let _e88 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e79, max(_e81, _e83)), 0f, 1f), 0f, 0f, clamp(_e88, 0f, 1f));
    return;
}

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
    var phi_349_: bool;
    var phi_356_: bool;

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
            phi_349_ = _e105;
            if !(_e105) {
                let _e108 = p[2u];
                phi_349_ = (_e108 <= 0f);
            }
            let _e111 = phi_349_;
            phi_356_ = _e111;
            if !(_e111) {
                let _e114 = p[2u];
                phi_356_ = (_e114 >= 1f);
            }
            let _e117 = phi_356_;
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

    if override_type_6_ {
        let _e79 = (*rgb_1);
        param_3 = _e79;
        let _e80 = frag_tex_coord0_1;
        param_4 = _e80;
        let _e81 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e81;
    }
    let _e82 = (*rgb_1);
    return _e82;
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
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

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
        param_5 = _e111.xyz;
        let _e113 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e113.x;
        c_2[1u] = _e113.y;
        c_2[2u] = _e113.z;
    }
    let _e120 = (*slot);
    if (lightmap_slot == (_e120 + 1i)) {
        let _e123 = c_2;
        param_6 = _e123.xyz;
        let _e125 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e125.x;
        c_2[1u] = _e125.y;
        c_2[2u] = _e125.z;
    }
    let _e132 = c_2;
    return _e132;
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
    var param_11: f32;
    var param_12: vec4<f32>;

    param_7 = 0u;
    let _e89 = frag_tex_coord0_1;
    param_8 = _e89;
    param_9 = 0i;
    let _e90 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e90;
    let _e91 = sampledColor0_;
    color0_ = _e91;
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
    if override_type_6_1 {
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
    if override_type_6_2 {
        let _e183 = base[3u];
        if (_e183 == 0f) {
            discard;
        }
    } else {
        if override_type_6_3 {
            let _e185 = base;
            let _e187 = base;
            if (dot(_e185.xyz, _e187.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e191 = base;
    out_color = _e191;
    param_11 = 1f;
    let _e192 = base;
    param_12 = _e192;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_11), (&param_12));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
