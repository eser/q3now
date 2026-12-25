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
    let _e171 = (*sceneColor)[0u];
    let _e173 = (*sceneColor)[1u];
    let _e175 = (*sceneColor)[2u];
    let _e180 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e171, max(_e173, _e175)), 0f, 1f), 0f, 0f, clamp(_e180, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e171 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e171 + 0.5f));
    let _e176 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e178 = fogType;
    let _e181 = fogType;
    return (((_e176 > 0.5f) && (_e178 >= 1i)) && (_e181 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e171 = wired_advanced_fog_enabled_u0028_();
    if !(_e171) {
        return 0f;
    }
    let _e174 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e174, 0.000001f));
    let _e179 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e179 + 0.5f));
    let _e182 = fogType_1;
    if (_e182 == 1i) {
        let _e186 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e186 <= 0f) {
            return 0f;
        }
        let _e188 = viewDepth;
        let _e191 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e188 / _e191), 0f, 1f);
    }
    let _e196 = unnamed.advancedFogColorDensity[3u];
    let _e198 = viewDepth;
    opticalDepth = (max(_e196, 0f) * _e198);
    let _e200 = fogType_1;
    if (_e200 == 2i) {
        let _e202 = opticalDepth;
        return clamp((1f - exp(-(_e202))), 0f, 1f);
    }
    let _e207 = opticalDepth;
    let _e208 = opticalDepth;
    return clamp((1f - exp(-((_e207 * _e208)))), 0f, 1f);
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

    let _e181 = (*hist)[1u];
    let _e182 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e181 * _e182) - 1f))));
    let _e189 = (*hist)[0u];
    raw = clamp(_e189, 0f, 1f);
    let _e191 = raw;
    let _e192 = raw;
    let _e196 = confidence;
    v = mix(1f, (_e191 * (0.35f + (0.65f * _e192))), _e196);
    let _e198 = (*tint);
    c = clamp(_e198, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e200 = c;
    let _e203 = v;
    let _e205 = c;
    let _e209 = v;
    let _e211 = c;
    let _e215 = v;
    bounce = (((((((((_e200 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e203) - (_e205 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e209) + (_e211 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e215);
    let _e217 = (*baked);
    light = dot(_e217, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e219 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e219)));
    let _e223 = weight;
    let _e225 = v;
    let _e227 = v;
    gain = (1f - (((0.72f * _e223) * _e225) * (1f - _e227)));
    let _e231 = gain;
    let _e232 = bounce;
    let _e233 = v;
    let _e236 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e232, vec3(_e233), vec3<f32>(1f, 1f, 1f)), vec3(_e236)) * _e231);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e171 = (*shell);
    filtered = (1f + ((_e171 - 1f) * 0.35f));
    let _e175 = (*opaque);
    let _e176 = filtered;
    let _e178 = (*opaque);
    let _e179 = filtered;
    return select(_e179, _e178, (_e175 < _e176));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_390_: bool;

    let _e174 = (*receiver);
    let _e175 = (*bias);
    z = (_e174 - _e175);
    let _e177 = (*modelDepth);
    let _e178 = z;
    let _e179 = (_e177 >= _e178);
    phi_390_ = _e179;
    if !(_e179) {
        let _e181 = (*worldDepth);
        let _e182 = (*modelDepth);
        let _e184 = (*worldDepth);
        let _e185 = z;
        phi_390_ = ((_e181 > _e182) && (_e184 < _e185));
    }
    let _e189 = phi_390_;
    if _e189 {
        return 1f;
    }
    let _e190 = (*receiver);
    let _e191 = (*modelDepth);
    gap = ((_e190 - _e191) * 8192f);
    let _e194 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e194)));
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

    let _e204 = (*receiver_1);
    let _e205 = (*bias_1);
    z_1 = (_e204 - _e205);
    let _e207 = (*d00_);
    let _e208 = (*d10_);
    let _e210 = (*d01_);
    let _e211 = (*d11_);
    let _e214 = z_1;
    if (min(min(_e207, _e208), min(_e210, _e211)) >= _e214) {
        return 1f;
    }
    let _e216 = (*worldDepth_1);
    param = _e216;
    let _e217 = (*d00_);
    param_1 = _e217;
    let _e218 = (*receiver_1);
    param_2 = _e218;
    let _e219 = (*bias_1);
    param_3 = _e219;
    let _e220 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e220;
    let _e221 = (*worldDepth_1);
    param_4 = _e221;
    let _e222 = (*d10_);
    param_5 = _e222;
    let _e223 = (*receiver_1);
    param_6 = _e223;
    let _e224 = (*bias_1);
    param_7 = _e224;
    let _e225 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e225;
    let _e226 = (*worldDepth_1);
    param_8 = _e226;
    let _e227 = (*d01_);
    param_9 = _e227;
    let _e228 = (*receiver_1);
    param_10 = _e228;
    let _e229 = (*bias_1);
    param_11 = _e229;
    let _e230 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e230;
    let _e231 = (*worldDepth_1);
    param_12 = _e231;
    let _e232 = (*d11_);
    param_13 = _e232;
    let _e233 = (*receiver_1);
    param_14 = _e233;
    let _e234 = (*bias_1);
    param_15 = _e234;
    let _e235 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e235;
    let _e236 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e236);
    let _e238 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e238);
    let _e240 = a;
    let _e241 = b;
    let _e242 = a;
    let _e244 = (*x);
    row0_ = (_e240 + ((_e241 - _e242) * _e244));
    let _e247 = c_1;
    let _e248 = d;
    let _e249 = c_1;
    let _e251 = (*x);
    row1_ = (_e247 + ((_e248 - _e249) * _e251));
    let _e254 = row0_;
    let _e255 = row1_;
    let _e256 = row0_;
    let _e258 = (*y);
    mean = (_e254 + ((_e255 - _e256) * _e258));
    let _e261 = a;
    let _e262 = a;
    let _e264 = b;
    let _e265 = b;
    let _e267 = a;
    let _e268 = a;
    let _e271 = (*x);
    sq0_ = ((_e261 * _e262) + (((_e264 * _e265) - (_e267 * _e268)) * _e271));
    let _e274 = c_1;
    let _e275 = c_1;
    let _e277 = d;
    let _e278 = d;
    let _e280 = c_1;
    let _e281 = c_1;
    let _e284 = (*x);
    sq1_ = ((_e274 * _e275) + (((_e277 * _e278) - (_e280 * _e281)) * _e284));
    let _e287 = sq0_;
    let _e288 = sq1_;
    let _e289 = sq0_;
    let _e291 = (*y);
    let _e294 = mean;
    let _e295 = mean;
    variance = ((_e287 + ((_e288 - _e289) * _e291)) - (_e294 * _e295));
    let _e298 = mean;
    let _e299 = variance;
    return (_e298 - (1.75f * _e299));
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

    let _e182 = (*q);
    let _e188 = textureLoad(shadowMap, vec2<i32>(_e182.x, _e182.y), i32(_e182.z), 0i);
    let _e189 = (*q);
    let _e190 = (_e189 + vec3<i32>(1i, 0i, 0i));
    let _e196 = textureLoad(shadowMap, vec2<i32>(_e190.x, _e190.y), i32(_e190.z), 0i);
    let _e197 = (*q);
    let _e198 = (_e197 + vec3<i32>(0i, 1i, 0i));
    let _e204 = textureLoad(shadowMap, vec2<i32>(_e198.x, _e198.y), i32(_e198.z), 0i);
    let _e205 = (*q);
    let _e206 = (_e205 + vec3<i32>(1i, 1i, 0i));
    let _e212 = textureLoad(shadowMap, vec2<i32>(_e206.x, _e206.y), i32(_e206.z), 0i);
    let _e213 = (*world);
    param_16 = _e213;
    param_17 = _e188.x;
    param_18 = _e196.x;
    param_19 = _e204.x;
    param_20 = _e212.x;
    let _e219 = (*f)[0u];
    param_21 = _e219;
    let _e221 = (*f)[1u];
    param_22 = _e221;
    let _e222 = (*z_2);
    param_23 = _e222;
    let _e223 = (*bias_2);
    param_24 = _e223;
    let _e224 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e224;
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
        let _e193 = c_2;
        if (_e193 < 3i) {
            let _e195 = c_2;
            let _e198 = unnamed.cascadeMVP[_e195];
            let _e199 = (*worldPos);
            p = (_e198 * vec4<f32>(_e199.x, _e199.y, _e199.z, 1f)).xyz;
            let _e207 = p[0u];
            let _e210 = p[1u];
            let _e213 = (max(abs(_e207), abs(_e210)) >= 0.99f);
            phi_642_ = _e213;
            if !(_e213) {
                let _e216 = p[2u];
                phi_642_ = (_e216 <= 0f);
            }
            let _e219 = phi_642_;
            phi_649_ = _e219;
            if !(_e219) {
                let _e222 = p[2u];
                phi_649_ = (_e222 >= 1f);
            }
            let _e225 = phi_649_;
            if _e225 {
                continue;
            }
            let _e226 = c_2;
            (*outCascade) = _e226;
            let _e227 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e227).y;
            let _e230 = p;
            let _e234 = edge;
            texel = ((_e230.xy + vec2(1f)) * (0.5f * f32(_e234)));
            let _e238 = texel;
            let _e239 = vec2<i32>(_e238);
            let _e240 = c_2;
            let _e243 = vec3<i32>(_e239.x, _e239.y, _e240);
            let _e249 = textureLoad(shadowMap, vec2<i32>(_e243.x, _e243.y), i32(_e243.z), 0i);
            world_1 = _e249.x;
            let _e251 = texel;
            let _e254 = vec2<i32>((_e251 - vec2(0.5f)));
            let _e255 = c_2;
            let _e259 = edge;
            q_1 = (vec3<i32>(_e254.x, _e254.y, _e255) + vec3<i32>(_e259, 0i, 0i));
            let _e262 = texel;
            f_1 = fract((_e262 - vec2(0.5f)));
            let _e266 = c_2;
            let _e267 = c_2;
            bias_3 = ((1.5f + (f32((_e266 * _e267)) * 2f)) / 8192f);
            let _e273 = q_1;
            param_25 = _e273;
            let _e274 = f_1;
            param_26 = _e274;
            let _e275 = world_1;
            param_27 = _e275;
            let _e277 = p[2u];
            param_28 = _e277;
            let _e278 = bias_3;
            param_29 = _e278;
            let _e279 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e279;
            let _e282 = unnamed.cascadeSplits[3u];
            if (_e282 <= 0f) {
                let _e284 = opaque_1;
                return _e284;
            }
            let _e285 = q_1;
            let _e286 = edge;
            param_30 = (_e285 + vec3<i32>(_e286, 0i, 0i));
            let _e289 = f_1;
            param_31 = _e289;
            let _e290 = world_1;
            param_32 = _e290;
            let _e292 = p[2u];
            param_33 = _e292;
            let _e293 = bias_3;
            param_34 = _e293;
            let _e294 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e294;
            let _e295 = opaque_1;
            param_35 = _e295;
            let _e296 = shell_1;
            param_36 = _e296;
            let _e297 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e297;
        } else {
            break;
        }
        continuing {
            let _e298 = c_2;
            c_2 = (_e298 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e174 = (*rgb);
    let _e175 = shadowData_1;
    param_37 = _e175.xyz;
    let _e178 = shadowData_1[3u];
    param_38 = _e178;
    let _e179 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e180 = param_39;
    ignoredCascade = _e180;
    return (_e174 * _e179);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e169 = (*staticLighting);
    return (_e169 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e174 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e174) {
        let _e176 = (*rgb_1);
        return _e176;
    }
    if override_type_6_ {
        let _e177 = (*rgb_1);
        param_41 = _e177;
        let _e178 = frag_tex_coord0_1;
        param_42 = _e178;
        let _e179 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e179;
    }
    if override_type_6_1 {
        let _e180 = (*rgb_1);
        param_43 = _e180;
        let _e181 = frag_tex_coord1_1;
        param_44 = _e181;
        let _e182 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e182;
    }
    let _e183 = (*rgb_1);
    return _e183;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e171 = (*rgb_2);
    let _e174 = unnamed.worldLightParams[0u];
    boosted = (_e171 * _e174);
    let _e177 = boosted[0u];
    let _e179 = boosted[1u];
    let _e181 = boosted[2u];
    peak = max(_e177, max(_e179, _e181));
    let _e184 = peak;
    if (_e184 > 1f) {
        let _e186 = peak;
        let _e187 = boosted;
        boosted = (_e187 / vec3(_e186));
    }
    let _e190 = boosted;
    return _e190;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e172 = (*c_3);
    (*c_3) = max(_e172, vec3<f32>(0f, 0f, 0f));
    let _e174 = (*c_3);
    cutoff = (_e174 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e176 = (*c_3);
    lo = (_e176 / vec3(12.92f));
    let _e179 = (*c_3);
    hi = pow(((_e179 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e184 = hi;
    let _e185 = lo;
    let _e186 = cutoff;
    return mix(_e184, _e185, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e186));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e174 = (*role);
    let _e176 = (*role);
    let _e181 = unnamed.packed_indices[(_e174 / 4u)][(_e176 % 4u)];
    let _e184 = (*role);
    let _e186 = (*role);
    let _e191 = unnamed.packed_indices[(_e184 / 4u)][(_e186 % 4u)];
    let _e196 = (*uv);
    let _e197 = textureSample(wired_bindless_images[(_e181 & 4095u)], wired_bindless_samplers[((_e191 >> bitcast<u32>(12i)) & 255u)], _e196);
    c_4 = _e197;
    let _e198 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e198))) == 0i) {
        let _e203 = c_4;
        param_45 = _e203.xyz;
        let _e205 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e205.x;
        c_4[1u] = _e205.y;
        c_4[2u] = _e205.z;
    }
    let _e212 = (*slot);
    if (lightmap_slot == (_e212 + 1i)) {
        let _e215 = c_4;
        param_46 = _e215.xyz;
        let _e217 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e217.x;
        c_4[1u] = _e217.y;
        c_4[2u] = _e217.z;
    }
    let _e224 = c_4;
    return _e224;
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

    let _e236 = (*lower);
    lo_1 = _e236.xyz;
    let _e238 = (*upper);
    hi_1 = _e238.xyz;
    let _e240 = (*ray);
    let _e243 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e240)) / max(abs(_e243), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e247 = lo_1;
    let _e248 = (*eye);
    let _e250 = inv;
    a_1 = ((_e247 - _e248) * _e250);
    let _e252 = hi_1;
    let _e253 = (*eye);
    let _e255 = inv;
    b_1 = ((_e252 - _e253) * _e255);
    let _e257 = a_1;
    let _e258 = b_1;
    nearT = min(_e257, _e258);
    let _e260 = a_1;
    let _e261 = b_1;
    farT = max(_e260, _e261);
    let _e264 = nearT[0u];
    let _e266 = nearT[1u];
    let _e268 = nearT[2u];
    enter = max(0f, max(_e264, max(_e266, _e268)));
    let _e273 = farT[0u];
    let _e275 = farT[1u];
    let _e277 = farT[2u];
    leave = min(1f, min(_e273, min(_e275, _e277)));
    let _e281 = leave;
    let _e282 = enter;
    if (_e281 <= _e282) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e285 = (*lower)[3u];
    let _e287 = scale;
    p_1 = floor((vec4(_e285) / _e287));
    let _e291 = (*upper)[3u];
    let _e293 = scale;
    q_2 = floor((vec4(_e291) / _e293));
    let _e296 = p_1;
    let _e297 = p_1;
    p_1 = ((_e296 - (floor((_e297 / vec4(64f))) * 64f)) / vec4(63f));
    let _e305 = q_2;
    let _e306 = q_2;
    q_2 = ((_e305 - (floor((_e306 / vec4(64f))) * 64f)) / vec4(63f));
    let _e314 = hi_1;
    let _e315 = lo_1;
    extent = ((_e314 - _e315) + vec3<f32>(0f, 0f, 128f));
    let _e318 = lo_1;
    let _e319 = p_1;
    let _e321 = extent;
    lightA = (_e318 + (_e319.xyz * _e321));
    let _e324 = lo_1;
    let _e325 = q_2;
    let _e327 = extent;
    lightB = (_e324 + (_e325.xyz * _e327));
    let _e331 = hi_1[2u];
    let _e333 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e331 - _e333) * 0.4f)));
    let _e338 = (*ray);
    distanceToSurface = max(length(_e338), 0.0001f);
    let _e341 = (*ray);
    let _e342 = distanceToSurface;
    direction = (_e341 / vec3(_e342));
    let _e345 = leave;
    let _e346 = enter;
    strideT = ((_e345 - _e346) * 0.25f);
    let _e349 = distanceToSurface;
    let _e350 = strideT;
    let _e352 = (*extinction);
    stepStops = ((_e349 * _e350) * _e352);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e354 = lo_1;
    let _e355 = (*lamp);
    let _e358 = (*lamp)[3u];
    gridLo = max(_e354, (_e355.xyz - vec3(_e358)));
    let _e362 = hi_1;
    let _e363 = (*lamp);
    let _e366 = (*lamp)[3u];
    gridHi = min(_e362, (_e363.xyz + vec3(_e366)));
    let _e370 = gridHi;
    let _e371 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e370 - _e371), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e375 = i;
        if (_e375 < 4i) {
            let _e377 = (*eye);
            let _e378 = (*ray);
            let _e379 = enter;
            let _e380 = i;
            let _e383 = strideT;
            pos = (_e377 + (_e378 * (_e379 + ((f32(_e380) + 0.5f) * _e383))));
            let _e389 = hi_1[2u];
            let _e391 = pos[2u];
            height = max((_e389 - _e391), 0f);
            let _e394 = pos;
            fold = sin(dot(_e394, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e397 = fold;
            let _e398 = pos;
            let _e400 = fold;
            strata = (_e397 * sin((dot(_e398, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e400)));
            let _e404 = height;
            let _e405 = strata;
            layer = max(0f, (_e404 * (1f + (0.32f * _e405))));
            let _e410 = edge_1;
            let _e411 = layer;
            let _e413 = height;
            let _e419 = strata;
            density = ((smoothstep(0f, _e410, _e411) * (0.78f + (0.42f * min((_e413 / 64f), 1f)))) * (1f + (0.22f * _e419)));
            let _e423 = transmission;
            let _e424 = stepStops;
            let _e426 = density;
            nextT = (_e423 * exp2((-(_e424) * _e426)));
            let _e430 = lightA;
            let _e431 = pos;
            da = (_e430 - _e431);
            let _e433 = lightB;
            let _e434 = pos;
            db = (_e433 - _e434);
            let _e436 = da;
            let _e437 = da;
            fallA = (16384f / (16384f + dot(_e436, _e437)));
            let _e441 = db;
            let _e442 = db;
            fallB = (16384f / (16384f + dot(_e441, _e442)));
            let _e447 = p_1[3u];
            let _e448 = fallA;
            let _e450 = direction;
            let _e451 = da;
            let _e454 = fallA;
            let _e461 = q_2[3u];
            let _e462 = fallB;
            let _e464 = direction;
            let _e465 = db;
            let _e468 = fallB;
            direct = (((_e447 * _e448) * (1f + (((0.65f * dot(_e450, _e451)) * sqrt(_e454)) / 128f))) + ((_e461 * _e462) * (1f + (((0.65f * dot(_e464, _e465)) * sqrt(_e468)) / 128f))));
            let _e476 = p_1[3u];
            let _e478 = q_2[3u];
            let _e482 = direct;
            source = ((1f - (0.12f * max(_e476, _e478))) + (1.1f * _e482));
            let _e485 = transmission;
            let _e486 = nextT;
            let _e488 = source;
            let _e490 = scatter;
            scatter = (_e490 + ((_e485 - _e486) * _e488));
            let _e492 = (*lamp);
            let _e494 = pos;
            toLamp = (_e492.xyz - _e494);
            let _e496 = toLamp;
            let _e497 = toLamp;
            d2_ = dot(_e496, _e497);
            let _e500 = (*lamp)[3u];
            let _e501 = (_e500 > 0f);
            phi_1162_ = _e501;
            if _e501 {
                let _e502 = d2_;
                let _e504 = (*lamp)[3u];
                let _e506 = (*lamp)[3u];
                phi_1162_ = (_e502 < (_e504 * _e506));
            }
            let _e510 = phi_1162_;
            if _e510 {
                let _e511 = pos;
                let _e512 = gridLo;
                let _e514 = gridScale;
                uv_1 = clamp((((_e511 - _e512) * _e514) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e518 = uv_1;
                cell = min(floor(_e518), vec3<f32>(6f, 6f, 1f));
                let _e521 = uv_1;
                let _e522 = cell;
                w = (_e521 - _e522);
                let _e525 = cell[0u];
                x_1 = i32(_e525);
                let _e527 = x_1;
                if (_e527 < 4i) {
                    let _e529 = x_1;
                    let _e532 = (*maskA)[(_e529 & 3i)];
                    local = _e532;
                } else {
                    let _e533 = x_1;
                    let _e536 = (*maskB)[(_e533 & 3i)];
                    local = _e536;
                }
                let _e537 = local;
                a0_ = _e537;
                let _e538 = x_1;
                if (_e538 < 3i) {
                    let _e540 = x_1;
                    let _e544 = (*maskA)[((_e540 + 1i) & 3i)];
                    local_1 = _e544;
                } else {
                    let _e545 = x_1;
                    let _e549 = (*maskB)[((_e545 + 1i) & 3i)];
                    local_1 = _e549;
                }
                let _e550 = local_1;
                a1_ = _e550;
                let _e551 = a0_;
                let _e552 = a1_;
                let _e553 = a0_;
                let _e554 = a1_;
                let _e557 = cell[1u];
                let _e560 = cell[2u];
                packedBits = ((vec4<f32>(_e551, _e552, _e553, _e554) * exp2((-(_e557) - (8f * _e560)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e566 = packedBits;
                bits = floor(_e566);
                let _e568 = bits;
                shifted = floor((_e568 * 0.5f));
                let _e571 = bits;
                let _e572 = shifted;
                let _e575 = shifted;
                let _e576 = shifted;
                let _e582 = w[1u];
                vis = mix((_e571 - (_e572 * 2f)), (_e575 - (floor((_e576 * 0.5f)) * 2f)), vec4(_e582));
                let _e585 = vis;
                let _e587 = vis;
                let _e590 = w[0u];
                slices = mix(_e585.xz, _e587.yw, vec2(_e590));
                let _e594 = slices[0u];
                let _e596 = slices[1u];
                let _e598 = w[2u];
                visibility = mix(_e594, _e596, _e598);
                let _e600 = d2_;
                let _e602 = (*lamp)[3u];
                let _e604 = (*lamp)[3u];
                radial = (1f - (_e600 / (_e602 * _e604)));
                let _e608 = direction;
                let _e609 = toLamp;
                let _e611 = d2_;
                mu = (dot(_e608, _e609) / sqrt((_e611 + 64f)));
                let _e615 = mu;
                denom = (1.2025f - (0.9f * _e615));
                let _e618 = denom;
                let _e619 = denom;
                phase = (0.7975f / (_e618 * sqrt(_e619)));
                let _e623 = transmission;
                let _e624 = nextT;
                let _e626 = visibility;
                let _e628 = radial;
                let _e630 = radial;
                let _e632 = phase;
                let _e634 = shaft;
                shaft = (_e634 + (((((_e623 - _e624) * _e626) * _e628) * _e630) * _e632));
            }
            let _e636 = nextT;
            transmission = _e636;
            continue;
        } else {
            break;
        }
        continuing {
            let _e637 = i;
            i = (_e637 + 1i);
        }
    }
    let _e639 = transmission;
    let _e640 = scatter;
    let _e641 = shaft;
    return vec3<f32>(_e639, _e640, _e641);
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
    var phi_1607_: bool;
    var phi_1681_: bool;

    let _e207 = unnamed.fogEyeT[3u];
    if (_e207 > 0f) {
        let _e209 = fog_tex_coord_1;
        let _e211 = unnamed.fogEyeT;
        let _e215 = unnamed.fogEyeT;
        param_47 = _e215.xyz;
        param_48 = (_e209 - _e211.xyz);
        let _e218 = unnamed.fogDistanceVector;
        param_49 = _e218;
        let _e220 = unnamed.fogDepthVector;
        param_50 = _e220;
        let _e223 = unnamed.fogEyeT[3u];
        param_51 = _e223;
        let _e225 = unnamed.fogLamp;
        param_52 = _e225;
        let _e227 = unnamed.fogMaskA;
        param_53 = _e227;
        let _e229 = unnamed.fogMaskB;
        param_54 = _e229;
        let _e230 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_47), (&param_48), (&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54));
        transfer = _e230;
        let _e232 = transfer[0u];
        opacity = (1f - _e232);
        let _e235 = unnamed.fogColor;
        let _e238 = transfer[1u];
        let _e241 = unnamed.fogRgb;
        let _e244 = transfer[2u];
        let _e247 = opacity;
        let _e250 = (((_e235.xyz * _e238) + (_e241.xyz * _e244)) / vec3(max(_e247, 0.000001f)));
        let _e251 = opacity;
        let _e254 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e250.x, _e250.y, _e250.z, (_e251 * _e254));
    } else {
        let _e263 = unnamed.packed_indices[0i][3u];
        let _e269 = unnamed.packed_indices[0i][3u];
        let _e274 = fog_tex_coord_1;
        let _e276 = textureSample(wired_bindless_images[(_e263 & 4095u)], wired_bindless_samplers[((_e269 >> bitcast<u32>(12i)) & 255u)], _e274.xy);
        let _e278 = unnamed.fogColor;
        fog = (_e276 * _e278);
    }
    param_55 = 0u;
    let _e280 = frag_tex_coord0_1;
    param_56 = _e280;
    param_57 = 0i;
    let _e281 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor0_ = _e281;
    param_58 = 1u;
    let _e282 = frag_tex_coord1_1;
    param_59 = _e282;
    param_60 = 1i;
    let _e283 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor1_ = _e283;
    let _e284 = sampledColor0_;
    color0_ = _e284;
    if override_type_6_2 {
        let _e285 = sampledColor1_;
        color1_ = _e285;
        let _e286 = color0_;
        let _e288 = color1_;
        let _e290 = (_e286.xyz + _e288.xyz);
        let _e292 = color0_[3u];
        let _e294 = color1_[3u];
        base = vec4<f32>(_e290.x, _e290.y, _e290.z, (_e292 * _e294));
    } else {
        if override_type_6_3 {
            let _e300 = sampledColor1_;
            color1_1 = _e300;
            let _e301 = color0_;
            let _e303 = color1_1;
            let _e305 = (_e301.xyz + _e303.xyz);
            let _e307 = color0_[3u];
            let _e309 = color1_1[3u];
            base = vec4<f32>(_e305.x, _e305.y, _e305.z, (_e307 * _e309));
        } else {
            let _e315 = sampledColor1_;
            color1_2 = _e315;
            let _e316 = color0_;
            let _e318 = color1_2;
            let _e320 = (_e316.xyz * _e318.xyz);
            base[0u] = _e320.x;
            base[1u] = _e320.y;
            base[2u] = _e320.z;
            let _e328 = color0_[3u];
            let _e330 = color1_2[3u];
            base[3u] = (_e328 * _e330);
        }
    }
    let _e333 = base;
    param_61 = _e333.xyz;
    let _e335 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e335.x;
    base[1u] = _e335.y;
    base[2u] = _e335.z;
    phi_1607_ = override_type_6_4;
    if override_type_6_4 {
        let _e343 = unnamed.worldLightParams;
        phi_1607_ = any((_e343.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e348 = phi_1607_;
    if _e348 {
        let _e351 = unnamed.worldLightParams[1u];
        wetness = clamp(_e351, 0f, 1f);
        let _e355 = unnamed.worldLightParams[2u];
        frost = clamp(_e355, 0f, 1f);
        let _e357 = base;
        luminance = dot(_e357.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e360 = wetness;
        let _e362 = base;
        let _e364 = (_e362.xyz * mix(1f, 0.82f, _e360));
        base[0u] = _e364.x;
        base[1u] = _e364.y;
        base[2u] = _e364.z;
        let _e371 = base;
        let _e373 = luminance;
        let _e375 = luminance;
        let _e377 = luminance;
        let _e379 = frost;
        let _e382 = mix(_e371.xyz, vec3<f32>((_e373 * 0.88f), (_e375 * 0.94f), _e377), vec3((_e379 * 0.55f)));
        base[0u] = _e382.x;
        base[1u] = _e382.y;
        base[2u] = _e382.z;
    }
    let _e391 = unnamed.materialFactors[0u];
    if (_e391 >= 0f) {
        let _e394 = unnamed.materialBaseColor;
        let _e395 = base;
        base = (_e395 * _e394);
    }
    let _e400 = unnamed.packed_indices[2i][3u];
    let _e402 = ((_e400 != 0u) && override_type_6_5);
    phi_1681_ = _e402;
    if _e402 {
        let _e403 = textureDimensions(gtaoMap, 0i);
        phi_1681_ = (vec2<i32>(_e403).x > 8i);
    }
    let _e408 = phi_1681_;
    if _e408 {
        let _e409 = sampledColor0_;
        tint_1 = _e409.xyz;
        if override_type_6_6 {
            let _e411 = sampledColor1_;
            tint_1 = _e411.xyz;
        }
        let _e413 = sampledColor0_;
        baked_1 = _e413.xyz;
        if override_type_6_7 {
            let _e415 = sampledColor1_;
            baked_1 = _e415.xyz;
        }
        let _e417 = gl_FragCoord_1;
        let _e420 = textureLoad(gtaoMap, vec2<i32>(_e417.xy), 0i);
        let _e421 = tint_1;
        param_62 = _e421;
        let _e422 = baked_1;
        param_63 = _e422;
        param_64 = _e420.xy;
        let _e425 = gl_FragCoord_1[3u];
        param_65 = _e425;
        let _e426 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_62), (&param_63), (&param_64), (&param_65));
        let _e427 = base;
        let _e429 = (_e427.xyz * _e426);
        base[0u] = _e429.x;
        base[1u] = _e429.y;
        base[2u] = _e429.z;
    }
    let _e436 = color0_;
    let _e439 = unnamed.emissionRadiance;
    let _e442 = base;
    let _e444 = (_e442.xyz + (_e436.xyz * _e439.xyz));
    base[0u] = _e444.x;
    base[1u] = _e444.y;
    base[2u] = _e444.z;
    let _e451 = wired_advanced_fog_enabled_u0028_();
    if _e451 {
        let _e452 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e452;
        if override_type_6_8 {
            let _e453 = fogAmount;
            let _e455 = base;
            let _e457 = (_e455.xyz * (1f - _e453));
            base[0u] = _e457.x;
            base[1u] = _e457.y;
            base[2u] = _e457.z;
        } else {
            if override_type_6_9 {
                let _e464 = fogAmount;
                let _e466 = base;
                base = (_e466 * (1f - _e464));
            } else {
                if override_type_6_10 {
                    let _e468 = fogAmount;
                    let _e471 = base[3u];
                    base[3u] = (_e471 * (1f - _e468));
                } else {
                    let _e474 = base;
                    let _e477 = unnamed.advancedFogColorDensity;
                    let _e479 = fogAmount;
                    let _e481 = mix(_e474.xyz, _e477.xyz, vec3(_e479));
                    base[0u] = _e481.x;
                    base[1u] = _e481.y;
                    base[2u] = _e481.z;
                }
            }
        }
    } else {
        if override_type_6_11 {
            let _e488 = base;
            let _e491 = fog[3u];
            let _e493 = (_e488.xyz * (1f - _e491));
            base[0u] = _e493.x;
            base[1u] = _e493.y;
            base[2u] = _e493.z;
        } else {
            if override_type_6_12 {
                let _e500 = base;
                let _e502 = fog[3u];
                base = (_e500 * (1f - _e502));
            } else {
                if override_type_6_13 {
                    let _e506 = base[3u];
                    let _e508 = fog[3u];
                    base[3u] = (_e506 * (1f - _e508));
                } else {
                    let _e512 = base;
                    let _e513 = fog;
                    let _e515 = fog[3u];
                    base = mix(_e512, _e513, vec4(_e515));
                }
            }
        }
    }
    if override_type_6_14 {
        let _e519 = base[3u];
        if (_e519 == 0f) {
            discard;
        }
    } else {
        if override_type_6_15 {
            let _e521 = base;
            let _e523 = base;
            if (dot(_e521.xyz, _e523.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e527 = base;
    out_color = _e527;
    param_66 = 1f;
    let _e528 = base;
    param_67 = _e528;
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
