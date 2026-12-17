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
    let _e88 = (*sceneColor)[0u];
    let _e90 = (*sceneColor)[1u];
    let _e92 = (*sceneColor)[2u];
    let _e97 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e88, max(_e90, _e92)), 0f, 1f), 0f, 0f, clamp(_e97, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e88 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e88 + 0.5f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e95 = fogType;
    let _e98 = fogType;
    return (((_e93 > 0.5f) && (_e95 >= 1i)) && (_e98 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e88 = wired_advanced_fog_enabled_u0028_();
    if !(_e88) {
        return 0f;
    }
    let _e91 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e91, 0.000001f));
    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e96 + 0.5f));
    let _e99 = fogType_1;
    if (_e99 == 1i) {
        let _e103 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e103 <= 0f) {
            return 0f;
        }
        let _e105 = viewDepth;
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e105 / _e108), 0f, 1f);
    }
    let _e113 = unnamed.advancedFogColorDensity[3u];
    let _e115 = viewDepth;
    opticalDepth = (max(_e113, 0f) * _e115);
    let _e117 = fogType_1;
    if (_e117 == 2i) {
        let _e119 = opticalDepth;
        return clamp((1f - exp(-(_e119))), 0f, 1f);
    }
    let _e124 = opticalDepth;
    let _e125 = opticalDepth;
    return clamp((1f - exp(-((_e124 * _e125)))), 0f, 1f);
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
        let _e94 = c;
        if (_e94 < 3i) {
            let _e96 = c;
            let _e99 = unnamed.cascadeMVP[_e96];
            let _e100 = (*worldPos);
            p = (_e99 * vec4<f32>(_e100.x, _e100.y, _e100.z, 1f)).xyz;
            let _e108 = p[0u];
            let _e111 = p[1u];
            let _e114 = (max(abs(_e108), abs(_e111)) >= 0.99f);
            phi_349_ = _e114;
            if !(_e114) {
                let _e117 = p[2u];
                phi_349_ = (_e117 <= 0f);
            }
            let _e120 = phi_349_;
            phi_356_ = _e120;
            if !(_e120) {
                let _e123 = p[2u];
                phi_356_ = (_e123 >= 1f);
            }
            let _e126 = phi_356_;
            if _e126 {
                continue;
            }
            let _e127 = c;
            (*outCascade) = _e127;
            let _e128 = p;
            let _e133 = vec2<i32>(((_e128.xy * 128f) + vec2(128f)));
            let _e134 = c;
            xy = vec3<i32>(_e133.x, _e133.y, _e134);
            let _e139 = p[2u];
            let _e140 = c;
            let _e141 = c;
            z = (_e139 - ((1.5f + (f32((_e140 * _e141)) * 2f)) / 8192f));
            let _e148 = xy;
            let _e154 = textureLoad(shadowMap, vec2<i32>(_e148.x, _e148.y), i32(_e148.z), 0i);
            let _e156 = z;
            world = select(1f, 0.88f, (_e154.x < _e156));
            let _e159 = xy;
            let _e160 = (_e159 + vec3<i32>(256i, 0i, 0i));
            let _e166 = textureLoad(shadowMap, vec2<i32>(_e160.x, _e160.y), i32(_e160.z), 0i);
            let _e168 = z;
            model = select(1f, 0.48f, (_e166.x < _e168));
            let _e171 = world;
            let _e172 = model;
            return (_e171 * _e172);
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
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e91 = (*rgb);
    let _e92 = shadowData_1;
    param = _e92.xyz;
    let _e95 = shadowData_1[3u];
    param_1 = _e95;
    let _e96 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e97 = param_2;
    ignoredCascade = _e97;
    return (_e91 * _e96);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;

    if override_type_6_ {
        let _e88 = (*rgb_1);
        param_3 = _e88;
        let _e89 = frag_tex_coord0_1;
        param_4 = _e89;
        let _e90 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e90;
    }
    let _e91 = (*rgb_1);
    return _e91;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e88 = (*rgb_2);
    let _e91 = unnamed.worldLightParams[0u];
    boosted = (_e88 * _e91);
    let _e94 = boosted[0u];
    let _e96 = boosted[1u];
    let _e98 = boosted[2u];
    peak = max(_e94, max(_e96, _e98));
    let _e101 = peak;
    if (_e101 > 1f) {
        let _e103 = peak;
        let _e104 = boosted;
        boosted = (_e104 / vec3(_e103));
    }
    let _e107 = boosted;
    return _e107;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e89 = (*c_1);
    (*c_1) = max(_e89, vec3<f32>(0f, 0f, 0f));
    let _e91 = (*c_1);
    cutoff = (_e91 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e93 = (*c_1);
    lo = (_e93 / vec3(12.92f));
    let _e96 = (*c_1);
    hi = pow(((_e96 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e101 = hi;
    let _e102 = lo;
    let _e103 = cutoff;
    return mix(_e101, _e102, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e103));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e91 = (*role);
    let _e93 = (*role);
    let _e98 = unnamed.packed_indices[(_e91 / 4u)][(_e93 % 4u)];
    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e113 = (*uv);
    let _e114 = textureSample(wired_bindless_images[(_e98 & 4095u)], wired_bindless_samplers[((_e108 >> bitcast<u32>(12i)) & 255u)], _e113);
    c_2 = _e114;
    let _e115 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e115))) == 0i) {
        let _e120 = c_2;
        param_5 = _e120.xyz;
        let _e122 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e122.x;
        c_2[1u] = _e122.y;
        c_2[2u] = _e122.z;
    }
    let _e129 = (*slot);
    if (lightmap_slot == (_e129 + 1i)) {
        let _e132 = c_2;
        param_6 = _e132.xyz;
        let _e134 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e134.x;
        c_2[1u] = _e134.y;
        c_2[2u] = _e134.z;
    }
    let _e141 = c_2;
    return _e141;
}

fn main_1() {
    var fog: vec4<f32>;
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

    let _e102 = unnamed.packed_indices[0i][3u];
    let _e108 = unnamed.packed_indices[0i][3u];
    let _e113 = fog_tex_coord_1;
    let _e114 = textureSample(wired_bindless_images[(_e102 & 4095u)], wired_bindless_samplers[((_e108 >> bitcast<u32>(12i)) & 255u)], _e113);
    fog = _e114;
    param_7 = 0u;
    let _e115 = frag_tex_coord0_1;
    param_8 = _e115;
    param_9 = 0i;
    let _e116 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e116;
    let _e117 = sampledColor0_;
    color0_ = _e117;
    let _e118 = color0_;
    base = _e118;
    let _e119 = color0_;
    base = _e119;
    let _e120 = base;
    param_10 = _e120.xyz;
    let _e122 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_10));
    base[0u] = _e122.x;
    base[1u] = _e122.y;
    base[2u] = _e122.z;
    if override_type_6_1 {
        let _e131 = unnamed.worldLightParams[1u];
        wetness = clamp(_e131, 0f, 1f);
        let _e135 = unnamed.worldLightParams[2u];
        frost = clamp(_e135, 0f, 1f);
        let _e137 = base;
        luminance = dot(_e137.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e140 = wetness;
        let _e142 = base;
        let _e144 = (_e142.xyz * mix(1f, 0.82f, _e140));
        base[0u] = _e144.x;
        base[1u] = _e144.y;
        base[2u] = _e144.z;
        let _e151 = base;
        let _e153 = luminance;
        let _e155 = luminance;
        let _e157 = luminance;
        let _e159 = frost;
        let _e162 = mix(_e151.xyz, vec3<f32>((_e153 * 0.88f), (_e155 * 0.94f), _e157), vec3((_e159 * 0.55f)));
        base[0u] = _e162.x;
        base[1u] = _e162.y;
        base[2u] = _e162.z;
    }
    let _e171 = unnamed.materialFactors[0u];
    if (_e171 >= 0f) {
        let _e174 = unnamed.materialBaseColor;
        let _e175 = base;
        base = (_e175 * _e174);
    }
    let _e177 = color0_;
    let _e180 = unnamed.emissionRadiance;
    let _e183 = base;
    let _e185 = (_e183.xyz + (_e177.xyz * _e180.xyz));
    base[0u] = _e185.x;
    base[1u] = _e185.y;
    base[2u] = _e185.z;
    let _e192 = wired_advanced_fog_enabled_u0028_();
    if _e192 {
        let _e193 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e193;
        if override_type_6_2 {
            let _e194 = fogAmount;
            let _e196 = base;
            let _e198 = (_e196.xyz * (1f - _e194));
            base[0u] = _e198.x;
            base[1u] = _e198.y;
            base[2u] = _e198.z;
        } else {
            if override_type_6_3 {
                let _e205 = fogAmount;
                let _e207 = base;
                base = (_e207 * (1f - _e205));
            } else {
                if override_type_6_4 {
                    let _e209 = fogAmount;
                    let _e212 = base[3u];
                    base[3u] = (_e212 * (1f - _e209));
                } else {
                    let _e215 = base;
                    let _e218 = unnamed.advancedFogColorDensity;
                    let _e220 = fogAmount;
                    let _e222 = mix(_e215.xyz, _e218.xyz, vec3(_e220));
                    base[0u] = _e222.x;
                    base[1u] = _e222.y;
                    base[2u] = _e222.z;
                }
            }
        }
    } else {
        if override_type_6_5 {
            let _e229 = base;
            let _e232 = fog[3u];
            let _e234 = (_e229.xyz * (1f - _e232));
            base[0u] = _e234.x;
            base[1u] = _e234.y;
            base[2u] = _e234.z;
        } else {
            if override_type_6_6 {
                let _e241 = base;
                let _e243 = fog[3u];
                base = (_e241 * (1f - _e243));
            } else {
                if override_type_6_7 {
                    let _e247 = base[3u];
                    let _e249 = fog[3u];
                    base[3u] = (_e247 * (1f - _e249));
                } else {
                    let _e253 = base;
                    let _e254 = fog;
                    let _e256 = unnamed.fogColor;
                    let _e259 = fog[3u];
                    base = mix(_e253, (_e254 * _e256), vec4(_e259));
                }
            }
        }
    }
    if override_type_6_8 {
        let _e263 = base[3u];
        if (_e263 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e265 = base;
            let _e267 = base;
            if (dot(_e265.xyz, _e267.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e271 = base;
    out_color = _e271;
    param_11 = 1f;
    let _e272 = base;
    param_12 = _e272;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_11), (&param_12));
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
