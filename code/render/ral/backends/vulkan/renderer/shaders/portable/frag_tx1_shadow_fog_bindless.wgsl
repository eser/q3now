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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e87 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e87 + 0.5f));
    let _e92 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e94 = fogType;
    let _e97 = fogType;
    return (((_e92 > 0.5f) && (_e94 >= 1i)) && (_e97 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e87 = wired_advanced_fog_enabled_u0028_();
    if !(_e87) {
        return 0f;
    }
    let _e90 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e90, 0.000001f));
    let _e95 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e95 + 0.5f));
    let _e98 = fogType_1;
    if (_e98 == 1i) {
        let _e102 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e102 <= 0f) {
            return 0f;
        }
        let _e104 = viewDepth;
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e104 / _e107), 0f, 1f);
    }
    let _e112 = unnamed.advancedFogColorDensity[3u];
    let _e114 = viewDepth;
    opticalDepth = (max(_e112, 0f) * _e114);
    let _e116 = fogType_1;
    if (_e116 == 2i) {
        let _e118 = opticalDepth;
        return clamp((1f - exp(-(_e118))), 0f, 1f);
    }
    let _e123 = opticalDepth;
    let _e124 = opticalDepth;
    return clamp((1f - exp(-((_e123 * _e124)))), 0f, 1f);
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_325_: bool;
    var phi_332_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e93 = c;
        if (_e93 < 3i) {
            let _e95 = c;
            let _e98 = unnamed.cascadeMVP[_e95];
            let _e99 = (*worldPos);
            p = (_e98 * vec4<f32>(_e99.x, _e99.y, _e99.z, 1f)).xyz;
            let _e107 = p[0u];
            let _e110 = p[1u];
            let _e113 = (max(abs(_e107), abs(_e110)) >= 0.99f);
            phi_325_ = _e113;
            if !(_e113) {
                let _e116 = p[2u];
                phi_325_ = (_e116 <= 0f);
            }
            let _e119 = phi_325_;
            phi_332_ = _e119;
            if !(_e119) {
                let _e122 = p[2u];
                phi_332_ = (_e122 >= 1f);
            }
            let _e125 = phi_332_;
            if _e125 {
                continue;
            }
            let _e126 = c;
            (*outCascade) = _e126;
            let _e127 = p;
            let _e132 = vec2<i32>(((_e127.xy * 128f) + vec2(128f)));
            let _e133 = c;
            xy = vec3<i32>(_e132.x, _e132.y, _e133);
            let _e138 = p[2u];
            let _e139 = c;
            let _e140 = c;
            z = (_e138 - ((1.5f + (f32((_e139 * _e140)) * 2f)) / 8192f));
            let _e147 = xy;
            let _e153 = textureLoad(shadowMap, vec2<i32>(_e147.x, _e147.y), i32(_e147.z), 0i);
            let _e155 = z;
            world = select(1f, 0.88f, (_e153.x < _e155));
            let _e158 = xy;
            let _e159 = (_e158 + vec3<i32>(256i, 0i, 0i));
            let _e165 = textureLoad(shadowMap, vec2<i32>(_e159.x, _e159.y), i32(_e159.z), 0i);
            let _e167 = z;
            model = select(1f, 0.48f, (_e165.x < _e167));
            let _e170 = world;
            let _e171 = model;
            return (_e170 * _e171);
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
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e90 = (*rgb);
    let _e91 = shadowData_1;
    param = _e91.xyz;
    let _e94 = shadowData_1[3u];
    param_1 = _e94;
    let _e95 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e96 = param_2;
    ignoredCascade = _e96;
    return (_e90 * _e95);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_3_ {
        let _e89 = (*rgb_1);
        param_3 = _e89;
        let _e90 = frag_tex_coord0_1;
        param_4 = _e90;
        let _e91 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e91;
    }
    if override_type_3_1 {
        let _e92 = (*rgb_1);
        param_5 = _e92;
        let _e93 = frag_tex_coord1_1;
        param_6 = _e93;
        let _e94 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e94;
    }
    let _e95 = (*rgb_1);
    return _e95;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e87 = (*rgb_2);
    let _e90 = unnamed.worldLightParams[0u];
    boosted = (_e87 * _e90);
    let _e93 = boosted[0u];
    let _e95 = boosted[1u];
    let _e97 = boosted[2u];
    peak = max(_e93, max(_e95, _e97));
    let _e100 = peak;
    if (_e100 > 1f) {
        let _e102 = peak;
        let _e103 = boosted;
        boosted = (_e103 / vec3(_e102));
    }
    let _e106 = boosted;
    return _e106;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e88 = (*c_1);
    (*c_1) = max(_e88, vec3<f32>(0f, 0f, 0f));
    let _e90 = (*c_1);
    cutoff = (_e90 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e92 = (*c_1);
    lo = (_e92 / vec3(12.92f));
    let _e95 = (*c_1);
    hi = pow(((_e95 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e100 = hi;
    let _e101 = lo;
    let _e102 = cutoff;
    return mix(_e100, _e101, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e102));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

    let _e90 = (*role);
    let _e92 = (*role);
    let _e97 = unnamed.packed_indices[(_e90 / 4u)][(_e92 % 4u)];
    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e112 = (*uv);
    let _e113 = textureSample(wired_bindless_images[(_e97 & 4095u)], wired_bindless_samplers[((_e107 >> bitcast<u32>(12i)) & 255u)], _e112);
    c_2 = _e113;
    let _e114 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e114))) == 0i) {
        let _e119 = c_2;
        param_7 = _e119.xyz;
        let _e121 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e121.x;
        c_2[1u] = _e121.y;
        c_2[2u] = _e121.z;
    }
    let _e128 = (*slot);
    if (lightmap_slot == (_e128 + 1i)) {
        let _e131 = c_2;
        param_8 = _e131.xyz;
        let _e133 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e133.x;
        c_2[1u] = _e133.y;
        c_2[2u] = _e133.z;
    }
    let _e140 = c_2;
    return _e140;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_9: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_10: u32;
    var param_11: vec2<f32>;
    var param_12: i32;
    var sampledColor1_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_16: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e108 = unnamed.packed_indices[0i][3u];
    let _e114 = unnamed.packed_indices[0i][3u];
    let _e119 = fog_tex_coord_1;
    let _e120 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e114 >> bitcast<u32>(12i)) & 255u)], _e119);
    fog = _e120;
    let _e121 = frag_color0In_1;
    param_9 = _e121.xyz;
    let _e123 = sRGBToLinear_u0028_vf3_u003b((&param_9));
    let _e125 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e123.x, _e123.y, _e123.z, _e125);
    param_10 = 0u;
    let _e130 = frag_tex_coord0_1;
    param_11 = _e130;
    param_12 = 0i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e131;
    param_13 = 1u;
    let _e132 = frag_tex_coord1_1;
    param_14 = _e132;
    param_15 = 1i;
    let _e133 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e133;
    let _e134 = sampledColor0_;
    let _e135 = frag_color0_;
    color0_ = (_e134 * _e135);
    if override_type_3_2 {
        let _e137 = sampledColor1_;
        color1_ = _e137;
        let _e138 = color0_;
        let _e140 = color1_;
        let _e142 = (_e138.xyz + _e140.xyz);
        let _e144 = color0_[3u];
        let _e146 = color1_[3u];
        base = vec4<f32>(_e142.x, _e142.y, _e142.z, (_e144 * _e146));
    } else {
        if override_type_3_3 {
            let _e152 = sampledColor1_;
            let _e153 = frag_color0_;
            color1_1 = (_e152 * _e153);
            let _e155 = color0_;
            let _e157 = color1_1;
            let _e159 = (_e155.xyz + _e157.xyz);
            let _e161 = color0_[3u];
            let _e163 = color1_1[3u];
            base = vec4<f32>(_e159.x, _e159.y, _e159.z, (_e161 * _e163));
        } else {
            let _e169 = sampledColor1_;
            color1_2 = _e169;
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
    param_16 = _e187.xyz;
    let _e189 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_16));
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
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e13 = out_color;
    return _e13;
}
