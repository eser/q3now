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

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_6_: bool = (lightmap_slot == 1i);
override override_type_6_1: bool = (lightmap_slot == 2i);
override override_type_6_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_6_3: bool = (tex_mode == 1i);
override override_type_6_4: bool = (tex_mode == 2i);
override override_type_6_5: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_6: bool = (acff == 1i);
override override_type_6_7: bool = (acff == 2i);
override override_type_6_8: bool = (acff == 3i);
override override_type_6_9: bool = (acff == 1i);
override override_type_6_10: bool = (acff == 2i);
override override_type_6_11: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_12: bool = (discard_mode == 1i);
override override_type_6_13: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e99 = (*sceneColor)[0u];
    let _e101 = (*sceneColor)[1u];
    let _e103 = (*sceneColor)[2u];
    let _e108 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e99, max(_e101, _e103)), 0f, 1f), 0f, 0f, clamp(_e108, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e99 + 0.5f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e106 = fogType;
    let _e109 = fogType;
    return (((_e104 > 0.5f) && (_e106 >= 1i)) && (_e109 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e99 = wired_advanced_fog_enabled_u0028_();
    if !(_e99) {
        return 0f;
    }
    let _e102 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e102, 0.000001f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e107 + 0.5f));
    let _e110 = fogType_1;
    if (_e110 == 1i) {
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e114 <= 0f) {
            return 0f;
        }
        let _e116 = viewDepth;
        let _e119 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e116 / _e119), 0f, 1f);
    }
    let _e124 = unnamed.advancedFogColorDensity[3u];
    let _e126 = viewDepth;
    opticalDepth = (max(_e124, 0f) * _e126);
    let _e128 = fogType_1;
    if (_e128 == 2i) {
        let _e130 = opticalDepth;
        return clamp((1f - exp(-(_e130))), 0f, 1f);
    }
    let _e135 = opticalDepth;
    let _e136 = opticalDepth;
    return clamp((1f - exp(-((_e135 * _e136)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e103 = (*receiver);
    let _e104 = (*bias);
    z = (_e103 - _e104);
    let _e106 = (*worldDepth);
    let _e107 = z;
    world = select(1f, 0.88f, (_e106 < _e107));
    let _e110 = (*modelDepth);
    let _e111 = z;
    let _e112 = (_e110 >= _e111);
    phi_343_ = _e112;
    if !(_e112) {
        let _e114 = (*worldDepth);
        let _e115 = (*modelDepth);
        let _e117 = (*worldDepth);
        let _e118 = z;
        phi_343_ = ((_e114 > _e115) && (_e117 < _e118));
    }
    let _e122 = phi_343_;
    if _e122 {
        let _e123 = world;
        return _e123;
    }
    let _e124 = (*receiver);
    let _e125 = (*modelDepth);
    gap = ((_e124 - _e125) * 8192f);
    let _e128 = world;
    let _e129 = gap;
    return (_e128 * (0.48f + (0.52f * smoothstep(80f, 112f, _e129))));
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
    var phi_402_: bool;
    var phi_409_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e108 = c;
        if (_e108 < 3i) {
            let _e110 = c;
            let _e113 = unnamed.cascadeMVP[_e110];
            let _e114 = (*worldPos);
            p = (_e113 * vec4<f32>(_e114.x, _e114.y, _e114.z, 1f)).xyz;
            let _e122 = p[0u];
            let _e125 = p[1u];
            let _e128 = (max(abs(_e122), abs(_e125)) >= 0.99f);
            phi_402_ = _e128;
            if !(_e128) {
                let _e131 = p[2u];
                phi_402_ = (_e131 <= 0f);
            }
            let _e134 = phi_402_;
            phi_409_ = _e134;
            if !(_e134) {
                let _e137 = p[2u];
                phi_409_ = (_e137 >= 1f);
            }
            let _e140 = phi_409_;
            if _e140 {
                continue;
            }
            let _e141 = c;
            (*outCascade) = _e141;
            let _e142 = p;
            let _e147 = vec2<i32>(((_e142.xy * 128f) + vec2(128f)));
            let _e148 = c;
            xy = vec3<i32>(_e147.x, _e147.y, _e148);
            let _e152 = xy;
            let _e158 = textureLoad(shadowMap, vec2<i32>(_e152.x, _e152.y), i32(_e152.z), 0i);
            world_1 = _e158.x;
            let _e160 = xy;
            let _e161 = (_e160 + vec3<i32>(256i, 0i, 0i));
            let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
            model = _e167.x;
            let _e169 = c;
            let _e170 = c;
            let _e176 = world_1;
            param = _e176;
            let _e177 = model;
            param_1 = _e177;
            let _e179 = p[2u];
            param_2 = _e179;
            param_3 = ((1.5f + (f32((_e169 * _e170)) * 2f)) / 8192f);
            let _e180 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e180;
        } else {
            break;
        }
        continuing {
            let _e181 = c;
            c = (_e181 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e102 = (*rgb);
    let _e103 = shadowData_1;
    param_4 = _e103.xyz;
    let _e106 = shadowData_1[3u];
    param_5 = _e106;
    let _e107 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e108 = param_6;
    ignoredCascade = _e108;
    return (_e102 * _e107);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;
    var param_11: vec3<f32>;
    var param_12: vec2<f32>;

    if override_type_6_ {
        let _e103 = (*rgb_1);
        param_7 = _e103;
        let _e104 = frag_tex_coord0_1;
        param_8 = _e104;
        let _e105 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e105;
    }
    if override_type_6_1 {
        let _e106 = (*rgb_1);
        param_9 = _e106;
        let _e107 = frag_tex_coord1_1;
        param_10 = _e107;
        let _e108 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e108;
    }
    if override_type_6_2 {
        let _e109 = (*rgb_1);
        param_11 = _e109;
        let _e110 = frag_tex_coord2_1;
        param_12 = _e110;
        let _e111 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_11), (&param_12));
        return _e111;
    }
    let _e112 = (*rgb_1);
    return _e112;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e99 = (*rgb_2);
    let _e102 = unnamed.worldLightParams[0u];
    boosted = (_e99 * _e102);
    let _e105 = boosted[0u];
    let _e107 = boosted[1u];
    let _e109 = boosted[2u];
    peak = max(_e105, max(_e107, _e109));
    let _e112 = peak;
    if (_e112 > 1f) {
        let _e114 = peak;
        let _e115 = boosted;
        boosted = (_e115 / vec3(_e114));
    }
    let _e118 = boosted;
    return _e118;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e100 = (*c_1);
    (*c_1) = max(_e100, vec3<f32>(0f, 0f, 0f));
    let _e102 = (*c_1);
    cutoff = (_e102 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e104 = (*c_1);
    lo = (_e104 / vec3(12.92f));
    let _e107 = (*c_1);
    hi = pow(((_e107 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e112 = hi;
    let _e113 = lo;
    let _e114 = cutoff;
    return mix(_e112, _e113, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e114));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;

    let _e102 = (*role);
    let _e104 = (*role);
    let _e109 = unnamed.packed_indices[(_e102 / 4u)][(_e104 % 4u)];
    let _e112 = (*role);
    let _e114 = (*role);
    let _e119 = unnamed.packed_indices[(_e112 / 4u)][(_e114 % 4u)];
    let _e124 = (*uv);
    let _e125 = textureSample(wired_bindless_images[(_e109 & 4095u)], wired_bindless_samplers[((_e119 >> bitcast<u32>(12i)) & 255u)], _e124);
    c_2 = _e125;
    let _e126 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e126))) == 0i) {
        let _e131 = c_2;
        param_13 = _e131.xyz;
        let _e133 = sRGBToLinear_u0028_vf3_u003b((&param_13));
        c_2[0u] = _e133.x;
        c_2[1u] = _e133.y;
        c_2[2u] = _e133.z;
    }
    let _e140 = (*slot);
    if (lightmap_slot == (_e140 + 1i)) {
        let _e143 = c_2;
        param_14 = _e143.xyz;
        let _e145 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_14));
        c_2[0u] = _e145.x;
        c_2[1u] = _e145.y;
        c_2[2u] = _e145.z;
    }
    let _e152 = c_2;
    return _e152;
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
    var param_26: f32;
    var param_27: vec4<f32>;

    let _e129 = unnamed.packed_indices[0i][3u];
    let _e135 = unnamed.packed_indices[0i][3u];
    let _e140 = fog_tex_coord_1;
    let _e141 = textureSample(wired_bindless_images[(_e129 & 4095u)], wired_bindless_samplers[((_e135 >> bitcast<u32>(12i)) & 255u)], _e140);
    fog = _e141;
    let _e142 = frag_color0In_1;
    param_15 = _e142.xyz;
    let _e144 = sRGBToLinear_u0028_vf3_u003b((&param_15));
    let _e146 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e144.x, _e144.y, _e144.z, _e146);
    param_16 = 0u;
    let _e151 = frag_tex_coord0_1;
    param_17 = _e151;
    param_18 = 0i;
    let _e152 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_16), (&param_17), (&param_18));
    sampledColor0_ = _e152;
    param_19 = 1u;
    let _e153 = frag_tex_coord1_1;
    param_20 = _e153;
    param_21 = 1i;
    let _e154 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_19), (&param_20), (&param_21));
    sampledColor1_ = _e154;
    param_22 = 2u;
    let _e155 = frag_tex_coord2_1;
    param_23 = _e155;
    param_24 = 2i;
    let _e156 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_22), (&param_23), (&param_24));
    sampledColor2_ = _e156;
    let _e157 = sampledColor0_;
    let _e158 = frag_color0_;
    color0_ = (_e157 * _e158);
    if override_type_6_3 {
        let _e160 = sampledColor1_;
        color1_ = _e160;
        let _e161 = sampledColor2_;
        color2_ = _e161;
        let _e162 = color0_;
        let _e164 = color1_;
        let _e167 = color2_;
        let _e169 = ((_e162.xyz + _e164.xyz) + _e167.xyz);
        let _e171 = color0_[3u];
        let _e173 = color1_[3u];
        let _e176 = color2_[3u];
        base = vec4<f32>(_e169.x, _e169.y, _e169.z, ((_e171 * _e173) * _e176));
    } else {
        if override_type_6_4 {
            let _e182 = sampledColor1_;
            let _e183 = frag_color0_;
            color1_1 = (_e182 * _e183);
            let _e185 = sampledColor2_;
            let _e186 = frag_color0_;
            color2_1 = (_e185 * _e186);
            let _e188 = color0_;
            let _e190 = color1_1;
            let _e193 = color2_1;
            let _e195 = ((_e188.xyz + _e190.xyz) + _e193.xyz);
            let _e197 = color0_[3u];
            let _e199 = color1_1[3u];
            let _e202 = color2_1[3u];
            base = vec4<f32>(_e195.x, _e195.y, _e195.z, ((_e197 * _e199) * _e202));
        } else {
            let _e208 = sampledColor1_;
            color1_2 = _e208;
            let _e209 = sampledColor2_;
            color2_2 = _e209;
            let _e210 = color0_;
            let _e212 = color1_2;
            let _e215 = color2_2;
            let _e217 = ((_e210.xyz * _e212.xyz) * _e215.xyz);
            base[0u] = _e217.x;
            base[1u] = _e217.y;
            base[2u] = _e217.z;
            let _e225 = color0_[3u];
            let _e227 = color1_2[3u];
            let _e230 = color2_2[3u];
            base[3u] = ((_e225 * _e227) * _e230);
        }
    }
    let _e233 = base;
    param_25 = _e233.xyz;
    let _e235 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_25));
    base[0u] = _e235.x;
    base[1u] = _e235.y;
    base[2u] = _e235.z;
    if override_type_6_5 {
        let _e244 = unnamed.worldLightParams[1u];
        wetness = clamp(_e244, 0f, 1f);
        let _e248 = unnamed.worldLightParams[2u];
        frost = clamp(_e248, 0f, 1f);
        let _e250 = base;
        luminance = dot(_e250.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e253 = wetness;
        let _e255 = base;
        let _e257 = (_e255.xyz * mix(1f, 0.82f, _e253));
        base[0u] = _e257.x;
        base[1u] = _e257.y;
        base[2u] = _e257.z;
        let _e264 = base;
        let _e266 = luminance;
        let _e268 = luminance;
        let _e270 = luminance;
        let _e272 = frost;
        let _e275 = mix(_e264.xyz, vec3<f32>((_e266 * 0.88f), (_e268 * 0.94f), _e270), vec3((_e272 * 0.55f)));
        base[0u] = _e275.x;
        base[1u] = _e275.y;
        base[2u] = _e275.z;
    }
    let _e284 = unnamed.materialFactors[0u];
    if (_e284 >= 0f) {
        let _e287 = unnamed.materialBaseColor;
        let _e288 = base;
        base = (_e288 * _e287);
    }
    let _e290 = color0_;
    let _e293 = unnamed.emissionRadiance;
    let _e296 = base;
    let _e298 = (_e296.xyz + (_e290.xyz * _e293.xyz));
    base[0u] = _e298.x;
    base[1u] = _e298.y;
    base[2u] = _e298.z;
    let _e305 = wired_advanced_fog_enabled_u0028_();
    if _e305 {
        let _e306 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e306;
        if override_type_6_6 {
            let _e307 = fogAmount;
            let _e309 = base;
            let _e311 = (_e309.xyz * (1f - _e307));
            base[0u] = _e311.x;
            base[1u] = _e311.y;
            base[2u] = _e311.z;
        } else {
            if override_type_6_7 {
                let _e318 = fogAmount;
                let _e320 = base;
                base = (_e320 * (1f - _e318));
            } else {
                if override_type_6_8 {
                    let _e322 = fogAmount;
                    let _e325 = base[3u];
                    base[3u] = (_e325 * (1f - _e322));
                } else {
                    let _e328 = base;
                    let _e331 = unnamed.advancedFogColorDensity;
                    let _e333 = fogAmount;
                    let _e335 = mix(_e328.xyz, _e331.xyz, vec3(_e333));
                    base[0u] = _e335.x;
                    base[1u] = _e335.y;
                    base[2u] = _e335.z;
                }
            }
        }
    } else {
        if override_type_6_9 {
            let _e342 = base;
            let _e345 = fog[3u];
            let _e347 = (_e342.xyz * (1f - _e345));
            base[0u] = _e347.x;
            base[1u] = _e347.y;
            base[2u] = _e347.z;
        } else {
            if override_type_6_10 {
                let _e354 = base;
                let _e356 = fog[3u];
                base = (_e354 * (1f - _e356));
            } else {
                if override_type_6_11 {
                    let _e360 = base[3u];
                    let _e362 = fog[3u];
                    base[3u] = (_e360 * (1f - _e362));
                } else {
                    let _e366 = base;
                    let _e367 = fog;
                    let _e369 = unnamed.fogColor;
                    let _e372 = fog[3u];
                    base = mix(_e366, (_e367 * _e369), vec4(_e372));
                }
            }
        }
    }
    if override_type_6_12 {
        let _e376 = base[3u];
        if (_e376 == 0f) {
            discard;
        }
    } else {
        if override_type_6_13 {
            let _e378 = base;
            let _e380 = base;
            if (dot(_e378.xyz, _e380.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e384 = base;
    out_color = _e384;
    param_26 = 1f;
    let _e385 = base;
    param_27 = _e385;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_26), (&param_27));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
