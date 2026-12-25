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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
@id(6) override tex_mode: i32 = 0i;
override override_type_6_2: bool = (tex_mode == 1i);
override override_type_6_3: bool = (tex_mode == 2i);
override override_type_6_4: bool = (lightmap_slot != 0i);
override override_type_6_5: bool = (lightmap_slot != 0i);
override override_type_6_6: bool = (lightmap_slot == 1i);
override override_type_6_7: bool = (lightmap_slot == 2i);
@id(10) override acff: i32 = 0i;
override override_type_6_8: bool = (acff == 1i);
override override_type_6_9: bool = (acff == 2i);
override override_type_6_10: bool = (acff == 3i);
override override_type_6_11: bool = (acff == 1i);
override override_type_6_12: bool = (acff == 2i);
override override_type_6_13: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_14: bool = (discard_mode == 1i);
override override_type_6_15: bool = (discard_mode == 2i);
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
var<private> fog_tex_coord_1: vec3<f32>;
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
    let _e173 = (*sceneColor)[0u];
    let _e175 = (*sceneColor)[1u];
    let _e177 = (*sceneColor)[2u];
    let _e182 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e173, max(_e175, _e177)), 0f, 1f), 0f, 0f, clamp(_e182, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e173 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e173 + 0.5f));
    let _e178 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e180 = fogType;
    let _e183 = fogType;
    return (((_e178 > 0.5f) && (_e180 >= 1i)) && (_e183 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e173 = wired_advanced_fog_enabled_u0028_();
    if !(_e173) {
        return 0f;
    }
    let _e176 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e176, 0.000001f));
    let _e181 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e181 + 0.5f));
    let _e184 = fogType_1;
    if (_e184 == 1i) {
        let _e188 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e188 <= 0f) {
            return 0f;
        }
        let _e190 = viewDepth;
        let _e193 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e190 / _e193), 0f, 1f);
    }
    let _e198 = unnamed.advancedFogColorDensity[3u];
    let _e200 = viewDepth;
    opticalDepth = (max(_e198, 0f) * _e200);
    let _e202 = fogType_1;
    if (_e202 == 2i) {
        let _e204 = opticalDepth;
        return clamp((1f - exp(-(_e204))), 0f, 1f);
    }
    let _e209 = opticalDepth;
    let _e210 = opticalDepth;
    return clamp((1f - exp(-((_e209 * _e210)))), 0f, 1f);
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

    let _e183 = (*hist)[1u];
    let _e184 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e183 * _e184) - 1f))));
    let _e191 = (*hist)[0u];
    raw = clamp(_e191, 0f, 1f);
    let _e193 = raw;
    let _e194 = raw;
    let _e198 = confidence;
    v = mix(1f, (_e193 * (0.35f + (0.65f * _e194))), _e198);
    let _e200 = (*tint);
    c = clamp(_e200, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e202 = c;
    let _e205 = v;
    let _e207 = c;
    let _e211 = v;
    let _e213 = c;
    let _e217 = v;
    bounce = (((((((((_e202 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e205) - (_e207 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e211) + (_e213 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e217);
    let _e219 = (*baked);
    light = dot(_e219, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e221 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e221)));
    let _e225 = weight;
    let _e227 = v;
    let _e229 = v;
    gain = (1f - (((0.72f * _e225) * _e227) * (1f - _e229)));
    let _e233 = gain;
    let _e234 = bounce;
    let _e235 = v;
    let _e238 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e234, vec3(_e235), vec3<f32>(1f, 1f, 1f)), vec3(_e238)) * _e233);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e173 = (*shell);
    filtered = (1f + ((_e173 - 1f) * 0.35f));
    let _e177 = (*opaque);
    let _e178 = filtered;
    let _e180 = (*opaque);
    let _e181 = filtered;
    return select(_e181, _e180, (_e177 < _e178));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_390_: bool;

    let _e176 = (*receiver);
    let _e177 = (*bias);
    z = (_e176 - _e177);
    let _e179 = (*modelDepth);
    let _e180 = z;
    let _e181 = (_e179 >= _e180);
    phi_390_ = _e181;
    if !(_e181) {
        let _e183 = (*worldDepth);
        let _e184 = (*modelDepth);
        let _e186 = (*worldDepth);
        let _e187 = z;
        phi_390_ = ((_e183 > _e184) && (_e186 < _e187));
    }
    let _e191 = phi_390_;
    if _e191 {
        return 1f;
    }
    let _e192 = (*receiver);
    let _e193 = (*modelDepth);
    gap = ((_e192 - _e193) * 8192f);
    let _e196 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e196)));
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

    let _e206 = (*receiver_1);
    let _e207 = (*bias_1);
    z_1 = (_e206 - _e207);
    let _e209 = (*d00_);
    let _e210 = (*d10_);
    let _e212 = (*d01_);
    let _e213 = (*d11_);
    let _e216 = z_1;
    if (min(min(_e209, _e210), min(_e212, _e213)) >= _e216) {
        return 1f;
    }
    let _e218 = (*worldDepth_1);
    param = _e218;
    let _e219 = (*d00_);
    param_1 = _e219;
    let _e220 = (*receiver_1);
    param_2 = _e220;
    let _e221 = (*bias_1);
    param_3 = _e221;
    let _e222 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e222;
    let _e223 = (*worldDepth_1);
    param_4 = _e223;
    let _e224 = (*d10_);
    param_5 = _e224;
    let _e225 = (*receiver_1);
    param_6 = _e225;
    let _e226 = (*bias_1);
    param_7 = _e226;
    let _e227 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e227;
    let _e228 = (*worldDepth_1);
    param_8 = _e228;
    let _e229 = (*d01_);
    param_9 = _e229;
    let _e230 = (*receiver_1);
    param_10 = _e230;
    let _e231 = (*bias_1);
    param_11 = _e231;
    let _e232 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e232;
    let _e233 = (*worldDepth_1);
    param_12 = _e233;
    let _e234 = (*d11_);
    param_13 = _e234;
    let _e235 = (*receiver_1);
    param_14 = _e235;
    let _e236 = (*bias_1);
    param_15 = _e236;
    let _e237 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e237;
    let _e238 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e238);
    let _e240 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e240);
    let _e242 = a;
    let _e243 = b;
    let _e244 = a;
    let _e246 = (*x);
    row0_ = (_e242 + ((_e243 - _e244) * _e246));
    let _e249 = c_1;
    let _e250 = d;
    let _e251 = c_1;
    let _e253 = (*x);
    row1_ = (_e249 + ((_e250 - _e251) * _e253));
    let _e256 = row0_;
    let _e257 = row1_;
    let _e258 = row0_;
    let _e260 = (*y);
    mean = (_e256 + ((_e257 - _e258) * _e260));
    let _e263 = a;
    let _e264 = a;
    let _e266 = b;
    let _e267 = b;
    let _e269 = a;
    let _e270 = a;
    let _e273 = (*x);
    sq0_ = ((_e263 * _e264) + (((_e266 * _e267) - (_e269 * _e270)) * _e273));
    let _e276 = c_1;
    let _e277 = c_1;
    let _e279 = d;
    let _e280 = d;
    let _e282 = c_1;
    let _e283 = c_1;
    let _e286 = (*x);
    sq1_ = ((_e276 * _e277) + (((_e279 * _e280) - (_e282 * _e283)) * _e286));
    let _e289 = sq0_;
    let _e290 = sq1_;
    let _e291 = sq0_;
    let _e293 = (*y);
    let _e296 = mean;
    let _e297 = mean;
    variance = ((_e289 + ((_e290 - _e291) * _e293)) - (_e296 * _e297));
    let _e300 = mean;
    let _e301 = variance;
    return (_e300 - (1.75f * _e301));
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

    let _e184 = (*q);
    let _e190 = textureLoad(shadowMap, vec2<i32>(_e184.x, _e184.y), i32(_e184.z), 0i);
    let _e191 = (*q);
    let _e192 = (_e191 + vec3<i32>(1i, 0i, 0i));
    let _e198 = textureLoad(shadowMap, vec2<i32>(_e192.x, _e192.y), i32(_e192.z), 0i);
    let _e199 = (*q);
    let _e200 = (_e199 + vec3<i32>(0i, 1i, 0i));
    let _e206 = textureLoad(shadowMap, vec2<i32>(_e200.x, _e200.y), i32(_e200.z), 0i);
    let _e207 = (*q);
    let _e208 = (_e207 + vec3<i32>(1i, 1i, 0i));
    let _e214 = textureLoad(shadowMap, vec2<i32>(_e208.x, _e208.y), i32(_e208.z), 0i);
    let _e215 = (*world);
    param_16 = _e215;
    param_17 = _e190.x;
    param_18 = _e198.x;
    param_19 = _e206.x;
    param_20 = _e214.x;
    let _e221 = (*f)[0u];
    param_21 = _e221;
    let _e223 = (*f)[1u];
    param_22 = _e223;
    let _e224 = (*z_2);
    param_23 = _e224;
    let _e225 = (*bias_2);
    param_24 = _e225;
    let _e226 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e226;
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
        let _e195 = c_2;
        if (_e195 < 3i) {
            let _e197 = c_2;
            let _e200 = unnamed.cascadeMVP[_e197];
            let _e201 = (*worldPos);
            p = (_e200 * vec4<f32>(_e201.x, _e201.y, _e201.z, 1f)).xyz;
            let _e209 = p[0u];
            let _e212 = p[1u];
            let _e215 = (max(abs(_e209), abs(_e212)) >= 0.99f);
            phi_642_ = _e215;
            if !(_e215) {
                let _e218 = p[2u];
                phi_642_ = (_e218 <= 0f);
            }
            let _e221 = phi_642_;
            phi_649_ = _e221;
            if !(_e221) {
                let _e224 = p[2u];
                phi_649_ = (_e224 >= 1f);
            }
            let _e227 = phi_649_;
            if _e227 {
                continue;
            }
            let _e228 = c_2;
            (*outCascade) = _e228;
            let _e229 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e229).y;
            let _e232 = p;
            let _e236 = edge;
            texel = ((_e232.xy + vec2(1f)) * (0.5f * f32(_e236)));
            let _e240 = texel;
            let _e241 = vec2<i32>(_e240);
            let _e242 = c_2;
            let _e245 = vec3<i32>(_e241.x, _e241.y, _e242);
            let _e251 = textureLoad(shadowMap, vec2<i32>(_e245.x, _e245.y), i32(_e245.z), 0i);
            world_1 = _e251.x;
            let _e253 = texel;
            let _e256 = vec2<i32>((_e253 - vec2(0.5f)));
            let _e257 = c_2;
            let _e261 = edge;
            q_1 = (vec3<i32>(_e256.x, _e256.y, _e257) + vec3<i32>(_e261, 0i, 0i));
            let _e264 = texel;
            f_1 = fract((_e264 - vec2(0.5f)));
            let _e268 = c_2;
            let _e269 = c_2;
            bias_3 = ((1.5f + (f32((_e268 * _e269)) * 2f)) / 8192f);
            let _e275 = q_1;
            param_25 = _e275;
            let _e276 = f_1;
            param_26 = _e276;
            let _e277 = world_1;
            param_27 = _e277;
            let _e279 = p[2u];
            param_28 = _e279;
            let _e280 = bias_3;
            param_29 = _e280;
            let _e281 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e281;
            let _e284 = unnamed.cascadeSplits[3u];
            if (_e284 <= 0f) {
                let _e286 = opaque_1;
                return _e286;
            }
            let _e287 = q_1;
            let _e288 = edge;
            param_30 = (_e287 + vec3<i32>(_e288, 0i, 0i));
            let _e291 = f_1;
            param_31 = _e291;
            let _e292 = world_1;
            param_32 = _e292;
            let _e294 = p[2u];
            param_33 = _e294;
            let _e295 = bias_3;
            param_34 = _e295;
            let _e296 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e296;
            let _e297 = opaque_1;
            param_35 = _e297;
            let _e298 = shell_1;
            param_36 = _e298;
            let _e299 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e299;
        } else {
            break;
        }
        continuing {
            let _e300 = c_2;
            c_2 = (_e300 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e176 = (*rgb);
    let _e177 = shadowData_1;
    param_37 = _e177.xyz;
    let _e180 = shadowData_1[3u];
    param_38 = _e180;
    let _e181 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e182 = param_39;
    ignoredCascade = _e182;
    return (_e176 * _e181);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e171 = (*staticLighting);
    return (_e171 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e176 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e176) {
        let _e178 = (*rgb_1);
        return _e178;
    }
    if override_type_6_ {
        let _e179 = (*rgb_1);
        param_41 = _e179;
        let _e180 = frag_tex_coord0_1;
        param_42 = _e180;
        let _e181 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e181;
    }
    if override_type_6_1 {
        let _e182 = (*rgb_1);
        param_43 = _e182;
        let _e183 = frag_tex_coord1_1;
        param_44 = _e183;
        let _e184 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e184;
    }
    let _e185 = (*rgb_1);
    return _e185;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e173 = (*rgb_2);
    let _e176 = unnamed.worldLightParams[0u];
    boosted = (_e173 * _e176);
    let _e179 = boosted[0u];
    let _e181 = boosted[1u];
    let _e183 = boosted[2u];
    peak = max(_e179, max(_e181, _e183));
    let _e186 = peak;
    if (_e186 > 1f) {
        let _e188 = peak;
        let _e189 = boosted;
        boosted = (_e189 / vec3(_e188));
    }
    let _e192 = boosted;
    return _e192;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e174 = (*c_3);
    (*c_3) = max(_e174, vec3<f32>(0f, 0f, 0f));
    let _e176 = (*c_3);
    cutoff = (_e176 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e178 = (*c_3);
    lo = (_e178 / vec3(12.92f));
    let _e181 = (*c_3);
    hi = pow(((_e181 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e186 = hi;
    let _e187 = lo;
    let _e188 = cutoff;
    return mix(_e186, _e187, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e188));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e176 = (*role);
    let _e178 = (*role);
    let _e183 = unnamed.packed_indices[(_e176 / 4u)][(_e178 % 4u)];
    let _e186 = (*role);
    let _e188 = (*role);
    let _e193 = unnamed.packed_indices[(_e186 / 4u)][(_e188 % 4u)];
    let _e198 = (*uv);
    let _e199 = textureSample(wired_bindless_images[(_e183 & 4095u)], wired_bindless_samplers[((_e193 >> bitcast<u32>(12i)) & 255u)], _e198);
    c_4 = _e199;
    let _e200 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e200))) == 0i) {
        let _e205 = c_4;
        param_45 = _e205.xyz;
        let _e207 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e207.x;
        c_4[1u] = _e207.y;
        c_4[2u] = _e207.z;
    }
    let _e214 = (*slot);
    if (lightmap_slot == (_e214 + 1i)) {
        let _e217 = c_4;
        param_46 = _e217.xyz;
        let _e219 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e219.x;
        c_4[1u] = _e219.y;
        c_4[2u] = _e219.z;
    }
    let _e226 = c_4;
    return _e226;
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
    var phi_1162_: bool;

    let _e238 = (*lower);
    lo_1 = _e238.xyz;
    let _e240 = (*upper);
    hi_1 = _e240.xyz;
    let _e242 = (*ray);
    let _e245 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e242)) / max(abs(_e245), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e249 = lo_1;
    let _e250 = (*eye);
    let _e252 = inv;
    a_1 = ((_e249 - _e250) * _e252);
    let _e254 = hi_1;
    let _e255 = (*eye);
    let _e257 = inv;
    b_1 = ((_e254 - _e255) * _e257);
    let _e259 = a_1;
    let _e260 = b_1;
    nearT = min(_e259, _e260);
    let _e262 = a_1;
    let _e263 = b_1;
    farT = max(_e262, _e263);
    let _e266 = nearT[0u];
    let _e268 = nearT[1u];
    let _e270 = nearT[2u];
    enter = max(0f, max(_e266, max(_e268, _e270)));
    let _e275 = farT[0u];
    let _e277 = farT[1u];
    let _e279 = farT[2u];
    leave = min(1f, min(_e275, min(_e277, _e279)));
    let _e283 = leave;
    let _e284 = enter;
    if (_e283 <= _e284) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e287 = (*lower)[3u];
    let _e289 = scale;
    p_1 = floor((vec4(_e287) / _e289));
    let _e293 = (*upper)[3u];
    let _e295 = scale;
    q_2 = floor((vec4(_e293) / _e295));
    let _e298 = p_1;
    let _e299 = p_1;
    p_1 = ((_e298 - (floor((_e299 / vec4(64f))) * 64f)) / vec4(63f));
    let _e307 = q_2;
    let _e308 = q_2;
    q_2 = ((_e307 - (floor((_e308 / vec4(64f))) * 64f)) / vec4(63f));
    let _e316 = hi_1;
    let _e317 = lo_1;
    extent = ((_e316 - _e317) + vec3<f32>(0f, 0f, 128f));
    let _e320 = lo_1;
    let _e321 = p_1;
    let _e323 = extent;
    lightA = (_e320 + (_e321.xyz * _e323));
    let _e326 = lo_1;
    let _e327 = q_2;
    let _e329 = extent;
    lightB = (_e326 + (_e327.xyz * _e329));
    let _e333 = hi_1[2u];
    let _e335 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e333 - _e335) * 0.4f)));
    let _e340 = (*ray);
    distanceToSurface = max(length(_e340), 0.0001f);
    let _e343 = (*ray);
    let _e344 = distanceToSurface;
    direction = (_e343 / vec3(_e344));
    let _e347 = leave;
    let _e348 = enter;
    strideT = ((_e347 - _e348) * 0.25f);
    let _e351 = distanceToSurface;
    let _e352 = strideT;
    let _e354 = (*extinction);
    stepStops = ((_e351 * _e352) * _e354);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e356 = lo_1;
    let _e357 = (*lamp);
    let _e360 = (*lamp)[3u];
    gridLo = max(_e356, (_e357.xyz - vec3(_e360)));
    let _e364 = hi_1;
    let _e365 = (*lamp);
    let _e368 = (*lamp)[3u];
    gridHi = min(_e364, (_e365.xyz + vec3(_e368)));
    let _e372 = gridHi;
    let _e373 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e372 - _e373), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e377 = i;
        if (_e377 < 4i) {
            let _e379 = (*eye);
            let _e380 = (*ray);
            let _e381 = enter;
            let _e382 = i;
            let _e385 = strideT;
            pos = (_e379 + (_e380 * (_e381 + ((f32(_e382) + 0.5f) * _e385))));
            let _e391 = hi_1[2u];
            let _e393 = pos[2u];
            height = max((_e391 - _e393), 0f);
            let _e396 = pos;
            fold = sin(dot(_e396, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e399 = fold;
            let _e400 = pos;
            let _e402 = fold;
            strata = (_e399 * sin((dot(_e400, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e402)));
            let _e406 = height;
            let _e407 = strata;
            layer = max(0f, (_e406 * (1f + (0.32f * _e407))));
            let _e412 = edge_1;
            let _e413 = layer;
            let _e415 = height;
            let _e421 = strata;
            density = ((smoothstep(0f, _e412, _e413) * (0.78f + (0.42f * min((_e415 / 64f), 1f)))) * (1f + (0.22f * _e421)));
            let _e425 = transmission;
            let _e426 = stepStops;
            let _e428 = density;
            nextT = (_e425 * exp2((-(_e426) * _e428)));
            let _e432 = lightA;
            let _e433 = pos;
            da = (_e432 - _e433);
            let _e435 = lightB;
            let _e436 = pos;
            db = (_e435 - _e436);
            let _e438 = da;
            let _e439 = da;
            fallA = (16384f / (16384f + dot(_e438, _e439)));
            let _e443 = db;
            let _e444 = db;
            fallB = (16384f / (16384f + dot(_e443, _e444)));
            let _e449 = p_1[3u];
            let _e450 = fallA;
            let _e452 = direction;
            let _e453 = da;
            let _e456 = fallA;
            let _e463 = q_2[3u];
            let _e464 = fallB;
            let _e466 = direction;
            let _e467 = db;
            let _e470 = fallB;
            direct = (((_e449 * _e450) * (1f + (((0.65f * dot(_e452, _e453)) * sqrt(_e456)) / 128f))) + ((_e463 * _e464) * (1f + (((0.65f * dot(_e466, _e467)) * sqrt(_e470)) / 128f))));
            let _e478 = p_1[3u];
            let _e480 = q_2[3u];
            let _e484 = direct;
            source = ((1f - (0.12f * max(_e478, _e480))) + (1.1f * _e484));
            let _e487 = transmission;
            let _e488 = nextT;
            let _e490 = source;
            let _e492 = scatter;
            scatter = (_e492 + ((_e487 - _e488) * _e490));
            let _e494 = (*lamp);
            let _e496 = pos;
            toLamp = (_e494.xyz - _e496);
            let _e498 = toLamp;
            let _e499 = toLamp;
            d2_ = dot(_e498, _e499);
            let _e502 = (*lamp)[3u];
            let _e503 = (_e502 > 0f);
            phi_1162_ = _e503;
            if _e503 {
                let _e504 = d2_;
                let _e506 = (*lamp)[3u];
                let _e508 = (*lamp)[3u];
                phi_1162_ = (_e504 < (_e506 * _e508));
            }
            let _e512 = phi_1162_;
            if _e512 {
                let _e513 = pos;
                let _e514 = gridLo;
                let _e516 = gridScale;
                uv_1 = clamp((((_e513 - _e514) * _e516) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e520 = uv_1;
                cell = min(floor(_e520), vec3<f32>(6f, 6f, 1f));
                let _e523 = uv_1;
                let _e524 = cell;
                w = (_e523 - _e524);
                let _e527 = cell[0u];
                x_1 = i32(_e527);
                let _e529 = x_1;
                if (_e529 < 4i) {
                    let _e531 = x_1;
                    let _e534 = (*maskA)[(_e531 & 3i)];
                    local = _e534;
                } else {
                    let _e535 = x_1;
                    let _e538 = (*maskB)[(_e535 & 3i)];
                    local = _e538;
                }
                let _e539 = local;
                a0_ = _e539;
                let _e540 = x_1;
                if (_e540 < 3i) {
                    let _e542 = x_1;
                    let _e546 = (*maskA)[((_e542 + 1i) & 3i)];
                    local_1 = _e546;
                } else {
                    let _e547 = x_1;
                    let _e551 = (*maskB)[((_e547 + 1i) & 3i)];
                    local_1 = _e551;
                }
                let _e552 = local_1;
                a1_ = _e552;
                let _e553 = a0_;
                let _e554 = a1_;
                let _e555 = a0_;
                let _e556 = a1_;
                let _e559 = cell[1u];
                let _e562 = cell[2u];
                packedBits = ((vec4<f32>(_e553, _e554, _e555, _e556) * exp2((-(_e559) - (8f * _e562)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e568 = packedBits;
                bits = floor(_e568);
                let _e570 = bits;
                shifted = floor((_e570 * 0.5f));
                let _e573 = bits;
                let _e574 = shifted;
                let _e577 = shifted;
                let _e578 = shifted;
                let _e584 = w[1u];
                vis = mix((_e573 - (_e574 * 2f)), (_e577 - (floor((_e578 * 0.5f)) * 2f)), vec4(_e584));
                let _e587 = vis;
                let _e589 = vis;
                let _e592 = w[0u];
                slices = mix(_e587.xz, _e589.yw, vec2(_e592));
                let _e596 = slices[0u];
                let _e598 = slices[1u];
                let _e600 = w[2u];
                visibility = mix(_e596, _e598, _e600);
                let _e602 = d2_;
                let _e604 = (*lamp)[3u];
                let _e606 = (*lamp)[3u];
                radial = (1f - (_e602 / (_e604 * _e606)));
                let _e610 = direction;
                let _e611 = toLamp;
                let _e613 = d2_;
                mu = (dot(_e610, _e611) / sqrt((_e613 + 64f)));
                let _e617 = mu;
                denom = (1.2025f - (0.9f * _e617));
                let _e620 = denom;
                let _e621 = denom;
                phase = (0.7975f / (_e620 * sqrt(_e621)));
                let _e625 = transmission;
                let _e626 = nextT;
                let _e628 = visibility;
                let _e630 = radial;
                let _e632 = radial;
                let _e634 = phase;
                let _e636 = shaft;
                shaft = (_e636 + (((((_e625 - _e626) * _e628) * _e630) * _e632) * _e634));
            }
            let _e638 = nextT;
            transmission = _e638;
            continue;
        } else {
            break;
        }
        continuing {
            let _e639 = i;
            i = (_e639 + 1i);
        }
    }
    let _e641 = transmission;
    let _e642 = scatter;
    let _e643 = shaft;
    return vec3<f32>(_e641, _e642, _e643);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_47: vec3<f32>;
    var param_48: vec3<f32>;
    var param_49: vec4<f32>;
    var param_50: vec4<f32>;
    var param_51: f32;
    var param_52: vec4<f32>;
    var param_53: vec4<f32>;
    var param_54: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_55: u32;
    var param_56: vec2<f32>;
    var param_57: i32;
    var sampledColor1_: vec4<f32>;
    var param_58: u32;
    var param_59: vec2<f32>;
    var param_60: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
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
    var phi_1620_: bool;
    var phi_1694_: bool;

    let _e210 = unnamed.fogEyeT[3u];
    if (_e210 > 0f) {
        let _e212 = fog_tex_coord_1;
        let _e214 = unnamed.fogEyeT;
        let _e218 = unnamed.fogEyeT;
        param_47 = _e218.xyz;
        param_48 = (_e212 - _e214.xyz);
        let _e221 = unnamed.fogDistanceVector;
        param_49 = _e221;
        let _e223 = unnamed.fogDepthVector;
        param_50 = _e223;
        let _e226 = unnamed.fogEyeT[3u];
        param_51 = _e226;
        let _e228 = unnamed.fogLamp;
        param_52 = _e228;
        let _e230 = unnamed.fogMaskA;
        param_53 = _e230;
        let _e232 = unnamed.fogMaskB;
        param_54 = _e232;
        let _e233 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_47), (&param_48), (&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54));
        transfer = _e233;
        let _e235 = transfer[0u];
        opacity = (1f - _e235);
        let _e238 = unnamed.fogColor;
        let _e241 = transfer[1u];
        let _e244 = unnamed.fogRgb;
        let _e247 = transfer[2u];
        let _e250 = opacity;
        let _e253 = (((_e238.xyz * _e241) + (_e244.xyz * _e247)) / vec3(max(_e250, 0.000001f)));
        let _e254 = opacity;
        let _e257 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e253.x, _e253.y, _e253.z, (_e254 * _e257));
    } else {
        let _e266 = unnamed.packed_indices[0i][3u];
        let _e272 = unnamed.packed_indices[0i][3u];
        let _e277 = fog_tex_coord_1;
        let _e279 = textureSample(wired_bindless_images[(_e266 & 4095u)], wired_bindless_samplers[((_e272 >> bitcast<u32>(12i)) & 255u)], _e277.xy);
        let _e281 = unnamed.fogColor;
        fog = (_e279 * _e281);
    }
    param_55 = 0u;
    let _e283 = frag_tex_coord0_1;
    param_56 = _e283;
    param_57 = 0i;
    let _e284 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor0_ = _e284;
    param_58 = 1u;
    let _e285 = frag_tex_coord1_1;
    param_59 = _e285;
    param_60 = 1i;
    let _e286 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor1_ = _e286;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e291 = sampledColor0_;
    let _e292 = frag_color;
    color0_ = (_e291 * _e292);
    if override_type_6_2 {
        let _e294 = sampledColor1_;
        color1_ = _e294;
        let _e295 = color0_;
        let _e297 = color1_;
        let _e299 = (_e295.xyz + _e297.xyz);
        let _e301 = color0_[3u];
        let _e303 = color1_[3u];
        base = vec4<f32>(_e299.x, _e299.y, _e299.z, (_e301 * _e303));
    } else {
        if override_type_6_3 {
            let _e309 = sampledColor1_;
            let _e310 = frag_color;
            color1_1 = (_e309 * _e310);
            let _e312 = color0_;
            let _e314 = color1_1;
            let _e316 = (_e312.xyz + _e314.xyz);
            let _e318 = color0_[3u];
            let _e320 = color1_1[3u];
            base = vec4<f32>(_e316.x, _e316.y, _e316.z, (_e318 * _e320));
        } else {
            let _e326 = sampledColor1_;
            let _e327 = frag_color;
            color1_2 = (_e326 * _e327);
            let _e329 = color0_;
            let _e331 = color1_2;
            let _e333 = (_e329.xyz * _e331.xyz);
            base[0u] = _e333.x;
            base[1u] = _e333.y;
            base[2u] = _e333.z;
            let _e341 = color0_[3u];
            let _e343 = color1_2[3u];
            base[3u] = (_e341 * _e343);
        }
    }
    let _e346 = base;
    param_61 = _e346.xyz;
    let _e348 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e348.x;
    base[1u] = _e348.y;
    base[2u] = _e348.z;
    phi_1620_ = override_type_6_4;
    if override_type_6_4 {
        let _e356 = unnamed.worldLightParams;
        phi_1620_ = any((_e356.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e361 = phi_1620_;
    if _e361 {
        let _e364 = unnamed.worldLightParams[1u];
        wetness = clamp(_e364, 0f, 1f);
        let _e368 = unnamed.worldLightParams[2u];
        frost = clamp(_e368, 0f, 1f);
        let _e370 = base;
        luminance = dot(_e370.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e373 = wetness;
        let _e375 = base;
        let _e377 = (_e375.xyz * mix(1f, 0.82f, _e373));
        base[0u] = _e377.x;
        base[1u] = _e377.y;
        base[2u] = _e377.z;
        let _e384 = base;
        let _e386 = luminance;
        let _e388 = luminance;
        let _e390 = luminance;
        let _e392 = frost;
        let _e395 = mix(_e384.xyz, vec3<f32>((_e386 * 0.88f), (_e388 * 0.94f), _e390), vec3((_e392 * 0.55f)));
        base[0u] = _e395.x;
        base[1u] = _e395.y;
        base[2u] = _e395.z;
    }
    let _e404 = unnamed.materialFactors[0u];
    if (_e404 >= 0f) {
        let _e407 = unnamed.materialBaseColor;
        let _e408 = base;
        base = (_e408 * _e407);
    }
    let _e413 = unnamed.packed_indices[2i][3u];
    let _e415 = ((_e413 != 0u) && override_type_6_5);
    phi_1694_ = _e415;
    if _e415 {
        let _e416 = textureDimensions(gtaoMap, 0i);
        phi_1694_ = (vec2<i32>(_e416).x > 8i);
    }
    let _e421 = phi_1694_;
    if _e421 {
        let _e422 = sampledColor0_;
        tint_1 = _e422.xyz;
        if override_type_6_6 {
            let _e424 = sampledColor1_;
            tint_1 = _e424.xyz;
        }
        let _e426 = sampledColor0_;
        baked_1 = _e426.xyz;
        if override_type_6_7 {
            let _e428 = sampledColor1_;
            baked_1 = _e428.xyz;
        }
        let _e430 = gl_FragCoord_1;
        let _e433 = textureLoad(gtaoMap, vec2<i32>(_e430.xy), 0i);
        let _e434 = tint_1;
        param_62 = _e434;
        let _e435 = baked_1;
        param_63 = _e435;
        param_64 = _e433.xy;
        let _e438 = gl_FragCoord_1[3u];
        param_65 = _e438;
        let _e439 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_62), (&param_63), (&param_64), (&param_65));
        let _e440 = base;
        let _e442 = (_e440.xyz * _e439);
        base[0u] = _e442.x;
        base[1u] = _e442.y;
        base[2u] = _e442.z;
    }
    let _e449 = color0_;
    let _e452 = unnamed.emissionRadiance;
    let _e455 = base;
    let _e457 = (_e455.xyz + (_e449.xyz * _e452.xyz));
    base[0u] = _e457.x;
    base[1u] = _e457.y;
    base[2u] = _e457.z;
    let _e464 = wired_advanced_fog_enabled_u0028_();
    if _e464 {
        let _e465 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e465;
        if override_type_6_8 {
            let _e466 = fogAmount;
            let _e468 = base;
            let _e470 = (_e468.xyz * (1f - _e466));
            base[0u] = _e470.x;
            base[1u] = _e470.y;
            base[2u] = _e470.z;
        } else {
            if override_type_6_9 {
                let _e477 = fogAmount;
                let _e479 = base;
                base = (_e479 * (1f - _e477));
            } else {
                if override_type_6_10 {
                    let _e481 = fogAmount;
                    let _e484 = base[3u];
                    base[3u] = (_e484 * (1f - _e481));
                } else {
                    let _e487 = base;
                    let _e490 = unnamed.advancedFogColorDensity;
                    let _e492 = fogAmount;
                    let _e494 = mix(_e487.xyz, _e490.xyz, vec3(_e492));
                    base[0u] = _e494.x;
                    base[1u] = _e494.y;
                    base[2u] = _e494.z;
                }
            }
        }
    } else {
        if override_type_6_11 {
            let _e501 = base;
            let _e504 = fog[3u];
            let _e506 = (_e501.xyz * (1f - _e504));
            base[0u] = _e506.x;
            base[1u] = _e506.y;
            base[2u] = _e506.z;
        } else {
            if override_type_6_12 {
                let _e513 = base;
                let _e515 = fog[3u];
                base = (_e513 * (1f - _e515));
            } else {
                if override_type_6_13 {
                    let _e519 = base[3u];
                    let _e521 = fog[3u];
                    base[3u] = (_e519 * (1f - _e521));
                } else {
                    let _e525 = base;
                    let _e526 = fog;
                    let _e528 = fog[3u];
                    base = mix(_e525, _e526, vec4(_e528));
                }
            }
        }
    }
    if override_type_6_14 {
        let _e532 = base[3u];
        if (_e532 == 0f) {
            discard;
        }
    } else {
        if override_type_6_15 {
            let _e534 = base;
            let _e536 = base;
            if (dot(_e534.xyz, _e536.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e540 = base;
    out_color = _e540;
    param_66 = 1f;
    let _e541 = base;
    param_67 = _e541;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_66), (&param_67));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e19 = out_temporal_velocity;
    let _e20 = out_temporal_validity;
    let _e21 = out_color;
    return FragmentOutput(_e19, _e20, _e21);
}
