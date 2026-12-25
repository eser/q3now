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
override override_type_3_2: bool = (override_type_3_ || override_type_3_1);
override override_type_3_3: bool = (tex_mode == 3i);
override override_type_3_4: bool = (tex_mode == 4i);
override override_type_3_5: bool = (tex_mode == 5i);
override override_type_3_6: bool = (tex_mode == 6i);
override override_type_3_7: bool = (tex_mode == 7i);
override override_type_3_8: bool = (lightmap_slot != 0i);
override override_type_3_9: bool = (lightmap_slot != 0i);
override override_type_3_10: bool = (lightmap_slot == 1i);
override override_type_3_11: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_12: bool = (discard_mode == 1i);
override override_type_3_13: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_tex_coord0_1: vec2<f32>;
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_86_: bool;

    let _e106 = (*value);
    let _e107 = (*value);
    let _e109 = all((_e106 == _e107));
    phi_86_ = _e109;
    if _e109 {
        let _e110 = (*value);
        phi_86_ = all((abs(_e110) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e115 = phi_86_;
    return _e115;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_71_: bool;

    let _e106 = (*value_1);
    let _e107 = (*value_1);
    let _e109 = all((_e106 == _e107));
    phi_71_ = _e109;
    if _e109 {
        let _e110 = (*value_1);
        phi_71_ = all((abs(_e110) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e115 = phi_71_;
    return _e115;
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
    let _e117 = temporalOutcome_1;
    let _e118 = (_e117 != 1u);
    phi_110_ = _e118;
    if !(_e118) {
        let _e120 = temporalCurrentClip_1;
        param = _e120;
        let _e121 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_110_ = !(_e121);
    }
    let _e124 = phi_110_;
    phi_119_ = _e124;
    if !(_e124) {
        let _e126 = temporalPreviousClip_1;
        param_1 = _e126;
        let _e127 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_119_ = !(_e127);
    }
    let _e130 = phi_119_;
    phi_129_ = _e130;
    if !(_e130) {
        let _e133 = temporalCurrentClip_1[3u];
        phi_129_ = (_e133 <= 0.000001f);
    }
    let _e136 = phi_129_;
    phi_136_ = _e136;
    if !(_e136) {
        let _e139 = temporalPreviousClip_1[3u];
        phi_136_ = (_e139 <= 0.000001f);
    }
    let _e142 = phi_136_;
    if _e142 {
        return;
    }
    let _e143 = temporalCurrentClip_1;
    let _e146 = temporalCurrentClip_1[3u];
    currentNdc = (_e143.xy / vec2(_e146));
    let _e149 = temporalPreviousClip_1;
    let _e152 = temporalPreviousClip_1[3u];
    previousNdc = (_e149.xy / vec2(_e152));
    let _e155 = currentNdc;
    param_2 = _e155;
    let _e156 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e157 = !(_e156);
    phi_165_ = _e157;
    if !(_e157) {
        let _e159 = previousNdc;
        param_3 = _e159;
        let _e160 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_165_ = !(_e160);
    }
    let _e163 = phi_165_;
    if _e163 {
        return;
    }
    let _e164 = currentNdc;
    currentUv = ((_e164 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e167 = previousNdc;
    previousUv = ((_e167 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e170 = currentUv;
    let _e171 = previousUv;
    velocity = (_e170 - _e171);
    let _e173 = velocity;
    param_4 = _e173;
    let _e174 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e174) {
        return;
    }
    let _e176 = velocity;
    out_temporal_velocity = _e176;
    let _e177 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e177, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e108 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e108 + 0.5f));
    let _e113 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e115 = fogType;
    let _e118 = fogType;
    return (((_e113 > 0.5f) && (_e115 >= 1i)) && (_e118 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e108 = wired_advanced_fog_enabled_u0028_();
    if !(_e108) {
        return 0f;
    }
    let _e111 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e111, 0.000001f));
    let _e116 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e116 + 0.5f));
    let _e119 = fogType_1;
    if (_e119 == 1i) {
        let _e123 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e123 <= 0f) {
            return 0f;
        }
        let _e125 = viewDepth;
        let _e128 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e125 / _e128), 0f, 1f);
    }
    let _e133 = unnamed.advancedFogColorDensity[3u];
    let _e135 = viewDepth;
    opticalDepth = (max(_e133, 0f) * _e135);
    let _e137 = fogType_1;
    if (_e137 == 2i) {
        let _e139 = opticalDepth;
        return clamp((1f - exp(-(_e139))), 0f, 1f);
    }
    let _e144 = opticalDepth;
    let _e145 = opticalDepth;
    return clamp((1f - exp(-((_e144 * _e145)))), 0f, 1f);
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

    let _e118 = (*hist)[1u];
    let _e119 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e118 * _e119) - 1f))));
    let _e126 = (*hist)[0u];
    raw = clamp(_e126, 0f, 1f);
    let _e128 = raw;
    let _e129 = raw;
    let _e133 = confidence;
    v = mix(1f, (_e128 * (0.35f + (0.65f * _e129))), _e133);
    let _e135 = (*tint);
    c = clamp(_e135, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e137 = c;
    let _e140 = v;
    let _e142 = c;
    let _e146 = v;
    let _e148 = c;
    let _e152 = v;
    bounce = (((((((((_e137 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e140) - (_e142 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e146) + (_e148 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e152);
    let _e154 = (*baked);
    light = dot(_e154, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e156 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e156)));
    let _e160 = weight;
    let _e162 = v;
    let _e164 = v;
    gain = (1f - (((0.72f * _e160) * _e162) * (1f - _e164)));
    let _e168 = gain;
    let _e169 = bounce;
    let _e170 = v;
    let _e173 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e169, vec3(_e170), vec3<f32>(1f, 1f, 1f)), vec3(_e173)) * _e168);
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e108 = (*rgb);
    let _e111 = unnamed.worldLightParams[0u];
    boosted = (_e108 * _e111);
    let _e114 = boosted[0u];
    let _e116 = boosted[1u];
    let _e118 = boosted[2u];
    peak = max(_e114, max(_e116, _e118));
    let _e121 = peak;
    if (_e121 > 1f) {
        let _e123 = peak;
        let _e124 = boosted;
        boosted = (_e124 / vec3(_e123));
    }
    let _e127 = boosted;
    return _e127;
}

fn sRGBToLinear_u0028_vf3_u003b(c_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e109 = (*c_1);
    (*c_1) = max(_e109, vec3<f32>(0f, 0f, 0f));
    let _e111 = (*c_1);
    cutoff = (_e111 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e113 = (*c_1);
    lo = (_e113 / vec3(12.92f));
    let _e116 = (*c_1);
    hi = pow(((_e116 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e121 = hi;
    let _e122 = lo;
    let _e123 = cutoff;
    return mix(_e121, _e122, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e123));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_2: vec4<f32>;
    var param_5: vec3<f32>;
    var param_6: vec3<f32>;

    let _e111 = (*role);
    let _e113 = (*role);
    let _e118 = unnamed.packed_indices[(_e111 / 4u)][(_e113 % 4u)];
    let _e121 = (*role);
    let _e123 = (*role);
    let _e128 = unnamed.packed_indices[(_e121 / 4u)][(_e123 % 4u)];
    let _e133 = (*uv);
    let _e134 = textureSample(wired_bindless_images[(_e118 & 4095u)], wired_bindless_samplers[((_e128 >> bitcast<u32>(12i)) & 255u)], _e133);
    c_2 = _e134;
    let _e135 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e135))) == 0i) {
        let _e140 = c_2;
        param_5 = _e140.xyz;
        let _e142 = sRGBToLinear_u0028_vf3_u003b((&param_5));
        c_2[0u] = _e142.x;
        c_2[1u] = _e142.y;
        c_2[2u] = _e142.z;
    }
    let _e149 = (*slot);
    if (lightmap_slot == (_e149 + 1i)) {
        let _e152 = c_2;
        param_6 = _e152.xyz;
        let _e154 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_6));
        c_2[0u] = _e154.x;
        c_2[1u] = _e154.y;
        c_2[2u] = _e154.z;
    }
    let _e161 = c_2;
    return _e161;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_7: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_8: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_9: u32;
    var param_10: vec2<f32>;
    var param_11: i32;
    var sampledColor1_: vec4<f32>;
    var param_12: u32;
    var param_13: vec2<f32>;
    var param_14: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_15: vec3<f32>;
    var param_16: vec3<f32>;
    var param_17: vec2<f32>;
    var param_18: f32;
    var fogAmount: f32;
    var param_19: f32;
    var param_20: vec4<f32>;
    var phi_722_: bool;
    var phi_797_: bool;

    let _e138 = frag_color0In_1;
    param_7 = _e138.xyz;
    let _e140 = sRGBToLinear_u0028_vf3_u003b((&param_7));
    let _e142 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e140.x, _e140.y, _e140.z, _e142);
    let _e147 = frag_color1In_1;
    param_8 = _e147.xyz;
    let _e149 = sRGBToLinear_u0028_vf3_u003b((&param_8));
    let _e151 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e149.x, _e149.y, _e149.z, _e151);
    param_9 = 0u;
    let _e156 = frag_tex_coord0_1;
    param_10 = _e156;
    param_11 = 0i;
    let _e157 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_9), (&param_10), (&param_11));
    sampledColor0_ = _e157;
    param_12 = 1u;
    let _e158 = frag_tex_coord1_1;
    param_13 = _e158;
    param_14 = 1i;
    let _e159 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_12), (&param_13), (&param_14));
    sampledColor1_ = _e159;
    let _e160 = sampledColor0_;
    let _e161 = frag_color0_;
    color0_ = (_e160 * _e161);
    if override_type_3_2 {
        let _e163 = sampledColor1_;
        let _e164 = frag_color1_;
        color1_ = (_e163 * _e164);
        let _e166 = color0_;
        let _e168 = color1_;
        let _e170 = (_e166.xyz + _e168.xyz);
        let _e172 = color0_[3u];
        let _e174 = color1_[3u];
        base = vec4<f32>(_e170.x, _e170.y, _e170.z, (_e172 * _e174));
    } else {
        if override_type_3_3 {
            let _e180 = sampledColor1_;
            let _e181 = frag_color1_;
            color1_1 = (_e180 * _e181);
            let _e184 = color0_[3u];
            let _e185 = color0_;
            color0_ = (_e185 * _e184);
            let _e188 = color1_1[3u];
            let _e189 = color1_1;
            color1_1 = (_e189 * _e188);
            let _e191 = color0_;
            let _e193 = color1_1;
            let _e195 = (_e191.xyz + _e193.xyz);
            let _e197 = color0_[3u];
            let _e199 = color1_1[3u];
            base = vec4<f32>(_e195.x, _e195.y, _e195.z, (_e197 * _e199));
        } else {
            if override_type_3_4 {
                let _e205 = sampledColor1_;
                let _e206 = frag_color1_;
                color1_2 = (_e205 * _e206);
                let _e209 = color0_[3u];
                let _e211 = color0_;
                color0_ = (_e211 * (1f - _e209));
                let _e214 = color1_2[3u];
                let _e216 = color1_2;
                color1_2 = (_e216 * (1f - _e214));
                let _e218 = color0_;
                let _e220 = color1_2;
                let _e222 = (_e218.xyz + _e220.xyz);
                let _e224 = color0_[3u];
                let _e226 = color1_2[3u];
                base = vec4<f32>(_e222.x, _e222.y, _e222.z, (_e224 * _e226));
            } else {
                if override_type_3_5 {
                    let _e232 = sampledColor1_;
                    let _e233 = frag_color1_;
                    color1_3 = (_e232 * _e233);
                    let _e235 = color0_;
                    let _e236 = color1_3;
                    let _e238 = color1_3[3u];
                    base = mix(_e235, _e236, vec4(_e238));
                } else {
                    if override_type_3_6 {
                        let _e241 = sampledColor1_;
                        let _e242 = frag_color1_;
                        color1_4 = (_e241 * _e242);
                        let _e244 = color1_4;
                        let _e245 = color0_;
                        let _e247 = color1_4[3u];
                        base = mix(_e244, _e245, vec4(_e247));
                    } else {
                        if override_type_3_7 {
                            let _e250 = sampledColor1_;
                            let _e251 = frag_color1_;
                            color1_5 = (_e250 * _e251);
                            let _e253 = color1_5;
                            let _e255 = color1_5[3u];
                            let _e258 = color0_;
                            base = ((_e253 + vec4(_e255)) * _e258);
                        } else {
                            let _e260 = sampledColor1_;
                            let _e261 = frag_color1_;
                            color1_6 = (_e260 * _e261);
                            let _e263 = color0_;
                            let _e265 = color1_6;
                            let _e267 = (_e263.xyz * _e265.xyz);
                            base[0u] = _e267.x;
                            base[1u] = _e267.y;
                            base[2u] = _e267.z;
                            let _e275 = color0_[3u];
                            let _e277 = color1_6[3u];
                            base[3u] = (_e275 * _e277);
                        }
                    }
                }
            }
        }
    }
    phi_722_ = override_type_3_8;
    if override_type_3_8 {
        let _e281 = unnamed.worldLightParams;
        phi_722_ = any((_e281.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e286 = phi_722_;
    if _e286 {
        let _e289 = unnamed.worldLightParams[1u];
        wetness = clamp(_e289, 0f, 1f);
        let _e293 = unnamed.worldLightParams[2u];
        frost = clamp(_e293, 0f, 1f);
        let _e295 = base;
        luminance = dot(_e295.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e298 = wetness;
        let _e300 = base;
        let _e302 = (_e300.xyz * mix(1f, 0.82f, _e298));
        base[0u] = _e302.x;
        base[1u] = _e302.y;
        base[2u] = _e302.z;
        let _e309 = base;
        let _e311 = luminance;
        let _e313 = luminance;
        let _e315 = luminance;
        let _e317 = frost;
        let _e320 = mix(_e309.xyz, vec3<f32>((_e311 * 0.88f), (_e313 * 0.94f), _e315), vec3((_e317 * 0.55f)));
        base[0u] = _e320.x;
        base[1u] = _e320.y;
        base[2u] = _e320.z;
    }
    let _e329 = unnamed.materialFactors[0u];
    if (_e329 >= 0f) {
        let _e332 = unnamed.materialBaseColor;
        let _e333 = base;
        base = (_e333 * _e332);
    }
    let _e338 = unnamed.packed_indices[2i][3u];
    let _e340 = ((_e338 != 0u) && override_type_3_9);
    phi_797_ = _e340;
    if _e340 {
        let _e341 = textureDimensions(gtaoMap, 0i);
        phi_797_ = (vec2<i32>(_e341).x > 8i);
    }
    let _e346 = phi_797_;
    if _e346 {
        let _e347 = sampledColor0_;
        tint_1 = _e347.xyz;
        if override_type_3_10 {
            let _e349 = sampledColor1_;
            tint_1 = _e349.xyz;
        }
        let _e351 = sampledColor0_;
        baked_1 = _e351.xyz;
        if override_type_3_11 {
            let _e353 = sampledColor1_;
            baked_1 = _e353.xyz;
        }
        let _e355 = gl_FragCoord_1;
        let _e358 = textureLoad(gtaoMap, vec2<i32>(_e355.xy), 0i);
        let _e359 = tint_1;
        param_15 = _e359;
        let _e360 = baked_1;
        param_16 = _e360;
        param_17 = _e358.xy;
        let _e363 = gl_FragCoord_1[3u];
        param_18 = _e363;
        let _e364 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_15), (&param_16), (&param_17), (&param_18));
        let _e365 = base;
        let _e367 = (_e365.xyz * _e364);
        base[0u] = _e367.x;
        base[1u] = _e367.y;
        base[2u] = _e367.z;
    }
    let _e374 = color0_;
    let _e377 = unnamed.emissionRadiance;
    let _e380 = base;
    let _e382 = (_e380.xyz + (_e374.xyz * _e377.xyz));
    base[0u] = _e382.x;
    base[1u] = _e382.y;
    base[2u] = _e382.z;
    let _e389 = wired_advanced_fog_enabled_u0028_();
    if _e389 {
        let _e390 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e390;
        let _e391 = base;
        let _e394 = unnamed.advancedFogColorDensity;
        let _e396 = fogAmount;
        let _e398 = mix(_e391.xyz, _e394.xyz, vec3(_e396));
        base[0u] = _e398.x;
        base[1u] = _e398.y;
        base[2u] = _e398.z;
    }
    if override_type_3_12 {
        let _e406 = base[3u];
        if (_e406 == 0f) {
            discard;
        }
    } else {
        if override_type_3_13 {
            let _e408 = base;
            let _e410 = base;
            if (dot(_e408.xyz, _e410.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e414 = base;
    out_color = _e414;
    param_19 = 1f;
    let _e415 = base;
    param_20 = _e415;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_19), (&param_20));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
