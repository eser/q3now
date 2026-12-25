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
@id(10) override acff: i32 = 0i;
override override_type_3_3: bool = (acff == 1i);
override override_type_3_4: bool = (acff == 2i);
override override_type_3_5: bool = (acff == 3i);
override override_type_3_6: bool = (acff == 1i);
override override_type_3_7: bool = (acff == 2i);
override override_type_3_8: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_9: bool = (discard_mode == 1i);
override override_type_3_10: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_149_: bool;

    let _e168 = (*value);
    let _e169 = (*value);
    let _e171 = all((_e168 == _e169));
    phi_149_ = _e171;
    if _e171 {
        let _e172 = (*value);
        phi_149_ = all((abs(_e172) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e177 = phi_149_;
    return _e177;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_134_: bool;

    let _e168 = (*value_1);
    let _e169 = (*value_1);
    let _e171 = all((_e168 == _e169));
    phi_134_ = _e171;
    if _e171 {
        let _e172 = (*value_1);
        phi_134_ = all((abs(_e172) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e177 = phi_134_;
    return _e177;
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
    var phi_173_: bool;
    var phi_182_: bool;
    var phi_192_: bool;
    var phi_199_: bool;
    var phi_228_: bool;

    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e179 = temporalOutcome_1;
    let _e180 = (_e179 != 1u);
    phi_173_ = _e180;
    if !(_e180) {
        let _e182 = temporalCurrentClip_1;
        param = _e182;
        let _e183 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_173_ = !(_e183);
    }
    let _e186 = phi_173_;
    phi_182_ = _e186;
    if !(_e186) {
        let _e188 = temporalPreviousClip_1;
        param_1 = _e188;
        let _e189 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_182_ = !(_e189);
    }
    let _e192 = phi_182_;
    phi_192_ = _e192;
    if !(_e192) {
        let _e195 = temporalCurrentClip_1[3u];
        phi_192_ = (_e195 <= 0.000001f);
    }
    let _e198 = phi_192_;
    phi_199_ = _e198;
    if !(_e198) {
        let _e201 = temporalPreviousClip_1[3u];
        phi_199_ = (_e201 <= 0.000001f);
    }
    let _e204 = phi_199_;
    if _e204 {
        return;
    }
    let _e205 = temporalCurrentClip_1;
    let _e208 = temporalCurrentClip_1[3u];
    currentNdc = (_e205.xy / vec2(_e208));
    let _e211 = temporalPreviousClip_1;
    let _e214 = temporalPreviousClip_1[3u];
    previousNdc = (_e211.xy / vec2(_e214));
    let _e217 = currentNdc;
    param_2 = _e217;
    let _e218 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e219 = !(_e218);
    phi_228_ = _e219;
    if !(_e219) {
        let _e221 = previousNdc;
        param_3 = _e221;
        let _e222 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_228_ = !(_e222);
    }
    let _e225 = phi_228_;
    if _e225 {
        return;
    }
    let _e226 = currentNdc;
    currentUv = ((_e226 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e229 = previousNdc;
    previousUv = ((_e229 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e232 = currentUv;
    let _e233 = previousUv;
    velocity = (_e232 - _e233);
    let _e235 = velocity;
    param_4 = _e235;
    let _e236 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e236) {
        return;
    }
    let _e238 = velocity;
    out_temporal_velocity = _e238;
    let _e239 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e239, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e170 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e170 + 0.5f));
    let _e175 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e177 = fogType;
    let _e180 = fogType;
    return (((_e175 > 0.5f) && (_e177 >= 1i)) && (_e180 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e170 = wired_advanced_fog_enabled_u0028_();
    if !(_e170) {
        return 0f;
    }
    let _e173 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e173, 0.000001f));
    let _e178 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e178 + 0.5f));
    let _e181 = fogType_1;
    if (_e181 == 1i) {
        let _e185 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e185 <= 0f) {
            return 0f;
        }
        let _e187 = viewDepth;
        let _e190 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e187 / _e190), 0f, 1f);
    }
    let _e195 = unnamed.advancedFogColorDensity[3u];
    let _e197 = viewDepth;
    opticalDepth = (max(_e195, 0f) * _e197);
    let _e199 = fogType_1;
    if (_e199 == 2i) {
        let _e201 = opticalDepth;
        return clamp((1f - exp(-(_e201))), 0f, 1f);
    }
    let _e206 = opticalDepth;
    let _e207 = opticalDepth;
    return clamp((1f - exp(-((_e206 * _e207)))), 0f, 1f);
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

    let _e180 = (*hist)[1u];
    let _e181 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e180 * _e181) - 1f))));
    let _e188 = (*hist)[0u];
    raw = clamp(_e188, 0f, 1f);
    let _e190 = raw;
    let _e191 = raw;
    let _e195 = confidence;
    v = mix(1f, (_e190 * (0.35f + (0.65f * _e191))), _e195);
    let _e197 = (*tint);
    c = clamp(_e197, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e199 = c;
    let _e202 = v;
    let _e204 = c;
    let _e208 = v;
    let _e210 = c;
    let _e214 = v;
    bounce = (((((((((_e199 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e202) - (_e204 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e208) + (_e210 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e214);
    let _e216 = (*baked);
    light = dot(_e216, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e218 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e218)));
    let _e222 = weight;
    let _e224 = v;
    let _e226 = v;
    gain = (1f - (((0.72f * _e222) * _e224) * (1f - _e226)));
    let _e230 = gain;
    let _e231 = bounce;
    let _e232 = v;
    let _e235 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e231, vec3(_e232), vec3<f32>(1f, 1f, 1f)), vec3(_e235)) * _e230);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e170 = (*shell);
    filtered = (1f + ((_e170 - 1f) * 0.35f));
    let _e174 = (*opaque);
    let _e175 = filtered;
    let _e177 = (*opaque);
    let _e178 = filtered;
    return select(_e178, _e177, (_e174 < _e175));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_508_: bool;

    let _e173 = (*receiver);
    let _e174 = (*bias);
    z = (_e173 - _e174);
    let _e176 = (*modelDepth);
    let _e177 = z;
    let _e178 = (_e176 >= _e177);
    phi_508_ = _e178;
    if !(_e178) {
        let _e180 = (*worldDepth);
        let _e181 = (*modelDepth);
        let _e183 = (*worldDepth);
        let _e184 = z;
        phi_508_ = ((_e180 > _e181) && (_e183 < _e184));
    }
    let _e188 = phi_508_;
    if _e188 {
        return 1f;
    }
    let _e189 = (*receiver);
    let _e190 = (*modelDepth);
    gap = ((_e189 - _e190) * 8192f);
    let _e193 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e193)));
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

    let _e203 = (*receiver_1);
    let _e204 = (*bias_1);
    z_1 = (_e203 - _e204);
    let _e206 = (*d00_);
    let _e207 = (*d10_);
    let _e209 = (*d01_);
    let _e210 = (*d11_);
    let _e213 = z_1;
    if (min(min(_e206, _e207), min(_e209, _e210)) >= _e213) {
        return 1f;
    }
    let _e215 = (*worldDepth_1);
    param_5 = _e215;
    let _e216 = (*d00_);
    param_6 = _e216;
    let _e217 = (*receiver_1);
    param_7 = _e217;
    let _e218 = (*bias_1);
    param_8 = _e218;
    let _e219 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e219;
    let _e220 = (*worldDepth_1);
    param_9 = _e220;
    let _e221 = (*d10_);
    param_10 = _e221;
    let _e222 = (*receiver_1);
    param_11 = _e222;
    let _e223 = (*bias_1);
    param_12 = _e223;
    let _e224 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e224;
    let _e225 = (*worldDepth_1);
    param_13 = _e225;
    let _e226 = (*d01_);
    param_14 = _e226;
    let _e227 = (*receiver_1);
    param_15 = _e227;
    let _e228 = (*bias_1);
    param_16 = _e228;
    let _e229 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e229;
    let _e230 = (*worldDepth_1);
    param_17 = _e230;
    let _e231 = (*d11_);
    param_18 = _e231;
    let _e232 = (*receiver_1);
    param_19 = _e232;
    let _e233 = (*bias_1);
    param_20 = _e233;
    let _e234 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e234;
    let _e235 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e235);
    let _e237 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e237);
    let _e239 = a;
    let _e240 = b;
    let _e241 = a;
    let _e243 = (*x);
    row0_ = (_e239 + ((_e240 - _e241) * _e243));
    let _e246 = c_1;
    let _e247 = d;
    let _e248 = c_1;
    let _e250 = (*x);
    row1_ = (_e246 + ((_e247 - _e248) * _e250));
    let _e253 = row0_;
    let _e254 = row1_;
    let _e255 = row0_;
    let _e257 = (*y);
    mean = (_e253 + ((_e254 - _e255) * _e257));
    let _e260 = a;
    let _e261 = a;
    let _e263 = b;
    let _e264 = b;
    let _e266 = a;
    let _e267 = a;
    let _e270 = (*x);
    sq0_ = ((_e260 * _e261) + (((_e263 * _e264) - (_e266 * _e267)) * _e270));
    let _e273 = c_1;
    let _e274 = c_1;
    let _e276 = d;
    let _e277 = d;
    let _e279 = c_1;
    let _e280 = c_1;
    let _e283 = (*x);
    sq1_ = ((_e273 * _e274) + (((_e276 * _e277) - (_e279 * _e280)) * _e283));
    let _e286 = sq0_;
    let _e287 = sq1_;
    let _e288 = sq0_;
    let _e290 = (*y);
    let _e293 = mean;
    let _e294 = mean;
    variance = ((_e286 + ((_e287 - _e288) * _e290)) - (_e293 * _e294));
    let _e297 = mean;
    let _e298 = variance;
    return (_e297 - (1.75f * _e298));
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

    let _e181 = (*q);
    let _e187 = textureLoad(shadowMap, vec2<i32>(_e181.x, _e181.y), i32(_e181.z), 0i);
    let _e188 = (*q);
    let _e189 = (_e188 + vec3<i32>(1i, 0i, 0i));
    let _e195 = textureLoad(shadowMap, vec2<i32>(_e189.x, _e189.y), i32(_e189.z), 0i);
    let _e196 = (*q);
    let _e197 = (_e196 + vec3<i32>(0i, 1i, 0i));
    let _e203 = textureLoad(shadowMap, vec2<i32>(_e197.x, _e197.y), i32(_e197.z), 0i);
    let _e204 = (*q);
    let _e205 = (_e204 + vec3<i32>(1i, 1i, 0i));
    let _e211 = textureLoad(shadowMap, vec2<i32>(_e205.x, _e205.y), i32(_e205.z), 0i);
    let _e212 = (*world);
    param_21 = _e212;
    param_22 = _e187.x;
    param_23 = _e195.x;
    param_24 = _e203.x;
    param_25 = _e211.x;
    let _e218 = (*f)[0u];
    param_26 = _e218;
    let _e220 = (*f)[1u];
    param_27 = _e220;
    let _e221 = (*z_2);
    param_28 = _e221;
    let _e222 = (*bias_2);
    param_29 = _e222;
    let _e223 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e223;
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
    var phi_760_: bool;
    var phi_767_: bool;

    (*outCascade) = 0i;
    c_2 = 0i;
    loop {
        let _e192 = c_2;
        if (_e192 < 3i) {
            let _e194 = c_2;
            let _e197 = unnamed.cascadeMVP[_e194];
            let _e198 = (*worldPos);
            p = (_e197 * vec4<f32>(_e198.x, _e198.y, _e198.z, 1f)).xyz;
            let _e206 = p[0u];
            let _e209 = p[1u];
            let _e212 = (max(abs(_e206), abs(_e209)) >= 0.99f);
            phi_760_ = _e212;
            if !(_e212) {
                let _e215 = p[2u];
                phi_760_ = (_e215 <= 0f);
            }
            let _e218 = phi_760_;
            phi_767_ = _e218;
            if !(_e218) {
                let _e221 = p[2u];
                phi_767_ = (_e221 >= 1f);
            }
            let _e224 = phi_767_;
            if _e224 {
                continue;
            }
            let _e225 = c_2;
            (*outCascade) = _e225;
            let _e226 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e226).y;
            let _e229 = p;
            let _e233 = edge;
            texel = ((_e229.xy + vec2(1f)) * (0.5f * f32(_e233)));
            let _e237 = texel;
            let _e238 = vec2<i32>(_e237);
            let _e239 = c_2;
            let _e242 = vec3<i32>(_e238.x, _e238.y, _e239);
            let _e248 = textureLoad(shadowMap, vec2<i32>(_e242.x, _e242.y), i32(_e242.z), 0i);
            world_1 = _e248.x;
            let _e250 = texel;
            let _e253 = vec2<i32>((_e250 - vec2(0.5f)));
            let _e254 = c_2;
            let _e258 = edge;
            q_1 = (vec3<i32>(_e253.x, _e253.y, _e254) + vec3<i32>(_e258, 0i, 0i));
            let _e261 = texel;
            f_1 = fract((_e261 - vec2(0.5f)));
            let _e265 = c_2;
            let _e266 = c_2;
            bias_3 = ((1.5f + (f32((_e265 * _e266)) * 2f)) / 8192f);
            let _e272 = q_1;
            param_30 = _e272;
            let _e273 = f_1;
            param_31 = _e273;
            let _e274 = world_1;
            param_32 = _e274;
            let _e276 = p[2u];
            param_33 = _e276;
            let _e277 = bias_3;
            param_34 = _e277;
            let _e278 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e278;
            let _e281 = unnamed.cascadeSplits[3u];
            if (_e281 <= 0f) {
                let _e283 = opaque_1;
                return _e283;
            }
            let _e284 = q_1;
            let _e285 = edge;
            param_35 = (_e284 + vec3<i32>(_e285, 0i, 0i));
            let _e288 = f_1;
            param_36 = _e288;
            let _e289 = world_1;
            param_37 = _e289;
            let _e291 = p[2u];
            param_38 = _e291;
            let _e292 = bias_3;
            param_39 = _e292;
            let _e293 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e293;
            let _e294 = opaque_1;
            param_40 = _e294;
            let _e295 = shell_1;
            param_41 = _e295;
            let _e296 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e296;
        } else {
            break;
        }
        continuing {
            let _e297 = c_2;
            c_2 = (_e297 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e173 = (*rgb);
    let _e174 = shadowData_1;
    param_42 = _e174.xyz;
    let _e177 = shadowData_1[3u];
    param_43 = _e177;
    let _e178 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e179 = param_44;
    ignoredCascade = _e179;
    return (_e173 * _e178);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e168 = (*staticLighting);
    return (_e168 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_45 = lightmap_slot;
    let _e171 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e171) {
        let _e173 = (*rgb_1);
        return _e173;
    }
    if override_type_3_ {
        let _e174 = (*rgb_1);
        param_46 = _e174;
        let _e175 = frag_tex_coord0_1;
        param_47 = _e175;
        let _e176 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e176;
    }
    let _e177 = (*rgb_1);
    return _e177;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e170 = (*rgb_2);
    let _e173 = unnamed.worldLightParams[0u];
    boosted = (_e170 * _e173);
    let _e176 = boosted[0u];
    let _e178 = boosted[1u];
    let _e180 = boosted[2u];
    peak = max(_e176, max(_e178, _e180));
    let _e183 = peak;
    if (_e183 > 1f) {
        let _e185 = peak;
        let _e186 = boosted;
        boosted = (_e186 / vec3(_e185));
    }
    let _e189 = boosted;
    return _e189;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e171 = (*c_3);
    (*c_3) = max(_e171, vec3<f32>(0f, 0f, 0f));
    let _e173 = (*c_3);
    cutoff = (_e173 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e175 = (*c_3);
    lo = (_e175 / vec3(12.92f));
    let _e178 = (*c_3);
    hi = pow(((_e178 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e183 = hi;
    let _e184 = lo;
    let _e185 = cutoff;
    return mix(_e183, _e184, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e185));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e173 = (*role);
    let _e175 = (*role);
    let _e180 = unnamed.packed_indices[(_e173 / 4u)][(_e175 % 4u)];
    let _e183 = (*role);
    let _e185 = (*role);
    let _e190 = unnamed.packed_indices[(_e183 / 4u)][(_e185 % 4u)];
    let _e195 = (*uv);
    let _e196 = textureSample(wired_bindless_images[(_e180 & 4095u)], wired_bindless_samplers[((_e190 >> bitcast<u32>(12i)) & 255u)], _e195);
    c_4 = _e196;
    let _e197 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e197))) == 0i) {
        let _e202 = c_4;
        param_48 = _e202.xyz;
        let _e204 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e204.x;
        c_4[1u] = _e204.y;
        c_4[2u] = _e204.z;
    }
    let _e211 = (*slot);
    if (lightmap_slot == (_e211 + 1i)) {
        let _e214 = c_4;
        param_49 = _e214.xyz;
        let _e216 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_4[0u] = _e216.x;
        c_4[1u] = _e216.y;
        c_4[2u] = _e216.z;
    }
    let _e223 = c_4;
    return _e223;
}

fn wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b(eye: ptr<function, vec3<f32>>, ray: ptr<function, vec3<f32>>, lower: ptr<function, vec4<f32>>, upper: ptr<function, vec4<f32>>, extinction: ptr<function, f32>, lamp: ptr<function, vec4<f32>>, maskA: ptr<function, vec4<f32>>, maskB: ptr<function, vec4<f32>>) -> vec3<f32> {
    var lo_1: vec3<f32>;
    var hi_1: vec3<f32>;
    var inv: vec3<f32>;
    var a_1: vec3<f32>;
    var b_1: vec3<f32>;
    var nearT: vec3<f32>;
    var farT: vec3<f32>;
    var enter: f32;
    var leave: f32;
    var scale: vec4<f32>;
    var p_1: vec4<f32>;
    var q_2: vec4<f32>;
    var extent: vec3<f32>;
    var lightA: vec3<f32>;
    var lightB: vec3<f32>;
    var edge_1: f32;
    var distanceToSurface: f32;
    var direction: vec3<f32>;
    var strideT: f32;
    var stepStops: f32;
    var transmission: f32;
    var scatter: f32;
    var shaft: f32;
    var gridLo: vec3<f32>;
    var gridHi: vec3<f32>;
    var gridScale: vec3<f32>;
    var i: i32;
    var pos: vec3<f32>;
    var height: f32;
    var fold: f32;
    var strata: f32;
    var layer: f32;
    var density: f32;
    var nextT: f32;
    var da: vec3<f32>;
    var db: vec3<f32>;
    var fallA: f32;
    var fallB: f32;
    var direct: f32;
    var source: f32;
    var toLamp: vec3<f32>;
    var d2_: f32;
    var uv_1: vec3<f32>;
    var cell: vec3<f32>;
    var w: vec3<f32>;
    var x_1: i32;
    var a0_: f32;
    var local: f32;
    var a1_: f32;
    var local_1: f32;
    var packedBits: vec4<f32>;
    var bits: vec4<f32>;
    var shifted: vec4<f32>;
    var vis: vec4<f32>;
    var slices: vec2<f32>;
    var visibility: f32;
    var radial: f32;
    var mu: f32;
    var denom: f32;
    var phase: f32;
    var phi_1270_: bool;

    let _e235 = (*lower);
    lo_1 = _e235.xyz;
    let _e237 = (*upper);
    hi_1 = _e237.xyz;
    let _e239 = (*ray);
    let _e242 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e239)) / max(abs(_e242), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e246 = lo_1;
    let _e247 = (*eye);
    let _e249 = inv;
    a_1 = ((_e246 - _e247) * _e249);
    let _e251 = hi_1;
    let _e252 = (*eye);
    let _e254 = inv;
    b_1 = ((_e251 - _e252) * _e254);
    let _e256 = a_1;
    let _e257 = b_1;
    nearT = min(_e256, _e257);
    let _e259 = a_1;
    let _e260 = b_1;
    farT = max(_e259, _e260);
    let _e263 = nearT[0u];
    let _e265 = nearT[1u];
    let _e267 = nearT[2u];
    enter = max(0f, max(_e263, max(_e265, _e267)));
    let _e272 = farT[0u];
    let _e274 = farT[1u];
    let _e276 = farT[2u];
    leave = min(1f, min(_e272, min(_e274, _e276)));
    let _e280 = leave;
    let _e281 = enter;
    if (_e280 <= _e281) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e284 = (*lower)[3u];
    let _e286 = scale;
    p_1 = floor((vec4(_e284) / _e286));
    let _e290 = (*upper)[3u];
    let _e292 = scale;
    q_2 = floor((vec4(_e290) / _e292));
    let _e295 = p_1;
    let _e296 = p_1;
    p_1 = ((_e295 - (floor((_e296 / vec4(64f))) * 64f)) / vec4(63f));
    let _e304 = q_2;
    let _e305 = q_2;
    q_2 = ((_e304 - (floor((_e305 / vec4(64f))) * 64f)) / vec4(63f));
    let _e313 = hi_1;
    let _e314 = lo_1;
    extent = ((_e313 - _e314) + vec3<f32>(0f, 0f, 128f));
    let _e317 = lo_1;
    let _e318 = p_1;
    let _e320 = extent;
    lightA = (_e317 + (_e318.xyz * _e320));
    let _e323 = lo_1;
    let _e324 = q_2;
    let _e326 = extent;
    lightB = (_e323 + (_e324.xyz * _e326));
    let _e330 = hi_1[2u];
    let _e332 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e330 - _e332) * 0.4f)));
    let _e337 = (*ray);
    distanceToSurface = max(length(_e337), 0.0001f);
    let _e340 = (*ray);
    let _e341 = distanceToSurface;
    direction = (_e340 / vec3(_e341));
    let _e344 = leave;
    let _e345 = enter;
    strideT = ((_e344 - _e345) * 0.25f);
    let _e348 = distanceToSurface;
    let _e349 = strideT;
    let _e351 = (*extinction);
    stepStops = ((_e348 * _e349) * _e351);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e353 = lo_1;
    let _e354 = (*lamp);
    let _e357 = (*lamp)[3u];
    gridLo = max(_e353, (_e354.xyz - vec3(_e357)));
    let _e361 = hi_1;
    let _e362 = (*lamp);
    let _e365 = (*lamp)[3u];
    gridHi = min(_e361, (_e362.xyz + vec3(_e365)));
    let _e369 = gridHi;
    let _e370 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e369 - _e370), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e374 = i;
        if (_e374 < 4i) {
            let _e376 = (*eye);
            let _e377 = (*ray);
            let _e378 = enter;
            let _e379 = i;
            let _e382 = strideT;
            pos = (_e376 + (_e377 * (_e378 + ((f32(_e379) + 0.5f) * _e382))));
            let _e388 = hi_1[2u];
            let _e390 = pos[2u];
            height = max((_e388 - _e390), 0f);
            let _e393 = pos;
            fold = sin(dot(_e393, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e396 = fold;
            let _e397 = pos;
            let _e399 = fold;
            strata = (_e396 * sin((dot(_e397, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e399)));
            let _e403 = height;
            let _e404 = strata;
            layer = max(0f, (_e403 * (1f + (0.32f * _e404))));
            let _e409 = edge_1;
            let _e410 = layer;
            let _e412 = height;
            let _e418 = strata;
            density = ((smoothstep(0f, _e409, _e410) * (0.78f + (0.42f * min((_e412 / 64f), 1f)))) * (1f + (0.22f * _e418)));
            let _e422 = transmission;
            let _e423 = stepStops;
            let _e425 = density;
            nextT = (_e422 * exp2((-(_e423) * _e425)));
            let _e429 = lightA;
            let _e430 = pos;
            da = (_e429 - _e430);
            let _e432 = lightB;
            let _e433 = pos;
            db = (_e432 - _e433);
            let _e435 = da;
            let _e436 = da;
            fallA = (16384f / (16384f + dot(_e435, _e436)));
            let _e440 = db;
            let _e441 = db;
            fallB = (16384f / (16384f + dot(_e440, _e441)));
            let _e446 = p_1[3u];
            let _e447 = fallA;
            let _e449 = direction;
            let _e450 = da;
            let _e453 = fallA;
            let _e460 = q_2[3u];
            let _e461 = fallB;
            let _e463 = direction;
            let _e464 = db;
            let _e467 = fallB;
            direct = (((_e446 * _e447) * (1f + (((0.65f * dot(_e449, _e450)) * sqrt(_e453)) / 128f))) + ((_e460 * _e461) * (1f + (((0.65f * dot(_e463, _e464)) * sqrt(_e467)) / 128f))));
            let _e475 = p_1[3u];
            let _e477 = q_2[3u];
            let _e481 = direct;
            source = ((1f - (0.12f * max(_e475, _e477))) + (1.1f * _e481));
            let _e484 = transmission;
            let _e485 = nextT;
            let _e487 = source;
            let _e489 = scatter;
            scatter = (_e489 + ((_e484 - _e485) * _e487));
            let _e491 = (*lamp);
            let _e493 = pos;
            toLamp = (_e491.xyz - _e493);
            let _e495 = toLamp;
            let _e496 = toLamp;
            d2_ = dot(_e495, _e496);
            let _e499 = (*lamp)[3u];
            let _e500 = (_e499 > 0f);
            phi_1270_ = _e500;
            if _e500 {
                let _e501 = d2_;
                let _e503 = (*lamp)[3u];
                let _e505 = (*lamp)[3u];
                phi_1270_ = (_e501 < (_e503 * _e505));
            }
            let _e509 = phi_1270_;
            if _e509 {
                let _e510 = pos;
                let _e511 = gridLo;
                let _e513 = gridScale;
                uv_1 = clamp((((_e510 - _e511) * _e513) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e517 = uv_1;
                cell = min(floor(_e517), vec3<f32>(6f, 6f, 1f));
                let _e520 = uv_1;
                let _e521 = cell;
                w = (_e520 - _e521);
                let _e524 = cell[0u];
                x_1 = i32(_e524);
                let _e526 = x_1;
                if (_e526 < 4i) {
                    let _e528 = x_1;
                    let _e531 = (*maskA)[(_e528 & 3i)];
                    local = _e531;
                } else {
                    let _e532 = x_1;
                    let _e535 = (*maskB)[(_e532 & 3i)];
                    local = _e535;
                }
                let _e536 = local;
                a0_ = _e536;
                let _e537 = x_1;
                if (_e537 < 3i) {
                    let _e539 = x_1;
                    let _e543 = (*maskA)[((_e539 + 1i) & 3i)];
                    local_1 = _e543;
                } else {
                    let _e544 = x_1;
                    let _e548 = (*maskB)[((_e544 + 1i) & 3i)];
                    local_1 = _e548;
                }
                let _e549 = local_1;
                a1_ = _e549;
                let _e550 = a0_;
                let _e551 = a1_;
                let _e552 = a0_;
                let _e553 = a1_;
                let _e556 = cell[1u];
                let _e559 = cell[2u];
                packedBits = ((vec4<f32>(_e550, _e551, _e552, _e553) * exp2((-(_e556) - (8f * _e559)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e565 = packedBits;
                bits = floor(_e565);
                let _e567 = bits;
                shifted = floor((_e567 * 0.5f));
                let _e570 = bits;
                let _e571 = shifted;
                let _e574 = shifted;
                let _e575 = shifted;
                let _e581 = w[1u];
                vis = mix((_e570 - (_e571 * 2f)), (_e574 - (floor((_e575 * 0.5f)) * 2f)), vec4(_e581));
                let _e584 = vis;
                let _e586 = vis;
                let _e589 = w[0u];
                slices = mix(_e584.xz, _e586.yw, vec2(_e589));
                let _e593 = slices[0u];
                let _e595 = slices[1u];
                let _e597 = w[2u];
                visibility = mix(_e593, _e595, _e597);
                let _e599 = d2_;
                let _e601 = (*lamp)[3u];
                let _e603 = (*lamp)[3u];
                radial = (1f - (_e599 / (_e601 * _e603)));
                let _e607 = direction;
                let _e608 = toLamp;
                let _e610 = d2_;
                mu = (dot(_e607, _e608) / sqrt((_e610 + 64f)));
                let _e614 = mu;
                denom = (1.2025f - (0.9f * _e614));
                let _e617 = denom;
                let _e618 = denom;
                phase = (0.7975f / (_e617 * sqrt(_e618)));
                let _e622 = transmission;
                let _e623 = nextT;
                let _e625 = visibility;
                let _e627 = radial;
                let _e629 = radial;
                let _e631 = phase;
                let _e633 = shaft;
                shaft = (_e633 + (((((_e622 - _e623) * _e625) * _e627) * _e629) * _e631));
            }
            let _e635 = nextT;
            transmission = _e635;
            continue;
        } else {
            break;
        }
        continuing {
            let _e636 = i;
            i = (_e636 + 1i);
        }
    }
    let _e638 = transmission;
    let _e639 = scatter;
    let _e640 = shaft;
    return vec3<f32>(_e638, _e639, _e640);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;
    var param_52: vec4<f32>;
    var param_53: vec4<f32>;
    var param_54: f32;
    var param_55: vec4<f32>;
    var param_56: vec4<f32>;
    var param_57: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_61: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_62: vec3<f32>;
    var param_63: vec3<f32>;
    var param_64: vec2<f32>;
    var param_65: f32;
    var fogAmount: f32;
    var param_66: f32;
    var param_67: vec4<f32>;
    var phi_1660_: bool;
    var phi_1734_: bool;

    let _e200 = unnamed.fogEyeT[3u];
    if (_e200 > 0f) {
        let _e202 = fog_tex_coord_1;
        let _e204 = unnamed.fogEyeT;
        let _e208 = unnamed.fogEyeT;
        param_50 = _e208.xyz;
        param_51 = (_e202 - _e204.xyz);
        let _e211 = unnamed.fogDistanceVector;
        param_52 = _e211;
        let _e213 = unnamed.fogDepthVector;
        param_53 = _e213;
        let _e216 = unnamed.fogEyeT[3u];
        param_54 = _e216;
        let _e218 = unnamed.fogLamp;
        param_55 = _e218;
        let _e220 = unnamed.fogMaskA;
        param_56 = _e220;
        let _e222 = unnamed.fogMaskB;
        param_57 = _e222;
        let _e223 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57));
        transfer = _e223;
        let _e225 = transfer[0u];
        opacity = (1f - _e225);
        let _e228 = unnamed.fogColor;
        let _e231 = transfer[1u];
        let _e234 = unnamed.fogRgb;
        let _e237 = transfer[2u];
        let _e240 = opacity;
        let _e243 = (((_e228.xyz * _e231) + (_e234.xyz * _e237)) / vec3(max(_e240, 0.000001f)));
        let _e244 = opacity;
        let _e247 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e243.x, _e243.y, _e243.z, (_e244 * _e247));
    } else {
        let _e256 = unnamed.packed_indices[0i][3u];
        let _e262 = unnamed.packed_indices[0i][3u];
        let _e267 = fog_tex_coord_1;
        let _e269 = textureSample(wired_bindless_images[(_e256 & 4095u)], wired_bindless_samplers[((_e262 >> bitcast<u32>(12i)) & 255u)], _e267.xy);
        let _e271 = unnamed.fogColor;
        fog = (_e269 * _e271);
    }
    param_58 = 0u;
    let _e273 = frag_tex_coord0_1;
    param_59 = _e273;
    param_60 = 0i;
    let _e274 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor0_ = _e274;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e279 = sampledColor0_;
    let _e280 = frag_color;
    color0_ = (_e279 * _e280);
    let _e282 = color0_;
    base = _e282;
    let _e283 = color0_;
    base = _e283;
    let _e284 = base;
    param_61 = _e284.xyz;
    let _e286 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e286.x;
    base[1u] = _e286.y;
    base[2u] = _e286.z;
    phi_1660_ = override_type_3_1;
    if override_type_3_1 {
        let _e294 = unnamed.worldLightParams;
        phi_1660_ = any((_e294.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e299 = phi_1660_;
    if _e299 {
        let _e302 = unnamed.worldLightParams[1u];
        wetness = clamp(_e302, 0f, 1f);
        let _e306 = unnamed.worldLightParams[2u];
        frost = clamp(_e306, 0f, 1f);
        let _e308 = base;
        luminance = dot(_e308.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e311 = wetness;
        let _e313 = base;
        let _e315 = (_e313.xyz * mix(1f, 0.82f, _e311));
        base[0u] = _e315.x;
        base[1u] = _e315.y;
        base[2u] = _e315.z;
        let _e322 = base;
        let _e324 = luminance;
        let _e326 = luminance;
        let _e328 = luminance;
        let _e330 = frost;
        let _e333 = mix(_e322.xyz, vec3<f32>((_e324 * 0.88f), (_e326 * 0.94f), _e328), vec3((_e330 * 0.55f)));
        base[0u] = _e333.x;
        base[1u] = _e333.y;
        base[2u] = _e333.z;
    }
    let _e342 = unnamed.materialFactors[0u];
    if (_e342 >= 0f) {
        let _e345 = unnamed.materialBaseColor;
        let _e346 = base;
        base = (_e346 * _e345);
    }
    let _e351 = unnamed.packed_indices[2i][3u];
    let _e353 = ((_e351 != 0u) && override_type_3_2);
    phi_1734_ = _e353;
    if _e353 {
        let _e354 = textureDimensions(gtaoMap, 0i);
        phi_1734_ = (vec2<i32>(_e354).x > 8i);
    }
    let _e359 = phi_1734_;
    if _e359 {
        let _e360 = sampledColor0_;
        tint_1 = _e360.xyz;
        let _e362 = sampledColor0_;
        baked_1 = _e362.xyz;
        let _e364 = gl_FragCoord_1;
        let _e367 = textureLoad(gtaoMap, vec2<i32>(_e364.xy), 0i);
        let _e368 = tint_1;
        param_62 = _e368;
        let _e369 = baked_1;
        param_63 = _e369;
        param_64 = _e367.xy;
        let _e372 = gl_FragCoord_1[3u];
        param_65 = _e372;
        let _e373 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_62), (&param_63), (&param_64), (&param_65));
        let _e374 = base;
        let _e376 = (_e374.xyz * _e373);
        base[0u] = _e376.x;
        base[1u] = _e376.y;
        base[2u] = _e376.z;
    }
    let _e383 = color0_;
    let _e386 = unnamed.emissionRadiance;
    let _e389 = base;
    let _e391 = (_e389.xyz + (_e383.xyz * _e386.xyz));
    base[0u] = _e391.x;
    base[1u] = _e391.y;
    base[2u] = _e391.z;
    let _e398 = wired_advanced_fog_enabled_u0028_();
    if _e398 {
        let _e399 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e399;
        if override_type_3_3 {
            let _e400 = fogAmount;
            let _e402 = base;
            let _e404 = (_e402.xyz * (1f - _e400));
            base[0u] = _e404.x;
            base[1u] = _e404.y;
            base[2u] = _e404.z;
        } else {
            if override_type_3_4 {
                let _e411 = fogAmount;
                let _e413 = base;
                base = (_e413 * (1f - _e411));
            } else {
                if override_type_3_5 {
                    let _e415 = fogAmount;
                    let _e418 = base[3u];
                    base[3u] = (_e418 * (1f - _e415));
                } else {
                    let _e421 = base;
                    let _e424 = unnamed.advancedFogColorDensity;
                    let _e426 = fogAmount;
                    let _e428 = mix(_e421.xyz, _e424.xyz, vec3(_e426));
                    base[0u] = _e428.x;
                    base[1u] = _e428.y;
                    base[2u] = _e428.z;
                }
            }
        }
    } else {
        if override_type_3_6 {
            let _e435 = base;
            let _e438 = fog[3u];
            let _e440 = (_e435.xyz * (1f - _e438));
            base[0u] = _e440.x;
            base[1u] = _e440.y;
            base[2u] = _e440.z;
        } else {
            if override_type_3_7 {
                let _e447 = base;
                let _e449 = fog[3u];
                base = (_e447 * (1f - _e449));
            } else {
                if override_type_3_8 {
                    let _e453 = base[3u];
                    let _e455 = fog[3u];
                    base[3u] = (_e453 * (1f - _e455));
                } else {
                    let _e459 = base;
                    let _e460 = fog;
                    let _e462 = fog[3u];
                    base = mix(_e459, _e460, vec4(_e462));
                }
            }
        }
    }
    if override_type_3_9 {
        let _e466 = base[3u];
        if (_e466 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e468 = base;
            let _e470 = base;
            if (dot(_e468.xyz, _e470.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e474 = base;
    out_color = _e474;
    param_66 = 1f;
    let _e475 = base;
    param_67 = _e475;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_66), (&param_67));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
