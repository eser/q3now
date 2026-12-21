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
@id(7) override discard_mode: i32 = 0i;
override override_type_3_5: bool = (discard_mode == 1i);
override override_type_3_6: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e81 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e81 + 0.5f));
    let _e86 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e88 = fogType;
    let _e91 = fogType;
    return (((_e86 > 0.5f) && (_e88 >= 1i)) && (_e91 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e81 = wired_advanced_fog_enabled_u0028_();
    if !(_e81) {
        return 0f;
    }
    let _e84 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e84, 0.000001f));
    let _e89 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e89 + 0.5f));
    let _e92 = fogType_1;
    if (_e92 == 1i) {
        let _e96 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e96 <= 0f) {
            return 0f;
        }
        let _e98 = viewDepth;
        let _e101 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e98 / _e101), 0f, 1f);
    }
    let _e106 = unnamed.advancedFogColorDensity[3u];
    let _e108 = viewDepth;
    opticalDepth = (max(_e106, 0f) * _e108);
    let _e110 = fogType_1;
    if (_e110 == 2i) {
        let _e112 = opticalDepth;
        return clamp((1f - exp(-(_e112))), 0f, 1f);
    }
    let _e117 = opticalDepth;
    let _e118 = opticalDepth;
    return clamp((1f - exp(-((_e117 * _e118)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e85 = (*receiver);
    let _e86 = (*bias);
    z = (_e85 - _e86);
    let _e88 = (*worldDepth);
    let _e89 = z;
    world = select(1f, 0.88f, (_e88 < _e89));
    let _e92 = (*modelDepth);
    let _e93 = z;
    let _e94 = (_e92 >= _e93);
    phi_319_ = _e94;
    if !(_e94) {
        let _e96 = (*worldDepth);
        let _e97 = (*modelDepth);
        let _e99 = (*worldDepth);
        let _e100 = z;
        phi_319_ = ((_e96 > _e97) && (_e99 < _e100));
    }
    let _e104 = phi_319_;
    if _e104 {
        let _e105 = world;
        return _e105;
    }
    let _e106 = (*receiver);
    let _e107 = (*modelDepth);
    gap = ((_e106 - _e107) * 8192f);
    let _e110 = world;
    let _e111 = gap;
    return (_e110 * (0.48f + (0.52f * smoothstep(80f, 112f, _e111))));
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
        let _e90 = c;
        if (_e90 < 3i) {
            let _e92 = c;
            let _e95 = unnamed.cascadeMVP[_e92];
            let _e96 = (*worldPos);
            p = (_e95 * vec4<f32>(_e96.x, _e96.y, _e96.z, 1f)).xyz;
            let _e104 = p[0u];
            let _e107 = p[1u];
            let _e110 = (max(abs(_e104), abs(_e107)) >= 0.99f);
            phi_378_ = _e110;
            if !(_e110) {
                let _e113 = p[2u];
                phi_378_ = (_e113 <= 0f);
            }
            let _e116 = phi_378_;
            phi_385_ = _e116;
            if !(_e116) {
                let _e119 = p[2u];
                phi_385_ = (_e119 >= 1f);
            }
            let _e122 = phi_385_;
            if _e122 {
                continue;
            }
            let _e123 = c;
            (*outCascade) = _e123;
            let _e124 = p;
            let _e129 = vec2<i32>(((_e124.xy * 128f) + vec2(128f)));
            let _e130 = c;
            xy = vec3<i32>(_e129.x, _e129.y, _e130);
            let _e134 = xy;
            let _e140 = textureLoad(shadowMap, vec2<i32>(_e134.x, _e134.y), i32(_e134.z), 0i);
            world_1 = _e140.x;
            let _e142 = xy;
            let _e143 = (_e142 + vec3<i32>(256i, 0i, 0i));
            let _e149 = textureLoad(shadowMap, vec2<i32>(_e143.x, _e143.y), i32(_e143.z), 0i);
            model = _e149.x;
            let _e151 = c;
            let _e152 = c;
            let _e158 = world_1;
            param = _e158;
            let _e159 = model;
            param_1 = _e159;
            let _e161 = p[2u];
            param_2 = _e161;
            param_3 = ((1.5f + (f32((_e151 * _e152)) * 2f)) / 8192f);
            let _e162 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e162;
        } else {
            break;
        }
        continuing {
            let _e163 = c;
            c = (_e163 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e84 = (*rgb);
    let _e85 = shadowData_1;
    param_4 = _e85.xyz;
    let _e88 = shadowData_1[3u];
    param_5 = _e88;
    let _e89 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e90 = param_6;
    ignoredCascade = _e90;
    return (_e84 * _e89);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_3_ {
        let _e83 = (*rgb_1);
        param_7 = _e83;
        let _e84 = frag_tex_coord0_1;
        param_8 = _e84;
        let _e85 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e85;
    }
    if override_type_3_1 {
        let _e86 = (*rgb_1);
        param_9 = _e86;
        let _e87 = frag_tex_coord1_1;
        param_10 = _e87;
        let _e88 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e88;
    }
    let _e89 = (*rgb_1);
    return _e89;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e81 = (*rgb_2);
    let _e84 = unnamed.worldLightParams[0u];
    boosted = (_e81 * _e84);
    let _e87 = boosted[0u];
    let _e89 = boosted[1u];
    let _e91 = boosted[2u];
    peak = max(_e87, max(_e89, _e91));
    let _e94 = peak;
    if (_e94 > 1f) {
        let _e96 = peak;
        let _e97 = boosted;
        boosted = (_e97 / vec3(_e96));
    }
    let _e100 = boosted;
    return _e100;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e82 = (*c_1);
    (*c_1) = max(_e82, vec3<f32>(0f, 0f, 0f));
    let _e84 = (*c_1);
    cutoff = (_e84 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e86 = (*c_1);
    lo = (_e86 / vec3(12.92f));
    let _e89 = (*c_1);
    hi = pow(((_e89 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e94 = hi;
    let _e95 = lo;
    let _e96 = cutoff;
    return mix(_e94, _e95, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e96));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

    let _e84 = (*role);
    let _e86 = (*role);
    let _e91 = unnamed.packed_indices[(_e84 / 4u)][(_e86 % 4u)];
    let _e94 = (*role);
    let _e96 = (*role);
    let _e101 = unnamed.packed_indices[(_e94 / 4u)][(_e96 % 4u)];
    let _e106 = (*uv);
    let _e107 = textureSample(wired_bindless_images[(_e91 & 4095u)], wired_bindless_samplers[((_e101 >> bitcast<u32>(12i)) & 255u)], _e106);
    c_2 = _e107;
    let _e108 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e108))) == 0i) {
        let _e113 = c_2;
        param_11 = _e113.xyz;
        let _e115 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e115.x;
        c_2[1u] = _e115.y;
        c_2[2u] = _e115.z;
    }
    let _e122 = (*slot);
    if (lightmap_slot == (_e122 + 1i)) {
        let _e125 = c_2;
        param_12 = _e125.xyz;
        let _e127 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e127.x;
        c_2[1u] = _e127.y;
        c_2[2u] = _e127.z;
    }
    let _e134 = c_2;
    return _e134;
}

fn main_1() {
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

    let _e98 = frag_color0In_1;
    param_13 = _e98.xyz;
    let _e100 = sRGBToLinear_u0028_vf3_u003b((&param_13));
    let _e102 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e100.x, _e100.y, _e100.z, _e102);
    param_14 = 0u;
    let _e107 = frag_tex_coord0_1;
    param_15 = _e107;
    param_16 = 0i;
    let _e108 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor0_ = _e108;
    param_17 = 1u;
    let _e109 = frag_tex_coord1_1;
    param_18 = _e109;
    param_19 = 1i;
    let _e110 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor1_ = _e110;
    let _e111 = sampledColor0_;
    let _e112 = frag_color0_;
    color0_ = (_e111 * _e112);
    if override_type_3_2 {
        let _e114 = sampledColor1_;
        color1_ = _e114;
        let _e115 = color0_;
        let _e117 = color1_;
        let _e119 = (_e115.xyz + _e117.xyz);
        let _e121 = color0_[3u];
        let _e123 = color1_[3u];
        base = vec4<f32>(_e119.x, _e119.y, _e119.z, (_e121 * _e123));
    } else {
        if override_type_3_3 {
            let _e129 = sampledColor1_;
            let _e130 = frag_color0_;
            color1_1 = (_e129 * _e130);
            let _e132 = color0_;
            let _e134 = color1_1;
            let _e136 = (_e132.xyz + _e134.xyz);
            let _e138 = color0_[3u];
            let _e140 = color1_1[3u];
            base = vec4<f32>(_e136.x, _e136.y, _e136.z, (_e138 * _e140));
        } else {
            let _e146 = sampledColor1_;
            color1_2 = _e146;
            let _e147 = color0_;
            let _e149 = color1_2;
            let _e151 = (_e147.xyz * _e149.xyz);
            base[0u] = _e151.x;
            base[1u] = _e151.y;
            base[2u] = _e151.z;
            let _e159 = color0_[3u];
            let _e161 = color1_2[3u];
            base[3u] = (_e159 * _e161);
        }
    }
    let _e164 = base;
    param_20 = _e164.xyz;
    let _e166 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_20));
    base[0u] = _e166.x;
    base[1u] = _e166.y;
    base[2u] = _e166.z;
    if override_type_3_4 {
        let _e175 = unnamed.worldLightParams[1u];
        wetness = clamp(_e175, 0f, 1f);
        let _e179 = unnamed.worldLightParams[2u];
        frost = clamp(_e179, 0f, 1f);
        let _e181 = base;
        luminance = dot(_e181.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e184 = wetness;
        let _e186 = base;
        let _e188 = (_e186.xyz * mix(1f, 0.82f, _e184));
        base[0u] = _e188.x;
        base[1u] = _e188.y;
        base[2u] = _e188.z;
        let _e195 = base;
        let _e197 = luminance;
        let _e199 = luminance;
        let _e201 = luminance;
        let _e203 = frost;
        let _e206 = mix(_e195.xyz, vec3<f32>((_e197 * 0.88f), (_e199 * 0.94f), _e201), vec3((_e203 * 0.55f)));
        base[0u] = _e206.x;
        base[1u] = _e206.y;
        base[2u] = _e206.z;
    }
    let _e215 = unnamed.materialFactors[0u];
    if (_e215 >= 0f) {
        let _e218 = unnamed.materialBaseColor;
        let _e219 = base;
        base = (_e219 * _e218);
    }
    let _e221 = color0_;
    let _e224 = unnamed.emissionRadiance;
    let _e227 = base;
    let _e229 = (_e227.xyz + (_e221.xyz * _e224.xyz));
    base[0u] = _e229.x;
    base[1u] = _e229.y;
    base[2u] = _e229.z;
    let _e236 = wired_advanced_fog_enabled_u0028_();
    if _e236 {
        let _e237 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e237;
        let _e238 = base;
        let _e241 = unnamed.advancedFogColorDensity;
        let _e243 = fogAmount;
        let _e245 = mix(_e238.xyz, _e241.xyz, vec3(_e243));
        base[0u] = _e245.x;
        base[1u] = _e245.y;
        base[2u] = _e245.z;
    }
    if override_type_3_5 {
        let _e253 = base[3u];
        if (_e253 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e255 = base;
            let _e257 = base;
            if (dot(_e255.xyz, _e257.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e261 = base;
    out_color = _e261;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e11 = out_color;
    return _e11;
}
