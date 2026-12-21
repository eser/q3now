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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e86 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e86 + 0.5f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e93 = fogType;
    let _e96 = fogType;
    return (((_e91 > 0.5f) && (_e93 >= 1i)) && (_e96 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e86 = wired_advanced_fog_enabled_u0028_();
    if !(_e86) {
        return 0f;
    }
    let _e89 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e89, 0.000001f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e94 + 0.5f));
    let _e97 = fogType_1;
    if (_e97 == 1i) {
        let _e101 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e101 <= 0f) {
            return 0f;
        }
        let _e103 = viewDepth;
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e103 / _e106), 0f, 1f);
    }
    let _e111 = unnamed.advancedFogColorDensity[3u];
    let _e113 = viewDepth;
    opticalDepth = (max(_e111, 0f) * _e113);
    let _e115 = fogType_1;
    if (_e115 == 2i) {
        let _e117 = opticalDepth;
        return clamp((1f - exp(-(_e117))), 0f, 1f);
    }
    let _e122 = opticalDepth;
    let _e123 = opticalDepth;
    return clamp((1f - exp(-((_e122 * _e123)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e90 = (*receiver);
    let _e91 = (*bias);
    z = (_e90 - _e91);
    let _e93 = (*worldDepth);
    let _e94 = z;
    world = select(1f, 0.88f, (_e93 < _e94));
    let _e97 = (*modelDepth);
    let _e98 = z;
    let _e99 = (_e97 >= _e98);
    phi_319_ = _e99;
    if !(_e99) {
        let _e101 = (*worldDepth);
        let _e102 = (*modelDepth);
        let _e104 = (*worldDepth);
        let _e105 = z;
        phi_319_ = ((_e101 > _e102) && (_e104 < _e105));
    }
    let _e109 = phi_319_;
    if _e109 {
        let _e110 = world;
        return _e110;
    }
    let _e111 = (*receiver);
    let _e112 = (*modelDepth);
    gap = ((_e111 - _e112) * 8192f);
    let _e115 = world;
    let _e116 = gap;
    return (_e115 * (0.48f + (0.52f * smoothstep(80f, 112f, _e116))));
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
        let _e95 = c;
        if (_e95 < 3i) {
            let _e97 = c;
            let _e100 = unnamed.cascadeMVP[_e97];
            let _e101 = (*worldPos);
            p = (_e100 * vec4<f32>(_e101.x, _e101.y, _e101.z, 1f)).xyz;
            let _e109 = p[0u];
            let _e112 = p[1u];
            let _e115 = (max(abs(_e109), abs(_e112)) >= 0.99f);
            phi_378_ = _e115;
            if !(_e115) {
                let _e118 = p[2u];
                phi_378_ = (_e118 <= 0f);
            }
            let _e121 = phi_378_;
            phi_385_ = _e121;
            if !(_e121) {
                let _e124 = p[2u];
                phi_385_ = (_e124 >= 1f);
            }
            let _e127 = phi_385_;
            if _e127 {
                continue;
            }
            let _e128 = c;
            (*outCascade) = _e128;
            let _e129 = p;
            let _e134 = vec2<i32>(((_e129.xy * 128f) + vec2(128f)));
            let _e135 = c;
            xy = vec3<i32>(_e134.x, _e134.y, _e135);
            let _e139 = xy;
            let _e145 = textureLoad(shadowMap, vec2<i32>(_e139.x, _e139.y), i32(_e139.z), 0i);
            world_1 = _e145.x;
            let _e147 = xy;
            let _e148 = (_e147 + vec3<i32>(256i, 0i, 0i));
            let _e154 = textureLoad(shadowMap, vec2<i32>(_e148.x, _e148.y), i32(_e148.z), 0i);
            model = _e154.x;
            let _e156 = c;
            let _e157 = c;
            let _e163 = world_1;
            param = _e163;
            let _e164 = model;
            param_1 = _e164;
            let _e166 = p[2u];
            param_2 = _e166;
            param_3 = ((1.5f + (f32((_e156 * _e157)) * 2f)) / 8192f);
            let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e167;
        } else {
            break;
        }
        continuing {
            let _e168 = c;
            c = (_e168 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e89 = (*rgb);
    let _e90 = shadowData_1;
    param_4 = _e90.xyz;
    let _e93 = shadowData_1[3u];
    param_5 = _e93;
    let _e94 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e95 = param_6;
    ignoredCascade = _e95;
    return (_e89 * _e94);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_3_ {
        let _e86 = (*rgb_1);
        param_7 = _e86;
        let _e87 = frag_tex_coord0_1;
        param_8 = _e87;
        let _e88 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e88;
    }
    let _e89 = (*rgb_1);
    return _e89;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e86 = (*rgb_2);
    let _e89 = unnamed.worldLightParams[0u];
    boosted = (_e86 * _e89);
    let _e92 = boosted[0u];
    let _e94 = boosted[1u];
    let _e96 = boosted[2u];
    peak = max(_e92, max(_e94, _e96));
    let _e99 = peak;
    if (_e99 > 1f) {
        let _e101 = peak;
        let _e102 = boosted;
        boosted = (_e102 / vec3(_e101));
    }
    let _e105 = boosted;
    return _e105;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e87 = (*c_1);
    (*c_1) = max(_e87, vec3<f32>(0f, 0f, 0f));
    let _e89 = (*c_1);
    cutoff = (_e89 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e91 = (*c_1);
    lo = (_e91 / vec3(12.92f));
    let _e94 = (*c_1);
    hi = pow(((_e94 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e99 = hi;
    let _e100 = lo;
    let _e101 = cutoff;
    return mix(_e99, _e100, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e101));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e89 = (*role);
    let _e91 = (*role);
    let _e96 = unnamed.packed_indices[(_e89 / 4u)][(_e91 % 4u)];
    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e111 = (*uv);
    let _e112 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e106 >> bitcast<u32>(12i)) & 255u)], _e111);
    c_2 = _e112;
    let _e113 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e113))) == 0i) {
        let _e118 = c_2;
        param_9 = _e118.xyz;
        let _e120 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e120.x;
        c_2[1u] = _e120.y;
        c_2[2u] = _e120.z;
    }
    let _e127 = (*slot);
    if (lightmap_slot == (_e127 + 1i)) {
        let _e130 = c_2;
        param_10 = _e130.xyz;
        let _e132 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = c_2;
    return _e139;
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

    let _e99 = unnamed.packed_indices[0i][3u];
    let _e105 = unnamed.packed_indices[0i][3u];
    let _e110 = fog_tex_coord_1;
    let _e111 = textureSample(wired_bindless_images[(_e99 & 4095u)], wired_bindless_samplers[((_e105 >> bitcast<u32>(12i)) & 255u)], _e110);
    fog = _e111;
    param_11 = 0u;
    let _e112 = frag_tex_coord0_1;
    param_12 = _e112;
    param_13 = 0i;
    let _e113 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e113;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e118 = sampledColor0_;
    let _e119 = frag_color;
    color0_ = (_e118 * _e119);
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
    if override_type_3_1 {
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
        if override_type_3_2 {
            let _e197 = fogAmount;
            let _e199 = base;
            let _e201 = (_e199.xyz * (1f - _e197));
            base[0u] = _e201.x;
            base[1u] = _e201.y;
            base[2u] = _e201.z;
        } else {
            if override_type_3_3 {
                let _e208 = fogAmount;
                let _e210 = base;
                base = (_e210 * (1f - _e208));
            } else {
                if override_type_3_4 {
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
        if override_type_3_5 {
            let _e232 = base;
            let _e235 = fog[3u];
            let _e237 = (_e232.xyz * (1f - _e235));
            base[0u] = _e237.x;
            base[1u] = _e237.y;
            base[2u] = _e237.z;
        } else {
            if override_type_3_6 {
                let _e244 = base;
                let _e246 = fog[3u];
                base = (_e244 * (1f - _e246));
            } else {
                if override_type_3_7 {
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
    if override_type_3_8 {
        let _e266 = base[3u];
        if (_e266 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e268 = base;
            let _e270 = base;
            if (dot(_e268.xyz, _e270.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e274 = base;
    out_color = _e274;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e9 = out_color;
    return _e9;
}
