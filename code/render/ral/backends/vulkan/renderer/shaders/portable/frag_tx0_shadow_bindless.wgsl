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
@id(7) override discard_mode: i32 = 0i;
override override_type_3_2: bool = (discard_mode == 1i);
override override_type_3_3: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e76 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e76 + 0.5f));
    let _e81 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e83 = fogType;
    let _e86 = fogType;
    return (((_e81 > 0.5f) && (_e83 >= 1i)) && (_e86 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e76 = wired_advanced_fog_enabled_u0028_();
    if !(_e76) {
        return 0f;
    }
    let _e79 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e79, 0.000001f));
    let _e84 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e84 + 0.5f));
    let _e87 = fogType_1;
    if (_e87 == 1i) {
        let _e91 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e91 <= 0f) {
            return 0f;
        }
        let _e93 = viewDepth;
        let _e96 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e93 / _e96), 0f, 1f);
    }
    let _e101 = unnamed.advancedFogColorDensity[3u];
    let _e103 = viewDepth;
    opticalDepth = (max(_e101, 0f) * _e103);
    let _e105 = fogType_1;
    if (_e105 == 2i) {
        let _e107 = opticalDepth;
        return clamp((1f - exp(-(_e107))), 0f, 1f);
    }
    let _e112 = opticalDepth;
    let _e113 = opticalDepth;
    return clamp((1f - exp(-((_e112 * _e113)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e80 = (*receiver);
    let _e81 = (*bias);
    z = (_e80 - _e81);
    let _e83 = (*worldDepth);
    let _e84 = z;
    world = select(1f, 0.88f, (_e83 < _e84));
    let _e87 = (*modelDepth);
    let _e88 = z;
    let _e89 = (_e87 >= _e88);
    phi_319_ = _e89;
    if !(_e89) {
        let _e91 = (*worldDepth);
        let _e92 = (*modelDepth);
        let _e94 = (*worldDepth);
        let _e95 = z;
        phi_319_ = ((_e91 > _e92) && (_e94 < _e95));
    }
    let _e99 = phi_319_;
    if _e99 {
        let _e100 = world;
        return _e100;
    }
    let _e101 = (*receiver);
    let _e102 = (*modelDepth);
    gap = ((_e101 - _e102) * 8192f);
    let _e105 = world;
    let _e106 = gap;
    return (_e105 * (0.48f + (0.52f * smoothstep(80f, 112f, _e106))));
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
        let _e85 = c;
        if (_e85 < 3i) {
            let _e87 = c;
            let _e90 = unnamed.cascadeMVP[_e87];
            let _e91 = (*worldPos);
            p = (_e90 * vec4<f32>(_e91.x, _e91.y, _e91.z, 1f)).xyz;
            let _e99 = p[0u];
            let _e102 = p[1u];
            let _e105 = (max(abs(_e99), abs(_e102)) >= 0.99f);
            phi_378_ = _e105;
            if !(_e105) {
                let _e108 = p[2u];
                phi_378_ = (_e108 <= 0f);
            }
            let _e111 = phi_378_;
            phi_385_ = _e111;
            if !(_e111) {
                let _e114 = p[2u];
                phi_385_ = (_e114 >= 1f);
            }
            let _e117 = phi_385_;
            if _e117 {
                continue;
            }
            let _e118 = c;
            (*outCascade) = _e118;
            let _e119 = p;
            let _e124 = vec2<i32>(((_e119.xy * 128f) + vec2(128f)));
            let _e125 = c;
            xy = vec3<i32>(_e124.x, _e124.y, _e125);
            let _e129 = xy;
            let _e135 = textureLoad(shadowMap, vec2<i32>(_e129.x, _e129.y), i32(_e129.z), 0i);
            world_1 = _e135.x;
            let _e137 = xy;
            let _e138 = (_e137 + vec3<i32>(256i, 0i, 0i));
            let _e144 = textureLoad(shadowMap, vec2<i32>(_e138.x, _e138.y), i32(_e138.z), 0i);
            model = _e144.x;
            let _e146 = c;
            let _e147 = c;
            let _e153 = world_1;
            param = _e153;
            let _e154 = model;
            param_1 = _e154;
            let _e156 = p[2u];
            param_2 = _e156;
            param_3 = ((1.5f + (f32((_e146 * _e147)) * 2f)) / 8192f);
            let _e157 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e157;
        } else {
            break;
        }
        continuing {
            let _e158 = c;
            c = (_e158 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e79 = (*rgb);
    let _e80 = shadowData_1;
    param_4 = _e80.xyz;
    let _e83 = shadowData_1[3u];
    param_5 = _e83;
    let _e84 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e85 = param_6;
    ignoredCascade = _e85;
    return (_e79 * _e84);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_3_ {
        let _e76 = (*rgb_1);
        param_7 = _e76;
        let _e77 = frag_tex_coord0_1;
        param_8 = _e77;
        let _e78 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e78;
    }
    let _e79 = (*rgb_1);
    return _e79;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e76 = (*rgb_2);
    let _e79 = unnamed.worldLightParams[0u];
    boosted = (_e76 * _e79);
    let _e82 = boosted[0u];
    let _e84 = boosted[1u];
    let _e86 = boosted[2u];
    peak = max(_e82, max(_e84, _e86));
    let _e89 = peak;
    if (_e89 > 1f) {
        let _e91 = peak;
        let _e92 = boosted;
        boosted = (_e92 / vec3(_e91));
    }
    let _e95 = boosted;
    return _e95;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e77 = (*c_1);
    (*c_1) = max(_e77, vec3<f32>(0f, 0f, 0f));
    let _e79 = (*c_1);
    cutoff = (_e79 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e81 = (*c_1);
    lo = (_e81 / vec3(12.92f));
    let _e84 = (*c_1);
    hi = pow(((_e84 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e89 = hi;
    let _e90 = lo;
    let _e91 = cutoff;
    return mix(_e89, _e90, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e91));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

    let _e79 = (*role);
    let _e81 = (*role);
    let _e86 = unnamed.packed_indices[(_e79 / 4u)][(_e81 % 4u)];
    let _e89 = (*role);
    let _e91 = (*role);
    let _e96 = unnamed.packed_indices[(_e89 / 4u)][(_e91 % 4u)];
    let _e101 = (*uv);
    let _e102 = textureSample(wired_bindless_images[(_e86 & 4095u)], wired_bindless_samplers[((_e96 >> bitcast<u32>(12i)) & 255u)], _e101);
    c_2 = _e102;
    let _e103 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e103))) == 0i) {
        let _e108 = c_2;
        param_9 = _e108.xyz;
        let _e110 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e110.x;
        c_2[1u] = _e110.y;
        c_2[2u] = _e110.z;
    }
    let _e117 = (*slot);
    if (lightmap_slot == (_e117 + 1i)) {
        let _e120 = c_2;
        param_10 = _e120.xyz;
        let _e122 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e122.x;
        c_2[1u] = _e122.y;
        c_2[2u] = _e122.z;
    }
    let _e129 = c_2;
    return _e129;
}

fn main_1() {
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

    let _e86 = frag_color0In_1;
    param_11 = _e86.xyz;
    let _e88 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e90 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e88.x, _e88.y, _e88.z, _e90);
    param_12 = 0u;
    let _e95 = frag_tex_coord0_1;
    param_13 = _e95;
    param_14 = 0i;
    let _e96 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e96;
    let _e97 = sampledColor0_;
    let _e98 = frag_color0_;
    color0_ = (_e97 * _e98);
    let _e100 = color0_;
    base = _e100;
    let _e101 = color0_;
    base = _e101;
    let _e102 = base;
    param_15 = _e102.xyz;
    let _e104 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_15));
    base[0u] = _e104.x;
    base[1u] = _e104.y;
    base[2u] = _e104.z;
    if override_type_3_1 {
        let _e113 = unnamed.worldLightParams[1u];
        wetness = clamp(_e113, 0f, 1f);
        let _e117 = unnamed.worldLightParams[2u];
        frost = clamp(_e117, 0f, 1f);
        let _e119 = base;
        luminance = dot(_e119.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e122 = wetness;
        let _e124 = base;
        let _e126 = (_e124.xyz * mix(1f, 0.82f, _e122));
        base[0u] = _e126.x;
        base[1u] = _e126.y;
        base[2u] = _e126.z;
        let _e133 = base;
        let _e135 = luminance;
        let _e137 = luminance;
        let _e139 = luminance;
        let _e141 = frost;
        let _e144 = mix(_e133.xyz, vec3<f32>((_e135 * 0.88f), (_e137 * 0.94f), _e139), vec3((_e141 * 0.55f)));
        base[0u] = _e144.x;
        base[1u] = _e144.y;
        base[2u] = _e144.z;
    }
    let _e153 = unnamed.materialFactors[0u];
    if (_e153 >= 0f) {
        let _e156 = unnamed.materialBaseColor;
        let _e157 = base;
        base = (_e157 * _e156);
    }
    let _e159 = color0_;
    let _e162 = unnamed.emissionRadiance;
    let _e165 = base;
    let _e167 = (_e165.xyz + (_e159.xyz * _e162.xyz));
    base[0u] = _e167.x;
    base[1u] = _e167.y;
    base[2u] = _e167.z;
    let _e174 = wired_advanced_fog_enabled_u0028_();
    if _e174 {
        let _e175 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e175;
        let _e176 = base;
        let _e179 = unnamed.advancedFogColorDensity;
        let _e181 = fogAmount;
        let _e183 = mix(_e176.xyz, _e179.xyz, vec3(_e181));
        base[0u] = _e183.x;
        base[1u] = _e183.y;
        base[2u] = _e183.z;
    }
    if override_type_3_2 {
        let _e191 = base[3u];
        if (_e191 == 0f) {
            discard;
        }
    } else {
        if override_type_3_3 {
            let _e193 = base;
            let _e195 = base;
            if (dot(_e193.xyz, _e195.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e199 = base;
    out_color = _e199;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e9 = out_color;
    return _e9;
}
