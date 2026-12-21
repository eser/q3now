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
override override_type_3_4: bool = (override_type_3_2 || override_type_3_3);
override override_type_3_5: bool = (tex_mode == 3i);
override override_type_3_6: bool = (tex_mode == 4i);
override override_type_3_7: bool = (tex_mode == 5i);
override override_type_3_8: bool = (tex_mode == 6i);
override override_type_3_9: bool = (tex_mode == 7i);
override override_type_3_10: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_11: bool = (acff == 1i);
override override_type_3_12: bool = (acff == 2i);
override override_type_3_13: bool = (acff == 3i);
override override_type_3_14: bool = (acff == 1i);
override override_type_3_15: bool = (acff == 2i);
override override_type_3_16: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_17: bool = (discard_mode == 1i);
override override_type_3_18: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e100 + 0.5f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e107 = fogType;
    let _e110 = fogType;
    return (((_e105 > 0.5f) && (_e107 >= 1i)) && (_e110 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e100 = wired_advanced_fog_enabled_u0028_();
    if !(_e100) {
        return 0f;
    }
    let _e103 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e103, 0.000001f));
    let _e108 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e108 + 0.5f));
    let _e111 = fogType_1;
    if (_e111 == 1i) {
        let _e115 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e115 <= 0f) {
            return 0f;
        }
        let _e117 = viewDepth;
        let _e120 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e117 / _e120), 0f, 1f);
    }
    let _e125 = unnamed.advancedFogColorDensity[3u];
    let _e127 = viewDepth;
    opticalDepth = (max(_e125, 0f) * _e127);
    let _e129 = fogType_1;
    if (_e129 == 2i) {
        let _e131 = opticalDepth;
        return clamp((1f - exp(-(_e131))), 0f, 1f);
    }
    let _e136 = opticalDepth;
    let _e137 = opticalDepth;
    return clamp((1f - exp(-((_e136 * _e137)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e104 = (*receiver);
    let _e105 = (*bias);
    z = (_e104 - _e105);
    let _e107 = (*worldDepth);
    let _e108 = z;
    world = select(1f, 0.88f, (_e107 < _e108));
    let _e111 = (*modelDepth);
    let _e112 = z;
    let _e113 = (_e111 >= _e112);
    phi_319_ = _e113;
    if !(_e113) {
        let _e115 = (*worldDepth);
        let _e116 = (*modelDepth);
        let _e118 = (*worldDepth);
        let _e119 = z;
        phi_319_ = ((_e115 > _e116) && (_e118 < _e119));
    }
    let _e123 = phi_319_;
    if _e123 {
        let _e124 = world;
        return _e124;
    }
    let _e125 = (*receiver);
    let _e126 = (*modelDepth);
    gap = ((_e125 - _e126) * 8192f);
    let _e129 = world;
    let _e130 = gap;
    return (_e129 * (0.48f + (0.52f * smoothstep(80f, 112f, _e130))));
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
        let _e109 = c;
        if (_e109 < 3i) {
            let _e111 = c;
            let _e114 = unnamed.cascadeMVP[_e111];
            let _e115 = (*worldPos);
            p = (_e114 * vec4<f32>(_e115.x, _e115.y, _e115.z, 1f)).xyz;
            let _e123 = p[0u];
            let _e126 = p[1u];
            let _e129 = (max(abs(_e123), abs(_e126)) >= 0.99f);
            phi_378_ = _e129;
            if !(_e129) {
                let _e132 = p[2u];
                phi_378_ = (_e132 <= 0f);
            }
            let _e135 = phi_378_;
            phi_385_ = _e135;
            if !(_e135) {
                let _e138 = p[2u];
                phi_385_ = (_e138 >= 1f);
            }
            let _e141 = phi_385_;
            if _e141 {
                continue;
            }
            let _e142 = c;
            (*outCascade) = _e142;
            let _e143 = p;
            let _e148 = vec2<i32>(((_e143.xy * 128f) + vec2(128f)));
            let _e149 = c;
            xy = vec3<i32>(_e148.x, _e148.y, _e149);
            let _e153 = xy;
            let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
            world_1 = _e159.x;
            let _e161 = xy;
            let _e162 = (_e161 + vec3<i32>(256i, 0i, 0i));
            let _e168 = textureLoad(shadowMap, vec2<i32>(_e162.x, _e162.y), i32(_e162.z), 0i);
            model = _e168.x;
            let _e170 = c;
            let _e171 = c;
            let _e177 = world_1;
            param = _e177;
            let _e178 = model;
            param_1 = _e178;
            let _e180 = p[2u];
            param_2 = _e180;
            param_3 = ((1.5f + (f32((_e170 * _e171)) * 2f)) / 8192f);
            let _e181 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e181;
        } else {
            break;
        }
        continuing {
            let _e182 = c;
            c = (_e182 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e103 = (*rgb);
    let _e104 = shadowData_1;
    param_4 = _e104.xyz;
    let _e107 = shadowData_1[3u];
    param_5 = _e107;
    let _e108 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e109 = param_6;
    ignoredCascade = _e109;
    return (_e103 * _e108);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_3_ {
        let _e102 = (*rgb_1);
        param_7 = _e102;
        let _e103 = frag_tex_coord0_1;
        param_8 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e104;
    }
    if override_type_3_1 {
        let _e105 = (*rgb_1);
        param_9 = _e105;
        let _e106 = frag_tex_coord1_1;
        param_10 = _e106;
        let _e107 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e107;
    }
    let _e108 = (*rgb_1);
    return _e108;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e100 = (*rgb_2);
    let _e103 = unnamed.worldLightParams[0u];
    boosted = (_e100 * _e103);
    let _e106 = boosted[0u];
    let _e108 = boosted[1u];
    let _e110 = boosted[2u];
    peak = max(_e106, max(_e108, _e110));
    let _e113 = peak;
    if (_e113 > 1f) {
        let _e115 = peak;
        let _e116 = boosted;
        boosted = (_e116 / vec3(_e115));
    }
    let _e119 = boosted;
    return _e119;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e101 = (*c_1);
    (*c_1) = max(_e101, vec3<f32>(0f, 0f, 0f));
    let _e103 = (*c_1);
    cutoff = (_e103 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e105 = (*c_1);
    lo = (_e105 / vec3(12.92f));
    let _e108 = (*c_1);
    hi = pow(((_e108 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e113 = hi;
    let _e114 = lo;
    let _e115 = cutoff;
    return mix(_e113, _e114, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e115));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

    let _e103 = (*role);
    let _e105 = (*role);
    let _e110 = unnamed.packed_indices[(_e103 / 4u)][(_e105 % 4u)];
    let _e113 = (*role);
    let _e115 = (*role);
    let _e120 = unnamed.packed_indices[(_e113 / 4u)][(_e115 % 4u)];
    let _e125 = (*uv);
    let _e126 = textureSample(wired_bindless_images[(_e110 & 4095u)], wired_bindless_samplers[((_e120 >> bitcast<u32>(12i)) & 255u)], _e125);
    c_2 = _e126;
    let _e127 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e127))) == 0i) {
        let _e132 = c_2;
        param_11 = _e132.xyz;
        let _e134 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e134.x;
        c_2[1u] = _e134.y;
        c_2[2u] = _e134.z;
    }
    let _e141 = (*slot);
    if (lightmap_slot == (_e141 + 1i)) {
        let _e144 = c_2;
        param_12 = _e144.xyz;
        let _e146 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e146.x;
        c_2[1u] = _e146.y;
        c_2[2u] = _e146.z;
    }
    let _e153 = c_2;
    return _e153;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_13: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_14: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_15: u32;
    var param_16: vec2<f32>;
    var param_17: i32;
    var sampledColor1_: vec4<f32>;
    var param_18: u32;
    var param_19: vec2<f32>;
    var param_20: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_21: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e127 = unnamed.packed_indices[0i][3u];
    let _e133 = unnamed.packed_indices[0i][3u];
    let _e138 = fog_tex_coord_1;
    let _e139 = textureSample(wired_bindless_images[(_e127 & 4095u)], wired_bindless_samplers[((_e133 >> bitcast<u32>(12i)) & 255u)], _e138);
    fog = _e139;
    let _e140 = frag_color0In_1;
    param_13 = _e140.xyz;
    let _e142 = sRGBToLinear_u0028_vf3_u003b((&param_13));
    let _e144 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e142.x, _e142.y, _e142.z, _e144);
    let _e149 = frag_color1In_1;
    param_14 = _e149.xyz;
    let _e151 = sRGBToLinear_u0028_vf3_u003b((&param_14));
    let _e153 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e151.x, _e151.y, _e151.z, _e153);
    param_15 = 0u;
    let _e158 = frag_tex_coord0_1;
    param_16 = _e158;
    param_17 = 0i;
    let _e159 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e159;
    param_18 = 1u;
    let _e160 = frag_tex_coord1_1;
    param_19 = _e160;
    param_20 = 1i;
    let _e161 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor1_ = _e161;
    let _e162 = sampledColor0_;
    let _e163 = frag_color0_;
    color0_ = (_e162 * _e163);
    if override_type_3_4 {
        let _e165 = sampledColor1_;
        let _e166 = frag_color1_;
        color1_ = (_e165 * _e166);
        let _e168 = color0_;
        let _e170 = color1_;
        let _e172 = (_e168.xyz + _e170.xyz);
        let _e174 = color0_[3u];
        let _e176 = color1_[3u];
        base = vec4<f32>(_e172.x, _e172.y, _e172.z, (_e174 * _e176));
    } else {
        if override_type_3_5 {
            let _e182 = sampledColor1_;
            let _e183 = frag_color1_;
            color1_1 = (_e182 * _e183);
            let _e186 = color0_[3u];
            let _e187 = color0_;
            color0_ = (_e187 * _e186);
            let _e190 = color1_1[3u];
            let _e191 = color1_1;
            color1_1 = (_e191 * _e190);
            let _e193 = color0_;
            let _e195 = color1_1;
            let _e197 = (_e193.xyz + _e195.xyz);
            let _e199 = color0_[3u];
            let _e201 = color1_1[3u];
            base = vec4<f32>(_e197.x, _e197.y, _e197.z, (_e199 * _e201));
        } else {
            if override_type_3_6 {
                let _e207 = sampledColor1_;
                let _e208 = frag_color1_;
                color1_2 = (_e207 * _e208);
                let _e211 = color0_[3u];
                let _e213 = color0_;
                color0_ = (_e213 * (1f - _e211));
                let _e216 = color1_2[3u];
                let _e218 = color1_2;
                color1_2 = (_e218 * (1f - _e216));
                let _e220 = color0_;
                let _e222 = color1_2;
                let _e224 = (_e220.xyz + _e222.xyz);
                let _e226 = color0_[3u];
                let _e228 = color1_2[3u];
                base = vec4<f32>(_e224.x, _e224.y, _e224.z, (_e226 * _e228));
            } else {
                if override_type_3_7 {
                    let _e234 = sampledColor1_;
                    let _e235 = frag_color1_;
                    color1_3 = (_e234 * _e235);
                    let _e237 = color0_;
                    let _e238 = color1_3;
                    let _e240 = color1_3[3u];
                    base = mix(_e237, _e238, vec4(_e240));
                } else {
                    if override_type_3_8 {
                        let _e243 = sampledColor1_;
                        let _e244 = frag_color1_;
                        color1_4 = (_e243 * _e244);
                        let _e246 = color1_4;
                        let _e247 = color0_;
                        let _e249 = color1_4[3u];
                        base = mix(_e246, _e247, vec4(_e249));
                    } else {
                        if override_type_3_9 {
                            let _e252 = sampledColor1_;
                            let _e253 = frag_color1_;
                            color1_5 = (_e252 * _e253);
                            let _e255 = color1_5;
                            let _e257 = color1_5[3u];
                            let _e260 = color0_;
                            base = ((_e255 + vec4(_e257)) * _e260);
                        } else {
                            let _e262 = sampledColor1_;
                            let _e263 = frag_color1_;
                            color1_6 = (_e262 * _e263);
                            let _e265 = color0_;
                            let _e267 = color1_6;
                            let _e269 = (_e265.xyz * _e267.xyz);
                            base[0u] = _e269.x;
                            base[1u] = _e269.y;
                            base[2u] = _e269.z;
                            let _e277 = color0_[3u];
                            let _e279 = color1_6[3u];
                            base[3u] = (_e277 * _e279);
                        }
                    }
                }
            }
        }
    }
    let _e282 = base;
    param_21 = _e282.xyz;
    let _e284 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_21));
    base[0u] = _e284.x;
    base[1u] = _e284.y;
    base[2u] = _e284.z;
    if override_type_3_10 {
        let _e293 = unnamed.worldLightParams[1u];
        wetness = clamp(_e293, 0f, 1f);
        let _e297 = unnamed.worldLightParams[2u];
        frost = clamp(_e297, 0f, 1f);
        let _e299 = base;
        luminance = dot(_e299.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e302 = wetness;
        let _e304 = base;
        let _e306 = (_e304.xyz * mix(1f, 0.82f, _e302));
        base[0u] = _e306.x;
        base[1u] = _e306.y;
        base[2u] = _e306.z;
        let _e313 = base;
        let _e315 = luminance;
        let _e317 = luminance;
        let _e319 = luminance;
        let _e321 = frost;
        let _e324 = mix(_e313.xyz, vec3<f32>((_e315 * 0.88f), (_e317 * 0.94f), _e319), vec3((_e321 * 0.55f)));
        base[0u] = _e324.x;
        base[1u] = _e324.y;
        base[2u] = _e324.z;
    }
    let _e333 = unnamed.materialFactors[0u];
    if (_e333 >= 0f) {
        let _e336 = unnamed.materialBaseColor;
        let _e337 = base;
        base = (_e337 * _e336);
    }
    let _e339 = color0_;
    let _e342 = unnamed.emissionRadiance;
    let _e345 = base;
    let _e347 = (_e345.xyz + (_e339.xyz * _e342.xyz));
    base[0u] = _e347.x;
    base[1u] = _e347.y;
    base[2u] = _e347.z;
    let _e354 = wired_advanced_fog_enabled_u0028_();
    if _e354 {
        let _e355 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e355;
        if override_type_3_11 {
            let _e356 = fogAmount;
            let _e358 = base;
            let _e360 = (_e358.xyz * (1f - _e356));
            base[0u] = _e360.x;
            base[1u] = _e360.y;
            base[2u] = _e360.z;
        } else {
            if override_type_3_12 {
                let _e367 = fogAmount;
                let _e369 = base;
                base = (_e369 * (1f - _e367));
            } else {
                if override_type_3_13 {
                    let _e371 = fogAmount;
                    let _e374 = base[3u];
                    base[3u] = (_e374 * (1f - _e371));
                } else {
                    let _e377 = base;
                    let _e380 = unnamed.advancedFogColorDensity;
                    let _e382 = fogAmount;
                    let _e384 = mix(_e377.xyz, _e380.xyz, vec3(_e382));
                    base[0u] = _e384.x;
                    base[1u] = _e384.y;
                    base[2u] = _e384.z;
                }
            }
        }
    } else {
        if override_type_3_14 {
            let _e391 = base;
            let _e394 = fog[3u];
            let _e396 = (_e391.xyz * (1f - _e394));
            base[0u] = _e396.x;
            base[1u] = _e396.y;
            base[2u] = _e396.z;
        } else {
            if override_type_3_15 {
                let _e403 = base;
                let _e405 = fog[3u];
                base = (_e403 * (1f - _e405));
            } else {
                if override_type_3_16 {
                    let _e409 = base[3u];
                    let _e411 = fog[3u];
                    base[3u] = (_e409 * (1f - _e411));
                } else {
                    let _e415 = base;
                    let _e416 = fog;
                    let _e418 = unnamed.fogColor;
                    let _e421 = fog[3u];
                    base = mix(_e415, (_e416 * _e418), vec4(_e421));
                }
            }
        }
    }
    if override_type_3_17 {
        let _e425 = base[3u];
        if (_e425 == 0f) {
            discard;
        }
    } else {
        if override_type_3_18 {
            let _e427 = base;
            let _e429 = base;
            if (dot(_e427.xyz, _e429.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e433 = base;
    out_color = _e433;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    main_1();
    let _e15 = out_color;
    return _e15;
}
