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
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_6: bool = (discard_mode == 1i);
override override_type_3_7: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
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
        let _e86 = c;
        if (_e86 < 3i) {
            let _e88 = c;
            let _e91 = unnamed.cascadeMVP[_e88];
            let _e92 = (*worldPos);
            p = (_e91 * vec4<f32>(_e92.x, _e92.y, _e92.z, 1f)).xyz;
            let _e100 = p[0u];
            let _e103 = p[1u];
            let _e106 = (max(abs(_e100), abs(_e103)) >= 0.99f);
            phi_325_ = _e106;
            if !(_e106) {
                let _e109 = p[2u];
                phi_325_ = (_e109 <= 0f);
            }
            let _e112 = phi_325_;
            phi_332_ = _e112;
            if !(_e112) {
                let _e115 = p[2u];
                phi_332_ = (_e115 >= 1f);
            }
            let _e118 = phi_332_;
            if _e118 {
                continue;
            }
            let _e119 = c;
            (*outCascade) = _e119;
            let _e120 = p;
            let _e125 = vec2<i32>(((_e120.xy * 128f) + vec2(128f)));
            let _e126 = c;
            xy = vec3<i32>(_e125.x, _e125.y, _e126);
            let _e131 = p[2u];
            let _e132 = c;
            let _e133 = c;
            z = (_e131 - ((1.5f + (f32((_e132 * _e133)) * 2f)) / 8192f));
            let _e140 = xy;
            let _e146 = textureLoad(shadowMap, vec2<i32>(_e140.x, _e140.y), i32(_e140.z), 0i);
            let _e148 = z;
            world = select(1f, 0.88f, (_e146.x < _e148));
            let _e151 = xy;
            let _e152 = (_e151 + vec3<i32>(256i, 0i, 0i));
            let _e158 = textureLoad(shadowMap, vec2<i32>(_e152.x, _e152.y), i32(_e152.z), 0i);
            let _e160 = z;
            model = select(1f, 0.48f, (_e158.x < _e160));
            let _e163 = world;
            let _e164 = model;
            return (_e163 * _e164);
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
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e83 = (*rgb);
    let _e84 = shadowData_1;
    param = _e84.xyz;
    let _e87 = shadowData_1[3u];
    param_1 = _e87;
    let _e88 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e89 = param_2;
    ignoredCascade = _e89;
    return (_e83 * _e88);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;

    if override_type_3_ {
        let _e84 = (*rgb_1);
        param_3 = _e84;
        let _e85 = frag_tex_coord0_1;
        param_4 = _e85;
        let _e86 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e86;
    }
    if override_type_3_1 {
        let _e87 = (*rgb_1);
        param_5 = _e87;
        let _e88 = frag_tex_coord1_1;
        param_6 = _e88;
        let _e89 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e89;
    }
    if override_type_3_2 {
        let _e90 = (*rgb_1);
        param_7 = _e90;
        let _e91 = frag_tex_coord2_1;
        param_8 = _e91;
        let _e92 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e92;
    }
    let _e93 = (*rgb_1);
    return _e93;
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
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;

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
        param_9 = _e112.xyz;
        let _e114 = sRGBToLinear_u0028_vf3_u003b((&param_9));
        c_2[0u] = _e114.x;
        c_2[1u] = _e114.y;
        c_2[2u] = _e114.z;
    }
    let _e121 = (*slot);
    if (lightmap_slot == (_e121 + 1i)) {
        let _e124 = c_2;
        param_10 = _e124.xyz;
        let _e126 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e126.x;
        c_2[1u] = _e126.y;
        c_2[2u] = _e126.z;
    }
    let _e133 = c_2;
    return _e133;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_11: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var sampledColor1_: vec4<f32>;
    var param_15: u32;
    var param_16: vec2<f32>;
    var param_17: i32;
    var sampledColor2_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_21: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e104 = frag_color0In_1;
    param_11 = _e104.xyz;
    let _e106 = sRGBToLinear_u0028_vf3_u003b((&param_11));
    let _e108 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e106.x, _e106.y, _e106.z, _e108);
    param_12 = 0u;
    let _e113 = frag_tex_coord0_1;
    param_13 = _e113;
    param_14 = 0i;
    let _e114 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor0_ = _e114;
    param_15 = 1u;
    let _e115 = frag_tex_coord1_1;
    param_16 = _e115;
    param_17 = 1i;
    let _e116 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor1_ = _e116;
    param_18 = 2u;
    let _e117 = frag_tex_coord2_1;
    param_19 = _e117;
    param_20 = 2i;
    let _e118 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor2_ = _e118;
    let _e119 = sampledColor0_;
    let _e120 = frag_color0_;
    color0_ = (_e119 * _e120);
    if override_type_3_3 {
        let _e122 = sampledColor1_;
        color1_ = _e122;
        let _e123 = sampledColor2_;
        color2_ = _e123;
        let _e124 = color0_;
        let _e126 = color1_;
        let _e129 = color2_;
        let _e131 = ((_e124.xyz + _e126.xyz) + _e129.xyz);
        let _e133 = color0_[3u];
        let _e135 = color1_[3u];
        let _e138 = color2_[3u];
        base = vec4<f32>(_e131.x, _e131.y, _e131.z, ((_e133 * _e135) * _e138));
    } else {
        if override_type_3_4 {
            let _e144 = sampledColor1_;
            let _e145 = frag_color0_;
            color1_1 = (_e144 * _e145);
            let _e147 = sampledColor2_;
            let _e148 = frag_color0_;
            color2_1 = (_e147 * _e148);
            let _e150 = color0_;
            let _e152 = color1_1;
            let _e155 = color2_1;
            let _e157 = ((_e150.xyz + _e152.xyz) + _e155.xyz);
            let _e159 = color0_[3u];
            let _e161 = color1_1[3u];
            let _e164 = color2_1[3u];
            base = vec4<f32>(_e157.x, _e157.y, _e157.z, ((_e159 * _e161) * _e164));
        } else {
            let _e170 = sampledColor1_;
            color1_2 = _e170;
            let _e171 = sampledColor2_;
            color2_2 = _e171;
            let _e172 = color0_;
            let _e174 = color1_2;
            let _e177 = color2_2;
            let _e179 = ((_e172.xyz * _e174.xyz) * _e177.xyz);
            base[0u] = _e179.x;
            base[1u] = _e179.y;
            base[2u] = _e179.z;
            let _e187 = color0_[3u];
            let _e189 = color1_2[3u];
            let _e192 = color2_2[3u];
            base[3u] = ((_e187 * _e189) * _e192);
        }
    }
    let _e195 = base;
    param_21 = _e195.xyz;
    let _e197 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_21));
    base[0u] = _e197.x;
    base[1u] = _e197.y;
    base[2u] = _e197.z;
    if override_type_3_5 {
        let _e206 = unnamed.worldLightParams[1u];
        wetness = clamp(_e206, 0f, 1f);
        let _e210 = unnamed.worldLightParams[2u];
        frost = clamp(_e210, 0f, 1f);
        let _e212 = base;
        luminance = dot(_e212.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e215 = wetness;
        let _e217 = base;
        let _e219 = (_e217.xyz * mix(1f, 0.82f, _e215));
        base[0u] = _e219.x;
        base[1u] = _e219.y;
        base[2u] = _e219.z;
        let _e226 = base;
        let _e228 = luminance;
        let _e230 = luminance;
        let _e232 = luminance;
        let _e234 = frost;
        let _e237 = mix(_e226.xyz, vec3<f32>((_e228 * 0.88f), (_e230 * 0.94f), _e232), vec3((_e234 * 0.55f)));
        base[0u] = _e237.x;
        base[1u] = _e237.y;
        base[2u] = _e237.z;
    }
    let _e246 = unnamed.materialFactors[0u];
    if (_e246 >= 0f) {
        let _e249 = unnamed.materialBaseColor;
        let _e250 = base;
        base = (_e250 * _e249);
    }
    let _e252 = color0_;
    let _e255 = unnamed.emissionRadiance;
    let _e258 = base;
    let _e260 = (_e258.xyz + (_e252.xyz * _e255.xyz));
    base[0u] = _e260.x;
    base[1u] = _e260.y;
    base[2u] = _e260.z;
    let _e267 = wired_advanced_fog_enabled_u0028_();
    if _e267 {
        let _e268 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e268;
        let _e269 = base;
        let _e272 = unnamed.advancedFogColorDensity;
        let _e274 = fogAmount;
        let _e276 = mix(_e269.xyz, _e272.xyz, vec3(_e274));
        base[0u] = _e276.x;
        base[1u] = _e276.y;
        base[2u] = _e276.z;
    }
    if override_type_3_6 {
        let _e284 = base[3u];
        if (_e284 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e286 = base;
            let _e288 = base;
            if (dot(_e286.xyz, _e288.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e292 = base;
    out_color = _e292;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e13 = out_color;
    return _e13;
}
