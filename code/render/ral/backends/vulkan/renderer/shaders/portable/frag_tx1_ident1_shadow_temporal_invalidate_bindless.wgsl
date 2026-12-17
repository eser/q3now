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
override override_type_6_1: bool = (lightmap_slot == 2i);
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_5: bool = (discard_mode == 1i);
override override_type_6_6: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e84 = (*sceneColor)[0u];
    let _e86 = (*sceneColor)[1u];
    let _e88 = (*sceneColor)[2u];
    let _e93 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e84, max(_e86, _e88)), 0f, 1f), 0f, 0f, clamp(_e93, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e84 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e84 + 0.5f));
    let _e89 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e91 = fogType;
    let _e94 = fogType;
    return (((_e89 > 0.5f) && (_e91 >= 1i)) && (_e94 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e84 = wired_advanced_fog_enabled_u0028_();
    if !(_e84) {
        return 0f;
    }
    let _e87 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e87, 0.000001f));
    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e92 + 0.5f));
    let _e95 = fogType_1;
    if (_e95 == 1i) {
        let _e99 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e99 <= 0f) {
            return 0f;
        }
        let _e101 = viewDepth;
        let _e104 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e101 / _e104), 0f, 1f);
    }
    let _e109 = unnamed.advancedFogColorDensity[3u];
    let _e111 = viewDepth;
    opticalDepth = (max(_e109, 0f) * _e111);
    let _e113 = fogType_1;
    if (_e113 == 2i) {
        let _e115 = opticalDepth;
        return clamp((1f - exp(-(_e115))), 0f, 1f);
    }
    let _e120 = opticalDepth;
    let _e121 = opticalDepth;
    return clamp((1f - exp(-((_e120 * _e121)))), 0f, 1f);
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
        let _e90 = c;
        if (_e90 < 3i) {
            let _e92 = c;
            let _e95 = unnamed.cascadeMVP[_e92];
            let _e96 = (*worldPos);
            p = (_e95 * vec4<f32>(_e96.x, _e96.y, _e96.z, 1f)).xyz;
            let _e104 = p[0u];
            let _e107 = p[1u];
            let _e110 = (max(abs(_e104), abs(_e107)) >= 0.99f);
            phi_349_ = _e110;
            if !(_e110) {
                let _e113 = p[2u];
                phi_349_ = (_e113 <= 0f);
            }
            let _e116 = phi_349_;
            phi_356_ = _e116;
            if !(_e116) {
                let _e119 = p[2u];
                phi_356_ = (_e119 >= 1f);
            }
            let _e122 = phi_356_;
            if _e122 {
                continue;
            }
            let _e123 = c;
            (*outCascade) = _e123;
            let _e124 = p;
            let _e129 = vec2<i32>(((_e124.xy * 128f) + vec2(128f)));
            let _e130 = c;
            xy = vec3<i32>(_e129.x, _e129.y, _e130);
            let _e135 = p[2u];
            let _e136 = c;
            let _e137 = c;
            z = (_e135 - ((1.5f + (f32((_e136 * _e137)) * 2f)) / 8192f));
            let _e144 = xy;
            let _e150 = textureLoad(shadowMap, vec2<i32>(_e144.x, _e144.y), i32(_e144.z), 0i);
            let _e152 = z;
            world = select(1f, 0.88f, (_e150.x < _e152));
            let _e155 = xy;
            let _e156 = (_e155 + vec3<i32>(256i, 0i, 0i));
            let _e162 = textureLoad(shadowMap, vec2<i32>(_e156.x, _e156.y), i32(_e156.z), 0i);
            let _e164 = z;
            model = select(1f, 0.48f, (_e162.x < _e164));
            let _e167 = world;
            let _e168 = model;
            return (_e167 * _e168);
        } else {
            break;
        }
        continuing {
            let _e170 = c;
            c = (_e170 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e87 = (*rgb);
    let _e88 = shadowData_1;
    param = _e88.xyz;
    let _e91 = shadowData_1[3u];
    param_1 = _e91;
    let _e92 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e93 = param_2;
    ignoredCascade = _e93;
    return (_e87 * _e92);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_6_ {
        let _e86 = (*rgb_1);
        param_3 = _e86;
        let _e87 = frag_tex_coord0_1;
        param_4 = _e87;
        let _e88 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e88;
    }
    if override_type_6_1 {
        let _e89 = (*rgb_1);
        param_5 = _e89;
        let _e90 = frag_tex_coord1_1;
        param_6 = _e90;
        let _e91 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e91;
    }
    let _e92 = (*rgb_1);
    return _e92;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e84 = (*rgb_2);
    let _e87 = unnamed.worldLightParams[0u];
    boosted = (_e84 * _e87);
    let _e90 = boosted[0u];
    let _e92 = boosted[1u];
    let _e94 = boosted[2u];
    peak = max(_e90, max(_e92, _e94));
    let _e97 = peak;
    if (_e97 > 1f) {
        let _e99 = peak;
        let _e100 = boosted;
        boosted = (_e100 / vec3(_e99));
    }
    let _e103 = boosted;
    return _e103;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e85 = (*c_1);
    (*c_1) = max(_e85, vec3<f32>(0f, 0f, 0f));
    let _e87 = (*c_1);
    cutoff = (_e87 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e89 = (*c_1);
    lo = (_e89 / vec3(12.92f));
    let _e92 = (*c_1);
    hi = pow(((_e92 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e97 = hi;
    let _e98 = lo;
    let _e99 = cutoff;
    return mix(_e97, _e98, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e99));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

    let _e87 = (*role);
    let _e89 = (*role);
    let _e94 = unnamed.packed_indices[(_e87 / 4u)][(_e89 % 4u)];
    let _e97 = (*role);
    let _e99 = (*role);
    let _e104 = unnamed.packed_indices[(_e97 / 4u)][(_e99 % 4u)];
    let _e109 = (*uv);
    let _e110 = textureSample(wired_bindless_images[(_e94 & 4095u)], wired_bindless_samplers[((_e104 >> bitcast<u32>(12i)) & 255u)], _e109);
    c_2 = _e110;
    let _e111 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e111))) == 0i) {
        let _e116 = c_2;
        param_7 = _e116.xyz;
        let _e118 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e118.x;
        c_2[1u] = _e118.y;
        c_2[2u] = _e118.z;
    }
    let _e125 = (*slot);
    if (lightmap_slot == (_e125 + 1i)) {
        let _e128 = c_2;
        param_8 = _e128.xyz;
        let _e130 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e130.x;
        c_2[1u] = _e130.y;
        c_2[2u] = _e130.z;
    }
    let _e137 = c_2;
    return _e137;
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
    var param_16: f32;
    var param_17: vec4<f32>;

    param_9 = 0u;
    let _e101 = frag_tex_coord0_1;
    param_10 = _e101;
    param_11 = 0i;
    let _e102 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor0_ = _e102;
    param_12 = 1u;
    let _e103 = frag_tex_coord1_1;
    param_13 = _e103;
    param_14 = 1i;
    let _e104 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor1_ = _e104;
    let _e105 = sampledColor0_;
    color0_ = _e105;
    if override_type_6_2 {
        let _e106 = sampledColor1_;
        color1_ = _e106;
        let _e107 = color0_;
        let _e109 = color1_;
        let _e111 = (_e107.xyz + _e109.xyz);
        let _e113 = color0_[3u];
        let _e115 = color1_[3u];
        base = vec4<f32>(_e111.x, _e111.y, _e111.z, (_e113 * _e115));
    } else {
        if override_type_6_3 {
            let _e121 = sampledColor1_;
            color1_1 = _e121;
            let _e122 = color0_;
            let _e124 = color1_1;
            let _e126 = (_e122.xyz + _e124.xyz);
            let _e128 = color0_[3u];
            let _e130 = color1_1[3u];
            base = vec4<f32>(_e126.x, _e126.y, _e126.z, (_e128 * _e130));
        } else {
            let _e136 = sampledColor1_;
            color1_2 = _e136;
            let _e137 = color0_;
            let _e139 = color1_2;
            let _e141 = (_e137.xyz * _e139.xyz);
            base[0u] = _e141.x;
            base[1u] = _e141.y;
            base[2u] = _e141.z;
            let _e149 = color0_[3u];
            let _e151 = color1_2[3u];
            base[3u] = (_e149 * _e151);
        }
    }
    let _e154 = base;
    param_15 = _e154.xyz;
    let _e156 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e156.x;
    base[1u] = _e156.y;
    base[2u] = _e156.z;
    if override_type_6_4 {
        let _e165 = unnamed.worldLightParams[1u];
        wetness = clamp(_e165, 0f, 1f);
        let _e169 = unnamed.worldLightParams[2u];
        frost = clamp(_e169, 0f, 1f);
        let _e171 = base;
        luminance = dot(_e171.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e174 = wetness;
        let _e176 = base;
        let _e178 = (_e176.xyz * mix(1f, 0.82f, _e174));
        base[0u] = _e178.x;
        base[1u] = _e178.y;
        base[2u] = _e178.z;
        let _e185 = base;
        let _e187 = luminance;
        let _e189 = luminance;
        let _e191 = luminance;
        let _e193 = frost;
        let _e196 = mix(_e185.xyz, vec3<f32>((_e187 * 0.88f), (_e189 * 0.94f), _e191), vec3((_e193 * 0.55f)));
        base[0u] = _e196.x;
        base[1u] = _e196.y;
        base[2u] = _e196.z;
    }
    let _e205 = unnamed.materialFactors[0u];
    if (_e205 >= 0f) {
        let _e208 = unnamed.materialBaseColor;
        let _e209 = base;
        base = (_e209 * _e208);
    }
    let _e211 = color0_;
    let _e214 = unnamed.emissionRadiance;
    let _e217 = base;
    let _e219 = (_e217.xyz + (_e211.xyz * _e214.xyz));
    base[0u] = _e219.x;
    base[1u] = _e219.y;
    base[2u] = _e219.z;
    let _e226 = wired_advanced_fog_enabled_u0028_();
    if _e226 {
        let _e227 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e227;
        let _e228 = base;
        let _e231 = unnamed.advancedFogColorDensity;
        let _e233 = fogAmount;
        let _e235 = mix(_e228.xyz, _e231.xyz, vec3(_e233));
        base[0u] = _e235.x;
        base[1u] = _e235.y;
        base[2u] = _e235.z;
    }
    if override_type_6_5 {
        let _e243 = base[3u];
        if (_e243 == 0f) {
            discard;
        }
    } else {
        if override_type_6_6 {
            let _e245 = base;
            let _e247 = base;
            if (dot(_e245.xyz, _e247.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e251 = base;
    out_color = _e251;
    param_16 = 1f;
    let _e252 = base;
    param_17 = _e252;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
