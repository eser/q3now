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
override override_type_3_1: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_3_2: bool = (acff == 1i);
override override_type_3_3: bool = (acff == 2i);
override override_type_3_4: bool = (acff == 3i);
override override_type_3_5: bool = (acff == 1i);
override override_type_3_6: bool = (acff == 2i);
override override_type_3_7: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_8: bool = (discard_mode == 1i);
override override_type_3_9: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e82 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e82 + 0.5f));
    let _e87 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e89 = fogType;
    let _e92 = fogType;
    return (((_e87 > 0.5f) && (_e89 >= 1i)) && (_e92 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e82 = wired_advanced_fog_enabled_u0028_();
    if !(_e82) {
        return 0f;
    }
    let _e85 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e85, 0.000001f));
    let _e90 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e90 + 0.5f));
    let _e93 = fogType_1;
    if (_e93 == 1i) {
        let _e97 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e97 <= 0f) {
            return 0f;
        }
        let _e99 = viewDepth;
        let _e102 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e99 / _e102), 0f, 1f);
    }
    let _e107 = unnamed.advancedFogColorDensity[3u];
    let _e109 = viewDepth;
    opticalDepth = (max(_e107, 0f) * _e109);
    let _e111 = fogType_1;
    if (_e111 == 2i) {
        let _e113 = opticalDepth;
        return clamp((1f - exp(-(_e113))), 0f, 1f);
    }
    let _e118 = opticalDepth;
    let _e119 = opticalDepth;
    return clamp((1f - exp(-((_e118 * _e119)))), 0f, 1f);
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
        let _e88 = c;
        if (_e88 < 3i) {
            let _e90 = c;
            let _e93 = unnamed.cascadeMVP[_e90];
            let _e94 = (*worldPos);
            p = (_e93 * vec4<f32>(_e94.x, _e94.y, _e94.z, 1f)).xyz;
            let _e102 = p[0u];
            let _e105 = p[1u];
            let _e108 = (max(abs(_e102), abs(_e105)) >= 0.99f);
            phi_325_ = _e108;
            if !(_e108) {
                let _e111 = p[2u];
                phi_325_ = (_e111 <= 0f);
            }
            let _e114 = phi_325_;
            phi_332_ = _e114;
            if !(_e114) {
                let _e117 = p[2u];
                phi_332_ = (_e117 >= 1f);
            }
            let _e120 = phi_332_;
            if _e120 {
                continue;
            }
            let _e121 = c;
            (*outCascade) = _e121;
            let _e122 = p;
            let _e127 = vec2<i32>(((_e122.xy * 128f) + vec2(128f)));
            let _e128 = c;
            xy = vec3<i32>(_e127.x, _e127.y, _e128);
            let _e133 = p[2u];
            let _e134 = c;
            let _e135 = c;
            z = (_e133 - ((1.5f + (f32((_e134 * _e135)) * 2f)) / 8192f));
            let _e142 = xy;
            let _e148 = textureLoad(shadowMap, vec2<i32>(_e142.x, _e142.y), i32(_e142.z), 0i);
            let _e150 = z;
            world = select(1f, 0.88f, (_e148.x < _e150));
            let _e153 = xy;
            let _e154 = (_e153 + vec3<i32>(256i, 0i, 0i));
            let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
            let _e162 = z;
            model = select(1f, 0.48f, (_e160.x < _e162));
            let _e165 = world;
            let _e166 = model;
            return (_e165 * _e166);
        } else {
            break;
        }
        continuing {
            let _e168 = c;
            c = (_e168 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param: vec3<f32>;
    var param_1: f32;
    var param_2: i32;

    let _e85 = (*rgb);
    let _e86 = shadowData_1;
    param = _e86.xyz;
    let _e89 = shadowData_1[3u];
    param_1 = _e89;
    let _e90 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param), (&param_1), (&param_2));
    let _e91 = param_2;
    ignoredCascade = _e91;
    return (_e85 * _e90);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_3: vec3<f32>;
    var param_4: vec2<f32>;

    if override_type_3_ {
        let _e82 = (*rgb_1);
        param_3 = _e82;
        let _e83 = frag_tex_coord0_1;
        param_4 = _e83;
        let _e84 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_3), (&param_4));
        return _e84;
    }
    let _e85 = (*rgb_1);
    return _e85;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e82 = (*rgb_2);
    let _e85 = unnamed.worldLightParams[0u];
    boosted = (_e82 * _e85);
    let _e88 = boosted[0u];
    let _e90 = boosted[1u];
    let _e92 = boosted[2u];
    peak = max(_e88, max(_e90, _e92));
    let _e95 = peak;
    if (_e95 > 1f) {
        let _e97 = peak;
        let _e98 = boosted;
        boosted = (_e98 / vec3(_e97));
    }
    let _e101 = boosted;
    return _e101;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e83 = (*c_1);
    (*c_1) = max(_e83, vec3<f32>(0f, 0f, 0f));
    let _e85 = (*c_1);
    cutoff = (_e85 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e87 = (*c_1);
    lo = (_e87 / vec3(12.92f));
    let _e90 = (*c_1);
    hi = pow(((_e90 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e95 = hi;
    let _e96 = lo;
    let _e97 = cutoff;
    return mix(_e95, _e96, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e97));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e85 = (*role);
    let _e87 = (*role);
    let _e92 = unnamed.packed_indices[(_e85 / 4u)][(_e87 % 4u)];
    let _e95 = (*role);
    let _e97 = (*role);
    let _e102 = unnamed.packed_indices[(_e95 / 4u)][(_e97 % 4u)];
    let _e107 = (*uv);
    let _e108 = textureSample(wired_bindless_images[(_e92 & 4095u)], wired_bindless_samplers[((_e102 >> bitcast<u32>(12i)) & 255u)], _e107);
    c_2 = _e108;
    let _e109 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e109))) == 0i) {
        let _e114 = c_2;
        param_5 = _e114.xyz;
        let _e116 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e116.x;
        c_2[1u] = _e116.y;
        c_2[2u] = _e116.z;
    }
    let _e123 = (*slot);
    if (lightmap_slot == (_e123 + 1i)) {
        let _e126 = c_2;
        param_6 = _e126.xyz;
        let _e128 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e128.x;
        c_2[1u] = _e128.y;
        c_2[2u] = _e128.z;
    }
    let _e135 = c_2;
    return _e135;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_7: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_8: u32;
    var param_9: vec2<f32>;
    var param_10: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_11: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;

    let _e96 = unnamed.packed_indices[0i][3u];
    let _e102 = unnamed.packed_indices[0i][3u];
    let _e107 = fog_tex_coord_1;
    let _e108 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e102 >> bitcast<u32>(12i)) & 255u)], _e107);
    fog = _e108;
    let _e109 = frag_color0In_1;
    param_7 = _e109.xyz;
    let _e111 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e113 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e111.x, _e111.y, _e111.z, _e113);
    param_8 = 0u;
    let _e118 = frag_tex_coord0_1;
    param_9 = _e118;
    param_10 = 0i;
    let _e119 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor0_ = _e119;
    let _e120 = sampledColor0_;
    let _e121 = frag_color0_;
    color0_ = (_e120 * _e121);
    let _e123 = color0_;
    base = _e123;
    let _e124 = color0_;
    base = _e124;
    let _e125 = base;
    param_11 = _e125.xyz;
    let _e127 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_11));
    base[0u] = _e127.x;
    base[1u] = _e127.y;
    base[2u] = _e127.z;
    if override_type_3_1 {
        let _e136 = unnamed.worldLightParams[1u];
        wetness = clamp(_e136, 0f, 1f);
        let _e140 = unnamed.worldLightParams[2u];
        frost = clamp(_e140, 0f, 1f);
        let _e142 = base;
        luminance = dot(_e142.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e145 = wetness;
        let _e147 = base;
        let _e149 = (_e147.xyz * mix(1f, 0.82f, _e145));
        base[0u] = _e149.x;
        base[1u] = _e149.y;
        base[2u] = _e149.z;
        let _e156 = base;
        let _e158 = luminance;
        let _e160 = luminance;
        let _e162 = luminance;
        let _e164 = frost;
        let _e167 = mix(_e156.xyz, vec3<f32>((_e158 * 0.88f), (_e160 * 0.94f), _e162), vec3((_e164 * 0.55f)));
        base[0u] = _e167.x;
        base[1u] = _e167.y;
        base[2u] = _e167.z;
    }
    let _e176 = unnamed.materialFactors[0u];
    if (_e176 >= 0f) {
        let _e179 = unnamed.materialBaseColor;
        let _e180 = base;
        base = (_e180 * _e179);
    }
    let _e182 = color0_;
    let _e185 = unnamed.emissionRadiance;
    let _e188 = base;
    let _e190 = (_e188.xyz + (_e182.xyz * _e185.xyz));
    base[0u] = _e190.x;
    base[1u] = _e190.y;
    base[2u] = _e190.z;
    let _e197 = wired_advanced_fog_enabled_u0028_();
    if _e197 {
        let _e198 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e198;
        if override_type_3_2 {
            let _e199 = fogAmount;
            let _e201 = base;
            let _e203 = (_e201.xyz * (1f - _e199));
            base[0u] = _e203.x;
            base[1u] = _e203.y;
            base[2u] = _e203.z;
        } else {
            if override_type_3_3 {
                let _e210 = fogAmount;
                let _e212 = base;
                base = (_e212 * (1f - _e210));
            } else {
                if override_type_3_4 {
                    let _e214 = fogAmount;
                    let _e217 = base[3u];
                    base[3u] = (_e217 * (1f - _e214));
                } else {
                    let _e220 = base;
                    let _e223 = unnamed.advancedFogColorDensity;
                    let _e225 = fogAmount;
                    let _e227 = mix(_e220.xyz, _e223.xyz, vec3(_e225));
                    base[0u] = _e227.x;
                    base[1u] = _e227.y;
                    base[2u] = _e227.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e234 = base;
            let _e237 = fog[3u];
            let _e239 = (_e234.xyz * (1f - _e237));
            base[0u] = _e239.x;
            base[1u] = _e239.y;
            base[2u] = _e239.z;
        } else {
            if override_type_3_6 {
                let _e246 = base;
                let _e248 = fog[3u];
                base = (_e246 * (1f - _e248));
            } else {
                if override_type_3_7 {
                    let _e252 = base[3u];
                    let _e254 = fog[3u];
                    base[3u] = (_e252 * (1f - _e254));
                } else {
                    let _e258 = base;
                    let _e259 = fog;
                    let _e261 = unnamed.fogColor;
                    let _e264 = fog[3u];
                    base = mix(_e258, (_e259 * _e261), vec4(_e264));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e268 = base[3u];
        if (_e268 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e270 = base;
            let _e272 = base;
            if (dot(_e270.xyz, _e272.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e276 = base;
    out_color = _e276;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e11 = out_color;
    return _e11;
}
