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

    let _e97 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e97 + 0.5f));
    let _e102 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e104 = fogType;
    let _e107 = fogType;
    return (((_e102 > 0.5f) && (_e104 >= 1i)) && (_e107 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e97 = wired_advanced_fog_enabled_u0028_();
    if !(_e97) {
        return 0f;
    }
    let _e100 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e100, 0.000001f));
    let _e105 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e105 + 0.5f));
    let _e108 = fogType_1;
    if (_e108 == 1i) {
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e112 <= 0f) {
            return 0f;
        }
        let _e114 = viewDepth;
        let _e117 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e114 / _e117), 0f, 1f);
    }
    let _e122 = unnamed.advancedFogColorDensity[3u];
    let _e124 = viewDepth;
    opticalDepth = (max(_e122, 0f) * _e124);
    let _e126 = fogType_1;
    if (_e126 == 2i) {
        let _e128 = opticalDepth;
        return clamp((1f - exp(-(_e128))), 0f, 1f);
    }
    let _e133 = opticalDepth;
    let _e134 = opticalDepth;
    return clamp((1f - exp(-((_e133 * _e134)))), 0f, 1f);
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
        let _e103 = c;
        if (_e103 < 3i) {
            let _e105 = c;
            let _e108 = unnamed.cascadeMVP[_e105];
            let _e109 = (*worldPos);
            p = (_e108 * vec4<f32>(_e109.x, _e109.y, _e109.z, 1f)).xyz;
            let _e117 = p[0u];
            let _e120 = p[1u];
            let _e123 = (max(abs(_e117), abs(_e120)) >= 0.99f);
            phi_325_ = _e123;
            if !(_e123) {
                let _e126 = p[2u];
                phi_325_ = (_e126 <= 0f);
            }
            let _e129 = phi_325_;
            phi_332_ = _e129;
            if !(_e129) {
                let _e132 = p[2u];
                phi_332_ = (_e132 >= 1f);
            }
            let _e135 = phi_332_;
            if _e135 {
                continue;
            }
            let _e136 = c;
            (*outCascade) = _e136;
            let _e137 = p;
            let _e142 = vec2<i32>(((_e137.xy * 128f) + vec2(128f)));
            let _e143 = c;
            xy = vec3<i32>(_e142.x, _e142.y, _e143);
            let _e148 = p[2u];
            let _e149 = c;
            let _e150 = c;
            z = (_e148 - ((1.5f + (f32((_e149 * _e150)) * 2f)) / 8192f));
            let _e157 = xy;
            let _e163 = textureLoad(shadowMap, vec2<i32>(_e157.x, _e157.y), i32(_e157.z), 0i);
            let _e165 = z;
            world = select(1f, 0.88f, (_e163.x < _e165));
            let _e168 = xy;
            let _e169 = (_e168 + vec3<i32>(256i, 0i, 0i));
            let _e175 = textureLoad(shadowMap, vec2<i32>(_e169.x, _e169.y), i32(_e169.z), 0i);
            let _e177 = z;
            model = select(1f, 0.48f, (_e175.x < _e177));
            let _e180 = world;
            let _e181 = model;
            return (_e180 * _e181);
        } else {
            break;
        }
        continuing {
            let _e183 = c;
            c = (_e183 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e100 = (*rgb);
    let _e101 = shadowData_1;
    param = _e101.xyz;
    let _e104 = shadowData_1[3u];
    param_1 = _e104;
    let _e105 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e106 = param_2;
    ignoredCascade = _e106;
    return (_e100 * _e105);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;
    var param_5: vec3<f32>;
    var param_6: vec2<f32>;

    if override_type_3_ {
        let _e99 = (*rgb_1);
        param_3 = _e99;
        let _e100 = frag_tex_coord0_1;
        param_4 = _e100;
        let _e101 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e101;
    }
    if override_type_3_1 {
        let _e102 = (*rgb_1);
        param_5 = _e102;
        let _e103 = frag_tex_coord1_1;
        param_6 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_5), (&param_6));
        return _e104;
    }
    let _e105 = (*rgb_1);
    return _e105;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e97 = (*rgb_2);
    let _e100 = unnamed.worldLightParams[0u];
    boosted = (_e97 * _e100);
    let _e103 = boosted[0u];
    let _e105 = boosted[1u];
    let _e107 = boosted[2u];
    peak = max(_e103, max(_e105, _e107));
    let _e110 = peak;
    if (_e110 > 1f) {
        let _e112 = peak;
        let _e113 = boosted;
        boosted = (_e113 / vec3(_e112));
    }
    let _e116 = boosted;
    return _e116;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e98 = (*c_1);
    (*c_1) = max(_e98, vec3<f32>(0f, 0f, 0f));
    let _e100 = (*c_1);
    cutoff = (_e100 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e102 = (*c_1);
    lo = (_e102 / vec3(12.92f));
    let _e105 = (*c_1);
    hi = pow(((_e105 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e110 = hi;
    let _e111 = lo;
    let _e112 = cutoff;
    return mix(_e110, _e111, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e112));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;

    let _e100 = (*role);
    let _e102 = (*role);
    let _e107 = unnamed.packed_indices[(_e100 / 4u)][(_e102 % 4u)];
    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e122 = (*uv);
    let _e123 = textureSample(wired_bindless_images[(_e107 & 4095u)], wired_bindless_samplers[((_e117 >> bitcast<u32>(12i)) & 255u)], _e122);
    c_2 = _e123;
    let _e124 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e124))) == 0i) {
        let _e129 = c_2;
        param_7 = _e129.xyz;
        let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_7));
        c_2[0u] = _e131.x;
        c_2[1u] = _e131.y;
        c_2[2u] = _e131.z;
    }
    let _e138 = (*slot);
    if (lightmap_slot == (_e138 + 1i)) {
        let _e141 = c_2;
        param_8 = _e141.xyz;
        let _e143 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_8));
        c_2[0u] = _e143.x;
        c_2[1u] = _e143.y;
        c_2[2u] = _e143.z;
    }
    let _e150 = c_2;
    return _e150;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_9: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_10: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var sampledColor1_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_17: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e124 = unnamed.packed_indices[0i][3u];
    let _e130 = unnamed.packed_indices[0i][3u];
    let _e135 = fog_tex_coord_1;
    let _e136 = textureSample(wired_bindless_images[(_e124 & 4095u)], wired_bindless_samplers[((_e130 >> bitcast<u32>(12i)) & 255u)], _e135);
    fog = _e136;
    let _e137 = frag_color0In_1;
    param_9 = _e137.xyz;
    let _e139 = sRGBToLinear_u0028_vf3_u003b((&param_9));
    let _e141 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e139.x, _e139.y, _e139.z, _e141);
    let _e146 = frag_color1In_1;
    param_10 = _e146.xyz;
    let _e148 = sRGBToLinear_u0028_vf3_u003b((&param_10));
    let _e150 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e148.x, _e148.y, _e148.z, _e150);
    param_11 = 0u;
    let _e155 = frag_tex_coord0_1;
    param_12 = _e155;
    param_13 = 0i;
    let _e156 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor0_ = _e156;
    param_14 = 1u;
    let _e157 = frag_tex_coord1_1;
    param_15 = _e157;
    param_16 = 1i;
    let _e158 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor1_ = _e158;
    let _e159 = sampledColor0_;
    let _e160 = frag_color0_;
    color0_ = (_e159 * _e160);
    if override_type_3_4 {
        let _e162 = sampledColor1_;
        let _e163 = frag_color1_;
        color1_ = (_e162 * _e163);
        let _e165 = color0_;
        let _e167 = color1_;
        let _e169 = (_e165.xyz + _e167.xyz);
        let _e171 = color0_[3u];
        let _e173 = color1_[3u];
        base = vec4<f32>(_e169.x, _e169.y, _e169.z, (_e171 * _e173));
    } else {
        if override_type_3_5 {
            let _e179 = sampledColor1_;
            let _e180 = frag_color1_;
            color1_1 = (_e179 * _e180);
            let _e183 = color0_[3u];
            let _e184 = color0_;
            color0_ = (_e184 * _e183);
            let _e187 = color1_1[3u];
            let _e188 = color1_1;
            color1_1 = (_e188 * _e187);
            let _e190 = color0_;
            let _e192 = color1_1;
            let _e194 = (_e190.xyz + _e192.xyz);
            let _e196 = color0_[3u];
            let _e198 = color1_1[3u];
            base = vec4<f32>(_e194.x, _e194.y, _e194.z, (_e196 * _e198));
        } else {
            if override_type_3_6 {
                let _e204 = sampledColor1_;
                let _e205 = frag_color1_;
                color1_2 = (_e204 * _e205);
                let _e208 = color0_[3u];
                let _e210 = color0_;
                color0_ = (_e210 * (1f - _e208));
                let _e213 = color1_2[3u];
                let _e215 = color1_2;
                color1_2 = (_e215 * (1f - _e213));
                let _e217 = color0_;
                let _e219 = color1_2;
                let _e221 = (_e217.xyz + _e219.xyz);
                let _e223 = color0_[3u];
                let _e225 = color1_2[3u];
                base = vec4<f32>(_e221.x, _e221.y, _e221.z, (_e223 * _e225));
            } else {
                if override_type_3_7 {
                    let _e231 = sampledColor1_;
                    let _e232 = frag_color1_;
                    color1_3 = (_e231 * _e232);
                    let _e234 = color0_;
                    let _e235 = color1_3;
                    let _e237 = color1_3[3u];
                    base = mix(_e234, _e235, vec4(_e237));
                } else {
                    if override_type_3_8 {
                        let _e240 = sampledColor1_;
                        let _e241 = frag_color1_;
                        color1_4 = (_e240 * _e241);
                        let _e243 = color1_4;
                        let _e244 = color0_;
                        let _e246 = color1_4[3u];
                        base = mix(_e243, _e244, vec4(_e246));
                    } else {
                        if override_type_3_9 {
                            let _e249 = sampledColor1_;
                            let _e250 = frag_color1_;
                            color1_5 = (_e249 * _e250);
                            let _e252 = color1_5;
                            let _e254 = color1_5[3u];
                            let _e257 = color0_;
                            base = ((_e252 + vec4(_e254)) * _e257);
                        } else {
                            let _e259 = sampledColor1_;
                            let _e260 = frag_color1_;
                            color1_6 = (_e259 * _e260);
                            let _e262 = color0_;
                            let _e264 = color1_6;
                            let _e266 = (_e262.xyz * _e264.xyz);
                            base[0u] = _e266.x;
                            base[1u] = _e266.y;
                            base[2u] = _e266.z;
                            let _e274 = color0_[3u];
                            let _e276 = color1_6[3u];
                            base[3u] = (_e274 * _e276);
                        }
                    }
                }
            }
        }
    }
    let _e279 = base;
    param_17 = _e279.xyz;
    let _e281 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_17));
    base[0u] = _e281.x;
    base[1u] = _e281.y;
    base[2u] = _e281.z;
    if override_type_3_10 {
        let _e290 = unnamed.worldLightParams[1u];
        wetness = clamp(_e290, 0f, 1f);
        let _e294 = unnamed.worldLightParams[2u];
        frost = clamp(_e294, 0f, 1f);
        let _e296 = base;
        luminance = dot(_e296.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e299 = wetness;
        let _e301 = base;
        let _e303 = (_e301.xyz * mix(1f, 0.82f, _e299));
        base[0u] = _e303.x;
        base[1u] = _e303.y;
        base[2u] = _e303.z;
        let _e310 = base;
        let _e312 = luminance;
        let _e314 = luminance;
        let _e316 = luminance;
        let _e318 = frost;
        let _e321 = mix(_e310.xyz, vec3<f32>((_e312 * 0.88f), (_e314 * 0.94f), _e316), vec3((_e318 * 0.55f)));
        base[0u] = _e321.x;
        base[1u] = _e321.y;
        base[2u] = _e321.z;
    }
    let _e330 = unnamed.materialFactors[0u];
    if (_e330 >= 0f) {
        let _e333 = unnamed.materialBaseColor;
        let _e334 = base;
        base = (_e334 * _e333);
    }
    let _e336 = color0_;
    let _e339 = unnamed.emissionRadiance;
    let _e342 = base;
    let _e344 = (_e342.xyz + (_e336.xyz * _e339.xyz));
    base[0u] = _e344.x;
    base[1u] = _e344.y;
    base[2u] = _e344.z;
    let _e351 = wired_advanced_fog_enabled_u0028_();
    if _e351 {
        let _e352 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e352;
        if override_type_3_11 {
            let _e353 = fogAmount;
            let _e355 = base;
            let _e357 = (_e355.xyz * (1f - _e353));
            base[0u] = _e357.x;
            base[1u] = _e357.y;
            base[2u] = _e357.z;
        } else {
            if override_type_3_12 {
                let _e364 = fogAmount;
                let _e366 = base;
                base = (_e366 * (1f - _e364));
            } else {
                if override_type_3_13 {
                    let _e368 = fogAmount;
                    let _e371 = base[3u];
                    base[3u] = (_e371 * (1f - _e368));
                } else {
                    let _e374 = base;
                    let _e377 = unnamed.advancedFogColorDensity;
                    let _e379 = fogAmount;
                    let _e381 = mix(_e374.xyz, _e377.xyz, vec3(_e379));
                    base[0u] = _e381.x;
                    base[1u] = _e381.y;
                    base[2u] = _e381.z;
                }
            }
        }
    } else {
        if override_type_3_14 {
            let _e388 = base;
            let _e391 = fog[3u];
            let _e393 = (_e388.xyz * (1f - _e391));
            base[0u] = _e393.x;
            base[1u] = _e393.y;
            base[2u] = _e393.z;
        } else {
            if override_type_3_15 {
                let _e400 = base;
                let _e402 = fog[3u];
                base = (_e400 * (1f - _e402));
            } else {
                if override_type_3_16 {
                    let _e406 = base[3u];
                    let _e408 = fog[3u];
                    base[3u] = (_e406 * (1f - _e408));
                } else {
                    let _e412 = base;
                    let _e413 = fog;
                    let _e415 = unnamed.fogColor;
                    let _e418 = fog[3u];
                    base = mix(_e412, (_e413 * _e415), vec4(_e418));
                }
            }
        }
    }
    if override_type_3_17 {
        let _e422 = base[3u];
        if (_e422 == 0f) {
            discard;
        }
    } else {
        if override_type_3_18 {
            let _e424 = base;
            let _e426 = base;
            if (dot(_e424.xyz, _e426.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e430 = base;
    out_color = _e430;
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
