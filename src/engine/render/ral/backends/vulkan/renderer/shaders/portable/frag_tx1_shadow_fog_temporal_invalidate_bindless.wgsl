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
var<private> frag_color0In_1: vec4<f32>;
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
    let _e172 = (*sceneColor)[0u];
    let _e174 = (*sceneColor)[1u];
    let _e176 = (*sceneColor)[2u];
    let _e181 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e172, max(_e174, _e176)), 0f, 1f), 0f, 0f, clamp(_e181, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e172 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e172 + 0.5f));
    let _e177 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e179 = fogType;
    let _e182 = fogType;
    return (((_e177 > 0.5f) && (_e179 >= 1i)) && (_e182 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e172 = wired_advanced_fog_enabled_u0028_();
    if !(_e172) {
        return 0f;
    }
    let _e175 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e175, 0.000001f));
    let _e180 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e180 + 0.5f));
    let _e183 = fogType_1;
    if (_e183 == 1i) {
        let _e187 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e187 <= 0f) {
            return 0f;
        }
        let _e189 = viewDepth;
        let _e192 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e189 / _e192), 0f, 1f);
    }
    let _e197 = unnamed.advancedFogColorDensity[3u];
    let _e199 = viewDepth;
    opticalDepth = (max(_e197, 0f) * _e199);
    let _e201 = fogType_1;
    if (_e201 == 2i) {
        let _e203 = opticalDepth;
        return clamp((1f - exp(-(_e203))), 0f, 1f);
    }
    let _e208 = opticalDepth;
    let _e209 = opticalDepth;
    return clamp((1f - exp(-((_e208 * _e209)))), 0f, 1f);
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

    let _e182 = (*hist)[1u];
    let _e183 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e182 * _e183) - 1f))));
    let _e190 = (*hist)[0u];
    raw = clamp(_e190, 0f, 1f);
    let _e192 = raw;
    let _e193 = raw;
    let _e197 = confidence;
    v = mix(1f, (_e192 * (0.35f + (0.65f * _e193))), _e197);
    let _e199 = (*tint);
    c = clamp(_e199, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e201 = c;
    let _e204 = v;
    let _e206 = c;
    let _e210 = v;
    let _e212 = c;
    let _e216 = v;
    bounce = (((((((((_e201 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e204) - (_e206 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e210) + (_e212 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e216);
    let _e218 = (*baked);
    light = dot(_e218, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e220 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e220)));
    let _e224 = weight;
    let _e226 = v;
    let _e228 = v;
    gain = (1f - (((0.72f * _e224) * _e226) * (1f - _e228)));
    let _e232 = gain;
    let _e233 = bounce;
    let _e234 = v;
    let _e237 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e233, vec3(_e234), vec3<f32>(1f, 1f, 1f)), vec3(_e237)) * _e232);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e172 = (*shell);
    filtered = (1f + ((_e172 - 1f) * 0.35f));
    let _e176 = (*opaque);
    let _e177 = filtered;
    let _e179 = (*opaque);
    let _e180 = filtered;
    return select(_e180, _e179, (_e176 < _e177));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_390_: bool;

    let _e175 = (*receiver);
    let _e176 = (*bias);
    z = (_e175 - _e176);
    let _e178 = (*modelDepth);
    let _e179 = z;
    let _e180 = (_e178 >= _e179);
    phi_390_ = _e180;
    if !(_e180) {
        let _e182 = (*worldDepth);
        let _e183 = (*modelDepth);
        let _e185 = (*worldDepth);
        let _e186 = z;
        phi_390_ = ((_e182 > _e183) && (_e185 < _e186));
    }
    let _e190 = phi_390_;
    if _e190 {
        return 1f;
    }
    let _e191 = (*receiver);
    let _e192 = (*modelDepth);
    gap = ((_e191 - _e192) * 8192f);
    let _e195 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e195)));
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

    let _e205 = (*receiver_1);
    let _e206 = (*bias_1);
    z_1 = (_e205 - _e206);
    let _e208 = (*d00_);
    let _e209 = (*d10_);
    let _e211 = (*d01_);
    let _e212 = (*d11_);
    let _e215 = z_1;
    if (min(min(_e208, _e209), min(_e211, _e212)) >= _e215) {
        return 1f;
    }
    let _e217 = (*worldDepth_1);
    param = _e217;
    let _e218 = (*d00_);
    param_1 = _e218;
    let _e219 = (*receiver_1);
    param_2 = _e219;
    let _e220 = (*bias_1);
    param_3 = _e220;
    let _e221 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e221;
    let _e222 = (*worldDepth_1);
    param_4 = _e222;
    let _e223 = (*d10_);
    param_5 = _e223;
    let _e224 = (*receiver_1);
    param_6 = _e224;
    let _e225 = (*bias_1);
    param_7 = _e225;
    let _e226 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e226;
    let _e227 = (*worldDepth_1);
    param_8 = _e227;
    let _e228 = (*d01_);
    param_9 = _e228;
    let _e229 = (*receiver_1);
    param_10 = _e229;
    let _e230 = (*bias_1);
    param_11 = _e230;
    let _e231 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e231;
    let _e232 = (*worldDepth_1);
    param_12 = _e232;
    let _e233 = (*d11_);
    param_13 = _e233;
    let _e234 = (*receiver_1);
    param_14 = _e234;
    let _e235 = (*bias_1);
    param_15 = _e235;
    let _e236 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e236;
    let _e237 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e237);
    let _e239 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e239);
    let _e241 = a;
    let _e242 = b;
    let _e243 = a;
    let _e245 = (*x);
    row0_ = (_e241 + ((_e242 - _e243) * _e245));
    let _e248 = c_1;
    let _e249 = d;
    let _e250 = c_1;
    let _e252 = (*x);
    row1_ = (_e248 + ((_e249 - _e250) * _e252));
    let _e255 = row0_;
    let _e256 = row1_;
    let _e257 = row0_;
    let _e259 = (*y);
    mean = (_e255 + ((_e256 - _e257) * _e259));
    let _e262 = a;
    let _e263 = a;
    let _e265 = b;
    let _e266 = b;
    let _e268 = a;
    let _e269 = a;
    let _e272 = (*x);
    sq0_ = ((_e262 * _e263) + (((_e265 * _e266) - (_e268 * _e269)) * _e272));
    let _e275 = c_1;
    let _e276 = c_1;
    let _e278 = d;
    let _e279 = d;
    let _e281 = c_1;
    let _e282 = c_1;
    let _e285 = (*x);
    sq1_ = ((_e275 * _e276) + (((_e278 * _e279) - (_e281 * _e282)) * _e285));
    let _e288 = sq0_;
    let _e289 = sq1_;
    let _e290 = sq0_;
    let _e292 = (*y);
    let _e295 = mean;
    let _e296 = mean;
    variance = ((_e288 + ((_e289 - _e290) * _e292)) - (_e295 * _e296));
    let _e299 = mean;
    let _e300 = variance;
    return (_e299 - (1.75f * _e300));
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

    let _e183 = (*q);
    let _e189 = textureLoad(shadowMap, vec2<i32>(_e183.x, _e183.y), i32(_e183.z), 0i);
    let _e190 = (*q);
    let _e191 = (_e190 + vec3<i32>(1i, 0i, 0i));
    let _e197 = textureLoad(shadowMap, vec2<i32>(_e191.x, _e191.y), i32(_e191.z), 0i);
    let _e198 = (*q);
    let _e199 = (_e198 + vec3<i32>(0i, 1i, 0i));
    let _e205 = textureLoad(shadowMap, vec2<i32>(_e199.x, _e199.y), i32(_e199.z), 0i);
    let _e206 = (*q);
    let _e207 = (_e206 + vec3<i32>(1i, 1i, 0i));
    let _e213 = textureLoad(shadowMap, vec2<i32>(_e207.x, _e207.y), i32(_e207.z), 0i);
    let _e214 = (*world);
    param_16 = _e214;
    param_17 = _e189.x;
    param_18 = _e197.x;
    param_19 = _e205.x;
    param_20 = _e213.x;
    let _e220 = (*f)[0u];
    param_21 = _e220;
    let _e222 = (*f)[1u];
    param_22 = _e222;
    let _e223 = (*z_2);
    param_23 = _e223;
    let _e224 = (*bias_2);
    param_24 = _e224;
    let _e225 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e225;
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
        let _e194 = c_2;
        if (_e194 < 3i) {
            let _e196 = c_2;
            let _e199 = unnamed.cascadeMVP[_e196];
            let _e200 = (*worldPos);
            p = (_e199 * vec4<f32>(_e200.x, _e200.y, _e200.z, 1f)).xyz;
            let _e208 = p[0u];
            let _e211 = p[1u];
            let _e214 = (max(abs(_e208), abs(_e211)) >= 0.99f);
            phi_642_ = _e214;
            if !(_e214) {
                let _e217 = p[2u];
                phi_642_ = (_e217 <= 0f);
            }
            let _e220 = phi_642_;
            phi_649_ = _e220;
            if !(_e220) {
                let _e223 = p[2u];
                phi_649_ = (_e223 >= 1f);
            }
            let _e226 = phi_649_;
            if _e226 {
                continue;
            }
            let _e227 = c_2;
            (*outCascade) = _e227;
            let _e228 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e228).y;
            let _e231 = p;
            let _e235 = edge;
            texel = ((_e231.xy + vec2(1f)) * (0.5f * f32(_e235)));
            let _e239 = texel;
            let _e240 = vec2<i32>(_e239);
            let _e241 = c_2;
            let _e244 = vec3<i32>(_e240.x, _e240.y, _e241);
            let _e250 = textureLoad(shadowMap, vec2<i32>(_e244.x, _e244.y), i32(_e244.z), 0i);
            world_1 = _e250.x;
            let _e252 = texel;
            let _e255 = vec2<i32>((_e252 - vec2(0.5f)));
            let _e256 = c_2;
            let _e260 = edge;
            q_1 = (vec3<i32>(_e255.x, _e255.y, _e256) + vec3<i32>(_e260, 0i, 0i));
            let _e263 = texel;
            f_1 = fract((_e263 - vec2(0.5f)));
            let _e267 = c_2;
            let _e268 = c_2;
            bias_3 = ((1.5f + (f32((_e267 * _e268)) * 2f)) / 8192f);
            let _e274 = q_1;
            param_25 = _e274;
            let _e275 = f_1;
            param_26 = _e275;
            let _e276 = world_1;
            param_27 = _e276;
            let _e278 = p[2u];
            param_28 = _e278;
            let _e279 = bias_3;
            param_29 = _e279;
            let _e280 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e280;
            let _e283 = unnamed.cascadeSplits[3u];
            if (_e283 <= 0f) {
                let _e285 = opaque_1;
                return _e285;
            }
            let _e286 = q_1;
            let _e287 = edge;
            param_30 = (_e286 + vec3<i32>(_e287, 0i, 0i));
            let _e290 = f_1;
            param_31 = _e290;
            let _e291 = world_1;
            param_32 = _e291;
            let _e293 = p[2u];
            param_33 = _e293;
            let _e294 = bias_3;
            param_34 = _e294;
            let _e295 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e295;
            let _e296 = opaque_1;
            param_35 = _e296;
            let _e297 = shell_1;
            param_36 = _e297;
            let _e298 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e298;
        } else {
            break;
        }
        continuing {
            let _e299 = c_2;
            c_2 = (_e299 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e175 = (*rgb);
    let _e176 = shadowData_1;
    param_37 = _e176.xyz;
    let _e179 = shadowData_1[3u];
    param_38 = _e179;
    let _e180 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e181 = param_39;
    ignoredCascade = _e181;
    return (_e175 * _e180);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e170 = (*staticLighting);
    return (_e170 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e175 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e175) {
        let _e177 = (*rgb_1);
        return _e177;
    }
    if override_type_6_ {
        let _e178 = (*rgb_1);
        param_41 = _e178;
        let _e179 = frag_tex_coord0_1;
        param_42 = _e179;
        let _e180 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e180;
    }
    if override_type_6_1 {
        let _e181 = (*rgb_1);
        param_43 = _e181;
        let _e182 = frag_tex_coord1_1;
        param_44 = _e182;
        let _e183 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e183;
    }
    let _e184 = (*rgb_1);
    return _e184;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e172 = (*rgb_2);
    let _e175 = unnamed.worldLightParams[0u];
    boosted = (_e172 * _e175);
    let _e178 = boosted[0u];
    let _e180 = boosted[1u];
    let _e182 = boosted[2u];
    peak = max(_e178, max(_e180, _e182));
    let _e185 = peak;
    if (_e185 > 1f) {
        let _e187 = peak;
        let _e188 = boosted;
        boosted = (_e188 / vec3(_e187));
    }
    let _e191 = boosted;
    return _e191;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e173 = (*c_3);
    (*c_3) = max(_e173, vec3<f32>(0f, 0f, 0f));
    let _e175 = (*c_3);
    cutoff = (_e175 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e177 = (*c_3);
    lo = (_e177 / vec3(12.92f));
    let _e180 = (*c_3);
    hi = pow(((_e180 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e185 = hi;
    let _e186 = lo;
    let _e187 = cutoff;
    return mix(_e185, _e186, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e187));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e175 = (*role);
    let _e177 = (*role);
    let _e182 = unnamed.packed_indices[(_e175 / 4u)][(_e177 % 4u)];
    let _e185 = (*role);
    let _e187 = (*role);
    let _e192 = unnamed.packed_indices[(_e185 / 4u)][(_e187 % 4u)];
    let _e197 = (*uv);
    let _e198 = textureSample(wired_bindless_images[(_e182 & 4095u)], wired_bindless_samplers[((_e192 >> bitcast<u32>(12i)) & 255u)], _e197);
    c_4 = _e198;
    let _e199 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e199))) == 0i) {
        let _e204 = c_4;
        param_45 = _e204.xyz;
        let _e206 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e206.x;
        c_4[1u] = _e206.y;
        c_4[2u] = _e206.z;
    }
    let _e213 = (*slot);
    if (lightmap_slot == (_e213 + 1i)) {
        let _e216 = c_4;
        param_46 = _e216.xyz;
        let _e218 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e218.x;
        c_4[1u] = _e218.y;
        c_4[2u] = _e218.z;
    }
    let _e225 = c_4;
    return _e225;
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

    let _e237 = (*lower);
    lo_1 = _e237.xyz;
    let _e239 = (*upper);
    hi_1 = _e239.xyz;
    let _e241 = (*ray);
    let _e244 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e241)) / max(abs(_e244), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e248 = lo_1;
    let _e249 = (*eye);
    let _e251 = inv;
    a_1 = ((_e248 - _e249) * _e251);
    let _e253 = hi_1;
    let _e254 = (*eye);
    let _e256 = inv;
    b_1 = ((_e253 - _e254) * _e256);
    let _e258 = a_1;
    let _e259 = b_1;
    nearT = min(_e258, _e259);
    let _e261 = a_1;
    let _e262 = b_1;
    farT = max(_e261, _e262);
    let _e265 = nearT[0u];
    let _e267 = nearT[1u];
    let _e269 = nearT[2u];
    enter = max(0f, max(_e265, max(_e267, _e269)));
    let _e274 = farT[0u];
    let _e276 = farT[1u];
    let _e278 = farT[2u];
    leave = min(1f, min(_e274, min(_e276, _e278)));
    let _e282 = leave;
    let _e283 = enter;
    if (_e282 <= _e283) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e286 = (*lower)[3u];
    let _e288 = scale;
    p_1 = floor((vec4(_e286) / _e288));
    let _e292 = (*upper)[3u];
    let _e294 = scale;
    q_2 = floor((vec4(_e292) / _e294));
    let _e297 = p_1;
    let _e298 = p_1;
    p_1 = ((_e297 - (floor((_e298 / vec4(64f))) * 64f)) / vec4(63f));
    let _e306 = q_2;
    let _e307 = q_2;
    q_2 = ((_e306 - (floor((_e307 / vec4(64f))) * 64f)) / vec4(63f));
    let _e315 = hi_1;
    let _e316 = lo_1;
    extent = ((_e315 - _e316) + vec3<f32>(0f, 0f, 128f));
    let _e319 = lo_1;
    let _e320 = p_1;
    let _e322 = extent;
    lightA = (_e319 + (_e320.xyz * _e322));
    let _e325 = lo_1;
    let _e326 = q_2;
    let _e328 = extent;
    lightB = (_e325 + (_e326.xyz * _e328));
    let _e332 = hi_1[2u];
    let _e334 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e332 - _e334) * 0.4f)));
    let _e339 = (*ray);
    distanceToSurface = max(length(_e339), 0.0001f);
    let _e342 = (*ray);
    let _e343 = distanceToSurface;
    direction = (_e342 / vec3(_e343));
    let _e346 = leave;
    let _e347 = enter;
    strideT = ((_e346 - _e347) * 0.25f);
    let _e350 = distanceToSurface;
    let _e351 = strideT;
    let _e353 = (*extinction);
    stepStops = ((_e350 * _e351) * _e353);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e355 = lo_1;
    let _e356 = (*lamp);
    let _e359 = (*lamp)[3u];
    gridLo = max(_e355, (_e356.xyz - vec3(_e359)));
    let _e363 = hi_1;
    let _e364 = (*lamp);
    let _e367 = (*lamp)[3u];
    gridHi = min(_e363, (_e364.xyz + vec3(_e367)));
    let _e371 = gridHi;
    let _e372 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e371 - _e372), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e376 = i;
        if (_e376 < 4i) {
            let _e378 = (*eye);
            let _e379 = (*ray);
            let _e380 = enter;
            let _e381 = i;
            let _e384 = strideT;
            pos = (_e378 + (_e379 * (_e380 + ((f32(_e381) + 0.5f) * _e384))));
            let _e390 = hi_1[2u];
            let _e392 = pos[2u];
            height = max((_e390 - _e392), 0f);
            let _e395 = pos;
            fold = sin(dot(_e395, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e398 = fold;
            let _e399 = pos;
            let _e401 = fold;
            strata = (_e398 * sin((dot(_e399, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e401)));
            let _e405 = height;
            let _e406 = strata;
            layer = max(0f, (_e405 * (1f + (0.32f * _e406))));
            let _e411 = edge_1;
            let _e412 = layer;
            let _e414 = height;
            let _e420 = strata;
            density = ((smoothstep(0f, _e411, _e412) * (0.78f + (0.42f * min((_e414 / 64f), 1f)))) * (1f + (0.22f * _e420)));
            let _e424 = transmission;
            let _e425 = stepStops;
            let _e427 = density;
            nextT = (_e424 * exp2((-(_e425) * _e427)));
            let _e431 = lightA;
            let _e432 = pos;
            da = (_e431 - _e432);
            let _e434 = lightB;
            let _e435 = pos;
            db = (_e434 - _e435);
            let _e437 = da;
            let _e438 = da;
            fallA = (16384f / (16384f + dot(_e437, _e438)));
            let _e442 = db;
            let _e443 = db;
            fallB = (16384f / (16384f + dot(_e442, _e443)));
            let _e448 = p_1[3u];
            let _e449 = fallA;
            let _e451 = direction;
            let _e452 = da;
            let _e455 = fallA;
            let _e462 = q_2[3u];
            let _e463 = fallB;
            let _e465 = direction;
            let _e466 = db;
            let _e469 = fallB;
            direct = (((_e448 * _e449) * (1f + (((0.65f * dot(_e451, _e452)) * sqrt(_e455)) / 128f))) + ((_e462 * _e463) * (1f + (((0.65f * dot(_e465, _e466)) * sqrt(_e469)) / 128f))));
            let _e477 = p_1[3u];
            let _e479 = q_2[3u];
            let _e483 = direct;
            source = ((1f - (0.12f * max(_e477, _e479))) + (1.1f * _e483));
            let _e486 = transmission;
            let _e487 = nextT;
            let _e489 = source;
            let _e491 = scatter;
            scatter = (_e491 + ((_e486 - _e487) * _e489));
            let _e493 = (*lamp);
            let _e495 = pos;
            toLamp = (_e493.xyz - _e495);
            let _e497 = toLamp;
            let _e498 = toLamp;
            d2_ = dot(_e497, _e498);
            let _e501 = (*lamp)[3u];
            let _e502 = (_e501 > 0f);
            phi_1162_ = _e502;
            if _e502 {
                let _e503 = d2_;
                let _e505 = (*lamp)[3u];
                let _e507 = (*lamp)[3u];
                phi_1162_ = (_e503 < (_e505 * _e507));
            }
            let _e511 = phi_1162_;
            if _e511 {
                let _e512 = pos;
                let _e513 = gridLo;
                let _e515 = gridScale;
                uv_1 = clamp((((_e512 - _e513) * _e515) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e519 = uv_1;
                cell = min(floor(_e519), vec3<f32>(6f, 6f, 1f));
                let _e522 = uv_1;
                let _e523 = cell;
                w = (_e522 - _e523);
                let _e526 = cell[0u];
                x_1 = i32(_e526);
                let _e528 = x_1;
                if (_e528 < 4i) {
                    let _e530 = x_1;
                    let _e533 = (*maskA)[(_e530 & 3i)];
                    local = _e533;
                } else {
                    let _e534 = x_1;
                    let _e537 = (*maskB)[(_e534 & 3i)];
                    local = _e537;
                }
                let _e538 = local;
                a0_ = _e538;
                let _e539 = x_1;
                if (_e539 < 3i) {
                    let _e541 = x_1;
                    let _e545 = (*maskA)[((_e541 + 1i) & 3i)];
                    local_1 = _e545;
                } else {
                    let _e546 = x_1;
                    let _e550 = (*maskB)[((_e546 + 1i) & 3i)];
                    local_1 = _e550;
                }
                let _e551 = local_1;
                a1_ = _e551;
                let _e552 = a0_;
                let _e553 = a1_;
                let _e554 = a0_;
                let _e555 = a1_;
                let _e558 = cell[1u];
                let _e561 = cell[2u];
                packedBits = ((vec4<f32>(_e552, _e553, _e554, _e555) * exp2((-(_e558) - (8f * _e561)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e567 = packedBits;
                bits = floor(_e567);
                let _e569 = bits;
                shifted = floor((_e569 * 0.5f));
                let _e572 = bits;
                let _e573 = shifted;
                let _e576 = shifted;
                let _e577 = shifted;
                let _e583 = w[1u];
                vis = mix((_e572 - (_e573 * 2f)), (_e576 - (floor((_e577 * 0.5f)) * 2f)), vec4(_e583));
                let _e586 = vis;
                let _e588 = vis;
                let _e591 = w[0u];
                slices = mix(_e586.xz, _e588.yw, vec2(_e591));
                let _e595 = slices[0u];
                let _e597 = slices[1u];
                let _e599 = w[2u];
                visibility = mix(_e595, _e597, _e599);
                let _e601 = d2_;
                let _e603 = (*lamp)[3u];
                let _e605 = (*lamp)[3u];
                radial = (1f - (_e601 / (_e603 * _e605)));
                let _e609 = direction;
                let _e610 = toLamp;
                let _e612 = d2_;
                mu = (dot(_e609, _e610) / sqrt((_e612 + 64f)));
                let _e616 = mu;
                denom = (1.2025f - (0.9f * _e616));
                let _e619 = denom;
                let _e620 = denom;
                phase = (0.7975f / (_e619 * sqrt(_e620)));
                let _e624 = transmission;
                let _e625 = nextT;
                let _e627 = visibility;
                let _e629 = radial;
                let _e631 = radial;
                let _e633 = phase;
                let _e635 = shaft;
                shaft = (_e635 + (((((_e624 - _e625) * _e627) * _e629) * _e631) * _e633));
            }
            let _e637 = nextT;
            transmission = _e637;
            continue;
        } else {
            break;
        }
        continuing {
            let _e638 = i;
            i = (_e638 + 1i);
        }
    }
    let _e640 = transmission;
    let _e641 = scatter;
    let _e642 = shaft;
    return vec3<f32>(_e640, _e641, _e642);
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
    var frag_color0_: vec4<f32>;
    var param_55: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_56: u32;
    var param_57: vec2<f32>;
    var param_58: i32;
    var sampledColor1_: vec4<f32>;
    var param_59: u32;
    var param_60: vec2<f32>;
    var param_61: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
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
    var phi_1623_: bool;
    var phi_1697_: bool;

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
    let _e283 = frag_color0In_1;
    param_55 = _e283.xyz;
    let _e285 = sRGBToLinear_u0028_vf3_u003b((&param_55));
    let _e287 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e285.x, _e285.y, _e285.z, _e287);
    param_56 = 0u;
    let _e292 = frag_tex_coord0_1;
    param_57 = _e292;
    param_58 = 0i;
    let _e293 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor0_ = _e293;
    param_59 = 1u;
    let _e294 = frag_tex_coord1_1;
    param_60 = _e294;
    param_61 = 1i;
    let _e295 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_59), (&param_60), (&param_61));
    sampledColor1_ = _e295;
    let _e296 = sampledColor0_;
    let _e297 = frag_color0_;
    color0_ = (_e296 * _e297);
    if override_type_6_2 {
        let _e299 = sampledColor1_;
        color1_ = _e299;
        let _e300 = color0_;
        let _e302 = color1_;
        let _e304 = (_e300.xyz + _e302.xyz);
        let _e306 = color0_[3u];
        let _e308 = color1_[3u];
        base = vec4<f32>(_e304.x, _e304.y, _e304.z, (_e306 * _e308));
    } else {
        if override_type_6_3 {
            let _e314 = sampledColor1_;
            let _e315 = frag_color0_;
            color1_1 = (_e314 * _e315);
            let _e317 = color0_;
            let _e319 = color1_1;
            let _e321 = (_e317.xyz + _e319.xyz);
            let _e323 = color0_[3u];
            let _e325 = color1_1[3u];
            base = vec4<f32>(_e321.x, _e321.y, _e321.z, (_e323 * _e325));
        } else {
            let _e331 = sampledColor1_;
            color1_2 = _e331;
            let _e332 = color0_;
            let _e334 = color1_2;
            let _e336 = (_e332.xyz * _e334.xyz);
            base[0u] = _e336.x;
            base[1u] = _e336.y;
            base[2u] = _e336.z;
            let _e344 = color0_[3u];
            let _e346 = color1_2[3u];
            base[3u] = (_e344 * _e346);
        }
    }
    let _e349 = base;
    param_62 = _e349.xyz;
    let _e351 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_62));
    base[0u] = _e351.x;
    base[1u] = _e351.y;
    base[2u] = _e351.z;
    phi_1623_ = override_type_6_4;
    if override_type_6_4 {
        let _e359 = unnamed.worldLightParams;
        phi_1623_ = any((_e359.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e364 = phi_1623_;
    if _e364 {
        let _e367 = unnamed.worldLightParams[1u];
        wetness = clamp(_e367, 0f, 1f);
        let _e371 = unnamed.worldLightParams[2u];
        frost = clamp(_e371, 0f, 1f);
        let _e373 = base;
        luminance = dot(_e373.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e376 = wetness;
        let _e378 = base;
        let _e380 = (_e378.xyz * mix(1f, 0.82f, _e376));
        base[0u] = _e380.x;
        base[1u] = _e380.y;
        base[2u] = _e380.z;
        let _e387 = base;
        let _e389 = luminance;
        let _e391 = luminance;
        let _e393 = luminance;
        let _e395 = frost;
        let _e398 = mix(_e387.xyz, vec3<f32>((_e389 * 0.88f), (_e391 * 0.94f), _e393), vec3((_e395 * 0.55f)));
        base[0u] = _e398.x;
        base[1u] = _e398.y;
        base[2u] = _e398.z;
    }
    let _e407 = unnamed.materialFactors[0u];
    if (_e407 >= 0f) {
        let _e410 = unnamed.materialBaseColor;
        let _e411 = base;
        base = (_e411 * _e410);
    }
    let _e416 = unnamed.packed_indices[2i][3u];
    let _e418 = ((_e416 != 0u) && override_type_6_5);
    phi_1697_ = _e418;
    if _e418 {
        let _e419 = textureDimensions(gtaoMap, 0i);
        phi_1697_ = (vec2<i32>(_e419).x > 8i);
    }
    let _e424 = phi_1697_;
    if _e424 {
        let _e425 = sampledColor0_;
        tint_1 = _e425.xyz;
        if override_type_6_6 {
            let _e427 = sampledColor1_;
            tint_1 = _e427.xyz;
        }
        let _e429 = sampledColor0_;
        baked_1 = _e429.xyz;
        if override_type_6_7 {
            let _e431 = sampledColor1_;
            baked_1 = _e431.xyz;
        }
        let _e433 = gl_FragCoord_1;
        let _e436 = textureLoad(gtaoMap, vec2<i32>(_e433.xy), 0i);
        let _e437 = tint_1;
        param_63 = _e437;
        let _e438 = baked_1;
        param_64 = _e438;
        param_65 = _e436.xy;
        let _e441 = gl_FragCoord_1[3u];
        param_66 = _e441;
        let _e442 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_63), (&param_64), (&param_65), (&param_66));
        let _e443 = base;
        let _e445 = (_e443.xyz * _e442);
        base[0u] = _e445.x;
        base[1u] = _e445.y;
        base[2u] = _e445.z;
    }
    let _e452 = color0_;
    let _e455 = unnamed.emissionRadiance;
    let _e458 = base;
    let _e460 = (_e458.xyz + (_e452.xyz * _e455.xyz));
    base[0u] = _e460.x;
    base[1u] = _e460.y;
    base[2u] = _e460.z;
    let _e467 = wired_advanced_fog_enabled_u0028_();
    if _e467 {
        let _e468 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e468;
        if override_type_6_8 {
            let _e469 = fogAmount;
            let _e471 = base;
            let _e473 = (_e471.xyz * (1f - _e469));
            base[0u] = _e473.x;
            base[1u] = _e473.y;
            base[2u] = _e473.z;
        } else {
            if override_type_6_9 {
                let _e480 = fogAmount;
                let _e482 = base;
                base = (_e482 * (1f - _e480));
            } else {
                if override_type_6_10 {
                    let _e484 = fogAmount;
                    let _e487 = base[3u];
                    base[3u] = (_e487 * (1f - _e484));
                } else {
                    let _e490 = base;
                    let _e493 = unnamed.advancedFogColorDensity;
                    let _e495 = fogAmount;
                    let _e497 = mix(_e490.xyz, _e493.xyz, vec3(_e495));
                    base[0u] = _e497.x;
                    base[1u] = _e497.y;
                    base[2u] = _e497.z;
                }
            }
        }
    } else {
        if override_type_6_11 {
            let _e504 = base;
            let _e507 = fog[3u];
            let _e509 = (_e504.xyz * (1f - _e507));
            base[0u] = _e509.x;
            base[1u] = _e509.y;
            base[2u] = _e509.z;
        } else {
            if override_type_6_12 {
                let _e516 = base;
                let _e518 = fog[3u];
                base = (_e516 * (1f - _e518));
            } else {
                if override_type_6_13 {
                    let _e522 = base[3u];
                    let _e524 = fog[3u];
                    base[3u] = (_e522 * (1f - _e524));
                } else {
                    let _e528 = base;
                    let _e529 = fog;
                    let _e531 = fog[3u];
                    base = mix(_e528, _e529, vec4(_e531));
                }
            }
        }
    }
    if override_type_6_14 {
        let _e535 = base[3u];
        if (_e535 == 0f) {
            discard;
        }
    } else {
        if override_type_6_15 {
            let _e537 = base;
            let _e539 = base;
            if (dot(_e537.xyz, _e539.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e543 = base;
    out_color = _e543;
    param_67 = 1f;
    let _e544 = base;
    param_68 = _e544;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_67), (&param_68));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e21 = out_temporal_velocity;
    let _e22 = out_temporal_validity;
    let _e23 = out_color;
    return FragmentOutput(_e21, _e22, _e23);
}
