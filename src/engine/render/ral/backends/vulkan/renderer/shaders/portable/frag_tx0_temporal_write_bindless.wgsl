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
override override_type_5_: bool = (alpha_test_func == 1i);
@id(1) override alpha_test_value: f32 = 0f;
override override_type_5_1: bool = (alpha_test_func == 2i);
override override_type_5_2: bool = (alpha_test_func == 3i);
@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
override override_type_5_3: bool = (alpha_test_func == 1i);
override override_type_5_4: bool = (alpha_test_func == 2i);
override override_type_5_5: bool = (alpha_test_func == 3i);
override override_type_5_6: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_5_7: bool = (discard_mode == 1i);
override override_type_5_8: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> modelPosition_1: vec3<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_125_: bool;

    let _e80 = (*value);
    let _e81 = (*value);
    let _e83 = all((_e80 == _e81));
    phi_125_ = _e83;
    if _e83 {
        let _e84 = (*value);
        phi_125_ = all((abs(_e84) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e89 = phi_125_;
    return _e89;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_110_: bool;

    let _e80 = (*value_1);
    let _e81 = (*value_1);
    let _e83 = all((_e80 == _e81));
    phi_110_ = _e83;
    if _e83 {
        let _e84 = (*value_1);
        phi_110_ = all((abs(_e84) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e89 = phi_110_;
    return _e89;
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
    var phi_148_: bool;
    var phi_157_: bool;
    var phi_166_: bool;
    var phi_173_: bool;
    var phi_202_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e91 = temporalOutcome_1;
    let _e92 = (_e91 != 1u);
    phi_148_ = _e92;
    if !(_e92) {
        let _e94 = temporalCurrentClip_1;
        param = _e94;
        let _e95 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_148_ = !(_e95);
    }
    let _e98 = phi_148_;
    phi_157_ = _e98;
    if !(_e98) {
        let _e100 = temporalPreviousClip_1;
        param_1 = _e100;
        let _e101 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_157_ = !(_e101);
    }
    let _e104 = phi_157_;
    phi_166_ = _e104;
    if !(_e104) {
        let _e107 = temporalCurrentClip_1[3u];
        phi_166_ = (_e107 <= 0.000001f);
    }
    let _e110 = phi_166_;
    phi_173_ = _e110;
    if !(_e110) {
        let _e113 = temporalPreviousClip_1[3u];
        phi_173_ = (_e113 <= 0.000001f);
    }
    let _e116 = phi_173_;
    if _e116 {
        return;
    }
    let _e117 = temporalCurrentClip_1;
    let _e120 = temporalCurrentClip_1[3u];
    currentNdc = (_e117.xy / vec2(_e120));
    let _e123 = temporalPreviousClip_1;
    let _e126 = temporalPreviousClip_1[3u];
    previousNdc = (_e123.xy / vec2(_e126));
    let _e129 = currentNdc;
    param_2 = _e129;
    let _e130 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e131 = !(_e130);
    phi_202_ = _e131;
    if !(_e131) {
        let _e133 = previousNdc;
        param_3 = _e133;
        let _e134 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_202_ = !(_e134);
    }
    let _e137 = phi_202_;
    if _e137 {
        return;
    }
    let _e138 = currentNdc;
    currentUv = ((_e138 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e141 = previousNdc;
    previousUv = ((_e141 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e144 = currentUv;
    let _e145 = previousUv;
    velocity = (_e144 - _e145);
    let _e147 = velocity;
    param_4 = _e147;
    let _e148 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e148) {
        return;
    }
    let _e150 = velocity;
    out_temporal_velocity = _e150;
    let _e151 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e151, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wiredTemporalAtestConfidence_u0028_f1_u003b(alpha: ptr<function, f32>) -> f32 {
    var span: f32;

    if override_type_5_ {
        span = max(max(alpha_test_value, (1f - alpha_test_value)), 0.000001f);
        let _e84 = (*alpha);
        let _e87 = span;
        return clamp((abs((_e84 - alpha_test_value)) / _e87), 0f, 1f);
    } else {
        if override_type_5_1 {
            let _e90 = (*alpha);
            return clamp(((alpha_test_value - _e90) / max(alpha_test_value, 0.000001f)), 0f, 1f);
        } else {
            if override_type_5_2 {
                let _e95 = (*alpha);
                return clamp(((_e95 - alpha_test_value) / max((1f - alpha_test_value), 0.000001f)), 0f, 1f);
            }
        }
    }
    return 1f;
}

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

fn wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b(anchor: ptr<function, vec4<f32>>, axis: ptr<function, vec3<f32>>, irradiance: ptr<function, vec3<f32>>, position: ptr<function, vec3<f32>>, normal: ptr<function, vec3<f32>>) -> vec4<f32> {
    var delta: vec3<f32>;
    var facing: f32;
    var w: f32;

    let _e87 = (*position);
    let _e88 = (*anchor);
    delta = (_e87 - _e88.xyz);
    let _e91 = (*axis);
    let _e92 = (*normal);
    facing = max(dot(_e91, _e92), 0f);
    let _e95 = facing;
    let _e96 = delta;
    let _e97 = delta;
    let _e100 = (*anchor)[3u];
    w = (_e95 / (1f + (dot(_e96, _e97) * _e100)));
    let _e104 = (*irradiance);
    let _e109 = w;
    let _e110 = w;
    return (vec4<f32>(_e104.x, _e104.y, _e104.z, 1f) * (_e109 * _e110));
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e82 = (*rgb);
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

fn sRGBToLinear_u0028_vf3_u003b(c: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e83 = (*c);
    (*c) = max(_e83, vec3<f32>(0f, 0f, 0f));
    let _e85 = (*c);
    cutoff = (_e85 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e87 = (*c);
    lo = (_e87 / vec3(12.92f));
    let _e90 = (*c);
    hi = pow(((_e90 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e95 = hi;
    let _e96 = lo;
    let _e97 = cutoff;
    return mix(_e95, _e96, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e97));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_1: vec4<f32>;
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
    c_1 = _e108;
    let _e109 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e109))) == 0i) {
        let _e114 = c_1;
        param_5 = _e114.xyz;
        let _e116 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_1[0u] = _e116.x;
        c_1[1u] = _e116.y;
        c_1[2u] = _e116.z;
    }
    let _e123 = (*slot);
    if (lightmap_slot == (_e123 + 1i)) {
        let _e126 = c_1;
        param_6 = _e126.xyz;
        let _e128 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_1[0u] = _e128.x;
        c_1[1u] = _e128.y;
        c_1[2u] = _e128.z;
    }
    let _e135 = c_1;
    return _e135;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_7: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_8: u32;
    var param_9: vec2<f32>;
    var param_10: i32;
    var color0_: vec4<f32>;
    var basis: mat3x3<f32>;
    var position_1: vec3<f32>;
    var n: vec3<f32>;
    var gi: vec4<f32>;
    var i: i32;
    var param_11: vec4<f32>;
    var param_12: vec3<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: vec3<f32>;
    var base: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_16: f32;
    var param_17: f32;
    var param_18: vec4<f32>;
    var phi_688_: bool;

    let _e104 = frag_color0In_1;
    param_7 = _e104.xyz;
    let _e106 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e108 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e106.x, _e106.y, _e106.z, _e108);
    param_8 = 0u;
    let _e113 = frag_tex_coord0_1;
    param_9 = _e113;
    param_10 = 0i;
    let _e114 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor0_ = _e114;
    let _e115 = sampledColor0_;
    let _e116 = frag_color0_;
    color0_ = (_e115 * _e116);
    let _e120 = unnamed.emissionRadiance[3u];
    if (_e120 == 1f) {
        let _e124 = unnamed._pad_to_fog_light[13i];
        let _e125 = _e124.xyz;
        let _e128 = unnamed._pad_to_fog_light[14i];
        let _e129 = _e128.xyz;
        let _e132 = unnamed._pad_to_fog_light[15i];
        let _e133 = _e132.xyz;
        basis = mat3x3<f32>(vec3<f32>(_e125.x, _e125.y, _e125.z), vec3<f32>(_e129.x, _e129.y, _e129.z), vec3<f32>(_e133.x, _e133.y, _e133.z));
        let _e147 = basis;
        let _e148 = modelPosition_1;
        position_1 = (_e147 * _e148);
        let _e150 = position_1;
        let _e151 = dpdx(_e150);
        let _e152 = position_1;
        let _e153 = dpdy(_e152);
        n = cross(_e151, _e153);
        let _e155 = n;
        let _e156 = n;
        let _e160 = n;
        n = (_e160 * inverseSqrt(max(dot(_e155, _e156), 0.00000000000000000001f)));
        let _e162 = n;
        let _e165 = unnamed._pad_to_fog_light[16i];
        let _e167 = position_1;
        if (dot(_e162, (_e165.xyz - _e167)) < 0f) {
            let _e171 = n;
            n = -(_e171);
        }
        gi = vec4<f32>(0f, 0f, 0f, 0f);
        i = 1i;
        loop {
            let _e173 = i;
            if (_e173 < 13i) {
                let _e175 = i;
                let _e179 = unnamed._pad_to_fog_light[_e175][3u];
                if (_e179 <= 0f) {
                    break;
                }
                let _e181 = i;
                let _e182 = i;
                let _e184 = i;
                let _e188 = unnamed._pad_to_fog_light[_e181];
                param_11 = _e188;
                let _e191 = unnamed._pad_to_fog_light[(_e182 + 1i)];
                param_12 = _e191.xyz;
                let _e195 = unnamed._pad_to_fog_light[(_e184 + 2i)];
                param_13 = _e195.xyz;
                let _e197 = position_1;
                param_14 = _e197;
                let _e198 = n;
                param_15 = _e198;
                let _e199 = wired_model_gi_u0028_vf4_u003b_vf3_u003b_vf3_u003b_vf3_u003b_vf3_u003b((&param_11), (&param_12), (&param_13), (&param_14), (&param_15));
                let _e200 = gi;
                gi = (_e200 + _e199);
                continue;
            } else {
                break;
            }
            continuing {
                let _e202 = i;
                i = (_e202 + 3i);
            }
        }
        let _e204 = sampledColor0_;
        let _e206 = gi;
        let _e210 = gi[3u];
        let _e214 = color0_;
        let _e216 = (_e214.xyz + ((_e204.xyz * _e206.xyz) / vec3(max(1f, _e210))));
        color0_[0u] = _e216.x;
        color0_[1u] = _e216.y;
        color0_[2u] = _e216.z;
    }
    let _e223 = color0_;
    base = _e223;
    if override_type_5_3 {
        let _e225 = color0_[3u];
        if (_e225 == alpha_test_value) {
            discard;
        }
    } else {
        if override_type_5_4 {
            let _e228 = color0_[3u];
            if (_e228 >= alpha_test_value) {
                discard;
            }
        } else {
            if override_type_5_5 {
                let _e231 = color0_[3u];
                if (_e231 < alpha_test_value) {
                    discard;
                }
            }
        }
    }
    let _e233 = color0_;
    base = _e233;
    phi_688_ = override_type_5_6;
    if override_type_5_6 {
        let _e235 = unnamed.worldLightParams;
        phi_688_ = any((_e235.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e240 = phi_688_;
    if _e240 {
        let _e243 = unnamed.worldLightParams[1u];
        wetness = clamp(_e243, 0f, 1f);
        let _e247 = unnamed.worldLightParams[2u];
        frost = clamp(_e247, 0f, 1f);
        let _e249 = base;
        luminance = dot(_e249.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e252 = wetness;
        let _e254 = base;
        let _e256 = (_e254.xyz * mix(1f, 0.82f, _e252));
        base[0u] = _e256.x;
        base[1u] = _e256.y;
        base[2u] = _e256.z;
        let _e263 = base;
        let _e265 = luminance;
        let _e267 = luminance;
        let _e269 = luminance;
        let _e271 = frost;
        let _e274 = mix(_e263.xyz, vec3<f32>((_e265 * 0.88f), (_e267 * 0.94f), _e269), vec3((_e271 * 0.55f)));
        base[0u] = _e274.x;
        base[1u] = _e274.y;
        base[2u] = _e274.z;
    }
    let _e283 = unnamed.materialFactors[0u];
    if (_e283 >= 0f) {
        let _e286 = unnamed.materialBaseColor;
        let _e287 = base;
        base = (_e287 * _e286);
    }
    let _e289 = color0_;
    let _e292 = unnamed.emissionRadiance;
    let _e295 = base;
    let _e297 = (_e295.xyz + (_e289.xyz * _e292.xyz));
    base[0u] = _e297.x;
    base[1u] = _e297.y;
    base[2u] = _e297.z;
    let _e304 = wired_advanced_fog_enabled_u0028_();
    if _e304 {
        let _e305 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e305;
        let _e306 = base;
        let _e309 = unnamed.advancedFogColorDensity;
        let _e311 = fogAmount;
        let _e313 = mix(_e306.xyz, _e309.xyz, vec3(_e311));
        base[0u] = _e313.x;
        base[1u] = _e313.y;
        base[2u] = _e313.z;
    }
    if override_type_5_7 {
        let _e321 = base[3u];
        if (_e321 == 0f) {
            discard;
        }
    } else {
        if override_type_5_8 {
            let _e323 = base;
            let _e325 = base;
            if (dot(_e323.xyz, _e325.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e329 = base;
    out_color = _e329;
    let _e331 = color0_[3u];
    param_16 = _e331;
    let _e332 = wiredTemporalAtestConfidence_u0028_f1_u003b((&param_16));
    param_17 = _e332;
    let _e333 = base;
    param_18 = _e333;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_17), (&param_18));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(7) modelPosition: vec3<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    modelPosition_1 = modelPosition;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
