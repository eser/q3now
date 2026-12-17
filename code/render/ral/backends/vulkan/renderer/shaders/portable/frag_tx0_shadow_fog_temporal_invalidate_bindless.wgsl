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
@id(10) override acff: i32 = 0i;
override override_type_6_2: bool = (acff == 1i);
override override_type_6_3: bool = (acff == 2i);
override override_type_6_4: bool = (acff == 3i);
override override_type_6_5: bool = (acff == 1i);
override override_type_6_6: bool = (acff == 2i);
override override_type_6_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_8: bool = (discard_mode == 1i);
override override_type_6_9: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e89 = (*sceneColor)[0u];
    let _e91 = (*sceneColor)[1u];
    let _e93 = (*sceneColor)[2u];
    let _e98 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e89, max(_e91, _e93)), 0f, 1f), 0f, 0f, clamp(_e98, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e89 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e89 + 0.5f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e96 = fogType;
    let _e99 = fogType;
    return (((_e94 > 0.5f) && (_e96 >= 1i)) && (_e99 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e89 = wired_advanced_fog_enabled_u0028_();
    if !(_e89) {
        return 0f;
    }
    let _e92 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e92, 0.000001f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e97 + 0.5f));
    let _e100 = fogType_1;
    if (_e100 == 1i) {
        let _e104 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e104 <= 0f) {
            return 0f;
        }
        let _e106 = viewDepth;
        let _e109 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e106 / _e109), 0f, 1f);
    }
    let _e114 = unnamed.advancedFogColorDensity[3u];
    let _e116 = viewDepth;
    opticalDepth = (max(_e114, 0f) * _e116);
    let _e118 = fogType_1;
    if (_e118 == 2i) {
        let _e120 = opticalDepth;
        return clamp((1f - exp(-(_e120))), 0f, 1f);
    }
    let _e125 = opticalDepth;
    let _e126 = opticalDepth;
    return clamp((1f - exp(-((_e125 * _e126)))), 0f, 1f);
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
        let _e95 = c;
        if (_e95 < 3i) {
            let _e97 = c;
            let _e100 = unnamed.cascadeMVP[_e97];
            let _e101 = (*worldPos);
            p = (_e100 * vec4<f32>(_e101.x, _e101.y, _e101.z, 1f)).xyz;
            let _e109 = p[0u];
            let _e112 = p[1u];
            let _e115 = (max(abs(_e109), abs(_e112)) >= 0.99f);
            phi_349_ = _e115;
            if !(_e115) {
                let _e118 = p[2u];
                phi_349_ = (_e118 <= 0f);
            }
            let _e121 = phi_349_;
            phi_356_ = _e121;
            if !(_e121) {
                let _e124 = p[2u];
                phi_356_ = (_e124 >= 1f);
            }
            let _e127 = phi_356_;
            if _e127 {
                continue;
            }
            let _e128 = c;
            (*outCascade) = _e128;
            let _e129 = p;
            let _e134 = vec2<i32>(((_e129.xy * 128f) + vec2(128f)));
            let _e135 = c;
            xy = vec3<i32>(_e134.x, _e134.y, _e135);
            let _e140 = p[2u];
            let _e141 = c;
            let _e142 = c;
            z = (_e140 - ((1.5f + (f32((_e141 * _e142)) * 2f)) / 8192f));
            let _e149 = xy;
            let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
            let _e157 = z;
            world = select(1f, 0.88f, (_e155.x < _e157));
            let _e160 = xy;
            let _e161 = (_e160 + vec3<i32>(256i, 0i, 0i));
            let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
            let _e169 = z;
            model = select(1f, 0.48f, (_e167.x < _e169));
            let _e172 = world;
            let _e173 = model;
            return (_e172 * _e173);
        } else {
            break;
        }
        continuing {
            let _e175 = c;
            c = (_e175 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e92 = (*rgb);
    let _e93 = shadowData_1;
    param = _e93.xyz;
    let _e96 = shadowData_1[3u];
    param_1 = _e96;
    let _e97 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e98 = param_2;
    ignoredCascade = _e98;
    return (_e92 * _e97);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;

    if override_type_6_ {
        let _e89 = (*rgb_1);
        param_3 = _e89;
        let _e90 = frag_tex_coord0_1;
        param_4 = _e90;
        let _e91 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e91;
    }
    let _e92 = (*rgb_1);
    return _e92;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e89 = (*rgb_2);
    let _e92 = unnamed.worldLightParams[0u];
    boosted = (_e89 * _e92);
    let _e95 = boosted[0u];
    let _e97 = boosted[1u];
    let _e99 = boosted[2u];
    peak = max(_e95, max(_e97, _e99));
    let _e102 = peak;
    if (_e102 > 1f) {
        let _e104 = peak;
        let _e105 = boosted;
        boosted = (_e105 / vec3(_e104));
    }
    let _e108 = boosted;
    return _e108;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e90 = (*c_1);
    (*c_1) = max(_e90, vec3<f32>(0f, 0f, 0f));
    let _e92 = (*c_1);
    cutoff = (_e92 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e94 = (*c_1);
    lo = (_e94 / vec3(12.92f));
    let _e97 = (*c_1);
    hi = pow(((_e97 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e102 = hi;
    let _e103 = lo;
    let _e104 = cutoff;
    return mix(_e102, _e103, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e104));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e92 = (*role);
    let _e94 = (*role);
    let _e99 = unnamed.packed_indices[(_e92 / 4u)][(_e94 % 4u)];
    let _e102 = (*role);
    let _e104 = (*role);
    let _e109 = unnamed.packed_indices[(_e102 / 4u)][(_e104 % 4u)];
    let _e114 = (*uv);
    let _e115 = textureSample(wired_bindless_images[(_e99 & 4095u)], wired_bindless_samplers[((_e109 >> bitcast<u32>(12i)) & 255u)], _e114);
    c_2 = _e115;
    let _e116 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e116))) == 0i) {
        let _e121 = c_2;
        param_5 = _e121.xyz;
        let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e123.x;
        c_2[1u] = _e123.y;
        c_2[2u] = _e123.z;
    }
    let _e130 = (*slot);
    if (lightmap_slot == (_e130 + 1i)) {
        let _e133 = c_2;
        param_6 = _e133.xyz;
        let _e135 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e135.x;
        c_2[1u] = _e135.y;
        c_2[2u] = _e135.z;
    }
    let _e142 = c_2;
    return _e142;
}

fn main_1() {
    var fog: vec4<f32>;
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
    var param_12: f32;
    var param_13: vec4<f32>;

    let _e105 = unnamed.packed_indices[0i][3u];
    let _e111 = unnamed.packed_indices[0i][3u];
    let _e116 = fog_tex_coord_1;
    let _e117 = textureSample(wired_bindless_images[(_e105 & 4095u)], wired_bindless_samplers[((_e111 >> bitcast<u32>(12i)) & 255u)], _e116);
    fog = _e117;
    let _e118 = frag_color0In_1;
    param_7 = _e118.xyz;
    let _e120 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e122 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e120.x, _e120.y, _e120.z, _e122);
    param_8 = 0u;
    let _e127 = frag_tex_coord0_1;
    param_9 = _e127;
    param_10 = 0i;
    let _e128 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor0_ = _e128;
    let _e129 = sampledColor0_;
    let _e130 = frag_color0_;
    color0_ = (_e129 * _e130);
    let _e132 = color0_;
    base = _e132;
    let _e133 = color0_;
    base = _e133;
    let _e134 = base;
    param_11 = _e134.xyz;
    let _e136 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_11));
    base[0u] = _e136.x;
    base[1u] = _e136.y;
    base[2u] = _e136.z;
    if override_type_6_1 {
        let _e145 = unnamed.worldLightParams[1u];
        wetness = clamp(_e145, 0f, 1f);
        let _e149 = unnamed.worldLightParams[2u];
        frost = clamp(_e149, 0f, 1f);
        let _e151 = base;
        luminance = dot(_e151.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e154 = wetness;
        let _e156 = base;
        let _e158 = (_e156.xyz * mix(1f, 0.82f, _e154));
        base[0u] = _e158.x;
        base[1u] = _e158.y;
        base[2u] = _e158.z;
        let _e165 = base;
        let _e167 = luminance;
        let _e169 = luminance;
        let _e171 = luminance;
        let _e173 = frost;
        let _e176 = mix(_e165.xyz, vec3<f32>((_e167 * 0.88f), (_e169 * 0.94f), _e171), vec3((_e173 * 0.55f)));
        base[0u] = _e176.x;
        base[1u] = _e176.y;
        base[2u] = _e176.z;
    }
    let _e185 = unnamed.materialFactors[0u];
    if (_e185 >= 0f) {
        let _e188 = unnamed.materialBaseColor;
        let _e189 = base;
        base = (_e189 * _e188);
    }
    let _e191 = color0_;
    let _e194 = unnamed.emissionRadiance;
    let _e197 = base;
    let _e199 = (_e197.xyz + (_e191.xyz * _e194.xyz));
    base[0u] = _e199.x;
    base[1u] = _e199.y;
    base[2u] = _e199.z;
    let _e206 = wired_advanced_fog_enabled_u0028_();
    if _e206 {
        let _e207 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e207;
        if override_type_6_2 {
            let _e208 = fogAmount;
            let _e210 = base;
            let _e212 = (_e210.xyz * (1f - _e208));
            base[0u] = _e212.x;
            base[1u] = _e212.y;
            base[2u] = _e212.z;
        } else {
            if override_type_6_3 {
                let _e219 = fogAmount;
                let _e221 = base;
                base = (_e221 * (1f - _e219));
            } else {
                if override_type_6_4 {
                    let _e223 = fogAmount;
                    let _e226 = base[3u];
                    base[3u] = (_e226 * (1f - _e223));
                } else {
                    let _e229 = base;
                    let _e232 = unnamed.advancedFogColorDensity;
                    let _e234 = fogAmount;
                    let _e236 = mix(_e229.xyz, _e232.xyz, vec3(_e234));
                    base[0u] = _e236.x;
                    base[1u] = _e236.y;
                    base[2u] = _e236.z;
                }
            }
        }
    } else {
        if override_type_6_5 {
            let _e243 = base;
            let _e246 = fog[3u];
            let _e248 = (_e243.xyz * (1f - _e246));
            base[0u] = _e248.x;
            base[1u] = _e248.y;
            base[2u] = _e248.z;
        } else {
            if override_type_6_6 {
                let _e255 = base;
                let _e257 = fog[3u];
                base = (_e255 * (1f - _e257));
            } else {
                if override_type_6_7 {
                    let _e261 = base[3u];
                    let _e263 = fog[3u];
                    base[3u] = (_e261 * (1f - _e263));
                } else {
                    let _e267 = base;
                    let _e268 = fog;
                    let _e270 = unnamed.fogColor;
                    let _e273 = fog[3u];
                    base = mix(_e267, (_e268 * _e270), vec4(_e273));
                }
            }
        }
    }
    if override_type_6_8 {
        let _e277 = base[3u];
        if (_e277 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e279 = base;
            let _e281 = base;
            if (dot(_e279.xyz, _e281.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e285 = base;
    out_color = _e285;
    param_12 = 1f;
    let _e286 = base;
    param_13 = _e286;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_12), (&param_13));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
