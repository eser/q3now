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
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_2: bool = (acff == 1i);
override override_type_3_3: bool = (acff == 2i);
override override_type_3_4: bool = (acff == 3i);
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_8: bool = (discard_mode == 1i);
override override_type_3_9: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e85 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e85 + 0.5f));
    let _e90 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e92 = fogType;
    let _e95 = fogType;
    return (((_e90 > 0.5f) && (_e92 >= 1i)) && (_e95 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e85 = wired_advanced_fog_enabled_u0028_();
    if !(_e85) {
        return 0f;
    }
    let _e88 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e88, 0.000001f));
    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e93 + 0.5f));
    let _e96 = fogType_1;
    if (_e96 == 1i) {
        let _e100 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e100 <= 0f) {
            return 0f;
        }
        let _e102 = viewDepth;
        let _e105 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e102 / _e105), 0f, 1f);
    }
    let _e110 = unnamed.advancedFogColorDensity[3u];
    let _e112 = viewDepth;
    opticalDepth = (max(_e110, 0f) * _e112);
    let _e114 = fogType_1;
    if (_e114 == 2i) {
        let _e116 = opticalDepth;
        return clamp((1f - exp(-(_e116))), 0f, 1f);
    }
    let _e121 = opticalDepth;
    let _e122 = opticalDepth;
    return clamp((1f - exp(-((_e121 * _e122)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e89 = (*receiver);
    let _e90 = (*bias);
    z = (_e89 - _e90);
    let _e92 = (*worldDepth);
    let _e93 = z;
    world = select(1f, 0.88f, (_e92 < _e93));
    let _e96 = (*modelDepth);
    let _e97 = z;
    let _e98 = (_e96 >= _e97);
    phi_319_ = _e98;
    if !(_e98) {
        let _e100 = (*worldDepth);
        let _e101 = (*modelDepth);
        let _e103 = (*worldDepth);
        let _e104 = z;
        phi_319_ = ((_e100 > _e101) && (_e103 < _e104));
    }
    let _e108 = phi_319_;
    if _e108 {
        let _e109 = world;
        return _e109;
    }
    let _e110 = (*receiver);
    let _e111 = (*modelDepth);
    gap = ((_e110 - _e111) * 8192f);
    let _e114 = world;
    let _e115 = gap;
    return (_e114 * (0.48f + (0.52f * smoothstep(80f, 112f, _e115))));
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
        let _e94 = c;
        if (_e94 < 3i) {
            let _e96 = c;
            let _e99 = unnamed.cascadeMVP[_e96];
            let _e100 = (*worldPos);
            p = (_e99 * vec4<f32>(_e100.x, _e100.y, _e100.z, 1f)).xyz;
            let _e108 = p[0u];
            let _e111 = p[1u];
            let _e114 = (max(abs(_e108), abs(_e111)) >= 0.99f);
            phi_378_ = _e114;
            if !(_e114) {
                let _e117 = p[2u];
                phi_378_ = (_e117 <= 0f);
            }
            let _e120 = phi_378_;
            phi_385_ = _e120;
            if !(_e120) {
                let _e123 = p[2u];
                phi_385_ = (_e123 >= 1f);
            }
            let _e126 = phi_385_;
            if _e126 {
                continue;
            }
            let _e127 = c;
            (*outCascade) = _e127;
            let _e128 = p;
            let _e133 = vec2<i32>(((_e128.xy * 128f) + vec2(128f)));
            let _e134 = c;
            xy = vec3<i32>(_e133.x, _e133.y, _e134);
            let _e138 = xy;
            let _e144 = textureLoad(shadowMap, vec2<i32>(_e138.x, _e138.y), i32(_e138.z), 0i);
            world_1 = _e144.x;
            let _e146 = xy;
            let _e147 = (_e146 + vec3<i32>(256i, 0i, 0i));
            let _e153 = textureLoad(shadowMap, vec2<i32>(_e147.x, _e147.y), i32(_e147.z), 0i);
            model = _e153.x;
            let _e155 = c;
            let _e156 = c;
            let _e162 = world_1;
            param = _e162;
            let _e163 = model;
            param_1 = _e163;
            let _e165 = p[2u];
            param_2 = _e165;
            param_3 = ((1.5f + (f32((_e155 * _e156)) * 2f)) / 8192f);
            let _e166 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e166;
        } else {
            break;
        }
        continuing {
            let _e167 = c;
            c = (_e167 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e88 = (*rgb);
    let _e89 = shadowData_1;
    param_4 = _e89.xyz;
    let _e92 = shadowData_1[3u];
    param_5 = _e92;
    let _e93 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e94 = param_6;
    ignoredCascade = _e94;
    return (_e88 * _e93);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_3_ {
        let _e85 = (*rgb_1);
        param_7 = _e85;
        let _e86 = frag_tex_coord0_1;
        param_8 = _e86;
        let _e87 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e87;
    }
    let _e88 = (*rgb_1);
    return _e88;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e85 = (*rgb_2);
    let _e88 = unnamed.worldLightParams[0u];
    boosted = (_e85 * _e88);
    let _e91 = boosted[0u];
    let _e93 = boosted[1u];
    let _e95 = boosted[2u];
    peak = max(_e91, max(_e93, _e95));
    let _e98 = peak;
    if (_e98 > 1f) {
        let _e100 = peak;
        let _e101 = boosted;
        boosted = (_e101 / vec3(_e100));
    }
    let _e104 = boosted;
    return _e104;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e86 = (*c_1);
    (*c_1) = max(_e86, vec3<f32>(0f, 0f, 0f));
    let _e88 = (*c_1);
    cutoff = (_e88 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e90 = (*c_1);
    lo = (_e90 / vec3(12.92f));
    let _e93 = (*c_1);
    hi = pow(((_e93 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e98 = hi;
    let _e99 = lo;
    let _e100 = cutoff;
    return mix(_e98, _e99, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e100));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e88 = (*role);
    let _e90 = (*role);
    let _e95 = unnamed.packed_indices[(_e88 / 4u)][(_e90 % 4u)];
    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e110 = (*uv);
    let _e111 = textureSample(wired_bindless_images[(_e95 & 4095u)], wired_bindless_samplers[((_e105 >> bitcast<u32>(12i)) & 255u)], _e110);
    c_2 = _e111;
    let _e112 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e112))) == 0i) {
        let _e117 = c_2;
        param_9 = _e117.xyz;
        let _e119 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e119.x;
        c_2[1u] = _e119.y;
        c_2[2u] = _e119.z;
    }
    let _e126 = (*slot);
    if (lightmap_slot == (_e126 + 1i)) {
        let _e129 = c_2;
        param_10 = _e129.xyz;
        let _e131 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e131.x;
        c_2[1u] = _e131.y;
        c_2[2u] = _e131.z;
    }
    let _e138 = c_2;
    return _e138;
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

    let _e99 = unnamed.packed_indices[0i][3u];
    let _e105 = unnamed.packed_indices[0i][3u];
    let _e110 = fog_tex_coord_1;
    let _e111 = textureSample(wired_bindless_images[(_e99 & 4095u)], wired_bindless_samplers[((_e105 >> bitcast<u32>(12i)) & 255u)], _e110);
    fog = _e111;
    let _e112 = frag_color0In_1;
    param_11 = _e112.xyz;
    let _e114 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e116 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e114.x, _e114.y, _e114.z, _e116);
    param_12 = 0u;
    let _e121 = frag_tex_coord0_1;
    param_13 = _e121;
    param_14 = 0i;
    let _e122 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e122;
    let _e123 = sampledColor0_;
    let _e124 = frag_color0_;
    color0_ = (_e123 * _e124);
    let _e126 = color0_;
    base = _e126;
    let _e127 = color0_;
    base = _e127;
    let _e128 = base;
    param_15 = _e128.xyz;
    let _e130 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e130.x;
    base[1u] = _e130.y;
    base[2u] = _e130.z;
    if override_type_3_1 {
        let _e139 = unnamed.worldLightParams[1u];
        wetness = clamp(_e139, 0f, 1f);
        let _e143 = unnamed.worldLightParams[2u];
        frost = clamp(_e143, 0f, 1f);
        let _e145 = base;
        luminance = dot(_e145.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e148 = wetness;
        let _e150 = base;
        let _e152 = (_e150.xyz * mix(1f, 0.82f, _e148));
        base[0u] = _e152.x;
        base[1u] = _e152.y;
        base[2u] = _e152.z;
        let _e159 = base;
        let _e161 = luminance;
        let _e163 = luminance;
        let _e165 = luminance;
        let _e167 = frost;
        let _e170 = mix(_e159.xyz, vec3<f32>((_e161 * 0.88f), (_e163 * 0.94f), _e165), vec3((_e167 * 0.55f)));
        base[0u] = _e170.x;
        base[1u] = _e170.y;
        base[2u] = _e170.z;
    }
    let _e179 = unnamed.materialFactors[0u];
    if (_e179 >= 0f) {
        let _e182 = unnamed.materialBaseColor;
        let _e183 = base;
        base = (_e183 * _e182);
    }
    let _e185 = color0_;
    let _e188 = unnamed.emissionRadiance;
    let _e191 = base;
    let _e193 = (_e191.xyz + (_e185.xyz * _e188.xyz));
    base[0u] = _e193.x;
    base[1u] = _e193.y;
    base[2u] = _e193.z;
    let _e200 = wired_advanced_fog_enabled_u0028_();
    if _e200 {
        let _e201 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e201;
        if override_type_3_2 {
            let _e202 = fogAmount;
            let _e204 = base;
            let _e206 = (_e204.xyz * (1f - _e202));
            base[0u] = _e206.x;
            base[1u] = _e206.y;
            base[2u] = _e206.z;
        } else {
            if override_type_3_3 {
                let _e213 = fogAmount;
                let _e215 = base;
                base = (_e215 * (1f - _e213));
            } else {
                if override_type_3_4 {
                    let _e217 = fogAmount;
                    let _e220 = base[3u];
                    base[3u] = (_e220 * (1f - _e217));
                } else {
                    let _e223 = base;
                    let _e226 = unnamed.advancedFogColorDensity;
                    let _e228 = fogAmount;
                    let _e230 = mix(_e223.xyz, _e226.xyz, vec3(_e228));
                    base[0u] = _e230.x;
                    base[1u] = _e230.y;
                    base[2u] = _e230.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e237 = base;
            let _e240 = fog[3u];
            let _e242 = (_e237.xyz * (1f - _e240));
            base[0u] = _e242.x;
            base[1u] = _e242.y;
            base[2u] = _e242.z;
        } else {
            if override_type_3_6 {
                let _e249 = base;
                let _e251 = fog[3u];
                base = (_e249 * (1f - _e251));
            } else {
                if override_type_3_7 {
                    let _e255 = base[3u];
                    let _e257 = fog[3u];
                    base[3u] = (_e255 * (1f - _e257));
                } else {
                    let _e261 = base;
                    let _e262 = fog;
                    let _e264 = unnamed.fogColor;
                    let _e267 = fog[3u];
                    base = mix(_e261, (_e262 * _e264), vec4(_e267));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e271 = base[3u];
        if (_e271 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e273 = base;
            let _e275 = base;
            if (dot(_e273.xyz, _e275.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e279 = base;
    out_color = _e279;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e11 = out_color;
    return _e11;
}
