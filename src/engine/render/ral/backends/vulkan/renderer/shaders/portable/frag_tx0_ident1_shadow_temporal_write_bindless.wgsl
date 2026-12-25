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
override override_type_3_: bool = (lightmap_slot == 1i);
override override_type_3_1: bool = (lightmap_slot != 0i);
override override_type_3_2: bool = (lightmap_slot != 0i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_3: bool = (discard_mode == 1i);
override override_type_3_4: bool = (discard_mode == 2i);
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
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_138_: bool;

    let _e109 = (*value);
    let _e110 = (*value);
    let _e112 = all((_e109 == _e110));
    phi_138_ = _e112;
    if _e112 {
        let _e113 = (*value);
        phi_138_ = all((abs(_e113) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e118 = phi_138_;
    return _e118;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_123_: bool;

    let _e109 = (*value_1);
    let _e110 = (*value_1);
    let _e112 = all((_e109 == _e110));
    phi_123_ = _e112;
    if _e112 {
        let _e113 = (*value_1);
        phi_123_ = all((abs(_e113) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e118 = phi_123_;
    return _e118;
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
    var phi_162_: bool;
    var phi_171_: bool;
    var phi_181_: bool;
    var phi_188_: bool;
    var phi_217_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e120 = temporalOutcome_1;
    let _e121 = (_e120 != 1u);
    phi_162_ = _e121;
    if !(_e121) {
        let _e123 = temporalCurrentClip_1;
        param = _e123;
        let _e124 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_162_ = !(_e124);
    }
    let _e127 = phi_162_;
    phi_171_ = _e127;
    if !(_e127) {
        let _e129 = temporalPreviousClip_1;
        param_1 = _e129;
        let _e130 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_171_ = !(_e130);
    }
    let _e133 = phi_171_;
    phi_181_ = _e133;
    if !(_e133) {
        let _e136 = temporalCurrentClip_1[3u];
        phi_181_ = (_e136 <= 0.000001f);
    }
    let _e139 = phi_181_;
    phi_188_ = _e139;
    if !(_e139) {
        let _e142 = temporalPreviousClip_1[3u];
        phi_188_ = (_e142 <= 0.000001f);
    }
    let _e145 = phi_188_;
    if _e145 {
        return;
    }
    let _e146 = temporalCurrentClip_1;
    let _e149 = temporalCurrentClip_1[3u];
    currentNdc = (_e146.xy / vec2(_e149));
    let _e152 = temporalPreviousClip_1;
    let _e155 = temporalPreviousClip_1[3u];
    previousNdc = (_e152.xy / vec2(_e155));
    let _e158 = currentNdc;
    param_2 = _e158;
    let _e159 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e160 = !(_e159);
    phi_217_ = _e160;
    if !(_e160) {
        let _e162 = previousNdc;
        param_3 = _e162;
        let _e163 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_217_ = !(_e163);
    }
    let _e166 = phi_217_;
    if _e166 {
        return;
    }
    let _e167 = currentNdc;
    currentUv = ((_e167 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e170 = previousNdc;
    previousUv = ((_e170 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e173 = currentUv;
    let _e174 = previousUv;
    velocity = (_e173 - _e174);
    let _e176 = velocity;
    param_4 = _e176;
    let _e177 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e177) {
        return;
    }
    let _e179 = velocity;
    out_temporal_velocity = _e179;
    let _e180 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e180, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e111 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e111 + 0.5f));
    let _e116 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e118 = fogType;
    let _e121 = fogType;
    return (((_e116 > 0.5f) && (_e118 >= 1i)) && (_e121 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e111 = wired_advanced_fog_enabled_u0028_();
    if !(_e111) {
        return 0f;
    }
    let _e114 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e114, 0.000001f));
    let _e119 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e119 + 0.5f));
    let _e122 = fogType_1;
    if (_e122 == 1i) {
        let _e126 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e126 <= 0f) {
            return 0f;
        }
        let _e128 = viewDepth;
        let _e131 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e128 / _e131), 0f, 1f);
    }
    let _e136 = unnamed.advancedFogColorDensity[3u];
    let _e138 = viewDepth;
    opticalDepth = (max(_e136, 0f) * _e138);
    let _e140 = fogType_1;
    if (_e140 == 2i) {
        let _e142 = opticalDepth;
        return clamp((1f - exp(-(_e142))), 0f, 1f);
    }
    let _e147 = opticalDepth;
    let _e148 = opticalDepth;
    return clamp((1f - exp(-((_e147 * _e148)))), 0f, 1f);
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

    let _e121 = (*hist)[1u];
    let _e122 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e121 * _e122) - 1f))));
    let _e129 = (*hist)[0u];
    raw = clamp(_e129, 0f, 1f);
    let _e131 = raw;
    let _e132 = raw;
    let _e136 = confidence;
    v = mix(1f, (_e131 * (0.35f + (0.65f * _e132))), _e136);
    let _e138 = (*tint);
    c = clamp(_e138, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e140 = c;
    let _e143 = v;
    let _e145 = c;
    let _e149 = v;
    let _e151 = c;
    let _e155 = v;
    bounce = (((((((((_e140 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e143) - (_e145 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e149) + (_e151 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e155);
    let _e157 = (*baked);
    light = dot(_e157, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e159 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e159)));
    let _e163 = weight;
    let _e165 = v;
    let _e167 = v;
    gain = (1f - (((0.72f * _e163) * _e165) * (1f - _e167)));
    let _e171 = gain;
    let _e172 = bounce;
    let _e173 = v;
    let _e176 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e172, vec3(_e173), vec3<f32>(1f, 1f, 1f)), vec3(_e176)) * _e171);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e111 = (*shell);
    filtered = (1f + ((_e111 - 1f) * 0.35f));
    let _e115 = (*opaque);
    let _e116 = filtered;
    let _e118 = (*opaque);
    let _e119 = filtered;
    return select(_e119, _e118, (_e115 < _e116));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_497_: bool;

    let _e114 = (*receiver);
    let _e115 = (*bias);
    z = (_e114 - _e115);
    let _e117 = (*modelDepth);
    let _e118 = z;
    let _e119 = (_e117 >= _e118);
    phi_497_ = _e119;
    if !(_e119) {
        let _e121 = (*worldDepth);
        let _e122 = (*modelDepth);
        let _e124 = (*worldDepth);
        let _e125 = z;
        phi_497_ = ((_e121 > _e122) && (_e124 < _e125));
    }
    let _e129 = phi_497_;
    if _e129 {
        return 1f;
    }
    let _e130 = (*receiver);
    let _e131 = (*modelDepth);
    gap = ((_e130 - _e131) * 8192f);
    let _e134 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e134)));
}

fn wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth_1: ptr<function, f32>, d00_: ptr<function, f32>, d10_: ptr<function, f32>, d01_: ptr<function, f32>, d11_: ptr<function, f32>, x: ptr<function, f32>, y: ptr<function, f32>, receiver_1: ptr<function, f32>, bias_1: ptr<function, f32>) -> f32 {
    var z_1: f32;
    var a: f32;
    var param_5: f32;
    var param_6: f32;
    var param_7: f32;
    var param_8: f32;
    var b: f32;
    var param_9: f32;
    var param_10: f32;
    var param_11: f32;
    var param_12: f32;
    var c_1: f32;
    var param_13: f32;
    var param_14: f32;
    var param_15: f32;
    var param_16: f32;
    var d: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: f32;
    var row0_: f32;
    var row1_: f32;
    var mean: f32;
    var sq0_: f32;
    var sq1_: f32;
    var variance: f32;

    let _e144 = (*receiver_1);
    let _e145 = (*bias_1);
    z_1 = (_e144 - _e145);
    let _e147 = (*d00_);
    let _e148 = (*d10_);
    let _e150 = (*d01_);
    let _e151 = (*d11_);
    let _e154 = z_1;
    if (min(min(_e147, _e148), min(_e150, _e151)) >= _e154) {
        return 1f;
    }
    let _e156 = (*worldDepth_1);
    param_5 = _e156;
    let _e157 = (*d00_);
    param_6 = _e157;
    let _e158 = (*receiver_1);
    param_7 = _e158;
    let _e159 = (*bias_1);
    param_8 = _e159;
    let _e160 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e160;
    let _e161 = (*worldDepth_1);
    param_9 = _e161;
    let _e162 = (*d10_);
    param_10 = _e162;
    let _e163 = (*receiver_1);
    param_11 = _e163;
    let _e164 = (*bias_1);
    param_12 = _e164;
    let _e165 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e165;
    let _e166 = (*worldDepth_1);
    param_13 = _e166;
    let _e167 = (*d01_);
    param_14 = _e167;
    let _e168 = (*receiver_1);
    param_15 = _e168;
    let _e169 = (*bias_1);
    param_16 = _e169;
    let _e170 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e170;
    let _e171 = (*worldDepth_1);
    param_17 = _e171;
    let _e172 = (*d11_);
    param_18 = _e172;
    let _e173 = (*receiver_1);
    param_19 = _e173;
    let _e174 = (*bias_1);
    param_20 = _e174;
    let _e175 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e175;
    let _e176 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e176);
    let _e178 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e178);
    let _e180 = a;
    let _e181 = b;
    let _e182 = a;
    let _e184 = (*x);
    row0_ = (_e180 + ((_e181 - _e182) * _e184));
    let _e187 = c_1;
    let _e188 = d;
    let _e189 = c_1;
    let _e191 = (*x);
    row1_ = (_e187 + ((_e188 - _e189) * _e191));
    let _e194 = row0_;
    let _e195 = row1_;
    let _e196 = row0_;
    let _e198 = (*y);
    mean = (_e194 + ((_e195 - _e196) * _e198));
    let _e201 = a;
    let _e202 = a;
    let _e204 = b;
    let _e205 = b;
    let _e207 = a;
    let _e208 = a;
    let _e211 = (*x);
    sq0_ = ((_e201 * _e202) + (((_e204 * _e205) - (_e207 * _e208)) * _e211));
    let _e214 = c_1;
    let _e215 = c_1;
    let _e217 = d;
    let _e218 = d;
    let _e220 = c_1;
    let _e221 = c_1;
    let _e224 = (*x);
    sq1_ = ((_e214 * _e215) + (((_e217 * _e218) - (_e220 * _e221)) * _e224));
    let _e227 = sq0_;
    let _e228 = sq1_;
    let _e229 = sq0_;
    let _e231 = (*y);
    let _e234 = mean;
    let _e235 = mean;
    variance = ((_e227 + ((_e228 - _e229) * _e231)) - (_e234 * _e235));
    let _e238 = mean;
    let _e239 = variance;
    return (_e238 - (1.75f * _e239));
}

fn wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b(q: ptr<function, vec3<i32>>, f: ptr<function, vec2<f32>>, world: ptr<function, f32>, z_2: ptr<function, f32>, bias_2: ptr<function, f32>) -> f32 {
    var param_21: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: f32;
    var param_25: f32;
    var param_26: f32;
    var param_27: f32;
    var param_28: f32;
    var param_29: f32;

    let _e122 = (*q);
    let _e128 = textureLoad(shadowMap, vec2<i32>(_e122.x, _e122.y), i32(_e122.z), 0i);
    let _e129 = (*q);
    let _e130 = (_e129 + vec3<i32>(1i, 0i, 0i));
    let _e136 = textureLoad(shadowMap, vec2<i32>(_e130.x, _e130.y), i32(_e130.z), 0i);
    let _e137 = (*q);
    let _e138 = (_e137 + vec3<i32>(0i, 1i, 0i));
    let _e144 = textureLoad(shadowMap, vec2<i32>(_e138.x, _e138.y), i32(_e138.z), 0i);
    let _e145 = (*q);
    let _e146 = (_e145 + vec3<i32>(1i, 1i, 0i));
    let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
    let _e153 = (*world);
    param_21 = _e153;
    param_22 = _e128.x;
    param_23 = _e136.x;
    param_24 = _e144.x;
    param_25 = _e152.x;
    let _e159 = (*f)[0u];
    param_26 = _e159;
    let _e161 = (*f)[1u];
    param_27 = _e161;
    let _e162 = (*z_2);
    param_28 = _e162;
    let _e163 = (*bias_2);
    param_29 = _e163;
    let _e164 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e164;
}

fn sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b(worldPos: ptr<function, vec3<f32>>, viewDepth_1: ptr<function, f32>, outCascade: ptr<function, i32>) -> f32 {
    var c_2: i32;
    var p: vec3<f32>;
    var edge: i32;
    var texel: vec2<f32>;
    var world_1: f32;
    var q_1: vec3<i32>;
    var f_1: vec2<f32>;
    var bias_3: f32;
    var opaque_1: f32;
    var param_30: vec3<i32>;
    var param_31: vec2<f32>;
    var param_32: f32;
    var param_33: f32;
    var param_34: f32;
    var shell_1: f32;
    var param_35: vec3<i32>;
    var param_36: vec2<f32>;
    var param_37: f32;
    var param_38: f32;
    var param_39: f32;
    var param_40: f32;
    var param_41: f32;
    var phi_749_: bool;
    var phi_756_: bool;

    (*outCascade) = 0i;
    c_2 = 0i;
    loop {
        let _e133 = c_2;
        if (_e133 < 3i) {
            let _e135 = c_2;
            let _e138 = unnamed.cascadeMVP[_e135];
            let _e139 = (*worldPos);
            p = (_e138 * vec4<f32>(_e139.x, _e139.y, _e139.z, 1f)).xyz;
            let _e147 = p[0u];
            let _e150 = p[1u];
            let _e153 = (max(abs(_e147), abs(_e150)) >= 0.99f);
            phi_749_ = _e153;
            if !(_e153) {
                let _e156 = p[2u];
                phi_749_ = (_e156 <= 0f);
            }
            let _e159 = phi_749_;
            phi_756_ = _e159;
            if !(_e159) {
                let _e162 = p[2u];
                phi_756_ = (_e162 >= 1f);
            }
            let _e165 = phi_756_;
            if _e165 {
                continue;
            }
            let _e166 = c_2;
            (*outCascade) = _e166;
            let _e167 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e167).y;
            let _e170 = p;
            let _e174 = edge;
            texel = ((_e170.xy + vec2(1f)) * (0.5f * f32(_e174)));
            let _e178 = texel;
            let _e179 = vec2<i32>(_e178);
            let _e180 = c_2;
            let _e183 = vec3<i32>(_e179.x, _e179.y, _e180);
            let _e189 = textureLoad(shadowMap, vec2<i32>(_e183.x, _e183.y), i32(_e183.z), 0i);
            world_1 = _e189.x;
            let _e191 = texel;
            let _e194 = vec2<i32>((_e191 - vec2(0.5f)));
            let _e195 = c_2;
            let _e199 = edge;
            q_1 = (vec3<i32>(_e194.x, _e194.y, _e195) + vec3<i32>(_e199, 0i, 0i));
            let _e202 = texel;
            f_1 = fract((_e202 - vec2(0.5f)));
            let _e206 = c_2;
            let _e207 = c_2;
            bias_3 = ((1.5f + (f32((_e206 * _e207)) * 2f)) / 8192f);
            let _e213 = q_1;
            param_30 = _e213;
            let _e214 = f_1;
            param_31 = _e214;
            let _e215 = world_1;
            param_32 = _e215;
            let _e217 = p[2u];
            param_33 = _e217;
            let _e218 = bias_3;
            param_34 = _e218;
            let _e219 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e219;
            let _e222 = unnamed.cascadeSplits[3u];
            if (_e222 <= 0f) {
                let _e224 = opaque_1;
                return _e224;
            }
            let _e225 = q_1;
            let _e226 = edge;
            param_35 = (_e225 + vec3<i32>(_e226, 0i, 0i));
            let _e229 = f_1;
            param_36 = _e229;
            let _e230 = world_1;
            param_37 = _e230;
            let _e232 = p[2u];
            param_38 = _e232;
            let _e233 = bias_3;
            param_39 = _e233;
            let _e234 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e234;
            let _e235 = opaque_1;
            param_40 = _e235;
            let _e236 = shell_1;
            param_41 = _e236;
            let _e237 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e237;
        } else {
            break;
        }
        continuing {
            let _e238 = c_2;
            c_2 = (_e238 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e114 = (*rgb);
    let _e115 = shadowData_1;
    param_42 = _e115.xyz;
    let _e118 = shadowData_1[3u];
    param_43 = _e118;
    let _e119 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e120 = param_44;
    ignoredCascade = _e120;
    return (_e114 * _e119);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e109 = (*staticLighting);
    return (_e109 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_45 = lightmap_slot;
    let _e112 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e112) {
        let _e114 = (*rgb_1);
        return _e114;
    }
    if override_type_3_ {
        let _e115 = (*rgb_1);
        param_46 = _e115;
        let _e116 = frag_tex_coord0_1;
        param_47 = _e116;
        let _e117 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e117;
    }
    let _e118 = (*rgb_1);
    return _e118;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e111 = (*rgb_2);
    let _e114 = unnamed.worldLightParams[0u];
    boosted = (_e111 * _e114);
    let _e117 = boosted[0u];
    let _e119 = boosted[1u];
    let _e121 = boosted[2u];
    peak = max(_e117, max(_e119, _e121));
    let _e124 = peak;
    if (_e124 > 1f) {
        let _e126 = peak;
        let _e127 = boosted;
        boosted = (_e127 / vec3(_e126));
    }
    let _e130 = boosted;
    return _e130;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e112 = (*c_3);
    (*c_3) = max(_e112, vec3<f32>(0f, 0f, 0f));
    let _e114 = (*c_3);
    cutoff = (_e114 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e116 = (*c_3);
    lo = (_e116 / vec3(12.92f));
    let _e119 = (*c_3);
    hi = pow(((_e119 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e124 = hi;
    let _e125 = lo;
    let _e126 = cutoff;
    return mix(_e124, _e125, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e126));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e114 = (*role);
    let _e116 = (*role);
    let _e121 = unnamed.packed_indices[(_e114 / 4u)][(_e116 % 4u)];
    let _e124 = (*role);
    let _e126 = (*role);
    let _e131 = unnamed.packed_indices[(_e124 / 4u)][(_e126 % 4u)];
    let _e136 = (*uv);
    let _e137 = textureSample(wired_bindless_images[(_e121 & 4095u)], wired_bindless_samplers[((_e131 >> bitcast<u32>(12i)) & 255u)], _e136);
    c_4 = _e137;
    let _e138 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e138))) == 0i) {
        let _e143 = c_4;
        param_48 = _e143.xyz;
        let _e145 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e145.x;
        c_4[1u] = _e145.y;
        c_4[2u] = _e145.z;
    }
    let _e152 = (*slot);
    if (lightmap_slot == (_e152 + 1i)) {
        let _e155 = c_4;
        param_49 = _e155.xyz;
        let _e157 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_4[0u] = _e157.x;
        c_4[1u] = _e157.y;
        c_4[2u] = _e157.z;
    }
    let _e164 = c_4;
    return _e164;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_50: u32;
    var param_51: vec2<f32>;
    var param_52: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_53: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_54: vec3<f32>;
    var param_55: vec3<f32>;
    var param_56: vec2<f32>;
    var param_57: f32;
    var fogAmount: f32;
    var param_58: f32;
    var param_59: vec4<f32>;
    var phi_1017_: bool;
    var phi_1091_: bool;

    param_50 = 0u;
    let _e127 = frag_tex_coord0_1;
    param_51 = _e127;
    param_52 = 0i;
    let _e128 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    sampledColor0_ = _e128;
    let _e129 = sampledColor0_;
    color0_ = _e129;
    let _e130 = color0_;
    base = _e130;
    let _e131 = color0_;
    base = _e131;
    let _e132 = base;
    param_53 = _e132.xyz;
    let _e134 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_53));
    base[0u] = _e134.x;
    base[1u] = _e134.y;
    base[2u] = _e134.z;
    phi_1017_ = override_type_3_1;
    if override_type_3_1 {
        let _e142 = unnamed.worldLightParams;
        phi_1017_ = any((_e142.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e147 = phi_1017_;
    if _e147 {
        let _e150 = unnamed.worldLightParams[1u];
        wetness = clamp(_e150, 0f, 1f);
        let _e154 = unnamed.worldLightParams[2u];
        frost = clamp(_e154, 0f, 1f);
        let _e156 = base;
        luminance = dot(_e156.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e159 = wetness;
        let _e161 = base;
        let _e163 = (_e161.xyz * mix(1f, 0.82f, _e159));
        base[0u] = _e163.x;
        base[1u] = _e163.y;
        base[2u] = _e163.z;
        let _e170 = base;
        let _e172 = luminance;
        let _e174 = luminance;
        let _e176 = luminance;
        let _e178 = frost;
        let _e181 = mix(_e170.xyz, vec3<f32>((_e172 * 0.88f), (_e174 * 0.94f), _e176), vec3((_e178 * 0.55f)));
        base[0u] = _e181.x;
        base[1u] = _e181.y;
        base[2u] = _e181.z;
    }
    let _e190 = unnamed.materialFactors[0u];
    if (_e190 >= 0f) {
        let _e193 = unnamed.materialBaseColor;
        let _e194 = base;
        base = (_e194 * _e193);
    }
    let _e199 = unnamed.packed_indices[2i][3u];
    let _e201 = ((_e199 != 0u) && override_type_3_2);
    phi_1091_ = _e201;
    if _e201 {
        let _e202 = textureDimensions(gtaoMap, 0i);
        phi_1091_ = (vec2<i32>(_e202).x > 8i);
    }
    let _e207 = phi_1091_;
    if _e207 {
        let _e208 = sampledColor0_;
        tint_1 = _e208.xyz;
        let _e210 = sampledColor0_;
        baked_1 = _e210.xyz;
        let _e212 = gl_FragCoord_1;
        let _e215 = textureLoad(gtaoMap, vec2<i32>(_e212.xy), 0i);
        let _e216 = tint_1;
        param_54 = _e216;
        let _e217 = baked_1;
        param_55 = _e217;
        param_56 = _e215.xy;
        let _e220 = gl_FragCoord_1[3u];
        param_57 = _e220;
        let _e221 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_54), (&param_55), (&param_56), (&param_57));
        let _e222 = base;
        let _e224 = (_e222.xyz * _e221);
        base[0u] = _e224.x;
        base[1u] = _e224.y;
        base[2u] = _e224.z;
    }
    let _e231 = color0_;
    let _e234 = unnamed.emissionRadiance;
    let _e237 = base;
    let _e239 = (_e237.xyz + (_e231.xyz * _e234.xyz));
    base[0u] = _e239.x;
    base[1u] = _e239.y;
    base[2u] = _e239.z;
    let _e246 = wired_advanced_fog_enabled_u0028_();
    if _e246 {
        let _e247 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e247;
        let _e248 = base;
        let _e251 = unnamed.advancedFogColorDensity;
        let _e253 = fogAmount;
        let _e255 = mix(_e248.xyz, _e251.xyz, vec3(_e253));
        base[0u] = _e255.x;
        base[1u] = _e255.y;
        base[2u] = _e255.z;
    }
    if override_type_3_3 {
        let _e263 = base[3u];
        if (_e263 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e265 = base;
            let _e267 = base;
            if (dot(_e265.xyz, _e267.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e271 = base;
    out_color = _e271;
    param_58 = 1f;
    let _e272 = base;
    param_59 = _e272;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_58), (&param_59));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    main_1();
    let _e15 = out_temporal_velocity;
    let _e16 = out_temporal_validity;
    let _e17 = out_color;
    return FragmentOutput(_e15, _e16, _e17);
}
