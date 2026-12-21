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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e82 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e82 + 0.5f));
    let _e87 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e89 = fogType;
    let _e92 = fogType;
    return (((_e87 > 0.5f) && (_e89 >= 1i)) && (_e92 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e82 = wired_advanced_fog_enabled_u0028_();
    if !(_e82) {
        return 0f;
    }
    let _e85 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e85, 0.000001f));
    let _e90 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e90 + 0.5f));
    let _e93 = fogType_1;
    if (_e93 == 1i) {
        let _e97 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e97 <= 0f) {
            return 0f;
        }
        let _e99 = viewDepth;
        let _e102 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e99 / _e102), 0f, 1f);
    }
    let _e107 = unnamed.advancedFogColorDensity[3u];
    let _e109 = viewDepth;
    opticalDepth = (max(_e107, 0f) * _e109);
    let _e111 = fogType_1;
    if (_e111 == 2i) {
        let _e113 = opticalDepth;
        return clamp((1f - exp(-(_e113))), 0f, 1f);
    }
    let _e118 = opticalDepth;
    let _e119 = opticalDepth;
    return clamp((1f - exp(-((_e118 * _e119)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e86 = (*receiver);
    let _e87 = (*bias);
    z = (_e86 - _e87);
    let _e89 = (*worldDepth);
    let _e90 = z;
    world = select(1f, 0.88f, (_e89 < _e90));
    let _e93 = (*modelDepth);
    let _e94 = z;
    let _e95 = (_e93 >= _e94);
    phi_319_ = _e95;
    if !(_e95) {
        let _e97 = (*worldDepth);
        let _e98 = (*modelDepth);
        let _e100 = (*worldDepth);
        let _e101 = z;
        phi_319_ = ((_e97 > _e98) && (_e100 < _e101));
    }
    let _e105 = phi_319_;
    if _e105 {
        let _e106 = world;
        return _e106;
    }
    let _e107 = (*receiver);
    let _e108 = (*modelDepth);
    gap = ((_e107 - _e108) * 8192f);
    let _e111 = world;
    let _e112 = gap;
    return (_e111 * (0.48f + (0.52f * smoothstep(80f, 112f, _e112))));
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
        let _e91 = c;
        if (_e91 < 3i) {
            let _e93 = c;
            let _e96 = unnamed.cascadeMVP[_e93];
            let _e97 = (*worldPos);
            p = (_e96 * vec4<f32>(_e97.x, _e97.y, _e97.z, 1f)).xyz;
            let _e105 = p[0u];
            let _e108 = p[1u];
            let _e111 = (max(abs(_e105), abs(_e108)) >= 0.99f);
            phi_378_ = _e111;
            if !(_e111) {
                let _e114 = p[2u];
                phi_378_ = (_e114 <= 0f);
            }
            let _e117 = phi_378_;
            phi_385_ = _e117;
            if !(_e117) {
                let _e120 = p[2u];
                phi_385_ = (_e120 >= 1f);
            }
            let _e123 = phi_385_;
            if _e123 {
                continue;
            }
            let _e124 = c;
            (*outCascade) = _e124;
            let _e125 = p;
            let _e130 = vec2<i32>(((_e125.xy * 128f) + vec2(128f)));
            let _e131 = c;
            xy = vec3<i32>(_e130.x, _e130.y, _e131);
            let _e135 = xy;
            let _e141 = textureLoad(shadowMap, vec2<i32>(_e135.x, _e135.y), i32(_e135.z), 0i);
            world_1 = _e141.x;
            let _e143 = xy;
            let _e144 = (_e143 + vec3<i32>(256i, 0i, 0i));
            let _e150 = textureLoad(shadowMap, vec2<i32>(_e144.x, _e144.y), i32(_e144.z), 0i);
            model = _e150.x;
            let _e152 = c;
            let _e153 = c;
            let _e159 = world_1;
            param = _e159;
            let _e160 = model;
            param_1 = _e160;
            let _e162 = p[2u];
            param_2 = _e162;
            param_3 = ((1.5f + (f32((_e152 * _e153)) * 2f)) / 8192f);
            let _e163 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e163;
        } else {
            break;
        }
        continuing {
            let _e164 = c;
            c = (_e164 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e85 = (*rgb);
    let _e86 = shadowData_1;
    param_4 = _e86.xyz;
    let _e89 = shadowData_1[3u];
    param_5 = _e89;
    let _e90 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e91 = param_6;
    ignoredCascade = _e91;
    return (_e85 * _e90);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_3_ {
        let _e84 = (*rgb_1);
        param_7 = _e84;
        let _e85 = frag_tex_coord0_1;
        param_8 = _e85;
        let _e86 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e86;
    }
    if override_type_3_1 {
        let _e87 = (*rgb_1);
        param_9 = _e87;
        let _e88 = frag_tex_coord1_1;
        param_10 = _e88;
        let _e89 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e89;
    }
    let _e90 = (*rgb_1);
    return _e90;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e82 = (*rgb_2);
    let _e85 = unnamed.worldLightParams[0u];
    boosted = (_e82 * _e85);
    let _e88 = boosted[0u];
    let _e90 = boosted[1u];
    let _e92 = boosted[2u];
    peak = max(_e88, max(_e90, _e92));
    let _e95 = peak;
    if (_e95 > 1f) {
        let _e97 = peak;
        let _e98 = boosted;
        boosted = (_e98 / vec3(_e97));
    }
    let _e101 = boosted;
    return _e101;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e83 = (*c_1);
    (*c_1) = max(_e83, vec3<f32>(0f, 0f, 0f));
    let _e85 = (*c_1);
    cutoff = (_e85 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e87 = (*c_1);
    lo = (_e87 / vec3(12.92f));
    let _e90 = (*c_1);
    hi = pow(((_e90 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e95 = hi;
    let _e96 = lo;
    let _e97 = cutoff;
    return mix(_e95, _e96, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e97));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

    let _e85 = (*role);
    let _e87 = (*role);
    let _e92 = unnamed.packed_indices[(_e85 / 4u)][(_e87 % 4u)];
    let _e95 = (*role);
    let _e97 = (*role);
    let _e102 = unnamed.packed_indices[(_e95 / 4u)][(_e97 % 4u)];
    let _e107 = (*uv);
    let _e108 = textureSample(wired_bindless_images[(_e92 & 4095u)], wired_bindless_samplers[((_e102 >> bitcast<u32>(12i)) & 255u)], _e107);
    c_2 = _e108;
    let _e109 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e109))) == 0i) {
        let _e114 = c_2;
        param_11 = _e114.xyz;
        let _e116 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e116.x;
        c_2[1u] = _e116.y;
        c_2[2u] = _e116.z;
    }
    let _e123 = (*slot);
    if (lightmap_slot == (_e123 + 1i)) {
        let _e126 = c_2;
        param_12 = _e126.xyz;
        let _e128 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e128.x;
        c_2[1u] = _e128.y;
        c_2[2u] = _e128.z;
    }
    let _e135 = c_2;
    return _e135;
}

fn main_1() {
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

    param_13 = 0u;
    let _e98 = frag_tex_coord0_1;
    param_14 = _e98;
    param_15 = 0i;
    let _e99 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e99;
    param_16 = 1u;
    let _e100 = frag_tex_coord1_1;
    param_17 = _e100;
    param_18 = 1i;
    let _e101 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e101;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e106 = sampledColor0_;
    let _e107 = frag_color;
    color0_ = (_e106 * _e107);
    if override_type_3_2 {
        let _e109 = sampledColor1_;
        color1_ = _e109;
        let _e110 = color0_;
        let _e112 = color1_;
        let _e114 = (_e110.xyz + _e112.xyz);
        let _e116 = color0_[3u];
        let _e118 = color1_[3u];
        base = vec4<f32>(_e114.x, _e114.y, _e114.z, (_e116 * _e118));
    } else {
        if override_type_3_3 {
            let _e124 = sampledColor1_;
            let _e125 = frag_color;
            color1_1 = (_e124 * _e125);
            let _e127 = color0_;
            let _e129 = color1_1;
            let _e131 = (_e127.xyz + _e129.xyz);
            let _e133 = color0_[3u];
            let _e135 = color1_1[3u];
            base = vec4<f32>(_e131.x, _e131.y, _e131.z, (_e133 * _e135));
        } else {
            let _e141 = sampledColor1_;
            let _e142 = frag_color;
            color1_2 = (_e141 * _e142);
            let _e144 = color0_;
            let _e146 = color1_2;
            let _e148 = (_e144.xyz * _e146.xyz);
            base[0u] = _e148.x;
            base[1u] = _e148.y;
            base[2u] = _e148.z;
            let _e156 = color0_[3u];
            let _e158 = color1_2[3u];
            base[3u] = (_e156 * _e158);
        }
    }
    let _e161 = base;
    param_19 = _e161.xyz;
    let _e163 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e163.x;
    base[1u] = _e163.y;
    base[2u] = _e163.z;
    if override_type_3_4 {
        let _e172 = unnamed.worldLightParams[1u];
        wetness = clamp(_e172, 0f, 1f);
        let _e176 = unnamed.worldLightParams[2u];
        frost = clamp(_e176, 0f, 1f);
        let _e178 = base;
        luminance = dot(_e178.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e181 = wetness;
        let _e183 = base;
        let _e185 = (_e183.xyz * mix(1f, 0.82f, _e181));
        base[0u] = _e185.x;
        base[1u] = _e185.y;
        base[2u] = _e185.z;
        let _e192 = base;
        let _e194 = luminance;
        let _e196 = luminance;
        let _e198 = luminance;
        let _e200 = frost;
        let _e203 = mix(_e192.xyz, vec3<f32>((_e194 * 0.88f), (_e196 * 0.94f), _e198), vec3((_e200 * 0.55f)));
        base[0u] = _e203.x;
        base[1u] = _e203.y;
        base[2u] = _e203.z;
    }
    let _e212 = unnamed.materialFactors[0u];
    if (_e212 >= 0f) {
        let _e215 = unnamed.materialBaseColor;
        let _e216 = base;
        base = (_e216 * _e215);
    }
    let _e218 = color0_;
    let _e221 = unnamed.emissionRadiance;
    let _e224 = base;
    let _e226 = (_e224.xyz + (_e218.xyz * _e221.xyz));
    base[0u] = _e226.x;
    base[1u] = _e226.y;
    base[2u] = _e226.z;
    let _e233 = wired_advanced_fog_enabled_u0028_();
    if _e233 {
        let _e234 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e234;
        let _e235 = base;
        let _e238 = unnamed.advancedFogColorDensity;
        let _e240 = fogAmount;
        let _e242 = mix(_e235.xyz, _e238.xyz, vec3(_e240));
        base[0u] = _e242.x;
        base[1u] = _e242.y;
        base[2u] = _e242.z;
    }
    if override_type_3_5 {
        let _e250 = base[3u];
        if (_e250 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e252 = base;
            let _e254 = base;
            if (dot(_e252.xyz, _e254.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e258 = base;
    out_color = _e258;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e9 = out_color;
    return _e9;
}
