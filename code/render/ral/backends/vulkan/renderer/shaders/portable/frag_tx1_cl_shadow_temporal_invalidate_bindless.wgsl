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
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (override_type_6_2 || override_type_6_3);
override override_type_6_5: bool = (tex_mode == 3i);
override override_type_6_6: bool = (tex_mode == 4i);
override override_type_6_7: bool = (tex_mode == 5i);
override override_type_6_8: bool = (tex_mode == 6i);
override override_type_6_9: bool = (tex_mode == 7i);
override override_type_6_10: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_11: bool = (discard_mode == 1i);
override override_type_6_12: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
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

    if override_type_6_ {
        let _e101 = (*rgb_1);
        param_7 = _e101;
        let _e102 = frag_tex_coord0_1;
        param_8 = _e102;
        let _e103 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e103;
    }
    if override_type_6_1 {
        let _e104 = (*rgb_1);
        param_9 = _e104;
        let _e105 = frag_tex_coord1_1;
        param_10 = _e105;
        let _e106 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e106;
    }
    let _e107 = (*rgb_1);
    return _e107;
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
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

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
        param_11 = _e131.xyz;
        let _e133 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e133.x;
        c_2[1u] = _e133.y;
        c_2[2u] = _e133.z;
    }
    let _e140 = (*slot);
    if (lightmap_slot == (_e140 + 1i)) {
        let _e143 = c_2;
        param_12 = _e143.xyz;
        let _e145 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e145.x;
        c_2[1u] = _e145.y;
        c_2[2u] = _e145.z;
    }
    let _e152 = c_2;
    return _e152;
}

fn main_1() {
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
    var param_22: f32;
    var param_23: vec4<f32>;

    let _e124 = frag_color0In_1;
    param_13 = _e124.xyz;
    let _e126 = sRGBToLinear_u0028_vf3_u003b((&param_13));
    let _e128 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e126.x, _e126.y, _e126.z, _e128);
    let _e133 = frag_color1In_1;
    param_14 = _e133.xyz;
    let _e135 = sRGBToLinear_u0028_vf3_u003b((&param_14));
    let _e137 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e135.x, _e135.y, _e135.z, _e137);
    param_15 = 0u;
    let _e142 = frag_tex_coord0_1;
    param_16 = _e142;
    param_17 = 0i;
    let _e143 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e143;
    param_18 = 1u;
    let _e144 = frag_tex_coord1_1;
    param_19 = _e144;
    param_20 = 1i;
    let _e145 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor1_ = _e145;
    let _e146 = sampledColor0_;
    let _e147 = frag_color0_;
    color0_ = (_e146 * _e147);
    if override_type_6_4 {
        let _e149 = sampledColor1_;
        let _e150 = frag_color1_;
        color1_ = (_e149 * _e150);
        let _e152 = color0_;
        let _e154 = color1_;
        let _e156 = (_e152.xyz + _e154.xyz);
        let _e158 = color0_[3u];
        let _e160 = color1_[3u];
        base = vec4<f32>(_e156.x, _e156.y, _e156.z, (_e158 * _e160));
    } else {
        if override_type_6_5 {
            let _e166 = sampledColor1_;
            let _e167 = frag_color1_;
            color1_1 = (_e166 * _e167);
            let _e170 = color0_[3u];
            let _e171 = color0_;
            color0_ = (_e171 * _e170);
            let _e174 = color1_1[3u];
            let _e175 = color1_1;
            color1_1 = (_e175 * _e174);
            let _e177 = color0_;
            let _e179 = color1_1;
            let _e181 = (_e177.xyz + _e179.xyz);
            let _e183 = color0_[3u];
            let _e185 = color1_1[3u];
            base = vec4<f32>(_e181.x, _e181.y, _e181.z, (_e183 * _e185));
        } else {
            if override_type_6_6 {
                let _e191 = sampledColor1_;
                let _e192 = frag_color1_;
                color1_2 = (_e191 * _e192);
                let _e195 = color0_[3u];
                let _e197 = color0_;
                color0_ = (_e197 * (1f - _e195));
                let _e200 = color1_2[3u];
                let _e202 = color1_2;
                color1_2 = (_e202 * (1f - _e200));
                let _e204 = color0_;
                let _e206 = color1_2;
                let _e208 = (_e204.xyz + _e206.xyz);
                let _e210 = color0_[3u];
                let _e212 = color1_2[3u];
                base = vec4<f32>(_e208.x, _e208.y, _e208.z, (_e210 * _e212));
            } else {
                if override_type_6_7 {
                    let _e218 = sampledColor1_;
                    let _e219 = frag_color1_;
                    color1_3 = (_e218 * _e219);
                    let _e221 = color0_;
                    let _e222 = color1_3;
                    let _e224 = color1_3[3u];
                    base = mix(_e221, _e222, vec4(_e224));
                } else {
                    if override_type_6_8 {
                        let _e227 = sampledColor1_;
                        let _e228 = frag_color1_;
                        color1_4 = (_e227 * _e228);
                        let _e230 = color1_4;
                        let _e231 = color0_;
                        let _e233 = color1_4[3u];
                        base = mix(_e230, _e231, vec4(_e233));
                    } else {
                        if override_type_6_9 {
                            let _e236 = sampledColor1_;
                            let _e237 = frag_color1_;
                            color1_5 = (_e236 * _e237);
                            let _e239 = color1_5;
                            let _e241 = color1_5[3u];
                            let _e244 = color0_;
                            base = ((_e239 + vec4(_e241)) * _e244);
                        } else {
                            let _e246 = sampledColor1_;
                            let _e247 = frag_color1_;
                            color1_6 = (_e246 * _e247);
                            let _e249 = color0_;
                            let _e251 = color1_6;
                            let _e253 = (_e249.xyz * _e251.xyz);
                            base[0u] = _e253.x;
                            base[1u] = _e253.y;
                            base[2u] = _e253.z;
                            let _e261 = color0_[3u];
                            let _e263 = color1_6[3u];
                            base[3u] = (_e261 * _e263);
                        }
                    }
                }
            }
        }
    }
    let _e266 = base;
    param_21 = _e266.xyz;
    let _e268 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_21));
    base[0u] = _e268.x;
    base[1u] = _e268.y;
    base[2u] = _e268.z;
    if override_type_6_10 {
        let _e277 = unnamed.worldLightParams[1u];
        wetness = clamp(_e277, 0f, 1f);
        let _e281 = unnamed.worldLightParams[2u];
        frost = clamp(_e281, 0f, 1f);
        let _e283 = base;
        luminance = dot(_e283.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e286 = wetness;
        let _e288 = base;
        let _e290 = (_e288.xyz * mix(1f, 0.82f, _e286));
        base[0u] = _e290.x;
        base[1u] = _e290.y;
        base[2u] = _e290.z;
        let _e297 = base;
        let _e299 = luminance;
        let _e301 = luminance;
        let _e303 = luminance;
        let _e305 = frost;
        let _e308 = mix(_e297.xyz, vec3<f32>((_e299 * 0.88f), (_e301 * 0.94f), _e303), vec3((_e305 * 0.55f)));
        base[0u] = _e308.x;
        base[1u] = _e308.y;
        base[2u] = _e308.z;
    }
    let _e317 = unnamed.materialFactors[0u];
    if (_e317 >= 0f) {
        let _e320 = unnamed.materialBaseColor;
        let _e321 = base;
        base = (_e321 * _e320);
    }
    let _e323 = color0_;
    let _e326 = unnamed.emissionRadiance;
    let _e329 = base;
    let _e331 = (_e329.xyz + (_e323.xyz * _e326.xyz));
    base[0u] = _e331.x;
    base[1u] = _e331.y;
    base[2u] = _e331.z;
    let _e338 = wired_advanced_fog_enabled_u0028_();
    if _e338 {
        let _e339 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e339;
        let _e340 = base;
        let _e343 = unnamed.advancedFogColorDensity;
        let _e345 = fogAmount;
        let _e347 = mix(_e340.xyz, _e343.xyz, vec3(_e345));
        base[0u] = _e347.x;
        base[1u] = _e347.y;
        base[2u] = _e347.z;
    }
    if override_type_6_11 {
        let _e355 = base[3u];
        if (_e355 == 0f) {
            discard;
        }
    } else {
        if override_type_6_12 {
            let _e357 = base;
            let _e359 = base;
            if (dot(_e357.xyz, _e359.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e363 = base;
    out_color = _e363;
    param_22 = 1f;
    let _e364 = base;
    param_23 = _e364;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_22), (&param_23));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
