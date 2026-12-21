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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e84 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e84 + 0.5f));
    let _e89 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e91 = fogType;
    let _e94 = fogType;
    return (((_e89 > 0.5f) && (_e91 >= 1i)) && (_e94 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e84 = wired_advanced_fog_enabled_u0028_();
    if !(_e84) {
        return 0f;
    }
    let _e87 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e87, 0.000001f));
    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e92 + 0.5f));
    let _e95 = fogType_1;
    if (_e95 == 1i) {
        let _e99 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e99 <= 0f) {
            return 0f;
        }
        let _e101 = viewDepth;
        let _e104 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e101 / _e104), 0f, 1f);
    }
    let _e109 = unnamed.advancedFogColorDensity[3u];
    let _e111 = viewDepth;
    opticalDepth = (max(_e109, 0f) * _e111);
    let _e113 = fogType_1;
    if (_e113 == 2i) {
        let _e115 = opticalDepth;
        return clamp((1f - exp(-(_e115))), 0f, 1f);
    }
    let _e120 = opticalDepth;
    let _e121 = opticalDepth;
    return clamp((1f - exp(-((_e120 * _e121)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e88 = (*receiver);
    let _e89 = (*bias);
    z = (_e88 - _e89);
    let _e91 = (*worldDepth);
    let _e92 = z;
    world = select(1f, 0.88f, (_e91 < _e92));
    let _e95 = (*modelDepth);
    let _e96 = z;
    let _e97 = (_e95 >= _e96);
    phi_319_ = _e97;
    if !(_e97) {
        let _e99 = (*worldDepth);
        let _e100 = (*modelDepth);
        let _e102 = (*worldDepth);
        let _e103 = z;
        phi_319_ = ((_e99 > _e100) && (_e102 < _e103));
    }
    let _e107 = phi_319_;
    if _e107 {
        let _e108 = world;
        return _e108;
    }
    let _e109 = (*receiver);
    let _e110 = (*modelDepth);
    gap = ((_e109 - _e110) * 8192f);
    let _e113 = world;
    let _e114 = gap;
    return (_e113 * (0.48f + (0.52f * smoothstep(80f, 112f, _e114))));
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
        let _e93 = c;
        if (_e93 < 3i) {
            let _e95 = c;
            let _e98 = unnamed.cascadeMVP[_e95];
            let _e99 = (*worldPos);
            p = (_e98 * vec4<f32>(_e99.x, _e99.y, _e99.z, 1f)).xyz;
            let _e107 = p[0u];
            let _e110 = p[1u];
            let _e113 = (max(abs(_e107), abs(_e110)) >= 0.99f);
            phi_378_ = _e113;
            if !(_e113) {
                let _e116 = p[2u];
                phi_378_ = (_e116 <= 0f);
            }
            let _e119 = phi_378_;
            phi_385_ = _e119;
            if !(_e119) {
                let _e122 = p[2u];
                phi_385_ = (_e122 >= 1f);
            }
            let _e125 = phi_385_;
            if _e125 {
                continue;
            }
            let _e126 = c;
            (*outCascade) = _e126;
            let _e127 = p;
            let _e132 = vec2<i32>(((_e127.xy * 128f) + vec2(128f)));
            let _e133 = c;
            xy = vec3<i32>(_e132.x, _e132.y, _e133);
            let _e137 = xy;
            let _e143 = textureLoad(shadowMap, vec2<i32>(_e137.x, _e137.y), i32(_e137.z), 0i);
            world_1 = _e143.x;
            let _e145 = xy;
            let _e146 = (_e145 + vec3<i32>(256i, 0i, 0i));
            let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
            model = _e152.x;
            let _e154 = c;
            let _e155 = c;
            let _e161 = world_1;
            param = _e161;
            let _e162 = model;
            param_1 = _e162;
            let _e164 = p[2u];
            param_2 = _e164;
            param_3 = ((1.5f + (f32((_e154 * _e155)) * 2f)) / 8192f);
            let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e165;
        } else {
            break;
        }
        continuing {
            let _e166 = c;
            c = (_e166 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e87 = (*rgb);
    let _e88 = shadowData_1;
    param_4 = _e88.xyz;
    let _e91 = shadowData_1[3u];
    param_5 = _e91;
    let _e92 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e93 = param_6;
    ignoredCascade = _e93;
    return (_e87 * _e92);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_3_ {
        let _e84 = (*rgb_1);
        param_7 = _e84;
        let _e85 = frag_tex_coord0_1;
        param_8 = _e85;
        let _e86 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e86;
    }
    let _e87 = (*rgb_1);
    return _e87;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e84 = (*rgb_2);
    let _e87 = unnamed.worldLightParams[0u];
    boosted = (_e84 * _e87);
    let _e90 = boosted[0u];
    let _e92 = boosted[1u];
    let _e94 = boosted[2u];
    peak = max(_e90, max(_e92, _e94));
    let _e97 = peak;
    if (_e97 > 1f) {
        let _e99 = peak;
        let _e100 = boosted;
        boosted = (_e100 / vec3(_e99));
    }
    let _e103 = boosted;
    return _e103;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e85 = (*c_1);
    (*c_1) = max(_e85, vec3<f32>(0f, 0f, 0f));
    let _e87 = (*c_1);
    cutoff = (_e87 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e89 = (*c_1);
    lo = (_e89 / vec3(12.92f));
    let _e92 = (*c_1);
    hi = pow(((_e92 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e97 = hi;
    let _e98 = lo;
    let _e99 = cutoff;
    return mix(_e97, _e98, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e99));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e87 = (*role);
    let _e89 = (*role);
    let _e94 = unnamed.packed_indices[(_e87 / 4u)][(_e89 % 4u)];
    let _e97 = (*role);
    let _e99 = (*role);
    let _e104 = unnamed.packed_indices[(_e97 / 4u)][(_e99 % 4u)];
    let _e109 = (*uv);
    let _e110 = textureSample(wired_bindless_images[(_e94 & 4095u)], wired_bindless_samplers[((_e104 >> bitcast<u32>(12i)) & 255u)], _e109);
    c_2 = _e110;
    let _e111 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e111))) == 0i) {
        let _e116 = c_2;
        param_9 = _e116.xyz;
        let _e118 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e118.x;
        c_2[1u] = _e118.y;
        c_2[2u] = _e118.z;
    }
    let _e125 = (*slot);
    if (lightmap_slot == (_e125 + 1i)) {
        let _e128 = c_2;
        param_10 = _e128.xyz;
        let _e130 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e130.x;
        c_2[1u] = _e130.y;
        c_2[2u] = _e130.z;
    }
    let _e137 = c_2;
    return _e137;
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

    let _e96 = unnamed.packed_indices[0i][3u];
    let _e102 = unnamed.packed_indices[0i][3u];
    let _e107 = fog_tex_coord_1;
    let _e108 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e102 >> bitcast<u32>(12i)) & 255u)], _e107);
    fog = _e108;
    param_11 = 0u;
    let _e109 = frag_tex_coord0_1;
    param_12 = _e109;
    param_13 = 0i;
    let _e110 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e110;
    let _e111 = sampledColor0_;
    color0_ = _e111;
    let _e112 = color0_;
    base = _e112;
    let _e113 = color0_;
    base = _e113;
    let _e114 = base;
    param_14 = _e114.xyz;
    let _e116 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_14));
    base[0u] = _e116.x;
    base[1u] = _e116.y;
    base[2u] = _e116.z;
    if override_type_3_1 {
        let _e125 = unnamed.worldLightParams[1u];
        wetness = clamp(_e125, 0f, 1f);
        let _e129 = unnamed.worldLightParams[2u];
        frost = clamp(_e129, 0f, 1f);
        let _e131 = base;
        luminance = dot(_e131.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e134 = wetness;
        let _e136 = base;
        let _e138 = (_e136.xyz * mix(1f, 0.82f, _e134));
        base[0u] = _e138.x;
        base[1u] = _e138.y;
        base[2u] = _e138.z;
        let _e145 = base;
        let _e147 = luminance;
        let _e149 = luminance;
        let _e151 = luminance;
        let _e153 = frost;
        let _e156 = mix(_e145.xyz, vec3<f32>((_e147 * 0.88f), (_e149 * 0.94f), _e151), vec3((_e153 * 0.55f)));
        base[0u] = _e156.x;
        base[1u] = _e156.y;
        base[2u] = _e156.z;
    }
    let _e165 = unnamed.materialFactors[0u];
    if (_e165 >= 0f) {
        let _e168 = unnamed.materialBaseColor;
        let _e169 = base;
        base = (_e169 * _e168);
    }
    let _e171 = color0_;
    let _e174 = unnamed.emissionRadiance;
    let _e177 = base;
    let _e179 = (_e177.xyz + (_e171.xyz * _e174.xyz));
    base[0u] = _e179.x;
    base[1u] = _e179.y;
    base[2u] = _e179.z;
    let _e186 = wired_advanced_fog_enabled_u0028_();
    if _e186 {
        let _e187 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e187;
        if override_type_3_2 {
            let _e188 = fogAmount;
            let _e190 = base;
            let _e192 = (_e190.xyz * (1f - _e188));
            base[0u] = _e192.x;
            base[1u] = _e192.y;
            base[2u] = _e192.z;
        } else {
            if override_type_3_3 {
                let _e199 = fogAmount;
                let _e201 = base;
                base = (_e201 * (1f - _e199));
            } else {
                if override_type_3_4 {
                    let _e203 = fogAmount;
                    let _e206 = base[3u];
                    base[3u] = (_e206 * (1f - _e203));
                } else {
                    let _e209 = base;
                    let _e212 = unnamed.advancedFogColorDensity;
                    let _e214 = fogAmount;
                    let _e216 = mix(_e209.xyz, _e212.xyz, vec3(_e214));
                    base[0u] = _e216.x;
                    base[1u] = _e216.y;
                    base[2u] = _e216.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e223 = base;
            let _e226 = fog[3u];
            let _e228 = (_e223.xyz * (1f - _e226));
            base[0u] = _e228.x;
            base[1u] = _e228.y;
            base[2u] = _e228.z;
        } else {
            if override_type_3_6 {
                let _e235 = base;
                let _e237 = fog[3u];
                base = (_e235 * (1f - _e237));
            } else {
                if override_type_3_7 {
                    let _e241 = base[3u];
                    let _e243 = fog[3u];
                    base[3u] = (_e241 * (1f - _e243));
                } else {
                    let _e247 = base;
                    let _e248 = fog;
                    let _e250 = unnamed.fogColor;
                    let _e253 = fog[3u];
                    base = mix(_e247, (_e248 * _e250), vec4(_e253));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e257 = base[3u];
        if (_e257 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e259 = base;
            let _e261 = base;
            if (dot(_e259.xyz, _e261.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e265 = base;
    out_color = _e265;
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
