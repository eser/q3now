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
@id(6) override tex_mode: i32 = 0i;
override override_type_3_: bool = (tex_mode == 1i);
override override_type_3_1: bool = (tex_mode == 2i);
override override_type_3_2: bool = (lightmap_slot != 0i);
override override_type_3_3: bool = (lightmap_slot != 0i);
override override_type_3_4: bool = (lightmap_slot == 1i);
override override_type_3_5: bool = (lightmap_slot == 2i);
override override_type_3_6: bool = (lightmap_slot == 3i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_86_: bool;

    let _e97 = (*value);
    let _e98 = (*value);
    let _e100 = all((_e97 == _e98));
    phi_86_ = _e100;
    if _e100 {
        let _e101 = (*value);
        phi_86_ = all((abs(_e101) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e106 = phi_86_;
    return _e106;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_71_: bool;

    let _e97 = (*value_1);
    let _e98 = (*value_1);
    let _e100 = all((_e97 == _e98));
    phi_71_ = _e100;
    if _e100 {
        let _e101 = (*value_1);
        phi_71_ = all((abs(_e101) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e106 = phi_71_;
    return _e106;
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
    let _e108 = temporalOutcome_1;
    let _e109 = (_e108 != 1u);
    phi_110_ = _e109;
    if !(_e109) {
        let _e111 = temporalCurrentClip_1;
        param = _e111;
        let _e112 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_110_ = !(_e112);
    }
    let _e115 = phi_110_;
    phi_119_ = _e115;
    if !(_e115) {
        let _e117 = temporalPreviousClip_1;
        param_1 = _e117;
        let _e118 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_119_ = !(_e118);
    }
    let _e121 = phi_119_;
    phi_129_ = _e121;
    if !(_e121) {
        let _e124 = temporalCurrentClip_1[3u];
        phi_129_ = (_e124 <= 0.000001f);
    }
    let _e127 = phi_129_;
    phi_136_ = _e127;
    if !(_e127) {
        let _e130 = temporalPreviousClip_1[3u];
        phi_136_ = (_e130 <= 0.000001f);
    }
    let _e133 = phi_136_;
    if _e133 {
        return;
    }
    let _e134 = temporalCurrentClip_1;
    let _e137 = temporalCurrentClip_1[3u];
    currentNdc = (_e134.xy / vec2(_e137));
    let _e140 = temporalPreviousClip_1;
    let _e143 = temporalPreviousClip_1[3u];
    previousNdc = (_e140.xy / vec2(_e143));
    let _e146 = currentNdc;
    param_2 = _e146;
    let _e147 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e148 = !(_e147);
    phi_165_ = _e148;
    if !(_e148) {
        let _e150 = previousNdc;
        param_3 = _e150;
        let _e151 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_165_ = !(_e151);
    }
    let _e154 = phi_165_;
    if _e154 {
        return;
    }
    let _e155 = currentNdc;
    currentUv = ((_e155 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e158 = previousNdc;
    previousUv = ((_e158 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e161 = currentUv;
    let _e162 = previousUv;
    velocity = (_e161 - _e162);
    let _e164 = velocity;
    param_4 = _e164;
    let _e165 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e165) {
        return;
    }
    let _e167 = velocity;
    out_temporal_velocity = _e167;
    let _e168 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e168, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e99 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e99 + 0.5f));
    let _e104 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e106 = fogType;
    let _e109 = fogType;
    return (((_e104 > 0.5f) && (_e106 >= 1i)) && (_e109 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e99 = wired_advanced_fog_enabled_u0028_();
    if !(_e99) {
        return 0f;
    }
    let _e102 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e102, 0.000001f));
    let _e107 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e107 + 0.5f));
    let _e110 = fogType_1;
    if (_e110 == 1i) {
        let _e114 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e114 <= 0f) {
            return 0f;
        }
        let _e116 = viewDepth;
        let _e119 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e116 / _e119), 0f, 1f);
    }
    let _e124 = unnamed.advancedFogColorDensity[3u];
    let _e126 = viewDepth;
    opticalDepth = (max(_e124, 0f) * _e126);
    let _e128 = fogType_1;
    if (_e128 == 2i) {
        let _e130 = opticalDepth;
        return clamp((1f - exp(-(_e130))), 0f, 1f);
    }
    let _e135 = opticalDepth;
    let _e136 = opticalDepth;
    return clamp((1f - exp(-((_e135 * _e136)))), 0f, 1f);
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

    let _e109 = (*hist)[1u];
    let _e110 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e109 * _e110) - 1f))));
    let _e117 = (*hist)[0u];
    raw = clamp(_e117, 0f, 1f);
    let _e119 = raw;
    let _e120 = raw;
    let _e124 = confidence;
    v = mix(1f, (_e119 * (0.35f + (0.65f * _e120))), _e124);
    let _e126 = (*tint);
    c = clamp(_e126, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e128 = c;
    let _e131 = v;
    let _e133 = c;
    let _e137 = v;
    let _e139 = c;
    let _e143 = v;
    bounce = (((((((((_e128 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e131) - (_e133 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e137) + (_e139 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e143);
    let _e145 = (*baked);
    light = dot(_e145, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e147 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e147)));
    let _e151 = weight;
    let _e153 = v;
    let _e155 = v;
    gain = (1f - (((0.72f * _e151) * _e153) * (1f - _e155)));
    let _e159 = gain;
    let _e160 = bounce;
    let _e161 = v;
    let _e164 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e160, vec3(_e161), vec3<f32>(1f, 1f, 1f)), vec3(_e164)) * _e159);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e99 = (*rgb);
    let _e102 = unnamed.worldLightParams[0u];
    boosted = (_e99 * _e102);
    let _e105 = boosted[0u];
    let _e107 = boosted[1u];
    let _e109 = boosted[2u];
    peak = max(_e105, max(_e107, _e109));
    let _e112 = peak;
    if (_e112 > 1f) {
        let _e114 = peak;
        let _e115 = boosted;
        boosted = (_e115 / vec3(_e114));
    }
    let _e118 = boosted;
    return _e118;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e100 = (*c_1);
    (*c_1) = max(_e100, vec3<f32>(0f, 0f, 0f));
    let _e102 = (*c_1);
    cutoff = (_e102 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e104 = (*c_1);
    lo = (_e104 / vec3(12.92f));
    let _e107 = (*c_1);
    hi = pow(((_e107 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e112 = hi;
    let _e113 = lo;
    let _e114 = cutoff;
    return mix(_e112, _e113, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e114));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e102 = (*role);
    let _e104 = (*role);
    let _e109 = unnamed.packed_indices[(_e102 / 4u)][(_e104 % 4u)];
    let _e112 = (*role);
    let _e114 = (*role);
    let _e119 = unnamed.packed_indices[(_e112 / 4u)][(_e114 % 4u)];
    let _e124 = (*uv);
    let _e125 = textureSample(wired_bindless_images[(_e109 & 4095u)], wired_bindless_samplers[((_e119 >> bitcast<u32>(12i)) & 255u)], _e124);
    c_2 = _e125;
    let _e126 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e126))) == 0i) {
        let _e131 = c_2;
        param_5 = _e131.xyz;
        let _e133 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e133.x;
        c_2[1u] = _e133.y;
        c_2[2u] = _e133.z;
    }
    let _e140 = (*slot);
    if (lightmap_slot == (_e140 + 1i)) {
        let _e143 = c_2;
        param_6 = _e143.xyz;
        let _e145 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e145.x;
        c_2[1u] = _e145.y;
        c_2[2u] = _e145.z;
    }
    let _e152 = c_2;
    return _e152;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_7: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_8: u32;
    var param_9: vec2<f32>;
    var param_10: i32;
    var sampledColor1_: vec4<f32>;
    var param_11: u32;
    var param_12: vec2<f32>;
    var param_13: i32;
    var sampledColor2_: vec4<f32>;
    var param_14: u32;
    var param_15: vec2<f32>;
    var param_16: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_17: vec3<f32>;
    var param_18: vec3<f32>;
    var param_19: vec2<f32>;
    var param_20: f32;
    var fogAmount: f32;
    var param_21: f32;
    var param_22: vec4<f32>;
    var phi_650_: bool;
    var phi_725_: bool;

    let _e130 = frag_color0In_1;
    param_7 = _e130.xyz;
    let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e134 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e132.x, _e132.y, _e132.z, _e134);
    param_8 = 0u;
    let _e139 = frag_tex_coord0_1;
    param_9 = _e139;
    param_10 = 0i;
    let _e140 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_8), (&param_9), (&param_10));
    sampledColor0_ = _e140;
    param_11 = 1u;
    let _e141 = frag_tex_coord1_1;
    param_12 = _e141;
    param_13 = 1i;
    let _e142 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_11), (&param_12), (&param_13));
    sampledColor1_ = _e142;
    param_14 = 2u;
    let _e143 = frag_tex_coord2_1;
    param_15 = _e143;
    param_16 = 2i;
    let _e144 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_14), (&param_15), (&param_16));
    sampledColor2_ = _e144;
    let _e145 = sampledColor0_;
    let _e146 = frag_color0_;
    color0_ = (_e145 * _e146);
    if override_type_3_ {
        let _e148 = sampledColor1_;
        color1_ = _e148;
        let _e149 = sampledColor2_;
        color2_ = _e149;
        let _e150 = color0_;
        let _e152 = color1_;
        let _e155 = color2_;
        let _e157 = ((_e150.xyz + _e152.xyz) + _e155.xyz);
        let _e159 = color0_[3u];
        let _e161 = color1_[3u];
        let _e164 = color2_[3u];
        base = vec4<f32>(_e157.x, _e157.y, _e157.z, ((_e159 * _e161) * _e164));
    } else {
        if override_type_3_1 {
            let _e170 = sampledColor1_;
            let _e171 = frag_color0_;
            color1_1 = (_e170 * _e171);
            let _e173 = sampledColor2_;
            let _e174 = frag_color0_;
            color2_1 = (_e173 * _e174);
            let _e176 = color0_;
            let _e178 = color1_1;
            let _e181 = color2_1;
            let _e183 = ((_e176.xyz + _e178.xyz) + _e181.xyz);
            let _e185 = color0_[3u];
            let _e187 = color1_1[3u];
            let _e190 = color2_1[3u];
            base = vec4<f32>(_e183.x, _e183.y, _e183.z, ((_e185 * _e187) * _e190));
        } else {
            let _e196 = sampledColor1_;
            color1_2 = _e196;
            let _e197 = sampledColor2_;
            color2_2 = _e197;
            let _e198 = color0_;
            let _e200 = color1_2;
            let _e203 = color2_2;
            let _e205 = ((_e198.xyz * _e200.xyz) * _e203.xyz);
            base[0u] = _e205.x;
            base[1u] = _e205.y;
            base[2u] = _e205.z;
            let _e213 = color0_[3u];
            let _e215 = color1_2[3u];
            let _e218 = color2_2[3u];
            base[3u] = ((_e213 * _e215) * _e218);
        }
    }
    phi_650_ = override_type_3_2;
    if override_type_3_2 {
        let _e222 = unnamed.worldLightParams;
        phi_650_ = any((_e222.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e227 = phi_650_;
    if _e227 {
        let _e230 = unnamed.worldLightParams[1u];
        wetness = clamp(_e230, 0f, 1f);
        let _e234 = unnamed.worldLightParams[2u];
        frost = clamp(_e234, 0f, 1f);
        let _e236 = base;
        luminance = dot(_e236.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e239 = wetness;
        let _e241 = base;
        let _e243 = (_e241.xyz * mix(1f, 0.82f, _e239));
        base[0u] = _e243.x;
        base[1u] = _e243.y;
        base[2u] = _e243.z;
        let _e250 = base;
        let _e252 = luminance;
        let _e254 = luminance;
        let _e256 = luminance;
        let _e258 = frost;
        let _e261 = mix(_e250.xyz, vec3<f32>((_e252 * 0.88f), (_e254 * 0.94f), _e256), vec3((_e258 * 0.55f)));
        base[0u] = _e261.x;
        base[1u] = _e261.y;
        base[2u] = _e261.z;
    }
    let _e270 = unnamed.materialFactors[0u];
    if (_e270 >= 0f) {
        let _e273 = unnamed.materialBaseColor;
        let _e274 = base;
        base = (_e274 * _e273);
    }
    let _e279 = unnamed.packed_indices[2i][3u];
    let _e281 = ((_e279 != 0u) && override_type_3_3);
    phi_725_ = _e281;
    if _e281 {
        let _e282 = textureDimensions(gtaoMap, 0i);
        phi_725_ = (vec2<i32>(_e282).x > 8i);
    }
    let _e287 = phi_725_;
    if _e287 {
        let _e288 = sampledColor0_;
        tint_1 = _e288.xyz;
        if override_type_3_4 {
            let _e290 = sampledColor1_;
            tint_1 = _e290.xyz;
        }
        let _e292 = sampledColor0_;
        baked_1 = _e292.xyz;
        if override_type_3_5 {
            let _e294 = sampledColor1_;
            baked_1 = _e294.xyz;
        }
        if override_type_3_6 {
            let _e296 = sampledColor2_;
            baked_1 = _e296.xyz;
        }
        let _e298 = gl_FragCoord_1;
        let _e301 = textureLoad(gtaoMap, vec2<i32>(_e298.xy), 0i);
        let _e302 = tint_1;
        param_17 = _e302;
        let _e303 = baked_1;
        param_18 = _e303;
        param_19 = _e301.xy;
        let _e306 = gl_FragCoord_1[3u];
        param_20 = _e306;
        let _e307 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
        let _e308 = base;
        let _e310 = (_e308.xyz * _e307);
        base[0u] = _e310.x;
        base[1u] = _e310.y;
        base[2u] = _e310.z;
    }
    let _e317 = color0_;
    let _e320 = unnamed.emissionRadiance;
    let _e323 = base;
    let _e325 = (_e323.xyz + (_e317.xyz * _e320.xyz));
    base[0u] = _e325.x;
    base[1u] = _e325.y;
    base[2u] = _e325.z;
    let _e332 = wired_advanced_fog_enabled_u0028_();
    if _e332 {
        let _e333 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e333;
        let _e334 = base;
        let _e337 = unnamed.advancedFogColorDensity;
        let _e339 = fogAmount;
        let _e341 = mix(_e334.xyz, _e337.xyz, vec3(_e339));
        base[0u] = _e341.x;
        base[1u] = _e341.y;
        base[2u] = _e341.z;
    }
    if override_type_3_7 {
        let _e349 = base[3u];
        if (_e349 == 0f) {
            discard;
        }
    } else {
        if override_type_3_8 {
            let _e351 = base;
            let _e353 = base;
            if (dot(_e351.xyz, _e353.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e357 = base;
    out_color = _e357;
    param_21 = 1f;
    let _e358 = base;
    param_22 = _e358;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_21), (&param_22));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
