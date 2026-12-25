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
var<private> frag_color0In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_138_: bool;

    let _e117 = (*value);
    let _e118 = (*value);
    let _e120 = all((_e117 == _e118));
    phi_138_ = _e120;
    if _e120 {
        let _e121 = (*value);
        phi_138_ = all((abs(_e121) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e126 = phi_138_;
    return _e126;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_123_: bool;

    let _e117 = (*value_1);
    let _e118 = (*value_1);
    let _e120 = all((_e117 == _e118));
    phi_123_ = _e120;
    if _e120 {
        let _e121 = (*value_1);
        phi_123_ = all((abs(_e121) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e126 = phi_123_;
    return _e126;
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
    let _e128 = temporalOutcome_1;
    let _e129 = (_e128 != 1u);
    phi_162_ = _e129;
    if !(_e129) {
        let _e131 = temporalCurrentClip_1;
        param = _e131;
        let _e132 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_162_ = !(_e132);
    }
    let _e135 = phi_162_;
    phi_171_ = _e135;
    if !(_e135) {
        let _e137 = temporalPreviousClip_1;
        param_1 = _e137;
        let _e138 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_171_ = !(_e138);
    }
    let _e141 = phi_171_;
    phi_181_ = _e141;
    if !(_e141) {
        let _e144 = temporalCurrentClip_1[3u];
        phi_181_ = (_e144 <= 0.000001f);
    }
    let _e147 = phi_181_;
    phi_188_ = _e147;
    if !(_e147) {
        let _e150 = temporalPreviousClip_1[3u];
        phi_188_ = (_e150 <= 0.000001f);
    }
    let _e153 = phi_188_;
    if _e153 {
        return;
    }
    let _e154 = temporalCurrentClip_1;
    let _e157 = temporalCurrentClip_1[3u];
    currentNdc = (_e154.xy / vec2(_e157));
    let _e160 = temporalPreviousClip_1;
    let _e163 = temporalPreviousClip_1[3u];
    previousNdc = (_e160.xy / vec2(_e163));
    let _e166 = currentNdc;
    param_2 = _e166;
    let _e167 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e168 = !(_e167);
    phi_217_ = _e168;
    if !(_e168) {
        let _e170 = previousNdc;
        param_3 = _e170;
        let _e171 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_217_ = !(_e171);
    }
    let _e174 = phi_217_;
    if _e174 {
        return;
    }
    let _e175 = currentNdc;
    currentUv = ((_e175 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e178 = previousNdc;
    previousUv = ((_e178 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e181 = currentUv;
    let _e182 = previousUv;
    velocity = (_e181 - _e182);
    let _e184 = velocity;
    param_4 = _e184;
    let _e185 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e185) {
        return;
    }
    let _e187 = velocity;
    out_temporal_velocity = _e187;
    let _e188 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e188, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e119 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e119 + 0.5f));
    let _e124 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e126 = fogType;
    let _e129 = fogType;
    return (((_e124 > 0.5f) && (_e126 >= 1i)) && (_e129 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e119 = wired_advanced_fog_enabled_u0028_();
    if !(_e119) {
        return 0f;
    }
    let _e122 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e122, 0.000001f));
    let _e127 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e127 + 0.5f));
    let _e130 = fogType_1;
    if (_e130 == 1i) {
        let _e134 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e134 <= 0f) {
            return 0f;
        }
        let _e136 = viewDepth;
        let _e139 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e136 / _e139), 0f, 1f);
    }
    let _e144 = unnamed.advancedFogColorDensity[3u];
    let _e146 = viewDepth;
    opticalDepth = (max(_e144, 0f) * _e146);
    let _e148 = fogType_1;
    if (_e148 == 2i) {
        let _e150 = opticalDepth;
        return clamp((1f - exp(-(_e150))), 0f, 1f);
    }
    let _e155 = opticalDepth;
    let _e156 = opticalDepth;
    return clamp((1f - exp(-((_e155 * _e156)))), 0f, 1f);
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

    let _e129 = (*hist)[1u];
    let _e130 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e129 * _e130) - 1f))));
    let _e137 = (*hist)[0u];
    raw = clamp(_e137, 0f, 1f);
    let _e139 = raw;
    let _e140 = raw;
    let _e144 = confidence;
    v = mix(1f, (_e139 * (0.35f + (0.65f * _e140))), _e144);
    let _e146 = (*tint);
    c = clamp(_e146, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e148 = c;
    let _e151 = v;
    let _e153 = c;
    let _e157 = v;
    let _e159 = c;
    let _e163 = v;
    bounce = (((((((((_e148 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e151) - (_e153 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e157) + (_e159 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e163);
    let _e165 = (*baked);
    light = dot(_e165, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e167 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e167)));
    let _e171 = weight;
    let _e173 = v;
    let _e175 = v;
    gain = (1f - (((0.72f * _e171) * _e173) * (1f - _e175)));
    let _e179 = gain;
    let _e180 = bounce;
    let _e181 = v;
    let _e184 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e180, vec3(_e181), vec3<f32>(1f, 1f, 1f)), vec3(_e184)) * _e179);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e119 = (*shell);
    filtered = (1f + ((_e119 - 1f) * 0.35f));
    let _e123 = (*opaque);
    let _e124 = filtered;
    let _e126 = (*opaque);
    let _e127 = filtered;
    return select(_e127, _e126, (_e123 < _e124));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_497_: bool;

    let _e122 = (*receiver);
    let _e123 = (*bias);
    z = (_e122 - _e123);
    let _e125 = (*modelDepth);
    let _e126 = z;
    let _e127 = (_e125 >= _e126);
    phi_497_ = _e127;
    if !(_e127) {
        let _e129 = (*worldDepth);
        let _e130 = (*modelDepth);
        let _e132 = (*worldDepth);
        let _e133 = z;
        phi_497_ = ((_e129 > _e130) && (_e132 < _e133));
    }
    let _e137 = phi_497_;
    if _e137 {
        return 1f;
    }
    let _e138 = (*receiver);
    let _e139 = (*modelDepth);
    gap = ((_e138 - _e139) * 8192f);
    let _e142 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e142)));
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

    let _e152 = (*receiver_1);
    let _e153 = (*bias_1);
    z_1 = (_e152 - _e153);
    let _e155 = (*d00_);
    let _e156 = (*d10_);
    let _e158 = (*d01_);
    let _e159 = (*d11_);
    let _e162 = z_1;
    if (min(min(_e155, _e156), min(_e158, _e159)) >= _e162) {
        return 1f;
    }
    let _e164 = (*worldDepth_1);
    param_5 = _e164;
    let _e165 = (*d00_);
    param_6 = _e165;
    let _e166 = (*receiver_1);
    param_7 = _e166;
    let _e167 = (*bias_1);
    param_8 = _e167;
    let _e168 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e168;
    let _e169 = (*worldDepth_1);
    param_9 = _e169;
    let _e170 = (*d10_);
    param_10 = _e170;
    let _e171 = (*receiver_1);
    param_11 = _e171;
    let _e172 = (*bias_1);
    param_12 = _e172;
    let _e173 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e173;
    let _e174 = (*worldDepth_1);
    param_13 = _e174;
    let _e175 = (*d01_);
    param_14 = _e175;
    let _e176 = (*receiver_1);
    param_15 = _e176;
    let _e177 = (*bias_1);
    param_16 = _e177;
    let _e178 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e178;
    let _e179 = (*worldDepth_1);
    param_17 = _e179;
    let _e180 = (*d11_);
    param_18 = _e180;
    let _e181 = (*receiver_1);
    param_19 = _e181;
    let _e182 = (*bias_1);
    param_20 = _e182;
    let _e183 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e183;
    let _e184 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e184);
    let _e186 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e186);
    let _e188 = a;
    let _e189 = b;
    let _e190 = a;
    let _e192 = (*x);
    row0_ = (_e188 + ((_e189 - _e190) * _e192));
    let _e195 = c_1;
    let _e196 = d;
    let _e197 = c_1;
    let _e199 = (*x);
    row1_ = (_e195 + ((_e196 - _e197) * _e199));
    let _e202 = row0_;
    let _e203 = row1_;
    let _e204 = row0_;
    let _e206 = (*y);
    mean = (_e202 + ((_e203 - _e204) * _e206));
    let _e209 = a;
    let _e210 = a;
    let _e212 = b;
    let _e213 = b;
    let _e215 = a;
    let _e216 = a;
    let _e219 = (*x);
    sq0_ = ((_e209 * _e210) + (((_e212 * _e213) - (_e215 * _e216)) * _e219));
    let _e222 = c_1;
    let _e223 = c_1;
    let _e225 = d;
    let _e226 = d;
    let _e228 = c_1;
    let _e229 = c_1;
    let _e232 = (*x);
    sq1_ = ((_e222 * _e223) + (((_e225 * _e226) - (_e228 * _e229)) * _e232));
    let _e235 = sq0_;
    let _e236 = sq1_;
    let _e237 = sq0_;
    let _e239 = (*y);
    let _e242 = mean;
    let _e243 = mean;
    variance = ((_e235 + ((_e236 - _e237) * _e239)) - (_e242 * _e243));
    let _e246 = mean;
    let _e247 = variance;
    return (_e246 - (1.75f * _e247));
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

    let _e130 = (*q);
    let _e136 = textureLoad(shadowMap, vec2<i32>(_e130.x, _e130.y), i32(_e130.z), 0i);
    let _e137 = (*q);
    let _e138 = (_e137 + vec3<i32>(1i, 0i, 0i));
    let _e144 = textureLoad(shadowMap, vec2<i32>(_e138.x, _e138.y), i32(_e138.z), 0i);
    let _e145 = (*q);
    let _e146 = (_e145 + vec3<i32>(0i, 1i, 0i));
    let _e152 = textureLoad(shadowMap, vec2<i32>(_e146.x, _e146.y), i32(_e146.z), 0i);
    let _e153 = (*q);
    let _e154 = (_e153 + vec3<i32>(1i, 1i, 0i));
    let _e160 = textureLoad(shadowMap, vec2<i32>(_e154.x, _e154.y), i32(_e154.z), 0i);
    let _e161 = (*world);
    param_21 = _e161;
    param_22 = _e136.x;
    param_23 = _e144.x;
    param_24 = _e152.x;
    param_25 = _e160.x;
    let _e167 = (*f)[0u];
    param_26 = _e167;
    let _e169 = (*f)[1u];
    param_27 = _e169;
    let _e170 = (*z_2);
    param_28 = _e170;
    let _e171 = (*bias_2);
    param_29 = _e171;
    let _e172 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e172;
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
        let _e141 = c_2;
        if (_e141 < 3i) {
            let _e143 = c_2;
            let _e146 = unnamed.cascadeMVP[_e143];
            let _e147 = (*worldPos);
            p = (_e146 * vec4<f32>(_e147.x, _e147.y, _e147.z, 1f)).xyz;
            let _e155 = p[0u];
            let _e158 = p[1u];
            let _e161 = (max(abs(_e155), abs(_e158)) >= 0.99f);
            phi_749_ = _e161;
            if !(_e161) {
                let _e164 = p[2u];
                phi_749_ = (_e164 <= 0f);
            }
            let _e167 = phi_749_;
            phi_756_ = _e167;
            if !(_e167) {
                let _e170 = p[2u];
                phi_756_ = (_e170 >= 1f);
            }
            let _e173 = phi_756_;
            if _e173 {
                continue;
            }
            let _e174 = c_2;
            (*outCascade) = _e174;
            let _e175 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e175).y;
            let _e178 = p;
            let _e182 = edge;
            texel = ((_e178.xy + vec2(1f)) * (0.5f * f32(_e182)));
            let _e186 = texel;
            let _e187 = vec2<i32>(_e186);
            let _e188 = c_2;
            let _e191 = vec3<i32>(_e187.x, _e187.y, _e188);
            let _e197 = textureLoad(shadowMap, vec2<i32>(_e191.x, _e191.y), i32(_e191.z), 0i);
            world_1 = _e197.x;
            let _e199 = texel;
            let _e202 = vec2<i32>((_e199 - vec2(0.5f)));
            let _e203 = c_2;
            let _e207 = edge;
            q_1 = (vec3<i32>(_e202.x, _e202.y, _e203) + vec3<i32>(_e207, 0i, 0i));
            let _e210 = texel;
            f_1 = fract((_e210 - vec2(0.5f)));
            let _e214 = c_2;
            let _e215 = c_2;
            bias_3 = ((1.5f + (f32((_e214 * _e215)) * 2f)) / 8192f);
            let _e221 = q_1;
            param_30 = _e221;
            let _e222 = f_1;
            param_31 = _e222;
            let _e223 = world_1;
            param_32 = _e223;
            let _e225 = p[2u];
            param_33 = _e225;
            let _e226 = bias_3;
            param_34 = _e226;
            let _e227 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e227;
            let _e230 = unnamed.cascadeSplits[3u];
            if (_e230 <= 0f) {
                let _e232 = opaque_1;
                return _e232;
            }
            let _e233 = q_1;
            let _e234 = edge;
            param_35 = (_e233 + vec3<i32>(_e234, 0i, 0i));
            let _e237 = f_1;
            param_36 = _e237;
            let _e238 = world_1;
            param_37 = _e238;
            let _e240 = p[2u];
            param_38 = _e240;
            let _e241 = bias_3;
            param_39 = _e241;
            let _e242 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e242;
            let _e243 = opaque_1;
            param_40 = _e243;
            let _e244 = shell_1;
            param_41 = _e244;
            let _e245 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e245;
        } else {
            break;
        }
        continuing {
            let _e246 = c_2;
            c_2 = (_e246 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e122 = (*rgb);
    let _e123 = shadowData_1;
    param_42 = _e123.xyz;
    let _e126 = shadowData_1[3u];
    param_43 = _e126;
    let _e127 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e128 = param_44;
    ignoredCascade = _e128;
    return (_e122 * _e127);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e117 = (*staticLighting);
    return (_e117 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    param_45 = lightmap_slot;
    let _e122 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e122) {
        let _e124 = (*rgb_1);
        return _e124;
    }
    if override_type_3_ {
        let _e125 = (*rgb_1);
        param_46 = _e125;
        let _e126 = frag_tex_coord0_1;
        param_47 = _e126;
        let _e127 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e127;
    }
    if override_type_3_1 {
        let _e128 = (*rgb_1);
        param_48 = _e128;
        let _e129 = frag_tex_coord1_1;
        param_49 = _e129;
        let _e130 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e130;
    }
    let _e131 = (*rgb_1);
    return _e131;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e119 = (*rgb_2);
    let _e122 = unnamed.worldLightParams[0u];
    boosted = (_e119 * _e122);
    let _e125 = boosted[0u];
    let _e127 = boosted[1u];
    let _e129 = boosted[2u];
    peak = max(_e125, max(_e127, _e129));
    let _e132 = peak;
    if (_e132 > 1f) {
        let _e134 = peak;
        let _e135 = boosted;
        boosted = (_e135 / vec3(_e134));
    }
    let _e138 = boosted;
    return _e138;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e120 = (*c_3);
    (*c_3) = max(_e120, vec3<f32>(0f, 0f, 0f));
    let _e122 = (*c_3);
    cutoff = (_e122 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e124 = (*c_3);
    lo = (_e124 / vec3(12.92f));
    let _e127 = (*c_3);
    hi = pow(((_e127 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e132 = hi;
    let _e133 = lo;
    let _e134 = cutoff;
    return mix(_e132, _e133, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e134));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e122 = (*role);
    let _e124 = (*role);
    let _e129 = unnamed.packed_indices[(_e122 / 4u)][(_e124 % 4u)];
    let _e132 = (*role);
    let _e134 = (*role);
    let _e139 = unnamed.packed_indices[(_e132 / 4u)][(_e134 % 4u)];
    let _e144 = (*uv);
    let _e145 = textureSample(wired_bindless_images[(_e129 & 4095u)], wired_bindless_samplers[((_e139 >> bitcast<u32>(12i)) & 255u)], _e144);
    c_4 = _e145;
    let _e146 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e146))) == 0i) {
        let _e151 = c_4;
        param_50 = _e151.xyz;
        let _e153 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_4[0u] = _e153.x;
        c_4[1u] = _e153.y;
        c_4[2u] = _e153.z;
    }
    let _e160 = (*slot);
    if (lightmap_slot == (_e160 + 1i)) {
        let _e163 = c_4;
        param_51 = _e163.xyz;
        let _e165 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_4[0u] = _e165.x;
        c_4[1u] = _e165.y;
        c_4[2u] = _e165.z;
    }
    let _e172 = c_4;
    return _e172;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_52: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_53: u32;
    var param_54: vec2<f32>;
    var param_55: i32;
    var sampledColor1_: vec4<f32>;
    var param_56: u32;
    var param_57: vec2<f32>;
    var param_58: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var param_59: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_60: vec3<f32>;
    var param_61: vec3<f32>;
    var param_62: vec2<f32>;
    var param_63: f32;
    var fogAmount: f32;
    var param_64: f32;
    var param_65: vec4<f32>;
    var phi_1107_: bool;
    var phi_1181_: bool;

    let _e144 = frag_color0In_1;
    param_52 = _e144.xyz;
    let _e146 = sRGBToLinear_u0028_vf3_u003b((&param_52));
    let _e148 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e146.x, _e146.y, _e146.z, _e148);
    param_53 = 0u;
    let _e153 = frag_tex_coord0_1;
    param_54 = _e153;
    param_55 = 0i;
    let _e154 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor0_ = _e154;
    param_56 = 1u;
    let _e155 = frag_tex_coord1_1;
    param_57 = _e155;
    param_58 = 1i;
    let _e156 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor1_ = _e156;
    let _e157 = sampledColor0_;
    let _e158 = frag_color0_;
    color0_ = (_e157 * _e158);
    if override_type_3_2 {
        let _e160 = sampledColor1_;
        color1_ = _e160;
        let _e161 = color0_;
        let _e163 = color1_;
        let _e165 = (_e161.xyz + _e163.xyz);
        let _e167 = color0_[3u];
        let _e169 = color1_[3u];
        base = vec4<f32>(_e165.x, _e165.y, _e165.z, (_e167 * _e169));
    } else {
        if override_type_3_3 {
            let _e175 = sampledColor1_;
            let _e176 = frag_color0_;
            color1_1 = (_e175 * _e176);
            let _e178 = color0_;
            let _e180 = color1_1;
            let _e182 = (_e178.xyz + _e180.xyz);
            let _e184 = color0_[3u];
            let _e186 = color1_1[3u];
            base = vec4<f32>(_e182.x, _e182.y, _e182.z, (_e184 * _e186));
        } else {
            let _e192 = sampledColor1_;
            color1_2 = _e192;
            let _e193 = color0_;
            let _e195 = color1_2;
            let _e197 = (_e193.xyz * _e195.xyz);
            base[0u] = _e197.x;
            base[1u] = _e197.y;
            base[2u] = _e197.z;
            let _e205 = color0_[3u];
            let _e207 = color1_2[3u];
            base[3u] = (_e205 * _e207);
        }
    }
    let _e210 = base;
    param_59 = _e210.xyz;
    let _e212 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_59));
    base[0u] = _e212.x;
    base[1u] = _e212.y;
    base[2u] = _e212.z;
    phi_1107_ = override_type_3_4;
    if override_type_3_4 {
        let _e220 = unnamed.worldLightParams;
        phi_1107_ = any((_e220.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e225 = phi_1107_;
    if _e225 {
        let _e228 = unnamed.worldLightParams[1u];
        wetness = clamp(_e228, 0f, 1f);
        let _e232 = unnamed.worldLightParams[2u];
        frost = clamp(_e232, 0f, 1f);
        let _e234 = base;
        luminance = dot(_e234.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e237 = wetness;
        let _e239 = base;
        let _e241 = (_e239.xyz * mix(1f, 0.82f, _e237));
        base[0u] = _e241.x;
        base[1u] = _e241.y;
        base[2u] = _e241.z;
        let _e248 = base;
        let _e250 = luminance;
        let _e252 = luminance;
        let _e254 = luminance;
        let _e256 = frost;
        let _e259 = mix(_e248.xyz, vec3<f32>((_e250 * 0.88f), (_e252 * 0.94f), _e254), vec3((_e256 * 0.55f)));
        base[0u] = _e259.x;
        base[1u] = _e259.y;
        base[2u] = _e259.z;
    }
    let _e268 = unnamed.materialFactors[0u];
    if (_e268 >= 0f) {
        let _e271 = unnamed.materialBaseColor;
        let _e272 = base;
        base = (_e272 * _e271);
    }
    let _e277 = unnamed.packed_indices[2i][3u];
    let _e279 = ((_e277 != 0u) && override_type_3_5);
    phi_1181_ = _e279;
    if _e279 {
        let _e280 = textureDimensions(gtaoMap, 0i);
        phi_1181_ = (vec2<i32>(_e280).x > 8i);
    }
    let _e285 = phi_1181_;
    if _e285 {
        let _e286 = sampledColor0_;
        tint_1 = _e286.xyz;
        if override_type_3_6 {
            let _e288 = sampledColor1_;
            tint_1 = _e288.xyz;
        }
        let _e290 = sampledColor0_;
        baked_1 = _e290.xyz;
        if override_type_3_7 {
            let _e292 = sampledColor1_;
            baked_1 = _e292.xyz;
        }
        let _e294 = gl_FragCoord_1;
        let _e297 = textureLoad(gtaoMap, vec2<i32>(_e294.xy), 0i);
        let _e298 = tint_1;
        param_60 = _e298;
        let _e299 = baked_1;
        param_61 = _e299;
        param_62 = _e297.xy;
        let _e302 = gl_FragCoord_1[3u];
        param_63 = _e302;
        let _e303 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_60), (&param_61), (&param_62), (&param_63));
        let _e304 = base;
        let _e306 = (_e304.xyz * _e303);
        base[0u] = _e306.x;
        base[1u] = _e306.y;
        base[2u] = _e306.z;
    }
    let _e313 = color0_;
    let _e316 = unnamed.emissionRadiance;
    let _e319 = base;
    let _e321 = (_e319.xyz + (_e313.xyz * _e316.xyz));
    base[0u] = _e321.x;
    base[1u] = _e321.y;
    base[2u] = _e321.z;
    let _e328 = wired_advanced_fog_enabled_u0028_();
    if _e328 {
        let _e329 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e329;
        let _e330 = base;
        let _e333 = unnamed.advancedFogColorDensity;
        let _e335 = fogAmount;
        let _e337 = mix(_e330.xyz, _e333.xyz, vec3(_e335));
        base[0u] = _e337.x;
        base[1u] = _e337.y;
        base[2u] = _e337.z;
    }
    if override_type_3_8 {
        let _e345 = base[3u];
        if (_e345 == 0f) {
            discard;
        }
    } else {
        if override_type_3_9 {
            let _e347 = base;
            let _e349 = base;
            if (dot(_e347.xyz, _e349.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e353 = base;
    out_color = _e353;
    param_64 = 1f;
    let _e354 = base;
    param_65 = _e354;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_64), (&param_65));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
