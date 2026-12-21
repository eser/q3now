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
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e91 = (*sceneColor)[0u];
    let _e93 = (*sceneColor)[1u];
    let _e95 = (*sceneColor)[2u];
    let _e100 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e91, max(_e93, _e95)), 0f, 1f), 0f, 0f, clamp(_e100, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e91 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e91 + 0.5f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e98 = fogType;
    let _e101 = fogType;
    return (((_e96 > 0.5f) && (_e98 >= 1i)) && (_e101 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e91 = wired_advanced_fog_enabled_u0028_();
    if !(_e91) {
        return 0f;
    }
    let _e94 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e94, 0.000001f));
    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e99 + 0.5f));
    let _e102 = fogType_1;
    if (_e102 == 1i) {
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e106 <= 0f) {
            return 0f;
        }
        let _e108 = viewDepth;
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e108 / _e111), 0f, 1f);
    }
    let _e116 = unnamed.advancedFogColorDensity[3u];
    let _e118 = viewDepth;
    opticalDepth = (max(_e116, 0f) * _e118);
    let _e120 = fogType_1;
    if (_e120 == 2i) {
        let _e122 = opticalDepth;
        return clamp((1f - exp(-(_e122))), 0f, 1f);
    }
    let _e127 = opticalDepth;
    let _e128 = opticalDepth;
    return clamp((1f - exp(-((_e127 * _e128)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e95 = (*receiver);
    let _e96 = (*bias);
    z = (_e95 - _e96);
    let _e98 = (*worldDepth);
    let _e99 = z;
    world = select(1f, 0.88f, (_e98 < _e99));
    let _e102 = (*modelDepth);
    let _e103 = z;
    let _e104 = (_e102 >= _e103);
    phi_343_ = _e104;
    if !(_e104) {
        let _e106 = (*worldDepth);
        let _e107 = (*modelDepth);
        let _e109 = (*worldDepth);
        let _e110 = z;
        phi_343_ = ((_e106 > _e107) && (_e109 < _e110));
    }
    let _e114 = phi_343_;
    if _e114 {
        let _e115 = world;
        return _e115;
    }
    let _e116 = (*receiver);
    let _e117 = (*modelDepth);
    gap = ((_e116 - _e117) * 8192f);
    let _e120 = world;
    let _e121 = gap;
    return (_e120 * (0.48f + (0.52f * smoothstep(80f, 112f, _e121))));
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var world_1: f32;
    var model: f32;
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;
    var phi_402_: bool;
    var phi_409_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e100 = c;
        if (_e100 < 3i) {
            let _e102 = c;
            let _e105 = unnamed.cascadeMVP[_e102];
            let _e106 = (*worldPos);
            p = (_e105 * vec4<f32>(_e106.x, _e106.y, _e106.z, 1f)).xyz;
            let _e114 = p[0u];
            let _e117 = p[1u];
            let _e120 = (max(abs(_e114), abs(_e117)) >= 0.99f);
            phi_402_ = _e120;
            if !(_e120) {
                let _e123 = p[2u];
                phi_402_ = (_e123 <= 0f);
            }
            let _e126 = phi_402_;
            phi_409_ = _e126;
            if !(_e126) {
                let _e129 = p[2u];
                phi_409_ = (_e129 >= 1f);
            }
            let _e132 = phi_409_;
            if _e132 {
                continue;
            }
            let _e133 = c;
            (*outCascade) = _e133;
            let _e134 = p;
            let _e139 = vec2<i32>(((_e134.xy * 128f) + vec2(128f)));
            let _e140 = c;
            xy = vec3<i32>(_e139.x, _e139.y, _e140);
            let _e144 = xy;
            let _e150 = textureLoad(shadowMap, vec2<i32>(_e144.x, _e144.y), i32(_e144.z), 0i);
            world_1 = _e150.x;
            let _e152 = xy;
            let _e153 = (_e152 + vec3<i32>(256i, 0i, 0i));
            let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
            model = _e159.x;
            let _e161 = c;
            let _e162 = c;
            let _e168 = world_1;
            param = _e168;
            let _e169 = model;
            param_1 = _e169;
            let _e171 = p[2u];
            param_2 = _e171;
            param_3 = ((1.5f + (f32((_e161 * _e162)) * 2f)) / 8192f);
            let _e172 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e172;
        } else {
            break;
        }
        continuing {
            let _e173 = c;
            c = (_e173 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e94 = (*rgb);
    let _e95 = shadowData_1;
    param_4 = _e95.xyz;
    let _e98 = shadowData_1[3u];
    param_5 = _e98;
    let _e99 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e100 = param_6;
    ignoredCascade = _e100;
    return (_e94 * _e99);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_6_ {
        let _e91 = (*rgb_1);
        param_7 = _e91;
        let _e92 = frag_tex_coord0_1;
        param_8 = _e92;
        let _e93 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e93;
    }
    let _e94 = (*rgb_1);
    return _e94;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e91 = (*rgb_2);
    let _e94 = unnamed.worldLightParams[0u];
    boosted = (_e91 * _e94);
    let _e97 = boosted[0u];
    let _e99 = boosted[1u];
    let _e101 = boosted[2u];
    peak = max(_e97, max(_e99, _e101));
    let _e104 = peak;
    if (_e104 > 1f) {
        let _e106 = peak;
        let _e107 = boosted;
        boosted = (_e107 / vec3(_e106));
    }
    let _e110 = boosted;
    return _e110;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e92 = (*c_1);
    (*c_1) = max(_e92, vec3<f32>(0f, 0f, 0f));
    let _e94 = (*c_1);
    cutoff = (_e94 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e96 = (*c_1);
    lo = (_e96 / vec3(12.92f));
    let _e99 = (*c_1);
    hi = pow(((_e99 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e104 = hi;
    let _e105 = lo;
    let _e106 = cutoff;
    return mix(_e104, _e105, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e106));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e104 = (*role);
    let _e106 = (*role);
    let _e111 = unnamed.packed_indices[(_e104 / 4u)][(_e106 % 4u)];
    let _e116 = (*uv);
    let _e117 = textureSample(wired_bindless_images[(_e101 & 4095u)], wired_bindless_samplers[((_e111 >> bitcast<u32>(12i)) & 255u)], _e116);
    c_2 = _e117;
    let _e118 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e118))) == 0i) {
        let _e123 = c_2;
        param_9 = _e123.xyz;
        let _e125 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e125.x;
        c_2[1u] = _e125.y;
        c_2[2u] = _e125.z;
    }
    let _e132 = (*slot);
    if (lightmap_slot == (_e132 + 1i)) {
        let _e135 = c_2;
        param_10 = _e135.xyz;
        let _e137 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e137.x;
        c_2[1u] = _e137.y;
        c_2[2u] = _e137.z;
    }
    let _e144 = c_2;
    return _e144;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_14: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_15: f32;
    var param_16: vec4<f32>;

    let _e105 = unnamed.packed_indices[0i][3u];
    let _e111 = unnamed.packed_indices[0i][3u];
    let _e116 = fog_tex_coord_1;
    let _e117 = textureSample(wired_bindless_images[(_e105 & 4095u)], wired_bindless_samplers[((_e111 >> bitcast<u32>(12i)) & 255u)], _e116);
    fog = _e117;
    param_11 = 0u;
    let _e118 = frag_tex_coord0_1;
    param_12 = _e118;
    param_13 = 0i;
    let _e119 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e119;
    let _e120 = sampledColor0_;
    color0_ = _e120;
    let _e121 = color0_;
    base = _e121;
    let _e122 = color0_;
    base = _e122;
    let _e123 = base;
    param_14 = _e123.xyz;
    let _e125 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_14));
    base[0u] = _e125.x;
    base[1u] = _e125.y;
    base[2u] = _e125.z;
    if override_type_6_1 {
        let _e134 = unnamed.worldLightParams[1u];
        wetness = clamp(_e134, 0f, 1f);
        let _e138 = unnamed.worldLightParams[2u];
        frost = clamp(_e138, 0f, 1f);
        let _e140 = base;
        luminance = dot(_e140.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e143 = wetness;
        let _e145 = base;
        let _e147 = (_e145.xyz * mix(1f, 0.82f, _e143));
        base[0u] = _e147.x;
        base[1u] = _e147.y;
        base[2u] = _e147.z;
        let _e154 = base;
        let _e156 = luminance;
        let _e158 = luminance;
        let _e160 = luminance;
        let _e162 = frost;
        let _e165 = mix(_e154.xyz, vec3<f32>((_e156 * 0.88f), (_e158 * 0.94f), _e160), vec3((_e162 * 0.55f)));
        base[0u] = _e165.x;
        base[1u] = _e165.y;
        base[2u] = _e165.z;
    }
    let _e174 = unnamed.materialFactors[0u];
    if (_e174 >= 0f) {
        let _e177 = unnamed.materialBaseColor;
        let _e178 = base;
        base = (_e178 * _e177);
    }
    let _e180 = color0_;
    let _e183 = unnamed.emissionRadiance;
    let _e186 = base;
    let _e188 = (_e186.xyz + (_e180.xyz * _e183.xyz));
    base[0u] = _e188.x;
    base[1u] = _e188.y;
    base[2u] = _e188.z;
    let _e195 = wired_advanced_fog_enabled_u0028_();
    if _e195 {
        let _e196 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e196;
        if override_type_6_2 {
            let _e197 = fogAmount;
            let _e199 = base;
            let _e201 = (_e199.xyz * (1f - _e197));
            base[0u] = _e201.x;
            base[1u] = _e201.y;
            base[2u] = _e201.z;
        } else {
            if override_type_6_3 {
                let _e208 = fogAmount;
                let _e210 = base;
                base = (_e210 * (1f - _e208));
            } else {
                if override_type_6_4 {
                    let _e212 = fogAmount;
                    let _e215 = base[3u];
                    base[3u] = (_e215 * (1f - _e212));
                } else {
                    let _e218 = base;
                    let _e221 = unnamed.advancedFogColorDensity;
                    let _e223 = fogAmount;
                    let _e225 = mix(_e218.xyz, _e221.xyz, vec3(_e223));
                    base[0u] = _e225.x;
                    base[1u] = _e225.y;
                    base[2u] = _e225.z;
                }
            }
        }
    } else {
        if override_type_6_5 {
            let _e232 = base;
            let _e235 = fog[3u];
            let _e237 = (_e232.xyz * (1f - _e235));
            base[0u] = _e237.x;
            base[1u] = _e237.y;
            base[2u] = _e237.z;
        } else {
            if override_type_6_6 {
                let _e244 = base;
                let _e246 = fog[3u];
                base = (_e244 * (1f - _e246));
            } else {
                if override_type_6_7 {
                    let _e250 = base[3u];
                    let _e252 = fog[3u];
                    base[3u] = (_e250 * (1f - _e252));
                } else {
                    let _e256 = base;
                    let _e257 = fog;
                    let _e259 = unnamed.fogColor;
                    let _e262 = fog[3u];
                    base = mix(_e256, (_e257 * _e259), vec4(_e262));
                }
            }
        }
    }
    if override_type_6_8 {
        let _e266 = base[3u];
        if (_e266 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e268 = base;
            let _e270 = base;
            if (dot(_e268.xyz, _e270.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e274 = base;
    out_color = _e274;
    param_15 = 1f;
    let _e275 = base;
    param_16 = _e275;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_15), (&param_16));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
