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
override override_type_3_5: bool = (override_type_3_3 || override_type_3_4);
override override_type_3_6: bool = (tex_mode == 3i);
override override_type_3_7: bool = (tex_mode == 4i);
override override_type_3_8: bool = (tex_mode == 5i);
override override_type_3_9: bool = (tex_mode == 6i);
override override_type_3_10: bool = (tex_mode == 7i);
override override_type_3_11: bool = (lightmap_slot != 0i);
override override_type_3_12: bool = (lightmap_slot != 0i);
override override_type_3_13: bool = (lightmap_slot == 1i);
override override_type_3_14: bool = (lightmap_slot == 2i);
override override_type_3_15: bool = (lightmap_slot == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_16: bool = (discard_mode == 1i);
override override_type_3_17: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_138_: bool;

    let _e132 = (*value);
    let _e133 = (*value);
    let _e135 = all((_e132 == _e133));
    phi_138_ = _e135;
    if _e135 {
        let _e136 = (*value);
        phi_138_ = all((abs(_e136) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e141 = phi_138_;
    return _e141;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_123_: bool;

    let _e132 = (*value_1);
    let _e133 = (*value_1);
    let _e135 = all((_e132 == _e133));
    phi_123_ = _e135;
    if _e135 {
        let _e136 = (*value_1);
        phi_123_ = all((abs(_e136) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e141 = phi_123_;
    return _e141;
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
    let _e143 = temporalOutcome_1;
    let _e144 = (_e143 != 1u);
    phi_162_ = _e144;
    if !(_e144) {
        let _e146 = temporalCurrentClip_1;
        param = _e146;
        let _e147 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_162_ = !(_e147);
    }
    let _e150 = phi_162_;
    phi_171_ = _e150;
    if !(_e150) {
        let _e152 = temporalPreviousClip_1;
        param_1 = _e152;
        let _e153 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_171_ = !(_e153);
    }
    let _e156 = phi_171_;
    phi_181_ = _e156;
    if !(_e156) {
        let _e159 = temporalCurrentClip_1[3u];
        phi_181_ = (_e159 <= 0.000001f);
    }
    let _e162 = phi_181_;
    phi_188_ = _e162;
    if !(_e162) {
        let _e165 = temporalPreviousClip_1[3u];
        phi_188_ = (_e165 <= 0.000001f);
    }
    let _e168 = phi_188_;
    if _e168 {
        return;
    }
    let _e169 = temporalCurrentClip_1;
    let _e172 = temporalCurrentClip_1[3u];
    currentNdc = (_e169.xy / vec2(_e172));
    let _e175 = temporalPreviousClip_1;
    let _e178 = temporalPreviousClip_1[3u];
    previousNdc = (_e175.xy / vec2(_e178));
    let _e181 = currentNdc;
    param_2 = _e181;
    let _e182 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e183 = !(_e182);
    phi_217_ = _e183;
    if !(_e183) {
        let _e185 = previousNdc;
        param_3 = _e185;
        let _e186 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_217_ = !(_e186);
    }
    let _e189 = phi_217_;
    if _e189 {
        return;
    }
    let _e190 = currentNdc;
    currentUv = ((_e190 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e193 = previousNdc;
    previousUv = ((_e193 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e196 = currentUv;
    let _e197 = previousUv;
    velocity = (_e196 - _e197);
    let _e199 = velocity;
    param_4 = _e199;
    let _e200 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e200) {
        return;
    }
    let _e202 = velocity;
    out_temporal_velocity = _e202;
    let _e203 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e203, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e134 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e134 + 0.5f));
    let _e139 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e141 = fogType;
    let _e144 = fogType;
    return (((_e139 > 0.5f) && (_e141 >= 1i)) && (_e144 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e134 = wired_advanced_fog_enabled_u0028_();
    if !(_e134) {
        return 0f;
    }
    let _e137 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e137, 0.000001f));
    let _e142 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e142 + 0.5f));
    let _e145 = fogType_1;
    if (_e145 == 1i) {
        let _e149 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e149 <= 0f) {
            return 0f;
        }
        let _e151 = viewDepth;
        let _e154 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e151 / _e154), 0f, 1f);
    }
    let _e159 = unnamed.advancedFogColorDensity[3u];
    let _e161 = viewDepth;
    opticalDepth = (max(_e159, 0f) * _e161);
    let _e163 = fogType_1;
    if (_e163 == 2i) {
        let _e165 = opticalDepth;
        return clamp((1f - exp(-(_e165))), 0f, 1f);
    }
    let _e170 = opticalDepth;
    let _e171 = opticalDepth;
    return clamp((1f - exp(-((_e170 * _e171)))), 0f, 1f);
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

    let _e144 = (*hist)[1u];
    let _e145 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e144 * _e145) - 1f))));
    let _e152 = (*hist)[0u];
    raw = clamp(_e152, 0f, 1f);
    let _e154 = raw;
    let _e155 = raw;
    let _e159 = confidence;
    v = mix(1f, (_e154 * (0.35f + (0.65f * _e155))), _e159);
    let _e161 = (*tint);
    c = clamp(_e161, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e163 = c;
    let _e166 = v;
    let _e168 = c;
    let _e172 = v;
    let _e174 = c;
    let _e178 = v;
    bounce = (((((((((_e163 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e166) - (_e168 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e172) + (_e174 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e178);
    let _e180 = (*baked);
    light = dot(_e180, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e182 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e182)));
    let _e186 = weight;
    let _e188 = v;
    let _e190 = v;
    gain = (1f - (((0.72f * _e186) * _e188) * (1f - _e190)));
    let _e194 = gain;
    let _e195 = bounce;
    let _e196 = v;
    let _e199 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e195, vec3(_e196), vec3<f32>(1f, 1f, 1f)), vec3(_e199)) * _e194);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e134 = (*shell);
    filtered = (1f + ((_e134 - 1f) * 0.35f));
    let _e138 = (*opaque);
    let _e139 = filtered;
    let _e141 = (*opaque);
    let _e142 = filtered;
    return select(_e142, _e141, (_e138 < _e139));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_497_: bool;

    let _e137 = (*receiver);
    let _e138 = (*bias);
    z = (_e137 - _e138);
    let _e140 = (*modelDepth);
    let _e141 = z;
    let _e142 = (_e140 >= _e141);
    phi_497_ = _e142;
    if !(_e142) {
        let _e144 = (*worldDepth);
        let _e145 = (*modelDepth);
        let _e147 = (*worldDepth);
        let _e148 = z;
        phi_497_ = ((_e144 > _e145) && (_e147 < _e148));
    }
    let _e152 = phi_497_;
    if _e152 {
        return 1f;
    }
    let _e153 = (*receiver);
    let _e154 = (*modelDepth);
    gap = ((_e153 - _e154) * 8192f);
    let _e157 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e157)));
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

    let _e167 = (*receiver_1);
    let _e168 = (*bias_1);
    z_1 = (_e167 - _e168);
    let _e170 = (*d00_);
    let _e171 = (*d10_);
    let _e173 = (*d01_);
    let _e174 = (*d11_);
    let _e177 = z_1;
    if (min(min(_e170, _e171), min(_e173, _e174)) >= _e177) {
        return 1f;
    }
    let _e179 = (*worldDepth_1);
    param_5 = _e179;
    let _e180 = (*d00_);
    param_6 = _e180;
    let _e181 = (*receiver_1);
    param_7 = _e181;
    let _e182 = (*bias_1);
    param_8 = _e182;
    let _e183 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e183;
    let _e184 = (*worldDepth_1);
    param_9 = _e184;
    let _e185 = (*d10_);
    param_10 = _e185;
    let _e186 = (*receiver_1);
    param_11 = _e186;
    let _e187 = (*bias_1);
    param_12 = _e187;
    let _e188 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e188;
    let _e189 = (*worldDepth_1);
    param_13 = _e189;
    let _e190 = (*d01_);
    param_14 = _e190;
    let _e191 = (*receiver_1);
    param_15 = _e191;
    let _e192 = (*bias_1);
    param_16 = _e192;
    let _e193 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e193;
    let _e194 = (*worldDepth_1);
    param_17 = _e194;
    let _e195 = (*d11_);
    param_18 = _e195;
    let _e196 = (*receiver_1);
    param_19 = _e196;
    let _e197 = (*bias_1);
    param_20 = _e197;
    let _e198 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e198;
    let _e199 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e199);
    let _e201 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e201);
    let _e203 = a;
    let _e204 = b;
    let _e205 = a;
    let _e207 = (*x);
    row0_ = (_e203 + ((_e204 - _e205) * _e207));
    let _e210 = c_1;
    let _e211 = d;
    let _e212 = c_1;
    let _e214 = (*x);
    row1_ = (_e210 + ((_e211 - _e212) * _e214));
    let _e217 = row0_;
    let _e218 = row1_;
    let _e219 = row0_;
    let _e221 = (*y);
    mean = (_e217 + ((_e218 - _e219) * _e221));
    let _e224 = a;
    let _e225 = a;
    let _e227 = b;
    let _e228 = b;
    let _e230 = a;
    let _e231 = a;
    let _e234 = (*x);
    sq0_ = ((_e224 * _e225) + (((_e227 * _e228) - (_e230 * _e231)) * _e234));
    let _e237 = c_1;
    let _e238 = c_1;
    let _e240 = d;
    let _e241 = d;
    let _e243 = c_1;
    let _e244 = c_1;
    let _e247 = (*x);
    sq1_ = ((_e237 * _e238) + (((_e240 * _e241) - (_e243 * _e244)) * _e247));
    let _e250 = sq0_;
    let _e251 = sq1_;
    let _e252 = sq0_;
    let _e254 = (*y);
    let _e257 = mean;
    let _e258 = mean;
    variance = ((_e250 + ((_e251 - _e252) * _e254)) - (_e257 * _e258));
    let _e261 = mean;
    let _e262 = variance;
    return (_e261 - (1.75f * _e262));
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

    let _e145 = (*q);
    let _e151 = textureLoad(shadowMap, vec2<i32>(_e145.x, _e145.y), i32(_e145.z), 0i);
    let _e152 = (*q);
    let _e153 = (_e152 + vec3<i32>(1i, 0i, 0i));
    let _e159 = textureLoad(shadowMap, vec2<i32>(_e153.x, _e153.y), i32(_e153.z), 0i);
    let _e160 = (*q);
    let _e161 = (_e160 + vec3<i32>(0i, 1i, 0i));
    let _e167 = textureLoad(shadowMap, vec2<i32>(_e161.x, _e161.y), i32(_e161.z), 0i);
    let _e168 = (*q);
    let _e169 = (_e168 + vec3<i32>(1i, 1i, 0i));
    let _e175 = textureLoad(shadowMap, vec2<i32>(_e169.x, _e169.y), i32(_e169.z), 0i);
    let _e176 = (*world);
    param_21 = _e176;
    param_22 = _e151.x;
    param_23 = _e159.x;
    param_24 = _e167.x;
    param_25 = _e175.x;
    let _e182 = (*f)[0u];
    param_26 = _e182;
    let _e184 = (*f)[1u];
    param_27 = _e184;
    let _e185 = (*z_2);
    param_28 = _e185;
    let _e186 = (*bias_2);
    param_29 = _e186;
    let _e187 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e187;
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
        let _e156 = c_2;
        if (_e156 < 3i) {
            let _e158 = c_2;
            let _e161 = unnamed.cascadeMVP[_e158];
            let _e162 = (*worldPos);
            p = (_e161 * vec4<f32>(_e162.x, _e162.y, _e162.z, 1f)).xyz;
            let _e170 = p[0u];
            let _e173 = p[1u];
            let _e176 = (max(abs(_e170), abs(_e173)) >= 0.99f);
            phi_749_ = _e176;
            if !(_e176) {
                let _e179 = p[2u];
                phi_749_ = (_e179 <= 0f);
            }
            let _e182 = phi_749_;
            phi_756_ = _e182;
            if !(_e182) {
                let _e185 = p[2u];
                phi_756_ = (_e185 >= 1f);
            }
            let _e188 = phi_756_;
            if _e188 {
                continue;
            }
            let _e189 = c_2;
            (*outCascade) = _e189;
            let _e190 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e190).y;
            let _e193 = p;
            let _e197 = edge;
            texel = ((_e193.xy + vec2(1f)) * (0.5f * f32(_e197)));
            let _e201 = texel;
            let _e202 = vec2<i32>(_e201);
            let _e203 = c_2;
            let _e206 = vec3<i32>(_e202.x, _e202.y, _e203);
            let _e212 = textureLoad(shadowMap, vec2<i32>(_e206.x, _e206.y), i32(_e206.z), 0i);
            world_1 = _e212.x;
            let _e214 = texel;
            let _e217 = vec2<i32>((_e214 - vec2(0.5f)));
            let _e218 = c_2;
            let _e222 = edge;
            q_1 = (vec3<i32>(_e217.x, _e217.y, _e218) + vec3<i32>(_e222, 0i, 0i));
            let _e225 = texel;
            f_1 = fract((_e225 - vec2(0.5f)));
            let _e229 = c_2;
            let _e230 = c_2;
            bias_3 = ((1.5f + (f32((_e229 * _e230)) * 2f)) / 8192f);
            let _e236 = q_1;
            param_30 = _e236;
            let _e237 = f_1;
            param_31 = _e237;
            let _e238 = world_1;
            param_32 = _e238;
            let _e240 = p[2u];
            param_33 = _e240;
            let _e241 = bias_3;
            param_34 = _e241;
            let _e242 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e242;
            let _e245 = unnamed.cascadeSplits[3u];
            if (_e245 <= 0f) {
                let _e247 = opaque_1;
                return _e247;
            }
            let _e248 = q_1;
            let _e249 = edge;
            param_35 = (_e248 + vec3<i32>(_e249, 0i, 0i));
            let _e252 = f_1;
            param_36 = _e252;
            let _e253 = world_1;
            param_37 = _e253;
            let _e255 = p[2u];
            param_38 = _e255;
            let _e256 = bias_3;
            param_39 = _e256;
            let _e257 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e257;
            let _e258 = opaque_1;
            param_40 = _e258;
            let _e259 = shell_1;
            param_41 = _e259;
            let _e260 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e260;
        } else {
            break;
        }
        continuing {
            let _e261 = c_2;
            c_2 = (_e261 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e137 = (*rgb);
    let _e138 = shadowData_1;
    param_42 = _e138.xyz;
    let _e141 = shadowData_1[3u];
    param_43 = _e141;
    let _e142 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e143 = param_44;
    ignoredCascade = _e143;
    return (_e137 * _e142);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e132 = (*staticLighting);
    return (_e132 > 0i);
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
    let _e139 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e139) {
        let _e141 = (*rgb_1);
        return _e141;
    }
    if override_type_3_ {
        let _e142 = (*rgb_1);
        param_46 = _e142;
        let _e143 = frag_tex_coord0_1;
        param_47 = _e143;
        let _e144 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e144;
    }
    if override_type_3_1 {
        let _e145 = (*rgb_1);
        param_48 = _e145;
        let _e146 = frag_tex_coord1_1;
        param_49 = _e146;
        let _e147 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e147;
    }
    if override_type_3_2 {
        let _e148 = (*rgb_1);
        param_50 = _e148;
        let _e149 = frag_tex_coord2_1;
        param_51 = _e149;
        let _e150 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_50), (&param_51));
        return _e150;
    }
    let _e151 = (*rgb_1);
    return _e151;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e134 = (*rgb_2);
    let _e137 = unnamed.worldLightParams[0u];
    boosted = (_e134 * _e137);
    let _e140 = boosted[0u];
    let _e142 = boosted[1u];
    let _e144 = boosted[2u];
    peak = max(_e140, max(_e142, _e144));
    let _e147 = peak;
    if (_e147 > 1f) {
        let _e149 = peak;
        let _e150 = boosted;
        boosted = (_e150 / vec3(_e149));
    }
    let _e153 = boosted;
    return _e153;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e135 = (*c_3);
    (*c_3) = max(_e135, vec3<f32>(0f, 0f, 0f));
    let _e137 = (*c_3);
    cutoff = (_e137 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e139 = (*c_3);
    lo = (_e139 / vec3(12.92f));
    let _e142 = (*c_3);
    hi = pow(((_e142 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e147 = hi;
    let _e148 = lo;
    let _e149 = cutoff;
    return mix(_e147, _e148, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e149));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;

    let _e137 = (*role);
    let _e139 = (*role);
    let _e144 = unnamed.packed_indices[(_e137 / 4u)][(_e139 % 4u)];
    let _e147 = (*role);
    let _e149 = (*role);
    let _e154 = unnamed.packed_indices[(_e147 / 4u)][(_e149 % 4u)];
    let _e159 = (*uv);
    let _e160 = textureSample(wired_bindless_images[(_e144 & 4095u)], wired_bindless_samplers[((_e154 >> bitcast<u32>(12i)) & 255u)], _e159);
    c_4 = _e160;
    let _e161 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e161))) == 0i) {
        let _e166 = c_4;
        param_52 = _e166.xyz;
        let _e168 = sRGBToLinear_u0028_vf3_u003b((&param_52));
        c_4[0u] = _e168.x;
        c_4[1u] = _e168.y;
        c_4[2u] = _e168.z;
    }
    let _e175 = (*slot);
    if (lightmap_slot == (_e175 + 1i)) {
        let _e178 = c_4;
        param_53 = _e178.xyz;
        let _e180 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_53));
        c_4[0u] = _e180.x;
        c_4[1u] = _e180.y;
        c_4[2u] = _e180.z;
    }
    let _e187 = c_4;
    return _e187;
}

fn main_1() {
    var frag_color0_: vec4<f32>;
    var param_54: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_55: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_56: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_57: u32;
    var param_58: vec2<f32>;
    var param_59: i32;
    var sampledColor1_: vec4<f32>;
    var param_60: u32;
    var param_61: vec2<f32>;
    var param_62: i32;
    var sampledColor2_: vec4<f32>;
    var param_63: u32;
    var param_64: vec2<f32>;
    var param_65: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var color2_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color2_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color2_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color2_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color2_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color2_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var color2_6: vec4<f32>;
    var param_66: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_67: vec3<f32>;
    var param_68: vec3<f32>;
    var param_69: vec2<f32>;
    var param_70: f32;
    var fogAmount: f32;
    var param_71: f32;
    var param_72: vec4<f32>;
    var phi_1317_: bool;
    var phi_1391_: bool;

    let _e178 = frag_color0In_1;
    param_54 = _e178.xyz;
    let _e180 = sRGBToLinear_u0028_vf3_u003b((&param_54));
    let _e182 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e180.x, _e180.y, _e180.z, _e182);
    let _e187 = frag_color1In_1;
    param_55 = _e187.xyz;
    let _e189 = sRGBToLinear_u0028_vf3_u003b((&param_55));
    let _e191 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e189.x, _e189.y, _e189.z, _e191);
    let _e196 = frag_color2In_1;
    param_56 = _e196.xyz;
    let _e198 = sRGBToLinear_u0028_vf3_u003b((&param_56));
    let _e200 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e198.x, _e198.y, _e198.z, _e200);
    param_57 = 0u;
    let _e205 = frag_tex_coord0_1;
    param_58 = _e205;
    param_59 = 0i;
    let _e206 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_57), (&param_58), (&param_59));
    sampledColor0_ = _e206;
    param_60 = 1u;
    let _e207 = frag_tex_coord1_1;
    param_61 = _e207;
    param_62 = 1i;
    let _e208 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_60), (&param_61), (&param_62));
    sampledColor1_ = _e208;
    param_63 = 2u;
    let _e209 = frag_tex_coord2_1;
    param_64 = _e209;
    param_65 = 2i;
    let _e210 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor2_ = _e210;
    let _e211 = sampledColor0_;
    let _e212 = frag_color0_;
    color0_ = (_e211 * _e212);
    if override_type_3_5 {
        let _e214 = sampledColor1_;
        let _e215 = frag_color1_;
        color1_ = (_e214 * _e215);
        let _e217 = sampledColor2_;
        let _e218 = frag_color2_;
        color2_ = (_e217 * _e218);
        let _e220 = color0_;
        let _e222 = color1_;
        let _e225 = color2_;
        let _e227 = ((_e220.xyz + _e222.xyz) + _e225.xyz);
        let _e229 = color0_[3u];
        let _e231 = color1_[3u];
        let _e234 = color2_[3u];
        base = vec4<f32>(_e227.x, _e227.y, _e227.z, ((_e229 * _e231) * _e234));
    } else {
        if override_type_3_6 {
            let _e240 = sampledColor1_;
            let _e241 = frag_color1_;
            color1_1 = (_e240 * _e241);
            let _e243 = sampledColor2_;
            let _e244 = frag_color2_;
            color2_1 = (_e243 * _e244);
            let _e247 = color0_[3u];
            let _e248 = color0_;
            color0_ = (_e248 * _e247);
            let _e251 = color1_1[3u];
            let _e252 = color1_1;
            color1_1 = (_e252 * _e251);
            let _e255 = color2_1[3u];
            let _e256 = color2_1;
            color2_1 = (_e256 * _e255);
            let _e258 = color0_;
            let _e260 = color1_1;
            let _e263 = color2_1;
            let _e265 = ((_e258.xyz + _e260.xyz) + _e263.xyz);
            let _e267 = color0_[3u];
            let _e269 = color1_1[3u];
            let _e272 = color2_1[3u];
            base = vec4<f32>(_e265.x, _e265.y, _e265.z, ((_e267 * _e269) * _e272));
        } else {
            if override_type_3_7 {
                let _e278 = sampledColor1_;
                let _e279 = frag_color1_;
                color1_2 = (_e278 * _e279);
                let _e281 = sampledColor2_;
                let _e282 = frag_color2_;
                color2_2 = (_e281 * _e282);
                let _e285 = color0_[3u];
                let _e287 = color0_;
                color0_ = (_e287 * (1f - _e285));
                let _e290 = color1_2[3u];
                let _e292 = color1_2;
                color1_2 = (_e292 * (1f - _e290));
                let _e295 = color2_2[3u];
                let _e297 = color2_2;
                color2_2 = (_e297 * (1f - _e295));
                let _e299 = color0_;
                let _e301 = color1_2;
                let _e304 = color2_2;
                let _e306 = ((_e299.xyz + _e301.xyz) + _e304.xyz);
                let _e308 = color0_[3u];
                let _e310 = color1_2[3u];
                let _e313 = color2_2[3u];
                base = vec4<f32>(_e306.x, _e306.y, _e306.z, ((_e308 * _e310) * _e313));
            } else {
                if override_type_3_8 {
                    let _e319 = sampledColor1_;
                    let _e320 = frag_color1_;
                    color1_3 = (_e319 * _e320);
                    let _e322 = sampledColor2_;
                    let _e323 = frag_color2_;
                    color2_3 = (_e322 * _e323);
                    let _e325 = color0_;
                    let _e326 = color1_3;
                    let _e328 = color1_3[3u];
                    let _e331 = color2_3;
                    let _e333 = color2_3[3u];
                    base = mix(mix(_e325, _e326, vec4(_e328)), _e331, vec4(_e333));
                } else {
                    if override_type_3_9 {
                        let _e336 = sampledColor1_;
                        let _e337 = frag_color1_;
                        color1_4 = (_e336 * _e337);
                        let _e339 = sampledColor2_;
                        let _e340 = frag_color2_;
                        color2_4 = (_e339 * _e340);
                        let _e342 = color2_4;
                        let _e343 = color1_4;
                        let _e344 = color0_;
                        let _e346 = color1_4[3u];
                        let _e350 = color2_4[3u];
                        base = mix(_e342, mix(_e343, _e344, vec4(_e346)), vec4(_e350));
                    } else {
                        if override_type_3_10 {
                            let _e353 = sampledColor1_;
                            let _e354 = frag_color1_;
                            color1_5 = (_e353 * _e354);
                            let _e356 = sampledColor2_;
                            let _e357 = frag_color2_;
                            color2_5 = (_e356 * _e357);
                            let _e359 = color2_5;
                            let _e361 = color2_5[3u];
                            let _e364 = color1_5;
                            let _e366 = color1_5[3u];
                            let _e370 = color0_;
                            base = (((_e359 + vec4(_e361)) * (_e364 + vec4(_e366))) * _e370);
                        } else {
                            let _e372 = sampledColor1_;
                            let _e373 = frag_color1_;
                            color1_6 = (_e372 * _e373);
                            let _e375 = sampledColor2_;
                            let _e376 = frag_color2_;
                            color2_6 = (_e375 * _e376);
                            let _e378 = color0_;
                            let _e380 = color1_6;
                            let _e383 = color2_6;
                            let _e385 = ((_e378.xyz * _e380.xyz) * _e383.xyz);
                            base[0u] = _e385.x;
                            base[1u] = _e385.y;
                            base[2u] = _e385.z;
                            let _e393 = color0_[3u];
                            let _e395 = color1_6[3u];
                            let _e398 = color2_6[3u];
                            base[3u] = ((_e393 * _e395) * _e398);
                        }
                    }
                }
            }
        }
    }
    let _e401 = base;
    param_66 = _e401.xyz;
    let _e403 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_66));
    base[0u] = _e403.x;
    base[1u] = _e403.y;
    base[2u] = _e403.z;
    phi_1317_ = override_type_3_11;
    if override_type_3_11 {
        let _e411 = unnamed.worldLightParams;
        phi_1317_ = any((_e411.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e416 = phi_1317_;
    if _e416 {
        let _e419 = unnamed.worldLightParams[1u];
        wetness = clamp(_e419, 0f, 1f);
        let _e423 = unnamed.worldLightParams[2u];
        frost = clamp(_e423, 0f, 1f);
        let _e425 = base;
        luminance = dot(_e425.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e428 = wetness;
        let _e430 = base;
        let _e432 = (_e430.xyz * mix(1f, 0.82f, _e428));
        base[0u] = _e432.x;
        base[1u] = _e432.y;
        base[2u] = _e432.z;
        let _e439 = base;
        let _e441 = luminance;
        let _e443 = luminance;
        let _e445 = luminance;
        let _e447 = frost;
        let _e450 = mix(_e439.xyz, vec3<f32>((_e441 * 0.88f), (_e443 * 0.94f), _e445), vec3((_e447 * 0.55f)));
        base[0u] = _e450.x;
        base[1u] = _e450.y;
        base[2u] = _e450.z;
    }
    let _e459 = unnamed.materialFactors[0u];
    if (_e459 >= 0f) {
        let _e462 = unnamed.materialBaseColor;
        let _e463 = base;
        base = (_e463 * _e462);
    }
    let _e468 = unnamed.packed_indices[2i][3u];
    let _e470 = ((_e468 != 0u) && override_type_3_12);
    phi_1391_ = _e470;
    if _e470 {
        let _e471 = textureDimensions(gtaoMap, 0i);
        phi_1391_ = (vec2<i32>(_e471).x > 8i);
    }
    let _e476 = phi_1391_;
    if _e476 {
        let _e477 = sampledColor0_;
        tint_1 = _e477.xyz;
        if override_type_3_13 {
            let _e479 = sampledColor1_;
            tint_1 = _e479.xyz;
        }
        let _e481 = sampledColor0_;
        baked_1 = _e481.xyz;
        if override_type_3_14 {
            let _e483 = sampledColor1_;
            baked_1 = _e483.xyz;
        }
        if override_type_3_15 {
            let _e485 = sampledColor2_;
            baked_1 = _e485.xyz;
        }
        let _e487 = gl_FragCoord_1;
        let _e490 = textureLoad(gtaoMap, vec2<i32>(_e487.xy), 0i);
        let _e491 = tint_1;
        param_67 = _e491;
        let _e492 = baked_1;
        param_68 = _e492;
        param_69 = _e490.xy;
        let _e495 = gl_FragCoord_1[3u];
        param_70 = _e495;
        let _e496 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_67), (&param_68), (&param_69), (&param_70));
        let _e497 = base;
        let _e499 = (_e497.xyz * _e496);
        base[0u] = _e499.x;
        base[1u] = _e499.y;
        base[2u] = _e499.z;
    }
    let _e506 = color0_;
    let _e509 = unnamed.emissionRadiance;
    let _e512 = base;
    let _e514 = (_e512.xyz + (_e506.xyz * _e509.xyz));
    base[0u] = _e514.x;
    base[1u] = _e514.y;
    base[2u] = _e514.z;
    let _e521 = wired_advanced_fog_enabled_u0028_();
    if _e521 {
        let _e522 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e522;
        let _e523 = base;
        let _e526 = unnamed.advancedFogColorDensity;
        let _e528 = fogAmount;
        let _e530 = mix(_e523.xyz, _e526.xyz, vec3(_e528));
        base[0u] = _e530.x;
        base[1u] = _e530.y;
        base[2u] = _e530.z;
    }
    if override_type_3_16 {
        let _e538 = base[3u];
        if (_e538 == 0f) {
            discard;
        }
    } else {
        if override_type_3_17 {
            let _e540 = base;
            let _e542 = base;
            if (dot(_e540.xyz, _e542.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e546 = base;
    out_color = _e546;
    param_71 = 1f;
    let _e547 = base;
    param_72 = _e547;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_71), (&param_72));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e25 = out_temporal_velocity;
    let _e26 = out_temporal_validity;
    let _e27 = out_color;
    return FragmentOutput(_e25, _e26, _e27);
}
