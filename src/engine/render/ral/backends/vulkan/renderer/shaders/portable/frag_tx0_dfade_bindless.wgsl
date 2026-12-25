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
@id(11) override depth_fade_scale: f32 = 2f;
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

    let _e71 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e71 + 0.5f));
    let _e76 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e78 = fogType;
    let _e81 = fogType;
    return (((_e76 > 0.5f) && (_e78 >= 1i)) && (_e81 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e71 = wired_advanced_fog_enabled_u0028_();
    if !(_e71) {
        return 0f;
    }
    let _e74 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e74, 0.000001f));
    let _e79 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e79 + 0.5f));
    let _e82 = fogType_1;
    if (_e82 == 1i) {
        let _e86 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e86 <= 0f) {
            return 0f;
        }
        let _e88 = viewDepth;
        let _e91 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e88 / _e91), 0f, 1f);
    }
    let _e96 = unnamed.advancedFogColorDensity[3u];
    let _e98 = viewDepth;
    opticalDepth = (max(_e96, 0f) * _e98);
    let _e100 = fogType_1;
    if (_e100 == 2i) {
        let _e102 = opticalDepth;
        return clamp((1f - exp(-(_e102))), 0f, 1f);
    }
    let _e107 = opticalDepth;
    let _e108 = opticalDepth;
    return clamp((1f - exp(-((_e107 * _e108)))), 0f, 1f);
}

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e76 = (*position);
    let _e77 = (*anchor);
    delta = (_e76 - _e77.xyz);
    let _e80 = (*axis);
    let _e81 = (*normal);
    facing = max(dot(_e80, _e81), 0f);
    let _e84 = facing;
    let _e85 = delta;
    let _e86 = delta;
    let _e89 = (*anchor)[3u];
    w = (_e84 / (1f + (dot(_e85, _e86) * _e89)));
    let _e93 = (*irradiance);
    let _e98 = w;
    let _e99 = w;
    return (vec4<f32>(_e93.x, _e93.y, _e93.z, 1f) * (_e98 * _e99));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e71 = (*rgb);
    let _e74 = unnamed.worldLightParams[0u];
    boosted = (_e71 * _e74);
    let _e77 = boosted[0u];
    let _e79 = boosted[1u];
    let _e81 = boosted[2u];
    peak = max(_e77, max(_e79, _e81));
    let _e84 = peak;
    if (_e84 > 1f) {
        let _e86 = peak;
        let _e87 = boosted;
        boosted = (_e87 / vec3(_e86));
    }
    let _e90 = boosted;
    return _e90;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e72 = (*c);
    (*c) = max(_e72, vec3<f32>(0f, 0f, 0f));
    let _e74 = (*c);
    cutoff = (_e74 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e76 = (*c);
    lo = (_e76 / vec3(12.92f));
    let _e79 = (*c);
    hi = pow(((_e79 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e84 = hi;
    let _e85 = lo;
    let _e86 = cutoff;
    return mix(_e84, _e85, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e86));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e74 = (*role);
    let _e76 = (*role);
    let _e81 = unnamed.packed_indices[(_e74 / 4u)][(_e76 % 4u)];
    let _e84 = (*role);
    let _e86 = (*role);
    let _e91 = unnamed.packed_indices[(_e84 / 4u)][(_e86 % 4u)];
    let _e96 = (*uv);
    let _e97 = textureSample(wired_bindless_images[(_e81 & 4095u)], wired_bindless_samplers[((_e91 >> bitcast<u32>(12i)) & 255u)], _e96);
    c_1 = _e97;
    let _e98 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e98))) == 0i) {
        let _e103 = c_1;
        param = _e103.xyz;
        let _e105 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_1[0u] = _e105.x;
        c_1[1u] = _e105.y;
        c_1[2u] = _e105.z;
    }
    let _e112 = (*slot);
    if (lightmap_slot == (_e112 + 1i)) {
        let _e115 = c_1;
        param_1 = _e115.xyz;
        let _e117 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_1[0u] = _e117.x;
        c_1[1u] = _e117.y;
        c_1[2u] = _e117.z;
    }
    let _e124 = c_1;
    return _e124;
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
    var screenUV: vec2<f32>;
    var sceneDepth: f32;
    var fragDepth: f32;
    var depthDiff: f32;
    var fadeFactor: f32;
    var phi_506_: bool;

    let _e95 = frag_color0In_1;
    param_2 = _e95.xyz;
    let _e97 = sRGBToLinear_u0028_vf3_u003b((&param_2));
    let _e99 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e97.x, _e97.y, _e97.z, _e99);
    param_3 = 0u;
    let _e104 = frag_tex_coord0_1;
    param_4 = _e104;
    param_5 = 0i;
    let _e105 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_3), (&param_4), (&param_5));
    sampledColor0_ = _e105;
    let _e106 = sampledColor0_;
    let _e107 = frag_color0_;
    color0_ = (_e106 * _e107);
    let _e111 = unnamed.emissionRadiance[3u];
    if (_e111 == 1f) {
        let _e115 = unnamed._pad_to_fog_light[13i];
        let _e116 = _e115.xyz;
        let _e119 = unnamed._pad_to_fog_light[14i];
        let _e120 = _e119.xyz;
        let _e123 = unnamed._pad_to_fog_light[15i];
        let _e124 = _e123.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e116.x, _e116.y, _e116.z), vec3<f32>(_e120.x, _e120.y, _e120.z), vec3<f32>(_e124.x, _e124.y, _e124.z));
        let _e138 = basis;
        let _e139 = modelPosition_1;
        position_1 = (_e138 * _e139);
        let _e141 = position_1;
        let _e142 = dpdx(_e141);
        let _e143 = position_1;
        let _e144 = dpdy(_e143);
        n = cross(_e142, _e144);
        let _e146 = n;
        let _e147 = n;
        let _e151 = n;
        n = (_e151 * inverseSqrt(max(dot(_e146, _e147), 0.00000000000000000001f)));
        let _e153 = n;
        let _e156 = unnamed._pad_to_fog_light[16i];
        let _e158 = position_1;
        if (dot(_e153, (_e156.xyz - _e158)) < 0f) {
            let _e162 = n;
            n = -(_e162);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i = 1i;
        loop {
            let _e164 = i;
            if (_e164 < 13i) {
                let _e166 = i;
                let _e170 = unnamed._pad_to_fog_light[_e166][3u];
                if (_e170 <= 0f) {
                    break;
                }
                let _e172 = i;
                let _e173 = i;
                let _e175 = i;
                let _e179 = unnamed._pad_to_fog_light[_e172];
                param_6 = _e179;
                let _e182 = unnamed._pad_to_fog_light[(_e173 + 1i)];
                param_7 = _e182.xyz;
                let _e186 = unnamed._pad_to_fog_light[(_e175 + 2i)];
                param_8 = _e186.xyz;
                let _e188 = position_1;
                param_9 = _e188;
                let _e189 = n;
                param_10 = _e189;
                let _e190 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_6), (&param_7), (&param_8), (&param_9), (&param_10));
                let _e191 = gi;
                gi = (_e191 + _e190);
                continue;
            } else {
                break;
            }
            continuing {
                let _e193 = i;
                i = (_e193 + 3i);
            }
        }
        let _e195 = sampledColor0_;
        let _e197 = gi;
        let _e201 = gi[3u];
        let _e205 = color0_;
        let _e207 = (_e205.xyz + ((_e195.xyz * _e197.xyz) / vec3(max(1f, _e201))));
        color0_[0u] = _e207.x;
        color0_[1u] = _e207.y;
        color0_[2u] = _e207.z;
    }
    let _e214 = color0_;
    base = _e214;
    if override_type_5_ {
        let _e216 = color0_[3u];
        if (_e216 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_1 {
            let _e219 = color0_[3u];
            if (_e219 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_2 {
                let _e222 = color0_[3u];
                if (_e222 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e224 = color0_;
    base = _e224;
    phi_506_ = override_type_5_3;
    if override_type_5_3 {
        let _e226 = unnamed.worldLightParams;
        phi_506_ = any((_e226.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e231 = phi_506_;
    if _e231 {
        let _e234 = unnamed.worldLightParams[1u];
        wetness = clamp(_e234, 0f, 1f);
        let _e238 = unnamed.worldLightParams[2u];
        frost = clamp(_e238, 0f, 1f);
        let _e240 = base;
        luminance = dot(_e240.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e243 = wetness;
        let _e245 = base;
        let _e247 = (_e245.xyz * mix(1f, 0.82f, _e243));
        base[0u] = _e247.x;
        base[1u] = _e247.y;
        base[2u] = _e247.z;
        let _e254 = base;
        let _e256 = luminance;
        let _e258 = luminance;
        let _e260 = luminance;
        let _e262 = frost;
        let _e265 = mix(_e254.xyz, vec3<f32>((_e256 * 0.88f), (_e258 * 0.94f), _e260), vec3((_e262 * 0.55f)));
        base[0u] = _e265.x;
        base[1u] = _e265.y;
        base[2u] = _e265.z;
    }
    let _e274 = unnamed.materialFactors[0u];
    if (_e274 >= 0f) {
        let _e277 = unnamed.materialBaseColor;
        let _e278 = base;
        base = (_e278 * _e277);
    }
    let _e280 = color0_;
    let _e283 = unnamed.emissionRadiance;
    let _e286 = base;
    let _e288 = (_e286.xyz + (_e280.xyz * _e283.xyz));
    base[0u] = _e288.x;
    base[1u] = _e288.y;
    base[2u] = _e288.z;
    let _e295 = wired_advanced_fog_enabled_u0028_();
    if _e295 {
        let _e296 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e296;
        let _e297 = base;
        let _e300 = unnamed.advancedFogColorDensity;
        let _e302 = fogAmount;
        let _e304 = mix(_e297.xyz, _e300.xyz, vec3(_e302));
        base[0u] = _e304.x;
        base[1u] = _e304.y;
        base[2u] = _e304.z;
    }
    if override_type_5_4 {
        let _e312 = base[3u];
        if (_e312 == 0f) {
            discard;
        }
    } else {
        if override_type_5_5 {
            let _e314 = base;
            let _e316 = base;
            if (dot(_e314.xyz, _e316.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e320 = gl_FragCoord_1;
    let _e325 = unnamed.packed_indices[1i][0u];
    let _e331 = unnamed.packed_indices[1i][0u];
    let _e336 = textureDimensions(wired_bindless_images[(_e325 & 4095u)], 0i);
    screenUV = (_e320.xy / vec2<f32>(vec2<i32>(_e336)));
    let _e343 = unnamed.packed_indices[1i][0u];
    let _e349 = unnamed.packed_indices[1i][0u];
    let _e354 = screenUV;
    let _e355 = textureSample(wired_bindless_images[(_e343 & 4095u)], wired_bindless_samplers[((_e349 >> bitcast<u32>(12i)) & 255u)], _e354);
    sceneDepth = _e355.x;
    let _e358 = gl_FragCoord_1[2u];
    fragDepth = _e358;
    let _e359 = fragDepth;
    let _e360 = sceneDepth;
    depthDiff = (_e359 - _e360);
    let _e363 = depthDiff;
    fadeFactor = smoothstep(0f, (depth_fade_scale * 0.0005f), _e363);
    let _e365 = fadeFactor;
    let _e367 = base[3u];
    base[3u] = (_e367 * _e365);
    let _e370 = fadeFactor;
    let _e371 = base;
    let _e373 = (_e371.xyz * _e370);
    base[0u] = _e373.x;
    base[1u] = _e373.y;
    base[2u] = _e373.z;
    let _e380 = base;
    out_color = _e380;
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
