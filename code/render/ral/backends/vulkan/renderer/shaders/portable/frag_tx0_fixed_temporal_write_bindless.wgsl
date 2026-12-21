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
override override_type_3_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_3_1: bool = (alpha_test_func == 2i);
override override_type_3_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_3_3: bool = (alpha_test_func == 1i);
override override_type_3_4: bool = (alpha_test_func == 2i);
override override_type_3_5: bool = (alpha_test_func == 3i);
override override_type_3_6: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_7: bool = (discard_mode == 1i);
override override_type_3_8: bool = (discard_mode == 2i);
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
var<private> temporalOutcome_1: u32;
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
@group(0) @binding(0)
var<uniform> unnamed: UBO;
var<private> gl_FragCoord_1: vec4<f32>;
@group(1) @binding(0)
var wired_bindless_images: binding_array<texture_2d<f32>>;
@group(1) @binding(1)
var wired_bindless_samplers: binding_array<sampler>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_83_: bool;

    let _e77 = (*value);
    let _e78 = (*value);
    let _e80 = all((_e77 == _e78));
    phi_83_ = _e80;
    if _e80 {
        let _e81 = (*value);
        phi_83_ = all((abs(_e81) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e86 = phi_83_;
    return _e86;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_68_: bool;

    let _e77 = (*value_1);
    let _e78 = (*value_1);
    let _e80 = all((_e77 == _e78));
    phi_68_ = _e80;
    if _e80 {
        let _e81 = (*value_1);
        phi_68_ = all((abs(_e81) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e86 = phi_68_;
    return _e86;
}

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    var param: vec4<f32>;
    var param_1: vec4<f32>;
    var currentNdc: vec2<f32>;
    var previousNdc: vec2<f32>;
    var param_2: vec2<f32>;
    var param_3: vec2<f32>;
    var currentUv: vec2<f32>;
    var previousUv: vec2<f32>;
    var velocity: vec2<f32>;
    var param_4: vec2<f32>;
    var phi_107_: bool;
    var phi_116_: bool;
    var phi_126_: bool;
    var phi_133_: bool;
    var phi_162_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e88 = temporalOutcome_1;
    let _e89 = (_e88 != 1u);
    phi_107_ = _e89;
    if !(_e89) {
        let _e91 = temporalCurrentClip_1;
        param = _e91;
        let _e92 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_107_ = !(_e92);
    }
    let _e95 = phi_107_;
    phi_116_ = _e95;
    if !(_e95) {
        let _e97 = temporalPreviousClip_1;
        param_1 = _e97;
        let _e98 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_116_ = !(_e98);
    }
    let _e101 = phi_116_;
    phi_126_ = _e101;
    if !(_e101) {
        let _e104 = temporalCurrentClip_1[3u];
        phi_126_ = (_e104 <= 0.000001f);
    }
    let _e107 = phi_126_;
    phi_133_ = _e107;
    if !(_e107) {
        let _e110 = temporalPreviousClip_1[3u];
        phi_133_ = (_e110 <= 0.000001f);
    }
    let _e113 = phi_133_;
    if _e113 {
        return;
    }
    let _e114 = temporalCurrentClip_1;
    let _e117 = temporalCurrentClip_1[3u];
    currentNdc = (_e114.xy / vec2(_e117));
    let _e120 = temporalPreviousClip_1;
    let _e123 = temporalPreviousClip_1[3u];
    previousNdc = (_e120.xy / vec2(_e123));
    let _e126 = currentNdc;
    param_2 = _e126;
    let _e127 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e128 = !(_e127);
    phi_162_ = _e128;
    if !(_e128) {
        let _e130 = previousNdc;
        param_3 = _e130;
        let _e131 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_162_ = !(_e131);
    }
    let _e134 = phi_162_;
    if _e134 {
        return;
    }
    let _e135 = currentNdc;
    currentUv = ((_e135 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e138 = previousNdc;
    previousUv = ((_e138 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e141 = currentUv;
    let _e142 = previousUv;
    velocity = (_e141 - _e142);
    let _e144 = velocity;
    param_4 = _e144;
    let _e145 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e145) {
        return;
    }
    let _e147 = velocity;
    out_temporal_velocity = _e147;
    let _e148 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e148, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_3_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e81 = (*alpha);
        let _e84 = span;
        return clamp((abs((_e81 - alpha_test_value)) / _e84), 0f, 1f);
    } else {
        if override_type_3_1 {
            let _e87 = (*alpha);
            return clamp(((alpha_test_value - _e87) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_3_2 {
                let _e92 = (*alpha);
                return clamp(((_e92 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e79 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e79 + 0.5f));
    let _e84 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e86 = fogType;
    let _e89 = fogType;
    return (((_e84 > 0.5f) && (_e86 >= 1i)) && (_e89 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e79 = wired_advanced_fog_enabled_u0028_();
    if !(_e79) {
        return 0f;
    }
    let _e82 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e82, 0.000001f));
    let _e87 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e87 + 0.5f));
    let _e90 = fogType_1;
    if (_e90 == 1i) {
        let _e94 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e94 <= 0f) {
            return 0f;
        }
        let _e96 = viewDepth;
        let _e99 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e96 / _e99), 0f, 1f);
    }
    let _e104 = unnamed.advancedFogColorDensity[3u];
    let _e106 = viewDepth;
    opticalDepth = (max(_e104, 0f) * _e106);
    let _e108 = fogType_1;
    if (_e108 == 2i) {
        let _e110 = opticalDepth;
        return clamp((1f - exp(-(_e110))), 0f, 1f);
    }
    let _e115 = opticalDepth;
    let _e116 = opticalDepth;
    return clamp((1f - exp(-((_e115 * _e116)))), 0f, 1f);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e79 = (*rgb);
    let _e82 = unnamed.worldLightParams[0u];
    boosted = (_e79 * _e82);
    let _e85 = boosted[0u];
    let _e87 = boosted[1u];
    let _e89 = boosted[2u];
    peak = max(_e85, max(_e87, _e89));
    let _e92 = peak;
    if (_e92 > 1f) {
        let _e94 = peak;
        let _e95 = boosted;
        boosted = (_e95 / vec3(_e94));
    }
    let _e98 = boosted;
    return _e98;
}

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e80 = (*c);
    (*c) = max(_e80, vec3<f32>(0f, 0f, 0f));
    let _e82 = (*c);
    cutoff = (_e82 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e84 = (*c);
    lo = (_e84 / vec3(12.92f));
    let _e87 = (*c);
    hi = pow(((_e87 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e92 = hi;
    let _e93 = lo;
    let _e94 = cutoff;
    return mix(_e92, _e93, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e94));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e82 = (*role);
    let _e84 = (*role);
    let _e89 = unnamed.packed_indices[(_e82 / 4u)][(_e84 % 4u)];
    let _e92 = (*role);
    let _e94 = (*role);
    let _e99 = unnamed.packed_indices[(_e92 / 4u)][(_e94 % 4u)];
    let _e104 = (*uv);
    let _e105 = textureSample(wired_bindless_images[(_e89 & 4095u)], wired_bindless_samplers[((_e99 >> bitcast<u32>(12i)) & 255u)], _e104);
    c_1 = _e105;
    let _e106 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e106))) == 0i) {
        let _e111 = c_1;
        param_5 = _e111.xyz;
        let _e113 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e113.x;
        c_1[1u] = _e113.y;
        c_1[2u] = _e113.z;
    }
    let _e120 = (*slot);
    if (lightmap_slot == (_e120 + 1i)) {
        let _e123 = c_1;
        param_6 = _e123.xyz;
        let _e125 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e125.x;
        c_1[1u] = _e125.y;
        c_1[2u] = _e125.z;
    }
    let _e132 = c_1;
    return _e132;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_7: u32;
    var param_8: vec2<f32>;
    var param_9: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_10: f32;
    var param_11: f32;
    var param_12: vec4<f32>;
    var phi_519_: bool;

    param_7 = 0u;
    let _e90 = frag_tex_coord0_1;
    param_8 = _e90;
    param_9 = 0i;
    let _e91 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e91;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e96 = sampledColor0_;
    let _e97 = frag_color;
    color0_ = (_e96 * _e97);
    let _e99 = color0_;
    base = _e99;
    if override_type_3_3 {
        let _e101 = color0_[3u];
        if (_e101 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e104 = color0_[3u];
            if (_e104 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_3_5 {
                let _e107 = color0_[3u];
                if (_e107 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e109 = color0_;
    base = _e109;
    phi_519_ = override_type_3_6;
    if override_type_3_6 {
        let _e111 = unnamed.worldLightParams;
        phi_519_ = any((_e111.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e116 = phi_519_;
    if _e116 {
        let _e119 = unnamed.worldLightParams[1u];
        wetness = clamp(_e119, 0f, 1f);
        let _e123 = unnamed.worldLightParams[2u];
        frost = clamp(_e123, 0f, 1f);
        let _e125 = base;
        luminance = dot(_e125.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e128 = wetness;
        let _e130 = base;
        let _e132 = (_e130.xyz * mix(1f, 0.82f, _e128));
        base[0u] = _e132.x;
        base[1u] = _e132.y;
        base[2u] = _e132.z;
        let _e139 = base;
        let _e141 = luminance;
        let _e143 = luminance;
        let _e145 = luminance;
        let _e147 = frost;
        let _e150 = mix(_e139.xyz, vec3<f32>((_e141 * 0.88f), (_e143 * 0.94f), _e145), vec3((_e147 * 0.55f)));
        base[0u] = _e150.x;
        base[1u] = _e150.y;
        base[2u] = _e150.z;
    }
    let _e159 = unnamed.materialFactors[0u];
    if (_e159 >= 0f) {
        let _e162 = unnamed.materialBaseColor;
        let _e163 = base;
        base = (_e163 * _e162);
    }
    let _e165 = color0_;
    let _e168 = unnamed.emissionRadiance;
    let _e171 = base;
    let _e173 = (_e171.xyz + (_e165.xyz * _e168.xyz));
    base[0u] = _e173.x;
    base[1u] = _e173.y;
    base[2u] = _e173.z;
    let _e180 = wired_advanced_fog_enabled_u0028_();
    if _e180 {
        let _e181 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e181;
        let _e182 = base;
        let _e185 = unnamed.advancedFogColorDensity;
        let _e187 = fogAmount;
        let _e189 = mix(_e182.xyz, _e185.xyz, vec3(_e187));
        base[0u] = _e189.x;
        base[1u] = _e189.y;
        base[2u] = _e189.z;
    }
    if override_type_3_7 {
        let _e197 = base[3u];
        if (_e197 == 0f) {
            discard;
        }
    } else {
        if override_type_3_8 {
            let _e199 = base;
            let _e201 = base;
            if (dot(_e199.xyz, _e201.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e205 = base;
    out_color = _e205;
    let _e207 = color0_[3u];
    param_10 = _e207;
    let _e208 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_10));
    param_11 = _e208;
    let _e209 = base;
    param_12 = _e209;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_11), (&param_12));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e13 = out_temporal_velocity;
    let _e14 = out_temporal_validity;
    let _e15 = out_color;
    return FragmentOutput(_e13, _e14, _e15);
}
