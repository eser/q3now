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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_5: bool = (acff == 1i);
override override_type_6_6: bool = (acff == 2i);
override override_type_6_7: bool = (acff == 3i);
override override_type_6_8: bool = (acff == 1i);
override override_type_6_9: bool = (acff == 2i);
override override_type_6_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_11: bool = (discard_mode == 1i);
override override_type_6_12: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e95 = (*sceneColor)[0u];
    let _e97 = (*sceneColor)[1u];
    let _e99 = (*sceneColor)[2u];
    let _e104 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e95, max(_e97, _e99)), 0f, 1f), 0f, 0f, clamp(_e104, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e95 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e95 + 0.5f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e102 = fogType;
    let _e105 = fogType;
    return (((_e100 > 0.5f) && (_e102 >= 1i)) && (_e105 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e95 = wired_advanced_fog_enabled_u0028_();
    if !(_e95) {
        return 0f;
    }
    let _e98 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e98, 0.000001f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e103 + 0.5f));
    let _e106 = fogType_1;
    if (_e106 == 1i) {
        let _e110 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e110 <= 0f) {
            return 0f;
        }
        let _e112 = viewDepth;
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e112 / _e115), 0f, 1f);
    }
    let _e120 = unnamed.advancedFogColorDensity[3u];
    let _e122 = viewDepth;
    opticalDepth = (max(_e120, 0f) * _e122);
    let _e124 = fogType_1;
    if (_e124 == 2i) {
        let _e126 = opticalDepth;
        return clamp((1f - exp(-(_e126))), 0f, 1f);
    }
    let _e131 = opticalDepth;
    let _e132 = opticalDepth;
    return clamp((1f - exp(-((_e131 * _e132)))), 0f, 1f);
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
        let _e101 = c;
        if (_e101 < 3i) {
            let _e103 = c;
            let _e106 = unnamed.cascadeMVP[_e103];
            let _e107 = (*worldPos);
            p = (_e106 * vec4<f32>(_e107.x, _e107.y, _e107.z, 1f)).xyz;
            let _e115 = p[0u];
            let _e118 = p[1u];
            let _e121 = (max(abs(_e115), abs(_e118)) >= 0.99f);
            phi_349_ = _e121;
            if !(_e121) {
                let _e124 = p[2u];
                phi_349_ = (_e124 <= 0f);
            }
            let _e127 = phi_349_;
            phi_356_ = _e127;
            if !(_e127) {
                let _e130 = p[2u];
                phi_356_ = (_e130 >= 1f);
            }
            let _e133 = phi_356_;
            if _e133 {
                continue;
            }
            let _e134 = c;
            (*outCascade) = _e134;
            let _e135 = p;
            let _e140 = vec2<i32>(((_e135.xy * 128f) + vec2(128f)));
            let _e141 = c;
            xy = vec3<i32>(_e140.x, _e140.y, _e141);
            let _e146 = p[2u];
            let _e147 = c;
            let _e148 = c;
            z = (_e146 - ((1.5f + (f32((_e147 * _e148)) * 2f)) / 8192f));
            let _e155 = xy;
            let _e161 = textureLoad(shadowMap, vec2<i32>(_e155.x, _e155.y), i32(_e155.z), 0i);
            let _e163 = z;
            world = select(1f, 0.88f, (_e161.x < _e163));
            let _e166 = xy;
            let _e167 = (_e166 + vec3<i32>(256i, 0i, 0i));
            let _e173 = textureLoad(shadowMap, vec2<i32>(_e167.x, _e167.y), i32(_e167.z), 0i);
            let _e175 = z;
            model = select(1f, 0.48f, (_e173.x < _e175));
            let _e178 = world;
            let _e179 = model;
            return (_e178 * _e179);
        } else {
            break;
        }
        continuing {
            let _e181 = c;
            c = (_e181 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e98 = (*rgb);
    let _e99 = shadowData_1;
    param = _e99.xyz;
    let _e102 = shadowData_1[3u];
    param_1 = _e102;
    let _e103 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e104 = param_2;
    ignoredCascade = _e104;
    return (_e98 * _e103);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_6_ {
        let _e97 = (*rgb_1);
        param_3 = _e97;
        let _e98 = frag_tex_coord0_1;
        param_4 = _e98;
        let _e99 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e99;
    }
    if override_type_6_1 {
        let _e100 = (*rgb_1);
        param_5 = _e100;
        let _e101 = frag_tex_coord1_1;
        param_6 = _e101;
        let _e102 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e102;
    }
    let _e103 = (*rgb_1);
    return _e103;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e95 = (*rgb_2);
    let _e98 = unnamed.worldLightParams[0u];
    boosted = (_e95 * _e98);
    let _e101 = boosted[0u];
    let _e103 = boosted[1u];
    let _e105 = boosted[2u];
    peak = max(_e101, max(_e103, _e105));
    let _e108 = peak;
    if (_e108 > 1f) {
        let _e110 = peak;
        let _e111 = boosted;
        boosted = (_e111 / vec3(_e110));
    }
    let _e114 = boosted;
    return _e114;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e96 = (*c_1);
    (*c_1) = max(_e96, vec3<f32>(0f, 0f, 0f));
    let _e98 = (*c_1);
    cutoff = (_e98 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e100 = (*c_1);
    lo = (_e100 / vec3(12.92f));
    let _e103 = (*c_1);
    hi = pow(((_e103 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e108 = hi;
    let _e109 = lo;
    let _e110 = cutoff;
    return mix(_e108, _e109, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e110));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e108 = (*role);
    let _e110 = (*role);
    let _e115 = unnamed.packed_indices[(_e108 / 4u)][(_e110 % 4u)];
    let _e120 = (*uv);
    let _e121 = textureSample(wired_bindless_images[(_e105 & 4095u)], wired_bindless_samplers[((_e115 >> bitcast<u32>(12i)) & 255u)], _e120);
    c_2 = _e121;
    let _e122 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e122))) == 0i) {
        let _e127 = c_2;
        param_7 = _e127.xyz;
        let _e129 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e129.x;
        c_2[1u] = _e129.y;
        c_2[2u] = _e129.z;
    }
    let _e136 = (*slot);
    if (lightmap_slot == (_e136 + 1i)) {
        let _e139 = c_2;
        param_8 = _e139.xyz;
        let _e141 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e141.x;
        c_2[1u] = _e141.y;
        c_2[2u] = _e141.z;
    }
    let _e148 = c_2;
    return _e148;
}

fn main_1() {
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var param_11: i32;
    var sampledColor1_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var frag_color: vec4<f32>;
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

    let _e117 = unnamed.packed_indices[0i][3u];
    let _e123 = unnamed.packed_indices[0i][3u];
    let _e128 = fog_tex_coord_1;
    let _e129 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e123 >> bitcast<u32>(12i)) & 255u)], _e128);
    fog = _e129;
    param_9 = 0u;
    let _e130 = frag_tex_coord0_1;
    param_10 = _e130;
    param_11 = 0i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor0_ = _e131;
    param_12 = 1u;
    let _e132 = frag_tex_coord1_1;
    param_13 = _e132;
    param_14 = 1i;
    let _e133 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor1_ = _e133;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e138 = sampledColor0_;
    let _e139 = frag_color;
    color0_ = (_e138 * _e139);
    if override_type_6_2 {
        let _e141 = sampledColor1_;
        color1_ = _e141;
        let _e142 = color0_;
        let _e144 = color1_;
        let _e146 = (_e142.xyz + _e144.xyz);
        let _e148 = color0_[3u];
        let _e150 = color1_[3u];
        base = vec4<f32>(_e146.x, _e146.y, _e146.z, (_e148 * _e150));
    } else {
        if override_type_6_3 {
            let _e156 = sampledColor1_;
            let _e157 = frag_color;
            color1_1 = (_e156 * _e157);
            let _e159 = color0_;
            let _e161 = color1_1;
            let _e163 = (_e159.xyz + _e161.xyz);
            let _e165 = color0_[3u];
            let _e167 = color1_1[3u];
            base = vec4<f32>(_e163.x, _e163.y, _e163.z, (_e165 * _e167));
        } else {
            let _e173 = sampledColor1_;
            let _e174 = frag_color;
            color1_2 = (_e173 * _e174);
            let _e176 = color0_;
            let _e178 = color1_2;
            let _e180 = (_e176.xyz * _e178.xyz);
            base[0u] = _e180.x;
            base[1u] = _e180.y;
            base[2u] = _e180.z;
            let _e188 = color0_[3u];
            let _e190 = color1_2[3u];
            base[3u] = (_e188 * _e190);
        }
    }
    let _e193 = base;
    param_15 = _e193.xyz;
    let _e195 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e195.x;
    base[1u] = _e195.y;
    base[2u] = _e195.z;
    if override_type_6_4 {
        let _e204 = unnamed.worldLightParams[1u];
        wetness = clamp(_e204, 0f, 1f);
        let _e208 = unnamed.worldLightParams[2u];
        frost = clamp(_e208, 0f, 1f);
        let _e210 = base;
        luminance = dot(_e210.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e213 = wetness;
        let _e215 = base;
        let _e217 = (_e215.xyz * mix(1f, 0.82f, _e213));
        base[0u] = _e217.x;
        base[1u] = _e217.y;
        base[2u] = _e217.z;
        let _e224 = base;
        let _e226 = luminance;
        let _e228 = luminance;
        let _e230 = luminance;
        let _e232 = frost;
        let _e235 = mix(_e224.xyz, vec3<f32>((_e226 * 0.88f), (_e228 * 0.94f), _e230), vec3((_e232 * 0.55f)));
        base[0u] = _e235.x;
        base[1u] = _e235.y;
        base[2u] = _e235.z;
    }
    let _e244 = unnamed.materialFactors[0u];
    if (_e244 >= 0f) {
        let _e247 = unnamed.materialBaseColor;
        let _e248 = base;
        base = (_e248 * _e247);
    }
    let _e250 = color0_;
    let _e253 = unnamed.emissionRadiance;
    let _e256 = base;
    let _e258 = (_e256.xyz + (_e250.xyz * _e253.xyz));
    base[0u] = _e258.x;
    base[1u] = _e258.y;
    base[2u] = _e258.z;
    let _e265 = wired_advanced_fog_enabled_u0028_();
    if _e265 {
        let _e266 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e266;
        if override_type_6_5 {
            let _e267 = fogAmount;
            let _e269 = base;
            let _e271 = (_e269.xyz * (1f - _e267));
            base[0u] = _e271.x;
            base[1u] = _e271.y;
            base[2u] = _e271.z;
        } else {
            if override_type_6_6 {
                let _e278 = fogAmount;
                let _e280 = base;
                base = (_e280 * (1f - _e278));
            } else {
                if override_type_6_7 {
                    let _e282 = fogAmount;
                    let _e285 = base[3u];
                    base[3u] = (_e285 * (1f - _e282));
                } else {
                    let _e288 = base;
                    let _e291 = unnamed.advancedFogColorDensity;
                    let _e293 = fogAmount;
                    let _e295 = mix(_e288.xyz, _e291.xyz, vec3(_e293));
                    base[0u] = _e295.x;
                    base[1u] = _e295.y;
                    base[2u] = _e295.z;
                }
            }
        }
    } else {
        if override_type_6_8 {
            let _e302 = base;
            let _e305 = fog[3u];
            let _e307 = (_e302.xyz * (1f - _e305));
            base[0u] = _e307.x;
            base[1u] = _e307.y;
            base[2u] = _e307.z;
        } else {
            if override_type_6_9 {
                let _e314 = base;
                let _e316 = fog[3u];
                base = (_e314 * (1f - _e316));
            } else {
                if override_type_6_10 {
                    let _e320 = base[3u];
                    let _e322 = fog[3u];
                    base[3u] = (_e320 * (1f - _e322));
                } else {
                    let _e326 = base;
                    let _e327 = fog;
                    let _e329 = unnamed.fogColor;
                    let _e332 = fog[3u];
                    base = mix(_e326, (_e327 * _e329), vec4(_e332));
                }
            }
        }
    }
    if override_type_6_11 {
        let _e336 = base[3u];
        if (_e336 == 0f) {
            discard;
        }
    } else {
        if override_type_6_12 {
            let _e338 = base;
            let _e340 = base;
            if (dot(_e338.xyz, _e340.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e344 = base;
    out_color = _e344;
    param_16 = 1f;
    let _e345 = base;
    param_17 = _e345;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_16), (&param_17));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
