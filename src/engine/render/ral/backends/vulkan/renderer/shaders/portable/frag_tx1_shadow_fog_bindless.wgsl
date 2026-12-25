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
var<private> frag_color0In_1: vec4<f32>;
@group(2) @binding(4)
var gtaoMap: texture_2d<f32>;
@group(2) @binding(36)
var gtaoMap_sampler: sampler;
var<private> out_color: vec4<f32>;

fn wired_advanced_fog_enabled_u0028_() -> bool {
    var fogType: i32;

    let _e165 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType = i32((_e165 + 0.5f));
    let _e170 = unnamed.advancedFogTypeFarEnabled[2u];
    let _e172 = fogType;
    let _e175 = fogType;
    return (((_e170 > 0.5f) && (_e172 >= 1i)) && (_e175 <= 3i));
}

fn wired_advanced_fog_amount_u0028_() -> f32 {
    var viewDepth: f32;
    var fogType_1: i32;
    var opticalDepth: f32;

    let _e165 = wired_advanced_fog_enabled_u0028_();
    if !(_e165) {
        return 0f;
    }
    let _e168 = gl_FragCoord_1[3u];
    viewDepth = (1f / max(_e168, 0.000001f));
    let _e173 = unnamed.advancedFogTypeFarEnabled[0u];
    fogType_1 = i32((_e173 + 0.5f));
    let _e176 = fogType_1;
    if (_e176 == 1i) {
        let _e180 = unnamed.advancedFogTypeFarEnabled[1u];
        if (_e180 <= 0f) {
            return 0f;
        }
        let _e182 = viewDepth;
        let _e185 = unnamed.advancedFogTypeFarEnabled[1u];
        return clamp((_e182 / _e185), 0f, 1f);
    }
    let _e190 = unnamed.advancedFogColorDensity[3u];
    let _e192 = viewDepth;
    opticalDepth = (max(_e190, 0f) * _e192);
    let _e194 = fogType_1;
    if (_e194 == 2i) {
        let _e196 = opticalDepth;
        return clamp((1f - exp(-(_e196))), 0f, 1f);
    }
    let _e201 = opticalDepth;
    let _e202 = opticalDepth;
    return clamp((1f - exp(-((_e201 * _e202)))), 0f, 1f);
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

    let _e175 = (*hist)[1u];
    let _e176 = (*invZ);
    confidence = (1f - smoothstep(0.025f, 0.12f, abs(((_e175 * _e176) - 1f))));
    let _e183 = (*hist)[0u];
    raw = clamp(_e183, 0f, 1f);
    let _e185 = raw;
    let _e186 = raw;
    let _e190 = confidence;
    v = mix(1f, (_e185 * (0.35f + (0.65f * _e186))), _e190);
    let _e192 = (*tint);
    c = clamp(_e192, vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f));
    let _e194 = c;
    let _e197 = v;
    let _e199 = c;
    let _e203 = v;
    let _e205 = c;
    let _e209 = v;
    bounce = (((((((((_e194 * 2.0404f) - vec3<f32>(0.3324f, 0.3324f, 0.3324f)) * _e197) - (_e199 * 4.7951f)) + vec3<f32>(0.6417f, 0.6417f, 0.6417f)) * _e203) + (_e205 * 2.7552f)) + vec3<f32>(0.6903f, 0.6903f, 0.6903f)) * _e209);
    let _e211 = (*baked);
    light = dot(_e211, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
    let _e213 = light;
    weight = (0.5f * mix(0.4f, 1f, smoothstep(0.02f, 0.22f, _e213)));
    let _e217 = weight;
    let _e219 = v;
    let _e221 = v;
    gain = (1f - (((0.72f * _e217) * _e219) * (1f - _e221)));
    let _e225 = gain;
    let _e226 = bounce;
    let _e227 = v;
    let _e230 = weight;
    return (mix(vec3<f32>(1f, 1f, 1f), clamp(_e226, vec3(_e227), vec3<f32>(1f, 1f, 1f)), vec3(_e230)) * _e225);
}

fn wired_csm_shell_u0028_f1_u003b_f1_u003b(opaque: ptr<function, f32>, shell: ptr<function, f32>) -> f32 {
    var filtered: f32;

    let _e165 = (*shell);
    filtered = (1f + ((_e165 - 1f) * 0.35f));
    let _e169 = (*opaque);
    let _e170 = filtered;
    let _e172 = (*opaque);
    let _e173 = filtered;
    return select(_e173, _e172, (_e169 < _e170));
}

fn wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b(worldDepth: ptr<function, f32>, modelDepth: ptr<function, f32>, receiver: ptr<function, f32>, bias: ptr<function, f32>) -> f32 {
    var z: f32;
    var gap: f32;
    var phi_366_: bool;

    let _e168 = (*receiver);
    let _e169 = (*bias);
    z = (_e168 - _e169);
    let _e171 = (*modelDepth);
    let _e172 = z;
    let _e173 = (_e171 >= _e172);
    phi_366_ = _e173;
    if !(_e173) {
        let _e175 = (*worldDepth);
        let _e176 = (*modelDepth);
        let _e178 = (*worldDepth);
        let _e179 = z;
        phi_366_ = ((_e175 > _e176) && (_e178 < _e179));
    }
    let _e183 = phi_366_;
    if _e183 {
        return 1f;
    }
    let _e184 = (*receiver);
    let _e185 = (*modelDepth);
    gap = ((_e184 - _e185) * 8192f);
    let _e188 = gap;
    return (0.48f + (0.52f * smoothstep(80f, 112f, _e188)));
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

    let _e198 = (*receiver_1);
    let _e199 = (*bias_1);
    z_1 = (_e198 - _e199);
    let _e201 = (*d00_);
    let _e202 = (*d10_);
    let _e204 = (*d01_);
    let _e205 = (*d11_);
    let _e208 = z_1;
    if (min(min(_e201, _e202), min(_e204, _e205)) >= _e208) {
        return 1f;
    }
    let _e210 = (*worldDepth_1);
    param = _e210;
    let _e211 = (*d00_);
    param_1 = _e211;
    let _e212 = (*receiver_1);
    param_2 = _e212;
    let _e213 = (*bias_1);
    param_3 = _e213;
    let _e214 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param), (&param_1), (&param_2), (&param_3));
    a = _e214;
    let _e215 = (*worldDepth_1);
    param_4 = _e215;
    let _e216 = (*d10_);
    param_5 = _e216;
    let _e217 = (*receiver_1);
    param_6 = _e217;
    let _e218 = (*bias_1);
    param_7 = _e218;
    let _e219 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_4), (&param_5), (&param_6), (&param_7));
    b = _e219;
    let _e220 = (*worldDepth_1);
    param_8 = _e220;
    let _e221 = (*d01_);
    param_9 = _e221;
    let _e222 = (*receiver_1);
    param_10 = _e222;
    let _e223 = (*bias_1);
    param_11 = _e223;
    let _e224 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_8), (&param_9), (&param_10), (&param_11));
    c_1 = _e224;
    let _e225 = (*worldDepth_1);
    param_12 = _e225;
    let _e226 = (*d11_);
    param_13 = _e226;
    let _e227 = (*receiver_1);
    param_14 = _e227;
    let _e228 = (*bias_1);
    param_15 = _e228;
    let _e229 = wired_csm_factor_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_12), (&param_13), (&param_14), (&param_15));
    d = _e229;
    let _e230 = (*x);
    (*x) = smoothstep(0.25f, 0.75f, _e230);
    let _e232 = (*y);
    (*y) = smoothstep(0.25f, 0.75f, _e232);
    let _e234 = a;
    let _e235 = b;
    let _e236 = a;
    let _e238 = (*x);
    row0_ = (_e234 + ((_e235 - _e236) * _e238));
    let _e241 = c_1;
    let _e242 = d;
    let _e243 = c_1;
    let _e245 = (*x);
    row1_ = (_e241 + ((_e242 - _e243) * _e245));
    let _e248 = row0_;
    let _e249 = row1_;
    let _e250 = row0_;
    let _e252 = (*y);
    mean = (_e248 + ((_e249 - _e250) * _e252));
    let _e255 = a;
    let _e256 = a;
    let _e258 = b;
    let _e259 = b;
    let _e261 = a;
    let _e262 = a;
    let _e265 = (*x);
    sq0_ = ((_e255 * _e256) + (((_e258 * _e259) - (_e261 * _e262)) * _e265));
    let _e268 = c_1;
    let _e269 = c_1;
    let _e271 = d;
    let _e272 = d;
    let _e274 = c_1;
    let _e275 = c_1;
    let _e278 = (*x);
    sq1_ = ((_e268 * _e269) + (((_e271 * _e272) - (_e274 * _e275)) * _e278));
    let _e281 = sq0_;
    let _e282 = sq1_;
    let _e283 = sq0_;
    let _e285 = (*y);
    let _e288 = mean;
    let _e289 = mean;
    variance = ((_e281 + ((_e282 - _e283) * _e285)) - (_e288 * _e289));
    let _e292 = mean;
    let _e293 = variance;
    return (_e292 - (1.75f * _e293));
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

    let _e176 = (*q);
    let _e182 = textureLoad(shadowMap, vec2<i32>(_e176.x, _e176.y), i32(_e176.z), 0i);
    let _e183 = (*q);
    let _e184 = (_e183 + vec3<i32>(1i, 0i, 0i));
    let _e190 = textureLoad(shadowMap, vec2<i32>(_e184.x, _e184.y), i32(_e184.z), 0i);
    let _e191 = (*q);
    let _e192 = (_e191 + vec3<i32>(0i, 1i, 0i));
    let _e198 = textureLoad(shadowMap, vec2<i32>(_e192.x, _e192.y), i32(_e192.z), 0i);
    let _e199 = (*q);
    let _e200 = (_e199 + vec3<i32>(1i, 1i, 0i));
    let _e206 = textureLoad(shadowMap, vec2<i32>(_e200.x, _e200.y), i32(_e200.z), 0i);
    let _e207 = (*world);
    param_16 = _e207;
    param_17 = _e182.x;
    param_18 = _e190.x;
    param_19 = _e198.x;
    param_20 = _e206.x;
    let _e213 = (*f)[0u];
    param_21 = _e213;
    let _e215 = (*f)[1u];
    param_22 = _e215;
    let _e216 = (*z_2);
    param_23 = _e216;
    let _e217 = (*bias_2);
    param_24 = _e217;
    let _e218 = wired_csm_pcf_u0028_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b_f1_u003b((&param_16), (&param_17), (&param_18), (&param_19), (&param_20), (&param_21), (&param_22), (&param_23), (&param_24));
    return _e218;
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
        let _e187 = c_2;
        if (_e187 < 3i) {
            let _e189 = c_2;
            let _e192 = unnamed.cascadeMVP[_e189];
            let _e193 = (*worldPos);
            p = (_e192 * vec4<f32>(_e193.x, _e193.y, _e193.z, 1f)).xyz;
            let _e201 = p[0u];
            let _e204 = p[1u];
            let _e207 = (max(abs(_e201), abs(_e204)) >= 0.99f);
            phi_618_ = _e207;
            if !(_e207) {
                let _e210 = p[2u];
                phi_618_ = (_e210 <= 0f);
            }
            let _e213 = phi_618_;
            phi_625_ = _e213;
            if !(_e213) {
                let _e216 = p[2u];
                phi_625_ = (_e216 >= 1f);
            }
            let _e219 = phi_625_;
            if _e219 {
                continue;
            }
            let _e220 = c_2;
            (*outCascade) = _e220;
            let _e221 = textureDimensions(shadowMap, 0i);
            edge = vec2<i32>(_e221).y;
            let _e224 = p;
            let _e228 = edge;
            texel = ((_e224.xy + vec2(1f)) * (0.5f * f32(_e228)));
            let _e232 = texel;
            let _e233 = vec2<i32>(_e232);
            let _e234 = c_2;
            let _e237 = vec3<i32>(_e233.x, _e233.y, _e234);
            let _e243 = textureLoad(shadowMap, vec2<i32>(_e237.x, _e237.y), i32(_e237.z), 0i);
            world_1 = _e243.x;
            let _e245 = texel;
            let _e248 = vec2<i32>((_e245 - vec2(0.5f)));
            let _e249 = c_2;
            let _e253 = edge;
            q_1 = (vec3<i32>(_e248.x, _e248.y, _e249) + vec3<i32>(_e253, 0i, 0i));
            let _e256 = texel;
            f_1 = fract((_e256 - vec2(0.5f)));
            let _e260 = c_2;
            let _e261 = c_2;
            bias_3 = ((1.5f + (f32((_e260 * _e261)) * 2f)) / 8192f);
            let _e267 = q_1;
            param_25 = _e267;
            let _e268 = f_1;
            param_26 = _e268;
            let _e269 = world_1;
            param_27 = _e269;
            let _e271 = p[2u];
            param_28 = _e271;
            let _e272 = bias_3;
            param_29 = _e272;
            let _e273 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_25), (&param_26), (&param_27), (&param_28), (&param_29));
            opaque_1 = _e273;
            let _e276 = unnamed.cascadeSplits[3u];
            if (_e276 <= 0f) {
                let _e278 = opaque_1;
                return _e278;
            }
            let _e279 = q_1;
            let _e280 = edge;
            param_30 = (_e279 + vec3<i32>(_e280, 0i, 0i));
            let _e283 = f_1;
            param_31 = _e283;
            let _e284 = world_1;
            param_32 = _e284;
            let _e286 = p[2u];
            param_33 = _e286;
            let _e287 = bias_3;
            param_34 = _e287;
            let _e288 = wired_csm_tile_u0028_vi3_u003b_vf2_u003b_f1_u003b_f1_u003b_f1_u003b((&param_30), (&param_31), (&param_32), (&param_33), (&param_34));
            shell_1 = _e288;
            let _e289 = opaque_1;
            param_35 = _e289;
            let _e290 = shell_1;
            param_36 = _e290;
            let _e291 = wired_csm_shell_u0028_f1_u003b_f1_u003b((&param_35), (&param_36));
            return _e291;
        } else {
            break;
        }
        continuing {
            let _e292 = c_2;
            c_2 = (_e292 + 1i);
        }
    }
    return 1f;
}

fn wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b(rgb: ptr<function, vec3<f32>>, lm_uv: ptr<function, vec2<f32>>) -> vec3<f32> {
    var ignoredCascade: i32;
    var param_37: vec3<f32>;
    var param_38: f32;
    var param_39: i32;

    let _e168 = (*rgb);
    let _e169 = shadowData_1;
    param_37 = _e169.xyz;
    let _e172 = shadowData_1[3u];
    param_38 = _e172;
    let _e173 = sampleShadow_u0028_vf3_u003b_f1_u003b_i1_u003b((&param_37), (&param_38), (&param_39));
    let _e174 = param_39;
    ignoredCascade = _e174;
    return (_e168 * _e173);
}

fn wired_csm_receiver_u0028_i1_u003b(staticLighting: ptr<function, i32>) -> bool {
    let _e163 = (*staticLighting);
    return (_e163 > 0i);
}

fn wired_apply_sun_shadow_operand_u0028_vf3_u003b(rgb_1: ptr<function, vec3<f32>>) -> vec3<f32> {
    var param_40: i32;
    var param_41: vec3<f32>;
    var param_42: vec2<f32>;
    var param_43: vec3<f32>;
    var param_44: vec2<f32>;

    param_40 = lightmap_slot;
    let _e168 = wired_csm_receiver_u0028_i1_u003b((&param_40));
    if !(_e168) {
        let _e170 = (*rgb_1);
        return _e170;
    }
    if override_type_3_ {
        let _e171 = (*rgb_1);
        param_41 = _e171;
        let _e172 = frag_tex_coord0_1;
        param_42 = _e172;
        let _e173 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_41), (&param_42));
        return _e173;
    }
    if override_type_3_1 {
        let _e174 = (*rgb_1);
        param_43 = _e174;
        let _e175 = frag_tex_coord1_1;
        param_44 = _e175;
        let _e176 = wired_apply_sun_shadow_u0028_vf3_u003b_vf2_u003b((&param_43), (&param_44));
        return _e176;
    }
    let _e177 = (*rgb_1);
    return _e177;
}

fn wired_boost_legacy_lightmap_u0028_vf3_u003b(rgb_2: ptr<function, vec3<f32>>) -> vec3<f32> {
    var boosted: vec3<f32>;
    var peak: f32;

    let _e165 = (*rgb_2);
    let _e168 = unnamed.worldLightParams[0u];
    boosted = (_e165 * _e168);
    let _e171 = boosted[0u];
    let _e173 = boosted[1u];
    let _e175 = boosted[2u];
    peak = max(_e171, max(_e173, _e175));
    let _e178 = peak;
    if (_e178 > 1f) {
        let _e180 = peak;
        let _e181 = boosted;
        boosted = (_e181 / vec3(_e180));
    }
    let _e184 = boosted;
    return _e184;
}

fn sRGBToLinear_u0028_vf3_u003b(c_3: ptr<function, vec3<f32>>) -> vec3<f32> {
    var cutoff: vec3<bool>;
    var lo: vec3<f32>;
    var hi: vec3<f32>;

    let _e166 = (*c_3);
    (*c_3) = max(_e166, vec3<f32>(0f, 0f, 0f));
    let _e168 = (*c_3);
    cutoff = (_e168 <= vec3<f32>(0.04045f, 0.04045f, 0.04045f));
    let _e170 = (*c_3);
    lo = (_e170 / vec3(12.92f));
    let _e173 = (*c_3);
    hi = pow(((_e173 + vec3<f32>(0.055f, 0.055f, 0.055f)) / vec3(1.055f)), vec3<f32>(2.4f, 2.4f, 2.4f));
    let _e178 = hi;
    let _e179 = lo;
    let _e180 = cutoff;
    return mix(_e178, _e179, select(vec3<f32>(0f, 0f, 0f), vec3<f32>(1f, 1f, 1f), _e180));
}

fn wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b(role: ptr<function, u32>, uv: ptr<function, vec2<f32>>, slot: ptr<function, i32>) -> vec4<f32> {
    var c_4: vec4<f32>;
    var param_45: vec3<f32>;
    var param_46: vec3<f32>;

    let _e168 = (*role);
    let _e170 = (*role);
    let _e175 = unnamed.packed_indices[(_e168 / 4u)][(_e170 % 4u)];
    let _e178 = (*role);
    let _e180 = (*role);
    let _e185 = unnamed.packed_indices[(_e178 / 4u)][(_e180 % 4u)];
    let _e190 = (*uv);
    let _e191 = textureSample(wired_bindless_images[(_e175 & 4095u)], wired_bindless_samplers[((_e185 >> bitcast<u32>(12i)) & 255u)], _e190);
    c_4 = _e191;
    let _e192 = (*slot);
    if ((tex_domain & (1i << bitcast<u32>(_e192))) == 0i) {
        let _e197 = c_4;
        param_45 = _e197.xyz;
        let _e199 = sRGBToLinear_u0028_vf3_u003b((&param_45));
        c_4[0u] = _e199.x;
        c_4[1u] = _e199.y;
        c_4[2u] = _e199.z;
    }
    let _e206 = (*slot);
    if (lightmap_slot == (_e206 + 1i)) {
        let _e209 = c_4;
        param_46 = _e209.xyz;
        let _e211 = wired_boost_legacy_lightmap_u0028_vf3_u003b((&param_46));
        c_4[0u] = _e211.x;
        c_4[1u] = _e211.y;
        c_4[2u] = _e211.z;
    }
    let _e218 = c_4;
    return _e218;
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

    let _e230 = (*lower);
    lo_1 = _e230.xyz;
    let _e232 = (*upper);
    hi_1 = _e232.xyz;
    let _e234 = (*ray);
    let _e237 = (*ray);
    inv = (mix(vec3<f32>(-1f, -1f, -1f), vec3<f32>(1f, 1f, 1f), step(vec3<f32>(0f, 0f, 0f), _e234)) / max(abs(_e237), vec3<f32>(0.00001f, 0.00001f, 0.00001f)));
    let _e241 = lo_1;
    let _e242 = (*eye);
    let _e244 = inv;
    a_1 = ((_e241 - _e242) * _e244);
    let _e246 = hi_1;
    let _e247 = (*eye);
    let _e249 = inv;
    b_1 = ((_e246 - _e247) * _e249);
    let _e251 = a_1;
    let _e252 = b_1;
    nearT = min(_e251, _e252);
    let _e254 = a_1;
    let _e255 = b_1;
    farT = max(_e254, _e255);
    let _e258 = nearT[0u];
    let _e260 = nearT[1u];
    let _e262 = nearT[2u];
    enter = max(0f, max(_e258, max(_e260, _e262)));
    let _e267 = farT[0u];
    let _e269 = farT[1u];
    let _e271 = farT[2u];
    leave = min(1f, min(_e267, min(_e269, _e271)));
    let _e275 = leave;
    let _e276 = enter;
    if (_e275 <= _e276) {
        return vec3<f32>(1f, 0f, 0f);
    }
    scale = vec4<f32>(1f, 64f, 4096f, 262144f);
    let _e279 = (*lower)[3u];
    let _e281 = scale;
    p_1 = floor((vec4(_e279) / _e281));
    let _e285 = (*upper)[3u];
    let _e287 = scale;
    q_2 = floor((vec4(_e285) / _e287));
    let _e290 = p_1;
    let _e291 = p_1;
    p_1 = ((_e290 - (floor((_e291 / vec4(64f))) * 64f)) / vec4(63f));
    let _e299 = q_2;
    let _e300 = q_2;
    q_2 = ((_e299 - (floor((_e300 / vec4(64f))) * 64f)) / vec4(63f));
    let _e308 = hi_1;
    let _e309 = lo_1;
    extent = ((_e308 - _e309) + vec3<f32>(0f, 0f, 128f));
    let _e312 = lo_1;
    let _e313 = p_1;
    let _e315 = extent;
    lightA = (_e312 + (_e313.xyz * _e315));
    let _e318 = lo_1;
    let _e319 = q_2;
    let _e321 = extent;
    lightB = (_e318 + (_e319.xyz * _e321));
    let _e325 = hi_1[2u];
    let _e327 = lo_1[2u];
    edge_1 = max(0.001f, min(28f, ((_e325 - _e327) * 0.4f)));
    let _e332 = (*ray);
    distanceToSurface = max(length(_e332), 0.0001f);
    let _e335 = (*ray);
    let _e336 = distanceToSurface;
    direction = (_e335 / vec3(_e336));
    let _e339 = leave;
    let _e340 = enter;
    strideT = ((_e339 - _e340) * 0.25f);
    let _e343 = distanceToSurface;
    let _e344 = strideT;
    let _e346 = (*extinction);
    stepStops = ((_e343 * _e344) * _e346);
    transmission = 1f;
    scatter = 0f;
    shaft = 0f;
    let _e348 = lo_1;
    let _e349 = (*lamp);
    let _e352 = (*lamp)[3u];
    gridLo = max(_e348, (_e349.xyz - vec3(_e352)));
    let _e356 = hi_1;
    let _e357 = (*lamp);
    let _e360 = (*lamp)[3u];
    gridHi = min(_e356, (_e357.xyz + vec3(_e360)));
    let _e364 = gridHi;
    let _e365 = gridLo;
    gridScale = (vec3<f32>(8f, 8f, 3f) / max((_e364 - _e365), vec3<f32>(0.001f, 0.001f, 0.001f)));
    i = 0i;
    loop {
        let _e369 = i;
        if (_e369 < 4i) {
            let _e371 = (*eye);
            let _e372 = (*ray);
            let _e373 = enter;
            let _e374 = i;
            let _e377 = strideT;
            pos = (_e371 + (_e372 * (_e373 + ((f32(_e374) + 0.5f) * _e377))));
            let _e383 = hi_1[2u];
            let _e385 = pos[2u];
            height = max((_e383 - _e385), 0f);
            let _e388 = pos;
            fold = sin(dot(_e388, vec3<f32>(0.023f, 0.013f, 0.017f)));
            let _e391 = fold;
            let _e392 = pos;
            let _e394 = fold;
            strata = (_e391 * sin((dot(_e392, vec3<f32>(-0.009f, 0.031f, 0.012f)) + _e394)));
            let _e398 = height;
            let _e399 = strata;
            layer = max(0f, (_e398 * (1f + (0.32f * _e399))));
            let _e404 = edge_1;
            let _e405 = layer;
            let _e407 = height;
            let _e413 = strata;
            density = ((smoothstep(0f, _e404, _e405) * (0.78f + (0.42f * min((_e407 / 64f), 1f)))) * (1f + (0.22f * _e413)));
            let _e417 = transmission;
            let _e418 = stepStops;
            let _e420 = density;
            nextT = (_e417 * exp2((-(_e418) * _e420)));
            let _e424 = lightA;
            let _e425 = pos;
            da = (_e424 - _e425);
            let _e427 = lightB;
            let _e428 = pos;
            db = (_e427 - _e428);
            let _e430 = da;
            let _e431 = da;
            fallA = (16384f / (16384f + dot(_e430, _e431)));
            let _e435 = db;
            let _e436 = db;
            fallB = (16384f / (16384f + dot(_e435, _e436)));
            let _e441 = p_1[3u];
            let _e442 = fallA;
            let _e444 = direction;
            let _e445 = da;
            let _e448 = fallA;
            let _e455 = q_2[3u];
            let _e456 = fallB;
            let _e458 = direction;
            let _e459 = db;
            let _e462 = fallB;
            direct = (((_e441 * _e442) * (1f + (((0.65f * dot(_e444, _e445)) * sqrt(_e448)) / 128f))) + ((_e455 * _e456) * (1f + (((0.65f * dot(_e458, _e459)) * sqrt(_e462)) / 128f))));
            let _e470 = p_1[3u];
            let _e472 = q_2[3u];
            let _e476 = direct;
            source = ((1f - (0.12f * max(_e470, _e472))) + (1.1f * _e476));
            let _e479 = transmission;
            let _e480 = nextT;
            let _e482 = source;
            let _e484 = scatter;
            scatter = (_e484 + ((_e479 - _e480) * _e482));
            let _e486 = (*lamp);
            let _e488 = pos;
            toLamp = (_e486.xyz - _e488);
            let _e490 = toLamp;
            let _e491 = toLamp;
            d2_ = dot(_e490, _e491);
            let _e494 = (*lamp)[3u];
            let _e495 = (_e494 > 0f);
            phi_1138_ = _e495;
            if _e495 {
                let _e496 = d2_;
                let _e498 = (*lamp)[3u];
                let _e500 = (*lamp)[3u];
                phi_1138_ = (_e496 < (_e498 * _e500));
            }
            let _e504 = phi_1138_;
            if _e504 {
                let _e505 = pos;
                let _e506 = gridLo;
                let _e508 = gridScale;
                uv_1 = clamp((((_e505 - _e506) * _e508) - vec3<f32>(0.5f, 0.5f, 0.5f)), vec3<f32>(0f, 0f, 0f), vec3<f32>(7f, 7f, 2f));
                let _e512 = uv_1;
                cell = min(floor(_e512), vec3<f32>(6f, 6f, 1f));
                let _e515 = uv_1;
                let _e516 = cell;
                w = (_e515 - _e516);
                let _e519 = cell[0u];
                x_1 = i32(_e519);
                let _e521 = x_1;
                if (_e521 < 4i) {
                    let _e523 = x_1;
                    let _e526 = (*maskA)[(_e523 & 3i)];
                    local = _e526;
                } else {
                    let _e527 = x_1;
                    let _e530 = (*maskB)[(_e527 & 3i)];
                    local = _e530;
                }
                let _e531 = local;
                a0_ = _e531;
                let _e532 = x_1;
                if (_e532 < 3i) {
                    let _e534 = x_1;
                    let _e538 = (*maskA)[((_e534 + 1i) & 3i)];
                    local_1 = _e538;
                } else {
                    let _e539 = x_1;
                    let _e543 = (*maskB)[((_e539 + 1i) & 3i)];
                    local_1 = _e543;
                }
                let _e544 = local_1;
                a1_ = _e544;
                let _e545 = a0_;
                let _e546 = a1_;
                let _e547 = a0_;
                let _e548 = a1_;
                let _e551 = cell[1u];
                let _e554 = cell[2u];
                packedBits = ((vec4<f32>(_e545, _e546, _e547, _e548) * exp2((-(_e551) - (8f * _e554)))) * vec4<f32>(1f, 1f, 0.00390625f, 0.00390625f));
                let _e560 = packedBits;
                bits = floor(_e560);
                let _e562 = bits;
                shifted = floor((_e562 * 0.5f));
                let _e565 = bits;
                let _e566 = shifted;
                let _e569 = shifted;
                let _e570 = shifted;
                let _e576 = w[1u];
                vis = mix((_e565 - (_e566 * 2f)), (_e569 - (floor((_e570 * 0.5f)) * 2f)), vec4(_e576));
                let _e579 = vis;
                let _e581 = vis;
                let _e584 = w[0u];
                slices = mix(_e579.xz, _e581.yw, vec2(_e584));
                let _e588 = slices[0u];
                let _e590 = slices[1u];
                let _e592 = w[2u];
                visibility = mix(_e588, _e590, _e592);
                let _e594 = d2_;
                let _e596 = (*lamp)[3u];
                let _e598 = (*lamp)[3u];
                radial = (1f - (_e594 / (_e596 * _e598)));
                let _e602 = direction;
                let _e603 = toLamp;
                let _e605 = d2_;
                mu = (dot(_e602, _e603) / sqrt((_e605 + 64f)));
                let _e609 = mu;
                denom = (1.2025f - (0.9f * _e609));
                let _e612 = denom;
                let _e613 = denom;
                phase = (0.7975f / (_e612 * sqrt(_e613)));
                let _e617 = transmission;
                let _e618 = nextT;
                let _e620 = visibility;
                let _e622 = radial;
                let _e624 = radial;
                let _e626 = phase;
                let _e628 = shaft;
                shaft = (_e628 + (((((_e617 - _e618) * _e620) * _e622) * _e624) * _e626));
            }
            let _e630 = nextT;
            transmission = _e630;
            continue;
        } else {
            break;
        }
        continuing {
            let _e631 = i;
            i = (_e631 + 1i);
        }
    }
    let _e633 = transmission;
    let _e634 = scatter;
    let _e635 = shaft;
    return vec3<f32>(_e633, _e634, _e635);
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
    var phi_1599_: bool;
    var phi_1673_: bool;

    let _e201 = unnamed.fogEyeT[3u];
    if (_e201 > 0f) {
        let _e203 = fog_tex_coord_1;
        let _e205 = unnamed.fogEyeT;
        let _e209 = unnamed.fogEyeT;
        param_47 = _e209.xyz;
        param_48 = (_e203 - _e205.xyz);
        let _e212 = unnamed.fogDistanceVector;
        param_49 = _e212;
        let _e214 = unnamed.fogDepthVector;
        param_50 = _e214;
        let _e217 = unnamed.fogEyeT[3u];
        param_51 = _e217;
        let _e219 = unnamed.fogLamp;
        param_52 = _e219;
        let _e221 = unnamed.fogMaskA;
        param_53 = _e221;
        let _e223 = unnamed.fogMaskB;
        param_54 = _e223;
        let _e224 = wired_fog_stops_u0028_vf3_u003b_vf3_u003b_vf4_u003b_vf4_u003b_f1_u003b_vf4_u003b_vf4_u003b_vf4_u003b((&param_47), (&param_48), (&param_49), (&param_50), (&param_51), (&param_52), (&param_53), (&param_54));
        transfer = _e224;
        let _e226 = transfer[0u];
        opacity = (1f - _e226);
        let _e229 = unnamed.fogColor;
        let _e232 = transfer[1u];
        let _e235 = unnamed.fogRgb;
        let _e238 = transfer[2u];
        let _e241 = opacity;
        let _e244 = (((_e229.xyz * _e232) + (_e235.xyz * _e238)) / vec3(max(_e241, 0.000001f)));
        let _e245 = opacity;
        let _e248 = unnamed.fogColor[3u];
        fog = vec4<f32>(_e244.x, _e244.y, _e244.z, (_e245 * _e248));
    } else {
        let _e257 = unnamed.packed_indices[0i][3u];
        let _e263 = unnamed.packed_indices[0i][3u];
        let _e268 = fog_tex_coord_1;
        let _e270 = textureSample(wired_bindless_images[(_e257 & 4095u)], wired_bindless_samplers[((_e263 >> bitcast<u32>(12i)) & 255u)], _e268.xy);
        let _e272 = unnamed.fogColor;
        fog = (_e270 * _e272);
    }
    let _e274 = frag_color0In_1;
    param_55 = _e274.xyz;
    let _e276 = sRGBToLinear_u0028_vf3_u003b((&param_55));
    let _e278 = frag_color0In_1[3u];
    frag_color0_ = vec4<f32>(_e276.x, _e276.y, _e276.z, _e278);
    param_56 = 0u;
    let _e283 = frag_tex_coord0_1;
    param_57 = _e283;
    param_58 = 0i;
    let _e284 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_56), (&param_57), (&param_58));
    sampledColor0_ = _e284;
    param_59 = 1u;
    let _e285 = frag_tex_coord1_1;
    param_60 = _e285;
    param_61 = 1i;
    let _e286 = wired_bl_sample_domain_u0028_u1_u003b_vf2_u003b_i1_u003b((&param_59), (&param_60), (&param_61));
    sampledColor1_ = _e286;
    let _e287 = sampledColor0_;
    let _e288 = frag_color0_;
    color0_ = (_e287 * _e288);
    if override_type_3_2 {
        let _e290 = sampledColor1_;
        color1_ = _e290;
        let _e291 = color0_;
        let _e293 = color1_;
        let _e295 = (_e291.xyz + _e293.xyz);
        let _e297 = color0_[3u];
        let _e299 = color1_[3u];
        base = vec4<f32>(_e295.x, _e295.y, _e295.z, (_e297 * _e299));
    } else {
        if override_type_3_3 {
            let _e305 = sampledColor1_;
            let _e306 = frag_color0_;
            color1_1 = (_e305 * _e306);
            let _e308 = color0_;
            let _e310 = color1_1;
            let _e312 = (_e308.xyz + _e310.xyz);
            let _e314 = color0_[3u];
            let _e316 = color1_1[3u];
            base = vec4<f32>(_e312.x, _e312.y, _e312.z, (_e314 * _e316));
        } else {
            let _e322 = sampledColor1_;
            color1_2 = _e322;
            let _e323 = color0_;
            let _e325 = color1_2;
            let _e327 = (_e323.xyz * _e325.xyz);
            base[0u] = _e327.x;
            base[1u] = _e327.y;
            base[2u] = _e327.z;
            let _e335 = color0_[3u];
            let _e337 = color1_2[3u];
            base[3u] = (_e335 * _e337);
        }
    }
    let _e340 = base;
    param_62 = _e340.xyz;
    let _e342 = wired_apply_sun_shadow_operand_u0028_vf3_u003b((&param_62));
    base[0u] = _e342.x;
    base[1u] = _e342.y;
    base[2u] = _e342.z;
    phi_1599_ = override_type_3_4;
    if override_type_3_4 {
        let _e350 = unnamed.worldLightParams;
        phi_1599_ = any((_e350.yzw > vec3<f32>(0f, 0f, 0f)));
    }
    let _e355 = phi_1599_;
    if _e355 {
        let _e358 = unnamed.worldLightParams[1u];
        wetness = clamp(_e358, 0f, 1f);
        let _e362 = unnamed.worldLightParams[2u];
        frost = clamp(_e362, 0f, 1f);
        let _e364 = base;
        luminance = dot(_e364.xyz, vec3<f32>(0.2126f, 0.7152f, 0.0722f));
        let _e367 = wetness;
        let _e369 = base;
        let _e371 = (_e369.xyz * mix(1f, 0.82f, _e367));
        base[0u] = _e371.x;
        base[1u] = _e371.y;
        base[2u] = _e371.z;
        let _e378 = base;
        let _e380 = luminance;
        let _e382 = luminance;
        let _e384 = luminance;
        let _e386 = frost;
        let _e389 = mix(_e378.xyz, vec3<f32>((_e380 * 0.88f), (_e382 * 0.94f), _e384), vec3((_e386 * 0.55f)));
        base[0u] = _e389.x;
        base[1u] = _e389.y;
        base[2u] = _e389.z;
    }
    let _e398 = unnamed.materialFactors[0u];
    if (_e398 >= 0f) {
        let _e401 = unnamed.materialBaseColor;
        let _e402 = base;
        base = (_e402 * _e401);
    }
    let _e407 = unnamed.packed_indices[2i][3u];
    let _e409 = ((_e407 != 0u) && override_type_3_5);
    phi_1673_ = _e409;
    if _e409 {
        let _e410 = textureDimensions(gtaoMap, 0i);
        phi_1673_ = (vec2<i32>(_e410).x > 8i);
    }
    let _e415 = phi_1673_;
    if _e415 {
        let _e416 = sampledColor0_;
        tint_1 = _e416.xyz;
        if override_type_3_6 {
            let _e418 = sampledColor1_;
            tint_1 = _e418.xyz;
        }
        let _e420 = sampledColor0_;
        baked_1 = _e420.xyz;
        if override_type_3_7 {
            let _e422 = sampledColor1_;
            baked_1 = _e422.xyz;
        }
        let _e424 = gl_FragCoord_1;
        let _e427 = textureLoad(gtaoMap, vec2<i32>(_e424.xy), 0i);
        let _e428 = tint_1;
        param_63 = _e428;
        let _e429 = baked_1;
        param_64 = _e429;
        param_65 = _e427.xy;
        let _e432 = gl_FragCoord_1[3u];
        param_66 = _e432;
        let _e433 = wiredBounce_u0028_vf3_u003b_vf3_u003b_vf2_u003b_f1_u003b((&param_63), (&param_64), (&param_65), (&param_66));
        let _e434 = base;
        let _e436 = (_e434.xyz * _e433);
        base[0u] = _e436.x;
        base[1u] = _e436.y;
        base[2u] = _e436.z;
    }
    let _e443 = color0_;
    let _e446 = unnamed.emissionRadiance;
    let _e449 = base;
    let _e451 = (_e449.xyz + (_e443.xyz * _e446.xyz));
    base[0u] = _e451.x;
    base[1u] = _e451.y;
    base[2u] = _e451.z;
    let _e458 = wired_advanced_fog_enabled_u0028_();
    if _e458 {
        let _e459 = wired_advanced_fog_amount_u0028_();
        fogAmount = _e459;
        if override_type_3_8 {
            let _e460 = fogAmount;
            let _e462 = base;
            let _e464 = (_e462.xyz * (1f - _e460));
            base[0u] = _e464.x;
            base[1u] = _e464.y;
            base[2u] = _e464.z;
        } else {
            if override_type_3_9 {
                let _e471 = fogAmount;
                let _e473 = base;
                base = (_e473 * (1f - _e471));
            } else {
                if override_type_3_10 {
                    let _e475 = fogAmount;
                    let _e478 = base[3u];
                    base[3u] = (_e478 * (1f - _e475));
                } else {
                    let _e481 = base;
                    let _e484 = unnamed.advancedFogColorDensity;
                    let _e486 = fogAmount;
                    let _e488 = mix(_e481.xyz, _e484.xyz, vec3(_e486));
                    base[0u] = _e488.x;
                    base[1u] = _e488.y;
                    base[2u] = _e488.z;
                }
            }
        }
    } else {
        if override_type_3_11 {
            let _e495 = base;
            let _e498 = fog[3u];
            let _e500 = (_e495.xyz * (1f - _e498));
            base[0u] = _e500.x;
            base[1u] = _e500.y;
            base[2u] = _e500.z;
        } else {
            if override_type_3_12 {
                let _e507 = base;
                let _e509 = fog[3u];
                base = (_e507 * (1f - _e509));
            } else {
                if override_type_3_13 {
                    let _e513 = base[3u];
                    let _e515 = fog[3u];
                    base[3u] = (_e513 * (1f - _e515));
                } else {
                    let _e519 = base;
                    let _e520 = fog;
                    let _e522 = fog[3u];
                    base = mix(_e519, _e520, vec4(_e522));
                }
            }
        }
    }
    if override_type_3_14 {
        let _e526 = base[3u];
        if (_e526 == 0f) {
            discard;
        }
    } else {
        if override_type_3_15 {
            let _e528 = base;
            let _e530 = base;
            if (dot(_e528.xyz, _e530.xyz) == 0f) {
                discard;
            }
        }
    }
    let _e534 = base;
    out_color = _e534;
    return;
}

@fragment
fn main(@builtin(position) gl_FragCoord: vec4<f32>, @location(7) shadowData: vec4<f32>, @location(1) frag_tex_coord0_: vec2<f32>, @location(2) frag_tex_coord1_: vec2<f32>, @location(4) fog_tex_coord: vec3<f32>, @location(0) frag_color0In: vec4<f32>) -> @location(0) vec4<f32> {
    gl_FragCoord_1 = gl_FragCoord;
    shadowData_1 = shadowData;
    frag_tex_coord0_1 = frag_tex_coord0_;
    frag_tex_coord1_1 = frag_tex_coord1_;
    fog_tex_coord_1 = fog_tex_coord;
    frag_color0In_1 = frag_color0In;
    main_1();
    let _e13 = out_color;
    return _e13;
}
