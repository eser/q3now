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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(0) override alpha_test_func: i32 = 0i;
override override_type_3_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_3_1: bool = (alpha_test_func == 2i);
override override_type_3_2: bool = (alpha_test_func == 3i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_5: bool = (discard_mode == 1i);
override override_type_3_6: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e86 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e86 + 0.5f));
    let _e91 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e93 = fogType;
    let _e96 = fogType;
    return (((_e91 > 0.5f) && (_e93 >= 1i)) && (_e96 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e86 = wired_advanced_fog_enabled_u0028_();
    if !(_e86) {
        return 0f;
    }
    let _e89 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e89, 0.000001f));
    let _e94 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e94 + 0.5f));
    let _e97 = fogType_1;
    if (_e97 == 1i) {
        let _e101 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e101 <= 0f) {
            return 0f;
        }
        let _e103 = viewDepth;
        let _e106 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e103 / _e106), 0f, 1f);
    }
    let _e111 = unnamed.advancedFogColorDensity[3u];
    let _e113 = viewDepth;
    opticalDepth = (max(_e111, 0f) * _e113);
    let _e115 = fogType_1;
    if (_e115 == 2i) {
        let _e117 = opticalDepth;
        return clamp((1f - exp(-(_e117))), 0f, 1f);
    }
    let _e122 = opticalDepth;
    let _e123 = opticalDepth;
    return clamp((1f - exp(-((_e122 * _e123)))), 0f, 1f);
}

fn wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b(tint: ptr<function, vec3<f32>>, baked: ptr<function, vec3<f32>>, hist: ptr<function, vec2<f32>>, invZ: ptr<function, f32>) -> vec3<f32> {
    var confidence: f32;
    var raw: f32;
    var v: f32;
    var c: vec3<f32>;
    var bounce: vec3<f32>;
    var light: f32;
    var weight: f32;
    var gain: f32;

    let _e96 = (*hist)[1u];
    let _e97 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e96 * _e97) - 1f))));
    let _e104 = (*hist)[0u];
    raw = clamp(_e104, 0f, 1f);
    let _e106 = raw;
    let _e107 = raw;
    let _e111 = confidence;
    v = mix(1f, (_e106 * (0.35f + (0.65f * _e107))), _e111);
    let _e113 = (*tint);
    c = clamp(_e113, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e115 = c;
    let _e118 = v;
    let _e120 = c;
    let _e124 = v;
    let _e126 = c;
    let _e130 = v;
    bounce = (((((((((_e115 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e118) - (_e120 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e124) + (_e126 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e130);
    let _e132 = (*baked);
    light = dot(_e132, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e134 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e134)));
    let _e138 = weight;
    let _e140 = v;
    let _e142 = v;
    gain = (1f - (((0.72f * _e138) * _e140) * (1f - _e142)));
    let _e146 = gain;
    let _e147 = bounce;
    let _e148 = v;
    let _e151 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e147, vec3(_e148), vec3<f32>(1f, 1f, 1f)), vec3(_e151)) * _e146);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e86 = (*rgb);
    let _e89 = unnamed.worldLightParams[0u];
    boosted = (_e86 * _e89);
    let _e92 = boosted[0u];
    let _e94 = boosted[1u];
    let _e96 = boosted[2u];
    peak = max(_e92, max(_e94, _e96));
    let _e99 = peak;
    if (_e99 > 1f) {
        let _e101 = peak;
        let _e102 = boosted;
        boosted = (_e102 / vec3(_e101));
    }
    let _e105 = boosted;
    return _e105;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e87 = (*c_1);
    (*c_1) = max(_e87, vec3<f32>(0f, 0f, 0f));
    let _e89 = (*c_1);
    cutoff = (_e89 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e91 = (*c_1);
    lo = (_e91 / vec3(12.92f));
    let _e94 = (*c_1);
    hi = pow(((_e94 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e99 = hi;
    let _e100 = lo;
    let _e101 = cutoff;
    return mix(_e99, _e100, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e101));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e89 = (*role);
    let _e91 = (*role);
    let _e96 = unnamed.packed_indices[(_e89 / 4u)][(_e91 % 4u)];
    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e111 = (*uv);
    let _e112 = textureSample(wired_bindless_images[(_e96 & 4095u)], wired_bindless_samplers[((_e106 >> bitcast<u32>(12i)) & 255u)], _e111);
    c_2 = _e112;
    let _e113 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e113))) == 0i) {
        let _e118 = c_2;
        param = _e118.xyz;
        let _e120 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e120.x;
        c_2[1u] = _e120.y;
        c_2[2u] = _e120.z;
    }
    let _e127 = (*slot);
    if (lightmap_slot == (_e127 + 1i)) {
        let _e130 = c_2;
        param_1 = _e130.xyz;
        let _e132 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = c_2;
    return _e139;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_2: u32;
    var param_3: vec2<f32>;
    var param_4: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;
    var param_7: vec2<f32>;
    var param_8: f32;
    var fogAmount: f32;
    var phi_434_: bool;
    var phi_509_: bool;

    param_2 = 0u;
    let _e100 = frag_tex_coord0_1;
    param_3 = _e100;
    param_4 = 0i;
    let _e101 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e101;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e106 = sampledColor0_;
    let _e107 = frag_color;
    color0_ = (_e106 * _e107);
    let _e109 = color0_;
    base = _e109;
    if override_type_3_ {
        let _e111 = color0_[3u];
        if (_e111 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_1 {
            let _e114 = color0_[3u];
            if (_e114 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_2 {
                let _e117 = color0_[3u];
                if (_e117 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e119 = color0_;
    base = _e119;
    phi_434_ = override_type_3_3;
    if override_type_3_3 {
        let _e121 = unnamed.worldLightParams;
        phi_434_ = any((_e121.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e126 = phi_434_;
    if _e126 {
        let _e129 = unnamed.worldLightParams[1u];
        wetness = clamp(_e129, 0f, 1f);
        let _e133 = unnamed.worldLightParams[2u];
        frost = clamp(_e133, 0f, 1f);
        let _e135 = base;
        luminance = dot(_e135.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e138 = wetness;
        let _e140 = base;
        let _e142 = (_e140.xyz * mix(1f, 0.82f, _e138));
        base[0u] = _e142.x;
        base[1u] = _e142.y;
        base[2u] = _e142.z;
        let _e149 = base;
        let _e151 = luminance;
        let _e153 = luminance;
        let _e155 = luminance;
        let _e157 = frost;
        let _e160 = mix(_e149.xyz, vec3<f32>((_e151 * 0.88f), (_e153 * 0.94f), _e155), vec3((_e157 * 0.55f)));
        base[0u] = _e160.x;
        base[1u] = _e160.y;
        base[2u] = _e160.z;
    }
    let _e169 = unnamed.materialFactors[0u];
    if (_e169 >= 0f) {
        let _e172 = unnamed.materialBaseColor;
        let _e173 = base;
        base = (_e173 * _e172);
    }
    let _e178 = unnamed.packed_indices[2i][3u];
    let _e180 = ((_e178 != 0u) && override_type_3_4);
    phi_509_ = _e180;
    if _e180 {
        let _e181 = textureDimensions(gtaoMap, 0i);
        phi_509_ = (vec2<i32>(_e181).x > 8i);
    }
    let _e186 = phi_509_;
    if _e186 {
        let _e187 = sampledColor0_;
        tint_1 = _e187.xyz;
        let _e189 = sampledColor0_;
        baked_1 = _e189.xyz;
        let _e191 = gl_FragCoord_1;
        let _e194 = textureLoad(gtaoMap, vec2<i32>(_e191.xy), 0i);
        let _e195 = tint_1;
        param_5 = _e195;
        let _e196 = baked_1;
        param_6 = _e196;
        param_7 = _e194.xy;
        let _e199 = gl_FragCoord_1[3u];
        param_8 = _e199;
        let _e200 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
        let _e201 = base;
        let _e203 = (_e201.xyz * _e200);
        base[0u] = _e203.x;
        base[1u] = _e203.y;
        base[2u] = _e203.z;
    }
    let _e210 = color0_;
    let _e213 = unnamed.emissionRadiance;
    let _e216 = base;
    let _e218 = (_e216.xyz + (_e210.xyz * _e213.xyz));
    base[0u] = _e218.x;
    base[1u] = _e218.y;
    base[2u] = _e218.z;
    let _e225 = wired_advanced_fog_enabled_u0028_();
    if _e225 {
        let _e226 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e226;
        let _e227 = base;
        let _e230 = unnamed.advancedFogColorDensity;
        let _e232 = fogAmount;
        let _e234 = mix(_e227.xyz, _e230.xyz, vec3(_e232));
        base[0u] = _e234.x;
        base[1u] = _e234.y;
        base[2u] = _e234.z;
    }
    if override_type_3_5 {
        let _e242 = base[3u];
        if (_e242 == 0f) {
            discard;
        }
    } else {
        if override_type_3_6 {
            let _e244 = base;
            let _e246 = base;
            if (dot(_e244.xyz, _e246.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e250 = base;
    out_color = _e250;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e5 = out_color;
    return _e5;
}
