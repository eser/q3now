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
override override_type_6_: bool = (lightmap_slot == 1i);
override override_type_6_1: bool = (lightmap_slot == 2i);
override override_type_6_2: bool = (lightmap_slot == 3i);
@id(6) override tex_mode: i32 = 0i;
override override_type_6_3: bool = (tex_mode == 1i);
override override_type_6_4: bool = (tex_mode == 2i);
override override_type_6_5: bool = (override_type_6_3 || override_type_6_4);
override override_type_6_6: bool = (tex_mode == 3i);
override override_type_6_7: bool = (tex_mode == 4i);
override override_type_6_8: bool = (tex_mode == 5i);
override override_type_6_9: bool = (tex_mode == 6i);
override override_type_6_10: bool = (tex_mode == 7i);
override override_type_6_11: bool = (lightmap_slot != 0i);
override override_type_6_12: bool = (lightmap_slot != 0i);
override override_type_6_13: bool = (lightmap_slot == 1i);
override override_type_6_14: bool = (lightmap_slot == 2i);
override override_type_6_15: bool = (lightmap_slot == 3i);
@id(10) override acff: i32 = 0i;
override override_type_6_16: bool = (acff == 1i);
override override_type_6_17: bool = (acff == 2i);
override override_type_6_18: bool = (acff == 3i);
override override_type_6_19: bool = (acff == 1i);
override override_type_6_20: bool = (acff == 2i);
override override_type_6_21: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_22: bool = (discard_mode == 1i);
override override_type_6_23: bool = (discard_mode == 2i);
@id(28) override shadow_pcf: i32 = 5i;
@id(29) override shadow_bias: f32 = 0.005f;
@id(3) override alpha_to_coverage: i32 = 0i;

var<private> out_temporal_velocity: vec2<f32>;
var<private> out_temporal_validity: vec4<f32>;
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
var<private> temporalCurrentClip_1: vec4<f32>;
var<private> temporalPreviousClip_1: vec4<f32>;
var<private> temporalOutcome_1: u32;

fn wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b(coverageConfidence: ptr<function, f32>, sceneColor: ptr<function, vec4<f32>>) {
    out_temporal_velocity = vec2<f32>(0f, 0f);
    out_temporal_validity = vec4<f32>(0f, 0f, 0f, 0f);
    let _e183 = (*sceneColor)[0u];
    let _e185 = (*sceneColor)[1u];
    let _e187 = (*sceneColor)[2u];
    let _e192 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e183, max(_e185, _e187)), 0f, 1f), 0f, 0f, clamp(_e192, 0f, 1f));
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
    var phi_390_: bool;

    let _e186 = (*receiver);
    let _e187 = (*bias);
    z = (_e186 - _e187);
    let _e189 = (*modelDepth);
    let _e190 = z;
    let _e191 = (_e189 >= _e190);
    phi_390_ = _e191;
    if !(_e191) {
        let _e193 = (*worldDepth);
        let _e194 = (*modelDepth);
        let _e196 = (*worldDepth);
        let _e197 = z;
        phi_390_ = ((_e193 > _e194) && (_e196 < _e197));
    }
    let _e201 = phi_390_;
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
    var param: f32;
    var param_1: f32;
    var param_2: f32;
    var param_3: f32;
    var b: f32;
    var param_4: f32;
    var param_5: f32;
    var param_6: f32;
    var param_7: f32;
    var c_1: f32;
    var param_8: f32;
    var param_9: f32;
    var param_10: f32;
    var param_11: f32;
    var d: f32;
    var param_12: f32;
    var param_13: f32;
    var param_14: f32;
    var param_15: f32;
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
    param = _e228;
    let _e229 = (*d00_);
    param_1 = _e229;
    let _e230 = (*receiver_1);
    param_2 = _e230;
    let _e231 = (*bias_1);
    param_3 = _e231;
    let _e232 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e232;
    let _e233 = (*worldDepth_1);
    param_4 = _e233;
    let _e234 = (*d10_);
    param_5 = _e234;
    let _e235 = (*receiver_1);
    param_6 = _e235;
    let _e236 = (*bias_1);
    param_7 = _e236;
    let _e237 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e237;
    let _e238 = (*worldDepth_1);
    param_8 = _e238;
    let _e239 = (*d01_);
    param_9 = _e239;
    let _e240 = (*receiver_1);
    param_10 = _e240;
    let _e241 = (*bias_1);
    param_11 = _e241;
    let _e242 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e242;
    let _e243 = (*worldDepth_1);
    param_12 = _e243;
    let _e244 = (*d11_);
    param_13 = _e244;
    let _e245 = (*receiver_1);
    param_14 = _e245;
    let _e246 = (*bias_1);
    param_15 = _e246;
    let _e247 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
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
    var param_16: f32;
    var param_17: f32;
    var param_18: f32;
    var param_19: f32;
    var param_20: f32;
    var param_21: f32;
    var param_22: f32;
    var param_23: f32;
    var param_24: f32;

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
    param_16 = _e225;
    param_17 = _e200.x;
    param_18 = _e208.x;
    param_19 = _e216.x;
    param_20 = _e224.x;
    let _e231 = (*f)[0u];
    param_21 = _e231;
    let _e233 = (*f)[1u];
    param_22 = _e233;
    let _e234 = (*z_2);
    param_23 = _e234;
    let _e235 = (*bias_2);
    param_24 = _e235;
    let _e236 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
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
    var param_25: vec3<i32>;
    var param_26: vec2<f32>;
    var param_27: f32;
    var param_28: f32;
    var param_29: f32;
    var shell_1: f32;
    var param_30: vec3<i32>;
    var param_31: vec2<f32>;
    var param_32: f32;
    var param_33: f32;
    var param_34: f32;
    var param_35: f32;
    var param_36: f32;
    var phi_642_: bool;
    var phi_649_: bool;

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
            phi_642_ = _e225;
            if !(_e225) {
                let _e228 = p[2u];
                phi_642_ = (_e228 <= 0f);
            }
            let _e231 = phi_642_;
            phi_649_ = _e231;
            if !(_e231) {
                let _e234 = p[2u];
                phi_649_ = (_e234 >= 1f);
            }
            let _e237 = phi_649_;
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
            param_25 = _e285;
            let _e286 = f_1;
            param_26 = _e286;
            let _e287 = world_1;
            param_27 = _e287;
            let _e289 = p[2u];
            param_28 = _e289;
            let _e290 = bias_3;
            param_29 = _e290;
            let _e291 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e291;
            let _e294 = unnamed.cascadeSplits[3u];
            if (_e294 <= 0f) {
                let _e296 = opaque_1;
                return _e296;
            }
            let _e297 = q_1;
            let _e298 = edge;
            param_30 = (_e297 + vec3<i32>(_e298, 0i, 0i));
            let _e301 = f_1;
            param_31 = _e301;
            let _e302 = world_1;
            param_32 = _e302;
            let _e304 = p[2u];
            param_33 = _e304;
            let _e305 = bias_3;
            param_34 = _e305;
            let _e306 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e306;
            let _e307 = opaque_1;
            param_35 = _e307;
            let _e308 = shell_1;
            param_36 = _e308;
            let _e309 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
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
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e186 = (*rgb);
    let _e187 = shadowData_1;
    param_37 = _e187.xyz;
    let _e190 = shadowData_1[3u];
    param_38 = _e190;
    let _e191 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e192 = param_39;
    ignoredCascade = _e192;
    return (_e186 * _e191);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e181 = (*staticLighting);
    return (_e181 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;
    var param_45: vec3<f32>;
    var param_46: vec2<f32>;

    param_40 = lightmap_slot;
    let _e188 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e188) {
        let _e190 = (*rgb_1);
        return _e190;
    }
    if override_type_6_ {
        let _e191 = (*rgb_1);
        param_41 = _e191;
        let _e192 = frag_tex_coord0_1;
        param_42 = _e192;
        let _e193 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e193;
    }
    if override_type_6_1 {
        let _e194 = (*rgb_1);
        param_43 = _e194;
        let _e195 = frag_tex_coord1_1;
        param_44 = _e195;
        let _e196 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e196;
    }
    if override_type_6_2 {
        let _e197 = (*rgb_1);
        param_45 = _e197;
        let _e198 = frag_tex_coord2_1;
        param_46 = _e198;
        let _e199 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_45), (&param_46));
        return _e199;
    }
    let _e200 = (*rgb_1);
    return _e200;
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
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;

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
        param_47 = _e215.xyz;
        let _e217 = sRGBToLinear_u0028_vf3_u003b((&param_47));
        c_4[0u] = _e217.x;
        c_4[1u] = _e217.y;
        c_4[2u] = _e217.z;
    }
    let _e224 = (*slot);
    if (lightmap_slot == (_e224 + 1i)) {
        let _e227 = c_4;
        param_48 = _e227.xyz;
        let _e229 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_48));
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
    var phi_1172_: bool;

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
            phi_1172_ = _e513;
            if _e513 {
                let _e514 = d2_;
                let _e516 = (*lamp)[3u];
                let _e518 = (*lamp)[3u];
                phi_1172_ = (_e514 < (_e516 * _e518));
            }
            let _e522 = phi_1172_;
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
    var param_49: vec3<f32>;
    var param_50: vec3<f32>;
    var param_51: vec4<f32>;
    var param_52: vec4<f32>;
    var param_53: f32;
    var param_54: vec4<f32>;
    var param_55: vec4<f32>;
    var param_56: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var frag_color0_: vec4<f32>;
    var param_57: vec3<f32>;
    var frag_color1_: vec4<f32>;
    var param_58: vec3<f32>;
    var frag_color2_: vec4<f32>;
    var param_59: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_60: u32;
    var param_61: vec2<f32>;
    var param_62: i32;
    var sampledColor1_: vec4<f32>;
    var param_63: u32;
    var param_64: vec2<f32>;
    var param_65: i32;
    var sampledColor2_: vec4<f32>;
    var param_66: u32;
    var param_67: vec2<f32>;
    var param_68: i32;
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
    var param_69: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_70: vec3<f32>;
    var param_71: vec3<f32>;
    var param_72: vec2<f32>;
    var param_73: f32;
    var fogAmount: f32;
    var param_74: f32;
    var param_75: vec4<f32>;
    var phi_1829_: bool;
    var phi_1903_: bool;

    let _e240 = unnamed.fogEyeT[3u];
    if (_e240 > 0f) {
        let _e242 = fog_tex_coord_1;
        let _e244 = unnamed.fogEyeT;
        let _e248 = unnamed.fogEyeT;
        param_49 = _e248.xyz;
        param_50 = (_e242 - _e244.xyz);
        let _e251 = unnamed.fogDistanceVector;
        param_51 = _e251;
        let _e253 = unnamed.fogDepthVector;
        param_52 = _e253;
        let _e256 = unnamed.fogEyeT[3u];
        param_53 = _e256;
        let _e258 = unnamed.fogLamp;
        param_54 = _e258;
        let _e260 = unnamed.fogMaskA;
        param_55 = _e260;
        let _e262 = unnamed.fogMaskB;
        param_56 = _e262;
        let _e263 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54), (&param_55), (&param_56));
        transfer = _e263;
        let _e265 = transfer[0u];
        opacity = (1f - _e265);
        let _e268 = unnamed.fogColor;
        let _e271 = transfer[1u];
        let _e274 = unnamed.fogRgb;
        let _e277 = transfer[2u];
        let _e280 = opacity;
        let _e283 = (((_e268.xyz * _e271) + (_e274.xyz * _e277)) / vec3(max(_e280, 0.000001f)));
        let _e284 = opacity;
        let _e287 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e283.x, _e283.y, _e283.z, (_e284 * _e287));
    } else {
        let _e296 = unnamed.packed_indices[0i][3u];
        let _e302 = unnamed.packed_indices[0i][3u];
        let _e307 = fog_tex_coord_1;
        let _e309 = textureSample(wired_bindless_images[(_e296 & 4095u)], wired_bindless_samplers[((_e302 >> bitcast<u32>(12i)) & 255u)], _e307.xy);
        let _e311 = unnamed.fogColor;
        fog = (_e309 * _e311);
    }
    let _e313 = frag_color0In_1;
    param_57 = _e313.xyz;
    let _e315 = sRGBToLinear_u0028_vf3_u003b((&param_57));
    let _e317 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e315.x, _e315.y, _e315.z, _e317);
    let _e322 = frag_color1In_1;
    param_58 = _e322.xyz;
    let _e324 = sRGBToLinear_u0028_vf3_u003b((&param_58));
    let _e326 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e324.x, _e324.y, _e324.z, _e326);
    let _e331 = frag_color2In_1;
    param_59 = _e331.xyz;
    let _e333 = sRGBToLinear_u0028_vf3_u003b((&param_59));
    let _e335 = frag_color2In_1[3u];
    frag_color2_ = vec4<f32>(_e333.x, _e333.y, _e333.z, _e335);
    param_60 = 0u;
    let _e340 = frag_tex_coord0_1;
    param_61 = _e340;
    param_62 = 0i;
    let _e341 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_60), (&param_61), (&param_62));
    sampledColor0_ = _e341;
    param_63 = 1u;
    let _e342 = frag_tex_coord1_1;
    param_64 = _e342;
    param_65 = 1i;
    let _e343 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_63), (&param_64), (&param_65));
    sampledColor1_ = _e343;
    param_66 = 2u;
    let _e344 = frag_tex_coord2_1;
    param_67 = _e344;
    param_68 = 2i;
    let _e345 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_66), (&param_67), (&param_68));
    sampledColor2_ = _e345;
    let _e346 = sampledColor0_;
    let _e347 = frag_color0_;
    color0_ = (_e346 * _e347);
    if override_type_6_5 {
        let _e349 = sampledColor1_;
        let _e350 = frag_color1_;
        color1_ = (_e349 * _e350);
        let _e352 = sampledColor2_;
        let _e353 = frag_color2_;
        color2_ = (_e352 * _e353);
        let _e355 = color0_;
        let _e357 = color1_;
        let _e360 = color2_;
        let _e362 = ((_e355.xyz + _e357.xyz) + _e360.xyz);
        let _e364 = color0_[3u];
        let _e366 = color1_[3u];
        let _e369 = color2_[3u];
        base = vec4<f32>(_e362.x, _e362.y, _e362.z, ((_e364 * _e366) * _e369));
    } else {
        if override_type_6_6 {
            let _e375 = sampledColor1_;
            let _e376 = frag_color1_;
            color1_1 = (_e375 * _e376);
            let _e378 = sampledColor2_;
            let _e379 = frag_color2_;
            color2_1 = (_e378 * _e379);
            let _e382 = color0_[3u];
            let _e383 = color0_;
            color0_ = (_e383 * _e382);
            let _e386 = color1_1[3u];
            let _e387 = color1_1;
            color1_1 = (_e387 * _e386);
            let _e390 = color2_1[3u];
            let _e391 = color2_1;
            color2_1 = (_e391 * _e390);
            let _e393 = color0_;
            let _e395 = color1_1;
            let _e398 = color2_1;
            let _e400 = ((_e393.xyz + _e395.xyz) + _e398.xyz);
            let _e402 = color0_[3u];
            let _e404 = color1_1[3u];
            let _e407 = color2_1[3u];
            base = vec4<f32>(_e400.x, _e400.y, _e400.z, ((_e402 * _e404) * _e407));
        } else {
            if override_type_6_7 {
                let _e413 = sampledColor1_;
                let _e414 = frag_color1_;
                color1_2 = (_e413 * _e414);
                let _e416 = sampledColor2_;
                let _e417 = frag_color2_;
                color2_2 = (_e416 * _e417);
                let _e420 = color0_[3u];
                let _e422 = color0_;
                color0_ = (_e422 * (1f - _e420));
                let _e425 = color1_2[3u];
                let _e427 = color1_2;
                color1_2 = (_e427 * (1f - _e425));
                let _e430 = color2_2[3u];
                let _e432 = color2_2;
                color2_2 = (_e432 * (1f - _e430));
                let _e434 = color0_;
                let _e436 = color1_2;
                let _e439 = color2_2;
                let _e441 = ((_e434.xyz + _e436.xyz) + _e439.xyz);
                let _e443 = color0_[3u];
                let _e445 = color1_2[3u];
                let _e448 = color2_2[3u];
                base = vec4<f32>(_e441.x, _e441.y, _e441.z, ((_e443 * _e445) * _e448));
            } else {
                if override_type_6_8 {
                    let _e454 = sampledColor1_;
                    let _e455 = frag_color1_;
                    color1_3 = (_e454 * _e455);
                    let _e457 = sampledColor2_;
                    let _e458 = frag_color2_;
                    color2_3 = (_e457 * _e458);
                    let _e460 = color0_;
                    let _e461 = color1_3;
                    let _e463 = color1_3[3u];
                    let _e466 = color2_3;
                    let _e468 = color2_3[3u];
                    base = mix(mix(_e460, _e461, vec4(_e463)), _e466, vec4(_e468));
                } else {
                    if override_type_6_9 {
                        let _e471 = sampledColor1_;
                        let _e472 = frag_color1_;
                        color1_4 = (_e471 * _e472);
                        let _e474 = sampledColor2_;
                        let _e475 = frag_color2_;
                        color2_4 = (_e474 * _e475);
                        let _e477 = color2_4;
                        let _e478 = color1_4;
                        let _e479 = color0_;
                        let _e481 = color1_4[3u];
                        let _e485 = color2_4[3u];
                        base = mix(_e477, mix(_e478, _e479, vec4(_e481)), vec4(_e485));
                    } else {
                        if override_type_6_10 {
                            let _e488 = sampledColor1_;
                            let _e489 = frag_color1_;
                            color1_5 = (_e488 * _e489);
                            let _e491 = sampledColor2_;
                            let _e492 = frag_color2_;
                            color2_5 = (_e491 * _e492);
                            let _e494 = color2_5;
                            let _e496 = color2_5[3u];
                            let _e499 = color1_5;
                            let _e501 = color1_5[3u];
                            let _e505 = color0_;
                            base = (((_e494 + vec4(_e496)) * (_e499 + vec4(_e501))) * _e505);
                        } else {
                            let _e507 = sampledColor1_;
                            let _e508 = frag_color1_;
                            color1_6 = (_e507 * _e508);
                            let _e510 = sampledColor2_;
                            let _e511 = frag_color2_;
                            color2_6 = (_e510 * _e511);
                            let _e513 = color0_;
                            let _e515 = color1_6;
                            let _e518 = color2_6;
                            let _e520 = ((_e513.xyz * _e515.xyz) * _e518.xyz);
                            base[0u] = _e520.x;
                            base[1u] = _e520.y;
                            base[2u] = _e520.z;
                            let _e528 = color0_[3u];
                            let _e530 = color1_6[3u];
                            let _e533 = color2_6[3u];
                            base[3u] = ((_e528 * _e530) * _e533);
                        }
                    }
                }
            }
        }
    }
    let _e536 = base;
    param_69 = _e536.xyz;
    let _e538 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_69));
    base[0u] = _e538.x;
    base[1u] = _e538.y;
    base[2u] = _e538.z;
    phi_1829_ = override_type_6_11;
    if override_type_6_11 {
        let _e546 = unnamed.worldLightParams;
        phi_1829_ = any((_e546.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e551 = phi_1829_;
    if _e551 {
        let _e554 = unnamed.worldLightParams[1u];
        wetness = clamp(_e554, 0f, 1f);
        let _e558 = unnamed.worldLightParams[2u];
        frost = clamp(_e558, 0f, 1f);
        let _e560 = base;
        luminance = dot(_e560.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e563 = wetness;
        let _e565 = base;
        let _e567 = (_e565.xyz * mix(1f, 0.82f, _e563));
        base[0u] = _e567.x;
        base[1u] = _e567.y;
        base[2u] = _e567.z;
        let _e574 = base;
        let _e576 = luminance;
        let _e578 = luminance;
        let _e580 = luminance;
        let _e582 = frost;
        let _e585 = mix(_e574.xyz, vec3<f32>((_e576 * 0.88f), (_e578 * 0.94f), _e580), vec3((_e582 * 0.55f)));
        base[0u] = _e585.x;
        base[1u] = _e585.y;
        base[2u] = _e585.z;
    }
    let _e594 = unnamed.materialFactors[0u];
    if (_e594 >= 0f) {
        let _e597 = unnamed.materialBaseColor;
        let _e598 = base;
        base = (_e598 * _e597);
    }
    let _e603 = unnamed.packed_indices[2i][3u];
    let _e605 = ((_e603 != 0u) && override_type_6_12);
    phi_1903_ = _e605;
    if _e605 {
        let _e606 = textureDimensions(gtaoMap, 0i);
        phi_1903_ = (vec2<i32>(_e606).x > 8i);
    }
    let _e611 = phi_1903_;
    if _e611 {
        let _e612 = sampledColor0_;
        tint_1 = _e612.xyz;
        if override_type_6_13 {
            let _e614 = sampledColor1_;
            tint_1 = _e614.xyz;
        }
        let _e616 = sampledColor0_;
        baked_1 = _e616.xyz;
        if override_type_6_14 {
            let _e618 = sampledColor1_;
            baked_1 = _e618.xyz;
        }
        if override_type_6_15 {
            let _e620 = sampledColor2_;
            baked_1 = _e620.xyz;
        }
        let _e622 = gl_FragCoord_1;
        let _e625 = textureLoad(gtaoMap, vec2<i32>(_e622.xy), 0i);
        let _e626 = tint_1;
        param_70 = _e626;
        let _e627 = baked_1;
        param_71 = _e627;
        param_72 = _e625.xy;
        let _e630 = gl_FragCoord_1[3u];
        param_73 = _e630;
        let _e631 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_70), (&param_71), (&param_72), (&param_73));
        let _e632 = base;
        let _e634 = (_e632.xyz * _e631);
        base[0u] = _e634.x;
        base[1u] = _e634.y;
        base[2u] = _e634.z;
    }
    let _e641 = color0_;
    let _e644 = unnamed.emissionRadiance;
    let _e647 = base;
    let _e649 = (_e647.xyz + (_e641.xyz * _e644.xyz));
    base[0u] = _e649.x;
    base[1u] = _e649.y;
    base[2u] = _e649.z;
    let _e656 = wired_advanced_fog_enabled_u0028_();
    if _e656 {
        let _e657 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e657;
        if override_type_6_16 {
            let _e658 = fogAmount;
            let _e660 = base;
            let _e662 = (_e660.xyz * (1f - _e658));
            base[0u] = _e662.x;
            base[1u] = _e662.y;
            base[2u] = _e662.z;
        } else {
            if override_type_6_17 {
                let _e669 = fogAmount;
                let _e671 = base;
                base = (_e671 * (1f - _e669));
            } else {
                if override_type_6_18 {
                    let _e673 = fogAmount;
                    let _e676 = base[3u];
                    base[3u] = (_e676 * (1f - _e673));
                } else {
                    let _e679 = base;
                    let _e682 = unnamed.advancedFogColorDensity;
                    let _e684 = fogAmount;
                    let _e686 = mix(_e679.xyz, _e682.xyz, vec3(_e684));
                    base[0u] = _e686.x;
                    base[1u] = _e686.y;
                    base[2u] = _e686.z;
                }
            }
        }
    } else {
        if override_type_6_19 {
            let _e693 = base;
            let _e696 = fog[3u];
            let _e698 = (_e693.xyz * (1f - _e696));
            base[0u] = _e698.x;
            base[1u] = _e698.y;
            base[2u] = _e698.z;
        } else {
            if override_type_6_20 {
                let _e705 = base;
                let _e707 = fog[3u];
                base = (_e705 * (1f - _e707));
            } else {
                if override_type_6_21 {
                    let _e711 = base[3u];
                    let _e713 = fog[3u];
                    base[3u] = (_e711 * (1f - _e713));
                } else {
                    let _e717 = base;
                    let _e718 = fog;
                    let _e720 = fog[3u];
                    base = mix(_e717, _e718, vec4(_e720));
                }
            }
        }
    }
    if override_type_6_22 {
        let _e724 = base[3u];
        if (_e724 == 0f) {
            discard;
        }
    } else {
        if override_type_6_23 {
            let _e726 = base;
            let _e728 = base;
            if (dot(_e726.xyz, _e728.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e732 = base;
    out_color = _e732;
    param_74 = 1f;
    let _e733 = base;
    param_75 = _e733;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_74), (&param_75));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(3) frag_tex_coord2_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(6) frag_color2In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    frag_tex_coord2_1 = frag_tex_coord2_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    frag_color2In_1 = frag_color2In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e27 = out_temporal_velocity;
    let _e28 = out_temporal_validity;
    let _e29 = out_color;
    return FragmentOutput(_e27, _e28, _e29);
}
