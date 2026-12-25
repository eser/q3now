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
override override_type_3_1: bool = (lightmap_slot == 2i);
override override_type_3_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_3_3: bool = (tex_mode == 1i);
override override_type_3_4: bool = (tex_mode == 2i);
override override_type_3_5: bool = (lightmap_slot != 0i);
override override_type_3_6: bool = (lightmap_slot != 0i);
override override_type_3_7: bool = (lightmap_slot == 1i);
override override_type_3_8: bool = (lightmap_slot == 2i);
override override_type_3_9: bool = (lightmap_slot == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_10: bool = (discard_mode == 1i);
override override_type_3_11: bool = (discard_mode == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
var<private> frag_tex_coord2_1: vec2<f32>;
var<private> frag_color0In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_138_: bool;

    let _e120 = (*value);
    let _e121 = (*value);
    let _e123 = all((_e120 == _e121));
    phi_138_ = _e123;
    if _e123 {
        let _e124 = (*value);
        phi_138_ = all((abs(_e124) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e129 = phi_138_;
    return _e129;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_123_: bool;

    let _e120 = (*value_1);
    let _e121 = (*value_1);
    let _e123 = all((_e120 == _e121));
    phi_123_ = _e123;
    if _e123 {
        let _e124 = (*value_1);
        phi_123_ = all((abs(_e124) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e129 = phi_123_;
    return _e129;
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
    let _e131 = temporalOutcome_1;
    let _e132 = (_e131 != 1u);
    phi_162_ = _e132;
    if !(_e132) {
        let _e134 = temporalCurrentClip_1;
        param = _e134;
        let _e135 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_162_ = !(_e135);
    }
    let _e138 = phi_162_;
    phi_171_ = _e138;
    if !(_e138) {
        let _e140 = temporalPreviousClip_1;
        param_1 = _e140;
        let _e141 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_171_ = !(_e141);
    }
    let _e144 = phi_171_;
    phi_181_ = _e144;
    if !(_e144) {
        let _e147 = temporalCurrentClip_1[3u];
        phi_181_ = (_e147 <= 0.000001f);
    }
    let _e150 = phi_181_;
    phi_188_ = _e150;
    if !(_e150) {
        let _e153 = temporalPreviousClip_1[3u];
        phi_188_ = (_e153 <= 0.000001f);
    }
    let _e156 = phi_188_;
    if _e156 {
        return;
    }
    let _e157 = temporalCurrentClip_1;
    let _e160 = temporalCurrentClip_1[3u];
    currentNdc = (_e157.xy / vec2(_e160));
    let _e163 = temporalPreviousClip_1;
    let _e166 = temporalPreviousClip_1[3u];
    previousNdc = (_e163.xy / vec2(_e166));
    let _e169 = currentNdc;
    param_2 = _e169;
    let _e170 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e171 = !(_e170);
    phi_217_ = _e171;
    if !(_e171) {
        let _e173 = previousNdc;
        param_3 = _e173;
        let _e174 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_217_ = !(_e174);
    }
    let _e177 = phi_217_;
    if _e177 {
        return;
    }
    let _e178 = currentNdc;
    currentUv = ((_e178 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e181 = previousNdc;
    previousUv = ((_e181 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e184 = currentUv;
    let _e185 = previousUv;
    velocity = (_e184 - _e185);
    let _e187 = velocity;
    param_4 = _e187;
    let _e188 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e188) {
        return;
    }
    let _e190 = velocity;
    out_temporal_velocity = _e190;
    let _e191 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e191, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e122 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e122 + 0.5f));
    let _e127 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e129 = fogType;
    let _e132 = fogType;
    return (((_e127 > 0.5f) && (_e129 >= 1i)) && (_e132 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e122 = wired_advanced_fog_enabled_u0028_();
    if !(_e122) {
        return 0f;
    }
    let _e125 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e125, 0.000001f));
    let _e130 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e130 + 0.5f));
    let _e133 = fogType_1;
    if (_e133 == 1i) {
        let _e137 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e137 <= 0f) {
            return 0f;
        }
        let _e139 = viewDepth;
        let _e142 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e139 / _e142), 0f, 1f);
    }
    let _e147 = unnamed.advancedFogColorDensity[3u];
    let _e149 = viewDepth;
    opticalDepth = (max(_e147, 0f) * _e149);
    let _e151 = fogType_1;
    if (_e151 == 2i) {
        let _e153 = opticalDepth;
        return clamp((1f - exp(-(_e153))), 0f, 1f);
    }
    let _e158 = opticalDepth;
    let _e159 = opticalDepth;
    return clamp((1f - exp(-((_e158 * _e159)))), 0f, 1f);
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

    let _e132 = (*hist)[1u];
    let _e133 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e132 * _e133) - 1f))));
    let _e140 = (*hist)[0u];
    raw = clamp(_e140, 0f, 1f);
    let _e142 = raw;
    let _e143 = raw;
    let _e147 = confidence;
    v = mix(1f, (_e142 * (0.35f + (0.65f * _e143))), _e147);
    let _e149 = (*tint);
    c = clamp(_e149, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e151 = c;
    let _e154 = v;
    let _e156 = c;
    let _e160 = v;
    let _e162 = c;
    let _e166 = v;
    bounce = (((((((((_e151 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e154) - (_e156 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e160) + (_e162 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e166);
    let _e168 = (*baked);
    light = dot(_e168, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e170 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e170)));
    let _e174 = weight;
    let _e176 = v;
    let _e178 = v;
    gain = (1f - (((0.72f * _e174) * _e176) * (1f - _e178)));
    let _e182 = gain;
    let _e183 = bounce;
    let _e184 = v;
    let _e187 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e183, vec3(_e184), vec3<f32>(1f, 1f, 1f)), vec3(_e187)) * _e182);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e122 = (*shell);
    filtered = (1f + ((_e122 - 1f) * 0.35f));
    let _e126 = (*opaque);
    let _e127 = filtered;
    let _e129 = (*opaque);
    let _e130 = filtered;
    return select(_e130, _e129, (_e126 < _e127));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_497_: bool;

    let _e125 = (*receiver);
    let _e126 = (*bias);
    z = (_e125 - _e126);
    let _e128 = (*modelDepth);
    let _e129 = z;
    let _e130 = (_e128 >= _e129);
    phi_497_ = _e130;
    if !(_e130) {
        let _e132 = (*worldDepth);
        let _e133 = (*modelDepth);
        let _e135 = (*worldDepth);
        let _e136 = z;
        phi_497_ = ((_e132 > _e133) && (_e135 < _e136));
    }
    let _e140 = phi_497_;
    if _e140 {
        return 1f;
    }
    let _e141 = (*receiver);
    let _e142 = (*modelDepth);
    gap = ((_e141 - _e142) * 8192f);
    let _e145 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e145)));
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

    let _e155 = (*receiver_1);
    let _e156 = (*bias_1);
    z_1 = (_e155 - _e156);
    let _e158 = (*d00_);
    let _e159 = (*d10_);
    let _e161 = (*d01_);
    let _e162 = (*d11_);
    let _e165 = z_1;
    if (min(min(_e158, _e159), min(_e161, _e162)) >= _e165) {
        return 1f;
    }
    let _e167 = (*worldDepth_1);
    param_5 = _e167;
    let _e168 = (*d00_);
    param_6 = _e168;
    let _e169 = (*receiver_1);
    param_7 = _e169;
    let _e170 = (*bias_1);
    param_8 = _e170;
    let _e171 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e171;
    let _e172 = (*worldDepth_1);
    param_9 = _e172;
    let _e173 = (*d10_);
    param_10 = _e173;
    let _e174 = (*receiver_1);
    param_11 = _e174;
    let _e175 = (*bias_1);
    param_12 = _e175;
    let _e176 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e176;
    let _e177 = (*worldDepth_1);
    param_13 = _e177;
    let _e178 = (*d01_);
    param_14 = _e178;
    let _e179 = (*receiver_1);
    param_15 = _e179;
    let _e180 = (*bias_1);
    param_16 = _e180;
    let _e181 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e181;
    let _e182 = (*worldDepth_1);
    param_17 = _e182;
    let _e183 = (*d11_);
    param_18 = _e183;
    let _e184 = (*receiver_1);
    param_19 = _e184;
    let _e185 = (*bias_1);
    param_20 = _e185;
    let _e186 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e186;
    let _e187 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e187);
    let _e189 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e189);
    let _e191 = a;
    let _e192 = b;
    let _e193 = a;
    let _e195 = (*x);
    row0_ = (_e191 + ((_e192 - _e193) * _e195));
    let _e198 = c_1;
    let _e199 = d;
    let _e200 = c_1;
    let _e202 = (*x);
    row1_ = (_e198 + ((_e199 - _e200) * _e202));
    let _e205 = row0_;
    let _e206 = row1_;
    let _e207 = row0_;
    let _e209 = (*y);
    mean = (_e205 + ((_e206 - _e207) * _e209));
    let _e212 = a;
    let _e213 = a;
    let _e215 = b;
    let _e216 = b;
    let _e218 = a;
    let _e219 = a;
    let _e222 = (*x);
    sq0_ = ((_e212 * _e213) + (((_e215 * _e216) - (_e218 * _e219)) * _e222));
    let _e225 = c_1;
    let _e226 = c_1;
    let _e228 = d;
    let _e229 = d;
    let _e231 = c_1;
    let _e232 = c_1;
    let _e235 = (*x);
    sq1_ = ((_e225 * _e226) + (((_e228 * _e229) - (_e231 * _e232)) * _e235));
    let _e238 = sq0_;
    let _e239 = sq1_;
    let _e240 = sq0_;
    let _e242 = (*y);
    let _e245 = mean;
    let _e246 = mean;
    variance = ((_e238 + ((_e239 - _e240) * _e242)) - (_e245 * _e246));
    let _e249 = mean;
    let _e250 = variance;
    return (_e249 - (1.75f * _e250));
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

    let _e133 = (*q);
    let _e139 = textureLoad(shadowMap, vec2<i32>(_e133.x, _e133.y), i32(_e133.z), 0i);
    let _e140 = (*q);
    let _e141 = (_e140 + vec3<i32>(1i, 0i, 0i));
    let _e147 = textureLoad(shadowMap, vec2<i32>(_e141.x, _e141.y), i32(_e141.z), 0i);
    let _e148 = (*q);
    let _e149 = (_e148 + vec3<i32>(0i, 1i, 0i));
    let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
    let _e156 = (*q);
    let _e157 = (_e156 + vec3<i32>(1i, 1i, 0i));
    let _e163 = textureLoad(shadowMap, vec2<i32>(_e157.x, _e157.y), i32(_e157.z), 0i);
    let _e164 = (*world);
    param_21 = _e164;
    param_22 = _e139.x;
    param_23 = _e147.x;
    param_24 = _e155.x;
    param_25 = _e163.x;
    let _e170 = (*f)[0u];
    param_26 = _e170;
    let _e172 = (*f)[1u];
    param_27 = _e172;
    let _e173 = (*z_2);
    param_28 = _e173;
    let _e174 = (*bias_2);
    param_29 = _e174;
    let _e175 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e175;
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
        let _e144 = c_2;
        if (_e144 < 3i) {
            let _e146 = c_2;
            let _e149 = unnamed.cascadeMVP[_e146];
            let _e150 = (*worldPos);
            p = (_e149 * vec4<f32>(_e150.x, _e150.y, _e150.z, 1f)).xyz;
            let _e158 = p[0u];
            let _e161 = p[1u];
            let _e164 = (max(abs(_e158), abs(_e161)) >= 0.99f);
            phi_749_ = _e164;
            if !(_e164) {
                let _e167 = p[2u];
                phi_749_ = (_e167 <= 0f);
            }
            let _e170 = phi_749_;
            phi_756_ = _e170;
            if !(_e170) {
                let _e173 = p[2u];
                phi_756_ = (_e173 >= 1f);
            }
            let _e176 = phi_756_;
            if _e176 {
                continue;
            }
            let _e177 = c_2;
            (*outCascade) = _e177;
            let _e178 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e178).y;
            let _e181 = p;
            let _e185 = edge;
            texel = ((_e181.xy + vec2(1f)) * (0.5f * f32(_e185)));
            let _e189 = texel;
            let _e190 = vec2<i32>(_e189);
            let _e191 = c_2;
            let _e194 = vec3<i32>(_e190.x, _e190.y, _e191);
            let _e200 = textureLoad(shadowMap, vec2<i32>(_e194.x, _e194.y), i32(_e194.z), 0i);
            world_1 = _e200.x;
            let _e202 = texel;
            let _e205 = vec2<i32>((_e202 - vec2(0.5f)));
            let _e206 = c_2;
            let _e210 = edge;
            q_1 = (vec3<i32>(_e205.x, _e205.y, _e206) + vec3<i32>(_e210, 0i, 0i));
            let _e213 = texel;
            f_1 = fract((_e213 - vec2(0.5f)));
            let _e217 = c_2;
            let _e218 = c_2;
            bias_3 = ((1.5f + (f32((_e217 * _e218)) * 2f)) / 8192f);
            let _e224 = q_1;
            param_30 = _e224;
            let _e225 = f_1;
            param_31 = _e225;
            let _e226 = world_1;
            param_32 = _e226;
            let _e228 = p[2u];
            param_33 = _e228;
            let _e229 = bias_3;
            param_34 = _e229;
            let _e230 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e230;
            let _e233 = unnamed.cascadeSplits[3u];
            if (_e233 <= 0f) {
                let _e235 = opaque_1;
                return _e235;
            }
            let _e236 = q_1;
            let _e237 = edge;
            param_35 = (_e236 + vec3<i32>(_e237, 0i, 0i));
            let _e240 = f_1;
            param_36 = _e240;
            let _e241 = world_1;
            param_37 = _e241;
            let _e243 = p[2u];
            param_38 = _e243;
            let _e244 = bias_3;
            param_39 = _e244;
            let _e245 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e245;
            let _e246 = opaque_1;
            param_40 = _e246;
            let _e247 = shell_1;
            param_41 = _e247;
            let _e248 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e248;
        } else {
            break;
        }
        continuing {
            let _e249 = c_2;
            c_2 = (_e249 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e125 = (*rgb);
    let _e126 = shadowData_1;
    param_42 = _e126.xyz;
    let _e129 = shadowData_1[3u];
    param_43 = _e129;
    let _e130 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e131 = param_44;
    ignoredCascade = _e131;
    return (_e125 * _e130);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e120 = (*staticLighting);
    return (_e120 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;
    var param_50: vec3<f32>;
    var param_51: vec2<f32>;

    param_45 = lightmap_slot;
    let _e127 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e127) {
        let _e129 = (*rgb_1);
        return _e129;
    }
    if override_type_3_ {
        let _e130 = (*rgb_1);
        param_46 = _e130;
        let _e131 = frag_tex_coord0_1;
        param_47 = _e131;
        let _e132 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e132;
    }
    if override_type_3_1 {
        let _e133 = (*rgb_1);
        param_48 = _e133;
        let _e134 = frag_tex_coord1_1;
        param_49 = _e134;
        let _e135 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e135;
    }
    if override_type_3_2 {
        let _e136 = (*rgb_1);
        param_50 = _e136;
        let _e137 = frag_tex_coord2_1;
        param_51 = _e137;
        let _e138 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_50), (&param_51));
        return _e138;
    }
    let _e139 = (*rgb_1);
    return _e139;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e122 = (*rgb_2);
    let _e125 = unnamed.worldLightParams[0u];
    boosted = (_e122 * _e125);
    let _e128 = boosted[0u];
    let _e130 = boosted[1u];
    let _e132 = boosted[2u];
    peak = max(_e128, max(_e130, _e132));
    let _e135 = peak;
    if (_e135 > 1f) {
        let _e137 = peak;
        let _e138 = boosted;
        boosted = (_e138 / vec3(_e137));
    }
    let _e141 = boosted;
    return _e141;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e123 = (*c_3);
    (*c_3) = max(_e123, vec3<f32>(0f, 0f, 0f));
    let _e125 = (*c_3);
    cutoff = (_e125 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e127 = (*c_3);
    lo = (_e127 / vec3(12.92f));
    let _e130 = (*c_3);
    hi = pow(((_e130 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e135 = hi;
    let _e136 = lo;
    let _e137 = cutoff;
    return mix(_e135, _e136, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e137));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;

    let _e125 = (*role);
    let _e127 = (*role);
    let _e132 = unnamed.packed_indices[(_e125 / 4u)][(_e127 % 4u)];
    let _e135 = (*role);
    let _e137 = (*role);
    let _e142 = unnamed.packed_indices[(_e135 / 4u)][(_e137 % 4u)];
    let _e147 = (*uv);
    let _e148 = textureSample(wired_bindless_images[(_e132 & 4095u)], wired_bindless_samplers[((_e142 >> bitcast<u32>(12i)) & 255u)], _e147);
    c_4 = _e148;
    let _e149 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e149))) == 0i) {
        let _e154 = c_4;
        param_52 = _e154.xyz;
        let _e156 = sRGBToLinear_u0028_vf3_u003b((&param_52));
        c_4[0u] = _e156.x;
        c_4[1u] = _e156.y;
        c_4[2u] = _e156.z;
    }
    let _e163 = (*slot);
    if (lightmap_slot == (_e163 + 1i)) {
        let _e166 = c_4;
        param_53 = _e166.xyz;
        let _e168 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_53));
        c_4[0u] = _e168.x;
        c_4[1u] = _e168.y;
        c_4[2u] = _e168.z;
    }
    let _e175 = c_4;
    return _e175;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_54: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var sampledColor1_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var sampledColor2_: vec4<f32>;
    var param_61: u32;
    var param_62: vec2<f32>;
    var param_63: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var param_64: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_65: vec3<f32>;
    var param_66: vec3<f32>;
    var param_67: vec2<f32>;
    var param_68: f32;
    var fogAmount: f32;
    var param_69: f32;
    var param_70: vec4<f32>;
    var phi_1149_: bool;
    var phi_1223_: bool;

    let _e154 = frag_color0In_1;
    param_54 = _e154.xyz;
    let _e156 = sRGBToLinear_u0028_vf3_u003b((&param_54));
    let _e158 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e156.x, _e156.y, _e156.z, _e158);
    param_55 = 0u;
    let _e163 = frag_tex_coord0_1;
    param_56 = _e163;
    param_57 = 0i;
    let _e164 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor0_ = _e164;
    param_58 = 1u;
    let _e165 = frag_tex_coord1_1;
    param_59 = _e165;
    param_60 = 1i;
    let _e166 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor1_ = _e166;
    param_61 = 2u;
    let _e167 = frag_tex_coord2_1;
    param_62 = _e167;
    param_63 = 2i;
    let _e168 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_61), (&param_62), (&param_63));
    sampledColor2_ = _e168;
    let _e169 = sampledColor0_;
    let _e170 = frag_color0_;
    color0_ = (_e169 * _e170);
    if override_type_3_3 {
        let _e172 = sampledColor1_;
        color1_ = _e172;
        let _e173 = sampledColor2_;
        color2_ = _e173;
        let _e174 = color0_;
        let _e176 = color1_;
        let _e179 = color2_;
        let _e181 = ((_e174.xyz + _e176.xyz) + _e179.xyz);
        let _e183 = color0_[3u];
        let _e185 = color1_[3u];
        let _e188 = color2_[3u];
        base = vec4<f32>(_e181.x, _e181.y, _e181.z, ((_e183 * _e185) * _e188));
    } else {
        if override_type_3_4 {
            let _e194 = sampledColor1_;
            let _e195 = frag_color0_;
            color1_1 = (_e194 * _e195);
            let _e197 = sampledColor2_;
            let _e198 = frag_color0_;
            color2_1 = (_e197 * _e198);
            let _e200 = color0_;
            let _e202 = color1_1;
            let _e205 = color2_1;
            let _e207 = ((_e200.xyz + _e202.xyz) + _e205.xyz);
            let _e209 = color0_[3u];
            let _e211 = color1_1[3u];
            let _e214 = color2_1[3u];
            base = vec4<f32>(_e207.x, _e207.y, _e207.z, ((_e209 * _e211) * _e214));
        } else {
            let _e220 = sampledColor1_;
            color1_2 = _e220;
            let _e221 = sampledColor2_;
            color2_2 = _e221;
            let _e222 = color0_;
            let _e224 = color1_2;
            let _e227 = color2_2;
            let _e229 = ((_e222.xyz * _e224.xyz) * _e227.xyz);
            base[0u] = _e229.x;
            base[1u] = _e229.y;
            base[2u] = _e229.z;
            let _e237 = color0_[3u];
            let _e239 = color1_2[3u];
            let _e242 = color2_2[3u];
            base[3u] = ((_e237 * _e239) * _e242);
        }
    }
    let _e245 = base;
    param_64 = _e245.xyz;
    let _e247 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_64));
    base[0u] = _e247.x;
    base[1u] = _e247.y;
    base[2u] = _e247.z;
    phi_1149_ = override_type_3_5;
    if override_type_3_5 {
        let _e255 = unnamed.worldLightParams;
        phi_1149_ = any((_e255.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e260 = phi_1149_;
    if _e260 {
        let _e263 = unnamed.worldLightParams[1u];
        wetness = clamp(_e263, 0f, 1f);
        let _e267 = unnamed.worldLightParams[2u];
        frost = clamp(_e267, 0f, 1f);
        let _e269 = base;
        luminance = dot(_e269.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e272 = wetness;
        let _e274 = base;
        let _e276 = (_e274.xyz * mix(1f, 0.82f, _e272));
        base[0u] = _e276.x;
        base[1u] = _e276.y;
        base[2u] = _e276.z;
        let _e283 = base;
        let _e285 = luminance;
        let _e287 = luminance;
        let _e289 = luminance;
        let _e291 = frost;
        let _e294 = mix(_e283.xyz, vec3<f32>((_e285 * 0.88f), (_e287 * 0.94f), _e289), vec3((_e291 * 0.55f)));
        base[0u] = _e294.x;
        base[1u] = _e294.y;
        base[2u] = _e294.z;
    }
    let _e303 = unnamed.materialFactors[0u];
    if (_e303 >= 0f) {
        let _e306 = unnamed.materialBaseColor;
        let _e307 = base;
        base = (_e307 * _e306);
    }
    let _e312 = unnamed.packed_indices[2i][3u];
    let _e314 = ((_e312 != 0u) && override_type_3_6);
    phi_1223_ = _e314;
    if _e314 {
        let _e315 = textureDimensions(gtaoMap, 0i);
        phi_1223_ = (vec2<i32>(_e315).x > 8i);
    }
    let _e320 = phi_1223_;
    if _e320 {
        let _e321 = sampledColor0_;
        tint_1 = _e321.xyz;
        if override_type_3_7 {
            let _e323 = sampledColor1_;
            tint_1 = _e323.xyz;
        }
        let _e325 = sampledColor0_;
        baked_1 = _e325.xyz;
        if override_type_3_8 {
            let _e327 = sampledColor1_;
            baked_1 = _e327.xyz;
        }
        if override_type_3_9 {
            let _e329 = sampledColor2_;
            baked_1 = _e329.xyz;
        }
        let _e331 = gl_FragCoord_1;
        let _e334 = textureLoad(gtaoMap, vec2<i32>(_e331.xy), 0i);
        let _e335 = tint_1;
        param_65 = _e335;
        let _e336 = baked_1;
        param_66 = _e336;
        param_67 = _e334.xy;
        let _e339 = gl_FragCoord_1[3u];
        param_68 = _e339;
        let _e340 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_65), (&param_66), (&param_67), (&param_68));
        let _e341 = base;
        let _e343 = (_e341.xyz * _e340);
        base[0u] = _e343.x;
        base[1u] = _e343.y;
        base[2u] = _e343.z;
    }
    let _e350 = color0_;
    let _e353 = unnamed.emissionRadiance;
    let _e356 = base;
    let _e358 = (_e356.xyz + (_e350.xyz * _e353.xyz));
    base[0u] = _e358.x;
    base[1u] = _e358.y;
    base[2u] = _e358.z;
    let _e365 = wired_advanced_fog_enabled_u0028_();
    if _e365 {
        let _e366 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e366;
        let _e367 = base;
        let _e370 = unnamed.advancedFogColorDensity;
        let _e372 = fogAmount;
        let _e374 = mix(_e367.xyz, _e370.xyz, vec3(_e372));
        base[0u] = _e374.x;
        base[1u] = _e374.y;
        base[2u] = _e374.z;
    }
    if override_type_3_10 {
        let _e382 = base[3u];
        if (_e382 == 0f) {
            discard;
        }
    } else {
        if override_type_3_11 {
            let _e384 = base;
            let _e386 = base;
            if (dot(_e384.xyz, _e386.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e390 = base;
    out_color = _e390;
    param_69 = 1f;
    let _e391 = base;
    param_70 = _e391;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_69), (&param_70));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
