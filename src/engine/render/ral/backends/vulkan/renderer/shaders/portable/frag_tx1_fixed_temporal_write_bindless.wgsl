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

@id(4) override tex_domain: i32 = 0i;
@id(26) override lightmap_slot: i32 = 0i;
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_3_: bool = (tex_mode == 1i);
override override_type_3_1: bool = (tex_mode == 2i);
override override_type_3_2: bool = (lightmap_slot != 0i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot == 1i);
override override_type_3_5: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_6: bool = (discard_mode == 1i);
override override_type_3_7: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_86_: bool;

    let _e96 = (*value);
    let _e97 = (*value);
    let _e99 = all((_e96 == _e97));
    phi_86_ = _e99;
    if _e99 {
        let _e100 = (*value);
        phi_86_ = all((abs(_e100) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e105 = phi_86_;
    return _e105;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_71_: bool;

    let _e96 = (*value_1);
    let _e97 = (*value_1);
    let _e99 = all((_e96 == _e97));
    phi_71_ = _e99;
    if _e99 {
        let _e100 = (*value_1);
        phi_71_ = all((abs(_e100) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e105 = phi_71_;
    return _e105;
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
    var phi_110_: bool;
    var phi_119_: bool;
    var phi_129_: bool;
    var phi_136_: bool;
    var phi_165_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e107 = temporalOutcome_1;
    let _e108 = (_e107 != 1u);
    phi_110_ = _e108;
    if !(_e108) {
        let _e110 = temporalCurrentClip_1;
        param = _e110;
        let _e111 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_110_ = !(_e111);
    }
    let _e114 = phi_110_;
    phi_119_ = _e114;
    if !(_e114) {
        let _e116 = temporalPreviousClip_1;
        param_1 = _e116;
        let _e117 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_119_ = !(_e117);
    }
    let _e120 = phi_119_;
    phi_129_ = _e120;
    if !(_e120) {
        let _e123 = temporalCurrentClip_1[3u];
        phi_129_ = (_e123 <= 0.000001f);
    }
    let _e126 = phi_129_;
    phi_136_ = _e126;
    if !(_e126) {
        let _e129 = temporalPreviousClip_1[3u];
        phi_136_ = (_e129 <= 0.000001f);
    }
    let _e132 = phi_136_;
    if _e132 {
        return;
    }
    let _e133 = temporalCurrentClip_1;
    let _e136 = temporalCurrentClip_1[3u];
    currentNdc = (_e133.xy / vec2(_e136));
    let _e139 = temporalPreviousClip_1;
    let _e142 = temporalPreviousClip_1[3u];
    previousNdc = (_e139.xy / vec2(_e142));
    let _e145 = currentNdc;
    param_2 = _e145;
    let _e146 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e147 = !(_e146);
    phi_165_ = _e147;
    if !(_e147) {
        let _e149 = previousNdc;
        param_3 = _e149;
        let _e150 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_165_ = !(_e150);
    }
    let _e153 = phi_165_;
    if _e153 {
        return;
    }
    let _e154 = currentNdc;
    currentUv = ((_e154 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e157 = previousNdc;
    previousUv = ((_e157 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e160 = currentUv;
    let _e161 = previousUv;
    velocity = (_e160 - _e161);
    let _e163 = velocity;
    param_4 = _e163;
    let _e164 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e164) {
        return;
    }
    let _e166 = velocity;
    out_temporal_velocity = _e166;
    let _e167 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e167, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e98 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e98 + 0.5f));
    let _e103 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e105 = fogType;
    let _e108 = fogType;
    return (((_e103 > 0.5f) && (_e105 >= 1i)) && (_e108 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e98 = wired_advanced_fog_enabled_u0028_();
    if !(_e98) {
        return 0f;
    }
    let _e101 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e101, 0.000001f));
    let _e106 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e106 + 0.5f));
    let _e109 = fogType_1;
    if (_e109 == 1i) {
        let _e113 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e113 <= 0f) {
            return 0f;
        }
        let _e115 = viewDepth;
        let _e118 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e115 / _e118), 0f, 1f);
    }
    let _e123 = unnamed.advancedFogColorDensity[3u];
    let _e125 = viewDepth;
    opticalDepth = (max(_e123, 0f) * _e125);
    let _e127 = fogType_1;
    if (_e127 == 2i) {
        let _e129 = opticalDepth;
        return clamp((1f - exp(-(_e129))), 0f, 1f);
    }
    let _e134 = opticalDepth;
    let _e135 = opticalDepth;
    return clamp((1f - exp(-((_e134 * _e135)))), 0f, 1f);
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

    let _e108 = (*hist)[1u];
    let _e109 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e108 * _e109) - 1f))));
    let _e116 = (*hist)[0u];
    raw = clamp(_e116, 0f, 1f);
    let _e118 = raw;
    let _e119 = raw;
    let _e123 = confidence;
    v = mix(1f, (_e118 * (0.35f + (0.65f * _e119))), _e123);
    let _e125 = (*tint);
    c = clamp(_e125, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e127 = c;
    let _e130 = v;
    let _e132 = c;
    let _e136 = v;
    let _e138 = c;
    let _e142 = v;
    bounce = (((((((((_e127 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e130) - (_e132 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e136) + (_e138 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e142);
    let _e144 = (*baked);
    light = dot(_e144, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e146 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e146)));
    let _e150 = weight;
    let _e152 = v;
    let _e154 = v;
    gain = (1f - (((0.72f * _e150) * _e152) * (1f - _e154)));
    let _e158 = gain;
    let _e159 = bounce;
    let _e160 = v;
    let _e163 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e159, vec3(_e160), vec3<f32>(1f, 1f, 1f)), vec3(_e163)) * _e158);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e98 = (*rgb);
    let _e101 = unnamed.worldLightParams[0u];
    boosted = (_e98 * _e101);
    let _e104 = boosted[0u];
    let _e106 = boosted[1u];
    let _e108 = boosted[2u];
    peak = max(_e104, max(_e106, _e108));
    let _e111 = peak;
    if (_e111 > 1f) {
        let _e113 = peak;
        let _e114 = boosted;
        boosted = (_e114 / vec3(_e113));
    }
    let _e117 = boosted;
    return _e117;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e99 = (*c_1);
    (*c_1) = max(_e99, vec3<f32>(0f, 0f, 0f));
    let _e101 = (*c_1);
    cutoff = (_e101 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e103 = (*c_1);
    lo = (_e103 / vec3(12.92f));
    let _e106 = (*c_1);
    hi = pow(((_e106 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e111 = hi;
    let _e112 = lo;
    let _e113 = cutoff;
    return mix(_e111, _e112, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e113));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e101 = (*role);
    let _e103 = (*role);
    let _e108 = unnamed.packed_indices[(_e101 / 4u)][(_e103 % 4u)];
    let _e111 = (*role);
    let _e113 = (*role);
    let _e118 = unnamed.packed_indices[(_e111 / 4u)][(_e113 % 4u)];
    let _e123 = (*uv);
    let _e124 = textureSample(wired_bindless_images[(_e108 & 4095u)], wired_bindless_samplers[((_e118 >> bitcast<u32>(12i)) & 255u)], _e123);
    c_2 = _e124;
    let _e125 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e125))) == 0i) {
        let _e130 = c_2;
        param_5 = _e130.xyz;
        let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e132.x;
        c_2[1u] = _e132.y;
        c_2[2u] = _e132.z;
    }
    let _e139 = (*slot);
    if (lightmap_slot == (_e139 + 1i)) {
        let _e142 = c_2;
        param_6 = _e142.xyz;
        let _e144 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e144.x;
        c_2[1u] = _e144.y;
        c_2[2u] = _e144.z;
    }
    let _e151 = c_2;
    return _e151;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_7: u32;
    var param_8: vec2<f32>;
    var param_9: i32;
    var sampledColor1_: vec4<f32>;
    var param_10: u32;
    var param_11: vec2<f32>;
    var param_12: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_13: vec3<f32>;
    var param_14: vec3<f32>;
    var param_15: vec2<f32>;
    var param_16: f32;
    var fogAmount: f32;
    var param_17: f32;
    var param_18: vec4<f32>;
    var phi_614_: bool;
    var phi_689_: bool;

    param_7 = 0u;
    let _e121 = frag_tex_coord0_1;
    param_8 = _e121;
    param_9 = 0i;
    let _e122 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e122;
    param_10 = 1u;
    let _e123 = frag_tex_coord1_1;
    param_11 = _e123;
    param_12 = 1i;
    let _e124 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor1_ = _e124;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e129 = sampledColor0_;
    let _e130 = frag_color;
    color0_ = (_e129 * _e130);
    if override_type_3_ {
        let _e132 = sampledColor1_;
        color1_ = _e132;
        let _e133 = color0_;
        let _e135 = color1_;
        let _e137 = (_e133.xyz + _e135.xyz);
        let _e139 = color0_[3u];
        let _e141 = color1_[3u];
        base = vec4<f32>(_e137.x, _e137.y, _e137.z, (_e139 * _e141));
    } else {
        if override_type_3_1 {
            let _e147 = sampledColor1_;
            let _e148 = frag_color;
            color1_1 = (_e147 * _e148);
            let _e150 = color0_;
            let _e152 = color1_1;
            let _e154 = (_e150.xyz + _e152.xyz);
            let _e156 = color0_[3u];
            let _e158 = color1_1[3u];
            base = vec4<f32>(_e154.x, _e154.y, _e154.z, (_e156 * _e158));
        } else {
            let _e164 = sampledColor1_;
            let _e165 = frag_color;
            color1_2 = (_e164 * _e165);
            let _e167 = color0_;
            let _e169 = color1_2;
            let _e171 = (_e167.xyz * _e169.xyz);
            base[0u] = _e171.x;
            base[1u] = _e171.y;
            base[2u] = _e171.z;
            let _e179 = color0_[3u];
            let _e181 = color1_2[3u];
            base[3u] = (_e179 * _e181);
        }
    }
    phi_614_ = override_type_3_2;
    if override_type_3_2 {
        let _e185 = unnamed.worldLightParams;
        phi_614_ = any((_e185.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e190 = phi_614_;
    if _e190 {
        let _e193 = unnamed.worldLightParams[1u];
        wetness = clamp(_e193, 0f, 1f);
        let _e197 = unnamed.worldLightParams[2u];
        frost = clamp(_e197, 0f, 1f);
        let _e199 = base;
        luminance = dot(_e199.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e202 = wetness;
        let _e204 = base;
        let _e206 = (_e204.xyz * mix(1f, 0.82f, _e202));
        base[0u] = _e206.x;
        base[1u] = _e206.y;
        base[2u] = _e206.z;
        let _e213 = base;
        let _e215 = luminance;
        let _e217 = luminance;
        let _e219 = luminance;
        let _e221 = frost;
        let _e224 = mix(_e213.xyz, vec3<f32>((_e215 * 0.88f), (_e217 * 0.94f), _e219), vec3((_e221 * 0.55f)));
        base[0u] = _e224.x;
        base[1u] = _e224.y;
        base[2u] = _e224.z;
    }
    let _e233 = unnamed.materialFactors[0u];
    if (_e233 >= 0f) {
        let _e236 = unnamed.materialBaseColor;
        let _e237 = base;
        base = (_e237 * _e236);
    }
    let _e242 = unnamed.packed_indices[2i][3u];
    let _e244 = ((_e242 != 0u) && override_type_3_3);
    phi_689_ = _e244;
    if _e244 {
        let _e245 = textureDimensions(gtaoMap, 0i);
        phi_689_ = (vec2<i32>(_e245).x > 8i);
    }
    let _e250 = phi_689_;
    if _e250 {
        let _e251 = sampledColor0_;
        tint_1 = _e251.xyz;
        if override_type_3_4 {
            let _e253 = sampledColor1_;
            tint_1 = _e253.xyz;
        }
        let _e255 = sampledColor0_;
        baked_1 = _e255.xyz;
        if override_type_3_5 {
            let _e257 = sampledColor1_;
            baked_1 = _e257.xyz;
        }
        let _e259 = gl_FragCoord_1;
        let _e262 = textureLoad(gtaoMap, vec2<i32>(_e259.xy), 0i);
        let _e263 = tint_1;
        param_13 = _e263;
        let _e264 = baked_1;
        param_14 = _e264;
        param_15 = _e262.xy;
        let _e267 = gl_FragCoord_1[3u];
        param_16 = _e267;
        let _e268 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
        let _e269 = base;
        let _e271 = (_e269.xyz * _e268);
        base[0u] = _e271.x;
        base[1u] = _e271.y;
        base[2u] = _e271.z;
    }
    let _e278 = color0_;
    let _e281 = unnamed.emissionRadiance;
    let _e284 = base;
    let _e286 = (_e284.xyz + (_e278.xyz * _e281.xyz));
    base[0u] = _e286.x;
    base[1u] = _e286.y;
    base[2u] = _e286.z;
    let _e293 = wired_advanced_fog_enabled_u0028_();
    if _e293 {
        let _e294 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e294;
        let _e295 = base;
        let _e298 = unnamed.advancedFogColorDensity;
        let _e300 = fogAmount;
        let _e302 = mix(_e295.xyz, _e298.xyz, vec3(_e300));
        base[0u] = _e302.x;
        base[1u] = _e302.y;
        base[2u] = _e302.z;
    }
    if override_type_3_6 {
        let _e310 = base[3u];
        if (_e310 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e312 = base;
            let _e314 = base;
            if (dot(_e312.xyz, _e314.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e318 = base;
    out_color = _e318;
    param_17 = 1f;
    let _e319 = base;
    param_18 = _e319;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_17), (&param_18));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
