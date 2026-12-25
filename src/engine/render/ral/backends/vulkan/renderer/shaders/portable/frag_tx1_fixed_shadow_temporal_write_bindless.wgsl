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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_3_2: bool = (tex_mode == 1i);
override override_type_3_3: bool = (tex_mode == 2i);
override override_type_3_4: bool = (lightmap_slot != 0i);
override override_type_3_5: bool = (lightmap_slot != 0i);
override override_type_3_6: bool = (lightmap_slot == 1i);
override override_type_3_7: bool = (lightmap_slot == 2i);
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
var<private> frag_tex_coord1_1: vec2<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_138_: bool;

    let _e118 = (*value);
    let _e119 = (*value);
    let _e121 = all((_e118 == _e119));
    phi_138_ = _e121;
    if _e121 {
        let _e122 = (*value);
        phi_138_ = all((abs(_e122) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e127 = phi_138_;
    return _e127;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_123_: bool;

    let _e118 = (*value_1);
    let _e119 = (*value_1);
    let _e121 = all((_e118 == _e119));
    phi_123_ = _e121;
    if _e121 {
        let _e122 = (*value_1);
        phi_123_ = all((abs(_e122) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e127 = phi_123_;
    return _e127;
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
    let _e129 = temporalOutcome_1;
    let _e130 = (_e129 != 1u);
    phi_162_ = _e130;
    if !(_e130) {
        let _e132 = temporalCurrentClip_1;
        param = _e132;
        let _e133 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_162_ = !(_e133);
    }
    let _e136 = phi_162_;
    phi_171_ = _e136;
    if !(_e136) {
        let _e138 = temporalPreviousClip_1;
        param_1 = _e138;
        let _e139 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_171_ = !(_e139);
    }
    let _e142 = phi_171_;
    phi_181_ = _e142;
    if !(_e142) {
        let _e145 = temporalCurrentClip_1[3u];
        phi_181_ = (_e145 <= 0.000001f);
    }
    let _e148 = phi_181_;
    phi_188_ = _e148;
    if !(_e148) {
        let _e151 = temporalPreviousClip_1[3u];
        phi_188_ = (_e151 <= 0.000001f);
    }
    let _e154 = phi_188_;
    if _e154 {
        return;
    }
    let _e155 = temporalCurrentClip_1;
    let _e158 = temporalCurrentClip_1[3u];
    currentNdc = (_e155.xy / vec2(_e158));
    let _e161 = temporalPreviousClip_1;
    let _e164 = temporalPreviousClip_1[3u];
    previousNdc = (_e161.xy / vec2(_e164));
    let _e167 = currentNdc;
    param_2 = _e167;
    let _e168 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e169 = !(_e168);
    phi_217_ = _e169;
    if !(_e169) {
        let _e171 = previousNdc;
        param_3 = _e171;
        let _e172 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_217_ = !(_e172);
    }
    let _e175 = phi_217_;
    if _e175 {
        return;
    }
    let _e176 = currentNdc;
    currentUv = ((_e176 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e179 = previousNdc;
    previousUv = ((_e179 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e182 = currentUv;
    let _e183 = previousUv;
    velocity = (_e182 - _e183);
    let _e185 = velocity;
    param_4 = _e185;
    let _e186 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e186) {
        return;
    }
    let _e188 = velocity;
    out_temporal_velocity = _e188;
    let _e189 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e189, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e120 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e120 + 0.5f));
    let _e125 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e127 = fogType;
    let _e130 = fogType;
    return (((_e125 > 0.5f) && (_e127 >= 1i)) && (_e130 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e120 = wired_advanced_fog_enabled_u0028_();
    if !(_e120) {
        return 0f;
    }
    let _e123 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e123, 0.000001f));
    let _e128 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e128 + 0.5f));
    let _e131 = fogType_1;
    if (_e131 == 1i) {
        let _e135 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e135 <= 0f) {
            return 0f;
        }
        let _e137 = viewDepth;
        let _e140 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e137 / _e140), 0f, 1f);
    }
    let _e145 = unnamed.advancedFogColorDensity[3u];
    let _e147 = viewDepth;
    opticalDepth = (max(_e145, 0f) * _e147);
    let _e149 = fogType_1;
    if (_e149 == 2i) {
        let _e151 = opticalDepth;
        return clamp((1f - exp(-(_e151))), 0f, 1f);
    }
    let _e156 = opticalDepth;
    let _e157 = opticalDepth;
    return clamp((1f - exp(-((_e156 * _e157)))), 0f, 1f);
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

    let _e130 = (*hist)[1u];
    let _e131 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e130 * _e131) - 1f))));
    let _e138 = (*hist)[0u];
    raw = clamp(_e138, 0f, 1f);
    let _e140 = raw;
    let _e141 = raw;
    let _e145 = confidence;
    v = mix(1f, (_e140 * (0.35f + (0.65f * _e141))), _e145);
    let _e147 = (*tint);
    c = clamp(_e147, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e149 = c;
    let _e152 = v;
    let _e154 = c;
    let _e158 = v;
    let _e160 = c;
    let _e164 = v;
    bounce = (((((((((_e149 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e152) - (_e154 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e158) + (_e160 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e164);
    let _e166 = (*baked);
    light = dot(_e166, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e168 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e168)));
    let _e172 = weight;
    let _e174 = v;
    let _e176 = v;
    gain = (1f - (((0.72f * _e172) * _e174) * (1f - _e176)));
    let _e180 = gain;
    let _e181 = bounce;
    let _e182 = v;
    let _e185 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e181, vec3(_e182), vec3<f32>(1f, 1f, 1f)), vec3(_e185)) * _e180);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e120 = (*shell);
    filtered = (1f + ((_e120 - 1f) * 0.35f));
    let _e124 = (*opaque);
    let _e125 = filtered;
    let _e127 = (*opaque);
    let _e128 = filtered;
    return select(_e128, _e127, (_e124 < _e125));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_497_: bool;

    let _e123 = (*receiver);
    let _e124 = (*bias);
    z = (_e123 - _e124);
    let _e126 = (*modelDepth);
    let _e127 = z;
    let _e128 = (_e126 >= _e127);
    phi_497_ = _e128;
    if !(_e128) {
        let _e130 = (*worldDepth);
        let _e131 = (*modelDepth);
        let _e133 = (*worldDepth);
        let _e134 = z;
        phi_497_ = ((_e130 > _e131) && (_e133 < _e134));
    }
    let _e138 = phi_497_;
    if _e138 {
        return 1f;
    }
    let _e139 = (*receiver);
    let _e140 = (*modelDepth);
    gap = ((_e139 - _e140) * 8192f);
    let _e143 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e143)));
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

    let _e153 = (*receiver_1);
    let _e154 = (*bias_1);
    z_1 = (_e153 - _e154);
    let _e156 = (*d00_);
    let _e157 = (*d10_);
    let _e159 = (*d01_);
    let _e160 = (*d11_);
    let _e163 = z_1;
    if (min(min(_e156, _e157), min(_e159, _e160)) >= _e163) {
        return 1f;
    }
    let _e165 = (*worldDepth_1);
    param_5 = _e165;
    let _e166 = (*d00_);
    param_6 = _e166;
    let _e167 = (*receiver_1);
    param_7 = _e167;
    let _e168 = (*bias_1);
    param_8 = _e168;
    let _e169 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e169;
    let _e170 = (*worldDepth_1);
    param_9 = _e170;
    let _e171 = (*d10_);
    param_10 = _e171;
    let _e172 = (*receiver_1);
    param_11 = _e172;
    let _e173 = (*bias_1);
    param_12 = _e173;
    let _e174 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e174;
    let _e175 = (*worldDepth_1);
    param_13 = _e175;
    let _e176 = (*d01_);
    param_14 = _e176;
    let _e177 = (*receiver_1);
    param_15 = _e177;
    let _e178 = (*bias_1);
    param_16 = _e178;
    let _e179 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e179;
    let _e180 = (*worldDepth_1);
    param_17 = _e180;
    let _e181 = (*d11_);
    param_18 = _e181;
    let _e182 = (*receiver_1);
    param_19 = _e182;
    let _e183 = (*bias_1);
    param_20 = _e183;
    let _e184 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e184;
    let _e185 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e185);
    let _e187 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e187);
    let _e189 = a;
    let _e190 = b;
    let _e191 = a;
    let _e193 = (*x);
    row0_ = (_e189 + ((_e190 - _e191) * _e193));
    let _e196 = c_1;
    let _e197 = d;
    let _e198 = c_1;
    let _e200 = (*x);
    row1_ = (_e196 + ((_e197 - _e198) * _e200));
    let _e203 = row0_;
    let _e204 = row1_;
    let _e205 = row0_;
    let _e207 = (*y);
    mean = (_e203 + ((_e204 - _e205) * _e207));
    let _e210 = a;
    let _e211 = a;
    let _e213 = b;
    let _e214 = b;
    let _e216 = a;
    let _e217 = a;
    let _e220 = (*x);
    sq0_ = ((_e210 * _e211) + (((_e213 * _e214) - (_e216 * _e217)) * _e220));
    let _e223 = c_1;
    let _e224 = c_1;
    let _e226 = d;
    let _e227 = d;
    let _e229 = c_1;
    let _e230 = c_1;
    let _e233 = (*x);
    sq1_ = ((_e223 * _e224) + (((_e226 * _e227) - (_e229 * _e230)) * _e233));
    let _e236 = sq0_;
    let _e237 = sq1_;
    let _e238 = sq0_;
    let _e240 = (*y);
    let _e243 = mean;
    let _e244 = mean;
    variance = ((_e236 + ((_e237 - _e238) * _e240)) - (_e243 * _e244));
    let _e247 = mean;
    let _e248 = variance;
    return (_e247 - (1.75f * _e248));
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

    let _e131 = (*q);
    let _e137 = textureLoad(shadowMap, vec2<i32>(_e131.x, _e131.y), i32(_e131.z), 0i);
    let _e138 = (*q);
    let _e139 = (_e138 + vec3<i32>(1i, 0i, 0i));
    let _e145 = textureLoad(shadowMap, vec2<i32>(_e139.x, _e139.y), i32(_e139.z), 0i);
    let _e146 = (*q);
    let _e147 = (_e146 + vec3<i32>(0i, 1i, 0i));
    let _e153 = textureLoad(shadowMap, vec2<i32>(_e147.x, _e147.y), i32(_e147.z), 0i);
    let _e154 = (*q);
    let _e155 = (_e154 + vec3<i32>(1i, 1i, 0i));
    let _e161 = textureLoad(shadowMap, vec2<i32>(_e155.x, _e155.y), i32(_e155.z), 0i);
    let _e162 = (*world);
    param_21 = _e162;
    param_22 = _e137.x;
    param_23 = _e145.x;
    param_24 = _e153.x;
    param_25 = _e161.x;
    let _e168 = (*f)[0u];
    param_26 = _e168;
    let _e170 = (*f)[1u];
    param_27 = _e170;
    let _e171 = (*z_2);
    param_28 = _e171;
    let _e172 = (*bias_2);
    param_29 = _e172;
    let _e173 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e173;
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
        let _e142 = c_2;
        if (_e142 < 3i) {
            let _e144 = c_2;
            let _e147 = unnamed.cascadeMVP[_e144];
            let _e148 = (*worldPos);
            p = (_e147 * vec4<f32>(_e148.x, _e148.y, _e148.z, 1f)).xyz;
            let _e156 = p[0u];
            let _e159 = p[1u];
            let _e162 = (max(abs(_e156), abs(_e159)) >= 0.99f);
            phi_749_ = _e162;
            if !(_e162) {
                let _e165 = p[2u];
                phi_749_ = (_e165 <= 0f);
            }
            let _e168 = phi_749_;
            phi_756_ = _e168;
            if !(_e168) {
                let _e171 = p[2u];
                phi_756_ = (_e171 >= 1f);
            }
            let _e174 = phi_756_;
            if _e174 {
                continue;
            }
            let _e175 = c_2;
            (*outCascade) = _e175;
            let _e176 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e176).y;
            let _e179 = p;
            let _e183 = edge;
            texel = ((_e179.xy + vec2(1f)) * (0.5f * f32(_e183)));
            let _e187 = texel;
            let _e188 = vec2<i32>(_e187);
            let _e189 = c_2;
            let _e192 = vec3<i32>(_e188.x, _e188.y, _e189);
            let _e198 = textureLoad(shadowMap, vec2<i32>(_e192.x, _e192.y), i32(_e192.z), 0i);
            world_1 = _e198.x;
            let _e200 = texel;
            let _e203 = vec2<i32>((_e200 - vec2(0.5f)));
            let _e204 = c_2;
            let _e208 = edge;
            q_1 = (vec3<i32>(_e203.x, _e203.y, _e204) + vec3<i32>(_e208, 0i, 0i));
            let _e211 = texel;
            f_1 = fract((_e211 - vec2(0.5f)));
            let _e215 = c_2;
            let _e216 = c_2;
            bias_3 = ((1.5f + (f32((_e215 * _e216)) * 2f)) / 8192f);
            let _e222 = q_1;
            param_30 = _e222;
            let _e223 = f_1;
            param_31 = _e223;
            let _e224 = world_1;
            param_32 = _e224;
            let _e226 = p[2u];
            param_33 = _e226;
            let _e227 = bias_3;
            param_34 = _e227;
            let _e228 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e228;
            let _e231 = unnamed.cascadeSplits[3u];
            if (_e231 <= 0f) {
                let _e233 = opaque_1;
                return _e233;
            }
            let _e234 = q_1;
            let _e235 = edge;
            param_35 = (_e234 + vec3<i32>(_e235, 0i, 0i));
            let _e238 = f_1;
            param_36 = _e238;
            let _e239 = world_1;
            param_37 = _e239;
            let _e241 = p[2u];
            param_38 = _e241;
            let _e242 = bias_3;
            param_39 = _e242;
            let _e243 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e243;
            let _e244 = opaque_1;
            param_40 = _e244;
            let _e245 = shell_1;
            param_41 = _e245;
            let _e246 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e246;
        } else {
            break;
        }
        continuing {
            let _e247 = c_2;
            c_2 = (_e247 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e123 = (*rgb);
    let _e124 = shadowData_1;
    param_42 = _e124.xyz;
    let _e127 = shadowData_1[3u];
    param_43 = _e127;
    let _e128 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e129 = param_44;
    ignoredCascade = _e129;
    return (_e123 * _e128);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e118 = (*staticLighting);
    return (_e118 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    param_45 = lightmap_slot;
    let _e123 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e123) {
        let _e125 = (*rgb_1);
        return _e125;
    }
    if override_type_3_ {
        let _e126 = (*rgb_1);
        param_46 = _e126;
        let _e127 = frag_tex_coord0_1;
        param_47 = _e127;
        let _e128 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e128;
    }
    if override_type_3_1 {
        let _e129 = (*rgb_1);
        param_48 = _e129;
        let _e130 = frag_tex_coord1_1;
        param_49 = _e130;
        let _e131 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e131;
    }
    let _e132 = (*rgb_1);
    return _e132;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e120 = (*rgb_2);
    let _e123 = unnamed.worldLightParams[0u];
    boosted = (_e120 * _e123);
    let _e126 = boosted[0u];
    let _e128 = boosted[1u];
    let _e130 = boosted[2u];
    peak = max(_e126, max(_e128, _e130));
    let _e133 = peak;
    if (_e133 > 1f) {
        let _e135 = peak;
        let _e136 = boosted;
        boosted = (_e136 / vec3(_e135));
    }
    let _e139 = boosted;
    return _e139;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e121 = (*c_3);
    (*c_3) = max(_e121, vec3<f32>(0f, 0f, 0f));
    let _e123 = (*c_3);
    cutoff = (_e123 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e125 = (*c_3);
    lo = (_e125 / vec3(12.92f));
    let _e128 = (*c_3);
    hi = pow(((_e128 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e133 = hi;
    let _e134 = lo;
    let _e135 = cutoff;
    return mix(_e133, _e134, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e135));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e123 = (*role);
    let _e125 = (*role);
    let _e130 = unnamed.packed_indices[(_e123 / 4u)][(_e125 % 4u)];
    let _e133 = (*role);
    let _e135 = (*role);
    let _e140 = unnamed.packed_indices[(_e133 / 4u)][(_e135 % 4u)];
    let _e145 = (*uv);
    let _e146 = textureSample(wired_bindless_images[(_e130 & 4095u)], wired_bindless_samplers[((_e140 >> bitcast<u32>(12i)) & 255u)], _e145);
    c_4 = _e146;
    let _e147 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e147))) == 0i) {
        let _e152 = c_4;
        param_50 = _e152.xyz;
        let _e154 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_4[0u] = _e154.x;
        c_4[1u] = _e154.y;
        c_4[2u] = _e154.z;
    }
    let _e161 = (*slot);
    if (lightmap_slot == (_e161 + 1i)) {
        let _e164 = c_4;
        param_51 = _e164.xyz;
        let _e166 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_4[0u] = _e166.x;
        c_4[1u] = _e166.y;
        c_4[2u] = _e166.z;
    }
    let _e173 = c_4;
    return _e173;
}

fn main_1() {
    var sampledColor0_: vec4<f32>;
    var param_52: u32;
    var param_53: vec2<f32>;
    var param_54: i32;
    var sampledColor1_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_58: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_59: vec3<f32>;
    var param_60: vec3<f32>;
    var param_61: vec2<f32>;
    var param_62: f32;
    var fogAmount: f32;
    var param_63: f32;
    var param_64: vec4<f32>;
    var phi_1104_: bool;
    var phi_1178_: bool;

    param_52 = 0u;
    let _e144 = frag_tex_coord0_1;
    param_53 = _e144;
    param_54 = 0i;
    let _e145 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_52), (&param_53), (&param_54));
    sampledColor0_ = _e145;
    param_55 = 1u;
    let _e146 = frag_tex_coord1_1;
    param_56 = _e146;
    param_57 = 1i;
    let _e147 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor1_ = _e147;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e152 = sampledColor0_;
    let _e153 = frag_color;
    color0_ = (_e152 * _e153);
    if override_type_3_2 {
        let _e155 = sampledColor1_;
        color1_ = _e155;
        let _e156 = color0_;
        let _e158 = color1_;
        let _e160 = (_e156.xyz + _e158.xyz);
        let _e162 = color0_[3u];
        let _e164 = color1_[3u];
        base = vec4<f32>(_e160.x, _e160.y, _e160.z, (_e162 * _e164));
    } else {
        if override_type_3_3 {
            let _e170 = sampledColor1_;
            let _e171 = frag_color;
            color1_1 = (_e170 * _e171);
            let _e173 = color0_;
            let _e175 = color1_1;
            let _e177 = (_e173.xyz + _e175.xyz);
            let _e179 = color0_[3u];
            let _e181 = color1_1[3u];
            base = vec4<f32>(_e177.x, _e177.y, _e177.z, (_e179 * _e181));
        } else {
            let _e187 = sampledColor1_;
            let _e188 = frag_color;
            color1_2 = (_e187 * _e188);
            let _e190 = color0_;
            let _e192 = color1_2;
            let _e194 = (_e190.xyz * _e192.xyz);
            base[0u] = _e194.x;
            base[1u] = _e194.y;
            base[2u] = _e194.z;
            let _e202 = color0_[3u];
            let _e204 = color1_2[3u];
            base[3u] = (_e202 * _e204);
        }
    }
    let _e207 = base;
    param_58 = _e207.xyz;
    let _e209 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_58));
    base[0u] = _e209.x;
    base[1u] = _e209.y;
    base[2u] = _e209.z;
    phi_1104_ = override_type_3_4;
    if override_type_3_4 {
        let _e217 = unnamed.worldLightParams;
        phi_1104_ = any((_e217.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e222 = phi_1104_;
    if _e222 {
        let _e225 = unnamed.worldLightParams[1u];
        wetness = clamp(_e225, 0f, 1f);
        let _e229 = unnamed.worldLightParams[2u];
        frost = clamp(_e229, 0f, 1f);
        let _e231 = base;
        luminance = dot(_e231.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e234 = wetness;
        let _e236 = base;
        let _e238 = (_e236.xyz * mix(1f, 0.82f, _e234));
        base[0u] = _e238.x;
        base[1u] = _e238.y;
        base[2u] = _e238.z;
        let _e245 = base;
        let _e247 = luminance;
        let _e249 = luminance;
        let _e251 = luminance;
        let _e253 = frost;
        let _e256 = mix(_e245.xyz, vec3<f32>((_e247 * 0.88f), (_e249 * 0.94f), _e251), vec3((_e253 * 0.55f)));
        base[0u] = _e256.x;
        base[1u] = _e256.y;
        base[2u] = _e256.z;
    }
    let _e265 = unnamed.materialFactors[0u];
    if (_e265 >= 0f) {
        let _e268 = unnamed.materialBaseColor;
        let _e269 = base;
        base = (_e269 * _e268);
    }
    let _e274 = unnamed.packed_indices[2i][3u];
    let _e276 = ((_e274 != 0u) && override_type_3_5);
    phi_1178_ = _e276;
    if _e276 {
        let _e277 = textureDimensions(gtaoMap, 0i);
        phi_1178_ = (vec2<i32>(_e277).x > 8i);
    }
    let _e282 = phi_1178_;
    if _e282 {
        let _e283 = sampledColor0_;
        tint_1 = _e283.xyz;
        if override_type_3_6 {
            let _e285 = sampledColor1_;
            tint_1 = _e285.xyz;
        }
        let _e287 = sampledColor0_;
        baked_1 = _e287.xyz;
        if override_type_3_7 {
            let _e289 = sampledColor1_;
            baked_1 = _e289.xyz;
        }
        let _e291 = gl_FragCoord_1;
        let _e294 = textureLoad(gtaoMap, vec2<i32>(_e291.xy), 0i);
        let _e295 = tint_1;
        param_59 = _e295;
        let _e296 = baked_1;
        param_60 = _e296;
        param_61 = _e294.xy;
        let _e299 = gl_FragCoord_1[3u];
        param_62 = _e299;
        let _e300 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_59), (&param_60), (&param_61), (&param_62));
        let _e301 = base;
        let _e303 = (_e301.xyz * _e300);
        base[0u] = _e303.x;
        base[1u] = _e303.y;
        base[2u] = _e303.z;
    }
    let _e310 = color0_;
    let _e313 = unnamed.emissionRadiance;
    let _e316 = base;
    let _e318 = (_e316.xyz + (_e310.xyz * _e313.xyz));
    base[0u] = _e318.x;
    base[1u] = _e318.y;
    base[2u] = _e318.z;
    let _e325 = wired_advanced_fog_enabled_u0028_();
    if _e325 {
        let _e326 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e326;
        let _e327 = base;
        let _e330 = unnamed.advancedFogColorDensity;
        let _e332 = fogAmount;
        let _e334 = mix(_e327.xyz, _e330.xyz, vec3(_e332));
        base[0u] = _e334.x;
        base[1u] = _e334.y;
        base[2u] = _e334.z;
    }
    if override_type_3_8 {
        let _e342 = base[3u];
        if (_e342 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e344 = base;
            let _e346 = base;
            if (dot(_e344.xyz, _e346.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e350 = base;
    out_color = _e350;
    param_63 = 1f;
    let _e351 = base;
    param_64 = _e351;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_63), (&param_64));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
