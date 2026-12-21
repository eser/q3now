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
override override_type_6_4: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_5: bool = (acff == 1i);
override override_type_6_6: bool = (acff == 2i);
override override_type_6_7: bool = (acff == 3i);
override override_type_6_8: bool = (acff == 1i);
override override_type_6_9: bool = (acff == 2i);
override override_type_6_10: bool = (acff == 3i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e97 = (*sceneColor)[0u];
    let _e99 = (*sceneColor)[1u];
    let _e101 = (*sceneColor)[2u];
    let _e106 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e97, max(_e99, _e101)), 0f, 1f), 0f, 0f, clamp(_e106, 0f, 1f));
    return;
}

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

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e101 = (*receiver);
    let _e102 = (*bias);
    z = (_e101 - _e102);
    let _e104 = (*worldDepth);
    let _e105 = z;
    world = select(1f, 0.88f, (_e104 < _e105));
    let _e108 = (*modelDepth);
    let _e109 = z;
    let _e110 = (_e108 >= _e109);
    phi_343_ = _e110;
    if !(_e110) {
        let _e112 = (*worldDepth);
        let _e113 = (*modelDepth);
        let _e115 = (*worldDepth);
        let _e116 = z;
        phi_343_ = ((_e112 > _e113) && (_e115 < _e116));
    }
    let _e120 = phi_343_;
    if _e120 {
        let _e121 = world;
        return _e121;
    }
    let _e122 = (*receiver);
    let _e123 = (*modelDepth);
    gap = ((_e122 - _e123) * 8192f);
    let _e126 = world;
    let _e127 = gap;
    return (_e126 * (0.48f + (0.52f * smoothstep(80f, 112f, _e127))));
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
        let _e106 = c;
        if (_e106 < 3i) {
            let _e108 = c;
            let _e111 = unnamed.cascadeMVP[_e108];
            let _e112 = (*worldPos);
            p = (_e111 * vec4<f32>(_e112.x, _e112.y, _e112.z, 1f)).xyz;
            let _e120 = p[0u];
            let _e123 = p[1u];
            let _e126 = (max(abs(_e120), abs(_e123)) >= 0.99f);
            phi_402_ = _e126;
            if !(_e126) {
                let _e129 = p[2u];
                phi_402_ = (_e129 <= 0f);
            }
            let _e132 = phi_402_;
            phi_409_ = _e132;
            if !(_e132) {
                let _e135 = p[2u];
                phi_409_ = (_e135 >= 1f);
            }
            let _e138 = phi_409_;
            if _e138 {
                continue;
            }
            let _e139 = c;
            (*outCascade) = _e139;
            let _e140 = p;
            let _e145 = vec2<i32>(((_e140.xy * 128f) + vec2(128f)));
            let _e146 = c;
            xy = vec3<i32>(_e145.x, _e145.y, _e146);
            let _e150 = xy;
            let _e156 = textureLoad(shadowMap, vec2<i32>(_e150.x, _e150.y), i32(_e150.z), 0i);
            world_1 = _e156.x;
            let _e158 = xy;
            let _e159 = (_e158 + vec3<i32>(256i, 0i, 0i));
            let _e165 = textureLoad(shadowMap, vec2<i32>(_e159.x, _e159.y), i32(_e159.z), 0i);
            model = _e165.x;
            let _e167 = c;
            let _e168 = c;
            let _e174 = world_1;
            param = _e174;
            let _e175 = model;
            param_1 = _e175;
            let _e177 = p[2u];
            param_2 = _e177;
            param_3 = ((1.5f + (f32((_e167 * _e168)) * 2f)) / 8192f);
            let _e178 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e178;
        } else {
            break;
        }
        continuing {
            let _e179 = c;
            c = (_e179 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e100 = (*rgb);
    let _e101 = shadowData_1;
    param_4 = _e101.xyz;
    let _e104 = shadowData_1[3u];
    param_5 = _e104;
    let _e105 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e106 = param_6;
    ignoredCascade = _e106;
    return (_e100 * _e105);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_6_ {
        let _e99 = (*rgb_1);
        param_7 = _e99;
        let _e100 = frag_tex_coord0_1;
        param_8 = _e100;
        let _e101 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e101;
    }
    if override_type_6_1 {
        let _e102 = (*rgb_1);
        param_9 = _e102;
        let _e103 = frag_tex_coord1_1;
        param_10 = _e103;
        let _e104 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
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
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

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
        param_11 = _e129.xyz;
        let _e131 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e131.x;
        c_2[1u] = _e131.y;
        c_2[2u] = _e131.z;
    }
    let _e138 = (*slot);
    if (lightmap_slot == (_e138 + 1i)) {
        let _e141 = c_2;
        param_12 = _e141.xyz;
        let _e143 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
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
    var param_13: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var sampledColor1_: vec4<f32>;
    var param_17: u32;
    var param_18: vec2<f32>;
    var param_19: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_20: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_21: f32;
    var param_22: vec4<f32>;

    let _e120 = unnamed.packed_indices[0i][3u];
    let _e126 = unnamed.packed_indices[0i][3u];
    let _e131 = fog_tex_coord_1;
    let _e132 = textureSample(wired_bindless_images[(_e120 & 4095u)], wired_bindless_samplers[((_e126 >> bitcast<u32>(12i)) & 255u)], _e131);
    fog = _e132;
    let _e133 = frag_color0In_1;
    param_13 = _e133.xyz;
    let _e135 = sRGBToLinear_u0028_vf3_u003b((&param_13));
    let _e137 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e135.x, _e135.y, _e135.z, _e137);
    param_14 = 0u;
    let _e142 = frag_tex_coord0_1;
    param_15 = _e142;
    param_16 = 0i;
    let _e143 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor0_ = _e143;
    param_17 = 1u;
    let _e144 = frag_tex_coord1_1;
    param_18 = _e144;
    param_19 = 1i;
    let _e145 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_17), (&param_18), (&param_19));
    sampledColor1_ = _e145;
    let _e146 = sampledColor0_;
    let _e147 = frag_color0_;
    color0_ = (_e146 * _e147);
    if override_type_6_2 {
        let _e149 = sampledColor1_;
        color1_ = _e149;
        let _e150 = color0_;
        let _e152 = color1_;
        let _e154 = (_e150.xyz + _e152.xyz);
        let _e156 = color0_[3u];
        let _e158 = color1_[3u];
        base = vec4<f32>(_e154.x, _e154.y, _e154.z, (_e156 * _e158));
    } else {
        if override_type_6_3 {
            let _e164 = sampledColor1_;
            let _e165 = frag_color0_;
            color1_1 = (_e164 * _e165);
            let _e167 = color0_;
            let _e169 = color1_1;
            let _e171 = (_e167.xyz + _e169.xyz);
            let _e173 = color0_[3u];
            let _e175 = color1_1[3u];
            base = vec4<f32>(_e171.x, _e171.y, _e171.z, (_e173 * _e175));
        } else {
            let _e181 = sampledColor1_;
            color1_2 = _e181;
            let _e182 = color0_;
            let _e184 = color1_2;
            let _e186 = (_e182.xyz * _e184.xyz);
            base[0u] = _e186.x;
            base[1u] = _e186.y;
            base[2u] = _e186.z;
            let _e194 = color0_[3u];
            let _e196 = color1_2[3u];
            base[3u] = (_e194 * _e196);
        }
    }
    let _e199 = base;
    param_20 = _e199.xyz;
    let _e201 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_20));
    base[0u] = _e201.x;
    base[1u] = _e201.y;
    base[2u] = _e201.z;
    if override_type_6_4 {
        let _e210 = unnamed.worldLightParams[1u];
        wetness = clamp(_e210, 0f, 1f);
        let _e214 = unnamed.worldLightParams[2u];
        frost = clamp(_e214, 0f, 1f);
        let _e216 = base;
        luminance = dot(_e216.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e219 = wetness;
        let _e221 = base;
        let _e223 = (_e221.xyz * mix(1f, 0.82f, _e219));
        base[0u] = _e223.x;
        base[1u] = _e223.y;
        base[2u] = _e223.z;
        let _e230 = base;
        let _e232 = luminance;
        let _e234 = luminance;
        let _e236 = luminance;
        let _e238 = frost;
        let _e241 = mix(_e230.xyz, vec3<f32>((_e232 * 0.88f), (_e234 * 0.94f), _e236), vec3((_e238 * 0.55f)));
        base[0u] = _e241.x;
        base[1u] = _e241.y;
        base[2u] = _e241.z;
    }
    let _e250 = unnamed.materialFactors[0u];
    if (_e250 >= 0f) {
        let _e253 = unnamed.materialBaseColor;
        let _e254 = base;
        base = (_e254 * _e253);
    }
    let _e256 = color0_;
    let _e259 = unnamed.emissionRadiance;
    let _e262 = base;
    let _e264 = (_e262.xyz + (_e256.xyz * _e259.xyz));
    base[0u] = _e264.x;
    base[1u] = _e264.y;
    base[2u] = _e264.z;
    let _e271 = wired_advanced_fog_enabled_u0028_();
    if _e271 {
        let _e272 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e272;
        if override_type_6_5 {
            let _e273 = fogAmount;
            let _e275 = base;
            let _e277 = (_e275.xyz * (1f - _e273));
            base[0u] = _e277.x;
            base[1u] = _e277.y;
            base[2u] = _e277.z;
        } else {
            if override_type_6_6 {
                let _e284 = fogAmount;
                let _e286 = base;
                base = (_e286 * (1f - _e284));
            } else {
                if override_type_6_7 {
                    let _e288 = fogAmount;
                    let _e291 = base[3u];
                    base[3u] = (_e291 * (1f - _e288));
                } else {
                    let _e294 = base;
                    let _e297 = unnamed.advancedFogColorDensity;
                    let _e299 = fogAmount;
                    let _e301 = mix(_e294.xyz, _e297.xyz, vec3(_e299));
                    base[0u] = _e301.x;
                    base[1u] = _e301.y;
                    base[2u] = _e301.z;
                }
            }
        }
    } else {
        if override_type_6_8 {
            let _e308 = base;
            let _e311 = fog[3u];
            let _e313 = (_e308.xyz * (1f - _e311));
            base[0u] = _e313.x;
            base[1u] = _e313.y;
            base[2u] = _e313.z;
        } else {
            if override_type_6_9 {
                let _e320 = base;
                let _e322 = fog[3u];
                base = (_e320 * (1f - _e322));
            } else {
                if override_type_6_10 {
                    let _e326 = base[3u];
                    let _e328 = fog[3u];
                    base[3u] = (_e326 * (1f - _e328));
                } else {
                    let _e332 = base;
                    let _e333 = fog;
                    let _e335 = unnamed.fogColor;
                    let _e338 = fog[3u];
                    base = mix(_e332, (_e333 * _e335), vec4(_e338));
                }
            }
        }
    }
    if override_type_6_11 {
        let _e342 = base[3u];
        if (_e342 == 0f) {
            discard;
        }
    } else {
        if override_type_6_12 {
            let _e344 = base;
            let _e346 = base;
            if (dot(_e344.xyz, _e346.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e350 = base;
    out_color = _e350;
    param_21 = 1f;
    let _e351 = base;
    param_22 = _e351;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_21), (&param_22));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
