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
@id(10) override acff: i32 = 0i;
override override_type_6_11: bool = (acff == 1i);
override override_type_6_12: bool = (acff == 2i);
override override_type_6_13: bool = (acff == 3i);
override override_type_6_14: bool = (acff == 1i);
override override_type_6_15: bool = (acff == 2i);
override override_type_6_16: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_17: bool = (discard_mode == 1i);
override override_type_6_18: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e107 = (*sceneColor)[0u];
    let _e109 = (*sceneColor)[1u];
    let _e111 = (*sceneColor)[2u];
    let _e116 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e107, max(_e109, _e111)), 0f, 1f), 0f, 0f, clamp(_e116, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e107 + 0.5f));
    let _e112 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e114 = fogType;
    let _e117 = fogType;
    return (((_e112 > 0.5f) && (_e114 >= 1i)) && (_e117 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e107 = wired_advanced_fog_enabled_u0028_();
    if !(_e107) {
        return 0f;
    }
    let _e110 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e110, 0.000001f));
    let _e115 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e115 + 0.5f));
    let _e118 = fogType_1;
    if (_e118 == 1i) {
        let _e122 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e122 <= 0f) {
            return 0f;
        }
        let _e124 = viewDepth;
        let _e127 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e124 / _e127), 0f, 1f);
    }
    let _e132 = unnamed.advancedFogColorDensity[3u];
    let _e134 = viewDepth;
    opticalDepth = (max(_e132, 0f) * _e134);
    let _e136 = fogType_1;
    if (_e136 == 2i) {
        let _e138 = opticalDepth;
        return clamp((1f - exp(-(_e138))), 0f, 1f);
    }
    let _e143 = opticalDepth;
    let _e144 = opticalDepth;
    return clamp((1f - exp(-((_e143 * _e144)))), 0f, 1f);
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var world: f32;
    var gap: f32;
    var phi_343_: bool;

    let _e111 = (*receiver);
    let _e112 = (*bias);
    z = (_e111 - _e112);
    let _e114 = (*worldDepth);
    let _e115 = z;
    world = select(1f, 0.88f, (_e114 < _e115));
    let _e118 = (*modelDepth);
    let _e119 = z;
    let _e120 = (_e118 >= _e119);
    phi_343_ = _e120;
    if !(_e120) {
        let _e122 = (*worldDepth);
        let _e123 = (*modelDepth);
        let _e125 = (*worldDepth);
        let _e126 = z;
        phi_343_ = ((_e122 > _e123) && (_e125 < _e126));
    }
    let _e130 = phi_343_;
    if _e130 {
        let _e131 = world;
        return _e131;
    }
    let _e132 = (*receiver);
    let _e133 = (*modelDepth);
    gap = ((_e132 - _e133) * 8192f);
    let _e136 = world;
    let _e137 = gap;
    return (_e136 * (0.48f + (0.52f * smoothstep(80f, 112f, _e137))));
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
        let _e116 = c;
        if (_e116 < 3i) {
            let _e118 = c;
            let _e121 = unnamed.cascadeMVP[_e118];
            let _e122 = (*worldPos);
            p = (_e121 * vec4<f32>(_e122.x, _e122.y, _e122.z, 1f)).xyz;
            let _e130 = p[0u];
            let _e133 = p[1u];
            let _e136 = (max(abs(_e130), abs(_e133)) >= 0.99f);
            phi_402_ = _e136;
            if !(_e136) {
                let _e139 = p[2u];
                phi_402_ = (_e139 <= 0f);
            }
            let _e142 = phi_402_;
            phi_409_ = _e142;
            if !(_e142) {
                let _e145 = p[2u];
                phi_409_ = (_e145 >= 1f);
            }
            let _e148 = phi_409_;
            if _e148 {
                continue;
            }
            let _e149 = c;
            (*outCascade) = _e149;
            let _e150 = p;
            let _e155 = vec2<i32>(((_e150.xy * 128f) + vec2(128f)));
            let _e156 = c;
            xy = vec3<i32>(_e155.x, _e155.y, _e156);
            let _e160 = xy;
            let _e166 = textureLoad(shadowMap, vec2<i32>(_e160.x, _e160.y), i32(_e160.z), 0i);
            world_1 = _e166.x;
            let _e168 = xy;
            let _e169 = (_e168 + vec3<i32>(256i, 0i, 0i));
            let _e175 = textureLoad(shadowMap, vec2<i32>(_e169.x, _e169.y), i32(_e169.z), 0i);
            model = _e175.x;
            let _e177 = c;
            let _e178 = c;
            let _e184 = world_1;
            param = _e184;
            let _e185 = model;
            param_1 = _e185;
            let _e187 = p[2u];
            param_2 = _e187;
            param_3 = ((1.5f + (f32((_e177 * _e178)) * 2f)) / 8192f);
            let _e188 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
            return _e188;
        } else {
            break;
        }
        continuing {
            let _e189 = c;
            c = (_e189 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_4: vec3<f32>;
    var param_5: f32;
    var param_6: i32;

    let _e110 = (*rgb);
    let _e111 = shadowData_1;
    param_4 = _e111.xyz;
    let _e114 = shadowData_1[3u];
    param_5 = _e114;
    let _e115 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_4), (&param_5), (&param_6));
    let _e116 = param_6;
    ignoredCascade = _e116;
    return (_e110 * _e115);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_7: vec3<f32>;
    var param_8: vec2<f32>;
    var param_9: vec3<f32>;
    var param_10: vec2<f32>;

    if override_type_6_ {
        let _e109 = (*rgb_1);
        param_7 = _e109;
        let _e110 = frag_tex_coord0_1;
        param_8 = _e110;
        let _e111 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_7), (&param_8));
        return _e111;
    }
    if override_type_6_1 {
        let _e112 = (*rgb_1);
        param_9 = _e112;
        let _e113 = frag_tex_coord1_1;
        param_10 = _e113;
        let _e114 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_9), (&param_10));
        return _e114;
    }
    let _e115 = (*rgb_1);
    return _e115;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e107 = (*rgb_2);
    let _e110 = unnamed.worldLightParams[0u];
    boosted = (_e107 * _e110);
    let _e113 = boosted[0u];
    let _e115 = boosted[1u];
    let _e117 = boosted[2u];
    peak = max(_e113, max(_e115, _e117));
    let _e120 = peak;
    if (_e120 > 1f) {
        let _e122 = peak;
        let _e123 = boosted;
        boosted = (_e123 / vec3(_e122));
    }
    let _e126 = boosted;
    return _e126;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e108 = (*c_1);
    (*c_1) = max(_e108, vec3<f32>(0f, 0f, 0f));
    let _e110 = (*c_1);
    cutoff = (_e110 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e112 = (*c_1);
    lo = (_e112 / vec3(12.92f));
    let _e115 = (*c_1);
    hi = pow(((_e115 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e120 = hi;
    let _e121 = lo;
    let _e122 = cutoff;
    return mix(_e120, _e121, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e122));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_11: vec3<f32>;
    var param_12: vec3<f32>;

    let _e110 = (*role);
    let _e112 = (*role);
    let _e117 = unnamed.packed_indices[(_e110 / 4u)][(_e112 % 4u)];
    let _e120 = (*role);
    let _e122 = (*role);
    let _e127 = unnamed.packed_indices[(_e120 / 4u)][(_e122 % 4u)];
    let _e132 = (*uv);
    let _e133 = textureSample(wired_bindless_images[(_e117 & 4095u)], wired_bindless_samplers[((_e127 >> bitcast<u32>(12i)) & 255u)], _e132);
    c_2 = _e133;
    let _e134 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e134))) == 0i) {
        let _e139 = c_2;
        param_11 = _e139.xyz;
        let _e141 = sRGBToLinear_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e141.x;
        c_2[1u] = _e141.y;
        c_2[2u] = _e141.z;
    }
    let _e148 = (*slot);
    if (lightmap_slot == (_e148 + 1i)) {
        let _e151 = c_2;
        param_12 = _e151.xyz;
        let _e153 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_12));
        c_2[0u] = _e153.x;
        c_2[1u] = _e153.y;
        c_2[2u] = _e153.z;
    }
    let _e160 = c_2;
    return _e160;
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
    var param_22: f32;
    var param_23: vec4<f32>;

    let _e136 = unnamed.packed_indices[0i][3u];
    let _e142 = unnamed.packed_indices[0i][3u];
    let _e147 = fog_tex_coord_1;
    let _e148 = textureSample(wired_bindless_images[(_e136 & 4095u)], wired_bindless_samplers[((_e142 >> bitcast<u32>(12i)) & 255u)], _e147);
    fog = _e148;
    let _e149 = frag_color0In_1;
    param_13 = _e149.xyz;
    let _e151 = sRGBToLinear_u0028_vf3_u003b((&param_13));
    let _e153 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e151.x, _e151.y, _e151.z, _e153);
    let _e158 = frag_color1In_1;
    param_14 = _e158.xyz;
    let _e160 = sRGBToLinear_u0028_vf3_u003b((&param_14));
    let _e162 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e160.x, _e160.y, _e160.z, _e162);
    param_15 = 0u;
    let _e167 = frag_tex_coord0_1;
    param_16 = _e167;
    param_17 = 0i;
    let _e168 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_15), (&param_16), (&param_17));
    sampledColor0_ = _e168;
    param_18 = 1u;
    let _e169 = frag_tex_coord1_1;
    param_19 = _e169;
    param_20 = 1i;
    let _e170 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_18), (&param_19), (&param_20));
    sampledColor1_ = _e170;
    let _e171 = sampledColor0_;
    let _e172 = frag_color0_;
    color0_ = (_e171 * _e172);
    if override_type_6_4 {
        let _e174 = sampledColor1_;
        let _e175 = frag_color1_;
        color1_ = (_e174 * _e175);
        let _e177 = color0_;
        let _e179 = color1_;
        let _e181 = (_e177.xyz + _e179.xyz);
        let _e183 = color0_[3u];
        let _e185 = color1_[3u];
        base = vec4<f32>(_e181.x, _e181.y, _e181.z, (_e183 * _e185));
    } else {
        if override_type_6_5 {
            let _e191 = sampledColor1_;
            let _e192 = frag_color1_;
            color1_1 = (_e191 * _e192);
            let _e195 = color0_[3u];
            let _e196 = color0_;
            color0_ = (_e196 * _e195);
            let _e199 = color1_1[3u];
            let _e200 = color1_1;
            color1_1 = (_e200 * _e199);
            let _e202 = color0_;
            let _e204 = color1_1;
            let _e206 = (_e202.xyz + _e204.xyz);
            let _e208 = color0_[3u];
            let _e210 = color1_1[3u];
            base = vec4<f32>(_e206.x, _e206.y, _e206.z, (_e208 * _e210));
        } else {
            if override_type_6_6 {
                let _e216 = sampledColor1_;
                let _e217 = frag_color1_;
                color1_2 = (_e216 * _e217);
                let _e220 = color0_[3u];
                let _e222 = color0_;
                color0_ = (_e222 * (1f - _e220));
                let _e225 = color1_2[3u];
                let _e227 = color1_2;
                color1_2 = (_e227 * (1f - _e225));
                let _e229 = color0_;
                let _e231 = color1_2;
                let _e233 = (_e229.xyz + _e231.xyz);
                let _e235 = color0_[3u];
                let _e237 = color1_2[3u];
                base = vec4<f32>(_e233.x, _e233.y, _e233.z, (_e235 * _e237));
            } else {
                if override_type_6_7 {
                    let _e243 = sampledColor1_;
                    let _e244 = frag_color1_;
                    color1_3 = (_e243 * _e244);
                    let _e246 = color0_;
                    let _e247 = color1_3;
                    let _e249 = color1_3[3u];
                    base = mix(_e246, _e247, vec4(_e249));
                } else {
                    if override_type_6_8 {
                        let _e252 = sampledColor1_;
                        let _e253 = frag_color1_;
                        color1_4 = (_e252 * _e253);
                        let _e255 = color1_4;
                        let _e256 = color0_;
                        let _e258 = color1_4[3u];
                        base = mix(_e255, _e256, vec4(_e258));
                    } else {
                        if override_type_6_9 {
                            let _e261 = sampledColor1_;
                            let _e262 = frag_color1_;
                            color1_5 = (_e261 * _e262);
                            let _e264 = color1_5;
                            let _e266 = color1_5[3u];
                            let _e269 = color0_;
                            base = ((_e264 + vec4(_e266)) * _e269);
                        } else {
                            let _e271 = sampledColor1_;
                            let _e272 = frag_color1_;
                            color1_6 = (_e271 * _e272);
                            let _e274 = color0_;
                            let _e276 = color1_6;
                            let _e278 = (_e274.xyz * _e276.xyz);
                            base[0u] = _e278.x;
                            base[1u] = _e278.y;
                            base[2u] = _e278.z;
                            let _e286 = color0_[3u];
                            let _e288 = color1_6[3u];
                            base[3u] = (_e286 * _e288);
                        }
                    }
                }
            }
        }
    }
    let _e291 = base;
    param_21 = _e291.xyz;
    let _e293 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_21));
    base[0u] = _e293.x;
    base[1u] = _e293.y;
    base[2u] = _e293.z;
    if override_type_6_10 {
        let _e302 = unnamed.worldLightParams[1u];
        wetness = clamp(_e302, 0f, 1f);
        let _e306 = unnamed.worldLightParams[2u];
        frost = clamp(_e306, 0f, 1f);
        let _e308 = base;
        luminance = dot(_e308.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e311 = wetness;
        let _e313 = base;
        let _e315 = (_e313.xyz * mix(1f, 0.82f, _e311));
        base[0u] = _e315.x;
        base[1u] = _e315.y;
        base[2u] = _e315.z;
        let _e322 = base;
        let _e324 = luminance;
        let _e326 = luminance;
        let _e328 = luminance;
        let _e330 = frost;
        let _e333 = mix(_e322.xyz, vec3<f32>((_e324 * 0.88f), (_e326 * 0.94f), _e328), vec3((_e330 * 0.55f)));
        base[0u] = _e333.x;
        base[1u] = _e333.y;
        base[2u] = _e333.z;
    }
    let _e342 = unnamed.materialFactors[0u];
    if (_e342 >= 0f) {
        let _e345 = unnamed.materialBaseColor;
        let _e346 = base;
        base = (_e346 * _e345);
    }
    let _e348 = color0_;
    let _e351 = unnamed.emissionRadiance;
    let _e354 = base;
    let _e356 = (_e354.xyz + (_e348.xyz * _e351.xyz));
    base[0u] = _e356.x;
    base[1u] = _e356.y;
    base[2u] = _e356.z;
    let _e363 = wired_advanced_fog_enabled_u0028_();
    if _e363 {
        let _e364 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e364;
        if override_type_6_11 {
            let _e365 = fogAmount;
            let _e367 = base;
            let _e369 = (_e367.xyz * (1f - _e365));
            base[0u] = _e369.x;
            base[1u] = _e369.y;
            base[2u] = _e369.z;
        } else {
            if override_type_6_12 {
                let _e376 = fogAmount;
                let _e378 = base;
                base = (_e378 * (1f - _e376));
            } else {
                if override_type_6_13 {
                    let _e380 = fogAmount;
                    let _e383 = base[3u];
                    base[3u] = (_e383 * (1f - _e380));
                } else {
                    let _e386 = base;
                    let _e389 = unnamed.advancedFogColorDensity;
                    let _e391 = fogAmount;
                    let _e393 = mix(_e386.xyz, _e389.xyz, vec3(_e391));
                    base[0u] = _e393.x;
                    base[1u] = _e393.y;
                    base[2u] = _e393.z;
                }
            }
        }
    } else {
        if override_type_6_14 {
            let _e400 = base;
            let _e403 = fog[3u];
            let _e405 = (_e400.xyz * (1f - _e403));
            base[0u] = _e405.x;
            base[1u] = _e405.y;
            base[2u] = _e405.z;
        } else {
            if override_type_6_15 {
                let _e412 = base;
                let _e414 = fog[3u];
                base = (_e412 * (1f - _e414));
            } else {
                if override_type_6_16 {
                    let _e418 = base[3u];
                    let _e420 = fog[3u];
                    base[3u] = (_e418 * (1f - _e420));
                } else {
                    let _e424 = base;
                    let _e425 = fog;
                    let _e427 = unnamed.fogColor;
                    let _e430 = fog[3u];
                    base = mix(_e424, (_e425 * _e427), vec4(_e430));
                }
            }
        }
    }
    if override_type_6_17 {
        let _e434 = base[3u];
        if (_e434 == 0f) {
            discard;
        }
    } else {
        if override_type_6_18 {
            let _e436 = base;
            let _e438 = base;
            if (dot(_e436.xyz, _e438.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e442 = base;
    out_color = _e442;
    param_22 = 1f;
    let _e443 = base;
    param_23 = _e443;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_22), (&param_23));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
