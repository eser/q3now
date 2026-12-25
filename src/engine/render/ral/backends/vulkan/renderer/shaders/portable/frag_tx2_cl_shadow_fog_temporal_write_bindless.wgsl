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
@id(10) override acff: i32 = 0i;
override override_type_3_16: bool = (acff == 1i);
override override_type_3_17: bool = (acff == 2i);
override override_type_3_18: bool = (acff == 3i);
override override_type_3_19: bool = (acff == 1i);
override override_type_3_20: bool = (acff == 2i);
override override_type_3_21: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_3_22: bool = (discard_mode == 1i);
override override_type_3_23: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec3<f32>;
var<private> frag_color0In_1: vec4<f32>;
var<private> frag_color1In_1: vec4<f32>;
var<private> frag_color2In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_149_: bool;

    let _e185 = (*value);
    let _e186 = (*value);
    let _e188 = all((_e185 == _e186));
    phi_149_ = _e188;
    if _e188 {
        let _e189 = (*value);
        phi_149_ = all((abs(_e189) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e194 = phi_149_;
    return _e194;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_134_: bool;

    let _e185 = (*value_1);
    let _e186 = (*value_1);
    let _e188 = all((_e185 == _e186));
    phi_134_ = _e188;
    if _e188 {
        let _e189 = (*value_1);
        phi_134_ = all((abs(_e189) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e194 = phi_134_;
    return _e194;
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
    let _e196 = temporalOutcome_1;
    let _e197 = (_e196 != 1u);
    phi_173_ = _e197;
    if !(_e197) {
        let _e199 = temporalCurrentClip_1;
        param = _e199;
        let _e200 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_173_ = !(_e200);
    }
    let _e203 = phi_173_;
    phi_182_ = _e203;
    if !(_e203) {
        let _e205 = temporalPreviousClip_1;
        param_1 = _e205;
        let _e206 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_182_ = !(_e206);
    }
    let _e209 = phi_182_;
    phi_192_ = _e209;
    if !(_e209) {
        let _e212 = temporalCurrentClip_1[3u];
        phi_192_ = (_e212 <= 0.000001f);
    }
    let _e215 = phi_192_;
    phi_199_ = _e215;
    if !(_e215) {
        let _e218 = temporalPreviousClip_1[3u];
        phi_199_ = (_e218 <= 0.000001f);
    }
    let _e221 = phi_199_;
    if _e221 {
        return;
    }
    let _e222 = temporalCurrentClip_1;
    let _e225 = temporalCurrentClip_1[3u];
    currentNdc = (_e222.xy / vec2(_e225));
    let _e228 = temporalPreviousClip_1;
    let _e231 = temporalPreviousClip_1[3u];
    previousNdc = (_e228.xy / vec2(_e231));
    let _e234 = currentNdc;
    param_2 = _e234;
    let _e235 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e236 = !(_e235);
    phi_228_ = _e236;
    if !(_e236) {
        let _e238 = previousNdc;
        param_3 = _e238;
        let _e239 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_228_ = !(_e239);
    }
    let _e242 = phi_228_;
    if _e242 {
        return;
    }
    let _e243 = currentNdc;
    currentUv = ((_e243 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e246 = previousNdc;
    previousUv = ((_e246 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e249 = currentUv;
    let _e250 = previousUv;
    velocity = (_e249 - _e250);
    let _e252 = velocity;
    param_4 = _e252;
    let _e253 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e253) {
        return;
    }
    let _e255 = velocity;
    out_temporal_velocity = _e255;
    let _e256 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e256, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e187 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e187 + 0.5f));
    let _e192 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e194 = fogType;
    let _e197 = fogType;
    return (((_e192 > 0.5f) && (_e194 >= 1i)) && (_e197 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e187 = wired_advanced_fog_enabled_u0028_();
    if !(_e187) {
        return 0f;
    }
    let _e190 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e190, 0.000001f));
    let _e195 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e195 + 0.5f));
    let _e198 = fogType_1;
    if (_e198 == 1i) {
        let _e202 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e202 <= 0f) {
            return 0f;
        }
        let _e204 = viewDepth;
        let _e207 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e204 / _e207), 0f, 1f);
    }
    let _e212 = unnamed.advancedFogColorDensity[3u];
    let _e214 = viewDepth;
    opticalDepth = (max(_e212, 0f) * _e214);
    let _e216 = fogType_1;
    if (_e216 == 2i) {
        let _e218 = opticalDepth;
        return clamp((1f - exp(-(_e218))), 0f, 1f);
    }
    let _e223 = opticalDepth;
    let _e224 = opticalDepth;
    return clamp((1f - exp(-((_e223 * _e224)))), 0f, 1f);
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

    let _e197 = (*hist)[1u];
    let _e198 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e197 * _e198) - 1f))));
    let _e205 = (*hist)[0u];
    raw = clamp(_e205, 0f, 1f);
    let _e207 = raw;
    let _e208 = raw;
    let _e212 = confidence;
    v = mix(1f, (_e207 * (0.35f + (0.65f * _e208))), _e212);
    let _e214 = (*tint);
    c = clamp(_e214, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e216 = c;
    let _e219 = v;
    let _e221 = c;
    let _e225 = v;
    let _e227 = c;
    let _e231 = v;
    bounce = (((((((((_e216 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e219) - (_e221 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e225) + (_e227 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e231);
    let _e233 = (*baked);
    light = dot(_e233, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e235 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e235)));
    let _e239 = weight;
    let _e241 = v;
    let _e243 = v;
    gain = (1f - (((0.72f * _e239) * _e241) * (1f - _e243)));
    let _e247 = gain;
    let _e248 = bounce;
    let _e249 = v;
    let _e252 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e248, vec3(_e249), vec3<f32>(1f, 1f, 1f)), vec3(_e252)) * _e247);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e187 = (*shell);
    filtered = (1f + ((_e187 - 1f) * 0.35f));
    let _e191 = (*opaque);
    let _e192 = filtered;
    let _e194 = (*opaque);
    let _e195 = filtered;
    return select(_e195, _e194, (_e191 < _e192));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_508_: bool;

    let _e190 = (*receiver);
    let _e191 = (*bias);
    z = (_e190 - _e191);
    let _e193 = (*modelDepth);
    let _e194 = z;
    let _e195 = (_e193 >= _e194);
    phi_508_ = _e195;
    if !(_e195) {
        let _e197 = (*worldDepth);
        let _e198 = (*modelDepth);
        let _e200 = (*worldDepth);
        let _e201 = z;
        phi_508_ = ((_e197 > _e198) && (_e200 < _e201));
    }
    let _e205 = phi_508_;
    if _e205 {
        return 1f;
    }
    let _e206 = (*receiver);
    let _e207 = (*modelDepth);
    gap = ((_e206 - _e207) * 8192f);
    let _e210 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e210)));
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

    let _e220 = (*receiver_1);
    let _e221 = (*bias_1);
    z_1 = (_e220 - _e221);
    let _e223 = (*d00_);
    let _e224 = (*d10_);
    let _e226 = (*d01_);
    let _e227 = (*d11_);
    let _e230 = z_1;
    if (min(min(_e223, _e224), min(_e226, _e227)) >= _e230) {
        return 1f;
    }
    let _e232 = (*worldDepth_1);
    param_5 = _e232;
    let _e233 = (*d00_);
    param_6 = _e233;
    let _e234 = (*receiver_1);
    param_7 = _e234;
    let _e235 = (*bias_1);
    param_8 = _e235;
    let _e236 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e236;
    let _e237 = (*worldDepth_1);
    param_9 = _e237;
    let _e238 = (*d10_);
    param_10 = _e238;
    let _e239 = (*receiver_1);
    param_11 = _e239;
    let _e240 = (*bias_1);
    param_12 = _e240;
    let _e241 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e241;
    let _e242 = (*worldDepth_1);
    param_13 = _e242;
    let _e243 = (*d01_);
    param_14 = _e243;
    let _e244 = (*receiver_1);
    param_15 = _e244;
    let _e245 = (*bias_1);
    param_16 = _e245;
    let _e246 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e246;
    let _e247 = (*worldDepth_1);
    param_17 = _e247;
    let _e248 = (*d11_);
    param_18 = _e248;
    let _e249 = (*receiver_1);
    param_19 = _e249;
    let _e250 = (*bias_1);
    param_20 = _e250;
    let _e251 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e251;
    let _e252 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e252);
    let _e254 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e254);
    let _e256 = a;
    let _e257 = b;
    let _e258 = a;
    let _e260 = (*x);
    row0_ = (_e256 + ((_e257 - _e258) * _e260));
    let _e263 = c_1;
    let _e264 = d;
    let _e265 = c_1;
    let _e267 = (*x);
    row1_ = (_e263 + ((_e264 - _e265) * _e267));
    let _e270 = row0_;
    let _e271 = row1_;
    let _e272 = row0_;
    let _e274 = (*y);
    mean = (_e270 + ((_e271 - _e272) * _e274));
    let _e277 = a;
    let _e278 = a;
    let _e280 = b;
    let _e281 = b;
    let _e283 = a;
    let _e284 = a;
    let _e287 = (*x);
    sq0_ = ((_e277 * _e278) + (((_e280 * _e281) - (_e283 * _e284)) * _e287));
    let _e290 = c_1;
    let _e291 = c_1;
    let _e293 = d;
    let _e294 = d;
    let _e296 = c_1;
    let _e297 = c_1;
    let _e300 = (*x);
    sq1_ = ((_e290 * _e291) + (((_e293 * _e294) - (_e296 * _e297)) * _e300));
    let _e303 = sq0_;
    let _e304 = sq1_;
    let _e305 = sq0_;
    let _e307 = (*y);
    let _e310 = mean;
    let _e311 = mean;
    variance = ((_e303 + ((_e304 - _e305) * _e307)) - (_e310 * _e311));
    let _e314 = mean;
    let _e315 = variance;
    return (_e314 - (1.75f * _e315));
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

    let _e198 = (*q);
    let _e204 = textureLoad(shadowMap, vec2<i32>(_e198.x, _e198.y), i32(_e198.z), 0i);
    let _e205 = (*q);
    let _e206 = (_e205 + vec3<i32>(1i, 0i, 0i));
    let _e212 = textureLoad(shadowMap, vec2<i32>(_e206.x, _e206.y), i32(_e206.z), 0i);
    let _e213 = (*q);
    let _e214 = (_e213 + vec3<i32>(0i, 1i, 0i));
    let _e220 = textureLoad(shadowMap, vec2<i32>(_e214.x, _e214.y), i32(_e214.z), 0i);
    let _e221 = (*q);
    let _e222 = (_e221 + vec3<i32>(1i, 1i, 0i));
    let _e228 = textureLoad(shadowMap, vec2<i32>(_e222.x, _e222.y), i32(_e222.z), 0i);
    let _e229 = (*world);
    param_21 = _e229;
    param_22 = _e204.x;
    param_23 = _e212.x;
    param_24 = _e220.x;
    param_25 = _e228.x;
    let _e235 = (*f)[0u];
    param_26 = _e235;
    let _e237 = (*f)[1u];
    param_27 = _e237;
    let _e238 = (*z_2);
    param_28 = _e238;
    let _e239 = (*bias_2);
    param_29 = _e239;
    let _e240 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e240;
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
        let _e209 = c_2;
        if (_e209 < 3i) {
            let _e211 = c_2;
            let _e214 = unnamed.cascadeMVP[_e211];
            let _e215 = (*worldPos);
            p = (_e214 * vec4<f32>(_e215.x, _e215.y, _e215.z, 1f)).xyz;
            let _e223 = p[0u];
            let _e226 = p[1u];
            let _e229 = (max(abs(_e223), abs(_e226)) >= 0.99f);
            phi_760_ = _e229;
            if !(_e229) {
                let _e232 = p[2u];
                phi_760_ = (_e232 <= 0f);
            }
            let _e235 = phi_760_;
            phi_767_ = _e235;
            if !(_e235) {
                let _e238 = p[2u];
                phi_767_ = (_e238 >= 1f);
            }
            let _e241 = phi_767_;
            if _e241 {
                continue;
            }
            let _e242 = c_2;
            (*outCascade) = _e242;
            let _e243 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e243).y;
            let _e246 = p;
            let _e250 = edge;
            texel = ((_e246.xy + vec2(1f)) * (0.5f * f32(_e250)));
            let _e254 = texel;
            let _e255 = vec2<i32>(_e254);
            let _e256 = c_2;
            let _e259 = vec3<i32>(_e255.x, _e255.y, _e256);
            let _e265 = textureLoad(shadowMap, vec2<i32>(_e259.x, _e259.y), i32(_e259.z), 0i);
            world_1 = _e265.x;
            let _e267 = texel;
            let _e270 = vec2<i32>((_e267 - vec2(0.5f)));
            let _e271 = c_2;
            let _e275 = edge;
            q_1 = (vec3<i32>(_e270.x, _e270.y, _e271) + vec3<i32>(_e275, 0i, 0i));
            let _e278 = texel;
            f_1 = fract((_e278 - vec2(0.5f)));
            let _e282 = c_2;
            let _e283 = c_2;
            bias_3 = ((1.5f + (f32((_e282 * _e283)) * 2f)) / 8192f);
            let _e289 = q_1;
            param_30 = _e289;
            let _e290 = f_1;
            param_31 = _e290;
            let _e291 = world_1;
            param_32 = _e291;
            let _e293 = p[2u];
            param_33 = _e293;
            let _e294 = bias_3;
            param_34 = _e294;
            let _e295 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e295;
            let _e298 = unnamed.cascadeSplits[3u];
            if (_e298 <= 0f) {
                let _e300 = opaque_1;
                return _e300;
            }
            let _e301 = q_1;
            let _e302 = edge;
            param_35 = (_e301 + vec3<i32>(_e302, 0i, 0i));
            let _e305 = f_1;
            param_36 = _e305;
            let _e306 = world_1;
            param_37 = _e306;
            let _e308 = p[2u];
            param_38 = _e308;
            let _e309 = bias_3;
            param_39 = _e309;
            let _e310 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e310;
            let _e311 = opaque_1;
            param_40 = _e311;
            let _e312 = shell_1;
            param_41 = _e312;
            let _e313 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e313;
        } else {
            break;
        }
        continuing {
            let _e314 = c_2;
            c_2 = (_e314 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e190 = (*rgb);
    let _e191 = shadowData_1;
    param_42 = _e191.xyz;
    let _e194 = shadowData_1[3u];
    param_43 = _e194;
    let _e195 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e196 = param_44;
    ignoredCascade = _e196;
    return (_e190 * _e195);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e185 = (*staticLighting);
    return (_e185 > 0i);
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
    let _e192 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e192) {
        let _e194 = (*rgb_1);
        return _e194;
    }
    if override_type_3_ {
        let _e195 = (*rgb_1);
        param_46 = _e195;
        let _e196 = frag_tex_coord0_1;
        param_47 = _e196;
        let _e197 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e197;
    }
    if override_type_3_1 {
        let _e198 = (*rgb_1);
        param_48 = _e198;
        let _e199 = frag_tex_coord1_1;
        param_49 = _e199;
        let _e200 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e200;
    }
    if override_type_3_2 {
        let _e201 = (*rgb_1);
        param_50 = _e201;
        let _e202 = frag_tex_coord2_1;
        param_51 = _e202;
        let _e203 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_50), (&param_51));
        return _e203;
    }
    let _e204 = (*rgb_1);
    return _e204;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e187 = (*rgb_2);
    let _e190 = unnamed.worldLightParams[0u];
    boosted = (_e187 * _e190);
    let _e193 = boosted[0u];
    let _e195 = boosted[1u];
    let _e197 = boosted[2u];
    peak = max(_e193, max(_e195, _e197));
    let _e200 = peak;
    if (_e200 > 1f) {
        let _e202 = peak;
        let _e203 = boosted;
        boosted = (_e203 / vec3(_e202));
    }
    let _e206 = boosted;
    return _e206;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e188 = (*c_3);
    (*c_3) = max(_e188, vec3<f32>(0f, 0f, 0f));
    let _e190 = (*c_3);
    cutoff = (_e190 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e192 = (*c_3);
    lo = (_e192 / vec3(12.92f));
    let _e195 = (*c_3);
    hi = pow(((_e195 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e200 = hi;
    let _e201 = lo;
    let _e202 = cutoff;
    return mix(_e200, _e201, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e202));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_52: vec3<f32>;
    var param_53: vec3<f32>;

    let _e190 = (*role);
    let _e192 = (*role);
    let _e197 = unnamed.packed_indices[(_e190 / 4u)][(_e192 % 4u)];
    let _e200 = (*role);
    let _e202 = (*role);
    let _e207 = unnamed.packed_indices[(_e200 / 4u)][(_e202 % 4u)];
    let _e212 = (*uv);
    let _e213 = textureSample(wired_bindless_images[(_e197 & 4095u)], wired_bindless_samplers[((_e207 >> bitcast<u32>(12i)) & 255u)], _e212);
    c_4 = _e213;
    let _e214 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e214))) == 0i) {
        let _e219 = c_4;
        param_52 = _e219.xyz;
        let _e221 = sRGBToLinear_u0028_vf3_u003b((&param_52));
        c_4[0u] = _e221.x;
        c_4[1u] = _e221.y;
        c_4[2u] = _e221.z;
    }
    let _e228 = (*slot);
    if (lightmap_slot == (_e228 + 1i)) {
        let _e231 = c_4;
        param_53 = _e231.xyz;
        let _e233 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_53));
        c_4[0u] = _e233.x;
        c_4[1u] = _e233.y;
        c_4[2u] = _e233.z;
    }
    let _e240 = c_4;
    return _e240;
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
    var phi_1290_: bool;

    let _e252 = (*lower);
    lo_1 = _e252.xyz;
    let _e254 = (*upper);
    hi_1 = _e254.xyz;
    let _e256 = (*ray);
    let _e259 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e256)) / max(abs(_e259), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e263 = lo_1;
    let _e264 = (*eye);
    let _e266 = inv;
    a_1 = ((_e263 - _e264) * _e266);
    let _e268 = hi_1;
    let _e269 = (*eye);
    let _e271 = inv;
    b_1 = ((_e268 - _e269) * _e271);
    let _e273 = a_1;
    let _e274 = b_1;
    nearT = min(_e273, _e274);
    let _e276 = a_1;
    let _e277 = b_1;
    farT = max(_e276, _e277);
    let _e280 = nearT[0u];
    let _e282 = nearT[1u];
    let _e284 = nearT[2u];
    enter = max(0f, max(_e280, max(_e282, _e284)));
    let _e289 = farT[0u];
    let _e291 = farT[1u];
    let _e293 = farT[2u];
    leave = min(1f, min(_e289, min(_e291, _e293)));
    let _e297 = leave;
    let _e298 = enter;
    if (_e297 <= _e298) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e301 = (*lower)[3u];
    let _e303 = scale;
    p_1 = floor((vec4(_e301) / _e303));
    let _e307 = (*upper)[3u];
    let _e309 = scale;
    q_2 = floor((vec4(_e307) / _e309));
    let _e312 = p_1;
    let _e313 = p_1;
    p_1 = ((_e312 - (floor((_e313 / vec4(64f))) * 64f)) / vec4(63f));
    let _e321 = q_2;
    let _e322 = q_2;
    q_2 = ((_e321 - (floor((_e322 / vec4(64f))) * 64f)) / vec4(63f));
    let _e330 = hi_1;
    let _e331 = lo_1;
    extent = ((_e330 - _e331) + vec3<f32>(0f, 0f, 128f));
    let _e334 = lo_1;
    let _e335 = p_1;
    let _e337 = extent;
    lightA = (_e334 + (_e335.xyz * _e337));
    let _e340 = lo_1;
    let _e341 = q_2;
    let _e343 = extent;
    lightB = (_e340 + (_e341.xyz * _e343));
    let _e347 = hi_1[2u];
    let _e349 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e347 - _e349) * 0.4f)));
    let _e354 = (*ray);
    distanceToSurface = max(length(_e354), 0.0001f);
    let _e357 = (*ray);
    let _e358 = distanceToSurface;
    direction = (_e357 / vec3(_e358));
    let _e361 = leave;
    let _e362 = enter;
    strideT = ((_e361 - _e362) * 0.25f);
    let _e365 = distanceToSurface;
    let _e366 = strideT;
    let _e368 = (*extinction);
    stepStops = ((_e365 * _e366) * _e368);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e370 = lo_1;
    let _e371 = (*lamp);
    let _e374 = (*lamp)[3u];
    gridLo = max(_e370, (_e371.xyz - vec3(_e374)));
    let _e378 = hi_1;
    let _e379 = (*lamp);
    let _e382 = (*lamp)[3u];
    gridHi = min(_e378, (_e379.xyz + vec3(_e382)));
    let _e386 = gridHi;
    let _e387 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e386 - _e387), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e391 = i;
        if (_e391 < 4i) {
            let _e393 = (*eye);
            let _e394 = (*ray);
            let _e395 = enter;
            let _e396 = i;
            let _e399 = strideT;
            pos = (_e393 + (_e394 * (_e395 + ((f32(_e396) + 0.5f) * _e399))));
            let _e405 = hi_1[2u];
            let _e407 = pos[2u];
            height = max((_e405 - _e407), 0f);
            let _e410 = pos;
            fold = sin(dot(_e410, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e413 = fold;
            let _e414 = pos;
            let _e416 = fold;
            strata = (_e413 * sin((dot(_e414, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e416)));
            let _e420 = height;
            let _e421 = strata;
            layer = max(0f, (_e420 * (1f + (0.32f * _e421))));
            let _e426 = edge_1;
            let _e427 = layer;
            let _e429 = height;
            let _e435 = strata;
            density = ((smoothstep(0f, _e426, _e427) * (0.78f + (0.42f * min((_e429 / 64f), 1f)))) * (1f + (0.22f * _e435)));
            let _e439 = transmission;
            let _e440 = stepStops;
            let _e442 = density;
            nextT = (_e439 * exp2((-(_e440) * _e442)));
            let _e446 = lightA;
            let _e447 = pos;
            da = (_e446 - _e447);
            let _e449 = lightB;
            let _e450 = pos;
            db = (_e449 - _e450);
            let _e452 = da;
            let _e453 = da;
            fallA = (16384f / (16384f + dot(_e452, _e453)));
            let _e457 = db;
            let _e458 = db;
            fallB = (16384f / (16384f + dot(_e457, _e458)));
            let _e463 = p_1[3u];
            let _e464 = fallA;
            let _e466 = direction;
            let _e467 = da;
            let _e470 = fallA;
            let _e477 = q_2[3u];
            let _e478 = fallB;
            let _e480 = direction;
            let _e481 = db;
            let _e484 = fallB;
            direct = (((_e463 * _e464) * (1f + (((0.65f * dot(_e466, _e467)) * sqrt(_e470)) / 128f))) + ((_e477 * _e478) * (1f + (((0.65f * dot(_e480, _e481)) * sqrt(_e484)) / 128f))));
            let _e492 = p_1[3u];
            let _e494 = q_2[3u];
            let _e498 = direct;
            source = ((1f - (0.12f * max(_e492, _e494))) + (1.1f * _e498));
            let _e501 = transmission;
            let _e502 = nextT;
            let _e504 = source;
            let _e506 = scatter;
            scatter = (_e506 + ((_e501 - _e502) * _e504));
            let _e508 = (*lamp);
            let _e510 = pos;
            toLamp = (_e508.xyz - _e510);
            let _e512 = toLamp;
            let _e513 = toLamp;
            d2_ = dot(_e512, _e513);
            let _e516 = (*lamp)[3u];
            let _e517 = (_e516 > 0f);
            phi_1290_ = _e517;
            if _e517 {
                let _e518 = d2_;
                let _e520 = (*lamp)[3u];
                let _e522 = (*lamp)[3u];
                phi_1290_ = (_e518 < (_e520 * _e522));
            }
            let _e526 = phi_1290_;
            if _e526 {
                let _e527 = pos;
                let _e528 = gridLo;
                let _e530 = gridScale;
                uv_1 = clamp((((_e527 - _e528) * _e530) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e534 = uv_1;
                cell = min(floor(_e534), vec3<f32>(6f, 6f, 1f));
                let _e537 = uv_1;
                let _e538 = cell;
                w = (_e537 - _e538);
                let _e541 = cell[0u];
                x_1 = i32(_e541);
                let _e543 = x_1;
                if (_e543 < 4i) {
                    let _e545 = x_1;
                    let _e548 = (*maskA)[(_e545 & 3i)];
                    local = _e548;
                } else {
                    let _e549 = x_1;
                    let _e552 = (*maskB)[(_e549 & 3i)];
                    local = _e552;
                }
                let _e553 = local;
                a0_ = _e553;
                let _e554 = x_1;
                if (_e554 < 3i) {
                    let _e556 = x_1;
                    let _e560 = (*maskA)[((_e556 + 1i) & 3i)];
                    local_1 = _e560;
                } else {
                    let _e561 = x_1;
                    let _e565 = (*maskB)[((_e561 + 1i) & 3i)];
                    local_1 = _e565;
                }
                let _e566 = local_1;
                a1_ = _e566;
                let _e567 = a0_;
                let _e568 = a1_;
                let _e569 = a0_;
                let _e570 = a1_;
                let _e573 = cell[1u];
                let _e576 = cell[2u];
                packedBits = ((vec4<f32>(_e567, _e568, _e569, _e570) * exp2((-(_e573) - (8f * _e576)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e582 = packedBits;
                bits = floor(_e582);
                let _e584 = bits;
                shifted = floor((_e584 * 0.5f));
                let _e587 = bits;
                let _e588 = shifted;
                let _e591 = shifted;
                let _e592 = shifted;
                let _e598 = w[1u];
                vis = mix((_e587 - (_e588 * 2f)), (_e591 - (floor((_e592 * 0.5f)) * 2f)), vec4(_e598));
                let _e601 = vis;
                let _e603 = vis;
                let _e606 = w[0u];
                slices = mix(_e601.xz, _e603.yw, vec2(_e606));
                let _e610 = slices[0u];
                let _e612 = slices[1u];
                let _e614 = w[2u];
                visibility = mix(_e610, _e612, _e614);
                let _e616 = d2_;
                let _e618 = (*lamp)[3u];
                let _e620 = (*lamp)[3u];
                radial = (1f - (_e616 / (_e618 * _e620)));
                let _e624 = direction;
                let _e625 = toLamp;
                let _e627 = d2_;
                mu = (dot(_e624, _e625) / sqrt((_e627 + 64f)));
                let _e631 = mu;
                denom = (1.2025f - (0.9f * _e631));
                let _e634 = denom;
                let _e635 = denom;
                phase = (0.7975f / (_e634 * sqrt(_e635)));
                let _e639 = transmission;
                let _e640 = nextT;
                let _e642 = visibility;
                let _e644 = radial;
                let _e646 = radial;
                let _e648 = phase;
                let _e650 = shaft;
                shaft = (_e650 + (((((_e639 - _e640) * _e642) * _e644) * _e646) * _e648));
            }
            let _e652 = nextT;
            transmission = _e652;
            continue;
        } else {
            break;
        }
        continuing {
            let _e653 = i;
            i = (_e653 + 1i);
        }
    }
    let _e655 = transmission;
    let _e656 = scatter;
    let _e657 = shaft;
    return vec3<f32>(_e655, _e656, _e657);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_54: vec3<f32>;
    var param_55: vec3<f32>;
    var param_56: vec4<f32>;
    var param_57: vec4<f32>;
    var param_58: f32;
    var param_59: vec4<f32>;
    var param_60: vec4<f32>;
    var param_61: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_62: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_63: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_64: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_65: u32;
    var param_66: vec2<f32>;
    var param_67: i32;
    var sampledColor1_: vec4<f32>;
    var param_68: u32;
    var param_69: vec2<f32>;
    var param_70: i32;
    var sampledColor2_: vec4<f32>;
    var param_71: u32;
    var param_72: vec2<f32>;
    var param_73: i32;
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
    var param_74: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_75: vec3<f32>;
    var param_76: vec3<f32>;
    var param_77: vec2<f32>;
    var param_78: f32;
    var fogAmount: f32;
    var param_79: f32;
    var param_80: vec4<f32>;
    var phi_1947_: bool;
    var phi_2021_: bool;

    let _e244 = unnamed.fogEyeT[3u];
    if (_e244 > 0f) {
        let _e246 = fog_tex_coord_1;
        let _e248 = unnamed.fogEyeT;
        let _e252 = unnamed.fogEyeT;
        param_54 = _e252.xyz;
        param_55 = (_e246 - _e248.xyz);
        let _e255 = unnamed.fogDistanceVector;
        param_56 = _e255;
        let _e257 = unnamed.fogDepthVector;
        param_57 = _e257;
        let _e260 = unnamed.fogEyeT[3u];
        param_58 = _e260;
        let _e262 = unnamed.fogLamp;
        param_59 = _e262;
        let _e264 = unnamed.fogMaskA;
        param_60 = _e264;
        let _e266 = unnamed.fogMaskB;
        param_61 = _e266;
        let _e267 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_54), (&param_55), (&param_56), (&param_57), (&param_58), (&param_59), (&param_60), (&param_61));
        transfer = _e267;
        let _e269 = transfer[0u];
        opacity = (1f - _e269);
        let _e272 = unnamed.fogColor;
        let _e275 = transfer[1u];
        let _e278 = unnamed.fogRgb;
        let _e281 = transfer[2u];
        let _e284 = opacity;
        let _e287 = (((_e272.xyz * _e275) + (_e278.xyz * _e281)) / vec3(max(_e284, 0.000001f)));
        let _e288 = opacity;
        let _e291 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e287.x, _e287.y, _e287.z, (_e288 * _e291));
    } else {
        let _e300 = unnamed.packed_indices[0i][3u];
        let _e306 = unnamed.packed_indices[0i][3u];
        let _e311 = fog_tex_coord_1;
        let _e313 = textureSample(wired_bindless_images[(_e300 & 4095u)], wired_bindless_samplers[((_e306 >> bitcast<u32>(12i)) & 255u)], _e311.xy);
        let _e315 = unnamed.fogColor;
        fog = (_e313 * _e315);
    }
    let _e317 = frag_color0In_1;
    param_62 = _e317.xyz;
    let _e319 = sRGBToLinear_u0028_vf3_u003b((&param_62));
    let _e321 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e319.x, _e319.y, _e319.z, _e321);
    let _e326 = frag_color1In_1;
    param_63 = _e326.xyz;
    let _e328 = sRGBToLinear_u0028_vf3_u003b((&param_63));
    let _e330 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e328.x, _e328.y, _e328.z, _e330);
    let _e335 = frag_color2In_1;
    param_64 = _e335.xyz;
    let _e337 = sRGBToLinear_u0028_vf3_u003b((&param_64));
    let _e339 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e337.x, _e337.y, _e337.z, _e339);
    param_65 = 0u;
    let _e344 = frag_tex_coord0_1;
    param_66 = _e344;
    param_67 = 0i;
    let _e345 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_65), (&param_66), (&param_67));
    sampledColor0_ = _e345;
    param_68 = 1u;
    let _e346 = frag_tex_coord1_1;
    param_69 = _e346;
    param_70 = 1i;
    let _e347 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_68), (&param_69), (&param_70));
    sampledColor1_ = _e347;
    param_71 = 2u;
    let _e348 = frag_tex_coord2_1;
    param_72 = _e348;
    param_73 = 2i;
    let _e349 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_71), (&param_72), (&param_73));
    sampledColor2_ = _e349;
    let _e350 = sampledColor0_;
    let _e351 = frag_color0_;
    color0_ = (_e350 * _e351);
    if override_type_3_5 {
        let _e353 = sampledColor1_;
        let _e354 = frag_color1_;
        color1_ = (_e353 * _e354);
        let _e356 = sampledColor2_;
        let _e357 = frag_color2_;
        color2_ = (_e356 * _e357);
        let _e359 = color0_;
        let _e361 = color1_;
        let _e364 = color2_;
        let _e366 = ((_e359.xyz + _e361.xyz) + _e364.xyz);
        let _e368 = color0_[3u];
        let _e370 = color1_[3u];
        let _e373 = color2_[3u];
        base = vec4<f32>(_e366.x, _e366.y, _e366.z, ((_e368 * _e370) * _e373));
    } else {
        if override_type_3_6 {
            let _e379 = sampledColor1_;
            let _e380 = frag_color1_;
            color1_1 = (_e379 * _e380);
            let _e382 = sampledColor2_;
            let _e383 = frag_color2_;
            color2_1 = (_e382 * _e383);
            let _e386 = color0_[3u];
            let _e387 = color0_;
            color0_ = (_e387 * _e386);
            let _e390 = color1_1[3u];
            let _e391 = color1_1;
            color1_1 = (_e391 * _e390);
            let _e394 = color2_1[3u];
            let _e395 = color2_1;
            color2_1 = (_e395 * _e394);
            let _e397 = color0_;
            let _e399 = color1_1;
            let _e402 = color2_1;
            let _e404 = ((_e397.xyz + _e399.xyz) + _e402.xyz);
            let _e406 = color0_[3u];
            let _e408 = color1_1[3u];
            let _e411 = color2_1[3u];
            base = vec4<f32>(_e404.x, _e404.y, _e404.z, ((_e406 * _e408) * _e411));
        } else {
            if override_type_3_7 {
                let _e417 = sampledColor1_;
                let _e418 = frag_color1_;
                color1_2 = (_e417 * _e418);
                let _e420 = sampledColor2_;
                let _e421 = frag_color2_;
                color2_2 = (_e420 * _e421);
                let _e424 = color0_[3u];
                let _e426 = color0_;
                color0_ = (_e426 * (1f - _e424));
                let _e429 = color1_2[3u];
                let _e431 = color1_2;
                color1_2 = (_e431 * (1f - _e429));
                let _e434 = color2_2[3u];
                let _e436 = color2_2;
                color2_2 = (_e436 * (1f - _e434));
                let _e438 = color0_;
                let _e440 = color1_2;
                let _e443 = color2_2;
                let _e445 = ((_e438.xyz + _e440.xyz) + _e443.xyz);
                let _e447 = color0_[3u];
                let _e449 = color1_2[3u];
                let _e452 = color2_2[3u];
                base = vec4<f32>(_e445.x, _e445.y, _e445.z, ((_e447 * _e449) * _e452));
            } else {
                if override_type_3_8 {
                    let _e458 = sampledColor1_;
                    let _e459 = frag_color1_;
                    color1_3 = (_e458 * _e459);
                    let _e461 = sampledColor2_;
                    let _e462 = frag_color2_;
                    color2_3 = (_e461 * _e462);
                    let _e464 = color0_;
                    let _e465 = color1_3;
                    let _e467 = color1_3[3u];
                    let _e470 = color2_3;
                    let _e472 = color2_3[3u];
                    base = mix(mix(_e464, _e465, vec4(_e467)), _e470, vec4(_e472));
                } else {
                    if override_type_3_9 {
                        let _e475 = sampledColor1_;
                        let _e476 = frag_color1_;
                        color1_4 = (_e475 * _e476);
                        let _e478 = sampledColor2_;
                        let _e479 = frag_color2_;
                        color2_4 = (_e478 * _e479);
                        let _e481 = color2_4;
                        let _e482 = color1_4;
                        let _e483 = color0_;
                        let _e485 = color1_4[3u];
                        let _e489 = color2_4[3u];
                        base = mix(_e481, mix(_e482, _e483, vec4(_e485)), vec4(_e489));
                    } else {
                        if override_type_3_10 {
                            let _e492 = sampledColor1_;
                            let _e493 = frag_color1_;
                            color1_5 = (_e492 * _e493);
                            let _e495 = sampledColor2_;
                            let _e496 = frag_color2_;
                            color2_5 = (_e495 * _e496);
                            let _e498 = color2_5;
                            let _e500 = color2_5[3u];
                            let _e503 = color1_5;
                            let _e505 = color1_5[3u];
                            let _e509 = color0_;
                            base = (((_e498 + vec4(_e500)) * (_e503 + vec4(_e505))) * _e509);
                        } else {
                            let _e511 = sampledColor1_;
                            let _e512 = frag_color1_;
                            color1_6 = (_e511 * _e512);
                            let _e514 = sampledColor2_;
                            let _e515 = frag_color2_;
                            color2_6 = (_e514 * _e515);
                            let _e517 = color0_;
                            let _e519 = color1_6;
                            let _e522 = color2_6;
                            let _e524 = ((_e517.xyz * _e519.xyz) * _e522.xyz);
                            base[0u] = _e524.x;
                            base[1u] = _e524.y;
                            base[2u] = _e524.z;
                            let _e532 = color0_[3u];
                            let _e534 = color1_6[3u];
                            let _e537 = color2_6[3u];
                            base[3u] = ((_e532 * _e534) * _e537);
                        }
                    }
                }
            }
        }
    }
    let _e540 = base;
    param_74 = _e540.xyz;
    let _e542 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_74));
    base[0u] = _e542.x;
    base[1u] = _e542.y;
    base[2u] = _e542.z;
    phi_1947_ = override_type_3_11;
    if override_type_3_11 {
        let _e550 = unnamed.worldLightParams;
        phi_1947_ = any((_e550.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e555 = phi_1947_;
    if _e555 {
        let _e558 = unnamed.worldLightParams[1u];
        wetness = clamp(_e558, 0f, 1f);
        let _e562 = unnamed.worldLightParams[2u];
        frost = clamp(_e562, 0f, 1f);
        let _e564 = base;
        luminance = dot(_e564.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e567 = wetness;
        let _e569 = base;
        let _e571 = (_e569.xyz * mix(1f, 0.82f, _e567));
        base[0u] = _e571.x;
        base[1u] = _e571.y;
        base[2u] = _e571.z;
        let _e578 = base;
        let _e580 = luminance;
        let _e582 = luminance;
        let _e584 = luminance;
        let _e586 = frost;
        let _e589 = mix(_e578.xyz, vec3<f32>((_e580 * 0.88f), (_e582 * 0.94f), _e584), vec3((_e586 * 0.55f)));
        base[0u] = _e589.x;
        base[1u] = _e589.y;
        base[2u] = _e589.z;
    }
    let _e598 = unnamed.materialFactors[0u];
    if (_e598 >= 0f) {
        let _e601 = unnamed.materialBaseColor;
        let _e602 = base;
        base = (_e602 * _e601);
    }
    let _e607 = unnamed.packed_indices[2i][3u];
    let _e609 = ((_e607 != 0u) && override_type_3_12);
    phi_2021_ = _e609;
    if _e609 {
        let _e610 = textureDimensions(gtaoMap, 0i);
        phi_2021_ = (vec2<i32>(_e610).x > 8i);
    }
    let _e615 = phi_2021_;
    if _e615 {
        let _e616 = sampledColor0_;
        tint_1 = _e616.xyz;
        if override_type_3_13 {
            let _e618 = sampledColor1_;
            tint_1 = _e618.xyz;
        }
        let _e620 = sampledColor0_;
        baked_1 = _e620.xyz;
        if override_type_3_14 {
            let _e622 = sampledColor1_;
            baked_1 = _e622.xyz;
        }
        if override_type_3_15 {
            let _e624 = sampledColor2_;
            baked_1 = _e624.xyz;
        }
        let _e626 = gl_FragCoord_1;
        let _e629 = textureLoad(gtaoMap, vec2<i32>(_e626.xy), 0i);
        let _e630 = tint_1;
        param_75 = _e630;
        let _e631 = baked_1;
        param_76 = _e631;
        param_77 = _e629.xy;
        let _e634 = gl_FragCoord_1[3u];
        param_78 = _e634;
        let _e635 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_75), (&param_76), (&param_77), (&param_78));
        let _e636 = base;
        let _e638 = (_e636.xyz * _e635);
        base[0u] = _e638.x;
        base[1u] = _e638.y;
        base[2u] = _e638.z;
    }
    let _e645 = color0_;
    let _e648 = unnamed.emissionRadiance;
    let _e651 = base;
    let _e653 = (_e651.xyz + (_e645.xyz * _e648.xyz));
    base[0u] = _e653.x;
    base[1u] = _e653.y;
    base[2u] = _e653.z;
    let _e660 = wired_advanced_fog_enabled_u0028_();
    if _e660 {
        let _e661 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e661;
        if override_type_3_16 {
            let _e662 = fogAmount;
            let _e664 = base;
            let _e666 = (_e664.xyz * (1f - _e662));
            base[0u] = _e666.x;
            base[1u] = _e666.y;
            base[2u] = _e666.z;
        } else {
            if override_type_3_17 {
                let _e673 = fogAmount;
                let _e675 = base;
                base = (_e675 * (1f - _e673));
            } else {
                if override_type_3_18 {
                    let _e677 = fogAmount;
                    let _e680 = base[3u];
                    base[3u] = (_e680 * (1f - _e677));
                } else {
                    let _e683 = base;
                    let _e686 = unnamed.advancedFogColorDensity;
                    let _e688 = fogAmount;
                    let _e690 = mix(_e683.xyz, _e686.xyz, vec3(_e688));
                    base[0u] = _e690.x;
                    base[1u] = _e690.y;
                    base[2u] = _e690.z;
                }
            }
        }
    } else {
        if override_type_3_19 {
            let _e697 = base;
            let _e700 = fog[3u];
            let _e702 = (_e697.xyz * (1f - _e700));
            base[0u] = _e702.x;
            base[1u] = _e702.y;
            base[2u] = _e702.z;
        } else {
            if override_type_3_20 {
                let _e709 = base;
                let _e711 = fog[3u];
                base = (_e709 * (1f - _e711));
            } else {
                if override_type_3_21 {
                    let _e715 = base[3u];
                    let _e717 = fog[3u];
                    base[3u] = (_e715 * (1f - _e717));
                } else {
                    let _e721 = base;
                    let _e722 = fog;
                    let _e724 = fog[3u];
                    base = mix(_e721, _e722, vec4(_e724));
                }
            }
        }
    }
    if override_type_3_22 {
        let _e728 = base[3u];
        if (_e728 == 0f) {
            discard;
        }
    } else {
        if override_type_3_23 {
            let _e730 = base;
            let _e732 = base;
            if (dot(_e730.xyz, _e732.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e736 = base;
    out_color = _e736;
    param_79 = 1f;
    let _e737 = base;
    param_80 = _e737;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_79), (&param_80));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    main_1();
    let _e27 = out_temporal_velocity;
    let _e28 = out_temporal_validity;
    let _e29 = out_color;
    return FragmentOutput(_e27, _e28, _e29);
}
