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
override override_type_3_4: bool = (override_type_3_2 || override_type_3_3);
override override_type_3_5: bool = (tex_mode == 3i);
override override_type_3_6: bool = (tex_mode == 4i);
override override_type_3_7: bool = (tex_mode == 5i);
override override_type_3_8: bool = (tex_mode == 6i);
override override_type_3_9: bool = (tex_mode == 7i);
override override_type_3_10: bool = (lightmap_slot != 0i);
override override_type_3_11: bool = (lightmap_slot != 0i);
override override_type_3_12: bool = (lightmap_slot == 1i);
override override_type_3_13: bool = (lightmap_slot == 2i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_14: bool = (discard_mode == 1i);
override override_type_3_15: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_138_: bool;

    let _e128 = (*value);
    let _e129 = (*value);
    let _e131 = all((_e128 == _e129));
    phi_138_ = _e131;
    if _e131 {
        let _e132 = (*value);
        phi_138_ = all((abs(_e132) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e137 = phi_138_;
    return _e137;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_123_: bool;

    let _e128 = (*value_1);
    let _e129 = (*value_1);
    let _e131 = all((_e128 == _e129));
    phi_123_ = _e131;
    if _e131 {
        let _e132 = (*value_1);
        phi_123_ = all((abs(_e132) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e137 = phi_123_;
    return _e137;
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
    let _e139 = temporalOutcome_1;
    let _e140 = (_e139 != 1u);
    phi_162_ = _e140;
    if !(_e140) {
        let _e142 = temporalCurrentClip_1;
        param = _e142;
        let _e143 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_162_ = !(_e143);
    }
    let _e146 = phi_162_;
    phi_171_ = _e146;
    if !(_e146) {
        let _e148 = temporalPreviousClip_1;
        param_1 = _e148;
        let _e149 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_171_ = !(_e149);
    }
    let _e152 = phi_171_;
    phi_181_ = _e152;
    if !(_e152) {
        let _e155 = temporalCurrentClip_1[3u];
        phi_181_ = (_e155 <= 0.000001f);
    }
    let _e158 = phi_181_;
    phi_188_ = _e158;
    if !(_e158) {
        let _e161 = temporalPreviousClip_1[3u];
        phi_188_ = (_e161 <= 0.000001f);
    }
    let _e164 = phi_188_;
    if _e164 {
        return;
    }
    let _e165 = temporalCurrentClip_1;
    let _e168 = temporalCurrentClip_1[3u];
    currentNdc = (_e165.xy / vec2(_e168));
    let _e171 = temporalPreviousClip_1;
    let _e174 = temporalPreviousClip_1[3u];
    previousNdc = (_e171.xy / vec2(_e174));
    let _e177 = currentNdc;
    param_2 = _e177;
    let _e178 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e179 = !(_e178);
    phi_217_ = _e179;
    if !(_e179) {
        let _e181 = previousNdc;
        param_3 = _e181;
        let _e182 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_217_ = !(_e182);
    }
    let _e185 = phi_217_;
    if _e185 {
        return;
    }
    let _e186 = currentNdc;
    currentUv = ((_e186 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e189 = previousNdc;
    previousUv = ((_e189 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e192 = currentUv;
    let _e193 = previousUv;
    velocity = (_e192 - _e193);
    let _e195 = velocity;
    param_4 = _e195;
    let _e196 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e196) {
        return;
    }
    let _e198 = velocity;
    out_temporal_velocity = _e198;
    let _e199 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e199, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e130 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e130 + 0.5f));
    let _e135 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e137 = fogType;
    let _e140 = fogType;
    return (((_e135 > 0.5f) && (_e137 >= 1i)) && (_e140 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e130 = wired_advanced_fog_enabled_u0028_();
    if !(_e130) {
        return 0f;
    }
    let _e133 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e133, 0.000001f));
    let _e138 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e138 + 0.5f));
    let _e141 = fogType_1;
    if (_e141 == 1i) {
        let _e145 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e145 <= 0f) {
            return 0f;
        }
        let _e147 = viewDepth;
        let _e150 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e147 / _e150), 0f, 1f);
    }
    let _e155 = unnamed.advancedFogColorDensity[3u];
    let _e157 = viewDepth;
    opticalDepth = (max(_e155, 0f) * _e157);
    let _e159 = fogType_1;
    if (_e159 == 2i) {
        let _e161 = opticalDepth;
        return clamp((1f - exp(-(_e161))), 0f, 1f);
    }
    let _e166 = opticalDepth;
    let _e167 = opticalDepth;
    return clamp((1f - exp(-((_e166 * _e167)))), 0f, 1f);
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

    let _e140 = (*hist)[1u];
    let _e141 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e140 * _e141) - 1f))));
    let _e148 = (*hist)[0u];
    raw = clamp(_e148, 0f, 1f);
    let _e150 = raw;
    let _e151 = raw;
    let _e155 = confidence;
    v = mix(1f, (_e150 * (0.35f + (0.65f * _e151))), _e155);
    let _e157 = (*tint);
    c = clamp(_e157, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e159 = c;
    let _e162 = v;
    let _e164 = c;
    let _e168 = v;
    let _e170 = c;
    let _e174 = v;
    bounce = (((((((((_e159 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e162) - (_e164 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e168) + (_e170 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e174);
    let _e176 = (*baked);
    light = dot(_e176, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e178 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e178)));
    let _e182 = weight;
    let _e184 = v;
    let _e186 = v;
    gain = (1f - (((0.72f * _e182) * _e184) * (1f - _e186)));
    let _e190 = gain;
    let _e191 = bounce;
    let _e192 = v;
    let _e195 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e191, vec3(_e192), vec3<f32>(1f, 1f, 1f)), vec3(_e195)) * _e190);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e130 = (*shell);
    filtered = (1f + ((_e130 - 1f) * 0.35f));
    let _e134 = (*opaque);
    let _e135 = filtered;
    let _e137 = (*opaque);
    let _e138 = filtered;
    return select(_e138, _e137, (_e134 < _e135));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_497_: bool;

    let _e133 = (*receiver);
    let _e134 = (*bias);
    z = (_e133 - _e134);
    let _e136 = (*modelDepth);
    let _e137 = z;
    let _e138 = (_e136 >= _e137);
    phi_497_ = _e138;
    if !(_e138) {
        let _e140 = (*worldDepth);
        let _e141 = (*modelDepth);
        let _e143 = (*worldDepth);
        let _e144 = z;
        phi_497_ = ((_e140 > _e141) && (_e143 < _e144));
    }
    let _e148 = phi_497_;
    if _e148 {
        return 1f;
    }
    let _e149 = (*receiver);
    let _e150 = (*modelDepth);
    gap = ((_e149 - _e150) * 8192f);
    let _e153 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e153)));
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

    let _e163 = (*receiver_1);
    let _e164 = (*bias_1);
    z_1 = (_e163 - _e164);
    let _e166 = (*d00_);
    let _e167 = (*d10_);
    let _e169 = (*d01_);
    let _e170 = (*d11_);
    let _e173 = z_1;
    if (min(min(_e166, _e167), min(_e169, _e170)) >= _e173) {
        return 1f;
    }
    let _e175 = (*worldDepth_1);
    param_5 = _e175;
    let _e176 = (*d00_);
    param_6 = _e176;
    let _e177 = (*receiver_1);
    param_7 = _e177;
    let _e178 = (*bias_1);
    param_8 = _e178;
    let _e179 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e179;
    let _e180 = (*worldDepth_1);
    param_9 = _e180;
    let _e181 = (*d10_);
    param_10 = _e181;
    let _e182 = (*receiver_1);
    param_11 = _e182;
    let _e183 = (*bias_1);
    param_12 = _e183;
    let _e184 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e184;
    let _e185 = (*worldDepth_1);
    param_13 = _e185;
    let _e186 = (*d01_);
    param_14 = _e186;
    let _e187 = (*receiver_1);
    param_15 = _e187;
    let _e188 = (*bias_1);
    param_16 = _e188;
    let _e189 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e189;
    let _e190 = (*worldDepth_1);
    param_17 = _e190;
    let _e191 = (*d11_);
    param_18 = _e191;
    let _e192 = (*receiver_1);
    param_19 = _e192;
    let _e193 = (*bias_1);
    param_20 = _e193;
    let _e194 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e194;
    let _e195 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e195);
    let _e197 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e197);
    let _e199 = a;
    let _e200 = b;
    let _e201 = a;
    let _e203 = (*x);
    row0_ = (_e199 + ((_e200 - _e201) * _e203));
    let _e206 = c_1;
    let _e207 = d;
    let _e208 = c_1;
    let _e210 = (*x);
    row1_ = (_e206 + ((_e207 - _e208) * _e210));
    let _e213 = row0_;
    let _e214 = row1_;
    let _e215 = row0_;
    let _e217 = (*y);
    mean = (_e213 + ((_e214 - _e215) * _e217));
    let _e220 = a;
    let _e221 = a;
    let _e223 = b;
    let _e224 = b;
    let _e226 = a;
    let _e227 = a;
    let _e230 = (*x);
    sq0_ = ((_e220 * _e221) + (((_e223 * _e224) - (_e226 * _e227)) * _e230));
    let _e233 = c_1;
    let _e234 = c_1;
    let _e236 = d;
    let _e237 = d;
    let _e239 = c_1;
    let _e240 = c_1;
    let _e243 = (*x);
    sq1_ = ((_e233 * _e234) + (((_e236 * _e237) - (_e239 * _e240)) * _e243));
    let _e246 = sq0_;
    let _e247 = sq1_;
    let _e248 = sq0_;
    let _e250 = (*y);
    let _e253 = mean;
    let _e254 = mean;
    variance = ((_e246 + ((_e247 - _e248) * _e250)) - (_e253 * _e254));
    let _e257 = mean;
    let _e258 = variance;
    return (_e257 - (1.75f * _e258));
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

    let _e141 = (*q);
    let _e147 = textureLoad(shadowMap, vec2<i32>(_e141.x, _e141.y), i32(_e141.z), 0i);
    let _e148 = (*q);
    let _e149 = (_e148 + vec3<i32>(1i, 0i, 0i));
    let _e155 = textureLoad(shadowMap, vec2<i32>(_e149.x, _e149.y), i32(_e149.z), 0i);
    let _e156 = (*q);
    let _e157 = (_e156 + vec3<i32>(0i, 1i, 0i));
    let _e163 = textureLoad(shadowMap, vec2<i32>(_e157.x, _e157.y), i32(_e157.z), 0i);
    let _e164 = (*q);
    let _e165 = (_e164 + vec3<i32>(1i, 1i, 0i));
    let _e171 = textureLoad(shadowMap, vec2<i32>(_e165.x, _e165.y), i32(_e165.z), 0i);
    let _e172 = (*world);
    param_21 = _e172;
    param_22 = _e147.x;
    param_23 = _e155.x;
    param_24 = _e163.x;
    param_25 = _e171.x;
    let _e178 = (*f)[0u];
    param_26 = _e178;
    let _e180 = (*f)[1u];
    param_27 = _e180;
    let _e181 = (*z_2);
    param_28 = _e181;
    let _e182 = (*bias_2);
    param_29 = _e182;
    let _e183 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e183;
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
        let _e152 = c_2;
        if (_e152 < 3i) {
            let _e154 = c_2;
            let _e157 = unnamed.cascadeMVP[_e154];
            let _e158 = (*worldPos);
            p = (_e157 * vec4<f32>(_e158.x, _e158.y, _e158.z, 1f)).xyz;
            let _e166 = p[0u];
            let _e169 = p[1u];
            let _e172 = (max(abs(_e166), abs(_e169)) >= 0.99f);
            phi_749_ = _e172;
            if !(_e172) {
                let _e175 = p[2u];
                phi_749_ = (_e175 <= 0f);
            }
            let _e178 = phi_749_;
            phi_756_ = _e178;
            if !(_e178) {
                let _e181 = p[2u];
                phi_756_ = (_e181 >= 1f);
            }
            let _e184 = phi_756_;
            if _e184 {
                continue;
            }
            let _e185 = c_2;
            (*outCascade) = _e185;
            let _e186 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e186).y;
            let _e189 = p;
            let _e193 = edge;
            texel = ((_e189.xy + vec2(1f)) * (0.5f * f32(_e193)));
            let _e197 = texel;
            let _e198 = vec2<i32>(_e197);
            let _e199 = c_2;
            let _e202 = vec3<i32>(_e198.x, _e198.y, _e199);
            let _e208 = textureLoad(shadowMap, vec2<i32>(_e202.x, _e202.y), i32(_e202.z), 0i);
            world_1 = _e208.x;
            let _e210 = texel;
            let _e213 = vec2<i32>((_e210 - vec2(0.5f)));
            let _e214 = c_2;
            let _e218 = edge;
            q_1 = (vec3<i32>(_e213.x, _e213.y, _e214) + vec3<i32>(_e218, 0i, 0i));
            let _e221 = texel;
            f_1 = fract((_e221 - vec2(0.5f)));
            let _e225 = c_2;
            let _e226 = c_2;
            bias_3 = ((1.5f + (f32((_e225 * _e226)) * 2f)) / 8192f);
            let _e232 = q_1;
            param_30 = _e232;
            let _e233 = f_1;
            param_31 = _e233;
            let _e234 = world_1;
            param_32 = _e234;
            let _e236 = p[2u];
            param_33 = _e236;
            let _e237 = bias_3;
            param_34 = _e237;
            let _e238 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e238;
            let _e241 = unnamed.cascadeSplits[3u];
            if (_e241 <= 0f) {
                let _e243 = opaque_1;
                return _e243;
            }
            let _e244 = q_1;
            let _e245 = edge;
            param_35 = (_e244 + vec3<i32>(_e245, 0i, 0i));
            let _e248 = f_1;
            param_36 = _e248;
            let _e249 = world_1;
            param_37 = _e249;
            let _e251 = p[2u];
            param_38 = _e251;
            let _e252 = bias_3;
            param_39 = _e252;
            let _e253 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e253;
            let _e254 = opaque_1;
            param_40 = _e254;
            let _e255 = shell_1;
            param_41 = _e255;
            let _e256 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e256;
        } else {
            break;
        }
        continuing {
            let _e257 = c_2;
            c_2 = (_e257 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e133 = (*rgb);
    let _e134 = shadowData_1;
    param_42 = _e134.xyz;
    let _e137 = shadowData_1[3u];
    param_43 = _e137;
    let _e138 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e139 = param_44;
    ignoredCascade = _e139;
    return (_e133 * _e138);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e128 = (*staticLighting);
    return (_e128 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    param_45 = lightmap_slot;
    let _e133 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e133) {
        let _e135 = (*rgb_1);
        return _e135;
    }
    if override_type_3_ {
        let _e136 = (*rgb_1);
        param_46 = _e136;
        let _e137 = frag_tex_coord0_1;
        param_47 = _e137;
        let _e138 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e138;
    }
    if override_type_3_1 {
        let _e139 = (*rgb_1);
        param_48 = _e139;
        let _e140 = frag_tex_coord1_1;
        param_49 = _e140;
        let _e141 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e141;
    }
    let _e142 = (*rgb_1);
    return _e142;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e130 = (*rgb_2);
    let _e133 = unnamed.worldLightParams[0u];
    boosted = (_e130 * _e133);
    let _e136 = boosted[0u];
    let _e138 = boosted[1u];
    let _e140 = boosted[2u];
    peak = max(_e136, max(_e138, _e140));
    let _e143 = peak;
    if (_e143 > 1f) {
        let _e145 = peak;
        let _e146 = boosted;
        boosted = (_e146 / vec3(_e145));
    }
    let _e149 = boosted;
    return _e149;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e131 = (*c_3);
    (*c_3) = max(_e131, vec3<f32>(0f, 0f, 0f));
    let _e133 = (*c_3);
    cutoff = (_e133 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e135 = (*c_3);
    lo = (_e135 / vec3(12.92f));
    let _e138 = (*c_3);
    hi = pow(((_e138 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e143 = hi;
    let _e144 = lo;
    let _e145 = cutoff;
    return mix(_e143, _e144, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e145));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e133 = (*role);
    let _e135 = (*role);
    let _e140 = unnamed.packed_indices[(_e133 / 4u)][(_e135 % 4u)];
    let _e143 = (*role);
    let _e145 = (*role);
    let _e150 = unnamed.packed_indices[(_e143 / 4u)][(_e145 % 4u)];
    let _e155 = (*uv);
    let _e156 = textureSample(wired_bindless_images[(_e140 & 4095u)], wired_bindless_samplers[((_e150 >> bitcast<u32>(12i)) & 255u)], _e155);
    c_4 = _e156;
    let _e157 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e157))) == 0i) {
        let _e162 = c_4;
        param_50 = _e162.xyz;
        let _e164 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_4[0u] = _e164.x;
        c_4[1u] = _e164.y;
        c_4[2u] = _e164.z;
    }
    let _e171 = (*slot);
    if (lightmap_slot == (_e171 + 1i)) {
        let _e174 = c_4;
        param_51 = _e174.xyz;
        let _e176 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_4[0u] = _e176.x;
        c_4[1u] = _e176.y;
        c_4[2u] = _e176.z;
    }
    let _e183 = c_4;
    return _e183;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_52: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_53: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_54: u32;
    var param_55: vec2<f32>;
    var param_56: i32;
    var sampledColor1_: vec4<f32>;
    var param_57: u32;
    var param_58: vec2<f32>;
    var param_59: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_60: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_61: vec3<f32>;
    var param_62: vec3<f32>;
    var param_63: vec2<f32>;
    var param_64: f32;
    var fogAmount: f32;
    var param_65: f32;
    var param_66: vec4<f32>;
    var phi_1212_: bool;
    var phi_1286_: bool;

    let _e161 = frag_color0In_1;
    param_52 = _e161.xyz;
    let _e163 = sRGBToLinear_u0028_vf3_u003b((&param_52));
    let _e165 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e163.x, _e163.y, _e163.z, _e165);
    let _e170 = frag_color1In_1;
    param_53 = _e170.xyz;
    let _e172 = sRGBToLinear_u0028_vf3_u003b((&param_53));
    let _e174 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e172.x, _e172.y, _e172.z, _e174);
    param_54 = 0u;
    let _e179 = frag_tex_coord0_1;
    param_55 = _e179;
    param_56 = 0i;
    let _e180 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_54), (&param_55), (&param_56));
    sampledColor0_ = _e180;
    param_57 = 1u;
    let _e181 = frag_tex_coord1_1;
    param_58 = _e181;
    param_59 = 1i;
    let _e182 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_57), (&param_58), (&param_59));
    sampledColor1_ = _e182;
    let _e183 = sampledColor0_;
    let _e184 = frag_color0_;
    color0_ = (_e183 * _e184);
    if override_type_3_4 {
        let _e186 = sampledColor1_;
        let _e187 = frag_color1_;
        color1_ = (_e186 * _e187);
        let _e189 = color0_;
        let _e191 = color1_;
        let _e193 = (_e189.xyz + _e191.xyz);
        let _e195 = color0_[3u];
        let _e197 = color1_[3u];
        base = vec4<f32>(_e193.x, _e193.y, _e193.z, (_e195 * _e197));
    } else {
        if override_type_3_5 {
            let _e203 = sampledColor1_;
            let _e204 = frag_color1_;
            color1_1 = (_e203 * _e204);
            let _e207 = color0_[3u];
            let _e208 = color0_;
            color0_ = (_e208 * _e207);
            let _e211 = color1_1[3u];
            let _e212 = color1_1;
            color1_1 = (_e212 * _e211);
            let _e214 = color0_;
            let _e216 = color1_1;
            let _e218 = (_e214.xyz + _e216.xyz);
            let _e220 = color0_[3u];
            let _e222 = color1_1[3u];
            base = vec4<f32>(_e218.x, _e218.y, _e218.z, (_e220 * _e222));
        } else {
            if override_type_3_6 {
                let _e228 = sampledColor1_;
                let _e229 = frag_color1_;
                color1_2 = (_e228 * _e229);
                let _e232 = color0_[3u];
                let _e234 = color0_;
                color0_ = (_e234 * (1f - _e232));
                let _e237 = color1_2[3u];
                let _e239 = color1_2;
                color1_2 = (_e239 * (1f - _e237));
                let _e241 = color0_;
                let _e243 = color1_2;
                let _e245 = (_e241.xyz + _e243.xyz);
                let _e247 = color0_[3u];
                let _e249 = color1_2[3u];
                base = vec4<f32>(_e245.x, _e245.y, _e245.z, (_e247 * _e249));
            } else {
                if override_type_3_7 {
                    let _e255 = sampledColor1_;
                    let _e256 = frag_color1_;
                    color1_3 = (_e255 * _e256);
                    let _e258 = color0_;
                    let _e259 = color1_3;
                    let _e261 = color1_3[3u];
                    base = mix(_e258, _e259, vec4(_e261));
                } else {
                    if override_type_3_8 {
                        let _e264 = sampledColor1_;
                        let _e265 = frag_color1_;
                        color1_4 = (_e264 * _e265);
                        let _e267 = color1_4;
                        let _e268 = color0_;
                        let _e270 = color1_4[3u];
                        base = mix(_e267, _e268, vec4(_e270));
                    } else {
                        if override_type_3_9 {
                            let _e273 = sampledColor1_;
                            let _e274 = frag_color1_;
                            color1_5 = (_e273 * _e274);
                            let _e276 = color1_5;
                            let _e278 = color1_5[3u];
                            let _e281 = color0_;
                            base = ((_e276 + vec4(_e278)) * _e281);
                        } else {
                            let _e283 = sampledColor1_;
                            let _e284 = frag_color1_;
                            color1_6 = (_e283 * _e284);
                            let _e286 = color0_;
                            let _e288 = color1_6;
                            let _e290 = (_e286.xyz * _e288.xyz);
                            base[0u] = _e290.x;
                            base[1u] = _e290.y;
                            base[2u] = _e290.z;
                            let _e298 = color0_[3u];
                            let _e300 = color1_6[3u];
                            base[3u] = (_e298 * _e300);
                        }
                    }
                }
            }
        }
    }
    let _e303 = base;
    param_60 = _e303.xyz;
    let _e305 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_60));
    base[0u] = _e305.x;
    base[1u] = _e305.y;
    base[2u] = _e305.z;
    phi_1212_ = override_type_3_10;
    if override_type_3_10 {
        let _e313 = unnamed.worldLightParams;
        phi_1212_ = any((_e313.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e318 = phi_1212_;
    if _e318 {
        let _e321 = unnamed.worldLightParams[1u];
        wetness = clamp(_e321, 0f, 1f);
        let _e325 = unnamed.worldLightParams[2u];
        frost = clamp(_e325, 0f, 1f);
        let _e327 = base;
        luminance = dot(_e327.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e330 = wetness;
        let _e332 = base;
        let _e334 = (_e332.xyz * mix(1f, 0.82f, _e330));
        base[0u] = _e334.x;
        base[1u] = _e334.y;
        base[2u] = _e334.z;
        let _e341 = base;
        let _e343 = luminance;
        let _e345 = luminance;
        let _e347 = luminance;
        let _e349 = frost;
        let _e352 = mix(_e341.xyz, vec3<f32>((_e343 * 0.88f), (_e345 * 0.94f), _e347), vec3((_e349 * 0.55f)));
        base[0u] = _e352.x;
        base[1u] = _e352.y;
        base[2u] = _e352.z;
    }
    let _e361 = unnamed.materialFactors[0u];
    if (_e361 >= 0f) {
        let _e364 = unnamed.materialBaseColor;
        let _e365 = base;
        base = (_e365 * _e364);
    }
    let _e370 = unnamed.packed_indices[2i][3u];
    let _e372 = ((_e370 != 0u) && override_type_3_11);
    phi_1286_ = _e372;
    if _e372 {
        let _e373 = textureDimensions(gtaoMap, 0i);
        phi_1286_ = (vec2<i32>(_e373).x > 8i);
    }
    let _e378 = phi_1286_;
    if _e378 {
        let _e379 = sampledColor0_;
        tint_1 = _e379.xyz;
        if override_type_3_12 {
            let _e381 = sampledColor1_;
            tint_1 = _e381.xyz;
        }
        let _e383 = sampledColor0_;
        baked_1 = _e383.xyz;
        if override_type_3_13 {
            let _e385 = sampledColor1_;
            baked_1 = _e385.xyz;
        }
        let _e387 = gl_FragCoord_1;
        let _e390 = textureLoad(gtaoMap, vec2<i32>(_e387.xy), 0i);
        let _e391 = tint_1;
        param_61 = _e391;
        let _e392 = baked_1;
        param_62 = _e392;
        param_63 = _e390.xy;
        let _e395 = gl_FragCoord_1[3u];
        param_64 = _e395;
        let _e396 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_61), (&param_62), (&param_63), (&param_64));
        let _e397 = base;
        let _e399 = (_e397.xyz * _e396);
        base[0u] = _e399.x;
        base[1u] = _e399.y;
        base[2u] = _e399.z;
    }
    let _e406 = color0_;
    let _e409 = unnamed.emissionRadiance;
    let _e412 = base;
    let _e414 = (_e412.xyz + (_e406.xyz * _e409.xyz));
    base[0u] = _e414.x;
    base[1u] = _e414.y;
    base[2u] = _e414.z;
    let _e421 = wired_advanced_fog_enabled_u0028_();
    if _e421 {
        let _e422 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e422;
        let _e423 = base;
        let _e426 = unnamed.advancedFogColorDensity;
        let _e428 = fogAmount;
        let _e430 = mix(_e423.xyz, _e426.xyz, vec3(_e428));
        base[0u] = _e430.x;
        base[1u] = _e430.y;
        base[2u] = _e430.z;
    }
    if override_type_3_14 {
        let _e438 = base[3u];
        if (_e438 == 0f) {
            discard;
        }
    } else {
        if override_type_3_15 {
            let _e440 = base;
            let _e442 = base;
            if (dot(_e440.xyz, _e442.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e446 = base;
    out_color = _e446;
    param_65 = 1f;
    let _e447 = base;
    param_66 = _e447;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_65), (&param_66));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
