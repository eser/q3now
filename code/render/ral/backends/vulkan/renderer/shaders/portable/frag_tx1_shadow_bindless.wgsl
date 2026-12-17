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

    let _e78 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e78 + 0.5f));
    let _e83 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e85 = fogType;
    let _e88 = fogType;
    return (((_e83 > 0.5f) && (_e85 >= 1i)) && (_e88 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e78 = wired_advanced_fog_enabled_u0028_();
    if !(_e78) {
        return 0f;
    }
    let _e81 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e81, 0.000001f));
    let _e86 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e86 + 0.5f));
    let _e89 = fogType_1;
    if (_e89 == 1i) {
        let _e93 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e93 <= 0f) {
            return 0f;
        }
        let _e95 = viewDepth;
        let _e98 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e95 / _e98), 0f, 1f);
    }
    let _e103 = unnamed.advancedFogColorDensity[3u];
    let _e105 = viewDepth;
    opticalDepth = (max(_e103, 0f) * _e105);
    let _e107 = fogType_1;
    if (_e107 == 2i) {
        let _e109 = opticalDepth;
        return clamp((1f - exp(-(_e109))), 0f, 1f);
    }
    let _e114 = opticalDepth;
    let _e115 = opticalDepth;
    return clamp((1f - exp(-((_e114 * _e115)))), 0f, 1f);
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
        let _e84 = c;
        if (_e84 < 3i) {
            let _e86 = c;
            let _e89 = unnamed.cascadeMVP[_e86];
            let _e90 = (*worldPos);
            p = (_e89 * vec4<f32>(_e90.x, _e90.y, _e90.z, 1f)).xyz;
            let _e98 = p[0u];
            let _e101 = p[1u];
            let _e104 = (max(abs(_e98), abs(_e101)) >= 0.99f);
            phi_325_ = _e104;
            if !(_e104) {
                let _e107 = p[2u];
                phi_325_ = (_e107 <= 0f);
            }
            let _e110 = phi_325_;
            phi_332_ = _e110;
            if !(_e110) {
                let _e113 = p[2u];
                phi_332_ = (_e113 >= 1f);
            }
            let _e116 = phi_332_;
            if _e116 {
                continue;
            }
            let _e117 = c;
            (*outCascade) = _e117;
            let _e118 = p;
            let _e123 = vec2<i32>(((_e118.xy * 128f) + vec2(128f)));
            let _e124 = c;
            xy = vec3<i32>(_e123.x, _e123.y, _e124);
            let _e129 = p[2u];
            let _e130 = c;
            let _e131 = c;
            z = (_e129 - ((1.5f + (f32((_e130 * _e131)) * 2f)) / 8192f));
            let _e138 = xy;
            let _e144 = textureLoad(shadowMap, vec2<i32>(_e138.x, _e138.y), i32(_e138.z), 0i);
            let _e146 = z;
            world = select(1f, 0.88f, (_e144.x < _e146));
            let _e149 = xy;
            let _e150 = (_e149 + vec3<i32>(256i, 0i, 0i));
            let _e156 = textureLoad(shadowMap, vec2<i32>(_e150.x, _e150.y), i32(_e150.z), 0i);
            let _e158 = z;
            model = select(1f, 0.48f, (_e156.x < _e158));
            let _e161 = world;
            let _e162 = model;
            return (_e161 * _e162);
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
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e81 = (*rgb);
    let _e82 = shadowData_1;
    param = _e82.xyz;
    let _e85 = shadowData_1[3u];
    param_1 = _e85;
    let _e86 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e87 = param_2;
    ignoredCascade = _e87;
    return (_e81 * _e86);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_3_ {
        let _e80 = (*rgb_1);
        param_3 = _e80;
        let _e81 = frag_tex_coord0_1;
        param_4 = _e81;
        let _e82 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e82;
    }
    if override_type_3_1 {
        let _e83 = (*rgb_1);
        param_5 = _e83;
        let _e84 = frag_tex_coord1_1;
        param_6 = _e84;
        let _e85 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e85;
    }
    let _e86 = (*rgb_1);
    return _e86;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e78 = (*rgb_2);
    let _e81 = unnamed.worldLightParams[0u];
    boosted = (_e78 * _e81);
    let _e84 = boosted[0u];
    let _e86 = boosted[1u];
    let _e88 = boosted[2u];
    peak = max(_e84, max(_e86, _e88));
    let _e91 = peak;
    if (_e91 > 1f) {
        let _e93 = peak;
        let _e94 = boosted;
        boosted = (_e94 / vec3(_e93));
    }
    let _e97 = boosted;
    return _e97;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e79 = (*c_1);
    (*c_1) = max(_e79, vec3<f32>(0f, 0f, 0f));
    let _e81 = (*c_1);
    cutoff = (_e81 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e83 = (*c_1);
    lo = (_e83 / vec3(12.92f));
    let _e86 = (*c_1);
    hi = pow(((_e86 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e91 = hi;
    let _e92 = lo;
    let _e93 = cutoff;
    return mix(_e91, _e92, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e93));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

    let _e81 = (*role);
    let _e83 = (*role);
    let _e88 = unnamed.packed_indices[(_e81 / 4u)][(_e83 % 4u)];
    let _e91 = (*role);
    let _e93 = (*role);
    let _e98 = unnamed.packed_indices[(_e91 / 4u)][(_e93 % 4u)];
    let _e103 = (*uv);
    let _e104 = textureSample(wired_bindless_images[(_e88 & 4095u)], wired_bindless_samplers[((_e98 >> bitcast<u32>(12i)) & 255u)], _e103);
    c_2 = _e104;
    let _e105 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e105))) == 0i) {
        let _e110 = c_2;
        param_7 = _e110.xyz;
        let _e112 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e112.x;
        c_2[1u] = _e112.y;
        c_2[2u] = _e112.z;
    }
    let _e119 = (*slot);
    if (lightmap_slot == (_e119 + 1i)) {
        let _e122 = c_2;
        param_8 = _e122.xyz;
        let _e124 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e124.x;
        c_2[1u] = _e124.y;
        c_2[2u] = _e124.z;
    }
    let _e131 = c_2;
    return _e131;
}

fn main_1() {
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

    let _e95 = frag_color0In_1;
    param_9 = _e95.xyz;
    let _e97 = sRGBToLinear_u0028_vf3_u003b((&param_9));
    let _e99 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e97.x, _e97.y, _e97.z, _e99);
    param_10 = 0u;
    let _e104 = frag_tex_coord0_1;
    param_11 = _e104;
    param_12 = 0i;
    let _e105 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor0_ = _e105;
    param_13 = 1u;
    let _e106 = frag_tex_coord1_1;
    param_14 = _e106;
    param_15 = 1i;
    let _e107 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor1_ = _e107;
    let _e108 = sampledColor0_;
    let _e109 = frag_color0_;
    color0_ = (_e108 * _e109);
    if override_type_3_2 {
        let _e111 = sampledColor1_;
        color1_ = _e111;
        let _e112 = color0_;
        let _e114 = color1_;
        let _e116 = (_e112.xyz + _e114.xyz);
        let _e118 = color0_[3u];
        let _e120 = color1_[3u];
        base = vec4<f32>(_e116.x, _e116.y, _e116.z, (_e118 * _e120));
    } else {
        if override_type_3_3 {
            let _e126 = sampledColor1_;
            let _e127 = frag_color0_;
            color1_1 = (_e126 * _e127);
            let _e129 = color0_;
            let _e131 = color1_1;
            let _e133 = (_e129.xyz + _e131.xyz);
            let _e135 = color0_[3u];
            let _e137 = color1_1[3u];
            base = vec4<f32>(_e133.x, _e133.y, _e133.z, (_e135 * _e137));
        } else {
            let _e143 = sampledColor1_;
            color1_2 = _e143;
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
    param_16 = _e161.xyz;
    let _e163 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_16));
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
