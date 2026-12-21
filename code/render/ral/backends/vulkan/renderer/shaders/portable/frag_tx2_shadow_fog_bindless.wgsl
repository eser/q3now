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
@id(10) override acff: i32 = 0i;
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
override override_type_3_9: bool = (acff == 1i);
override override_type_3_10: bool = (acff == 2i);
override override_type_3_11: bool = (acff == 3i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e92 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e92 + 0.5f));
    let _e97 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e99 = fogType;
    let _e102 = fogType;
    return (((_e97 > 0.5f) && (_e99 >= 1i)) && (_e102 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e92 = wired_advanced_fog_enabled_u0028_();
    if !(_e92) {
        return 0f;
    }
    let _e95 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e95, 0.000001f));
    let _e100 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e100 + 0.5f));
    let _e103 = fogType_1;
    if (_e103 == 1i) {
        let _e107 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e107 <= 0f) {
            return 0f;
        }
        let _e109 = viewDepth;
        let _e112 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e109 / _e112), 0f, 1f);
    }
    let _e117 = unnamed.advancedFogColorDensity[3u];
    let _e119 = viewDepth;
    opticalDepth = (max(_e117, 0f) * _e119);
    let _e121 = fogType_1;
    if (_e121 == 2i) {
        let _e123 = opticalDepth;
        return clamp((1f - exp(-(_e123))), 0f, 1f);
    }
    let _e128 = opticalDepth;
    let _e129 = opticalDepth;
    return clamp((1f - exp(-((_e128 * _e129)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_319_: bool;

    let _e96 = (*receiver);
    let _e97 = (*bias);
    z = (_e96 - _e97);
    let _e99 = (*worldDepth);
    let _e100 = z;
    world = select(1f, 0.88f, (_e99 < _e100));
    let _e103 = (*modelDepth);
    let _e104 = z;
    let _e105 = (_e103 >= _e104);
    phi_319_ = _e105;
    if !(_e105) {
        let _e107 = (*worldDepth);
        let _e108 = (*modelDepth);
        let _e110 = (*worldDepth);
        let _e111 = z;
        phi_319_ = ((_e107 > _e108) && (_e110 < _e111));
    }
    let _e115 = phi_319_;
    if _e115 {
        let _e116 = world;
        return _e116;
    }
    let _e117 = (*receiver);
    let _e118 = (*modelDepth);
    gap = ((_e117 - _e118) * 8192f);
    let _e121 = world;
    let _e122 = gap;
    return (_e121 * (0.48f + (0.52f * smoothstep(80f, 112f, _e122))));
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
        let _e101 = c;
        if (_e101 < 3i) {
            let _e103 = c;
            let _e106 = unnamed.cascadeMVP[_e103];
            let _e107 = (*worldPos);
            p = (_e106 * vec4<f32>(_e107.x, _e107.y, _e107.z, 1f)).xyz;
            let _e115 = p[0u];
            let _e118 = p[1u];
            let _e121 = (max(abs(_e115), abs(_e118)) >= 0.99f);
            phi_378_ = _e121;
            if !(_e121) {
                let _e124 = p[2u];
                phi_378_ = (_e124 <= 0f);
            }
            let _e127 = phi_378_;
            phi_385_ = _e127;
            if !(_e127) {
                let _e130 = p[2u];
                phi_385_ = (_e130 >= 1f);
            }
            let _e133 = phi_385_;
            if _e133 {
                continue;
            }
            let _e134 = c;
            (*outCascade) = _e134;
            let _e135 = p;
            let _e140 = vec2<i32>(((_e135.xy * 128f) + vec2(128f)));
            let _e141 = c;
            xy = vec3<i32>(_e140.x, _e140.y, _e141);
            let _e145 = xy;
            let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
            world_1 = _e151.x;
            let _e153 = xy;
            let _e154 = (_e153 + vec3<i32>(256i, 0i, 0i));
            let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
            model = _e160.x;
            let _e162 = c;
            let _e163 = c;
            let _e169 = world_1;
            param = _e169;
            let _e170 = model;
            param_1 = _e170;
            let _e172 = p[2u];
            param_2 = _e172;
            param_3 = ((1.5f + (f32((_e162 * _e163)) * 2f)) / 8192f);
            let _e173 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e173;
        } else {
            break;
        }
        continuing {
            let _e174 = c;
            c = (_e174 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e95 = (*rgb);
    let _e96 = shadowData_1;
    param_4 = _e96.xyz;
    let _e99 = shadowData_1[3u];
    param_5 = _e99;
    let _e100 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e101 = param_6;
    ignoredCascade = _e101;
    return (_e95 * _e100);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;

    if override_type_3_ {
        let _e96 = (*rgb_1);
        param_7 = _e96;
        let _e97 = frag_tex_coord0_1;
        param_8 = _e97;
        let _e98 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e98;
    }
    if override_type_3_1 {
        let _e99 = (*rgb_1);
        param_9 = _e99;
        let _e100 = frag_tex_coord1_1;
        param_10 = _e100;
        let _e101 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e101;
    }
    if override_type_3_2 {
        let _e102 = (*rgb_1);
        param_11 = _e102;
        let _e103 = frag_tex_coord2_1;
        param_12 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_11), (&param_12));
        return _e104;
    }
    let _e105 = (*rgb_1);
    return _e105;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e92 = (*rgb_2);
    let _e95 = unnamed.worldLightParams[0u];
    boosted = (_e92 * _e95);
    let _e98 = boosted[0u];
    let _e100 = boosted[1u];
    let _e102 = boosted[2u];
    peak = max(_e98, max(_e100, _e102));
    let _e105 = peak;
    if (_e105 > 1f) {
        let _e107 = peak;
        let _e108 = boosted;
        boosted = (_e108 / vec3(_e107));
    }
    let _e111 = boosted;
    return _e111;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e93 = (*c_1);
    (*c_1) = max(_e93, vec3<f32>(0f, 0f, 0f));
    let _e95 = (*c_1);
    cutoff = (_e95 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e97 = (*c_1);
    lo = (_e97 / vec3(12.92f));
    let _e100 = (*c_1);
    hi = pow(((_e100 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e105 = hi;
    let _e106 = lo;
    let _e107 = cutoff;
    return mix(_e105, _e106, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e107));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;

    let _e95 = (*role);
    let _e97 = (*role);
    let _e102 = unnamed.packed_indices[(_e95 / 4u)][(_e97 % 4u)];
    let _e105 = (*role);
    let _e107 = (*role);
    let _e112 = unnamed.packed_indices[(_e105 / 4u)][(_e107 % 4u)];
    let _e117 = (*uv);
    let _e118 = textureSample(wired_bindless_images[(_e102 & 4095u)], wired_bindless_samplers[((_e112 >> bitcast<u32>(12i)) & 255u)], _e117);
    c_2 = _e118;
    let _e119 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e119))) == 0i) {
        let _e124 = c_2;
        param_13 = _e124.xyz;
        let _e126 = sRGBToLinear_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e126.x;
        c_2[1u] = _e126.y;
        c_2[2u] = _e126.z;
    }
    let _e133 = (*slot);
    if (lightmap_slot == (_e133 + 1i)) {
        let _e136 = c_2;
        param_14 = _e136.xyz;
        let _e138 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e138.x;
        c_2[1u] = _e138.y;
        c_2[2u] = _e138.z;
    }
    let _e145 = c_2;
    return _e145;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_15: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_16: u32;
    var param_17: vec2<f32>;
    var param_18: i32;
    var sampledColor1_: vec4<f32>;
    var param_19: u32;
    var param_20: vec2<f32>;
    var param_21: i32;
    var sampledColor2_: vec4<f32>;
    var param_22: u32;
    var param_23: vec2<f32>;
    var param_24: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_25: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e120 = unnamed.packed_indices[0i][3u];
    let _e126 = unnamed.packed_indices[0i][3u];
    let _e131 = fog_tex_coord_1;
    let _e132 = textureSample(wired_bindless_images[(_e120 & 4095u)], wired_bindless_samplers[((_e126 >> bitcast<u32>(12i)) & 255u)], _e131);
    fog = _e132;
    let _e133 = frag_color0In_1;
    param_15 = _e133.xyz;
    let _e135 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e137 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e135.x, _e135.y, _e135.z, _e137);
    param_16 = 0u;
    let _e142 = frag_tex_coord0_1;
    param_17 = _e142;
    param_18 = 0i;
    let _e143 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e143;
    param_19 = 1u;
    let _e144 = frag_tex_coord1_1;
    param_20 = _e144;
    param_21 = 1i;
    let _e145 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor1_ = _e145;
    param_22 = 2u;
    let _e146 = frag_tex_coord2_1;
    param_23 = _e146;
    param_24 = 2i;
    let _e147 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_22), (&param_23), (&param_24));
    sampledColor2_ = _e147;
    let _e148 = sampledColor0_;
    let _e149 = frag_color0_;
    color0_ = (_e148 * _e149);
    if override_type_3_3 {
        let _e151 = sampledColor1_;
        color1_ = _e151;
        let _e152 = sampledColor2_;
        color2_ = _e152;
        let _e153 = color0_;
        let _e155 = color1_;
        let _e158 = color2_;
        let _e160 = ((_e153.xyz + _e155.xyz) + _e158.xyz);
        let _e162 = color0_[3u];
        let _e164 = color1_[3u];
        let _e167 = color2_[3u];
        base = vec4<f32>(_e160.x, _e160.y, _e160.z, ((_e162 * _e164) * _e167));
    } else {
        if override_type_3_4 {
            let _e173 = sampledColor1_;
            let _e174 = frag_color0_;
            color1_1 = (_e173 * _e174);
            let _e176 = sampledColor2_;
            let _e177 = frag_color0_;
            color2_1 = (_e176 * _e177);
            let _e179 = color0_;
            let _e181 = color1_1;
            let _e184 = color2_1;
            let _e186 = ((_e179.xyz + _e181.xyz) + _e184.xyz);
            let _e188 = color0_[3u];
            let _e190 = color1_1[3u];
            let _e193 = color2_1[3u];
            base = vec4<f32>(_e186.x, _e186.y, _e186.z, ((_e188 * _e190) * _e193));
        } else {
            let _e199 = sampledColor1_;
            color1_2 = _e199;
            let _e200 = sampledColor2_;
            color2_2 = _e200;
            let _e201 = color0_;
            let _e203 = color1_2;
            let _e206 = color2_2;
            let _e208 = ((_e201.xyz * _e203.xyz) * _e206.xyz);
            base[0u] = _e208.x;
            base[1u] = _e208.y;
            base[2u] = _e208.z;
            let _e216 = color0_[3u];
            let _e218 = color1_2[3u];
            let _e221 = color2_2[3u];
            base[3u] = ((_e216 * _e218) * _e221);
        }
    }
    let _e224 = base;
    param_25 = _e224.xyz;
    let _e226 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_25));
    base[0u] = _e226.x;
    base[1u] = _e226.y;
    base[2u] = _e226.z;
    if override_type_3_5 {
        let _e235 = unnamed.worldLightParams[1u];
        wetness = clamp(_e235, 0f, 1f);
        let _e239 = unnamed.worldLightParams[2u];
        frost = clamp(_e239, 0f, 1f);
        let _e241 = base;
        luminance = dot(_e241.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e244 = wetness;
        let _e246 = base;
        let _e248 = (_e246.xyz * mix(1f, 0.82f, _e244));
        base[0u] = _e248.x;
        base[1u] = _e248.y;
        base[2u] = _e248.z;
        let _e255 = base;
        let _e257 = luminance;
        let _e259 = luminance;
        let _e261 = luminance;
        let _e263 = frost;
        let _e266 = mix(_e255.xyz, vec3<f32>((_e257 * 0.88f), (_e259 * 0.94f), _e261), vec3((_e263 * 0.55f)));
        base[0u] = _e266.x;
        base[1u] = _e266.y;
        base[2u] = _e266.z;
    }
    let _e275 = unnamed.materialFactors[0u];
    if (_e275 >= 0f) {
        let _e278 = unnamed.materialBaseColor;
        let _e279 = base;
        base = (_e279 * _e278);
    }
    let _e281 = color0_;
    let _e284 = unnamed.emissionRadiance;
    let _e287 = base;
    let _e289 = (_e287.xyz + (_e281.xyz * _e284.xyz));
    base[0u] = _e289.x;
    base[1u] = _e289.y;
    base[2u] = _e289.z;
    let _e296 = wired_advanced_fog_enabled_u0028_();
    if _e296 {
        let _e297 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e297;
        if override_type_3_6 {
            let _e298 = fogAmount;
            let _e300 = base;
            let _e302 = (_e300.xyz * (1f - _e298));
            base[0u] = _e302.x;
            base[1u] = _e302.y;
            base[2u] = _e302.z;
        } else {
            if override_type_3_7 {
                let _e309 = fogAmount;
                let _e311 = base;
                base = (_e311 * (1f - _e309));
            } else {
                if override_type_3_8 {
                    let _e313 = fogAmount;
                    let _e316 = base[3u];
                    base[3u] = (_e316 * (1f - _e313));
                } else {
                    let _e319 = base;
                    let _e322 = unnamed.advancedFogColorDensity;
                    let _e324 = fogAmount;
                    let _e326 = mix(_e319.xyz, _e322.xyz, vec3(_e324));
                    base[0u] = _e326.x;
                    base[1u] = _e326.y;
                    base[2u] = _e326.z;
                }
            }
        }
    } else {
        if override_type_3_9 {
            let _e333 = base;
            let _e336 = fog[3u];
            let _e338 = (_e333.xyz * (1f - _e336));
            base[0u] = _e338.x;
            base[1u] = _e338.y;
            base[2u] = _e338.z;
        } else {
            if override_type_3_10 {
                let _e345 = base;
                let _e347 = fog[3u];
                base = (_e345 * (1f - _e347));
            } else {
                if override_type_3_11 {
                    let _e351 = base[3u];
                    let _e353 = fog[3u];
                    base[3u] = (_e351 * (1f - _e353));
                } else {
                    let _e357 = base;
                    let _e358 = fog;
                    let _e360 = unnamed.fogColor;
                    let _e363 = fog[3u];
                    base = mix(_e357, (_e358 * _e360), vec4(_e363));
                }
            }
        }
    }
    if override_type_3_12 {
        let _e367 = base[3u];
        if (_e367 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e369 = base;
            let _e371 = base;
            if (dot(_e369.xyz, _e371.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e375 = base;
    out_color = _e375;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e15 = out_color;
    return _e15;
}
