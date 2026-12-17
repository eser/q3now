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
    let _e90 = (*sceneColor)[0u];
    let _e92 = (*sceneColor)[1u];
    let _e94 = (*sceneColor)[2u];
    let _e99 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e90, max(_e92, _e94)), 0f, 1f), 0f, 0f, clamp(_e99, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e90 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e90 + 0.5f));
    let _e95 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e97 = fogType;
    let _e100 = fogType;
    return (((_e95 > 0.5f) && (_e97 >= 1i)) && (_e100 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e90 = wired_advanced_fog_enabled_u0028_();
    if !(_e90) {
        return 0f;
    }
    let _e93 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e93, 0.000001f));
    let _e98 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e98 + 0.5f));
    let _e101 = fogType_1;
    if (_e101 == 1i) {
        let _e105 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e105 <= 0f) {
            return 0f;
        }
        let _e107 = viewDepth;
        let _e110 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e107 / _e110), 0f, 1f);
    }
    let _e115 = unnamed.advancedFogColorDensity[3u];
    let _e117 = viewDepth;
    opticalDepth = (max(_e115, 0f) * _e117);
    let _e119 = fogType_1;
    if (_e119 == 2i) {
        let _e121 = opticalDepth;
        return clamp((1f - exp(-(_e121))), 0f, 1f);
    }
    let _e126 = opticalDepth;
    let _e127 = opticalDepth;
    return clamp((1f - exp(-((_e126 * _e127)))), 0f, 1f);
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
        let _e96 = c;
        if (_e96 < 3i) {
            let _e98 = c;
            let _e101 = unnamed.cascadeMVP[_e98];
            let _e102 = (*worldPos);
            p = (_e101 * vec4<f32>(_e102.x, _e102.y, _e102.z, 1f)).xyz;
            let _e110 = p[0u];
            let _e113 = p[1u];
            let _e116 = (max(abs(_e110), abs(_e113)) >= 0.99f);
            phi_349_ = _e116;
            if !(_e116) {
                let _e119 = p[2u];
                phi_349_ = (_e119 <= 0f);
            }
            let _e122 = phi_349_;
            phi_356_ = _e122;
            if !(_e122) {
                let _e125 = p[2u];
                phi_356_ = (_e125 >= 1f);
            }
            let _e128 = phi_356_;
            if _e128 {
                continue;
            }
            let _e129 = c;
            (*outCascade) = _e129;
            let _e130 = p;
            let _e135 = vec2<i32>(((_e130.xy * 128f) + vec2(128f)));
            let _e136 = c;
            xy = vec3<i32>(_e135.x, _e135.y, _e136);
            let _e141 = p[2u];
            let _e142 = c;
            let _e143 = c;
            z = (_e141 - ((1.5f + (f32((_e142 * _e143)) * 2f)) / 8192f));
            let _e150 = xy;
            let _e156 = textureLoad(shadowMap, vec2<i32>(_e150.x, _e150.y), i32(_e150.z), 0i);
            let _e158 = z;
            world = select(1f, 0.88f, (_e156.x < _e158));
            let _e161 = xy;
            let _e162 = (_e161 + vec3<i32>(256i, 0i, 0i));
            let _e168 = textureLoad(shadowMap, vec2<i32>(_e162.x, _e162.y), i32(_e162.z), 0i);
            let _e170 = z;
            model = select(1f, 0.48f, (_e168.x < _e170));
            let _e173 = world;
            let _e174 = model;
            return (_e173 * _e174);
        } else {
            break;
        }
        continuing {
            let _e176 = c;
            c = (_e176 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e93 = (*rgb);
    let _e94 = shadowData_1;
    param = _e94.xyz;
    let _e97 = shadowData_1[3u];
    param_1 = _e97;
    let _e98 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e99 = param_2;
    ignoredCascade = _e99;
    return (_e93 * _e98);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;

    if override_type_6_ {
        let _e90 = (*rgb_1);
        param_3 = _e90;
        let _e91 = frag_tex_coord0_1;
        param_4 = _e91;
        let _e92 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e92;
    }
    let _e93 = (*rgb_1);
    return _e93;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e90 = (*rgb_2);
    let _e93 = unnamed.worldLightParams[0u];
    boosted = (_e90 * _e93);
    let _e96 = boosted[0u];
    let _e98 = boosted[1u];
    let _e100 = boosted[2u];
    peak = max(_e96, max(_e98, _e100));
    let _e103 = peak;
    if (_e103 > 1f) {
        let _e105 = peak;
        let _e106 = boosted;
        boosted = (_e106 / vec3(_e105));
    }
    let _e109 = boosted;
    return _e109;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e91 = (*c_1);
    (*c_1) = max(_e91, vec3<f32>(0f, 0f, 0f));
    let _e93 = (*c_1);
    cutoff = (_e93 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e95 = (*c_1);
    lo = (_e95 / vec3(12.92f));
    let _e98 = (*c_1);
    hi = pow(((_e98 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e103 = hi;
    let _e104 = lo;
    let _e105 = cutoff;
    return mix(_e103, _e104, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e105));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e93 = (*role);
    let _e95 = (*role);
    let _e100 = unnamed.packed_indices[(_e93 / 4u)][(_e95 % 4u)];
    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e115 = (*uv);
    let _e116 = textureSample(wired_bindless_images[(_e100 & 4095u)], wired_bindless_samplers[((_e110 >> bitcast<u32>(12i)) & 255u)], _e115);
    c_2 = _e116;
    let _e117 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e117))) == 0i) {
        let _e122 = c_2;
        param_5 = _e122.xyz;
        let _e124 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e124.x;
        c_2[1u] = _e124.y;
        c_2[2u] = _e124.z;
    }
    let _e131 = (*slot);
    if (lightmap_slot == (_e131 + 1i)) {
        let _e134 = c_2;
        param_6 = _e134.xyz;
        let _e136 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e136.x;
        c_2[1u] = _e136.y;
        c_2[2u] = _e136.z;
    }
    let _e143 = c_2;
    return _e143;
}

fn main_1() {
    var fog: vec4<f32>;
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

    let _e105 = unnamed.packed_indices[0i][3u];
    let _e111 = unnamed.packed_indices[0i][3u];
    let _e116 = fog_tex_coord_1;
    let _e117 = textureSample(wired_bindless_images[(_e105 & 4095u)], wired_bindless_samplers[((_e111 >> bitcast<u32>(12i)) & 255u)], _e116);
    fog = _e117;
    param_7 = 0u;
    let _e118 = frag_tex_coord0_1;
    param_8 = _e118;
    param_9 = 0i;
    let _e119 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e119;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e124 = sampledColor0_;
    let _e125 = frag_color;
    color0_ = (_e124 * _e125);
    let _e127 = color0_;
    base = _e127;
    let _e128 = color0_;
    base = _e128;
    let _e129 = base;
    param_10 = _e129.xyz;
    let _e131 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_10));
    base[0u] = _e131.x;
    base[1u] = _e131.y;
    base[2u] = _e131.z;
    if override_type_6_1 {
        let _e140 = unnamed.worldLightParams[1u];
        wetness = clamp(_e140, 0f, 1f);
        let _e144 = unnamed.worldLightParams[2u];
        frost = clamp(_e144, 0f, 1f);
        let _e146 = base;
        luminance = dot(_e146.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e149 = wetness;
        let _e151 = base;
        let _e153 = (_e151.xyz * mix(1f, 0.82f, _e149));
        base[0u] = _e153.x;
        base[1u] = _e153.y;
        base[2u] = _e153.z;
        let _e160 = base;
        let _e162 = luminance;
        let _e164 = luminance;
        let _e166 = luminance;
        let _e168 = frost;
        let _e171 = mix(_e160.xyz, vec3<f32>((_e162 * 0.88f), (_e164 * 0.94f), _e166), vec3((_e168 * 0.55f)));
        base[0u] = _e171.x;
        base[1u] = _e171.y;
        base[2u] = _e171.z;
    }
    let _e180 = unnamed.materialFactors[0u];
    if (_e180 >= 0f) {
        let _e183 = unnamed.materialBaseColor;
        let _e184 = base;
        base = (_e184 * _e183);
    }
    let _e186 = color0_;
    let _e189 = unnamed.emissionRadiance;
    let _e192 = base;
    let _e194 = (_e192.xyz + (_e186.xyz * _e189.xyz));
    base[0u] = _e194.x;
    base[1u] = _e194.y;
    base[2u] = _e194.z;
    let _e201 = wired_advanced_fog_enabled_u0028_();
    if _e201 {
        let _e202 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e202;
        if override_type_6_2 {
            let _e203 = fogAmount;
            let _e205 = base;
            let _e207 = (_e205.xyz * (1f - _e203));
            base[0u] = _e207.x;
            base[1u] = _e207.y;
            base[2u] = _e207.z;
        } else {
            if override_type_6_3 {
                let _e214 = fogAmount;
                let _e216 = base;
                base = (_e216 * (1f - _e214));
            } else {
                if override_type_6_4 {
                    let _e218 = fogAmount;
                    let _e221 = base[3u];
                    base[3u] = (_e221 * (1f - _e218));
                } else {
                    let _e224 = base;
                    let _e227 = unnamed.advancedFogColorDensity;
                    let _e229 = fogAmount;
                    let _e231 = mix(_e224.xyz, _e227.xyz, vec3(_e229));
                    base[0u] = _e231.x;
                    base[1u] = _e231.y;
                    base[2u] = _e231.z;
                }
            }
        }
    } else {
        if override_type_6_5 {
            let _e238 = base;
            let _e241 = fog[3u];
            let _e243 = (_e238.xyz * (1f - _e241));
            base[0u] = _e243.x;
            base[1u] = _e243.y;
            base[2u] = _e243.z;
        } else {
            if override_type_6_6 {
                let _e250 = base;
                let _e252 = fog[3u];
                base = (_e250 * (1f - _e252));
            } else {
                if override_type_6_7 {
                    let _e256 = base[3u];
                    let _e258 = fog[3u];
                    base[3u] = (_e256 * (1f - _e258));
                } else {
                    let _e262 = base;
                    let _e263 = fog;
                    let _e265 = unnamed.fogColor;
                    let _e268 = fog[3u];
                    base = mix(_e262, (_e263 * _e265), vec4(_e268));
                }
            }
        }
    }
    if override_type_6_8 {
        let _e272 = base[3u];
        if (_e272 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e274 = base;
            let _e276 = base;
            if (dot(_e274.xyz, _e276.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e280 = base;
    out_color = _e280;
    param_11 = 1f;
    let _e281 = base;
    param_12 = _e281;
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
