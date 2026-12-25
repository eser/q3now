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
override override_type_6_4: bool = (override_type_6_2 || override_type_6_3);
override override_type_6_5: bool = (tex_mode == 3i);
override override_type_6_6: bool = (tex_mode == 4i);
override override_type_6_7: bool = (tex_mode == 5i);
override override_type_6_8: bool = (tex_mode == 6i);
override override_type_6_9: bool = (tex_mode == 7i);
override override_type_6_10: bool = (lightmap_slot != 0i);
override override_type_6_11: bool = (lightmap_slot != 0i);
override override_type_6_12: bool = (lightmap_slot == 1i);
override override_type_6_13: bool = (lightmap_slot == 2i);
@id(10) override acff: i32 = 0i;
override override_type_6_14: bool = (acff == 1i);
override override_type_6_15: bool = (acff == 2i);
override override_type_6_16: bool = (acff == 3i);
override override_type_6_17: bool = (acff == 1i);
override override_type_6_18: bool = (acff == 2i);
override override_type_6_19: bool = (acff == 3i);
@id(7) override discard_mode: i32 = 0i;
override override_type_6_20: bool = (discard_mode == 1i);
override override_type_6_21: bool = (discard_mode == 2i);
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
var<private> frag_color1In_1: vec4<f32>;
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
    let _e179 = (*sceneColor)[0u];
    let _e181 = (*sceneColor)[1u];
    let _e183 = (*sceneColor)[2u];
    let _e188 = (*sceneColor)[3u];
    out_temporal_validity = vec4<f32>(clamp(max(_e179, max(_e181, _e183)), 0f, 1f), 0f, 0f, clamp(_e188, 0f, 1f));
    return;
}

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e179 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e179 + 0.5f));
    let _e184 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e186 = fogType;
    let _e189 = fogType;
    return (((_e184 > 0.5f) && (_e186 >= 1i)) && (_e189 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e179 = wired_advanced_fog_enabled_u0028_();
    if !(_e179) {
        return 0f;
    }
    let _e182 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e182, 0.000001f));
    let _e187 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e187 + 0.5f));
    let _e190 = fogType_1;
    if (_e190 == 1i) {
        let _e194 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e194 <= 0f) {
            return 0f;
        }
        let _e196 = viewDepth;
        let _e199 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e196 / _e199), 0f, 1f);
    }
    let _e204 = unnamed.advancedFogColorDensity[3u];
    let _e206 = viewDepth;
    opticalDepth = (max(_e204, 0f) * _e206);
    let _e208 = fogType_1;
    if (_e208 == 2i) {
        let _e210 = opticalDepth;
        return clamp((1f - exp(-(_e210))), 0f, 1f);
    }
    let _e215 = opticalDepth;
    let _e216 = opticalDepth;
    return clamp((1f - exp(-((_e215 * _e216)))), 0f, 1f);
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

    let _e189 = (*hist)[1u];
    let _e190 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e189 * _e190) - 1f))));
    let _e197 = (*hist)[0u];
    raw = clamp(_e197, 0f, 1f);
    let _e199 = raw;
    let _e200 = raw;
    let _e204 = confidence;
    v = mix(1f, (_e199 * (0.35f + (0.65f * _e200))), _e204);
    let _e206 = (*tint);
    c = clamp(_e206, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e208 = c;
    let _e211 = v;
    let _e213 = c;
    let _e217 = v;
    let _e219 = c;
    let _e223 = v;
    bounce = (((((((((_e208 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e211) - (_e213 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e217) + (_e219 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e223);
    let _e225 = (*baked);
    light = dot(_e225, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e227 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e227)));
    let _e231 = weight;
    let _e233 = v;
    let _e235 = v;
    gain = (1f - (((0.72f * _e231) * _e233) * (1f - _e235)));
    let _e239 = gain;
    let _e240 = bounce;
    let _e241 = v;
    let _e244 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e240, vec3(_e241), vec3<f32>(1f, 1f, 1f)), vec3(_e244)) * _e239);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e179 = (*shell);
    filtered = (1f + ((_e179 - 1f) * 0.35f));
    let _e183 = (*opaque);
    let _e184 = filtered;
    let _e186 = (*opaque);
    let _e187 = filtered;
    return select(_e187, _e186, (_e183 < _e184));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_390_: bool;

    let _e182 = (*receiver);
    let _e183 = (*bias);
    z = (_e182 - _e183);
    let _e185 = (*modelDepth);
    let _e186 = z;
    let _e187 = (_e185 >= _e186);
    phi_390_ = _e187;
    if !(_e187) {
        let _e189 = (*worldDepth);
        let _e190 = (*modelDepth);
        let _e192 = (*worldDepth);
        let _e193 = z;
        phi_390_ = ((_e189 > _e190) && (_e192 < _e193));
    }
    let _e197 = phi_390_;
    if _e197 {
        return 1f;
    }
    let _e198 = (*receiver);
    let _e199 = (*modelDepth);
    gap = ((_e198 - _e199) * 8192f);
    let _e202 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e202)));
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

    let _e212 = (*receiver_1);
    let _e213 = (*bias_1);
    z_1 = (_e212 - _e213);
    let _e215 = (*d00_);
    let _e216 = (*d10_);
    let _e218 = (*d01_);
    let _e219 = (*d11_);
    let _e222 = z_1;
    if (min(min(_e215, _e216), min(_e218, _e219)) >= _e222) {
        return 1f;
    }
    let _e224 = (*worldDepth_1);
    param = _e224;
    let _e225 = (*d00_);
    param_1 = _e225;
    let _e226 = (*receiver_1);
    param_2 = _e226;
    let _e227 = (*bias_1);
    param_3 = _e227;
    let _e228 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e228;
    let _e229 = (*worldDepth_1);
    param_4 = _e229;
    let _e230 = (*d10_);
    param_5 = _e230;
    let _e231 = (*receiver_1);
    param_6 = _e231;
    let _e232 = (*bias_1);
    param_7 = _e232;
    let _e233 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e233;
    let _e234 = (*worldDepth_1);
    param_8 = _e234;
    let _e235 = (*d01_);
    param_9 = _e235;
    let _e236 = (*receiver_1);
    param_10 = _e236;
    let _e237 = (*bias_1);
    param_11 = _e237;
    let _e238 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e238;
    let _e239 = (*worldDepth_1);
    param_12 = _e239;
    let _e240 = (*d11_);
    param_13 = _e240;
    let _e241 = (*receiver_1);
    param_14 = _e241;
    let _e242 = (*bias_1);
    param_15 = _e242;
    let _e243 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e243;
    let _e244 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e244);
    let _e246 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e246);
    let _e248 = a;
    let _e249 = b;
    let _e250 = a;
    let _e252 = (*x);
    row0_ = (_e248 + ((_e249 - _e250) * _e252));
    let _e255 = c_1;
    let _e256 = d;
    let _e257 = c_1;
    let _e259 = (*x);
    row1_ = (_e255 + ((_e256 - _e257) * _e259));
    let _e262 = row0_;
    let _e263 = row1_;
    let _e264 = row0_;
    let _e266 = (*y);
    mean = (_e262 + ((_e263 - _e264) * _e266));
    let _e269 = a;
    let _e270 = a;
    let _e272 = b;
    let _e273 = b;
    let _e275 = a;
    let _e276 = a;
    let _e279 = (*x);
    sq0_ = ((_e269 * _e270) + (((_e272 * _e273) - (_e275 * _e276)) * _e279));
    let _e282 = c_1;
    let _e283 = c_1;
    let _e285 = d;
    let _e286 = d;
    let _e288 = c_1;
    let _e289 = c_1;
    let _e292 = (*x);
    sq1_ = ((_e282 * _e283) + (((_e285 * _e286) - (_e288 * _e289)) * _e292));
    let _e295 = sq0_;
    let _e296 = sq1_;
    let _e297 = sq0_;
    let _e299 = (*y);
    let _e302 = mean;
    let _e303 = mean;
    variance = ((_e295 + ((_e296 - _e297) * _e299)) - (_e302 * _e303));
    let _e306 = mean;
    let _e307 = variance;
    return (_e306 - (1.75f * _e307));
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

    let _e190 = (*q);
    let _e196 = textureLoad(shadowMap, vec2<i32>(_e190.x, _e190.y), i32(_e190.z), 0i);
    let _e197 = (*q);
    let _e198 = (_e197 + vec3<i32>(1i, 0i, 0i));
    let _e204 = textureLoad(shadowMap, vec2<i32>(_e198.x, _e198.y), i32(_e198.z), 0i);
    let _e205 = (*q);
    let _e206 = (_e205 + vec3<i32>(0i, 1i, 0i));
    let _e212 = textureLoad(shadowMap, vec2<i32>(_e206.x, _e206.y), i32(_e206.z), 0i);
    let _e213 = (*q);
    let _e214 = (_e213 + vec3<i32>(1i, 1i, 0i));
    let _e220 = textureLoad(shadowMap, vec2<i32>(_e214.x, _e214.y), i32(_e214.z), 0i);
    let _e221 = (*world);
    param_16 = _e221;
    param_17 = _e196.x;
    param_18 = _e204.x;
    param_19 = _e212.x;
    param_20 = _e220.x;
    let _e227 = (*f)[0u];
    param_21 = _e227;
    let _e229 = (*f)[1u];
    param_22 = _e229;
    let _e230 = (*z_2);
    param_23 = _e230;
    let _e231 = (*bias_2);
    param_24 = _e231;
    let _e232 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e232;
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
        let _e201 = c_2;
        if (_e201 < 3i) {
            let _e203 = c_2;
            let _e206 = unnamed.cascadeMVP[_e203];
            let _e207 = (*worldPos);
            p = (_e206 * vec4<f32>(_e207.x, _e207.y, _e207.z, 1f)).xyz;
            let _e215 = p[0u];
            let _e218 = p[1u];
            let _e221 = (max(abs(_e215), abs(_e218)) >= 0.99f);
            phi_642_ = _e221;
            if !(_e221) {
                let _e224 = p[2u];
                phi_642_ = (_e224 <= 0f);
            }
            let _e227 = phi_642_;
            phi_649_ = _e227;
            if !(_e227) {
                let _e230 = p[2u];
                phi_649_ = (_e230 >= 1f);
            }
            let _e233 = phi_649_;
            if _e233 {
                continue;
            }
            let _e234 = c_2;
            (*outCascade) = _e234;
            let _e235 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e235).y;
            let _e238 = p;
            let _e242 = edge;
            texel = ((_e238.xy + vec2(1f)) * (0.5f * f32(_e242)));
            let _e246 = texel;
            let _e247 = vec2<i32>(_e246);
            let _e248 = c_2;
            let _e251 = vec3<i32>(_e247.x, _e247.y, _e248);
            let _e257 = textureLoad(shadowMap, vec2<i32>(_e251.x, _e251.y), i32(_e251.z), 0i);
            world_1 = _e257.x;
            let _e259 = texel;
            let _e262 = vec2<i32>((_e259 - vec2(0.5f)));
            let _e263 = c_2;
            let _e267 = edge;
            q_1 = (vec3<i32>(_e262.x, _e262.y, _e263) + vec3<i32>(_e267, 0i, 0i));
            let _e270 = texel;
            f_1 = fract((_e270 - vec2(0.5f)));
            let _e274 = c_2;
            let _e275 = c_2;
            bias_3 = ((1.5f + (f32((_e274 * _e275)) * 2f)) / 8192f);
            let _e281 = q_1;
            param_25 = _e281;
            let _e282 = f_1;
            param_26 = _e282;
            let _e283 = world_1;
            param_27 = _e283;
            let _e285 = p[2u];
            param_28 = _e285;
            let _e286 = bias_3;
            param_29 = _e286;
            let _e287 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e287;
            let _e290 = unnamed.cascadeSplits[3u];
            if (_e290 <= 0f) {
                let _e292 = opaque_1;
                return _e292;
            }
            let _e293 = q_1;
            let _e294 = edge;
            param_30 = (_e293 + vec3<i32>(_e294, 0i, 0i));
            let _e297 = f_1;
            param_31 = _e297;
            let _e298 = world_1;
            param_32 = _e298;
            let _e300 = p[2u];
            param_33 = _e300;
            let _e301 = bias_3;
            param_34 = _e301;
            let _e302 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e302;
            let _e303 = opaque_1;
            param_35 = _e303;
            let _e304 = shell_1;
            param_36 = _e304;
            let _e305 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e305;
        } else {
            break;
        }
        continuing {
            let _e306 = c_2;
            c_2 = (_e306 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e182 = (*rgb);
    let _e183 = shadowData_1;
    param_37 = _e183.xyz;
    let _e186 = shadowData_1[3u];
    param_38 = _e186;
    let _e187 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e188 = param_39;
    ignoredCascade = _e188;
    return (_e182 * _e187);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e177 = (*staticLighting);
    return (_e177 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e182 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e182) {
        let _e184 = (*rgb_1);
        return _e184;
    }
    if override_type_6_ {
        let _e185 = (*rgb_1);
        param_41 = _e185;
        let _e186 = frag_tex_coord0_1;
        param_42 = _e186;
        let _e187 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e187;
    }
    if override_type_6_1 {
        let _e188 = (*rgb_1);
        param_43 = _e188;
        let _e189 = frag_tex_coord1_1;
        param_44 = _e189;
        let _e190 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e190;
    }
    let _e191 = (*rgb_1);
    return _e191;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e179 = (*rgb_2);
    let _e182 = unnamed.worldLightParams[0u];
    boosted = (_e179 * _e182);
    let _e185 = boosted[0u];
    let _e187 = boosted[1u];
    let _e189 = boosted[2u];
    peak = max(_e185, max(_e187, _e189));
    let _e192 = peak;
    if (_e192 > 1f) {
        let _e194 = peak;
        let _e195 = boosted;
        boosted = (_e195 / vec3(_e194));
    }
    let _e198 = boosted;
    return _e198;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e180 = (*c_3);
    (*c_3) = max(_e180, vec3<f32>(0f, 0f, 0f));
    let _e182 = (*c_3);
    cutoff = (_e182 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e184 = (*c_3);
    lo = (_e184 / vec3(12.92f));
    let _e187 = (*c_3);
    hi = pow(((_e187 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e192 = hi;
    let _e193 = lo;
    let _e194 = cutoff;
    return mix(_e192, _e193, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e194));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e182 = (*role);
    let _e184 = (*role);
    let _e189 = unnamed.packed_indices[(_e182 / 4u)][(_e184 % 4u)];
    let _e192 = (*role);
    let _e194 = (*role);
    let _e199 = unnamed.packed_indices[(_e192 / 4u)][(_e194 % 4u)];
    let _e204 = (*uv);
    let _e205 = textureSample(wired_bindless_images[(_e189 & 4095u)], wired_bindless_samplers[((_e199 >> bitcast<u32>(12i)) & 255u)], _e204);
    c_4 = _e205;
    let _e206 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e206))) == 0i) {
        let _e211 = c_4;
        param_45 = _e211.xyz;
        let _e213 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e213.x;
        c_4[1u] = _e213.y;
        c_4[2u] = _e213.z;
    }
    let _e220 = (*slot);
    if (lightmap_slot == (_e220 + 1i)) {
        let _e223 = c_4;
        param_46 = _e223.xyz;
        let _e225 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e225.x;
        c_4[1u] = _e225.y;
        c_4[2u] = _e225.z;
    }
    let _e232 = c_4;
    return _e232;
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

    let _e244 = (*lower);
    lo_1 = _e244.xyz;
    let _e246 = (*upper);
    hi_1 = _e246.xyz;
    let _e248 = (*ray);
    let _e251 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e248)) / max(abs(_e251), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e255 = lo_1;
    let _e256 = (*eye);
    let _e258 = inv;
    a_1 = ((_e255 - _e256) * _e258);
    let _e260 = hi_1;
    let _e261 = (*eye);
    let _e263 = inv;
    b_1 = ((_e260 - _e261) * _e263);
    let _e265 = a_1;
    let _e266 = b_1;
    nearT = min(_e265, _e266);
    let _e268 = a_1;
    let _e269 = b_1;
    farT = max(_e268, _e269);
    let _e272 = nearT[0u];
    let _e274 = nearT[1u];
    let _e276 = nearT[2u];
    enter = max(0f, max(_e272, max(_e274, _e276)));
    let _e281 = farT[0u];
    let _e283 = farT[1u];
    let _e285 = farT[2u];
    leave = min(1f, min(_e281, min(_e283, _e285)));
    let _e289 = leave;
    let _e290 = enter;
    if (_e289 <= _e290) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e293 = (*lower)[3u];
    let _e295 = scale;
    p_1 = floor((vec4(_e293) / _e295));
    let _e299 = (*upper)[3u];
    let _e301 = scale;
    q_2 = floor((vec4(_e299) / _e301));
    let _e304 = p_1;
    let _e305 = p_1;
    p_1 = ((_e304 - (floor((_e305 / vec4(64f))) * 64f)) / vec4(63f));
    let _e313 = q_2;
    let _e314 = q_2;
    q_2 = ((_e313 - (floor((_e314 / vec4(64f))) * 64f)) / vec4(63f));
    let _e322 = hi_1;
    let _e323 = lo_1;
    extent = ((_e322 - _e323) + vec3<f32>(0f, 0f, 128f));
    let _e326 = lo_1;
    let _e327 = p_1;
    let _e329 = extent;
    lightA = (_e326 + (_e327.xyz * _e329));
    let _e332 = lo_1;
    let _e333 = q_2;
    let _e335 = extent;
    lightB = (_e332 + (_e333.xyz * _e335));
    let _e339 = hi_1[2u];
    let _e341 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e339 - _e341) * 0.4f)));
    let _e346 = (*ray);
    distanceToSurface = max(length(_e346), 0.0001f);
    let _e349 = (*ray);
    let _e350 = distanceToSurface;
    direction = (_e349 / vec3(_e350));
    let _e353 = leave;
    let _e354 = enter;
    strideT = ((_e353 - _e354) * 0.25f);
    let _e357 = distanceToSurface;
    let _e358 = strideT;
    let _e360 = (*extinction);
    stepStops = ((_e357 * _e358) * _e360);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e362 = lo_1;
    let _e363 = (*lamp);
    let _e366 = (*lamp)[3u];
    gridLo = max(_e362, (_e363.xyz - vec3(_e366)));
    let _e370 = hi_1;
    let _e371 = (*lamp);
    let _e374 = (*lamp)[3u];
    gridHi = min(_e370, (_e371.xyz + vec3(_e374)));
    let _e378 = gridHi;
    let _e379 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e378 - _e379), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e383 = i;
        if (_e383 < 4i) {
            let _e385 = (*eye);
            let _e386 = (*ray);
            let _e387 = enter;
            let _e388 = i;
            let _e391 = strideT;
            pos = (_e385 + (_e386 * (_e387 + ((f32(_e388) + 0.5f) * _e391))));
            let _e397 = hi_1[2u];
            let _e399 = pos[2u];
            height = max((_e397 - _e399), 0f);
            let _e402 = pos;
            fold = sin(dot(_e402, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e405 = fold;
            let _e406 = pos;
            let _e408 = fold;
            strata = (_e405 * sin((dot(_e406, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e408)));
            let _e412 = height;
            let _e413 = strata;
            layer = max(0f, (_e412 * (1f + (0.32f * _e413))));
            let _e418 = edge_1;
            let _e419 = layer;
            let _e421 = height;
            let _e427 = strata;
            density = ((smoothstep(0f, _e418, _e419) * (0.78f + (0.42f * min((_e421 / 64f), 1f)))) * (1f + (0.22f * _e427)));
            let _e431 = transmission;
            let _e432 = stepStops;
            let _e434 = density;
            nextT = (_e431 * exp2((-(_e432) * _e434)));
            let _e438 = lightA;
            let _e439 = pos;
            da = (_e438 - _e439);
            let _e441 = lightB;
            let _e442 = pos;
            db = (_e441 - _e442);
            let _e444 = da;
            let _e445 = da;
            fallA = (16384f / (16384f + dot(_e444, _e445)));
            let _e449 = db;
            let _e450 = db;
            fallB = (16384f / (16384f + dot(_e449, _e450)));
            let _e455 = p_1[3u];
            let _e456 = fallA;
            let _e458 = direction;
            let _e459 = da;
            let _e462 = fallA;
            let _e469 = q_2[3u];
            let _e470 = fallB;
            let _e472 = direction;
            let _e473 = db;
            let _e476 = fallB;
            direct = (((_e455 * _e456) * (1f + (((0.65f * dot(_e458, _e459)) * sqrt(_e462)) / 128f))) + ((_e469 * _e470) * (1f + (((0.65f * dot(_e472, _e473)) * sqrt(_e476)) / 128f))));
            let _e484 = p_1[3u];
            let _e486 = q_2[3u];
            let _e490 = direct;
            source = ((1f - (0.12f * max(_e484, _e486))) + (1.1f * _e490));
            let _e493 = transmission;
            let _e494 = nextT;
            let _e496 = source;
            let _e498 = scatter;
            scatter = (_e498 + ((_e493 - _e494) * _e496));
            let _e500 = (*lamp);
            let _e502 = pos;
            toLamp = (_e500.xyz - _e502);
            let _e504 = toLamp;
            let _e505 = toLamp;
            d2_ = dot(_e504, _e505);
            let _e508 = (*lamp)[3u];
            let _e509 = (_e508 > 0f);
            phi_1162_ = _e509;
            if _e509 {
                let _e510 = d2_;
                let _e512 = (*lamp)[3u];
                let _e514 = (*lamp)[3u];
                phi_1162_ = (_e510 < (_e512 * _e514));
            }
            let _e518 = phi_1162_;
            if _e518 {
                let _e519 = pos;
                let _e520 = gridLo;
                let _e522 = gridScale;
                uv_1 = clamp((((_e519 - _e520) * _e522) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e526 = uv_1;
                cell = min(floor(_e526), vec3<f32>(6f, 6f, 1f));
                let _e529 = uv_1;
                let _e530 = cell;
                w = (_e529 - _e530);
                let _e533 = cell[0u];
                x_1 = i32(_e533);
                let _e535 = x_1;
                if (_e535 < 4i) {
                    let _e537 = x_1;
                    let _e540 = (*maskA)[(_e537 & 3i)];
                    local = _e540;
                } else {
                    let _e541 = x_1;
                    let _e544 = (*maskB)[(_e541 & 3i)];
                    local = _e544;
                }
                let _e545 = local;
                a0_ = _e545;
                let _e546 = x_1;
                if (_e546 < 3i) {
                    let _e548 = x_1;
                    let _e552 = (*maskA)[((_e548 + 1i) & 3i)];
                    local_1 = _e552;
                } else {
                    let _e553 = x_1;
                    let _e557 = (*maskB)[((_e553 + 1i) & 3i)];
                    local_1 = _e557;
                }
                let _e558 = local_1;
                a1_ = _e558;
                let _e559 = a0_;
                let _e560 = a1_;
                let _e561 = a0_;
                let _e562 = a1_;
                let _e565 = cell[1u];
                let _e568 = cell[2u];
                packedBits = ((vec4<f32>(_e559, _e560, _e561, _e562) * exp2((-(_e565) - (8f * _e568)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e574 = packedBits;
                bits = floor(_e574);
                let _e576 = bits;
                shifted = floor((_e576 * 0.5f));
                let _e579 = bits;
                let _e580 = shifted;
                let _e583 = shifted;
                let _e584 = shifted;
                let _e590 = w[1u];
                vis = mix((_e579 - (_e580 * 2f)), (_e583 - (floor((_e584 * 0.5f)) * 2f)), vec4(_e590));
                let _e593 = vis;
                let _e595 = vis;
                let _e598 = w[0u];
                slices = mix(_e593.xz, _e595.yw, vec2(_e598));
                let _e602 = slices[0u];
                let _e604 = slices[1u];
                let _e606 = w[2u];
                visibility = mix(_e602, _e604, _e606);
                let _e608 = d2_;
                let _e610 = (*lamp)[3u];
                let _e612 = (*lamp)[3u];
                radial = (1f - (_e608 / (_e610 * _e612)));
                let _e616 = direction;
                let _e617 = toLamp;
                let _e619 = d2_;
                mu = (dot(_e616, _e617) / sqrt((_e619 + 64f)));
                let _e623 = mu;
                denom = (1.2025f - (0.9f * _e623));
                let _e626 = denom;
                let _e627 = denom;
                phase = (0.7975f / (_e626 * sqrt(_e627)));
                let _e631 = transmission;
                let _e632 = nextT;
                let _e634 = visibility;
                let _e636 = radial;
                let _e638 = radial;
                let _e640 = phase;
                let _e642 = shaft;
                shaft = (_e642 + (((((_e631 - _e632) * _e634) * _e636) * _e638) * _e640));
            }
            let _e644 = nextT;
            transmission = _e644;
            continue;
        } else {
            break;
        }
        continuing {
            let _e645 = i;
            i = (_e645 + 1i);
        }
    }
    let _e647 = transmission;
    let _e648 = scatter;
    let _e649 = shaft;
    return vec3<f32>(_e647, _e648, _e649);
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
    var frag_color1_: vec4<f32>;
    var param_56: vec3<f32>;
    var sampledColor0_: vec4<f32>;
    var param_57: u32;
    var param_58: vec2<f32>;
    var param_59: i32;
    var sampledColor1_: vec4<f32>;
    var param_60: u32;
    var param_61: vec2<f32>;
    var param_62: i32;
    var color0_: vec4<f32>;
    var color1_: vec4<f32>;
    var base: vec4<f32>;
    var color1_1: vec4<f32>;
    var color1_2: vec4<f32>;
    var color1_3: vec4<f32>;
    var color1_4: vec4<f32>;
    var color1_5: vec4<f32>;
    var color1_6: vec4<f32>;
    var param_63: vec3<f32>;
    var wetness: f32;
    var frost: f32;
    var luminance: f32;
    var tint_1: vec3<f32>;
    var baked_1: vec3<f32>;
    var param_64: vec3<f32>;
    var param_65: vec3<f32>;
    var param_66: vec2<f32>;
    var param_67: f32;
    var fogAmount: f32;
    var param_68: f32;
    var param_69: vec4<f32>;
    var phi_1724_: bool;
    var phi_1798_: bool;

    let _e223 = unnamed.fogEyeT[3u];
    if (_e223 > 0f) {
        let _e225 = fog_tex_coord_1;
        let _e227 = unnamed.fogEyeT;
        let _e231 = unnamed.fogEyeT;
        param_47 = _e231.xyz;
        param_48 = (_e225 - _e227.xyz);
        let _e234 = unnamed.fogDistanceVector;
        param_49 = _e234;
        let _e236 = unnamed.fogDepthVector;
        param_50 = _e236;
        let _e239 = unnamed.fogEyeT[3u];
        param_51 = _e239;
        let _e241 = unnamed.fogLamp;
        param_52 = _e241;
        let _e243 = unnamed.fogMaskA;
        param_53 = _e243;
        let _e245 = unnamed.fogMaskB;
        param_54 = _e245;
        let _e246 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_47), (&param_48), (&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54));
        transfer = _e246;
        let _e248 = transfer[0u];
        opacity = (1f - _e248);
        let _e251 = unnamed.fogColor;
        let _e254 = transfer[1u];
        let _e257 = unnamed.fogRgb;
        let _e260 = transfer[2u];
        let _e263 = opacity;
        let _e266 = (((_e251.xyz * _e254) + (_e257.xyz * _e260)) / vec3(max(_e263, 0.000001f)));
        let _e267 = opacity;
        let _e270 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e266.x, _e266.y, _e266.z, (_e267 * _e270));
    } else {
        let _e279 = unnamed.packed_indices[0i][3u];
        let _e285 = unnamed.packed_indices[0i][3u];
        let _e290 = fog_tex_coord_1;
        let _e292 = textureSample(wired_bindless_images[(_e279 & 4095u)], wired_bindless_samplers[((_e285 >> bitcast<u32>(12i)) & 255u)], _e290.xy);
        let _e294 = unnamed.fogColor;
        fog = (_e292 * _e294);
    }
    let _e296 = frag_color0In_1;
    param_55 = _e296.xyz;
    let _e298 = sRGBToLinear_u0028_vf3_u003b((&param_55));
    let _e300 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e298.x, _e298.y, _e298.z, _e300);
    let _e305 = frag_color1In_1;
    param_56 = _e305.xyz;
    let _e307 = sRGBToLinear_u0028_vf3_u003b((&param_56));
    let _e309 = frag_color1In_1[3u];
    frag_color1_ = vec4<f32>(_e307.x, _e307.y, _e307.z, _e309);
    param_57 = 0u;
    let _e314 = frag_tex_coord0_1;
    param_58 = _e314;
    param_59 = 0i;
    let _e315 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_57), (&param_58), (&param_59));
    sampledColor0_ = _e315;
    param_60 = 1u;
    let _e316 = frag_tex_coord1_1;
    param_61 = _e316;
    param_62 = 1i;
    let _e317 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_60), (&param_61), (&param_62));
    sampledColor1_ = _e317;
    let _e318 = sampledColor0_;
    let _e319 = frag_color0_;
    color0_ = (_e318 * _e319);
    if override_type_6_4 {
        let _e321 = sampledColor1_;
        let _e322 = frag_color1_;
        color1_ = (_e321 * _e322);
        let _e324 = color0_;
        let _e326 = color1_;
        let _e328 = (_e324.xyz + _e326.xyz);
        let _e330 = color0_[3u];
        let _e332 = color1_[3u];
        base = vec4<f32>(_e328.x, _e328.y, _e328.z, (_e330 * _e332));
    } else {
        if override_type_6_5 {
            let _e338 = sampledColor1_;
            let _e339 = frag_color1_;
            color1_1 = (_e338 * _e339);
            let _e342 = color0_[3u];
            let _e343 = color0_;
            color0_ = (_e343 * _e342);
            let _e346 = color1_1[3u];
            let _e347 = color1_1;
            color1_1 = (_e347 * _e346);
            let _e349 = color0_;
            let _e351 = color1_1;
            let _e353 = (_e349.xyz + _e351.xyz);
            let _e355 = color0_[3u];
            let _e357 = color1_1[3u];
            base = vec4<f32>(_e353.x, _e353.y, _e353.z, (_e355 * _e357));
        } else {
            if override_type_6_6 {
                let _e363 = sampledColor1_;
                let _e364 = frag_color1_;
                color1_2 = (_e363 * _e364);
                let _e367 = color0_[3u];
                let _e369 = color0_;
                color0_ = (_e369 * (1f - _e367));
                let _e372 = color1_2[3u];
                let _e374 = color1_2;
                color1_2 = (_e374 * (1f - _e372));
                let _e376 = color0_;
                let _e378 = color1_2;
                let _e380 = (_e376.xyz + _e378.xyz);
                let _e382 = color0_[3u];
                let _e384 = color1_2[3u];
                base = vec4<f32>(_e380.x, _e380.y, _e380.z, (_e382 * _e384));
            } else {
                if override_type_6_7 {
                    let _e390 = sampledColor1_;
                    let _e391 = frag_color1_;
                    color1_3 = (_e390 * _e391);
                    let _e393 = color0_;
                    let _e394 = color1_3;
                    let _e396 = color1_3[3u];
                    base = mix(_e393, _e394, vec4(_e396));
                } else {
                    if override_type_6_8 {
                        let _e399 = sampledColor1_;
                        let _e400 = frag_color1_;
                        color1_4 = (_e399 * _e400);
                        let _e402 = color1_4;
                        let _e403 = color0_;
                        let _e405 = color1_4[3u];
                        base = mix(_e402, _e403, vec4(_e405));
                    } else {
                        if override_type_6_9 {
                            let _e408 = sampledColor1_;
                            let _e409 = frag_color1_;
                            color1_5 = (_e408 * _e409);
                            let _e411 = color1_5;
                            let _e413 = color1_5[3u];
                            let _e416 = color0_;
                            base = ((_e411 + vec4(_e413)) * _e416);
                        } else {
                            let _e418 = sampledColor1_;
                            let _e419 = frag_color1_;
                            color1_6 = (_e418 * _e419);
                            let _e421 = color0_;
                            let _e423 = color1_6;
                            let _e425 = (_e421.xyz * _e423.xyz);
                            base[0u] = _e425.x;
                            base[1u] = _e425.y;
                            base[2u] = _e425.z;
                            let _e433 = color0_[3u];
                            let _e435 = color1_6[3u];
                            base[3u] = (_e433 * _e435);
                        }
                    }
                }
            }
        }
    }
    let _e438 = base;
    param_63 = _e438.xyz;
    let _e440 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_63));
    base[0u] = _e440.x;
    base[1u] = _e440.y;
    base[2u] = _e440.z;
    phi_1724_ = override_type_6_10;
    if override_type_6_10 {
        let _e448 = unnamed.worldLightParams;
        phi_1724_ = any((_e448.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e453 = phi_1724_;
    if _e453 {
        let _e456 = unnamed.worldLightParams[1u];
        wetness = clamp(_e456, 0f, 1f);
        let _e460 = unnamed.worldLightParams[2u];
        frost = clamp(_e460, 0f, 1f);
        let _e462 = base;
        luminance = dot(_e462.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e465 = wetness;
        let _e467 = base;
        let _e469 = (_e467.xyz * mix(1f, 0.82f, _e465));
        base[0u] = _e469.x;
        base[1u] = _e469.y;
        base[2u] = _e469.z;
        let _e476 = base;
        let _e478 = luminance;
        let _e480 = luminance;
        let _e482 = luminance;
        let _e484 = frost;
        let _e487 = mix(_e476.xyz, vec3<f32>((_e478 * 0.88f), (_e480 * 0.94f), _e482), vec3((_e484 * 0.55f)));
        base[0u] = _e487.x;
        base[1u] = _e487.y;
        base[2u] = _e487.z;
    }
    let _e496 = unnamed.materialFactors[0u];
    if (_e496 >= 0f) {
        let _e499 = unnamed.materialBaseColor;
        let _e500 = base;
        base = (_e500 * _e499);
    }
    let _e505 = unnamed.packed_indices[2i][3u];
    let _e507 = ((_e505 != 0u) && override_type_6_11);
    phi_1798_ = _e507;
    if _e507 {
        let _e508 = textureDimensions(gtaoMap, 0i);
        phi_1798_ = (vec2<i32>(_e508).x > 8i);
    }
    let _e513 = phi_1798_;
    if _e513 {
        let _e514 = sampledColor0_;
        tint_1 = _e514.xyz;
        if override_type_6_12 {
            let _e516 = sampledColor1_;
            tint_1 = _e516.xyz;
        }
        let _e518 = sampledColor0_;
        baked_1 = _e518.xyz;
        if override_type_6_13 {
            let _e520 = sampledColor1_;
            baked_1 = _e520.xyz;
        }
        let _e522 = gl_FragCoord_1;
        let _e525 = textureLoad(gtaoMap, vec2<i32>(_e522.xy), 0i);
        let _e526 = tint_1;
        param_64 = _e526;
        let _e527 = baked_1;
        param_65 = _e527;
        param_66 = _e525.xy;
        let _e530 = gl_FragCoord_1[3u];
        param_67 = _e530;
        let _e531 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_64), (&param_65), (&param_66), (&param_67));
        let _e532 = base;
        let _e534 = (_e532.xyz * _e531);
        base[0u] = _e534.x;
        base[1u] = _e534.y;
        base[2u] = _e534.z;
    }
    let _e541 = color0_;
    let _e544 = unnamed.emissionRadiance;
    let _e547 = base;
    let _e549 = (_e547.xyz + (_e541.xyz * _e544.xyz));
    base[0u] = _e549.x;
    base[1u] = _e549.y;
    base[2u] = _e549.z;
    let _e556 = wired_advanced_fog_enabled_u0028_();
    if _e556 {
        let _e557 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e557;
        if override_type_6_14 {
            let _e558 = fogAmount;
            let _e560 = base;
            let _e562 = (_e560.xyz * (1f - _e558));
            base[0u] = _e562.x;
            base[1u] = _e562.y;
            base[2u] = _e562.z;
        } else {
            if override_type_6_15 {
                let _e569 = fogAmount;
                let _e571 = base;
                base = (_e571 * (1f - _e569));
            } else {
                if override_type_6_16 {
                    let _e573 = fogAmount;
                    let _e576 = base[3u];
                    base[3u] = (_e576 * (1f - _e573));
                } else {
                    let _e579 = base;
                    let _e582 = unnamed.advancedFogColorDensity;
                    let _e584 = fogAmount;
                    let _e586 = mix(_e579.xyz, _e582.xyz, vec3(_e584));
                    base[0u] = _e586.x;
                    base[1u] = _e586.y;
                    base[2u] = _e586.z;
                }
            }
        }
    } else {
        if override_type_6_17 {
            let _e593 = base;
            let _e596 = fog[3u];
            let _e598 = (_e593.xyz * (1f - _e596));
            base[0u] = _e598.x;
            base[1u] = _e598.y;
            base[2u] = _e598.z;
        } else {
            if override_type_6_18 {
                let _e605 = base;
                let _e607 = fog[3u];
                base = (_e605 * (1f - _e607));
            } else {
                if override_type_6_19 {
                    let _e611 = base[3u];
                    let _e613 = fog[3u];
                    base[3u] = (_e611 * (1f - _e613));
                } else {
                    let _e617 = base;
                    let _e618 = fog;
                    let _e620 = fog[3u];
                    base = mix(_e617, _e618, vec4(_e620));
                }
            }
        }
    }
    if override_type_6_20 {
        let _e624 = base[3u];
        if (_e624 == 0f) {
            discard;
        }
    } else {
        if override_type_6_21 {
            let _e626 = base;
            let _e628 = base;
            if (dot(_e626.xyz, _e628.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e632 = base;
    out_color = _e632;
    param_68 = 1f;
    let _e633 = base;
    param_69 = _e633;
    wiredTemporalWriteAux_u0028_f1_u003b_vf4_u003b((&param_68), (&param_69));
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>, @location(5) frag_color1In: vec4<f32>, @location(10) temporalCurrentClip: vec4<f32>, @location(11) temporalPreviousClip: vec4<f32>, @location(12) @interpolate(flat) temporalOutcome: u32) -> FragmentOutput {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    frag_color1In_1 = frag_color1In;
    temporalCurrentClip_1 = temporalCurrentClip;
    temporalPreviousClip_1 = temporalPreviousClip;
    temporalOutcome_1 = temporalOutcome;
    main_1();
    let _e23 = out_temporal_velocity;
    let _e24 = out_temporal_validity;
    let _e25 = out_color;
    return FragmentOutput(_e23, _e24, _e25);
}
