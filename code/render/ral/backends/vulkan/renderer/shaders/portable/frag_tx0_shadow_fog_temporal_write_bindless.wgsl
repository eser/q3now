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
@group(2) @binding(0)
var shadowMap: texture_2d_array<f32>;
@group(2) @binding(32)
var shadowMap_sampler: sampler;
var<private> shadowData_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> fog_tex_coord_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_93_: bool;

    let _e91 = (*value);
    let _e92 = (*value);
    let _e94 = all((_e91 == _e92));
    phi_93_ = _e94;
    if _e94 {
        let _e95 = (*value);
        phi_93_ = all((abs(_e95) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e100 = phi_93_;
    return _e100;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_78_: bool;

    let _e91 = (*value_1);
    let _e92 = (*value_1);
    let _e94 = all((_e91 == _e92));
    phi_78_ = _e94;
    if _e94 {
        let _e95 = (*value_1);
        phi_78_ = all((abs(_e95) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e100 = phi_78_;
    return _e100;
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
    var phi_117_: bool;
    var phi_126_: bool;
    var phi_136_: bool;
    var phi_143_: bool;
    var phi_172_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e102 = temporalOutcome_1;
    let _e103 = (_e102 != 1u);
    phi_117_ = _e103;
    if !(_e103) {
        let _e105 = temporalCurrentClip_1;
        param = _e105;
        let _e106 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_117_ = !(_e106);
    }
    let _e109 = phi_117_;
    phi_126_ = _e109;
    if !(_e109) {
        let _e111 = temporalPreviousClip_1;
        param_1 = _e111;
        let _e112 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_126_ = !(_e112);
    }
    let _e115 = phi_126_;
    phi_136_ = _e115;
    if !(_e115) {
        let _e118 = temporalCurrentClip_1[3u];
        phi_136_ = (_e118 <= 0.000001f);
    }
    let _e121 = phi_136_;
    phi_143_ = _e121;
    if !(_e121) {
        let _e124 = temporalPreviousClip_1[3u];
        phi_143_ = (_e124 <= 0.000001f);
    }
    let _e127 = phi_143_;
    if _e127 {
        return;
    }
    let _e128 = temporalCurrentClip_1;
    let _e131 = temporalCurrentClip_1[3u];
    currentNdc = (_e128.xy / vec2(_e131));
    let _e134 = temporalPreviousClip_1;
    let _e137 = temporalPreviousClip_1[3u];
    previousNdc = (_e134.xy / vec2(_e137));
    let _e140 = currentNdc;
    param_2 = _e140;
    let _e141 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e142 = !(_e141);
    phi_172_ = _e142;
    if !(_e142) {
        let _e144 = previousNdc;
        param_3 = _e144;
        let _e145 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_172_ = !(_e145);
    }
    let _e148 = phi_172_;
    if _e148 {
        return;
    }
    let _e149 = currentNdc;
    currentUv = ((_e149 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e152 = previousNdc;
    previousUv = ((_e152 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e155 = currentUv;
    let _e156 = previousUv;
    velocity = (_e155 - _e156);
    let _e158 = velocity;
    param_4 = _e158;
    let _e159 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e159) {
        return;
    }
    let _e161 = velocity;
    out_temporal_velocity = _e161;
    let _e162 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e162, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e93 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e93 + 0.5f));
    let _e98 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e100 = fogType;
    let _e103 = fogType;
    return (((_e98 > 0.5f) && (_e100 >= 1i)) && (_e103 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e93 = wired_advanced_fog_enabled_u0028_();
    if !(_e93) {
        return 0f;
    }
    let _e96 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e96, 0.000001f));
    let _e101 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e101 + 0.5f));
    let _e104 = fogType_1;
    if (_e104 == 1i) {
        let _e108 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e108 <= 0f) {
            return 0f;
        }
        let _e110 = viewDepth;
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e110 / _e113), 0f, 1f);
    }
    let _e118 = unnamed.advancedFogColorDensity[3u];
    let _e120 = viewDepth;
    opticalDepth = (max(_e118, 0f) * _e120);
    let _e122 = fogType_1;
    if (_e122 == 2i) {
        let _e124 = opticalDepth;
        return clamp((1f - exp(-(_e124))), 0f, 1f);
    }
    let _e129 = opticalDepth;
    let _e130 = opticalDepth;
    return clamp((1f - exp(-((_e129 * _e130)))), 0f, 1f);
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c: i32;
    var p: vec3<f32>;
    var xy: vec3<i32>;
    var z: f32;
    var world: f32;
    var model: f32;
    var phi_467_: bool;
    var phi_474_: bool;

    (*outCascade) = 0i;
    c = 0i;
    loop {
        let _e99 = c;
        if (_e99 < 3i) {
            let _e101 = c;
            let _e104 = unnamed.cascadeMVP[_e101];
            let _e105 = (*worldPos);
            p = (_e104 * vec4<f32>(_e105.x, _e105.y, _e105.z, 1f)).xyz;
            let _e113 = p[0u];
            let _e116 = p[1u];
            let _e119 = (max(abs(_e113), abs(_e116)) >= 0.99f);
            phi_467_ = _e119;
            if !(_e119) {
                let _e122 = p[2u];
                phi_467_ = (_e122 <= 0f);
            }
            let _e125 = phi_467_;
            phi_474_ = _e125;
            if !(_e125) {
                let _e128 = p[2u];
                phi_474_ = (_e128 >= 1f);
            }
            let _e131 = phi_474_;
            if _e131 {
                continue;
            }
            let _e132 = c;
            (*outCascade) = _e132;
            let _e133 = p;
            let _e138 = vec2<i32>(((_e133.xy * 128f) + vec2(128f)));
            let _e139 = c;
            xy = vec3<i32>(_e138.x, _e138.y, _e139);
            let _e144 = p[2u];
            let _e145 = c;
            let _e146 = c;
            z = (_e144 - ((1.5f + (f32((_e145 * _e146)) * 2f)) / 8192f));
            let _e153 = xy;
            let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
            let _e161 = z;
            world = select(1f, 0.88f, (_e159.x < _e161));
            let _e164 = xy;
            let _e165 = (_e164 + vec3<i32>(256i, 0i, 0i));
            let _e171 = textureLoad(shadowMap, vec2<i32>(_e165.x, _e165.y), i32(_e165.z), 0i);
            let _e173 = z;
            model = select(1f, 0.48f, (_e171.x < _e173));
            let _e176 = world;
            let _e177 = model;
            return (_e176 * _e177);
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
    var param_5: vec3<f32>;
    var param_6: f32;
    var param_7: i32;

    let _e96 = (*rgb);
    let _e97 = shadowData_1;
    param_5 = _e97.xyz;
    let _e100 = shadowData_1[3u];
    param_6 = _e100;
    let _e101 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_5), (&param_6), (&param_7));
    let _e102 = param_7;
    ignoredCascade = _e102;
    return (_e96 * _e101);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_8: vec3<f32>;
    var param_9: vec2<f32>;

    if override_type_3_ {
        let _e93 = (*rgb_1);
        param_8 = _e93;
        let _e94 = frag_tex_coord0_1;
        param_9 = _e94;
        let _e95 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_8), (&param_9));
        return _e95;
    }
    let _e96 = (*rgb_1);
    return _e96;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e93 = (*rgb_2);
    let _e96 = unnamed.worldLightParams[0u];
    boosted = (_e93 * _e96);
    let _e99 = boosted[0u];
    let _e101 = boosted[1u];
    let _e103 = boosted[2u];
    peak = max(_e99, max(_e101, _e103));
    let _e106 = peak;
    if (_e106 > 1f) {
        let _e108 = peak;
        let _e109 = boosted;
        boosted = (_e109 / vec3(_e108));
    }
    let _e112 = boosted;
    return _e112;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e94 = (*c_1);
    (*c_1) = max(_e94, vec3<f32>(0f, 0f, 0f));
    let _e96 = (*c_1);
    cutoff = (_e96 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e98 = (*c_1);
    lo = (_e98 / vec3(12.92f));
    let _e101 = (*c_1);
    hi = pow(((_e101 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e106 = hi;
    let _e107 = lo;
    let _e108 = cutoff;
    return mix(_e106, _e107, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e108));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_10: vec3<f32>;
    var param_11: vec3<f32>;

    let _e96 = (*role);
    let _e98 = (*role);
    let _e103 = unnamed.packed_indices[(_e96 / 4u)][(_e98 % 4u)];
    let _e106 = (*role);
    let _e108 = (*role);
    let _e113 = unnamed.packed_indices[(_e106 / 4u)][(_e108 % 4u)];
    let _e118 = (*uv);
    let _e119 = textureSample(wired_bindless_images[(_e103 & 4095u)], wired_bindless_samplers[((_e113 >> bitcast<u32>(12i)) & 255u)], _e118);
    c_2 = _e119;
    let _e120 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e120))) == 0i) {
        let _e125 = c_2;
        param_10 = _e125.xyz;
        let _e127 = sRGBToLinear_u0028_vf3_u003b((&param_10));
        c_2[0u] = _e127.x;
        c_2[1u] = _e127.y;
        c_2[2u] = _e127.z;
    }
    let _e134 = (*slot);
    if (lightmap_slot == (_e134 + 1i)) {
        let _e137 = c_2;
        param_11 = _e137.xyz;
        let _e139 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_11));
        c_2[0u] = _e139.x;
        c_2[1u] = _e139.y;
        c_2[2u] = _e139.z;
    }
    let _e146 = c_2;
    return _e146;
}

fn main_1() {
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_12: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_13: u32;
    var param_14: vec2<f32>;
    var param_15: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_16: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var fogAmount: f32;
    var param_17: f32;
    var param_18: vec4<f32>;

    let _e109 = unnamed.packed_indices[0i][3u];
    let _e115 = unnamed.packed_indices[0i][3u];
    let _e120 = fog_tex_coord_1;
    let _e121 = textureSample(wired_bindless_images[(_e109 & 4095u)], wired_bindless_samplers[((_e115 >> bitcast<u32>(12i)) & 255u)], _e120);
    fog = _e121;
    let _e122 = frag_color0In_1;
    param_12 = _e122.xyz;
    let _e124 = sRGBToLinear_u0028_vf3_u003b((&param_12));
    let _e126 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e124.x, _e124.y, _e124.z, _e126);
    param_13 = 0u;
    let _e131 = frag_tex_coord0_1;
    param_14 = _e131;
    param_15 = 0i;
    let _e132 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_13), (&param_14), (&param_15));
    sampledColor0_ = _e132;
    let _e133 = sampledColor0_;
    let _e134 = frag_color0_;
    color0_ = (_e133 * _e134);
    let _e136 = color0_;
    base = _e136;
    let _e137 = color0_;
    base = _e137;
    let _e138 = base;
    param_16 = _e138.xyz;
    let _e140 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_16));
    base[0u] = _e140.x;
    base[1u] = _e140.y;
    base[2u] = _e140.z;
    if override_type_3_1 {
        let _e149 = unnamed.worldLightParams[1u];
        wetness = clamp(_e149, 0f, 1f);
        let _e153 = unnamed.worldLightParams[2u];
        frost = clamp(_e153, 0f, 1f);
        let _e155 = base;
        luminance = dot(_e155.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e158 = wetness;
        let _e160 = base;
        let _e162 = (_e160.xyz * mix(1f, 0.82f, _e158));
        base[0u] = _e162.x;
        base[1u] = _e162.y;
        base[2u] = _e162.z;
        let _e169 = base;
        let _e171 = luminance;
        let _e173 = luminance;
        let _e175 = luminance;
        let _e177 = frost;
        let _e180 = mix(_e169.xyz, vec3<f32>((_e171 * 0.88f), (_e173 * 0.94f), _e175), vec3((_e177 * 0.55f)));
        base[0u] = _e180.x;
        base[1u] = _e180.y;
        base[2u] = _e180.z;
    }
    let _e189 = unnamed.materialFactors[0u];
    if (_e189 >= 0f) {
        let _e192 = unnamed.materialBaseColor;
        let _e193 = base;
        base = (_e193 * _e192);
    }
    let _e195 = color0_;
    let _e198 = unnamed.emissionRadiance;
    let _e201 = base;
    let _e203 = (_e201.xyz + (_e195.xyz * _e198.xyz));
    base[0u] = _e203.x;
    base[1u] = _e203.y;
    base[2u] = _e203.z;
    let _e210 = wired_advanced_fog_enabled_u0028_();
    if _e210 {
        let _e211 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e211;
        if override_type_3_2 {
            let _e212 = fogAmount;
            let _e214 = base;
            let _e216 = (_e214.xyz * (1f - _e212));
            base[0u] = _e216.x;
            base[1u] = _e216.y;
            base[2u] = _e216.z;
        } else {
            if override_type_3_3 {
                let _e223 = fogAmount;
                let _e225 = base;
                base = (_e225 * (1f - _e223));
            } else {
                if override_type_3_4 {
                    let _e227 = fogAmount;
                    let _e230 = base[3u];
                    base[3u] = (_e230 * (1f - _e227));
                } else {
                    let _e233 = base;
                    let _e236 = unnamed.advancedFogColorDensity;
                    let _e238 = fogAmount;
                    let _e240 = mix(_e233.xyz, _e236.xyz, vec3(_e238));
                    base[0u] = _e240.x;
                    base[1u] = _e240.y;
                    base[2u] = _e240.z;
                }
            }
        }
    } else {
        if override_type_3_5 {
            let _e247 = base;
            let _e250 = fog[3u];
            let _e252 = (_e247.xyz * (1f - _e250));
            base[0u] = _e252.x;
            base[1u] = _e252.y;
            base[2u] = _e252.z;
        } else {
            if override_type_3_6 {
                let _e259 = base;
                let _e261 = fog[3u];
                base = (_e259 * (1f - _e261));
            } else {
                if override_type_3_7 {
                    let _e265 = base[3u];
                    let _e267 = fog[3u];
                    base[3u] = (_e265 * (1f - _e267));
                } else {
                    let _e271 = base;
                    let _e272 = fog;
                    let _e274 = unnamed.fogColor;
                    let _e277 = fog[3u];
                    base = mix(_e271, (_e272 * _e274), vec4(_e277));
                }
            }
        }
    }
    if override_type_3_8 {
        let _e281 = base[3u];
        if (_e281 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e283 = base;
            let _e285 = base;
            if (dot(_e283.xyz, _e285.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e289 = base;
    out_color = _e289;
    param_17 = 1f;
    let _e290 = base;
    param_18 = _e290;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_17), (&param_18));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
