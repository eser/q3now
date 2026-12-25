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
    _pad_to_fog_light: array<vec4<f32>, 18>,
    fogLamp: vec4<f32>,
    fogRgb: vec4<f32>,
    fogMaskA: vec4<f32>,
    fogMaskB: vec4<f32>,
    _pad_to_packed_indices: array<vec4<f32>, 4>,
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
@id(0) override alpha_test_func: i32 = 0i;
override override_type_5_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_5_1: bool = (alpha_test_func == 2i);
override override_type_5_2: bool = (alpha_test_func == 3i);
override override_type_5_3: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_4: bool = (discard_mode == 1i);
override override_type_5_5: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> modelPosition_1: vec3<f32>;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e69 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e69 + 0.5f));
    let _e74 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e76 = fogType;
    let _e79 = fogType;
    return (((_e74 > 0.5f) && (_e76 >= 1i)) && (_e79 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e69 = wired_advanced_fog_enabled_u0028_();
    if !(_e69) {
        return 0f;
    }
    let _e72 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e72, 0.000001f));
    let _e77 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e77 + 0.5f));
    let _e80 = fogType_1;
    if (_e80 == 1i) {
        let _e84 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e84 <= 0f) {
            return 0f;
        }
        let _e86 = viewDepth;
        let _e89 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e86 / _e89), 0f, 1f);
    }
    let _e94 = unnamed.advancedFogColorDensity[3u];
    let _e96 = viewDepth;
    opticalDepth = (max(_e94, 0f) * _e96);
    let _e98 = fogType_1;
    if (_e98 == 2i) {
        let _e100 = opticalDepth;
        return clamp((1f - exp(-(_e100))), 0f, 1f);
    }
    let _e105 = opticalDepth;
    let _e106 = opticalDepth;
    return clamp((1f - exp(-((_e105 * _e106)))), 0f, 1f);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e74 = (*position);
    let _e75 = (*anchor);
    delta = (_e74 - _e75.xyz);
    let _e78 = (*axis);
    let _e79 = (*normal);
    facing = max(dot(_e78, _e79), 0f);
    let _e82 = facing;
    let _e83 = delta;
    let _e84 = delta;
    let _e87 = (*anchor)[3u];
    w = (_e82 / (1f + (dot(_e83, _e84) * _e87)));
    let _e91 = (*irradiance);
    let _e96 = w;
    let _e97 = w;
    return (vec4<f32>(_e91.x, _e91.y, _e91.z, 1f) * (_e96 * _e97));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e69 = (*rgb);
    let _e72 = unnamed.worldLightParams[0u];
    boosted = (_e69 * _e72);
    let _e75 = boosted[0u];
    let _e77 = boosted[1u];
    let _e79 = boosted[2u];
    peak = max(_e75, max(_e77, _e79));
    let _e82 = peak;
    if (_e82 > 1f) {
        let _e84 = peak;
        let _e85 = boosted;
        boosted = (_e85 / vec3(_e84));
    }
    let _e88 = boosted;
    return _e88;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e70 = (*c);
    (*c) = max(_e70, vec3<f32>(0f, 0f, 0f));
    let _e72 = (*c);
    cutoff = (_e72 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e74 = (*c);
    lo = (_e74 / vec3(12.92f));
    let _e77 = (*c);
    hi = pow(((_e77 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e82 = hi;
    let _e83 = lo;
    let _e84 = cutoff;
    return mix(_e82, _e83, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e84));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e72 = (*role);
    let _e74 = (*role);
    let _e79 = unnamed.packed_indices[(_e72 / 4u)][(_e74 % 4u)];
    let _e82 = (*role);
    let _e84 = (*role);
    let _e89 = unnamed.packed_indices[(_e82 / 4u)][(_e84 % 4u)];
    let _e94 = (*uv);
    let _e95 = textureSample(wired_bindless_images[(_e79 & 4095u)], wired_bindless_samplers[((_e89 >> bitcast<u32>(12i)) & 255u)], _e94);
    c_1 = _e95;
    let _e96 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e96))) == 0i) {
        let _e101 = c_1;
        param = _e101.xyz;
        let _e103 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e103.x;
        c_1[1u] = _e103.y;
        c_1[2u] = _e103.z;
    }
    let _e110 = (*slot);
    if (lightmap_slot == (_e110 + 1i)) {
        let _e113 = c_1;
        param_1 = _e113.xyz;
        let _e115 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e115.x;
        c_1[1u] = _e115.y;
        c_1[2u] = _e115.z;
    }
    let _e122 = c_1;
    return _e122;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_2: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_3: u32;
    var param_4: vec2<f32>;
    var param_5: i32;
    var color0_: vec4<f32>;
    var basis: mat3x3<f32>;
    var position_1: vec3<f32>;
    var n: vec3<f32>;
    var gi: vec4<f32>;
    var i: i32;
    var param_6: vec4<f32>;
    var param_7: vec3<f32>;
    var param_8: vec3<f32>;
    var param_9: vec3<f32>;
    var param_10: vec3<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var phi_506_: bool;

    let _e88 = frag_color0In_1;
    param_2 = _e88.xyz;
    let _e90 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e92 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e90.x, _e90.y, _e90.z, _e92);
    param_3 = 0u;
    let _e97 = frag_tex_coord0_1;
    param_4 = _e97;
    param_5 = 0i;
    let _e98 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e98;
    let _e99 = sampledColor0_;
    let _e100 = frag_color0_;
    color0_ = (_e99 * _e100);
    let _e104 = unnamed.emissionRadiance[3u];
    if (_e104 == 1f) {
        let _e108 = unnamed._pad_to_fog_light[13i];
        let _e109 = _e108.xyz;
        let _e112 = unnamed._pad_to_fog_light[14i];
        let _e113 = _e112.xyz;
        let _e116 = unnamed._pad_to_fog_light[15i];
        let _e117 = _e116.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e109.x, _e109.y, _e109.z), vec3<f32>(_e113.x, _e113.y, _e113.z), vec3<f32>(_e117.x, _e117.y, _e117.z));
        let _e131 = basis;
        let _e132 = modelPosition_1;
        position_1 = (_e131 * _e132);
        let _e134 = position_1;
        let _e135 = dpdx(_e134);
        let _e136 = position_1;
        let _e137 = dpdy(_e136);
        n = cross(_e135, _e137);
        let _e139 = n;
        let _e140 = n;
        let _e144 = n;
        n = (_e144 * inverseSqrt(max(dot(_e139, _e140), 0.00000000000000000001f)));
        let _e146 = n;
        let _e149 = unnamed._pad_to_fog_light[16i];
        let _e151 = position_1;
        if (dot(_e146, (_e149.xyz - _e151)) < 0f) {
            let _e155 = n;
            n = -(_e155);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i = 1i;
        loop {
            let _e157 = i;
            if (_e157 < 13i) {
                let _e159 = i;
                let _e163 = unnamed._pad_to_fog_light[_e159][3u];
                if (_e163 <= 0f) {
                    break;
                }
                let _e165 = i;
                let _e166 = i;
                let _e168 = i;
                let _e172 = unnamed._pad_to_fog_light[_e165];
                param_6 = _e172;
                let _e175 = unnamed._pad_to_fog_light[(_e166 + 1i)];
                param_7 = _e175.xyz;
                let _e179 = unnamed._pad_to_fog_light[(_e168 + 2i)];
                param_8 = _e179.xyz;
                let _e181 = position_1;
                param_9 = _e181;
                let _e182 = n;
                param_10 = _e182;
                let _e183 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_6), (&param_7), (&param_8), (&param_9), (&param_10));
                let _e184 = gi;
                gi = (_e184 + _e183);
                continue;
            } else {
                break;
            }
            continuing {
                let _e186 = i;
                i = (_e186 + 3i);
            }
        }
        let _e188 = sampledColor0_;
        let _e190 = gi;
        let _e194 = gi[3u];
        let _e198 = color0_;
        let _e200 = (_e198.xyz + ((_e188.xyz * _e190.xyz) / vec3(max(1f, _e194))));
        color0_[0u] = _e200.x;
        color0_[1u] = _e200.y;
        color0_[2u] = _e200.z;
    }
    let _e207 = color0_;
    base = _e207;
    if override_type_5_ {
        let _e209 = color0_[3u];
        if (_e209 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_1 {
            let _e212 = color0_[3u];
            if (_e212 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_2 {
                let _e215 = color0_[3u];
                if (_e215 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e217 = color0_;
    base = _e217;
    phi_506_ = override_type_5_3;
    if override_type_5_3 {
        let _e219 = unnamed.worldLightParams;
        phi_506_ = any((_e219.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e224 = phi_506_;
    if _e224 {
        let _e227 = unnamed.worldLightParams[1u];
        wetness = clamp(_e227, 0f, 1f);
        let _e231 = unnamed.worldLightParams[2u];
        frost = clamp(_e231, 0f, 1f);
        let _e233 = base;
        luminance = dot(_e233.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e236 = wetness;
        let _e238 = base;
        let _e240 = (_e238.xyz * mix(1f, 0.82f, _e236));
        base[0u] = _e240.x;
        base[1u] = _e240.y;
        base[2u] = _e240.z;
        let _e247 = base;
        let _e249 = luminance;
        let _e251 = luminance;
        let _e253 = luminance;
        let _e255 = frost;
        let _e258 = mix(_e247.xyz, vec3<f32>((_e249 * 0.88f), (_e251 * 0.94f), _e253), vec3((_e255 * 0.55f)));
        base[0u] = _e258.x;
        base[1u] = _e258.y;
        base[2u] = _e258.z;
    }
    let _e267 = unnamed.materialFactors[0u];
    if (_e267 >= 0f) {
        let _e270 = unnamed.materialBaseColor;
        let _e271 = base;
        base = (_e271 * _e270);
    }
    let _e273 = color0_;
    let _e276 = unnamed.emissionRadiance;
    let _e279 = base;
    let _e281 = (_e279.xyz + (_e273.xyz * _e276.xyz));
    base[0u] = _e281.x;
    base[1u] = _e281.y;
    base[2u] = _e281.z;
    let _e288 = wired_advanced_fog_enabled_u0028_();
    if _e288 {
        let _e289 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e289;
        let _e290 = base;
        let _e293 = unnamed.advancedFogColorDensity;
        let _e295 = fogAmount;
        let _e297 = mix(_e290.xyz, _e293.xyz, vec3(_e295));
        base[0u] = _e297.x;
        base[1u] = _e297.y;
        base[2u] = _e297.z;
    }
    if override_type_5_4 {
        let _e305 = base[3u];
        if (_e305 == 0f) {
            discard;
        }
    } else {
        if override_type_5_5 {
            let _e307 = base;
            let _e309 = base;
            if (dot(_e307.xyz, _e309.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e313 = base;
    out_color = _e313;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    main_1();
    let _e9 = out_color;
    return _e9;
}
