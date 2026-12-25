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

    let _e173 = (*value);
    let _e174 = (*value);
    let _e176 = all((_e173 == _e174));
    phi_149_ = _e176;
    if _e176 {
        let _e177 = (*value);
        phi_149_ = all((abs(_e177) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e182 = phi_149_;
    return _e182;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_134_: bool;

    let _e173 = (*value_1);
    let _e174 = (*value_1);
    let _e176 = all((_e173 == _e174));
    phi_134_ = _e176;
    if _e176 {
        let _e177 = (*value_1);
        phi_134_ = all((abs(_e177) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e182 = phi_134_;
    return _e182;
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
    let _e184 = temporalOutcome_1;
    let _e185 = (_e184 != 1u);
    phi_173_ = _e185;
    if !(_e185) {
        let _e187 = temporalCurrentClip_1;
        param = _e187;
        let _e188 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_173_ = !(_e188);
    }
    let _e191 = phi_173_;
    phi_182_ = _e191;
    if !(_e191) {
        let _e193 = temporalPreviousClip_1;
        param_1 = _e193;
        let _e194 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_182_ = !(_e194);
    }
    let _e197 = phi_182_;
    phi_192_ = _e197;
    if !(_e197) {
        let _e200 = temporalCurrentClip_1[3u];
        phi_192_ = (_e200 <= 0.000001f);
    }
    let _e203 = phi_192_;
    phi_199_ = _e203;
    if !(_e203) {
        let _e206 = temporalPreviousClip_1[3u];
        phi_199_ = (_e206 <= 0.000001f);
    }
    let _e209 = phi_199_;
    if _e209 {
        return;
    }
    let _e210 = temporalCurrentClip_1;
    let _e213 = temporalCurrentClip_1[3u];
    currentNdc = (_e210.xy / vec2(_e213));
    let _e216 = temporalPreviousClip_1;
    let _e219 = temporalPreviousClip_1[3u];
    previousNdc = (_e216.xy / vec2(_e219));
    let _e222 = currentNdc;
    param_2 = _e222;
    let _e223 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e224 = !(_e223);
    phi_228_ = _e224;
    if !(_e224) {
        let _e226 = previousNdc;
        param_3 = _e226;
        let _e227 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_228_ = !(_e227);
    }
    let _e230 = phi_228_;
    if _e230 {
        return;
    }
    let _e231 = currentNdc;
    currentUv = ((_e231 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e234 = previousNdc;
    previousUv = ((_e234 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e237 = currentUv;
    let _e238 = previousUv;
    velocity = (_e237 - _e238);
    let _e240 = velocity;
    param_4 = _e240;
    let _e241 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e241) {
        return;
    }
    let _e243 = velocity;
    out_temporal_velocity = _e243;
    let _e244 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e244, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e175 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e175 + 0.5f));
    let _e180 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e182 = fogType;
    let _e185 = fogType;
    return (((_e180 > 0.5f) && (_e182 >= 1i)) && (_e185 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e175 = wired_advanced_fog_enabled_u0028_();
    if !(_e175) {
        return 0f;
    }
    let _e178 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e178, 0.000001f));
    let _e183 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e183 + 0.5f));
    let _e186 = fogType_1;
    if (_e186 == 1i) {
        let _e190 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e190 <= 0f) {
            return 0f;
        }
        let _e192 = viewDepth;
        let _e195 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e192 / _e195), 0f, 1f);
    }
    let _e200 = unnamed.advancedFogColorDensity[3u];
    let _e202 = viewDepth;
    opticalDepth = (max(_e200, 0f) * _e202);
    let _e204 = fogType_1;
    if (_e204 == 2i) {
        let _e206 = opticalDepth;
        return clamp((1f - exp(-(_e206))), 0f, 1f);
    }
    let _e211 = opticalDepth;
    let _e212 = opticalDepth;
    return clamp((1f - exp(-((_e211 * _e212)))), 0f, 1f);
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

    let _e185 = (*hist)[1u];
    let _e186 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e185 * _e186) - 1f))));
    let _e193 = (*hist)[0u];
    raw = clamp(_e193, 0f, 1f);
    let _e195 = raw;
    let _e196 = raw;
    let _e200 = confidence;
    v = mix(1f, (_e195 * (0.35f + (0.65f * _e196))), _e200);
    let _e202 = (*tint);
    c = clamp(_e202, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e204 = c;
    let _e207 = v;
    let _e209 = c;
    let _e213 = v;
    let _e215 = c;
    let _e219 = v;
    bounce = (((((((((_e204 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e207) - (_e209 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e213) + (_e215 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e219);
    let _e221 = (*baked);
    light = dot(_e221, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e223 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e223)));
    let _e227 = weight;
    let _e229 = v;
    let _e231 = v;
    gain = (1f - (((0.72f * _e227) * _e229) * (1f - _e231)));
    let _e235 = gain;
    let _e236 = bounce;
    let _e237 = v;
    let _e240 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e236, vec3(_e237), vec3<f32>(1f, 1f, 1f)), vec3(_e240)) * _e235);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e175 = (*shell);
    filtered = (1f + ((_e175 - 1f) * 0.35f));
    let _e179 = (*opaque);
    let _e180 = filtered;
    let _e182 = (*opaque);
    let _e183 = filtered;
    return select(_e183, _e182, (_e179 < _e180));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_508_: bool;

    let _e178 = (*receiver);
    let _e179 = (*bias);
    z = (_e178 - _e179);
    let _e181 = (*modelDepth);
    let _e182 = z;
    let _e183 = (_e181 >= _e182);
    phi_508_ = _e183;
    if !(_e183) {
        let _e185 = (*worldDepth);
        let _e186 = (*modelDepth);
        let _e188 = (*worldDepth);
        let _e189 = z;
        phi_508_ = ((_e185 > _e186) && (_e188 < _e189));
    }
    let _e193 = phi_508_;
    if _e193 {
        return 1f;
    }
    let _e194 = (*receiver);
    let _e195 = (*modelDepth);
    gap = ((_e194 - _e195) * 8192f);
    let _e198 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e198)));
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

    let _e208 = (*receiver_1);
    let _e209 = (*bias_1);
    z_1 = (_e208 - _e209);
    let _e211 = (*d00_);
    let _e212 = (*d10_);
    let _e214 = (*d01_);
    let _e215 = (*d11_);
    let _e218 = z_1;
    if (min(min(_e211, _e212), min(_e214, _e215)) >= _e218) {
        return 1f;
    }
    let _e220 = (*worldDepth_1);
    param_5 = _e220;
    let _e221 = (*d00_);
    param_6 = _e221;
    let _e222 = (*receiver_1);
    param_7 = _e222;
    let _e223 = (*bias_1);
    param_8 = _e223;
    let _e224 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e224;
    let _e225 = (*worldDepth_1);
    param_9 = _e225;
    let _e226 = (*d10_);
    param_10 = _e226;
    let _e227 = (*receiver_1);
    param_11 = _e227;
    let _e228 = (*bias_1);
    param_12 = _e228;
    let _e229 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e229;
    let _e230 = (*worldDepth_1);
    param_13 = _e230;
    let _e231 = (*d01_);
    param_14 = _e231;
    let _e232 = (*receiver_1);
    param_15 = _e232;
    let _e233 = (*bias_1);
    param_16 = _e233;
    let _e234 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e234;
    let _e235 = (*worldDepth_1);
    param_17 = _e235;
    let _e236 = (*d11_);
    param_18 = _e236;
    let _e237 = (*receiver_1);
    param_19 = _e237;
    let _e238 = (*bias_1);
    param_20 = _e238;
    let _e239 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e239;
    let _e240 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e240);
    let _e242 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e242);
    let _e244 = a;
    let _e245 = b;
    let _e246 = a;
    let _e248 = (*x);
    row0_ = (_e244 + ((_e245 - _e246) * _e248));
    let _e251 = c_1;
    let _e252 = d;
    let _e253 = c_1;
    let _e255 = (*x);
    row1_ = (_e251 + ((_e252 - _e253) * _e255));
    let _e258 = row0_;
    let _e259 = row1_;
    let _e260 = row0_;
    let _e262 = (*y);
    mean = (_e258 + ((_e259 - _e260) * _e262));
    let _e265 = a;
    let _e266 = a;
    let _e268 = b;
    let _e269 = b;
    let _e271 = a;
    let _e272 = a;
    let _e275 = (*x);
    sq0_ = ((_e265 * _e266) + (((_e268 * _e269) - (_e271 * _e272)) * _e275));
    let _e278 = c_1;
    let _e279 = c_1;
    let _e281 = d;
    let _e282 = d;
    let _e284 = c_1;
    let _e285 = c_1;
    let _e288 = (*x);
    sq1_ = ((_e278 * _e279) + (((_e281 * _e282) - (_e284 * _e285)) * _e288));
    let _e291 = sq0_;
    let _e292 = sq1_;
    let _e293 = sq0_;
    let _e295 = (*y);
    let _e298 = mean;
    let _e299 = mean;
    variance = ((_e291 + ((_e292 - _e293) * _e295)) - (_e298 * _e299));
    let _e302 = mean;
    let _e303 = variance;
    return (_e302 - (1.75f * _e303));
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

    let _e186 = (*q);
    let _e192 = textureLoad(shadowMap, vec2<i32>(_e186.x, _e186.y), i32(_e186.z), 0i);
    let _e193 = (*q);
    let _e194 = (_e193 + vec3<i32>(1i, 0i, 0i));
    let _e200 = textureLoad(shadowMap, vec2<i32>(_e194.x, _e194.y), i32(_e194.z), 0i);
    let _e201 = (*q);
    let _e202 = (_e201 + vec3<i32>(0i, 1i, 0i));
    let _e208 = textureLoad(shadowMap, vec2<i32>(_e202.x, _e202.y), i32(_e202.z), 0i);
    let _e209 = (*q);
    let _e210 = (_e209 + vec3<i32>(1i, 1i, 0i));
    let _e216 = textureLoad(shadowMap, vec2<i32>(_e210.x, _e210.y), i32(_e210.z), 0i);
    let _e217 = (*world);
    param_21 = _e217;
    param_22 = _e192.x;
    param_23 = _e200.x;
    param_24 = _e208.x;
    param_25 = _e216.x;
    let _e223 = (*f)[0u];
    param_26 = _e223;
    let _e225 = (*f)[1u];
    param_27 = _e225;
    let _e226 = (*z_2);
    param_28 = _e226;
    let _e227 = (*bias_2);
    param_29 = _e227;
    let _e228 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e228;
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
        let _e197 = c_2;
        if (_e197 < 3i) {
            let _e199 = c_2;
            let _e202 = unnamed.cascadeMVP[_e199];
            let _e203 = (*worldPos);
            p = (_e202 * vec4<f32>(_e203.x, _e203.y, _e203.z, 1f)).xyz;
            let _e211 = p[0u];
            let _e214 = p[1u];
            let _e217 = (max(abs(_e211), abs(_e214)) >= 0.99f);
            phi_760_ = _e217;
            if !(_e217) {
                let _e220 = p[2u];
                phi_760_ = (_e220 <= 0f);
            }
            let _e223 = phi_760_;
            phi_767_ = _e223;
            if !(_e223) {
                let _e226 = p[2u];
                phi_767_ = (_e226 >= 1f);
            }
            let _e229 = phi_767_;
            if _e229 {
                continue;
            }
            let _e230 = c_2;
            (*outCascade) = _e230;
            let _e231 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e231).y;
            let _e234 = p;
            let _e238 = edge;
            texel = ((_e234.xy + vec2(1f)) * (0.5f * f32(_e238)));
            let _e242 = texel;
            let _e243 = vec2<i32>(_e242);
            let _e244 = c_2;
            let _e247 = vec3<i32>(_e243.x, _e243.y, _e244);
            let _e253 = textureLoad(shadowMap, vec2<i32>(_e247.x, _e247.y), i32(_e247.z), 0i);
            world_1 = _e253.x;
            let _e255 = texel;
            let _e258 = vec2<i32>((_e255 - vec2(0.5f)));
            let _e259 = c_2;
            let _e263 = edge;
            q_1 = (vec3<i32>(_e258.x, _e258.y, _e259) + vec3<i32>(_e263, 0i, 0i));
            let _e266 = texel;
            f_1 = fract((_e266 - vec2(0.5f)));
            let _e270 = c_2;
            let _e271 = c_2;
            bias_3 = ((1.5f + (f32((_e270 * _e271)) * 2f)) / 8192f);
            let _e277 = q_1;
            param_30 = _e277;
            let _e278 = f_1;
            param_31 = _e278;
            let _e279 = world_1;
            param_32 = _e279;
            let _e281 = p[2u];
            param_33 = _e281;
            let _e282 = bias_3;
            param_34 = _e282;
            let _e283 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e283;
            let _e286 = unnamed.cascadeSplits[3u];
            if (_e286 <= 0f) {
                let _e288 = opaque_1;
                return _e288;
            }
            let _e289 = q_1;
            let _e290 = edge;
            param_35 = (_e289 + vec3<i32>(_e290, 0i, 0i));
            let _e293 = f_1;
            param_36 = _e293;
            let _e294 = world_1;
            param_37 = _e294;
            let _e296 = p[2u];
            param_38 = _e296;
            let _e297 = bias_3;
            param_39 = _e297;
            let _e298 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e298;
            let _e299 = opaque_1;
            param_40 = _e299;
            let _e300 = shell_1;
            param_41 = _e300;
            let _e301 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e301;
        } else {
            break;
        }
        continuing {
            let _e302 = c_2;
            c_2 = (_e302 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e178 = (*rgb);
    let _e179 = shadowData_1;
    param_42 = _e179.xyz;
    let _e182 = shadowData_1[3u];
    param_43 = _e182;
    let _e183 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e184 = param_44;
    ignoredCascade = _e184;
    return (_e178 * _e183);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e173 = (*staticLighting);
    return (_e173 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;
    var param_48: vec3<f32>;
    var param_49: vec2<f32>;

    param_45 = lightmap_slot;
    let _e178 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e178) {
        let _e180 = (*rgb_1);
        return _e180;
    }
    if override_type_3_ {
        let _e181 = (*rgb_1);
        param_46 = _e181;
        let _e182 = frag_tex_coord0_1;
        param_47 = _e182;
        let _e183 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e183;
    }
    if override_type_3_1 {
        let _e184 = (*rgb_1);
        param_48 = _e184;
        let _e185 = frag_tex_coord1_1;
        param_49 = _e185;
        let _e186 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_48), (&param_49));
        return _e186;
    }
    let _e187 = (*rgb_1);
    return _e187;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e175 = (*rgb_2);
    let _e178 = unnamed.worldLightParams[0u];
    boosted = (_e175 * _e178);
    let _e181 = boosted[0u];
    let _e183 = boosted[1u];
    let _e185 = boosted[2u];
    peak = max(_e181, max(_e183, _e185));
    let _e188 = peak;
    if (_e188 > 1f) {
        let _e190 = peak;
        let _e191 = boosted;
        boosted = (_e191 / vec3(_e190));
    }
    let _e194 = boosted;
    return _e194;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e176 = (*c_3);
    (*c_3) = max(_e176, vec3<f32>(0f, 0f, 0f));
    let _e178 = (*c_3);
    cutoff = (_e178 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e180 = (*c_3);
    lo = (_e180 / vec3(12.92f));
    let _e183 = (*c_3);
    hi = pow(((_e183 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e188 = hi;
    let _e189 = lo;
    let _e190 = cutoff;
    return mix(_e188, _e189, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e190));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_50: vec3<f32>;
    var param_51: vec3<f32>;

    let _e178 = (*role);
    let _e180 = (*role);
    let _e185 = unnamed.packed_indices[(_e178 / 4u)][(_e180 % 4u)];
    let _e188 = (*role);
    let _e190 = (*role);
    let _e195 = unnamed.packed_indices[(_e188 / 4u)][(_e190 % 4u)];
    let _e200 = (*uv);
    let _e201 = textureSample(wired_bindless_images[(_e185 & 4095u)], wired_bindless_samplers[((_e195 >> bitcast<u32>(12i)) & 255u)], _e200);
    c_4 = _e201;
    let _e202 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e202))) == 0i) {
        let _e207 = c_4;
        param_50 = _e207.xyz;
        let _e209 = sRGBToLinear_u0028_vf3_u003b((&param_50));
        c_4[0u] = _e209.x;
        c_4[1u] = _e209.y;
        c_4[2u] = _e209.z;
    }
    let _e216 = (*slot);
    if (lightmap_slot == (_e216 + 1i)) {
        let _e219 = c_4;
        param_51 = _e219.xyz;
        let _e221 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_51));
        c_4[0u] = _e221.x;
        c_4[1u] = _e221.y;
        c_4[2u] = _e221.z;
    }
    let _e228 = c_4;
    return _e228;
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

    let _e240 = (*lower);
    lo_1 = _e240.xyz;
    let _e242 = (*upper);
    hi_1 = _e242.xyz;
    let _e244 = (*ray);
    let _e247 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e244)) / max(abs(_e247), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e251 = lo_1;
    let _e252 = (*eye);
    let _e254 = inv;
    a_1 = ((_e251 - _e252) * _e254);
    let _e256 = hi_1;
    let _e257 = (*eye);
    let _e259 = inv;
    b_1 = ((_e256 - _e257) * _e259);
    let _e261 = a_1;
    let _e262 = b_1;
    nearT = min(_e261, _e262);
    let _e264 = a_1;
    let _e265 = b_1;
    farT = max(_e264, _e265);
    let _e268 = nearT[0u];
    let _e270 = nearT[1u];
    let _e272 = nearT[2u];
    enter = max(0f, max(_e268, max(_e270, _e272)));
    let _e277 = farT[0u];
    let _e279 = farT[1u];
    let _e281 = farT[2u];
    leave = min(1f, min(_e277, min(_e279, _e281)));
    let _e285 = leave;
    let _e286 = enter;
    if (_e285 <= _e286) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e289 = (*lower)[3u];
    let _e291 = scale;
    p_1 = floor((vec4(_e289) / _e291));
    let _e295 = (*upper)[3u];
    let _e297 = scale;
    q_2 = floor((vec4(_e295) / _e297));
    let _e300 = p_1;
    let _e301 = p_1;
    p_1 = ((_e300 - (floor((_e301 / vec4(64f))) * 64f)) / vec4(63f));
    let _e309 = q_2;
    let _e310 = q_2;
    q_2 = ((_e309 - (floor((_e310 / vec4(64f))) * 64f)) / vec4(63f));
    let _e318 = hi_1;
    let _e319 = lo_1;
    extent = ((_e318 - _e319) + vec3<f32>(0f, 0f, 128f));
    let _e322 = lo_1;
    let _e323 = p_1;
    let _e325 = extent;
    lightA = (_e322 + (_e323.xyz * _e325));
    let _e328 = lo_1;
    let _e329 = q_2;
    let _e331 = extent;
    lightB = (_e328 + (_e329.xyz * _e331));
    let _e335 = hi_1[2u];
    let _e337 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e335 - _e337) * 0.4f)));
    let _e342 = (*ray);
    distanceToSurface = max(length(_e342), 0.0001f);
    let _e345 = (*ray);
    let _e346 = distanceToSurface;
    direction = (_e345 / vec3(_e346));
    let _e349 = leave;
    let _e350 = enter;
    strideT = ((_e349 - _e350) * 0.25f);
    let _e353 = distanceToSurface;
    let _e354 = strideT;
    let _e356 = (*extinction);
    stepStops = ((_e353 * _e354) * _e356);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e358 = lo_1;
    let _e359 = (*lamp);
    let _e362 = (*lamp)[3u];
    gridLo = max(_e358, (_e359.xyz - vec3(_e362)));
    let _e366 = hi_1;
    let _e367 = (*lamp);
    let _e370 = (*lamp)[3u];
    gridHi = min(_e366, (_e367.xyz + vec3(_e370)));
    let _e374 = gridHi;
    let _e375 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e374 - _e375), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e379 = i;
        if (_e379 < 4i) {
            let _e381 = (*eye);
            let _e382 = (*ray);
            let _e383 = enter;
            let _e384 = i;
            let _e387 = strideT;
            pos = (_e381 + (_e382 * (_e383 + ((f32(_e384) + 0.5f) * _e387))));
            let _e393 = hi_1[2u];
            let _e395 = pos[2u];
            height = max((_e393 - _e395), 0f);
            let _e398 = pos;
            fold = sin(dot(_e398, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e401 = fold;
            let _e402 = pos;
            let _e404 = fold;
            strata = (_e401 * sin((dot(_e402, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e404)));
            let _e408 = height;
            let _e409 = strata;
            layer = max(0f, (_e408 * (1f + (0.32f * _e409))));
            let _e414 = edge_1;
            let _e415 = layer;
            let _e417 = height;
            let _e423 = strata;
            density = ((smoothstep(0f, _e414, _e415) * (0.78f + (0.42f * min((_e417 / 64f), 1f)))) * (1f + (0.22f * _e423)));
            let _e427 = transmission;
            let _e428 = stepStops;
            let _e430 = density;
            nextT = (_e427 * exp2((-(_e428) * _e430)));
            let _e434 = lightA;
            let _e435 = pos;
            da = (_e434 - _e435);
            let _e437 = lightB;
            let _e438 = pos;
            db = (_e437 - _e438);
            let _e440 = da;
            let _e441 = da;
            fallA = (16384f / (16384f + dot(_e440, _e441)));
            let _e445 = db;
            let _e446 = db;
            fallB = (16384f / (16384f + dot(_e445, _e446)));
            let _e451 = p_1[3u];
            let _e452 = fallA;
            let _e454 = direction;
            let _e455 = da;
            let _e458 = fallA;
            let _e465 = q_2[3u];
            let _e466 = fallB;
            let _e468 = direction;
            let _e469 = db;
            let _e472 = fallB;
            direct = (((_e451 * _e452) * (1f + (((0.65f * dot(_e454, _e455)) * sqrt(_e458)) / 128f))) + ((_e465 * _e466) * (1f + (((0.65f * dot(_e468, _e469)) * sqrt(_e472)) / 128f))));
            let _e480 = p_1[3u];
            let _e482 = q_2[3u];
            let _e486 = direct;
            source = ((1f - (0.12f * max(_e480, _e482))) + (1.1f * _e486));
            let _e489 = transmission;
            let _e490 = nextT;
            let _e492 = source;
            let _e494 = scatter;
            scatter = (_e494 + ((_e489 - _e490) * _e492));
            let _e496 = (*lamp);
            let _e498 = pos;
            toLamp = (_e496.xyz - _e498);
            let _e500 = toLamp;
            let _e501 = toLamp;
            d2_ = dot(_e500, _e501);
            let _e504 = (*lamp)[3u];
            let _e505 = (_e504 > 0f);
            phi_1280_ = _e505;
            if _e505 {
                let _e506 = d2_;
                let _e508 = (*lamp)[3u];
                let _e510 = (*lamp)[3u];
                phi_1280_ = (_e506 < (_e508 * _e510));
            }
            let _e514 = phi_1280_;
            if _e514 {
                let _e515 = pos;
                let _e516 = gridLo;
                let _e518 = gridScale;
                uv_1 = clamp((((_e515 - _e516) * _e518) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e522 = uv_1;
                cell = min(floor(_e522), vec3<f32>(6f, 6f, 1f));
                let _e525 = uv_1;
                let _e526 = cell;
                w = (_e525 - _e526);
                let _e529 = cell[0u];
                x_1 = i32(_e529);
                let _e531 = x_1;
                if (_e531 < 4i) {
                    let _e533 = x_1;
                    let _e536 = (*maskA)[(_e533 & 3i)];
                    local = _e536;
                } else {
                    let _e537 = x_1;
                    let _e540 = (*maskB)[(_e537 & 3i)];
                    local = _e540;
                }
                let _e541 = local;
                a0_ = _e541;
                let _e542 = x_1;
                if (_e542 < 3i) {
                    let _e544 = x_1;
                    let _e548 = (*maskA)[((_e544 + 1i) & 3i)];
                    local_1 = _e548;
                } else {
                    let _e549 = x_1;
                    let _e553 = (*maskB)[((_e549 + 1i) & 3i)];
                    local_1 = _e553;
                }
                let _e554 = local_1;
                a1_ = _e554;
                let _e555 = a0_;
                let _e556 = a1_;
                let _e557 = a0_;
                let _e558 = a1_;
                let _e561 = cell[1u];
                let _e564 = cell[2u];
                packedBits = ((vec4<f32>(_e555, _e556, _e557, _e558) * exp2((-(_e561) - (8f * _e564)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e570 = packedBits;
                bits = floor(_e570);
                let _e572 = bits;
                shifted = floor((_e572 * 0.5f));
                let _e575 = bits;
                let _e576 = shifted;
                let _e579 = shifted;
                let _e580 = shifted;
                let _e586 = w[1u];
                vis = mix((_e575 - (_e576 * 2f)), (_e579 - (floor((_e580 * 0.5f)) * 2f)), vec4(_e586));
                let _e589 = vis;
                let _e591 = vis;
                let _e594 = w[0u];
                slices = mix(_e589.xz, _e591.yw, vec2(_e594));
                let _e598 = slices[0u];
                let _e600 = slices[1u];
                let _e602 = w[2u];
                visibility = mix(_e598, _e600, _e602);
                let _e604 = d2_;
                let _e606 = (*lamp)[3u];
                let _e608 = (*lamp)[3u];
                radial = (1f - (_e604 / (_e606 * _e608)));
                let _e612 = direction;
                let _e613 = toLamp;
                let _e615 = d2_;
                mu = (dot(_e612, _e613) / sqrt((_e615 + 64f)));
                let _e619 = mu;
                denom = (1.2025f - (0.9f * _e619));
                let _e622 = denom;
                let _e623 = denom;
                phase = (0.7975f / (_e622 * sqrt(_e623)));
                let _e627 = transmission;
                let _e628 = nextT;
                let _e630 = visibility;
                let _e632 = radial;
                let _e634 = radial;
                let _e636 = phase;
                let _e638 = shaft;
                shaft = (_e638 + (((((_e627 - _e628) * _e630) * _e632) * _e634) * _e636));
            }
            let _e640 = nextT;
            transmission = _e640;
            continue;
        } else {
            break;
        }
        continuing {
            let _e641 = i;
            i = (_e641 + 1i);
        }
    }
    let _e643 = transmission;
    let _e644 = scatter;
    let _e645 = shaft;
    return vec3<f32>(_e643, _e644, _e645);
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
    var phi_1725_: bool;
    var phi_1799_: bool;

    let _e211 = unnamed.fogEyeT[3u];
    if (_e211 > 0f) {
        let _e213 = fog_tex_coord_1;
        let _e215 = unnamed.fogEyeT;
        let _e219 = unnamed.fogEyeT;
        param_52 = _e219.xyz;
        param_53 = (_e213 - _e215.xyz);
        let _e222 = unnamed.fogDistanceVector;
        param_54 = _e222;
        let _e224 = unnamed.fogDepthVector;
        param_55 = _e224;
        let _e227 = unnamed.fogEyeT[3u];
        param_56 = _e227;
        let _e229 = unnamed.fogLamp;
        param_57 = _e229;
        let _e231 = unnamed.fogMaskA;
        param_58 = _e231;
        let _e233 = unnamed.fogMaskB;
        param_59 = _e233;
        let _e234 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_52), (&param_53), (&param_54), (&param_55), (&param_56), (&param_57), (&param_58), (&param_59));
        transfer = _e234;
        let _e236 = transfer[0u];
        opacity = (1f - _e236);
        let _e239 = unnamed.fogColor;
        let _e242 = transfer[1u];
        let _e245 = unnamed.fogRgb;
        let _e248 = transfer[2u];
        let _e251 = opacity;
        let _e254 = (((_e239.xyz * _e242) + (_e245.xyz * _e248)) / vec3(max(_e251, 0.000001f)));
        let _e255 = opacity;
        let _e258 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e254.x, _e254.y, _e254.z, (_e255 * _e258));
    } else {
        let _e267 = unnamed.packed_indices[0i][3u];
        let _e273 = unnamed.packed_indices[0i][3u];
        let _e278 = fog_tex_coord_1;
        let _e280 = textureSample(wired_bindless_images[(_e267 & 4095u)], wired_bindless_samplers[((_e273 >> bitcast<u32>(12i)) & 255u)], _e278.xy);
        let _e282 = unnamed.fogColor;
        fog = (_e280 * _e282);
    }
    param_60 = 0u;
    let _e284 = frag_tex_coord0_1;
    param_61 = _e284;
    param_62 = 0i;
    let _e285 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_60), (&param_61), (&param_62));
    sampledColor0_ = _e285;
    param_63 = 1u;
    let _e286 = frag_tex_coord1_1;
    param_64 = _e286;
    param_65 = 1i;
    let _e287 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor1_ = _e287;
    let _e288 = sampledColor0_;
    color0_ = _e288;
    if override_type_3_2 {
        let _e289 = sampledColor1_;
        color1_ = _e289;
        let _e290 = color0_;
        let _e292 = color1_;
        let _e294 = (_e290.xyz + _e292.xyz);
        let _e296 = color0_[3u];
        let _e298 = color1_[3u];
        base = vec4<f32>(_e294.x, _e294.y, _e294.z, (_e296 * _e298));
    } else {
        if override_type_3_3 {
            let _e304 = sampledColor1_;
            color1_1 = _e304;
            let _e305 = color0_;
            let _e307 = color1_1;
            let _e309 = (_e305.xyz + _e307.xyz);
            let _e311 = color0_[3u];
            let _e313 = color1_1[3u];
            base = vec4<f32>(_e309.x, _e309.y, _e309.z, (_e311 * _e313));
        } else {
            let _e319 = sampledColor1_;
            color1_2 = _e319;
            let _e320 = color0_;
            let _e322 = color1_2;
            let _e324 = (_e320.xyz * _e322.xyz);
            base[0u] = _e324.x;
            base[1u] = _e324.y;
            base[2u] = _e324.z;
            let _e332 = color0_[3u];
            let _e334 = color1_2[3u];
            base[3u] = (_e332 * _e334);
        }
    }
    let _e337 = base;
    param_66 = _e337.xyz;
    let _e339 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_66));
    base[0u] = _e339.x;
    base[1u] = _e339.y;
    base[2u] = _e339.z;
    phi_1725_ = override_type_3_4;
    if override_type_3_4 {
        let _e347 = unnamed.worldLightParams;
        phi_1725_ = any((_e347.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e352 = phi_1725_;
    if _e352 {
        let _e355 = unnamed.worldLightParams[1u];
        wetness = clamp(_e355, 0f, 1f);
        let _e359 = unnamed.worldLightParams[2u];
        frost = clamp(_e359, 0f, 1f);
        let _e361 = base;
        luminance = dot(_e361.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e364 = wetness;
        let _e366 = base;
        let _e368 = (_e366.xyz * mix(1f, 0.82f, _e364));
        base[0u] = _e368.x;
        base[1u] = _e368.y;
        base[2u] = _e368.z;
        let _e375 = base;
        let _e377 = luminance;
        let _e379 = luminance;
        let _e381 = luminance;
        let _e383 = frost;
        let _e386 = mix(_e375.xyz, vec3<f32>((_e377 * 0.88f), (_e379 * 0.94f), _e381), vec3((_e383 * 0.55f)));
        base[0u] = _e386.x;
        base[1u] = _e386.y;
        base[2u] = _e386.z;
    }
    let _e395 = unnamed.materialFactors[0u];
    if (_e395 >= 0f) {
        let _e398 = unnamed.materialBaseColor;
        let _e399 = base;
        base = (_e399 * _e398);
    }
    let _e404 = unnamed.packed_indices[2i][3u];
    let _e406 = ((_e404 != 0u) && override_type_3_5);
    phi_1799_ = _e406;
    if _e406 {
        let _e407 = textureDimensions(gtaoMap, 0i);
        phi_1799_ = (vec2<i32>(_e407).x > 8i);
    }
    let _e412 = phi_1799_;
    if _e412 {
        let _e413 = sampledColor0_;
        tint_1 = _e413.xyz;
        if override_type_3_6 {
            let _e415 = sampledColor1_;
            tint_1 = _e415.xyz;
        }
        let _e417 = sampledColor0_;
        baked_1 = _e417.xyz;
        if override_type_3_7 {
            let _e419 = sampledColor1_;
            baked_1 = _e419.xyz;
        }
        let _e421 = gl_FragCoord_1;
        let _e424 = textureLoad(gtaoMap, vec2<i32>(_e421.xy), 0i);
        let _e425 = tint_1;
        param_67 = _e425;
        let _e426 = baked_1;
        param_68 = _e426;
        param_69 = _e424.xy;
        let _e429 = gl_FragCoord_1[3u];
        param_70 = _e429;
        let _e430 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_67), (&param_68), (&param_69), (&param_70));
        let _e431 = base;
        let _e433 = (_e431.xyz * _e430);
        base[0u] = _e433.x;
        base[1u] = _e433.y;
        base[2u] = _e433.z;
    }
    let _e440 = color0_;
    let _e443 = unnamed.emissionRadiance;
    let _e446 = base;
    let _e448 = (_e446.xyz + (_e440.xyz * _e443.xyz));
    base[0u] = _e448.x;
    base[1u] = _e448.y;
    base[2u] = _e448.z;
    let _e455 = wired_advanced_fog_enabled_u0028_();
    if _e455 {
        let _e456 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e456;
        if override_type_3_8 {
            let _e457 = fogAmount;
            let _e459 = base;
            let _e461 = (_e459.xyz * (1f - _e457));
            base[0u] = _e461.x;
            base[1u] = _e461.y;
            base[2u] = _e461.z;
        } else {
            if override_type_3_9 {
                let _e468 = fogAmount;
                let _e470 = base;
                base = (_e470 * (1f - _e468));
            } else {
                if override_type_3_10 {
                    let _e472 = fogAmount;
                    let _e475 = base[3u];
                    base[3u] = (_e475 * (1f - _e472));
                } else {
                    let _e478 = base;
                    let _e481 = unnamed.advancedFogColorDensity;
                    let _e483 = fogAmount;
                    let _e485 = mix(_e478.xyz, _e481.xyz, vec3(_e483));
                    base[0u] = _e485.x;
                    base[1u] = _e485.y;
                    base[2u] = _e485.z;
                }
            }
        }
    } else {
        if override_type_3_11 {
            let _e492 = base;
            let _e495 = fog[3u];
            let _e497 = (_e492.xyz * (1f - _e495));
            base[0u] = _e497.x;
            base[1u] = _e497.y;
            base[2u] = _e497.z;
        } else {
            if override_type_3_12 {
                let _e504 = base;
                let _e506 = fog[3u];
                base = (_e504 * (1f - _e506));
            } else {
                if override_type_3_13 {
                    let _e510 = base[3u];
                    let _e512 = fog[3u];
                    base[3u] = (_e510 * (1f - _e512));
                } else {
                    let _e516 = base;
                    let _e517 = fog;
                    let _e519 = fog[3u];
                    base = mix(_e516, _e517, vec4(_e519));
                }
            }
        }
    }
    if override_type_3_14 {
        let _e523 = base[3u];
        if (_e523 == 0f) {
            discard;
        }
    } else {
        if override_type_3_15 {
            let _e525 = base;
            let _e527 = base;
            if (dot(_e525.xyz, _e527.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e531 = base;
    out_color = _e531;
    param_71 = 1f;
    let _e532 = base;
    param_72 = _e532;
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
