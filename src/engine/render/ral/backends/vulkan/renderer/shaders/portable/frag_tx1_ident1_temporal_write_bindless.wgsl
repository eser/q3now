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

    let _e94 = (*value);
    let _e95 = (*value);
    let _e97 = all((_e94 == _e95));
    phi_86_ = _e97;
    if _e97 {
        let _e98 = (*value);
        phi_86_ = all((abs(_e98) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e103 = phi_86_;
    return _e103;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_71_: bool;

    let _e94 = (*value_1);
    let _e95 = (*value_1);
    let _e97 = all((_e94 == _e95));
    phi_71_ = _e97;
    if _e97 {
        let _e98 = (*value_1);
        phi_71_ = all((abs(_e98) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e103 = phi_71_;
    return _e103;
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
    let _e105 = temporalOutcome_1;
    let _e106 = (_e105 != 1u);
    phi_110_ = _e106;
    if !(_e106) {
        let _e108 = temporalCurrentClip_1;
        param = _e108;
        let _e109 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_110_ = !(_e109);
    }
    let _e112 = phi_110_;
    phi_119_ = _e112;
    if !(_e112) {
        let _e114 = temporalPreviousClip_1;
        param_1 = _e114;
        let _e115 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_119_ = !(_e115);
    }
    let _e118 = phi_119_;
    phi_129_ = _e118;
    if !(_e118) {
        let _e121 = temporalCurrentClip_1[3u];
        phi_129_ = (_e121 <= 0.000001f);
    }
    let _e124 = phi_129_;
    phi_136_ = _e124;
    if !(_e124) {
        let _e127 = temporalPreviousClip_1[3u];
        phi_136_ = (_e127 <= 0.000001f);
    }
    let _e130 = phi_136_;
    if _e130 {
        return;
    }
    let _e131 = temporalCurrentClip_1;
    let _e134 = temporalCurrentClip_1[3u];
    currentNdc = (_e131.xy / vec2(_e134));
    let _e137 = temporalPreviousClip_1;
    let _e140 = temporalPreviousClip_1[3u];
    previousNdc = (_e137.xy / vec2(_e140));
    let _e143 = currentNdc;
    param_2 = _e143;
    let _e144 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e145 = !(_e144);
    phi_165_ = _e145;
    if !(_e145) {
        let _e147 = previousNdc;
        param_3 = _e147;
        let _e148 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_165_ = !(_e148);
    }
    let _e151 = phi_165_;
    if _e151 {
        return;
    }
    let _e152 = currentNdc;
    currentUv = ((_e152 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e155 = previousNdc;
    previousUv = ((_e155 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e158 = currentUv;
    let _e159 = previousUv;
    velocity = (_e158 - _e159);
    let _e161 = velocity;
    param_4 = _e161;
    let _e162 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e162) {
        return;
    }
    let _e164 = velocity;
    out_temporal_velocity = _e164;
    let _e165 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e165, 0f, 1f), 0f, 0f, 1f);
    return;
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
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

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
        param_5 = _e128.xyz;
        let _e130 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e130.x;
        c_2[1u] = _e130.y;
        c_2[2u] = _e130.z;
    }
    let _e137 = (*slot);
    if (lightmap_slot == (_e137 + 1i)) {
        let _e140 = c_2;
        param_6 = _e140.xyz;
        let _e142 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e142.x;
        c_2[1u] = _e142.y;
        c_2[2u] = _e142.z;
    }
    let _e149 = c_2;
    return _e149;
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
    var phi_601_: bool;
    var phi_676_: bool;

    param_7 = 0u;
    let _e118 = frag_tex_coord0_1;
    param_8 = _e118;
    param_9 = 0i;
    let _e119 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_7), (&param_8), (&param_9));
    sampledColor0_ = _e119;
    param_10 = 1u;
    let _e120 = frag_tex_coord1_1;
    param_11 = _e120;
    param_12 = 1i;
    let _e121 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_10), (&param_11), (&param_12));
    sampledColor1_ = _e121;
    let _e122 = sampledColor0_;
    color0_ = _e122;
    if override_type_3_ {
        let _e123 = sampledColor1_;
        color1_ = _e123;
        let _e124 = color0_;
        let _e126 = color1_;
        let _e128 = (_e124.xyz + _e126.xyz);
        let _e130 = color0_[3u];
        let _e132 = color1_[3u];
        base = vec4<f32>(_e128.x, _e128.y, _e128.z, (_e130 * _e132));
    } else {
        if override_type_3_1 {
            let _e138 = sampledColor1_;
            color1_1 = _e138;
            let _e139 = color0_;
            let _e141 = color1_1;
            let _e143 = (_e139.xyz + _e141.xyz);
            let _e145 = color0_[3u];
            let _e147 = color1_1[3u];
            base = vec4<f32>(_e143.x, _e143.y, _e143.z, (_e145 * _e147));
        } else {
            let _e153 = sampledColor1_;
            color1_2 = _e153;
            let _e154 = color0_;
            let _e156 = color1_2;
            let _e158 = (_e154.xyz * _e156.xyz);
            base[0u] = _e158.x;
            base[1u] = _e158.y;
            base[2u] = _e158.z;
            let _e166 = color0_[3u];
            let _e168 = color1_2[3u];
            base[3u] = (_e166 * _e168);
        }
    }
    phi_601_ = override_type_3_2;
    if override_type_3_2 {
        let _e172 = unnamed.worldLightParams;
        phi_601_ = any((_e172.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e177 = phi_601_;
    if _e177 {
        let _e180 = unnamed.worldLightParams[1u];
        wetness = clamp(_e180, 0f, 1f);
        let _e184 = unnamed.worldLightParams[2u];
        frost = clamp(_e184, 0f, 1f);
        let _e186 = base;
        luminance = dot(_e186.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e189 = wetness;
        let _e191 = base;
        let _e193 = (_e191.xyz * mix(1f, 0.82f, _e189));
        base[0u] = _e193.x;
        base[1u] = _e193.y;
        base[2u] = _e193.z;
        let _e200 = base;
        let _e202 = luminance;
        let _e204 = luminance;
        let _e206 = luminance;
        let _e208 = frost;
        let _e211 = mix(_e200.xyz, vec3<f32>((_e202 * 0.88f), (_e204 * 0.94f), _e206), vec3((_e208 * 0.55f)));
        base[0u] = _e211.x;
        base[1u] = _e211.y;
        base[2u] = _e211.z;
    }
    let _e220 = unnamed.materialFactors[0u];
    if (_e220 >= 0f) {
        let _e223 = unnamed.materialBaseColor;
        let _e224 = base;
        base = (_e224 * _e223);
    }
    let _e229 = unnamed.packed_indices[2i][3u];
    let _e231 = ((_e229 != 0u) && override_type_3_3);
    phi_676_ = _e231;
    if _e231 {
        let _e232 = textureDimensions(gtaoMap, 0i);
        phi_676_ = (vec2<i32>(_e232).x > 8i);
    }
    let _e237 = phi_676_;
    if _e237 {
        let _e238 = sampledColor0_;
        tint_1 = _e238.xyz;
        if override_type_3_4 {
            let _e240 = sampledColor1_;
            tint_1 = _e240.xyz;
        }
        let _e242 = sampledColor0_;
        baked_1 = _e242.xyz;
        if override_type_3_5 {
            let _e244 = sampledColor1_;
            baked_1 = _e244.xyz;
        }
        let _e246 = gl_FragCoord_1;
        let _e249 = textureLoad(gtaoMap, vec2<i32>(_e246.xy), 0i);
        let _e250 = tint_1;
        param_13 = _e250;
        let _e251 = baked_1;
        param_14 = _e251;
        param_15 = _e249.xy;
        let _e254 = gl_FragCoord_1[3u];
        param_16 = _e254;
        let _e255 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
        let _e256 = base;
        let _e258 = (_e256.xyz * _e255);
        base[0u] = _e258.x;
        base[1u] = _e258.y;
        base[2u] = _e258.z;
    }
    let _e265 = color0_;
    let _e268 = unnamed.emissionRadiance;
    let _e271 = base;
    let _e273 = (_e271.xyz + (_e265.xyz * _e268.xyz));
    base[0u] = _e273.x;
    base[1u] = _e273.y;
    base[2u] = _e273.z;
    let _e280 = wired_advanced_fog_enabled_u0028_();
    if _e280 {
        let _e281 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e281;
        let _e282 = base;
        let _e285 = unnamed.advancedFogColorDensity;
        let _e287 = fogAmount;
        let _e289 = mix(_e282.xyz, _e285.xyz, vec3(_e287));
        base[0u] = _e289.x;
        base[1u] = _e289.y;
        base[2u] = _e289.z;
    }
    if override_type_3_6 {
        let _e297 = base[3u];
        if (_e297 == 0f) {
            discard;
        }
    } else {
        if override_type_3_7 {
            let _e299 = base;
            let _e301 = base;
            if (dot(_e299.xyz, _e301.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e305 = base;
    out_color = _e305;
    param_17 = 1f;
    let _e306 = base;
    param_18 = _e306;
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
