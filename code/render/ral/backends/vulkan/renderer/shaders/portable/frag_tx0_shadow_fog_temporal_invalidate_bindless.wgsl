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
    let _e92 = (*sceneColor)[0u];
    let _e94 = (*sceneColor)[1u];
    let _e96 = (*sceneColor)[2u];
    let _e101 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e92, max(_e94, _e96)), 0f, 1f), 0f, 0f, clamp(_e101, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e92 + 0.5f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e99 = fogType;
    let _e102 = fogType;
    return (((_e97 > 0.5f) && (_e99 >= 1i)) && (_e102 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e92 = wired_advanced_fog_enabled_u0028_();
    if !(_e92) {
        return 0f;
    }
    let _e95 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e95, 0.000001f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e100 + 0.5f));
    let _e103 = fogType_1;
    if (_e103 == 1i) {
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e107 <= 0f) {
            return 0f;
        }
        let _e109 = viewDepth;
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e109 / _e112), 0f, 1f);
    }
    let _e117 = unnamed.advancedFogColorDensity[3u];
    let _e119 = viewDepth;
    opticalDepth = (max(_e117, 0f) * _e119);
    let _e121 = fogType_1;
    if (_e121 == 2i) {
        let _e123 = opticalDepth;
        return clamp((1f - exp(-(_e123))), 0f, 1f);
    }
    let _e128 = opticalDepth;
    let _e129 = opticalDepth;
    return clamp((1f - exp(-((_e128 * _e129)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e96 = (*receiver);
    let _e97 = (*bias);
    z = (_e96 - _e97);
    let _e99 = (*worldDepth);
    let _e100 = z;
    world = select(1f, 0.88f, (_e99 < _e100));
    let _e103 = (*modelDepth);
    let _e104 = z;
    let _e105 = (_e103 >= _e104);
    phi_343_ = _e105;
    if !(_e105) {
        let _e107 = (*worldDepth);
        let _e108 = (*modelDepth);
        let _e110 = (*worldDepth);
        let _e111 = z;
        phi_343_ = ((_e107 > _e108) && (_e110 < _e111));
    }
    let _e115 = phi_343_;
    if _e115 {
        let _e116 = world;
        return _e116;
    }
    let _e117 = (*receiver);
    let _e118 = (*modelDepth);
    gap = ((_e117 - _e118) * 8192f);
    let _e121 = world;
    let _e122 = gap;
    return (_e121 * (0.48f + (0.52f * smoothstep(80f, 112f, _e122))));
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
        let _e101 = c;
        if (_e101 < 3i) {
            let _e103 = c;
            let _e106 = unnamed.cascadeMVP[_e103];
            let _e107 = (*worldPos);
            p = (_e106 * vec4<f32>(_e107.x, _e107.y, _e107.z, 1f)).xyz;
            let _e115 = p[0u];
            let _e118 = p[1u];
            let _e121 = (max(abs(_e115), abs(_e118)) >= 0.99f);
            phi_402_ = _e121;
            if !(_e121) {
                let _e124 = p[2u];
                phi_402_ = (_e124 <= 0f);
            }
            let _e127 = phi_402_;
            phi_409_ = _e127;
            if !(_e127) {
                let _e130 = p[2u];
                phi_409_ = (_e130 >= 1f);
            }
            let _e133 = phi_409_;
            if _e133 {
                continue;
            }
            let _e134 = c;
            (*outCascade) = _e134;
            let _e135 = p;
            let _e140 = vec2<i32>(((_e135.xy * 128f) + vec2(128f)));
            let _e141 = c;
            xy = vec3<i32>(_e140.x, _e140.y, _e141);
            let _e145 = xy;
            let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
            world_1 = _e151.x;
            let _e153 = xy;
            let _e154 = (_e153 + vec3<i32>(256i, 0i, 0i));
            let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
            model = _e160.x;
            let _e162 = c;
            let _e163 = c;
            let _e169 = world_1;
            param = _e169;
            let _e170 = model;
            param_1 = _e170;
            let _e172 = p[2u];
            param_2 = _e172;
            param_3 = ((1.5f + (f32((_e162 * _e163)) * 2f)) / 8192f);
            let _e173 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e173;
        } else {
            break;
        }
        continuing {
            let _e174 = c;
            c = (_e174 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e95 = (*rgb);
    let _e96 = shadowData_1;
    param_4 = _e96.xyz;
    let _e99 = shadowData_1[3u];
    param_5 = _e99;
    let _e100 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e101 = param_6;
    ignoredCascade = _e101;
    return (_e95 * _e100);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_6_ {
        let _e92 = (*rgb_1);
        param_7 = _e92;
        let _e93 = frag_tex_coord0_1;
        param_8 = _e93;
        let _e94 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e94;
    }
    let _e95 = (*rgb_1);
    return _e95;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e92 = (*rgb_2);
    let _e95 = unnamed.worldLightParams[0u];
    boosted = (_e92 * _e95);
    let _e98 = boosted[0u];
    let _e100 = boosted[1u];
    let _e102 = boosted[2u];
    peak = max(_e98, max(_e100, _e102));
    let _e105 = peak;
    if (_e105 > 1f) {
        let _e107 = peak;
        let _e108 = boosted;
        boosted = (_e108 / vec3(_e107));
    }
    let _e111 = boosted;
    return _e111;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e93 = (*c_1);
    (*c_1) = max(_e93, vec3<f32>(0f, 0f, 0f));
    let _e95 = (*c_1);
    cutoff = (_e95 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e97 = (*c_1);
    lo = (_e97 / vec3(12.92f));
    let _e100 = (*c_1);
    hi = pow(((_e100 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e105 = hi;
    let _e106 = lo;
    let _e107 = cutoff;
    return mix(_e105, _e106, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e107));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e95 = (*role);
    let _e97 = (*role);
    let _e102 = unnamed.packed_indices[(_e95 / 4u)][(_e97 % 4u)];
    let _e105 = (*role);
    let _e107 = (*role);
    let _e112 = unnamed.packed_indices[(_e105 / 4u)][(_e107 % 4u)];
    let _e117 = (*uv);
    let _e118 = textureSample(wired_bindless_images[(_e102 & 4095u)], wired_bindless_samplers[((_e112 >> bitcast<u32>(12i)) & 255u)], _e117);
    c_2 = _e118;
    let _e119 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e119))) == 0i) {
        let _e124 = c_2;
        param_9 = _e124.xyz;
        let _e126 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e126.x;
        c_2[1u] = _e126.y;
        c_2[2u] = _e126.z;
    }
    let _e133 = (*slot);
    if (lightmap_slot == (_e133 + 1i)) {
        let _e136 = c_2;
        param_10 = _e136.xyz;
        let _e138 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e138.x;
        c_2[1u] = _e138.y;
        c_2[2u] = _e138.z;
    }
    let _e145 = c_2;
    return _e145;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_11: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_15: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_16: f32;
    var param_17: vec4<f32>;

    let _e108 = unnamed.packed_indices[0i][3u];
    let _e114 = unnamed.packed_indices[0i][3u];
    let _e119 = fog_tex_coord_1;
    let _e120 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    fog = _e120;
    let _e121 = frag_color0In_1;
    param_11 = _e121.xyz;
    let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e125 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e123.x, _e123.y, _e123.z, _e125);
    param_12 = 0u;
    let _e130 = frag_tex_coord0_1;
    param_13 = _e130;
    param_14 = 0i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e131;
    let _e132 = sampledColor0_;
    let _e133 = frag_color0_;
    color0_ = (_e132 * _e133);
    let _e135 = color0_;
    base = _e135;
    let _e136 = color0_;
    base = _e136;
    let _e137 = base;
    param_15 = _e137.xyz;
    let _e139 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e139.x;
    base[1u] = _e139.y;
    base[2u] = _e139.z;
    if override_type_6_1 {
        let _e148 = unnamed.worldLightParams[1u];
        wetness = clamp(_e148, 0f, 1f);
        let _e152 = unnamed.worldLightParams[2u];
        frost = clamp(_e152, 0f, 1f);
        let _e154 = base;
        luminance = dot(_e154.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e157 = wetness;
        let _e159 = base;
        let _e161 = (_e159.xyz * mix(1f, 0.82f, _e157));
        base[0u] = _e161.x;
        base[1u] = _e161.y;
        base[2u] = _e161.z;
        let _e168 = base;
        let _e170 = luminance;
        let _e172 = luminance;
        let _e174 = luminance;
        let _e176 = frost;
        let _e179 = mix(_e168.xyz, vec3<f32>((_e170 * 0.88f), (_e172 * 0.94f), _e174), vec3((_e176 * 0.55f)));
        base[0u] = _e179.x;
        base[1u] = _e179.y;
        base[2u] = _e179.z;
    }
    let _e188 = unnamed.materialFactors[0u];
    if (_e188 >= 0f) {
        let _e191 = unnamed.materialBaseColor;
        let _e192 = base;
        base = (_e192 * _e191);
    }
    let _e194 = color0_;
    let _e197 = unnamed.emissionRadiance;
    let _e200 = base;
    let _e202 = (_e200.xyz + (_e194.xyz * _e197.xyz));
    base[0u] = _e202.x;
    base[1u] = _e202.y;
    base[2u] = _e202.z;
    let _e209 = wired_advanced_fog_enabled_u0028_();
    if _e209 {
        let _e210 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e210;
        if override_type_6_2 {
            let _e211 = fogAmount;
            let _e213 = base;
            let _e215 = (_e213.xyz * (1f - _e211));
            base[0u] = _e215.x;
            base[1u] = _e215.y;
            base[2u] = _e215.z;
        } else {
            if override_type_6_3 {
                let _e222 = fogAmount;
                let _e224 = base;
                base = (_e224 * (1f - _e222));
            } else {
                if override_type_6_4 {
                    let _e226 = fogAmount;
                    let _e229 = base[3u];
                    base[3u] = (_e229 * (1f - _e226));
                } else {
                    let _e232 = base;
                    let _e235 = unnamed.advancedFogColorDensity;
                    let _e237 = fogAmount;
                    let _e239 = mix(_e232.xyz, _e235.xyz, vec3(_e237));
                    base[0u] = _e239.x;
                    base[1u] = _e239.y;
                    base[2u] = _e239.z;
                }
            }
        }
    } else {
        if override_type_6_5 {
            let _e246 = base;
            let _e249 = fog[3u];
            let _e251 = (_e246.xyz * (1f - _e249));
            base[0u] = _e251.x;
            base[1u] = _e251.y;
            base[2u] = _e251.z;
        } else {
            if override_type_6_6 {
                let _e258 = base;
                let _e260 = fog[3u];
                base = (_e258 * (1f - _e260));
            } else {
                if override_type_6_7 {
                    let _e264 = base[3u];
                    let _e266 = fog[3u];
                    base[3u] = (_e264 * (1f - _e266));
                } else {
                    let _e270 = base;
                    let _e271 = fog;
                    let _e273 = unnamed.fogColor;
                    let _e276 = fog[3u];
                    base = mix(_e270, (_e271 * _e273), vec4(_e276));
                }
            }
        }
    }
    if override_type_6_8 {
        let _e280 = base[3u];
        if (_e280 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e282 = base;
            let _e284 = base;
            if (dot(_e282.xyz, _e284.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e288 = base;
    out_color = _e288;
    param_16 = 1f;
    let _e289 = base;
    param_17 = _e289;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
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
