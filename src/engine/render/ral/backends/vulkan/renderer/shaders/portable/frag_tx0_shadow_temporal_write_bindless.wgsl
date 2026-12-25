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
var<private> frag_color0In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_138_: bool;

    let _e110 = (*value);
    let _e111 = (*value);
    let _e113 = all((_e110 == _e111));
    phi_138_ = _e113;
    if _e113 {
        let _e114 = (*value);
        phi_138_ = all((abs(_e114) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e119 = phi_138_;
    return _e119;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_123_: bool;

    let _e110 = (*value_1);
    let _e111 = (*value_1);
    let _e113 = all((_e110 == _e111));
    phi_123_ = _e113;
    if _e113 {
        let _e114 = (*value_1);
        phi_123_ = all((abs(_e114) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e119 = phi_123_;
    return _e119;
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
    let _e121 = temporalOutcome_1;
    let _e122 = (_e121 != 1u);
    phi_162_ = _e122;
    if !(_e122) {
        let _e124 = temporalCurrentClip_1;
        param = _e124;
        let _e125 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_162_ = !(_e125);
    }
    let _e128 = phi_162_;
    phi_171_ = _e128;
    if !(_e128) {
        let _e130 = temporalPreviousClip_1;
        param_1 = _e130;
        let _e131 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_171_ = !(_e131);
    }
    let _e134 = phi_171_;
    phi_181_ = _e134;
    if !(_e134) {
        let _e137 = temporalCurrentClip_1[3u];
        phi_181_ = (_e137 <= 0.000001f);
    }
    let _e140 = phi_181_;
    phi_188_ = _e140;
    if !(_e140) {
        let _e143 = temporalPreviousClip_1[3u];
        phi_188_ = (_e143 <= 0.000001f);
    }
    let _e146 = phi_188_;
    if _e146 {
        return;
    }
    let _e147 = temporalCurrentClip_1;
    let _e150 = temporalCurrentClip_1[3u];
    currentNdc = (_e147.xy / vec2(_e150));
    let _e153 = temporalPreviousClip_1;
    let _e156 = temporalPreviousClip_1[3u];
    previousNdc = (_e153.xy / vec2(_e156));
    let _e159 = currentNdc;
    param_2 = _e159;
    let _e160 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e161 = !(_e160);
    phi_217_ = _e161;
    if !(_e161) {
        let _e163 = previousNdc;
        param_3 = _e163;
        let _e164 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_217_ = !(_e164);
    }
    let _e167 = phi_217_;
    if _e167 {
        return;
    }
    let _e168 = currentNdc;
    currentUv = ((_e168 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e171 = previousNdc;
    previousUv = ((_e171 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e174 = currentUv;
    let _e175 = previousUv;
    velocity = (_e174 - _e175);
    let _e177 = velocity;
    param_4 = _e177;
    let _e178 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e178) {
        return;
    }
    let _e180 = velocity;
    out_temporal_velocity = _e180;
    let _e181 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e181, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e112 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e112 + 0.5f));
    let _e117 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e119 = fogType;
    let _e122 = fogType;
    return (((_e117 > 0.5f) && (_e119 >= 1i)) && (_e122 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e112 = wired_advanced_fog_enabled_u0028_();
    if !(_e112) {
        return 0f;
    }
    let _e115 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e115, 0.000001f));
    let _e120 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e120 + 0.5f));
    let _e123 = fogType_1;
    if (_e123 == 1i) {
        let _e127 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e127 <= 0f) {
            return 0f;
        }
        let _e129 = viewDepth;
        let _e132 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e129 / _e132), 0f, 1f);
    }
    let _e137 = unnamed.advancedFogColorDensity[3u];
    let _e139 = viewDepth;
    opticalDepth = (max(_e137, 0f) * _e139);
    let _e141 = fogType_1;
    if (_e141 == 2i) {
        let _e143 = opticalDepth;
        return clamp((1f - exp(-(_e143))), 0f, 1f);
    }
    let _e148 = opticalDepth;
    let _e149 = opticalDepth;
    return clamp((1f - exp(-((_e148 * _e149)))), 0f, 1f);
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

    let _e122 = (*hist)[1u];
    let _e123 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e122 * _e123) - 1f))));
    let _e130 = (*hist)[0u];
    raw = clamp(_e130, 0f, 1f);
    let _e132 = raw;
    let _e133 = raw;
    let _e137 = confidence;
    v = mix(1f, (_e132 * (0.35f + (0.65f * _e133))), _e137);
    let _e139 = (*tint);
    c = clamp(_e139, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e141 = c;
    let _e144 = v;
    let _e146 = c;
    let _e150 = v;
    let _e152 = c;
    let _e156 = v;
    bounce = (((((((((_e141 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e144) - (_e146 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e150) + (_e152 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e156);
    let _e158 = (*baked);
    light = dot(_e158, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e160 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e160)));
    let _e164 = weight;
    let _e166 = v;
    let _e168 = v;
    gain = (1f - (((0.72f * _e164) * _e166) * (1f - _e168)));
    let _e172 = gain;
    let _e173 = bounce;
    let _e174 = v;
    let _e177 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e173, vec3(_e174), vec3<f32>(1f, 1f, 1f)), vec3(_e177)) * _e172);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e112 = (*shell);
    filtered = (1f + ((_e112 - 1f) * 0.35f));
    let _e116 = (*opaque);
    let _e117 = filtered;
    let _e119 = (*opaque);
    let _e120 = filtered;
    return select(_e120, _e119, (_e116 < _e117));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_497_: bool;

    let _e115 = (*receiver);
    let _e116 = (*bias);
    z = (_e115 - _e116);
    let _e118 = (*modelDepth);
    let _e119 = z;
    let _e120 = (_e118 >= _e119);
    phi_497_ = _e120;
    if !(_e120) {
        let _e122 = (*worldDepth);
        let _e123 = (*modelDepth);
        let _e125 = (*worldDepth);
        let _e126 = z;
        phi_497_ = ((_e122 > _e123) && (_e125 < _e126));
    }
    let _e130 = phi_497_;
    if _e130 {
        return 1f;
    }
    let _e131 = (*receiver);
    let _e132 = (*modelDepth);
    gap = ((_e131 - _e132) * 8192f);
    let _e135 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e135)));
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

    let _e145 = (*receiver_1);
    let _e146 = (*bias_1);
    z_1 = (_e145 - _e146);
    let _e148 = (*d00_);
    let _e149 = (*d10_);
    let _e151 = (*d01_);
    let _e152 = (*d11_);
    let _e155 = z_1;
    if (min(min(_e148, _e149), min(_e151, _e152)) >= _e155) {
        return 1f;
    }
    let _e157 = (*worldDepth_1);
    param_5 = _e157;
    let _e158 = (*d00_);
    param_6 = _e158;
    let _e159 = (*receiver_1);
    param_7 = _e159;
    let _e160 = (*bias_1);
    param_8 = _e160;
    let _e161 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e161;
    let _e162 = (*worldDepth_1);
    param_9 = _e162;
    let _e163 = (*d10_);
    param_10 = _e163;
    let _e164 = (*receiver_1);
    param_11 = _e164;
    let _e165 = (*bias_1);
    param_12 = _e165;
    let _e166 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e166;
    let _e167 = (*worldDepth_1);
    param_13 = _e167;
    let _e168 = (*d01_);
    param_14 = _e168;
    let _e169 = (*receiver_1);
    param_15 = _e169;
    let _e170 = (*bias_1);
    param_16 = _e170;
    let _e171 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e171;
    let _e172 = (*worldDepth_1);
    param_17 = _e172;
    let _e173 = (*d11_);
    param_18 = _e173;
    let _e174 = (*receiver_1);
    param_19 = _e174;
    let _e175 = (*bias_1);
    param_20 = _e175;
    let _e176 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e176;
    let _e177 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e177);
    let _e179 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e179);
    let _e181 = a;
    let _e182 = b;
    let _e183 = a;
    let _e185 = (*x);
    row0_ = (_e181 + ((_e182 - _e183) * _e185));
    let _e188 = c_1;
    let _e189 = d;
    let _e190 = c_1;
    let _e192 = (*x);
    row1_ = (_e188 + ((_e189 - _e190) * _e192));
    let _e195 = row0_;
    let _e196 = row1_;
    let _e197 = row0_;
    let _e199 = (*y);
    mean = (_e195 + ((_e196 - _e197) * _e199));
    let _e202 = a;
    let _e203 = a;
    let _e205 = b;
    let _e206 = b;
    let _e208 = a;
    let _e209 = a;
    let _e212 = (*x);
    sq0_ = ((_e202 * _e203) + (((_e205 * _e206) - (_e208 * _e209)) * _e212));
    let _e215 = c_1;
    let _e216 = c_1;
    let _e218 = d;
    let _e219 = d;
    let _e221 = c_1;
    let _e222 = c_1;
    let _e225 = (*x);
    sq1_ = ((_e215 * _e216) + (((_e218 * _e219) - (_e221 * _e222)) * _e225));
    let _e228 = sq0_;
    let _e229 = sq1_;
    let _e230 = sq0_;
    let _e232 = (*y);
    let _e235 = mean;
    let _e236 = mean;
    variance = ((_e228 + ((_e229 - _e230) * _e232)) - (_e235 * _e236));
    let _e239 = mean;
    let _e240 = variance;
    return (_e239 - (1.75f * _e240));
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

    let _e123 = (*q);
    let _e129 = textureLoad(shadowMap, vec2<i32>(_e123.x, _e123.y), i32(_e123.z), 0i);
    let _e130 = (*q);
    let _e131 = (_e130 + vec3<i32>(1i, 0i, 0i));
    let _e137 = textureLoad(shadowMap, vec2<i32>(_e131.x, _e131.y), i32(_e131.z), 0i);
    let _e138 = (*q);
    let _e139 = (_e138 + vec3<i32>(0i, 1i, 0i));
    let _e145 = textureLoad(shadowMap, vec2<i32>(_e139.x, _e139.y), i32(_e139.z), 0i);
    let _e146 = (*q);
    let _e147 = (_e146 + vec3<i32>(1i, 1i, 0i));
    let _e153 = textureLoad(shadowMap, vec2<i32>(_e147.x, _e147.y), i32(_e147.z), 0i);
    let _e154 = (*world);
    param_21 = _e154;
    param_22 = _e129.x;
    param_23 = _e137.x;
    param_24 = _e145.x;
    param_25 = _e153.x;
    let _e160 = (*f)[0u];
    param_26 = _e160;
    let _e162 = (*f)[1u];
    param_27 = _e162;
    let _e163 = (*z_2);
    param_28 = _e163;
    let _e164 = (*bias_2);
    param_29 = _e164;
    let _e165 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e165;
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
        let _e134 = c_2;
        if (_e134 < 3i) {
            let _e136 = c_2;
            let _e139 = unnamed.cascadeMVP[_e136];
            let _e140 = (*worldPos);
            p = (_e139 * vec4<f32>(_e140.x, _e140.y, _e140.z, 1f)).xyz;
            let _e148 = p[0u];
            let _e151 = p[1u];
            let _e154 = (max(abs(_e148), abs(_e151)) >= 0.99f);
            phi_749_ = _e154;
            if !(_e154) {
                let _e157 = p[2u];
                phi_749_ = (_e157 <= 0f);
            }
            let _e160 = phi_749_;
            phi_756_ = _e160;
            if !(_e160) {
                let _e163 = p[2u];
                phi_756_ = (_e163 >= 1f);
            }
            let _e166 = phi_756_;
            if _e166 {
                continue;
            }
            let _e167 = c_2;
            (*outCascade) = _e167;
            let _e168 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e168).y;
            let _e171 = p;
            let _e175 = edge;
            texel = ((_e171.xy + vec2(1f)) * (0.5f * f32(_e175)));
            let _e179 = texel;
            let _e180 = vec2<i32>(_e179);
            let _e181 = c_2;
            let _e184 = vec3<i32>(_e180.x, _e180.y, _e181);
            let _e190 = textureLoad(shadowMap, vec2<i32>(_e184.x, _e184.y), i32(_e184.z), 0i);
            world_1 = _e190.x;
            let _e192 = texel;
            let _e195 = vec2<i32>((_e192 - vec2(0.5f)));
            let _e196 = c_2;
            let _e200 = edge;
            q_1 = (vec3<i32>(_e195.x, _e195.y, _e196) + vec3<i32>(_e200, 0i, 0i));
            let _e203 = texel;
            f_1 = fract((_e203 - vec2(0.5f)));
            let _e207 = c_2;
            let _e208 = c_2;
            bias_3 = ((1.5f + (f32((_e207 * _e208)) * 2f)) / 8192f);
            let _e214 = q_1;
            param_30 = _e214;
            let _e215 = f_1;
            param_31 = _e215;
            let _e216 = world_1;
            param_32 = _e216;
            let _e218 = p[2u];
            param_33 = _e218;
            let _e219 = bias_3;
            param_34 = _e219;
            let _e220 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e220;
            let _e223 = unnamed.cascadeSplits[3u];
            if (_e223 <= 0f) {
                let _e225 = opaque_1;
                return _e225;
            }
            let _e226 = q_1;
            let _e227 = edge;
            param_35 = (_e226 + vec3<i32>(_e227, 0i, 0i));
            let _e230 = f_1;
            param_36 = _e230;
            let _e231 = world_1;
            param_37 = _e231;
            let _e233 = p[2u];
            param_38 = _e233;
            let _e234 = bias_3;
            param_39 = _e234;
            let _e235 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e235;
            let _e236 = opaque_1;
            param_40 = _e236;
            let _e237 = shell_1;
            param_41 = _e237;
            let _e238 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e238;
        } else {
            break;
        }
        continuing {
            let _e239 = c_2;
            c_2 = (_e239 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e115 = (*rgb);
    let _e116 = shadowData_1;
    param_42 = _e116.xyz;
    let _e119 = shadowData_1[3u];
    param_43 = _e119;
    let _e120 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e121 = param_44;
    ignoredCascade = _e121;
    return (_e115 * _e120);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e110 = (*staticLighting);
    return (_e110 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_45 = lightmap_slot;
    let _e113 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e113) {
        let _e115 = (*rgb_1);
        return _e115;
    }
    if override_type_3_ {
        let _e116 = (*rgb_1);
        param_46 = _e116;
        let _e117 = frag_tex_coord0_1;
        param_47 = _e117;
        let _e118 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e118;
    }
    let _e119 = (*rgb_1);
    return _e119;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e112 = (*rgb_2);
    let _e115 = unnamed.worldLightParams[0u];
    boosted = (_e112 * _e115);
    let _e118 = boosted[0u];
    let _e120 = boosted[1u];
    let _e122 = boosted[2u];
    peak = max(_e118, max(_e120, _e122));
    let _e125 = peak;
    if (_e125 > 1f) {
        let _e127 = peak;
        let _e128 = boosted;
        boosted = (_e128 / vec3(_e127));
    }
    let _e131 = boosted;
    return _e131;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e113 = (*c_3);
    (*c_3) = max(_e113, vec3<f32>(0f, 0f, 0f));
    let _e115 = (*c_3);
    cutoff = (_e115 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e117 = (*c_3);
    lo = (_e117 / vec3(12.92f));
    let _e120 = (*c_3);
    hi = pow(((_e120 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e125 = hi;
    let _e126 = lo;
    let _e127 = cutoff;
    return mix(_e125, _e126, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e127));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e115 = (*role);
    let _e117 = (*role);
    let _e122 = unnamed.packed_indices[(_e115 / 4u)][(_e117 % 4u)];
    let _e125 = (*role);
    let _e127 = (*role);
    let _e132 = unnamed.packed_indices[(_e125 / 4u)][(_e127 % 4u)];
    let _e137 = (*uv);
    let _e138 = textureSample(wired_bindless_images[(_e122 & 4095u)], wired_bindless_samplers[((_e132 >> bitcast<u32>(12i)) & 255u)], _e137);
    c_4 = _e138;
    let _e139 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e139))) == 0i) {
        let _e144 = c_4;
        param_48 = _e144.xyz;
        let _e146 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e146.x;
        c_4[1u] = _e146.y;
        c_4[2u] = _e146.z;
    }
    let _e153 = (*slot);
    if (lightmap_slot == (_e153 + 1i)) {
        let _e156 = c_4;
        param_49 = _e156.xyz;
        let _e158 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_4[0u] = _e158.x;
        c_4[1u] = _e158.y;
        c_4[2u] = _e158.z;
    }
    let _e165 = c_4;
    return _e165;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_50: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_51: u32;
    var param_52: vec2<f32>;
    var param_53: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_54: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_55: vec3<f32>;
    var param_56: vec3<f32>;
    var param_57: vec2<f32>;
    var param_58: f32;
    var fogAmount: f32;
    var param_59: f32;
    var param_60: vec4<f32>;
    var phi_1031_: bool;
    var phi_1105_: bool;

    let _e130 = frag_color0In_1;
    param_50 = _e130.xyz;
    let _e132 = sRGBToLinear_u0028_vf3_u003b((&param_50));
    let _e134 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e132.x, _e132.y, _e132.z, _e134);
    param_51 = 0u;
    let _e139 = frag_tex_coord0_1;
    param_52 = _e139;
    param_53 = 0i;
    let _e140 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_51), (&param_52), (&param_53));
    sampledColor0_ = _e140;
    let _e141 = sampledColor0_;
    let _e142 = frag_color0_;
    color0_ = (_e141 * _e142);
    let _e144 = color0_;
    base = _e144;
    let _e145 = color0_;
    base = _e145;
    let _e146 = base;
    param_54 = _e146.xyz;
    let _e148 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_54));
    base[0u] = _e148.x;
    base[1u] = _e148.y;
    base[2u] = _e148.z;
    phi_1031_ = override_type_3_1;
    if override_type_3_1 {
        let _e156 = unnamed.worldLightParams;
        phi_1031_ = any((_e156.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e161 = phi_1031_;
    if _e161 {
        let _e164 = unnamed.worldLightParams[1u];
        wetness = clamp(_e164, 0f, 1f);
        let _e168 = unnamed.worldLightParams[2u];
        frost = clamp(_e168, 0f, 1f);
        let _e170 = base;
        luminance = dot(_e170.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e173 = wetness;
        let _e175 = base;
        let _e177 = (_e175.xyz * mix(1f, 0.82f, _e173));
        base[0u] = _e177.x;
        base[1u] = _e177.y;
        base[2u] = _e177.z;
        let _e184 = base;
        let _e186 = luminance;
        let _e188 = luminance;
        let _e190 = luminance;
        let _e192 = frost;
        let _e195 = mix(_e184.xyz, vec3<f32>((_e186 * 0.88f), (_e188 * 0.94f), _e190), vec3((_e192 * 0.55f)));
        base[0u] = _e195.x;
        base[1u] = _e195.y;
        base[2u] = _e195.z;
    }
    let _e204 = unnamed.materialFactors[0u];
    if (_e204 >= 0f) {
        let _e207 = unnamed.materialBaseColor;
        let _e208 = base;
        base = (_e208 * _e207);
    }
    let _e213 = unnamed.packed_indices[2i][3u];
    let _e215 = ((_e213 != 0u) && override_type_3_2);
    phi_1105_ = _e215;
    if _e215 {
        let _e216 = textureDimensions(gtaoMap, 0i);
        phi_1105_ = (vec2<i32>(_e216).x > 8i);
    }
    let _e221 = phi_1105_;
    if _e221 {
        let _e222 = sampledColor0_;
        tint_1 = _e222.xyz;
        let _e224 = sampledColor0_;
        baked_1 = _e224.xyz;
        let _e226 = gl_FragCoord_1;
        let _e229 = textureLoad(gtaoMap, vec2<i32>(_e226.xy), 0i);
        let _e230 = tint_1;
        param_55 = _e230;
        let _e231 = baked_1;
        param_56 = _e231;
        param_57 = _e229.xy;
        let _e234 = gl_FragCoord_1[3u];
        param_58 = _e234;
        let _e235 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_55), (&param_56), (&param_57), (&param_58));
        let _e236 = base;
        let _e238 = (_e236.xyz * _e235);
        base[0u] = _e238.x;
        base[1u] = _e238.y;
        base[2u] = _e238.z;
    }
    let _e245 = color0_;
    let _e248 = unnamed.emissionRadiance;
    let _e251 = base;
    let _e253 = (_e251.xyz + (_e245.xyz * _e248.xyz));
    base[0u] = _e253.x;
    base[1u] = _e253.y;
    base[2u] = _e253.z;
    let _e260 = wired_advanced_fog_enabled_u0028_();
    if _e260 {
        let _e261 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e261;
        let _e262 = base;
        let _e265 = unnamed.advancedFogColorDensity;
        let _e267 = fogAmount;
        let _e269 = mix(_e262.xyz, _e265.xyz, vec3(_e267));
        base[0u] = _e269.x;
        base[1u] = _e269.y;
        base[2u] = _e269.z;
    }
    if override_type_3_3 {
        let _e277 = base[3u];
        if (_e277 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e279 = base;
            let _e281 = base;
            if (dot(_e279.xyz, _e281.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e285 = base;
    out_color = _e285;
    param_59 = 1f;
    let _e286 = base;
    param_60 = _e286;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_59), (&param_60));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
