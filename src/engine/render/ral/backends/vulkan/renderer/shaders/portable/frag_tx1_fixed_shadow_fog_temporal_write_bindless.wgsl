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
@id(10) override acff: i32 = 0i;
override override_type_3_8: bool = (acff == 1i);
override override_type_3_9: bool = (acff == 2i);
override override_type_3_10: bool = (acff == 3i);
override override_type_3_11: bool = (acff == 1i);
override override_type_3_12: bool = (acff == 2i);
override override_type_3_13: bool = (acff == 3i);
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
var<private> fog_tex_coord_1: vec3<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_149_: bool;

    let _e175 = (*value);
    let _e176 = (*value);
    let _e178 = all((_e175 == _e176));
    phi_149_ = _e178;
    if _e178 {
        let _e179 = (*value);
        phi_149_ = all((abs(_e179) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e184 = phi_149_;
    return _e184;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_134_: bool;

    let _e175 = (*value_1);
    let _e176 = (*value_1);
    let _e178 = all((_e175 == _e176));
    phi_134_ = _e178;
    if _e178 {
        let _e179 = (*value_1);
        phi_134_ = all((abs(_e179) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e184 = phi_134_;
    return _e184;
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
    let _e186 = temporalOutcome_1;
    let _e187 = (_e186 != 1u);
    phi_173_ = _e187;
    if !(_e187) {
        let _e189 = temporalCurrentClip_1;
        param = _e189;
        let _e190 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_173_ = !(_e190);
    }
    let _e193 = phi_173_;
    phi_182_ = _e193;
    if !(_e193) {
        let _e195 = temporalPreviousClip_1;
        param_1 = _e195;
        let _e196 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_182_ = !(_e196);
    }
    let _e199 = phi_182_;
    phi_192_ = _e199;
    if !(_e199) {
        let _e202 = temporalCurrentClip_1[3u];
        phi_192_ = (_e202 <= 0.000001f);
    }
    let _e205 = phi_192_;
    phi_199_ = _e205;
    if !(_e205) {
        let _e208 = temporalPreviousClip_1[3u];
        phi_199_ = (_e208 <= 0.000001f);
    }
    let _e211 = phi_199_;
    if _e211 {
        return;
    }
    let _e212 = temporalCurrentClip_1;
    let _e215 = temporalCurrentClip_1[3u];
    currentNdc = (_e212.xy / vec2(_e215));
    let _e218 = temporalPreviousClip_1;
    let _e221 = temporalPreviousClip_1[3u];
    previousNdc = (_e218.xy / vec2(_e221));
    let _e224 = currentNdc;
    param_2 = _e224;
    let _e225 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e226 = !(_e225);
    phi_228_ = _e226;
    if !(_e226) {
        let _e228 = previousNdc;
        param_3 = _e228;
        let _e229 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_228_ = !(_e229);
    }
    let _e232 = phi_228_;
    if _e232 {
        return;
    }
    let _e233 = currentNdc;
    currentUv = ((_e233 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e236 = previousNdc;
    previousUv = ((_e236 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e239 = currentUv;
    let _e240 = previousUv;
    velocity = (_e239 - _e240);
    let _e242 = velocity;
    param_4 = _e242;
    let _e243 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e243) {
        return;
    }
    let _e245 = velocity;
    out_temporal_velocity = _e245;
    let _e246 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e246, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e177 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e177 + 0.5f));
    let _e182 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e184 = fogType;
    let _e187 = fogType;
    return (((_e182 > 0.5f) && (_e184 >= 1i)) && (_e187 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e177 = wired_advanced_fog_enabled_u0028_();
    if !(_e177) {
        return 0f;
    }
    let _e180 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e180, 0.000001f));
    let _e185 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e185 + 0.5f));
    let _e188 = fogType_1;
    if (_e188 == 1i) {
        let _e192 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e192 <= 0f) {
            return 0f;
        }
        let _e194 = viewDepth;
        let _e197 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e194 / _e197), 0f, 1f);
    }
    let _e202 = unnamed.advancedFogColorDensity[3u];
    let _e204 = viewDepth;
    opticalDepth = (max(_e202, 0f) * _e204);
    let _e206 = fogType_1;
    if (_e206 == 2i) {
        let _e208 = opticalDepth;
        return clamp((1f - exp(-(_e208))), 0f, 1f);
    }
    let _e213 = opticalDepth;
    let _e214 = opticalDepth;
    return clamp((1f - exp(-((_e213 * _e214)))), 0f, 1f);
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

    let _e187 = (*hist)[1u];
    let _e188 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e187 * _e188) - 1f))));
    let _e195 = (*hist)[0u];
    raw = clamp(_e195, 0f, 1f);
    let _e197 = raw;
    let _e198 = raw;
    let _e202 = confidence;
    v = mix(1f, (_e197 * (0.35f + (0.65f * _e198))), _e202);
    let _e204 = (*tint);
    c = clamp(_e204, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e206 = c;
    let _e209 = v;
    let _e211 = c;
    let _e215 = v;
    let _e217 = c;
    let _e221 = v;
    bounce = (((((((((_e206 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e209) - (_e211 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e215) + (_e217 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e221);
    let _e223 = (*baked);
    light = dot(_e223, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e225 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e225)));
    let _e229 = weight;
    let _e231 = v;
    let _e233 = v;
    gain = (1f - (((0.72f * _e229) * _e231) * (1f - _e233)));
    let _e237 = gain;
    let _e238 = bounce;
    let _e239 = v;
    let _e242 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e238, vec3(_e239), vec3<f32>(1f, 1f, 1f)), vec3(_e242)) * _e237);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e177 = (*shell);
    filtered = (1f + ((_e177 - 1f) * 0.35f));
    let _e181 = (*opaque);
    let _e182 = filtered;
    let _e184 = (*opaque);
    let _e185 = filtered;
    return select(_e185, _e184, (_e181 < _e182));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_508_: bool;

    let _e180 = (*receiver);
    let _e181 = (*bias);
    z = (_e180 - _e181);
    let _e183 = (*modelDepth);
    let _e184 = z;
    let _e185 = (_e183 >= _e184);
    phi_508_ = _e185;
    if !(_e185) {
        let _e187 = (*worldDepth);
        let _e188 = (*modelDepth);
        let _e190 = (*worldDepth);
        let _e191 = z;
        phi_508_ = ((_e187 > _e188) && (_e190 < _e191));
    }
    let _e195 = phi_508_;
    if _e195 {
        return 1f;
    }
    let _e196 = (*receiver);
    let _e197 = (*modelDepth);
    gap = ((_e196 - _e197) * 8192f);
    let _e200 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e200)));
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

    let _e210 = (*receiver_1);
    let _e211 = (*bias_1);
    z_1 = (_e210 - _e211);
    let _e213 = (*d00_);
    let _e214 = (*d10_);
    let _e216 = (*d01_);
    let _e217 = (*d11_);
    let _e220 = z_1;
    if (min(min(_e213, _e214), min(_e216, _e217)) >= _e220) {
        return 1f;
    }
    let _e222 = (*worldDepth_1);
    param_5 = _e222;
    let _e223 = (*d00_);
    param_6 = _e223;
    let _e224 = (*receiver_1);
    param_7 = _e224;
    let _e225 = (*bias_1);
    param_8 = _e225;
    let _e226 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e226;
    let _e227 = (*worldDepth_1);
    param_9 = _e227;
    let _e228 = (*d10_);
    param_10 = _e228;
    let _e229 = (*receiver_1);
    param_11 = _e229;
    let _e230 = (*bias_1);
    param_12 = _e230;
    let _e231 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e231;
    let _e232 = (*worldDepth_1);
    param_13 = _e232;
    let _e233 = (*d01_);
    param_14 = _e233;
    let _e234 = (*receiver_1);
    param_15 = _e234;
    let _e235 = (*bias_1);
    param_16 = _e235;
    let _e236 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e236;
    let _e237 = (*worldDepth_1);
    param_17 = _e237;
    let _e238 = (*d11_);
    param_18 = _e238;
    let _e239 = (*receiver_1);
    param_19 = _e239;
    let _e240 = (*bias_1);
    param_20 = _e240;
    let _e241 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e241;
    let _e242 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e242);
    let _e244 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e244);
    let _e246 = a;
    let _e247 = b;
    let _e248 = a;
    let _e250 = (*x);
    row0_ = (_e246 + ((_e247 - _e248) * _e250));
    let _e253 = c_1;
    let _e254 = d;
    let _e255 = c_1;
    let _e257 = (*x);
    row1_ = (_e253 + ((_e254 - _e255) * _e257));
    let _e260 = row0_;
    let _e261 = row1_;
    let _e262 = row0_;
    let _e264 = (*y);
    mean = (_e260 + ((_e261 - _e262) * _e264));
    let _e267 = a;
    let _e268 = a;
    let _e270 = b;
    let _e271 = b;
    let _e273 = a;
    let _e274 = a;
    let _e277 = (*x);
    sq0_ = ((_e267 * _e268) + (((_e270 * _e271) - (_e273 * _e274)) * _e277));
    let _e280 = c_1;
    let _e281 = c_1;
    let _e283 = d;
    let _e284 = d;
    let _e286 = c_1;
    let _e287 = c_1;
    let _e290 = (*x);
    sq1_ = ((_e280 * _e281) + (((_e283 * _e284) - (_e286 * _e287)) * _e290));
    let _e293 = sq0_;
    let _e294 = sq1_;
    let _e295 = sq0_;
    let _e297 = (*y);
    let _e300 = mean;
    let _e301 = mean;
    variance = ((_e293 + ((_e294 - _e295) * _e297)) - (_e300 * _e301));
    let _e304 = mean;
    let _e305 = variance;
    return (_e304 - (1.75f * _e305));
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

    let _e188 = (*q);
    let _e194 = textureLoad(shadowMap, vec2<i32>(_e188.x, _e188.y), i32(_e188.z), 0i);
    let _e195 = (*q);
    let _e196 = (_e195 + vec3<i32>(1i, 0i, 0i));
    let _e202 = textureLoad(shadowMap, vec2<i32>(_e196.x, _e196.y), i32(_e196.z), 0i);
    let _e203 = (*q);
    let _e204 = (_e203 + vec3<i32>(0i, 1i, 0i));
    let _e210 = textureLoad(shadowMap, vec2<i32>(_e204.x, _e204.y), i32(_e204.z), 0i);
    let _e211 = (*q);
    let _e212 = (_e211 + vec3<i32>(1i, 1i, 0i));
    let _e218 = textureLoad(shadowMap, vec2<i32>(_e212.x, _e212.y), i32(_e212.z), 0i);
    let _e219 = (*world);
    param_21 = _e219;
    param_22 = _e194.x;
    param_23 = _e202.x;
    param_24 = _e210.x;
    param_25 = _e218.x;
    let _e225 = (*f)[0u];
    param_26 = _e225;
    let _e227 = (*f)[1u];
    param_27 = _e227;
    let _e228 = (*z_2);
    param_28 = _e228;
    let _e229 = (*bias_2);
    param_29 = _e229;
    let _e230 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e230;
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
        let _e199 = c_2;
        if (_e199 < 3i) {
            let _e201 = c_2;
            let _e204 = unnamed.cascadeMVP[_e201];
            let _e205 = (*worldPos);
            p = (_e204 * vec4<f32>(_e205.x, _e205.y, _e205.z, 1f)).xyz;
            let _e213 = p[0u];
            let _e216 = p[1u];
            let _e219 = (max(abs(_e213), abs(_e216)) >= 0.99f);
            phi_760_ = _e219;
            if !(_e219) {
                let _e222 = p[2u];
                phi_760_ = (_e222 <= 0f);
            }
            let _e225 = phi_760_;
            phi_767_ = _e225;
            if !(_e225) {
                let _e228 = p[2u];
                phi_767_ = (_e228 >= 1f);
            }
            let _e231 = phi_767_;
            if _e231 {
                continue;
            }
            let _e232 = c_2;
            (*outCascade) = _e232;
            let _e233 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e233).y;
            let _e236 = p;
            let _e240 = edge;
            texel = ((_e236.xy + vec2(1f)) * (0.5f * f32(_e240)));
            let _e244 = texel;
            let _e245 = vec2<i32>(_e244);
            let _e246 = c_2;
            let _e249 = vec3<i32>(_e245.x, _e245.y, _e246);
            let _e255 = textureLoad(shadowMap, vec2<i32>(_e249.x, _e249.y), i32(_e249.z), 0i);
            world_1 = _e255.x;
            let _e257 = texel;
            let _e260 = vec2<i32>((_e257 - vec2(0.5f)));
            let _e261 = c_2;
            let _e265 = edge;
            q_1 = (vec3<i32>(_e260.x, _e260.y, _e261) + vec3<i32>(_e265, 0i, 0i));
            let _e268 = texel;
            f_1 = fract((_e268 - vec2(0.5f)));
            let _e272 = c_2;
            let _e273 = c_2;
            bias_3 = ((1.5f + (f32((_e272 * _e273)) * 2f)) / 8192f);
            let _e279 = q_1;
            param_30 = _e279;
            let _e280 = f_1;
            param_31 = _e280;
            let _e281 = world_1;
            param_32 = _e281;
            let _e283 = p[2u];
            param_33 = _e283;
            let _e284 = bias_3;
            param_34 = _e284;
            let _e285 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e285;
            let _e288 = unnamed.cascadeSplits[3u];
            if (_e288 <= 0f) {
                let _e290 = opaque_1;
                return _e290;
            }
            let _e291 = q_1;
            let _e292 = edge;
            param_35 = (_e291 + vec3<i32>(_e292, 0i, 0i));
            let _e295 = f_1;
            param_36 = _e295;
            let _e296 = world_1;
            param_37 = _e296;
            let _e298 = p[2u];
            param_38 = _e298;
            let _e299 = bias_3;
            param_39 = _e299;
            let _e300 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e300;
            let _e301 = opaque_1;
            param_40 = _e301;
            let _e302 = shell_1;
            param_41 = _e302;
            let _e303 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e303;
        } else {
            break;
        }
        continuing {
            let _e304 = c_2;
            c_2 = (_e304 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e180 = (*rgb);
    let _e181 = shadowData_1;
    param_42 = _e181.xyz;
    let _e184 = shadowData_1[3u];
    param_43 = _e184;
    let _e185 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e186 = param_44;
    ignoredCascade = _e186;
    return (_e180 * _e185);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e175 = (*staticLighting);
    return (_e175 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    param_45 = lightmap_slot;
    let _e180 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e180) {
        let _e182 = (*rgb_1);
        return _e182;
    }
    if override_type_3_ {
        let _e183 = (*rgb_1);
        param_46 = _e183;
        let _e184 = frag_tex_coord0_1;
        param_47 = _e184;
        let _e185 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e185;
    }
    if override_type_3_1 {
        let _e186 = (*rgb_1);
        param_48 = _e186;
        let _e187 = frag_tex_coord1_1;
        param_49 = _e187;
        let _e188 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e188;
    }
    let _e189 = (*rgb_1);
    return _e189;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e177 = (*rgb_2);
    let _e180 = unnamed.worldLightParams[0u];
    boosted = (_e177 * _e180);
    let _e183 = boosted[0u];
    let _e185 = boosted[1u];
    let _e187 = boosted[2u];
    peak = max(_e183, max(_e185, _e187));
    let _e190 = peak;
    if (_e190 > 1f) {
        let _e192 = peak;
        let _e193 = boosted;
        boosted = (_e193 / vec3(_e192));
    }
    let _e196 = boosted;
    return _e196;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e178 = (*c_3);
    (*c_3) = max(_e178, vec3<f32>(0f, 0f, 0f));
    let _e180 = (*c_3);
    cutoff = (_e180 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e182 = (*c_3);
    lo = (_e182 / vec3(12.92f));
    let _e185 = (*c_3);
    hi = pow(((_e185 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e190 = hi;
    let _e191 = lo;
    let _e192 = cutoff;
    return mix(_e190, _e191, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e192));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e180 = (*role);
    let _e182 = (*role);
    let _e187 = unnamed.packed_indices[(_e180 / 4u)][(_e182 % 4u)];
    let _e190 = (*role);
    let _e192 = (*role);
    let _e197 = unnamed.packed_indices[(_e190 / 4u)][(_e192 % 4u)];
    let _e202 = (*uv);
    let _e203 = textureSample(wired_bindless_images[(_e187 & 4095u)], wired_bindless_samplers[((_e197 >> bitcast<u32>(12i)) & 255u)], _e202);
    c_4 = _e203;
    let _e204 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e204))) == 0i) {
        let _e209 = c_4;
        param_50 = _e209.xyz;
        let _e211 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_4[0u] = _e211.x;
        c_4[1u] = _e211.y;
        c_4[2u] = _e211.z;
    }
    let _e218 = (*slot);
    if (lightmap_slot == (_e218 + 1i)) {
        let _e221 = c_4;
        param_51 = _e221.xyz;
        let _e223 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_4[0u] = _e223.x;
        c_4[1u] = _e223.y;
        c_4[2u] = _e223.z;
    }
    let _e230 = c_4;
    return _e230;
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
    var phi_1280_: bool;

    let _e242 = (*lower);
    lo_1 = _e242.xyz;
    let _e244 = (*upper);
    hi_1 = _e244.xyz;
    let _e246 = (*ray);
    let _e249 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e246)) / max(abs(_e249), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e253 = lo_1;
    let _e254 = (*eye);
    let _e256 = inv;
    a_1 = ((_e253 - _e254) * _e256);
    let _e258 = hi_1;
    let _e259 = (*eye);
    let _e261 = inv;
    b_1 = ((_e258 - _e259) * _e261);
    let _e263 = a_1;
    let _e264 = b_1;
    nearT = min(_e263, _e264);
    let _e266 = a_1;
    let _e267 = b_1;
    farT = max(_e266, _e267);
    let _e270 = nearT[0u];
    let _e272 = nearT[1u];
    let _e274 = nearT[2u];
    enter = max(0f, max(_e270, max(_e272, _e274)));
    let _e279 = farT[0u];
    let _e281 = farT[1u];
    let _e283 = farT[2u];
    leave = min(1f, min(_e279, min(_e281, _e283)));
    let _e287 = leave;
    let _e288 = enter;
    if (_e287 <= _e288) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e291 = (*lower)[3u];
    let _e293 = scale;
    p_1 = floor((vec4(_e291) / _e293));
    let _e297 = (*upper)[3u];
    let _e299 = scale;
    q_2 = floor((vec4(_e297) / _e299));
    let _e302 = p_1;
    let _e303 = p_1;
    p_1 = ((_e302 - (floor((_e303 / vec4(64f))) * 64f)) / vec4(63f));
    let _e311 = q_2;
    let _e312 = q_2;
    q_2 = ((_e311 - (floor((_e312 / vec4(64f))) * 64f)) / vec4(63f));
    let _e320 = hi_1;
    let _e321 = lo_1;
    extent = ((_e320 - _e321) + vec3<f32>(0f, 0f, 128f));
    let _e324 = lo_1;
    let _e325 = p_1;
    let _e327 = extent;
    lightA = (_e324 + (_e325.xyz * _e327));
    let _e330 = lo_1;
    let _e331 = q_2;
    let _e333 = extent;
    lightB = (_e330 + (_e331.xyz * _e333));
    let _e337 = hi_1[2u];
    let _e339 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e337 - _e339) * 0.4f)));
    let _e344 = (*ray);
    distanceToSurface = max(length(_e344), 0.0001f);
    let _e347 = (*ray);
    let _e348 = distanceToSurface;
    direction = (_e347 / vec3(_e348));
    let _e351 = leave;
    let _e352 = enter;
    strideT = ((_e351 - _e352) * 0.25f);
    let _e355 = distanceToSurface;
    let _e356 = strideT;
    let _e358 = (*extinction);
    stepStops = ((_e355 * _e356) * _e358);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e360 = lo_1;
    let _e361 = (*lamp);
    let _e364 = (*lamp)[3u];
    gridLo = max(_e360, (_e361.xyz - vec3(_e364)));
    let _e368 = hi_1;
    let _e369 = (*lamp);
    let _e372 = (*lamp)[3u];
    gridHi = min(_e368, (_e369.xyz + vec3(_e372)));
    let _e376 = gridHi;
    let _e377 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e376 - _e377), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e381 = i;
        if (_e381 < 4i) {
            let _e383 = (*eye);
            let _e384 = (*ray);
            let _e385 = enter;
            let _e386 = i;
            let _e389 = strideT;
            pos = (_e383 + (_e384 * (_e385 + ((f32(_e386) + 0.5f) * _e389))));
            let _e395 = hi_1[2u];
            let _e397 = pos[2u];
            height = max((_e395 - _e397), 0f);
            let _e400 = pos;
            fold = sin(dot(_e400, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e403 = fold;
            let _e404 = pos;
            let _e406 = fold;
            strata = (_e403 * sin((dot(_e404, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e406)));
            let _e410 = height;
            let _e411 = strata;
            layer = max(0f, (_e410 * (1f + (0.32f * _e411))));
            let _e416 = edge_1;
            let _e417 = layer;
            let _e419 = height;
            let _e425 = strata;
            density = ((smoothstep(0f, _e416, _e417) * (0.78f + (0.42f * min((_e419 / 64f), 1f)))) * (1f + (0.22f * _e425)));
            let _e429 = transmission;
            let _e430 = stepStops;
            let _e432 = density;
            nextT = (_e429 * exp2((-(_e430) * _e432)));
            let _e436 = lightA;
            let _e437 = pos;
            da = (_e436 - _e437);
            let _e439 = lightB;
            let _e440 = pos;
            db = (_e439 - _e440);
            let _e442 = da;
            let _e443 = da;
            fallA = (16384f / (16384f + dot(_e442, _e443)));
            let _e447 = db;
            let _e448 = db;
            fallB = (16384f / (16384f + dot(_e447, _e448)));
            let _e453 = p_1[3u];
            let _e454 = fallA;
            let _e456 = direction;
            let _e457 = da;
            let _e460 = fallA;
            let _e467 = q_2[3u];
            let _e468 = fallB;
            let _e470 = direction;
            let _e471 = db;
            let _e474 = fallB;
            direct = (((_e453 * _e454) * (1f + (((0.65f * dot(_e456, _e457)) * sqrt(_e460)) / 128f))) + ((_e467 * _e468) * (1f + (((0.65f * dot(_e470, _e471)) * sqrt(_e474)) / 128f))));
            let _e482 = p_1[3u];
            let _e484 = q_2[3u];
            let _e488 = direct;
            source = ((1f - (0.12f * max(_e482, _e484))) + (1.1f * _e488));
            let _e491 = transmission;
            let _e492 = nextT;
            let _e494 = source;
            let _e496 = scatter;
            scatter = (_e496 + ((_e491 - _e492) * _e494));
            let _e498 = (*lamp);
            let _e500 = pos;
            toLamp = (_e498.xyz - _e500);
            let _e502 = toLamp;
            let _e503 = toLamp;
            d2_ = dot(_e502, _e503);
            let _e506 = (*lamp)[3u];
            let _e507 = (_e506 > 0f);
            phi_1280_ = _e507;
            if _e507 {
                let _e508 = d2_;
                let _e510 = (*lamp)[3u];
                let _e512 = (*lamp)[3u];
                phi_1280_ = (_e508 < (_e510 * _e512));
            }
            let _e516 = phi_1280_;
            if _e516 {
                let _e517 = pos;
                let _e518 = gridLo;
                let _e520 = gridScale;
                uv_1 = clamp((((_e517 - _e518) * _e520) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e524 = uv_1;
                cell = min(floor(_e524), vec3<f32>(6f, 6f, 1f));
                let _e527 = uv_1;
                let _e528 = cell;
                w = (_e527 - _e528);
                let _e531 = cell[0u];
                x_1 = i32(_e531);
                let _e533 = x_1;
                if (_e533 < 4i) {
                    let _e535 = x_1;
                    let _e538 = (*maskA)[(_e535 & 3i)];
                    local = _e538;
                } else {
                    let _e539 = x_1;
                    let _e542 = (*maskB)[(_e539 & 3i)];
                    local = _e542;
                }
                let _e543 = local;
                a0_ = _e543;
                let _e544 = x_1;
                if (_e544 < 3i) {
                    let _e546 = x_1;
                    let _e550 = (*maskA)[((_e546 + 1i) & 3i)];
                    local_1 = _e550;
                } else {
                    let _e551 = x_1;
                    let _e555 = (*maskB)[((_e551 + 1i) & 3i)];
                    local_1 = _e555;
                }
                let _e556 = local_1;
                a1_ = _e556;
                let _e557 = a0_;
                let _e558 = a1_;
                let _e559 = a0_;
                let _e560 = a1_;
                let _e563 = cell[1u];
                let _e566 = cell[2u];
                packedBits = ((vec4<f32>(_e557, _e558, _e559, _e560) * exp2((-(_e563) - (8f * _e566)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e572 = packedBits;
                bits = floor(_e572);
                let _e574 = bits;
                shifted = floor((_e574 * 0.5f));
                let _e577 = bits;
                let _e578 = shifted;
                let _e581 = shifted;
                let _e582 = shifted;
                let _e588 = w[1u];
                vis = mix((_e577 - (_e578 * 2f)), (_e581 - (floor((_e582 * 0.5f)) * 2f)), vec4(_e588));
                let _e591 = vis;
                let _e593 = vis;
                let _e596 = w[0u];
                slices = mix(_e591.xz, _e593.yw, vec2(_e596));
                let _e600 = slices[0u];
                let _e602 = slices[1u];
                let _e604 = w[2u];
                visibility = mix(_e600, _e602, _e604);
                let _e606 = d2_;
                let _e608 = (*lamp)[3u];
                let _e610 = (*lamp)[3u];
                radial = (1f - (_e606 / (_e608 * _e610)));
                let _e614 = direction;
                let _e615 = toLamp;
                let _e617 = d2_;
                mu = (dot(_e614, _e615) / sqrt((_e617 + 64f)));
                let _e621 = mu;
                denom = (1.2025f - (0.9f * _e621));
                let _e624 = denom;
                let _e625 = denom;
                phase = (0.7975f / (_e624 * sqrt(_e625)));
                let _e629 = transmission;
                let _e630 = nextT;
                let _e632 = visibility;
                let _e634 = radial;
                let _e636 = radial;
                let _e638 = phase;
                let _e640 = shaft;
                shaft = (_e640 + (((((_e629 - _e630) * _e632) * _e634) * _e636) * _e638));
            }
            let _e642 = nextT;
            transmission = _e642;
            continue;
        } else {
            break;
        }
        continuing {
            let _e643 = i;
            i = (_e643 + 1i);
        }
    }
    let _e645 = transmission;
    let _e646 = scatter;
    let _e647 = shaft;
    return vec3<f32>(_e645, _e646, _e647);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;
    var param_54: vec4<f32>;
    var param_55: vec4<f32>;
    var param_56: f32;
    var param_57: vec4<f32>;
    var param_58: vec4<f32>;
    var param_59: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_60: u32;
    var param_61: vec2<f32>;
    var param_62: i32;
    var sampledColor1_: vec4<f32>;
    var param_63: u32;
    var param_64: vec2<f32>;
    var param_65: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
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
    var phi_1738_: bool;
    var phi_1812_: bool;

    let _e214 = unnamed.fogEyeT[3u];
    if (_e214 > 0f) {
        let _e216 = fog_tex_coord_1;
        let _e218 = unnamed.fogEyeT;
        let _e222 = unnamed.fogEyeT;
        param_52 = _e222.xyz;
        param_53 = (_e216 - _e218.xyz);
        let _e225 = unnamed.fogDistanceVector;
        param_54 = _e225;
        let _e227 = unnamed.fogDepthVector;
        param_55 = _e227;
        let _e230 = unnamed.fogEyeT[3u];
        param_56 = _e230;
        let _e232 = unnamed.fogLamp;
        param_57 = _e232;
        let _e234 = unnamed.fogMaskA;
        param_58 = _e234;
        let _e236 = unnamed.fogMaskB;
        param_59 = _e236;
        let _e237 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57), (&param_58), (&param_59));
        transfer = _e237;
        let _e239 = transfer[0u];
        opacity = (1f - _e239);
        let _e242 = unnamed.fogColor;
        let _e245 = transfer[1u];
        let _e248 = unnamed.fogRgb;
        let _e251 = transfer[2u];
        let _e254 = opacity;
        let _e257 = (((_e242.xyz * _e245) + (_e248.xyz * _e251)) / vec3(max(_e254, 0.000001f)));
        let _e258 = opacity;
        let _e261 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e257.x, _e257.y, _e257.z, (_e258 * _e261));
    } else {
        let _e270 = unnamed.packed_indices[0i][3u];
        let _e276 = unnamed.packed_indices[0i][3u];
        let _e281 = fog_tex_coord_1;
        let _e283 = textureSample(wired_bindless_images[(_e270 & 4095u)], wired_bindless_samplers[((_e276 >> bitcast<u32>(12i)) & 255u)], _e281.xy);
        let _e285 = unnamed.fogColor;
        fog = (_e283 * _e285);
    }
    param_60 = 0u;
    let _e287 = frag_tex_coord0_1;
    param_61 = _e287;
    param_62 = 0i;
    let _e288 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_60), (&param_61), (&param_62));
    sampledColor0_ = _e288;
    param_63 = 1u;
    let _e289 = frag_tex_coord1_1;
    param_64 = _e289;
    param_65 = 1i;
    let _e290 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor1_ = _e290;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e295 = sampledColor0_;
    let _e296 = frag_color;
    color0_ = (_e295 * _e296);
    if override_type_3_2 {
        let _e298 = sampledColor1_;
        color1_ = _e298;
        let _e299 = color0_;
        let _e301 = color1_;
        let _e303 = (_e299.xyz + _e301.xyz);
        let _e305 = color0_[3u];
        let _e307 = color1_[3u];
        base = vec4<f32>(_e303.x, _e303.y, _e303.z, (_e305 * _e307));
    } else {
        if override_type_3_3 {
            let _e313 = sampledColor1_;
            let _e314 = frag_color;
            color1_1 = (_e313 * _e314);
            let _e316 = color0_;
            let _e318 = color1_1;
            let _e320 = (_e316.xyz + _e318.xyz);
            let _e322 = color0_[3u];
            let _e324 = color1_1[3u];
            base = vec4<f32>(_e320.x, _e320.y, _e320.z, (_e322 * _e324));
        } else {
            let _e330 = sampledColor1_;
            let _e331 = frag_color;
            color1_2 = (_e330 * _e331);
            let _e333 = color0_;
            let _e335 = color1_2;
            let _e337 = (_e333.xyz * _e335.xyz);
            base[0u] = _e337.x;
            base[1u] = _e337.y;
            base[2u] = _e337.z;
            let _e345 = color0_[3u];
            let _e347 = color1_2[3u];
            base[3u] = (_e345 * _e347);
        }
    }
    let _e350 = base;
    param_66 = _e350.xyz;
    let _e352 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_66));
    base[0u] = _e352.x;
    base[1u] = _e352.y;
    base[2u] = _e352.z;
    phi_1738_ = override_type_3_4;
    if override_type_3_4 {
        let _e360 = unnamed.worldLightParams;
        phi_1738_ = any((_e360.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e365 = phi_1738_;
    if _e365 {
        let _e368 = unnamed.worldLightParams[1u];
        wetness = clamp(_e368, 0f, 1f);
        let _e372 = unnamed.worldLightParams[2u];
        frost = clamp(_e372, 0f, 1f);
        let _e374 = base;
        luminance = dot(_e374.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e377 = wetness;
        let _e379 = base;
        let _e381 = (_e379.xyz * mix(1f, 0.82f, _e377));
        base[0u] = _e381.x;
        base[1u] = _e381.y;
        base[2u] = _e381.z;
        let _e388 = base;
        let _e390 = luminance;
        let _e392 = luminance;
        let _e394 = luminance;
        let _e396 = frost;
        let _e399 = mix(_e388.xyz, vec3<f32>((_e390 * 0.88f), (_e392 * 0.94f), _e394), vec3((_e396 * 0.55f)));
        base[0u] = _e399.x;
        base[1u] = _e399.y;
        base[2u] = _e399.z;
    }
    let _e408 = unnamed.materialFactors[0u];
    if (_e408 >= 0f) {
        let _e411 = unnamed.materialBaseColor;
        let _e412 = base;
        base = (_e412 * _e411);
    }
    let _e417 = unnamed.packed_indices[2i][3u];
    let _e419 = ((_e417 != 0u) && override_type_3_5);
    phi_1812_ = _e419;
    if _e419 {
        let _e420 = textureDimensions(gtaoMap, 0i);
        phi_1812_ = (vec2<i32>(_e420).x > 8i);
    }
    let _e425 = phi_1812_;
    if _e425 {
        let _e426 = sampledColor0_;
        tint_1 = _e426.xyz;
        if override_type_3_6 {
            let _e428 = sampledColor1_;
            tint_1 = _e428.xyz;
        }
        let _e430 = sampledColor0_;
        baked_1 = _e430.xyz;
        if override_type_3_7 {
            let _e432 = sampledColor1_;
            baked_1 = _e432.xyz;
        }
        let _e434 = gl_FragCoord_1;
        let _e437 = textureLoad(gtaoMap, vec2<i32>(_e434.xy), 0i);
        let _e438 = tint_1;
        param_67 = _e438;
        let _e439 = baked_1;
        param_68 = _e439;
        param_69 = _e437.xy;
        let _e442 = gl_FragCoord_1[3u];
        param_70 = _e442;
        let _e443 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_67), (&param_68), (&param_69), (&param_70));
        let _e444 = base;
        let _e446 = (_e444.xyz * _e443);
        base[0u] = _e446.x;
        base[1u] = _e446.y;
        base[2u] = _e446.z;
    }
    let _e453 = color0_;
    let _e456 = unnamed.emissionRadiance;
    let _e459 = base;
    let _e461 = (_e459.xyz + (_e453.xyz * _e456.xyz));
    base[0u] = _e461.x;
    base[1u] = _e461.y;
    base[2u] = _e461.z;
    let _e468 = wired_advanced_fog_enabled_u0028_();
    if _e468 {
        let _e469 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e469;
        if override_type_3_8 {
            let _e470 = fogAmount;
            let _e472 = base;
            let _e474 = (_e472.xyz * (1f - _e470));
            base[0u] = _e474.x;
            base[1u] = _e474.y;
            base[2u] = _e474.z;
        } else {
            if override_type_3_9 {
                let _e481 = fogAmount;
                let _e483 = base;
                base = (_e483 * (1f - _e481));
            } else {
                if override_type_3_10 {
                    let _e485 = fogAmount;
                    let _e488 = base[3u];
                    base[3u] = (_e488 * (1f - _e485));
                } else {
                    let _e491 = base;
                    let _e494 = unnamed.advancedFogColorDensity;
                    let _e496 = fogAmount;
                    let _e498 = mix(_e491.xyz, _e494.xyz, vec3(_e496));
                    base[0u] = _e498.x;
                    base[1u] = _e498.y;
                    base[2u] = _e498.z;
                }
            }
        }
    } else {
        if override_type_3_11 {
            let _e505 = base;
            let _e508 = fog[3u];
            let _e510 = (_e505.xyz * (1f - _e508));
            base[0u] = _e510.x;
            base[1u] = _e510.y;
            base[2u] = _e510.z;
        } else {
            if override_type_3_12 {
                let _e517 = base;
                let _e519 = fog[3u];
                base = (_e517 * (1f - _e519));
            } else {
                if override_type_3_13 {
                    let _e523 = base[3u];
                    let _e525 = fog[3u];
                    base[3u] = (_e523 * (1f - _e525));
                } else {
                    let _e529 = base;
                    let _e530 = fog;
                    let _e532 = fog[3u];
                    base = mix(_e529, _e530, vec4(_e532));
                }
            }
        }
    }
    if override_type_3_14 {
        let _e536 = base[3u];
        if (_e536 == 0f) {
            discard;
        }
    } else {
        if override_type_3_15 {
            let _e538 = base;
            let _e540 = base;
            if (dot(_e538.xyz, _e540.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e544 = base;
    out_color = _e544;
    param_71 = 1f;
    let _e545 = base;
    param_72 = _e545;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_71), (&param_72));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
