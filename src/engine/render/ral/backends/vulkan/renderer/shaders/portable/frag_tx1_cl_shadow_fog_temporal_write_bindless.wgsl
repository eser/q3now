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
@id(10) override acff: i32 = 0i;
override override_type_3_14: bool = (acff == 1i);
override override_type_3_15: bool = (acff == 2i);
override override_type_3_16: bool = (acff == 3i);
override override_type_3_17: bool = (acff == 1i);
override override_type_3_18: bool = (acff == 2i);
override override_type_3_19: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_20: bool = (discard_mode == 1i);
override override_type_3_21: bool = (discard_mode == 2i);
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
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_149_: bool;

    let _e181 = (*value);
    let _e182 = (*value);
    let _e184 = all((_e181 == _e182));
    phi_149_ = _e184;
    if _e184 {
        let _e185 = (*value);
        phi_149_ = all((abs(_e185) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e190 = phi_149_;
    return _e190;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_134_: bool;

    let _e181 = (*value_1);
    let _e182 = (*value_1);
    let _e184 = all((_e181 == _e182));
    phi_134_ = _e184;
    if _e184 {
        let _e185 = (*value_1);
        phi_134_ = all((abs(_e185) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e190 = phi_134_;
    return _e190;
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
    let _e192 = temporalOutcome_1;
    let _e193 = (_e192 != 1u);
    phi_173_ = _e193;
    if !(_e193) {
        let _e195 = temporalCurrentClip_1;
        param = _e195;
        let _e196 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_173_ = !(_e196);
    }
    let _e199 = phi_173_;
    phi_182_ = _e199;
    if !(_e199) {
        let _e201 = temporalPreviousClip_1;
        param_1 = _e201;
        let _e202 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_182_ = !(_e202);
    }
    let _e205 = phi_182_;
    phi_192_ = _e205;
    if !(_e205) {
        let _e208 = temporalCurrentClip_1[3u];
        phi_192_ = (_e208 <= 0.000001f);
    }
    let _e211 = phi_192_;
    phi_199_ = _e211;
    if !(_e211) {
        let _e214 = temporalPreviousClip_1[3u];
        phi_199_ = (_e214 <= 0.000001f);
    }
    let _e217 = phi_199_;
    if _e217 {
        return;
    }
    let _e218 = temporalCurrentClip_1;
    let _e221 = temporalCurrentClip_1[3u];
    currentNdc = (_e218.xy / vec2(_e221));
    let _e224 = temporalPreviousClip_1;
    let _e227 = temporalPreviousClip_1[3u];
    previousNdc = (_e224.xy / vec2(_e227));
    let _e230 = currentNdc;
    param_2 = _e230;
    let _e231 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e232 = !(_e231);
    phi_228_ = _e232;
    if !(_e232) {
        let _e234 = previousNdc;
        param_3 = _e234;
        let _e235 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_228_ = !(_e235);
    }
    let _e238 = phi_228_;
    if _e238 {
        return;
    }
    let _e239 = currentNdc;
    currentUv = ((_e239 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e242 = previousNdc;
    previousUv = ((_e242 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e245 = currentUv;
    let _e246 = previousUv;
    velocity = (_e245 - _e246);
    let _e248 = velocity;
    param_4 = _e248;
    let _e249 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e249) {
        return;
    }
    let _e251 = velocity;
    out_temporal_velocity = _e251;
    let _e252 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e252, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e183 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e183 + 0.5f));
    let _e188 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e190 = fogType;
    let _e193 = fogType;
    return (((_e188 > 0.5f) && (_e190 >= 1i)) && (_e193 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e183 = wired_advanced_fog_enabled_u0028_();
    if !(_e183) {
        return 0f;
    }
    let _e186 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e186, 0.000001f));
    let _e191 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e191 + 0.5f));
    let _e194 = fogType_1;
    if (_e194 == 1i) {
        let _e198 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e198 <= 0f) {
            return 0f;
        }
        let _e200 = viewDepth;
        let _e203 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e200 / _e203), 0f, 1f);
    }
    let _e208 = unnamed.advancedFogColorDensity[3u];
    let _e210 = viewDepth;
    opticalDepth = (max(_e208, 0f) * _e210);
    let _e212 = fogType_1;
    if (_e212 == 2i) {
        let _e214 = opticalDepth;
        return clamp((1f - exp(-(_e214))), 0f, 1f);
    }
    let _e219 = opticalDepth;
    let _e220 = opticalDepth;
    return clamp((1f - exp(-((_e219 * _e220)))), 0f, 1f);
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

    let _e193 = (*hist)[1u];
    let _e194 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e193 * _e194) - 1f))));
    let _e201 = (*hist)[0u];
    raw = clamp(_e201, 0f, 1f);
    let _e203 = raw;
    let _e204 = raw;
    let _e208 = confidence;
    v = mix(1f, (_e203 * (0.35f + (0.65f * _e204))), _e208);
    let _e210 = (*tint);
    c = clamp(_e210, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e212 = c;
    let _e215 = v;
    let _e217 = c;
    let _e221 = v;
    let _e223 = c;
    let _e227 = v;
    bounce = (((((((((_e212 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e215) - (_e217 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e221) + (_e223 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e227);
    let _e229 = (*baked);
    light = dot(_e229, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e231 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e231)));
    let _e235 = weight;
    let _e237 = v;
    let _e239 = v;
    gain = (1f - (((0.72f * _e235) * _e237) * (1f - _e239)));
    let _e243 = gain;
    let _e244 = bounce;
    let _e245 = v;
    let _e248 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e244, vec3(_e245), vec3<f32>(1f, 1f, 1f)), vec3(_e248)) * _e243);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e183 = (*shell);
    filtered = (1f + ((_e183 - 1f) * 0.35f));
    let _e187 = (*opaque);
    let _e188 = filtered;
    let _e190 = (*opaque);
    let _e191 = filtered;
    return select(_e191, _e190, (_e187 < _e188));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_508_: bool;

    let _e186 = (*receiver);
    let _e187 = (*bias);
    z = (_e186 - _e187);
    let _e189 = (*modelDepth);
    let _e190 = z;
    let _e191 = (_e189 >= _e190);
    phi_508_ = _e191;
    if !(_e191) {
        let _e193 = (*worldDepth);
        let _e194 = (*modelDepth);
        let _e196 = (*worldDepth);
        let _e197 = z;
        phi_508_ = ((_e193 > _e194) && (_e196 < _e197));
    }
    let _e201 = phi_508_;
    if _e201 {
        return 1f;
    }
    let _e202 = (*receiver);
    let _e203 = (*modelDepth);
    gap = ((_e202 - _e203) * 8192f);
    let _e206 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e206)));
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

    let _e216 = (*receiver_1);
    let _e217 = (*bias_1);
    z_1 = (_e216 - _e217);
    let _e219 = (*d00_);
    let _e220 = (*d10_);
    let _e222 = (*d01_);
    let _e223 = (*d11_);
    let _e226 = z_1;
    if (min(min(_e219, _e220), min(_e222, _e223)) >= _e226) {
        return 1f;
    }
    let _e228 = (*worldDepth_1);
    param_5 = _e228;
    let _e229 = (*d00_);
    param_6 = _e229;
    let _e230 = (*receiver_1);
    param_7 = _e230;
    let _e231 = (*bias_1);
    param_8 = _e231;
    let _e232 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e232;
    let _e233 = (*worldDepth_1);
    param_9 = _e233;
    let _e234 = (*d10_);
    param_10 = _e234;
    let _e235 = (*receiver_1);
    param_11 = _e235;
    let _e236 = (*bias_1);
    param_12 = _e236;
    let _e237 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e237;
    let _e238 = (*worldDepth_1);
    param_13 = _e238;
    let _e239 = (*d01_);
    param_14 = _e239;
    let _e240 = (*receiver_1);
    param_15 = _e240;
    let _e241 = (*bias_1);
    param_16 = _e241;
    let _e242 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e242;
    let _e243 = (*worldDepth_1);
    param_17 = _e243;
    let _e244 = (*d11_);
    param_18 = _e244;
    let _e245 = (*receiver_1);
    param_19 = _e245;
    let _e246 = (*bias_1);
    param_20 = _e246;
    let _e247 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e247;
    let _e248 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e248);
    let _e250 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e250);
    let _e252 = a;
    let _e253 = b;
    let _e254 = a;
    let _e256 = (*x);
    row0_ = (_e252 + ((_e253 - _e254) * _e256));
    let _e259 = c_1;
    let _e260 = d;
    let _e261 = c_1;
    let _e263 = (*x);
    row1_ = (_e259 + ((_e260 - _e261) * _e263));
    let _e266 = row0_;
    let _e267 = row1_;
    let _e268 = row0_;
    let _e270 = (*y);
    mean = (_e266 + ((_e267 - _e268) * _e270));
    let _e273 = a;
    let _e274 = a;
    let _e276 = b;
    let _e277 = b;
    let _e279 = a;
    let _e280 = a;
    let _e283 = (*x);
    sq0_ = ((_e273 * _e274) + (((_e276 * _e277) - (_e279 * _e280)) * _e283));
    let _e286 = c_1;
    let _e287 = c_1;
    let _e289 = d;
    let _e290 = d;
    let _e292 = c_1;
    let _e293 = c_1;
    let _e296 = (*x);
    sq1_ = ((_e286 * _e287) + (((_e289 * _e290) - (_e292 * _e293)) * _e296));
    let _e299 = sq0_;
    let _e300 = sq1_;
    let _e301 = sq0_;
    let _e303 = (*y);
    let _e306 = mean;
    let _e307 = mean;
    variance = ((_e299 + ((_e300 - _e301) * _e303)) - (_e306 * _e307));
    let _e310 = mean;
    let _e311 = variance;
    return (_e310 - (1.75f * _e311));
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

    let _e194 = (*q);
    let _e200 = textureLoad(shadowMap, vec2<i32>(_e194.x, _e194.y), i32(_e194.z), 0i);
    let _e201 = (*q);
    let _e202 = (_e201 + vec3<i32>(1i, 0i, 0i));
    let _e208 = textureLoad(shadowMap, vec2<i32>(_e202.x, _e202.y), i32(_e202.z), 0i);
    let _e209 = (*q);
    let _e210 = (_e209 + vec3<i32>(0i, 1i, 0i));
    let _e216 = textureLoad(shadowMap, vec2<i32>(_e210.x, _e210.y), i32(_e210.z), 0i);
    let _e217 = (*q);
    let _e218 = (_e217 + vec3<i32>(1i, 1i, 0i));
    let _e224 = textureLoad(shadowMap, vec2<i32>(_e218.x, _e218.y), i32(_e218.z), 0i);
    let _e225 = (*world);
    param_21 = _e225;
    param_22 = _e200.x;
    param_23 = _e208.x;
    param_24 = _e216.x;
    param_25 = _e224.x;
    let _e231 = (*f)[0u];
    param_26 = _e231;
    let _e233 = (*f)[1u];
    param_27 = _e233;
    let _e234 = (*z_2);
    param_28 = _e234;
    let _e235 = (*bias_2);
    param_29 = _e235;
    let _e236 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e236;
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
        let _e205 = c_2;
        if (_e205 < 3i) {
            let _e207 = c_2;
            let _e210 = unnamed.cascadeMVP[_e207];
            let _e211 = (*worldPos);
            p = (_e210 * vec4<f32>(_e211.x, _e211.y, _e211.z, 1f)).xyz;
            let _e219 = p[0u];
            let _e222 = p[1u];
            let _e225 = (max(abs(_e219), abs(_e222)) >= 0.99f);
            phi_760_ = _e225;
            if !(_e225) {
                let _e228 = p[2u];
                phi_760_ = (_e228 <= 0f);
            }
            let _e231 = phi_760_;
            phi_767_ = _e231;
            if !(_e231) {
                let _e234 = p[2u];
                phi_767_ = (_e234 >= 1f);
            }
            let _e237 = phi_767_;
            if _e237 {
                continue;
            }
            let _e238 = c_2;
            (*outCascade) = _e238;
            let _e239 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e239).y;
            let _e242 = p;
            let _e246 = edge;
            texel = ((_e242.xy + vec2(1f)) * (0.5f * f32(_e246)));
            let _e250 = texel;
            let _e251 = vec2<i32>(_e250);
            let _e252 = c_2;
            let _e255 = vec3<i32>(_e251.x, _e251.y, _e252);
            let _e261 = textureLoad(shadowMap, vec2<i32>(_e255.x, _e255.y), i32(_e255.z), 0i);
            world_1 = _e261.x;
            let _e263 = texel;
            let _e266 = vec2<i32>((_e263 - vec2(0.5f)));
            let _e267 = c_2;
            let _e271 = edge;
            q_1 = (vec3<i32>(_e266.x, _e266.y, _e267) + vec3<i32>(_e271, 0i, 0i));
            let _e274 = texel;
            f_1 = fract((_e274 - vec2(0.5f)));
            let _e278 = c_2;
            let _e279 = c_2;
            bias_3 = ((1.5f + (f32((_e278 * _e279)) * 2f)) / 8192f);
            let _e285 = q_1;
            param_30 = _e285;
            let _e286 = f_1;
            param_31 = _e286;
            let _e287 = world_1;
            param_32 = _e287;
            let _e289 = p[2u];
            param_33 = _e289;
            let _e290 = bias_3;
            param_34 = _e290;
            let _e291 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e291;
            let _e294 = unnamed.cascadeSplits[3u];
            if (_e294 <= 0f) {
                let _e296 = opaque_1;
                return _e296;
            }
            let _e297 = q_1;
            let _e298 = edge;
            param_35 = (_e297 + vec3<i32>(_e298, 0i, 0i));
            let _e301 = f_1;
            param_36 = _e301;
            let _e302 = world_1;
            param_37 = _e302;
            let _e304 = p[2u];
            param_38 = _e304;
            let _e305 = bias_3;
            param_39 = _e305;
            let _e306 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e306;
            let _e307 = opaque_1;
            param_40 = _e307;
            let _e308 = shell_1;
            param_41 = _e308;
            let _e309 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e309;
        } else {
            break;
        }
        continuing {
            let _e310 = c_2;
            c_2 = (_e310 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e186 = (*rgb);
    let _e187 = shadowData_1;
    param_42 = _e187.xyz;
    let _e190 = shadowData_1[3u];
    param_43 = _e190;
    let _e191 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e192 = param_44;
    ignoredCascade = _e192;
    return (_e186 * _e191);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e181 = (*staticLighting);
    return (_e181 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    param_45 = lightmap_slot;
    let _e186 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e186) {
        let _e188 = (*rgb_1);
        return _e188;
    }
    if override_type_3_ {
        let _e189 = (*rgb_1);
        param_46 = _e189;
        let _e190 = frag_tex_coord0_1;
        param_47 = _e190;
        let _e191 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e191;
    }
    if override_type_3_1 {
        let _e192 = (*rgb_1);
        param_48 = _e192;
        let _e193 = frag_tex_coord1_1;
        param_49 = _e193;
        let _e194 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e194;
    }
    let _e195 = (*rgb_1);
    return _e195;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e183 = (*rgb_2);
    let _e186 = unnamed.worldLightParams[0u];
    boosted = (_e183 * _e186);
    let _e189 = boosted[0u];
    let _e191 = boosted[1u];
    let _e193 = boosted[2u];
    peak = max(_e189, max(_e191, _e193));
    let _e196 = peak;
    if (_e196 > 1f) {
        let _e198 = peak;
        let _e199 = boosted;
        boosted = (_e199 / vec3(_e198));
    }
    let _e202 = boosted;
    return _e202;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e184 = (*c_3);
    (*c_3) = max(_e184, vec3<f32>(0f, 0f, 0f));
    let _e186 = (*c_3);
    cutoff = (_e186 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e188 = (*c_3);
    lo = (_e188 / vec3(12.92f));
    let _e191 = (*c_3);
    hi = pow(((_e191 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e196 = hi;
    let _e197 = lo;
    let _e198 = cutoff;
    return mix(_e196, _e197, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e198));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e186 = (*role);
    let _e188 = (*role);
    let _e193 = unnamed.packed_indices[(_e186 / 4u)][(_e188 % 4u)];
    let _e196 = (*role);
    let _e198 = (*role);
    let _e203 = unnamed.packed_indices[(_e196 / 4u)][(_e198 % 4u)];
    let _e208 = (*uv);
    let _e209 = textureSample(wired_bindless_images[(_e193 & 4095u)], wired_bindless_samplers[((_e203 >> bitcast<u32>(12i)) & 255u)], _e208);
    c_4 = _e209;
    let _e210 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e210))) == 0i) {
        let _e215 = c_4;
        param_50 = _e215.xyz;
        let _e217 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_4[0u] = _e217.x;
        c_4[1u] = _e217.y;
        c_4[2u] = _e217.z;
    }
    let _e224 = (*slot);
    if (lightmap_slot == (_e224 + 1i)) {
        let _e227 = c_4;
        param_51 = _e227.xyz;
        let _e229 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_4[0u] = _e229.x;
        c_4[1u] = _e229.y;
        c_4[2u] = _e229.z;
    }
    let _e236 = c_4;
    return _e236;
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

    let _e248 = (*lower);
    lo_1 = _e248.xyz;
    let _e250 = (*upper);
    hi_1 = _e250.xyz;
    let _e252 = (*ray);
    let _e255 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e252)) / max(abs(_e255), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e259 = lo_1;
    let _e260 = (*eye);
    let _e262 = inv;
    a_1 = ((_e259 - _e260) * _e262);
    let _e264 = hi_1;
    let _e265 = (*eye);
    let _e267 = inv;
    b_1 = ((_e264 - _e265) * _e267);
    let _e269 = a_1;
    let _e270 = b_1;
    nearT = min(_e269, _e270);
    let _e272 = a_1;
    let _e273 = b_1;
    farT = max(_e272, _e273);
    let _e276 = nearT[0u];
    let _e278 = nearT[1u];
    let _e280 = nearT[2u];
    enter = max(0f, max(_e276, max(_e278, _e280)));
    let _e285 = farT[0u];
    let _e287 = farT[1u];
    let _e289 = farT[2u];
    leave = min(1f, min(_e285, min(_e287, _e289)));
    let _e293 = leave;
    let _e294 = enter;
    if (_e293 <= _e294) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e297 = (*lower)[3u];
    let _e299 = scale;
    p_1 = floor((vec4(_e297) / _e299));
    let _e303 = (*upper)[3u];
    let _e305 = scale;
    q_2 = floor((vec4(_e303) / _e305));
    let _e308 = p_1;
    let _e309 = p_1;
    p_1 = ((_e308 - (floor((_e309 / vec4(64f))) * 64f)) / vec4(63f));
    let _e317 = q_2;
    let _e318 = q_2;
    q_2 = ((_e317 - (floor((_e318 / vec4(64f))) * 64f)) / vec4(63f));
    let _e326 = hi_1;
    let _e327 = lo_1;
    extent = ((_e326 - _e327) + vec3<f32>(0f, 0f, 128f));
    let _e330 = lo_1;
    let _e331 = p_1;
    let _e333 = extent;
    lightA = (_e330 + (_e331.xyz * _e333));
    let _e336 = lo_1;
    let _e337 = q_2;
    let _e339 = extent;
    lightB = (_e336 + (_e337.xyz * _e339));
    let _e343 = hi_1[2u];
    let _e345 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e343 - _e345) * 0.4f)));
    let _e350 = (*ray);
    distanceToSurface = max(length(_e350), 0.0001f);
    let _e353 = (*ray);
    let _e354 = distanceToSurface;
    direction = (_e353 / vec3(_e354));
    let _e357 = leave;
    let _e358 = enter;
    strideT = ((_e357 - _e358) * 0.25f);
    let _e361 = distanceToSurface;
    let _e362 = strideT;
    let _e364 = (*extinction);
    stepStops = ((_e361 * _e362) * _e364);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e366 = lo_1;
    let _e367 = (*lamp);
    let _e370 = (*lamp)[3u];
    gridLo = max(_e366, (_e367.xyz - vec3(_e370)));
    let _e374 = hi_1;
    let _e375 = (*lamp);
    let _e378 = (*lamp)[3u];
    gridHi = min(_e374, (_e375.xyz + vec3(_e378)));
    let _e382 = gridHi;
    let _e383 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e382 - _e383), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e387 = i;
        if (_e387 < 4i) {
            let _e389 = (*eye);
            let _e390 = (*ray);
            let _e391 = enter;
            let _e392 = i;
            let _e395 = strideT;
            pos = (_e389 + (_e390 * (_e391 + ((f32(_e392) + 0.5f) * _e395))));
            let _e401 = hi_1[2u];
            let _e403 = pos[2u];
            height = max((_e401 - _e403), 0f);
            let _e406 = pos;
            fold = sin(dot(_e406, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e409 = fold;
            let _e410 = pos;
            let _e412 = fold;
            strata = (_e409 * sin((dot(_e410, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e412)));
            let _e416 = height;
            let _e417 = strata;
            layer = max(0f, (_e416 * (1f + (0.32f * _e417))));
            let _e422 = edge_1;
            let _e423 = layer;
            let _e425 = height;
            let _e431 = strata;
            density = ((smoothstep(0f, _e422, _e423) * (0.78f + (0.42f * min((_e425 / 64f), 1f)))) * (1f + (0.22f * _e431)));
            let _e435 = transmission;
            let _e436 = stepStops;
            let _e438 = density;
            nextT = (_e435 * exp2((-(_e436) * _e438)));
            let _e442 = lightA;
            let _e443 = pos;
            da = (_e442 - _e443);
            let _e445 = lightB;
            let _e446 = pos;
            db = (_e445 - _e446);
            let _e448 = da;
            let _e449 = da;
            fallA = (16384f / (16384f + dot(_e448, _e449)));
            let _e453 = db;
            let _e454 = db;
            fallB = (16384f / (16384f + dot(_e453, _e454)));
            let _e459 = p_1[3u];
            let _e460 = fallA;
            let _e462 = direction;
            let _e463 = da;
            let _e466 = fallA;
            let _e473 = q_2[3u];
            let _e474 = fallB;
            let _e476 = direction;
            let _e477 = db;
            let _e480 = fallB;
            direct = (((_e459 * _e460) * (1f + (((0.65f * dot(_e462, _e463)) * sqrt(_e466)) / 128f))) + ((_e473 * _e474) * (1f + (((0.65f * dot(_e476, _e477)) * sqrt(_e480)) / 128f))));
            let _e488 = p_1[3u];
            let _e490 = q_2[3u];
            let _e494 = direct;
            source = ((1f - (0.12f * max(_e488, _e490))) + (1.1f * _e494));
            let _e497 = transmission;
            let _e498 = nextT;
            let _e500 = source;
            let _e502 = scatter;
            scatter = (_e502 + ((_e497 - _e498) * _e500));
            let _e504 = (*lamp);
            let _e506 = pos;
            toLamp = (_e504.xyz - _e506);
            let _e508 = toLamp;
            let _e509 = toLamp;
            d2_ = dot(_e508, _e509);
            let _e512 = (*lamp)[3u];
            let _e513 = (_e512 > 0f);
            phi_1280_ = _e513;
            if _e513 {
                let _e514 = d2_;
                let _e516 = (*lamp)[3u];
                let _e518 = (*lamp)[3u];
                phi_1280_ = (_e514 < (_e516 * _e518));
            }
            let _e522 = phi_1280_;
            if _e522 {
                let _e523 = pos;
                let _e524 = gridLo;
                let _e526 = gridScale;
                uv_1 = clamp((((_e523 - _e524) * _e526) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e530 = uv_1;
                cell = min(floor(_e530), vec3<f32>(6f, 6f, 1f));
                let _e533 = uv_1;
                let _e534 = cell;
                w = (_e533 - _e534);
                let _e537 = cell[0u];
                x_1 = i32(_e537);
                let _e539 = x_1;
                if (_e539 < 4i) {
                    let _e541 = x_1;
                    let _e544 = (*maskA)[(_e541 & 3i)];
                    local = _e544;
                } else {
                    let _e545 = x_1;
                    let _e548 = (*maskB)[(_e545 & 3i)];
                    local = _e548;
                }
                let _e549 = local;
                a0_ = _e549;
                let _e550 = x_1;
                if (_e550 < 3i) {
                    let _e552 = x_1;
                    let _e556 = (*maskA)[((_e552 + 1i) & 3i)];
                    local_1 = _e556;
                } else {
                    let _e557 = x_1;
                    let _e561 = (*maskB)[((_e557 + 1i) & 3i)];
                    local_1 = _e561;
                }
                let _e562 = local_1;
                a1_ = _e562;
                let _e563 = a0_;
                let _e564 = a1_;
                let _e565 = a0_;
                let _e566 = a1_;
                let _e569 = cell[1u];
                let _e572 = cell[2u];
                packedBits = ((vec4<f32>(_e563, _e564, _e565, _e566) * exp2((-(_e569) - (8f * _e572)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e578 = packedBits;
                bits = floor(_e578);
                let _e580 = bits;
                shifted = floor((_e580 * 0.5f));
                let _e583 = bits;
                let _e584 = shifted;
                let _e587 = shifted;
                let _e588 = shifted;
                let _e594 = w[1u];
                vis = mix((_e583 - (_e584 * 2f)), (_e587 - (floor((_e588 * 0.5f)) * 2f)), vec4(_e594));
                let _e597 = vis;
                let _e599 = vis;
                let _e602 = w[0u];
                slices = mix(_e597.xz, _e599.yw, vec2(_e602));
                let _e606 = slices[0u];
                let _e608 = slices[1u];
                let _e610 = w[2u];
                visibility = mix(_e606, _e608, _e610);
                let _e612 = d2_;
                let _e614 = (*lamp)[3u];
                let _e616 = (*lamp)[3u];
                radial = (1f - (_e612 / (_e614 * _e616)));
                let _e620 = direction;
                let _e621 = toLamp;
                let _e623 = d2_;
                mu = (dot(_e620, _e621) / sqrt((_e623 + 64f)));
                let _e627 = mu;
                denom = (1.2025f - (0.9f * _e627));
                let _e630 = denom;
                let _e631 = denom;
                phase = (0.7975f / (_e630 * sqrt(_e631)));
                let _e635 = transmission;
                let _e636 = nextT;
                let _e638 = visibility;
                let _e640 = radial;
                let _e642 = radial;
                let _e644 = phase;
                let _e646 = shaft;
                shaft = (_e646 + (((((_e635 - _e636) * _e638) * _e640) * _e642) * _e644));
            }
            let _e648 = nextT;
            transmission = _e648;
            continue;
        } else {
            break;
        }
        continuing {
            let _e649 = i;
            i = (_e649 + 1i);
        }
    }
    let _e651 = transmission;
    let _e652 = scatter;
    let _e653 = shaft;
    return vec3<f32>(_e651, _e652, _e653);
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
    var frag_color0_: vec4<f32>;
    var param_60: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_61: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_62: u32;
    var param_63: vec2<f32>;
    var param_64: i32;
    var sampledColor1_: vec4<f32>;
    var param_65: u32;
    var param_66: vec2<f32>;
    var param_67: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_68: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_69: vec3<f32>;
    var param_70: vec3<f32>;
    var param_71: vec2<f32>;
    var param_72: f32;
    var fogAmount: f32;
    var param_73: f32;
    var param_74: vec4<f32>;
    var phi_1842_: bool;
    var phi_1916_: bool;

    let _e227 = unnamed.fogEyeT[3u];
    if (_e227 > 0f) {
        let _e229 = fog_tex_coord_1;
        let _e231 = unnamed.fogEyeT;
        let _e235 = unnamed.fogEyeT;
        param_52 = _e235.xyz;
        param_53 = (_e229 - _e231.xyz);
        let _e238 = unnamed.fogDistanceVector;
        param_54 = _e238;
        let _e240 = unnamed.fogDepthVector;
        param_55 = _e240;
        let _e243 = unnamed.fogEyeT[3u];
        param_56 = _e243;
        let _e245 = unnamed.fogLamp;
        param_57 = _e245;
        let _e247 = unnamed.fogMaskA;
        param_58 = _e247;
        let _e249 = unnamed.fogMaskB;
        param_59 = _e249;
        let _e250 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57), (&param_58), (&param_59));
        transfer = _e250;
        let _e252 = transfer[0u];
        opacity = (1f - _e252);
        let _e255 = unnamed.fogColor;
        let _e258 = transfer[1u];
        let _e261 = unnamed.fogRgb;
        let _e264 = transfer[2u];
        let _e267 = opacity;
        let _e270 = (((_e255.xyz * _e258) + (_e261.xyz * _e264)) / vec3(max(_e267, 0.000001f)));
        let _e271 = opacity;
        let _e274 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e270.x, _e270.y, _e270.z, (_e271 * _e274));
    } else {
        let _e283 = unnamed.packed_indices[0i][3u];
        let _e289 = unnamed.packed_indices[0i][3u];
        let _e294 = fog_tex_coord_1;
        let _e296 = textureSample(wired_bindless_images[(_e283 & 4095u)], wired_bindless_samplers[((_e289 >> bitcast<u32>(12i)) & 255u)], _e294.xy);
        let _e298 = unnamed.fogColor;
        fog = (_e296 * _e298);
    }
    let _e300 = frag_color0In_1;
    param_60 = _e300.xyz;
    let _e302 = sRGBToLinear_u0028_vf3_u003b((&param_60));
    let _e304 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e302.x, _e302.y, _e302.z, _e304);
    let _e309 = frag_color1In_1;
    param_61 = _e309.xyz;
    let _e311 = sRGBToLinear_u0028_vf3_u003b((&param_61));
    let _e313 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e311.x, _e311.y, _e311.z, _e313);
    param_62 = 0u;
    let _e318 = frag_tex_coord0_1;
    param_63 = _e318;
    param_64 = 0i;
    let _e319 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_62), (&param_63), (&param_64));
    sampledColor0_ = _e319;
    param_65 = 1u;
    let _e320 = frag_tex_coord1_1;
    param_66 = _e320;
    param_67 = 1i;
    let _e321 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_65), (&param_66), (&param_67));
    sampledColor1_ = _e321;
    let _e322 = sampledColor0_;
    let _e323 = frag_color0_;
    color0_ = (_e322 * _e323);
    if override_type_3_4 {
        let _e325 = sampledColor1_;
        let _e326 = frag_color1_;
        color1_ = (_e325 * _e326);
        let _e328 = color0_;
        let _e330 = color1_;
        let _e332 = (_e328.xyz + _e330.xyz);
        let _e334 = color0_[3u];
        let _e336 = color1_[3u];
        base = vec4<f32>(_e332.x, _e332.y, _e332.z, (_e334 * _e336));
    } else {
        if override_type_3_5 {
            let _e342 = sampledColor1_;
            let _e343 = frag_color1_;
            color1_1 = (_e342 * _e343);
            let _e346 = color0_[3u];
            let _e347 = color0_;
            color0_ = (_e347 * _e346);
            let _e350 = color1_1[3u];
            let _e351 = color1_1;
            color1_1 = (_e351 * _e350);
            let _e353 = color0_;
            let _e355 = color1_1;
            let _e357 = (_e353.xyz + _e355.xyz);
            let _e359 = color0_[3u];
            let _e361 = color1_1[3u];
            base = vec4<f32>(_e357.x, _e357.y, _e357.z, (_e359 * _e361));
        } else {
            if override_type_3_6 {
                let _e367 = sampledColor1_;
                let _e368 = frag_color1_;
                color1_2 = (_e367 * _e368);
                let _e371 = color0_[3u];
                let _e373 = color0_;
                color0_ = (_e373 * (1f - _e371));
                let _e376 = color1_2[3u];
                let _e378 = color1_2;
                color1_2 = (_e378 * (1f - _e376));
                let _e380 = color0_;
                let _e382 = color1_2;
                let _e384 = (_e380.xyz + _e382.xyz);
                let _e386 = color0_[3u];
                let _e388 = color1_2[3u];
                base = vec4<f32>(_e384.x, _e384.y, _e384.z, (_e386 * _e388));
            } else {
                if override_type_3_7 {
                    let _e394 = sampledColor1_;
                    let _e395 = frag_color1_;
                    color1_3 = (_e394 * _e395);
                    let _e397 = color0_;
                    let _e398 = color1_3;
                    let _e400 = color1_3[3u];
                    base = mix(_e397, _e398, vec4(_e400));
                } else {
                    if override_type_3_8 {
                        let _e403 = sampledColor1_;
                        let _e404 = frag_color1_;
                        color1_4 = (_e403 * _e404);
                        let _e406 = color1_4;
                        let _e407 = color0_;
                        let _e409 = color1_4[3u];
                        base = mix(_e406, _e407, vec4(_e409));
                    } else {
                        if override_type_3_9 {
                            let _e412 = sampledColor1_;
                            let _e413 = frag_color1_;
                            color1_5 = (_e412 * _e413);
                            let _e415 = color1_5;
                            let _e417 = color1_5[3u];
                            let _e420 = color0_;
                            base = ((_e415 + vec4(_e417)) * _e420);
                        } else {
                            let _e422 = sampledColor1_;
                            let _e423 = frag_color1_;
                            color1_6 = (_e422 * _e423);
                            let _e425 = color0_;
                            let _e427 = color1_6;
                            let _e429 = (_e425.xyz * _e427.xyz);
                            base[0u] = _e429.x;
                            base[1u] = _e429.y;
                            base[2u] = _e429.z;
                            let _e437 = color0_[3u];
                            let _e439 = color1_6[3u];
                            base[3u] = (_e437 * _e439);
                        }
                    }
                }
            }
        }
    }
    let _e442 = base;
    param_68 = _e442.xyz;
    let _e444 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_68));
    base[0u] = _e444.x;
    base[1u] = _e444.y;
    base[2u] = _e444.z;
    phi_1842_ = override_type_3_10;
    if override_type_3_10 {
        let _e452 = unnamed.worldLightParams;
        phi_1842_ = any((_e452.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e457 = phi_1842_;
    if _e457 {
        let _e460 = unnamed.worldLightParams[1u];
        wetness = clamp(_e460, 0f, 1f);
        let _e464 = unnamed.worldLightParams[2u];
        frost = clamp(_e464, 0f, 1f);
        let _e466 = base;
        luminance = dot(_e466.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e469 = wetness;
        let _e471 = base;
        let _e473 = (_e471.xyz * mix(1f, 0.82f, _e469));
        base[0u] = _e473.x;
        base[1u] = _e473.y;
        base[2u] = _e473.z;
        let _e480 = base;
        let _e482 = luminance;
        let _e484 = luminance;
        let _e486 = luminance;
        let _e488 = frost;
        let _e491 = mix(_e480.xyz, vec3<f32>((_e482 * 0.88f), (_e484 * 0.94f), _e486), vec3((_e488 * 0.55f)));
        base[0u] = _e491.x;
        base[1u] = _e491.y;
        base[2u] = _e491.z;
    }
    let _e500 = unnamed.materialFactors[0u];
    if (_e500 >= 0f) {
        let _e503 = unnamed.materialBaseColor;
        let _e504 = base;
        base = (_e504 * _e503);
    }
    let _e509 = unnamed.packed_indices[2i][3u];
    let _e511 = ((_e509 != 0u) && override_type_3_11);
    phi_1916_ = _e511;
    if _e511 {
        let _e512 = textureDimensions(gtaoMap, 0i);
        phi_1916_ = (vec2<i32>(_e512).x > 8i);
    }
    let _e517 = phi_1916_;
    if _e517 {
        let _e518 = sampledColor0_;
        tint_1 = _e518.xyz;
        if override_type_3_12 {
            let _e520 = sampledColor1_;
            tint_1 = _e520.xyz;
        }
        let _e522 = sampledColor0_;
        baked_1 = _e522.xyz;
        if override_type_3_13 {
            let _e524 = sampledColor1_;
            baked_1 = _e524.xyz;
        }
        let _e526 = gl_FragCoord_1;
        let _e529 = textureLoad(gtaoMap, vec2<i32>(_e526.xy), 0i);
        let _e530 = tint_1;
        param_69 = _e530;
        let _e531 = baked_1;
        param_70 = _e531;
        param_71 = _e529.xy;
        let _e534 = gl_FragCoord_1[3u];
        param_72 = _e534;
        let _e535 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_69), (&param_70), (&param_71), (&param_72));
        let _e536 = base;
        let _e538 = (_e536.xyz * _e535);
        base[0u] = _e538.x;
        base[1u] = _e538.y;
        base[2u] = _e538.z;
    }
    let _e545 = color0_;
    let _e548 = unnamed.emissionRadiance;
    let _e551 = base;
    let _e553 = (_e551.xyz + (_e545.xyz * _e548.xyz));
    base[0u] = _e553.x;
    base[1u] = _e553.y;
    base[2u] = _e553.z;
    let _e560 = wired_advanced_fog_enabled_u0028_();
    if _e560 {
        let _e561 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e561;
        if override_type_3_14 {
            let _e562 = fogAmount;
            let _e564 = base;
            let _e566 = (_e564.xyz * (1f - _e562));
            base[0u] = _e566.x;
            base[1u] = _e566.y;
            base[2u] = _e566.z;
        } else {
            if override_type_3_15 {
                let _e573 = fogAmount;
                let _e575 = base;
                base = (_e575 * (1f - _e573));
            } else {
                if override_type_3_16 {
                    let _e577 = fogAmount;
                    let _e580 = base[3u];
                    base[3u] = (_e580 * (1f - _e577));
                } else {
                    let _e583 = base;
                    let _e586 = unnamed.advancedFogColorDensity;
                    let _e588 = fogAmount;
                    let _e590 = mix(_e583.xyz, _e586.xyz, vec3(_e588));
                    base[0u] = _e590.x;
                    base[1u] = _e590.y;
                    base[2u] = _e590.z;
                }
            }
        }
    } else {
        if override_type_3_17 {
            let _e597 = base;
            let _e600 = fog[3u];
            let _e602 = (_e597.xyz * (1f - _e600));
            base[0u] = _e602.x;
            base[1u] = _e602.y;
            base[2u] = _e602.z;
        } else {
            if override_type_3_18 {
                let _e609 = base;
                let _e611 = fog[3u];
                base = (_e609 * (1f - _e611));
            } else {
                if override_type_3_19 {
                    let _e615 = base[3u];
                    let _e617 = fog[3u];
                    base[3u] = (_e615 * (1f - _e617));
                } else {
                    let _e621 = base;
                    let _e622 = fog;
                    let _e624 = fog[3u];
                    base = mix(_e621, _e622, vec4(_e624));
                }
            }
        }
    }
    if override_type_3_20 {
        let _e628 = base[3u];
        if (_e628 == 0f) {
            discard;
        }
    } else {
        if override_type_3_21 {
            let _e630 = base;
            let _e632 = base;
            if (dot(_e630.xyz, _e632.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e636 = base;
    out_color = _e636;
    param_73 = 1f;
    let _e637 = base;
    param_74 = _e637;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_73), (&param_74));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
