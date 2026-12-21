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
    let _e93 = (*sceneColor)[0u];
    let _e95 = (*sceneColor)[1u];
    let _e97 = (*sceneColor)[2u];
    let _e102 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e93, max(_e95, _e97)), 0f, 1f), 0f, 0f, clamp(_e102, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e93 + 0.5f));
    let _e98 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e100 = fogType;
    let _e103 = fogType;
    return (((_e98 > 0.5f) && (_e100 >= 1i)) && (_e103 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e93 = wired_advanced_fog_enabled_u0028_();
    if !(_e93) {
        return 0f;
    }
    let _e96 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e96, 0.000001f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e101 + 0.5f));
    let _e104 = fogType_1;
    if (_e104 == 1i) {
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e108 <= 0f) {
            return 0f;
        }
        let _e110 = viewDepth;
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e110 / _e113), 0f, 1f);
    }
    let _e118 = unnamed.advancedFogColorDensity[3u];
    let _e120 = viewDepth;
    opticalDepth = (max(_e118, 0f) * _e120);
    let _e122 = fogType_1;
    if (_e122 == 2i) {
        let _e124 = opticalDepth;
        return clamp((1f - exp(-(_e124))), 0f, 1f);
    }
    let _e129 = opticalDepth;
    let _e130 = opticalDepth;
    return clamp((1f - exp(-((_e129 * _e130)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e97 = (*receiver);
    let _e98 = (*bias);
    z = (_e97 - _e98);
    let _e100 = (*worldDepth);
    let _e101 = z;
    world = select(1f, 0.88f, (_e100 < _e101));
    let _e104 = (*modelDepth);
    let _e105 = z;
    let _e106 = (_e104 >= _e105);
    phi_343_ = _e106;
    if !(_e106) {
        let _e108 = (*worldDepth);
        let _e109 = (*modelDepth);
        let _e111 = (*worldDepth);
        let _e112 = z;
        phi_343_ = ((_e108 > _e109) && (_e111 < _e112));
    }
    let _e116 = phi_343_;
    if _e116 {
        let _e117 = world;
        return _e117;
    }
    let _e118 = (*receiver);
    let _e119 = (*modelDepth);
    gap = ((_e118 - _e119) * 8192f);
    let _e122 = world;
    let _e123 = gap;
    return (_e122 * (0.48f + (0.52f * smoothstep(80f, 112f, _e123))));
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
        let _e102 = c;
        if (_e102 < 3i) {
            let _e104 = c;
            let _e107 = unnamed.cascadeMVP[_e104];
            let _e108 = (*worldPos);
            p = (_e107 * vec4<f32>(_e108.x, _e108.y, _e108.z, 1f)).xyz;
            let _e116 = p[0u];
            let _e119 = p[1u];
            let _e122 = (max(abs(_e116), abs(_e119)) >= 0.99f);
            phi_402_ = _e122;
            if !(_e122) {
                let _e125 = p[2u];
                phi_402_ = (_e125 <= 0f);
            }
            let _e128 = phi_402_;
            phi_409_ = _e128;
            if !(_e128) {
                let _e131 = p[2u];
                phi_409_ = (_e131 >= 1f);
            }
            let _e134 = phi_409_;
            if _e134 {
                continue;
            }
            let _e135 = c;
            (*outCascade) = _e135;
            let _e136 = p;
            let _e141 = vec2<i32>(((_e136.xy * 128f) + vec2(128f)));
            let _e142 = c;
            xy = vec3<i32>(_e141.x, _e141.y, _e142);
            let _e146 = xy;
            let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
            world_1 = _e152.x;
            let _e154 = xy;
            let _e155 = (_e154 + vec3<i32>(256i, 0i, 0i));
            let _e161 = textureLoad(shadowMap, vec2<i32>(_e155.x, _e155.y), i32(_e155.z), 0i);
            model = _e161.x;
            let _e163 = c;
            let _e164 = c;
            let _e170 = world_1;
            param = _e170;
            let _e171 = model;
            param_1 = _e171;
            let _e173 = p[2u];
            param_2 = _e173;
            param_3 = ((1.5f + (f32((_e163 * _e164)) * 2f)) / 8192f);
            let _e174 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e174;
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
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e96 = (*rgb);
    let _e97 = shadowData_1;
    param_4 = _e97.xyz;
    let _e100 = shadowData_1[3u];
    param_5 = _e100;
    let _e101 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e102 = param_6;
    ignoredCascade = _e102;
    return (_e96 * _e101);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_6_ {
        let _e93 = (*rgb_1);
        param_7 = _e93;
        let _e94 = frag_tex_coord0_1;
        param_8 = _e94;
        let _e95 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e95;
    }
    let _e96 = (*rgb_1);
    return _e96;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e93 = (*rgb_2);
    let _e96 = unnamed.worldLightParams[0u];
    boosted = (_e93 * _e96);
    let _e99 = boosted[0u];
    let _e101 = boosted[1u];
    let _e103 = boosted[2u];
    peak = max(_e99, max(_e101, _e103));
    let _e106 = peak;
    if (_e106 > 1f) {
        let _e108 = peak;
        let _e109 = boosted;
        boosted = (_e109 / vec3(_e108));
    }
    let _e112 = boosted;
    return _e112;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e94 = (*c_1);
    (*c_1) = max(_e94, vec3<f32>(0f, 0f, 0f));
    let _e96 = (*c_1);
    cutoff = (_e96 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e98 = (*c_1);
    lo = (_e98 / vec3(12.92f));
    let _e101 = (*c_1);
    hi = pow(((_e101 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e106 = hi;
    let _e107 = lo;
    let _e108 = cutoff;
    return mix(_e106, _e107, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e108));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e96 = (*role);
    let _e98 = (*role);
    let _e103 = unnamed.packed_indices[(_e96 / 4u)][(_e98 % 4u)];
    let _e106 = (*role);
    let _e108 = (*role);
    let _e113 = unnamed.packed_indices[(_e106 / 4u)][(_e108 % 4u)];
    let _e118 = (*uv);
    let _e119 = textureSample(wired_bindless_images[(_e103 & 4095u)], wired_bindless_samplers[((_e113 >> bitcast<u32>(12i)) & 255u)], _e118);
    c_2 = _e119;
    let _e120 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e120))) == 0i) {
        let _e125 = c_2;
        param_9 = _e125.xyz;
        let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e127.x;
        c_2[1u] = _e127.y;
        c_2[2u] = _e127.z;
    }
    let _e134 = (*slot);
    if (lightmap_slot == (_e134 + 1i)) {
        let _e137 = c_2;
        param_10 = _e137.xyz;
        let _e139 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e139.x;
        c_2[1u] = _e139.y;
        c_2[2u] = _e139.z;
    }
    let _e146 = c_2;
    return _e146;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_14: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_15: f32;
    var param_16: vec4<f32>;

    let _e108 = unnamed.packed_indices[0i][3u];
    let _e114 = unnamed.packed_indices[0i][3u];
    let _e119 = fog_tex_coord_1;
    let _e120 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    fog = _e120;
    param_11 = 0u;
    let _e121 = frag_tex_coord0_1;
    param_12 = _e121;
    param_13 = 0i;
    let _e122 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e122;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e127 = sampledColor0_;
    let _e128 = frag_color;
    color0_ = (_e127 * _e128);
    let _e130 = color0_;
    base = _e130;
    let _e131 = color0_;
    base = _e131;
    let _e132 = base;
    param_14 = _e132.xyz;
    let _e134 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_14));
    base[0u] = _e134.x;
    base[1u] = _e134.y;
    base[2u] = _e134.z;
    if override_type_6_1 {
        let _e143 = unnamed.worldLightParams[1u];
        wetness = clamp(_e143, 0f, 1f);
        let _e147 = unnamed.worldLightParams[2u];
        frost = clamp(_e147, 0f, 1f);
        let _e149 = base;
        luminance = dot(_e149.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e152 = wetness;
        let _e154 = base;
        let _e156 = (_e154.xyz * mix(1f, 0.82f, _e152));
        base[0u] = _e156.x;
        base[1u] = _e156.y;
        base[2u] = _e156.z;
        let _e163 = base;
        let _e165 = luminance;
        let _e167 = luminance;
        let _e169 = luminance;
        let _e171 = frost;
        let _e174 = mix(_e163.xyz, vec3<f32>((_e165 * 0.88f), (_e167 * 0.94f), _e169), vec3((_e171 * 0.55f)));
        base[0u] = _e174.x;
        base[1u] = _e174.y;
        base[2u] = _e174.z;
    }
    let _e183 = unnamed.materialFactors[0u];
    if (_e183 >= 0f) {
        let _e186 = unnamed.materialBaseColor;
        let _e187 = base;
        base = (_e187 * _e186);
    }
    let _e189 = color0_;
    let _e192 = unnamed.emissionRadiance;
    let _e195 = base;
    let _e197 = (_e195.xyz + (_e189.xyz * _e192.xyz));
    base[0u] = _e197.x;
    base[1u] = _e197.y;
    base[2u] = _e197.z;
    let _e204 = wired_advanced_fog_enabled_u0028_();
    if _e204 {
        let _e205 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e205;
        if override_type_6_2 {
            let _e206 = fogAmount;
            let _e208 = base;
            let _e210 = (_e208.xyz * (1f - _e206));
            base[0u] = _e210.x;
            base[1u] = _e210.y;
            base[2u] = _e210.z;
        } else {
            if override_type_6_3 {
                let _e217 = fogAmount;
                let _e219 = base;
                base = (_e219 * (1f - _e217));
            } else {
                if override_type_6_4 {
                    let _e221 = fogAmount;
                    let _e224 = base[3u];
                    base[3u] = (_e224 * (1f - _e221));
                } else {
                    let _e227 = base;
                    let _e230 = unnamed.advancedFogColorDensity;
                    let _e232 = fogAmount;
                    let _e234 = mix(_e227.xyz, _e230.xyz, vec3(_e232));
                    base[0u] = _e234.x;
                    base[1u] = _e234.y;
                    base[2u] = _e234.z;
                }
            }
        }
    } else {
        if override_type_6_5 {
            let _e241 = base;
            let _e244 = fog[3u];
            let _e246 = (_e241.xyz * (1f - _e244));
            base[0u] = _e246.x;
            base[1u] = _e246.y;
            base[2u] = _e246.z;
        } else {
            if override_type_6_6 {
                let _e253 = base;
                let _e255 = fog[3u];
                base = (_e253 * (1f - _e255));
            } else {
                if override_type_6_7 {
                    let _e259 = base[3u];
                    let _e261 = fog[3u];
                    base[3u] = (_e259 * (1f - _e261));
                } else {
                    let _e265 = base;
                    let _e266 = fog;
                    let _e268 = unnamed.fogColor;
                    let _e271 = fog[3u];
                    base = mix(_e265, (_e266 * _e268), vec4(_e271));
                }
            }
        }
    }
    if override_type_6_8 {
        let _e275 = base[3u];
        if (_e275 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e277 = base;
            let _e279 = base;
            if (dot(_e277.xyz, _e279.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e283 = base;
    out_color = _e283;
    param_15 = 1f;
    let _e284 = base;
    param_16 = _e284;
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
