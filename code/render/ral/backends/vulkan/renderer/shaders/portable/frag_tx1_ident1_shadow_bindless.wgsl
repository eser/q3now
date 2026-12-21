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
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e80 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e80 + 0.5f));
    let _e85 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e87 = fogType;
    let _e90 = fogType;
    return (((_e85 > 0.5f) && (_e87 >= 1i)) && (_e90 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e80 = wired_advanced_fog_enabled_u0028_();
    if !(_e80) {
        return 0f;
    }
    let _e83 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e83, 0.000001f));
    let _e88 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e88 + 0.5f));
    let _e91 = fogType_1;
    if (_e91 == 1i) {
        let _e95 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e95 <= 0f) {
            return 0f;
        }
        let _e97 = viewDepth;
        let _e100 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e97 / _e100), 0f, 1f);
    }
    let _e105 = unnamed.advancedFogColorDensity[3u];
    let _e107 = viewDepth;
    opticalDepth = (max(_e105, 0f) * _e107);
    let _e109 = fogType_1;
    if (_e109 == 2i) {
        let _e111 = opticalDepth;
        return clamp((1f - exp(-(_e111))), 0f, 1f);
    }
    let _e116 = opticalDepth;
    let _e117 = opticalDepth;
    return clamp((1f - exp(-((_e116 * _e117)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e84 = (*receiver);
    let _e85 = (*bias);
    z = (_e84 - _e85);
    let _e87 = (*worldDepth);
    let _e88 = z;
    world = select(1f, 0.88f, (_e87 < _e88));
    let _e91 = (*modelDepth);
    let _e92 = z;
    let _e93 = (_e91 >= _e92);
    phi_319_ = _e93;
    if !(_e93) {
        let _e95 = (*worldDepth);
        let _e96 = (*modelDepth);
        let _e98 = (*worldDepth);
        let _e99 = z;
        phi_319_ = ((_e95 > _e96) && (_e98 < _e99));
    }
    let _e103 = phi_319_;
    if _e103 {
        let _e104 = world;
        return _e104;
    }
    let _e105 = (*receiver);
    let _e106 = (*modelDepth);
    gap = ((_e105 - _e106) * 8192f);
    let _e109 = world;
    let _e110 = gap;
    return (_e109 * (0.48f + (0.52f * smoothstep(80f, 112f, _e110))));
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
        let _e89 = c;
        if (_e89 < 3i) {
            let _e91 = c;
            let _e94 = unnamed.cascadeMVP[_e91];
            let _e95 = (*worldPos);
            p = (_e94 * vec4<f32>(_e95.x, _e95.y, _e95.z, 1f)).xyz;
            let _e103 = p[0u];
            let _e106 = p[1u];
            let _e109 = (max(abs(_e103), abs(_e106)) >= 0.99f);
            phi_378_ = _e109;
            if !(_e109) {
                let _e112 = p[2u];
                phi_378_ = (_e112 <= 0f);
            }
            let _e115 = phi_378_;
            phi_385_ = _e115;
            if !(_e115) {
                let _e118 = p[2u];
                phi_385_ = (_e118 >= 1f);
            }
            let _e121 = phi_385_;
            if _e121 {
                continue;
            }
            let _e122 = c;
            (*outCascade) = _e122;
            let _e123 = p;
            let _e128 = vec2<i32>(((_e123.xy * 128f) + vec2(128f)));
            let _e129 = c;
            xy = vec3<i32>(_e128.x, _e128.y, _e129);
            let _e133 = xy;
            let _e139 = textureLoad(shadowMap, vec2<i32>(_e133.x, _e133.y), i32(_e133.z), 0i);
            world_1 = _e139.x;
            let _e141 = xy;
            let _e142 = (_e141 + vec3<i32>(256i, 0i, 0i));
            let _e148 = textureLoad(shadowMap, vec2<i32>(_e142.x, _e142.y), i32(_e142.z), 0i);
            model = _e148.x;
            let _e150 = c;
            let _e151 = c;
            let _e157 = world_1;
            param = _e157;
            let _e158 = model;
            param_1 = _e158;
            let _e160 = p[2u];
            param_2 = _e160;
            param_3 = ((1.5f + (f32((_e150 * _e151)) * 2f)) / 8192f);
            let _e161 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e161;
        } else {
            break;
        }
        continuing {
            let _e162 = c;
            c = (_e162 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e83 = (*rgb);
    let _e84 = shadowData_1;
    param_4 = _e84.xyz;
    let _e87 = shadowData_1[3u];
    param_5 = _e87;
    let _e88 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e89 = param_6;
    ignoredCascade = _e89;
    return (_e83 * _e88);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_3_ {
        let _e82 = (*rgb_1);
        param_7 = _e82;
        let _e83 = frag_tex_coord0_1;
        param_8 = _e83;
        let _e84 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e84;
    }
    if override_type_3_1 {
        let _e85 = (*rgb_1);
        param_9 = _e85;
        let _e86 = frag_tex_coord1_1;
        param_10 = _e86;
        let _e87 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e87;
    }
    let _e88 = (*rgb_1);
    return _e88;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e80 = (*rgb_2);
    let _e83 = unnamed.worldLightParams[0u];
    boosted = (_e80 * _e83);
    let _e86 = boosted[0u];
    let _e88 = boosted[1u];
    let _e90 = boosted[2u];
    peak = max(_e86, max(_e88, _e90));
    let _e93 = peak;
    if (_e93 > 1f) {
        let _e95 = peak;
        let _e96 = boosted;
        boosted = (_e96 / vec3(_e95));
    }
    let _e99 = boosted;
    return _e99;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e81 = (*c_1);
    (*c_1) = max(_e81, vec3<f32>(0f, 0f, 0f));
    let _e83 = (*c_1);
    cutoff = (_e83 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e85 = (*c_1);
    lo = (_e85 / vec3(12.92f));
    let _e88 = (*c_1);
    hi = pow(((_e88 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e93 = hi;
    let _e94 = lo;
    let _e95 = cutoff;
    return mix(_e93, _e94, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e95));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

    let _e83 = (*role);
    let _e85 = (*role);
    let _e90 = unnamed.packed_indices[(_e83 / 4u)][(_e85 % 4u)];
    let _e93 = (*role);
    let _e95 = (*role);
    let _e100 = unnamed.packed_indices[(_e93 / 4u)][(_e95 % 4u)];
    let _e105 = (*uv);
    let _e106 = textureSample(wired_bindless_images[(_e90 & 4095u)], wired_bindless_samplers[((_e100 >> bitcast<u32>(12i)) & 255u)], _e105);
    c_2 = _e106;
    let _e107 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e107))) == 0i) {
        let _e112 = c_2;
        param_11 = _e112.xyz;
        let _e114 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e114.x;
        c_2[1u] = _e114.y;
        c_2[2u] = _e114.z;
    }
    let _e121 = (*slot);
    if (lightmap_slot == (_e121 + 1i)) {
        let _e124 = c_2;
        param_12 = _e124.xyz;
        let _e126 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e126.x;
        c_2[1u] = _e126.y;
        c_2[2u] = _e126.z;
    }
    let _e133 = c_2;
    return _e133;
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
    let _e95 = frag_tex_coord0_1;
    param_14 = _e95;
    param_15 = 0i;
    let _e96 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e96;
    param_16 = 1u;
    let _e97 = frag_tex_coord1_1;
    param_17 = _e97;
    param_18 = 1i;
    let _e98 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor1_ = _e98;
    let _e99 = sampledColor0_;
    color0_ = _e99;
    if override_type_3_2 {
        let _e100 = sampledColor1_;
        color1_ = _e100;
        let _e101 = color0_;
        let _e103 = color1_;
        let _e105 = (_e101.xyz + _e103.xyz);
        let _e107 = color0_[3u];
        let _e109 = color1_[3u];
        base = vec4<f32>(_e105.x, _e105.y, _e105.z, (_e107 * _e109));
    } else {
        if override_type_3_3 {
            let _e115 = sampledColor1_;
            color1_1 = _e115;
            let _e116 = color0_;
            let _e118 = color1_1;
            let _e120 = (_e116.xyz + _e118.xyz);
            let _e122 = color0_[3u];
            let _e124 = color1_1[3u];
            base = vec4<f32>(_e120.x, _e120.y, _e120.z, (_e122 * _e124));
        } else {
            let _e130 = sampledColor1_;
            color1_2 = _e130;
            let _e131 = color0_;
            let _e133 = color1_2;
            let _e135 = (_e131.xyz * _e133.xyz);
            base[0u] = _e135.x;
            base[1u] = _e135.y;
            base[2u] = _e135.z;
            let _e143 = color0_[3u];
            let _e145 = color1_2[3u];
            base[3u] = (_e143 * _e145);
        }
    }
    let _e148 = base;
    param_19 = _e148.xyz;
    let _e150 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_19));
    base[0u] = _e150.x;
    base[1u] = _e150.y;
    base[2u] = _e150.z;
    if override_type_3_4 {
        let _e159 = unnamed.worldLightParams[1u];
        wetness = clamp(_e159, 0f, 1f);
        let _e163 = unnamed.worldLightParams[2u];
        frost = clamp(_e163, 0f, 1f);
        let _e165 = base;
        luminance = dot(_e165.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e168 = wetness;
        let _e170 = base;
        let _e172 = (_e170.xyz * mix(1f, 0.82f, _e168));
        base[0u] = _e172.x;
        base[1u] = _e172.y;
        base[2u] = _e172.z;
        let _e179 = base;
        let _e181 = luminance;
        let _e183 = luminance;
        let _e185 = luminance;
        let _e187 = frost;
        let _e190 = mix(_e179.xyz, vec3<f32>((_e181 * 0.88f), (_e183 * 0.94f), _e185), vec3((_e187 * 0.55f)));
        base[0u] = _e190.x;
        base[1u] = _e190.y;
        base[2u] = _e190.z;
    }
    let _e199 = unnamed.materialFactors[0u];
    if (_e199 >= 0f) {
        let _e202 = unnamed.materialBaseColor;
        let _e203 = base;
        base = (_e203 * _e202);
    }
    let _e205 = color0_;
    let _e208 = unnamed.emissionRadiance;
    let _e211 = base;
    let _e213 = (_e211.xyz + (_e205.xyz * _e208.xyz));
    base[0u] = _e213.x;
    base[1u] = _e213.y;
    base[2u] = _e213.z;
    let _e220 = wired_advanced_fog_enabled_u0028_();
    if _e220 {
        let _e221 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e221;
        let _e222 = base;
        let _e225 = unnamed.advancedFogColorDensity;
        let _e227 = fogAmount;
        let _e229 = mix(_e222.xyz, _e225.xyz, vec3(_e227));
        base[0u] = _e229.x;
        base[1u] = _e229.y;
        base[2u] = _e229.z;
    }
    if override_type_3_5 {
        let _e237 = base[3u];
        if (_e237 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e239 = base;
            let _e241 = base;
            if (dot(_e239.xyz, _e241.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e245 = base;
    out_color = _e245;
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
