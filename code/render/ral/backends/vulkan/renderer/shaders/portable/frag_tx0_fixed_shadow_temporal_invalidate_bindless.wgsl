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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
    let _e81 = (*sceneColor)[0u];
    let _e83 = (*sceneColor)[1u];
    let _e85 = (*sceneColor)[2u];
    let _e90 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e81, max(_e83, _e85)), 0f, 1f), 0f, 0f, clamp(_e90, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e81 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e81 + 0.5f));
    let _e86 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e88 = fogType;
    let _e91 = fogType;
    return (((_e86 > 0.5f) && (_e88 >= 1i)) && (_e91 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e81 = wired_advanced_fog_enabled_u0028_();
    if !(_e81) {
        return 0f;
    }
    let _e84 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e84, 0.000001f));
    let _e89 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e89 + 0.5f));
    let _e92 = fogType_1;
    if (_e92 == 1i) {
        let _e96 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e96 <= 0f) {
            return 0f;
        }
        let _e98 = viewDepth;
        let _e101 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e98 / _e101), 0f, 1f);
    }
    let _e106 = unnamed.advancedFogColorDensity[3u];
    let _e108 = viewDepth;
    opticalDepth = (max(_e106, 0f) * _e108);
    let _e110 = fogType_1;
    if (_e110 == 2i) {
        let _e112 = opticalDepth;
        return clamp((1f - exp(-(_e112))), 0f, 1f);
    }
    let _e117 = opticalDepth;
    let _e118 = opticalDepth;
    return clamp((1f - exp(-((_e117 * _e118)))), 0f, 1f);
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
        let _e87 = c;
        if (_e87 < 3i) {
            let _e89 = c;
            let _e92 = unnamed.cascadeMVP[_e89];
            let _e93 = (*worldPos);
            p = (_e92 * vec4<f32>(_e93.x, _e93.y, _e93.z, 1f)).xyz;
            let _e101 = p[0u];
            let _e104 = p[1u];
            let _e107 = (max(abs(_e101), abs(_e104)) >= 0.99f);
            phi_349_ = _e107;
            if !(_e107) {
                let _e110 = p[2u];
                phi_349_ = (_e110 <= 0f);
            }
            let _e113 = phi_349_;
            phi_356_ = _e113;
            if !(_e113) {
                let _e116 = p[2u];
                phi_356_ = (_e116 >= 1f);
            }
            let _e119 = phi_356_;
            if _e119 {
                continue;
            }
            let _e120 = c;
            (*outCascade) = _e120;
            let _e121 = p;
            let _e126 = vec2<i32>(((_e121.xy * 128f) + vec2(128f)));
            let _e127 = c;
            xy = vec3<i32>(_e126.x, _e126.y, _e127);
            let _e132 = p[2u];
            let _e133 = c;
            let _e134 = c;
            z = (_e132 - ((1.5f + (f32((_e133 * _e134)) * 2f)) / 8192f));
            let _e141 = xy;
            let _e147 = textureLoad(shadowMap, vec2<i32>(_e141.x, _e141.y), i32(_e141.z), 0i);
            let _e149 = z;
            world = select(1f, 0.88f, (_e147.x < _e149));
            let _e152 = xy;
            let _e153 = (_e152 + vec3<i32>(256i, 0i, 0i));
            let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
            let _e161 = z;
            model = select(1f, 0.48f, (_e159.x < _e161));
            let _e164 = world;
            let _e165 = model;
            return (_e164 * _e165);
        } else {
            break;
        }
        continuing {
            let _e167 = c;
            c = (_e167 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e84 = (*rgb);
    let _e85 = shadowData_1;
    param = _e85.xyz;
    let _e88 = shadowData_1[3u];
    param_1 = _e88;
    let _e89 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e90 = param_2;
    ignoredCascade = _e90;
    return (_e84 * _e89);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;

    if override_type_6_ {
        let _e81 = (*rgb_1);
        param_3 = _e81;
        let _e82 = frag_tex_coord0_1;
        param_4 = _e82;
        let _e83 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e83;
    }
    let _e84 = (*rgb_1);
    return _e84;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e81 = (*rgb_2);
    let _e84 = unnamed.worldLightParams[0u];
    boosted = (_e81 * _e84);
    let _e87 = boosted[0u];
    let _e89 = boosted[1u];
    let _e91 = boosted[2u];
    peak = max(_e87, max(_e89, _e91));
    let _e94 = peak;
    if (_e94 > 1f) {
        let _e96 = peak;
        let _e97 = boosted;
        boosted = (_e97 / vec3(_e96));
    }
    let _e100 = boosted;
    return _e100;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e82 = (*c_1);
    (*c_1) = max(_e82, vec3<f32>(0f, 0f, 0f));
    let _e84 = (*c_1);
    cutoff = (_e84 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e86 = (*c_1);
    lo = (_e86 / vec3(12.92f));
    let _e89 = (*c_1);
    hi = pow(((_e89 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e94 = hi;
    let _e95 = lo;
    let _e96 = cutoff;
    return mix(_e94, _e95, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e96));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e84 = (*role);
    let _e86 = (*role);
    let _e91 = unnamed.packed_indices[(_e84 / 4u)][(_e86 % 4u)];
    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e106 = (*uv);
    let _e107 = textureSample(wired_bindless_images[(_e91 & 4095u)], wired_bindless_samplers[((_e101 >> bitcast<u32>(12i)) & 255u)], _e106);
    c_2 = _e107;
    let _e108 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e108))) == 0i) {
        let _e113 = c_2;
        param_5 = _e113.xyz;
        let _e115 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e115.x;
        c_2[1u] = _e115.y;
        c_2[2u] = _e115.z;
    }
    let _e122 = (*slot);
    if (lightmap_slot == (_e122 + 1i)) {
        let _e125 = c_2;
        param_6 = _e125.xyz;
        let _e127 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e127.x;
        c_2[1u] = _e127.y;
        c_2[2u] = _e127.z;
    }
    let _e134 = c_2;
    return _e134;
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
    var param_11: f32;
    var param_12: vec4<f32>;

    param_7 = 0u;
    let _e92 = frag_tex_coord0_1;
    param_8 = _e92;
    param_9 = 0i;
    let _e93 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e93;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e98 = sampledColor0_;
    let _e99 = frag_color;
    color0_ = (_e98 * _e99);
    let _e101 = color0_;
    base = _e101;
    let _e102 = color0_;
    base = _e102;
    let _e103 = base;
    param_10 = _e103.xyz;
    let _e105 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_10));
    base[0u] = _e105.x;
    base[1u] = _e105.y;
    base[2u] = _e105.z;
    if override_type_6_1 {
        let _e114 = unnamed.worldLightParams[1u];
        wetness = clamp(_e114, 0f, 1f);
        let _e118 = unnamed.worldLightParams[2u];
        frost = clamp(_e118, 0f, 1f);
        let _e120 = base;
        luminance = dot(_e120.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e123 = wetness;
        let _e125 = base;
        let _e127 = (_e125.xyz * mix(1f, 0.82f, _e123));
        base[0u] = _e127.x;
        base[1u] = _e127.y;
        base[2u] = _e127.z;
        let _e134 = base;
        let _e136 = luminance;
        let _e138 = luminance;
        let _e140 = luminance;
        let _e142 = frost;
        let _e145 = mix(_e134.xyz, vec3<f32>((_e136 * 0.88f), (_e138 * 0.94f), _e140), vec3((_e142 * 0.55f)));
        base[0u] = _e145.x;
        base[1u] = _e145.y;
        base[2u] = _e145.z;
    }
    let _e154 = unnamed.materialFactors[0u];
    if (_e154 >= 0f) {
        let _e157 = unnamed.materialBaseColor;
        let _e158 = base;
        base = (_e158 * _e157);
    }
    let _e160 = color0_;
    let _e163 = unnamed.emissionRadiance;
    let _e166 = base;
    let _e168 = (_e166.xyz + (_e160.xyz * _e163.xyz));
    base[0u] = _e168.x;
    base[1u] = _e168.y;
    base[2u] = _e168.z;
    let _e175 = wired_advanced_fog_enabled_u0028_();
    if _e175 {
        let _e176 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e176;
        let _e177 = base;
        let _e180 = unnamed.advancedFogColorDensity;
        let _e182 = fogAmount;
        let _e184 = mix(_e177.xyz, _e180.xyz, vec3(_e182));
        base[0u] = _e184.x;
        base[1u] = _e184.y;
        base[2u] = _e184.z;
    }
    if override_type_6_2 {
        let _e192 = base[3u];
        if (_e192 == 0f) {
            discard;
        }
    } else {
        if override_type_6_3 {
            let _e194 = base;
            let _e196 = base;
            if (dot(_e194.xyz, _e196.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e200 = base;
    out_color = _e200;
    param_11 = 1f;
    let _e201 = base;
    param_12 = _e201;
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
