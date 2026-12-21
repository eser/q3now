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

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e94 = (*receiver);
    let _e95 = (*bias);
    z = (_e94 - _e95);
    let _e97 = (*worldDepth);
    let _e98 = z;
    world = select(1f, 0.88f, (_e97 < _e98));
    let _e101 = (*modelDepth);
    let _e102 = z;
    let _e103 = (_e101 >= _e102);
    phi_319_ = _e103;
    if !(_e103) {
        let _e105 = (*worldDepth);
        let _e106 = (*modelDepth);
        let _e108 = (*worldDepth);
        let _e109 = z;
        phi_319_ = ((_e105 > _e106) && (_e108 < _e109));
    }
    let _e113 = phi_319_;
    if _e113 {
        let _e114 = world;
        return _e114;
    }
    let _e115 = (*receiver);
    let _e116 = (*modelDepth);
    gap = ((_e115 - _e116) * 8192f);
    let _e119 = world;
    let _e120 = gap;
    return (_e119 * (0.48f + (0.52f * smoothstep(80f, 112f, _e120))));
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
        let _e99 = c;
        if (_e99 < 3i) {
            let _e101 = c;
            let _e104 = unnamed.cascadeMVP[_e101];
            let _e105 = (*worldPos);
            p = (_e104 * vec4<f32>(_e105.x, _e105.y, _e105.z, 1f)).xyz;
            let _e113 = p[0u];
            let _e116 = p[1u];
            let _e119 = (max(abs(_e113), abs(_e116)) >= 0.99f);
            phi_378_ = _e119;
            if !(_e119) {
                let _e122 = p[2u];
                phi_378_ = (_e122 <= 0f);
            }
            let _e125 = phi_378_;
            phi_385_ = _e125;
            if !(_e125) {
                let _e128 = p[2u];
                phi_385_ = (_e128 >= 1f);
            }
            let _e131 = phi_385_;
            if _e131 {
                continue;
            }
            let _e132 = c;
            (*outCascade) = _e132;
            let _e133 = p;
            let _e138 = vec2<i32>(((_e133.xy * 128f) + vec2(128f)));
            let _e139 = c;
            xy = vec3<i32>(_e138.x, _e138.y, _e139);
            let _e143 = xy;
            let _e149 = textureLoad(shadowMap, vec2<i32>(_e143.x, _e143.y), i32(_e143.z), 0i);
            world_1 = _e149.x;
            let _e151 = xy;
            let _e152 = (_e151 + vec3<i32>(256i, 0i, 0i));
            let _e158 = textureLoad(shadowMap, vec2<i32>(_e152.x, _e152.y), i32(_e152.z), 0i);
            model = _e158.x;
            let _e160 = c;
            let _e161 = c;
            let _e167 = world_1;
            param = _e167;
            let _e168 = model;
            param_1 = _e168;
            let _e170 = p[2u];
            param_2 = _e170;
            param_3 = ((1.5f + (f32((_e160 * _e161)) * 2f)) / 8192f);
            let _e171 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e171;
        } else {
            break;
        }
        continuing {
            let _e172 = c;
            c = (_e172 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e93 = (*rgb);
    let _e94 = shadowData_1;
    param_4 = _e94.xyz;
    let _e97 = shadowData_1[3u];
    param_5 = _e97;
    let _e98 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e99 = param_6;
    ignoredCascade = _e99;
    return (_e93 * _e98);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_3_ {
        let _e92 = (*rgb_1);
        param_7 = _e92;
        let _e93 = frag_tex_coord0_1;
        param_8 = _e93;
        let _e94 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e94;
    }
    if override_type_3_1 {
        let _e95 = (*rgb_1);
        param_9 = _e95;
        let _e96 = frag_tex_coord1_1;
        param_10 = _e96;
        let _e97 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e97;
    }
    let _e98 = (*rgb_1);
    return _e98;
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
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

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
        param_11 = _e122.xyz;
        let _e124 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e124.x;
        c_2[1u] = _e124.y;
        c_2[2u] = _e124.z;
    }
    let _e131 = (*slot);
    if (lightmap_slot == (_e131 + 1i)) {
        let _e134 = c_2;
        param_12 = _e134.xyz;
        let _e136 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e136.x;
        c_2[1u] = _e136.y;
        c_2[2u] = _e136.z;
    }
    let _e143 = c_2;
    return _e143;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_13: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var sampledColor1_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_20: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e111 = unnamed.packed_indices[0i][3u];
    let _e117 = unnamed.packed_indices[0i][3u];
    let _e122 = fog_tex_coord_1;
    let _e123 = textureSample(wired_bindless_images[(_e111 & 4095u)], wired_bindless_samplers[((_e117 >> bitcast<u32>(12i)) & 255u)], _e122);
    fog = _e123;
    let _e124 = frag_color0In_1;
    param_13 = _e124.xyz;
    let _e126 = sRGBToLinear_u0028_vf3_u003b((&param_13));
    let _e128 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e126.x, _e126.y, _e126.z, _e128);
    param_14 = 0u;
    let _e133 = frag_tex_coord0_1;
    param_15 = _e133;
    param_16 = 0i;
    let _e134 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor0_ = _e134;
    param_17 = 1u;
    let _e135 = frag_tex_coord1_1;
    param_18 = _e135;
    param_19 = 1i;
    let _e136 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor1_ = _e136;
    let _e137 = sampledColor0_;
    let _e138 = frag_color0_;
    color0_ = (_e137 * _e138);
    if override_type_3_2 {
        let _e140 = sampledColor1_;
        color1_ = _e140;
        let _e141 = color0_;
        let _e143 = color1_;
        let _e145 = (_e141.xyz + _e143.xyz);
        let _e147 = color0_[3u];
        let _e149 = color1_[3u];
        base = vec4<f32>(_e145.x, _e145.y, _e145.z, (_e147 * _e149));
    } else {
        if override_type_3_3 {
            let _e155 = sampledColor1_;
            let _e156 = frag_color0_;
            color1_1 = (_e155 * _e156);
            let _e158 = color0_;
            let _e160 = color1_1;
            let _e162 = (_e158.xyz + _e160.xyz);
            let _e164 = color0_[3u];
            let _e166 = color1_1[3u];
            base = vec4<f32>(_e162.x, _e162.y, _e162.z, (_e164 * _e166));
        } else {
            let _e172 = sampledColor1_;
            color1_2 = _e172;
            let _e173 = color0_;
            let _e175 = color1_2;
            let _e177 = (_e173.xyz * _e175.xyz);
            base[0u] = _e177.x;
            base[1u] = _e177.y;
            base[2u] = _e177.z;
            let _e185 = color0_[3u];
            let _e187 = color1_2[3u];
            base[3u] = (_e185 * _e187);
        }
    }
    let _e190 = base;
    param_20 = _e190.xyz;
    let _e192 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_20));
    base[0u] = _e192.x;
    base[1u] = _e192.y;
    base[2u] = _e192.z;
    if override_type_3_4 {
        let _e201 = unnamed.worldLightParams[1u];
        wetness = clamp(_e201, 0f, 1f);
        let _e205 = unnamed.worldLightParams[2u];
        frost = clamp(_e205, 0f, 1f);
        let _e207 = base;
        luminance = dot(_e207.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e210 = wetness;
        let _e212 = base;
        let _e214 = (_e212.xyz * mix(1f, 0.82f, _e210));
        base[0u] = _e214.x;
        base[1u] = _e214.y;
        base[2u] = _e214.z;
        let _e221 = base;
        let _e223 = luminance;
        let _e225 = luminance;
        let _e227 = luminance;
        let _e229 = frost;
        let _e232 = mix(_e221.xyz, vec3<f32>((_e223 * 0.88f), (_e225 * 0.94f), _e227), vec3((_e229 * 0.55f)));
        base[0u] = _e232.x;
        base[1u] = _e232.y;
        base[2u] = _e232.z;
    }
    let _e241 = unnamed.materialFactors[0u];
    if (_e241 >= 0f) {
        let _e244 = unnamed.materialBaseColor;
        let _e245 = base;
        base = (_e245 * _e244);
    }
    let _e247 = color0_;
    let _e250 = unnamed.emissionRadiance;
    let _e253 = base;
    let _e255 = (_e253.xyz + (_e247.xyz * _e250.xyz));
    base[0u] = _e255.x;
    base[1u] = _e255.y;
    base[2u] = _e255.z;
    let _e262 = wired_advanced_fog_enabled_u0028_();
    if _e262 {
        let _e263 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e263;
        if override_type_3_5 {
            let _e264 = fogAmount;
            let _e266 = base;
            let _e268 = (_e266.xyz * (1f - _e264));
            base[0u] = _e268.x;
            base[1u] = _e268.y;
            base[2u] = _e268.z;
        } else {
            if override_type_3_6 {
                let _e275 = fogAmount;
                let _e277 = base;
                base = (_e277 * (1f - _e275));
            } else {
                if override_type_3_7 {
                    let _e279 = fogAmount;
                    let _e282 = base[3u];
                    base[3u] = (_e282 * (1f - _e279));
                } else {
                    let _e285 = base;
                    let _e288 = unnamed.advancedFogColorDensity;
                    let _e290 = fogAmount;
                    let _e292 = mix(_e285.xyz, _e288.xyz, vec3(_e290));
                    base[0u] = _e292.x;
                    base[1u] = _e292.y;
                    base[2u] = _e292.z;
                }
            }
        }
    } else {
        if override_type_3_8 {
            let _e299 = base;
            let _e302 = fog[3u];
            let _e304 = (_e299.xyz * (1f - _e302));
            base[0u] = _e304.x;
            base[1u] = _e304.y;
            base[2u] = _e304.z;
        } else {
            if override_type_3_9 {
                let _e311 = base;
                let _e313 = fog[3u];
                base = (_e311 * (1f - _e313));
            } else {
                if override_type_3_10 {
                    let _e317 = base[3u];
                    let _e319 = fog[3u];
                    base[3u] = (_e317 * (1f - _e319));
                } else {
                    let _e323 = base;
                    let _e324 = fog;
                    let _e326 = unnamed.fogColor;
                    let _e329 = fog[3u];
                    base = mix(_e323, (_e324 * _e326), vec4(_e329));
                }
            }
        }
    }
    if override_type_3_11 {
        let _e333 = base[3u];
        if (_e333 == 0f) {
            discard;
        }
    } else {
        if override_type_3_12 {
            let _e335 = base;
            let _e337 = base;
            if (dot(_e335.xyz, _e337.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e341 = base;
    out_color = _e341;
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
