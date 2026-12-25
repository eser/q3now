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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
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

    let _e111 = (*value);
    let _e112 = (*value);
    let _e114 = all((_e111 == _e112));
    phi_138_ = _e114;
    if _e114 {
        let _e115 = (*value);
        phi_138_ = all((abs(_e115) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e120 = phi_138_;
    return _e120;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_123_: bool;

    let _e111 = (*value_1);
    let _e112 = (*value_1);
    let _e114 = all((_e111 == _e112));
    phi_123_ = _e114;
    if _e114 {
        let _e115 = (*value_1);
        phi_123_ = all((abs(_e115) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e120 = phi_123_;
    return _e120;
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
    let _e122 = temporalOutcome_1;
    let _e123 = (_e122 != 1u);
    phi_162_ = _e123;
    if !(_e123) {
        let _e125 = temporalCurrentClip_1;
        param = _e125;
        let _e126 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_162_ = !(_e126);
    }
    let _e129 = phi_162_;
    phi_171_ = _e129;
    if !(_e129) {
        let _e131 = temporalPreviousClip_1;
        param_1 = _e131;
        let _e132 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_171_ = !(_e132);
    }
    let _e135 = phi_171_;
    phi_181_ = _e135;
    if !(_e135) {
        let _e138 = temporalCurrentClip_1[3u];
        phi_181_ = (_e138 <= 0.000001f);
    }
    let _e141 = phi_181_;
    phi_188_ = _e141;
    if !(_e141) {
        let _e144 = temporalPreviousClip_1[3u];
        phi_188_ = (_e144 <= 0.000001f);
    }
    let _e147 = phi_188_;
    if _e147 {
        return;
    }
    let _e148 = temporalCurrentClip_1;
    let _e151 = temporalCurrentClip_1[3u];
    currentNdc = (_e148.xy / vec2(_e151));
    let _e154 = temporalPreviousClip_1;
    let _e157 = temporalPreviousClip_1[3u];
    previousNdc = (_e154.xy / vec2(_e157));
    let _e160 = currentNdc;
    param_2 = _e160;
    let _e161 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e162 = !(_e161);
    phi_217_ = _e162;
    if !(_e162) {
        let _e164 = previousNdc;
        param_3 = _e164;
        let _e165 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_217_ = !(_e165);
    }
    let _e168 = phi_217_;
    if _e168 {
        return;
    }
    let _e169 = currentNdc;
    currentUv = ((_e169 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e172 = previousNdc;
    previousUv = ((_e172 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e175 = currentUv;
    let _e176 = previousUv;
    velocity = (_e175 - _e176);
    let _e178 = velocity;
    param_4 = _e178;
    let _e179 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e179) {
        return;
    }
    let _e181 = velocity;
    out_temporal_velocity = _e181;
    let _e182 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e182, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e113 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e113 + 0.5f));
    let _e118 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e120 = fogType;
    let _e123 = fogType;
    return (((_e118 > 0.5f) && (_e120 >= 1i)) && (_e123 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e113 = wired_advanced_fog_enabled_u0028_();
    if !(_e113) {
        return 0f;
    }
    let _e116 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e116, 0.000001f));
    let _e121 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e121 + 0.5f));
    let _e124 = fogType_1;
    if (_e124 == 1i) {
        let _e128 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e128 <= 0f) {
            return 0f;
        }
        let _e130 = viewDepth;
        let _e133 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e130 / _e133), 0f, 1f);
    }
    let _e138 = unnamed.advancedFogColorDensity[3u];
    let _e140 = viewDepth;
    opticalDepth = (max(_e138, 0f) * _e140);
    let _e142 = fogType_1;
    if (_e142 == 2i) {
        let _e144 = opticalDepth;
        return clamp((1f - exp(-(_e144))), 0f, 1f);
    }
    let _e149 = opticalDepth;
    let _e150 = opticalDepth;
    return clamp((1f - exp(-((_e149 * _e150)))), 0f, 1f);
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

    let _e123 = (*hist)[1u];
    let _e124 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e123 * _e124) - 1f))));
    let _e131 = (*hist)[0u];
    raw = clamp(_e131, 0f, 1f);
    let _e133 = raw;
    let _e134 = raw;
    let _e138 = confidence;
    v = mix(1f, (_e133 * (0.35f + (0.65f * _e134))), _e138);
    let _e140 = (*tint);
    c = clamp(_e140, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e142 = c;
    let _e145 = v;
    let _e147 = c;
    let _e151 = v;
    let _e153 = c;
    let _e157 = v;
    bounce = (((((((((_e142 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e145) - (_e147 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e151) + (_e153 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e157);
    let _e159 = (*baked);
    light = dot(_e159, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e161 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e161)));
    let _e165 = weight;
    let _e167 = v;
    let _e169 = v;
    gain = (1f - (((0.72f * _e165) * _e167) * (1f - _e169)));
    let _e173 = gain;
    let _e174 = bounce;
    let _e175 = v;
    let _e178 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e174, vec3(_e175), vec3<f32>(1f, 1f, 1f)), vec3(_e178)) * _e173);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e113 = (*shell);
    filtered = (1f + ((_e113 - 1f) * 0.35f));
    let _e117 = (*opaque);
    let _e118 = filtered;
    let _e120 = (*opaque);
    let _e121 = filtered;
    return select(_e121, _e120, (_e117 < _e118));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_497_: bool;

    let _e116 = (*receiver);
    let _e117 = (*bias);
    z = (_e116 - _e117);
    let _e119 = (*modelDepth);
    let _e120 = z;
    let _e121 = (_e119 >= _e120);
    phi_497_ = _e121;
    if !(_e121) {
        let _e123 = (*worldDepth);
        let _e124 = (*modelDepth);
        let _e126 = (*worldDepth);
        let _e127 = z;
        phi_497_ = ((_e123 > _e124) && (_e126 < _e127));
    }
    let _e131 = phi_497_;
    if _e131 {
        return 1f;
    }
    let _e132 = (*receiver);
    let _e133 = (*modelDepth);
    gap = ((_e132 - _e133) * 8192f);
    let _e136 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e136)));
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

    let _e146 = (*receiver_1);
    let _e147 = (*bias_1);
    z_1 = (_e146 - _e147);
    let _e149 = (*d00_);
    let _e150 = (*d10_);
    let _e152 = (*d01_);
    let _e153 = (*d11_);
    let _e156 = z_1;
    if (min(min(_e149, _e150), min(_e152, _e153)) >= _e156) {
        return 1f;
    }
    let _e158 = (*worldDepth_1);
    param_5 = _e158;
    let _e159 = (*d00_);
    param_6 = _e159;
    let _e160 = (*receiver_1);
    param_7 = _e160;
    let _e161 = (*bias_1);
    param_8 = _e161;
    let _e162 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e162;
    let _e163 = (*worldDepth_1);
    param_9 = _e163;
    let _e164 = (*d10_);
    param_10 = _e164;
    let _e165 = (*receiver_1);
    param_11 = _e165;
    let _e166 = (*bias_1);
    param_12 = _e166;
    let _e167 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e167;
    let _e168 = (*worldDepth_1);
    param_13 = _e168;
    let _e169 = (*d01_);
    param_14 = _e169;
    let _e170 = (*receiver_1);
    param_15 = _e170;
    let _e171 = (*bias_1);
    param_16 = _e171;
    let _e172 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e172;
    let _e173 = (*worldDepth_1);
    param_17 = _e173;
    let _e174 = (*d11_);
    param_18 = _e174;
    let _e175 = (*receiver_1);
    param_19 = _e175;
    let _e176 = (*bias_1);
    param_20 = _e176;
    let _e177 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e177;
    let _e178 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e178);
    let _e180 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e180);
    let _e182 = a;
    let _e183 = b;
    let _e184 = a;
    let _e186 = (*x);
    row0_ = (_e182 + ((_e183 - _e184) * _e186));
    let _e189 = c_1;
    let _e190 = d;
    let _e191 = c_1;
    let _e193 = (*x);
    row1_ = (_e189 + ((_e190 - _e191) * _e193));
    let _e196 = row0_;
    let _e197 = row1_;
    let _e198 = row0_;
    let _e200 = (*y);
    mean = (_e196 + ((_e197 - _e198) * _e200));
    let _e203 = a;
    let _e204 = a;
    let _e206 = b;
    let _e207 = b;
    let _e209 = a;
    let _e210 = a;
    let _e213 = (*x);
    sq0_ = ((_e203 * _e204) + (((_e206 * _e207) - (_e209 * _e210)) * _e213));
    let _e216 = c_1;
    let _e217 = c_1;
    let _e219 = d;
    let _e220 = d;
    let _e222 = c_1;
    let _e223 = c_1;
    let _e226 = (*x);
    sq1_ = ((_e216 * _e217) + (((_e219 * _e220) - (_e222 * _e223)) * _e226));
    let _e229 = sq0_;
    let _e230 = sq1_;
    let _e231 = sq0_;
    let _e233 = (*y);
    let _e236 = mean;
    let _e237 = mean;
    variance = ((_e229 + ((_e230 - _e231) * _e233)) - (_e236 * _e237));
    let _e240 = mean;
    let _e241 = variance;
    return (_e240 - (1.75f * _e241));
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

    let _e124 = (*q);
    let _e130 = textureLoad(shadowMap, vec2<i32>(_e124.x, _e124.y), i32(_e124.z), 0i);
    let _e131 = (*q);
    let _e132 = (_e131 + vec3<i32>(1i, 0i, 0i));
    let _e138 = textureLoad(shadowMap, vec2<i32>(_e132.x, _e132.y), i32(_e132.z), 0i);
    let _e139 = (*q);
    let _e140 = (_e139 + vec3<i32>(0i, 1i, 0i));
    let _e146 = textureLoad(shadowMap, vec2<i32>(_e140.x, _e140.y), i32(_e140.z), 0i);
    let _e147 = (*q);
    let _e148 = (_e147 + vec3<i32>(1i, 1i, 0i));
    let _e154 = textureLoad(shadowMap, vec2<i32>(_e148.x, _e148.y), i32(_e148.z), 0i);
    let _e155 = (*world);
    param_21 = _e155;
    param_22 = _e130.x;
    param_23 = _e138.x;
    param_24 = _e146.x;
    param_25 = _e154.x;
    let _e161 = (*f)[0u];
    param_26 = _e161;
    let _e163 = (*f)[1u];
    param_27 = _e163;
    let _e164 = (*z_2);
    param_28 = _e164;
    let _e165 = (*bias_2);
    param_29 = _e165;
    let _e166 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e166;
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
        let _e135 = c_2;
        if (_e135 < 3i) {
            let _e137 = c_2;
            let _e140 = unnamed.cascadeMVP[_e137];
            let _e141 = (*worldPos);
            p = (_e140 * vec4<f32>(_e141.x, _e141.y, _e141.z, 1f)).xyz;
            let _e149 = p[0u];
            let _e152 = p[1u];
            let _e155 = (max(abs(_e149), abs(_e152)) >= 0.99f);
            phi_749_ = _e155;
            if !(_e155) {
                let _e158 = p[2u];
                phi_749_ = (_e158 <= 0f);
            }
            let _e161 = phi_749_;
            phi_756_ = _e161;
            if !(_e161) {
                let _e164 = p[2u];
                phi_756_ = (_e164 >= 1f);
            }
            let _e167 = phi_756_;
            if _e167 {
                continue;
            }
            let _e168 = c_2;
            (*outCascade) = _e168;
            let _e169 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e169).y;
            let _e172 = p;
            let _e176 = edge;
            texel = ((_e172.xy + vec2(1f)) * (0.5f * f32(_e176)));
            let _e180 = texel;
            let _e181 = vec2<i32>(_e180);
            let _e182 = c_2;
            let _e185 = vec3<i32>(_e181.x, _e181.y, _e182);
            let _e191 = textureLoad(shadowMap, vec2<i32>(_e185.x, _e185.y), i32(_e185.z), 0i);
            world_1 = _e191.x;
            let _e193 = texel;
            let _e196 = vec2<i32>((_e193 - vec2(0.5f)));
            let _e197 = c_2;
            let _e201 = edge;
            q_1 = (vec3<i32>(_e196.x, _e196.y, _e197) + vec3<i32>(_e201, 0i, 0i));
            let _e204 = texel;
            f_1 = fract((_e204 - vec2(0.5f)));
            let _e208 = c_2;
            let _e209 = c_2;
            bias_3 = ((1.5f + (f32((_e208 * _e209)) * 2f)) / 8192f);
            let _e215 = q_1;
            param_30 = _e215;
            let _e216 = f_1;
            param_31 = _e216;
            let _e217 = world_1;
            param_32 = _e217;
            let _e219 = p[2u];
            param_33 = _e219;
            let _e220 = bias_3;
            param_34 = _e220;
            let _e221 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e221;
            let _e224 = unnamed.cascadeSplits[3u];
            if (_e224 <= 0f) {
                let _e226 = opaque_1;
                return _e226;
            }
            let _e227 = q_1;
            let _e228 = edge;
            param_35 = (_e227 + vec3<i32>(_e228, 0i, 0i));
            let _e231 = f_1;
            param_36 = _e231;
            let _e232 = world_1;
            param_37 = _e232;
            let _e234 = p[2u];
            param_38 = _e234;
            let _e235 = bias_3;
            param_39 = _e235;
            let _e236 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e236;
            let _e237 = opaque_1;
            param_40 = _e237;
            let _e238 = shell_1;
            param_41 = _e238;
            let _e239 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e239;
        } else {
            break;
        }
        continuing {
            let _e240 = c_2;
            c_2 = (_e240 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e116 = (*rgb);
    let _e117 = shadowData_1;
    param_42 = _e117.xyz;
    let _e120 = shadowData_1[3u];
    param_43 = _e120;
    let _e121 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e122 = param_44;
    ignoredCascade = _e122;
    return (_e116 * _e121);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e111 = (*staticLighting);
    return (_e111 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_45 = lightmap_slot;
    let _e114 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e114) {
        let _e116 = (*rgb_1);
        return _e116;
    }
    if override_type_3_ {
        let _e117 = (*rgb_1);
        param_46 = _e117;
        let _e118 = frag_tex_coord0_1;
        param_47 = _e118;
        let _e119 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e119;
    }
    let _e120 = (*rgb_1);
    return _e120;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e113 = (*rgb_2);
    let _e116 = unnamed.worldLightParams[0u];
    boosted = (_e113 * _e116);
    let _e119 = boosted[0u];
    let _e121 = boosted[1u];
    let _e123 = boosted[2u];
    peak = max(_e119, max(_e121, _e123));
    let _e126 = peak;
    if (_e126 > 1f) {
        let _e128 = peak;
        let _e129 = boosted;
        boosted = (_e129 / vec3(_e128));
    }
    let _e132 = boosted;
    return _e132;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e114 = (*c_3);
    (*c_3) = max(_e114, vec3<f32>(0f, 0f, 0f));
    let _e116 = (*c_3);
    cutoff = (_e116 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e118 = (*c_3);
    lo = (_e118 / vec3(12.92f));
    let _e121 = (*c_3);
    hi = pow(((_e121 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e126 = hi;
    let _e127 = lo;
    let _e128 = cutoff;
    return mix(_e126, _e127, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e128));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e116 = (*role);
    let _e118 = (*role);
    let _e123 = unnamed.packed_indices[(_e116 / 4u)][(_e118 % 4u)];
    let _e126 = (*role);
    let _e128 = (*role);
    let _e133 = unnamed.packed_indices[(_e126 / 4u)][(_e128 % 4u)];
    let _e138 = (*uv);
    let _e139 = textureSample(wired_bindless_images[(_e123 & 4095u)], wired_bindless_samplers[((_e133 >> bitcast<u32>(12i)) & 255u)], _e138);
    c_4 = _e139;
    let _e140 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e140))) == 0i) {
        let _e145 = c_4;
        param_48 = _e145.xyz;
        let _e147 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e147.x;
        c_4[1u] = _e147.y;
        c_4[2u] = _e147.z;
    }
    let _e154 = (*slot);
    if (lightmap_slot == (_e154 + 1i)) {
        let _e157 = c_4;
        param_49 = _e157.xyz;
        let _e159 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_4[0u] = _e159.x;
        c_4[1u] = _e159.y;
        c_4[2u] = _e159.z;
    }
    let _e166 = c_4;
    return _e166;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_50: u32;
    var param_51: vec2<f32>;
    var param_52: i32;
    var frag_color: vec4<f32>;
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
    var phi_1026_: bool;
    var phi_1100_: bool;

    param_50 = 0u;
    let _e130 = frag_tex_coord0_1;
    param_51 = _e130;
    param_52 = 0i;
    let _e131 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_50), (&param_51), (&param_52));
    sampledColor0_ = _e131;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e136 = sampledColor0_;
    let _e137 = frag_color;
    color0_ = (_e136 * _e137);
    let _e139 = color0_;
    base = _e139;
    let _e140 = color0_;
    base = _e140;
    let _e141 = base;
    param_53 = _e141.xyz;
    let _e143 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_53));
    base[0u] = _e143.x;
    base[1u] = _e143.y;
    base[2u] = _e143.z;
    phi_1026_ = override_type_3_1;
    if override_type_3_1 {
        let _e151 = unnamed.worldLightParams;
        phi_1026_ = any((_e151.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e156 = phi_1026_;
    if _e156 {
        let _e159 = unnamed.worldLightParams[1u];
        wetness = clamp(_e159, 0f, 1f);
        let _e163 = unnamed.worldLightParams[2u];
        frost = clamp(_e163, 0f, 1f);
        let _e165 = base;
        luminance = dot(_e165.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e168 = wetness;
        let _e170 = base;
        let _e172 = (_e170.xyz * mix(1f, 0.82f, _e168));
        base[0u] = _e172.x;
        base[1u] = _e172.y;
        base[2u] = _e172.z;
        let _e179 = base;
        let _e181 = luminance;
        let _e183 = luminance;
        let _e185 = luminance;
        let _e187 = frost;
        let _e190 = mix(_e179.xyz, vec3<f32>((_e181 * 0.88f), (_e183 * 0.94f), _e185), vec3((_e187 * 0.55f)));
        base[0u] = _e190.x;
        base[1u] = _e190.y;
        base[2u] = _e190.z;
    }
    let _e199 = unnamed.materialFactors[0u];
    if (_e199 >= 0f) {
        let _e202 = unnamed.materialBaseColor;
        let _e203 = base;
        base = (_e203 * _e202);
    }
    let _e208 = unnamed.packed_indices[2i][3u];
    let _e210 = ((_e208 != 0u) && override_type_3_2);
    phi_1100_ = _e210;
    if _e210 {
        let _e211 = textureDimensions(gtaoMap, 0i);
        phi_1100_ = (vec2<i32>(_e211).x > 8i);
    }
    let _e216 = phi_1100_;
    if _e216 {
        let _e217 = sampledColor0_;
        tint_1 = _e217.xyz;
        let _e219 = sampledColor0_;
        baked_1 = _e219.xyz;
        let _e221 = gl_FragCoord_1;
        let _e224 = textureLoad(gtaoMap, vec2<i32>(_e221.xy), 0i);
        let _e225 = tint_1;
        param_54 = _e225;
        let _e226 = baked_1;
        param_55 = _e226;
        param_56 = _e224.xy;
        let _e229 = gl_FragCoord_1[3u];
        param_57 = _e229;
        let _e230 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_54), (&param_55), (&param_56), (&param_57));
        let _e231 = base;
        let _e233 = (_e231.xyz * _e230);
        base[0u] = _e233.x;
        base[1u] = _e233.y;
        base[2u] = _e233.z;
    }
    let _e240 = color0_;
    let _e243 = unnamed.emissionRadiance;
    let _e246 = base;
    let _e248 = (_e246.xyz + (_e240.xyz * _e243.xyz));
    base[0u] = _e248.x;
    base[1u] = _e248.y;
    base[2u] = _e248.z;
    let _e255 = wired_advanced_fog_enabled_u0028_();
    if _e255 {
        let _e256 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e256;
        let _e257 = base;
        let _e260 = unnamed.advancedFogColorDensity;
        let _e262 = fogAmount;
        let _e264 = mix(_e257.xyz, _e260.xyz, vec3(_e262));
        base[0u] = _e264.x;
        base[1u] = _e264.y;
        base[2u] = _e264.z;
    }
    if override_type_3_3 {
        let _e272 = base[3u];
        if (_e272 == 0f) {
            discard;
        }
    } else {
        if override_type_3_4 {
            let _e274 = base;
            let _e276 = base;
            if (dot(_e274.xyz, _e276.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e280 = base;
    out_color = _e280;
    param_58 = 1f;
    let _e281 = base;
    param_59 = _e281;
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
