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
var<private> frag_color0In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wiredTemporalFinite2_u0028_vf2_u003b(value: ptr<function, vec2<f32>>) -> bool {
    var phi_149_: bool;

    let _e167 = (*value);
    let _e168 = (*value);
    let _e170 = all((_e167 == _e168));
    phi_149_ = _e170;
    if _e170 {
        let _e171 = (*value);
        phi_149_ = all((abs(_e171) <= vec2<f32>(0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e176 = phi_149_;
    return _e176;
}

fn wiredTemporalFinite4_u0028_vf4_u003b(value_1: ptr<function, vec4<f32>>) -> bool {
    var phi_134_: bool;

    let _e167 = (*value_1);
    let _e168 = (*value_1);
    let _e170 = all((_e167 == _e168));
    phi_134_ = _e170;
    if _e170 {
        let _e171 = (*value_1);
        phi_134_ = all((abs(_e171) <= vec4<f32>(0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f, 0x1.fffffep+127f)));
    }
    let _e176 = phi_134_;
    return _e176;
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
    let _e178 = temporalOutcome_1;
    let _e179 = (_e178 != 1u);
    phi_173_ = _e179;
    if !(_e179) {
        let _e181 = temporalCurrentClip_1;
        param = _e181;
        let _e182 = wiredTemporalFinite4_u0028_vf4_u003b((&param));
        phi_173_ = !(_e182);
    }
    let _e185 = phi_173_;
    phi_182_ = _e185;
    if !(_e185) {
        let _e187 = temporalPreviousClip_1;
        param_1 = _e187;
        let _e188 = wiredTemporalFinite4_u0028_vf4_u003b((&param_1));
        phi_182_ = !(_e188);
    }
    let _e191 = phi_182_;
    phi_192_ = _e191;
    if !(_e191) {
        let _e194 = temporalCurrentClip_1[3u];
        phi_192_ = (_e194 <= 0.000001f);
    }
    let _e197 = phi_192_;
    phi_199_ = _e197;
    if !(_e197) {
        let _e200 = temporalPreviousClip_1[3u];
        phi_199_ = (_e200 <= 0.000001f);
    }
    let _e203 = phi_199_;
    if _e203 {
        return;
    }
    let _e204 = temporalCurrentClip_1;
    let _e207 = temporalCurrentClip_1[3u];
    currentNdc = (_e204.xy / vec2(_e207));
    let _e210 = temporalPreviousClip_1;
    let _e213 = temporalPreviousClip_1[3u];
    previousNdc = (_e210.xy / vec2(_e213));
    let _e216 = currentNdc;
    param_2 = _e216;
    let _e217 = wiredTemporalFinite2_u0028_vf2_u003b((&param_2));
    let _e218 = !(_e217);
    phi_228_ = _e218;
    if !(_e218) {
        let _e220 = previousNdc;
        param_3 = _e220;
        let _e221 = wiredTemporalFinite2_u0028_vf2_u003b((&param_3));
        phi_228_ = !(_e221);
    }
    let _e224 = phi_228_;
    if _e224 {
        return;
    }
    let _e225 = currentNdc;
    currentUv = ((_e225 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e228 = previousNdc;
    previousUv = ((_e228 * 0.5f) + vec2<f32>(0.5f, 0.5f));
    let _e231 = currentUv;
    let _e232 = previousUv;
    velocity = (_e231 - _e232);
    let _e234 = velocity;
    param_4 = _e234;
    let _e235 = wiredTemporalFinite2_u0028_vf2_u003b((&param_4));
    if !(_e235) {
        return;
    }
    let _e237 = velocity;
    out_temporal_velocity = _e237;
    let _e238 = (*coverageConfidence);
    out_temporal_validity = vec4<f32>(clamp(_e238, 0f, 1f), 0f, 0f, 1f);
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e169 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e169 + 0.5f));
    let _e174 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e176 = fogType;
    let _e179 = fogType;
    return (((_e174 > 0.5f) && (_e176 >= 1i)) && (_e179 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e169 = wired_advanced_fog_enabled_u0028_();
    if !(_e169) {
        return 0f;
    }
    let _e172 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e172, 0.000001f));
    let _e177 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e177 + 0.5f));
    let _e180 = fogType_1;
    if (_e180 == 1i) {
        let _e184 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e184 <= 0f) {
            return 0f;
        }
        let _e186 = viewDepth;
        let _e189 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e186 / _e189), 0f, 1f);
    }
    let _e194 = unnamed.advancedFogColorDensity[3u];
    let _e196 = viewDepth;
    opticalDepth = (max(_e194, 0f) * _e196);
    let _e198 = fogType_1;
    if (_e198 == 2i) {
        let _e200 = opticalDepth;
        return clamp((1f - exp(-(_e200))), 0f, 1f);
    }
    let _e205 = opticalDepth;
    let _e206 = opticalDepth;
    return clamp((1f - exp(-((_e205 * _e206)))), 0f, 1f);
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

    let _e179 = (*hist)[1u];
    let _e180 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e179 * _e180) - 1f))));
    let _e187 = (*hist)[0u];
    raw = clamp(_e187, 0f, 1f);
    let _e189 = raw;
    let _e190 = raw;
    let _e194 = confidence;
    v = mix(1f, (_e189 * (0.35f + (0.65f * _e190))), _e194);
    let _e196 = (*tint);
    c = clamp(_e196, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e198 = c;
    let _e201 = v;
    let _e203 = c;
    let _e207 = v;
    let _e209 = c;
    let _e213 = v;
    bounce = (((((((((_e198 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e201) - (_e203 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e207) + (_e209 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e213);
    let _e215 = (*baked);
    light = dot(_e215, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e217 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e217)));
    let _e221 = weight;
    let _e223 = v;
    let _e225 = v;
    gain = (1f - (((0.72f * _e221) * _e223) * (1f - _e225)));
    let _e229 = gain;
    let _e230 = bounce;
    let _e231 = v;
    let _e234 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e230, vec3(_e231), vec3<f32>(1f, 1f, 1f)), vec3(_e234)) * _e229);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e169 = (*shell);
    filtered = (1f + ((_e169 - 1f) * 0.35f));
    let _e173 = (*opaque);
    let _e174 = filtered;
    let _e176 = (*opaque);
    let _e177 = filtered;
    return select(_e177, _e176, (_e173 < _e174));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_508_: bool;

    let _e172 = (*receiver);
    let _e173 = (*bias);
    z = (_e172 - _e173);
    let _e175 = (*modelDepth);
    let _e176 = z;
    let _e177 = (_e175 >= _e176);
    phi_508_ = _e177;
    if !(_e177) {
        let _e179 = (*worldDepth);
        let _e180 = (*modelDepth);
        let _e182 = (*worldDepth);
        let _e183 = z;
        phi_508_ = ((_e179 > _e180) && (_e182 < _e183));
    }
    let _e187 = phi_508_;
    if _e187 {
        return 1f;
    }
    let _e188 = (*receiver);
    let _e189 = (*modelDepth);
    gap = ((_e188 - _e189) * 8192f);
    let _e192 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e192)));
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

    let _e202 = (*receiver_1);
    let _e203 = (*bias_1);
    z_1 = (_e202 - _e203);
    let _e205 = (*d00_);
    let _e206 = (*d10_);
    let _e208 = (*d01_);
    let _e209 = (*d11_);
    let _e212 = z_1;
    if (min(min(_e205, _e206), min(_e208, _e209)) >= _e212) {
        return 1f;
    }
    let _e214 = (*worldDepth_1);
    param_5 = _e214;
    let _e215 = (*d00_);
    param_6 = _e215;
    let _e216 = (*receiver_1);
    param_7 = _e216;
    let _e217 = (*bias_1);
    param_8 = _e217;
    let _e218 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_5), (&param_6), (&param_7), (&param_8));
    a = _e218;
    let _e219 = (*worldDepth_1);
    param_9 = _e219;
    let _e220 = (*d10_);
    param_10 = _e220;
    let _e221 = (*receiver_1);
    param_11 = _e221;
    let _e222 = (*bias_1);
    param_12 = _e222;
    let _e223 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_9), (&param_10), (&param_11), (&param_12));
    b = _e223;
    let _e224 = (*worldDepth_1);
    param_13 = _e224;
    let _e225 = (*d01_);
    param_14 = _e225;
    let _e226 = (*receiver_1);
    param_15 = _e226;
    let _e227 = (*bias_1);
    param_16 = _e227;
    let _e228 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_13), (&param_14), (&param_15), (&param_16));
    c_1 = _e228;
    let _e229 = (*worldDepth_1);
    param_17 = _e229;
    let _e230 = (*d11_);
    param_18 = _e230;
    let _e231 = (*receiver_1);
    param_19 = _e231;
    let _e232 = (*bias_1);
    param_20 = _e232;
    let _e233 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_17), (&param_18), (&param_19), (&param_20));
    d = _e233;
    let _e234 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e234);
    let _e236 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e236);
    let _e238 = a;
    let _e239 = b;
    let _e240 = a;
    let _e242 = (*x);
    row0_ = (_e238 + ((_e239 - _e240) * _e242));
    let _e245 = c_1;
    let _e246 = d;
    let _e247 = c_1;
    let _e249 = (*x);
    row1_ = (_e245 + ((_e246 - _e247) * _e249));
    let _e252 = row0_;
    let _e253 = row1_;
    let _e254 = row0_;
    let _e256 = (*y);
    mean = (_e252 + ((_e253 - _e254) * _e256));
    let _e259 = a;
    let _e260 = a;
    let _e262 = b;
    let _e263 = b;
    let _e265 = a;
    let _e266 = a;
    let _e269 = (*x);
    sq0_ = ((_e259 * _e260) + (((_e262 * _e263) - (_e265 * _e266)) * _e269));
    let _e272 = c_1;
    let _e273 = c_1;
    let _e275 = d;
    let _e276 = d;
    let _e278 = c_1;
    let _e279 = c_1;
    let _e282 = (*x);
    sq1_ = ((_e272 * _e273) + (((_e275 * _e276) - (_e278 * _e279)) * _e282));
    let _e285 = sq0_;
    let _e286 = sq1_;
    let _e287 = sq0_;
    let _e289 = (*y);
    let _e292 = mean;
    let _e293 = mean;
    variance = ((_e285 + ((_e286 - _e287) * _e289)) - (_e292 * _e293));
    let _e296 = mean;
    let _e297 = variance;
    return (_e296 - (1.75f * _e297));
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

    let _e180 = (*q);
    let _e186 = textureLoad(shadowMap, vec2<i32>(_e180.x, _e180.y), i32(_e180.z), 0i);
    let _e187 = (*q);
    let _e188 = (_e187 + vec3<i32>(1i, 0i, 0i));
    let _e194 = textureLoad(shadowMap, vec2<i32>(_e188.x, _e188.y), i32(_e188.z), 0i);
    let _e195 = (*q);
    let _e196 = (_e195 + vec3<i32>(0i, 1i, 0i));
    let _e202 = textureLoad(shadowMap, vec2<i32>(_e196.x, _e196.y), i32(_e196.z), 0i);
    let _e203 = (*q);
    let _e204 = (_e203 + vec3<i32>(1i, 1i, 0i));
    let _e210 = textureLoad(shadowMap, vec2<i32>(_e204.x, _e204.y), i32(_e204.z), 0i);
    let _e211 = (*world);
    param_21 = _e211;
    param_22 = _e186.x;
    param_23 = _e194.x;
    param_24 = _e202.x;
    param_25 = _e210.x;
    let _e217 = (*f)[0u];
    param_26 = _e217;
    let _e219 = (*f)[1u];
    param_27 = _e219;
    let _e220 = (*z_2);
    param_28 = _e220;
    let _e221 = (*bias_2);
    param_29 = _e221;
    let _e222 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_21), (&param_22), (&param_23), (&param_24), (&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
    return _e222;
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
        let _e191 = c_2;
        if (_e191 < 3i) {
            let _e193 = c_2;
            let _e196 = unnamed.cascadeMVP[_e193];
            let _e197 = (*worldPos);
            p = (_e196 * vec4<f32>(_e197.x, _e197.y, _e197.z, 1f)).xyz;
            let _e205 = p[0u];
            let _e208 = p[1u];
            let _e211 = (max(abs(_e205), abs(_e208)) >= 0.99f);
            phi_760_ = _e211;
            if !(_e211) {
                let _e214 = p[2u];
                phi_760_ = (_e214 <= 0f);
            }
            let _e217 = phi_760_;
            phi_767_ = _e217;
            if !(_e217) {
                let _e220 = p[2u];
                phi_767_ = (_e220 >= 1f);
            }
            let _e223 = phi_767_;
            if _e223 {
                continue;
            }
            let _e224 = c_2;
            (*outCascade) = _e224;
            let _e225 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e225).y;
            let _e228 = p;
            let _e232 = edge;
            texel = ((_e228.xy + vec2(1f)) * (0.5f * f32(_e232)));
            let _e236 = texel;
            let _e237 = vec2<i32>(_e236);
            let _e238 = c_2;
            let _e241 = vec3<i32>(_e237.x, _e237.y, _e238);
            let _e247 = textureLoad(shadowMap, vec2<i32>(_e241.x, _e241.y), i32(_e241.z), 0i);
            world_1 = _e247.x;
            let _e249 = texel;
            let _e252 = vec2<i32>((_e249 - vec2(0.5f)));
            let _e253 = c_2;
            let _e257 = edge;
            q_1 = (vec3<i32>(_e252.x, _e252.y, _e253) + vec3<i32>(_e257, 0i, 0i));
            let _e260 = texel;
            f_1 = fract((_e260 - vec2(0.5f)));
            let _e264 = c_2;
            let _e265 = c_2;
            bias_3 = ((1.5f + (f32((_e264 * _e265)) * 2f)) / 8192f);
            let _e271 = q_1;
            param_30 = _e271;
            let _e272 = f_1;
            param_31 = _e272;
            let _e273 = world_1;
            param_32 = _e273;
            let _e275 = p[2u];
            param_33 = _e275;
            let _e276 = bias_3;
            param_34 = _e276;
            let _e277 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            opaque_1 = _e277;
            let _e280 = unnamed.cascadeSplits[3u];
            if (_e280 <= 0f) {
                let _e282 = opaque_1;
                return _e282;
            }
            let _e283 = q_1;
            let _e284 = edge;
            param_35 = (_e283 + vec3<i32>(_e284, 0i, 0i));
            let _e287 = f_1;
            param_36 = _e287;
            let _e288 = world_1;
            param_37 = _e288;
            let _e290 = p[2u];
            param_38 = _e290;
            let _e291 = bias_3;
            param_39 = _e291;
            let _e292 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_35), (&param_36), (&param_37), (&param_38), (&param_39));
            shell_1 = _e292;
            let _e293 = opaque_1;
            param_40 = _e293;
            let _e294 = shell_1;
            param_41 = _e294;
            let _e295 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_40), (&param_41));
            return _e295;
        } else {
            break;
        }
        continuing {
            let _e296 = c_2;
            c_2 = (_e296 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_42: vec3<f32>;
    var param_43: f32;
    var param_44: i32;

    let _e172 = (*rgb);
    let _e173 = shadowData_1;
    param_42 = _e173.xyz;
    let _e176 = shadowData_1[3u];
    param_43 = _e176;
    let _e177 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_42), (&param_43), (&param_44));
    let _e178 = param_44;
    ignoredCascade = _e178;
    return (_e172 * _e177);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e167 = (*staticLighting);
    return (_e167 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_45: i32;
    var param_46: vec3<f32>;
    var param_47: vec2<f32>;

    param_45 = lightmap_slot;
    let _e170 = wired_csm_receiver_u0028_i1_u003b((&param_45));
    if !(_e170) {
        let _e172 = (*rgb_1);
        return _e172;
    }
    if override_type_3_ {
        let _e173 = (*rgb_1);
        param_46 = _e173;
        let _e174 = frag_tex_coord0_1;
        param_47 = _e174;
        let _e175 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_46), (&param_47));
        return _e175;
    }
    let _e176 = (*rgb_1);
    return _e176;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e169 = (*rgb_2);
    let _e172 = unnamed.worldLightParams[0u];
    boosted = (_e169 * _e172);
    let _e175 = boosted[0u];
    let _e177 = boosted[1u];
    let _e179 = boosted[2u];
    peak = max(_e175, max(_e177, _e179));
    let _e182 = peak;
    if (_e182 > 1f) {
        let _e184 = peak;
        let _e185 = boosted;
        boosted = (_e185 / vec3(_e184));
    }
    let _e188 = boosted;
    return _e188;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e170 = (*c_3);
    (*c_3) = max(_e170, vec3<f32>(0f, 0f, 0f));
    let _e172 = (*c_3);
    cutoff = (_e172 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e174 = (*c_3);
    lo = (_e174 / vec3(12.92f));
    let _e177 = (*c_3);
    hi = pow(((_e177 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e182 = hi;
    let _e183 = lo;
    let _e184 = cutoff;
    return mix(_e182, _e183, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e184));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_48: vec3<f32>;
    var param_49: vec3<f32>;

    let _e172 = (*role);
    let _e174 = (*role);
    let _e179 = unnamed.packed_indices[(_e172 / 4u)][(_e174 % 4u)];
    let _e182 = (*role);
    let _e184 = (*role);
    let _e189 = unnamed.packed_indices[(_e182 / 4u)][(_e184 % 4u)];
    let _e194 = (*uv);
    let _e195 = textureSample(wired_bindless_images[(_e179 & 4095u)], wired_bindless_samplers[((_e189 >> bitcast<u32>(12i)) & 255u)], _e194);
    c_4 = _e195;
    let _e196 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e196))) == 0i) {
        let _e201 = c_4;
        param_48 = _e201.xyz;
        let _e203 = sRGBToLinear_u0028_vf3_u003b((&param_48));
        c_4[0u] = _e203.x;
        c_4[1u] = _e203.y;
        c_4[2u] = _e203.z;
    }
    let _e210 = (*slot);
    if (lightmap_slot == (_e210 + 1i)) {
        let _e213 = c_4;
        param_49 = _e213.xyz;
        let _e215 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_49));
        c_4[0u] = _e215.x;
        c_4[1u] = _e215.y;
        c_4[2u] = _e215.z;
    }
    let _e222 = c_4;
    return _e222;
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

    let _e234 = (*lower);
    lo_1 = _e234.xyz;
    let _e236 = (*upper);
    hi_1 = _e236.xyz;
    let _e238 = (*ray);
    let _e241 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e238)) / max(abs(_e241), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e245 = lo_1;
    let _e246 = (*eye);
    let _e248 = inv;
    a_1 = ((_e245 - _e246) * _e248);
    let _e250 = hi_1;
    let _e251 = (*eye);
    let _e253 = inv;
    b_1 = ((_e250 - _e251) * _e253);
    let _e255 = a_1;
    let _e256 = b_1;
    nearT = min(_e255, _e256);
    let _e258 = a_1;
    let _e259 = b_1;
    farT = max(_e258, _e259);
    let _e262 = nearT[0u];
    let _e264 = nearT[1u];
    let _e266 = nearT[2u];
    enter = max(0f, max(_e262, max(_e264, _e266)));
    let _e271 = farT[0u];
    let _e273 = farT[1u];
    let _e275 = farT[2u];
    leave = min(1f, min(_e271, min(_e273, _e275)));
    let _e279 = leave;
    let _e280 = enter;
    if (_e279 <= _e280) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e283 = (*lower)[3u];
    let _e285 = scale;
    p_1 = floor((vec4(_e283) / _e285));
    let _e289 = (*upper)[3u];
    let _e291 = scale;
    q_2 = floor((vec4(_e289) / _e291));
    let _e294 = p_1;
    let _e295 = p_1;
    p_1 = ((_e294 - (floor((_e295 / vec4(64f))) * 64f)) / vec4(63f));
    let _e303 = q_2;
    let _e304 = q_2;
    q_2 = ((_e303 - (floor((_e304 / vec4(64f))) * 64f)) / vec4(63f));
    let _e312 = hi_1;
    let _e313 = lo_1;
    extent = ((_e312 - _e313) + vec3<f32>(0f, 0f, 128f));
    let _e316 = lo_1;
    let _e317 = p_1;
    let _e319 = extent;
    lightA = (_e316 + (_e317.xyz * _e319));
    let _e322 = lo_1;
    let _e323 = q_2;
    let _e325 = extent;
    lightB = (_e322 + (_e323.xyz * _e325));
    let _e329 = hi_1[2u];
    let _e331 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e329 - _e331) * 0.4f)));
    let _e336 = (*ray);
    distanceToSurface = max(length(_e336), 0.0001f);
    let _e339 = (*ray);
    let _e340 = distanceToSurface;
    direction = (_e339 / vec3(_e340));
    let _e343 = leave;
    let _e344 = enter;
    strideT = ((_e343 - _e344) * 0.25f);
    let _e347 = distanceToSurface;
    let _e348 = strideT;
    let _e350 = (*extinction);
    stepStops = ((_e347 * _e348) * _e350);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e352 = lo_1;
    let _e353 = (*lamp);
    let _e356 = (*lamp)[3u];
    gridLo = max(_e352, (_e353.xyz - vec3(_e356)));
    let _e360 = hi_1;
    let _e361 = (*lamp);
    let _e364 = (*lamp)[3u];
    gridHi = min(_e360, (_e361.xyz + vec3(_e364)));
    let _e368 = gridHi;
    let _e369 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e368 - _e369), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e373 = i;
        if (_e373 < 4i) {
            let _e375 = (*eye);
            let _e376 = (*ray);
            let _e377 = enter;
            let _e378 = i;
            let _e381 = strideT;
            pos = (_e375 + (_e376 * (_e377 + ((f32(_e378) + 0.5f) * _e381))));
            let _e387 = hi_1[2u];
            let _e389 = pos[2u];
            height = max((_e387 - _e389), 0f);
            let _e392 = pos;
            fold = sin(dot(_e392, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e395 = fold;
            let _e396 = pos;
            let _e398 = fold;
            strata = (_e395 * sin((dot(_e396, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e398)));
            let _e402 = height;
            let _e403 = strata;
            layer = max(0f, (_e402 * (1f + (0.32f * _e403))));
            let _e408 = edge_1;
            let _e409 = layer;
            let _e411 = height;
            let _e417 = strata;
            density = ((smoothstep(0f, _e408, _e409) * (0.78f + (0.42f * min((_e411 / 64f), 1f)))) * (1f + (0.22f * _e417)));
            let _e421 = transmission;
            let _e422 = stepStops;
            let _e424 = density;
            nextT = (_e421 * exp2((-(_e422) * _e424)));
            let _e428 = lightA;
            let _e429 = pos;
            da = (_e428 - _e429);
            let _e431 = lightB;
            let _e432 = pos;
            db = (_e431 - _e432);
            let _e434 = da;
            let _e435 = da;
            fallA = (16384f / (16384f + dot(_e434, _e435)));
            let _e439 = db;
            let _e440 = db;
            fallB = (16384f / (16384f + dot(_e439, _e440)));
            let _e445 = p_1[3u];
            let _e446 = fallA;
            let _e448 = direction;
            let _e449 = da;
            let _e452 = fallA;
            let _e459 = q_2[3u];
            let _e460 = fallB;
            let _e462 = direction;
            let _e463 = db;
            let _e466 = fallB;
            direct = (((_e445 * _e446) * (1f + (((0.65f * dot(_e448, _e449)) * sqrt(_e452)) / 128f))) + ((_e459 * _e460) * (1f + (((0.65f * dot(_e462, _e463)) * sqrt(_e466)) / 128f))));
            let _e474 = p_1[3u];
            let _e476 = q_2[3u];
            let _e480 = direct;
            source = ((1f - (0.12f * max(_e474, _e476))) + (1.1f * _e480));
            let _e483 = transmission;
            let _e484 = nextT;
            let _e486 = source;
            let _e488 = scatter;
            scatter = (_e488 + ((_e483 - _e484) * _e486));
            let _e490 = (*lamp);
            let _e492 = pos;
            toLamp = (_e490.xyz - _e492);
            let _e494 = toLamp;
            let _e495 = toLamp;
            d2_ = dot(_e494, _e495);
            let _e498 = (*lamp)[3u];
            let _e499 = (_e498 > 0f);
            phi_1270_ = _e499;
            if _e499 {
                let _e500 = d2_;
                let _e502 = (*lamp)[3u];
                let _e504 = (*lamp)[3u];
                phi_1270_ = (_e500 < (_e502 * _e504));
            }
            let _e508 = phi_1270_;
            if _e508 {
                let _e509 = pos;
                let _e510 = gridLo;
                let _e512 = gridScale;
                uv_1 = clamp((((_e509 - _e510) * _e512) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e516 = uv_1;
                cell = min(floor(_e516), vec3<f32>(6f, 6f, 1f));
                let _e519 = uv_1;
                let _e520 = cell;
                w = (_e519 - _e520);
                let _e523 = cell[0u];
                x_1 = i32(_e523);
                let _e525 = x_1;
                if (_e525 < 4i) {
                    let _e527 = x_1;
                    let _e530 = (*maskA)[(_e527 & 3i)];
                    local = _e530;
                } else {
                    let _e531 = x_1;
                    let _e534 = (*maskB)[(_e531 & 3i)];
                    local = _e534;
                }
                let _e535 = local;
                a0_ = _e535;
                let _e536 = x_1;
                if (_e536 < 3i) {
                    let _e538 = x_1;
                    let _e542 = (*maskA)[((_e538 + 1i) & 3i)];
                    local_1 = _e542;
                } else {
                    let _e543 = x_1;
                    let _e547 = (*maskB)[((_e543 + 1i) & 3i)];
                    local_1 = _e547;
                }
                let _e548 = local_1;
                a1_ = _e548;
                let _e549 = a0_;
                let _e550 = a1_;
                let _e551 = a0_;
                let _e552 = a1_;
                let _e555 = cell[1u];
                let _e558 = cell[2u];
                packedBits = ((vec4<f32>(_e549, _e550, _e551, _e552) * exp2((-(_e555) - (8f * _e558)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e564 = packedBits;
                bits = floor(_e564);
                let _e566 = bits;
                shifted = floor((_e566 * 0.5f));
                let _e569 = bits;
                let _e570 = shifted;
                let _e573 = shifted;
                let _e574 = shifted;
                let _e580 = w[1u];
                vis = mix((_e569 - (_e570 * 2f)), (_e573 - (floor((_e574 * 0.5f)) * 2f)), vec4(_e580));
                let _e583 = vis;
                let _e585 = vis;
                let _e588 = w[0u];
                slices = mix(_e583.xz, _e585.yw, vec2(_e588));
                let _e592 = slices[0u];
                let _e594 = slices[1u];
                let _e596 = w[2u];
                visibility = mix(_e592, _e594, _e596);
                let _e598 = d2_;
                let _e600 = (*lamp)[3u];
                let _e602 = (*lamp)[3u];
                radial = (1f - (_e598 / (_e600 * _e602)));
                let _e606 = direction;
                let _e607 = toLamp;
                let _e609 = d2_;
                mu = (dot(_e606, _e607) / sqrt((_e609 + 64f)));
                let _e613 = mu;
                denom = (1.2025f - (0.9f * _e613));
                let _e616 = denom;
                let _e617 = denom;
                phase = (0.7975f / (_e616 * sqrt(_e617)));
                let _e621 = transmission;
                let _e622 = nextT;
                let _e624 = visibility;
                let _e626 = radial;
                let _e628 = radial;
                let _e630 = phase;
                let _e632 = shaft;
                shaft = (_e632 + (((((_e621 - _e622) * _e624) * _e626) * _e628) * _e630));
            }
            let _e634 = nextT;
            transmission = _e634;
            continue;
        } else {
            break;
        }
        continuing {
            let _e635 = i;
            i = (_e635 + 1i);
        }
    }
    let _e637 = transmission;
    let _e638 = scatter;
    let _e639 = shaft;
    return vec3<f32>(_e637, _e638, _e639);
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
    var frag_color0_: vec4<f32>;
    var param_58: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_59: u32;
    var param_60: vec2<f32>;
    var param_61: i32;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_62: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_63: vec3<f32>;
    var param_64: vec3<f32>;
    var param_65: vec2<f32>;
    var param_66: f32;
    var fogAmount: f32;
    var param_67: f32;
    var param_68: vec4<f32>;
    var phi_1665_: bool;
    var phi_1739_: bool;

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
    let _e273 = frag_color0In_1;
    param_58 = _e273.xyz;
    let _e275 = sRGBToLinear_u0028_vf3_u003b((&param_58));
    let _e277 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e275.x, _e275.y, _e275.z, _e277);
    param_59 = 0u;
    let _e282 = frag_tex_coord0_1;
    param_60 = _e282;
    param_61 = 0i;
    let _e283 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_59), (&param_60), (&param_61));
    sampledColor0_ = _e283;
    let _e284 = sampledColor0_;
    let _e285 = frag_color0_;
    color0_ = (_e284 * _e285);
    let _e287 = color0_;
    base = _e287;
    let _e288 = color0_;
    base = _e288;
    let _e289 = base;
    param_62 = _e289.xyz;
    let _e291 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_62));
    base[0u] = _e291.x;
    base[1u] = _e291.y;
    base[2u] = _e291.z;
    phi_1665_ = override_type_3_1;
    if override_type_3_1 {
        let _e299 = unnamed.worldLightParams;
        phi_1665_ = any((_e299.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e304 = phi_1665_;
    if _e304 {
        let _e307 = unnamed.worldLightParams[1u];
        wetness = clamp(_e307, 0f, 1f);
        let _e311 = unnamed.worldLightParams[2u];
        frost = clamp(_e311, 0f, 1f);
        let _e313 = base;
        luminance = dot(_e313.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e316 = wetness;
        let _e318 = base;
        let _e320 = (_e318.xyz * mix(1f, 0.82f, _e316));
        base[0u] = _e320.x;
        base[1u] = _e320.y;
        base[2u] = _e320.z;
        let _e327 = base;
        let _e329 = luminance;
        let _e331 = luminance;
        let _e333 = luminance;
        let _e335 = frost;
        let _e338 = mix(_e327.xyz, vec3<f32>((_e329 * 0.88f), (_e331 * 0.94f), _e333), vec3((_e335 * 0.55f)));
        base[0u] = _e338.x;
        base[1u] = _e338.y;
        base[2u] = _e338.z;
    }
    let _e347 = unnamed.materialFactors[0u];
    if (_e347 >= 0f) {
        let _e350 = unnamed.materialBaseColor;
        let _e351 = base;
        base = (_e351 * _e350);
    }
    let _e356 = unnamed.packed_indices[2i][3u];
    let _e358 = ((_e356 != 0u) && override_type_3_2);
    phi_1739_ = _e358;
    if _e358 {
        let _e359 = textureDimensions(gtaoMap, 0i);
        phi_1739_ = (vec2<i32>(_e359).x > 8i);
    }
    let _e364 = phi_1739_;
    if _e364 {
        let _e365 = sampledColor0_;
        tint_1 = _e365.xyz;
        let _e367 = sampledColor0_;
        baked_1 = _e367.xyz;
        let _e369 = gl_FragCoord_1;
        let _e372 = textureLoad(gtaoMap, vec2<i32>(_e369.xy), 0i);
        let _e373 = tint_1;
        param_63 = _e373;
        let _e374 = baked_1;
        param_64 = _e374;
        param_65 = _e372.xy;
        let _e377 = gl_FragCoord_1[3u];
        param_66 = _e377;
        let _e378 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_63), (&param_64), (&param_65), (&param_66));
        let _e379 = base;
        let _e381 = (_e379.xyz * _e378);
        base[0u] = _e381.x;
        base[1u] = _e381.y;
        base[2u] = _e381.z;
    }
    let _e388 = color0_;
    let _e391 = unnamed.emissionRadiance;
    let _e394 = base;
    let _e396 = (_e394.xyz + (_e388.xyz * _e391.xyz));
    base[0u] = _e396.x;
    base[1u] = _e396.y;
    base[2u] = _e396.z;
    let _e403 = wired_advanced_fog_enabled_u0028_();
    if _e403 {
        let _e404 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e404;
        if override_type_3_3 {
            let _e405 = fogAmount;
            let _e407 = base;
            let _e409 = (_e407.xyz * (1f - _e405));
            base[0u] = _e409.x;
            base[1u] = _e409.y;
            base[2u] = _e409.z;
        } else {
            if override_type_3_4 {
                let _e416 = fogAmount;
                let _e418 = base;
                base = (_e418 * (1f - _e416));
            } else {
                if override_type_3_5 {
                    let _e420 = fogAmount;
                    let _e423 = base[3u];
                    base[3u] = (_e423 * (1f - _e420));
                } else {
                    let _e426 = base;
                    let _e429 = unnamed.advancedFogColorDensity;
                    let _e431 = fogAmount;
                    let _e433 = mix(_e426.xyz, _e429.xyz, vec3(_e431));
                    base[0u] = _e433.x;
                    base[1u] = _e433.y;
                    base[2u] = _e433.z;
                }
            }
        }
    } else {
        if override_type_3_6 {
            let _e440 = base;
            let _e443 = fog[3u];
            let _e445 = (_e440.xyz * (1f - _e443));
            base[0u] = _e445.x;
            base[1u] = _e445.y;
            base[2u] = _e445.z;
        } else {
            if override_type_3_7 {
                let _e452 = base;
                let _e454 = fog[3u];
                base = (_e452 * (1f - _e454));
            } else {
                if override_type_3_8 {
                    let _e458 = base[3u];
                    let _e460 = fog[3u];
                    base[3u] = (_e458 * (1f - _e460));
                } else {
                    let _e464 = base;
                    let _e465 = fog;
                    let _e467 = fog[3u];
                    base = mix(_e464, _e465, vec4(_e467));
                }
            }
        }
    }
    if override_type_3_9 {
        let _e471 = base[3u];
        if (_e471 == 0f) {
            discard;
        }
    } else {
        if override_type_3_10 {
            let _e473 = base;
            let _e475 = base;
            if (dot(_e473.xyz, _e475.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e479 = base;
    out_color = _e479;
    param_67 = 1f;
    let _e480 = base;
    param_68 = _e480;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_67), (&param_68));
    return;
}

@fragment
fn main(@location(12) @interpolate(flat) temporalOutcome: u32, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>) -> FragmentOutput {
    temporalOutcome_1 = temporalOutcome;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
