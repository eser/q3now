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

struct FragmentOutput {
    @location(1) member: vec2<f32>,
    @location(2) member_1: vec4<f32>,
    @location(0) member_2: vec4<f32>,
}

@id(0) override alpha_test_func: i32 = 0i;
override override_type_6_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_6_1: bool = (alpha_test_func == 2i);
override override_type_6_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_6_3: bool = (alpha_test_func == 1i);
override override_type_6_4: bool = (alpha_test_func == 2i);
override override_type_6_5: bool = (alpha_test_func == 3i);
override override_type_6_6: bool = (lightmap_slot != 0i);
override override_type_6_7: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_8: bool = (discard_mode == 1i);
override override_type_6_9: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord0_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e96 = (*sceneColor)[0u];
    let _e98 = (*sceneColor)[1u];
    let _e100 = (*sceneColor)[2u];
    let _e105 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e96, max(_e98, _e100)), 0f, 1f), 0f, 0f, clamp(_e105, 0f, 1f));
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_6_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e98 = (*alpha);
        let _e101 = span;
        return clamp((abs((_e98 - alpha_test_value)) / _e101), 0f, 1f);
    } else {
        if override_type_6_1 {
            let _e104 = (*alpha);
            return clamp(((alpha_test_value - _e104) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_6_2 {
                let _e109 = (*alpha);
                return clamp(((_e109 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e96 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e96 + 0.5f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e103 = fogType;
    let _e106 = fogType;
    return (((_e101 > 0.5f) && (_e103 >= 1i)) && (_e106 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e96 = wired_advanced_fog_enabled_u0028_();
    if !(_e96) {
        return 0f;
    }
    let _e99 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e99, 0.000001f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e104 + 0.5f));
    let _e107 = fogType_1;
    if (_e107 == 1i) {
        let _e111 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e111 <= 0f) {
            return 0f;
        }
        let _e113 = viewDepth;
        let _e116 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e113 / _e116), 0f, 1f);
    }
    let _e121 = unnamed.advancedFogColorDensity[3u];
    let _e123 = viewDepth;
    opticalDepth = (max(_e121, 0f) * _e123);
    let _e125 = fogType_1;
    if (_e125 == 2i) {
        let _e127 = opticalDepth;
        return clamp((1f - exp(-(_e127))), 0f, 1f);
    }
    let _e132 = opticalDepth;
    let _e133 = opticalDepth;
    return clamp((1f - exp(-((_e132 * _e133)))), 0f, 1f);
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

    let _e106 = (*hist)[1u];
    let _e107 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e106 * _e107) - 1f))));
    let _e114 = (*hist)[0u];
    raw = clamp(_e114, 0f, 1f);
    let _e116 = raw;
    let _e117 = raw;
    let _e121 = confidence;
    v = mix(1f, (_e116 * (0.35f + (0.65f * _e117))), _e121);
    let _e123 = (*tint);
    c = clamp(_e123, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e125 = c;
    let _e128 = v;
    let _e130 = c;
    let _e134 = v;
    let _e136 = c;
    let _e140 = v;
    bounce = (((((((((_e125 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e128) - (_e130 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e134) + (_e136 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e140);
    let _e142 = (*baked);
    light = dot(_e142, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e144 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e144)));
    let _e148 = weight;
    let _e150 = v;
    let _e152 = v;
    gain = (1f - (((0.72f * _e148) * _e150) * (1f - _e152)));
    let _e156 = gain;
    let _e157 = bounce;
    let _e158 = v;
    let _e161 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e157, vec3(_e158), vec3<f32>(1f, 1f, 1f)), vec3(_e161)) * _e156);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e96 = (*rgb);
    let _e99 = unnamed.worldLightParams[0u];
    boosted = (_e96 * _e99);
    let _e102 = boosted[0u];
    let _e104 = boosted[1u];
    let _e106 = boosted[2u];
    peak = max(_e102, max(_e104, _e106));
    let _e109 = peak;
    if (_e109 > 1f) {
        let _e111 = peak;
        let _e112 = boosted;
        boosted = (_e112 / vec3(_e111));
    }
    let _e115 = boosted;
    return _e115;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e97 = (*c_1);
    (*c_1) = max(_e97, vec3<f32>(0f, 0f, 0f));
    let _e99 = (*c_1);
    cutoff = (_e99 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e101 = (*c_1);
    lo = (_e101 / vec3(12.92f));
    let _e104 = (*c_1);
    hi = pow(((_e104 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e109 = hi;
    let _e110 = lo;
    let _e111 = cutoff;
    return mix(_e109, _e110, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e111));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param: vec3<f32>;
    var param_1: vec3<f32>;

    let _e99 = (*role);
    let _e101 = (*role);
    let _e106 = unnamed.packed_indices[(_e99 / 4u)][(_e101 % 4u)];
    let _e109 = (*role);
    let _e111 = (*role);
    let _e116 = unnamed.packed_indices[(_e109 / 4u)][(_e111 % 4u)];
    let _e121 = (*uv);
    let _e122 = textureSample(wired_bindless_images[(_e106 & 4095u)], wired_bindless_samplers[((_e116 >> bitcast<u32>(12i)) & 255u)], _e121);
    c_2 = _e122;
    let _e123 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e123))) == 0i) {
        let _e128 = c_2;
        param = _e128.xyz;
        let _e130 = sRGBToLinear_u0028_vf3_u003b((&param));
        c_2[0u] = _e130.x;
        c_2[1u] = _e130.y;
        c_2[2u] = _e130.z;
    }
    let _e137 = (*slot);
    if (lightmap_slot == (_e137 + 1i)) {
        let _e140 = c_2;
        param_1 = _e140.xyz;
        let _e142 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_1));
        c_2[0u] = _e142.x;
        c_2[1u] = _e142.y;
        c_2[2u] = _e142.z;
    }
    let _e149 = c_2;
    return _e149;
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
    var param_9: f32;
    var param_10: f32;
    var param_11: vec4<f32>;
    var phi_499_: bool;
    var phi_574_: bool;

    param_2 = 0u;
    let _e113 = frag_tex_coord0_1;
    param_3 = _e113;
    param_4 = 0i;
    let _e114 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_2), (&param_3), (&param_4));
    sampledColor0_ = _e114;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e119 = sampledColor0_;
    let _e120 = frag_color;
    color0_ = (_e119 * _e120);
    let _e122 = color0_;
    base = _e122;
    if override_type_6_3 {
        let _e124 = color0_[3u];
        if (_e124 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_6_4 {
            let _e127 = color0_[3u];
            if (_e127 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_6_5 {
                let _e130 = color0_[3u];
                if (_e130 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e132 = color0_;
    base = _e132;
    phi_499_ = override_type_6_6;
    if override_type_6_6 {
        let _e134 = unnamed.worldLightParams;
        phi_499_ = any((_e134.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e139 = phi_499_;
    if _e139 {
        let _e142 = unnamed.worldLightParams[1u];
        wetness = clamp(_e142, 0f, 1f);
        let _e146 = unnamed.worldLightParams[2u];
        frost = clamp(_e146, 0f, 1f);
        let _e148 = base;
        luminance = dot(_e148.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e151 = wetness;
        let _e153 = base;
        let _e155 = (_e153.xyz * mix(1f, 0.82f, _e151));
        base[0u] = _e155.x;
        base[1u] = _e155.y;
        base[2u] = _e155.z;
        let _e162 = base;
        let _e164 = luminance;
        let _e166 = luminance;
        let _e168 = luminance;
        let _e170 = frost;
        let _e173 = mix(_e162.xyz, vec3<f32>((_e164 * 0.88f), (_e166 * 0.94f), _e168), vec3((_e170 * 0.55f)));
        base[0u] = _e173.x;
        base[1u] = _e173.y;
        base[2u] = _e173.z;
    }
    let _e182 = unnamed.materialFactors[0u];
    if (_e182 >= 0f) {
        let _e185 = unnamed.materialBaseColor;
        let _e186 = base;
        base = (_e186 * _e185);
    }
    let _e191 = unnamed.packed_indices[2i][3u];
    let _e193 = ((_e191 != 0u) && override_type_6_7);
    phi_574_ = _e193;
    if _e193 {
        let _e194 = textureDimensions(gtaoMap, 0i);
        phi_574_ = (vec2<i32>(_e194).x > 8i);
    }
    let _e199 = phi_574_;
    if _e199 {
        let _e200 = sampledColor0_;
        tint_1 = _e200.xyz;
        let _e202 = sampledColor0_;
        baked_1 = _e202.xyz;
        let _e204 = gl_FragCoord_1;
        let _e207 = textureLoad(gtaoMap, vec2<i32>(_e204.xy), 0i);
        let _e208 = tint_1;
        param_5 = _e208;
        let _e209 = baked_1;
        param_6 = _e209;
        param_7 = _e207.xy;
        let _e212 = gl_FragCoord_1[3u];
        param_8 = _e212;
        let _e213 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
        let _e214 = base;
        let _e216 = (_e214.xyz * _e213);
        base[0u] = _e216.x;
        base[1u] = _e216.y;
        base[2u] = _e216.z;
    }
    let _e223 = color0_;
    let _e226 = unnamed.emissionRadiance;
    let _e229 = base;
    let _e231 = (_e229.xyz + (_e223.xyz * _e226.xyz));
    base[0u] = _e231.x;
    base[1u] = _e231.y;
    base[2u] = _e231.z;
    let _e238 = wired_advanced_fog_enabled_u0028_();
    if _e238 {
        let _e239 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e239;
        let _e240 = base;
        let _e243 = unnamed.advancedFogColorDensity;
        let _e245 = fogAmount;
        let _e247 = mix(_e240.xyz, _e243.xyz, vec3(_e245));
        base[0u] = _e247.x;
        base[1u] = _e247.y;
        base[2u] = _e247.z;
    }
    if override_type_6_8 {
        let _e255 = base[3u];
        if (_e255 == 0f) {
            discard;
        }
    } else {
        if override_type_6_9 {
            let _e257 = base;
            let _e259 = base;
            if (dot(_e257.xyz, _e259.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e263 = base;
    out_color = _e263;
    let _e265 = color0_[3u];
    param_9 = _e265;
    let _e266 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_9));
    param_10 = _e266;
    let _e267 = base;
    param_11 = _e267;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_10), (&param_11));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e13 = out_temporal_velocity;
    let _e14 = out_temporal_validity;
    let _e15 = out_color;
    return FragmentOutput(_e13, _e14, _e15);
}
