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
override override_type_3_5: bool = (override_type_3_3 || override_type_3_4);
override override_type_3_6: bool = (tex_mode == 3i);
override override_type_3_7: bool = (tex_mode == 4i);
override override_type_3_8: bool = (tex_mode == 5i);
override override_type_3_9: bool = (tex_mode == 6i);
override override_type_3_10: bool = (tex_mode == 7i);
override override_type_3_11: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e95 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e95 + 0.5f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e102 = fogType;
    let _e105 = fogType;
    return (((_e100 > 0.5f) && (_e102 >= 1i)) && (_e105 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e95 = wired_advanced_fog_enabled_u0028_();
    if !(_e95) {
        return 0f;
    }
    let _e98 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e98, 0.000001f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e103 + 0.5f));
    let _e106 = fogType_1;
    if (_e106 == 1i) {
        let _e110 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e110 <= 0f) {
            return 0f;
        }
        let _e112 = viewDepth;
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e112 / _e115), 0f, 1f);
    }
    let _e120 = unnamed.advancedFogColorDensity[3u];
    let _e122 = viewDepth;
    opticalDepth = (max(_e120, 0f) * _e122);
    let _e124 = fogType_1;
    if (_e124 == 2i) {
        let _e126 = opticalDepth;
        return clamp((1f - exp(-(_e126))), 0f, 1f);
    }
    let _e131 = opticalDepth;
    let _e132 = opticalDepth;
    return clamp((1f - exp(-((_e131 * _e132)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e99 = (*receiver);
    let _e100 = (*bias);
    z = (_e99 - _e100);
    let _e102 = (*worldDepth);
    let _e103 = z;
    world = select(1f, 0.88f, (_e102 < _e103));
    let _e106 = (*modelDepth);
    let _e107 = z;
    let _e108 = (_e106 >= _e107);
    phi_319_ = _e108;
    if !(_e108) {
        let _e110 = (*worldDepth);
        let _e111 = (*modelDepth);
        let _e113 = (*worldDepth);
        let _e114 = z;
        phi_319_ = ((_e110 > _e111) && (_e113 < _e114));
    }
    let _e118 = phi_319_;
    if _e118 {
        let _e119 = world;
        return _e119;
    }
    let _e120 = (*receiver);
    let _e121 = (*modelDepth);
    gap = ((_e120 - _e121) * 8192f);
    let _e124 = world;
    let _e125 = gap;
    return (_e124 * (0.48f + (0.52f * smoothstep(80f, 112f, _e125))));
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
        let _e104 = c;
        if (_e104 < 3i) {
            let _e106 = c;
            let _e109 = unnamed.cascadeMVP[_e106];
            let _e110 = (*worldPos);
            p = (_e109 * vec4<f32>(_e110.x, _e110.y, _e110.z, 1f)).xyz;
            let _e118 = p[0u];
            let _e121 = p[1u];
            let _e124 = (max(abs(_e118), abs(_e121)) >= 0.99f);
            phi_378_ = _e124;
            if !(_e124) {
                let _e127 = p[2u];
                phi_378_ = (_e127 <= 0f);
            }
            let _e130 = phi_378_;
            phi_385_ = _e130;
            if !(_e130) {
                let _e133 = p[2u];
                phi_385_ = (_e133 >= 1f);
            }
            let _e136 = phi_385_;
            if _e136 {
                continue;
            }
            let _e137 = c;
            (*outCascade) = _e137;
            let _e138 = p;
            let _e143 = vec2<i32>(((_e138.xy * 128f) + vec2(128f)));
            let _e144 = c;
            xy = vec3<i32>(_e143.x, _e143.y, _e144);
            let _e148 = xy;
            let _e154 = textureLoad(shadowMap, vec2<i32>(_e148.x, _e148.y), i32(_e148.z), 0i);
            world_1 = _e154.x;
            let _e156 = xy;
            let _e157 = (_e156 + vec3<i32>(256i, 0i, 0i));
            let _e163 = textureLoad(shadowMap, vec2<i32>(_e157.x, _e157.y), i32(_e157.z), 0i);
            model = _e163.x;
            let _e165 = c;
            let _e166 = c;
            let _e172 = world_1;
            param = _e172;
            let _e173 = model;
            param_1 = _e173;
            let _e175 = p[2u];
            param_2 = _e175;
            param_3 = ((1.5f + (f32((_e165 * _e166)) * 2f)) / 8192f);
            let _e176 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e176;
        } else {
            break;
        }
        continuing {
            let _e177 = c;
            c = (_e177 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e98 = (*rgb);
    let _e99 = shadowData_1;
    param_4 = _e99.xyz;
    let _e102 = shadowData_1[3u];
    param_5 = _e102;
    let _e103 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e104 = param_6;
    ignoredCascade = _e104;
    return (_e98 * _e103);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;

    if override_type_3_ {
        let _e99 = (*rgb_1);
        param_7 = _e99;
        let _e100 = frag_tex_coord0_1;
        param_8 = _e100;
        let _e101 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e101;
    }
    if override_type_3_1 {
        let _e102 = (*rgb_1);
        param_9 = _e102;
        let _e103 = frag_tex_coord1_1;
        param_10 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e104;
    }
    if override_type_3_2 {
        let _e105 = (*rgb_1);
        param_11 = _e105;
        let _e106 = frag_tex_coord2_1;
        param_12 = _e106;
        let _e107 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_11), (&param_12));
        return _e107;
    }
    let _e108 = (*rgb_1);
    return _e108;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e95 = (*rgb_2);
    let _e98 = unnamed.worldLightParams[0u];
    boosted = (_e95 * _e98);
    let _e101 = boosted[0u];
    let _e103 = boosted[1u];
    let _e105 = boosted[2u];
    peak = max(_e101, max(_e103, _e105));
    let _e108 = peak;
    if (_e108 > 1f) {
        let _e110 = peak;
        let _e111 = boosted;
        boosted = (_e111 / vec3(_e110));
    }
    let _e114 = boosted;
    return _e114;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e96 = (*c_1);
    (*c_1) = max(_e96, vec3<f32>(0f, 0f, 0f));
    let _e98 = (*c_1);
    cutoff = (_e98 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e100 = (*c_1);
    lo = (_e100 / vec3(12.92f));
    let _e103 = (*c_1);
    hi = pow(((_e103 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e108 = hi;
    let _e109 = lo;
    let _e110 = cutoff;
    return mix(_e108, _e109, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e110));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;

    let _e98 = (*role);
    let _e100 = (*role);
    let _e105 = unnamed.packed_indices[(_e98 / 4u)][(_e100 % 4u)];
    let _e108 = (*role);
    let _e110 = (*role);
    let _e115 = unnamed.packed_indices[(_e108 / 4u)][(_e110 % 4u)];
    let _e120 = (*uv);
    let _e121 = textureSample(wired_bindless_images[(_e105 & 4095u)], wired_bindless_samplers[((_e115 >> bitcast<u32>(12i)) & 255u)], _e120);
    c_2 = _e121;
    let _e122 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e122))) == 0i) {
        let _e127 = c_2;
        param_13 = _e127.xyz;
        let _e129 = sRGBToLinear_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e129.x;
        c_2[1u] = _e129.y;
        c_2[2u] = _e129.z;
    }
    let _e136 = (*slot);
    if (lightmap_slot == (_e136 + 1i)) {
        let _e139 = c_2;
        param_14 = _e139.xyz;
        let _e141 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e141.x;
        c_2[1u] = _e141.y;
        c_2[2u] = _e141.z;
    }
    let _e148 = c_2;
    return _e148;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_15: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_16: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_17: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var sampledColor1_: vec4<f32>;
    var param_21: u32;
    var param_22: vec2<f32>;
    var param_23: i32;
    var sampledColor2_: vec4<f32>;
    var param_24: u32;
    var param_25: vec2<f32>;
    var param_26: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var param_27: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e131 = frag_color0In_1;
    param_15 = _e131.xyz;
    let _e133 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e135 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e133.x, _e133.y, _e133.z, _e135);
    let _e140 = frag_color1In_1;
    param_16 = _e140.xyz;
    let _e142 = sRGBToLinear_u0028_vf3_u003b((&param_16));
    let _e144 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e142.x, _e142.y, _e142.z, _e144);
    let _e149 = frag_color2In_1;
    param_17 = _e149.xyz;
    let _e151 = sRGBToLinear_u0028_vf3_u003b((&param_17));
    let _e153 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e151.x, _e151.y, _e151.z, _e153);
    param_18 = 0u;
    let _e158 = frag_tex_coord0_1;
    param_19 = _e158;
    param_20 = 0i;
    let _e159 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor0_ = _e159;
    param_21 = 1u;
    let _e160 = frag_tex_coord1_1;
    param_22 = _e160;
    param_23 = 1i;
    let _e161 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_21), (&param_22), (&param_23));
    sampledColor1_ = _e161;
    param_24 = 2u;
    let _e162 = frag_tex_coord2_1;
    param_25 = _e162;
    param_26 = 2i;
    let _e163 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_24), (&param_25), (&param_26));
    sampledColor2_ = _e163;
    let _e164 = sampledColor0_;
    let _e165 = frag_color0_;
    color0_ = (_e164 * _e165);
    if override_type_3_5 {
        let _e167 = sampledColor1_;
        let _e168 = frag_color1_;
        color1_ = (_e167 * _e168);
        let _e170 = sampledColor2_;
        let _e171 = frag_color2_;
        color2_ = (_e170 * _e171);
        let _e173 = color0_;
        let _e175 = color1_;
        let _e178 = color2_;
        let _e180 = ((_e173.xyz + _e175.xyz) + _e178.xyz);
        let _e182 = color0_[3u];
        let _e184 = color1_[3u];
        let _e187 = color2_[3u];
        base = vec4<f32>(_e180.x, _e180.y, _e180.z, ((_e182 * _e184) * _e187));
    } else {
        if override_type_3_6 {
            let _e193 = sampledColor1_;
            let _e194 = frag_color1_;
            color1_1 = (_e193 * _e194);
            let _e196 = sampledColor2_;
            let _e197 = frag_color2_;
            color2_1 = (_e196 * _e197);
            let _e200 = color0_[3u];
            let _e201 = color0_;
            color0_ = (_e201 * _e200);
            let _e204 = color1_1[3u];
            let _e205 = color1_1;
            color1_1 = (_e205 * _e204);
            let _e208 = color2_1[3u];
            let _e209 = color2_1;
            color2_1 = (_e209 * _e208);
            let _e211 = color0_;
            let _e213 = color1_1;
            let _e216 = color2_1;
            let _e218 = ((_e211.xyz + _e213.xyz) + _e216.xyz);
            let _e220 = color0_[3u];
            let _e222 = color1_1[3u];
            let _e225 = color2_1[3u];
            base = vec4<f32>(_e218.x, _e218.y, _e218.z, ((_e220 * _e222) * _e225));
        } else {
            if override_type_3_7 {
                let _e231 = sampledColor1_;
                let _e232 = frag_color1_;
                color1_2 = (_e231 * _e232);
                let _e234 = sampledColor2_;
                let _e235 = frag_color2_;
                color2_2 = (_e234 * _e235);
                let _e238 = color0_[3u];
                let _e240 = color0_;
                color0_ = (_e240 * (1f - _e238));
                let _e243 = color1_2[3u];
                let _e245 = color1_2;
                color1_2 = (_e245 * (1f - _e243));
                let _e248 = color2_2[3u];
                let _e250 = color2_2;
                color2_2 = (_e250 * (1f - _e248));
                let _e252 = color0_;
                let _e254 = color1_2;
                let _e257 = color2_2;
                let _e259 = ((_e252.xyz + _e254.xyz) + _e257.xyz);
                let _e261 = color0_[3u];
                let _e263 = color1_2[3u];
                let _e266 = color2_2[3u];
                base = vec4<f32>(_e259.x, _e259.y, _e259.z, ((_e261 * _e263) * _e266));
            } else {
                if override_type_3_8 {
                    let _e272 = sampledColor1_;
                    let _e273 = frag_color1_;
                    color1_3 = (_e272 * _e273);
                    let _e275 = sampledColor2_;
                    let _e276 = frag_color2_;
                    color2_3 = (_e275 * _e276);
                    let _e278 = color0_;
                    let _e279 = color1_3;
                    let _e281 = color1_3[3u];
                    let _e284 = color2_3;
                    let _e286 = color2_3[3u];
                    base = mix(mix(_e278, _e279, vec4(_e281)), _e284, vec4(_e286));
                } else {
                    if override_type_3_9 {
                        let _e289 = sampledColor1_;
                        let _e290 = frag_color1_;
                        color1_4 = (_e289 * _e290);
                        let _e292 = sampledColor2_;
                        let _e293 = frag_color2_;
                        color2_4 = (_e292 * _e293);
                        let _e295 = color2_4;
                        let _e296 = color1_4;
                        let _e297 = color0_;
                        let _e299 = color1_4[3u];
                        let _e303 = color2_4[3u];
                        base = mix(_e295, mix(_e296, _e297, vec4(_e299)), vec4(_e303));
                    } else {
                        if override_type_3_10 {
                            let _e306 = sampledColor1_;
                            let _e307 = frag_color1_;
                            color1_5 = (_e306 * _e307);
                            let _e309 = sampledColor2_;
                            let _e310 = frag_color2_;
                            color2_5 = (_e309 * _e310);
                            let _e312 = color2_5;
                            let _e314 = color2_5[3u];
                            let _e317 = color1_5;
                            let _e319 = color1_5[3u];
                            let _e323 = color0_;
                            base = (((_e312 + vec4(_e314)) * (_e317 + vec4(_e319))) * _e323);
                        } else {
                            let _e325 = sampledColor1_;
                            let _e326 = frag_color1_;
                            color1_6 = (_e325 * _e326);
                            let _e328 = sampledColor2_;
                            let _e329 = frag_color2_;
                            color2_6 = (_e328 * _e329);
                            let _e331 = color0_;
                            let _e333 = color1_6;
                            let _e336 = color2_6;
                            let _e338 = ((_e331.xyz * _e333.xyz) * _e336.xyz);
                            base[0u] = _e338.x;
                            base[1u] = _e338.y;
                            base[2u] = _e338.z;
                            let _e346 = color0_[3u];
                            let _e348 = color1_6[3u];
                            let _e351 = color2_6[3u];
                            base[3u] = ((_e346 * _e348) * _e351);
                        }
                    }
                }
            }
        }
    }
    let _e354 = base;
    param_27 = _e354.xyz;
    let _e356 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_27));
    base[0u] = _e356.x;
    base[1u] = _e356.y;
    base[2u] = _e356.z;
    if override_type_3_11 {
        let _e365 = unnamed.worldLightParams[1u];
        wetness = clamp(_e365, 0f, 1f);
        let _e369 = unnamed.worldLightParams[2u];
        frost = clamp(_e369, 0f, 1f);
        let _e371 = base;
        luminance = dot(_e371.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e374 = wetness;
        let _e376 = base;
        let _e378 = (_e376.xyz * mix(1f, 0.82f, _e374));
        base[0u] = _e378.x;
        base[1u] = _e378.y;
        base[2u] = _e378.z;
        let _e385 = base;
        let _e387 = luminance;
        let _e389 = luminance;
        let _e391 = luminance;
        let _e393 = frost;
        let _e396 = mix(_e385.xyz, vec3<f32>((_e387 * 0.88f), (_e389 * 0.94f), _e391), vec3((_e393 * 0.55f)));
        base[0u] = _e396.x;
        base[1u] = _e396.y;
        base[2u] = _e396.z;
    }
    let _e405 = unnamed.materialFactors[0u];
    if (_e405 >= 0f) {
        let _e408 = unnamed.materialBaseColor;
        let _e409 = base;
        base = (_e409 * _e408);
    }
    let _e411 = color0_;
    let _e414 = unnamed.emissionRadiance;
    let _e417 = base;
    let _e419 = (_e417.xyz + (_e411.xyz * _e414.xyz));
    base[0u] = _e419.x;
    base[1u] = _e419.y;
    base[2u] = _e419.z;
    let _e426 = wired_advanced_fog_enabled_u0028_();
    if _e426 {
        let _e427 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e427;
        let _e428 = base;
        let _e431 = unnamed.advancedFogColorDensity;
        let _e433 = fogAmount;
        let _e435 = mix(_e428.xyz, _e431.xyz, vec3(_e433));
        base[0u] = _e435.x;
        base[1u] = _e435.y;
        base[2u] = _e435.z;
    }
    if override_type_3_12 {
        let _e443 = base[3u];
        if (_e443 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e445 = base;
            let _e447 = base;
            if (dot(_e445.xyz, _e447.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e451 = base;
    out_color = _e451;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e17 = out_color;
    return _e17;
}
