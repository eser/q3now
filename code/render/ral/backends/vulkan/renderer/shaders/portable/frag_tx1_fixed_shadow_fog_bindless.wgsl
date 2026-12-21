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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_3_: bool = (lightmap_slot == 1i);
override override_type_3_1: bool = (lightmap_slot == 2i);
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
override override_type_3_8: bool = (acff == 1i);
override override_type_3_9: bool = (acff == 2i);
override override_type_3_10: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_11: bool = (discard_mode == 1i);
override override_type_3_12: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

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
    var phi_319_: bool;

    let _e95 = (*receiver);
    let _e96 = (*bias);
    z = (_e95 - _e96);
    let _e98 = (*worldDepth);
    let _e99 = z;
    world = select(1f, 0.88f, (_e98 < _e99));
    let _e102 = (*modelDepth);
    let _e103 = z;
    let _e104 = (_e102 >= _e103);
    phi_319_ = _e104;
    if !(_e104) {
        let _e106 = (*worldDepth);
        let _e107 = (*modelDepth);
        let _e109 = (*worldDepth);
        let _e110 = z;
        phi_319_ = ((_e106 > _e107) && (_e109 < _e110));
    }
    let _e114 = phi_319_;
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
    var phi_378_: bool;
    var phi_385_: bool;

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
            phi_378_ = _e120;
            if !(_e120) {
                let _e123 = p[2u];
                phi_378_ = (_e123 <= 0f);
            }
            let _e126 = phi_378_;
            phi_385_ = _e126;
            if !(_e126) {
                let _e129 = p[2u];
                phi_385_ = (_e129 >= 1f);
            }
            let _e132 = phi_385_;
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
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_3_ {
        let _e93 = (*rgb_1);
        param_7 = _e93;
        let _e94 = frag_tex_coord0_1;
        param_8 = _e94;
        let _e95 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e95;
    }
    if override_type_3_1 {
        let _e96 = (*rgb_1);
        param_9 = _e96;
        let _e97 = frag_tex_coord1_1;
        param_10 = _e97;
        let _e98 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e98;
    }
    let _e99 = (*rgb_1);
    return _e99;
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
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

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
        param_11 = _e123.xyz;
        let _e125 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e125.x;
        c_2[1u] = _e125.y;
        c_2[2u] = _e125.z;
    }
    let _e132 = (*slot);
    if (lightmap_slot == (_e132 + 1i)) {
        let _e135 = c_2;
        param_12 = _e135.xyz;
        let _e137 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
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
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var sampledColor1_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_19: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e111 = unnamed.packed_indices[0i][3u];
    let _e117 = unnamed.packed_indices[0i][3u];
    let _e122 = fog_tex_coord_1;
    let _e123 = textureSample(wired_bindless_images[(_e111 & 4095u)], wired_bindless_samplers[((_e117 >> bitcast<u32>(12i)) & 255u)], _e122);
    fog = _e123;
    param_13 = 0u;
    let _e124 = frag_tex_coord0_1;
    param_14 = _e124;
    param_15 = 0i;
    let _e125 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e125;
    param_16 = 1u;
    let _e126 = frag_tex_coord1_1;
    param_17 = _e126;
    param_18 = 1i;
    let _e127 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e127;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e132 = sampledColor0_;
    let _e133 = frag_color;
    color0_ = (_e132 * _e133);
    if override_type_3_2 {
        let _e135 = sampledColor1_;
        color1_ = _e135;
        let _e136 = color0_;
        let _e138 = color1_;
        let _e140 = (_e136.xyz + _e138.xyz);
        let _e142 = color0_[3u];
        let _e144 = color1_[3u];
        base = vec4<f32>(_e140.x, _e140.y, _e140.z, (_e142 * _e144));
    } else {
        if override_type_3_3 {
            let _e150 = sampledColor1_;
            let _e151 = frag_color;
            color1_1 = (_e150 * _e151);
            let _e153 = color0_;
            let _e155 = color1_1;
            let _e157 = (_e153.xyz + _e155.xyz);
            let _e159 = color0_[3u];
            let _e161 = color1_1[3u];
            base = vec4<f32>(_e157.x, _e157.y, _e157.z, (_e159 * _e161));
        } else {
            let _e167 = sampledColor1_;
            let _e168 = frag_color;
            color1_2 = (_e167 * _e168);
            let _e170 = color0_;
            let _e172 = color1_2;
            let _e174 = (_e170.xyz * _e172.xyz);
            base[0u] = _e174.x;
            base[1u] = _e174.y;
            base[2u] = _e174.z;
            let _e182 = color0_[3u];
            let _e184 = color1_2[3u];
            base[3u] = (_e182 * _e184);
        }
    }
    let _e187 = base;
    param_19 = _e187.xyz;
    let _e189 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e189.x;
    base[1u] = _e189.y;
    base[2u] = _e189.z;
    if override_type_3_4 {
        let _e198 = unnamed.worldLightParams[1u];
        wetness = clamp(_e198, 0f, 1f);
        let _e202 = unnamed.worldLightParams[2u];
        frost = clamp(_e202, 0f, 1f);
        let _e204 = base;
        luminance = dot(_e204.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e207 = wetness;
        let _e209 = base;
        let _e211 = (_e209.xyz * mix(1f, 0.82f, _e207));
        base[0u] = _e211.x;
        base[1u] = _e211.y;
        base[2u] = _e211.z;
        let _e218 = base;
        let _e220 = luminance;
        let _e222 = luminance;
        let _e224 = luminance;
        let _e226 = frost;
        let _e229 = mix(_e218.xyz, vec3<f32>((_e220 * 0.88f), (_e222 * 0.94f), _e224), vec3((_e226 * 0.55f)));
        base[0u] = _e229.x;
        base[1u] = _e229.y;
        base[2u] = _e229.z;
    }
    let _e238 = unnamed.materialFactors[0u];
    if (_e238 >= 0f) {
        let _e241 = unnamed.materialBaseColor;
        let _e242 = base;
        base = (_e242 * _e241);
    }
    let _e244 = color0_;
    let _e247 = unnamed.emissionRadiance;
    let _e250 = base;
    let _e252 = (_e250.xyz + (_e244.xyz * _e247.xyz));
    base[0u] = _e252.x;
    base[1u] = _e252.y;
    base[2u] = _e252.z;
    let _e259 = wired_advanced_fog_enabled_u0028_();
    if _e259 {
        let _e260 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e260;
        if override_type_3_5 {
            let _e261 = fogAmount;
            let _e263 = base;
            let _e265 = (_e263.xyz * (1f - _e261));
            base[0u] = _e265.x;
            base[1u] = _e265.y;
            base[2u] = _e265.z;
        } else {
            if override_type_3_6 {
                let _e272 = fogAmount;
                let _e274 = base;
                base = (_e274 * (1f - _e272));
            } else {
                if override_type_3_7 {
                    let _e276 = fogAmount;
                    let _e279 = base[3u];
                    base[3u] = (_e279 * (1f - _e276));
                } else {
                    let _e282 = base;
                    let _e285 = unnamed.advancedFogColorDensity;
                    let _e287 = fogAmount;
                    let _e289 = mix(_e282.xyz, _e285.xyz, vec3(_e287));
                    base[0u] = _e289.x;
                    base[1u] = _e289.y;
                    base[2u] = _e289.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e296 = base;
            let _e299 = fog[3u];
            let _e301 = (_e296.xyz * (1f - _e299));
            base[0u] = _e301.x;
            base[1u] = _e301.y;
            base[2u] = _e301.z;
        } else {
            if override_type_3_9 {
                let _e308 = base;
                let _e310 = fog[3u];
                base = (_e308 * (1f - _e310));
            } else {
                if override_type_3_10 {
                    let _e314 = base[3u];
                    let _e316 = fog[3u];
                    base[3u] = (_e314 * (1f - _e316));
                } else {
                    let _e320 = base;
                    let _e321 = fog;
                    let _e323 = unnamed.fogColor;
                    let _e326 = fog[3u];
                    base = mix(_e320, (_e321 * _e323), vec4(_e326));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e330 = base[3u];
        if (_e330 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e332 = base;
            let _e334 = base;
            if (dot(_e332.xyz, _e334.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e338 = base;
    out_color = _e338;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e11 = out_color;
    return _e11;
}
