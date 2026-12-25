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

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e164 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e164 + 0.5f));
    let _e169 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e171 = fogType;
    let _e174 = fogType;
    return (((_e169 > 0.5f) && (_e171 >= 1i)) && (_e174 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e164 = wired_advanced_fog_enabled_u0028_();
    if !(_e164) {
        return 0f;
    }
    let _e167 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e167, 0.000001f));
    let _e172 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e172 + 0.5f));
    let _e175 = fogType_1;
    if (_e175 == 1i) {
        let _e179 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e179 <= 0f) {
            return 0f;
        }
        let _e181 = viewDepth;
        let _e184 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e181 / _e184), 0f, 1f);
    }
    let _e189 = unnamed.advancedFogColorDensity[3u];
    let _e191 = viewDepth;
    opticalDepth = (max(_e189, 0f) * _e191);
    let _e193 = fogType_1;
    if (_e193 == 2i) {
        let _e195 = opticalDepth;
        return clamp((1f - exp(-(_e195))), 0f, 1f);
    }
    let _e200 = opticalDepth;
    let _e201 = opticalDepth;
    return clamp((1f - exp(-((_e200 * _e201)))), 0f, 1f);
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

    let _e174 = (*hist)[1u];
    let _e175 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e174 * _e175) - 1f))));
    let _e182 = (*hist)[0u];
    raw = clamp(_e182, 0f, 1f);
    let _e184 = raw;
    let _e185 = raw;
    let _e189 = confidence;
    v = mix(1f, (_e184 * (0.35f + (0.65f * _e185))), _e189);
    let _e191 = (*tint);
    c = clamp(_e191, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e193 = c;
    let _e196 = v;
    let _e198 = c;
    let _e202 = v;
    let _e204 = c;
    let _e208 = v;
    bounce = (((((((((_e193 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e196) - (_e198 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e202) + (_e204 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e208);
    let _e210 = (*baked);
    light = dot(_e210, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e212 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e212)));
    let _e216 = weight;
    let _e218 = v;
    let _e220 = v;
    gain = (1f - (((0.72f * _e216) * _e218) * (1f - _e220)));
    let _e224 = gain;
    let _e225 = bounce;
    let _e226 = v;
    let _e229 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e225, vec3(_e226), vec3<f32>(1f, 1f, 1f)), vec3(_e229)) * _e224);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e164 = (*shell);
    filtered = (1f + ((_e164 - 1f) * 0.35f));
    let _e168 = (*opaque);
    let _e169 = filtered;
    let _e171 = (*opaque);
    let _e172 = filtered;
    return select(_e172, _e171, (_e168 < _e169));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_366_: bool;

    let _e167 = (*receiver);
    let _e168 = (*bias);
    z = (_e167 - _e168);
    let _e170 = (*modelDepth);
    let _e171 = z;
    let _e172 = (_e170 >= _e171);
    phi_366_ = _e172;
    if !(_e172) {
        let _e174 = (*worldDepth);
        let _e175 = (*modelDepth);
        let _e177 = (*worldDepth);
        let _e178 = z;
        phi_366_ = ((_e174 > _e175) && (_e177 < _e178));
    }
    let _e182 = phi_366_;
    if _e182 {
        return 1f;
    }
    let _e183 = (*receiver);
    let _e184 = (*modelDepth);
    gap = ((_e183 - _e184) * 8192f);
    let _e187 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e187)));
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

    let _e197 = (*receiver_1);
    let _e198 = (*bias_1);
    z_1 = (_e197 - _e198);
    let _e200 = (*d00_);
    let _e201 = (*d10_);
    let _e203 = (*d01_);
    let _e204 = (*d11_);
    let _e207 = z_1;
    if (min(min(_e200, _e201), min(_e203, _e204)) >= _e207) {
        return 1f;
    }
    let _e209 = (*worldDepth_1);
    param = _e209;
    let _e210 = (*d00_);
    param_1 = _e210;
    let _e211 = (*receiver_1);
    param_2 = _e211;
    let _e212 = (*bias_1);
    param_3 = _e212;
    let _e213 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e213;
    let _e214 = (*worldDepth_1);
    param_4 = _e214;
    let _e215 = (*d10_);
    param_5 = _e215;
    let _e216 = (*receiver_1);
    param_6 = _e216;
    let _e217 = (*bias_1);
    param_7 = _e217;
    let _e218 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e218;
    let _e219 = (*worldDepth_1);
    param_8 = _e219;
    let _e220 = (*d01_);
    param_9 = _e220;
    let _e221 = (*receiver_1);
    param_10 = _e221;
    let _e222 = (*bias_1);
    param_11 = _e222;
    let _e223 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e223;
    let _e224 = (*worldDepth_1);
    param_12 = _e224;
    let _e225 = (*d11_);
    param_13 = _e225;
    let _e226 = (*receiver_1);
    param_14 = _e226;
    let _e227 = (*bias_1);
    param_15 = _e227;
    let _e228 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e228;
    let _e229 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e229);
    let _e231 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e231);
    let _e233 = a;
    let _e234 = b;
    let _e235 = a;
    let _e237 = (*x);
    row0_ = (_e233 + ((_e234 - _e235) * _e237));
    let _e240 = c_1;
    let _e241 = d;
    let _e242 = c_1;
    let _e244 = (*x);
    row1_ = (_e240 + ((_e241 - _e242) * _e244));
    let _e247 = row0_;
    let _e248 = row1_;
    let _e249 = row0_;
    let _e251 = (*y);
    mean = (_e247 + ((_e248 - _e249) * _e251));
    let _e254 = a;
    let _e255 = a;
    let _e257 = b;
    let _e258 = b;
    let _e260 = a;
    let _e261 = a;
    let _e264 = (*x);
    sq0_ = ((_e254 * _e255) + (((_e257 * _e258) - (_e260 * _e261)) * _e264));
    let _e267 = c_1;
    let _e268 = c_1;
    let _e270 = d;
    let _e271 = d;
    let _e273 = c_1;
    let _e274 = c_1;
    let _e277 = (*x);
    sq1_ = ((_e267 * _e268) + (((_e270 * _e271) - (_e273 * _e274)) * _e277));
    let _e280 = sq0_;
    let _e281 = sq1_;
    let _e282 = sq0_;
    let _e284 = (*y);
    let _e287 = mean;
    let _e288 = mean;
    variance = ((_e280 + ((_e281 - _e282) * _e284)) - (_e287 * _e288));
    let _e291 = mean;
    let _e292 = variance;
    return (_e291 - (1.75f * _e292));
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

    let _e175 = (*q);
    let _e181 = textureLoad(shadowMap, vec2<i32>(_e175.x, _e175.y), i32(_e175.z), 0i);
    let _e182 = (*q);
    let _e183 = (_e182 + vec3<i32>(1i, 0i, 0i));
    let _e189 = textureLoad(shadowMap, vec2<i32>(_e183.x, _e183.y), i32(_e183.z), 0i);
    let _e190 = (*q);
    let _e191 = (_e190 + vec3<i32>(0i, 1i, 0i));
    let _e197 = textureLoad(shadowMap, vec2<i32>(_e191.x, _e191.y), i32(_e191.z), 0i);
    let _e198 = (*q);
    let _e199 = (_e198 + vec3<i32>(1i, 1i, 0i));
    let _e205 = textureLoad(shadowMap, vec2<i32>(_e199.x, _e199.y), i32(_e199.z), 0i);
    let _e206 = (*world);
    param_16 = _e206;
    param_17 = _e181.x;
    param_18 = _e189.x;
    param_19 = _e197.x;
    param_20 = _e205.x;
    let _e212 = (*f)[0u];
    param_21 = _e212;
    let _e214 = (*f)[1u];
    param_22 = _e214;
    let _e215 = (*z_2);
    param_23 = _e215;
    let _e216 = (*bias_2);
    param_24 = _e216;
    let _e217 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e217;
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
    var phi_618_: bool;
    var phi_625_: bool;

    (*outCascade) = 0i;
    c_2 = 0i;
    loop {
        let _e186 = c_2;
        if (_e186 < 3i) {
            let _e188 = c_2;
            let _e191 = unnamed.cascadeMVP[_e188];
            let _e192 = (*worldPos);
            p = (_e191 * vec4<f32>(_e192.x, _e192.y, _e192.z, 1f)).xyz;
            let _e200 = p[0u];
            let _e203 = p[1u];
            let _e206 = (max(abs(_e200), abs(_e203)) >= 0.99f);
            phi_618_ = _e206;
            if !(_e206) {
                let _e209 = p[2u];
                phi_618_ = (_e209 <= 0f);
            }
            let _e212 = phi_618_;
            phi_625_ = _e212;
            if !(_e212) {
                let _e215 = p[2u];
                phi_625_ = (_e215 >= 1f);
            }
            let _e218 = phi_625_;
            if _e218 {
                continue;
            }
            let _e219 = c_2;
            (*outCascade) = _e219;
            let _e220 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e220).y;
            let _e223 = p;
            let _e227 = edge;
            texel = ((_e223.xy + vec2(1f)) * (0.5f * f32(_e227)));
            let _e231 = texel;
            let _e232 = vec2<i32>(_e231);
            let _e233 = c_2;
            let _e236 = vec3<i32>(_e232.x, _e232.y, _e233);
            let _e242 = textureLoad(shadowMap, vec2<i32>(_e236.x, _e236.y), i32(_e236.z), 0i);
            world_1 = _e242.x;
            let _e244 = texel;
            let _e247 = vec2<i32>((_e244 - vec2(0.5f)));
            let _e248 = c_2;
            let _e252 = edge;
            q_1 = (vec3<i32>(_e247.x, _e247.y, _e248) + vec3<i32>(_e252, 0i, 0i));
            let _e255 = texel;
            f_1 = fract((_e255 - vec2(0.5f)));
            let _e259 = c_2;
            let _e260 = c_2;
            bias_3 = ((1.5f + (f32((_e259 * _e260)) * 2f)) / 8192f);
            let _e266 = q_1;
            param_25 = _e266;
            let _e267 = f_1;
            param_26 = _e267;
            let _e268 = world_1;
            param_27 = _e268;
            let _e270 = p[2u];
            param_28 = _e270;
            let _e271 = bias_3;
            param_29 = _e271;
            let _e272 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e272;
            let _e275 = unnamed.cascadeSplits[3u];
            if (_e275 <= 0f) {
                let _e277 = opaque_1;
                return _e277;
            }
            let _e278 = q_1;
            let _e279 = edge;
            param_30 = (_e278 + vec3<i32>(_e279, 0i, 0i));
            let _e282 = f_1;
            param_31 = _e282;
            let _e283 = world_1;
            param_32 = _e283;
            let _e285 = p[2u];
            param_33 = _e285;
            let _e286 = bias_3;
            param_34 = _e286;
            let _e287 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e287;
            let _e288 = opaque_1;
            param_35 = _e288;
            let _e289 = shell_1;
            param_36 = _e289;
            let _e290 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e290;
        } else {
            break;
        }
        continuing {
            let _e291 = c_2;
            c_2 = (_e291 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e167 = (*rgb);
    let _e168 = shadowData_1;
    param_37 = _e168.xyz;
    let _e171 = shadowData_1[3u];
    param_38 = _e171;
    let _e172 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e173 = param_39;
    ignoredCascade = _e173;
    return (_e167 * _e172);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e162 = (*staticLighting);
    return (_e162 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e167 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e167) {
        let _e169 = (*rgb_1);
        return _e169;
    }
    if override_type_3_ {
        let _e170 = (*rgb_1);
        param_41 = _e170;
        let _e171 = frag_tex_coord0_1;
        param_42 = _e171;
        let _e172 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e172;
    }
    if override_type_3_1 {
        let _e173 = (*rgb_1);
        param_43 = _e173;
        let _e174 = frag_tex_coord1_1;
        param_44 = _e174;
        let _e175 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e175;
    }
    let _e176 = (*rgb_1);
    return _e176;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e164 = (*rgb_2);
    let _e167 = unnamed.worldLightParams[0u];
    boosted = (_e164 * _e167);
    let _e170 = boosted[0u];
    let _e172 = boosted[1u];
    let _e174 = boosted[2u];
    peak = max(_e170, max(_e172, _e174));
    let _e177 = peak;
    if (_e177 > 1f) {
        let _e179 = peak;
        let _e180 = boosted;
        boosted = (_e180 / vec3(_e179));
    }
    let _e183 = boosted;
    return _e183;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e165 = (*c_3);
    (*c_3) = max(_e165, vec3<f32>(0f, 0f, 0f));
    let _e167 = (*c_3);
    cutoff = (_e167 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e169 = (*c_3);
    lo = (_e169 / vec3(12.92f));
    let _e172 = (*c_3);
    hi = pow(((_e172 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e177 = hi;
    let _e178 = lo;
    let _e179 = cutoff;
    return mix(_e177, _e178, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e179));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e167 = (*role);
    let _e169 = (*role);
    let _e174 = unnamed.packed_indices[(_e167 / 4u)][(_e169 % 4u)];
    let _e177 = (*role);
    let _e179 = (*role);
    let _e184 = unnamed.packed_indices[(_e177 / 4u)][(_e179 % 4u)];
    let _e189 = (*uv);
    let _e190 = textureSample(wired_bindless_images[(_e174 & 4095u)], wired_bindless_samplers[((_e184 >> bitcast<u32>(12i)) & 255u)], _e189);
    c_4 = _e190;
    let _e191 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e191))) == 0i) {
        let _e196 = c_4;
        param_45 = _e196.xyz;
        let _e198 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e198.x;
        c_4[1u] = _e198.y;
        c_4[2u] = _e198.z;
    }
    let _e205 = (*slot);
    if (lightmap_slot == (_e205 + 1i)) {
        let _e208 = c_4;
        param_46 = _e208.xyz;
        let _e210 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e210.x;
        c_4[1u] = _e210.y;
        c_4[2u] = _e210.z;
    }
    let _e217 = c_4;
    return _e217;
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
    var phi_1138_: bool;

    let _e229 = (*lower);
    lo_1 = _e229.xyz;
    let _e231 = (*upper);
    hi_1 = _e231.xyz;
    let _e233 = (*ray);
    let _e236 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e233)) / max(abs(_e236), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e240 = lo_1;
    let _e241 = (*eye);
    let _e243 = inv;
    a_1 = ((_e240 - _e241) * _e243);
    let _e245 = hi_1;
    let _e246 = (*eye);
    let _e248 = inv;
    b_1 = ((_e245 - _e246) * _e248);
    let _e250 = a_1;
    let _e251 = b_1;
    nearT = min(_e250, _e251);
    let _e253 = a_1;
    let _e254 = b_1;
    farT = max(_e253, _e254);
    let _e257 = nearT[0u];
    let _e259 = nearT[1u];
    let _e261 = nearT[2u];
    enter = max(0f, max(_e257, max(_e259, _e261)));
    let _e266 = farT[0u];
    let _e268 = farT[1u];
    let _e270 = farT[2u];
    leave = min(1f, min(_e266, min(_e268, _e270)));
    let _e274 = leave;
    let _e275 = enter;
    if (_e274 <= _e275) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e278 = (*lower)[3u];
    let _e280 = scale;
    p_1 = floor((vec4(_e278) / _e280));
    let _e284 = (*upper)[3u];
    let _e286 = scale;
    q_2 = floor((vec4(_e284) / _e286));
    let _e289 = p_1;
    let _e290 = p_1;
    p_1 = ((_e289 - (floor((_e290 / vec4(64f))) * 64f)) / vec4(63f));
    let _e298 = q_2;
    let _e299 = q_2;
    q_2 = ((_e298 - (floor((_e299 / vec4(64f))) * 64f)) / vec4(63f));
    let _e307 = hi_1;
    let _e308 = lo_1;
    extent = ((_e307 - _e308) + vec3<f32>(0f, 0f, 128f));
    let _e311 = lo_1;
    let _e312 = p_1;
    let _e314 = extent;
    lightA = (_e311 + (_e312.xyz * _e314));
    let _e317 = lo_1;
    let _e318 = q_2;
    let _e320 = extent;
    lightB = (_e317 + (_e318.xyz * _e320));
    let _e324 = hi_1[2u];
    let _e326 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e324 - _e326) * 0.4f)));
    let _e331 = (*ray);
    distanceToSurface = max(length(_e331), 0.0001f);
    let _e334 = (*ray);
    let _e335 = distanceToSurface;
    direction = (_e334 / vec3(_e335));
    let _e338 = leave;
    let _e339 = enter;
    strideT = ((_e338 - _e339) * 0.25f);
    let _e342 = distanceToSurface;
    let _e343 = strideT;
    let _e345 = (*extinction);
    stepStops = ((_e342 * _e343) * _e345);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e347 = lo_1;
    let _e348 = (*lamp);
    let _e351 = (*lamp)[3u];
    gridLo = max(_e347, (_e348.xyz - vec3(_e351)));
    let _e355 = hi_1;
    let _e356 = (*lamp);
    let _e359 = (*lamp)[3u];
    gridHi = min(_e355, (_e356.xyz + vec3(_e359)));
    let _e363 = gridHi;
    let _e364 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e363 - _e364), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e368 = i;
        if (_e368 < 4i) {
            let _e370 = (*eye);
            let _e371 = (*ray);
            let _e372 = enter;
            let _e373 = i;
            let _e376 = strideT;
            pos = (_e370 + (_e371 * (_e372 + ((f32(_e373) + 0.5f) * _e376))));
            let _e382 = hi_1[2u];
            let _e384 = pos[2u];
            height = max((_e382 - _e384), 0f);
            let _e387 = pos;
            fold = sin(dot(_e387, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e390 = fold;
            let _e391 = pos;
            let _e393 = fold;
            strata = (_e390 * sin((dot(_e391, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e393)));
            let _e397 = height;
            let _e398 = strata;
            layer = max(0f, (_e397 * (1f + (0.32f * _e398))));
            let _e403 = edge_1;
            let _e404 = layer;
            let _e406 = height;
            let _e412 = strata;
            density = ((smoothstep(0f, _e403, _e404) * (0.78f + (0.42f * min((_e406 / 64f), 1f)))) * (1f + (0.22f * _e412)));
            let _e416 = transmission;
            let _e417 = stepStops;
            let _e419 = density;
            nextT = (_e416 * exp2((-(_e417) * _e419)));
            let _e423 = lightA;
            let _e424 = pos;
            da = (_e423 - _e424);
            let _e426 = lightB;
            let _e427 = pos;
            db = (_e426 - _e427);
            let _e429 = da;
            let _e430 = da;
            fallA = (16384f / (16384f + dot(_e429, _e430)));
            let _e434 = db;
            let _e435 = db;
            fallB = (16384f / (16384f + dot(_e434, _e435)));
            let _e440 = p_1[3u];
            let _e441 = fallA;
            let _e443 = direction;
            let _e444 = da;
            let _e447 = fallA;
            let _e454 = q_2[3u];
            let _e455 = fallB;
            let _e457 = direction;
            let _e458 = db;
            let _e461 = fallB;
            direct = (((_e440 * _e441) * (1f + (((0.65f * dot(_e443, _e444)) * sqrt(_e447)) / 128f))) + ((_e454 * _e455) * (1f + (((0.65f * dot(_e457, _e458)) * sqrt(_e461)) / 128f))));
            let _e469 = p_1[3u];
            let _e471 = q_2[3u];
            let _e475 = direct;
            source = ((1f - (0.12f * max(_e469, _e471))) + (1.1f * _e475));
            let _e478 = transmission;
            let _e479 = nextT;
            let _e481 = source;
            let _e483 = scatter;
            scatter = (_e483 + ((_e478 - _e479) * _e481));
            let _e485 = (*lamp);
            let _e487 = pos;
            toLamp = (_e485.xyz - _e487);
            let _e489 = toLamp;
            let _e490 = toLamp;
            d2_ = dot(_e489, _e490);
            let _e493 = (*lamp)[3u];
            let _e494 = (_e493 > 0f);
            phi_1138_ = _e494;
            if _e494 {
                let _e495 = d2_;
                let _e497 = (*lamp)[3u];
                let _e499 = (*lamp)[3u];
                phi_1138_ = (_e495 < (_e497 * _e499));
            }
            let _e503 = phi_1138_;
            if _e503 {
                let _e504 = pos;
                let _e505 = gridLo;
                let _e507 = gridScale;
                uv_1 = clamp((((_e504 - _e505) * _e507) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e511 = uv_1;
                cell = min(floor(_e511), vec3<f32>(6f, 6f, 1f));
                let _e514 = uv_1;
                let _e515 = cell;
                w = (_e514 - _e515);
                let _e518 = cell[0u];
                x_1 = i32(_e518);
                let _e520 = x_1;
                if (_e520 < 4i) {
                    let _e522 = x_1;
                    let _e525 = (*maskA)[(_e522 & 3i)];
                    local = _e525;
                } else {
                    let _e526 = x_1;
                    let _e529 = (*maskB)[(_e526 & 3i)];
                    local = _e529;
                }
                let _e530 = local;
                a0_ = _e530;
                let _e531 = x_1;
                if (_e531 < 3i) {
                    let _e533 = x_1;
                    let _e537 = (*maskA)[((_e533 + 1i) & 3i)];
                    local_1 = _e537;
                } else {
                    let _e538 = x_1;
                    let _e542 = (*maskB)[((_e538 + 1i) & 3i)];
                    local_1 = _e542;
                }
                let _e543 = local_1;
                a1_ = _e543;
                let _e544 = a0_;
                let _e545 = a1_;
                let _e546 = a0_;
                let _e547 = a1_;
                let _e550 = cell[1u];
                let _e553 = cell[2u];
                packedBits = ((vec4<f32>(_e544, _e545, _e546, _e547) * exp2((-(_e550) - (8f * _e553)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e559 = packedBits;
                bits = floor(_e559);
                let _e561 = bits;
                shifted = floor((_e561 * 0.5f));
                let _e564 = bits;
                let _e565 = shifted;
                let _e568 = shifted;
                let _e569 = shifted;
                let _e575 = w[1u];
                vis = mix((_e564 - (_e565 * 2f)), (_e568 - (floor((_e569 * 0.5f)) * 2f)), vec4(_e575));
                let _e578 = vis;
                let _e580 = vis;
                let _e583 = w[0u];
                slices = mix(_e578.xz, _e580.yw, vec2(_e583));
                let _e587 = slices[0u];
                let _e589 = slices[1u];
                let _e591 = w[2u];
                visibility = mix(_e587, _e589, _e591);
                let _e593 = d2_;
                let _e595 = (*lamp)[3u];
                let _e597 = (*lamp)[3u];
                radial = (1f - (_e593 / (_e595 * _e597)));
                let _e601 = direction;
                let _e602 = toLamp;
                let _e604 = d2_;
                mu = (dot(_e601, _e602) / sqrt((_e604 + 64f)));
                let _e608 = mu;
                denom = (1.2025f - (0.9f * _e608));
                let _e611 = denom;
                let _e612 = denom;
                phase = (0.7975f / (_e611 * sqrt(_e612)));
                let _e616 = transmission;
                let _e617 = nextT;
                let _e619 = visibility;
                let _e621 = radial;
                let _e623 = radial;
                let _e625 = phase;
                let _e627 = shaft;
                shaft = (_e627 + (((((_e616 - _e617) * _e619) * _e621) * _e623) * _e625));
            }
            let _e629 = nextT;
            transmission = _e629;
            continue;
        } else {
            break;
        }
        continuing {
            let _e630 = i;
            i = (_e630 + 1i);
        }
    }
    let _e632 = transmission;
    let _e633 = scatter;
    let _e634 = shaft;
    return vec3<f32>(_e632, _e633, _e634);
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
    var phi_1583_: bool;
    var phi_1657_: bool;

    let _e198 = unnamed.fogEyeT[3u];
    if (_e198 > 0f) {
        let _e200 = fog_tex_coord_1;
        let _e202 = unnamed.fogEyeT;
        let _e206 = unnamed.fogEyeT;
        param_47 = _e206.xyz;
        param_48 = (_e200 - _e202.xyz);
        let _e209 = unnamed.fogDistanceVector;
        param_49 = _e209;
        let _e211 = unnamed.fogDepthVector;
        param_50 = _e211;
        let _e214 = unnamed.fogEyeT[3u];
        param_51 = _e214;
        let _e216 = unnamed.fogLamp;
        param_52 = _e216;
        let _e218 = unnamed.fogMaskA;
        param_53 = _e218;
        let _e220 = unnamed.fogMaskB;
        param_54 = _e220;
        let _e221 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_47), (&param_48), (&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54));
        transfer = _e221;
        let _e223 = transfer[0u];
        opacity = (1f - _e223);
        let _e226 = unnamed.fogColor;
        let _e229 = transfer[1u];
        let _e232 = unnamed.fogRgb;
        let _e235 = transfer[2u];
        let _e238 = opacity;
        let _e241 = (((_e226.xyz * _e229) + (_e232.xyz * _e235)) / vec3(max(_e238, 0.000001f)));
        let _e242 = opacity;
        let _e245 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e241.x, _e241.y, _e241.z, (_e242 * _e245));
    } else {
        let _e254 = unnamed.packed_indices[0i][3u];
        let _e260 = unnamed.packed_indices[0i][3u];
        let _e265 = fog_tex_coord_1;
        let _e267 = textureSample(wired_bindless_images[(_e254 & 4095u)], wired_bindless_samplers[((_e260 >> bitcast<u32>(12i)) & 255u)], _e265.xy);
        let _e269 = unnamed.fogColor;
        fog = (_e267 * _e269);
    }
    param_55 = 0u;
    let _e271 = frag_tex_coord0_1;
    param_56 = _e271;
    param_57 = 0i;
    let _e272 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_55), (&param_56), (&param_57));
    sampledColor0_ = _e272;
    param_58 = 1u;
    let _e273 = frag_tex_coord1_1;
    param_59 = _e273;
    param_60 = 1i;
    let _e274 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_58), (&param_59), (&param_60));
    sampledColor1_ = _e274;
    let _e275 = sampledColor0_;
    color0_ = _e275;
    if override_type_3_2 {
        let _e276 = sampledColor1_;
        color1_ = _e276;
        let _e277 = color0_;
        let _e279 = color1_;
        let _e281 = (_e277.xyz + _e279.xyz);
        let _e283 = color0_[3u];
        let _e285 = color1_[3u];
        base = vec4<f32>(_e281.x, _e281.y, _e281.z, (_e283 * _e285));
    } else {
        if override_type_3_3 {
            let _e291 = sampledColor1_;
            color1_1 = _e291;
            let _e292 = color0_;
            let _e294 = color1_1;
            let _e296 = (_e292.xyz + _e294.xyz);
            let _e298 = color0_[3u];
            let _e300 = color1_1[3u];
            base = vec4<f32>(_e296.x, _e296.y, _e296.z, (_e298 * _e300));
        } else {
            let _e306 = sampledColor1_;
            color1_2 = _e306;
            let _e307 = color0_;
            let _e309 = color1_2;
            let _e311 = (_e307.xyz * _e309.xyz);
            base[0u] = _e311.x;
            base[1u] = _e311.y;
            base[2u] = _e311.z;
            let _e319 = color0_[3u];
            let _e321 = color1_2[3u];
            base[3u] = (_e319 * _e321);
        }
    }
    let _e324 = base;
    param_61 = _e324.xyz;
    let _e326 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_61));
    base[0u] = _e326.x;
    base[1u] = _e326.y;
    base[2u] = _e326.z;
    phi_1583_ = override_type_3_4;
    if override_type_3_4 {
        let _e334 = unnamed.worldLightParams;
        phi_1583_ = any((_e334.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e339 = phi_1583_;
    if _e339 {
        let _e342 = unnamed.worldLightParams[1u];
        wetness = clamp(_e342, 0f, 1f);
        let _e346 = unnamed.worldLightParams[2u];
        frost = clamp(_e346, 0f, 1f);
        let _e348 = base;
        luminance = dot(_e348.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e351 = wetness;
        let _e353 = base;
        let _e355 = (_e353.xyz * mix(1f, 0.82f, _e351));
        base[0u] = _e355.x;
        base[1u] = _e355.y;
        base[2u] = _e355.z;
        let _e362 = base;
        let _e364 = luminance;
        let _e366 = luminance;
        let _e368 = luminance;
        let _e370 = frost;
        let _e373 = mix(_e362.xyz, vec3<f32>((_e364 * 0.88f), (_e366 * 0.94f), _e368), vec3((_e370 * 0.55f)));
        base[0u] = _e373.x;
        base[1u] = _e373.y;
        base[2u] = _e373.z;
    }
    let _e382 = unnamed.materialFactors[0u];
    if (_e382 >= 0f) {
        let _e385 = unnamed.materialBaseColor;
        let _e386 = base;
        base = (_e386 * _e385);
    }
    let _e391 = unnamed.packed_indices[2i][3u];
    let _e393 = ((_e391 != 0u) && override_type_3_5);
    phi_1657_ = _e393;
    if _e393 {
        let _e394 = textureDimensions(gtaoMap, 0i);
        phi_1657_ = (vec2<i32>(_e394).x > 8i);
    }
    let _e399 = phi_1657_;
    if _e399 {
        let _e400 = sampledColor0_;
        tint_1 = _e400.xyz;
        if override_type_3_6 {
            let _e402 = sampledColor1_;
            tint_1 = _e402.xyz;
        }
        let _e404 = sampledColor0_;
        baked_1 = _e404.xyz;
        if override_type_3_7 {
            let _e406 = sampledColor1_;
            baked_1 = _e406.xyz;
        }
        let _e408 = gl_FragCoord_1;
        let _e411 = textureLoad(gtaoMap, vec2<i32>(_e408.xy), 0i);
        let _e412 = tint_1;
        param_62 = _e412;
        let _e413 = baked_1;
        param_63 = _e413;
        param_64 = _e411.xy;
        let _e416 = gl_FragCoord_1[3u];
        param_65 = _e416;
        let _e417 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_62), (&param_63), (&param_64), (&param_65));
        let _e418 = base;
        let _e420 = (_e418.xyz * _e417);
        base[0u] = _e420.x;
        base[1u] = _e420.y;
        base[2u] = _e420.z;
    }
    let _e427 = color0_;
    let _e430 = unnamed.emissionRadiance;
    let _e433 = base;
    let _e435 = (_e433.xyz + (_e427.xyz * _e430.xyz));
    base[0u] = _e435.x;
    base[1u] = _e435.y;
    base[2u] = _e435.z;
    let _e442 = wired_advanced_fog_enabled_u0028_();
    if _e442 {
        let _e443 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e443;
        if override_type_3_8 {
            let _e444 = fogAmount;
            let _e446 = base;
            let _e448 = (_e446.xyz * (1f - _e444));
            base[0u] = _e448.x;
            base[1u] = _e448.y;
            base[2u] = _e448.z;
        } else {
            if override_type_3_9 {
                let _e455 = fogAmount;
                let _e457 = base;
                base = (_e457 * (1f - _e455));
            } else {
                if override_type_3_10 {
                    let _e459 = fogAmount;
                    let _e462 = base[3u];
                    base[3u] = (_e462 * (1f - _e459));
                } else {
                    let _e465 = base;
                    let _e468 = unnamed.advancedFogColorDensity;
                    let _e470 = fogAmount;
                    let _e472 = mix(_e465.xyz, _e468.xyz, vec3(_e470));
                    base[0u] = _e472.x;
                    base[1u] = _e472.y;
                    base[2u] = _e472.z;
                }
            }
        }
    } else {
        if override_type_3_11 {
            let _e479 = base;
            let _e482 = fog[3u];
            let _e484 = (_e479.xyz * (1f - _e482));
            base[0u] = _e484.x;
            base[1u] = _e484.y;
            base[2u] = _e484.z;
        } else {
            if override_type_3_12 {
                let _e491 = base;
                let _e493 = fog[3u];
                base = (_e491 * (1f - _e493));
            } else {
                if override_type_3_13 {
                    let _e497 = base[3u];
                    let _e499 = fog[3u];
                    base[3u] = (_e497 * (1f - _e499));
                } else {
                    let _e503 = base;
                    let _e504 = fog;
                    let _e506 = fog[3u];
                    base = mix(_e503, _e504, vec4(_e506));
                }
            }
        }
    }
    if override_type_3_14 {
        let _e510 = base[3u];
        if (_e510 == 0f) {
            discard;
        }
    } else {
        if override_type_3_15 {
            let _e512 = base;
            let _e514 = base;
            if (dot(_e512.xyz, _e514.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e518 = base;
    out_color = _e518;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    main_1();
    let _e11 = out_color;
    return _e11;
}
