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
@id(8) override identity_color: f32 = 1f;
@id(9) override identity_alpha: f32 = 1f;
override override_type_6_1: bool = (lightmap_slot != 0i);
override override_type_6_2: bool = (lightmap_slot != 0i);
@id(10) override acff: i32 = 0i;
override override_type_6_3: bool = (acff == 1i);
override override_type_6_4: bool = (acff == 2i);
override override_type_6_5: bool = (acff == 3i);
override override_type_6_6: bool = (acff == 1i);
override override_type_6_7: bool = (acff == 2i);
override override_type_6_8: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_9: bool = (discard_mode == 1i);
override override_type_6_10: bool = (discard_mode == 2i);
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
    let _e166 = (*sceneColor)[0u];
    let _e168 = (*sceneColor)[1u];
    let _e170 = (*sceneColor)[2u];
    let _e175 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e166, max(_e168, _e170)), 0f, 1f), 0f, 0f, clamp(_e175, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e166 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e166 + 0.5f));
    let _e171 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e173 = fogType;
    let _e176 = fogType;
    return (((_e171 > 0.5f) && (_e173 >= 1i)) && (_e176 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e166 = wired_advanced_fog_enabled_u0028_();
    if !(_e166) {
        return 0f;
    }
    let _e169 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e169, 0.000001f));
    let _e174 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e174 + 0.5f));
    let _e177 = fogType_1;
    if (_e177 == 1i) {
        let _e181 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e181 <= 0f) {
            return 0f;
        }
        let _e183 = viewDepth;
        let _e186 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e183 / _e186), 0f, 1f);
    }
    let _e191 = unnamed.advancedFogColorDensity[3u];
    let _e193 = viewDepth;
    opticalDepth = (max(_e191, 0f) * _e193);
    let _e195 = fogType_1;
    if (_e195 == 2i) {
        let _e197 = opticalDepth;
        return clamp((1f - exp(-(_e197))), 0f, 1f);
    }
    let _e202 = opticalDepth;
    let _e203 = opticalDepth;
    return clamp((1f - exp(-((_e202 * _e203)))), 0f, 1f);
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

    let _e176 = (*hist)[1u];
    let _e177 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e176 * _e177) - 1f))));
    let _e184 = (*hist)[0u];
    raw = clamp(_e184, 0f, 1f);
    let _e186 = raw;
    let _e187 = raw;
    let _e191 = confidence;
    v = mix(1f, (_e186 * (0.35f + (0.65f * _e187))), _e191);
    let _e193 = (*tint);
    c = clamp(_e193, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e195 = c;
    let _e198 = v;
    let _e200 = c;
    let _e204 = v;
    let _e206 = c;
    let _e210 = v;
    bounce = (((((((((_e195 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e198) - (_e200 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e204) + (_e206 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e210);
    let _e212 = (*baked);
    light = dot(_e212, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e214 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e214)));
    let _e218 = weight;
    let _e220 = v;
    let _e222 = v;
    gain = (1f - (((0.72f * _e218) * _e220) * (1f - _e222)));
    let _e226 = gain;
    let _e227 = bounce;
    let _e228 = v;
    let _e231 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e227, vec3(_e228), vec3<f32>(1f, 1f, 1f)), vec3(_e231)) * _e226);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e166 = (*shell);
    filtered = (1f + ((_e166 - 1f) * 0.35f));
    let _e170 = (*opaque);
    let _e171 = filtered;
    let _e173 = (*opaque);
    let _e174 = filtered;
    return select(_e174, _e173, (_e170 < _e171));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_390_: bool;

    let _e169 = (*receiver);
    let _e170 = (*bias);
    z = (_e169 - _e170);
    let _e172 = (*modelDepth);
    let _e173 = z;
    let _e174 = (_e172 >= _e173);
    phi_390_ = _e174;
    if !(_e174) {
        let _e176 = (*worldDepth);
        let _e177 = (*modelDepth);
        let _e179 = (*worldDepth);
        let _e180 = z;
        phi_390_ = ((_e176 > _e177) && (_e179 < _e180));
    }
    let _e184 = phi_390_;
    if _e184 {
        return 1f;
    }
    let _e185 = (*receiver);
    let _e186 = (*modelDepth);
    gap = ((_e185 - _e186) * 8192f);
    let _e189 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e189)));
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

    let _e199 = (*receiver_1);
    let _e200 = (*bias_1);
    z_1 = (_e199 - _e200);
    let _e202 = (*d00_);
    let _e203 = (*d10_);
    let _e205 = (*d01_);
    let _e206 = (*d11_);
    let _e209 = z_1;
    if (min(min(_e202, _e203), min(_e205, _e206)) >= _e209) {
        return 1f;
    }
    let _e211 = (*worldDepth_1);
    param = _e211;
    let _e212 = (*d00_);
    param_1 = _e212;
    let _e213 = (*receiver_1);
    param_2 = _e213;
    let _e214 = (*bias_1);
    param_3 = _e214;
    let _e215 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e215;
    let _e216 = (*worldDepth_1);
    param_4 = _e216;
    let _e217 = (*d10_);
    param_5 = _e217;
    let _e218 = (*receiver_1);
    param_6 = _e218;
    let _e219 = (*bias_1);
    param_7 = _e219;
    let _e220 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e220;
    let _e221 = (*worldDepth_1);
    param_8 = _e221;
    let _e222 = (*d01_);
    param_9 = _e222;
    let _e223 = (*receiver_1);
    param_10 = _e223;
    let _e224 = (*bias_1);
    param_11 = _e224;
    let _e225 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e225;
    let _e226 = (*worldDepth_1);
    param_12 = _e226;
    let _e227 = (*d11_);
    param_13 = _e227;
    let _e228 = (*receiver_1);
    param_14 = _e228;
    let _e229 = (*bias_1);
    param_15 = _e229;
    let _e230 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e230;
    let _e231 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e231);
    let _e233 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e233);
    let _e235 = a;
    let _e236 = b;
    let _e237 = a;
    let _e239 = (*x);
    row0_ = (_e235 + ((_e236 - _e237) * _e239));
    let _e242 = c_1;
    let _e243 = d;
    let _e244 = c_1;
    let _e246 = (*x);
    row1_ = (_e242 + ((_e243 - _e244) * _e246));
    let _e249 = row0_;
    let _e250 = row1_;
    let _e251 = row0_;
    let _e253 = (*y);
    mean = (_e249 + ((_e250 - _e251) * _e253));
    let _e256 = a;
    let _e257 = a;
    let _e259 = b;
    let _e260 = b;
    let _e262 = a;
    let _e263 = a;
    let _e266 = (*x);
    sq0_ = ((_e256 * _e257) + (((_e259 * _e260) - (_e262 * _e263)) * _e266));
    let _e269 = c_1;
    let _e270 = c_1;
    let _e272 = d;
    let _e273 = d;
    let _e275 = c_1;
    let _e276 = c_1;
    let _e279 = (*x);
    sq1_ = ((_e269 * _e270) + (((_e272 * _e273) - (_e275 * _e276)) * _e279));
    let _e282 = sq0_;
    let _e283 = sq1_;
    let _e284 = sq0_;
    let _e286 = (*y);
    let _e289 = mean;
    let _e290 = mean;
    variance = ((_e282 + ((_e283 - _e284) * _e286)) - (_e289 * _e290));
    let _e293 = mean;
    let _e294 = variance;
    return (_e293 - (1.75f * _e294));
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

    let _e177 = (*q);
    let _e183 = textureLoad(shadowMap, vec2<i32>(_e177.x, _e177.y), i32(_e177.z), 0i);
    let _e184 = (*q);
    let _e185 = (_e184 + vec3<i32>(1i, 0i, 0i));
    let _e191 = textureLoad(shadowMap, vec2<i32>(_e185.x, _e185.y), i32(_e185.z), 0i);
    let _e192 = (*q);
    let _e193 = (_e192 + vec3<i32>(0i, 1i, 0i));
    let _e199 = textureLoad(shadowMap, vec2<i32>(_e193.x, _e193.y), i32(_e193.z), 0i);
    let _e200 = (*q);
    let _e201 = (_e200 + vec3<i32>(1i, 1i, 0i));
    let _e207 = textureLoad(shadowMap, vec2<i32>(_e201.x, _e201.y), i32(_e201.z), 0i);
    let _e208 = (*world);
    param_16 = _e208;
    param_17 = _e183.x;
    param_18 = _e191.x;
    param_19 = _e199.x;
    param_20 = _e207.x;
    let _e214 = (*f)[0u];
    param_21 = _e214;
    let _e216 = (*f)[1u];
    param_22 = _e216;
    let _e217 = (*z_2);
    param_23 = _e217;
    let _e218 = (*bias_2);
    param_24 = _e218;
    let _e219 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e219;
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
        let _e188 = c_2;
        if (_e188 < 3i) {
            let _e190 = c_2;
            let _e193 = unnamed.cascadeMVP[_e190];
            let _e194 = (*worldPos);
            p = (_e193 * vec4<f32>(_e194.x, _e194.y, _e194.z, 1f)).xyz;
            let _e202 = p[0u];
            let _e205 = p[1u];
            let _e208 = (max(abs(_e202), abs(_e205)) >= 0.99f);
            phi_642_ = _e208;
            if !(_e208) {
                let _e211 = p[2u];
                phi_642_ = (_e211 <= 0f);
            }
            let _e214 = phi_642_;
            phi_649_ = _e214;
            if !(_e214) {
                let _e217 = p[2u];
                phi_649_ = (_e217 >= 1f);
            }
            let _e220 = phi_649_;
            if _e220 {
                continue;
            }
            let _e221 = c_2;
            (*outCascade) = _e221;
            let _e222 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e222).y;
            let _e225 = p;
            let _e229 = edge;
            texel = ((_e225.xy + vec2(1f)) * (0.5f * f32(_e229)));
            let _e233 = texel;
            let _e234 = vec2<i32>(_e233);
            let _e235 = c_2;
            let _e238 = vec3<i32>(_e234.x, _e234.y, _e235);
            let _e244 = textureLoad(shadowMap, vec2<i32>(_e238.x, _e238.y), i32(_e238.z), 0i);
            world_1 = _e244.x;
            let _e246 = texel;
            let _e249 = vec2<i32>((_e246 - vec2(0.5f)));
            let _e250 = c_2;
            let _e254 = edge;
            q_1 = (vec3<i32>(_e249.x, _e249.y, _e250) + vec3<i32>(_e254, 0i, 0i));
            let _e257 = texel;
            f_1 = fract((_e257 - vec2(0.5f)));
            let _e261 = c_2;
            let _e262 = c_2;
            bias_3 = ((1.5f + (f32((_e261 * _e262)) * 2f)) / 8192f);
            let _e268 = q_1;
            param_25 = _e268;
            let _e269 = f_1;
            param_26 = _e269;
            let _e270 = world_1;
            param_27 = _e270;
            let _e272 = p[2u];
            param_28 = _e272;
            let _e273 = bias_3;
            param_29 = _e273;
            let _e274 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e274;
            let _e277 = unnamed.cascadeSplits[3u];
            if (_e277 <= 0f) {
                let _e279 = opaque_1;
                return _e279;
            }
            let _e280 = q_1;
            let _e281 = edge;
            param_30 = (_e280 + vec3<i32>(_e281, 0i, 0i));
            let _e284 = f_1;
            param_31 = _e284;
            let _e285 = world_1;
            param_32 = _e285;
            let _e287 = p[2u];
            param_33 = _e287;
            let _e288 = bias_3;
            param_34 = _e288;
            let _e289 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e289;
            let _e290 = opaque_1;
            param_35 = _e290;
            let _e291 = shell_1;
            param_36 = _e291;
            let _e292 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e292;
        } else {
            break;
        }
        continuing {
            let _e293 = c_2;
            c_2 = (_e293 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e169 = (*rgb);
    let _e170 = shadowData_1;
    param_37 = _e170.xyz;
    let _e173 = shadowData_1[3u];
    param_38 = _e173;
    let _e174 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e175 = param_39;
    ignoredCascade = _e175;
    return (_e169 * _e174);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e164 = (*staticLighting);
    return (_e164 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;

    param_40 = lightmap_slot;
    let _e167 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e167) {
        let _e169 = (*rgb_1);
        return _e169;
    }
    if override_type_6_ {
        let _e170 = (*rgb_1);
        param_41 = _e170;
        let _e171 = frag_tex_coord0_1;
        param_42 = _e171;
        let _e172 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e172;
    }
    let _e173 = (*rgb_1);
    return _e173;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e166 = (*rgb_2);
    let _e169 = unnamed.worldLightParams[0u];
    boosted = (_e166 * _e169);
    let _e172 = boosted[0u];
    let _e174 = boosted[1u];
    let _e176 = boosted[2u];
    peak = max(_e172, max(_e174, _e176));
    let _e179 = peak;
    if (_e179 > 1f) {
        let _e181 = peak;
        let _e182 = boosted;
        boosted = (_e182 / vec3(_e181));
    }
    let _e185 = boosted;
    return _e185;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e167 = (*c_3);
    (*c_3) = max(_e167, vec3<f32>(0f, 0f, 0f));
    let _e169 = (*c_3);
    cutoff = (_e169 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e171 = (*c_3);
    lo = (_e171 / vec3(12.92f));
    let _e174 = (*c_3);
    hi = pow(((_e174 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e179 = hi;
    let _e180 = lo;
    let _e181 = cutoff;
    return mix(_e179, _e180, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e181));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_43: vec3<f32>;
    var param_44: vec3<f32>;

    let _e169 = (*role);
    let _e171 = (*role);
    let _e176 = unnamed.packed_indices[(_e169 / 4u)][(_e171 % 4u)];
    let _e179 = (*role);
    let _e181 = (*role);
    let _e186 = unnamed.packed_indices[(_e179 / 4u)][(_e181 % 4u)];
    let _e191 = (*uv);
    let _e192 = textureSample(wired_bindless_images[(_e176 & 4095u)], wired_bindless_samplers[((_e186 >> bitcast<u32>(12i)) & 255u)], _e191);
    c_4 = _e192;
    let _e193 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e193))) == 0i) {
        let _e198 = c_4;
        param_43 = _e198.xyz;
        let _e200 = sRGBToLinear_u0028_vf3_u003b((&param_43));
        c_4[0u] = _e200.x;
        c_4[1u] = _e200.y;
        c_4[2u] = _e200.z;
    }
    let _e207 = (*slot);
    if (lightmap_slot == (_e207 + 1i)) {
        let _e210 = c_4;
        param_44 = _e210.xyz;
        let _e212 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_44));
        c_4[0u] = _e212.x;
        c_4[1u] = _e212.y;
        c_4[2u] = _e212.z;
    }
    let _e219 = c_4;
    return _e219;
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
    var phi_1152_: bool;

    let _e231 = (*lower);
    lo_1 = _e231.xyz;
    let _e233 = (*upper);
    hi_1 = _e233.xyz;
    let _e235 = (*ray);
    let _e238 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e235)) / max(abs(_e238), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e242 = lo_1;
    let _e243 = (*eye);
    let _e245 = inv;
    a_1 = ((_e242 - _e243) * _e245);
    let _e247 = hi_1;
    let _e248 = (*eye);
    let _e250 = inv;
    b_1 = ((_e247 - _e248) * _e250);
    let _e252 = a_1;
    let _e253 = b_1;
    nearT = min(_e252, _e253);
    let _e255 = a_1;
    let _e256 = b_1;
    farT = max(_e255, _e256);
    let _e259 = nearT[0u];
    let _e261 = nearT[1u];
    let _e263 = nearT[2u];
    enter = max(0f, max(_e259, max(_e261, _e263)));
    let _e268 = farT[0u];
    let _e270 = farT[1u];
    let _e272 = farT[2u];
    leave = min(1f, min(_e268, min(_e270, _e272)));
    let _e276 = leave;
    let _e277 = enter;
    if (_e276 <= _e277) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e280 = (*lower)[3u];
    let _e282 = scale;
    p_1 = floor((vec4(_e280) / _e282));
    let _e286 = (*upper)[3u];
    let _e288 = scale;
    q_2 = floor((vec4(_e286) / _e288));
    let _e291 = p_1;
    let _e292 = p_1;
    p_1 = ((_e291 - (floor((_e292 / vec4(64f))) * 64f)) / vec4(63f));
    let _e300 = q_2;
    let _e301 = q_2;
    q_2 = ((_e300 - (floor((_e301 / vec4(64f))) * 64f)) / vec4(63f));
    let _e309 = hi_1;
    let _e310 = lo_1;
    extent = ((_e309 - _e310) + vec3<f32>(0f, 0f, 128f));
    let _e313 = lo_1;
    let _e314 = p_1;
    let _e316 = extent;
    lightA = (_e313 + (_e314.xyz * _e316));
    let _e319 = lo_1;
    let _e320 = q_2;
    let _e322 = extent;
    lightB = (_e319 + (_e320.xyz * _e322));
    let _e326 = hi_1[2u];
    let _e328 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e326 - _e328) * 0.4f)));
    let _e333 = (*ray);
    distanceToSurface = max(length(_e333), 0.0001f);
    let _e336 = (*ray);
    let _e337 = distanceToSurface;
    direction = (_e336 / vec3(_e337));
    let _e340 = leave;
    let _e341 = enter;
    strideT = ((_e340 - _e341) * 0.25f);
    let _e344 = distanceToSurface;
    let _e345 = strideT;
    let _e347 = (*extinction);
    stepStops = ((_e344 * _e345) * _e347);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e349 = lo_1;
    let _e350 = (*lamp);
    let _e353 = (*lamp)[3u];
    gridLo = max(_e349, (_e350.xyz - vec3(_e353)));
    let _e357 = hi_1;
    let _e358 = (*lamp);
    let _e361 = (*lamp)[3u];
    gridHi = min(_e357, (_e358.xyz + vec3(_e361)));
    let _e365 = gridHi;
    let _e366 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e365 - _e366), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e370 = i;
        if (_e370 < 4i) {
            let _e372 = (*eye);
            let _e373 = (*ray);
            let _e374 = enter;
            let _e375 = i;
            let _e378 = strideT;
            pos = (_e372 + (_e373 * (_e374 + ((f32(_e375) + 0.5f) * _e378))));
            let _e384 = hi_1[2u];
            let _e386 = pos[2u];
            height = max((_e384 - _e386), 0f);
            let _e389 = pos;
            fold = sin(dot(_e389, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e392 = fold;
            let _e393 = pos;
            let _e395 = fold;
            strata = (_e392 * sin((dot(_e393, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e395)));
            let _e399 = height;
            let _e400 = strata;
            layer = max(0f, (_e399 * (1f + (0.32f * _e400))));
            let _e405 = edge_1;
            let _e406 = layer;
            let _e408 = height;
            let _e414 = strata;
            density = ((smoothstep(0f, _e405, _e406) * (0.78f + (0.42f * min((_e408 / 64f), 1f)))) * (1f + (0.22f * _e414)));
            let _e418 = transmission;
            let _e419 = stepStops;
            let _e421 = density;
            nextT = (_e418 * exp2((-(_e419) * _e421)));
            let _e425 = lightA;
            let _e426 = pos;
            da = (_e425 - _e426);
            let _e428 = lightB;
            let _e429 = pos;
            db = (_e428 - _e429);
            let _e431 = da;
            let _e432 = da;
            fallA = (16384f / (16384f + dot(_e431, _e432)));
            let _e436 = db;
            let _e437 = db;
            fallB = (16384f / (16384f + dot(_e436, _e437)));
            let _e442 = p_1[3u];
            let _e443 = fallA;
            let _e445 = direction;
            let _e446 = da;
            let _e449 = fallA;
            let _e456 = q_2[3u];
            let _e457 = fallB;
            let _e459 = direction;
            let _e460 = db;
            let _e463 = fallB;
            direct = (((_e442 * _e443) * (1f + (((0.65f * dot(_e445, _e446)) * sqrt(_e449)) / 128f))) + ((_e456 * _e457) * (1f + (((0.65f * dot(_e459, _e460)) * sqrt(_e463)) / 128f))));
            let _e471 = p_1[3u];
            let _e473 = q_2[3u];
            let _e477 = direct;
            source = ((1f - (0.12f * max(_e471, _e473))) + (1.1f * _e477));
            let _e480 = transmission;
            let _e481 = nextT;
            let _e483 = source;
            let _e485 = scatter;
            scatter = (_e485 + ((_e480 - _e481) * _e483));
            let _e487 = (*lamp);
            let _e489 = pos;
            toLamp = (_e487.xyz - _e489);
            let _e491 = toLamp;
            let _e492 = toLamp;
            d2_ = dot(_e491, _e492);
            let _e495 = (*lamp)[3u];
            let _e496 = (_e495 > 0f);
            phi_1152_ = _e496;
            if _e496 {
                let _e497 = d2_;
                let _e499 = (*lamp)[3u];
                let _e501 = (*lamp)[3u];
                phi_1152_ = (_e497 < (_e499 * _e501));
            }
            let _e505 = phi_1152_;
            if _e505 {
                let _e506 = pos;
                let _e507 = gridLo;
                let _e509 = gridScale;
                uv_1 = clamp((((_e506 - _e507) * _e509) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e513 = uv_1;
                cell = min(floor(_e513), vec3<f32>(6f, 6f, 1f));
                let _e516 = uv_1;
                let _e517 = cell;
                w = (_e516 - _e517);
                let _e520 = cell[0u];
                x_1 = i32(_e520);
                let _e522 = x_1;
                if (_e522 < 4i) {
                    let _e524 = x_1;
                    let _e527 = (*maskA)[(_e524 & 3i)];
                    local = _e527;
                } else {
                    let _e528 = x_1;
                    let _e531 = (*maskB)[(_e528 & 3i)];
                    local = _e531;
                }
                let _e532 = local;
                a0_ = _e532;
                let _e533 = x_1;
                if (_e533 < 3i) {
                    let _e535 = x_1;
                    let _e539 = (*maskA)[((_e535 + 1i) & 3i)];
                    local_1 = _e539;
                } else {
                    let _e540 = x_1;
                    let _e544 = (*maskB)[((_e540 + 1i) & 3i)];
                    local_1 = _e544;
                }
                let _e545 = local_1;
                a1_ = _e545;
                let _e546 = a0_;
                let _e547 = a1_;
                let _e548 = a0_;
                let _e549 = a1_;
                let _e552 = cell[1u];
                let _e555 = cell[2u];
                packedBits = ((vec4<f32>(_e546, _e547, _e548, _e549) * exp2((-(_e552) - (8f * _e555)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e561 = packedBits;
                bits = floor(_e561);
                let _e563 = bits;
                shifted = floor((_e563 * 0.5f));
                let _e566 = bits;
                let _e567 = shifted;
                let _e570 = shifted;
                let _e571 = shifted;
                let _e577 = w[1u];
                vis = mix((_e566 - (_e567 * 2f)), (_e570 - (floor((_e571 * 0.5f)) * 2f)), vec4(_e577));
                let _e580 = vis;
                let _e582 = vis;
                let _e585 = w[0u];
                slices = mix(_e580.xz, _e582.yw, vec2(_e585));
                let _e589 = slices[0u];
                let _e591 = slices[1u];
                let _e593 = w[2u];
                visibility = mix(_e589, _e591, _e593);
                let _e595 = d2_;
                let _e597 = (*lamp)[3u];
                let _e599 = (*lamp)[3u];
                radial = (1f - (_e595 / (_e597 * _e599)));
                let _e603 = direction;
                let _e604 = toLamp;
                let _e606 = d2_;
                mu = (dot(_e603, _e604) / sqrt((_e606 + 64f)));
                let _e610 = mu;
                denom = (1.2025f - (0.9f * _e610));
                let _e613 = denom;
                let _e614 = denom;
                phase = (0.7975f / (_e613 * sqrt(_e614)));
                let _e618 = transmission;
                let _e619 = nextT;
                let _e621 = visibility;
                let _e623 = radial;
                let _e625 = radial;
                let _e627 = phase;
                let _e629 = shaft;
                shaft = (_e629 + (((((_e618 - _e619) * _e621) * _e623) * _e625) * _e627));
            }
            let _e631 = nextT;
            transmission = _e631;
            continue;
        } else {
            break;
        }
        continuing {
            let _e632 = i;
            i = (_e632 + 1i);
        }
    }
    let _e634 = transmission;
    let _e635 = scatter;
    let _e636 = shaft;
    return vec3<f32>(_e634, _e635, _e636);
}

fn main_1() {
    var transfer: vec3<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;
    var param_47: vec4<f32>;
    var param_48: vec4<f32>;
    var param_49: f32;
    var param_50: vec4<f32>;
    var param_51: vec4<f32>;
    var param_52: vec4<f32>;
    var opacity: f32;
    var fog: vec4<f32>;
    var sampledColor0_: vec4<f32>;
    var param_53: u32;
    var param_54: vec2<f32>;
    var param_55: i32;
    var frag_color: vec4<f32>;
    var color0_: vec4<f32>;
    var base: vec4<f32>;
    var param_56: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_57: vec3<f32>;
    var param_58: vec3<f32>;
    var param_59: vec2<f32>;
    var param_60: f32;
    var fogAmount: f32;
    var param_61: f32;
    var param_62: vec4<f32>;
    var phi_1542_: bool;
    var phi_1616_: bool;

    let _e196 = unnamed.fogEyeT[3u];
    if (_e196 > 0f) {
        let _e198 = fog_tex_coord_1;
        let _e200 = unnamed.fogEyeT;
        let _e204 = unnamed.fogEyeT;
        param_45 = _e204.xyz;
        param_46 = (_e198 - _e200.xyz);
        let _e207 = unnamed.fogDistanceVector;
        param_47 = _e207;
        let _e209 = unnamed.fogDepthVector;
        param_48 = _e209;
        let _e212 = unnamed.fogEyeT[3u];
        param_49 = _e212;
        let _e214 = unnamed.fogLamp;
        param_50 = _e214;
        let _e216 = unnamed.fogMaskA;
        param_51 = _e216;
        let _e218 = unnamed.fogMaskB;
        param_52 = _e218;
        let _e219 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_45), (&param_46), (&param_47), (&param_48), (&param_49), (&param_50), (&param_51), (&param_52));
        transfer = _e219;
        let _e221 = transfer[0u];
        opacity = (1f - _e221);
        let _e224 = unnamed.fogColor;
        let _e227 = transfer[1u];
        let _e230 = unnamed.fogRgb;
        let _e233 = transfer[2u];
        let _e236 = opacity;
        let _e239 = (((_e224.xyz * _e227) + (_e230.xyz * _e233)) / vec3(max(_e236, 0.000001f)));
        let _e240 = opacity;
        let _e243 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e239.x, _e239.y, _e239.z, (_e240 * _e243));
    } else {
        let _e252 = unnamed.packed_indices[0i][3u];
        let _e258 = unnamed.packed_indices[0i][3u];
        let _e263 = fog_tex_coord_1;
        let _e265 = textureSample(wired_bindless_images[(_e252 & 4095u)], wired_bindless_samplers[((_e258 >> bitcast<u32>(12i)) & 255u)], _e263.xy);
        let _e267 = unnamed.fogColor;
        fog = (_e265 * _e267);
    }
    param_53 = 0u;
    let _e269 = frag_tex_coord0_1;
    param_54 = _e269;
    param_55 = 0i;
    let _e270 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_53), (&param_54), (&param_55));
    sampledColor0_ = _e270;
    frag_color[0u] = identity_color;
    frag_color[1u] = identity_color;
    frag_color[2u] = identity_color;
    frag_color[3u] = identity_alpha;
    let _e275 = sampledColor0_;
    let _e276 = frag_color;
    color0_ = (_e275 * _e276);
    let _e278 = color0_;
    base = _e278;
    let _e279 = color0_;
    base = _e279;
    let _e280 = base;
    param_56 = _e280.xyz;
    let _e282 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_56));
    base[0u] = _e282.x;
    base[1u] = _e282.y;
    base[2u] = _e282.z;
    phi_1542_ = override_type_6_1;
    if override_type_6_1 {
        let _e290 = unnamed.worldLightParams;
        phi_1542_ = any((_e290.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e295 = phi_1542_;
    if _e295 {
        let _e298 = unnamed.worldLightParams[1u];
        wetness = clamp(_e298, 0f, 1f);
        let _e302 = unnamed.worldLightParams[2u];
        frost = clamp(_e302, 0f, 1f);
        let _e304 = base;
        luminance = dot(_e304.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e307 = wetness;
        let _e309 = base;
        let _e311 = (_e309.xyz * mix(1f, 0.82f, _e307));
        base[0u] = _e311.x;
        base[1u] = _e311.y;
        base[2u] = _e311.z;
        let _e318 = base;
        let _e320 = luminance;
        let _e322 = luminance;
        let _e324 = luminance;
        let _e326 = frost;
        let _e329 = mix(_e318.xyz, vec3<f32>((_e320 * 0.88f), (_e322 * 0.94f), _e324), vec3((_e326 * 0.55f)));
        base[0u] = _e329.x;
        base[1u] = _e329.y;
        base[2u] = _e329.z;
    }
    let _e338 = unnamed.materialFactors[0u];
    if (_e338 >= 0f) {
        let _e341 = unnamed.materialBaseColor;
        let _e342 = base;
        base = (_e342 * _e341);
    }
    let _e347 = unnamed.packed_indices[2i][3u];
    let _e349 = ((_e347 != 0u) && override_type_6_2);
    phi_1616_ = _e349;
    if _e349 {
        let _e350 = textureDimensions(gtaoMap, 0i);
        phi_1616_ = (vec2<i32>(_e350).x > 8i);
    }
    let _e355 = phi_1616_;
    if _e355 {
        let _e356 = sampledColor0_;
        tint_1 = _e356.xyz;
        let _e358 = sampledColor0_;
        baked_1 = _e358.xyz;
        let _e360 = gl_FragCoord_1;
        let _e363 = textureLoad(gtaoMap, vec2<i32>(_e360.xy), 0i);
        let _e364 = tint_1;
        param_57 = _e364;
        let _e365 = baked_1;
        param_58 = _e365;
        param_59 = _e363.xy;
        let _e368 = gl_FragCoord_1[3u];
        param_60 = _e368;
        let _e369 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_57), (&param_58), (&param_59), (&param_60));
        let _e370 = base;
        let _e372 = (_e370.xyz * _e369);
        base[0u] = _e372.x;
        base[1u] = _e372.y;
        base[2u] = _e372.z;
    }
    let _e379 = color0_;
    let _e382 = unnamed.emissionRadiance;
    let _e385 = base;
    let _e387 = (_e385.xyz + (_e379.xyz * _e382.xyz));
    base[0u] = _e387.x;
    base[1u] = _e387.y;
    base[2u] = _e387.z;
    let _e394 = wired_advanced_fog_enabled_u0028_();
    if _e394 {
        let _e395 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e395;
        if override_type_6_3 {
            let _e396 = fogAmount;
            let _e398 = base;
            let _e400 = (_e398.xyz * (1f - _e396));
            base[0u] = _e400.x;
            base[1u] = _e400.y;
            base[2u] = _e400.z;
        } else {
            if override_type_6_4 {
                let _e407 = fogAmount;
                let _e409 = base;
                base = (_e409 * (1f - _e407));
            } else {
                if override_type_6_5 {
                    let _e411 = fogAmount;
                    let _e414 = base[3u];
                    base[3u] = (_e414 * (1f - _e411));
                } else {
                    let _e417 = base;
                    let _e420 = unnamed.advancedFogColorDensity;
                    let _e422 = fogAmount;
                    let _e424 = mix(_e417.xyz, _e420.xyz, vec3(_e422));
                    base[0u] = _e424.x;
                    base[1u] = _e424.y;
                    base[2u] = _e424.z;
                }
            }
        }
    } else {
        if override_type_6_6 {
            let _e431 = base;
            let _e434 = fog[3u];
            let _e436 = (_e431.xyz * (1f - _e434));
            base[0u] = _e436.x;
            base[1u] = _e436.y;
            base[2u] = _e436.z;
        } else {
            if override_type_6_7 {
                let _e443 = base;
                let _e445 = fog[3u];
                base = (_e443 * (1f - _e445));
            } else {
                if override_type_6_8 {
                    let _e449 = base[3u];
                    let _e451 = fog[3u];
                    base[3u] = (_e449 * (1f - _e451));
                } else {
                    let _e455 = base;
                    let _e456 = fog;
                    let _e458 = fog[3u];
                    base = mix(_e455, _e456, vec4(_e458));
                }
            }
        }
    }
    if override_type_6_9 {
        let _e462 = base[3u];
        if (_e462 == 0f) {
            discard;
        }
    } else {
        if override_type_6_10 {
            let _e464 = base;
            let _e466 = base;
            if (dot(_e464.xyz, _e466.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e470 = base;
    out_color = _e470;
    param_61 = 1f;
    let _e471 = base;
    param_62 = _e471;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_61), (&param_62));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    fog_tex_coord_1 = fog_tex_coord;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e17 = out_temporal_velocity;
    let _e18 = out_temporal_validity;
    let _e19 = out_color;
    return FragmentOutput(_e17, _e18, _e19);
}
